/* A small math picture for every topic (64 x 40). a/b = line, A/B = filled, ca/cb x y r = dot. Two colors. Only M L C Z with full coordinates, so the iPhone app can draw them too. */
WorldArt.ICON = {
  oneStep: 'B M4 8L28 8L28 32L4 32Z|a M38 15L58 15M38 25L58 25', twoStep: 'a M6 35L6 23L24 23L24 11L44 11|b M50 11L60 11M54 4L61 11L54 18', distrib: 'cb 8 20 6|a M17 17C24 5 34 5 42 9M17 23C24 35 34 35 42 31|cb 53 10 5|cb 53 30 5',
  bothSides: 'B M2 12L18 12L18 28L2 28Z|a M25 15L39 15M25 25L39 25|B M46 12L62 12L62 28L46 28Z', rational: 'b M14 20L50 20|ca 32 9 5.5|ca 32 31 5.5', numSol: 'a M32 20C24 7 8 7 8 20C8 33 24 33 32 20C40 7 56 7 56 20C56 33 40 33 32 20', eqWord: 'a M6 5L58 5L58 27L28 27L18 36L18 27L6 27Z|b M18 16L46 16',
  translate: 'B M4 12L20 12L20 28L4 28Z|b M27 20L37 20|a M45 12L61 12L61 28L45 28Z', reflect: 'B M6 8L25 20L6 32Z|a M32 4L32 11M32 17L32 23M32 29L32 36|b M58 8L39 20L58 32Z', rotate: 'a M14 27C8 12 24 2 38 8C48 12 50 21 46 30M55 23L46 32L37 25|cb 29 22 5', dilate: 'B M8 22L20 22L20 34L8 34Z|a M8 4L38 4L38 34L8 34Z|b M46 34L58 34M46 4L58 4', seqTrans: 'B M3 24L15 24L15 36L3 36Z|A M32 11L42 21L32 31L22 21Z|B M49 3L61 3L61 15L49 15Z',
  triSum: 'a M6 35L28 5L58 35Z|cb 17 30 4|cb 46 30 4|cb 28.5 14 4', exterior: 'a M6 33L26 7L42 33M6 33L60 33|b M51 33C51 26 47 22 38 24', triAlg: 'a M4 34L22 6L42 34Z|b M48 9L61 22M61 9L48 22', congr: 'a M3 32L14 10L27 32Z|b M37 32L48 10L61 32Z', similar: 'B M4 34L12 20L20 34Z|a M26 34L43 5L60 34Z', aaSim: 'a M5 34L30 5L59 34Z|b M19 34C19 28 17 25 13 25M45 34C45 28 47 25 51 25',
  slopeTable: 'a M5 6L31 6L31 34L5 34ZM18 6L18 34M5 20L31 20|b M39 33L61 8', slopePts: 'a M6 34L58 6|cb 18 27.5 6|cb 46 12.5 6', readMB: 'a M16 4L16 36M6 33L60 33|b M8 27L56 5|cb 16 23 5', writeEq: 'a M5 33L33 7|b M42 15L60 15M42 25L60 25', stdForm: 'a M14 4L14 36M6 29L60 29|b M6 5L58 37', linWord: 'a M6 5L58 5L58 27L28 27L18 36L18 27L6 27Z|b M18 22L46 10', propRel: 'a M9 4L9 34L60 34|b M9 34L53 7|cb 9 34 5',
  isFunc: 'cb 9 10 5|cb 9 30 5|ca 55 10 5|ca 55 30 5|a M18 10L45 10M18 30L45 30', evalF: 'a M18 9L46 9L46 31L18 31Z|b M2 20L11 20M53 20L62 20|cb 32 20 5', linTable: 'a M4 34L27 8|b M35 34C51 34 57 26 59 6', compareRate: 'a M6 35L54 4|b M6 35L59 23', incDec: 'a M4 32L18 12L32 28|b M32 28L58 6', rateInit: 'a M11 4L11 36|b M11 27L58 6|cb 11 27 6',
  checkSol: 'a M4 34L60 6|cb 32 20 7', subst: 'B M3 8L27 8L27 32L3 32Z|a M35 20L56 20M48 12L56 20L48 28', elim: 'a M6 20L20 20M13 13L13 27M43 20L57 20|b M4 36L60 4', sysNum: 'a M4 12L28 12M4 28L28 28|b M38 34L60 6M38 6L60 34', engMath: 'a M4 10L26 10M4 20L20 20M4 30L24 30|b M38 11L57 29M57 11L38 29', sysWrite: 'b M13 5C5 5 13 20 4 20C13 20 5 35 13 35|a M22 12L58 12M22 28L50 28',
  sysWord: 'a M6 5L56 5L56 27L26 27L17 36L17 27L6 27Z|b M17 16L46 16', sysMean: 'a M14 5C5 13 5 27 14 35M50 5C59 13 59 27 50 35|cb 25 20 4.5|cb 39 20 4.5', sysGraph: 'a M6 34L58 6|b M6 6L58 34', graphStory: 'a M5 35L59 35|b M6 27L20 14L34 20L56 5',
  assoc: 'cb 8 33 4.5|cb 20 25 4.5|cb 30 28 4.5|cb 40 15 4.5|cb 51 19 4.5|cb 58 7 4.5', predict: 'cb 9 25 4|cb 21 31 4|cb 32 11 4|a M5 34L42 13|b M52 7L52.500 6.500|cb 54 6 5', interpSlope: 'a M6 34L58 6|b M23 25L41 25L41 16', twoWay: 'a M6 5L58 5L58 35L6 35ZM6 20L58 20M32 5L32 35|cb 45 27.5 4', lineFit: 'a M4 35L60 5|cb 13 20 4|cb 27 32 4|cb 37 8 4|cb 52 20 4',
  angleName: 'a M4 12L60 12M4 29L60 29|b M20 38L45 2', anglePairs: 'a M4 30L60 30M20 38L45 2|b M43 30C43 21 38 17 34 18', angleAlg: 'a M6 33L40 33M6 33L30 6|b M46 11L60 26M60 11L46 26',
  prodRule: 'B M4 26L14 26L14 36L4 36Z|B M20 16L30 16L30 36L20 36Z|a M49 35L49 7M40 16L49 7L58 16', quotRule: 'a M10 20L54 20|B M14 4L29 4L29 13L14 13Z|B M35 4L50 4L50 13L35 13Z|B M24.500 27L39.500 27L39.500 36L24.500 36Z', powRule: 'a M18 4C8 10 8 30 18 36M38 4C48 10 48 30 38 36|cb 28 20 6|cb 56 7 4.5', zeroNeg: 'a M6 20L26 20|b M46 7C34 7 34 33 46 33C58 33 58 7 46 7',
  sciToStd: 'cb 9 29 5|a M16 15C26 3 42 3 53 17M56 6L54 18L42 15', stdToSci: 'cb 55 29 5|a M48 15C38 3 22 3 11 17M8 6L10 18L22 15', sciMult: 'b M5 12L21 28M21 12L5 28|a M35 34L35 26M46 34L46 17M57 34L57 6', sciCompare: 'cb 9 29 5|ca 42 20 16',
  roots: 'a M4 22L12 22L20 35L30 6L60 6|cb 44 23 6.5', estRoot: 'a M4 24L60 24M14 16L14 32M50 16L50 32|cb 36 24 6', ratIrr: 'cb 7 20 4.5|cb 19 20 4.5|cb 31 20 4.5|a M41 20C45 9 50 9 52 20C54 31 59 31 62 21', hyp: 'a M10 6L10 34L55 34|b M10 6L55 34', leg: 'a M10 34L55 34L10 6|b M10 6L10 34', dist: 'a M10 33L53 33L53 9|b M10 33L53 9|cb 10 33 5|cb 53 9 5', converse: 'a M8 34L8 6L54 34Z|b M8 24L18 24L18 34', pythWord: 'a M51 4L51 36M6 36L60 36|b M18 36L51 9',
  cyl: 'a M14 10C14 2 50 2 50 10C50 18 14 18 14 10L14 30C14 38 50 38 50 30L50 10', cone: 'a M32 3L52 31C50 38 14 38 12 31Z|b M22 31L42 31', sphere: 'a M50 20C50 30 42 37 32 37C22 37 14 30 14 20C14 10 22 3 32 3C42 3 50 10 50 20|b M14 20C19 27 45 27 50 20', missingDim: 'a M22 10C22 3 52 3 52 10C52 17 22 17 22 10L22 31C22 38 52 38 52 31L52 10|b M9 7L9 33M4 7L14 7M4 33L14 33', volWord: 'a M6 5L58 5L58 27L28 27L18 36L18 27L6 27Z|cb 32 16 6',
  fInt: 'a M6 20L22 20M14 12L14 28|b M42 20L58 20', fOrder: 'a M14 5C5 13 5 27 14 35M50 5C59 13 59 27 50 35|b M25 13L39 27M39 13L25 27', fFrac: 'b M14 20L50 20|ca 32 9 5.5|ca 32 31 5.5', fDec: 'cb 20 31 5|a M32 8L56 8M32 20L50 20M32 32L56 32', fPct: 'a M46 5L18 35|cb 18 10 6|cb 46 30 6', fRate: 'a M6 34L58 6|cb 32 20 6', fEval: 'B M4 8L28 8L28 32L4 32Z|a M38 15L58 15M38 25L58 25', fLike: 'B M4 24L16 24L16 36L4 36Z|B M20 24L32 24L32 36L20 36Z|ca 50 28 7', fDistS: 'cb 8 20 6|a M17 17C24 5 34 5 42 9M17 23C24 35 34 35 42 31|cb 53 10 5|cb 53 30 5', fSq: 'B M6 10L30 10L30 34L6 34Z|a M44 6L58 6L58 20L44 20Z',
  iSolve: 'a M6 20L60 20M50 12L60 20L50 28|cb 20 20 6.5', iFlip: 'a M24 6L8 20L24 34|b M40 6L56 20L40 34', iMulti: 'B M2 12L16 12L16 28L2 28Z|a M40 8L24 20L40 32|B M48 12L62 12L62 28L48 28Z', iGraph: 'a M4 24L60 24M14 18L14 30M32 18L32 30M50 18L50 30|cb 32 24 6.5|b M36 10L56 10M50 4L57 10L50 16', iComp: 'a M4 20L60 20|b M20 20L44 20|cb 18 20 6.5|cb 46 20 6.5', iAbsEq: 'a M16 5L16 35M48 5L48 35|cb 32 20 6', iAbsIn: 'a M12 5L12 35M52 5L52 35|b M38 9L24 20L38 31', iWord: 'a M6 5L58 5L58 27L28 27L18 36L18 27L6 27Z|b M38 9L26 16L38 23', hDomain: 'a M6 34L58 34|b M14 34L14 8M50 34L50 8|a M14 18C26 6 38 6 50 18', hFnot: 'a M18 9L46 9L46 31L18 31Z|b M2 20L11 20M53 20L62 20|ca 32 20 4', hPtSl: 'a M6 34L58 6|cb 32 20 7|b M32 34L50 34M50 34L50 20', hPar: 'a M6 30L42 6M18 38L54 14|b M18 6L46 38', hSeq: 'B M4 28L14 28L14 36L4 36Z|B M19 21L29 21L29 36L19 36Z|a M35 36L35 14L45 14L45 36M51 36L51 6L61 6L61 36', hLit: 'a M4 20L20 20M12 12L12 28|b M34 6L52 6M43 6L43 34M36 34L50 34', jCheck: 'a M4 34L60 6|cb 44 27 6|b M8 10L14 16L24 5', jGraph: 'B M6 36L60 8L60 36Z|a M4 37L62 7', jRegion: 'B M6 8L32 21L6 34Z|a M4 6L60 34M4 34L60 6', jWrite: 'a M6 5L58 5L58 27L28 27L18 36L18 27L6 27Z|b M20 12L44 12M20 20L36 20', kEval: 'a M6 34C34 33 46 26 54 5|cb 38 27 5', kGrow: 'a M6 34C34 33 46 26 54 5|b M6 6C14 24 26 30 54 33', kPct: 'a M46 5L18 35|cb 18 10 6|cb 46 30 6', kTable: 'a M6 5L58 5L58 35L6 35ZM6 20L58 20M32 5L32 35|cb 45 27.5 4', kSeq: 'cb 8 32 3|cb 22 29 5|ca 42 21 9.500', kComp: 'a M6 34L58 10|b M6 34C36 33 48 26 52 4', pIf: 'B M4 12L24 12L24 28L4 28Z|a M29 20L40 20M35 14L41 20L35 26M45 12L61 12L61 28L45 28Z', pConv: 'a M8 13L54 13M46 5L55 13L46 21|b M56 28L10 28M18 20L9 28L18 36', pProp: 'a M6 9L40 9M6 20L34 20M6 31L40 31|b M44 20L50 27L61 12', pAng: 'a M6 6L58 34M6 34L58 6|b M22 15C18 18 18 22 22 25M42 15C46 18 46 22 42 25', pTri: 'a M3 33L14 7L28 33Z|b M36 33L47 7L61 33Z'
};
WorldArt.icon = function (id, a, b) {
  return (WorldArt.ICON[id] || WorldArt.ICON.evalF).split('|').map(function (s) { var k = s.split(' ')[0], r = s.slice(k.length + 1); if (k[0] === 'c') { r = r.split(' '); return ['c', +r[0], +r[1], +r[2], k === 'ca' ? a : b]; } var p = []; (r.match(/[MLCZ][^MLCZ]*/g) || []).forEach(function (c) { p.push(c[0]); c.slice(1).trim().split(/[ ,]+/).forEach(function (v) { if (v !== '') p.push(+v); }); }); return /[AB]/.test(k) ? ['f', p, k === 'A' ? a : b] : ['l', p, k === 'a' ? a : b, 5]; });
};
/* the map: every unit is a band, and its top edge is its math. y = 0 is the band's top, up is minus. Drawn for a 390 wide phone, x is stretched from the right side */
WorldArt.BAND = {
  1: ['L252 0 L252 -22 L290 -22 L290 0 L334 0 L334 -22 L372 -22 L372 0', [['l', 'M303 -14L321 -14M303 -5L321 -5', '#0a4a63', 4]]],
  2: ['L232 0 L232 -32 L246 -32 L246 -12 L270 -12 L270 0 L306 0 L306 -12 L330 -12 L330 -32 L344 -32 L344 0', [['l', 'M288 6L288 -34', '#0d6b4a', 3, [5, 6]]]],
  3: ['L250 0 L268 -18 L286 0 L320 -34 L354 0 L370 -14 L384 0', []],
  4: ['L196 0 L372 -34 L372 0', []],
  5: ['', []],
  7: ['', [['c', 218, 38], ['c', 242, 28], ['c', 266, 33], ['c', 292, 21], ['c', 316, 25], ['c', 342, 11], ['c', 368, 16]]],
  7.5: ['', [['l', 'M214 14L376 14M214 34L376 34M262 45L326 4', '#ffa8f0', 5]]],
  8: ['L206 0 L206 -3 L236 -3 L236 -7 L266 -7 L266 -13 L296 -13 L296 -22 L326 -22 L326 -36 L356 -36 L356 0', []],
  9: ['L196 0 L300 -34 L300 0 L322 0 L372 -20 L372 0', [['l', 'M288 0L288 -11L300 -11', '#a99bff', 3]]],
  10: ['L206 0 L230 -30 L254 0 L268 0 L268 -20 L302 -20 L302 0 L318 0 C318 -32 366 -32 366 0', [['l', 'M268 -20C268 -13 302 -13 302 -20', '#6b78e8', 3], ['l', 'M318 -2C322 8 362 8 366 -2', '#6b78e8', 3]]],
  11: ['', [['l', 'M268 20L366 20M280 12L280 28M320 12L320 28M340 12L340 28', '#9ff0e2', 3.5], ['l', 'M300 20L372 20M360 9L374 20L360 31', '#ffd34d', 6], ['c', 300, 20]]],
  12: ['L226 0 L262 -32 L278 -32 L242 0 L292 0 L328 -32 L344 -32 L308 0', []],
  13: ['L214 0 L278 -30 L310 -14 L342 -30 L384 0', []],
  14: ['L196 0 C296 -2 346 -8 370 -38 L370 0', []],
  15: ['L214 0 L240 -24 L249 -15 L232 0 L262 0 L276 -30 L287 -25 L275 0 L304 0 L308 -33 L319 -32 L316 0 L342 0 L342 -33 L353 -33 L353 0', []]
};
/* the whole map as shapes. rows: [{ n, y, h, open, cur }] from the top down. The website and the app both draw this */
WorldArt.map = function (W, H, rows) {
  var A = WorldArt, L = [], sky = '#0c0f33', atom = null, g = 7, rn = function () { g = g * 16807 % 2147483647; return g / 2147483647; }, r1 = function (v) { return typeof v === 'number' ? Math.round(v * 10) / 10 : v; };
  var hex = function (c) { return [1, 3, 5].map(function (i) { return parseInt(c.substr(i, 2), 16); }); }, mix = function (a, b, k) { a = hex(a); b = hex(b); return '#' + a.map(function (v, i) { return ('0' + Math.round(v + (b[i] - v) * k).toString(16)).slice(-2); }).join(''); };
  var parse = function (s) { var p = []; (s.match(/[MLCZ][^MLCZ]*/g) || []).forEach(function (c) { p.push(c[0]); c.slice(1).trim().split(/[ ,]+/).forEach(function (v) { if (v !== '') p.push(+v); }); }); return p; };
  var shift = function (p, y, z) { var i = -1; return p.map(function (v) { if (typeof v === 'string') { i = -1; return v; } i++; return r1(i % 2 ? y + v * z : W - (390 - v) * Math.min(1.25, Math.max(1, z)) - (W > 700 ? W * .06 : 0)); }); };
  var first = rows.length ? rows[0].y : 0; for (var i = 0; i < W * first / 1300; i++) L.push(['c', r1(rn() * W), r1(rn() * first), [1, 1.4, 2][Math.round(rn() * 2)], '#ffffff', .8]);
  rows.forEach(function (b) {
    var n = b.n, y = r1(b.y), h = b.h, c = A.P[n].band, D = A.BAND[n], z = Math.min(1.3, h / 49), foot = r1(b === rows[rows.length - 1] ? Math.max(H + 60, y + h + 60) : y + h + 60); if (!b.open) c = mix(c, sky, .52); else if (n >= 7.5) c = mix(c, '#ffffff', .04);
    if (b.cur) {
      var big = W >= 900, wd = { 1: 1, 2: 1, 5: 1, 9: 1, 10: 1 }[n], S = Math.min(h * (wd ? .86 : .98), W * (big ? .3 : .36)), Q = A.scene(n, { flat: true, ph: false, w: W, h: H, top: y, ground: y + h * .97, tx: 0, ty: 0, fx: W * (big ? .74 : wd ? .71 : .68), fy: y + h * .5, s: S });
      L.push(['f', ['M', 0, y, 'L', W, y, 'L', W, foot, 'L', 0, foot, 'Z'], A.P[n].sky[1]], ['clip', 0, y, W, r1(h)]); L = L.concat(Q.list); L.push(['endclip']);
      var a = Q.atom, k = Math.max(54, Math.min(130, a.size)); atom = { x: Math.min(a.x, W - k * .5 - 10), y: Math.max(y + k * .38, Math.min(y + h - k * .3, a.y)), size: k, rot: a.rot }; return;
    }
    var top = []; if (n === 5) { for (var q = 168; q < 392; q += 6) top.push('L', q, -(30 * Math.exp(-Math.pow((q - 262) / 34, 2)) + 17 * Math.exp(-Math.pow((q - 346) / 20, 2)))); } else if (D) top = parse(D[0]);
    L.push(['f', ['M', 0, foot, 'L', 0, y].concat(shift(top, y, z)).concat(['L', W + 2, y, 'L', W + 2, foot, 'Z']), c]);
    (D && D[1] || []).forEach(function (x) { if (x[0] === 'c') { var p = shift(['M', x[1], x[2]], y, z); L.push(['c', p[1], p[2], r1(5 * z), b.open ? '#ffd9ec' : mix('#ffd9ec', sky, .5)]); } else { var l = ['l', shift(parse(x[1]), y, z), b.open ? x[2] : mix(x[2], sky, .5), r1(x[3] * z), 1]; if (x[4]) l.push(x[4]); L.push(l); } });
  });
  return { base: sky, list: L, atom: atom };
};
/* one plain shape for the app: k kind, c color, w line width, o see-through, d dashes, s the path's letters, p all numbers in a row */
WorldArt.pack = function (list) {
  return list.map(function (x) {
    if (x[0] === 'c') return { k: 'c', p: [x[1], x[2], x[3]], c: x[4], o: x[5] == null ? 1 : x[5] }; if (x[0] === 'o') return { k: 'o', p: [x[1], x[2], x[3]], c: x[4], w: x[5], o: 1 };
    if (x[0] === 'clip') return { k: 'clip', p: x.slice(1), c: '#000000', o: 1 }; if (x[0] === 'endclip') return { k: 'end', p: [], c: '#000000', o: 1 };
    var s = '', p = []; x[1].forEach(function (v) { if (typeof v === 'string') s += v; else p.push(v); }); return x[0] === 'f' ? { k: 'f', s: s, p: p, c: x[2], o: x[3] == null ? 1 : x[3] } : { k: 'l', s: s, p: p, c: x[2], w: x[3], o: x[4] == null ? 1 : x[4], d: x[5] || null };
  });
};
