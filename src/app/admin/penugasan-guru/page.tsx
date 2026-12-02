 "use client";
import {useCallback,useEffect,useMemo,useState} from "react";
import {createClient} from "@/lib/supabase/client";
type Teacher={id:string;full_name:string}; type Item={id:string;name:string}; type Assignment={teacher_id:string;subject_id:string;class_id:string};
export default function PenugasanGuruPage(){
 const sb=useMemo(()=>createClient(),[]);
 const [teachers,setTeachers]=useState<Teacher[]>([]);const [subjects,setSubjects]=useState<Item[]>([]);const [classes,setClasses]=useState<Item[]>([]);const [rows,setRows]=useState<Assignment[]>([]);
 const [teacher,setTeacher]=useState("");const [subject,setSubject]=useState("");const [schoolClass,setSchoolClass]=useState("");const [loading,setLoading]=useState(true);const [busy,setBusy]=useState(false);const [msg,setMsg]=useState("");
 const load=useCallback(async()=>{setLoading(true);setMsg("");
  const {data:{user}}=await sb.auth.getUser();if(!user){setMsg("Silakan login sebagai Admin.");setLoading(false);return;}
  const {data:profile}=await sb.from("profiles").select("role,active").eq("id",user.id).single();if(profile?.role!=="admin"||!profile.active){setMsg("Akses khusus Admin.");setLoading(false);return;}
  const [t,s,c,a]=await Promise.all([sb.from("profiles").select("id,full_name").eq("role","guru").order("full_name"),sb.from("subjects").select("id,name").order("name"),sb.from("classes").select("id,name").order("name"),sb.from("teacher_subjects").select("teacher_id,subject_id,class_id")]);
  const err=t.error||s.error||c.error||a.error;if(err)setMsg("Gagal memuat: "+err.message);else{setTeachers(t.data||[]);setSubjects(s.data||[]);setClasses(c.data||[]);setRows((a.data||[]) as Assignment[]);}setLoading(false);
 },[sb]);
 useEffect(()=>{void load()},[load]);
 async function save(){if(!teacher||!subject||!schoolClass){setMsg("Pilih guru, mata pelajaran, dan kelas.");return;}setBusy(true);setMsg("");
  const {error}=await sb.from("teacher_subjects").upsert({teacher_id:teacher,subject_id:subject,class_id:schoolClass},{onConflict:"teacher_id,subject_id,class_id"});
  setMsg(error?"Gagal menyimpan: "+error.message:"Penugasan berhasil disimpan.");if(!error){setTeacher("");setSubject("");setSchoolClass("");await load();}setBusy(false);
 }
 async function remove(r:Assignment){if(!confirm("Hapus penugasan ini?"))return;const {error}=await sb.from("teacher_subjects").delete().eq("teacher_id",r.teacher_id).eq("subject_id",r.subject_id).eq("class_id",r.class_id);setMsg(error?"Gagal menghapus: "+error.message:"Penugasan dihapus.");if(!error)await load();}
 const name=(list:Item[],id:string)=>list.find(x=>x.id===id)?.name||"—";
 return <main className="container" style={{display:"grid",gap:20}}><div><h1 style={{fontSize:28,fontWeight:800}}>Penugasan Guru</h1><p className="muted">Atur mata pelajaran dan kelas yang diampu setiap guru.</p></div>
 {msg&&<div className="card" style={{padding:13}}>{msg}</div>}
 <section className="card"><h2 style={{fontSize:20,fontWeight:700,marginBottom:16}}>Tambah Penugasan</h2><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:14}}>
 <label>Nama Guru<select className="field" value={teacher} onChange={e=>setTeacher(e.target.value)}><option value="">Pilih guru</option>{teachers.map(x=><option key={x.id} value={x.id}>{x.full_name}</option>)}</select></label>
 <label>Mata Pelajaran<select className="field" value={subject} onChange={e=>setSubject(e.target.value)}><option value="">Pilih mapel</option>{subjects.map(x=><option key={x.id} value={x.id}>{x.name}</option>)}</select></label>
 <label>Kelas<select className="field" value={schoolClass} onChange={e=>setSchoolClass(e.target.value)}><option value="">Pilih kelas</option>{classes.map(x=><option key={x.id} value={x.id}>{x.name}</option>)}</select></label></div><button className="btn" style={{marginTop:18}} onClick={save} disabled={busy}>{busy?"Menyimpan...":"Simpan Penugasan"}</button></section>
 <section className="card"><h2 style={{fontSize:20,fontWeight:700,marginBottom:12}}>Daftar Penugasan</h2>{loading?<p>Memuat data...</p>:rows.length===0?<p className="muted">Belum ada penugasan guru.</p>:<div style={{overflowX:"auto"}}><table className="table"><thead><tr><th>No.</th><th>Guru</th><th>Mata Pelajaran</th><th>Kelas</th><th>Aksi</th></tr></thead><tbody>{rows.map((r,i)=><tr key={`${r.teacher_id}-${r.subject_id}-${r.class_id}`}><td>{i+1}</td><td>{teachers.find(x=>x.id===r.teacher_id)?.full_name||"Guru tidak ditemukan"}</td><td>{name(subjects,r.subject_id)}</td><td>{name(classes,r.class_id)}</td><td><button className="btn btn-danger" onClick={()=>remove(r)}>Hapus</button></td></tr>)}</tbody></table></div>}</section></main>
}