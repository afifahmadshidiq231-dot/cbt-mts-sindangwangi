# MTs Sindangwangi CBT Online — Stage 2

Paket Tahap 2 dibangun di atas fondasi Stage 1. Fitur yang disertakan:
- Next.js App Router + Supabase SSR.
- Login email/password melalui Supabase Auth.
- Pengalihan dashboard berdasarkan role `admin`, `guru`, `siswa`.
- Proteksi server-side untuk dashboard Admin/Guru/Siswa.
- Halaman Admin Penugasan Guru: pilih guru, mapel, kelas; simpan dan hapus.
- Menggunakan tabel `profiles`, `subjects`, `classes`, `teacher_subjects` dari migrasi Stage 1.

## Persyaratan
Node.js 20 atau lebih baru dan proyek Supabase.

## Instalasi
1. Ekstrak ZIP.
2. Buat proyek Supabase.
3. Jalankan SQL `supabase/migrations/001_initial_schema.sql` dari paket Stage 1 terlebih dahulu.
4. Salin `.env.example` menjadi `.env.local`, isi URL dan anon/publishable key Supabase.
5. Jalankan:
   ```bash
   npm install
   npm run dev
   ```
6. Buka http://localhost:3000/login

## Membuat akun Admin pertama
1. Buat akun melalui Supabase Dashboard > Authentication > Users (atau pendaftaran yang sudah Anda siapkan).
2. Setelah user dibuat, buka SQL Editor dan jalankan, ganti email:
   ```sql
   update public.profiles p
   set role = 'admin', active = true
   from auth.users u
   where p.id = u.id and u.email = 'EMAIL_ADMIN_ANDA';
   ```
3. Tambahkan data kelas pada `classes`, mapel pada `subjects`, dan buat akun guru. Role guru perlu diatur oleh operator tepercaya:
   ```sql
   update public.profiles p
   set role = 'guru'
   from auth.users u
   where p.id = u.id and u.email = 'EMAIL_GURU';
   ```

## Catatan database dan keamanan
- Migrasi Stage 1 mendefinisikan `profiles.full_name`, bukan `name`; halaman Stage 2 menggunakan `full_name`.
- Tabel penugasan yang dipakai adalah `teacher_subjects`, bukan `teacher_assignments`.
- Kebijakan RLS Stage 1 membatasi pengelolaan penugasan kepada Admin dan pembacaan kepada guru pemilik.
- Jangan pernah memasukkan Supabase service-role/secret key ke `.env` dengan awalan `NEXT_PUBLIC_` atau ke kode browser.
- Audit kebijakan RLS sebelum dipakai pada data nyata. Admin harus dibuat melalui operator tepercaya.
- Paket ini belum mencakup CRUD lengkap seluruh data master, bank soal, mesin ujian, autosave, penilaian, import massal, atau deployment produksi.
- Dependensi belum di-install dan build belum dijalankan di lingkungan Supabase milik madrasah. Uji di lingkungan pengembangan terlebih dahulu.

## Struktur
```text
src/
  app/
    login/page.tsx
    admin/layout.tsx
    admin/page.tsx
    admin/penugasan-guru/page.tsx
    guru/page.tsx
    siswa/page.tsx
    logout/route.ts
  lib/supabase/
    client.ts
    server.ts
  middleware.ts
supabase/migrations/
  001_initial_schema.sql
```
