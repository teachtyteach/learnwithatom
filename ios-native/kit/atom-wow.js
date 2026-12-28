/* Atom's flight, from Tyler's own drawings (Dec 24 2026), played live by atom-live.js so he wears the student's gear.
   AtomWow.show(...)  big wins, full screen, in space.   AtomWow.small(box)  small wins, on any background.
   Picture: /space-bg.webp (the painting). */
window.AtomWow = (function () {
  'use strict';
  var LV = window.AtomLive, still = function () { return !LV || LV.still(); }, END = [5, 20, 1000];
  function el(t, c, h) { var e = document.createElement(t); if (c) e.className = c; if (h != null) e.innerHTML = h; return e; }
  function txt(t, c, s) { var e = el(t, c); e.textContent = s; return e; }
  var open = null, line = [], held = [];
  /* big wins take turns. Any other pop-up that wants to open during one waits until he is done. */
  var sm = window.HTMLDialogElement && HTMLDialogElement.prototype.showModal;
  if (sm) HTMLDialogElement.prototype.showModal = function () { if (open && !this.classList.contains('awow')) { if (held.indexOf(this) < 0) held.push(this); return; } return sm.apply(this, arguments); };
  function after() { if (open) return; if (line.length) return show(line.shift()); held.splice(0).forEach(function (d) { if (d.isConnected && !d.open) sm.call(d); }); }
  /* o: kick, title, sub, mark (html), old (html, the badge it replaces), count { to, end }, items [{ pic, name, wear() }], more, big (0 to 3), button, alt, onland, onshow, done(alt).
     He burns his check, it breaks up into sparks, the sparks rush into the badge, and the badge slams in. A tap jumps ahead. */
  function show(o) {
    if (open) { line.push(o); return; }
    var w = el(sm ? 'dialog' : 'div', 'awow'), items = (o.items || []).slice(0, 4), more = (o.more || o.items && o.items.more || 0) + Math.max(0, (o.items || []).length - 4); w.setAttribute('aria-label', o.title); if (items.length) w.classList.add('has-i'); if (items.length < 4 && !more) w.classList.add('few');
    var bk = el('canvas', 'awfx'), fr = el('canvas', 'awfx front'), sky = el('div', 'awsky'), st = el('div', 'awstage'), ray = el('div', 'awrays'), old = el('div', 'awbadge old', o.old || ''), im = el('div', 'awfly'), bd = el('div', 'awbadge' + (o.book ? ' book' : ''), o.mark && o.mark.nodeType ? '' : o.mark || ''), fl = el('div', 'awflash'), tx = el('div', 'awtx');
    st.append(sky, ray, bk, old, im, bd); w.append(st, fr, fl, tx);
    if (o.mark && o.mark.nodeType) { bd.append(o.mark); var gl = el('i', 'awshine'); o.mark.style.position = 'relative'; o.mark.append(gl); bd.shine = gl; }
    if (o.canvas) { var cv = el('canvas'); cv.id = 'confetti'; w.append(cv); }
    if (o.kick) tx.append(txt('p', 'awkick', o.kick)); var h = el('h2'); h.setAttribute('aria-label', o.title); String(o.title).split(' ').forEach(function (q, i) { var s = txt('span', '', q); s.setAttribute('aria-hidden', 'true'); s.style.setProperty('--i', i); h.append(s, ' '); }); tx.append(h); if (String(o.title).length > 22) h.classList.add('long');
    if (o.sub) tx.append(txt('p', 'awsub', o.sub)); var cnt = null; if (o.count) { cnt = txt('b', 'awcount', '0' + (o.count.end || '')); bd.append(cnt); }
    if (items.length) {
      var row = el('div', 'awitems'), hint = txt('p', 'awhint', 'Tap one to put it on'); items.forEach(function (it, i) { var c = el(it.wear ? 'button' : 'div', 'awit', '<span class="awpic">' + it.pic + '</span>'); if (it.wear) { c.type = 'button'; c.onclick = function (e) { e.stopPropagation(); if (!it.wear()) return; row.querySelectorAll('.awit').forEach(function (z) { if (z.dataset.k === c.dataset.k) z.classList.remove('on'); }); c.classList.add('on'); hint.textContent = it.name + ' is on'; if (LV) LV.refresh(); }; } c.dataset.k = it.kind || i; c.style.setProperty('--i', i); c.append(txt('span', 'awnm', it.name)); row.append(c); });
      if (more) { var m = el('div', 'awit more'); m.style.setProperty('--i', items.length); m.append(txt('b', '', '+' + more), txt('span', 'awnm', 'more')); if (items.length > 3) row.lastChild.replaceWith(m), m.firstChild.textContent = '+' + (more + 1), m.style.setProperty('--i', 3); else row.append(m); }
      tx.append(row); if (items.some(function (q) { return q.wear; })) tx.append(hint);
    }
    var ac = el('div', 'awac'), b = txt('button', 'awb', o.button || 'Continue'); b.type = 'button'; ac.append(b); if (o.alt) { var a = txt('button', 'awb ghost', o.alt); a.type = 'button'; ac.append(a); a.onclick = function () { shut(true); }; } tx.append(ac);
    var back = document.activeElement; document.body.append(w); if (sm) { sm.call(w); w.addEventListener('cancel', function (e) { e.preventDefault(); if (!hurry()) shut(false); }); } b.onclick = function () { shut(false); };
    /* the shine only shows on the badge itself */
    [bd].forEach(function (d) { var v = d.querySelector('svg'); if (v && !d.shine) try { var c = v.cloneNode(true); c.setAttribute('xmlns', 'http://www.w3.org/2000/svg'); var u = 'url("data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(c)) + '")', g = el('i', 'awshine'); g.style.webkitMaskImage = u; g.style.maskImage = u; d.append(g); d.shine = g; } catch (e) {} });
    function hurry() { return !!(act && act.A.skip && act.A.skip()); }
    function key(e) { if (e.key === 'Escape' || e.key === 'Enter' && document.activeElement !== a && !(document.activeElement && document.activeElement.classList.contains('awit'))) { e.preventDefault(); e.stopPropagation(); if (!hurry()) shut(false); } else if (e.key === 'Tab') { e.preventDefault(); var L = [].slice.call(w.querySelectorAll('button')), n = L.indexOf(document.activeElement); L[(n + (e.shiftKey ? L.length - 1 : 1)) % L.length].focus(); } }
    document.addEventListener('keydown', key, true); w.addEventListener('pointerdown', function () { hurry(); });
    function shut(alt) { if (!open) return; open = null; document.removeEventListener('keydown', key, true); w.classList.add('out'); LV.only = null; LV.go(); setTimeout(function () { if (act) act.stop(); if (w.close) try { w.close(); } catch (e) {} w.remove(); }, 300); try { back && back.isConnected && back.focus({ preventScroll: true }); } catch (e) {} if (o.done) o.done(!!alt); setTimeout(after, 320); }
    open = shut; LV.only = w;      // whoever is on the page behind holds still
    var said = false, ready = function () { if (open !== shut || said) return; said = true; w.classList.add('land'); setTimeout(function () { if (open === shut) b.focus({ preventScroll: true }); }, 700); if (o.onshow) try { o.onshow(); } catch (e) {} };
    var act = null, geo = null, pc = function (v) { return v * 33.3333 + '%'; }, t9 = 0;
    function measure() {
      var D = Math.min(2, window.devicePixelRatio || 1), W = w.clientWidth, H = w.clientHeight, l = st.offsetLeft, t = st.offsetTop, n = st.offsetWidth; geo = { D: D, l: l, t: t, w: n, px: W / 2 - l - n / 2, py: H * .47 - t - n / 2 };
      bk.style.left = -l - 60 + 'px'; bk.style.top = -t - 60 + 'px'; bk.style.width = W + 120 + 'px'; bk.style.height = H + 120 + 'px'; [[bk, W + 120, H + 120], [fr, W, H]].forEach(function (c) { var a = Math.round(c[1] * D), b = Math.round(c[2] * D); if (c[0].width !== a || c[0].height !== b) { c[0].width = a; c[0].height = b; } });
    }
    function frame(c) {
      /* the painting moves with his camera, so his planet and stars stay where they were drawn */
      sky.style.transform = 'translate(' + pc((END[0] + END[2] / 2 - c[0]) / c[2] - .5) + ',' + pc((END[1] + END[2] / 2 - c[1]) / c[2] - .5) + ') scale(' + END[2] / c[2] + ')';
      var F = act.A.fx; if (!F) return; if (!geo || ++t9 % 20 === 0) measure(); var k = geo.w / 1000, X = geo.px * F[12] + F[0] * k, Y = geo.py * F[12] + F[1] * k, D = geo.D;
      st.style.transform = 'translate(' + X.toFixed(2) + 'px,' + Y.toFixed(2) + 'px)'; ray.style.opacity = F[2]; ray.style.transform = 'translate(-50%,-50%) rotate(' + F[3] + 'rad)'; fl.style.opacity = F[10];
      bd.style.opacity = F[5]; bd.style.transform = 'translate(-50%,-50%) scale(' + F[4] + ')'; if (bd.shine) bd.shine.style.opacity = F[6] < 0 ? 0 : 1, bd.shine.style.setProperty('--x', F[6] < 0 ? '-60%' : F[6] * 220 - 60 + '%');
      old.style.opacity = o.old ? F[8] : 0; old.style.transform = 'translate(-50%,-50%) translateX(' + F[9] * k + 'px) scale(' + F[7] + ')';
      LV.sparks(act, bk, fr, { s: geo.w * D / c[2], x: c[0], y: c[1], ox: (geo.l + X) * D, oy: (geo.t + Y) * D, bx: (geo.l + 60) * D, by: (geo.t + 60) * D });
    }
    function up() { if (!cnt) return; var t = performance.now(), to = o.count.to; if (still()) { cnt.textContent = to + (o.count.end || ''); return; } (function go() { var k = Math.min(1, (performance.now() - t) / 900); cnt.textContent = Math.round(to * (1 - Math.pow(1 - k, 3))) + (o.count.end || ''); if (k < 1 && cnt.isConnected) requestAnimationFrame(go); })(); }
    act = LV.mount(im, { flight: 'sp', show: true, big: o.big || 0, z: '1', oncam: function (c) { if (act) frame(c); }, onstage: function (n) { if (n === 1 && o.onland) try { o.onland(); } catch (e) {} if (n >= 2.5 && !w.classList.contains('slam')) { w.classList.add('slam'); up(); try { navigator.vibrate && navigator.vibrate([18, 30, 40]); } catch (e) {} } if (n >= 2.5) ready(); } });
    addEventListener('resize', measure); setTimeout(function () { if (!said) { w.classList.add('slam'); up(); ready(); } }, 5200);
    return shut;
  }
  function small(box, px) { if (!box || !LV) return; var im = el('div', 'awsm'); im.style.width = (px || 190) + 'px'; box.prepend(im); LV.mount(im, { flight: 'fy' }); return im; }
  addEventListener('load', function () { setTimeout(function () { if (still() || navigator.connection && navigator.connection.saveData) return; new Image().src = '/space-bg.webp'; }, 7000); });
  return { show: show, small: small, get open() { return !!open; } };
})();
