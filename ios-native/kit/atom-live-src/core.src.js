/* ===================== Atom, alive (Dec 26 2026) =====================
   One puppet for the app and both websites. This part only works out where every piece of him is, 60 or 120 times a second.
   atom-live.js (web) and AtomLive.swift (app) draw it. His shape, his flight and his fire are Tyler's own drawings.
   How he is acted:  the eyes go first, the head follows, the body last.  He never slides up and down like a sticker:
   he hangs on his own fire, so it burns longer just before he rises and he leans the way he is about to go.
   Units are Tyler's (1000 = his whole page). Standing up: the mouth of the nozzle is 0,0 and up is minus. */
var AtomCore = (function () {
  'use strict';
/*FL*/
  var PI = Math.PI, sin = Math.sin, cos = Math.cos, abs = Math.abs, exp = Math.exp, min = Math.min, max = Math.max, floor = Math.floor;
  function clamp(v, a, b) { return v < a ? a : v > b ? b : v; } function lerp(a, b, t) { return a + (b - a) * t; }
  function smooth(t) { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); }
  function rnd(i) { var x = sin(i * 127.1 + 311.7) * 43758.5453; return x - floor(x); }
  function bump(t, at, w) { var u = (t - at) / w; return exp(-u * u); }
  function ease(t) { t = clamp(t, 0, 1); return t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; }

  /* ---- what comes out: one row of numbers ----
     first: how wide the check's brush is (-1 = all of it), then how solid he is.  pictures: a b c d x y alpha, in the order they are drawn.  shapes: how many points, then x y x y ...  */
  var IMG = ['stroke', 'finl', 'finr', 'nozzle', 'ant', 'head', 'logo', 'eye0', 'iris0', 'eye1', 'iris1', 'neck', 'face', 'hat'], NI = IMG.length;
  var SHP = ['f1', 'f2', 'f3', 'bit', 'fleck', 'drag', 'clip0', 'clip1', 'lid0', 'lid1', 'arc0', 'arc1', 'line', 'mouth', 'tongue', 'tick', 'mask', 'mdot'], SLOT = 98, NS = SHP.length;
  /* clip and mask shapes cut other pictures. Some slots hold several small shapes, split by a point at 99999 */
  var HEAD = 2 + NI * 7, BITS = HEAD + NS * SLOT, MB = 44, SIZE = BITS + 1 + MB * 7, GAP = 99999;      // after the shapes: how many bits fly around, then what, color, x, y, size, turn, alpha for each
  var CM = -215, NECK = -106, HX = 1.5, HY = -237, EYE = [[-53.6, -243.7], [56.8, -243.7]], MOUTH = [1.2, -177.6], LOGO = [1.4, -323.7], FINL = [-116, -168], FINR = [119, -168], ANT = [2, -352];

  /* ---- Tyler's flight, written down 60 times a second ---- */
  var TAB = null;
  function table() {
    if (TAB) return TAB; var M = [10, 10, 1000, 1000, 1000, 10, 100, 100, 1000, 20, 20, 10, 10, 1000, 10, .1];
    var un = function (s, m, n) { var p = 0, o = new Float64Array(n); s.split(',').forEach(function (v, i) { p += +v; o[i] = p / m; }); return o; };
    var fy = FL.fy.split(';').map(function (s, i) { return un(s, M[i], FL.n); }), ms = M.filter(function (_, i) { return i !== 14; }).concat(10), c = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 14];
    var sp = fy.map(function (a, i) { var b = new Float64Array(a); if (i === 14) for (var k = 0; k < b.length; k++) b[k] += FL.dS; return b; });
    FL.sp.split(';').forEach(function (s, i) { sp[c[i]].set(un(s, ms[i], FL.n2)); });
    var pts = function (s) { return s.split(',').map(function (q) { q = q.split(' '); return [+q[0], +q[1]]; }); };
    return TAB = { fy: fy, sp: sp, cam: FL.cam.split(';').map(function (s) { return un(s, 1, 100); }), pf: pts(FL.pf), ps: pts(FL.ps) };
  }
  function pathAt(P, s) { var f = clamp((s + 400) / 12, 0, P.length - 1), i = min(P.length - 2, floor(f)); f -= i; return [lerp(P[i][0], P[i + 1][0], f), lerp(P[i][1], P[i + 1][1], f)]; }

  /* ---- his fire: six drawings by Tyler, flipped through. Each side: how far back the point is, how wide, where it cuts in, how deep ---- */
  var FIRE = [
    { l: [[.40, 1.02, .31, .70], [.74, .66, .60, .33]], r: [[.56, 1.00, .45, .55]], end: [1, .10] }, { l: [[.55, 1.06, .43, .58]], r: [[.36, 1.00, .27, .72], [.70, .74, .58, .36]], end: [.94, -.16] },
    { l: [[.33, .98, .25, .74], [.63, .82, .52, .42]], r: [[.48, 1.05, .38, .62], [.80, .48, .70, .24]], end: [1.05, .04] }, { l: [[.47, 1.00, .37, .60], [.82, .46, .70, .22]], r: [[.62, .92, .50, .44]], end: [.97, -.08] },
    { l: [[.60, .96, .49, .46]], r: [[.41, 1.06, .32, .68], [.76, .60, .64, .30]], end: [1.02, .14] }, { l: [[.38, 1.05, .29, .70], [.68, .70, .57, .38]], r: [[.52, .98, .41, .60]], end: [.92, .02] }].map(function (F) {
    var side = function (a, g) {
      var o = [[0, g]], u = 0, w = 1; a.forEach(function (q) {
        var tu = q[0], tw = q[1], nu = q[2], nw = q[3], i, k, c = [lerp(u, tu, .55), max(w, tw) * 1.10]; for (i = 1; i <= 5; i++) { k = i / 5; o.push([(1 - k) * (1 - k) * u + 2 * k * (1 - k) * c[0] + k * k * tu, g * ((1 - k) * (1 - k) * w + 2 * k * (1 - k) * c[1] + k * k * tw)]); }
        c = [lerp(tu, nu, .62), lerp(tw, nw, .35)]; for (i = 1; i <= 3; i++) { k = i / 3; o.push([(1 - k) * (1 - k) * tu + 2 * k * (1 - k) * c[0] + k * k * nu, g * ((1 - k) * (1 - k) * tw + 2 * k * (1 - k) * c[1] + k * k * nw)]); } u = nu; w = nw;
      });
      for (var i = 1; i <= 7; i++) { var k = i / 7, c = [lerp(u, F.end[0], .45), g * w * 1.12]; o.push([(1 - k) * (1 - k) * u + 2 * k * (1 - k) * c[0] + k * k * F.end[0], (1 - k) * (1 - k) * g * w + 2 * k * (1 - k) * c[1] + k * k * F.end[1]]); } return o;
    };
    return side(F.l, -1).concat(side(F.r, 1).reverse());
  });

  /* ---- springs: every part has its own weight ---- */
  var K = { x: [.62, .62], y: [.72, .58], r: [1.15, .62], ex: [9, 1], ey: [9, 1], yaw: [2.5, .88], pit: [2.5, .88], roll: [2.1, .72], grin: [5, 1], arc: [9, 1], focus: [5, 1], half: [5, 1], wide: [7, .62], o: [8, 1], curve: [5, 1], shut: [13, 1], finl: [3.4, .5], finr: [3.4, .5], ant: [2.9, .3], sq: [4.6, .4], len: [6, .8], lag: [2.6, .5], hat: [3.6, .32], haty: [5, .42], fcy: [5.5, .6], nky: [5, .5], gim: [4, .9], alpha: [14, 1], z: [2.6, .62] };
  /* ---- how he feels when nobody is asking him for anything: targets the springs move to ---- */
  var REST = { ex: 0, ey: 0, yaw: 0, pit: 2, roll: 0, grin: 0, arc: 0, focus: 0, half: 0, wide: 0, o: 0, curve: 1, shut: 0, finl: 0, finr: 0, len: 1, x: 0, y: 0, r: 0, alpha: 1, z: 1 };
  /* small acts. [when, what changes]. The eyes always get there first */
  var ACTS = {
    left: [[0, { ex: -6 }], [.09, { yaw: -14, roll: -.035 }], [1.35, { ex: 0, blink: 1 }], [1.42, { yaw: 0, roll: 0 }], [1.9, {}]],
    right: [[0, { ex: 6 }], [.09, { yaw: 14, roll: .035 }], [1.35, { ex: 0, blink: 1 }], [1.42, { yaw: 0, roll: 0 }], [1.9, {}]],
    down: [[0, { ey: 6 }], [.1, { pit: -13 }], [1.05, { ey: 0, blink: 1 }], [1.12, { pit: 6, arc: 0, grin: .45 }], [1.9, { pit: 2, grin: 0 }], [2.1, {}]],
    up: [[0, { ex: 3.5, ey: -6 }], [.1, { yaw: 7, pit: 11, roll: .05 }], [1.3, { ex: -3 }], [1.42, { yaw: -5 }], [2.2, { ex: 0, ey: 0, blink: 1 }], [2.28, { yaw: 0, pit: 2, roll: 0 }], [2.7, {}]],
    tilt: [[0, { ex: 2, ey: -1 }], [.06, { roll: .15, yaw: 5 }], [.5, { blink: 1 }], [1.35, { roll: 0, yaw: 0, ex: 0, ey: 0 }], [1.9, {}]],
    smile: [[0, { arc: 1, grin: .35, pit: 6 }], [.95, { arc: 0, blink: 1 }], [1.15, { grin: 0, pit: 2 }], [1.6, {}]],
    flutter: [[0, { finl: 18, finr: 18, ey: 3 }], [.13, { finl: -4, finr: -4 }], [.26, { finl: 18, finr: 18 }], [.39, { finl: 0, finr: 0, ey: 0 }], [.9, {}]],
    hiccup: [[0, { len: .16, wide: 1, o: 1, kick: { y: 70 } }], [.2, { len: .1, ey: 5 }], [.3, { len: 1.9, kick: { y: -150 }, finl: 16, finr: 16 }], [.62, { len: 1, wide: 0, o: 0, finl: 0, finr: 0, ey: 0, blink: 1 }], [.95, { arc: 1, grin: .4, pit: 5 }], [1.75, { arc: 0, grin: 0, pit: 2, blink: 1 }], [2.3, {}]],
    /* he reads: across, across, across, then looks up at you */
    lines: [[0, { ey: 5, ex: -6, pit: -9 }], [.28, { ex: -2 }], [.5, { ex: 2, yaw: 3 }], [.74, { ex: 6 }], [1, { ex: -6, yaw: -4 }], [1.24, { ex: -1 }], [1.48, { ex: 3, yaw: 3 }], [1.72, { ex: 6 }], [1.98, { ex: -6, yaw: -4 }], [2.24, { ex: 0 }], [2.5, { ex: 5, yaw: 2 }], [2.95, { ex: 0, ey: 0, blink: 1 }], [3.03, { yaw: 0, pit: 5, grin: .3 }], [3.9, { pit: 2, grin: 0 }], [4.2, {}]],
    /* asked for */
    wave: [[0, { grin: .8, pit: 5, roll: .07, finr: 74 }], [.2, { finr: 30 }], [.36, { finr: 78 }], [.52, { finr: 30 }], [.68, { finr: 78, arc: 1 }], [.84, { finr: 30 }], [1, { finr: 70 }], [1.18, { finr: 0, roll: 0 }], [1.5, { arc: 0, grin: .3, blink: 1 }], [2, { grin: 0, pit: 2 }], [2.3, {}]],
    boop: [[0, { wide: 1, o: 1, kick: { sq: -2.6, y: 210, ant: 7 } }], [.26, { wide: 0, o: 0, arc: 1, grin: 1, pit: 5 }], [1.15, { arc: 0, blink: 1 }], [1.35, { grin: 0, pit: 2 }], [1.8, {}]],
    giggle: [[0, { arc: 1, grin: 1, roll: .09, kick: { sq: -1.6 } }], [.09, { roll: -.09 }], [.18, { roll: .09 }], [.27, { roll: -.09 }], [.36, { roll: .07 }], [.45, { roll: -.05 }], [.56, { roll: 0 }], [1.15, { arc: 0, blink: 1 }], [1.35, { grin: 0 }], [1.8, {}]],
    flip: [[0, { focus: 1, ey: 3, y: 20, len: .5, kick: { sq: -1.7 } }], [.24, { spin: .68, y: -26, len: 2.3, kick: { y: -330, sq: 2.2 }, focus: 0, finl: -14, finr: -14, wide: .5 }], [.84, { y: 0, len: 1, wide: 0, finl: 14, finr: 14, kick: { sq: -1.5 } }], [.96, { finl: 0, finr: 0, arc: 1, grin: 1, pit: 7 }], [1.95, { arc: 0, blink: 1 }], [2.15, { grin: 0, pit: 2 }], [2.5, {}]],
    nod: [[0, { pit: -8, ey: 2 }], [.16, { pit: 9, ey: 0 }], [.34, { pit: -5 }], [.5, { pit: 3, grin: .5 }], [1.1, { grin: 0, pit: 2 }], [1.3, {}]],
    proud: [[0, { ex: 0, ey: 0, arc: 1, grin: 1, pit: 10, r: -.05, finl: 12, finr: 12 }], [1.5, { arc: 0, blink: 1, r: 0, finl: 0, finr: 0 }], [1.8, { grin: .3 }], [2.8, { grin: 0, pit: 2 }], [3, {}]],
    oops: [[0, { wide: .7, o: .6 }], [.25, { wide: 0, o: 0, curve: -.6, pit: -8, ey: 4, roll: -.06, finl: -6, finr: -6, len: .7 }], [1.1, { ey: 0, blink: 1 }], [1.2, { pit: 4, curve: 1, roll: 0, finl: 0, finr: 0, len: 1.2 }], [1.5, { grin: .4, len: 1 }], [2.2, { grin: 0, pit: 2 }], [2.5, {}]],
    /* getting dressed */
    hat: [[0, { ey: -6.5, pit: 10, wide: .5, drop: { haty: -210, v: 500 } }], [.24, { land: 'haty', wide: 0, shut: 1, pit: -9, ey: 0, kick: { sq: -2.1, y: 150, ant: 4 } }], [.4, { shut: 0, ey: -6, pit: 5 }], [.8, { ey: 0, arc: 1, grin: 1, roll: .08, pit: 6 }], [1.75, { arc: 0, blink: 1, roll: 0 }], [2, { grin: 0, pit: 2 }], [2.3, {}]],
    face: [[0, { ey: -5, pit: 8, drop: { fcy: -130, v: 300 } }], [.22, { land: 'fcy', shut: 1, pit: -5, ey: 0 }], [.36, { shut: 0 }], [.5, { yaw: -13, roll: -.07, grin: .5 }], [1.15, { yaw: 12, roll: .06 }], [1.8, { yaw: 0, roll: 0, pit: 6, grin: 1 }], [2.5, { grin: 0, pit: 2, blink: 1 }], [2.8, {}]],
    neck: [[0, { ey: 6.5, pit: -13, drop: { nky: 90, v: -300 } }], [.2, { land: 'nky', kick: { sq: 1 } }], [.95, { ey: 0, blink: 1 }], [1.05, { arc: 1, grin: 1, pit: 7, finl: 12, finr: 12 }], [1.95, { arc: 0, finl: 0, finr: 0, blink: 1 }], [2.2, { grin: 0, pit: 2 }], [2.5, {}]],
    /* up into place, over a little, and settle */
    arrive: [[0, { set: { y: 210, sq: .16, alpha: 0, z: .3, len: 2.2, finl: -16, finr: -16, pit: 12 }, alpha: 1, y: 0, z: 1, len: 2, focus: .6, kick: { y: -1150 } }], [.2, { len: 1.3, focus: 0 }], [.36, { len: .45, finl: 16, finr: 16, kick: { sq: -1.2 } }], [.6, { len: 1, finl: 0, finr: 0, blink: 1 }], [.8, {}]],
    /* a new booster: the old fire sputters out, he looks down, and the new one kicks in */
    fire: [[0, { len: .5, ey: 5, pit: -9, y: 12 }], [.12, { len: .15 }], [.2, { len: .55 }], [.3, { len: .08, wide: .5, kick: { y: 60 } }], [.52, { ignite: 1, len: 2.7, wide: 1, o: 1, y: -20, ey: 0, pit: 3, finl: 20, finr: 20, kick: { y: -460, sq: 2.6 } }], [.98, { len: 1.25, wide: 0, o: 0, y: 0, finl: 0, finr: 0, ey: 5, pit: -8, grin: .6 }], [1.5, { ey: 0, pit: 6, arc: 1, grin: 1, len: 1 }], [2.4, { arc: 0, grin: .3, blink: 1, pit: 2 }], [2.8, {}]],
    gasp: [[0, { wide: 1, o: 1, y: -34, len: 1.7, finl: 26, finr: 26, kick: { y: -300, sq: 1.6 } }], [.5, {}]],
    cheer: [[0, { wide: 0, o: 0, arc: 1, grin: 1, y: 18, len: .6, finl: -8, finr: -8, kick: { sq: -1.8 } }], [.2, { spin: .66, y: -34, len: 2.4, kick: { y: -340, sq: 2.3 }, finl: 30, finr: 30 }], [.84, { y: 0, len: 1, kick: { sq: -1.6 } }], [.95, { finr: 72, roll: .08 }], [1.1, { finr: 34 }], [1.25, { finr: 74 }], [1.4, { finr: 34 }], [1.55, { finr: 70, finl: 8 }], [1.75, { finr: 8, roll: 0 }], [2.5, { arc: 0, blink: 1, grin: .5, finl: 0, finr: 0 }], [3.4, { grin: .2 }], [3.8, {}]],
    /* he drops, looks up, and he's gone */
leave: [[0, { ey: -5, len: .35, y: 44, focus: 1, kick: { sq: -2 } }], [.24, { y: -300, z: .3, len: 2.4, focus: 0, finl: -16, finr: -16, kick: { y: -1100, sq: 2.6 } }], [.40, { alpha: 0 }], [.66, {}]],
    wake: [[0, { wide: .9, o: .5, pit: 6, len: 1.5, kick: { y: -120, ant: 5 } }], [.3, { wide: 0, o: 0, blink: 1 }], [.5, { roll: .1 }], [.6, { roll: -.1 }], [.7, { roll: .06 }], [.8, { roll: 0, len: 1 }], [1, { arc: 1, grin: .7 }], [1.8, { arc: 0, grin: 0, pit: 2, blink: 1 }], [2.2, {}]],
    missed: [[0, { wide: 1, ey: -2, pit: 8, kick: { ant: 5 } }], [.45, { wide: 0, arc: 1, grin: 1, len: 1.7, kick: { y: -190 }, finl: 20, finr: 20 }], [.65, { finl: 0, finr: 0 }], [.8, { finl: 20, finr: 20, len: 1 }], [1, { finl: 0, finr: 0 }], [1.8, { arc: 0, blink: 1 }], [2.1, { grin: 0, pit: 2 }], [2.5, {}]]
  };
  /* what he gets up to by himself, and how often */
  var LIFE = {
    home: [['left', 2], ['right', 2], ['down', 3], ['smile', 2.4], ['tilt', 2], ['up', 1.4], ['flutter', 1.2], ['hiccup', .7], ['wave', .5], ['flip', .25]],
    read: [['lines', 5], ['smile', 2], ['tilt', 1.4], ['left', 1], ['flutter', .8]],
    dress: [['smile', 3], ['left', 2], ['right', 2], ['tilt', 2], ['flutter', 1.5], ['proud', .8]],
    parked: [['right', 1.6], ['down', 1], ['smile', 2.5], ['tilt', 1.5]], still: []
  };
  var TAPS = ['boop', 'giggle', 'flip', 'wave'];

/*BOOST*/
  /* o: life ('home','read','dress'), seed, enter (act to come in with), flight ('fy' or 'sp') */
  function make(o) {
    o = o || {}; var out = new Float32Array(SIZE), S = {}, seed = o.seed || floor(Math.random() * 9999), n = seed, k;
    for (k in K) { var w = 2 * PI * K[k][0]; S[k] = { x: 0, v: 0, k: w * w, c: 2 * K[k][1] * w }; } ['len', 'curve', 'alpha', 'z'].forEach(function (q) { S[q].x = 1; }); S.pit.x = 2;
    var A = { life: o.life || 'home', fire: o.fire || '', mood: '', hat: !!o.hat, face: !!o.face, neck: !!o.neck, antenna: o.antenna !== false, busy: false, flying: !!o.flight, asleep: false, stage: 0 };
    var T = {}, t = 0, act = null, at = 0, ai = 0, name = '', line = [], wait = o.enter ? .4 : 1.2, lastAct = '', blink = -1, nextBlink = 1.4 + rnd(n++) * 2, twice = false, spin = null, tw = 0, quiet = 0, tap = 0, breath = null, look = null, lookT = 0, jit = [0, 0], jitT = 0, prev = { vx: 0, vy: 0, h: 0 }, drops = {}, stretch = 1, ft = 0, flight = o.flight || '', parked = false;
    for (k in REST) T[k] = REST[k];
    function R() { return rnd(++n); }
    function rest() { for (var q in REST) T[q] = REST[q]; moodTargets(); }
    function moodTargets() {
      if (A.asleep) { T.shut = 1; T.pit = -7; T.roll = .06; T.len = .55; T.finl = T.finr = -7; T.y = 16; }
      else if (A.mood === 'sleepy') { T.half = .55; T.pit = -2; T.len = .8; T.finl = T.finr = -4; T.y = 6; }
      else if (A.mood === 'sad') { T.curve = -.45; T.pit = -9; T.ey = 4; T.finl = T.finr = -9; T.len = .7; T.y = 12; T.roll = -.05; }
      else if (A.mood === 'happy') { T.grin = .35; T.pit = 4; }
    }
    function play(q, now) { if (!ACTS[q]) return; if (act && !now) { if (line.length < 3) line.push(q); return; } if (act && act !== ACTS[q]) clean(); act = ACTS[q]; name = q; at = 0; ai = 0; quiet = 0; if (A.asleep) { A.asleep = false; rest(); } }
    function clean() { rest(); spin = null; for (var d in drops) if (!drops[d].done) { S[d].x = 0; S[d].v = 0; } drops = {}; }
    function cue(c) {
      for (var q in c) {
        if (q === 'blink') { blink = 0; } else if (q === 'ignite') { A.fire = A.next === undefined ? A.fire : A.next; bits.length = 0; } else if (q === 'spin') spin = { t: 0, d: c.spin, s: R() < .5 && name === 'flip' && tap ? -1 : 1 };
        else if (q === 'kick') for (var i in c.kick) S[i].v += c.kick[i]; else if (q === 'set') for (var j in c.set) { S[j].x = c.set[j]; S[j].v = 0; }
        else if (q === 'drop') { for (var d in c.drop) if (d !== 'v') { S[d].x = c.drop[d]; S[d].v = c.drop.v; drops[d] = { done: false }; } } else if (q === 'land') { S[c.land].x = 0; S[c.land].v *= -.25; drops[c.land] = { done: true }; }
        else T[q] = c[q];
      }
    }
    function step(dt) {
      t += dt; quiet += dt;
      /* ---- which act ---- */
      if (act) { at += dt; while (act && ai < act.length && at >= act[ai][0]) { cue(act[ai][1]); ai++; if (ai >= act.length) { lastAct = name; act = null; if (name === 'leave') { A.gone = true; wait = 1e9; return; } rest(); wait = 1.1 + R() * 2.6; if (line.length) play(line.shift()); } } }
      else if (!A.asleep && !look) {
        wait -= dt; if (wait <= 0 && t > 1) {
          if (quiet > 50 && o.sleep !== false && !parked) { A.asleep = true; rest(); }
          else { var L = LIFE[parked && !world ? 'parked' : A.life] || [], sum = 0, i; if (A.mood === 'sad' || A.mood === 'sleepy') L = [['left', 1], ['right', 1]]; for (i = 0; i < L.length; i++) if (L[i][0] !== lastAct) sum += L[i][1]; var pick = R() * sum, q = quiet; for (i = 0; i < L.length; i++) if (L[i][0] !== lastAct) { pick -= L[i][1]; if (pick <= 0) { play(L[i][0]); break; } } quiet = q; if (!L.length) wait = 9; }
        }
      }
      /* ---- blinks: never on a beat, sometimes twice ---- */
      if (blink >= 0) { blink += dt; if (blink > .19) { blink = twice ? 0 : -1; twice = false; nextBlink = 1.7 + R() * 4.2; } } else if ((nextBlink -= dt) <= 0) { blink = 0; twice = R() < .16; }
      if ((jitT -= dt) <= 0) { jitT = .5 + R() * 1.3; jit = [(R() - .5) * 1.5, (R() - .5) * 1.1]; }
      /* ---- someone's finger or mouse: he watches it ---- */
      var tx = T.ex, ty = T.ey, tyaw = T.yaw, tpit = T.pit; if (look) { lookT += dt; tx = look[0] * 6.5; ty = look[1] * 6; if (lookT > .08) { tyaw = look[0] * 13; tpit = 2 - look[1] * 10; } if (!act) wait = max(wait, .8); }
      if (!A.asleep) { tx += jit[0]; ty += jit[1]; }
      /* ---- the air moves him; he works against it ---- */
      var q = parked && !world ? .16 : A.asleep ? .5 : 1, wx = q * (7.5 * sin(t * .83 + seed) + 5 * sin(t * 1.37 + seed * 2.1) + 2.5 * sin(t * 2.29 + seed)), wy = q * (6.5 * sin(t * 1.07 + seed * 1.7) + 5 * sin(t * 1.71 + seed) + 2.5 * sin(t * 2.63 + seed * .6));
      if (breath !== null) { wx *= .2; wy *= .15; T.y = lerp(14, -26, breath); T.shut = 0; T.arc = 1; T.len = lerp(.55, 1.5, breath); }
      if (A.asleep) { var z = sin(t * 1.5); wy += 7 * z; stretch = 1 + .018 * z; } else stretch = breath !== null ? 1 + .045 * (breath - .5) : 1;
      var X = S.x, Y = S.y, ax = X.k * (T.x + wx * 3.2 - X.x) - X.c * X.v, ay = Y.k * (T.y + wy * 2.6 - Y.x) - Y.c * Y.v; X.v += ax * dt; X.x += X.v * dt; Y.v += ay * dt; Y.x += Y.v * dt;
      var go = function (s, g) { var o = S[s]; o.v += (o.k * (g - o.x) - o.c * o.v) * dt; o.x += o.v * dt; };
      go('r', T.r + clamp(ax * .00042 + X.v * .0011, -.16, .16)); go('gim', clamp(-ax * .0011 - S.r.v * .10, -.2, .2));
      go('ex', tx); go('ey', ty); go('yaw', tyaw); go('pit', tpit); go('roll', T.roll);
      go('grin', T.grin); go('arc', T.arc); go('focus', T.focus); go('half', T.half); go('wide', T.wide); go('o', T.o); go('curve', T.curve); go('shut', T.shut); go('alpha', T.alpha); go('z', T.z);
      go('len', T.len * (1 - clamp(ay * .0016, -.5, .42)));      // the push comes before the rise
      go('finl', T.finl + clamp(-X.v * .10 - Y.v * .10, -11, 11)); go('finr', T.finr + clamp(X.v * .10 - Y.v * .10, -11, 11));
      go('lag', clamp(-X.v * 1.1 - S.r.v * 60, -60, 60)); go('sq', 0);
      if (spin) { spin.t += dt; if (spin.t >= spin.d) spin = null; }
      var h = S.r.x + S.roll.x * .8 + (spin ? ease(spin.t / spin.d) * 2 * PI * spin.s : 0), hv = (h - prev.h) / dt; if (abs(hv) > 60) hv = 0; prev.h = h;
      go('ant', clamp(-hv * .055 - X.v * .0008, -.6, .6) + (A.asleep || A.mood === 'sad' ? .42 : A.mood === 'sleepy' ? .2 : 0));
      go('hat', clamp(-hv * .02, -.12, .12)); if (!drops.haty || drops.haty.done) go('haty', clamp(-Y.v * .035, -3, 9)); else S.haty.v += 5200 * dt, S.haty.x = min(0, S.haty.x + S.haty.v * dt);
      ['fcy', 'nky'].forEach(function (g) { if (!drops[g] || drops[g].done) go(g, 0); else { S[g].x += S[g].v * dt; if (g === 'fcy') S[g].v += 2600 * dt; else S[g].v -= 1200 * dt; } });
      if (parked && !world) { X.x *= .9; }
    }

    /* ---- put the pieces together ---- */
    var M = [1, 0, 0, 1, 0, 0];
    function mul(m, n2) { return [m[0] * n2[0] + m[2] * n2[1], m[1] * n2[0] + m[3] * n2[1], m[0] * n2[2] + m[2] * n2[3], m[1] * n2[2] + m[3] * n2[3], m[0] * n2[4] + m[2] * n2[5] + m[4], m[1] * n2[4] + m[3] * n2[5] + m[5]]; }
    function mv(x, y) { return [1, 0, 0, 1, x, y]; } function ro(a) { var c = cos(a), s = sin(a); return [c, s, -s, c, 0, 0]; } function sc(x, y) { return [x, 0, 0, y, 0, 0]; }
    function about(x, y, a) { return mul(mul(mv(x, y), ro(a)), mv(-x, -y)); }
    function pt(m, x, y) { return [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]]; }
    function img(i, m, a) { var b = 2 + i * 7; if (!m) { out[b + 6] = 0; return; } out[b] = m[0]; out[b + 1] = m[1]; out[b + 2] = m[2]; out[b + 3] = m[3]; out[b + 4] = m[4]; out[b + 5] = m[5]; out[b + 6] = a === undefined ? 1 : a; }
    function shp(i, P) { var b = HEAD + i * SLOT, c = P ? min(P.length, 48) : 0; out[b] = c; for (var j = 0; j < c; j++) { out[b + 1 + j * 2] = P[j][0]; out[b + 2 + j * 2] = P[j][1]; } }
    function via(m, P) { return P.map(function (p) { return p[0] === GAP ? p : pt(m, p[0], p[1]); }); }
    function quad(a, c, b, n2, skip) { var o = []; for (var i = skip ? 1 : 0; i <= n2; i++) { var u = i / n2, v = 1 - u; o.push([v * v * a[0] + 2 * u * v * c[0] + u * u * b[0], v * v * a[1] + 2 * u * v * c[1] + u * u * b[1]]); } return o; }
    function cub(a, c, d, b, n2, skip) { var o = []; for (var i = skip ? 1 : 0; i <= n2; i++) { var u = i / n2, v = 1 - u; o.push([0, 1].map(function (q) { return v * v * v * a[q] + 3 * v * v * u * c[q] + 3 * v * u * u * d[q] + u * u * u * b[q]; })); } return o; }
    /* turning the head: his face slides most in the middle and not at all at the edge */
    function turn(x, y, yaw, pit) { var hx = abs(x - HX) / 126, hy = abs(y - HY) / 122, r = Math.pow(hx * hx * hx + hy * hy * hy, 1 / 3); if (r >= 1) return [0, 0, 1]; var f = Math.pow(1 - r * r, .8), e = hx > .02 ? -1.6 * hx * hx / max(r, .05) * Math.pow(1 - r * r, -.2) / 126 * (x > HX ? 1 : -1) : 0; return [yaw * f, -pit * f, clamp(1 + yaw * e * 1.5, .72, 1.18)]; }

    function body(base, bend, st, P, light) {
      var W = mul(base, mul(mul(mv(0, CM), sc(1 / Math.sqrt(st), st)), mv(0, -CM))), H = mul(W, about(0, NECK, bend)), Nz = mul(W, about(0, NECK, P.gim || 0)), al = 1, d = PI / 180;
      img(1, mul(H, about(FINL[0], FINL[1], P.finl * d)), al); img(2, mul(H, about(FINR[0], FINR[1], -P.finr * d)), al); img(3, Nz, al);
      var up = P.yaw * .55; img(4, A.antenna || !A.hat ? mul(mul(H, mv(up, 0)), about(ANT[0], ANT[1], P.ant)) : null, al); img(5, H, al);
      var lg = turn(LOGO[0], LOGO[1], P.yaw, P.pit); img(6, mul(H, mul(mul(mv(LOGO[0] + lg[0], LOGO[1] + lg[1]), sc(lg[2], 1)), mv(-LOGO[0], -LOGO[1]))), al);
      for (var i = 0; i < 2; i++) {
        var e = EYE[i], q = turn(e[0], e[1], P.yaw, P.pit), E = mul(H, mv(e[0] + q[0], e[1] + q[1])), big = 1 + .10 * P.wide, sh = clamp(P.shut, 0, 1), y = max(.13, 1 - sh) * big, x = q[2] * big * (1 + .10 * sh), G = mul(E, sc(x, y)), L = ro(-light), shutL = sh > .74 && P.arc < .5, open = P.arc < .5 && !shutL;
        img(7 + i * 2, open ? mul(G, L) : null, al); var is = 1 - .16 * P.wide; img(8 + i * 2, open && y > .22 ? mul(mul(G, mv(P.ex, P.ey)), mul(L, sc(is, is))) : null, al);
        var lid = max(P.focus, P.half), ang = P.focus > P.half ? (i ? -.10 : .10) * P.focus * 1.4 : 0;
        if (open && lid > .02 && y > .3) { var ly = lerp(-60, -6, lid * (P.focus > P.half ? .62 : .8)), D = mul(G, ro(ang)), wd = Math.sqrt(max(0, 50 * 50 - ly * ly)); shp(6 + i, via(D, [[-90, ly], [90, ly], [90, 90], [-90, 90]])); shp(8 + i, ly > -48 ? via(D, [[-wd, ly + 2], [wd, ly + 2]]) : null); } else { shp(6 + i, null); shp(8 + i, null); }
        if (shutL) shp(10 + i, via(mul(E, sc(q[2], 1)), quad([-35, 3], [0, 15], [35, 3], 10))); else if (!open) { var r = clamp((P.arc - .35) / .6, 0, 1); shp(10 + i, via(mul(E, sc(q[2], 1)), cub([-34, lerp(0, 12, r)], [-24, lerp(0, -22, r)], [24, lerp(0, -22, r)], [34, lerp(0, 12, r)], 12))); } else shp(10 + i, null);
      }
      var mt = turn(MOUTH[0], MOUTH[1], P.yaw, P.pit), Q = mul(H, mul(mv(MOUTH[0] + mt[0], MOUTH[1] + mt[1]), sc(mt[2], 1))), g = clamp(P.grin, 0, 1), oo = clamp(P.o, 0, 1);
      if (oo > .25) { var rx = lerp(6, 14, oo), ry = lerp(4, 17, oo), C = []; for (var a = 0; a < 20; a++) C.push([cos(a * PI / 10) * rx, 15 + sin(a * PI / 10) * ry]); shp(12, null); shp(13, via(Q, C)); shp(14, null); }
      else if (g > .1) {
        var X = lerp(31, 36, g), Y = lerp(0, -3, g), bot = lerp(27, 55, g) * .92, top = lerp(25, 7, g), B = cub([X, Y], [X - 1, bot * .87], [X * .5, bot], [0, bot], 9, true).concat(cub([0, bot], [-X * .5, bot], [-X + 1, bot * .87], [-X, Y], 9, true)), up2 = quad([-X, Y], [0, top], [X, Y], 9); shp(12, null); shp(13, via(Q, up2.concat(B)));
        var ge = smooth((g - .2) / .8); if (ge > .05) { var lo = [], hi = []; for (var c2 = -10; c2 <= 10; c2 += 2) { var tx2 = c2 * 2, yt = bot + 5 - 24 * ge * Math.sqrt(max(0, 1 - tx2 * tx2 / 441)), f = abs(tx2) / X, yb = bot * Math.pow(max(0, 1 - Math.pow(f, 2.7)), .62) - 2; if (yt < yb) { hi.push([tx2, yt]); lo.unshift([tx2, yb]); } } shp(14, hi.length > 2 ? via(Q, hi.concat(lo)) : null); } else shp(14, null);
      } else { var cv = P.curve; shp(12, via(Q, quad([-31, lerp(14, 0, (cv + 1) / 2)], [0, lerp(-6, 26, (cv + 1) / 2)], [31, lerp(14, 0, (cv + 1) / 2)], 12))); shp(13, null); shp(14, null); }
      img(11, A.neck ? mul(H, mv(0, P.nky)) : null, al * P.na); var ec = turn(HX, EYE[0][1], P.yaw, P.pit); img(12, A.face ? mul(H, mv(ec[0], ec[1] + P.fcy)) : null, al * P.fa); img(13, A.hat ? mul(mul(H, mv(P.yaw * .30, P.haty - P.pit * .12)), about(HX, -330, P.hat)) : null, al * P.ha);
      return Nz;
    }
    /* fire for when he hangs in the air: three of Tyler's drawings, one inside the other */
    function fire(m, len, w, lag, al) {
      var F = boost(), len2 = len * (F.l || 1), w2 = w * (F.w || 1), put = function (P, L, W2) { return via(m, P.map(function (p) { if (p[0] === GAP) return p; var d = p[0] * L; return [p[1] * W2 * (1 - .10 * clamp(d / 60, 0, 1)) + lag * Math.pow(clamp(d / 170, 0, 1.4), 1.5), d - 70]; })); };
      if (al < .5 || len < 8) { shp(0, null); shp(1, null); shp(2, null); return; } for (var L = 0; L < 3; L++) shp(L, put(flames(F, L, ft), len2 * LS[L], w2 * WS[L]));
      if (F.s) shed(F, m, len2, w2, lag, S.len.x);
    }
    /* ---- the bits that fly off his booster. They stay where they are in the air, he moves on ---- */
    var bits = [], owed = 0, lastFt = 0;
    function boost() { return FIRES[A.fire] || PLAIN; }
    function shed(F, m, len, w, lag, push) {
      var s = F.s, sz = Math.sqrt(abs(m[0] * m[3] - m[1] * m[2])), dt = clamp(ft - lastFt, 0, .1); owed += dt * s.n * clamp(push, .15, 2.2); if (owed > 5) owed = 5;
      while (owed >= 1) { owed--; if (bits.length >= MB) break; var d = len * (s.k[0] === 'ring' && s.flat ? .25 : .25 + .55 * R()), x = (R() - .5) * w * 1.1 * (s.x === undefined ? 1 : s.x), p = pt(m, x + lag * .3 * d / 170, d - 66), dir = Math.atan2(m[3], m[2]) + (R() - .5) * 2 * s.a, sp = lerp(s.v[0], s.v[1], R()) * sz * lerp(.8, 1.15, clamp(push - .5, 0, 1)); bit(F, s, p, dir, sp, sz, 1); }
    }
    function bit(F, s, p, dir, sp, sz, life) { var k = s.k[floor(R() * s.k.length)]; bits.push({ k: KI[k], c: floor(R() * s.c.length), x: p[0], y: p[1], vx: cos(dir) * sp, vy: sin(dir) * sp, r: s.up ? (R() - .5) * .5 : R() * 6.28, w: (s.w || 0) * (R() < .5 ? -1 : 1) * (.6 + .8 * R()), z: lerp(s.z[0], s.z[1], R()) * sz, t: 0, d: lerp(s.t[0], s.t[1], R()) * life, g: (s.g || 0) * sz, q: R() * 6.28, f: s }); }
    function drift() {
      var dt = clamp(ft - lastFt, 0, .1); lastFt = ft; var b = BITS, n2 = 0; out[b] = 0;
      for (var i = bits.length - 1; i >= 0; i--) {
        var p = bits[i], s = p.f; p.t += dt; if (p.t >= p.d) { bits.splice(i, 1); continue; } var dr = exp(-dt * 1.5); p.vx *= dr; p.vy = p.vy * dr + p.g * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.r += p.w * dt; var k = p.t / p.d, a = k < .12 ? k / .12 : k > .6 ? 1 - (k - .6) / .4 : 1, z = p.z * (s.grow ? lerp(.7, s.grow, k) : k < .15 ? .4 + 4 * k : 1 - .35 * smooth((k - .55) / .45)); if (s.wink) a *= .55 + .45 * sin(p.t * 17 + p.q); if (n2 >= MB) continue;
        var j = b + 1 + n2 * 7; n2++; out[j] = p.k; out[j + 1] = p.c; out[j + 2] = p.x + (s.y ? sin(p.t * 4.6 + p.q) * s.y * .5 * min(1, k * 3) * p.z / s.z[1] : 0); out[j + 3] = p.y; out[j + 4] = z; out[j + 5] = s.step ? Math.round(p.r / .785) * .785 : p.r; out[j + 6] = clamp(a, 0, 1);
      }
      out[b] = n2;
    }
    var world = null, tiltW = 0;      // big wins: where on the page he hangs, and how he is turned
    function hover() {
      var r = S.r.x + (spin ? ease(spin.t / spin.d) * 2 * PI * spin.s : 0), sm = spin ? sin(PI * clamp(spin.t / spin.d, 0, 1)) : 0, base = mul(mv(S.x.x, S.y.x + CM - sm * 26), mul(mul(ro(r), sc(S.z.x, S.z.x)), mv(0, -CM))), st = stretch * (1 + S.sq.x) + sm * .05, sh = max(S.shut.x, blinkAt());
      var P = { gim: S.gim.x, alpha: clamp(S.alpha.x, 0, 1), finl: S.finl.x, finr: S.finr.x, ant: .5 * Math.tanh(S.ant.x / .5), yaw: S.yaw.x, pit: S.pit.x, ex: S.ex.x, ey: S.ey.x, wide: clamp(S.wide.x, -.2, 1.2), shut: sh, arc: S.arc.x, focus: S.focus.x, half: S.half.x, grin: S.grin.x, o: S.o.x, curve: S.curve.x, haty: S.haty.x, fcy: S.fcy.x, nky: S.nky.x, hat: S.hat.x, ha: seen('haty', 210), fa: seen('fcy', 130), na: seen('nky', 90) };
      if (world) { base = mul(world, base); r += tiltW; } var Nz = body(base, S.roll.x, st, P, r + S.roll.x); fire(Nz, 150 * max(.05, S.len.x), 50 * clamp(.55 + .45 * S.len.x, .3, 1.12), S.lag.x, 1); none(3, 5); none(15, 17); if (!world) { img(0, null); out[0] = 0; } out[1] = P.alpha;
    }
    function seen(k2, d) { var q = drops[k2]; return q && !q.done ? clamp(1.25 - abs(S[k2].x) / d, 0, 1) : 1; }
    function none(a, b) { for (var i = a; i <= b; i++) shp(i, null); }
    function blinkAt() { if (blink < 0) return 0; return blink < .055 ? smooth(blink / .055) : blink < .085 ? 1 : 1 - smooth((blink - .085) / .1); }

    /* ---- Tyler's flight: he dives in, burns a check, lands on it, looks at it and grins ---- */
    var TL = FL.TL, END = 2.949;
    function fly() {
      out[1] = 1; var q = table(), F = q[flight], u = min(ft, END), f = u * 60, i = min(FL.n - 2, floor(f)), g = f - i, v = F.map(function (a) { return lerp(a[i], a[i + 1], g); }), P0 = flight === 'sp' ? q.ps : q.pf, S0 = flight === 'sp' ? FL.S0s : FL.S0, SV = flight === 'sp' ? FL.SVs : FL.SV, SE = flight === 'sp' ? FL.SEs : FL.SE;
      if (g > .99) g = 1; var p = [v[0], v[1]], h = v[2], z = v[13], s = v[14], fast = clamp(v[15] / 2000, 0, 1), h0 = TL + 1, h1 = TL + 2.02, t2 = u, face = { shut: 0, arc: 0 };
      if (t2 > h0 && t2 < h1 + .09) { face.shut = min(smooth((t2 - h0) / .06), 1 - smooth((t2 - h1) / .09)); face.arc = smooth((t2 - h0 - .05) / .11) * (1 - smooth((t2 - h1 + .07) / .07)); }
      var focus = smooth((t2 - .02) / .2) * (1 - smooth((t2 - TL + .26) / .2)), grin = smooth((t2 - h0 + .02) / .16) * (1 - smooth((t2 - h1 + .02) / .26)), live = parked ? smooth((ft - END) / .5) : 0, mx = function (a, b) { return lerp(a, b, live); };
      var R1 = h + PI / 2 + (parked ? S.r.x * .25 * live : 0), off = v[5] + (parked ? -S.y.x * .55 * live : 0), base = mul(mul(mv(p[0] + cos(h) * off * z, p[1] + sin(h) * off * z), ro(R1)), sc(z, z)), bend = v[3] + (parked ? S.roll.x * live : 0);
      var P = { gim: 0, alpha: 1, finl: mx(-v[6] * 15 + v[7] * 9, S.finl.x), finr: mx(-v[6] * 15 - v[7] * 9, S.finr.x), ant: mx(v[8], .5 * Math.tanh(S.ant.x / .5)), yaw: mx(v[11], S.yaw.x), pit: mx(v[12], S.pit.x), ex: 0, ey: 0, wide: mx(0, clamp(S.wide.x, -.2, 1.2)), shut: max(face.shut, parked ? max(S.shut.x, blinkAt()) : 0), arc: max(face.arc, live * S.arc.x), focus: mx(focus, S.focus.x), half: 0, grin: max(grin, live * S.grin.x), o: mx(0, S.o.x), curve: 1, haty: mx(-fast * 4, S.haty.x), fcy: 0, nky: 0, hat: mx(-v[3] * .25, S.hat.x), ha: 1, fa: 1, na: 1 };
      var lx = mx(v[9], S.ex.x), ly = mx(v[10], S.ey.x), c = cos(-R1 * (1 - live)), sn = sin(-R1 * (1 - live)); P.ex = lx * c - ly * sn; P.ey = lx * sn + ly * c;
      var back = function (d) { return pathAt(P0, s - d); }, n24 = floor(ft * 24 + .01), n12 = floor(ft * 12 + .01);
      /* the check, painted on by his fire */
      if (s > S0 + 1) {
        img(0, [1, 0, 0, 1, 0, 0], 1);
        if (u < TL + .02) { var L = [[FL.TIP[0] - FL.e1[0] * 45, FL.TIP[1] - FL.e1[1] * 45]]; for (var d = S0; d < s; d += 12) L.push(pathAt(P0, d)); L.push(pathAt(P0, s)); var nose = 74 * smooth((s - SV - 150) / 110), e = L[L.length - 1]; L.push([e[0] + cos(h) * nose, e[1] + sin(h) * nose]); shp(16, L); out[0] = lerp(108 * z + 8, 124, smooth((s - SV - 120) / 80));
          var ce = smooth((s - SV + 4) / 80); if (s > SV - 4) { var cm = pathAt(P0, SV), O2 = [], cr = lerp(38, 100, ce); for (var a = 0; a < 24; a++) O2.push([lerp(cm[0], FL.VTX[0], ce) + cos(a * PI / 12) * cr, lerp(cm[1], FL.VTX[1], ce) + sin(a * PI / 12) * cr]); shp(17, O2); } else shp(17, null); }
        else { none(16, 17); out[0] = -1; }
      } else { img(0, null); none(16, 17); out[0] = 0; }
      /* fire in flight bends along the way he came */
      if (u < TL - .02) {
        var x0 = p[0] + cos(h) * 66 * z, y0 = p[1] + sin(h) * 66 * z, put = function (d, w) { var D = max(0, d - 46 * z), q2 = d < 46 * z ? [lerp(x0, p[0], d / (46 * z)), lerp(y0, p[1], d / (46 * z))] : back(D), a1 = back(max(0, D - 10)), b1 = back(D + 10), m = Math.atan2(a1[1] - b1[1], a1[0] - b1[0]), gg = h + Math.atan2(sin(m - h), cos(m - h)) * smooth((d - 20 * z) / (95 * z)) + PI / 2; return [q2[0] + cos(gg) * w, q2[1] + sin(gg) * w]; };
        var up = smooth((s - SV - 60) / 170), LL = (160 + 250 * fast) * z * lerp(1, .8, up), W2 = 53 * z, B9 = boost(), lay = function (Lr) { var q9 = B9.b === 'candle' || B9.b === 'puff' ? FIRES.nova : B9, le = LL * [1, .72, .45][Lr] * min(1.15, B9.l || 1), wi = W2 * [1, .80, .52][Lr] * (B9.w || 1); return flames(q9, Lr, ft).map(function (q3) { return q3[0] === GAP ? q3 : put(max(0, q3[0]) * le, q3[1] * wi); }); };
        shp(0, up < .98 ? lay(0) : null); shp(1, lay(1)); shp(2, lay(2)); A.gold = up > .5; if (B9.s && ft > lastFt) { owed += (ft - lastFt) * B9.s.n * 2.6; while (owed >= 1) { owed--; if (bits.length >= MB) break; var bk = back((60 + 150 * R()) * z), sd = (R() - .5) * 60 * z; bit(B9, B9.s, [bk[0] - sin(h) * sd, bk[1] + cos(h) * sd], h + PI + (R() - .5) * 1.6, (90 + 160 * R()) * z, z * 1.25, .9); } }
      } else { var m8 = floor(ft * 8 + .01), F8 = FIRE[(m8 * 5 + 1) % 6], L8 = 205 + [0, 16, -10, 22, 6][m8 % 5], ca = cos(FL.AR), sa = sin(FL.AR); A.gold = true; shp(0, null); shp(1, null); shp(2, F8.map(function (q3) { var a2 = 64 - q3[0] * L8, l2 = q3[1] * 24; return [FL.PIV[0] + a2 * ca - l2 * sa, FL.PIV[1] + a2 * sa + l2 * ca]; })); }
      shp(3, null);
      /* flecks of fire, and dry brush marks on the fastest drawings */
      var K2 = []; for (var j = 0; j < 9; j++) { var te = .10 + j * .075 + rnd(j) * .03, gt = u - te; if (gt < 0 || gt > .30 || te > TL - .06) continue; var fi = min(FL.n - 2, floor(te * 60)), zz = F[13][fi], q4 = pathAt(P0, F[14][fi] - 70 * zz), hh = F[2][fi] + PI + (rnd(j + 9) - .5) * 1.9, dd = (170 + rnd(j + 5) * 190) * gt, r = (5 + rnd(j + 3) * 5) * (1 - gt / .34), X0 = q4[0] + cos(hh) * dd, Y0 = q4[1] + sin(hh) * dd + 260 * gt * gt, an = hh + rnd(j + 2); if (K2.length) K2.push([GAP, 0]); [[-1.7, 0], [-.4, -.5], [1.5, -.1], [-.2, .45]].forEach(function (w) { K2.push([X0 + (w[0] * cos(an) - w[1] * sin(an)) * r, Y0 + (w[0] * sin(an) + w[1] * cos(an)) * r]); }); if (K2.length > 42) break; }
      shp(4, K2.length ? K2 : null);
      var D2 = []; if (u < TL - .1 && v[15] > 1250) { var kd = smooth((v[15] - 1250) / 900); [[-176, -2, 13], [-119, 120, 15], [-96, 118, 5], [104, 118, 6], [122, 122, 14], [178, -6, 12]].forEach(function (w, j2) { var r1 = rnd(n24 * 13 + j2 * 7); if (r1 < .22) return; var LD = (60 + 150 * r1) * kd * z * 1.5, jj = (rnd(n24 * 5 + j2) - .5) * 10, wd = w[2], pp = function (d3, o3) { var D3 = d3 - w[1] * z, q5 = D3 > 0 ? back(D3) : [p[0] - cos(h) * D3, p[1] - sin(h) * D3]; return [q5[0] - sin(h) * (w[0] + o3 + jj) * z, q5[1] + cos(h) * (w[0] + o3 + jj) * z]; }; if (D2.length) D2.push([GAP, 0]); D2.push(pp(-14 * z, -wd * .5), pp(LD * .45, -wd * .42), pp(LD, wd * .05), pp(LD * .62, wd * .12), pp(LD * .80, wd * .36), pp(-14 * z, wd * .5)); }); }
      shp(5, D2.length ? D2 : null);
      var tk = floor((u - TL + .005) * 24), TK = []; if (tk >= 0 && tk <= 4) { var r00 = [0, 10, 20, 30, 40][tk], LT = [26, 50, 44, 26, 12][tk]; [[-2.62, 206], [-2.12, 214], [.05, 172]].forEach(function (w) { var c3 = cos(w[0]), s3 = sin(w[0]); if (TK.length) TK.push([GAP, 0]); TK.push([722 + c3 * (w[1] + r00), 382 + s3 * (w[1] + r00)], [722 + c3 * (w[1] + r00 + LT), 382 + s3 * (w[1] + r00 + LT)]); }); } shp(15, TK.length ? TK : null);
      from = [base, R1, z, s, S0, SV, P0]; body(base, bend, v[4] * (parked ? 1 + S.sq.x * live : 1), P, R1 + bend);
      if (u > .95 && A.stage < 1) A.stage = 1; if (u > 1.5 && A.stage < 2) A.stage = 2; if (ft >= END && !parked) { parked = true; wait = 1.2; act = null; rest(); }
    }

    /* ===================== a big win =====================
       He burns his check, lands on it and lets it go. The check breaks up into sparks that rush into the badge, and the badge slams in.
       fx: 0,1 shake  2 light beams  3 beams turned  4 badge size  5 badge solid  6 shine across it (0 to 1)  7,8,9 the old badge: size, solid, shake  10 white flash  11 how much the check is gone  12 how far the stage is from its place (1 = middle of the screen).  Then the bits, like his booster's */
    var SH = o.show ? { land: TL, burn: 1.62, jump: 1.56, slam: 2.52, c: [470, 610], at: [748, 262], z: .74 } : null, FXB = 13, MF = 190, fx = SH ? new Float32Array(FXB + 1 + MF * 7) : null, sparks = [], from = null, jump0 = null, did = {}, nextFw = 3.3, big = o.big || 0, rockets = [];
    A.fx = fx; A.FXB = FXB; A.skipped = false;
    function spark(k, c, x, y, vx, vy, z, d, x2) { if (sparks.length >= MF) return null; var p = { k: KI[k], c: c, x: x, y: y, vx: vx, vy: vy, z: z, z1: .5, d: d, t: 0, r: R() * 6.28, w: (R() - .5) * 7, g: 0, dr: 2.2, a: 1 }; if (x2) for (var i in x2) p[i] = x2[i]; sparks.push(p); return p; }
    var MIX = ['star5', 'star4', 'flake', 'dot'];
    function theirs() { var F = FIRES[A.fire]; return F && F.s ? F.s.k : MIX; }
    /* colors in the fx list: 0 to 2 his booster, 3 on its bits, 20 white, 21 pale gold, 22 gold */
    function hueOf(i) { var F = FIRES[A.fire], n2 = F && F.s ? F.s.c.length : 0; return n2 ? 3 + i % n2 : [0, 1, 21, 22][i % 4]; }
    function boom(x, y, n2, v0, v1, z0, z1, d, x2) { var K9 = theirs(); for (var i = 0; i < n2; i++) { var a = (i + R() * .8) / n2 * 2 * PI, v = lerp(v0, v1, Math.sqrt(R())); spark(K9[floor(R() * K9.length)], hueOf(floor(R() * 9)), x, y, cos(a) * v, sin(a) * v, lerp(z0, z1, R()), d * (.6 + .7 * R()), Object.assign({ g: 230 }, x2)); } }
    function rays(x, y, n2, v, z, d) { for (var i = 0; i < n2; i++) { var a = (i + .5 * R()) / n2 * 2 * PI, q2 = v * (.7 + .6 * R()); spark('streak', i % 3 ? 21 : 20, x + cos(a) * 60, y + sin(a) * 60, cos(a) * q2, sin(a) * q2, z * (.7 + .6 * R()), d, { r: a + PI / 2, w: 0, dr: 3.2, z1: .2 }); } }
    function once(k, at2, f) { if (!did[k] && ft >= at2) { did[k] = 1; f(); } }
    function jumpBase() {
      var k = clamp((ft - SH.jump) / .98, 0, 1), e = k < .12 ? 0 : smooth((k - .12) / .88), dip = sin(PI * clamp(k / .16, 0, 1)) * 26; if (!jump0) { var B0 = from[0], c0 = pt(B0, 0, CM); jump0 = { x: c0[0], y: c0[1], r: from[1], z: from[2] }; S.sq.v -= 2; parked = true; act = null; rest(); }
      /* one loop: he always goes where his nose points */
      var J = jump0, r1 = -2 * PI, rr = lerp(J.r, r1, e), N = 30, X = 0, Y = 0, XE = 0, YE = 0, rad = 172; for (var i = 0; i < N; i++) { var a = lerp(J.r, r1, (i + .5) / N), ds = rad * (J.r - r1) / N, dx = sin(a) * ds, dy = -cos(a) * ds; XE += dx; YE += dy; var part = clamp(e * N - i, 0, 1); X += dx * part; Y += dy * part; }
      var g = smooth(e), x = J.x + X + (SH.at[0] - J.x - XE) * g - sin(J.r) * dip, y = J.y + Y + (SH.at[1] - J.y - YE) * g + cos(J.r) * dip, z = lerp(J.z, SH.z, e); tiltW = k < 1 ? rr : 0; T.len = k > .1 && k < .9 ? 1.9 : T.len;
      world = mul(mul(mul(mv(x, y), ro(k < 1 ? rr : 0)), sc(z, z)), mv(0, -CM)); if (k >= 1 && !did.there) { did.there = 1; T.len = 1; S.sq.v -= 1.6; S.y.v += 120; }
    }
    /* it burns from both ends toward its corner, like a fuse: [from here, to here, how much is gone] */
    function ends() { if (!from) return [0, 0, 0]; var g = clamp((ft - SH.burn) / .56, 0, 1), a = from[4], b = from[3], m = lerp(a, b, .40); return [lerp(a - 40, m, g * g * (1.6 - .6 * g)), lerp(b - 40, m, g), g]; }
    function show(dt) {
      var C0 = SH.c, sl = ft - SH.slam, b, i, p;
      once('land', SH.land, function () { spark('shock', 20, 722, 382, 0, 0, 90, .5, { z1: 5, w: 0 }); spark('shock', 1, 722, 382, 0, 0, 70, .62, { z1: 4.6, w: 0 }); boom(722, 382, 26 + big * 6, 260, 760, 9, 18, .9); rays(722, 382, 12, 1100, 26, .34); });
      /* the check lets go, from the tail to the tip */
      var E9 = ends(), gone = E9[2]; if (gone > 0 && gone < 1 && from) for (i = 0; i < 4; i++) { var p2 = pathAt(from[6], (i % 2 ? E9[0] : E9[1]) + (R() - .5) * 36), an = R() * 6.28, rr = R() * 50, K9 = theirs(); spark(i === 2 ? 'dot' : K9[floor(R() * K9.length)], hueOf(floor(R() * 9)), p2[0] + cos(an) * rr, p2[1] + sin(an) * rr, 0, 0, 9 + 9 * R(), .46 + .30 * R(), { home: 1, x0: p2[0] + cos(an) * rr, y0: p2[1] + sin(an) * rr, sw: (R() - .5) * 340 }); }
      once('charge', SH.slam - .5, function () { spark('glow', 1, C0[0], C0[1], 0, 0, 20, .56, { z1: 9, a: .75, w: 0, hold: 1 }); }); once('look', SH.slam - .42, function () { A.look(-.75, .8); });
      once('slam', SH.slam, function () {
        spark('glow', 20, C0[0], C0[1], 0, 0, 330, .5, { z1: 2.3, a: 1, w: 0, back: 1 }); spark('glow', 20, C0[0], C0[1], 0, 0, 250, .2, { z1: 1.5, a: .9, w: 0 }); for (i = 0; i < 2 + (big > 1); i++) spark('shock', i % 2 ? 1 : 20, C0[0], C0[1], 0, 0, 110 - i * 18, .62 + i * .16, { z1: 6 - i * .7, w: 0 }); boom(C0[0], C0[1], 52 + big * 14, 320, 1050, 10, 21, 1.25); rays(C0[0], C0[1], 20, 1500, 34, .4); play('gasp', true); });
      once('after', SH.slam + .5, function () { A.look(null); play('cheer', true); });
      if (ft > SH.slam + .1 && A.stage < 3) A.stage = 3; if (ft >= SH.slam && A.stage < 2.5) A.stage = 2.5;
      /* fireworks, far behind, now and then, for as long as it is open */
      if (ft > nextFw) { nextFw = ft + (big > 1 ? .7 : 1.15) + R() * 1.1; rockets.push({ x: -220 + 1440 * R(), y: 1050, ty: -330 + 520 * R(), t: 0, d: .75 + .3 * R(), c: floor(R() * 6) }); }
      for (i = rockets.length - 1; i >= 0; i--) { p = rockets[i]; p.t += dt; var k = clamp(p.t / p.d, 0, 1), yy = lerp(p.y, p.ty, 1 - (1 - k) * (1 - k)); if (R() < dt * 45) spark('dot', 21, p.x + (R() - .5) * 6, yy, 0, 40, 4, .35, { a: .5, back: 1 }); if (k >= 1) { rockets.splice(i, 1); var K8 = theirs(), hc = hueOf(p.c); for (var j = 0; j < 18; j++) { var a = j / 18 * 2 * PI + R() * .1, v = 250 + 60 * R(); spark(j % 2 ? 'star4' : K8[0], hc, p.x, p.ty, cos(a) * v, sin(a) * v, 9 + 5 * R(), 1.15 + .3 * R(), { g: 120, dr: 1.9, a: .72, tw: 1, back: 1 }); } spark('glow', hc, p.x, p.ty, 0, 0, 60, .4, { z1: 2.4, a: .35, w: 0, back: 1 }); } }
      /* move everything */
      var n2 = 0; for (i = sparks.length - 1; i >= 0; i--) {
        p = sparks[i]; p.t += dt; if (p.t >= p.d) { sparks.splice(i, 1); continue; } k = p.t / p.d; var z = p.z * lerp(1, p.z1, 1 - (1 - k) * (1 - k)), a2 = p.a * (p.hold ? min(1, k * 3) : k < .55 ? 1 : 1 - (k - .55) / .45);
        if (p.home) { var h = k * k * (1.6 - .6 * k), nx = C0[1] - p.y0, ny = p.x0 - C0[0], nl = Math.sqrt(nx * nx + ny * ny) || 1; p.x = lerp(p.x0, C0[0], h) + nx / nl * p.sw * sin(PI * h); p.y = lerp(p.y0, C0[1], h) + ny / nl * p.sw * sin(PI * h); z = p.z * lerp(1, .5, k); a2 = min(1, k * 8) * (k > .85 ? (1 - k) / .15 : 1); }
        else { var dr = exp(-dt * p.dr); p.vx *= dr; p.vy = p.vy * dr + p.g * dt; p.x += p.vx * dt; p.y += p.vy * dt; } p.r += p.w * dt; if (p.tw) a2 *= .6 + .4 * sin(p.t * 22 + i);
        if (n2 < MF) { b = FXB + 1 + n2 * 7; n2++; fx[b] = p.k; fx[b + 1] = p.c + (p.back ? 32 : 0); fx[b + 2] = p.x; fx[b + 3] = p.y; fx[b + 4] = z; fx[b + 5] = p.r; fx[b + 6] = clamp(a2, 0, 1); }
      } fx[FXB] = n2;
      /* the numbers for the badge, the beams and the camera */
      var q1 = ft - SH.land, hit = (q1 > 0 ? 13 * exp(-q1 * 8) * sin(q1 * 62) : 0) + (sl > 0 ? (22 + 5 * big) * exp(-sl * 7) * sin(sl * 66) : 0); fx[0] = hit * .6; fx[1] = hit; fx[2] = sl > 0 ? smooth(sl / .4) * (.55 + .06 * sin(ft * 1.7)) : 0; fx[3] = ft * .16;
      fx[4] = sl < 0 ? 0 : sl < .13 ? lerp(2.9, .90, sl / .13) : 1 - .10 * exp(-(sl - .13) * 11) * cos((sl - .13) * 26); fx[5] = sl < 0 ? 0 : clamp(sl / .05, 0, 1); var sw = (sl - .55) % 3.4; fx[6] = sl > .55 && sw < .75 ? sw / .75 : -1;
      var od = ft - (SH.burn + .24), ok2 = smooth(od / .3), sk = clamp((ft - SH.burn - .2) / .7, 0, 1); fx[7] = ok2 * (.72 + .08 * sk + (sk > 0 ? .02 * sin(ft * 60) * sk : 0)); fx[8] = sl < 0 ? ok2 * .95 : 0; fx[9] = sk * sk * 9 * sin(ft * 85); fx[10] = sl > 0 ? .85 * exp(-sl * 9) : 0; fx[11] = gone; fx[12] = 1 - smooth((ft - 1.72) / .8);
    }

    var acc = 0;
    A.out = out; A.size = SIZE;
    A.frame = function (dt) {      // dt in seconds. Works out the next picture of him
      dt = clamp(dt, 0, .1); ft += dt; if (!flight || parked) { acc += dt; while (acc > 0) { step(1 / 240); acc -= 1 / 240; } } if (SH && ft >= SH.jump && from) { if (!jump0 && ft < SH.jump + .2) fly(); if (!jump0) fly(); jumpBase(); hover(); var E8 = ends();
        if (E8[2] < 1) { img(0, [1, 0, 0, 1, 0, 0], 1); var L9 = []; for (var i9 = 0; i9 <= 40; i9++) L9.push(pathAt(from[6], lerp(E8[0], E8[1], i9 / 40))); shp(16, L9); out[0] = 150 * (E8[2] < .8 ? 1 : max(.02, (1 - E8[2]) / .2)); none(17, 17); } else { img(0, null); out[0] = 0; none(16, 17); } }
      else if (flight) fly(); else hover(); if (SH) show(dt); drift(); A.busy = !!act || (!!flight && !parked); return out;
    };
    A.booster = function (id, quick) { id = FIRES[id] ? id : ''; A.next = id; if (quick || flight && !parked) { A.fire = id; bits.length = 0; } else if (id !== A.fire) play('fire', true); };
    A.play = function (q) { if (A.next !== undefined && A.next !== A.fire && q !== 'fire') A.fire = A.next; play(q, true); }; A.then = function (q) { play(q); };
    A.tap = function (x, y) { if (flight && !parked) return ''; if (A.asleep) { play('wake', true); return 'wake'; } if (A.mood === 'sad') { A.mood = ''; play('missed', true); return 'missed'; } var q = parked && !world ? ['boop', 'giggle'][tap % 2] : TAPS[tap % TAPS.length]; tap++; play(q, true); S.r.v += clamp(x || 0, -1, 1) * -1.1; S.x.v += clamp(x || 0, -1, 1) * -60; return q; };
    A.look = function (x, y) { if (x === undefined || x === null) { look = null; lookT = 0; return; } if (A.asleep) { A.asleep = false; rest(); play('wake', true); } quiet = 0; if (!look) lookT = 0; look = [clamp(x, -1, 1), clamp(y, -1, 1)]; };
    A.breathe = function (p) { if (p === null || p === undefined) { if (breath !== null) { breath = null; rest(); } return; } breath = clamp(p, 0, 1); act = null; };
    A.setMood = function (m) { m = m || ''; if (m === A.mood) return; A.mood = m; if (!act) rest(); };
    /* a tap during the show jumps to the badge */
    A.skip = function () { if (!SH || ft >= SH.slam - .05) return false; if (ft < SH.jump) { ft = END; fly(); } ft = SH.slam - .02; lastFt = ft; did.land = did.charge = did.look = 1; if (!jump0) jumpBase(); sparks.length = 0; A.skipped = true; return true; };
    A.camera = function () { if (flight !== 'sp') return [5, 20, 1000]; var q = table().cam, f = clamp(ft * 60, 0, 98), i = floor(f), g = f - i; return [0, 1, 2].map(function (c) { return lerp(q[c][i], q[c][i + 1], g); }); };
    A.pose = function () { rest(); for (var q in REST) if (S[q]) { S[q].x = T[q]; S[q].v = 0; } if (SH) { ft = END; fly(); jumpBase(); ft = SH.slam + 9; jumpBase(); parked = true; hover(); img(0, null); out[0] = 0; none(16, 17); fx[2] = .5; fx[4] = fx[5] = 1; fx[6] = -1; fx[12] = 0; fx[FXB] = 0; bits.length = 0; A.stage = 3; } else if (flight) { ft = END; parked = true; fly(); A.stage = 2; } else hover(); return out; };     // one still picture, for people who turn motion off
    rest(); for (k in REST) if (S[k] && !o.enter) S[k].x = T[k]; if (o.enter) play(o.enter, true);
    return A;
  }
  /* colors for the parts, in the order: outside, middle, core, two kinds of flecks, then the bits. Some boosters keep changing (t in seconds) */
  function hue(h, s, l) { h = ((h % 360) + 360) % 360; var a = s * min(l, 1 - l), f = function (n) { var k = (n + h / 30) % 12, c = l - a * max(-1, min(k - 3, 9 - k, 1)); return ('0' + Math.round(c * 255).toString(16)).slice(-2); }; return '#' + f(0) + f(8) + f(4); }
  function colors(id, t) {
    var F = FIRES[id]; if (!F) return null; var c = F.c; if (F.turn === 'rainbow') { var h = t * 95; c = [hue(h, .9, .56), hue(h + 110, .9, .60), hue(h + 220, .9, .62)]; } else if (F.turn === 'aurora') { var q = 30 * sin(t * .8); c = [hue(158 + q, .85, .40), hue(192 + q, .85, .56), hue(262 + q, .8, .72)]; } return c.concat([c[0], c[1]], F.s ? F.s.c : []);
  }
  /* the check he burns: 4 colors, from where he started to where he landed */
  function ramp(id) { var F = FIRES[id]; return F ? F.r || [F.e].concat(F.c) : null; }
  return { make: make, FIRES: FIRES, PLAIN: PLAIN, GLY: GLY, KIND: KIND, BITS: BITS, MB: MB, colors: colors, ramp: ramp, flames: flames, LS: LS, WS: WS, IMG: IMG, SHP: SHP, NI: NI, NS: NS, SLOT: SLOT, HEAD: HEAD, SIZE: SIZE, GAP: GAP, BOX: [-212, -442, 212, 118], acts: Object.keys(ACTS) };
})();
