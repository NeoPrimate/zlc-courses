const fs = require('fs');
const f = process.argv[2];
let s = fs.readFileSync(f, 'utf8');
const rep = (a, b) => { if (s.split(a).length !== 2) throw new Error('not unique: ' + a.slice(0, 60)); s = s.replace(a, b); };
// remove the separate Endgame page and its nav button
const a = s.indexOf('  <section id="endgame">'), b = s.indexOf('  <section id="intro">');
if (a < 0 || b < a) throw new Error('section not found');
s = s.slice(0, a) + s.slice(b);
rep('<button data-s="endgame">Endgame plan</button>', '');
rep("show((location.hash||'#endgame').slice(1));", "show((location.hash||'#schedule').slice(1));");
// put the checked endgame rows into the Schedule table itself
const anchor = "  add(P.endDay,'—','Game ends. Leftover stock and capacity are worthless.');";
const ov = `  /* v4: endgame rows re-checked on day 1373 with fresh data (independent simulation). They replace the planner rows from day 1400. */
  {const R3=['Calopeia factory → Calopeia route','Sorange factory → Sorange route','Fardo factory → Fardo route'];
   for(let i=ev.length-1;i>=0;i--){const e=ev[i];if(R3.includes(e.where)&&e.day>=1400&&e.day<P.endDay)ev.splice(i,1);
     else if(e.where==='Planner → Setup'&&/RE-PLAN THE STOP DAYS/.test(e.txt)){e.txt='<b>DONE on day 1373 (v4).</b> Stop days re-checked with fresh data. Calopeia and Fardo unchanged; Sorange moved from 1412/1445 to <b>1430/1437</b>. Projected end cash about $26.6M.';e.cls=''}}
   const STOP='<b>SET QUANTITY TO 0 (planned stop day).</b> Leave shipping as it is. An order point of 0 would still trigger a batch once stock reaches 0.';
   add(1420,R3[2],STOP,'second');
   add(1422,R3[0],'Set <b>quantity 200</b>. Keep shipping unchanged.','second');
   add(1429,R3[0],STOP,'second');
   add(1430,R3[1],'Set <b>quantity 200</b>. Keep shipping unchanged. <b>(v4: was day 1412)</b>','second');
   add(1437,R3[1],STOP+' <b>(v4: was day 1445)</b>','second');}
`;
rep(anchor, ov + anchor);
fs.writeFileSync(f, s);
console.log('ok');
