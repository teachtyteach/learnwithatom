/* Draws AtomCore on a page.
   AtomLive.place(what, how)   every picture of Atom that matches comes alive, now and whenever the screen is drawn again
   AtomLive.mount(box, how)    puts him in any box
   AtomLive.outfit = function  what he is wearing: { hat, hatId, face, faceId, neck, neckId, defs, color, shift: 'rainbow' | 'sunset' | 'galaxy', noAntenna }
   He rests when nobody can see him, and holds still for people who turn motion off. */
var AtomLive = (function () {
  'use strict';
  var C = AtomCore, ART = /*ART*/, INK = '#1B2550', CHECK = 'data:image/webp;base64,/*CHECK*/', CB = [156, 472, 658, 822], doc = document, root = doc.documentElement;
  var list = [], raf = 0, last = 0, pics = {}, seeAt = null, keep = {}, rules = [], L = { outfit: null, mood: null, list: list, art: ART };
  function still() { try { var b = doc.body; return matchMedia('(prefers-reduced-motion: reduce)').matches || root.classList.contains('nomo') || root.dataset.motion === 'off' || !!b && (b.classList.contains('still') || b.classList.contains('nomotion')); } catch (e) { return false; } }

  /* ---- colors: only his metal takes the color, worked out on the paint itself, so it is never blurry ---- */
  function tint(hex, css) {
    var v = [1, 3, 5].map(function (i) { return parseInt(hex.substr(i, 2), 16) / 255 * .72; }), cl = function (x) { return Math.max(0, Math.min(1, x)); }, mx = function (m) { v = [0, 1, 2].map(function (r) { return cl(m[r * 3] * v[0] + m[r * 3 + 1] * v[1] + m[r * 3 + 2] * v[2]); }); };
    css.replace(/([a-z-]+)\(([^()]*(?:\([^)]*\))?[^()]*)\)/g, function (_, f, a) {
      var n = parseFloat(a), c, s; if (/%/.test(a)) n /= 100; if (isNaN(n)) n = 1;
      if (f === 'sepia') { s = 1 - Math.min(1, n); mx([.393 + .607 * s, .769 - .769 * s, .189 - .189 * s, .349 - .349 * s, .686 + .314 * s, .168 - .168 * s, .272 - .272 * s, .534 - .534 * s, .131 + .869 * s]); }
      else if (f === 'saturate' || f === 'grayscale') { s = f === 'saturate' ? n : 1 - Math.min(1, n); mx([.213 + .787 * s, .715 - .715 * s, .072 - .072 * s, .213 - .213 * s, .715 + .285 * s, .072 - .072 * s, .213 - .213 * s, .715 - .715 * s, .072 + .928 * s]); }
      else if (f === 'hue-rotate') { c = Math.cos(n * Math.PI / 180); s = Math.sin(n * Math.PI / 180); mx([.213 + c * .787 - s * .213, .715 - c * .715 - s * .715, .072 - c * .072 + s * .928, .213 - c * .213 + s * .143, .715 + c * .285 + s * .140, .072 - c * .072 - s * .283, .213 - c * .213 - s * .787, .715 - c * .715 + s * .715, .072 + c * .928 + s * .072]); }
      else if (f === 'brightness') v = v.map(function (x) { return cl(x * n); }); else if (f === 'contrast') v = v.map(function (x) { return cl((x - .5) * n + .5); });
    });
    return '#' + v.map(function (x) { return ('0' + Math.round(x * 255).toString(16)).slice(-2); }).join('');
  }
  var GL = /drop-shadow\([^#r]*((?:#[0-9a-f]+)|(?:rgba?\([^)]*\)))/i;
  function paint(k, css) {
    var s = ART.p[k], g; if (!css || ART.metal.indexOf(k) < 0) return s;
    var o = s.replace(/#[0-9A-Fa-f]{6}/g, function (h) { return h.toUpperCase() === INK || /^#(F43F5E|BE2A47|FDC3CC|FDB4C0|F97316)$/i.test(h) ? h : tint(h, css); });
    if ((g = GL.exec(css))) o = '<defs><filter id="gw" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="13"/></filter></defs><g filter="url(#gw)" opacity=".9">' + s.replace(/#[0-9A-Fa-f]{6}/g, g[1]) + '</g>' + o; return o;
  }
  function pic(key, svg, b, sc) {       // one piece, drawn at exactly the size it is needed
    var w = Math.max(1, Math.ceil((b[2] - b[0]) * sc)), h = Math.max(1, Math.ceil((b[3] - b[1]) * sc)), id = key + '|' + w; if (pics[id]) return pics[id];
    var o = pics[id] = { im: new Image(), ok: false, b: b }; o.im.onload = function () { o.ok = true; wake(); }; o.im.onerror = function () { o.ok = o.bad = true; };
    o.im.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="' + b[0] + ' ' + b[1] + ' ' + (b[2] - b[0]) + ' ' + (b[3] - b[1]) + '" width="' + w + '" height="' + h + '" preserveAspectRatio="none">' + svg + '</svg>'); return o;
  }
  function checkPic(fire) {          // his check, burned in the color of his booster
    var id = 'check' + (fire || ''), o = pics[id], R = C.ramp(fire); if (o) return o; o = pics[id] = { im: new Image(), ok: false, b: CB }; o.im.onerror = function () { o.ok = o.bad = true; };
    o.im.onload = function () {
      if (R) try {
        var c = doc.createElement('canvas'), x = c.getContext('2d'), T = [0, .42, .66, 1], rgb = R.map(function (h) { return [1, 3, 5].map(function (i) { return parseInt(h.substr(i, 2), 16); }); }), lut = [], i, k; c.width = o.im.naturalWidth; c.height = o.im.naturalHeight; x.drawImage(o.im, 0, 0); var D = x.getImageData(0, 0, c.width, c.height), d = D.data;
        for (i = 0; i < 256; i++) { var t = Math.max(0, Math.min(1, (i - 29) / 208)); k = t < T[1] ? 0 : t < T[2] ? 1 : 2; t = (t - T[k]) / (T[k + 1] - T[k]); lut.push(rgb[k].map(function (v, j) { return v + (rgb[k + 1][j] - v) * t; })); }
        for (i = 0; i < d.length; i += 4) if (d[i + 3]) { k = lut[d[i + 1]]; d[i] = k[0]; d[i + 1] = k[1]; d[i + 2] = k[2]; } x.putImageData(D, 0, 0); o.im = c;
      } catch (e) {} o.ok = true; wake();
    }; o.im.src = CHECK; return o;
  }
  /* the bits that fly off a booster */
  var GP = null; function glyphs() { return GP || (GP = C.KIND.map(function (k) { var p = new Path2D(), up = true; C.GLY[k].forEach(function (q) { if (q[0] === C.GAP) { p.closePath(); up = true; return; } if (up) { p.moveTo(q[0], q[1]); up = false; } else p.lineTo(q[0], q[1]); }); p.closePath(); return p; })); }
  var RIM = {}; function rim(h) { return RIM[h] || (RIM[h] = '#' + [1, 3, 5].map(function (i) { return ('0' + Math.round(parseInt(h.substr(i, 2), 16) * .66).toString(16)).slice(-2); }).join('')); }
  /* gear is drawn for the old tilted picture (256 wide). This stands it up on his head */
  var GT = 'rotate(-41.5100) translate(-558.080 -565.680) translate(106.330 36.570) scale(3.333330)', GB = { hat: [-300, -640, 300, -150], face: [-260, -430, 260, -80], neck: [-240, -270, 240, 60] };
  var TALL = {"tophat":-512,"chef":-506,"wizard":-552,"halo":-476,"pumpkin":-476,"sgh0":-478,"sgh1":-504,"sgh2":-528,"sgc0":-512,"sgc1":-550,"sgc2":-548,"sgc3":-556,"bdayhat":-556,"viking":-486,"goldcrown":-484,"flamecrown":-524,"sc_proto":-476,"h_u3":-484,"h_u10":-476,"e_witch":-500,"e_beanie":-484,"sh1":-520,"sh2":-514,"sh3":-530,"sh4":-576};      // how high the tall hats go
  function noGear() { return { color: '' }; }
  function wearing(o) { try { return (typeof o.gear === 'function' ? o.gear() : o.gear || L.outfit && L.outfit()) || noGear(); } catch (e) { return noGear(); } }

  function Actor(at, o) {
    this.o = o = o || {}; this.cv = doc.createElement('canvas'); this.cv.className = 'atl'; this.cv.setAttribute('aria-hidden', 'true'); this.x = this.cv.getContext('2d'); this.g = wearing(o); var h = this.g;
    this.A = C.make({ life: o.life, seed: o.seed, enter: still() ? '' : o.enter, flight: o.flight, show: o.show, big: o.big, fire: h.fire || '', hat: !!h.hat, face: !!h.face, neck: !!h.neck, antenna: !h.noAntenna, sleep: o.sleep }); if (o.mood || L.mood && !o.flight) this.A.setMood(o.mood || L.mood());
    this.stillOn = still(); if (this.stillOn) this.A.pose(); list.push(this); this.at(at);
  }
  var P = Actor.prototype;
  P.at = function (at) {                 // the screen was drawn again: he moves over without starting again
    var me = this, img = at.tagName === 'IMG', host = img ? at.parentElement : at; if (this.box) this.off(); this.box = at; this.img = img; this.host = host; this.lost = 0; this.seen = true; at.__atl = this;
    if (getComputedStyle(host).position === 'static') host.style.position = 'relative'; at.classList.add(img ? 'atl-img' : 'atl-box'); host.appendChild(this.cv); this.key = '';
    if (window.IntersectionObserver) { this.io = new IntersectionObserver(function (e) { me.seen = e[e.length - 1].isIntersecting; if (me.seen) wake(); }, { rootMargin: '60px' }); this.io.observe(at); }
    if (window.ResizeObserver) { this.ro = new ResizeObserver(function () { me.size(); wake(); }); this.ro.observe(at); }
    if (this.o.tap !== false) { this.btn = at.closest('button') || at; this.tapF = function (e) { var r = at.getBoundingClientRect(); me.tap(r.width ? (e.clientX - r.left) / r.width * 2 - 1 : 0); }; this.btn.addEventListener('click', this.tapF); }
    this.size(); wake();
  };
  P.off = function () { if (this.io) this.io.disconnect(); if (this.ro) this.ro.disconnect(); if (this.tapF) this.btn.removeEventListener('click', this.tapF); if (this.box) { this.box.classList.remove('atl-img', 'atl-box'); if (this.box.__atl === this) this.box.__atl = null; } };
  P.stop = function () { var i = list.indexOf(this); if (i >= 0) list.splice(i, 1); this.off(); this.cv.remove(); if (keep[this.o.key] === this) delete keep[this.o.key]; };
  P.tap = function (x) { if (this.stillOn) return; var n = this.A.tap(x || 0, 0); if (n && this.o.ontap) this.o.ontap(n); wake(); };
  P.play = function (q) { if (!this.stillOn) { this.A.play(q); wake(); } };
  P.size = function () {
    var b = this.box, w = b.offsetWidth, h = b.offsetHeight, X = this.img ? b.offsetLeft : 0, Y = this.img ? b.offsetTop : 0; if (!w || !h) { this.w = 0; return; }
    var D = Math.min(2.5, window.devicePixelRatio || 1), key = [w, h, X, Y, D].join(); if (key === this.key) return; this.key = key;
    var f = !!this.o.flight, g = f ? 1 : this.o.grow || 1.12, H = h * g, W0 = Math.max(w, H * .77), pad = f ? (this.o.flight === 'sp' ? Math.round(w * .5) : 0) : Math.round(H * .28), dy = f ? 0 : (h - H) / 2 + (this.o.dy || 0) * h, sz = w + 'x' + h + 'x' + D;
    this.W = f ? w + pad * 2 : W0 + pad * 2; this.H = f ? h + pad * 2 : H + pad * 2; this.pad = pad; this.tall = H; this.w = w; this.D = D;
    /* he hangs over the edges of his picture. The box stays small and inside, and is scaled up from there: a page laid out in columns would otherwise move him to another column */
    var st = this.cv.style, set = function (k, v) { st.setProperty(k, v, 'important'); }, Z = 8; set('position', 'absolute'); set('left', X + 'px'); set('top', Y + 'px'); set('width', this.W / Z + 'px'); set('height', this.H / Z + 'px'); set('transform-origin', '0 0'); set('transform', 'translate(' + (w - this.W) / 2 + 'px,' + (dy - pad) + 'px) scale(' + Z + ')');
    set('margin', '0'); set('pointer-events', 'none'); set('max-width', 'none'); set('max-height', 'none'); set('min-width', '0'); set('min-height', '0'); set('z-index', this.o.z || '1'); set('animation', 'none'); set('filter', 'none'); set('scale', 'none'); set('translate', 'none');
    if (sz !== this.sz) { this.sz = sz; this.cv.width = Math.round(this.W * D); this.cv.height = Math.round(this.H * D); this.pics = null; this.dirty = true; }
  };
  /* how big one of his units is, in canvas dots. A tall hat makes him a little smaller, so it always fits */
  P.unit = function (soft) {
    if (this.o.flight) return this.w * this.D / 1000; var h = this.g.hat ? TALL[String(this.g.hatId).replace(/^(?:[rm]|peek)_/, '')] || -470 : 0; this.top = Math.min(this.g.noAntenna ? -410 : -446, h);
    if (soft) { if (this.topE === undefined || this.stillOn) this.topE = this.top; this.topE += (this.top - this.topE) * .14; } return this.tall * this.D / (104 - (soft ? this.topE : this.top));
  };
  P.load = function () {
    var s = this.unit(), g = this.g, c = g.color || '', Q = {}, k, G = GL.test(c), get = function (n, part) { var m = ART.metal.indexOf(part) >= 0, b = ART.b[part]; if (m && G) b = [b[0] - 45, b[1] - 45, b[2] + 45, b[3] + 45]; Q[n] = pic(part + (m ? c : ''), paint(part, c), b, s); };
    ['finl', 'finr', 'nozzle', 'ant', 'head', 'logo'].forEach(function (p) { get(p, p); }); get('eye0', 'eye'); get('eye1', 'eye'); get('iris0', 'iris'); get('iris1', 'iris');
    if (g.shift && !this.stillOn) { this.rb = []; for (k = 0; k < (g.shift === 'rainbow' ? 24 : 7); k++) this.rb.push(['head', 'nozzle'].map(function (p) { var cc = 'sepia(1) saturate(3) hue-rotate(' + (g.shift === 'rainbow' ? k * 15 : g.shift === 'sunset' ? -40 + k * 50 / 6 : 200 + k * 15) + 'deg) brightness(' + (g.shift === 'galaxy' ? .9 + k * .025 : 1.06) + ')'; return pic(p + cc, paint(p, cc), ART.b[p], s); })); } else this.rb = null;
    for (k in GB) if (g[k]) Q[k] = pic(k + ':' + g[k + 'Id'] + g[k].length, '<defs>' + (g.defs || '') + '</defs><g transform="' + GT + '">' + g[k] + '</g>', GB[k], s);
    if (this.o.flight) Q.stroke = checkPic(g.fire); var h = tint('#E1E9F2', c || 'opacity(1)'), lum = c ? (parseInt(h.substr(1, 2), 16) * .3 + parseInt(h.substr(3, 2), 16) * .59 + parseInt(h.substr(5, 2), 16) * .11) / 255 : 1; this.line = lum < .36 ? '#C6D3EC' : INK; this.pics = Q;
  };
  P.ready = function () { if (!this.pics) this.load(); for (var k in this.pics) if (!this.pics[k].ok) return !!this.old && (this.use = this.old, true); this.old = this.use = this.pics; return true; };
  P.wear = function (g, act) {
    var was = this.g, A = this.A; var hot = (was.fire || '') !== (g.fire || ''); if (!hot && JSON.stringify([was.hatId, was.faceId, was.neckId, was.color]) === JSON.stringify([g.hatId, g.faceId, g.neckId, g.color])) return; this.g = g; if (hot) A.booster(g.fire || '', this.stillOn || act === false);
    A.hat = !!g.hat; A.face = !!g.face; A.neck = !!g.neck; A.antenna = !g.noAntenna; this.pics = null; this.dirty = true; if (this.stillOn) { A.pose(); wake(); return; }
    if (act !== false && (!this.o.flight || this.A.fx && A.stage >= 3)) { if (g.hat && g.hatId !== was.hatId) A.play('hat'); else if (g.face && g.faceId !== was.faceId) A.play('face'); else if (g.neck && g.neckId !== was.neckId) A.play('neck'); else if ((g.color || '') !== (was.color || '')) A.play('flip'); else if (!hot) A.play('tilt'); } wake();
  };
  /* a list of small things: what, color, x, y, size, turn, alpha */
  function bitsOn(x, O, B, from, base, at) {
    at = at === undefined ? C.BITS : at; var n = O[at], G = glyphs();
    for (var i = 0; i < n; i++) { var j = at + 1 + i * 7, z = O[j + 4], c = B[from + O[j + 1]] || B[0], g = C.KIND[O[j]]; if (!(z > .3)) continue; x.globalAlpha = O[j + 6]; x.translate(O[j + 2], O[j + 3]); x.rotate(O[j + 5]); x.scale(z, z); x.fillStyle = c; if (g !== 'streak' && g !== 'shock' && g !== 'ring') { x.strokeStyle = rim(c); x.lineWidth = .3; x.stroke(G[O[j]]); } x.fill(G[O[j]], 'evenodd'); base(); } x.globalAlpha = 1;
  }
  var DRAG = ['#D93A58', '#A9B6CF', '#D6DEEE', '#D6DEEE', '#8FA0BF', '#D93A58'], FLECK = ['#F2552E', '#FCA526'];
  P.draw = function () {
    var x = this.x, O = this.A.out, D = this.D, Q = this.use || this.pics, m, s, i, v, G = C.GAP, LN = this.line || INK, o = this.o, fl = !!o.flight, au = this.A.gold, base = function () { x.setTransform(m[0], m[1], m[2], m[3], m[4], m[5]); }; if (!Q) return;
    x.setTransform(1, 0, 0, 1, 0, 0); x.clearRect(0, 0, this.cv.width, this.cv.height); x.imageSmoothingQuality = 'high'; x.lineCap = x.lineJoin = 'round';
    if (fl) { v = this.A.camera(); s = this.w * D / v[2]; m = [s, 0, 0, s, this.pad * D - v[0] * s, this.pad * D - v[1] * s]; if (o.oncam) o.oncam(v); } else { s = this.unit(true); m = [s, 0, 0, s, this.W * D / 2, (this.pad - this.topE * s / D) * D]; }
    var hk = Math.sqrt(Math.abs(O[37] * O[40] - O[38] * O[39])) || 1;
    /* one shape can hold several small ones, each with its own color */
    var shape = function (n, how, col, w) {
      var b = C.HEAD + n * C.SLOT, c = O[b], up = true, k = 0, multi = Array.isArray(col); if (!c) return false; var ink = function () { var q = multi ? col[k % col.length] : col; if (how === 'fill') { x.closePath(); x.fillStyle = q; x.fill(); } else if (how === 'line') { x.strokeStyle = q; x.lineWidth = w; x.stroke(); } };
      x.beginPath(); for (var j = 0; j < c; j++) { var px = O[b + 1 + j * 2], py = O[b + 2 + j * 2]; if (px === G) { up = true; if (multi) { ink(); k++; x.beginPath(); } continue; } if (up) { x.moveTo(px, py); up = false; } else x.lineTo(px, py); } ink(); return true;
    };
    var put = function (n, alt, al) { var b = 2 + n * 7, a = O[b + 6] * (al === undefined ? 1 : al), p = alt || Q[C.IMG[n]]; if (!(a > .01) || !p || p.bad || !p.ok) return; x.globalAlpha = Math.min(1, a); x.transform(O[b], O[b + 1], O[b + 2], O[b + 3], O[b + 4], O[b + 5]); x.drawImage(p.im, p.b[0], p.b[1], p.b[2] - p.b[0], p.b[3] - p.b[1]); x.globalAlpha = 1; base(); };
    var op = Math.min(1, Math.max(0, O[1])).toFixed(2); if (op !== this.op) { this.op = op; this.cv.style.setProperty('opacity', op, 'important'); } base();
    if (O[8] > 0 && Q.stroke && Q.stroke.ok) {
      if (O[0] > 0) { var t = this.tmp || (this.tmp = doc.createElement('canvas')), k2 = x; if (t.width !== this.cv.width || t.height !== this.cv.height) { t.width = this.cv.width; t.height = this.cv.height; } x = t.getContext('2d'); x.setTransform(1, 0, 0, 1, 0, 0); x.clearRect(0, 0, t.width, t.height); x.lineCap = x.lineJoin = 'round'; base(); shape(16, 'line', '#000', O[0]); shape(17, 'fill', '#000'); x.globalCompositeOperation = 'source-in'; x.drawImage(Q.stroke.im, CB[0], CB[1], CB[2] - CB[0], CB[3] - CB[1]); x.globalCompositeOperation = 'source-over'; x = k2; x.setTransform(1, 0, 0, 1, 0, 0); x.drawImage(t, 0, 0); base(); }
      else if (O[0] < 0) x.drawImage(Q.stroke.im, CB[0], CB[1], CB[2] - CB[0], CB[3] - CB[1]);
    }
    var B = C.colors(this.A.fire, performance.now() / 1000);
    if (B) { for (i = 0; i < 3; i++) shape(i, 'fill', B[i]); shape(4, 'fill', [B[3], B[4]]); shape(5, 'fill', [B[0], DRAG[1], DRAG[2], DRAG[3], DRAG[4], B[0]]); bitsOn(x, O, B, 5, base); }
    else { shape(0, 'fill', !fl ? '#F9701E' : au ? '#FB8A22' : '#F2552E'); shape(1, 'fill', !fl ? '#FDB02B' : au ? '#FDC23A' : '#FCA526'); shape(2, 'fill', '#FFEDB0'); shape(4, 'fill', FLECK); shape(5, 'fill', DRAG); }
    var rb = null, rn, rf = 0; if (this.rb) { var T = performance.now() / 1000, n0 = this.rb.length, u = this.g.shift === 'rainbow' ? T / 7 * n0 : (.5 - .5 * Math.cos(T * Math.PI / 3)) * (n0 - 1.001); rf = u % 1; rb = this.rb[Math.floor(u) % n0]; rn = this.rb[(Math.floor(u) + 1) % n0]; if (!rb[0].ok || !rb[1].ok || !rn[0].ok || !rn[1].ok) rb = null; }
    put(1); put(2); put(4); put(3, rb && rb[1]); if (rb) put(3, rn[1], rf); put(5, rb && rb[0]); if (rb) put(5, rn[0], rf); put(6);
    for (i = 0; i < 2; i++) { var cut = O[C.HEAD + (6 + i) * C.SLOT]; if (cut) { x.save(); shape(6 + i, 'cut'); x.closePath(); x.clip(); } put(7 + i * 2); put(8 + i * 2); if (cut) { x.restore(); base(); } shape(8 + i, 'line', INK, 11 * hk); shape(10 + i, 'line', LN, 12.5 * hk); }
    shape(12, 'line', LN, 11.5 * hk); if (shape(13, 'fill', INK)) { x.lineWidth = 9 * hk; x.strokeStyle = LN; x.stroke(); } shape(14, 'fill', '#F43F5E'); put(11); put(12); put(13); shape(15, 'line', o.flight === 'sp' ? '#FFE6A3' : '#FB9A1E', 9);
  };

  function wake() { if (!raf && list.length) raf = requestAnimationFrame(tick); }
  function one(a, now, dt) {
    if (!a.box.isConnected) { if (!a.lost) a.lost = now; else if (now - a.lost > 4000) a.stop(); return true; } a.lost = 0; if (!a.seen || L.wait && !a.o.flight || L.only && !L.only.contains(a.box)) return false;
    a.n = (a.n || 0) + 1; if (a.n % 12 === 0 || !a.w) a.size(); if (!a.w) return a.n < 90; if (!a.ready()) return false;
    if (a.stillOn) { if (a.dirty || !a.shown) { a.draw(); a.dirty = false; } if (!a.shown) { a.shown = 1; if (a.o.onshow) a.o.onshow(); if (a.o.onstage) { a.o.onstage(1); a.o.onstage(2); } } return false; }
    a.skip = (a.skip || 0) + dt; if (a.A.asleep && a.skip < .06) return true;
    if (seeAt && a.o.watch !== false && (!a.o.flight || a.A.fx && a.A.stage >= 3)) { var r = a.box.getBoundingClientRect(), dx = seeAt[0] - r.left - r.width / 2, dy = seeAt[1] - r.top - r.height * .4, d = Math.max(170, Math.hypot(dx, dy)); a.A.look(dx / d, dy / d); }
    a.A.frame(a.shown ? (a.o.speed || 1) * Math.min(a.skip, a.o.flight ? 1 / 24 : .1) : 0); a.skip = 0; a.draw(); a.dirty = false; if (!a.shown) { a.shown = 1; if (a.o.onshow) a.o.onshow(); }
    if (a.o.onstage && a.A.stage > (a.said || 0)) { a.said = a.A.stage; a.o.onstage(a.said); } if (a.A.gone) { var f = a.o.ongone; a.stop(); if (f) f(); } return true;
  }
  function tick(now) { raf = 0; var dt = last && now - last < 250 ? (now - last) / 1000 : 1 / 60, any = false; last = now; list.slice().forEach(function (a) { try { if (one(a, now, dt)) any = true; } catch (e) { a.stop(); setTimeout(function () { throw e; }); } }); if (any && !doc.hidden) wake(); else last = 0; }
  doc.addEventListener('visibilitychange', function () { if (!doc.hidden) { last = 0; wake(); } });
  /* he looks at the finger or the mouse for a moment, then gets on with it */
  var lt = 0; function see(e) { if (!list.length) return; seeAt = [e.clientX, e.clientY]; clearTimeout(lt); lt = setTimeout(function () { seeAt = null; list.forEach(function (a) { a.A.look(null); }); }, e.type === 'pointerdown' ? 900 : 1300); wake(); }
  addEventListener('pointerdown', see, { passive: true, capture: true }); addEventListener('pointermove', function (e) { if (e.pointerType === 'mouse') see(e); }, { passive: true });

  function mount(at, o) { if (!at || !doc.createElement('canvas').getContext) return null; if (at.__atl) at.__atl.stop(); return new Actor(at, o); }
  /* ---- places: a picture of him that comes alive. key: the same Atom when the screen is drawn again ---- */
  function scan() {
    rules.forEach(function (r) { doc.querySelectorAll(r.sel).forEach(function (im) {
      if (im.__atl || r.not && im.closest(r.not)) return; var o = r.o, k = o.key, a = k && keep[k];
      if (a && !a.box.isConnected) { a.at(im); if (o.again && !a.stillOn) a.play(o.again); return; } if (a && a.box.offsetParent) return; if (a) a.stop();
      var q = {}; for (var p in o) q[p] = o[p]; q.enter = o.first && !keep['did:' + k] ? o.first : o.enter; keep['did:' + k] = 1; a = new Actor(im, q); if (k) keep[k] = a; if (o.then) a.A.then(o.then);
    }); });
  }
  function soon() { if (soon.q) return; soon.q = true; (window.atomSoon || queueMicrotask)(function () { soon.q = false; try { scan(); } catch (e) { console.error(e); } }); }
  L.place = function (sel, o) { rules.push({ sel: sel, o: o || {}, not: (o || {}).not }); if (!L.mo) { L.mo = new MutationObserver(soon); L.mo.observe(doc.body, { childList: true, subtree: true }); } soon(); };
  /* his clothes changed, his mood changed, or motion was turned on or off */
  L.refresh = function () { var s = still(), g = null; list.slice().forEach(function (a) { if (a.stillOn !== s) { a.stillOn = s; a.pics = null; a.dirty = true; if (s) a.A.pose(); } if (!a.o.gear) a.wear(g = g || wearing(a.o)); if (L.mood && !a.o.mood && !a.o.flight) { a.A.setMood(L.mood()); if (s) { a.A.pose(); a.dirty = true; } } }); wake(); try { save(); } catch (e) {} };
  L.go = function () { L.wait = false; wake(); };
  /* the loading screen comes before everything else, so it remembers what he wore last time */
  function save() { var g = L.outfit && L.outfit(); if (!g) return; var id = [g.hatId, g.faceId, g.neckId, g.color, g.fire].join(); if (id === save.id) return; save.id = id; var s = JSON.stringify(g); if (s.length < 90000) localStorage.setItem('atom:worn', s); else localStorage.removeItem('atom:worn'); }
  L.worn = function () { try { return JSON.parse(localStorage.getItem('atom:worn')) || noGear(); } catch (e) { return noGear(); } };
  /* a picture of a booster for the reward tiles: the end of his rocket and the fire coming out */
  var TT = { fire: .12, bolt: .3, goo: 2.3, wisp: .9, ribbon: .55, shard: .5, pixel: .4 }, tid = 0;
  L.tile = function (id) {
    id = String(id || '').replace(/^[mr]_/, ''); var F = C.FIRES[id] || C.PLAIN, B = C.colors(id, .35) || ['#F9701E', '#FDB02B', '#FFEDB0'], o = '', i, n = ++tid, le = 82 * Math.min(1.1, F.l || 1), wi = 25 * (F.w || 1);
    for (i = 0; i < 3; i++) { var d = '', up = true; C.flames(F, i, TT[F.b] || .35).forEach(function (q) { if (q[0] === C.GAP) { d += 'Z'; up = true; return; } d += (up ? 'M' : 'L') + (q[1] * wi * C.WS[i]).toFixed(1) + ' ' + (q[0] * le * C.LS[i]).toFixed(1); up = false; }); o += '<path d="' + d + 'Z" fill="' + B[i] + '"/>'; }
    if (F.s) [[-31, 40, 11, -14], [30, 58, 12.5, 16], [-19, 76, 9, 24], [33, 24, 7.5, -20], [12, 88, 7, 8]].forEach(function (q, j) { if (F.s.k[0] === 'ring' && j > 2) return; var k = F.s.k[j % F.s.k.length], c = F.s.turn ? B[5 + j % 4] : F.s.c[j % F.s.c.length], z = q[2] * (k === 'dot' || k === 'streak' ? .55 : 1), d = '', up = true; C.GLY[k].forEach(function (p) { if (p[0] === C.GAP) { d += 'Z'; up = true; return; } d += (up ? 'M' : 'L') + p[0].toFixed(2) + ' ' + p[1].toFixed(2); up = false; }); o += '<path transform="translate(' + q[0] + ' ' + q[1] + ') rotate(' + (F.s.up ? q[3] / 2 : q[3]) + ') scale(' + z + ')" d="' + d + 'Z" fill="' + c + '" stroke="' + rim(c) + '" stroke-width=".16" fill-rule="evenodd"/>'; });
    return '<svg class="bootile" viewBox="-62 -34 124 134" width="56" height="54" aria-hidden="true"><defs><linearGradient id="bt' + n + '" x1="0" x2="1"><stop offset="0" stop-color="#7C8AA8"/><stop offset=".32" stop-color="#E4EAF5"/><stop offset=".62" stop-color="#A9B5CC"/><stop offset="1" stop-color="#5C6A8A"/></linearGradient></defs>' + o + '<path d="M-20 -30L20 -30L29 2Q0 9 -29 2Z" fill="url(#bt' + n + ')" stroke="#1B2550" stroke-width="4" stroke-linejoin="round"/><path d="M-24 -13Q0 -7 24 -13" fill="none" stroke="#1B2550" stroke-width="2.6" opacity=".55"/></svg>';
  };
  /* a big win: the sparks go on two canvases of their own, one behind him and one in front (atom-wow.js) */
  L.sparks = function (a, back, front, view) {
    var F = a.A.fx, n = a.A.FXB, B = C.colors(a.A.fire, performance.now() / 1000), pal = (B ? B.slice(0, 3).concat(B.slice(5)) : ['#F9701E', '#FDB02B', '#FFEDB0']), G = glyphs(), m = F[n];
    [back, front].forEach(function (cv) { var x = cv.getContext('2d'); x.setTransform(1, 0, 0, 1, 0, 0); x.clearRect(0, 0, cv.width, cv.height); cv.x2 = x; });
    for (var i = 0; i < m; i++) {
      var j = n + 1 + i * 7, c = F[j + 1], far = c >= 32, x = far ? back.x2 : front.x2, cw = x.canvas, z = F[j + 4] * view.s, px = (F[j + 2] - view.x) * view.s + (far ? view.bx : view.ox), py = (F[j + 3] - view.y) * view.s + (far ? view.by : view.oy), k = C.KIND[F[j]]; if (c >= 32) c -= 32; if (!(z > .3) || px < -z * 2 || py < -z * 2 || px > cw.width + z * 2 || py > cw.height + z * 2) continue;
      var col = c === 20 ? '#FFFFFF' : c === 21 ? '#FFE9A8' : c === 22 ? '#FBBF24' : pal[c] || pal[1]; x.setTransform(1, 0, 0, 1, px, py); x.globalAlpha = F[j + 6];
      if (k === 'glow') { var g = x.createRadialGradient(0, 0, 0, 0, 0, z); g.addColorStop(0, col); g.addColorStop(.35, col + '99'); g.addColorStop(1, col + '00'); x.fillStyle = g; x.beginPath(); x.arc(0, 0, z, 0, 7); x.fill(); continue; }
      x.rotate(F[j + 5]); x.scale(z, z); x.fillStyle = col; x.fill(G[F[j]], 'evenodd');
    }
  };
  /* get the check in his fire's colors ready early, so a win starts the moment it is earned */
  if (!still()) setTimeout(function () { try { checkPic((L.outfit() || {}).fire || ''); var i = new Image(); i.src = '/space-bg.webp'; } catch (e) {} }, 6000);
  L.mount = mount; L.paint = paint; L.box = GB; L.tint = tint; L.still = still; L.gt = GT; L.core = C; L.tick = one; L.keep = keep; return L;
})();
