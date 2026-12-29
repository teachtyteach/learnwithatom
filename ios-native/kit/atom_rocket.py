"""Rocket Atom (Dec 2026): swaps the old STEM Launch robot picture for the rocket-checkmark Atom on the one site.
Usage: python3 atom_rocket.py <site folder> [atom-rocket.webp]
Runs last, after the kit build. Safe to run again: every step does nothing if it is already done.
  - pictures: atom-rocket.webp/.png, atom-rocket-body.webp (metal only, for colors), atom-head.webp (color tiles)
  - hats, glasses, neckwear and close-up boxes are moved to fit the new Atom
  - colors tint Atom's metal only, so his flame, fins and eyes keep their colors"""
import sys, os, re, io, base64, hashlib
from PIL import Image
HAT = 'translate(203.6 82.5) rotate(42) scale(.74)'
FACE = 'translate(184.3 104.5) rotate(42) scale(.6)'
NECK = 'translate(160.5 131) rotate(42) scale(.64)'
SPACE = 'translate(191 97.4) rotate(42) scale(.66)'
F0 = r'translate\(152 108\) rotate\(40\)'

DIM = .72   # his metal is almost white, so it is darkened a little before a color goes on (else colors look washed out)

def body_mask(im):
    """Atom's metal: cool, low-color pixels (not the flame, fins, antenna or eyes)."""
    im = im.convert('RGBA'); out = im.copy(); p = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a: p[x, y] = (round(r * DIM), round(g * DIM), round(b * DIM), round(a * metal(r / 255, g / 255, b / 255)))
    return out
def metal(r, g, b):
    mx, mn = max(r, g, b), min(r, g, b); s = (mx - mn) / mx if mx else 0
    return 0 if r > b + .02 else max(0, min(1, (.5 - s) / .12))

def pictures(site, src):
    hi = Image.open(src).convert('RGBA')
    def sz(w): return hi.resize((w, round(w * 246 / 256)), Image.LANCZOS)
    big = sz(768)
    for f in ('atom-rocket.webp', 'atom-hi.webp'): big.save(f'{site}/{f}', 'WEBP', quality=92, method=6)
    body_mask(big).save(f'{site}/atom-rocket-body.webp', 'WEBP', quality=90, method=6)
    k = hi.width / 256; head = hi.crop([round(v * k) for v in (126, 52, 236, 158)]).resize((220, 212), Image.LANCZOS)
    head = Image.merge('RGBA', [c.point(lambda v: round(v * DIM)) for c in head.split()[:3]] + [head.getchannel('A')])
    for d in ('', 'read/'): head.save(f'{site}/{d}atom-head.webp', 'WEBP', quality=90, method=6)
    for f in ('atom-rocket.png', 'mascot.png', 'atom.png'): sz(256).save(f'{site}/{f}')
    for f in ('read/atom-rocket.png', 'read/mascot.png'): sz(512).save(f'{site}/{f}')
    b = io.BytesIO(); sz(512).save(b, 'WEBP', quality=90, method=6)
    return 'data:image/webp;base64,' + base64.b64encode(b.getvalue()).decode()

BAD = []
def need(t, old, new, label):
    if new in t: return t
    if old not in t: BAD.append(label); return t
    return t.replace(old, new)

def html(t, app, mascot):
    # gear spots
    t = re.sub(r'(\["(?:r_)?space","[^"]*","(?:[^"\\]|\\.)*","|GEAR_TX\["ghat:space"\] = ")' + F0, lambda m: m[1] + SPACE, t)
    for a, b in [('translate(158 46) rotate(28) scale(1.15)', HAT), ('translate(168 54) rotate(38) scale(1.15)', HAT),
                 ('translate(152 108) rotate(40)', FACE), ('translate(119 148) rotate(41)', NECK), ('translate(112 152) rotate(41)', NECK),
                 ('78 -30 170 160', '148 14 110 104'), ('40 -12 216 206', '114 8 146 139'), ('62 30 180 160', '132 58 104 92'), ('38 76 180 160', '104 84 116 103')]:
        t = t.replace(a, b)
    # picture names (new names, so saved offline copies can't show the old one)
    t = t.replace('atom-hi.webp', 'atom-rocket.webp').replace('mascot.png', 'atom-rocket.png')
    t = re.sub(r'(?<![\w-])icon-(192|512)\.png', r'icon-atom-\1.png', t)
    t = t.replace('ico-robot.png', 'ico-atom-light.png').replace('apple-touch-icon.png', 'ico-atom.png')
    # icon names
    t = t.replace('"classic","Classic"', '"classic","Atom in space"').replace('"robot","Atom the robot"', '"robot","Atom in daylight"')
    t = t.replace('aria-label="Classic"><img src="ico-atom', 'aria-label="Atom in space"><img src="ico-atom').replace('aria-label="Atom the robot"', 'aria-label="Atom in daylight"')
    # the saved fly-in picture: forget the old Atom
    t = need(t, "var K = 'atom:fly',", "try { localStorage.removeItem('atom:fly'); } catch (e) {}\n  var K = 'atom:fly2',", app + ' fly-in')
    if app != 'home':
        t = need(t, 'let r = src[i] / 255, g = src[i + 1] / 255, b = src[i + 2] / 255, al = a / 255;',
            'let r = src[i] / 255, g = src[i + 1] / 255, b = src[i + 2] / 255, al = a / 255;\n'
            '      // only his metal changes color: the flame, fins, antenna and eyes stay as they are\n'
            '      const mx = Math.max(r, g, b), sa = mx ? (mx - Math.min(r, g, b)) / mx : 0, mw = r > b + .02 ? 0 : cl((.5 - sa) / .12);\n'
            '      if (!mw) { d[i] = src[i]; d[i + 1] = src[i + 1]; d[i + 2] = src[i + 2]; continue; }\n      const r0 = r, g0 = g, b0 = b; r *= .72; g *= .72; b *= .72;', app + ' color 1')
        t = need(t, 'd[i] = r * 255 + .5; d[i + 1] = g * 255 + .5;', 'r = r0 + (r - r0) * mw; g = g0 + (g - g0) * mw; b = b0 + (b - b0) * mw;\n      d[i] = r * 255 + .5; d[i + 1] = g * 255 + .5;', app + ' color 2')
    if app == 'math':
        t = re.sub(r"const MASCOT='data:image/[^']+'", lambda _: "const MASCOT='" + mascot + "'", t, count=1)
    if app == 'math':
        t = need(t, '<img src="${dressSrc(null,it[0])}" width="46" height="44" alt="">', '<img src="${dressSrc(null,it[0]).replace(encodeURIComponent("-4 -40 264 286"),encodeURIComponent("126 52 110 106"))}" width="46" height="44" alt="">', 'math color tiles')
    if app == 'read':
        if 'AtomGear.head(TINTS[id]' not in t: t = need(t, 'im.src = "atom-rocket.png"; im.alt = ""; im.style.filter = TINTS[id] || "";', 'im.src = "atom-head.webp"; im.alt = ""; im.style.filter = TINTS[id] || "";', 'read color tiles')
        t = t.replace('<g fill="#8f8e8a" stroke="#2b2926" stroke-width="2.5"><path d="M-57 0A22 22 0 0 1 -13 0Z"/><path d="M13 0A22 22 0 0 1 57 0Z"/></g><path d="M-55 2H-15M15 2H55"',
                      '<g fill="#c3cddd" stroke="#1b2550" stroke-width="3"><path d="M-55 1A24 24 0 0 1 -7 1Z"/><path d="M7 1A24 24 0 0 1 55 1Z"/></g><path d="M-54 2H-8M8 2H54"')
    if app == 'home':
        t = need(t, 'left:50%; top:52%; width:84%; aspect-ratio:276/296;', 'left:50%; top:43%; width:80%; aspect-ratio:276/296;', 'home ring')
        if 'AtomGear.cut(' not in t: t = need(t, """alt="" style="filter:' + tint(p.co) + '"><svg viewBox="-10 -34 276 296\"""", """alt="">' + (tint(p.co) ? '<img src="atom-rocket-body.webp" alt="" style="filter:' + tint(p.co) + '">' : '') + '<svg viewBox="-10 -34 276 296\"""", 'home color')
        if 'AtomGear.head(it.css)' not in t: t = need(t, """return '<img class="m" src="' + H.mascot + '" alt="" style="filter:' + it.css""", """return '<img class="m" src="atom-head.webp" alt="" style="filter:' + it.css""", 'home color tiles')
    return t

def main(site, src):
    mascot = pictures(site, src)
    for app, f in (('home', 'index.html'), ('math', 'math/index.html'), ('read', 'read/index.html')):
        p = f'{site}/{f}'
        if not os.path.exists(p): continue
        old = open(p, encoding='utf-8', newline='').read(); t = html(old, app, mascot)
        if t == old: continue
        m = re.search(r'<meta name="atom-build" content="([^"]*)"', t)
        tag = hashlib.sha1(t.encode()).hexdigest()
        if app == 'read':
            n = int(re.match(r'atom-v(\d+)', m[1])[1]) + 1; new = f'atom-v{n}-k{tag[:6]}'
            s = open(f'{site}/read/sw.js').read(); s = re.sub(r'const CACHE = "[^"]*"', f'const CACHE = "{new}"', s)
            s = s.replace('"mascot.png"', '"atom-rocket.png", "atom-head.webp", "ico-atom.png"').replace('"icon-192.png", "icon-512.png", "apple-touch-icon.png"', '"icon-atom-192.png", "icon-atom-512.png"').replace('ico-robot.png', 'ico-atom-light.png')
            open(f'{site}/read/sw.js', 'w').write(s)
        else: new = tag[:10]
        t = t[:m.start(1)] + new + t[m.end(1):]
        open(p, 'w', encoding='utf-8', newline='').write(t); print(app, m[1], '->', new)
        if app == 'home':
            s = open(f'{site}/sw.js').read(); s = re.sub(r'atom-home-[0-9a-f]{8}', 'atom-home-' + tag[:8], s)
            s = s.replace('"/atom.png", "/mascot.png", "/atom-hi.webp"', '"/atom-rocket.png", "/atom-rocket.webp", "/atom-rocket-body.webp", "/atom-head.webp"'); open(f'{site}/sw.js', 'w').write(s)
    for f in ('manifest.json', 'read/manifest.json'):
        p = f'{site}/{f}'
        if os.path.exists(p):
            s = open(p).read(); open(p, 'w').write(re.sub(r'(?<![\w-])icon-(192|512)\.png', r'icon-atom-\1.png', s))
    print('ROCKET ATOM: COULD NOT APPLY:', BAD or 'none')
if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), 'atom-rocket.webp'))
