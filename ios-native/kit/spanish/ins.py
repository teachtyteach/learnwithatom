import subprocess,re
subprocess.run(['python3','build_es.py'],cwd='/home/claude/w/src2',check=True)
f='/home/claude/learnwithatom/math/index.html'; t=open(f,encoding='utf-8',newline='').read()
js='/*UP2*/\n'+open('/home/claude/w/src2/up2.js').read()+'/*END-UP2*/\n'; css='<style id="up2css">\n'+open('/home/claude/w/src2/up2.css').read()+'</style>'
t=re.sub(r'/\*UP2\*/.*?/\*END-UP2\*/\n','',t,flags=re.S); t=re.sub(r'<style id="up2css">.*?</style>\n?','',t,flags=re.S)
i=t.index('/*ATOM-SHARED:JS*/'); t=t[:i]+js+t[i:]
h=t.index('</head>'); t=t[:h]+css+'\n'+t[h:]
t=re.sub(r"const WHATS_VER='[^']*'","const WHATS_VER='2026-12-23c'",t,1); t=re.sub(r"const APP_VER='[^']*'","const APP_VER='2026.12.23-3'",t)
open(f,'w',encoding='utf-8',newline='').write(t); print('APP_VER',re.findall(r"APP_VER='[^']*'",t), 'const NEWS' in t)
