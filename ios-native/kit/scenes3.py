"""Four painted scenes for the Autumn Mist, Starfall, Winter Rider and Waterfall themes (Dec 24 2026).
They replace photos that were taken off the site. All drawn here, so they are safe for the App Store."""
import random, math
def wrap(b, d=''): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 800" preserveAspectRatio="xMidYMax slice"><defs>{d}</defs>{b}</svg>'
def lg(i, stops, v=True): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{0 if v else 1}" y2="{1 if v else 0}">' + ''.join(f'<stop offset="{o}" stop-color="{c}"' + (f' stop-opacity="{a}"' if a is not None else '') + '/>' for o, c, a in [(s + (None,))[:3] for s in stops]) + '</linearGradient>'
f = lambda v: f'{v:.1f}'.rstrip('0').rstrip('.')
def ridge(R, y, amp, rough, step=20):
    a, b, c = R.uniform(0, 6), R.uniform(0, 6), R.uniform(0, 6)
    return [(x, y + math.sin(x / 120 + a) * amp + math.sin(x / 47 + b) * amp * .45 + math.sin(x / 19 + c) * rough) for x in range(-20, 421, step)]
def area(P, fill, o=1): return f'<path fill="{fill}"' + (f' opacity="{o}"' if o != 1 else '') + ' d="M-20 820' + ''.join(f'L{f(x)} {f(y)}' for x, y in P) + 'L420 820z"/>'
def at(P, x):
    for (a, b), (c, d) in zip(P, P[1:]):
        if a <= x <= c: return b + (d - b) * (x - a) / (c - a)
    return P[-1][1]
def pine(x, y, h, c, o=1):
    w = h * .36; s = f'M{f(x)} {f(y - h)}'
    for k in (1, 2, 3, 4): t = k / 4; s += f'L{f(x + w * t * .5 + w * .12)} {f(y - h + h * t * .92)}L{f(x + w * t * .26)} {f(y - h + h * t * .92)}'
    for k in (4, 3, 2, 1): t = k / 4; s += f'L{f(x - w * t * .26)} {f(y - h + h * t * .92)}L{f(x - w * t * .5 - w * .12)} {f(y - h + h * t * .92)}'
    return f'<path fill="{c}"' + (f' opacity="{o}"' if o != 1 else '') + f' d="{s}z"/><path stroke="{c}" stroke-width="{f(h * .045)}" d="M{f(x)} {f(y - h * .1)}V{f(y + 4)}"/>'
def tree(R, x, y, s, c, trunk):
    b = ''.join(f'<ellipse cx="{f(x + dx * s)}" cy="{f(y - (30 + dy) * s)}" rx="{f(rx * s)}" ry="{f(ry * s)}" fill="{c}"/>' for dx, dy, rx, ry in [(-9, 2, 11, 10), (9, 1, 11, 10), (0, 11, 13, 12), (0, -2, 13, 9)])
    return f'<path d="M{f(x - 1.8 * s)} {f(y + 2)}L{f(x - 1 * s)} {f(y - 24 * s)}h{f(2 * s)}L{f(x + 1.8 * s)} {f(y + 2)}z" fill="{trunk}"/>' + b
def mist():
    R = random.Random(7); b = '<path fill="url(#a)" d="M0 0h400v800H0z"/><circle cx="286" cy="236" r="120" fill="url(#s)"/><circle cx="286" cy="236" r="34" fill="#ffdca6"/>'
    b += area(ridge(R, 330, 26, 6), '#8f5138', .75) + '<path fill="url(#f)" d="M0 300h400v150H0z"/>'
    P = ridge(R, 410, 20, 4); b += area(P, '#74402c'); 
    for i in range(26): x = -5 + i * 16.5 + R.uniform(-5, 5); b += pine(x, at(P, max(-20, min(419, x))) + 6, R.uniform(26, 46), '#5f3324')
    b += '<path fill="url(#f)" d="M0 390h400v150H0z"/>'
    P = ridge(R, 505, 18, 3); b += area(P, '#5a2f20')
    for i in range(13): x = 6 + i * 32 + R.uniform(-9, 9); b += tree(R, x, at(P, max(-20, min(419, x))) + 4, R.uniform(1.0, 1.55), R.choice(['#c4632b', '#d98236', '#a84a26', '#e09a3e']), '#3a1d14')
    b += '<path fill="url(#f)" d="M0 480h400v170H0z"/>'
    P = ridge(R, 640, 16, 3); b += area(P, '#331b13')
    for x, s, c in ((34, 3.1, '#b5521f'), (372, 3.6, '#c86a26')): b += tree(R, x, at(P, x) + 6, s, c, '#1f100b')
    b += '<path d="M190 820C200 760 236 726 214 690S178 660 196 640l12-1c-14 22 18 30 34 58s-10 66 6 123z" fill="#56301f" opacity=".85"/>'
    for i in range(26):
        x, y, r = R.uniform(0, 400), R.uniform(330, 780), R.uniform(2.4, 5); b += f'<path transform="translate({f(x)} {f(y)}) rotate({R.randint(0, 180)})" d="M{f(-r)} 0Q0 {f(-r * .9)} {f(r)} 0Q0 {f(r * .9)} {f(-r)} 0z" fill="{R.choice(["#e58a3c", "#f0b04e", "#c9552a"])}" opacity="{f(R.uniform(.55, .95))}"/>'
    return wrap(b, lg('a', [(0, '#3b2230'), (.24, '#8a4a3c'), (.42, '#d98a52'), (.6, '#c07a4e'), (1, '#4a281c')]) + '<radialGradient id="s"><stop offset="0" stop-color="#ffd9a0" stop-opacity=".75"/><stop offset="1" stop-color="#ffb870" stop-opacity="0"/></radialGradient>' + lg('f', [(0, '#f3c79c', 0), (.55, '#f3c79c', .5), (1, '#f3c79c', 0)]))
def starfall():
    R = random.Random(12); b = '<path fill="url(#a)" d="M0 0h400v800H0z"/><path d="M-40 520C80 430 210 260 440 90V260C260 390 120 540-40 640z" fill="#4a63b8" opacity=".17"/><path d="M-40 560C90 460 230 300 440 150V210C250 350 110 500-40 600z" fill="#7f97ea" opacity=".13"/>'
    for i in range(130): b += f'<circle cx="{f(R.uniform(0, 400))}" cy="{f(R.uniform(0, 560))}" r="{f(R.uniform(.5, 1.7))}" fill="{R.choice(["#fff", "#cfdcff", "#ffeec4"])}" opacity="{f(R.uniform(.4, 1))}"/>'
    for i in range(9):
        x, y, z = R.uniform(15, 385), R.uniform(20, 430), R.uniform(4, 9); q = z * .16; b += f'<path fill="{R.choice(["#fff3c9", "#dfe8ff"])}" d="M{f(x)} {f(y - z)}L{f(x + q)} {f(y - q)}L{f(x + z)} {f(y)}L{f(x + q)} {f(y + q)}L{f(x)} {f(y + z)}L{f(x - q)} {f(y + q)}L{f(x - z)} {f(y)}L{f(x - q)} {f(y - q)}z"/>'
    for x, y, l, w in ((92, 150, 120, 3.4), (250, 96, 150, 4), (344, 250, 96, 2.8), (176, 330, 84, 2.4), (40, 330, 60, 2)):
        b += f'<g transform="translate({x} {y}) rotate(-38)"><path d="M0 {-w / 2}L{l} 0L0 {w / 2}z" fill="url(#m)"/><circle r="{f(w * .95)}" fill="#fff"/><circle r="{f(w * 3)}" fill="#bcd2ff" opacity=".28"/></g>'
    b += area(ridge(R, 545, 30, 8), '#15204a') + area(ridge(R, 590, 20, 5), '#101a3c'); P = ridge(R, 640, 10, 2)
    for i in range(30): x = -6 + i * 14.2 + R.uniform(-4, 4); b += pine(x, 652 + R.uniform(-4, 6), R.uniform(38, 84), '#0a1129')
    b += '<path fill="#0c1535" d="M0 650h400v150H0z"/><path fill="url(#w)" d="M0 650h400v150H0z"/>'
    for i in range(22): x, y = R.uniform(10, 380), R.uniform(660, 790); b += f'<path d="M{f(x)} {f(y)}h{f(R.uniform(10, 46))}" stroke="#9db6f5" stroke-width="1.3" stroke-linecap="round" opacity="{f(R.uniform(.15, .5))}"/>'
    return wrap(b, lg('a', [(0, '#050a1f'), (.45, '#12205a'), (.72, '#2c4794'), (1, '#0c1535')]) + lg('m', [(0, '#fff', .95), (1, '#8fb0ff', 0)], False) + lg('w', [(0, '#7d9cf0', .38), (.5, '#30478f', .2), (1, '#050a1f', .3)]))
# a rider on a walking horse, about 100 wide, facing right
HORSE = ('M8 41C7 33 13 28 23 28C32 27 40 30 49 29C56 28 60 24 64 18C67 13 70 9 74 7L75 3L78 7C82 9 86 14 91 19C93 21 92 24 89 25C85 25 82 23 79 23C76 27 75 33 73 38C72 43 70 46 68 48'
         'C69 55 74 58 73 64L70 74H66L67 65C63 60 61 55 60 50C52 52 44 52 36 50C33 55 33 59 36 65L37 74H33L30 66C27 61 26 56 26 51C24 55 21 58 19 62L16 74H12L14 61C15 55 17 50 16 45C13 47 9 52 7 62C4 58 5 48 8 41z'
         'M55 49C57 56 55 60 52 65L48 74H44L47 64C49 59 49 55 49 50zM22 49C24 56 27 60 26 66L26 74H22L21 66C18 60 17 55 18 49z')
RIDER = 'M41 29C40 20 41 12 45 7C48 4 53 5 54 9C56 14 56 19 60 22L66 22C67 23 66 25 65 25L58 26C55 25 53 22 52 20C52 24 54 28 56 33L58 45L62 47V49H54L51 36C47 35 43 33 41 29zM44 1C45-4 54-4 55 1C55 5 52 7 49 7C46 7 44 5 44 1zM39 0C43-1 45-2 45-4C46-9 53-9 54-4C54-2 57-1 61 0C57 3 43 3 39 0z'
def rider():
    R = random.Random(5); b = '<path fill="url(#a)" d="M0 0h400v800H0z"/><circle cx="118" cy="214" r="90" fill="url(#s)"/><circle cx="118" cy="214" r="27" fill="#f2f6ff"/>'
    def peak(x, w, h, base, c, s): return f'<path fill="{c}" d="M{x - w} {base}L{x} {base - h}L{x + w} {base}z"/><path fill="{s}" d="M{x} {base - h}L{f(x + w * .34)} {f(base - h * .66)}L{f(x + w * .17)} {f(base - h * .7)}L{f(x + w * .04)} {f(base - h * .58)}L{f(x - w * .12)} {f(base - h * .71)}L{f(x - w * .3)} {f(base - h * .7)}z"/><path fill="#0b1524" opacity=".16" d="M{x} {base - h}L{x + w} {base}H{f(x + w * .15)}z"/>'
    b += peak(60, 150, 190, 520, '#4b6483', '#dfe9f6') + peak(330, 170, 250, 520, '#516b8b', '#e8f0fa') + peak(200, 130, 160, 520, '#5b7696', '#e8f0fa')
    b += '<path fill="url(#f)" d="M0 400h400v170H0z"/>'; P = ridge(R, 520, 10, 2); b += area(P, '#8ea6c2')
    for i in range(27): x = -4 + i * 15.6 + R.uniform(-5, 5); b += pine(x, at(P, max(-20, min(419, x))) + 8, R.uniform(30, 62), '#2c4159')
    P = ridge(R, 585, 12, 1); b += area(P, '#b3c6dc')
    for x, h in ((22, 118), (58, 84), (366, 132), (396, 96), (330, 70)): b += pine(x, at(P, min(x, 419)) + 14, h, '#1c2d42')
    Q = [(x, 648 + math.sin(x / 90) * 9) for x in range(-20, 421, 20)]; b += area(Q, '#d3e0ef')
    b += '<path d="M-10 742C60 700 150 716 214 690S330 656 410 664" fill="none" stroke="#a9bed6" stroke-width="13" stroke-linecap="round" opacity=".8"/><g transform="translate(150 610) scale(1.12)" fill="#141f2e"><path d="' + HORSE + '"/><path d="' + RIDER + '"/></g><ellipse cx="204" cy="694" rx="46" ry="5" fill="#8ba3bf" opacity=".7"/>'
    for i in range(12): b += f'<ellipse cx="{f(146 - i * 13)}" cy="{f(703 + i * 2.7 + (i % 2) * 4)}" rx="3" ry="1.6" fill="#8ba3bf"/>'
    for i in range(90): b += f'<circle cx="{f(R.uniform(0, 400))}" cy="{f(R.uniform(0, 790))}" r="{f(R.uniform(1, 3.2))}" fill="#fff" opacity="{f(R.uniform(.35, .95))}"/>'
    return wrap(b, lg('a', [(0, '#1b2b42'), (.35, '#3f5a7d'), (.62, '#8fa9c6'), (1, '#cfdcea')]) + '<radialGradient id="s"><stop offset="0" stop-color="#eaf2ff" stop-opacity=".55"/><stop offset="1" stop-color="#cfe0f8" stop-opacity="0"/></radialGradient>' + lg('f', [(0, '#c9d8ea', 0), (.6, '#c9d8ea', .55), (1, '#c9d8ea', 0)]))
def leaf(x, y, l, a, c, w=.2): return f'<path transform="translate({f(x)} {f(y)}) rotate({f(a)})" fill="{c}" d="M0 0Q{f(l * .4)} {f(-l * w)} {f(l)} 0Q{f(l * .4)} {f(l * w)} 0 0z"/>'
def fern(R, x, y, s, c, a0, a1, n=8): return ''.join(leaf(x, y, s * R.uniform(.75, 1.1), a0 + (a1 - a0) * i / (n - 1) + R.uniform(-5, 5), c, R.uniform(.13, .22)) for i in range(n))
def falls():
    R = random.Random(9); b = '<path fill="url(#a)" d="M0 0h400v800H0z"/><circle cx="205" cy="190" r="190" fill="url(#s)"/>'
    b += area(ridge(R, 250, 22, 8), '#5f9a80', .8) + '<path fill="url(#f)" d="M0 190h400v170H0z"/>'
    b += '<path fill="#2c4b40" d="M-10 300C40 286 90 300 142 292L150 330V600H-10z"/><path fill="#264238" d="M410 276C350 268 310 290 262 292L252 330V600H410z"/>'
    for i in range(16): x = R.choice([R.uniform(0, 135), R.uniform(268, 400)]); y = R.uniform(330, 560); b += f'<path d="M{f(x)} {f(y)}l{f(R.uniform(8, 20))} {f(R.uniform(16, 40))}l{f(R.uniform(-22, -10))} {f(R.uniform(8, 20))}z" fill="{R.choice(["#3a5f51", "#1d352d", "#456d5d"])}" opacity=".55"/>'
    b += '<path fill="url(#w)" d="M140 292C170 284 232 284 264 292C262 360 268 500 278 600H124C136 500 142 360 140 292z"/>'
    for i in range(24): x = 146 + i * 4.8 + R.uniform(-2, 2); q = (x - 202) * .22; y = R.uniform(296, 430); b += f'<path d="M{f(x)} {f(y)}Q{f(x + q * .3)} {f(y + 70)} {f(x + q)} {f(min(598, y + R.uniform(90, 210)))}" stroke="{R.choice(["#ffffff", "#bfe6ea", "#8fcdd6"])}" stroke-width="{f(R.uniform(1.4, 3.6))}" stroke-linecap="round" fill="none" opacity="{f(R.uniform(.35, .85))}"/>'
    for x0, x1, y in ((-10, 146, 298), (258, 410, 290)):
        for i in range(12): x = x0 + (x1 - x0) * i / 11; b += f'<ellipse cx="{f(x)}" cy="{f(y + R.uniform(-9, 6))}" rx="{f(R.uniform(15, 25))}" ry="{f(R.uniform(11, 18))}" fill="{R.choice(["#2f7a50", "#3a8d5c", "#256644"])}"/>'
    b += '<path fill="url(#p)" d="M-10 590C80 574 320 574 410 590V820H-10z"/>'
    for i in range(16): b += f'<circle cx="{f(R.uniform(108, 296))}" cy="{f(R.uniform(578, 604))}" r="{f(R.uniform(9, 22))}" fill="#eafcff" opacity="{f(R.uniform(.25, .6))}"/>'
    for i in range(24): x, y = R.uniform(20, 340), R.uniform(622, 780); b += f'<path d="M{f(x)} {f(y)}h{f(R.uniform(14, 56))}" stroke="#d6f6f2" stroke-width="1.6" stroke-linecap="round" opacity="{f(R.uniform(.2, .6))}"/>'
    for i in range(9): x = R.choice([R.uniform(4, 110), R.uniform(290, 396)]); l = R.uniform(60, 190); b += f'<path d="M{f(x)} -4Q{f(x + 12)} {f(l * .5)} {f(x + 3)} {f(l)}" stroke="#17392b" stroke-width="2.4" fill="none"/>' + ''.join(leaf(x + 6, l * k / 6, 15, 30 if k % 2 else 150, '#1f5139', .35) for k in range(1, 7))
    for x, y, s, c, a, z, n in ((-14, 560, 150, '#1d5a3c', -75, 25, 9), (414, 548, 160, '#1a5237', 155, 258, 9), (-16, 760, 190, '#0f3a28', -84, 8, 11), (418, 770, 200, '#0d3324', 172, 264, 11), (-12, 40, 150, '#123c2a', -10, 78, 8), (412, 30, 160, '#10372a', 102, 190, 8)): b += fern(R, x, y, s, c, a, z, n)
    return wrap(b, lg('a', [(0, '#123a35'), (.2, '#4c9384'), (.36, '#bfe3cf'), (.6, '#4d8a74'), (1, '#0f2f28')]) + '<radialGradient id="s"><stop offset="0" stop-color="#fffbe0" stop-opacity=".8"/><stop offset="1" stop-color="#dff5e0" stop-opacity="0"/></radialGradient>' + lg('f', [(0, '#d9f3e4', 0), (.6, '#d9f3e4', .6), (1, '#d9f3e4', 0)]) + lg('w', [(0, '#cdeef0'), (.4, '#e9fbfc'), (1, '#b4e2e6')]) + lg('p', [(0, '#7cc7c3'), (.35, '#2f8583'), (1, '#0c3536')]))
ALL = {'mist': mist, 'starfall': starfall, 'rider': rider, 'falls': falls}
def css(s): return 'url("data:image/svg+xml,' + s.replace('"', "'").replace('%', '%25').replace('#', '%23').replace('<', '%3C').replace('>', '%3E') + '")'
if __name__ == '__main__':
    for k, v in ALL.items(): open(f'/home/claude/w/scenes/{k}.svg', 'w').write(v()); print(k, len(v()))
