// Pure analysis. The UI collects every observation before it requests scores.
"use strict";
const Limbs = (() => {
  const regions = ["left-arm","right-leg","right-arm","left-leg","head","torso"];
  const labels = [...regions,"burst","fall","obscured","uncertain","no-impact"];
  const events = ["baseline","loss","armor","gain","mixed","refill","bone","context","mark","motion","sample"];
  const number = /^[-+]?\d+(?:\.\d+)?$/;

  function parse(text) {
    let run=0, active=false, open=null, previous, skipped=0, rejected=0;
    const trials=[];
    function cut(reason) {
      if (open) { open.problem=reason; trials.push(open); open=null; }
      previous=null;
    }
    for (const line of text.split(/\r?\n/)) {
      if (/\bACE-START\b/.test(line)) {
        cut("reload");
        active=/\bACE-START v3 \| blind \|/.test(line);
        if (active) run++; else skipped++;
        continue;
      }
      if (!active) continue;
      if (/\bACE-(?:STOP|GAP)\b/.test(line)) {
        cut("interrupted");
        if (line.includes("ACE-STOP")) active=false;
        continue;
      }
      const parts=line.match(/\bACE1\s+(.+)/);
      if (!parts) continue;
      const f=parts[1].trim().split(/\s+/);
      if (f.length<18 || f[4]!=="blind" || !events.includes(f[5]) ||
          !["baseline","changed","same"].includes(f[11]) || !["-","mark"].includes(f[16]) ||
          ![0,1,2,3,6,7,8,9,14,15].every(i=>number.test(f[i])&&Number.isFinite(+f[i])) ||
          ![0,1,2,3,15].every(i=>Number.isSafeInteger(+f[i])&&+f[i]>=0)) {
        cut("invalid row"); rejected++; continue;
      }
      const [region,bone]=f[17].split("/");
      const valid=regions.includes(region) && /^skel_[a-z0-9_]{1,32}$/.test(bone||"");
      const r={ms:+f[0],frame:+f[1],segment:+f[2],mark:+f[3],kind:f[5],
        hp:+f[6],dh:+f[7],armor:+f[8],da:+f[9],status:f[11],age:+f[14],gap:+f[15],
        region:valid?region:null,bone:valid?bone:null};
      if (previous && (previous.segment!==r.segment || previous.ms>r.ms ||
          previous.frame>=r.frame || r.kind==="baseline" || r.gap>1000)) cut("discontinuity");
      previous=r;
      if (f[16]==="mark" && r.mark%2===1) {
        cut("missing end");
        previous=r;
        open={run,segment:r.segment,attempt:(r.mark+1)/2,start:r.ms,rows:[r]};
      } else if (open) {
        if (r.mark!==open.attempt*2-(f[16]==="mark"?0:1)) {
          cut("marker mismatch"); rejected++; continue;
        }
        if (r.ms-open.rows.at(-1).ms>150) open.sparse=true;
        open.rows.push(r);
        if (f[16]==="mark") {
          open.end=r.ms; trials.push(open); open=null;
        }
      } else if (f[16]==="mark") rejected++;
    }
    cut("unfinished");
    return {trials,skipped,rejected,run};
  }

  function compare(trial,observed) {
    if (!labels.includes(observed)) throw Error("Record the observation before revealing results.");
    const {run,segment,attempt,rows,start,end,problem}=trial;
    const losses=rows.filter(r=>r.dh<0);
    const controls=rows.filter(r=>r.da<0 && r.dh===0);
    const changes=rows.filter(r=>r.status==="changed");
    const report={run,segment,attempt,observed,durationMs:end==null?null:end-start,
      hpLost:losses.reduce((sum,r)=>sum-r.dh,0),armorOnly:controls.length,
      armorLost:+rows.reduce((n,r)=>n+Math.max(0,-r.da),0).toFixed(5),
      events:rows.filter(r=>r.dh||r.da||r.status==="changed").map(r=>({
        ms:r.ms-start,hp:r.hp,deltaHP:r.dh,armor:r.armor,deltaArmor:r.da,
        status:r.status,age:r.age,gap:r.gap,region:r.region,bone:r.bone
      })),
      candidate:null,verdict:"",reason:""};
    function finish(verdict,reason) {return {...report,verdict,reason};}
    if (problem) return finish("incomplete",problem);
    if (observed==="obscured" || observed==="uncertain") return finish("unscored",observed);
    if (observed==="burst" || observed==="fall")
      return finish("challenge",observed==="burst"?"possible merged impacts":"check stale location");
    if (observed==="no-impact") return finish("control",losses.length?"unexpected loss":"no impact observed");
    if (!losses.length) {
      if (controls.length) return finish("armor only","no HP loss");
      return finish("missed","no HP loss recorded");
    }
    if (losses.length!==1) return finish("ambiguous","multiple HP drops");
    const hit=losses[0];
    if (trial.sparse || hit.gap>100 || hit.ms-start<100 || end-hit.ms<100)
      return finish("ambiguous","insufficient coverage");
    if (rows.some(r=>r.dh>0 || (r.da && r!==hit)))
      return finish("ambiguous","healing or separate armor change");
    const near=changes.filter(r=>Math.abs(r.ms-hit.ms)<=100);
    if (!near.length) return finish("missed",hit.region?"unchanged or stale":"no fresh region");
    const mapped=new Set(near.map(r=>r.region));
    if (!mapped.size || (mapped.size===1 && mapped.has(null)))
      return finish("missed","unmapped change");
    if (mapped.size!==1 || near.some(r=>r.age!==0 || r.gap>100))
      return finish("ambiguous","conflicting or unreliable changes");
    const candidate=near[0].region;
    report.candidate=candidate;
    if (candidate===observed) return finish("match","one fresh region");
    const limb=observed.split("-")[1];
    return limb && candidate.endsWith("-"+limb)
      ? finish("wrong side","opposite limb")
      : finish("wrong region","different region");
  }

  const outcomes=["match","wrong side","wrong region","missed","ambiguous","armor only","incomplete"];
  function summarize(results) {
    return regions.map(region=>({region,...Object.fromEntries(outcomes.map(verdict=>
      [verdict,results.filter(r=>r.observed===region && r.verdict===verdict).length]))}));
  }
  return {parse,compare,summarize,labels,outcomes};
})();
if (typeof module!=="undefined") module.exports=Limbs;
