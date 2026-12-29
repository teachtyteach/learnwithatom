const {ev,R,c}=require('./run.js');R('api.js');const J=s=>JSON.parse(ev(s));let n=0,ends={},errs={},modes={},soln=0;
const solve=v=>{ // answers right with chance k
  const q=v.q;return q};
function turn(v,acc){n++;modes[v.mode]=(modes[v.mode]||0)+1;const ok=Math.random()<acc;
  if(v.canHint&&Math.random()<.1)return J('NAT.hint()');
  if(v.q.type==='choice')return J(`NAT.choose(${ok?v.q.right:(v.q.right+1)%v.q.choices.length})`);
  if(v.q.type==='multi')return J(`NAT.multi('${JSON.stringify(ok?v.q.rights:[0,1,2,3])}')`);
  if(v.q.type==='drag'){const H=(ok?v.drag.ans:v.drag.h.map(p=>({x:p.x===v.drag.box[1]?p.x-1:p.x+1,y:p.y}))).map(p=>[p.x,p.y]);return J(`NAT.drag(${JSON.stringify(JSON.stringify(H))})`)}
  const a=ev('JSON.stringify(st.p.a)');const A=JSON.parse(a);const f=x=>ok?String(x):String(Math.round(x)+3);
  return Array.isArray(A)?J(`NAT.answer(${JSON.stringify(f(A[0]))},${JSON.stringify(f(A[1]))})`):J(`NAT.answer(${JSON.stringify(f(A))})`)}
function run(name,cmd,acc,max=400){let v;try{v=J(cmd);if(v.screen==='none'&&!/warm|mystery|test|mist/.test(name))errs[name+' did not start']=cmd;if(name==='rapid'){v=J('NAT.begin()')}
  for(let i=0;i<max;i++){if(v.screen==='result'){ends[name]=(ends[name]||0)+1;ends[name+':'+v.result.kind]=JSON.stringify(v.result).slice(0,260);J('NAT.leave()');return}
    if(v.screen==='lesson'){v=v.lesson.shown<v.lesson.total?J('NAT.step(false)'):J('NAT.next()');continue}
    if(v.screen!=='question'){errs[name+' screen '+v.screen]=1;return}
    if(name==='rapid'&&i>30){v=J('NAT.timeUp()');continue}
    if(name==='practice'&&i>max-3){J('NAT.leave()');return}
    if(v.done){if(v.fb&&v.fb.sol)soln++;if(!v.fb)errs[name+' no fb']=v.q.ask;v=J('NAT.next()')}else{const b=v;v=turn(v,acc);if(v.screen==='question'&&!v.done&&v.fb==null&&v.id===b.id&&!v.hint&&name!=='pre')errs[name+' stuck '+b.q.type+b.q.fmt]=b.q.ask}}
  errs[name+' never ended']=1;J('NAT.leave()')}catch(e){errs[name+' '+e.message]=e.stack.split('\n').slice(1,5).join('|').slice(0,400)}}
run('rapid',"NAT.go('rapid')",.8);run('rapid',"NAT.go('rapid',1)",.8);run('boss',"NAT.go('boss')",.8);run('pre',"NAT.go('pre','[1,2,3]')",.7);
const ids=JSON.parse(ev("JSON.stringify(UNITS.flatMap(u=>u.topics.map(t=>t[0])))"));
for(const id of ids){run('lesson',`NAT.go('lesson','${id}')`,.8);run('practice',`NAT.go('practice','${id}')`,.85,24)}
run('mix',"NAT.go('practice','mix','1')",.9,30);
for(const m of ['ftest','warm','review','mist','mystery','boss','rapid'])for(let k=0;k<3;k++)run(m,`NAT.go('${m}')`,.8);
for(const u of [1,2,7.5,10])run('test',`NAT.go('test',${u})`,.95);
for(const k of ['home','units','stats','badges','cats','look','season','settings'])try{J(`NAT.${k}()`)}catch(e){errs[k]=e.message}
for(const x of J('NAT.cats()'))J(`NAT.items('${x.id}')`);
console.log({n,soln,modes});console.log(ends);console.log('ERR',errs);const h=J('NAT.home()');console.log(h.rp,h.rank,h.season,J('NAT.cats()').map(c=>c.id+c.have).join(' '),ev('Object.keys(__store).map(k=>k+":"+__store[k].length).join(" ")'));
