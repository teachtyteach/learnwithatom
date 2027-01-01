import re,subprocess,hashlib
f='/home/claude/learnwithatom/math/index.html'; t=open(f,encoding='utf-8',newline='').read()
H='f9604c4592b1e9cebddcbfa7d64cf9b33a93bdeb0428ea52e56530da1e6b0f06'
def r(a,b,n=1):
    global t
    if b in t: return
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
r("const topicMastered=id=>{const t=T(id),r=t.recent;if(","/* goal: a shorter road for topics a student showed on the starting check, or missed on a unit test. [need, out of] */\nconst goalOf=id=>T(id).goal||[MASTER_NEED,MASTER_WINDOW],goalRight=id=>T(id).recent.slice(-goalOf(id)[1]).filter(Boolean).length;\nconst topicMastered=id=>{const t=T(id),r=t.recent;if(t.goal)return false;if(")
r("${recentRight(id)}/${MASTER_NEED} in last ${Math.min(t.recent.length,MASTER_WINDOW)||MASTER_WINDOW}","${goalRight(id)}/${goalOf(id)[0]} in last ${Math.min(t.recent.length,goalOf(id)[1])||goalOf(id)[1]}")
r("Review ${recentRight(id)}/${MASTER_NEED}","Review ${goalRight(id)}/${goalOf(id)[0]}")
r("Math.round(100*recentRight(id)/MASTER_NEED)","Math.round(100*goalRight(id)/goalOf(id)[0])")
r("if(t.recent.length>MASTER_WINDOW)t.recent.shift();\n  if(t.flag&&","if(t.recent.length>MASTER_WINDOW)t.recent.shift();\n  if(t.goal){if(t.goal[0]===t.goal[1]&&!firstTry){t.goal=[4,5];t.recent=[false]}const [need,win]=t.goal,l=t.recent.slice(-win);if(l.length>=win&&l.filter(Boolean).length>=need){delete t.goal;t.placed=true;t.recent=l;if(t.flag){t.flag=false;const nm=UNITS.flatMap(u=>u.topics).find(x=>x[0]===topic);toast(`Review done · ${nm?nm[1]:''}`,'up')}}return}\n  if(t.flag&&")
r("if(score[id]===PLACE_PER_TOPIC)t.placed=true}","if(score[id]===PLACE_PER_TOPIC){t.placed=true;delete t.goal}}")
r("t.flag=true;t.recent=[];t.placed=false}","t.flag=true;t.recent=[];t.placed=false;t.goal=[4,5]}")
t=t.replace("below (8 of your last 10)","below (4 of 5 right)").replace("Re-master each one (8 of your last 10).","Get 4 of 5 right on each one.").replace("until re-mastered (8 of 10 again)","until re-mastered (4 of 5)")
r("const unitOpen=n=>!!S.teacher||!!S.opened[n]||","/* class units: open from the day we start them, through the end of July */\nconst taughtUnit=n=>{try{const d=new Date(),k=`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;return k<`${+PACING[0].start.slice(0,4)+1}-08-01`&&PACING.some(p=>p.unit===(n===7.5?7:n)&&p.start<=k)}catch(e){return false}};\nconst unitOpen=n=>!!S.teacher||!!S.opened[n]||taughtUnit(n)||")
r("to unlock Unit ${n}.`}</p>","to unlock Unit ${n} early. It opens for everyone when we start it in class.`}</p>")
r("(st.mode===null?genEasy(id):gen(id))","(st.mode===null?genStart(id):gen(id))")
r("function newProblem(){","/* no \"find the mistake\" until a student has 3 right in the topic */\nfunction genStart(id){let p=genEasy(id);if(T(id).c<3)for(let i=0;i<30&&p.fix;i++)p=genEasy(id);return p}\nfunction newProblem(){")
r("const TEACHER_PW='ArteurMorgan';","const TEACHER_PW='"+H+"';")
r("Promise.resolve(v===TEACHER_PW)","Promise.resolve(false)")
r("    if(v===TEACHER_PW){S.opened[n]=true;","    (window.atomPwOK?window.atomPwOK(v):Promise.resolve(false)).then(ok=>{if(ok){S.opened[n]=true;")
r("document.getElementById('tmsg').textContent='That password is not right.';document.getElementById('tpw').select()}});","document.getElementById('tmsg').textContent='That password is not right.';document.getElementById('tpw').select()}})});")
t=t.replace("Change TEACHER_PW here.","TEACHER_PW is a scrambled copy (SHA-256), never the real password.")
js='/*UP3*/\n'+open('/home/claude/w/src2/up3.js').read()+'/*END-UP3*/\n'; css='<style id="up3css">\n'+open('/home/claude/w/src2/up3.css').read()+'</style>'
t=re.sub(r'/\*UP3\*/.*?/\*END-UP3\*/\n','',t,flags=re.S); t=re.sub(r'<style id="up3css">.*?</style>\n?','',t,flags=re.S)
i=t.index('/*ATOM-SHARED:JS*/'); t=t[:i]+js+t[i:]; h=t.index('</head>'); t=t[:h]+css+'\n'+t[h:]
t=re.sub(r"const WHATS_VER='[^']*'","const WHATS_VER='2026-12-23d'",t,count=1); t=re.sub(r"const APP_VER='[^']*'","const APP_VER='2026.12.23-4'",t)
open(f,'w',encoding='utf-8',newline='').write(t)
