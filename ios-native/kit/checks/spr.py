import sys; src=open('/tmp/wd.py').read().split("if __name__")[0]; exec(src)
import datetime
with sync_playwright() as p:
    b=p.chromium.launch()
    for d in ['2027-01-20','2027-02-20','2027-03-05','2027-03-30','2027-04-15','2027-05-05','2027-08-20']:
        c=b.new_context(service_workers='block',viewport={'width':390,'height':844},has_touch=True,is_mobile=True,timezone_id='America/Denver'); g=c.new_page(); g.on('pageerror',lambda e:print('ERR',str(e)[:300]))
        g.clock.install(time=datetime.datetime.fromisoformat(d+'T16:00:00+00:00'))
        g.goto('http://localhost:8202/math/'); g.clock.run_for(900); g.evaluate(SEED); g.evaluate("()=>{S.teacher=false;S.opened={};save()}"); g.reload(); g.clock.run_for(2600)
        print(d,g.evaluate("()=>{ov.hidden=true;goTab('home');const o={open:openSet(),spr:sprOn(),ft:S8.units().map(u=>u.n),ready:S8.ready(),sub:S8.sub()};if(sprOn()){o.day=sprToday();const c={};for(let i=0;i<300;i++)sprPick().forEach(id=>{const u=sprUOf(id);c[u]=(c[u]||0)+1});o.mix=c;o.never=sprTaught().flatMap(u=>u.topics.map(t=>t[0])).filter(id=>{for(let i=0;i<200;i++)if(sprPick().includes(id))return false;return true});}return JSON.stringify(o)}"))
        if d in('2027-03-30',): g.evaluate("()=>{const D=sprDays();console.log(1)}"); print(g.evaluate("()=>sprDays().map(x=>x.k.slice(5)+':'+x.unit).join(' ')"))
        g.screenshot(path=f'/tmp/ds/spr_{d}.png'); c.close()
    b.close()
