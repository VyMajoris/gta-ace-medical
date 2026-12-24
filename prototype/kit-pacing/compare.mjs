// Throwaway. Runs the page's own model in bulk: node compare.mjs [seeds] [scenarios|pace|balance|campaign]
// The four sections are independent, so run them side by side for large seed counts.
import fs from 'node:fs'
const html=fs.readFileSync(new URL('./kit-pacing.html',import.meta.url),'utf8')
const Care=new Function(html.match(/<script id="model">([\s\S]*?)<\/script>/)[1]+';return Care')()
const N=+process.argv[2]||400,only=process.argv[3],want=x=>!only||only===x,{ORDERS,SCENARIOS,CAMPAIGN,OBSERVED}=Care,keys=Object.keys(ORDERS)
const med=a=>a.length?a.sort((x,y)=>x-y)[a.length>>1]:null,pct=(a,n)=>Math.round(100*a/n)+'%'
const table=(head,rows)=>console.log('| '+head.join(' | ')+' |\n|'+head.map(()=>'---').join('|')+'|\n'+rows.map(r=>'| '+r.join(' | ')+' |').join('\n')+'\n')
function batch(id,key,delay,cfg){let live=0,dry=0,hp=[],ctl=[],items=[],re=0
 for(let i=1;i<=N;i++){let s=Care.play(Care.create(id,i,cfg),key,delay);if(Care.secured(s))live++;if(s.hp){hp.push(s.hp);if(s.controlled!==null)ctl.push(s.controlled)}
  if(!s.hp&&!s.kit.slice(0,4).some(Boolean))dry++
  items.push(s.stats.used.slice(0,4).reduce((a,b)=>a+b));re+=s.stats.reopened>0}
 return {live,dry,hp:med(hp),ctl:med(ctl),items:med(items),re}}
console.log(`${N} seeded runs per cell. Pause = seconds spent finding and choosing each action.\n`)
if(want('scenarios'))for(const sc of SCENARIOS.filter(x=>x.id!=='campaign')){
 console.log(`### ${sc.name}\n`)
 table(['Order','Fully treated at 0 s','3 s','6 s','10 s','At 3 s: final HP','bleeding stopped','dressings','had a reopening','died with no dressings left'],keys.map(k=>{
  let r=[0,3,6,10].map(d=>batch(sc.id,k,d)),m=r[1];return [ORDERS[k].name,...r.map(x=>pct(x.live,N)),m.hp??'—',m.ctl===null?'—':Math.round(m.ctl)+' s',m.items,pct(m.re,N),pct(m.dry,N)]}))
}
if(want('pace')){
console.log('### Slower choices, fully treated\n')
const slow=[10,17,25,38]
table(['Case','Order',...slow.map(d=>d+' s')],SCENARIOS.filter(x=>x.id!=='campaign').flatMap(sc=>['dress','triage'].map(k=>[sc.name,ORDERS[k].name,...slow.map(d=>pct(batch(sc.id,k,d).live,N))])))
}
if(want('balance')){
console.log('### Balance, fully treated at a 6 s pause\n')
const cfgs=[['Agreed values',{}],['Bleeding ×0.75',{bleed:.75}],['Bleeding ×1.25',{bleed:1.25}],['Bleeding ×1.5',{bleed:1.5}],['Actions ×0.75',{time:.75}],['Actions ×1.25',{time:1.25}]]
const bal=['armleg','twoarm','gunfire','punches']
table(['Values',...bal.flatMap(b=>['dress','triage'].map(k=>b+' '+k))],cfgs.map(([n,c])=>[n,...bal.flatMap(b=>['dress','triage'].map(k=>pct(batch(b,k,6,c).live,N)))]))
}
if(want('campaign')){
console.log('### One kit across encounters\n\nTruck, fist fight, landing, gunfire, repeated. HP restored to the observed level before each. 3 s pause. Five minutes between encounters.\n')
const M=Math.max(50,N>>1)
table(['Dressings of each type','Order','Median encounters survived','10th to 90th percentile','Ended by gunfire','Dressings left at the end'],[2,4,6].flatMap(d=>['field','dress','triage'].map(k=>{
 let n=[],gun=0,left=[]
 for(let i=1;i<=M;i++){let s=Care.create('campaign',i,{kit:{dress:d}}),c=0
  while(c<40){Care.play(s,k,3);if(!s.hp)break;c++;Care.advance(s,300);if(!s.hp)break;Care.encounter(s,CAMPAIGN[c%4])}
  n.push(c);if(!s.hp&&CAMPAIGN[c%4]==='gunfire')gun++;left.push(s.kit.slice(0,4).reduce((a,b)=>a+b))}
 n.sort((a,b)=>a-b);return [d,ORDERS[k].name,n[M>>1],n[M/10|0]+' to '+n[M*.9|0],pct(gun,M),med(left)]})))
}
