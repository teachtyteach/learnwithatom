/* ===================== Worlds (Dec 28 2026): every unit is a place built out of its math =====================
   WorldArt.scene(unit, box) gives a plain list of shapes. The website turns it into SVG, the iPhone app draws the same list.
   box: { w, h, top, ground, fx, fy, s }  top = under the title, ground = where the hills start
   shapes: ['c',x,y,r,color,opacity]  ['o',x,y,r,color,width,opacity,dash]  ['f',path,color,opacity]  ['l',path,color,width,opacity,dash]
   path: a flat list, M x y  L x y  Q x1 y1 x y  C x1 y1 x2 y2 x y  Z.  Only add units at the end. */
var WorldArt = (function () {
  'use strict';
  var P = {
    0: { name: 'Foundations', band: '#2d6a7a', sky: ['#0b1d24', '#12303a', '#1c4755', '#2b6878', '#4593a6', '#8cc6d3', '#e0f4f7'], hill: ['#174552', '#071419'], a: '#ff9a4d', b: '#ffffff' },
    1: { name: 'Equations', band: '#19a5cf', sky: ['#05233a', '#083655', '#0b5078', '#1077a2', '#19a5cf', '#66d3ea', '#c8f4fc'], hill: ['#0a4668', '#04182a'], a: '#ffd34d', b: '#ffffff' },
    2: { name: 'Transformations', band: '#25bd84', sky: ['#04271c', '#073c2b', '#0a573d', '#0f7d56', '#25bd84', '#7ce3b6', '#d8faea'], hill: ['#0a4e37', '#031a12'], a: '#ff9ed2', b: '#fff6d8' },
    3: { name: 'Triangles', band: '#a8d63a', sky: ['#16270a', '#243c0d', '#385a11', '#578417', '#8dbd2a', '#c4e566', '#f3fbc4'], hill: ['#2f5010', '#0e1a05'], a: '#ff7a5c', b: '#ffffff' },
    4: { name: 'Lines', band: '#ffc233', sky: ['#2b1503', '#472405', '#723b06', '#a95e08', '#e08c0f', '#ffbe33', '#ffefb5'], hill: ['#5c3006', '#1c0d02'], a: '#6fe3ff', b: '#fff6d8' },
    5: { name: 'Functions', band: '#ff8a3d', sky: ['#2d0f08', '#4d190d', '#7b2811', '#b34317', '#ec6c26', '#ff9f5a', '#ffe2bd'], hill: ['#672210', '#1d0905'], a: '#ffd34d', b: '#ffffff' },
    6: { name: 'Systems', band: '#e23a57', sky: ['#3f0c44', '#5b1258', '#861a69', '#b92674', '#e8476f', '#ff7a5c', '#ffb45e'], hill: ['#6d1560', '#2a0733'], a: '#6fe3ff', b: '#fff6d8' },
    7: { name: 'Data', band: '#b32470', sky: ['#2c061c', '#4a0b31', '#75144b', '#a8216a', '#dd4f8b', '#ff96bc', '#ffdfea'], hill: ['#640f41', '#1d0413'], a: '#7df0d0', b: '#fff6d8' },
    7.5: { name: 'Angles', band: '#86207f', sky: ['#26072a', '#3f0e44', '#5f1762', '#86207f', '#b845ae', '#e68bdc', '#fbdcf7'], hill: ['#521359', '#19041c'], a: '#ffd34d', b: '#7df0d0' },
    8: { name: 'Exponents', band: '#5b2391', sky: ['#17063a', '#260d58', '#3a177a', '#54239a', '#8248cc', '#bb8ff0', '#ecdcff'], hill: ['#35157a', '#0f0428'], a: '#ff9a4d', b: '#fff6d8' },
    9: { name: 'Pythagoras', band: '#36288a', sky: ['#0d0a36', '#161152', '#211b74', '#31299a', '#5148cc', '#968ff5', '#dfdcff'], hill: ['#2a2180', '#090726'], a: '#ffb45e', b: '#ffffff' },
    10: { name: 'Volume', band: '#1d2463', sky: ['#070a20', '#0b1030', '#111944', '#192560', '#273a8a', '#5670c8', '#c9d6ff'], hill: ['#172055', '#060818'], a: '#ffd34d', b: '#6fe3ff' },
    11: { name: 'Inequalities', band: '#0f9a8c', sky: ['#031f1e', '#06302e', '#0a4a46', '#0f6f67', '#17a294', '#6fdccb', '#d9fbf4'], hill: ['#0a423e', '#021514'], a: '#ffd34d', b: '#ffffff' },
    12: { name: 'Functions+', band: '#c4562a', sky: ['#26100a', '#3d1a0f', '#612a18', '#913f22', '#c95f34', '#f3a27c', '#ffe6d8'], hill: ['#542413', '#180905'], a: '#7df0d0', b: '#fff6d8' },
    13: { name: 'Systems+', band: '#2f6fd6', sky: ['#07142e', '#0c2149', '#12346f', '#1c51a6', '#3a7ee0', '#8fbcff', '#deebff'], hill: ['#102c5e', '#040c1d'], a: '#ffd34d', b: '#ff9ed2' },
    14: { name: 'Exponentials', band: '#b8357f', sky: ['#260620', '#3f0c36', '#651653', '#972678', '#d1459f', '#ff94cf', '#ffe0f2'], hill: ['#54114a', '#170312'], a: '#ffd34d', b: '#6fe3ff' },
    15: { name: 'Logic & Proofs', band: '#8a7a35', sky: ['#17150a', '#262210', '#3f3919', '#645b28', '#93873d', '#d8cc82', '#faf5d8'], hill: ['#383216', '#0f0d05'], a: '#ff7a5c', b: '#fff6d8' }
  };
  var R = Math.round, r1 = function (v) { return R(v * 10) / 10; }, sin = Math.sin, cos = Math.cos, PI = Math.PI;
  function poly(p) { var o = []; p.forEach(function (q, i) { o.push(i ? 'L' : 'M', r1(q[0]), r1(q[1])); }); o.push('Z'); return o; }
  function line(p) { var o = []; p.forEach(function (q, i) { o.push(i ? 'L' : 'M', r1(q[0]), r1(q[1])); }); return o; }
  function box4(x, y, w, h) { return poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]]); }
  function round(x, y, w, h, r) { return ['M', r1(x + r), r1(y), 'L', r1(x + w - r), r1(y), 'Q', r1(x + w), r1(y), r1(x + w), r1(y + r), 'L', r1(x + w), r1(y + h - r), 'Q', r1(x + w), r1(y + h), r1(x + w - r), r1(y + h), 'L', r1(x + r), r1(y + h), 'Q', r1(x), r1(y + h), r1(x), r1(y + h - r), 'L', r1(x), r1(y + r), 'Q', r1(x), r1(y), r1(x + r), r1(y), 'Z']; }
  function ell(x, y, a, b) { var k = .5523; return ['M', r1(x - a), r1(y), 'C', r1(x - a), r1(y - b * k), r1(x - a * k), r1(y - b), r1(x), r1(y - b), 'C', r1(x + a * k), r1(y - b), r1(x + a), r1(y - b * k), r1(x + a), r1(y), 'C', r1(x + a), r1(y + b * k), r1(x + a * k), r1(y + b), r1(x), r1(y + b), 'C', r1(x - a * k), r1(y + b), r1(x - a), r1(y + b * k), r1(x - a), r1(y), 'Z']; }
  function half(x, y, a, b, up) { var k = .5523, s = up ? -1 : 1; return ['M', r1(x - a), r1(y), 'C', r1(x - a), r1(y + s * b * k), r1(x - a * k), r1(y + s * b), r1(x), r1(y + s * b), 'C', r1(x + a * k), r1(y + s * b), r1(x + a), r1(y + s * b * k), r1(x + a), r1(y)]; }
  function rnd(seed) { return function () { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }; }

  var MID = { 0: .5, 1: .5, 2: .5, 5: .5, 7.5: .46, 8: .4, 9: .47, 10: .5, 11: .5, 12: .5, 13: .5, 14: .5, 15: .5 };   // on a phone the wide pictures sit in the middle
  function scene(n, B) {
    n = +n; var p = P[n] || P[0], w = B.w, h = B.h, S = B.s, x = B.ph && MID[n] ? w * MID[n] : B.fx, y = B.fy, G = B.ground, L = [], far = Math.max(w, h) * 1.1, at = null, k, i, q;
    var rings = function (cx, cy, m) { var f = [2.36, 1.74, 1.28, .9, .59, .34]; p.sky.slice(1).forEach(function (c, j) { L.push(['c', r1(cx), r1(cy), r1(f[j] * S * (m || 1)), c]); }); };
    var stars = function (lim) { if (B.flat) return; var g = rnd(11 + R(n * 7)), m = R(w * lim / 9000); for (var j = 0; j < m; j++) { var sx = g() * w, sy = g() * lim * .95, sr = [1, 1.4, 2][R(g() * 2)]; if (sx < B.tx && sy < B.top && sy > B.ty) continue; if (Math.hypot(sx - x, sy - y) < S * 1.0) continue; L.push(['c', r1(sx), r1(sy), sr, '#ffffff', .8]); } };
    var hills = function (d) { if (B.flat) return; d = d || [.03, -.07, .02, -.03, .05, -.02]; var a = S * .34, y1 = G, y2 = G + S * .15;
      L.push(['f', ['M', 0, r1(y1 + a * d[0] * 4), 'C', r1(w * .2), r1(y1 + a * d[1] * 5), r1(w * .34), r1(y1 + a * .42), r1(w * .55), r1(y1 + a * .16), 'C', r1(w * .74), r1(y1 - a * .1), r1(w * .86), r1(y1 - a * .3), w, r1(y1 - a * .12), 'L', w, h, 'L', 0, h, 'Z'], p.hill[0]]);
      L.push(['f', ['M', 0, r1(y2 + a * .1), 'C', r1(w * .22), r1(y2 - a * .28), r1(w * .36), r1(y2 + a * .22), r1(w * .58), r1(y2 - a * .02), 'C', r1(w * .76), r1(y2 - a * .2), r1(w * .88), r1(y2 + a * .05), w, r1(y2 - a * .16), 'L', w, h, 'L', 0, h, 'Z'], p.hill[1]]); };
    var spot = function (cx, cy) { L.push(['c', r1(cx), r1(cy), r1(S * .062), '#ffffff'], ['o', r1(cx), r1(cy), r1(S * .1), '#ffffff', r1(S * .017)]); };
    var lw = S * .035;

    if (n === 6) {
      rings(x, y); stars(G);
      L.push(['l', line([[x - 1.05 * S, y + .98 * S], [x - .4 * S, y + .374 * S]]), p.b, r1(lw * .9)], ['l', line([[x - .2 * S, y + .187 * S], [x + .95 * S, y - .887 * S]]), '#ffffff', r1(lw * .72), 1, [r1(S * .01), r1(S * .075)]]);
      k = Math.min(1, Math.max(.3, (y - B.top - lw * 2.5) / (.95 * S))); L.push(['l', line([[x - 1.02 * S * k, y - .95 * S * k], [x + .92 * S, y + .857 * S]]), p.a, r1(lw)]); spot(x, y); hills(); at = [x - .47 * S, y + .44 * S, .52, 47];
    } else if (n === 1) {
      var hy = G + S * .02, by = y + S * .2, u = S * .15; rings(x, hy, 1.04); stars(G);
      hills();
      L.push(['f', poly([[x, by], [x - S * .15, hy + S * .1], [x + S * .15, hy + S * .1]]), p.hill[1]], ['f', round(x - S * .62, by - S * .02, S * 1.24, S * .045, S * .02), '#ffffff'], ['c', r1(x), r1(by), r1(S * .04), p.a]);
      [[-.52, 0], [-.34, 0]].forEach(function (b) { L.push(['f', round(x + b[0] * S - u * .08, by - S * .02 - u * 1.12, u * 1.06, u * 1.06, u * .18), p.a]); var c = [x + b[0] * S + u * .45, by - S * .02 - u * .59], e = u * .2; L.push(['l', line([[c[0] - e, c[1] - e], [c[0] + e, c[1] + e]]), p.hill[1], r1(u * .13)], ['l', line([[c[0] + e, c[1] - e], [c[0] - e, c[1] + e]]), p.hill[1], r1(u * .13)]); });
      for (k = 0; k < 6; k++) { i = k % 3; q = (k / 3) | 0; L.push(['f', round(x + S * (.235 + i * .115), by - S * .02 - S * .105 * (q + 1), S * .1, S * .092, S * .018), p.sky[6]]); }
      at = [x + .04 * S, y - .26 * S, .54, 18];
    } else if (n === 2) {
      var sq = function (r, a) { var o = [], m; for (m = 0; m < 4; m++) o.push([x + r * cos(a + m * PI / 2), y + r * sin(a + m * PI / 2)]); return poly(o); };
      [2.9, 2.1, 1.52, 1.1, .78, .5].forEach(function (f, j) { L.push(['f', sq(f * S, PI / 4 + (5 - j) * .21), p.sky[j + 1]]); }); stars(G);
      var fl = function (s) { return [[.3, .4], [.3, -.34], [.68, -.34], [.68, -.04], [.42, -.04], [.42, .4]].map(function (c) { return [x + s * c[0] * S, y + c[1] * S]; }); };
      L.push(['l', line([[x, y - .56 * S], [x, G + S * .1]]), '#ffffff', r1(lw * .6), 1, [r1(S * .03), r1(S * .06)]]);
      L.push(['f', poly(fl(-1)), p.a], ['f', poly(fl(1)), p.b]); hills(); at = [x, y + .04 * S, .5, 0];
    } else if (n === 3) {
      var tr = function (cx, cy, r) { return poly([[cx, cy - r], [cx + r * .98, cy + r * .72], [cx - r * .98, cy + r * .72]]); };
      [2.9, 2.12, 1.55, 1.1, .74, .44].forEach(function (f, j) { L.push(['f', tr(x, y + S * .02, f * S), p.sky[j + 1]]); }); stars(G);
      var pk = function (cx, r, c, snow) { L.push(['f', poly([[cx, G - r], [cx + r * .9, G + S * .3], [cx - r * .9, G + S * .3]]), c]); if (snow) { var t = r * .34, d = t * (r * .9) / (r + S * .3); L.push(['f', poly([[cx, G - r], [cx + d, G - r + t], [cx + d * .3, G - r + t * .72], [cx, G - r + t * 1.05], [cx - d * .36, G - r + t * .72], [cx - d, G - r + t]]), snow]); } };
      pk(x + .62 * S, .3 * S, '#3f6b14'); pk(x - .72 * S, .42 * S, '#3f6b14', '#ffffff'); pk(x - .1 * S, .26 * S, '#2f5010');
      hills(); at = [x + .02 * S, y + .02 * S, .56, 24];
    } else if (n === 4) {
      rings(x + S * .06, y - S * .12); stars(G - S * .4);
      var X0 = -10, X1 = w + 10, m4 = -.62, yl = function (xx) { return y + S * .42 + m4 * (xx - x); };
      var st = S * .3, xs = x - S * .45; L.push(['f', poly([[X0, yl(X0)], [X1, yl(X1)], [X1, h], [X0, h]]), p.hill[0]]);
      for (k = 0; k < 3; k++) { var a0 = xs + k * st; L.push(['f', poly([[a0, yl(a0)], [a0 + st, yl(a0 + st)], [a0 + st, yl(a0)]]), k === 1 ? '#c97c12' : '#8d4d08'], ['l', line([[a0, yl(a0)], [a0 + st, yl(a0)], [a0 + st, yl(a0 + st)]]), p.b, r1(lw * .5), 1, [r1(S * .012), r1(S * .045)]]); }
      L.push(['l', line([[X0, yl(X0)], [X1, yl(X1)]]), p.a, r1(lw * 1.05)]);
      if (!B.flat) L.push(['f', ['M', 0, r1(G + S * .2), 'C', r1(w * .3), r1(G + S * .08), r1(w * .5), r1(G + S * .24), r1(w * .7), r1(G + S * .12), 'C', r1(w * .85), r1(G + S * .04), r1(w * .95), r1(G + S * .1), w, r1(G + S * .08), 'L', w, h, 'L', 0, h, 'Z'], p.hill[1]]);
      at = [x - .24 * S, yl(x - .24 * S) - .32 * S, .54, 57];
    } else if (n === 5) {
      rings(x, y + S * .1); stars(G);
      var par = function (xx) { return y - .3 * S + 1.5 * (xx - x) * (xx - x) / S; }, pts = [], xx; for (xx = x - .9 * S; xx <= x + .9 * S; xx += S * .05) pts.push([xx, par(xx)]);
      var cut = pts.filter(function (c) { return c[0] <= x - .2 * S; }), rest = pts.filter(function (c) { return c[0] >= x + .14 * S; });
      L.push(['l', line(cut), p.a, r1(lw * 1.05)], ['l', line(rest), '#ffffff', r1(lw * .75), 1, [r1(S * .01), r1(S * .072)]]);
      [-.42, .42].forEach(function (d) { L.push(['c', r1(x + d * S), r1(par(x + d * S)), r1(S * .05), '#ffffff']); }); L.push(['l', line([[x - .42 * S, par(x - .42 * S)], [x - .42 * S, G + S * .1]]), '#ffffff', r1(lw * .45), .8, [r1(S * .02), r1(S * .04)]], ['l', line([[x + .42 * S, par(x + .42 * S)], [x + .42 * S, G + S * .1]]), '#ffffff', r1(lw * .45), .8, [r1(S * .02), r1(S * .04)]]);
      var wv = function (y0, am, wl, ph, c) { if (B.flat) return; var o = ['M', 0, r1(y0 + am * sin(ph))], q2; for (q2 = 0; q2 <= w + wl / 8; q2 += wl / 12) o.push('L', r1(q2), r1(y0 + am * sin(ph + q2 / wl * 2 * PI))); o.push('L', w + 40, h, 'L', 0, h, 'Z'); L.push(['f', o, c]); };
      wv(G + S * .02, S * .06, S * .95, .4, p.hill[0]); wv(G + S * .17, S * .045, S * .7, 2.2, p.hill[1]); at = [x + .0 * S, par(x) + .0 * S, .56, 82];
    } else if (n === 7) {
      rings(x + S * .16, y - S * .16); var g7 = rnd(5), f7 = function (xx) { return y + .04 * S - .66 * (xx - x); };
      [[-1.25, .1, .05], [-1.12, -.14, .035], [-.95, -.17, .06], [-.86, .15, .045], [-.72, -.22, .035], [-.62, .16, .075], [-.5, -.2, .05], [-.42, .2, .035], [-.3, -.34, .06], [-.16, .32, .045], [.06, -.36, .035], [.2, .2, .07], [.34, .24, .035], [.4, -.18, .055], [.52, .14, .045], [.66, -.17, .055], [.74, .12, .045], [.92, -.1, .06], [1.02, .17, .04]].forEach(function (c, j) { L.push(['c', r1(x + c[0] * S), r1(f7(x + c[0] * S) + c[1] * S), r1(c[2] * S), j % 3 === 1 ? p.b : j % 3 ? p.sky[6] : p.sky[5]]); });
      L.push(['l', line([[x - 1.6 * S, f7(x - 1.6 * S)], [x - .2 * S, f7(x - .2 * S)]]), p.a, r1(lw)], ['l', line([[x + .16 * S, f7(x + .16 * S)], [x + 1.4 * S, f7(x + 1.4 * S)]]), p.a, r1(lw * .75), 1, [r1(S * .01), r1(S * .072)]]);
      hills(); at = [x - .02 * S, f7(x - .02 * S), .58, 56];
    } else if (n === 7.5) {
      var N = 24, d0 = 1.05, cx = x, cy = y + S * .02; L.push(['c', r1(cx), r1(cy), r1(far), p.sky[1]]);
      for (k = 0; k < N; k += 2) { var a1 = d0 + k * 2 * PI / N, a2 = a1 + 2 * PI / N; L.push(['f', poly([[cx, cy], [cx + far * cos(a1), cy + far * sin(a1)], [cx + far * cos(a2), cy + far * sin(a2)]]), p.sky[2]]); }
      [[.92, 3], [.62, 4], [.36, 5]].forEach(function (c) { L.push(['c', r1(cx), r1(cy), r1(c[0] * S), p.sky[c[1]]]); });
      var dy = S * .27, sl = -.0, tx = .55, seg = function (yy) { return cx + (cy - yy) * tx; }; [-1, 1].forEach(function (s) { L.push(['l', line([[B.flat || !B.ph ? cx - 1.15 * S : -10, cy + s * dy], [w + 10, cy + s * dy]]), p.b, r1(lw)]); });
      var th = Math.atan2(1, tx), wedge = function (yy, a0, a1, c) { var ax = seg(yy), r = S * .17, o = [[ax, yy]], t; for (t = 0; t <= 12; t++) { var an = a0 + (a1 - a0) * t / 12; o.push([ax + r * cos(an), yy - r * sin(an)]); } L.push(['f', poly(o), c]); };
      wedge(cy - dy, 0, th, p.a); wedge(cy + dy, 0, th, p.a); wedge(cy - dy, PI, PI + th, '#ff7a5c'); wedge(cy + dy, PI, PI + th, '#ff7a5c');
      L.push(['l', line([[seg(cy + S), cy + S], [seg(cy - .5 * S), cy - .5 * S]]), '#ffffff', r1(lw)], ['l', line([[seg(cy - .8 * S), cy - .8 * S], [seg(cy - 1.8 * S), cy - 1.8 * S]]), '#ffffff', r1(lw * .75), 1, [r1(S * .01), r1(S * .072)]]);
      hills(); at = [seg(cy - .62 * S), cy - .62 * S, .44, 29];
    } else if (n === 8) {
      var r0 = S * .085, by8 = G + S * .02, bx = x - S * .02; [32, 16, 8, 4, 2, 1].forEach(function (f, j) { L.push(['c', r1(bx + (f - 1) * r0 * .12), r1(by8 - f * r0), r1(f * r0), p.sky[j + 1]]); }); stars(G * .8);
      [1, 2, 4, 8].forEach(function (c, j) { var bw = S * .13, xx8 = x + S * (.24 + j * .16), u8 = S * .062; for (var m = 0; m < c; m++) L.push(['f', round(xx8, G + S * .02 - (m + 1) * u8, bw, u8 * .86, S * .012), [p.a, p.b, '#ff9ed2', '#6fe3ff'][j]]); });
      hills(); at = [x + .3 * S, y - .2 * S, .52, 34];
    } else if (n === 9) {
      rings(x + S * .12, y - S * .06); stars(G);
      [[-.86, .34, '#c9702c', '#8f4a1c'], [.86, .24, '#c9702c', '#8f4a1c']].forEach(function (c) { var cx9 = x + c[0] * S, r = c[1] * S; L.push(['f', poly([[cx9, G - r], [cx9 + r * 1.05, G + S * .2], [cx9 - r * 1.05, G + S * .2]]), c[2]], ['f', poly([[cx9, G - r], [cx9 + r * 1.05, G + S * .2], [cx9 + r * .28, G + S * .2]]), c[3]]); });
      var u9 = S * .115, A9 = [x - .2 * S, y + .34 * S], B9 = [A9[0] + 4 * u9, A9[1]], C9 = [B9[0], B9[1] - 3 * u9];
      var gridsq = function (o, e1, e2, m, c, c2) { var a = [o[0], o[1]], z = function (i, j) { return [a[0] + e1[0] * i + e2[0] * j, a[1] + e1[1] * i + e2[1] * j]; }; L.push(['f', poly([z(0, 0), z(m, 0), z(m, m), z(0, m)]), c]); for (var t = 1; t < m; t++) { L.push(['l', line([z(t, 0), z(t, m)]), c2, r1(S * .008)], ['l', line([z(0, t), z(m, t)]), c2, r1(S * .008)]); } };
      gridsq(A9, [u9, 0], [0, u9], 4, p.a, '#a85a1c'); gridsq(B9, [0, -u9], [u9, 0], 3, '#6fe3ff', '#1b7a94'); gridsq(A9, [u9 * .8, -u9 * .6], [-u9 * .6, -u9 * .8], 5, '#ff7a5c', '#a5301c');
      L.push(['f', poly([A9, B9, C9]), '#ffffff'], ['l', line([[B9[0] - S * .055, B9[1]], [B9[0] - S * .055, B9[1] - S * .055], [B9[0], B9[1] - S * .055]]), p.hill[1], r1(S * .014)]);
      hills(); at = [x + .5 * S, y - .36 * S, .46, 38];
    } else if (n === 10) {
      stars(G); L.push(['c', r1(x), r1(y), r1(S * 1.5), p.sky[1]], ['c', r1(x), r1(y), r1(S * 1.08), p.sky[2]]);
      var sx = x + .3 * S, sy = y - .22 * S, sr = .34 * S; L.push(['c', r1(sx), r1(sy), r1(sr), '#ff7a5c'], ['f', half(sx, sy, sr, sr, false).concat(half(sx, sy, sr, sr * .28, false).slice(0, 0)).concat(['Z']), '#d9472f'], ['f', ell(sx, sy, sr, sr * .28), '#ff9a7c'], ['l', line([[sx, sy], [sx + sr, sy]]), '#ffffff', r1(lw * .5), 1, [r1(S * .02), r1(S * .035)]], ['c', r1(sx), r1(sy), r1(S * .022), '#ffffff']);
      var cx1 = x + .42 * S, cy1 = y + .52 * S, cr = .2 * S, ch = .42 * S; L.push(['f', poly([[cx1, cy1 - ch], [cx1 + cr, cy1], [cx1 - cr, cy1]]), p.a], ['f', half(cx1, cy1 - 1, cr, cr * .28, false).concat(['Z']), p.a], ['f', ['M', r1(cx1), r1(cy1 - ch), 'L', r1(cx1 + cr), r1(cy1 - 1), 'Q', r1(cx1 + cr * .95), r1(cy1 + cr * .24), r1(cx1 + cr * .3), r1(cy1 + cr * .26), 'Z'], '#e0a01c']);
      var qx = x - .34 * S, qy = y + .5 * S, qr = .19 * S, qh = .36 * S; L.push(['f', box4(qx - qr, qy - qh, qr * 2, qh), p.b], ['f', half(qx, qy, qr, qr * .28, false).concat(['Z']), p.b], ['f', box4(qx + qr * .3, qy - qh, qr * .7, qh), '#33b3d4'], ['f', ell(qx, qy - qh, qr, qr * .28), '#c4f5ff']);
      hills(); at = [x - .36 * S, y - .3 * S, .56, 40];
    } else if (n === 11) {
      var ax1 = x - .92 * S, fx1 = w + far; [64, 50, 37, 25, 14].forEach(function (g, j) { var t = Math.tan(g * PI / 180), x1 = ax1 + j * .2 * S; L.push(['f', poly([[x1, y], [fx1, y - t * (fx1 - x1)], [fx1, y + t * (fx1 - x1)]]), p.sky[j + 1]]); }); stars(G);
      var oy = y + .34 * S, ox = x - .4 * S; L.push(['l', line([[B.ph ? -10 : x - .72 * S, oy], [w + 10, oy]]), '#ffffff', r1(lw * .8)]); for (k = B.ph ? -4 : -1; k < 9; k++) L.push(['l', line([[ox + k * .24 * S, oy - S * .05], [ox + k * .24 * S, oy + S * .05]]), '#ffffff', r1(lw * .6)]);
      q = Math.min(w - .16 * S, x + .98 * S); L.push(['l', line([[ox, oy], [q - .1 * S, oy]]), p.a, r1(lw * 2.3)], ['f', poly([[q + .12 * S, oy], [q - .12 * S, oy - .15 * S], [q - .12 * S, oy + .15 * S]]), p.a], ['c', r1(ox), r1(oy), r1(S * .1), p.a], ['c', r1(ox), r1(oy), r1(S * .057), p.sky[1]]);
      hills(); at = [x + .2 * S, y - .14 * S, .54, 72];
    } else if (n === 12) {
      var u12 = [cos(-.62), sin(-.62)], v12 = [-u12[1], u12[0]], at12 = function (a, b) { return [x + (a * u12[0] + b * v12[0]) * S, y + (a * u12[1] + b * v12[1]) * S]; }, fr12 = far / S * 1.6;
      [1.75, 1.18, .74, .4].forEach(function (f, j) { L.push(['f', poly([at12(-fr12, -f), at12(fr12, -f), at12(fr12, f), at12(-fr12, f)]), p.sky[j + 1]]); }); stars(G);
      L.push(['l', line([at12(-fr12, -.4), at12(fr12, -.4)]), p.b, r1(lw * 1.05)], ['l', line([at12(-fr12, .4), at12(fr12, .4)]), p.b, r1(lw * 1.05)], ['l', line([at12(.34, -1.5), at12(.34, 1.3)]), p.a, r1(lw * .85), 1, [r1(S * .01), r1(S * .072)]], ['l', line([at12(.34, .26), at12(.2, .26), at12(.2, .4)]), p.a, r1(lw * .6)], ['l', line([at12(.34, -.54), at12(.2, -.54), at12(.2, -.4)]), p.a, r1(lw * .6)]);
      hills(); q = at12(-.14, -.02); at = [q[0], q[1], .56, 54];
    } else if (n === 13) {
      L.push(['f', box4(-10, -10, w + 20, h + 20), p.sky[1]]); var m1 = -.5, m2 = .82, f13 = function (m, c, xx) { return y + c * S + m * (xx - x); };
      L.push(['f', poly([[-10, f13(m1, .42, -10)], [w + 10, f13(m1, .42, w + 10)], [w + 10, -far], [-10, -far]]), p.sky[3]], ['f', poly([[-10, f13(m2, .42, -10)], [w + 10, f13(m2, .42, w + 10)], [w + 10, -far], [-10, -far]]), p.sky[4], .62]); stars(G * .9);
      L.push(['l', line([[-10, f13(m1, .42, -10)], [w + 10, f13(m1, .42, w + 10)]]), p.a, r1(lw)], ['l', line([[-10, f13(m2, .42, -10)], [w + 10, f13(m2, .42, w + 10)]]), p.b, r1(lw * .8), 1, [r1(S * .01), r1(S * .075)]]); spot(x, y + .42 * S); hills(); at = [x + .04 * S, y - .2 * S, .58, 20];
    } else if (n === 14) {
      rings(x + .46 * S, y - (B.ph ? 0 : .4) * S, B.ph ? .96 : 1.06); stars(G); var u14 = S * .05, w14 = S * .2, x14 = x - .74 * S, b14 = G + S * .03, c14 = [p.sky[5], '#6fe3ff', '#ff9a4d', '#ff7a5c', p.a], top14 = function (e) { return b14 - u14 * Math.pow(2, e); }, p14 = [];
      for (k = 0; k < 5; k++) L.push(['f', round(x14 + k * w14 * 1.16, top14(k), w14, u14 * Math.pow(2, k) + S * .06, S * .022), c14[k]]);
      for (k = -1.2; k <= 4.28; k += .16) p14.push([x14 + w14 * .5 + k * w14 * 1.16, top14(k) - S * .075]); L.push(['l', line(p14), '#ffffff', r1(lw * .8)]); q = p14[p14.length - 1]; hills(); at = [q[0] + .04 * S, Math.max((B.ph || B.flat ? B.top : 0) + (B.ph ? .3 : .2) * S, q[1] - .17 * S), .54, 16];
    } else if (n === 15) {
      rings(x - .1 * S, y + .1 * S); stars(G); var b15 = G + S * .03, h15 = S * .5, w15 = S * .13;
      hills([.02, -.02, .01, -.01, .02, -.01]);
      [[-.86, 62], [-.58, 47], [-.3, 31], [-.02, 15], [.24, 0], [.48, 0], [.72, 0]].forEach(function (c, j) { if (!B.ph && !B.flat && x - S < w * .55 && j < 2) return; var g = c[1] * PI / 180, ux = [cos(g), sin(g)], uy = [sin(g), -cos(g)], o = [x + c[0] * S, b15], z = function (i, t) { return [o[0] + ux[0] * i - (i < 0 ? 0 : 0) + uy[0] * t, o[1] + (g ? ux[1] * i : 0) + uy[1] * t]; }, c0 = j === 3 ? p.a : p.b, m = h15 * .5;
        L.push(['f', poly([z(-w15, 0), z(0, 0), z(0, h15), z(-w15, h15)]), c0], ['l', line([z(-w15 * .82, m), z(-w15 * .18, m)]), p.hill[1], r1(S * .014)]); [[.25], [.75]].forEach(function (d, i) { (i === (j % 2) ? [-.68, -.32] : [-.5]).forEach(function (e) { var t = z(w15 * e, h15 * d[0]); L.push(['c', r1(t[0]), r1(t[1]), r1(S * .016), p.hill[1]]); }); }); });
      at = [x - .5 * S, y - .22 * S, .54, 62];
    } else {
      rings(x, G, 1.0); stars(G); hills();
      var ny = G + S * .02, st0 = S * .24, x0 = x - st0 * 3; for (k = 0; k < 7; k++) L.push(['l', line([[x0 + k * st0, ny - S * .05], [x0 + k * st0, ny + S * .05]]), '#ffffff', r1(lw * .8)]); L.push(['l', line([[-10, ny], [w + 10, ny]]), '#ffffff', r1(lw)]);
      [0, 1, 2].forEach(function (j) { var xa = x0 + (j * 2) * st0, ra = st0; L.push(['l', half(xa + ra, ny - S * .06, ra, ra * 1.25, true), p.a, r1(lw * .9), 1, [r1(S * .01), r1(S * .065)]]); }); at = [x, ny - .52 * S, .56, 55];
    }
    return { base: p.sky[0], list: L, atom: at && { x: r1(at[0]), y: r1(at[1]), size: r1(at[2] * S), rot: at[3], front: true } };
  }
  function num(v) { return String(v); }
  function d(path) { return path.join(' '); }
  function svg(list, w, h) {
    return '<svg aria-hidden="true" width="' + w + '" height="' + h + '" viewBox="0 0 ' + w + ' ' + h + '" stroke-linecap="round" stroke-linejoin="round">' + list.map(function (s) {
      if (s[0] === 'c') return '<circle cx="' + s[1] + '" cy="' + s[2] + '" r="' + s[3] + '" fill="' + s[4] + '"' + (s[5] != null ? ' opacity="' + s[5] + '"' : '') + '/>';
      if (s[0] === 'o') return '<circle cx="' + s[1] + '" cy="' + s[2] + '" r="' + s[3] + '" fill="none" stroke="' + s[4] + '" stroke-width="' + s[5] + '"' + (s[6] != null ? ' opacity="' + s[6] + '"' : '') + '/>';
      if (s[0] === 'f') return '<path d="' + d(s[1]) + '" fill="' + s[2] + '"' + (s[3] != null ? ' opacity="' + s[3] + '"' : '') + '/>';
      return '<path d="' + d(s[1]) + '" fill="none" stroke="' + s[2] + '" stroke-width="' + s[3] + '"' + (s[4] != null ? ' opacity="' + s[4] + '"' : '') + (s[5] ? ' stroke-dasharray="' + s[5].join(' ') + '"' : '') + '/>';
    }).join('') + '</svg>';
  }
  return { P: P, scene: scene, svg: svg };
})();
