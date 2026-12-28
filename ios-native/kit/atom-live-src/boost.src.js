  /* ---- boosters: what his fire is made of ----
     b: the shape of the flame.  c: outside, middle, core.  e: the deep end of the check he burns.  l, w: longer, wider.
     s: the bits that fly off. k what they are, n how many a second, c colors, v speed, a how wide they spread, g falling, z size, t how long they last, w turning, y swaying */
  var FIRES = {
    /* Atom Math */
    burner: { b: 'fire', c: ['#1D4ED8', '#38BDF8', '#E0F7FF'], e: '#4F46E5', r: ['#4F46E5', '#2563EB', '#38BDF8', '#E0F7FF'], s: { k: ['dot'], n: 7, c: ['#38BDF8', '#1D4ED8'], v: [150, 260], a: .35, z: [4, 8], t: [.4, .8] } },
    ion: { b: 'jet', c: ['#0E7490', '#22D3EE', '#ECFEFF'], e: '#2563EB', r: ['#2563EB', '#0891B2', '#22D3EE', '#ECFEFF'], l: 1.12, s: { k: ['ring'], n: 5.5, c: ['#22D3EE', '#0891B2'], v: [250, 270], a: 0, z: [13, 17], t: [.55, .65], grow: 1.9, flat: 1, x: 0 } },
    pixel: { b: 'pixel', c: ['#E11D48', '#FB923C', '#FDE047'], e: '#7C1D6F', s: { k: ['square'], n: 13, c: ['#E11D48', '#FB923C', '#FACC15'], v: [130, 260], a: .5, z: [6, 11], t: [.4, .9], step: 1 } },
    slime: { b: 'goo', c: ['#15803D', '#4ADE80', '#DCFCE7'], e: '#16803C', r: ['#16803C', '#22A34A', '#4ADE80', '#DCFCE7'], s: { k: ['drop'], n: 6, c: ['#4ADE80', '#22A34A'], v: [40, 120], a: .3, g: 620, z: [9, 16], t: [.6, .9], up: 1 } },
    volt: { b: 'bolt', c: ['#D99A06', '#FDE047', '#FFFFFF'], e: '#6D28D9', l: 1.1, s: { k: ['bolt'], n: 8, c: ['#FACC15', '#A78BFA'], v: [170, 300], a: .85, z: [13, 20], t: [.22, .42], up: 1, step: 1 } },
    plasma: { b: 'wisp', c: ['#A21CAF', '#E879F9', '#FDF4FF'], e: '#7C3AED', r: ['#7C3AED', '#C026D3', '#E879F9', '#FDF4FF'], s: { k: ['dot', 'ring'], n: 11, c: ['#E879F9', '#22D3EE', '#A21CAF'], v: [110, 210], a: .4, z: [5, 11], t: [.6, 1.1], y: 26 } },
    frost: { b: 'shard', c: ['#2563EB', '#93C5FD', '#F0F9FF'], e: '#3B82F6', r: ['#3B82F6', '#4F8DF7', '#93C5FD', '#F0F9FF'], s: { k: ['snow'], n: 10, c: ['#93C5FD', '#60A5FA', '#BFDBFE'], v: [90, 190], a: .55, z: [10, 17], t: [.7, 1.2], w: 2.4, y: 14 } },
    confetti: { b: 'puff', c: ['#F43F5E', '#FBBF24', '#FFF7ED'], e: '#7C3AED', s: { k: ['flake'], n: 27, c: ['#F43F5E', '#FBBF24', '#22C55E', '#3B82F6', '#A855F7'], v: [190, 380], a: .62, g: 190, z: [8, 13], t: [.6, 1], w: 9 } },
    lava: { b: 'goo', c: ['#7F1D1D', '#EF4444', '#FDBA74'], e: '#B91C1C', r: ['#B91C1C', '#EF4444', '#FB923C', '#FED7AA'], l: 1.08, s: { k: ['ember'], n: 10, c: ['#7F1D1D', '#F97316', '#DC2626'], v: [60, 200], a: .5, g: 420, z: [7, 14], t: [.6, 1], w: 5 } },
    rainbow: { b: 'ribbon', c: ['#EF4444', '#FACC15', '#38BDF8'], e: '#7C3AED', turn: 'rainbow', l: 1.12, s: { k: ['star4'], n: 8, c: ['#F472B6', '#FACC15', '#38BDF8', '#4ADE80'], v: [110, 210], a: .4, z: [8, 14], t: [.6, 1], w: 2 } },
    dark: { b: 'wisp', c: ['#2E1065', '#7C3AED', '#F0ABFC'], e: '#6D28D9', r: ['#6D28D9', '#8B5CF6', '#C084FC', '#FAE8FF'], l: 1.1, s: { k: ['star4'], n: 14, c: ['#C084FC', '#F0ABFC', '#7C3AED'], v: [150, 250], a: .5, z: [6, 14], t: [.6, 1.1], w: 1.5, suck: 1 } },
    nova: { b: 'fire', c: ['#F59E0B', '#FDE68A', '#FFFFFF'], e: '#DB2777', l: 1.2, w: 1.12, s: { k: ['star5', 'star4'], n: 17, c: ['#FBBF24', '#F472B6', '#F59E0B', '#A78BFA'], v: [170, 330], a: .6, z: [9, 17], t: [.6, 1.1], w: 4 } },
    /* season sets: they go with the wolf, mech, phantom and kraken hats */
    bos1: { b: 'wisp', c: ['#0F3D3E', '#14B8A6', '#CCFBF1'], e: '#0F766E', r: ['#0F766E', '#14B8A6', '#5EEAD4', '#F0FDFA'], s: { k: ['paw'], n: 5, c: ['#5EEAD4', '#2DD4BF'], v: [130, 210], a: .6, z: [13, 17], t: [.8, 1.1], w: 1 } },
    bos2: { b: 'twin', c: ['#C2410C', '#FB923C', '#FFF7ED'], e: '#7F1D1D', l: 1.12, w: 1.16, s: { k: ['gear', 'square'], n: 8, c: ['#64748B', '#FB923C', '#94A3B8'], v: [150, 290], a: .6, g: 240, z: [7, 13], t: [.5, .9], w: 6 } },
    bos3: { b: 'wisp', c: ['#4338CA', '#A5B4FC', '#EEF2FF'], e: '#6366F1', r: ['#6366F1', '#818CF8', '#A5B4FC', '#EEF2FF'], l: 1.08, s: { k: ['ghost'], n: 4, c: ['#A5B4FC', '#C7D2FE'], v: [80, 130], a: .55, z: [16, 22], t: [1, 1.4], y: 22, up: 1 } },
    bos4: { b: 'goo', c: ['#065F46', '#10B981', '#A7F3D0'], e: '#0F766E', r: ['#0F766E', '#059669', '#34D399', '#D1FAE5'], s: { k: ['bubble'], n: 13, c: ['#34D399', '#6EE7B7', '#22D3EE'], v: [70, 170], a: .6, z: [7, 17], t: [.8, 1.4], y: 16, up: 1 } },
    /* Atom Reading */
    candle: { b: 'candle', c: ['#F59E0B', '#FDE68A', '#FFFFFF'], e: '#9A3412', s: { k: ['dot'], n: 4, c: ['#FBBF24', '#F59E0B'], v: [60, 110], a: .5, z: [4, 7], t: [.7, 1.2], y: 14 } },
    ink: { b: 'wisp', c: ['#1E1B4B', '#4F46E5', '#C7D2FE'], e: '#4338CA', r: ['#4338CA', '#6366F1', '#A5B4FC', '#EEF2FF'], s: { k: ['drop', 'dot'], n: 10, c: ['#312E81', '#4F46E5'], v: [90, 220], a: .5, g: 380, z: [6, 14], t: [.5, .9], up: 1 } },
    blossom: { b: 'puff', c: ['#DB2777', '#F9A8D4', '#FFF1F7'], e: '#831843', s: { k: ['petal'], n: 19, c: ['#F9A8D4', '#F472B6', '#FBCFE8'], v: [100, 210], a: .55, z: [10, 16], t: [.8, 1.4], w: 3.4, y: 26 } },
    fairy: { b: 'puff', c: ['#C026D3', '#F0ABFC', '#FFFBEB'], e: '#6D28D9', s: { k: ['star4', 'star4', 'dot'], n: 24, c: ['#FBBF24', '#F472B6', '#C084FC'], v: [90, 220], a: .6, z: [6, 15], t: [.6, 1.3], w: 1.4, y: 18, wink: 1 } },
    ghost: { b: 'wisp', c: ['#0F766E', '#5EEAD4', '#F0FDFA'], e: '#0F766E', r: ['#0F766E', '#0D9488', '#5EEAD4', '#F0FDFA'], l: 1.06, s: { k: ['ghost', 'dot'], n: 6, c: ['#5EEAD4', '#99F6E4'], v: [80, 140], a: .55, z: [14, 20], t: [.9, 1.4], y: 24, up: 1 } },
    magic: { b: 'wisp', c: ['#6D28D9', '#A78BFA', '#F5F3FF'], e: '#7C3AED', r: ['#7C3AED', '#8B5CF6', '#C4B5FD', '#F5F3FF'], s: { k: ['star5', 'moon', 'star4'], n: 12, c: ['#FBBF24', '#A78BFA', '#F472B6'], v: [100, 210], a: .55, z: [8, 15], t: [.7, 1.2], w: 2.6, y: 12 } },
    letters: { b: 'fire', c: ['#C2410C', '#FB923C', '#FFF7ED'], e: '#7F1D1D', s: { k: ['la', 'lt', 'lo', 'lm'], n: 8, c: ['#2563EB', '#DC2626', '#0D9488', '#7C3AED'], v: [130, 230], a: .8, z: [12, 17], t: [.7, 1.2], w: .8, up: 1 } },
    leaves: { b: 'puff', c: ['#B45309', '#F59E0B', '#FEF3C7'], e: '#7C2D12', s: { k: ['leaf'], n: 16, c: ['#EA580C', '#CA8A04', '#B91C1C', '#65A30D'], v: [100, 220], a: .6, z: [12, 18], t: [.8, 1.4], w: 3, y: 24 } },
    music: { b: 'ribbon', c: ['#BE185D', '#8B5CF6', '#22D3EE'], e: '#4C1D95', s: { k: ['note', 'note2'], n: 8, c: ['#8B5CF6', '#DB2777', '#0891B2'], v: [100, 180], a: .6, z: [13, 18], t: [.8, 1.2], y: 14, up: 1 } },
    hearts: { b: 'puff', c: ['#E11D48', '#FB7185', '#FFE4E6'], e: '#881337', s: { k: ['heart'], n: 14, c: ['#FB7185', '#E11D48', '#F9A8D4'], v: [100, 220], a: .55, z: [9, 17], t: [.7, 1.2], y: 14, up: 1 } },
    dragon: { b: 'fire', c: ['#7F1D1D', '#DC2626', '#FBBF24'], e: '#9333EA', r: ['#9333EA', '#DC2626', '#F97316', '#FBBF24'], l: 1.32, w: 1.22, s: { k: ['ember', 'dot'], n: 20, c: ['#DC2626', '#F97316', '#7F1D1D'], v: [190, 360], a: .5, z: [5, 12], t: [.5, 1], w: 5, y: 10 } },
    aurora: { b: 'ribbon', c: ['#059669', '#22D3EE', '#A78BFA'], e: '#8B5CF6', r: ['#8B5CF6', '#10B981', '#22D3EE', '#DDD6FE'], turn: 'aurora', l: 1.15, s: { k: ['star4'], n: 6, c: ['#5EEAD4', '#A78BFA', '#FFFFFF'], v: [60, 130], a: .6, z: [6, 12], t: [.9, 1.5], wink: 1 } },
    /* season sets for Reading */
    bor0: { b: 'puff', c: ['#4D7C0F', '#BEF264', '#FEFCE8'], e: '#4D7C0F', r: ['#4D7C0F', '#65A30D', '#BEF264', '#FEFCE8'], s: { k: ['dot'], n: 14, c: ['#BEF264', '#FACC15', '#84CC16'], v: [50, 150], a: 1, z: [5, 10], t: [.9, 1.7], y: 34, wink: 1 } },
    bor2: { b: 'shard', c: ['#7E22CE', '#C4B5FD', '#FFFFFF'], e: '#312E81', s: { k: ['snow', 'dot'], n: 16, c: ['#C4B5FD', '#93C5FD', '#A78BFA'], v: [60, 160], a: .9, z: [6, 15], t: [.8, 1.5], w: 1.6, y: 22 } },
    bor1: { b: 'jet', c: ['#BE123C', '#FB7185', '#FFF1F2'], e: '#9F1239', r: ['#9F1239', '#E11D48', '#FB7185', '#FFF1F2'], l: 1.3, s: { k: ['star5', 'streak'], n: 14, c: ['#FB7185', '#FBBF24', '#F43F5E'], v: [240, 380], a: .22, z: [8, 15], t: [.4, .8], w: 3 } },
    bor3: { b: 'fire', c: ['#EA580C', '#FACC15', '#FFFBEB'], e: '#9F1239', l: 1.1, w: 1.1, s: { k: ['petal', 'star4'], n: 15, c: ['#FACC15', '#FB923C', '#F59E0B'], v: [130, 260], a: .6, z: [10, 16], t: [.6, 1.1], w: 2 } }
  };
  var PLAIN = { b: 'fire', c: ['#F9701E', '#FDB02B', '#FFEDB0'], s: null };

  /* ---- the little things that fly off, each about 1 unit big ---- */
  var GLY = (function () {
    var G = {}, ring = function (n, f) { var o = []; for (var i = 0; i < n; i++) { var a = i / n * 2 * PI; o.push(f(a, i)); } return o; }, circ = function (n, r, x, y) { return ring(n, function (a) { return [(x || 0) + cos(a) * r, (y || 0) + sin(a) * r]; }); }, star = function (n, r) { return ring(n * 2, function (a, i) { var q = i % 2 ? r : 1; return [sin(a) * q, -cos(a) * q]; }); }, hole = function (a, b) { return a.concat([[GAP, 0]], b.reverse()); };
    G.dot = circ(14, .8); G.ring = hole(circ(18, 1), circ(18, .72)); G.bubble = hole(circ(18, 1), circ(18, .82)).concat([[GAP, 0]], [[-.55, -.1], [-.42, -.5], [-.08, -.62], [-.28, -.38], [-.38, -.08]]); G.square = [[-.8, -.8], [.8, -.8], [.8, .8], [-.8, .8]]; G.flake = [[-.95, -.5], [.95, -.5], [.95, .5], [-.95, .5]];
    G.star4 = star(4, .3); G.star5 = star(5, .46); G.ember = [[-.9, -.1], [-.3, -.8], [.6, -.6], [.95, .15], [.2, .85], [-.6, .6]]; G.streak = [[0, -1.9], [.16, 0], [0, 1.9], [-.16, 0]];
    G.drop = ring(18, function (a) { var y = -cos(a), w = sin(a) * (y < 0 ? 1 + y * .82 : 1); return [w * .66, y < 0 ? y * 1.25 : y * .8]; }); G.bolt = [[.25, -1.1], [-.6, .12], [-.08, .12], [-.28, 1.1], [.62, -.2], [.08, -.2]];
    G.heart = ring(22, function (a) { var s = sin(a); return [s * s * s * 1, -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 16]; }); G.petal = ring(16, function (a) { var y = -cos(a); return [sin(a) * .52 * (1 - .25 * y), y < -.92 ? -.78 : y]; }); G.leaf = [[0, -1.1], [.38, -.62], [.62, -.1], [.5, .42], [.1, .78], [.08, 1.15], [-.08, 1.15], [-.1, .78], [-.5, .42], [-.62, -.1], [-.38, -.62]];
    G.snow = ring(36, function (a, i) { var q = i % 6, r = [1, .52, .74, .2, .74, .52][q], d = [0, .16, .30, .5236, .7472, .8872][q] + floor(i / 6) * PI / 3; return [sin(d) * r, -cos(d) * r]; }); G.moon = ring(12, function (a, i) { var t = -2.2 + i / 11 * 4.4; return [-cos(t) * .95 + .15, sin(t) * .95]; }).concat(ring(9, function (a, i) { var t = 2 - i / 8 * 4; return [-cos(t) * .66 + .48, sin(t) * .74]; }));
    G.gear = ring(32, function (a, i) { var r = i % 4 < 2 ? 1 : .74; return [cos(a) * r, sin(a) * r]; }).concat([[GAP, 0]], circ(10, .34).reverse()); G.ghost = ring(12, function (a, i) { var t = PI + i / 11 * PI; return [cos(t) * .72, -.25 + sin(t) * .78]; }).concat([[.72, .9], [.36, .62], [0, .92], [-.36, .62], [-.72, .9]], [[GAP, 0]], circ(8, .13, -.26, -.3).reverse(), [[GAP, 0]], circ(8, .13, .26, -.3).reverse());
    G.note = ring(12, function (a) { return [-.3 + cos(a) * .42, .68 + sin(a) * .32]; }).concat([[GAP, 0]], [[-.04, .68], [-.04, -1], [.62, -.72], [.62, -.36], [.14, -.56], [.14, .68]]); G.note2 = circ(10, .3, -.55, .72).concat([[GAP, 0]], circ(10, .3, .55, .55), [[GAP, 0]], [[-.4, .72], [-.4, -.75], [.86, -.98], [.86, .55], [.68, .55], [.68, -.5], [-.22, -.32], [-.22, .72]]);
    G.paw = circ(12, .5, 0, .35).concat([[GAP, 0]], circ(8, .23, -.66, -.12), [[GAP, 0]], circ(8, .24, -.25, -.55), [[GAP, 0]], circ(8, .24, .25, -.55), [[GAP, 0]], circ(8, .23, .66, -.12));
    G.la = [[-.85, 1], [-.22, -1], [.22, -1], [.85, 1], [.45, 1], [.3, .5], [-.3, .5], [-.45, 1], [GAP, 0], [-.18, .14], [.18, .14], [0, -.5]]; G.lt = [[-.8, -1], [.8, -1], [.8, -.6], [.22, -.6], [.22, 1], [-.22, 1], [-.22, -.6], [-.8, -.6]]; G.lo = hole(ring(16, function (a) { return [cos(a) * .82, sin(a)]; }), ring(16, function (a) { return [cos(a) * .42, sin(a) * .6]; })); G.lm = [[-.95, 1], [-.95, -1], [-.5, -1], [0, .1], [.5, -1], [.95, -1], [.95, 1], [.56, 1], [.56, -.25], [.14, .7], [-.14, .7], [-.56, -.25], [-.56, 1]];
    G.shock = hole(circ(40, 1), circ(40, .93)); G.glow = circ(20, 1); return G;
  })(), KIND = Object.keys(GLY), KI = {}; KIND.forEach(function (k, i) { KI[k] = i; });

  /* ---- the shapes of the flames. [how far down 0 to 1, how far out -1 to 1]. L: which layer, 0 outside, 1 middle, 2 core ---- */
  var LS = [1, .74, .46], WS = [1, .78, .5];
  function sides(n, f) { var a = [], b = []; for (var i = 0; i <= n; i++) { var d = i / n, q = f(d); a.push([d, q[0] - q[1]]); b.unshift([d, q[0] + q[1]]); } b.shift(); return a.concat(b); }
  var BODY = {
    fire: function (L, t) { var f = floor(t * 12 + .01); return FIRE[(L ? f * 5 + L * 2 : f) % 6]; },
    jet: function (L, t) {
      if (L === 2) { var o = []; for (var i = 0; i < 4; i++) { var c = .14 + i * .42 + .02 * sin(t * 50 + i), w = .50 - i * .07, h = .17 - i * .012; if (i) o.push([GAP, 0]); o.push([c - h, 0], [c, -w], [c + h, 0], [c, w]); } return o; }
      return sides(15, function (d) { return [.03 * sin(d * 9 - t * 30) * d, Math.pow(max(0, 1 - Math.pow(d, 1.7)), .8) * (.80 - L * .06) * (1 + .11 * sin(d * 15 - t * 44) * (1 - d))]; });
    },
    twin: function (L, t) { var o = []; [-1, 1].forEach(function (q, j) { if (j) o.push([GAP, 0]); o = o.concat(sides(9, function (d) { return [q * (.55 - .1 * d) / (L ? WS[L] : 1) + .03 * sin(d * 9 - t * 34 + j) * d, Math.pow(max(0, 1 - Math.pow(d, 1.6)), .8) * .43 * (1 + .12 * sin(d * 13 - t * 46 + j * 2))]; })); }); return o; },
    pixel: function (L, t) {
      var n = [7, 5, 3][L], f = floor(t * 11 + .01), cell = .29 / WS[L], o = [], u = .105 / LS[L], ln = [.98, .66, .36][L] / LS[L];
      for (var i = 0; i < n; i++) { var m = abs(i - (n - 1) / 2) / ((n + 1) / 2), h = max(u, Math.round((ln * (1 - m * .82) * (.72 + .5 * rnd(f * 7 + i * 3 + L * 31))) / u) * u), x = (i - n / 2) * cell; o.push([h, x], [h, x + cell]); }
      return [[-.02, -n / 2 * cell]].concat(o, [[-.02, n / 2 * cell]]);
    },
    bolt: function (L, t) {
      if (L === 2) return sides(8, function (d) { return [0, (1 - d) * .8 * (.8 + .3 * rnd(floor(t * 24)))]; }); var f = floor(t * 15 + .01), o = [], w0 = [.24, .15][L];
      [-.62, 0, .62].forEach(function (x, j) { var len = ([.72, 1.08, .78][j] * (.78 + .4 * rnd(f * 3 + j))) / LS[L], a = [], b = []; for (var i = 0; i <= 4; i++) { var d = i / 4 * len, cx = (x * (1 + .5 * i / 4) + (i && i < 4 ? (i % 2 ? .34 : -.34) * (rnd(f + j * 5) < .5 ? 1 : -1) * (.7 + .5 * rnd(f * 5 + i + j * 9)) : 0)) / WS[L], w = w0 * (1 - i / 4.2) / WS[L]; a.push([d, cx - w]); b.unshift([d + .02, cx + w]); } if (j) o.push([GAP, 0]); o = o.concat(a, b); }); return o;
    },
    goo: function (L, t) {
      var D = [[-.58, .24, .9, 0], [.02, .26, .62, 2.1], [.56, .23, .78, 4.2]], o = [[-.05, -.86]]; for (var i = 0; i <= 26; i++) { var x = -.9 + 1.8 * i / 26, y = .34 * Math.sqrt(max(0, 1 - x * x * 1.1)); D.forEach(function (d) { var q = (t * d[2] + d[3]) % (2 * PI), h = .62 + .32 * sin(q) + .08 * sin(q * 2.3), r = abs(x - d[0]) / d[1]; if (r < 1) y = max(y, h * Math.pow(1 - r * r * r, .5) + .05 * L); }); o.push([y, x * (1 - .1 * y)]); } o.push([-.05, .86]); return o;
    },
    wisp: function (L, t) { return sides(17, function (d) { var a = d * 5.2 - t * 8.5; return [(.36 * sin(a) + .12 * sin(a * 2.1 + 1)) * Math.pow(d, 1.2) * (1 + L * .12), Math.pow(max(0, 1 - d), .62) * (.86 + .15 * sin(d * 9 - t * 13 + L)) * (1 - .25 * exp(-d * 9))]; }); },
    candle: function (L, t) { var s = .10 * sin(t * 2.1) + .05 * sin(t * 5.3); return sides(16, function (d) { return [s * d * d * 2.2, .74 * Math.pow(sin(PI * Math.pow(min(1, d * .93 + .07), .72)), .85) * (1 - .18 * d)]; }); },
    ribbon: function (L, t) { var off = [-.60, 0, .60][L] / WS[L], w = .37 / WS[L], ln = [1, .92, 1.04][L] / LS[L]; return sides(14, function (d) { return [off * (1 + .32 * d) + .26 / WS[L] * sin(d * 5.4 - t * 7 + L * 1.1) * d, w * (d > .86 ? Math.sqrt(max(0, 1 - Math.pow((d - .86) / .14, 2))) : 1) * (1 + .1 * sin(d * 8 - t * 6))]; }).map(function (p) { return [p[0] * ln, p[1]]; }); },
    shard: function (L, t) { var f = floor(t * 7 + .01), o = [[-.02, -.92]], n = [5, 4, 3][L]; for (var i = 0; i < n; i++) { var m = abs(i - (n - 1) / 2) / (n / 2), x = -.92 + 1.84 * (i + .5) / n, h = (1.02 - m * .62) * (.78 + .32 * rnd(f * 5 + i * 7 + L)); o.push([h * .55, x - .16], [h, x + (i - (n - 1) / 2) * .10], [h * .42, x + .17]); } o.push([-.02, .92]); return o; },
    puff: function (L, t) { return sides(14, function (d) { return [.07 * sin(d * 6 - t * 11) * d, .80 * Math.pow(max(0, 1 - d * d), .55) * (.92 + .10 * sin(t * 17 + d * 5))]; }).map(function (p) { return [p[0] * .62, p[1]]; }); }
  };
  function flames(F, L, t) { return BODY[F.b](L, t); }
