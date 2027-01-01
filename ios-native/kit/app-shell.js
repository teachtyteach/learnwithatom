/* App layout (Dec 2026). Runs on the website too since Dec 24 (html.as-web). In the old wrapper app html.as-app is set.
   Wide screens (Chromebooks, laptops) show the parts side by side. Narrow ones use tabs.
   Rules: nothing moves sideways. A screen fits on one page. If it can't, it is split into tabs. Only then may it scroll. */
(function () {
  var APP = !!window.ATOM_APP, R = document.documentElement, page = document.getElementById('app') ? 'math' : document.getElementById('library') ? 'read' : 'home';
  R.classList.add('as', 'as-' + page, APP ? 'as-app' : 'as-web');
  var $ = function (s, r) { return (r || document).querySelector(s); }, $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };
  var strip = document.createElement('div'); strip.className = 'as-top'; document.body.appendChild(strip);

  /* iPhone zooms in by itself when you tap a box with small text. Never allow that. */
  var vp = $('meta[name=viewport]'); if (vp && APP) vp.content = 'width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover';
  /* iPhone Duo keeps the clock on the side. Then the tabs go on that side too. */
  var probe = document.createElement('div'); probe.style.cssText = 'position:fixed;visibility:hidden;pointer-events:none;width:0;height:0;padding:0 env(safe-area-inset-right) 0 env(safe-area-inset-left)'; document.body.appendChild(probe);
  function rail() { var c = getComputedStyle(probe), r = parseFloat(c.paddingRight) || 0, l = parseFloat(c.paddingLeft) || 0; R.classList.toggle('as-rail', Math.max(r, l) >= 60); R.classList.toggle('as-rail-l', l >= 60 && l > r); R.style.setProperty('--rr', r + 'px'); R.style.setProperty('--rl', l + 'px'); }

  /* ---- which box holds the screen ---- */
  function box() {
    if (page === 'math') return $('#app');
    if (page === 'home') return $('.wrap');
    var s = document.body.dataset.screen; return s ? document.getElementById(s) : $$('.screen').filter(function (x) { return x.offsetParent; })[0];
  }

  /* ---- tabs for screens that hold too much ---- */
  var picked = {}, listed = false, wideNow = null;
  function wide() { return window.innerWidth >= 1000 && window.innerHeight >= 480 && !R.classList.contains('as-rail'); }
  /* side by side: each part gets a column. The parts must follow each other on the page (Math can be put in order, Reading already is) */
  function cols(b, after, parts, order) {
    parts = parts.map(function (p) { return p.filter(Boolean); }).filter(function (p) { return p.length; }); if (parts.length < 2) return;
    var al = kids(b), at = al.indexOf(after), foot = al.filter(function (e) { return /foot/.test(e.className); });
    al.slice(0, at + 1).forEach(function (e) { e.classList.add('as-span'); });
    if (order) { parts.forEach(function (p) { p.forEach(function (e) { b.appendChild(e); }); }); foot.forEach(function (e) { b.appendChild(e); }); }
    parts.forEach(function (p, i) { if (i) p[0].classList.add('as-cb'); }); b.style.setProperty('--asc', parts.length); b.classList.add('as-cols');
  }
  function undo() {
    $$('.as-seg').forEach(function (e) { e.remove(); });
    ['as-off', 'as-gone', 'as-cb', 'as-span', 'as-cols'].forEach(function (c) { $$('.' + c).forEach(function (e) { e.classList.remove(c); }); });
    $$('[data-as-tab]').forEach(function (e) { delete e.dataset.asTab; });
  }
  function tabs(id, after, parts) {   // parts: [[label, [elements]]]
    parts = parts.map(function (p) { return [p[0], p[1].filter(Boolean)]; }).filter(function (p) { return p[1].length; });
    if (parts.length < 2 || !after || $('.as-seg', after.parentNode)) return;
    var bar = document.createElement('div'); bar.className = 'as-seg'; bar.setAttribute('role', 'tablist');
    var show = function (k, tap) {
      picked[id] = k; bar.parentNode.dataset.asTab = k;
      parts.forEach(function (p) { var on = p[0] === k; p[1].forEach(function (e) { e.classList.toggle('as-off', !on); if (on && tap) e.animate([{ opacity: 0, transform: 'translateY(6px)' }, { opacity: 1, transform: 'none' }], { duration: 170, easing: 'ease-out' }); }); });
      if (strays[id]) late1(bar.parentNode, bar);
      $$('button', bar).forEach(function (b) { b.setAttribute('aria-selected', String(b.dataset.k === k)); });
    };
    parts.forEach(function (p) { var b = document.createElement('button'); b.type = 'button'; b.setAttribute('role', 'tab'); b.dataset.k = b.textContent = p[0]; b.addEventListener('click', function (e) { e.stopPropagation(); if (picked[id] === p[0]) return; show(p[0], true); buzz(); fit(); window.scrollTo(0, 0); }); bar.appendChild(b); });
    after.after(bar); bar.dataset.id = id; bar.asSeen = []; parts.forEach(function (p) { bar.asSeen = bar.asSeen.concat(p[1]); }); if (parts.length > 3) bar.classList.add('many'); show(parts.some(function (p) { return p[0] === picked[id]; }) ? picked[id] : parts[0][0]);
  }
  /* cards other code adds a moment later belong to one tab too */
  var strays = { stats: 'More', home: 'Start' };
  function late1(b, bar) {
    var id = bar.dataset.id, to = strays[id]; if (!to || !bar.asSeen) return;
    kids(b).forEach(function (e) { if (e === bar || bar.asSeen.indexOf(e) >= 0 || /foot|ahead|arank|greetrow/.test(e.className) || e.matches('style,script,dialog')) return; e.asIn = to; e.classList.toggle('as-off', picked[id] !== to); });
  }
  var kids = function (e) { return Array.prototype.slice.call(e.children); };
  /* sort cards into tabs by what they say. rules: [[label, pattern]], the last label takes the rest */
  function sort(els, rules) {
    var out = rules.map(function (r) { return [r[0], []]; });
    els.forEach(function (e) { var t = e.textContent, i = rules.findIndex(function (r) { return r[1] && (r[1].test(t.slice(0, 90)) || r[1].test('.' + e.className + '#' + e.id)); }); out[i < 0 ? out.length - 1 : i][1].push(e); });
    return out;
  }
  function arrange() {
    var b = box(); if (!b) return; var W = wide();
    var own = $('.wown', b); if (own && (page === 'math' || own.offsetWidth) || document.documentElement.classList.contains('wdoors')) { undo(); wideNow = W; R.classList.toggle('as-wide', W); return; }   // Worlds screens lay themselves out
    if (wideNow !== null && wideNow !== W) undo(); wideNow = W; R.classList.toggle('as-wide', W);
    if (b.classList.contains('as-cols')) { if ($(':scope > .as-cb', b)) return; b.classList.remove('as-cols'); }
    var had = $(':scope > .as-seg', b); if (had) late1(b, had);
    var hd0 = page === 'read' && b.id === 'rewards' && $(':scope > header', b);
    if (had && hd0 && hd0.nextElementSibling !== had) hd0.after(had); var nb = hd0 && $('#rdNewBar'); if (nb && nb.parentNode !== hd0) hd0.appendChild(nb);   // Reading re-orders this screen now and then
    if (page === 'math') {
      var gr = $(':scope > .greetrow', b);
      if (gr && W) { var al0 = kids(b), a0 = al0.findIndex(function (e) { return e.matches('h2.sect'); }), nf = function (e) { return !/foot/.test(e.className); }; if (a0 > 0) cols(b, gr, [al0.slice(al0.indexOf(gr) + 1, a0), al0.slice(a0).filter(nf)]); return; }
      if (gr && window.innerHeight < 700 && !$(':scope > .as-seg', b)) { var al = kids(b), at = al.findIndex(function (e) { return e.matches('h2.sect'); }); if (at > 0) tabs('home', gr, [['Start', al.slice(al.indexOf(gr) + 1, at)], ['Today', al.slice(at).filter(function (e) { return !/foot/.test(e.className); })]]); return; }
      var h = $(':scope > .ahead', b), name = h ? ($('h1,.ah1,b', h) || h).textContent.trim() : ''; if (!h || $(':scope > .as-seg', b)) return;
      var rest = kids(b).filter(function (e) { return e !== h && !/foot/.test(e.className); });
      if (name === 'Play' && $('.ulist', b)) {
        var ul = $('.ulist', b), k = rest.indexOf(ul), games = [], units = [ul].concat(rest.slice(k + 1));
        if (W) { var uh = rest[k - 1] && rest[k - 1].matches('h2') ? [rest[k - 1]] : []; cols(b, h, [rest.slice(0, k - uh.length), uh.concat(units)]); return; }
        rest.slice(0, k).forEach(function (e) { if (e.matches('h2') && /^Units/.test(e.textContent)) e.classList.add('as-gone'); else games.push(e); });
        tabs('play', h, [['Units', units], ['Class & games', games]]);
      } else if (name === 'Stats' && W) { var sp = sort(rest, [['o', /\.card empty|\.tiles|Answers right\d|math story/i], ['w', /^(?![^]*math story)(?=[^]*(this week|last 7 days|vs\.? your|average))/i], ['c', null]]); cols(b, h, sp.map(function (p) { return p[1]; }), true);
      } else if (name === 'Stats') tabs('stats', h, sort(rest, [['Overview', /\.card empty|\.tiles|Answers right\d/], ['Week', /^(?![^]*math story)(?=[^]*(this week|last 7 days|vs\.? your|average))/i], ['Calendar', /^\s*My calendar/i], ['More', null]]));
      else if (/^Unit [\d.]+$/.test(name) && $('.topics', b)) {
        if (!listed) { listed = true; var lb = $('[data-view=list][aria-pressed=false]', b); if (lb) { lb.click(); return arrange(); } }   // the list fits on one page, the path can't
        var hero = $('.uhero', b), tp = [$('.tphead', b), $('.topics', b)];
        if (W) { cols(b, h, [rest.filter(function (e) { return tp.indexOf(e) < 0; }), tp], true); return; }
        tabs('unit', hero || h, [['Topics', tp], ['Tests', rest.filter(function (e) { return e !== hero && tp.indexOf(e) < 0; })]]);
      } else if (/Teacher mode$/.test(name) && $('.bk', b)) {
        var tp2 = sort(rest.filter(function (e) { return e.matches('.bk'); }), [['Spring', /^\s*Spring/i], ['Demo', /^\s*(Demo|Season)/i], ['Class', null]]);
        tabs('teacher', $(':scope > .lede', b) || h, [tp2[2], tp2[0], tp2[1]]);
      } else if ((name === 'Rewards' || name === 'All rewards') && $('.rw', b) && !W) {
        var rw = kids($('.rw', b)), sh = rw.findIndex(function (e) { return e.matches('.rwsh'); });
        if (sh > 0) { rw[sh].classList.add('as-gone'); tabs('rewards', h, [['Collect', rw.slice(0, sh)], ['Progress', rw.slice(sh + 1)]]); }
      }
    } else if (page === 'read' && b.id === 'rewards' && !$(':scope > .as-seg', b)) {
      var hd = $(':scope > header', b), fl = $('#funTiles'); if (!hd || !fl) return; $('#rdProg') && $('#rdProg').classList.add('as-gone');
      if (W) { cols(b, hd, [[$('#rwPv')], [$('#rwQuests')], [$('#boxTile')]]); return; }
      tabs('rrewards', hd, [['Collect', [$('#rwPv'), $('#xTiles')]], ['Missions', [$('#rwQuests')]], ['More', [$('#nextCard'), $('#boxTile'), fl.previousElementSibling, fl]]]);
    } else if (page === 'read' && b.id === 'stats' && !$(':scope > .as-seg', b)) {   // History: one part at a time, or three side by side
      var hs = $$(':scope > [data-st=hist]', b), cal = $('#calCard'), ci = hs.indexOf(cal); if (ci < 1) return; var hp = [hs.slice(0, ci), [cal], hs.slice(ci + 1)];
      if (W) cols(b, $('#stTabs'), hp); else { tabs('hist', $('#stTabs'), [['Totals', hp[0]], ['Calendar', hp[1]], ['Year', hp[2]]]); var hb = $(':scope > .as-seg', b); if (hb) hb.dataset.st = 'hist'; }
    } else if (page === 'read' && b.id === 'shelf' && !$('.as-row', b)) {
      var ls = $('#libSearch'), so = $('#shelfSort'), rw1 = document.createElement('div'); if (!ls || !so) return; rw1.className = 'as-row'; ls.before(rw1); rw1.appendChild(ls); rw1.appendChild(so);
    } else if (page === 'home' && !$('.as-more')) homeMenu(b);
  }

  /* ---- settings that hold too much: tap a part to open it, one at a time ---- */
  function folds() {
    var dl = document.getElementById('setDlg'); if (page !== 'read' || !dl || !dl.open) return;
    var sh = $('.sheet', dl) || dl, pane = $$('.pane', dl).filter(function (p) { return p.offsetParent; })[0]; if (!pane || pane.dataset.folds || sh.scrollHeight <= sh.clientHeight + 4) return; pane.dataset.folds = 1; now();
    var L = [], c = null; kids(pane).forEach(function (e) { if (e.matches('p.gt,h2') && !e.hidden) { c = [e, []]; L.push(c); } else if (c) c[1].push(e); }); if (L.length < 2) return;
    var set = function (k, move) { L.forEach(function (s, i) { var on = i === k; s[0].setAttribute('aria-expanded', String(on)); s[1].forEach(function (e) { e.classList.toggle('as-off', !on); }); }); if (move && k >= 0) L[k][0].scrollIntoView({ block: 'nearest', behavior: 'smooth' }); };
    L.forEach(function (s, i) { var h = s[0], go = function () { set(h.getAttribute('aria-expanded') === 'true' ? -1 : i, true); }; h.classList.add('as-fold'); h.setAttribute('role', 'button'); h.tabIndex = 0; h.addEventListener('click', go); h.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); go(); } }); });
    set(0); if (sh.scrollHeight > sh.clientHeight + 4) set(-1);
  }
  document.addEventListener('click', function () { setTimeout(folds, 60); }, true);

  /* ---- home: backups move out of the page and into a small sheet ---- */
  function homeMenu(b) {
    var f = $('footer', b), hd = $('header', b); if (!f || !hd || document.documentElement.classList.contains('wdoors')) return;
    var d = document.createElement('dialog'); d.className = 'as-sheet'; d.innerHTML = '<div class="as-grab"></div><h2>' + (window.innerHeight < 960 ? 'More' : 'Backup') + '</h2>'; if (window.innerHeight < 960) { var bg = $('#bdgBtn'); if (bg) { d.appendChild(bg); bg.addEventListener('click', function () { d.close(); }, true); } } d.appendChild(f); document.body.appendChild(d);
    var m = document.createElement('button'); m.type = 'button'; m.className = 'as-more'; m.setAttribute('aria-label', 'More and backup');
    m.innerHTML = '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 15V4M7.500 8.500 12 4l4.500 4.500M4 14v5a1.500 1.500 0 0 0 1.500 1.500h13A1.500 1.500 0 0 0 20 19v-5"/></svg>';
    m.addEventListener('click', function () { buzz(); d.showModal(); }); d.addEventListener('click', function (e) { if (e.target === d) d.close(); });
    hd.appendChild(m);
  }

  /* ---- fit the screen ---- */
  var typing = function () { var a = document.activeElement; return !!a && /^(INPUT|TEXTAREA)$/.test(a.tagName) && !/checkbox|radio|range|file|button/.test(a.type) && a.inputMode !== 'none'; };
  /* a long topic name gets smaller, then goes to two lines. It is never cut off. */
  function name1(b) { var e = $('.ahead .ah1,.ahead h1,.bar .tn', b); if (!e) return; e.style.cssText = ''; var z = [21, 19, 17.5], i = 0; while (e.scrollWidth > e.clientWidth + 1 && i < z.length) e.style.setProperty('font-size', z[i++] + 'px', 'important');
    if (e.scrollWidth > e.clientWidth + 1) { e.style.setProperty('white-space', 'normal', 'important'); e.style.setProperty('line-height', '1.1', 'important'); } }
  function fit() {
    var b = box(); if (!b) return;
    if (page === 'math' && $('.wown', b)) { b.style.zoom = ''; R.style.setProperty('--asz', 1); R.classList.remove('as-tight', 'as-long', 'as-min'); R.classList.add('as-lock'); return; }
    if (page === 'read' && document.body.dataset.screen === 'reader') { R.classList.remove('as-lock', 'as-tight'); return; }
    var Z = function (v) { b.style.zoom = v; R.style.setProperty('--asz', v || 1); };
    var H = window.innerHeight, y = window.scrollY, over = function () { return document.scrollingElement.scrollHeight > H + 1; };
    R.classList.remove('as-lock', 'as-tight', 'as-long', 'as-min'); Z('');
    if (page === 'math') name1(b); var pic = page === 'math' && $('.qcard .vis svg', b); if (pic) pic.style.maxHeight = '';
    if (over()) { R.classList.add('as-tight');
      for (var i = 0, z = H < 700 ? [.94, .88, .82] : [.94, .88]; i < z.length && over(); i++) Z(z[i]);
      if (over() && page === 'home') { R.classList.add('as-min'); Z(''); for (i = 0; i < z.length && over(); i++) Z(z[i]); }   // drop the three small facts first
      if (over()) { Z(''); R.classList.add('as-long'); }
      else if (pic && !b.style.zoom) { var h0 = pic.getBoundingClientRect().height, k = [1.8, 1.6, 1.4, 1.25, 1.12]; for (i = 0; i < k.length; i++) { pic.style.maxHeight = Math.min(340, h0 * k[i]) + 'px'; if (!over()) break; pic.style.maxHeight = ''; } } }   // a graph takes the room that is left
    else if (window.innerWidth >= 700 && H >= 900 && !typing()) { Z(1.18); if (over() || document.scrollingElement.scrollWidth > window.innerWidth) Z(''); }   // iPad: use the room
    if (!over()) { if (!typing()) { R.classList.add('as-lock'); if (y) window.scrollTo(0, 0); } }
    else if (y !== window.scrollY) window.scrollTo(0, y);
  }

  /* ---- moving between screens looks like an app, not a page load ---- */
  var last = null;
  function where() { var b = box(); if (!b) return ''; var h = $('h1,.ah1', b), child = !!$('.ahead.xh,.ahead .back,.back', b); return [page === 'read' ? b.id : '', h ? h.textContent.trim() : '', child ? 1 : 0].join('|'); }
  function move() {
    var w = where(), b = box(); if (w === last) { fresh(b); return; } var old = last; last = w; asked = ask(b); if (old === null) return;
    var a = +old.slice(-1), n = +w.slice(-1), dx = n > a ? 28 : n < a ? -28 : 0;   // tabs switch at once, going in or back slides a little
    if (dx && !matchMedia('(prefers-reduced-motion: reduce)').matches) b.animate([{ opacity: .45, transform: 'translateX(' + dx + 'px)' }, { opacity: 1, transform: 'none' }], { duration: 200, easing: 'cubic-bezier(.2,.8,.2,1)' });
  }
  /* a new question slides in, inside a card that stays put */
  var asked = '';
  function ask(b) { var q = page === 'math' && b && $('.qcard', b); return q ? $$('.ptext,.ask,.eq', q).map(function (e) { return e.textContent; }).join('|') : ''; }
  function fresh(b) {
    var a = ask(b); if (a === asked) return; asked = a; if (!a || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    kids($('.qcard', b)).forEach(function (e) { if (!e.matches('.cardtop,.mchip2,.actions')) e.animate([{ opacity: .25, transform: 'translateX(14px)' }, { opacity: 1, transform: 'none' }], { duration: 180, easing: 'cubic-bezier(.2,.8,.2,1)' }); });
  }
  /* a new theme lands everywhere at the same moment, with no button left behind in the old color */
  function now() { R.classList.add('as-now'); void R.offsetWidth; requestAnimationFrame(function () { requestAnimationFrame(function () { R.classList.remove('as-now'); }); }); }
  new MutationObserver(now).observe(R, { attributes: true, attributeFilter: ['data-theme', 'data-accent', 'data-scene', 'data-world'] });
  function buzz() { try { navigator.vibrate(6); } catch (e) {} }
  document.addEventListener('click', function (e) { if (e.target.closest && e.target.closest('#tabbar button,.tabbar button,.seg button,.lrow,.urow,.xtile,[data-tab-go]')) buzz(); }, true);
  /* links between Home, Reading and Math don't pile up as web history */
  if (APP) document.addEventListener('click', function (e) { var a = e.target.closest && e.target.closest('a[href]'); if (!a || a.download || a.target === '_blank' || e.defaultPrevented) return; if (a.origin === location.origin && a.pathname !== location.pathname) { e.preventDefault(); buzz(); location.replace(a.href); } });
  /* swiping in from the left edge (the app calls this) taps the back button on the screen */
  window.atomBack = function () {
    var d = $$('dialog[open]').pop(); if (d) { d.close(); return true; }
    var b = $$('.ahead .back,.back,.ahead button[aria-label^="Back"],.screen header .icon[aria-label^="Back"]').filter(function (x) { return x.offsetParent; })[0]; if (b) { b.click(); return true; } return false;
  };
  document.addEventListener('keydown', function (e) { if (e.key === 'Tab') R.classList.add('as-kb'); });
  if (APP) document.addEventListener('gesturestart', function (e) { e.preventDefault(); });

  /* ---- keep up with the page ---- */
  var busy = false, mo = new MutationObserver(function (L) {
    if (busy) return; var b = box(), SH = document.scrollingElement.scrollHeight;   // a ticking clock or a typed digit changes nothing here
    if (b === lastB && SH === lastH && L.every(function (r) { return r.type === 'childList' && r.target !== b && r.target.parentNode !== b; })) return;
    run(); }), late, lastB = null, lastH = 0;
  function run() {
    busy = true; try { rail(); arrange(); fit(); move(); } catch (e) { R.classList.remove('as-lock'); }
    lastB = box(); lastH = document.scrollingElement.scrollHeight; mo.takeRecords(); busy = false; clearTimeout(late); late = setTimeout(function () { busy = true; try { fit(); } catch (e) {} lastH = document.scrollingElement.scrollHeight; mo.takeRecords(); busy = false; }, 260);
  }
  var target = page === 'math' ? $('#app') : document.body;
  mo.observe(target, page === 'math' ? { childList: true, subtree: true } : page === 'read' ? { childList: true, subtree: true, attributes: true, attributeFilter: ['data-screen', 'data-tab', 'hidden'] } : { childList: true, subtree: true });
  window.addEventListener('resize', run); document.addEventListener('focusin', function () { setTimeout(fit, 30); }); document.addEventListener('focusout', function () { setTimeout(fit, 120); });
  document.addEventListener('toggle', function () { setTimeout(run, 0); }, true);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(run);
  run();
  try { window.webkit.messageHandlers.atomApp.postMessage({ do: 'ready' }); } catch (e) {}
})();
