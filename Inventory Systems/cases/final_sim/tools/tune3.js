const {sim,makeScen}=require("./endsim3.js");
const mean=a=>a.reduce((x,y)=>x+y,0)/a.length;
const opt=JSON.parse(process.argv[2]||"{}");
const tr=Array.from({length:150},(_,i)=>makeScen(i+1,opt)), te=Array.from({length:400},(_,i)=>makeScen(i+1001,opt));
const cur=[{s:[[1422,200],[1429,0]],m:null},{s:[[1430,200],[1437,0]],m:null},{s:[[1420,0]],m:null}];
const pol=c=>({stops:c.map(x=>x.s),mail:c.map(x=>x.m)});
const ev=(c,S)=>S.map(s=>sim(pol(c),s).cash);
const cand=f=>{const o=[];const lo=[1412,1416,1395][f],hi=[1450,1452,1440][f];
 for(let d=lo;d<=hi;d++){o.push({s:[[d,0]],m:null});for(const m of [d-8,d-4])o.push({s:[[d,0]],m});
  for(const g of [3,5,7]){o.push({s:[[d,200],[d+g,0]],m:null});o.push({s:[[d,200],[d+g,0]],m:d});}
  if(f==2)o.push({s:[[d,100],[d+7,0]],m:null});}
 return o};
let st=JSON.parse(JSON.stringify(cur));
for(let it=0;it<2;it++)for(let f=0;f<3;f++){let best=null;for(const c of cand(f)){const t=st.slice();t[f]=c;const v=mean(ev(t,tr));if(!best||v>best.v)best={c,v}}st[f]=best.c}
const b=ev(cur,te);const g=c=>{const d=ev(c,te).map((x,i)=>x-b[i]);const m=mean(d);return Math.round(m/1000)+"k±"+Math.round(Math.sqrt(mean(d.map(x=>(x-m)**2))/d.length)/1000)+"k"};
const one=f=>{const t=cur.slice();t[f]=st[f];return g(t)};
console.log(JSON.stringify(opt),"base",(mean(b)/1e6).toFixed(2),"best",JSON.stringify(st),"all",g(st),"Cal",one(0),"Sor",one(1),"Far",one(2));
