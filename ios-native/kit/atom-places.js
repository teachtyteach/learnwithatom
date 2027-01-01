/* ===================== Where Atom lives on each page, and how he acts there (atom-live.js draws him) ===================== */
(function () {
  'use strict'; var A = window.AtomLive, app = '__APP__', G = window.AtomGear; if (!A || !G) return;
  var SHIFT = { rainbow: 'rainbow', saC2: 'rainbow', sunset: 'sunset', galaxy: 'galaxy' };
  var FIRE = function (id) { return String(id || '').replace(/^[mr]_/, '').replace(/^none$/, ''); };
  if (app === 'math') {
    var RA = window.ATOM_READ_ART || { gear: {}, defs: '' }, on = function (c) { var k = lkId(c); return k === 'none' ? '' : k; };
    var part = function (k, id) { var g = (RA.gear[k] || []).filter(function (x) { return x[0] === id.slice(2); })[0]; return g ? G.art(k.slice(1), g[0], k === 'ghat' && g[3] === RA.hatT ? HAT_XF : g[3], g[2]) : ''; };
    A.outfit = function () {
      if (S.teacher) return { color: '' }; var h = on('hat'), f = on('face'), n = on('neck'), c = on('atomc'), p = c && ACOL[c], o = { fire: FIRE(on('fire')), hatId: h, faceId: f, neckId: n, defs: h || f || n ? RA.defs + G.defs : '', noAntenna: G.hidesAntenna(h) };
      if (h) o.hat = /^r_/.test(h) ? part('ghat', h) : HAT_ART[h] ? G.art('hat', h, HAT_XF, HAT_ART[h]()) : ''; if (f) o.face = part('gface', f); if (n) o.neck = part('gneck', n);
      o.color = p ? (p.gray ? 'grayscale(1)' : 'sepia(1)') + (p.sat ? ' saturate(' + p.sat + ')' : '') + (p.hue ? ' hue-rotate(' + p.hue + 'deg)' : '') + (p.bri ? ' brightness(' + p.bri + ')' : '') + (p.con ? ' contrast(' + p.con + ')' : '') + (p.glow ? ' drop-shadow(0 0 5px ' + p.glow + ')' : '') : '';
      o.shift = SHIFT[String(c).replace(/^(ac|r)_/, '')] || ''; return o;
    };
    A.mood = function () { var m = moodOf(); return m === 'excited' ? 'happy' : m || ''; };
    A.place('.wA:not(.big) img', { key: 'home', life: 'home', first: 'arrive', grow: 1.06, dy: .02 }); A.place('.wA.big img', { key: 'pv', life: 'dress', first: 'arrive', grow: 1.02, dy: .01 });
    A.place('.peek img', { key: 'home', life: 'home', first: 'arrive', grow: 1.36, dy: .06 });
    A.place('.card.preview .pvbot,.rwpv>img', { key: 'pv', life: 'dress', first: 'arrive', grow: 1.4 });
    A.place('.rwsheet .shat', { life: 'dress', enter: 'arrive', grow: 1.18 });
    A.place('.ovbot', { enter: 'arrive', then: 'proud', grow: 1.2 });
    A.place('.welbot:not(.sm)', { key: 'wel', life: 'home', first: 'arrive', then: 'wave', grow: 1.2 }); A.place('.welbot.sm', { key: 'wels', life: 'home', first: 'arrive', grow: 1.25 });
    A.place('.mastered .mbot', { enter: 'arrive', then: 'proud', mood: 'happy', grow: 1.2 }); A.place('.card.alldone>img', { key: 'done', life: 'home', mood: 'happy', first: 'arrive', grow: 1.25 });
    A.place('.card.empty>img,.card.about>img', { key: 'card', life: 'home', first: 'arrive', grow: 1.25 });
    var d0 = dressAll; dressAll = function () { d0.apply(this, arguments); A.refresh(); }; var c0 = applyComfort; applyComfort = function () { c0.apply(this, arguments); A.refresh(); };
  }
  if (app === 'read') {
    A.outfit = function () {
      if (isAdult()) return { color: '' }; var p = gearNow(), o = {}, at = xGet('atomc') || '', gd = document.getElementById('gfx'), get = function (k) { var q = {}; q[k] = p[k]; return p[k] ? gearLayers(q) : ''; };
      o.hatId = p.ghat || (p.bday ? 'bdayhat' : ''); o.faceId = p.gface || ''; o.neckId = p.gneck || ''; o.hat = p.ghat ? get('ghat') : p.bday ? gearLayers({ bday: true }) : ''; o.face = get('gface'); o.neck = get('gneck');
      o.defs = o.hat || o.face || o.neck ? (gd && gd.parentNode ? gd.parentNode.innerHTML : '') + G.defs : ''; o.noAntenna = G.hidesAntenna(o.hatId); o.color = at ? TINTS[at] || '' : ''; o.shift = SHIFT[at] || ''; o.fire = FIRE(xGet('fire')); return o;
    };
    A.mood = function () { return settings.motion ? '' : atomMood(); };
    A.place('.wread .wA:not(.big) img', { key: 'home', life: 'home', first: 'arrive', grow: 1.06, dy: .02 }); A.place('.wread .wA.big img', { key: 'pv', life: 'dress', first: 'arrive', grow: 1.02, dy: .01 });
    A.place('#empty img.mascot', { key: 'empty', life: 'read', first: 'arrive', grow: 1.15 }); A.place('#statsEmpty img.mascot', { key: 'stats', life: 'read', first: 'arrive', grow: 1.15 });
    A.place('#rwPv .pvimg', { key: 'pv', life: 'dress', first: 'arrive', grow: 1.35 }); A.place('.wbig', { key: 'big', life: 'home', first: 'arrive', then: 'wave', grow: 1.1 });
    A.place('.wmascot', { key: 'wm', life: 'home', first: 'arrive', then: 'wave', grow: 1.1 }); A.place('.doneimg', { key: 'fin', enter: 'arrive', then: 'proud', mood: 'happy', grow: 1.1 }); A.place('.wxatom img', { key: 'wx', life: 'home', first: 'arrive', again: 'nod', mood: 'happy', grow: .98, dy: -.03 });
    A.place('dialog img.mascot', { life: 'home', enter: 'arrive', grow: 1.2, not: '.xth' });
    var x0 = applyExtras; applyExtras = function () { x0.apply(this, arguments); A.refresh(); };
    var g0 = setMascots; setMascots = function () { g0.apply(this, arguments); A.refresh(); };
    /* the visitor in the corner flies in, says hi and flies off. He wears the season's hat if he has no hat of his own */
    var pk = document.getElementById('peek'), who = null;
    showPeek = function () {
      var kind = hatFor(evToday()), g = A.outfit(); if (!g.hat) { g.hat = G.art('hat', 'peek_' + kind, 'translate(203.6 82.5) rotate(42) scale(.74)', hatSvg(kind)); g.hatId = 'peek_' + kind; g.noAntenna = G.hidesAntenna(kind); var gd = document.getElementById('gfx'); g.defs = (gd && gd.parentNode ? gd.parentNode.innerHTML : '') + G.defs; }
      if (who) who.stop(); pk.innerHTML = '<span class="pkbox"></span>'; delete pk.dataset.said; pk.dataset.line = HAT_LINES[kind] || 'Hi! Happy reading!'; pk.classList.add('on'); who = A.mount(pk.firstChild, { life: 'home', enter: 'arrive', gear: g, mood: 'happy', z: '3' }); if (who) who.A.then('wave');
      clearTimeout(peekHide); peekHide = setTimeout(hidePeek, 8000);
    };
    hidePeek = function () { clearTimeout(peekHide); if (!who) { pk.classList.remove('on', 'hop'); return; } var w = who; who = null; w.o.ongone = function () { if (!who) pk.classList.remove('on', 'hop'); }; if (w.stillOn || !w.w) { w.stop(); w.o.ongone(); } else w.play('leave'); };
    /* breathing: he fills up and lets it go with you */
    var o0 = openCalm; openCalm = function () {
      o0.apply(this, arguments); var cv = document.querySelector('.calmcv'); if (!cv || isAdult()) return; var b = document.createElement('div'); b.className = 'calmatom'; cv.after(b); var a = A.mount(b, { life: 'still', enter: 'arrive', watch: false, sleep: false, mood: '' }), t0 = performance.now(), hint = document.querySelector('.calmhint');
      (function go() { if (!b.isConnected) return; var br = /^(Breathe|Hold|Respira|Inhala|Exhala|Aguanta)/.test(hint ? hint.textContent : ''); b.classList.toggle('off', !br); if (a && br && !a.stillOn && performance.now() - t0 > 900) a.A.breathe(window.__calmB || 0); requestAnimationFrame(go); })();
    };
  }
  if (app === 'home') {
    var H = window.ATOM_HOME_LOOK, L = window.AtomLocker, by = function (l, id) { return (l || []).filter(function (x) { return x[0] === id; })[0]; }; if (!H || !L) return;
    A.outfit = function () {
      var p = L.profile(), h = by(H.hat, p.hat), f = by(H.face, p.fc), n = by(H.neck, p.nk), c = by(H.co, p.co); return { fire: FIRE(p.bo), hatId: h ? p.hat : '', faceId: f ? p.fc : '', neckId: n ? p.nk : '', hat: h ? G.art('hat', p.hat, h[3], h[2]) : '', face: f ? G.art('face', p.fc, f[3], f[2]) : '', neck: n ? G.art('neck', p.nk, n[3], n[2]) : '',
        defs: h || f || n ? H.defs + G.defs : '', noAntenna: G.hidesAntenna(h ? p.hat : ''), color: c ? c[2] || '' : '', shift: c ? SHIFT[String(p.co).replace(/^(r|m_ac)_/, '')] || '' : '' };
    };
    A.place('#pvAtom', { key: 'home', life: 'home', first: 'arrive', grow: 1.06, dy: .02 }); A.place('.shd .mini', { life: 'dress', enter: 'arrive', grow: 1.3 }); A.place('.wbox .wfig', { life: 'home', enter: 'arrive', then: 'wave', grow: 1.06 });
    L.onChange(function () { A.refresh(); }); A.mood = function () { var h = new Date().getHours(); return h >= 21 || h < 5 ? 'sleepy' : ''; };
  }
  /* he comes in when the loading screen is gone, not behind it */
  A.refresh();
})();
