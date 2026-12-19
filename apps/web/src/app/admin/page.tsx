'use client';
import {useState} from 'react';
import {RefreshCw,ShieldCheck} from 'lucide-react';
type Report={id:string;reporterId:string;targetUid:string;reason:string;details?:string;status:string;createdAt:string|null};
export default function AdminPage(){
 const[token,setToken]=useState(''),[reports,setReports]=useState<Report[]>([]),[status,setStatus]=useState('open'),[message,setMessage]=useState(''),[busy,setBusy]=useState(false);
 async function load(){
  setBusy(true);setMessage('');
  try{const response=await fetch(`/api/admin/reports?status=${encodeURIComponent(status)}`,{headers:{Authorization:`Bearer ${token}`}});const data=await response.json();if(!response.ok)throw new Error(data.error??'Could not load reports');setReports(data.reports);}
  catch(error){setMessage(error instanceof Error?error.message:'Request failed');}finally{setBusy(false);}
 }
 async function moderate(reportId:string,nextStatus:string){
  setBusy(true);
  try{const response=await fetch('/api/admin/reports',{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:`Bearer ${token}`},body:JSON.stringify({reportId,status:nextStatus})});const data=await response.json();if(!response.ok)throw new Error(data.error??'Could not update report');await load();}
  catch(error){setMessage(error instanceof Error?error.message:'Request failed');setBusy(false);}
 }
 return <main className="shell">
  <header className="topbar"><div className="brand"><span className="brand-mark"><ShieldCheck size={23}/></span>ChatNova Admin</div><a className="pill" href="/">Back to platform</a></header>
  <section className="hero"><h1>Safety & moderation</h1><p>Review user reports and keep community spaces safer. Access is verified on the server using an admin custom claim or configured UID allow-list.</p></section>
  <section className="panel" style={{marginTop:20}}><h2>Admin session</h2><p className="muted">Paste a Firebase ID token from a trusted admin session. Never share this token.</p>
   <input value={token} onChange={e=>setToken(e.target.value)} type="password" placeholder="Firebase ID token" style={{width:'100%',padding:13,border:'1px solid #e8e8f1',borderRadius:12,margin:'8px 0 14px'}}/>
   <div style={{display:'flex',gap:10,flexWrap:'wrap'}}><select value={status} onChange={e=>setStatus(e.target.value)} style={{padding:11,borderRadius:12,border:'1px solid #e8e8f1'}}><option value="open">Open</option><option value="reviewing">Reviewing</option><option value="resolved">Resolved</option><option value="dismissed">Dismissed</option></select><button className="action" disabled={!token||busy} onClick={load}><RefreshCw size={14} style={{verticalAlign:'middle',marginRight:6}}/>Load reports</button></div>
   {message&&<p className="muted" role="alert">{message}</p>}
  </section>
  <section className="panel" style={{marginTop:18}}><h2>Reports ({reports.length})</h2>
   {reports.length===0&&<p className="muted">No reports loaded. Authenticate as an admin to view the queue.</p>}
   {reports.map(report=><div className="row" key={report.id}><div style={{minWidth:0,flex:1}}><strong>{report.reason}</strong><p className="muted">Target: {report.targetUid} · Reporter: {report.reporterId}</p><p className="muted">{report.details||'No additional details'}</p></div><div style={{display:'flex',gap:6,flexWrap:'wrap'}}><button className="action secondary" disabled={busy} onClick={()=>moderate(report.id,'reviewing')}>Review</button><button className="action" disabled={busy} onClick={()=>moderate(report.id,'resolved')}>Resolve</button></div></div>)}
  </section>
 </main>;
}
