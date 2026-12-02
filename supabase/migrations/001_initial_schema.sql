-- MTs Sindangwangi CBT Online: Supabase schema starter (single school)
create extension if not exists pgcrypto;
create type public.app_role as enum ('admin','guru','siswa');
create type public.question_type as enum ('single_choice','multiple_choice','true_false','short_answer','essay');
create type public.exam_status as enum ('draft','published','closed');
create type public.attempt_status as enum ('in_progress','submitted','graded');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  username text unique,
  role public.app_role not null default 'siswa',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.classes (
  id uuid primary key default gen_random_uuid(), name text not null unique,
  grade smallint check (grade between 7 and 9), created_at timestamptz not null default now()
);
create table public.subjects (
  id uuid primary key default gen_random_uuid(), name text not null unique,
  created_at timestamptz not null default now()
);
create table public.class_members (
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  primary key (class_id,student_id)
);
create table public.teacher_subjects (
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  class_id uuid references public.classes(id) on delete cascade,
  primary key (teacher_id,subject_id,class_id)
);
create table public.questions (
  id uuid primary key default gen_random_uuid(), created_by uuid not null references public.profiles(id),
  subject_id uuid not null references public.subjects(id), type public.question_type not null,
  prompt text not null, options jsonb, answer_key jsonb, explanation text,
  points numeric(7,2) not null default 1 check(points > 0), created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.exams (
  id uuid primary key default gen_random_uuid(), created_by uuid not null references public.profiles(id),
  class_id uuid not null references public.classes(id), subject_id uuid not null references public.subjects(id),
  title text not null, instructions text, starts_at timestamptz not null, ends_at timestamptz not null,
  duration_minutes integer not null check(duration_minutes > 0), attempts_allowed integer not null default 1 check(attempts_allowed > 0),
  shuffle_questions boolean not null default false, shuffle_options boolean not null default false,
  status public.exam_status not null default 'draft', created_at timestamptz not null default now(),
  check(ends_at > starts_at)
);
create table public.exam_questions (
  exam_id uuid not null references public.exams(id) on delete cascade,
  question_id uuid not null references public.questions(id), position integer not null,
  points_override numeric(7,2) check(points_override > 0),
  primary key(exam_id,question_id), unique(exam_id,position)
);
create table public.attempts (
  id uuid primary key default gen_random_uuid(), exam_id uuid not null references public.exams(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  attempt_number integer not null, started_at timestamptz not null default now(), submitted_at timestamptz,
  status public.attempt_status not null default 'in_progress', score numeric(7,2), published boolean not null default false,
  unique(exam_id,student_id,attempt_number)
);
create table public.answers (
  id uuid primary key default gen_random_uuid(), attempt_id uuid not null references public.attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id), response jsonb, autosave_at timestamptz not null default now(),
  awarded_points numeric(7,2), feedback text, graded_by uuid references public.profiles(id), graded_at timestamptz,
  unique(attempt_id,question_id)
);
create table public.audit_log (
  id bigint generated always as identity primary key, actor_id uuid references public.profiles(id),
  action text not null, target_type text, target_id text, metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create or replace function public.current_role() returns public.app_role language sql stable security definer set search_path=public
as $$ select role from public.profiles where id=auth.uid() and active=true $$;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(public.current_role()='admin',false) $$;
create or replace function public.is_teacher() returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(public.current_role()='guru',false) $$;
create or replace function public.is_student() returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(public.current_role()='siswa',false) $$;

-- Provision a profile when auth user is created. Role defaults to student; elevated role must be assigned by admin.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public
as $$ begin insert into public.profiles(id,full_name,username,role) values (new.id, coalesce(new.raw_user_meta_data->>'full_name','Pengguna'),new.raw_user_meta_data->>'username','siswa'); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.subjects enable row level security;
alter table public.class_members enable row level security;
alter table public.teacher_subjects enable row level security;
alter table public.questions enable row level security;
alter table public.exams enable row level security;
alter table public.exam_questions enable row level security;
alter table public.attempts enable row level security;
alter table public.answers enable row level security;
alter table public.audit_log enable row level security;

-- Profile: self read/update (role and active cannot be safely changed via this policy; column restrictions should be enforced in API).
create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy profiles_admin_all on public.profiles for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy classes_read on public.classes for select to authenticated using(true);
create policy classes_admin on public.classes for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy subjects_read on public.subjects for select to authenticated using(true);
create policy subjects_admin on public.subjects for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy memberships_admin on public.class_members for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy memberships_self_read on public.class_members for select to authenticated using(student_id=auth.uid());
create policy teacher_subjects_admin on public.teacher_subjects for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy teacher_subjects_teacher_read on public.teacher_subjects for select to authenticated using(teacher_id=auth.uid());
create policy questions_admin_teacher on public.questions for all to authenticated using(public.is_admin() or (public.is_teacher() and created_by=auth.uid())) with check(public.is_admin() or (public.is_teacher() and created_by=auth.uid()));
create policy exams_admin_teacher on public.exams for all to authenticated using(public.is_admin() or (public.is_teacher() and created_by=auth.uid())) with check(public.is_admin() or (public.is_teacher() and created_by=auth.uid()));
create policy exam_questions_admin_teacher on public.exam_questions for all to authenticated using(public.is_admin() or exists(select 1 from public.exams e where e.id=exam_id and e.created_by=auth.uid())) with check(public.is_admin() or exists(select 1 from public.exams e where e.id=exam_id and e.created_by=auth.uid()));
create policy exams_student_read_published on public.exams for select to authenticated using(status='published' and exists(select 1 from public.class_members cm where cm.class_id=exams.class_id and cm.student_id=auth.uid()));
create policy attempts_admin_teacher_read on public.attempts for select to authenticated using(public.is_admin() or exists(select 1 from public.exams e where e.id=exam_id and e.created_by=auth.uid()));
create policy attempts_student_read on public.attempts for select to authenticated using(student_id=auth.uid());
create policy attempts_student_insert on public.attempts for insert to authenticated with check(student_id=auth.uid() and public.is_student());
create policy attempts_student_update on public.attempts for update to authenticated using(student_id=auth.uid() and status='in_progress') with check(student_id=auth.uid());
create policy answers_admin_teacher on public.answers for select to authenticated using(public.is_admin() or exists(select 1 from public.attempts a join public.exams e on e.id=a.exam_id where a.id=attempt_id and e.created_by=auth.uid()));
create policy answers_student_read on public.answers for select to authenticated using(exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid()));
create policy answers_student_write on public.answers for insert to authenticated with check(exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid() and a.status='in_progress'));
create policy answers_student_update on public.answers for update to authenticated using(exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid() and a.status='in_progress')) with check(exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid() and a.status='in_progress'));
create policy answers_teacher_grade on public.answers for update to authenticated using(public.is_admin() or exists(select 1 from public.attempts a join public.exams e on e.id=a.exam_id where a.id=attempt_id and e.created_by=auth.uid())) with check(public.is_admin() or exists(select 1 from public.attempts a join public.exams e on e.id=a.exam_id where a.id=attempt_id and e.created_by=auth.uid()));
create policy audit_admin_read on public.audit_log for select to authenticated using(public.is_admin());
create policy audit_insert_authenticated on public.audit_log for insert to authenticated with check(actor_id=auth.uid());

-- NOTE: Do not expose answer_key through student-facing query/API. RLS is not column-level secrecy.
