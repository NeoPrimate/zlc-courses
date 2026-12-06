const fs=require('fs'),zlib=require('zlib');const b=fs.readFileSync(process.argv[2]);
let e=b.length-22;while(b.readUInt32LE(e)!==0x06054b50)e--;const n=b.readUInt16LE(e+10);let p=b.readUInt32LE(e+16);const files={};
for(let i=0;i<n;i++){const m=b.readUInt16LE(p+10),cs=b.readUInt32LE(p+20),fl=b.readUInt16LE(p+28),xl=b.readUInt16LE(p+30),cl=b.readUInt16LE(p+32),off=b.readUInt32LE(p+42);const name=b.toString('utf8',p+46,p+46+fl);
 const lfl=b.readUInt16LE(off+26),lxl=b.readUInt16LE(off+28),data=b.subarray(off+30+lfl+lxl,off+30+lfl+lxl+cs);files[name]=m?zlib.inflateRawSync(data).toString():data.toString();p+=46+fl+xl+cl}
const ss=files['xl/sharedStrings.xml']?[...files['xl/sharedStrings.xml'].matchAll(/<si>([\s\S]*?)<\/si>/g)].map(m=>m[1].replace(/<[^>]+>/g,'')):[];
const sh=Object.keys(files).filter(k=>/worksheets\/sheet\d+\.xml$/.test(k));
const rows=[...files[sh[0]].matchAll(/<row[^>]*>([\s\S]*?)<\/row>/g)].map(r=>{const o=[];for(const c of r[1].matchAll(/<c ([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)){const ref=/r="([A-Z]+)\d+"/.exec(c[1])[1];const col=ref.charCodeAt(0)-65;const t=/t="(\w+)"/.exec(c[1]),v=/<v>([\s\S]*?)<\/v>/.exec(c[2]||'')||/<t[^>]*>([\s\S]*?)<\/t>/.exec(c[2]||'');o[col]=v?(t&&t[1]==='s'?ss[+v[1]]:v[1]):null}return o});
fs.writeFileSync(process.argv[3],JSON.stringify(rows));
