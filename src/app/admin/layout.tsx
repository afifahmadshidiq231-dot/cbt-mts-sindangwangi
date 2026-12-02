import Link from "next/link";
import {createClient} from "@/lib/supabase/server";
import {redirect} from "next/navigation";
export default async function AdminLayout({children}:{children:React.ReactNode}){
 const sb=await createClient();const {data:{user}}=await sb.auth.getUser();if(!user)redirect("/login");
 const {data:p}=await sb.from("profiles").select("role,active").eq("id",user.id).single();if(p?.role!=="admin"||!p.active)redirect("/login");
 return <><header style={{background:"#123b75",color:"white",padding:"17px 28px"}}><strong>CBT MTs Sindangwangi — ADMIN</strong></header><nav<nav className="nav" style={{ padding: 18, background: "white", display: "flex", gap: "16px", flexWrap: "wrap", alignItems: "center" }}>
  <Link href="/admin">Dashboard</Link>
  <Link href="/admin/siswa">Data Siswa</Link>
  <Link href="/admin/guru">Data Guru</Link>
  <Link href="/admin/kelas">Data Kelas</Link>
  <Link href="/admin/mapel">Mata Pelajaran</Link>
  <Link href="/admin/penugasan-guru">Tugas Mengajar</Link>
  <Link href="/admin/bank-soal">Bank Soal</Link>
  <Link href="/admin/jadwal-ujian">Jadwal Ujian</Link>
  <Link href="/admin/hasil-ujian">Hasil Ujian</Link>
  <form action="/logout" method="post" style={{ display: "inline", marginLeft: "auto" }}>
    <button className="btn">Keluar</button>
  </form>
</nav>{children}</>;
}