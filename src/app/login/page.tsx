 "use client";
import {useState} from "react";
import {useRouter} from "next/navigation";
import {createClient} from "@/lib/supabase/client";
export default function LoginPage(){
 const [email,setEmail]=useState(""); const [password,setPassword]=useState(""); const [busy,setBusy]=useState(false); const [error,setError]=useState("");
 const router=useRouter();
 async function submit(e:React.FormEvent){e.preventDefault();setBusy(true);setError("");
  try {const sb=createClient();const {data,error}=await sb.auth.signInWithPassword({email,password});if(error)throw error;
   const {data:profile,error:pe}=await sb.from("profiles").select("role,active").eq("id",data.user.id).single();
   if(pe||!profile?.active){await sb.auth.signOut();throw new Error("Profil tidak ditemukan atau akun dinonaktifkan.");}
   router.replace(profile.role==="admin"?"/admin":profile.role==="guru"?"/guru":"/siswa");router.refresh();
  }catch(err){setError(err instanceof Error?err.message:"Login gagal");}finally{setBusy(false);}
 }
 return <main className="container"><div className="card" style={{maxWidth:440,margin:"65px auto"}}><h1 style={{fontSize:26,fontWeight:800}}>Login CBT</h1><p className="muted">MTs Sindangwangi</p><form onSubmit={submit} style={{display:"grid",gap:14}}><label>Email<input className="field" type="email" required value={email} onChange={e=>setEmail(e.target.value)}/></label><label>Password<input className="field" type="password" required value={password} onChange={e=>setPassword(e.target.value)}/></label>{error&&<p style={{color:"#b42318"}}>{error}</p>}<button className="btn" disabled={busy}>{busy?"Memproses...":"Masuk"}</button></form></div></main>
}