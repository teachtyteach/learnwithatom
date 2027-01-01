"""Polish (Dec 2026): Atom's gear art, faster loading, no freezing. Usage: python3 polish.py <site folder>
Runs last, after atom_rocket.py. Safe to run again.
  - atom-gear.js goes into all three pages: outlines and shadows on gear, antenna hidden under real hats
  - reward tiles draw Atom once instead of once per tile (hats and colors used to freeze slow phones)
  - Math's home no longer redraws itself 60 times a second
  - update checks read tiny version.json instead of downloading all three pages
  - Math and the main page open from the saved copy first
ALWAYS run this (or update version.json by hand) after changing any of the three pages."""
import shutil, sys, os, re, json, hashlib
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from atom_rocket import metal, DIM
import gear2
KIT = os.path.dirname(os.path.abspath(__file__))
R = lambda p: open(p, encoding='utf-8', newline='').read()
def W(p, s): open(p, 'w', encoding='utf-8', newline='').write(s)
BAD = []
def rep(t, old, new, label, n=1):
    if old == new: return t
    if new in t and (old not in t or old in new): return t
    if t.count(old) != n: BAD.append(f'{label} ({t.count(old)})'); return t
    return t.replace(old, new)

def heads(site):
    im = Image.open(f'{site}/atom-rocket.webp').convert('RGBA'); k = im.width / 256
    full = im.crop([round(v * k) for v in (126, 52, 236, 158)]).resize((180, 173), Image.LANCZOS)
    body = full.copy(); p = body.load()
    for y in range(body.height):
        for x in range(body.width):
            r, g, b, a = p[x, y]
            if a: p[x, y] = (round(r * DIM), round(g * DIM), round(b * DIM), round(a * metal(r / 255, g / 255, b / 255)))
    full.save(f'{site}/atom-head-c.webp', 'WEBP', quality=90, method=6); body.save(f'{site}/atom-head-b.webp', 'WEBP', quality=88, method=6)

UPD_OLD = '''    for (var k in APPS) {
      try {
        var res = await fetch(APPS[k] + '?fresh=' + Date.now(), { cache: 'no-store' });
        if (!res.ok) { err = true; continue; }'''
UPD_NEW = '''    // version.json is tiny; a whole page is only downloaded when its version looks different
    var vs = null; try { var vr = await fetch('/version.json?fresh=' + Date.now(), { cache: 'no-store' }); if (vr.ok) vs = await vr.json(); } catch (e) {}
    for (var k in APPS) {
      try {
        var mine = k === ME ? BUILD : got(k), seen = vs && vs[k]; if (!mine) continue;
        if (seen && (seen === mine || got('no:' + k) === seen + '|' + mine)) continue;
        if (!vs && !loud) { err = true; continue; }
        var res = await fetch(APPS[k] + '?fresh=' + Date.now(), { cache: 'no-store' });
        if (!res.ok) { err = true; continue; }'''
UPD_A = "if (have && b !== have) { stale[k] = b; any = true; }"
UPD_B = "if (have && b !== have) { stale[k] = b; any = true; } else if (seen) rec('no:' + k, seen + '|' + mine);"
UPD_C = "if (w && k === 'read') await new Promise(function (ok) { var ch = new MessageChannel(), t = setTimeout(ok, 10000);"
UPD_D = "if (w) await new Promise(function (ok) { var ch = new MessageChannel(), t = setTimeout(ok, k === 'read' ? 10000 : 6000);"
UPD_E = "  setTimeout(function () { check(false); }, 4000);\n"
UPD_F = "  if (ME !== 'read' && 'serviceWorker' in navigator) navigator.serviceWorker.addEventListener('message', function (e) { if (e.data && e.data.type === 'atom-update') { stale[ME] = 'new'; show(); } });\n" + UPD_E

def common(t, app, gear, locker):
    blk = '<!--ATOM-GEAR--><script>' + gear + '</script><!--/ATOM-GEAR-->'
    if '<!--ATOM-GEAR-->' in t: t = re.sub(r'<!--ATOM-GEAR-->.*?<!--/ATOM-GEAR-->', lambda _: blk, t, flags=re.S)
    else: t = t.replace('</head>', blk + '</head>', 1)
    t = t.replace("var K = 'atom:fly3'", "var K = 'atom:fly4'")
    if "var K = 'atom:fly2'" in t: t = t.replace("var K = 'atom:fly2'", "var K = 'atom:fly4'").replace("localStorage.removeItem('atom:fly');", "localStorage.removeItem('atom:fly'); localStorage.removeItem('atom:fly2');")
    # title lettering is measured a few at a time, so long title lists don't freeze
    a = 'root.querySelectorAll(".xth .mttl:not([data-pl]), .xth .ttl:not([data-pl])").forEach(el => {'
    if a in t: t = t.replace(a, 'const end = performance.now() + 7;\n    root.querySelectorAll(".xth .mttl:not([data-pl]), .xth .ttl:not([data-pl])").forEach(el => {\n      if (performance.now() > end) { if (!q) q = requestAnimationFrame(run); return; }') if 'const end = performance.now() + 7;' not in t else t
    t = rep(t, "var k = key(); if (k === null || !src || busy === src) return; busy = src;", "var k = key(); if (k === null || !src || busy === src || get()) return; busy = src;   // already saved for this outfit", app + ' fly')
    n = t.count(UPD_OLD) or 1
    t = rep(t, UPD_OLD, UPD_NEW, app + ' update check', n); t = rep(t, UPD_A, UPD_B, app + ' update same', n); t = rep(t, UPD_C, UPD_D, app + ' update apply', n); t = rep(t, UPD_E, UPD_F, app + ' update message', n)
    if 'function peek()' not in t and locker:
        a = t.index('/* Atom Locker'); b = t.index('</script>', a); t = t[:a] + locker + t[b:]
    return t

def math(t):
    t = rep(t, "if(w.dataset.tf!==tf||t.dataset.fx!==cid)", "if((w.dataset.tf||'')!==tf||t.dataset.fx!==cid)", 'math title loop')
    t = rep(t, "im.dataset.m='1';const src=dressSrc(big?hat:null,ac,big?fa:null,big?ne:null);if(im.getAttribute('src')!==src)im.src=src;\n      im.classList.add('atall');im.classList.toggle('rb',ac==='ac_rainbow');",
               "if(!mine)im.dataset.m='1';const src=dressSrc(big?hat:null,ac,big?fa:null,big?ne:null);if(im.getAttribute('src')!==src)im.src=src;\n      const rb=ac==='ac_rainbow';if(!im.classList.contains('atall'))im.classList.add('atall');if(im.classList.contains('rb')!==rb)im.classList.toggle('rb',rb);", 'math dress loop')
    t = rep(t, "return g?`<g transform=\"${txOf(k,g)}\">${g[2]}</g>`:''}", "return g?AtomGear.art(k.slice(1),id,txOf(k,g),g[2]):''}", 'math gear art')
    t = rep(t, "(hat&&HAT_ART[hat]?`<g transform=\"${HAT_XF}\">${HAT_ART[hat]()}</g>`:'')", "(hat&&HAT_ART[hat]?AtomGear.art('hat',hat,HAT_XF,HAT_ART[hat]()):'')", 'math hat art')
    t = rep(t, "layer=`<g transform=\"${HAT_XF}\">${HAT_ART[id]()}</g>`", "layer=AtomGear.art('hat',id,HAT_XF,HAT_ART[id]())", 'math hat tile art')
    t = rep(t, "<defs>${defs}</defs>${atom}${layers}</svg>`", "<defs>${defs}${AtomGear.defs}</defs><g${AtomGear.clip(hat)}>${atom}</g>${layers}</svg>`", 'math antenna')
    # tiles: one shared picture of Atom, drawn inline
    a = t.find("    const hm=(window.AtomTint&&AtomTint.get(''))||MASCOT;"); b = t.find('\n  }', a)
    if a > 0: t = t[:a] + "    return thumbCache[key]=`<svg class=\"agth\" viewBox=\"${vb}\" width=\"56\" height=\"54\" aria-hidden=\"true\"><g${cat==='hat'?AtomGear.clip(id):''}><image href=\"/atom-rocket.webp\" width=\"256\" height=\"246\"/></g>${layer}</svg>`;" + t[b:]
    elif 'class="agth"' not in t: BAD.append('math tiles')
    t = rep(t, "return `<span class=\"sw hsw\"><img src=\"${thumbSrc(cat,it[0])}\" width=\"56\" height=\"54\" alt=\"\"></span>`}", "AtomGear.mount(RA.defs);return `<span class=\"sw hsw\">${thumbSrc(cat,it[0])}</span>`}", 'math tile use')
    t = re.sub(r"if\(cat==='atomc'\)return `<span class=\"sw hsw\"><img src=\"\$\{dressSrc\(null,it\[0\]\)[^`]*`;", lambda _: "if(cat==='atomc'){const q=ACOL[it[0]]||{};return `<span class=\"sw hsw\">${AtomGear.head((q.gray?'grayscale(1)':'sepia(1)')+(q.sat?` saturate(${q.sat})`:'')+(q.hue?` hue-rotate(${q.hue}deg)`:'')+(q.bri?` brightness(${q.bri})`:'')+(q.con?` contrast(${q.con})`:'')+(q.glow?` drop-shadow(0 0 5px ${q.glow})`:''))}</span>`}", t, count=1)
    if 'AtomGear.head(' not in t.split('<!--/ATOM-GEAR-->')[1]: BAD.append('math color tiles')
    t = rep(t, '.hsw img{display:block}', '.hsw img,.hsw svg.agth{display:block}.rwsheet .xth .sw.hsw svg.agth{width:74px;height:70px}', 'math tile size')
    return t

def read(t):
    t = rep(t, 'const bday = !pick.ghat && pick.bday && !noHat && typeof BDAY_HAT !== "undefined" && BDAY_HAT ? `<g transform="${GEAR_T.ghat}">${BDAY_HAT}</g>` : "";', 'const bday = !pick.ghat && pick.bday && !noHat && typeof BDAY_HAT !== "undefined" && BDAY_HAT ? AtomGear.art("hat", "bdayhat", GEAR_T.ghat, BDAY_HAT) : "";', 'read birthday hat')
    t = rep(t, 'return g ? `<g transform="${GEAR_TX[k + ":" + id] || GEAR_T[k]}" filter="url(#gfx)">${g}</g>` : ""; }', 'return g ? AtomGear.art(k.slice(1), id, GEAR_TX[k + ":" + id] || GEAR_T[k], g) : ""; }', 'read gear art')
    t = rep(t, 'function gearLayers(pick, noHat) {', 'const antClip = p => AtomGear.clip(p.ghat || (p.bday ? "bdayhat" : ""));\nfunction gearLayers(pick, noHat) {', 'read clip helper')
    t = rep(t, '<defs>${gearDefs()}</defs><image href="${hi}" xlink:href="${hi}" width="256" height="246"/>${gearLayers(pick)}', '<defs>${gearDefs()}${AtomGear.defs}</defs><g${antClip(pick)}><image href="${hi}" xlink:href="${hi}" width="256" height="246"/></g>${gearLayers(pick)}', 'read dressed')
    t = rep(t, '</filter>` : ""}</defs><image href="${mascotData}" xlink:href="${mascotData}" width="256" height="246"${fl ? \' filter="url(#atint)"\' : ""}/>${gearLayers(pick)}', '</filter>` : ""}${AtomGear.defs}</defs><g${antClip(pick)}><image href="${mascotData}" xlink:href="${mascotData}" width="256" height="246"${fl ? \' filter="url(#atint)"\' : ""}/></g>${gearLayers(pick)}', 'read dressed 2')
    t = rep(t, 'viewBox="0 0 256 246" width="256" height="246"><image href="${mascotData}" xlink:href="${mascotData}" width="256" height="246"/>${gearLayers(pick)}', 'viewBox="0 0 256 246" width="256" height="246"><defs>${AtomGear.defs}</defs><g${antClip(pick)}><image href="${mascotData}" xlink:href="${mascotData}" width="256" height="246"/></g>${gearLayers(pick)}', 'read dressed 3')
    t = rep(t, 'aria-hidden="true"><image href="atom-rocket.png" width="256" height="246"/>${gearLayers(pick)}</svg>`', 'aria-hidden="true"><g${antClip(pick)}><image href="atom-rocket.png" width="256" height="246"/></g>${gearLayers(pick)}</svg>`', 'read tiles')
    t = rep(t, 'function gearThumb(k, id) {', 'function gearThumb(k, id) {\n  AtomGear.mount("");', 'read mount')
    t = rep(t, '<svg viewBox="0 0 256 246" aria-hidden="true"><image href="atom-rocket.png" width="256" height="246"/>', '<svg viewBox="0 0 256 246" aria-hidden="true"><g${(AtomGear.mount(""), AtomGear.clip((typeof GEAR_K !== "undefined" && GEAR_K && gearNow().ghat) || kind))}><image href="atom-rocket.png" width="256" height="246"/></g>', 'read peek')
    t = rep(t, '`<g transform="translate(203.6 82.5) rotate(42) scale(.74)">${hatSvg(kind)}</g>`}', 'AtomGear.art("hat", "peek_" + kind, "translate(203.6 82.5) rotate(42) scale(.74)", hatSvg(kind))}', 'read peek hat')
    t = rep(t, 'else if (kind === "atomc") { const im = document.createElement("img"); im.src = "atom-head.webp"; im.alt = ""; im.style.filter = TINTS[id] || ""; t.append(im); }', 'else if (kind === "atomc") t.innerHTML = AtomGear.head(TINTS[id] || "none");', 'read color tiles')
    return t

def home(t):
    t = rep(t, "return g ? '<g transform=\"' + g[3] + '\" filter=\"url(#gfx)\">' + g[2] + '</g>' : ''; }", "return g ? AtomGear.art(list === H.hat ? 'hat' : list === H.face ? 'face' : 'neck', id, g[3], g[2]) : ''; }", 'home gear art')
    t = rep(t, "document.getElementById('gearDefs').innerHTML = H.defs;", "document.getElementById('gearDefs').innerHTML = H.defs + AtomGear.defs;", 'home defs')
    t = rep(t, "function atomSVG(p, only, vb) {", "function atomSVG(p, only, vb, hat) {", 'home tile args')
    t = rep(t, "(vb ? '<image href=\"' + H.mascot + '\" width=\"256\" height=\"246\"/>' : '')", "(vb ? '<g' + AtomGear.clip(hat) + '><image href=\"' + H.mascot + '\" width=\"256\" height=\"246\"/></g>' : '')", 'home tile clip')
    t = rep(t, "atomSVG({}, gear(H.hat, it.id), VB.hat)", "atomSVG({}, gear(H.hat, it.id), VB.hat, it.id)", 'home hat tile')
    t = rep(t, "return '<img src=\"' + H.mascot + '\" alt=\"\">' + (tint(p.co) ? '<img src=\"atom-rocket-body.webp\" alt=\"\" style=\"filter:' + tint(p.co) + '\">' : '')", "var cut = AtomGear.cut(p.hat); return '<img src=\"' + H.mascot + '\" alt=\"\" style=\"' + cut + '\">' + (tint(p.co) ? '<img src=\"atom-rocket-body.webp\" alt=\"\" style=\"' + cut + ';filter:' + tint(p.co) + '\">' : '')", 'home figure')
    t = rep(t, "return '<img class=\"m\" src=\"atom-head.webp\" alt=\"\" style=\"filter:' + it.css + '\">'; }", "return AtomGear.head(it.css); }", 'home color tiles')
    return t

PRE_OLD = '<link rel="preload" as="image" href="/atom-takeoff.webp">'
PRE = '<link rel="preload" as="image" href="/atom-fly.webp">'      # both are gone: atom-live.js draws his flight now
FLIGHT = ('space-bg.webp', 'scene-mist.webp', 'scene-starfall.webp', 'scene-rider.webp', 'scene-falls.webp')
def scenes(t):        # Autumn Mist, Starfall, Winter Rider, Waterfall: painted scenes in place of the photos that were taken down (scenes3.py)
    for old, k, rgb, a, b in (('bg-autumn', 'mist', '24,14,9', '.36', '.7'), ('bg-starfall', 'starfall', '4,8,20', '.22', '.6'), ('bg-rider', 'rider', '12,18,28', '.5', '.78'), ('bg-falls', 'falls', '8,18,14', '.42', '.74')):
        t = re.sub(r'linear-gradient\(rgba\([^)]*\),rgba\([^)]*\)\),url\("https://learnwithatom\.org/read/' + old + r'\.jpg"\) center/cover', f'linear-gradient(rgba({rgb},{a}),rgba({rgb},{b})),url("/scene-{k}.webp") center 62%/cover', t)
        t = t.replace(f'url("https://learnwithatom.org/read/{old}.jpg") center/cover', f'url("/scene-{k}.webp") center 62%/cover')
    t = t.replace("const photo={mist:'bg-autumn',falls:'bg-falls',starfall:'bg-starfall',rider:'bg-rider'}[k];", "const photo={mist:1,falls:1,starfall:1,rider:1}[k];").replace("url(https://learnwithatom.org/read/${photo}.jpg) center/cover,", "url(/scene-${k}.webp) center 62%/cover,")
    return t
SOON = '''
/* work that must be done before the screen is drawn. If something keeps asking, it waits for the next frame, so it can never freeze the page */
window.atomSoon = function (f) { var S = window.atomSoon; if (!S.n) { S.n = 0; } if (S.n < 12) { S.n++; if (!S.t) { S.t = 1; requestAnimationFrame(function () { S.t = 0; S.n = 0; }); } queueMicrotask(f); } else requestAnimationFrame(f); };
'''
PRIZES = '''/* what a new rank opened, best things first, as pictures you can put on right there */
function prizes(i) {
  const out = [], ord = ["fire", "ghat", "gface", "gneck", "theme", "atomc", "stamp", "cov", "conf", "chime", "stat", "wfx", "pframe", "nflair", "title", "bm", "bar", "plate", "greet"], kinds = ["theme"].concat(XCATS.map(c => c.k)); let more = 0;
  for (let l = Math.max(0, i - 4); l <= i; l++) { kinds.forEach(k => Object.keys(UNLOCK[k] || {}).forEach(id => { if (UNLOCK[k][id] === l && !lockMsg(k, id)) out.push([k, id]); })); ["accent", "font", "pivot", "icon"].forEach(k => { more += Object.values(UNLOCK[k] || {}).filter(v => v === l).length; }); }
  const rk = k => { const j = ord.indexOf(k); return j < 0 ? 99 : j; }; out.sort((a, b) => rk(a[0]) - rk(b[0]));
  const L = out.map(([k, id]) => { const th = k === "theme" ? null : xThumb(k, id), sw = k === "theme" && document.querySelector(`#themeSeg [data-theme="${id}"]`); if (!th && !sw) { more++; return null; }
    const pic = th ? th.outerHTML : (() => { const c = getComputedStyle(sw.querySelector(".sw,i,.th") || sw); return `<span class="awth" style="background:${c.backgroundImage !== "none" ? c.backgroundImage.replace(/"/g, "'") + " center/cover" : c.backgroundColor}"></span>`; })();
    return { kind: k, name: k === "theme" ? themeName(id) : XNAME(k, id), pic, wear() { settings[k] = id; saveSettings(); if (k === "theme") applyTheme(); applyExtras(); return true; } }; }).filter(Boolean);
  L.more = more; return L;
}
'''
MWIN = '''/* ---------- Atom's flight: space for big wins, on the page for small ones ---------- */
(()=>{
  const ok=()=>window.AtomWow&&!S.pref.simple&&st.mode!=='rapid', plainT=x=>String(x).replace(/<[^>]+>/g,'').trim();
  /* what you just won, best things first, as pictures you can put on right there */
  const ORD=['fire','hat','face','neck','theme','atomc','icon','stamp','celeb','sound','ncard','afx','pframe','nflair','title','accent'],ord=c=>{const i=ORD.indexOf(c);return i<0?99:i};
  const prizes=L=>{const P=[];let more=0;(L||[]).forEach(s=>{const p=plainT(s),i=p.indexOf(': '),c=Object.keys(LOCKER).find(k=>LOCKER[k].name===p.slice(0,i)),it=c&&LOCKER[c].items.find(q=>plainT(q[1])===p.slice(i+2)&&unlocked(q));if(it)P.push([c,it]);else more++});
    const o=P.sort((a,b)=>ord(a[0])-ord(b[0])).map(([c,it])=>({kind:c,name:plainT(it[1]),pic:swatch(c,it),wear(){S.look[c]=it[0];save();if(c==='icon'&&window.AtomLocker){AtomLocker.setIcon(it[0]);AtomLocker.applyIcon()}applyLook();return true}}));o.more=more;return o};
  const TIER=['Copper','Bronze','Silver','Gold','Platinum','Emerald','Diamond','Champion'],before=()=>emblem(rpOfIdx(Math.max(0,rankIdx(rpNow())-1)),110);
  /* a whole new rank tier goes to space. Steps inside a tier keep the quick pop-up. */
  const c0=showCeleb;showCeleb=function(){const r=rankInfo(rpNow());if(!ok()||S.master||r.div!=='V'||!ov.hidden)return c0.apply(this,arguments);
    const L=prizes(st.newUnlocks);st.newUnlocks=[];ov.innerHTML='';
    AtomWow.show({kick:'New rank',title:r.full.replace(/ V$/,''),mark:emblem(rpNow(),110),old:before(),big:Math.floor(Math.max(0,TIER.findIndex(t=>r.full.indexOf(t)===0))/2),sub:L.length?'New in your rewards':'',items:L,more:L.more,canvas:true,button:'Continue',alt:L.length&&!['surv','placement','test'].includes(st.mode)?'See rewards':'',
      onshow:()=>{sfx('rank');confetti()},done:a=>{if(a)locker();else{const i=document.getElementById('a1')||document.getElementById('nextBtn');if(i&&!TOUCH)i.focus({preventScroll:true})}}})};
  const t0=testResults;testResults=function(u,r){t0.apply(this,arguments);if(!ok()||!r.passed)return;const L=prizes(r.fresh);
    AtomWow.show({kick:r.pct===1?'Perfect score':'Unit test passed',title:u.name,sub:`${r.right} of ${r.tot} right`,mark:AtomMedal.svg(r.pct===1?'perfect':'test5','Unit '+u.n,r.pct===1?'#d6327f':'#2f6fe0',true,110),count:{to:Math.round(r.pct*100),end:'%'},big:r.pct===1?2:1,items:L,more:L.more,canvas:true,button:'See my results',onshow:()=>{sfx('rank');confetti()}})};
  const m0=showMaster;showMaster=function(){if(!ok())return m0.apply(this,arguments);const go=()=>AtomWow.show({kick:'100% on every unit test',title:'Master of 8th Grade',mark:emblemMaster(110),old:emblem(rpNow(),110),big:3,items:prizes(['Atom boosters: Supernova',...Object.values(LOCKER).flatMap(c=>c.items.filter(i=>i[2]==='Master'&&i[0]!=='nova').map(i=>c.name+': '+i[1]))]),canvas:true,button:'Continue',alt:'See rewards',onshow:()=>{sfx('rank');confetti()},done:a=>{if(a)locker()}});
    if(AtomWow.open){const w=setInterval(()=>{if(!AtomWow.open){clearInterval(w);go()}},300)}else go()};
  /* small wins */
'''
def wow(app, t):      # big wins in space, small wins on the page (atom-wow.js + atom-wow.css)
    t = re.sub(r'<!--ATOM-WOW-->.*?<!--/ATOM-WOW-->\n?', '', t, flags=re.S)
    t = t.replace('</head>', '<!--ATOM-WOW--><style>' + R(f'{KIT}/atom-wow.css') + R(f'{KIT}/atom-tidy.css') + '</style><script>' + R(f'{KIT}/atom-wow.js') + '</script><script>' + R(f'{KIT}/atom-medal.js') + SOON + '</script><!--/ATOM-WOW-->\n</head>', 1)
    if app == 'math':
        a = t.find("/* ---------- Atom's flight: space for big wins"); b = t.find('  /* small wins */\n', a)
        if a < 0 or b < 0: BAD.append('math big wins')
        else: t = t[:a] + MWIN + t[b + len('  /* small wins */\n'):]
        # badges are struck medals (atom-medal.js)
        t = rep(t, "function medal(b,on,size=56){\n", "function medal(b,on,size=56){\n  if(window.AtomMedal)return AtomMedal.svg(b[0],b[3],b[4],on,size);\n", 'math medals')
        t = rep(t, '<span class="bmed">${medal(b,on,44)}</span>', '<span class="bmed">${medal(b,on,60)}</span>', 'math medal size')
        t = rep(t, "Earned ${String(S.badges[b[0]]).replace(/^\\d{4}-/,'')}", "${(d=>isNaN(d)?'Earned':d.toLocaleDateString('en-US',{month:'short',day:'numeric'}))(new Date(S.badges[b[0]]+'T12:00'))}", 'math badge date')
        t = rep(t, '.bmed svg{width:44px;height:44px}', '.bmed svg{width:60px;height:60px}', 'math medal css')
        t = rep(t, '.badge:not(.earned) .bmed{opacity:.45;filter:grayscale(1)}', '', 'math locked medals') if '.badge:not(.earned) .bmed{opacity:.45;filter:grayscale(1)}' in t else t
    if app == 'read':
        t = t.replace('''AtomWow.show({ kick: "You finished it", title: m.title, sub: $("#doneMsg").textContent, button: "See how it went", onshow: () => { confetti(); chime(); }, done: openDone });''', '''AtomWow.show({ kick: "You finished it", title: m.title, sub: $("#doneMsg").textContent, mark: coverEl(m, true), book: true, big: n >= 10 ? 2 : 1, button: "See how it went", canvas: true, onshow: () => { confetti(); chime(); }, done: openDone });''').replace('''AtomWow.show({ kick: "New rank", title: RANKS[rankFam(r.i)][1], mark: emblem(r.i, 110), list: ul, onshow: () => { confetti(); buzz(); chime(); } });''', '''AtomWow.show({ kick: "New rank", title: RANKS[rankFam(r.i)][1], mark: emblem(r.i, 110), old: emblem(Math.max(0, r.i - 1), 110), big: Math.floor(rankFam(r.i) / 2), sub: "New in your rewards", items: prizes(r.i), canvas: true, onshow: () => { confetti(); buzz(); chime(); } });''')
        t = rep(t, '/* rank-up ceremony */\n', PRIZES + '/* rank-up ceremony */\n', 'read prizes') if 'function prizes(' not in t else t
        t = rep(t, 'd.className = "bico"; d.setAttribute("aria-hidden", "true");\n', '''d.className = "bico"; d.setAttribute("aria-hidden", "true");
  if (window.AtomMedal) { const B = BADGES.find(b => b.id === id), g = B ? (B.goal >= 1e6 ? B.goal / 1e6 + "M" : B.goal >= 1000 ? B.goal / 1000 + "k" : String(B.goal)) : "", c = /^str|steady|journal/.test(id) ? "#f08a24" : /^book/.test(id) ? "#2f8cf5" : /^hour/.test(id) ? "#7c4fe0" : weekly ? "#0f9aa8" : "#1f8a4c";
    d.classList.add("amdl"); if (weekly) d.classList.add("on"); d.innerHTML = AtomMedal.svg(weekly ? "wk_" + id : id, g, c, true, 64) + AtomMedal.svg(weekly ? "wk_" + id : id, g, c, false, 64); return d; }
''', 'read medals')
        t = rep(t, 'const ic = el("span", "", got ? "★" : "?"); ic.style.cssText = "font-size:26px;line-height:44px;display:block;text-align:center;" + (got ? "color:var(--accent)" : "");', 'const ic = el("div", "bico amdl"); ic.innerHTML = AtomMedal.svg("s_" + b.id, "", "#d6327f", !!got, 64); if (got) ic.classList.add("on");', 'read secret medals')
        t = rep(t, 'confetti(); $("#doneDlg").showModal();\n', '''const openDone = () => { if (!$("#doneDlg").open) $("#doneDlg").showModal(); };
  if (window.AtomWow && !isAdult() && !isPlain()) AtomWow.show({ kick: "You finished it", title: m.title, sub: $("#doneMsg").textContent, mark: coverEl(m, true), book: true, big: n >= 10 ? 2 : 1, button: "See how it went", canvas: true, onshow: () => { confetti(); chime(); }, done: openDone });
  else { confetti(); openDone(); }
''', 'read finish in space')
        t = rep(t, '  dlg.showModal(); confetti(); buzz(); chime();\n}', '''  if (window.AtomWow) return AtomWow.show({ kick: "New rank", title: RANKS[rankFam(r.i)][1], mark: emblem(r.i, 110), old: emblem(Math.max(0, r.i - 1), 110), big: Math.floor(rankFam(r.i) / 2), sub: "New in your rewards", items: prizes(r.i), canvas: true, onshow: () => { confetti(); buzz(); chime(); } });
  dlg.showModal(); confetti(); buzz(); chime();
}''', 'read rank in space')
    return t

def still(app, t):    # a tap changes the screen at once: nothing blanks out and floats back in
    if app == 'math':
        for x in (r'#app>\*\{animation:rise [^}]*\}\n', r'#app>\*:nth-child\(2\)\{animation-delay[^\n]*\n', r'\.units \.unit\{animation:rise[^}]*\}\n', r'\.units \.unit:nth-child\(2\)\{animation-delay[^\n]*\n', r'\.emblem\{animation:bob [^}]*\}\n'): t = re.sub(x, '', t)
        t = re.sub(r'(\.(?:progress div|ubar b|pbar i)\{[^}]*?);animation:grow [^;}]*', r'\1', t)
    if app == 'read':
        t = re.sub(r'body\[data-screen="library"\] #library>\*[^\n]*animation:rise[^\n]*\n', '', t); t = re.sub(r'body\[data-screen="reader"\] #reader\{animation:fade[^\n]*\n', '', t)
        t = re.sub(r'body\[data-screen\] \.screen>\*:nth-child\([^)]*\)\{animation-delay[^\n]*\n', '', t); t = re.sub(r'#stats\[data-tab\] \.card:not\(\[hidden\]\),#stats\[data-tab\] \.tile\{animation:rise[^\n]*\n', '', t)
        t = t.replace('.bar i{transform-origin:left;animation:grow .8s cubic-bezier(.2,.8,.2,1) both;transition:width .5s ease}', '.bar i{transform-origin:left;transition:width .5s ease}')
    t = t.replace('@keyframes alU{from{transform:translateY(40px);opacity:0}}', '@keyframes alU{from{transform:translateY(110%)}}')
    # sheets rise from the bottom edge, solid, instead of ghosting in over the page
    t = re.sub(r'@keyframes (sheetUp|rwup|up) ?\{ ?from ?\{ ?transform:translateY\((?:36|40|60)px\);? ?opacity:[.\d]+;? ?\}', r'@keyframes \1{from{transform:translateY(100%)}', t)
    return t
FLAME = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12.500 2c.6 3.600 5.500 5.700 5.500 11.300A6 6 0 0 1 12 20a6 6 0 0 1-6-6.400c0-2.900 1.700-4.600 2.700-6.600.5 1.300 1 2 1.900 2.500C10.500 7 11 4.200 12.500 2z" fill="#f08a24"/></svg>'
def tidy(app, t):     # the clean-up pass (2.3): rules are in POLISH.md, looks are in atom-tidy.css
    t = still(app, t)
    t = t.replace('<span class="fl" aria-hidden="true">🔥</span>', '<span class="fl" aria-hidden="true">' + FLAME + '</span>')
    if app == 'math':
        t = rep(t, '<span class="ubadge"><b>${M[1]}</b></span>', '<span class="ubadge"${M[1].length>3?' + "' data-l'" + ':\'\'}><b>${M[1]}</b></span>', 'unit badge fits')
        t = rep(t, 'Mastered · each right answer now earns a little less RP', 'Mastered · a little less RP now', 'mastered chip')
        t = rep(t, ':`<div class="stats"><div class="stat"><b>${st.sess.c}/${st.sess.t}</b>', ':`<div class="stats sp${st.sess.t?\'\':\' z0\'}"><div class="stat"><b>${st.sess.c}/${st.sess.t}</b>', 'no counters at zero')
        t = rep(t, "${rowBtn({icon:AI.book,t:'Save backup'", "${rowBtn({icon:AI.save,t:'Save backup'", 'backup icon')
        t = rep(t, "${rowBtn({icon:AI.book,t:'Restore backup'", "${rowBtn({icon:AI.load,t:'Restore backup'", 'restore icon')
        ic = lambda d: """'<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="%s"/></svg>'""" % d
        t = rep(t, 'const AI={\n', 'const AI={\n  save:' + ic('M12 4v11M7.5 11l4.5 4.5L16.5 11M5 19.5h14') + ',\n  load:' + ic('M12 15.500V4.500M7.500 9L12 4.500 16.500 9M5 19.500h14') + ',\n', 'backup icons')
        t = rep(t, '<span class="fine">${t[1]}</span></button>`)}catch(e){}};', '<span class="fine">${t[1]}</span><span class="go">${ICON.chevL.replace("M15 5l-7 7 7 7","M9 5l7 7-7 7").replace(/stroke-width="3"/,\'stroke-width="2.2"\')}</span></button>`)}catch(e){}};', 'starting check arrow')
        t = rep(t, "if(t)body.scrollTop=t.offsetTop-8}", "if(t)body.scrollTop=t.offsetTop-body.offsetTop-8}", 'reward sheet scroll')
        t = rep(t, "else if(offDay(d))cls+=' off';\n", "else if(offDay(d))cls+=' off';if(k===dayKey(now))cls+=' now';\n", 'calendar today')
        t = rep(t, '<div class="clegend"><span><i class="cd hi"><u>▲</u></i>Above your average</span><span><i class="cd mid"><u>●</u></i>About average</span><span><i class="cd lo"><u>▼</u></i>Below</span></div>', '<div class="clegend"><span>Less</span><span><i class="cd lo"></i><i class="cd mid"></i><i class="cd hi"></i></span><span>More</span></div>', 'calendar key')
        t = rep(t, '.cal .cd.hi{background:#2f6fe0;border-color:#2f6fe0}.cal .cd.mid{background:#2e9d57;border-color:#2e9d57}.cal .cd.lo{background:#f2c230;border-color:#f2c230}\n', '\n', 'old calendar colors') if '.cal .cd.hi{background:#2f6fe0' in t else t
        for k in ('dressQ', 'postQ', 'nhQ'): t = rep(t, k + '=true;requestAnimationFrame(()=>{' + k + '=false;', k + '=true;atomSoon(()=>{' + k + '=false;', 'finish the screen before it shows: ' + k)
        t = re.sub(r'<!--ATOM-TIDY-->.*?<!--/ATOM-TIDY-->\n?', '', t, flags=re.S); k = t.index('<!--ATOM-SHELL-->') if '<!--ATOM-SHELL-->' in t else t.rindex('</body>')
        t = t[:k] + '<!--ATOM-TIDY--><script>' + R(f'{KIT}/math-tidy.js') + '</script><!--/ATOM-TIDY-->\n' + t[k:]
        a = t.find("ac.insertAdjacentHTML('beforebegin',`<div class=\"gapoffer\">")
        if a > 0:
            b = t.index('</div>`)', a) + 8
            t = t[:a] + "fb.insertAdjacentHTML('afterend',`<button class=\"gapoffer\" data-act=\"gapgo\" data-id=\"${id}\"><span><b>Keep missing this one?</b> Find out why</span><svg viewBox=\"0 0 24 24\" width=\"18\" height=\"18\" aria-hidden=\"true\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2.2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M9 5l7 7-7 7\"/></svg></button>`)" + t[b:]
        elif 'Keep missing this one?' not in t: BAD.append('gap offer')
        t = rep(t, ' topics mastered · 8 of your last 10 right masters a topic</span>', ' topics mastered</span>', 'short unit line')
        t = rep(t, '${goalRight(id)}/${goalOf(id)[0]} in last ${Math.min(t.recent.length,goalOf(id)[1])||goalOf(id)[1]}</span>', '${goalRight(id)} of ${goalOf(id)[0]} right</span>', 'topic count')
    if app == 'read':
        t = rep(t, '.slice(0, 2).map(w => w[0]).join("").toUpperCase();\n  }\n  if (m.done)', '.slice(0, 2).map(w => w[0]).join("").toUpperCase();\n    const ini = el("span", "cvi", d.textContent), tx = el("span", "cvt"); tx.append(el("b", "", m.title || "Untitled"), el("small", "", m.author || "")); d.replaceChildren(ini, tx);\n  }\n  if (m.done)', 'title covers')
        t = rep(t, 'b.style.setProperty("--tx", band.k === "lo" ? "#1d1b18" : band.p >= 55 ? "#fff" : "var(--ink)"); b.dataset.m = band.m; }', 'b.style.setProperty("--tx", band.k === "hi" ? "color-mix(in srgb,#fff 92%,var(--accent))" : "var(--ink)"); }', 'calendar shades')
        t = rep(t, '[["lo", "▼ Less than average"], ["mid", "● About average"], ["hi", "▲ More than average"]]', '[["lo", "Less"], ["mid", "Average"], ["hi", "More"]]', 'calendar key')
        t = rep(t, 'body.xg #rwQuests,body.xg #boxTile,body.xg #funTiles,body.xg #rewards>.xlab{display:none!important}', 'body.xg #rwQuests,body.xg #boxTile,body.xg #funTiles,body.xg #rewards>.xlab{opacity:.32!important;pointer-events:none}', 'page stays behind the reward sheet')
        t = rep(t, 'body.xg #nextCard,body.xg #xTiles,body.xg #rewardsCard,body.xg #evBadgesCard{display:none}', 'body.xg #nextCard,body.xg #xTiles,body.xg #rewardsCard,body.xg #evBadgesCard{opacity:.32!important;pointer-events:none}', 'page stays behind the reward sheet 2')
        wic = lambda *d: '<div class="wic" aria-hidden="true">' + ''.join('<i><svg viewBox="0 0 24 24"><path d="' + x + '"/></svg></i>' for x in d) + '</div>'
        t = rep(t, '<div class="wdemo small" aria-hidden="true">📚 📄 🌐</div>', wic('M12 6.500C10 5 7 4.500 3.500 4.500v14C7 18.500 10 19 12 20.500c2-1.500 5-2 8.500-2v-14C17 4.500 14 5 12 6.500zM12 6.500v14', 'M6 3.500h8l4.500 4.500v12.500H6zM14 3.500V8h4.500M9 12.500h6M9 16h6', 'M12 3.500a8.500 8.500 0 1 0 0 17 8.500 8.500 0 0 0 0-17zM3.500 12h17M12 3.500c5 5 5 12 0 17M12 3.500c-5 5-5 12 0 17'), 'welcome icons 1')
        t = rep(t, '<div class="wdemo small" aria-hidden="true">🔥 🏅 \u2b50</div>', wic('M12.500 2.500c.6 3.600 5.500 5.700 5.500 11.300A6 6 0 0 1 12 20.500a6 6 0 0 1-6-6.400c0-2.900 1.700-4.600 2.700-6.600.5 1.300 1 2 1.900 2.500 0-2.500.4-5.500 1.900-7.500z', 'M12 8.500a6 6 0 1 0 0 12 6 6 0 0 0 0-12zM9 9.200L6 3.500M15 9.200l3-5.700M9.500 3.500l2.500 5 2.500-5', 'M12 3.500l2.600 5.500 6 .8-4.400 4.200 1.100 6L12 17.100 6.700 20l1.100-6L3.400 9.800l6-.8z'), 'welcome icons 2')
        t = rep(t, 'aria-label="Add something to read"><span>What do you want to do?</span>', 'aria-label="Add something to read"><span>Add something to read</span>', 'add button')
    return t

def loader(app, t):   # the loading screen: Atom takes off (atom-load.html, drawn by atom-live.js)
    t = re.sub(r'<!--ATOM-LOAD-->.*?<!--/ATOM-LOAD-->\n?', '', t, flags=re.S)
    if app == 'home':
        t = re.sub(r'<style>\s*#hsplash\{.*?</style>\s*<div id="hsplash".*?</div>\s*<script>.*?</script>\n?', '', t, count=1, flags=re.S)
        a = t.find("  { var hs = document.getElementById('hsplash')"); b = t.find('  function preview()', a)
        if a > 0: t = t[:a] + t[b:]
    if app == 'read':
        t = re.sub(r'<div id="splash".*?</div><script>try\{AtomFly\.use\(document\.querySelector\("#splash img"\)\)\}catch\(e\)\{\}</script>\n?', '', t, count=1, flags=re.S)
        t = re.sub(r'/\* splash \*/\n#splash\{.*?(?=\.splashname\{)', '/* splash */\n', t, count=1, flags=re.S)
        t = re.sub(r'/\* loading screen: Atom flies in.*?\}\)\(\);\n', '', t, count=1, flags=re.S)
    if app == 'math': t = re.sub(r'function flyIn\(\)\{if\(!flyMs\)return;.*?\n', 'function flyIn(){}   // the take-off loader at the top of the page does this now\n', t, count=1)
    i, bg, ink, dot = {'home': ('hsplash', 'var(--bg)', 'var(--ink)', 'var(--accent)'), 'read': ('splash', 'var(--bg)', 'var(--ink)', 'var(--accent)'), 'math': ('splash', 'var(--paper)', 'var(--ink)', 'var(--accent)')}[app]
    h = R(f'{KIT}/atom-load.html').strip().replace('__ID__', i).replace('__BG__', bg).replace('__INK__', ink).replace('__DOT__', dot).replace('__APP__', app)
    m = re.search(r'<body[^>]*>\n?', t); t = t[:m.end()] + h + '\n' + t[m.end():]
    pre = "<script>try{document.documentElement.style.background=localStorage.getItem('atom:load:" + app + "').split('|')[0]}catch(e){}</script>"
    t = t.replace(PRE, '').replace(PRE_OLD, ''); t = re.sub(r"<script>try\{document\.documentElement\.style\.background=localStorage.*?</script>", '', t)
    t = re.sub(r'(<meta charset[^>]*>)', lambda x: x[1] + pre, t, count=1, flags=re.I)
    return t

def alive(app, t):    # Atom is alive: atom-live.js draws him, atom-places.js says where. Nothing slides him up and down like a sticker any more
    t = re.sub(r'<!--ATOM-LIVE-->.*?<!--/ATOM-LIVE-->\n?', '', t, flags=re.S); t = re.sub(r'<!--ATOM-PLACES-->.*?<!--/ATOM-PLACES-->\n?', '', t, flags=re.S)
    k = t.index('<!--ATOM-WOW-->'); t = t[:k] + '<!--ATOM-LIVE--><style>' + R(f'{KIT}/atom-live.css') + '</style><script>' + R(f'{KIT}/atom-live.js') + '</script><!--/ATOM-LIVE-->\n' + t[k:]
    if app == 'read':   # Reading keeps its parts to itself, so this goes inside its own script
        t = re.sub(r'/\*ATOM-PLACES\*/.*?/\*END-ATOM-PLACES\*/\n?', '', t, flags=re.S); k = t.rindex('/* updates: compare this page')
        t = t[:k] + '/*ATOM-PLACES*/' + R(f'{KIT}/atom-places.js').replace('__APP__', app) + '/*END-ATOM-PLACES*/\n' + t[k:]
    k = t.index('<!--ATOM-SHELL-->') if '<!--ATOM-SHELL-->' in t else t.rindex('</body>')
    if app != 'read': t = t[:k] + '<!--ATOM-PLACES--><script>' + R(f'{KIT}/atom-places.js').replace('__APP__', app) + '</script><!--/ATOM-PLACES-->\n' + t[k:]
    if app == 'math':
        for x in (r';animation:(?:botb|flt) [^;}]*', r'@keyframes (?:botb|flt|hop|zz)\{(?:[^{}]*\{[^}]*\})*\}\n?', r'\.(?:peek|logo)\.mood-\w+ [^{]*\{[^}]*\}\n?', r'\.peek\.hop img\{[^}]*\}\n?', r'\.(?:peek|logo) \.zz\{[^}]*\}\n?', r'@media \(prefers-reduced-motion:reduce\)\{\.ovbot\{animation:none\}\}\n'): t = re.sub(x, '', t)
        t = t.replace("""${moodOf()==='sleepy'?'<span class="zz" aria-hidden="true">z</span>':''}""", '').replace("""if(m==='sleepy')lg.insertAdjacentHTML('beforeend','<span class="zz" aria-hidden="true">z</span>')""", '')
        t = rep(t, "<h2>${G?G.name:'Collections'}</h2><button class", "<h2>${G?G.name:'Collections'}</h2>${G&&G.name==='Atom'?'<span class=\"shat\"></span>':''}<button class", 'math sheet shows him')
        if re.search(r'animation:(botb|flt|hop|zz)\b', t): BAD.append('math still bobs him')
    if app == 'read':
        t = rep(t, "transform:translateY(135%);visibility:hidden;pointer-events:none;transition:transform .55s cubic-bezier(.2,1.25,.4,1),visibility 0s .55s;", "visibility:hidden;pointer-events:none;", 'read corner visitor')
        t = rep(t, ".peek.on{transform:none;visibility:visible;pointer-events:auto;transition:transform .55s cubic-bezier(.2,1.25,.4,1),visibility 0s}", ".peek.on{visibility:visible;pointer-events:auto}", 'read corner visitor on')
        for x in (r'\.peek\.on svg\{animation:pkwig[^}]*\}\n', r'\.peek\.hop svg\{animation:pkhop[^}]*\}\n', r'@keyframes pk(?:wig|hop)\{(?:[^{}]*\{[^}]*\})*\}\n', r'\.wxatom\{animation:wxfl[^}]*\}@keyframes wxfl\{50%\{[^}]*\}\}'): t = re.sub(x, '', t)
        a = t.find('  s.textContent = "@keyframes atomBob'); b = t.find('  document.head.append(s);', a)
        if a > 0: t = t[:a] + '  s.textContent = "";   // his mood is acted out by atom-live.js\n' + t[b:]
        a = t.find('      if (m === "sleepy") document.querySelectorAll("#library img.mascot").forEach(im => {'); b = t.find('\n', a)
        if a > 0: t = t[:a] + t[b + 1:]
        t = rep(t, 'const s = calmBreath(e())[1]; if (s !== said)', 'const cb = calmBreath(e()), s = cb[1]; window.__calmB = cb[0]; if (s !== said)', 'read breathing')
        t = rep(t, '  if (node && node.animate && !settings.motion) node.animate([{ transform: "translateY(0)" }, { transform: "translateY(-10px) rotate(-4deg)" }, { transform: "translateY(0)" }], { duration: 380, easing: "ease-out" });\n', '', 'read tap hop') if 'node.animate([{ transform: "translateY(0)" }' in t else t
        if re.search(r'animation:\s*(atomBob|pkwig|pkhop|wxfl|atomZz)\b', t): BAD.append('reading still bobs him')
    if app == 'home':
        t = rep(t, "left:3.6%; top:11.5%; width:92.8%; height:83.1%; animation:bob 3s ease-in-out infinite; }", "left:3.6%; top:11.5%; width:92.8%; height:83.1%; }", 'home welcome bob')
        t = t.replace("  @keyframes bob { 50% { transform:translateY(-6px); } }\n", '').replace("  @media (prefers-reduced-motion:reduce) { .wbox .wfig img { animation:none; } }\n", '').replace('#gaFig img{animation:none!important}', '')
        t = rep(t, "  function preview() {\n    var p = L.profile();\n    $('pvAtom').innerHTML = figure(p);", "  /* the still picture goes in once; the living Atom on top of it changes his own clothes */\n  function fig(el, p) { var h = figure(p); if (el.figNow === h) return; el.figNow = h; var c = el.querySelector(':scope>.atl'); el.innerHTML = h; if (c) el.appendChild(c); }\n  function preview() {\n    var p = L.profile();\n    fig($('pvAtom'), p);", 'home figure keeps him')
        t = rep(t, "sheet.querySelector('.mini').innerHTML = figure(p);", "fig(sheet.querySelector('.mini'), p);", 'home small figure keeps him')
        t = rep(t, "if (f) $('gaFig').innerHTML = f.innerHTML;", "if (f) $('gaFig').innerHTML = f.figNow || '';", 'home grade figure')
        if re.search(r'animation:\s*bob\b', t): BAD.append('home still bobs him')
    return t

def boost(app, t):    # Boosters: rewards that change his fire (atom-boost.js has the lists, atom-live.js draws them)
    AB = json.loads(__import__('subprocess').run(['node', '-e', "global.window=global;require('vm').runInThisContext(require('fs').readFileSync(process.argv[1],'utf8'));const B=AtomBoost;console.log(JSON.stringify({read:B.of('read').map(b=>'j~'+b[0]),math:B.of('math').map(b=>'j~'+b[0])}))", f'{KIT}/atom-boost.js'], capture_output=True, text=True, check=True).stdout)
    t = re.sub(r'<!--ATOM-BOOST-->.*?<!--/ATOM-BOOST-->\n?', '', t, flags=re.S); k = t.index('<!--/ATOM-LIVE-->') + len('<!--/ATOM-LIVE-->\n'); t = t[:k] + '<!--ATOM-BOOST--><script>' + R(f'{KIT}/atom-boost.js') + '</script><!--/ATOM-BOOST-->\n' + t[k:]
    # the locker shared by all three pages: new keys only ever go on the end
    m = re.search(r'var KEYS = (\{.*?\});', t); K = json.loads(m[1]); add = {a: [x for x in AB[a] if x not in K[a]] for a in ('read', 'math')}
    if any(add.values()):
        for a in add: K[a] += add[a]
        t = t[:m.start(1)] + json.dumps(K, separators=(',', ':'), ensure_ascii=False) + t[m.end(1):]
    t = rep(t, "'nk', 'co', 'tl', 'nf', 'pf', 'sm', 'tf', 'ce'", "'nk', 'bo', 'co', 'tl', 'nf', 'pf', 'sm', 'tf', 'ce'", app + ' booster in what you wear')
    if app == 'math':
        t = rep(t, " {lvl:100,cat:'celeb',pre:'cf_g'", " {lvl:94,cat:'fire',pre:'bos',nm:i=>AtomBoost.sea.math[i][1]},\n {lvl:100,cat:'celeb',pre:'cf_g'", 'math season booster')
        t = rep(t, "/* season track items */\nfor(const it of SEA_ITEMS)", "LOCKER.fire={name:'Atom boosters',items:[['none','Classic fire',null]]};addItems('fire',AtomBoost.math.map(b=>b.slice()));\n/* season track items */\nfor(const it of SEA_ITEMS)", 'math boosters')
        t = rep(t, "const LEDGER_CATS=['theme','accent','title','celeb','scene','hat','atomc',", "const LEDGER_CATS=['theme','accent','title','celeb','scene','hat','fire','atomc',", 'math booster ledger')
        t = rep(t, "CAT_LABEL.face='Atom glasses';CAT_LABEL.neck='Atom neckwear';", "CAT_LABEL.face='Atom glasses';CAT_LABEL.neck='Atom neckwear';CAT_LABEL.fire='Atom booster';REW_CATS.push(['fire','Atom boosters','Change his fire']);\n  { const s0=swatch;swatch=function(cat,it){return cat==='fire'?`<span class=\"sw hsw\">${AtomBoost.tile(it[0])}</span>`:s0(cat,it)} }", 'math booster tiles')
        t = rep(t, "sub:'Hats, glasses, neckwear, colors',ic:'atom',cats:['hat','face','neck','atomc']", "sub:'Hats, glasses, boosters, colors',ic:'atom',cats:['hat','face','neck','fire','atomc']", 'math booster group')
        t = rep(t, "neck:'Neckwear',atomc:'Atom color',s", "neck:'Neckwear',fire:'Booster',atomc:'Atom color',s", 'math booster label')
        t = rep(t, "['theme','accent','title','celeb','hat','face','neck','atomc','stamp'", "['theme','accent','title','celeb','hat','face','neck','fire','atomc','stamp'", 'math booster card')
        t = rep(t, "  const RST={};LK.stamp.forEach(", "  AtomBoost.of('read').forEach(b=>add('fire',b[0],b[1],0,'j~'+b[0]));\n  const RST={};LK.stamp.forEach(", 'math has reading boosters')
        t = rep(t, "const KC={atomc:'a',nflair:'y',pframe:'p',stamp:'s',accent:'k'};\n  const ORIG={};\n  ['atomc',", "const KC={atomc:'a',nflair:'y',pframe:'p',stamp:'s',accent:'k',fire:'j'};\n  const ORIG={};\n  ['fire','atomc',", 'math booster keys')
        t = rep(t, "function publishLook(){if(S.teacher)return;const ks=[];\n    ['atomc',", "function publishLook(){if(S.teacher)return;const ks=[];\n    ['fire','atomc',", 'math shares boosters')
        t = rep(t, "const FIELDS={hat:'hat',face:'fc',neck:'nk',atomc:'co',", "const FIELDS={hat:'hat',face:'fc',neck:'nk',fire:'bo',atomc:'co',", 'math wears boosters')
        t = t.replace("Beat ${m[1]===1?'a weekly boss'", "Beat ${+m[1]===1?'a weekly boss'").replace("Finish ${m[1]===1?'a Do-Now'", "Finish ${+m[1]===1?'a Do-Now'")
        t = rep(t, "if (it[0] === 'none' && cat !== 'theme' &&", "if (it[0] === 'none' && cat !== 'fire' && cat !== 'theme' &&", 'math classic fire')
    if app == 'read':
        t = rep(t, 'c.k === "chime" ? "Off" : "None"', 'c.k === "chime" ? "Off" : c.k === "fire" ? "Classic fire" : "None"', 'reading classic fire')
        t = rep(t, 'const nt = el("span", "xth xnone"); nt.innerHTML = \'<svg', 'const nt = el("span", "xth xnone"); nt.innerHTML = c.k === "fire" ? AtomBoost.tile("") : \'<svg', 'reading classic fire tile')
        a = 'const ids = [0, 1, 2, 3].map(i => "saC" + i); S_ITEMS.push(["atomc", 58, ids]);'
        t = re.sub(r'  /\*BOOST-READ\*/.*?/\*END-BOOST-READ\*/\n', '', t, flags=re.S)
        t = rep(t, '  ' + a, """  /*BOOST-READ*/
  { const BT = { books: n => (stats.finished || 0) >= n, streak: n => metrics().streak >= n };
    XCATS.splice(XCATS.findIndex(x => x.k === "atomc"), 0, { k: "fire", label: "Booster", opts: AtomBoost.of("read").map(b => [b[0], b[1]]) }); UNLOCK.fire = {}; EXTRA_SPECIAL.fire = {};
    AtomBoost.read.forEach(b => { if (typeof b[2] === "number") UNLOCK.fire[b[0]] = b[2]; else EXTRA_SPECIAL.fire[b[0]] = { desc: b[2], test: () => BT[b[3]](b[4]) }; });
    S_ITEMS.push(["fire", 80, AtomBoost.sea.read.map(b => b[0])]); AtomBoost.sea.read.forEach((b, i) => { S_NAMES[b[0]] = b[1]; EXTRA_SPECIAL.fire[b[0]] = { desc: `Reach level 80 of a ${SEASON_NAMES[i]} season pass (${SZ[i].months})`, test: () => seasonBest(i) >= 80 }; });
    SKIND.fire = "booster"; const g = XGROUPS.find(x => x.id === "gear"); if (g) { g.keys.splice(g.keys.indexOf("atomc"), 0, "fire"); g.sub = "Hats, glasses, boosters, colors"; } }
  /*END-BOOST-READ*/
  """ + a, 'reading boosters')
        t = rep(t, 'gneck: "Atom neck" };', 'gneck: "Atom neck", fire: "Atom booster" };', 'reading season booster name')
        t = rep(t, '  const MST = {};\n  LK.stamp.forEach(', '  AtomBoost.of("math").forEach(b => { X("fire").opts.push(["m_" + b[0], b[1]]); special("fire", "m_" + b[0], 0, "j~" + b[0]); });\n  const MST = {};\n  LK.stamp.forEach(', 'reading has math boosters')
        t = rep(t, 'const KC = { atomc: "a", nflair: "y", pframe: "p", stamp: "s", accent: "k" };', 'const KC = { atomc: "a", nflair: "y", pframe: "p", stamp: "s", accent: "k", fire: "j" };', 'reading booster keys')
        t = rep(t, '    ["atomc", "nflair", "pframe", "stamp"].forEach(k => X(k).opts', '    ["fire", "atomc", "nflair", "pframe", "stamp"].forEach(k => X(k).opts', 'reading shares boosters')
        t = rep(t, 'const FIELDS = { ghat: "hat", gface: "fc", gneck: "nk", atomc: "co",', 'const FIELDS = { ghat: "hat", gface: "fc", gneck: "nk", fire: "bo", atomc: "co",', 'reading wears boosters')
        t = rep(t, '    else if (kind === "atomc") t.innerHTML = AtomGear.head(TINTS[id] || "none");', '    else if (kind === "fire") t.innerHTML = AtomBoost.tile(id);\n    else if (kind === "atomc") t.innerHTML = AtomGear.head(TINTS[id] || "none");', 'reading booster tiles')
        t = rep(t, 'if (["bd", "wfx", "atomc", "plate", "bm"].includes(kind)', 'if (["bd", "wfx", "fire", "atomc", "plate", "bm"].includes(kind)', 'reading booster tiles 2')
    if app == 'home':
        t = rep(t, "    co: { label: 'Atom color', none: 1,", "    bo: { label: 'Booster', none: 1, items: function () { return AtomBoost.home().map(function (b) { return { id: b[0], name: b[1], keys: b[2], free: b[3] }; }); }, thumb: function (it) { return AtomBoost.tile(it.id); } },\n    co: { label: 'Atom color', none: 1,", 'home boosters')
        t = rep(t, "(it.none ? '<span class=\"none\">None</span>' : S.thumb(it))", "(it.none ? (f === 'bo' ? AtomBoost.tile('') : '<span class=\"none\">None</span>') : S.thumb(it))", 'home classic fire')
        t = rep(t, "(S.noname && !it.none ? '' : '<span>' + esc(it.name) + '</span>')", "(S.noname && !it.none ? '' : '<span>' + esc(it.none && f === 'bo' ? 'Classic fire' : it.name) + '</span>')", 'home classic fire name')
        t = rep(t, "atom: { name: 'Atom', secs: ['hat', 'fc', 'nk', 'co'] }", "atom: { name: 'Atom', secs: ['hat', 'fc', 'nk', 'bo', 'co'] }", 'home booster group')
        t = rep(t, "nk: ['gneck', 'neck'], co: ['atomc', 'atomc'],", "nk: ['gneck', 'neck'], bo: ['fire', 'fire'], co: ['atomc', 'atomc'],", 'home booster rarity')
        t = rep(t, "p.nk || '', p.co || ''].join('|')", "p.nk || '', p.co || '', p.bo || ''].join('|')", 'home booster change')
    return t

def worlds(app, t):   # every unit is a place built out of its math (worlds-scene.js draws them, worlds.js has the screens). Math only for now
    t = re.sub(r'<!--ATOM-WORLDS-->.*?<!--/ATOM-WORLDS-->\n?', '', t, flags=re.S)
    if app != 'math': return t
    t = rep(t, 'window.__rw={openSheet,closeSheet};', 'window.__rw={openSheet,closeSheet,gridHTML,tryOn,endTry,seenAdd,newIn,GROUPS};', 'locker doors') if 'gridHTML,tryOn,endTry' not in t else t
    t = re.sub(r"const WHATS_VER='20\d\d-\d\d-\d\d[a-z]?'", "const WHATS_VER='2027-01-01a'", t)
    t = t.replace("'Passed '+Math.round(t.best||0)+'%'", "'Passed '+Math.round((t.best||0)*100)+'%'")   # the report said 1% for a perfect test
    k = t.rindex('</body>')
    return t[:k] + '<!--ATOM-WORLDS--><style>' + R(f'{KIT}/worlds.css') + R(f'{KIT}/worlds-rest.css') + '</style><script>' + R(f'{KIT}/worlds-scene.js') + R(f'{KIT}/worlds-icons.js') + '</script><script>' + R(f'{KIT}/worlds.js') + '</script><!--/ATOM-WORLDS-->\n' + t[k:]

def typeface(t):   # Reading's own rules name Georgia and system-ui in a hundred places. This says the same rules again with the app's typeface, and leaves the words you read alone
    css = ''.join(re.findall(r'<style[^>]*>(.*?)</style>', t, re.S)); out, seen = [], set()
    leave = re.compile(r':root|passage|stage|\.word|data-stat|data-cov|data-pframe|\.tnf|\.ttx|\.t(?:gr|kf|st|pill)|rint|wdemo|\.sw\b|tvbody|textarea|wfxs|chcard b|defBody ol|cover|cvt|splash|xth|\.nm\b|\.tl\b|who2|nmc|afx')
    for m in re.finditer(r'([^{}@]+)\{([^{}]*)\}', re.sub(r'/\*.*?\*/', '', css, flags=re.S)):
        f = re.search(r'(?:^|;)\s*font(?:-family)?:([^;]*)', m[2]); sel = m[1].strip()
        if not f or not re.search(r'Georgia|system-ui', f[1]) or 'var(' in f[1] or leave.search(sel) or not sel: continue
        d = 'display' if 'Georgia' in f[1] else 'body'
        for x in re.split(r',(?![^(]*\))', sel):
            x = x.strip()
            if (x, d) in seen or not x: continue
            seen.add((x, d)); out.append((d, x))
    f = lambda x: 'html.wpages ' + (x if not x.startswith('body') else x)
    return ''.join('%s{font-family:var(--%s)%s}' % (','.join(f(x) for d, x in out if d == k), k, ';font-weight:900;letter-spacing:-.01em' if k == 'display' else '') for k in ('body', 'display'))

def std8(app, t):
    """Atom Math: the grade 8 standards pack (new problem kinds, Select all, the Practice Test). Goes right after the LINES block."""
    if app != 'math': return t
    a = t.find('/*STD8*/')
    if a >= 0:
        e = next(x for x in ('/*END-MOVE9*/\n', '/*END-HONORS9*/\n', '/*END-PLUS9*/\n', '/*END-SOUND8*/\n', '/*END-STD8*/\n') if x in t); b = t.index(e, a) + len(e); t = t[:a] + t[b:]
    k = t.index('/*END-LINES*/\n') + len('/*END-LINES*/\n')
    return t[:k] + '/*STD8*/\n' + R(f'{KIT}/std8.js') + R(f'{KIT}/sound8.js') + R(f'{KIT}/plus9.js') + ''.join(R(f'{KIT}/{f}') for f in ('honors9.js', 'move9.js') if os.path.exists(f'{KIT}/{f}')) + t[k:]   # sound8: one sound at a time, and reading out loud done right


def pages(app, t):   # Reading: every book is a place (pages-scene.js draws them, pages.js has the screens, inside Reading's own code)
    if app != 'read': return t
    t = re.sub(r'/\*PAGES\*/.*?/\*END-PAGES\*/\n?', '', t, flags=re.S); t = re.sub(r'<!--ATOM-PAGES-->.*?<!--/ATOM-PAGES-->\n?', '', t, flags=re.S)
    t = t.replace('+".atom5"', '+".atom6"')
    t = re.sub(r'const WHATS_VER = "20\d\d-\d\d-\d\d"', 'const WHATS_VER = "2027-01-01"', t)
    if 'Atom en español' not in t: t = t.replace(', WHATS = [\n', ', WHATS = [\n  ["Atom en español", "Every button and message can be in Spanish. Pick it in Settings, under Profile."],\n', 1)
    if 'Every book is a world' not in t: t = t.replace(', WHATS = [\n', ', WHATS = [\n  ["Every book is a world", "Atom Reading has a whole new look. Each book opens onto its own place, with one big button to keep reading."],\n  ["Your own locker", "Try on boosters, hats, glasses and scenes, and see them on Atom right away. Everything else is under All rewards."],\n  ["Tap the flame", "Your goal, missions, season and mystery box are all in one spot now."],\n', 1)
    k = t.rindex('/* updates: compare this page'); t = t[:k] + R(f'{KIT}/pages.js').strip() + '\n' + t[k:]
    k = t.index('</head>'); t = t[:k] + '<!--ATOM-PAGES--><script>' + R(f'{KIT}/pages-scene.js') + '</script><!--/ATOM-PAGES-->\n' + t[k:]
    k = t.rindex('</body>'); return t[:k] + '<!--ATOM-PAGES--><style>' + typeface(t) + R(f'{KIT}/worlds.css').replace('body[data-tab]:not([data-tab=""])', 'body:is([data-screen=library],[data-screen=shelf],[data-screen=stats],[data-screen=rewards])').replace('html.as-math ', 'html.wpages ').replace(']) #app{', ']) .screen{') + R(f'{KIT}/pages.css') + '</style><!--/ATOM-PAGES-->\n' + t[k:]

def doors(app, t):   # learnwithatom.org itself: two worlds side by side
    t = re.sub(r'<!--ATOM-DOORS-->.*?<!--/ATOM-DOORS-->\n?', '', t, flags=re.S)
    if app != 'home': return t
    k = t.rindex('</body>'); own = R(f'{KIT}/worlds.css'); tabs = own.index('/* tabs */')
    return t[:k] + '<!--ATOM-DOORS--><style>' + typeface(t).replace('html.wpages ', 'html.wdoors ') + own[:tabs] + own[own.index('/* sheets */'):own.index('/* map */')] + R(f'{KIT}/doors.css') + '</style><script>' + R(f'{KIT}/worlds-scene.js') + R(f'{KIT}/pages-scene.js') + '</script><script>' + R(f'{KIT}/doors.js') + '</script><!--/ATOM-DOORS-->\n' + t[k:]

def sw(what, cache, prefix, page, files, skip=''):
    s = R(f'{KIT}/fast-sw.js')
    for a, b in (('__WHAT__', what), ('__CACHE__', cache), ('__PREFIX__', prefix), ('__PAGE__', page), ('__FILES__', json.dumps(files)), ('__SKIP__', skip)): s = s.replace(a, b)
    return s

HEADES = '<!--ATOM-ES--><script>try{if(localStorage.getItem("atom:lang")==="es")document.write(\'<script src="/es.js?v=@U"><\\/script>@M\')}catch(e){}\n@J</script><style>@C</style><!--/ATOM-ES-->'
def spanish(app, t, vu, vm):   # the whole app in Spanish: the word list loads before anything is drawn
    t = re.sub(r'<!--ATOM-ES-->.*?<!--/ATOM-ES-->', '', t, flags=re.S); k = t.index('<meta name="viewport"')
    h = HEADES.replace('@J', R(f'{KIT}/lang-head.js')).replace('@C', R(f'{KIT}/lang.css').strip()).replace('@U', vu).replace('@M', '<script src="/math/spanish.js?v=%s"><\\/script>' % vm if app == 'math' else '')
    t = t[:k] + h + t[k:]
    return re.sub(r"s\.src='spanish\.js\?v=\w+'", "s.src='spanish.js?v=%s'" % vm, t) if app == 'math' else t

def main(site):
    vu, vm = (hashlib.sha1(open(f'{site}/{f}', 'rb').read()).hexdigest()[:8] for f in ('es.js', 'math/spanish.js'))
    shutil.copy(f'{KIT}/archivo.woff2', f'{site}/archivo.woff2')
    for f in FLIGHT:
        if os.path.exists(f'{KIT}/{f}'): shutil.copy(f'{KIT}/{f}', f'{site}/{f}')
        assert os.path.exists(f'{site}/{f}'), f + ' is missing from the site'
    heads(site); gear = R(f'{KIT}/new-gear.js') + R(f'{KIT}/atom-gear.js'); V = {}
    rt = R(f'{site}/read/index.html'); a = rt.index('/* Atom Locker'); locker = rt[a:rt.index('</script>', a)]
    for app, f, fn in (('home', 'index.html', home), ('math', 'math/index.html', math), ('read', 'read/index.html', read)):
        p = f'{site}/{f}'; old = R(p); t = gear2.patch(app, fn(common(gear2.before(old), app, gear, locker)), BAD)
        t = std8(app, t)
        t = doors(app, pages(app, worlds(app, scenes(boost(app, alive(app, tidy(app, wow(app, loader(app, t)))))))))
        t = spanish(app, t, vu, vm)
        # the app layout: only wakes up inside the iPhone/iPad app
        t = t.replace('Quick Play', 'Speed Run')   # one name for the 60 second game, the one on the home screen
        t = re.sub(r'<!--ATOM-SHELL-->.*?<!--/ATOM-SHELL-->\n?', '', t, flags=re.S); k = t.rindex('</body>')
        t = t[:k] + '<!--ATOM-SHELL--><style>' + R(f'{KIT}/app-shell.css') + '</style><script>' + R(f'{KIT}/app-shell.js') + '</script><!--/ATOM-SHELL-->\n' + t[k:]
        m = re.search(r'<meta name="atom-build" content="([^"]*)"', t); body = t[:m.start(1)] + t[m.end(1):]; tag = hashlib.sha1(body.encode()).hexdigest()
        if app == 'read':
            n = re.match(r'atom-v(\d+)-k(\w+)', m[1]); new = m[1] if n[2] == tag[:6] else f'atom-v{int(n[1]) + 1}-k{tag[:6]}'
        else: new = tag[:10]
        t = t[:m.start(1)] + new + t[m.end(1):]; V[app] = new
        if t != old: W(p, t); print(app, m[1], '->', new)
    W(f'{site}/version.json', json.dumps(V) + '\n')
    W(f'{site}/sw.js', sw('learnwithatom.org main page', 'atom-home-fast1', 'atom-home-', '/', [f'/es.js?v={vu}', '/archivo.woff2', '/atom-rocket.png', '/atom-rocket.webp', '/atom-rocket-body.webp', '/atom-head-c.webp', '/atom-head-b.webp', '/manifest.json'], r' || /^\/(read|math)(\/|$)/.test(u.pathname)'))
    W(f'{site}/math/launch-pad-sw.js', sw('Atom Math', 'lpm-fast1', 'lpm-', '/math/', [f'spanish.js?v={vm}', f'/es.js?v={vu}', 'launch-pad-manifest.json', 'lpm-icon-192.png', '/atom-rocket.webp', '/archivo.woff2', '/space-bg.webp', '/atom-head-c.webp', '/atom-head-b.webp']))
    s = R(f'{site}/read/sw.js'); s = re.sub(r'const CACHE = "[^"]*"', f'const CACHE = "{V["read"]}"', s)
    s = re.sub(r'const ASSETS = \[("/es\.js\?v=\w+", )?', f'const ASSETS = ["/es.js?v={vu}", ', s, count=1)
    if 'searchParams.has("v")' not in s: s = s.replace('e.respondWith(caches.match(req, { ignoreSearch: true }).then(', 'e.respondWith(caches.match(req, { ignoreSearch: !url.searchParams.has("v") }).then(')
    s = s.replace('"atom-head.webp", ', '"/atom-head-c.webp", "/atom-head-b.webp", ')
    if '/archivo.woff2' not in s: s = s.replace('const ASSETS = [', 'const ASSETS = ["/archivo.woff2", ', 1)
    s = s.replace('"/atom-takeoff.webp", ', '')
    s = s.replace('"/atom-fly.webp", "/atom-space.webp", ', '')
    # ask "did it change?" instead of always downloading the page again
    s = s.replace('fetch(req, { cache: "no-store" })', 'fetch(req, { cache: "no-cache" })').replace('fetch(SHELL, { cache: "reload" })', 'fetch(SHELL, { cache: "no-cache" })')
    s = s.replace('if (url.searchParams.has("fresh")) return;', 'if (url.searchParams.has("fresh") || url.pathname === "/version.json") return;') if '/version.json' not in s else s
    W(f'{site}/read/sw.js', s)
    for f in ('atom-head.webp', 'read/atom-head.webp'):
        if os.path.exists(f'{site}/{f}'): os.remove(f'{site}/{f}')
    print('versions', V); print('POLISH: COULD NOT APPLY:', BAD or 'none')
if __name__ == '__main__': main(sys.argv[1])
