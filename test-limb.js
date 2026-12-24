"use strict";
const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path");
const {execFileSync}=require("node:child_process");
const {parse,compare,summarize}=require("./limb.js");
const read=f=>fs.readFileSync(path.join(__dirname,f),"utf8");
if(!process.argv[2]) throw Error("Pass the path to the Luau CLI.");
const tmp=fs.mkdtempSync(path.join(require("node:os").tmpdir(),"ace-limb-"));
const file=path.join(tmp,"test.luau");
let sample;
try {
  fs.writeFileSync(file,read("mock-host.luau").replace("-- INSERT PROBE",()=>read("ace_hit_probe.luau")));
  sample=execFileSync(process.argv[2],[file],{encoding:"utf8"});
} finally {
  if(fs.existsSync(file)) fs.unlinkSync(file);
  fs.rmdirSync(tmp);
}
const original=parse(sample);
assert.equal(original.rejected,0);
assert.equal(original.trials.length,5);
const [a,b,c,d,e]=original.trials;
const report=[a,b,c,d,e].map((t,i)=>compare(t,["left-arm","right-leg","right-leg","right-arm","uncertain"][i]));
assert.deepEqual(report.map(r=>r.verdict),["match","match","missed","armor only","incomplete"]);
assert.equal(report[0].events[0].ms,200);
assert.equal(report[1].hpLost,7);
assert.equal(report[3].armorLost,10);
assert.equal(summarize(report)[1].missed,1);
assert.equal(compare(a,"right-arm").verdict,"wrong side");
assert.equal(compare(a,"right-leg").verdict,"wrong region");
assert.equal(compare(a,"obscured").verdict,"unscored");
assert.equal(compare(a,"burst").verdict,"challenge");
assert.equal(compare(c,"fall").candidate,null);
assert.throws(()=>compare(a,""));
assert.equal(parse(sample.replace("v3","v2")).trials.length,0);
assert.equal(parse(sample+"\n"+sample).trials[5].run,2);
assert(!JSON.stringify(report).includes("ACE1"));
function variant(change){
  const t=structuredClone(a);
  const hit=t.rows.find(r=>r.dh<0);
  change(t,hit);
  return compare(t,"left-arm");
}
for(const offset of [-101,-100,100,101]){
  const result=variant((t,h)=>{
    t.rows.push({...h,ms:h.ms+offset,dh:0});
    h.status="same";
  });
  assert.equal(result.verdict,Math.abs(offset)<=100?"match":"missed");
}
assert.equal(variant((t,h)=>t.rows.push({...h,dh:0,region:"right-leg"})).verdict,"ambiguous");
assert.equal(variant((t,h)=>t.rows.push({...h})).verdict,"ambiguous");
assert.equal(variant((t,h)=>h.region=null).verdict,"missed");
assert.equal(variant((t,h)=>h.da=-5).verdict,"match");
assert.equal(variant((t,h)=>h.gap=151).verdict,"ambiguous");
assert.equal(variant((t,h)=>h.dh=0).verdict,"missed");
assert.equal(variant((t,h)=>t.rows.push({...h,dh:3})).verdict,"ambiguous");
assert.equal(variant((t,h)=>t.end=h.ms+35).verdict,"ambiguous");
assert.equal(parse(sample.replace("blind loss","bad loss")).trials[0].problem,"invalid row");
assert.equal(parse(sample.split("blind loss")[0]).trials[0].problem,"invalid row");
console.log("PASS: V3 marker pairs, HUD concealment, time boundaries, ambiguity, controls, resets and scoring");
if(process.argv[3]) fs.writeFileSync(process.argv[3],sample,{flag:"wx"});
