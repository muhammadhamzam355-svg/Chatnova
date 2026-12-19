import { Activity, Bell, MessagesSquare, ShieldCheck, Users } from 'lucide-react';
const modules=[
 {icon:MessagesSquare,title:'Messaging platform',text:'Direct conversations, group spaces and message delivery infrastructure.'},
 {icon:Users,title:'Communities & updates',text:'Stories, member spaces and moderation-ready social features.'},
 {icon:ShieldCheck,title:'Privacy controls',text:'Server-verified access, member-scoped Firestore rules and protected storage signing.'}
];
export default function HomePage() {
 return <main className="shell">
  <header className="topbar"><div className="brand"><span className="brand-mark"><MessagesSquare size={24}/></span>ChatNova</div><span className="pill">Connect • Chat • Share • Belong</span></header>
  <section className="hero"><h1>More than a chat app.</h1><p>A complete social platform foundation for conversations, communities and everyday connections. One consistent experience across mobile and web.</p></section>
  <section className="grid">
   <article className="panel"><Activity color="#6048ec"/><p className="muted">Platform workspace</p><div className="metric">01</div><p className="muted">Mobile-first product foundation</p></article>
   <article className="panel"><Bell color="#6048ec"/><p className="muted">Connected modules</p><div className="metric">03</div><p className="muted">Messaging, social and safety services</p></article>
   <article className="panel"><ShieldCheck color="#6048ec"/><p className="muted">Deployment model</p><div className="metric">Free tier</div><p className="muted">Built around free/open tooling and provider quotas</p></article>
  </section>
  <section className="grid">{modules.map(({icon:Icon,title,text})=><article className="panel" key={title}><Icon color="#6048ec" size={22}/><h2>{title}</h2><p className="muted">{text}</p></article>)}</section>
  <footer className="muted" style={{padding:'28px 4px'}}>ChatNova • Environment configuration and deployment are required before production use.</footer>
 </main>;
}
