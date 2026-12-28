/* ===================== Book worlds (Dec 28 2026): in Atom Reading every book opens onto a place =====================
   Made the same way as WorldArt in Math (same box, same shape list), so the website and the iPhone app draw the same picture.
   PageArt.pick(id) says which place a book gets. Only add places at the end. */
var PageArt = (function () {
  'use strict';
  var P = [
    { name: 'Snow trail', band: '#2f5f9c', sky: ['#0e1d38', '#15294d', '#1d3b69', '#2b558c', '#4a7fbd', '#9ac5ee', '#eef7ff'], hill: ['#14284a', '#0a1428'], a: '#ffb45e', b: '#eef7ff' },
    { name: 'Lighthouse', band: '#14838c', sky: ['#04232c', '#073541', '#0b4e5c', '#10717e', '#23a4a8', '#80dcd0', '#e6fbf1'], hill: ['#063741', '#02161b'], a: '#ff7a5c', b: '#ffffff' },
    { name: 'City', band: '#7a33b5', sky: ['#1e0c3e', '#2f125b', '#481b80', '#6d2ba8', '#a34cd2', '#e68be1', '#ffdaed'], hill: ['#33135f', '#13062b'], a: '#ffd34d', b: '#ffffff' },
    { name: 'Desert', band: '#d25a24', sky: ['#34100a', '#551a0f', '#842b14', '#bb471c', '#ee7a35', '#ffb56b', '#ffe9c7'], hill: ['#6b2311', '#220804'], a: '#ffd34d', b: '#ffffff' },
    { name: 'Forest', band: '#2a8f43', sky: ['#07240f', '#0c3819', '#145326', '#1f7a38', '#46ab55', '#a6dd86', '#f0fbcf'], hill: ['#0d3d1b', '#041509'], a: '#ffb45e', b: '#ffffff' },
    { name: 'Far planet', band: '#4a40b4', sky: ['#0c0b2e', '#14124b', '#201c6e', '#362f9b', '#6056d1', '#a8a0f6', '#edeaff'], hill: ['#1b185f', '#080720'], a: '#7df0d0', b: '#ffffff' },
    { name: 'Castle', band: '#c23a74', sky: ['#2e0820', '#4a0d33', '#74144c', '#a8256a', '#e0508a', '#ff9cae', '#ffe3d6'], hill: ['#5a113e', '#1c0413'], a: '#ffd34d', b: '#ffffff' }
  ];
  var R = Math.round, r1 = function (v) { return R(v * 10) / 10; }, PI = Math.PI;
  function poly(p) { var o = []; p.forEach(function (q, i) { o.push(i ? 'L' : 'M', r1(q[0]), r1(q[1])); }); o.push('Z'); return o; }
  function line(p) { var o = []; p.forEach(function (q, i) { o.push(i ? 'L' : 'M', r1(q[0]), r1(q[1])); }); return o; }
  function box4(x, y, w, h) { return poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]]); }
  function rnd(seed) { return function () { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }; }
  function pick(id) { var h = 7, s = String(id || ''); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h % P.length; }

  function scene(n, B) {
    n = P[+n] ? +n : 0; var p = P[n], w = B.w, h = B.h, S = B.s, x = B.fx, y = B.fy, G = B.ground, L = [], at, g = rnd(19 + n * 31), i;
    var F = function (path, c, o) { L.push(o == null ? ['f', path, c] : ['f', path, c, o]); }, D = function (path, c, lw, o, d) { L.push(['l', path, c, r1(lw), o == null ? 1 : o].concat(d ? [d] : [])); }, C = function (a, b, r, c, o) { L.push(o == null ? ['c', r1(a), r1(b), r1(r), c] : ['c', r1(a), r1(b), r1(r), c, o]); };
    var rings = function (cx, cy, m) { [2.5, 1.86, 1.34, .92, .58, .31].forEach(function (f, j) { C(cx, cy, f * S * (m || 1), p.sky[j + 1]); }); };
    var stars = function (lim) { var m = R(w * lim / 8000); for (var j = 0; j < m; j++) { var sx = g() * w, sy = g() * lim * .95, sr = [1, 1.4, 2][R(g() * 2)]; if (sx < B.tx && sy < B.top && sy > B.ty || Math.hypot(sx - x, sy - y) < S * .95) continue; C(sx, sy, sr, '#ffffff', .8); } };
    var hills = function () { var a = S * .34, y1 = G, y2 = G + S * .15;
      F(['M', 0, r1(y1 + a * .1), 'C', r1(w * .2), r1(y1 - a * .35), r1(w * .34), r1(y1 + a * .42), r1(w * .55), r1(y1 + a * .16), 'C', r1(w * .74), r1(y1 - a * .1), r1(w * .86), r1(y1 - a * .3), w, r1(y1 - a * .12), 'L', w, h, 'L', 0, h, 'Z'], p.hill[0]);
      F(['M', 0, r1(y2 + a * .1), 'C', r1(w * .22), r1(y2 - a * .28), r1(w * .36), r1(y2 + a * .22), r1(w * .58), r1(y2 - a * .02), 'C', r1(w * .76), r1(y2 - a * .2), r1(w * .88), r1(y2 + a * .05), w, r1(y2 - a * .16), 'L', w, h, 'L', 0, h, 'Z'], p.hill[1]); };
    var pine = function (cx, by, t, c) { for (var j = 0; j < 3; j++) { var q = t * (.5 - j * .12), top = by - t * (.42 + j * .29); F(poly([[cx - q * .62, by - t * (.12 + j * .25)], [cx, top - t * .06], [cx + q * .62, by - t * (.12 + j * .25)]]), c); } F(box4(cx - t * .035, by - t * .14, t * .07, t * .16), c); };
    var peak = function (cx, by, t, c, cap) { var a = t * .78; F(poly([[cx - a, by], [cx, by - t], [cx + a, by]]), c); if (cap) F(poly([[cx - a * .3, by - t * .7], [cx, by - t], [cx + a * .3, by - t * .7], [cx + a * .13, by - t * .62], [cx, by - t * .72], [cx - a * .14, by - t * .6]]), cap); };
    var low = G + S * .06, u;

    if (n === 0) {
      rings(x, y); stars(G);
      peak(x - S * .98, low, S * .74, p.sky[2], p.sky[5]); peak(x + S * .78, low, S * .92, p.sky[2], p.sky[5]); peak(x - S * .22, low, S * .56, p.sky[3], p.b);
      F(box4(0, low, w, h - low), p.hill[0]); for (i = -7; i <= 9; i++) pine(x + i * S * .235 + (g() - .5) * S * .07, low + S * .05, S * (.2 + g() * .1), p.hill[0]);
      hills(); u = S * .25; var cx = x + S * .5, cy = G + S * .1;
      F(box4(cx - u * .62, cy - u * .62, u * 1.24, u * .72), p.hill[1]); F(poly([[cx - u * .82, cy - u * .58], [cx, cy - u * 1.18], [cx + u * .82, cy - u * .58]]), p.b); F(box4(cx + u * .3, cy - u * 1.16, u * .17, u * .4), p.hill[1]); F(box4(cx - u * .4, cy - u * .42, u * .3, u * .3), p.a); F(box4(cx + u * .08, cy - u * .42, u * .26, u * .5), p.a, .35);
      pine(x - S * .62, G + S * .2, S * .42, p.hill[1]); pine(x - S * .86, G + S * .16, S * .3, p.hill[1]);
      at = [x - S * .12, y + S * .06, .5, 34];
    } else if (n === 1) {
      rings(x, y); stars(y + S * .4); var W0 = G - S * .16;
      F(box4(0, W0, w, h - W0), p.sky[2]); for (i = 0; i < 13; i++) { var wy = W0 + S * (.05 + g() * .3), wx = g() * w, ww = S * (.12 + g() * .3); D(line([[wx, wy], [wx + ww, wy]]), i % 3 ? p.sky[3] : p.sky[4], S * .018); }
      u = S * .3; var lx = x - S * .78, ly = W0 + S * .1; F(['M', r1(lx - u * 1.5), r1(ly + u * .3), 'Q', r1(lx - u * .9), r1(ly - u * .5), r1(lx), r1(ly - u * .42), 'Q', r1(lx + u), r1(ly - u * .4), r1(lx + u * 1.6), r1(ly + u * .3), 'Z'], p.hill[0]);
      F(poly([[lx, ly - u * 2.55], [lx + S * 2.4, ly - u * 3.6], [lx + S * 2.4, ly - u * 1.3]]), '#fff6c8', .3);
      F(poly([[lx - u * .3, ly - u * .35], [lx - u * .19, ly - u * 2.3], [lx + u * .19, ly - u * 2.3], [lx + u * .3, ly - u * .35]]), '#ffffff'); [.75, 1.4].forEach(function (k) { var a = .3 - k * .054, b = .3 - (k + .32) * .054; F(poly([[lx - u * a, ly - u * (.35 + k)], [lx - u * b, ly - u * (.67 + k)], [lx + u * b, ly - u * (.67 + k)], [lx + u * a, ly - u * (.35 + k)]]), p.a); });
      F(box4(lx - u * .27, ly - u * 2.36, u * .54, u * .1), p.hill[1]); F(box4(lx - u * .15, ly - u * 2.72, u * .3, u * .37), '#ffe27a'); F(poly([[lx - u * .26, ly - u * 2.7], [lx, ly - u * 3.02], [lx + u * .26, ly - u * 2.7]]), p.a);
      var bx = x + S * .52, b0 = W0 + S * .16; F(poly([[bx - u * .5, b0], [bx + u * .5, b0], [bx + u * .32, b0 + u * .24], [bx - u * .34, b0 + u * .24]]), p.a); F(poly([[bx - u * .02, b0 - u * .1], [bx - u * .02, b0 - u * 1.15], [bx + u * .5, b0 - u * .1]]), '#ffffff'); F(poly([[bx - u * .1, b0 - u * .1], [bx - u * .1, b0 - u * .95], [bx - u * .44, b0 - u * .1]]), p.sky[5]);
      hills(); at = [x + S * .02, y + S * .02, .5, 40];
    } else if (n === 2) {
      rings(x, y); stars(G);
      var row = function (by, c, hi, wide, lit, seed) { var q = rnd(seed), px = -S * .1; while (px < w + S * .1) { var bw = S * wide * (.7 + q() * .7), bh = S * hi * (.45 + q() * .6), d = Math.abs(px + bw / 2 - x) / S; if (d < .55) bh *= .55 + d * .5; F(box4(px, by - bh, bw + 1, bh + S * .4), c); if (q() > .6) F(box4(px + bw * .46, by - bh - S * .12, bw * .07, S * .13), c); if (q() > .72) F(poly([[px + bw * .12, by - bh], [px + bw * .5, by - bh - S * .1], [px + bw * .88, by - bh]]), c);
          if (lit) for (var a = 0; a < 4; a++) for (var b = 0; b < 8; b++) { if (q() > .42) continue; var wx = px + bw * (.16 + a * .2), wy = by - bh + S * (.05 + b * .072); if (wy < by - S * .03) F(box4(wx, wy, bw * .1, S * .032), p.a, .92); } px += bw; } };
      row(low, p.sky[2], 1.05, .24, 0, 5); row(low + S * .03, p.hill[0], .72, .27, 1, 23); hills();
      at = [x - S * .04, y - S * .02, .5, 38];
    } else if (n === 3) {
      rings(x, y); stars(y);
      var mesa = function (cx, by, a, t, c) { F(poly([[cx - a, by], [cx - a * .74, by - t * .7], [cx - a * .6, by - t], [cx + a * .52, by - t], [cx + a * .68, by - t * .66], [cx + a, by]]), c); };
      mesa(x - S * .95, low, S * .5, S * .62, p.sky[2]); mesa(x + S * .92, low, S * .62, S * .46, p.sky[2]); mesa(x + S * .3, low, S * .22, S * .4, p.sky[3]); D(line([[x - S * 1.3, low - S * .3], [x - S * .62, low - S * .3]]), p.sky[3], S * .03); D(line([[x + S * .42, low - S * .22], [x + S * 1.4, low - S * .22]]), p.sky[3], S * .025);
      F(['M', 0, r1(low - S * .04), 'Q', r1(x - S * .5), r1(low - S * .2), r1(x + S * .1), r1(low), 'Q', r1(x + S * .8), r1(low + S * .1), w, r1(low - S * .06), 'L', w, h, 'L', 0, h, 'Z'], p.sky[3]);
      hills(); var cac = function (kx, by, t, c) { D(line([[kx, by], [kx, by - t]]), c, t * .2); D(['M', r1(kx), r1(by - t * .34), 'Q', r1(kx - t * .34), r1(by - t * .34), r1(kx - t * .34), r1(by - t * .7)], c, t * .15); D(['M', r1(kx), r1(by - t * .22), 'Q', r1(kx + t * .32), r1(by - t * .22), r1(kx + t * .32), r1(by - t * .56)], c, t * .15); };
      cac(x + S * .58, G + S * .16, S * .46, p.hill[1]); cac(x - S * .7, G + S * .12, S * .3, p.hill[1]); at = [x - S * .1, y + S * .02, .5, 40];
    } else if (n === 4) {
      rings(x, y); stars(y);
      F(box4(0, low - S * .02, w, h - low), p.sky[2]); for (i = -9; i <= 9; i++) pine(x + i * S * .21 + (g() - .5) * S * .1, low, S * (.42 + g() * .22), p.sky[2]); F(box4(0, low + S * .05, w, h - low), p.hill[0]); for (i = -8; i <= 8; i++) if (Math.abs(i) > 1) pine(x + i * S * .27 + (g() - .5) * S * .1, low + S * .07, S * (.5 + g() * .24), p.hill[0]);
      hills(); u = S * .34; var tx = x + S * .04, ty = G + S * .15; F(poly([[tx - u * .85, ty], [tx, ty - u * .98], [tx + u * .85, ty]]), p.a); F(poly([[tx - u * .3, ty], [tx, ty - u * .72], [tx + u * .3, ty]]), '#fff0b8'); D(line([[tx - u * .1, ty - u * 1.1], [tx, ty - u * .96], [tx + u * .1, ty - u * 1.1]]), p.hill[1], u * .07);
      pine(x - S * .74, G + S * .22, S * .78, p.hill[1]); pine(x + S * .8, G + S * .2, S * .68, p.hill[1]); at = [x + S * .02, y - S * .06, .48, 30];
    } else if (n === 5) {
      stars(G); [2.5, 1.86, 1.34].forEach(function (f, j) { C(x, y, f * S, p.sky[j + 1]); }); C(x, y, S * .56, p.sky[4]); F(['M', r1(x - S * .54), r1(y - S * .14), 'Q', r1(x), r1(y - S * .02), r1(x + S * .54), r1(y - S * .14), 'Q', r1(x + S * .57), r1(y), r1(x + S * .5), r1(y + S * .24), 'Q', r1(x), r1(y + S * .38), r1(x - S * .5), r1(y + S * .24), 'Q', r1(x - S * .57), r1(y), r1(x - S * .54), r1(y - S * .14), 'Z'], p.sky[5]);
      C(x - S * .2, y - S * .34, S * .07, p.sky[5]); C(x + S * .2, y + S * .42, S * .05, p.sky[5]); D(['M', r1(x - S * .52), r1(y + S * .2), 'C', r1(x - S * 1.2), r1(y + S * .5), r1(x - S * .6), r1(y + S * .56), r1(x + S * .1), r1(y + S * .22), 'C', r1(x + S * .9), r1(y - S * .16), r1(x + S * 1.2), r1(y - S * .52), r1(x + S * .5), r1(y - S * .3)], p.b, S * .05);
      var mx = x - S * .86, my = y - S * .5, mr = S * .11; if (!(mx - mr < B.tx && my - mr < B.top)) C(mx, my, mr, p.a); C(x + S * .92, y + S * .5, S * .15, p.sky[5]); C(x + S * .88, y + S * .46, S * .035, p.sky[4]); hills();
      [[-.7, .08, .12], [.2, .16, .16], [.72, .06, .09]].forEach(function (c) { var a = c[2] * S, ex = x + c[0] * S, ey = G + c[1] * S, k = .5523, b = a * .3; F(['M', r1(ex - a), r1(ey), 'C', r1(ex - a), r1(ey - b * k), r1(ex - a * k), r1(ey - b), r1(ex), r1(ey - b), 'C', r1(ex + a * k), r1(ey - b), r1(ex + a), r1(ey - b * k), r1(ex + a), r1(ey), 'C', r1(ex + a), r1(ey + b * k), r1(ex + a * k), r1(ey + b), r1(ex), r1(ey + b), 'C', r1(ex - a * k), r1(ey + b), r1(ex - a), r1(ey + b * k), r1(ex - a), r1(ey), 'Z'], p.sky[2]); });
      at = [x - S * .52, y + S * .72, .48, 52];
    } else {
      rings(x, y); stars(y);
      var kx = x + S * .16, ky = low - S * .06; F(['M', r1(kx - S * 1.5), r1(low + S * .2), 'C', r1(kx - S * .8), r1(low + S * .1), r1(kx - S * .7), r1(ky - S * .02), r1(kx - S * .34), r1(ky), 'L', r1(kx + S * .42), r1(ky), 'C', r1(kx + S * .8), r1(ky + S * .02), r1(kx + S * .9), r1(low + S * .1), r1(kx + S * 1.6), r1(low + S * .2), 'Z'], p.sky[2]);
      var tower = function (dx, a, t, c) { var q = kx + dx * S; a *= S; t *= S; F(box4(q - a, ky - t, a * 2, t + S * .04), c); F(poly([[q - a * 1.4, ky - t], [q, ky - t - a * 2.7], [q + a * 1.4, ky - t]]), p.a); D(line([[q, ky - t - a * 2.6], [q, ky - t - a * 3.6]]), p.hill[1], S * .012); F(poly([[q, ky - t - a * 3.6], [q + a * 1.1, ky - t - a * 3.25], [q, ky - t - a * 2.95]]), p.b); F(box4(q - a * .26, ky - t * .72, a * .52, a * .8), '#ffe27a'); };
      F(box4(kx - S * .3, ky - S * .3, S * .68, S * .34), p.hill[0]); for (i = 0; i < 6; i++) F(box4(kx - S * .3 + i * S * .122, ky - S * .36, S * .066, S * .07), p.hill[0]);
      tower(-.32, .085, .46, p.hill[0]); tower(.4, .085, .42, p.hill[0]); tower(.04, .11, .62, p.hill[1]); F(['M', r1(kx - S * .03), r1(ky + S * .03), 'L', r1(kx - S * .03), r1(ky - S * .08), 'Q', r1(kx + S * .04), r1(ky - S * .18), r1(kx + S * .11), r1(ky - S * .08), 'L', r1(kx + S * .11), r1(ky + S * .03), 'Z'], '#ffe27a');
      hills(); pine(x - S * .8, G + S * .16, S * .4, p.hill[1]); at = [x - S * .5, y + S * .1, .48, 40];
    }
    return { base: p.sky[0], list: L, atom: { x: r1(at[0]), y: r1(at[1]), size: r1(at[2] * S), rot: at[3], front: true } };
  }
  function dd(p) { return p.join(' '); }
  function svg(list, w, h) {
    return '<svg aria-hidden="true" width="' + w + '" height="' + h + '" viewBox="0 0 ' + w + ' ' + h + '" stroke-linecap="round" stroke-linejoin="round">' + list.map(function (s) {
      if (s[0] === 'c') return '<circle cx="' + s[1] + '" cy="' + s[2] + '" r="' + s[3] + '" fill="' + s[4] + '"' + (s[5] != null ? ' opacity="' + s[5] + '"' : '') + '/>';
      if (s[0] === 'f') return '<path d="' + dd(s[1]) + '" fill="' + s[2] + '"' + (s[3] != null ? ' opacity="' + s[3] + '"' : '') + '/>';
      return '<path d="' + dd(s[1]) + '" fill="none" stroke="' + s[2] + '" stroke-width="' + s[3] + '"' + (s[4] != null ? ' opacity="' + s[4] + '"' : '') + (s[5] ? ' stroke-dasharray="' + s[5].join(' ') + '"' : '') + '/>';
    }).join('') + '</svg>';
  }
  return { P: P, scene: scene, pick: pick, svg: svg };
})();
