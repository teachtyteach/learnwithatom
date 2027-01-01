// phrases that came out half English
const fs=require('fs'),vm=require('vm');const c={console};c.globalThis=c;c.window=c;vm.createContext(c);vm.runInContext(fs.readFileSync('/home/claude/learnwithatom/es.js','utf8'),c);vm.runInContext(fs.readFileSync('/home/claude/learnwithatom/math/spanish.js','utf8').replace(/^const AtomES/,'var AtomES'),c);
const EN=/\b(the|your|you|and|with|from|for|of|to|is|are|this|that|it|file|book|story|words?|days?|right|left|by|on|in|at|not|all|every|earn|read|get|one|more|first|today|level|unlock|open|page|rank)\b/i,OK=/Wi-Fi|Do-Now|Speed|STEM|OpenDyslexic|SIL|Open (Font|Library)|all rights|Mr\. |Lag Spike|Short Circuit|Home Screen/;
const L=JSON.parse(fs.readFileSync('/tmp/swlit.json')).map(x=>x[0]);const S=JSON.parse(fs.readFileSync('/tmp/stat.json'));for(const k in S)[].concat(S[k]).forEach(x=>L.push(String(x)));
for(const f of ['/tmp/lit_m.txt','/tmp/lit_r.txt','/tmp/lit_h.txt'])0;
const extra=process.argv[2]?fs.readFileSync(process.argv[2],'utf8').split('\n'):[];
let n=0;for(const t of new Set([...L,...extra]))for(const x of ['5','Solving equations','Gold III']){const q=t.replace(/\x01|\{\}/g,x),z=c.AtomUI.ui(q);if(z!==q&&EN.test(z.replace(/«.*?»/g,''))&&!OK.test(z)){console.log(q.slice(0,110),' → ',z.slice(0,120));n++;break}}console.log(n);
