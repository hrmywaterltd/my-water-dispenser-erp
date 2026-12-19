import { useEffect, useMemo, useState } from "react";
import type { FormEvent } from "react";
import { Activity, Banknote, Boxes, BriefcaseBusiness, CalendarDays, ChartNoAxesCombined, ClipboardList, CreditCard, LayoutDashboard, Menu, PackagePlus, Receipt, Settings, ShoppingCart, Truck, Users, Wrench, X } from "lucide-react";
import { isCloudConfigured, supabase } from "./lib/supabase";

const modules = [
  {id:"dashboard", name:"Dashboard", group:"Overview", icon:LayoutDashboard, desc:"Business overview and daily totals"},
  {id:"purchase", name:"Daily Purchase", group:"Accounts", icon:PackagePlus, desc:"Supplier purchases, memo, paid and due"},
  {id:"sales", name:"Daily Sales", group:"Accounts", icon:ShoppingCart, desc:"Sales register, quantity, rate, paid and due"},
  {id:"rent", name:"Monthly Rent", group:"Rental", icon:CalendarDays, desc:"Rental customers, machines, monthly bills and collections"},
  {id:"expenses", name:"Daily Expenses", group:"Accounts", icon:Receipt, desc:"Office, transport, staff and other expenses"},
  {id:"inventory", name:"Inventory / Stock", group:"Operations", icon:Boxes, desc:"Products, stock in/out and low-stock alerts"},
  {id:"ledger", name:"Customer & Supplier Ledger", group:"Accounts", icon:Users, desc:"Receivables, payables and account history"},
  {id:"cash", name:"Cash & Bank", group:"Accounts", icon:Banknote, desc:"Cash, bank, bKash, Nagad and transfers"},
  {id:"service", name:"Service & Maintenance", group:"Operations", icon:Wrench, desc:"Service requests, technician assignment and charges"},
  {id:"payroll", name:"Employee & Payroll", group:"People", icon:BriefcaseBusiness, desc:"Employee profiles, attendance, leave, salary and advances"},
  {id:"returns", name:"Sales & Purchase Return", group:"Operations", icon:Truck, desc:"Returned goods and payment adjustments"},
  {id:"reports", name:"Profit & Loss Reports", group:"Reports", icon:ChartNoAxesCombined, desc:"Daily, monthly and yearly business reports"},
];
const currency = (n:number) => new Intl.NumberFormat("en-BD",{style:"currency",currency:"BDT",maximumFractionDigits:0}).format(n);
function ERPApp({ user, onSignOut }: { user: any; onSignOut: () => void }){
  const [active,setActive] = useState("dashboard");
  const [menu,setMenu] = useState(false);
  const [quick,setQuick] = useState("");
  const current = useMemo(()=>modules.find(m=>m.id===active)!,[active]);
  const Icon = current.icon;
  const grouped = ["Overview","Accounts","Rental","Operations","People","Reports"];
  return <div className="app-shell">
    <aside className={`sidebar ${menu?"open":""}`}>
      <div className="brand"><div className="brand-mark">MW</div><div><b>My Water ERP</b><small>Dispenser & Co.</small></div><button className="close-menu" onClick={()=>setMenu(false)}><X size={19}/></button></div>
      <nav>{grouped.map(g=><section key={g}><label>{g}</label>{modules.filter(m=>m.group===g).map(m=>{const I=m.icon;return <button key={m.id} className={`nav-item ${active===m.id?"selected":""}`} onClick={()=>{setActive(m.id);setMenu(false)}}><I size={18}/><span>{m.name}</span></button>})}</section>)}</nav>
      <div className="sidebar-foot"><Settings size={16}/> Settings <span>v0.1</span></div>
    </aside>
    {menu && <div className="scrim" onClick={()=>setMenu(false)}/>}
    <main className="main">
      <header><button className="menu-btn" onClick={()=>setMenu(true)}><Menu/></button><div><small>MY WATER DISPENSER & CO.</small><h1>{current.name}</h1></div><div className="header-right"><span className={`status ${isCloudConfigured?"online":"setup"}`}>{isCloudConfigured?"Cloud connected":"Setup required"}</span><span className="user-email">{user?.email}</span><button className="logout-btn" onClick={onSignOut}>Sign out</button><div className="avatar">MW</div></div></header>
      <div className="content">
        {active==="dashboard" ? <>
          <div className="welcome"><div><h2>Business Overview</h2><p>Your daily business activity in one place.</p></div><span className="date">{new Date().toLocaleDateString("en-GB",{day:"2-digit",month:"short",year:"numeric"})}</span></div>
          <div className="stats">
            <Stat title="Today's Sales" value={currency(0)} note="Sales register" icon={ShoppingCart}/>
            <Stat title="Today's Purchase" value={currency(0)} note="Purchase register" icon={PackagePlus}/>
            <Stat title="Rent Collected" value={currency(0)} note="Monthly rent" icon={CalendarDays}/>
            <Stat title="Outstanding Due" value={currency(0)} note="Customer & supplier" icon={CreditCard}/>
          </div>
          <div className="panel-grid"><div className="panel"><h3>Quick Actions</h3><div className="quick-grid">{[["New Purchase","purchase"],["New Sale","sales"],["Collect Rent","rent"],["Add Expense","expenses"],["Add Service","service"],["Record Attendance","payroll"]].map(([label,id])=><button className="quick" key={id} onClick={()=>{setActive(id);setQuick(label)}}><span>＋</span>{label}</button>)}</div></div><div className="panel"><h3>Getting Started</h3><ol className="steps"><li>Create your Supabase project and connect it.</li><li>Run the database setup SQL included in this package.</li><li>Invite employees and assign their access.</li><li>Enter opening stock, balances and rental customers.</li></ol></div></div>
          <div className="note"><b>Important:</b> This is the initial ERP starter. Financial totals remain zero until the database is connected and transactions are entered.</div>
        </> : <><div className="module-intro"><div className="module-icon"><Icon size={25}/></div><div><h2>{current.name}</h2><p>{current.desc}</p></div></div>
          <div className="panel form-panel"><div className="panel-head"><h3>{active==="payroll"?"Employee & Payroll workspace":`${current.name} workspace`}</h3><span className="tag">Module included</span></div><p className="muted">This module is included in the ERP structure. Connect the cloud database to enable shared records across iPad, Android and Windows.</p>
            <div className="feature-list">{featureText(active).map(x=><div key={x}><span className="check">✓</span>{x}</div>)}</div>
            <div className="empty-state"><ClipboardList size={30}/><b>No records yet</b><span>Database setup and module forms are the next implementation step.</span></div>
          </div>
        </>}
      </div>
      <footer>My Water Dispenser & Co. · ERP Starter · BDT</footer>
    </main>
  </div>
}
function Stat({title,value,note,icon:Icon}:any){return <div className="stat"><div className="stat-top"><span>{title}</span><Icon size={19}/></div><strong>{value}</strong><small>{note}</small></div>}
function featureText(id:string){const map:Record<string,string[]>={purchase:["Purchase memo and date","Supplier account and invoice","Total, paid amount and outstanding due"],sales:["Customer and sales memo","Item, quantity, rate and total","Paid, due and discount"],rent:["Customer and dispenser asset details","Monthly rent, billing date and contract","Collection, arrears and advance"],expenses:["Expense category and voucher","Payment account and responsible employee","Daily and monthly expense reports"],inventory:["Product catalogue and SKU","Stock in, stock out and adjustment","Reorder level and stock valuation"],ledger:["Customer and supplier opening balance","Debit, credit and running balance","Account statement"],cash:["Cash, bank, bKash and Nagad accounts","Receipt, payment and transfer","Daily cash closing"],service:["Customer service ticket","Technician and parts used","Service charge and completion status"],payroll:["Employee profile and job details","Attendance, leave and overtime","Salary, advance, deductions and payslip"],returns:["Return against original purchase or sale","Returned quantity and reason","Refund, replacement and stock adjustment"],reports:["Daily and monthly summaries","Income, cost and operating expenses","Profit and loss and outstanding balances"]};return map[id]||[]}


function App(){
  const [session,setSession] = useState<any>(null);
  const [checking,setChecking] = useState(true);
  useEffect(()=>{
    if(!supabase){setChecking(false);return}
    supabase.auth.getSession().then(({data})=>{setSession(data.session);setChecking(false)});
    const {data:{subscription}} = supabase.auth.onAuthStateChange((_event,nextSession)=>setSession(nextSession));
    return ()=>subscription.unsubscribe();
  },[]);
  const signOut = async()=>{if(supabase) await supabase.auth.signOut()};
  if(checking) return <div className="auth-screen"><div className="auth-card"><div className="brand-mark">MW</div><h1>My Water ERP</h1><p>Checking secure session…</p></div></div>;
  if(!isCloudConfigured) return <div className="auth-screen"><div className="auth-card"><div className="brand-mark">MW</div><h1>My Water ERP</h1><p>Cloud connection is not configured yet.</p><div className="auth-help">Cloudflare Pages → Settings → Environment variables এ <b>VITE_SUPABASE_URL</b> এবং <b>VITE_SUPABASE_ANON_KEY</b> যোগ করে নতুন deployment দিন। Supabase-এর publishable/anon key ব্যবহার করবেন; service role key কখনো browser-এ দেবেন না।</div></div></div>;
  if(!session) return <LoginScreen/>;
  return <ERPApp user={session.user} onSignOut={signOut}/>;
}
function LoginScreen(){
  const [email,setEmail] = useState("");
  const [password,setPassword] = useState("");
  const [busy,setBusy] = useState(false);
  const [error,setError] = useState("");
  const submit = async(e:FormEvent)=>{
    e.preventDefault(); setBusy(true); setError("");
    const {error} = await supabase!.auth.signInWithPassword({email:email.trim(),password});
    if(error) setError(error.message);
    setBusy(false);
  };
  return <div className="auth-screen"><form className="auth-card" onSubmit={submit}>
    <div className="brand-mark">MW</div><div className="auth-eyebrow">MY WATER DISPENSER & CO.</div>
    <h1>Welcome back</h1><p>Sign in to your business workspace.</p>
    <label>Email address</label><input type="email" autoComplete="username" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="name@company.com"/>
    <label>Password</label><input type="password" autoComplete="current-password" required value={password} onChange={e=>setPassword(e.target.value)} placeholder="Enter your password"/>
    {error && <div className="auth-error">{error}</div>}
    <button className="auth-submit" disabled={busy}>{busy?"Signing in…":"Sign in securely"}</button>
    <small>Access is provided by your ERP administrator. Ask the owner to create/invite your staff account.</small>
  </form></div>;
}
export default App;
