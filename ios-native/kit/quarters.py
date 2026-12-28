"""Seasons follow the Adams 12 quarters, and level 100 takes about 10 minutes of math, or 20 minutes of reading, each school day. Usage: python3 quarters.py <site folder>
Each season starts on the first student day of a quarter and runs until the next one starts,
so a break counts for the season that just ended. Season 4 stays open through summer.
To add a new school year: add its four start dates to STARTS. Until then the same dates are used again.
Safe to run again: it only rewrites the season dates."""
import sys, re, hashlib
STARTS = [
    ['2026-08-11', '2026-10-19', '2027-01-05', '2027-03-15'],   # 2026-27: quarters end Oct 9, Dec 17, Mar 12, May 20
]
# Level 100 = 99 levels x MATH_STEP right answers = 297. The shortest quarter has 38 school days, so about 8 right answers a day.
# Reading counts minutes really read, not words, so slow and fast readers need the same time.
# One level = 3000 points. Reading: 400 points a minute, so 7.5 minutes a level and 742 minutes for level 100 (19.5 a day for 38 days).
MATH_STEP, READ_STEP, PER_MIN = 3, 3000, 400
RATE = READ_STEP // MATH_STEP           # points for one right answer in Math (the app calls these "words" in some comments)
CORE = ('/*QUARTERS*/var ATOM_Q=' + str(STARTS).replace(' ', '').replace("'", '"') + ';'
        'function qStart(n){var y=Math.floor((n-1)/4),r=ATOM_Q[Math.min(y,ATOM_Q.length-1)],p=r[(n-1)%4].split("-");return new Date(+p[0]+Math.max(0,y-ATOM_Q.length+1),p[1]-1,+p[2])}'
        'function qNum(d){var n=1;while(n<400&&d>=qStart(n+1))n++;return n}'
        'function qEnd(n){var e=qStart(n+1);e.setDate(e.getDate()-1);return e}/*END-QUARTERS*/')
OLD_Q = re.compile(r'/\*QUARTERS\*/.*?/\*END-QUARTERS\*/', re.S)
BAD = []
def rep(t, old, new, label):
    if OLD_Q.search(t) and old not in t: return t
    if t.count(old) != 1: BAD.append(label); return t
    return t.replace(old, new)
def rep1(t, old, new, label):
    if t.count(old) != 1: BAD.append(label); return t
    return t.replace(old, new)
def patch(app, t):
    t = OLD_Q.sub(lambda _: CORE, t)
    t, n = re.subn(r'var SEASON_RATE = \d+;   // 1 right answer in Math counts the same as \d+ words in Reading', f'var SEASON_RATE = {RATE};   // 1 right answer in Math counts the same as {RATE} words in Reading', t)
    if n != 1: BAD.append(app + ' season rate')
    if app == 'math':
        t, n = re.subn(r'const SEA_STEP=\d+,', f'const SEA_STEP={MATH_STEP},', t)
        if n != 1: BAD.append('math level size')
    if app == 'read':
        if '/*SEASON-MIN*/' not in t:
            t = rep1(t, 't += stats.days[k].w || 0; return t + (typeof qBonus === "function" ? qBonus(se.n) : 0); }',
                     't += dayPts(stats.days[k]); return Math.round(t) + (typeof qBonus === "function" ? qBonus(se.n) : 0); }\n'
                     '/*SEASON-MIN*/const S_PER_MIN = 400;/*END-SEASON-MIN*/ // season points for a minute of reading\n'
                     'function dayPts(d) { return d.ms > 0 ? d.ms / 60000 * S_PER_MIN : (d.w || 0) * 2; }\n'
                     'function seasonMins(se) { let t = 0; for (const k in stats.days) if (k >= se.a && k <= se.b) t += dayPts(stats.days[k]) / S_PER_MIN; return Math.round(t); }', 'read season minutes')
        t = re.sub(r'const S_PER_MIN = \d+;', f'const S_PER_MIN = {PER_MIN};', t)
        t = re.sub(r'  \$\("#seasonInfo"\)\.textContent = `\$\{SZ\[se\.idx\]\.name\} season\.[^\n]*', lambda _:
            '  { const rm = seasonMins(se), nm = Math.max(1, Math.ceil(r.need / S_PER_MIN)); $("#seasonInfo").textContent = `${SZ[se.idx].name} season. Level ${r.i}. You read ${fmt(rm)} ${rm === 1 ? "minute" : "minutes"}. Math practice counts too.` + (r.next ? ` ${nm} more ${nm === 1 ? "minute" : "minutes"} of reading to ${r.next}.` : " Top season rank!"); }', t, count=1)
        if 'You read ${fmt(rm)}' not in t: BAD.append('read season text')
        t = re.sub(r'  const own = w - \(window\.AtomLocker[^\n]*\n', '', t)
        t = t.replace('Level ${r.i} of 100. ${fmt(w)} words. ${left', 'Level ${r.i} of 100. ${left').replace('season words', 'season points')
    if app == 'home':
        t = rep(t, 'function seasonNum() { var d = new Date(), mo = (d.getFullYear() - 2026) * 12 + (d.getMonth() - 8); return Math.max(1, Math.floor(mo / 3) + 1); }',
                CORE + '\n  function seasonNum() { return qNum(new Date()); }', 'home season number')
    if app == 'math':
        t = rep(t, 'function seasonN(n){const first=new Date(2026,8+(n-1)*3,1),last=new Date(2026,8+n*3,0);return{', CORE + '\nfunction seasonN(n){const first=qStart(n),last=qEnd(n);return{', 'math season dates')
        t = rep(t, 'function seasonAt(d){const mo=(d.getFullYear()-2026)*12+(d.getMonth()-8);return seasonN(Math.max(1,Math.floor(mo/3)+1))}', 'function seasonAt(d){return seasonN(qNum(d))}', 'math season now')
        t = t.replace('seasons (same calendar as Atom Reading: Sep, Dec, Mar, Jun)', 'seasons (same calendar as Atom Reading: the Adams 12 quarters)')
    if app == 'read':
        t = rep(t, 'function seasonN(n) { const first = new Date(2026, 8 + (n - 1) * 3, 1), last = new Date(2026, 8 + n * 3, 0); return {', CORE + '\nfunction seasonN(n) { const first = qStart(n), last = qEnd(n); return {', 'read season dates')
        t = rep(t, 'function seasonAt(d) { const mo = (d.getFullYear() - 2026) * 12 + (d.getMonth() - 8); return seasonN(Math.max(1, Math.floor(mo / 3) + 1)); }', 'function seasonAt(d) { return seasonN(qNum(d)); }', 'read season now')
        for i, m in enumerate(['Sep to Nov', 'Dec to Feb', 'Mar to May', 'Jun to Aug']): t = t.replace(f'months: "{m}"', f'months: "Quarter {i + 1}"')
    return t
def main(site):
    for app, f in (('home', 'index.html'), ('math', 'math/index.html'), ('read', 'read/index.html')):
        p = f'{site}/{f}'; old = open(p, encoding='utf-8', newline='').read(); t = patch(app, old)
        if t == old: continue
        m = re.search(r'<meta name="atom-build" content="([^"]*)"', t); tag = hashlib.sha1(t.encode()).hexdigest(); new = tag[:10]
        if app == 'read':
            new = f"atom-v{int(re.match(r'atom-v(\d+)', m[1])[1]) + 1}-k{tag[:6]}"
            s = open(f'{site}/read/sw.js').read(); open(f'{site}/read/sw.js', 'w').write(re.sub(r'const CACHE = "[^"]*"', f'const CACHE = "{new}"', s))
        if app == 'home':
            s = open(f'{site}/sw.js').read(); open(f'{site}/sw.js', 'w').write(re.sub(r'atom-home-[0-9a-f]{8}', 'atom-home-' + tag[:8], s))
        t = t[:m.start(1)] + new + t[m.end(1):]
        open(p, 'w', encoding='utf-8', newline='').write(t); print(app, m[1], '->', new)
    print('QUARTERS: COULD NOT APPLY:', BAD or 'none')
if __name__ == '__main__': main(sys.argv[1])
