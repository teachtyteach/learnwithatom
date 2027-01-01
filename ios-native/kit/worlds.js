/* ===================== Worlds on the Math website (Dec 28 2026) =====================
   Home, Map, a unit, Locker and Me. The old screens still build their parts. Home keeps them in the Today sheet, a unit keeps its tests in a sheet.
   The look: theme "Worlds" (the default, id auto) takes its colors from the unit. Any other theme keeps its own colors. */
(function () {
  'use strict'; var A = WorldArt, R = document.documentElement, app = document.getElementById('app'), $ = function (s, r) { return (r || document).querySelector(s); }, $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };
  var esc = hwEsc, num = function (v) { return Number(v || 0).toLocaleString('en-US'); };
  var FULL = { 1: 'Solving equations', 4: 'Linear equations', 12: 'Lines & Functions', 13: 'Systems of Inequalities', 14: 'Exponential Functions' };   // on the map

  /* ---------- colors ---------- */
  var hex = function (c) { c = c.replace('#', ''); if (c.length < 6) c = c.replace(/(.)/g, '$1$1'); return [0, 2, 4].map(function (i) { return parseInt(c.substr(i, 2), 16); }); }, mix = function (a, b, k) { a = hex(a); b = hex(b); return '#' + a.map(function (v, i) { return ('0' + Math.round(v + (b[i] - v) * k).toString(16)).slice(-2); }).join(''); };
  var isWorld = function () { return themeKey() === 'auto'; };
  function unitNow() { var n = st.screen === 'lock' && st.lockU ? st.lockU : st.unit; if (st.screen === 'lock' && A.P[n]) return n; if (/^(unit|practice|lesson|test|map2)$/.test(st.screen || '') && n != null && A.P[n]) return n; if (st.lesson && st.screen === 'lesson') return n; try { n = lastTopic().unit; } catch (e) { n = 1; } return A.P[n] ? n : 1; }
  function pal(n) {   // the scene in a theme's own colors
    if (isWorld()) return null; var t = tokOf(themeKey()); if (!t || !/^#/.test(t.bg) || !/^#/.test(t.accent)) return null; var dark = darkOf(themeKey());
    var s = [0, .06, .13, .22, .36, .55, .78].map(function (k) { return mix(t.bg, t.accent, k); }); return { name: A.P[n].name, sky: s, hill: [mix(t.bg, dark ? '#000000' : t.accent, dark ? .25 : .3), mix(t.bg, dark ? '#000000' : t.ink, dark ? .5 : .08)], a: mix(t.accent, dark ? '#ffffff' : '#000000', .25), b: dark ? '#ffffff' : t.ink, light: !dark };
  }
  var photo = function () { try { var g = getComputedStyle(R, '::before'), i = g.backgroundImage, k = i.search(/url\(/); if (k < 0 || !/cover/.test(g.backgroundSize)) return null; return { image: i.slice(k), size: g.backgroundSize.split(/,\s*/).pop(), pos: g.backgroundPosition.split(/,\s*/).pop() }; } catch (e) { return null; } };
  var a0 = applyLook; applyLook = function () { var c = document.body.classList, keep = ['haskp', 'kphidden', 'rwopen'].filter(function (k) { return c.contains(k); }); a0.apply(this, arguments); keep.forEach(function (k) { c.add(k); }); try { tokens(); } catch (e) { console.error(e); } };
  var lastU = null;
  function tokens() {
    var w = isWorld(), n = unitNow(), p = A.P[n], S1 = R.style, set = function (k, v) { S1.setProperty(k, v); }, all = ['--bg', '--surface', '--ink', '--muted', '--line', '--btn', '--btn-ink'];
    lastU = n; R.dataset.world = w ? n : 'off'; if (!w) { all.concat(['--w-night', '--w-soft', '--w-hi', '--w-band']).forEach(function (k) { S1.removeProperty(k); }); if (R.dataset.theme === 'world') delete R.dataset.theme; R.classList.toggle('w-dark', darkOf(themeKey())); return; }
    R.classList.add('w-dark'); R.dataset.theme = 'world'; R.dataset.scheme = 'dark';
    set('--bg', p.sky[0]); set('--surface', p.sky[1]); set('--ink', '#ffffff'); set('--muted', mix(p.sky[5], '#ffffff', .62)); set('--line', p.sky[2]); set('--btn', '#ffd34d'); set('--btn-ink', p.hill[1]);
    var ac = LOCKER.accent.items.find(function (i) { return i[0] === S.look.accent; }); if (!ac || ac[0] === 'theme') set('--accent', '#ffd34d');
    set('--good', '#7ff0b0'); set('--bad', '#ffa196'); set('--w-night', p.hill[1]); set('--w-soft', p.sky[2]); set('--w-hi', p.sky[3]); set('--w-band', p.band);
    var m = $('meta[name="theme-color"]'); if (m) m.content = p.sky[0];
  }
  LOCKER.theme.items.forEach(function (i) { if (i[0] === 'auto') i[1] = 'Worlds'; });

  /* ---------- the picture behind the screen ---------- */
  var back = document.createElement('div'); back.id = 'wback'; back.setAttribute('aria-hidden', 'true'); document.body.insertBefore(back, document.body.firstChild);
  function rail() { var r = getComputedStyle(R); return R.classList.contains('as-rail') ? [parseFloat(r.getPropertyValue('--rl')) || 0, parseFloat(r.getPropertyValue('--rr')) || 0] : [0, 0]; }
  function draw(n, B) {
    var P0 = A.P[n], q = pal(n), old = A.P[n]; if (q) A.P[n] = q; var s; try { s = A.scene(n, B); } finally { A.P[n] = old; }
    if (q && q.light) s.list = s.list.filter(function (x) { return !(x[0] === 'c' && x[3] <= 2); });
    if (!isWorld() && photo()) { s.list = []; s.photo = photo(); }   // a picture scene: his picked place is the world
    return s;
  }
  var glow = function () { var n = unitNow(), w = innerWidth, h = innerHeight, p = A.P[n].sky; if (!isWorld()) return ''; var x = w * .95, y = 60, k = Math.min(1.5, Math.max(1, w / 700)); return A.svg([['c', x, y, 330 * k, mix(p[0], p[1], .5)], ['c', x, y, 236 * k, p[1]], ['c', x, y, 150 * k, mix(p[1], p[2], .6)]], w, h); };
  function paint() {
    var k = st.screen; if (k === 'lock' && isWorld()) { var W = innerWidth, H = innerHeight, g = H * .8, S1 = Math.min(W * .62, H * .34), q = draw(unitNow(), { ph: W < 900, w: W, h: H, top: H * .42, ground: g, tx: 0, ty: 0, fx: W * .6, fy: H * .6, s: S1 }); back.className = 'full'; back.style.background = q.base; back.innerHTML = A.svg(q.list, W, H); return; }
    if (k === 'home' || k === 'map' || k === 'locker' || k === 'unit' && $('.wunit', app)) return; back.className = 'plain'; back.style.background = isWorld() ? A.P[unitNow()].sky[0] : 'none'; back.innerHTML = glow();
  }
  var img = '<img src="' + MASCOT + '" alt="" width="100" height="95">';

  /* ---------- tabs ---------- */
  var TI = { home: '<path d="M3 12 13 3l10 9v10a2 2 0 0 1-2 2h-5v-7h-6v7H5a2 2 0 0 1-2-2z" fill="currentColor"/>', map: '<path d="M2 23 10 6l5 9 3-5 6 13z" fill="currentColor"/><circle cx="19.5" cy="4.500" r="2.600" fill="currentColor"/>', play: '<path d="M15 2 5 15h6l-2 9 11-13h-7z" fill="currentColor"/>', locker: '<path d="M13 2a4 4 0 0 1 4 4h4l3 6-4 2v10H6V14l-4-2 3-6h4a4 4 0 0 1 4-4z" fill="currentColor"/>', read: '<path d="M2 4c4-1 8 0 10 2v17c-2-2-6-3-10-2zM24 4c-4-1-8 0-10 2v17c2-2 6-3 10-2z" fill="currentColor"/>' };
  var TABS = [['home', 'Home'], ['map', 'Map'], ['play', 'Games'], ['locker', 'Locker'], ['read', 'Reading']], bar = document.getElementById('tabbar');
  bar.innerHTML = TABS.map(function (t) { return '<button type="button" data-tab="' + t[0] + '"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26">' + TI[t[0]] + '</svg><span>' + t[1] + '</span></button>'; }).join('');
  Object.assign(TAB_OF, { map: 'map', locker: 'locker', rewards: 'locker', rewcat: 'locker', stats: 'home', stats2: 'home', settings: 'home' });
  var g0 = goTab; goTab = function (t) { st.mode = null; endTry(); if (t === 'read') { location.href = '/read/'; return; } if (t === 'map') { mapScreen(); return; } if (t === 'locker') { lockerScreen(); return; } if (t === 'more') { moreStats(); return; } shutSheet(); return g0.apply(this, arguments); };
  function endTry() { if (window.__rw && __rw.endTry) __rw.endTry(true); }

  /* ---------- a sheet that rises from the bottom, solid ---------- */
  var sheet = null;
  function openSheet(title, nodes, key) {
    shutSheet(true); var s = document.createElement('section'); s.className = 'wsheet'; s.setAttribute('role', 'dialog'); s.setAttribute('aria-label', title); s.dataset.key = key || '';
    s.innerHTML = '<div class="wsh"><h2>' + title + '</h2><button type="button" class="wx" aria-label="Close"><svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5l14 14M19 5 5 19" stroke="currentColor" stroke-width="3.500" stroke-linecap="round"/></svg></button></div><div class="wsb"></div>';
    var b = $('.wsb', s); nodes.forEach(function (n) { b.appendChild(n); }); var sc = document.createElement('div'); sc.className = 'wscrim'; app.appendChild(sc); app.appendChild(s); sheet = [s, sc];
    sc.addEventListener('click', function (e) { e.stopPropagation(); shutSheet(); }); $('.wx', s).addEventListener('click', function (e) { e.stopPropagation(); shutSheet(); });
    return s;
  }
  function shutSheet(quiet) { if (!sheet) return; var q = sheet; sheet = null; if (!quiet) { st.wToday = false; if (q[0].__home) q[0].__home(q[0]); } q[0].remove(); q[1].remove(); }
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && sheet) shutSheet(); });

  function setBack(s, W, H, gr) {
    back.className = 'full'; if (!s.photo) { back.style.background = s.base; back.innerHTML = A.svg(s.list, W, H); return; }
    var t = tokOf(themeKey()), g = Math.round(100 * gr / H); back.innerHTML = ''; back.style.background = t.bg; back.style.backgroundImage = 'linear-gradient(' + mixa(t.bg, .55) + ',' + mixa(t.bg, .05) + ' 26%,' + mixa(t.bg, 0) + ' ' + Math.max(30, g - 22) + '%,' + mixa(t.bg, .86) + ' ' + Math.min(96, g + 6) + '%,' + t.bg + '),' + s.photo.image; back.style.backgroundSize = 'auto,cover'; back.style.backgroundPosition = '0 0,' + (s.photo.pos || 'center'); back.style.backgroundRepeat = 'no-repeat';
  }
  var mixa = function (c, a) { return 'rgba(' + hex(c).join(',') + ',' + a + ')'; };
  /* a title as big as fits */
  function fitText(el, max, min, room) { if (window.AtomUI && AtomUI.now) AtomUI.now(el); var s = max, set = function () { el.style.setProperty('font-size', s + 'px', 'important'); }; el.style.setProperty('width', 'max-content'); set(); while (s > min && el.offsetWidth > room) { s -= 2; set(); } }
  var FLAME = '<svg aria-hidden="true" width="20" height="24" viewBox="0 0 20 24"><path d="M10 1c1 5 8 7 8 14a8 8 0 0 1-16 0c0-4 2-6 3-8 1 2 2 3 3 3 1-3 0-6 2-9z" fill="#ff8a2b"/><path d="M10 12c1 2 4 3 4 6a4 4 0 0 1-8 0c0-3 3-4 4-6z" fill="#ffe08a"/></svg>';
  var MASK = '<svg aria-hidden="true" width="34" height="30" viewBox="0 0 34 30"><path d="M3 4l5 6h18l5-6v14c0 6-6 11-14 11S3 24 3 18z" fill="currentColor"/><path d="M9 15l6 3M25 15l-6 3" stroke="var(--tc)" stroke-width="3.400" stroke-linecap="round"/></svg>';
  var GO = '<svg class="wgo" aria-hidden="true" width="50" height="50" viewBox="0 0 50 50"><circle cx="25" cy="25" r="25" fill="var(--btn-ink)"/><path d="M20 15.500 35 25 20 34.500z" fill="var(--btn)"/></svg>';
  var CHECK = '<svg class="wck" role="img" aria-label="Done" width="22" height="22" viewBox="0 0 22 22"><circle cx="11" cy="11" r="11" fill="currentColor"/><path d="M6 11.500l3.400 3.400L16 8" fill="none" stroke="var(--ckc,#ffd34d)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  var badge = function (px) { return S.master ? emblemMaster(px) : emblem(rpNow(), px); };
  var rank = function () { var rp = rpNow(), r = rankInfo(rp), M = !!S.master; return { name: M ? 'Master' : r.full, pct: M ? 100 : r.hi ? Math.round(100 * (rp - r.lo) / (r.hi - r.lo)) : 100, next: M ? 'You did it all' : r.next === 'Champion I' && !allPassed() ? 'Pass every unit test for Champion I' : r.next ? r.hi - rp + ' RP to ' + r.next : 'Top rank' }; };
  var done = function (u) { return u.topics.filter(function (t) { return topicMastered(t[0]); }).length; };

  /* ---------- home ---------- */
  var h0 = home; home = function () {
    var up = !!st.wToday && sheet && sheet[0].dataset.key === 'today', y = up ? $('.wsb', sheet[0]).scrollTop : 0; shutSheet(true); h0.apply(this, arguments); if (S.pref.simple && 0) return; try { homeWorld(up, y); } catch (e) { console.error(e); }
  };
  function homeWorld(up, y) {
    var n = unitNow(), u = uOf(n), r = rank(), ds = dayStreak(), t = typeof t10Now === 'function' ? t10Now() : null, tdone = t && t.done, t10b = $('.actbtn.t10b', app), cont = $('.contc', app) || $('.actbtn', app), pre = $('.precard', app), inc = $('.incard:not(.contc):not(.evrow)', app), ev = $('.evrow', app);
    var old = $$(':scope > *', app).filter(function (e) { return !e.matches('header,.arank,.greetrow,.actbtn,.contc,style,script,.foot'); }), minis = $('.minis', app); old = old.filter(function (e) { return e !== pre && e !== inc; });
    var main, L = lastTopic(), pips = '';
    if (t10b && !tdone) { var k = t ? t.res.length : 0, N = t ? t.q.length : 10; main = { act: 'data-act="t10"', t: k ? 'Keep going' : "Today's 10" }; for (var i = 0; i < N; i++) pips += '<i' + (i < k ? ' class="on"' : '') + '></i>'; pips = '<span class="wpips" role="img" aria-label="' + k + ' of ' + N + ' done today">' + pips + '</span>'; }
    else main = { act: 'data-act="cont"', t: L.fresh ? 'Start' : 'Keep going' };
    if (!pips) pips = '<span class="wsub">' + esc(L.nm || nameOf(L.topic)) + '</span>';
    var strip = S.boxes > 0 ? ['data-act="openbox"', 'Mystery box', 'Open it', 'gold'] : pre ? ['data-act="prestart"', $('b', pre).textContent, '', ''] : ev ? ['data-act="evopen" data-id="' + ev.dataset.id + '"', $('b', ev).textContent, '', ''] : inc ? ['data-unit="' + inc.dataset.unit + '"', 'In class: ' + A.P[inc.dataset.unit].name, '', ''] : t10b && !tdone && cont ? ['data-act="cont"', (L.fresh ? 'Start: ' : 'Topic: ') + (L.nm || nameOf(L.topic)), '', ''] : null;
    var B = bossNow(), ms = mysteryState(), tile = function (act, col, art, name, ok) { return '<button type="button" class="wtile" style="--tc:' + col + '" ' + act + '><span class="wta">' + art + (ok ? CHECK : '') + '</span><b>' + name + '</b></button>'; };
    var tiles = tile('data-act="boss"', '#ff5a4e', MASK, 'Boss Fight', B.won) + tile('data-act="rapid" data-mix="1"', '#6fe3ff', '<em>:60</em>', 'Speed Run') + (ms ? tile('data-act="surv" data-mix="1"', '#fff6d8', '<svg aria-hidden="true" width="34" height="30" viewBox="0 0 34 30"><path d="M8 29V5h4v4h3V5h4v4h3V5h4v24z" fill="currentColor"/></svg>', 'Tower Run') : tile('data-act="mystery"', '#fff6d8', '<em>x = ?</em>', 'Mystery'));
    var w = document.createElement('div'); w.className = 'wown whome';
    w.innerHTML = '<div class="wtop"><button type="button" class="wrank" data-tab-go="stats" aria-label="' + esc(r.name) + '. ' + r.next + '. Open my stats">' + badge(50) + '<span><b>' + r.name + '</b><i class="wbar"><i style="width:' + Math.max(4, r.pct) + '%"></i></i></span></button><span class="wtr">' + (S.teacher ? '<button class="tchip" data-act="teacher">Teacher</button>' : !S.teacher && S.tpause && Date.now() - S.tpause < 72e5 ? '<button class="tchip" data-act="tresume">Back to teacher</button>' : '') + '<button type="button" class="wday" data-w="today" aria-label="' + ds + ' day streak. Open today">' + FLAME + '<span>' + ds + (S.teacher || S.tpause ? '' : ' day' + (ds === 1 ? '' : 's')) + '</span></button></span></div>' +
      '<button type="button" class="wttl" ' + (n ? 'data-unit="' + n + '"' : 'data-act="cont"') + '><h1>' + A.P[n].name + '</h1><span>' + (n ? unitLabel(n) + '. ' + done(u) + ' of ' + u.topics.length + ' cleared.' : 'Warm up the basics.') + '</span></button><div class="wsky"><button type="button" class="wA" data-w="hi" aria-label="Atom">' + img + '</button></div>' +
      '<div class="wdeck">' + (strip ? '<button type="button" class="wstrip ' + strip[3] + '" ' + strip[0] + '><span>' + esc(strip[1]) + '</span>' + (strip[2] ? '<b>' + strip[2] + '</b>' : '') + '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 26 26"><path d="M9 4l9 9-9 9" fill="none" stroke="currentColor" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/></svg></button>' : '') +
      '<button type="button" class="wmain" ' + main.act + '><span><b>' + main.t + '</b>' + pips + '</span>' + GO + '</button><div class="wtiles">' + tiles + '</div></div>';
    var hold = document.createElement('div'); hold.hidden = true; hold.className = 'whold'; if (minis) old.unshift(minis); old.forEach(function (e) { if (!e.matches('h2.sect')) hold.appendChild(e); else e.remove(); });
    app.textContent = ''; app.appendChild(w); app.appendChild(hold);
    var todo = $$('.lrow', hold).filter(function (e) { return !$('.okc', e); }).length; if (todo && !S.pref.simple) $('.wday', w).insertAdjacentHTML('beforeend', '<em aria-label="' + todo + ' to do">' + todo + '</em>');
    layHome(); if (up) { openToday(true); $('.wsb', sheet[0]).scrollTop = y; }
  }
  function openToday(still) { var h = $('.whold', app); if (!h) return; st.wToday = true; var s = openSheet('Today', Array.prototype.slice.call(h.children), 'today'); s.__home = function (x) { var q = $('.whold', app); if (q) $$('.wsb > *', x).forEach(function (e) { q.appendChild(e); }); }; if (still) s.classList.add('still'); }
  function layHome() {
    var w = $('.whome', app); if (!w || st.screen !== 'home') return; var W = innerWidth, H = innerHeight, n = unitNow(), h1 = $('h1', w), rl = rail(), wide = W >= 900 && W > H || W > H && H < 480, ttl = $('.wttl', w); fitText(h1, H < 480 ? 44 : wide ? 104 : H < 620 ? 46 : W >= 700 ? 84 : 60, 30, (wide ? W * .46 : W - rl[0] - rl[1] - 44));
    var tb = ttl.getBoundingClientRect(), dk = $('.wdeck', w).getBoundingClientRect(), top = tb.bottom + 4, gr = dk.top - (wide ? 44 : 22), x0 = wide ? 0 : rl[0], ww = W - rl[0] - rl[1], room = gr - top, B;
    if (wide) B = { w: W, h: H, top: top, ground: gr, tx: W * .55, ty: 0, fx: rl[0] + (W - rl[0]) * .7, fy: gr * .52, s: Math.min(W * .36, gr * .74) };
    else B = { ph: true, w: W, h: H, top: top, ground: gr, tx: tb.right + 10, ty: tb.top, fx: rl[0] + ww * .66, fy: top + room * .5, s: Math.max(90, Math.min(ww * .62, room * .92)) };
    var s = draw(n, B); setBack(s, W, H, gr);
    var a = $('.wA', w), at = s.atom, z = Math.max(74, at.size), hf = z * .6; var sp = $('.wstrip', w), sr = sp && sp.getBoundingClientRect(); at.y = Math.min(at.y, gr + 14); if (sr && at.x - z * .55 < sr.right) at.y = Math.min(at.y, sr.top - z * .5); at.y = Math.max(wide ? hf : 60, at.y); a.style.cssText = 'width:' + z + 'px;height:' + z * .95 + 'px;left:' + (Math.max(z * .5, Math.min(W - z * .5, at.x)) - z / 2) + 'px;top:' + (at.y - z * .5) + 'px;transform:rotate(' + at.rot + 'deg)' + (S.pref.simple ? ';visibility:hidden' : '');
  }

  /* ---------- map ---------- */
  function mapScreen() {
    shutSheet(); applyShields(); st.screen = 'map'; st.mode = null; var cur = unitNow() || 1, hon = !!(window.H9 && H9.on()); if (st.wMap == null || !hon) st.wMap = hon && cur > 10 ? 'h' : 'g'; var H1 = hon && st.wMap === 'h'; if (H1 && cur <= 10) cur = (HONORS.filter(function (u) { return done(u) < u.topics.length; })[0] || HONORS[0]).n; else if (!H1 && cur > 10) cur = UNITS[0].n;
    app.innerHTML = '<div class="wown wmap' + (H1 ? ' hon' : '') + '"><div class="wmh"><h1' + (hon ? ' class="wsr"' : '') + '>Map</h1>' + (hon ? '<div class="wseg wmseg" role="tablist"><button type="button" role="tab" data-w="mapset" data-c="g" aria-selected="' + !H1 + '">Grade 8</button><button type="button" role="tab" data-w="mapset" data-c="h" aria-selected="' + H1 + '">Honors</button></div>' : '') + (window.__ft && __ft.ready() ? '<button type="button" class="wpill" data-act="ftest">' + (__ft.going() ? 'Finish the test' : 'Practice test') + '</button>' : '<button type="button" class="wpill" data-act="review">Mix it all</button>') + '</div><div class="wbands">' + (H1 ? HONORS : UNITS).slice().reverse().map(function (u) {
      var n = u.n, op = unitOpen(n), T0 = S.tests[n], ok = T0 && T0.passed, fl = op ? flaggedIn(u).length : 0, P = A.P[n];
      return '<button type="button" class="wband' + (n === cur ? ' cur' : '') + (op ? '' : ' shut') + '" data-unit="' + n + '" style="color:' + (n <= 5 && op && n !== cur ? '#160b2e' : '#ffffff') + '"><b' + (n % 1 ? ' class="sm"' : '') + '>' + (n > 10 ? n - 10 : n) + '</b><span' + (n === cur && P.name.length > 11 ? ' class="lg"' : '') + '>' + (n === cur ? P.name : FULL[n] || P.name) + '</span>' + (op ? n === cur ? '<small>' + done(u) + ' of ' + u.topics.length + ' cleared' + '</small>' : ok ? '<i style="color:#160b2e;--ckc:#fff">' + CHECK + '</i>' : fl ? '<small>' + fl + ' to review</small>' : n === cur ? '<small>' + done(u) + ' of ' + u.topics.length + '</small>' : done(u) ? '<small>' + done(u) + ' of ' + u.topics.length + '</small>' : '' : '<svg class="wlk" role="img" aria-label="Locked" width="18" height="20" viewBox="0 0 20 22"><path d="M5 10V7a5 5 0 0 1 10 0v3" fill="none" stroke="currentColor" stroke-width="3"/><rect x="1" y="9" width="18" height="13" rx="4" fill="currentColor"/></svg>') + '</button>';
    }).join('') + '</div><button type="button" class="wA" data-w="hi" aria-label="You are here">' + img + '</button></div>';
    layMap(); scrollTo(0, 0); var mr = 0; $('.wmap', app).addEventListener('scroll', function () { cancelAnimationFrame(mr); mr = requestAnimationFrame(layMap); }, { passive: true });
  }
  function layMap() {
    var w = $('.wmap', app); if (!w) return; var W = innerWidth, H = innerHeight, sky = '#0c0f33', rows = $$('.wband', w).map(function (b) { var r = b.getBoundingClientRect(); return { n: +b.dataset.unit, y: r.top, h: r.height, open: !b.classList.contains('shut'), cur: b.classList.contains('cur') }; });
    var M = A.map(W, H, rows), id = 0, out = M.list.map(function (s) { if (s[0] === 'clip') { id++; return '<clipPath id="wc' + id + '"><rect x="' + s[1] + '" y="' + s[2] + '" width="' + s[3] + '" height="' + s[4] + '"/></clipPath><g clip-path="url(#wc' + id + ')">'; } if (s[0] === 'endclip') return '</g>'; return A.svg([s], W, H).replace(/^<svg[^>]*>|<\/svg>$/g, ''); }).join('');
    back.className = 'full'; back.style.background = sky; back.innerHTML = '<svg aria-hidden="true" width="' + W + '" height="' + H + '" viewBox="0 0 ' + W + ' ' + H + '" stroke-linecap="round" stroke-linejoin="round">' + out + '</svg>';
    var a = M.atom; if (a) $('.wA', w).style.cssText = 'width:' + a.size + 'px;height:' + a.size * .95 + 'px;left:' + (a.x - a.size / 2) + 'px;top:' + (a.y - a.size * .5) + 'px;transform:rotate(' + a.rot + 'deg)' + (S.pref.simple ? ';visibility:hidden' : '');
  }

  /* ---------- games ---------- */
  playScreen = function () {
    shutSheet(); st.screen = 'play'; st.mode = null; var B = bossNow(), ms = mysteryState(), dn = S.donow[today()], b = S.best || {}, spr = typeof sprOn === 'function' && sprOn(), rv = S.rvDone === today();
    var tile = function (act, col, art, name, sub, ok) { return '<button type="button" class="wtile" style="--tc:' + col + '" ' + act + '><span class="wta">' + art + (ok ? CHECK : '') + '</span><span class="wtn"><b>' + name + '</b><small>' + sub + '</small></span></button>'; }, ic = function (d) { return '<svg aria-hidden="true" width="40" height="36" viewBox="0 0 40 36" fill="none" stroke="currentColor" stroke-width="4.500" stroke-linecap="round" stroke-linejoin="round">' + d + '</svg>'; };
    app.innerHTML = '<div class="wown wgames"><div class="wmh"><h1>Games</h1></div><button type="button" class="wboss" data-act="boss"><span><small>' + (B.won ? 'Beaten this week' : 'Boss of the week') + '</small><b>' + esc(B.name) + '</b><em>' + (B.won ? 'New boss Monday' : A.P[B.unit] ? A.P[B.unit].name + ' problems' : 'Unit ' + B.unit) + '</em></span><i>' + robot('#1c0508', 150, true) + '</i></button><div class="wgg">' +
      tile('data-act="rapid" data-mix="1"', '#6fe3ff', '<em>:60</em>', 'Speed Run', b.rapid && b.rapid.all ? 'Best: ' + b.rapid.all : 'How many can you get?') +
      tile('data-act="surv" data-mix="1"', '#ffd34d', '<svg aria-hidden="true" width="38" height="34" viewBox="0 0 34 30"><path d="M8 29V5h4v4h3V5h4v4h3V5h4v24z" fill="currentColor"/></svg>', 'Tower Run', b.tower && b.tower.floor ? 'Best: floor ' + b.tower.floor : 'Climb. Pick upgrades.') +
      tile('data-act="ranked"', '#b9a1ff', ic('<path d="M10 5h20v9a10 10 0 0 1-20 0zM10 8H4c0 6 3 8 7 9M30 8h6c0 6-3 8-7 9M20 24v7M12 31h16"/>'), 'Ranked', 'Beat ten robots') +
      tile('data-act="mystery"', '#fff6d8', '<em>x = ?</em>', 'Mystery', ms === 'win' ? 'Solved. New one tomorrow.' : ms ? 'New one tomorrow' : 'One try a day', ms === 'win') +
      tile(spr ? 'data-act="' + (sprS().days[today()] ? 'sprmap' : 'review') + '"' : 'data-act="review"', '#7ff0b0', ic('<path d="M6 18a14 14 0 0 1 24-9l4 4M34 5v8h-8M34 18a14 14 0 0 1-24 9l-4-4M6 31v-8h8"/>'), spr ? 'Spring review' : 'Mix it all', 'Old topics, fast', rv) +
      tile('data-act="donow"', '#ff9ed2', ic('<rect x="7" y="4" width="26" height="28" rx="5"/><path d="M14 18l5 5 8-10"/>'), 'Do-Now', dn ? 'Done. ' + dn.score + ' of ' + dn.of : '5 problems for class', !!dn) + '</div></div>';
    scrollTo(0, 0);
  };

  /* ---------- a unit ---------- */
  var u0 = unitScreen; unitScreen = function () { shutSheet(true); u0.apply(this, arguments); if (!$('.topics', app)) return; st.screen = 'unit'; try { unitWorld(); } catch (e) { console.error(e); } };
  function unitWorld() {
    var u = uOf(st.unit), n = u.n; if (!u || !$('.topics', app)) return; var T0 = S.tests[n] || {}, left = u.topics.length - done(u), fl = flaggedIn(u).map(function (x) { return x[0] || x; }), next = u.topics.filter(function (t) { return !topicMastered(t[0]); })[0];
    var keep = $$(':scope > *', app).filter(function (e) { return e.matches('.plcard,.modes,.exam,.testcard'); });
    var tiles = u.topics.map(function (t) {
      var id = t[0], ok = topicMastered(id), rv = fl.indexOf(id) >= 0, now = next && next[0] === id && !rv, g = goalOf(id), rt = Math.min(g[1] || 8, recentRight(id)), c = ok ? ['#2a0733', '#c0265c'] : now ? ['#2a0733', 'var(--w-band,#e23a57)'] : ['#f7e6f6', '#8fe9ff'];
      return '<button type="button" class="wtop1 ' + (rv ? 'rv' : ok ? 'ok' : now ? 'now' : '') + '" data-topic="' + id + '"><span class="wti">' + A.svg(A.icon(id, c[0], c[1]), 64, 40).replace('width="64" height="40"', 'width="58" height="36"') + (ok ? '<i style="color:#2a0733">' + CHECK + '</i>' : now ? '<svg class="wck" role="img" aria-label="Up next" width="28" height="28" viewBox="0 0 30 30"><circle cx="15" cy="15" r="15" fill="var(--w-band,#e23a57)"/><path d="M11.500 8.500 22 15l-10.500 6.500z" fill="#fff"/></svg>' : rv ? '<small>Review</small>' : '') + '</span><b>' + esc(t[1]) + '</b>' + (!ok && rt ? '<i class="wpr" role="img" aria-label="' + rt + ' of ' + g[1] + ' right"><i style="width:' + Math.round(100 * rt / (g[1] || 8)) + '%"></i></i>' : '') + '</button>';
    }).join('');
    var ts = S.testing && S.testing.unit === n ? 'Question ' + (S.testing.i + 1) : T0.perfect ? '100%' : T0.passed ? 'Passed ' + (T0.best ? Math.round(T0.best <= 1 ? T0.best * 100 : T0.best) + '%' : '') : left ? left + ' topic' + (left === 1 ? '' : 's') + ' to go' : 'Ready';
    app.innerHTML = '<div class="wown wunit" data-n="' + u.topics.length + '"><div class="wuh"><button type="button" class="wback2" data-w="tomap" aria-label="Back to the map"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26"><path d="M16 4 7 13l9 9" fill="none" stroke="currentColor" stroke-width="4.500" stroke-linecap="round" stroke-linejoin="round"/></svg></button><button type="button" class="wpill" data-topic="mix">Mix them</button></div><h1>' + A.P[n].name + '</h1><p>' + unitLabel(n) + '</p><div class="wtops">' + tiles + '</div><button type="button" class="wtest' + (left && !T0.passed ? '' : ' go') + '" data-w="tests"><b>Unit test</b><span>' + ts + '</span></button></div><div class="whold" hidden></div>';
    var h = $('.whold', app); keep.forEach(function (e) { h.appendChild(e); }); layUnit();
  }
  function layUnit() {
    var w = $('.wunit', app); if (!w) return; var W = innerWidth, H = innerHeight, rl = rail(), h1 = $('h1', w), wide = W >= 900 && W > H; fitText(h1, wide ? 64 : H < 700 ? 34 : 46, 22, (wide ? W * .5 : W * (st.unit === 2 ? .54 : .62)) - rl[0]);
    var gy = $('.wtops', w).getBoundingClientRect().top - 8, S2 = wide ? Math.min(W * .3, gy * 1.5) : Math.max(110, W * .36), s = draw(st.unit, { ph: false, w: W, h: H, top: 0, ground: gy - S2 * .16, tx: W * .6, ty: 0, fx: W - rl[1] - (wide ? W * .2 : W * .19), fy: gy * .46, s: S2 });
    setBack(s, W, H, gy);
  }

  /* ---------- me: rank, numbers, days, unit tests ---------- */
  var s0 = statsScreen; function moreStats() { shutSheet(); st.wMore = true; s0(); st.screen = 'stats2'; var h = $('.ahead', app); if (h && !$('.iconb', h)) h.insertAdjacentHTML('afterbegin', '<button class="iconb" data-tab-go="stats" aria-label="Back">' + AI.back + '</button>'); }
  statsScreen = function () {
    shutSheet(); st.screen = 'stats'; st.mode = null; var r = rank(), D = S.days || {}, days = [], tot = 0; for (var i = 6; i >= 0; i--) { var d = new Date(); d.setDate(d.getDate() - i); var v = D[dayKey(d)] || 0; tot += v; days.push([d.toLocaleDateString(undefined, { weekday: 'narrow' }), v]); }
    var mx = Math.max(8, Math.max.apply(null, days.map(function (x) { return x[1]; }))), ds = dayStreak();
    app.innerHTML = '<div class="wown wme' + (window.H9 && H9.on() ? ' hon' : '') + '"><div class="wuh"><button type="button" class="wback2" data-tab-go="home" aria-label="Back home"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26"><path d="M16 4 7 13l9 9" fill="none" stroke="currentColor" stroke-width="4.500" stroke-linecap="round" stroke-linejoin="round"/></svg></button></div><div class="wmr"><div><h1>' + r.name + '</h1><i class="wbar"><i style="width:' + Math.max(3, r.pct) + '%"></i></i><p>' + r.next + '</p></div>' + badge(150) + '</div>' +
      '<div class="wm2"><button type="button" class="wn" style="--tc:#6fe3ff" data-w="more"><b>' + num(totalSolved()) + '</b><span>right answers</span></button><button type="button" class="wn" style="--tc:#ff8a6b" data-w="more"><b>' + num(rpNow()) + '</b><span>RP earned</span></button></div>' +
      '<div class="wdays"><div><h2>' + (ds ? ds + ' day' + (ds === 1 ? '' : 's') + ' in a row' : 'This week') + '</h2><span>' + tot + ' this week</span></div><div class="wcols">' + days.map(function (x) { return '<span><em>' + (x[1] || '') + '</em><i style="height:' + Math.max(4, Math.round(100 * x[1] / mx)) + '%"' + (x[1] ? '' : ' class="z"') + '></i><b>' + x[0] + '</b></span>'; }).join('') + '</div></div>' +
      '<div class="wut"><h2>Unit tests passed</h2><div>' + UNITS.map(function (u) { var T0 = S.tests[u.n] || {}, c = A.P[u.n].band; return '<span role="img" aria-label="Unit ' + u.n + (T0.passed ? T0.perfect ? ' passed with 100 percent' : ' passed' : ' not yet') + '"' + (T0.passed ? ' class="on" style="background:' + c + ';color:' + (u.n <= 5 ? '#160b2e' : '#fff') + '"' : '') + '>' + u.n + (T0.perfect ? '<i></i>' : '') + '</span>'; }).join('') + '</div>' + (window.H9 && H9.on() ? '<h2>Honors tests passed</h2><div class="wuh5">' + HONORS.map(function (u) { var T0 = S.tests[u.n] || {}; return '<span role="img" aria-label="' + unitLabel(u.n) + (T0.passed ? T0.perfect ? ' passed with 100 percent' : ' passed' : ' not yet') + '"' + (T0.passed ? ' class="on" style="background:' + A.P[u.n].band + ';color:#fff"' : '') + '>' + (u.n - 10) + (T0.perfect ? '<i></i>' : '') + '</span>'; }).join('') + '</div>' : '') + '</div>' +
      '<div class="wrow2"><button type="button" class="wpill big" data-w="more">More stats</button><button type="button" class="wpill big" data-tab-go="settings">Settings and backup</button></div></div>';
  };

  /* ---------- locker ---------- */
  var r0 = rewardsScreen, CT = [['fire', 'Boosters'], ['hat', 'Hats'], ['face', 'Faces'], ['neck', 'Neck'], ['theme', 'Scenes']];
  function lockerScreen(k) {
    shutSheet(); endTry(); st.screen = 'locker'; st.mode = null; st.wCat = k || st.wCat || 'fire'; var c = st.wCat, nw = function (x) { try { return __rw.newIn([x]); } catch (e) { return 0; } }, all = 0; try { all = __rw.newIn(Object.keys(__rw.GROUPS).reduce(function (a, g) { return a.concat(__rw.GROUPS[g].cats); }, []).filter(function (x) { return !CT.some(function (t) { return t[0] === x; }); })); } catch (e) {}
    app.innerHTML = '<div class="wown wlock"><div class="wmh"><h1>Locker</h1><button type="button" class="wpill" data-w="all">All rewards' + (all || S.boxes ? '<em>' + ((all || 0) + (S.boxes || 0)) + '</em>' : '') + '</button></div><div class="wstage"><div class="wped"></div><div class="wA big">' + img + '</div></div><div class="wpanel"><div class="wseg" role="tablist">' + CT.map(function (t) { return '<button type="button" role="tab" data-w="cat" data-c="' + t[0] + '" aria-selected="' + (t[0] === c) + '">' + t[1] + (nw(t[0]) ? '<em></em>' : '') + '</button>'; }).join('') + '</div><div class="rwsheet wg2"><div class="wgrid xgrid">' + __rw.gridHTML(c) + '</div></div></div></div>';
    layLock(); scrollTo(0, 0);
  }
  function layLock() { var n = unitNow(), w = innerWidth, h = innerHeight; if (!$('.wlock', app)) return; back.className = 'plain'; if (!isWorld()) { back.style.background = 'none'; back.innerHTML = ''; return; } var p = A.P[n].sky, g = $('.wstage', app).getBoundingClientRect(), x = g.left + g.width / 2, y = g.top + g.height * .5, k = Math.max(g.height, 260) / 330; back.style.background = p[0]; back.innerHTML = A.svg([[330, p[1]], [240, p[2]], [165, p[3]], [105, p[4]]].map(function (q) { return ['c', x, y, q[0] * k, q[1]]; }), w, h); }
  app.addEventListener('click', function (e) {
    var q = e.target.closest('.wgrid [data-x]'); if (q) {
      e.stopPropagation(); var x = q.dataset.x.split(':'), it = LOCKER[x[0]].items.find(function (i) { return i[0] === x[1]; }); if (!it) return; if (!unlocked(it)) { if (window.atomSecret && atomSecret(it)) { toast('Secret reward. Keep playing to find it.'); return; } __rw.tryOn(x[0], it, q); return; }
      endTry(); __rw.seenAdd(x[0], x[1]); S.look[x[0]] = x[1]; save(); applyLook(); var g = $('.wgrid', app), y = g.scrollTop; $$('.xcard', g).forEach(function (c) { c.setAttribute('aria-pressed', c === q); var m = $('.eqp', c); if (m) m.remove(); }); $('.xth', q).insertAdjacentHTML('beforeend', '<i class="eqp">Equipped</i>'); g.scrollTop = y; layLock(); return;
    }
    var b = e.target.closest('[data-w]'); if (!b) return; e.stopPropagation(); e.preventDefault(); var a = b.dataset.w;
    if (a === 'mapset') { st.wMap = b.dataset.c; mapScreen(); } else if (a === 'today') openToday(); else if (a === 'tomap') goTab('map'); else if (a === 'more') goTab('more'); else if (a === 'all') allRewards(); else if (a === 'cat') lockerScreen(b.dataset.c);
    else if (a === 'tests') { var h = $('.whold', app); if (h) { var s = openSheet(unitLabel(st.unit) + ' test', Array.prototype.slice.call(h.children), 'tests'); s.__home = function (x) { var q2 = $('.whold', app); if (q2) $$('.wsb > *', x).forEach(function (e2) { q2.appendChild(e2); }); }; } }
  }, true);
  function allRewards() { r0(); st.screen = 'rewards'; scrollTo(0, 0); var h = $('.ahead', app); if (h) { h.insertAdjacentHTML('afterbegin', '<button class="iconb" data-tab-go="locker" aria-label="Back to the locker">' + AI.back + '</button>'); var t = $('.ah1', h); if (t) t.textContent = 'All rewards'; } }
  rewardsScreen = function () { lockerScreen(); }; locker = rewardsScreen;

  /* ---------- a step up inside a tier. A whole new tier still flies to space ---------- */
  var c0 = showCeleb; showCeleb = function () {
    var r = rankInfo(rpNow()), space = !S.master && r.div === 'V' && ov.hidden && window.AtomWow && !S.pref.simple; if (space || S.pref.simple) return c0.apply(this, arguments);
    var got = (st.newUnlocks || []).map(function (x) { var t = String(x).replace(/<[^>]+>/g, ''), i = t.indexOf(': '), c = Object.keys(LOCKER).find(function (k) { return LOCKER[k].name === t.slice(0, i); }), it = c && LOCKER[c].items.find(function (q) { return String(q[1]).replace(/<[^>]+>/g, '') === t.slice(i + 2); }); return it && unlocked(it) ? [c, it] : null; }).filter(Boolean), ord = ['fire', 'hat', 'face', 'theme', 'neck', 'atomc', 'stamp'], rk = function (x) { var i = ord.indexOf(x[0]); return i < 0 ? 99 : i; }; got.sort(function (a, b) { return rk(a) - rk(b); }); st.newUnlocks = [];
    var W = innerWidth, H = innerHeight, g = got[0], cy = H * (g ? .39 : .45), cx = W / 2, rd = Math.min(W * .53, H * .27), rays = [], k; for (k = 0; k < 24; k++) { var a = k * Math.PI / 12, b = a + Math.PI / 27, f = Math.max(W, H) * 1.2; rays.push('M' + cx + ' ' + cy + 'L' + (cx + f * Math.cos(a)).toFixed(0) + ' ' + (cy + f * Math.sin(a)).toFixed(0) + 'L' + (cx + f * Math.cos(b)).toFixed(0) + ' ' + (cy + f * Math.sin(b)).toFixed(0) + 'Z'); }
    var hy = H - (g ? 262 : 128), can = g && ['surv', 'placement', 'test', 'rapid'].indexOf(st.mode) < 0;
    ov.innerHTML = '<div class="ovbox wrkup" role="dialog" aria-modal="true" aria-label="Ranked up to ' + esc(r.full) + '"><svg class="rays" aria-hidden="true" width="' + W + '" height="' + H + '"><path d="' + rays.join('') + '" fill="#ffd34d"/><circle class="r r3" cx="' + cx + '" cy="' + cy + '" r="' + rd + '" fill="#ff8a3d"/><circle class="r r2" cx="' + cx + '" cy="' + cy + '" r="' + rd * .8 + '" fill="#e23a57"/><circle class="r" cx="' + cx + '" cy="' + cy + '" r="' + rd * .61 + '" fill="#5b1258"/><path d="M0 ' + (hy + 12) + 'C' + W * .2 + ' ' + (hy - 16) + ' ' + W * .4 + ' ' + (hy + 26) + ' ' + W * .6 + ' ' + (hy + 6) + 'S' + W * .9 + ' ' + (hy - 6) + ' ' + W + ' ' + hy + 'V' + H + 'H0Z" fill="#2a0733"/></svg><h1>' + r.full + '</h1><div class="em" style="position:absolute;left:0;top:' + (cy - rd * .86) + 'px;height:' + rd * 1.72 + 'px">' + emblem(rpNow(), 220) + '</div><div style="flex:1"></div>' +
      (g ? '<div class="got"><span class="pic">' + swatch(g[0], g[1]) + '</span><div><p>New ' + esc({ fire: 'booster', hat: 'hat', face: 'glasses', neck: 'neckwear', theme: 'scene', atomc: 'Atom color' }[g[0]] || (LOCKER[g[0]].name || 'reward').toLowerCase()) + '</p><h2>' + esc(g[1][1]) + '</h2>' + (got.length > 1 ? '<small>and ' + (got.length - 1) + ' more in your locker</small>' : '') + '</div></div>' : '') +
      '<div class="go2' + (can ? '' : ' one') + '"><button class="btn' + (can ? ' ghost' : '') + '" data-ov="close" id="ovclose">' + (can ? 'Done' : 'Keep going') + '</button>' + (can ? '<button class="btn" data-wear="1">Put it on</button>' : '') + '</div></div>';
    var w = $('[data-wear]', ov); if (w) w.addEventListener('click', function (e) { e.stopPropagation(); S.look[g[0]] = g[1][0]; save(); applyLook(); closeCeleb(); toast(g[1][1] + ' is on', 'up'); });
    ov.hidden = false; var cl = document.getElementById('ovclose'); if (cl) cl.focus({ preventScroll: true }); sfx('rank');
  };

  /* notes wait until the rank screen is closed */
  var n0 = nextToast, held = 0; nextToast = function () { if ($('.wrkup', ov) && !ov.hidden) { document.getElementById('toast').hidden = true; clearTimeout(held); held = setTimeout(nextToast, 500); return; } return n0.apply(this, arguments); };

  var l0 = lockScreen; lockScreen = function (n) { st.lockU = n; l0.apply(this, arguments); };
  /* the Worlds theme shows a world, not a black and white square */
  var chip = function () { $$('[data-x="theme:auto"] .xth').forEach(function (e) { if (e.dataset.ww) return; e.dataset.ww = 1; var o = e.firstElementChild, w = 120, h = 84, s = A.scene(unitNow(), { ph: true, w: w, h: h, top: 0, ground: 70, tx: 0, ty: 0, fx: 74, fy: 38, s: 66 }), d = document.createElement('span'); d.style.cssText = 'position:absolute;inset:0;overflow:hidden;background:' + s.base; d.innerHTML = A.svg(s.list, w, h).replace('<svg ', '<svg preserveAspectRatio="xMidYMid slice" style="width:100%;height:100%;display:block" '); if (o) o.replaceWith(d); else e.prepend(d); }); };

  if (typeof NEWS !== 'undefined') { NEWS.length = 0; NEWS.push(['Lessons that move', 'Every lesson now plays one step at a time. Pause it, go back, or see another example.'], ['Part A and Part B', 'Some problems have two parts now. Part B builds on your answer to Part A.'], ['Calculator and scratch pad', 'They sit right under the problem. Write with your finger.'], ['Mini test', '10 questions in about 10 minutes. Tap Practice test on the Map.'], ['Honors math', 'Five new units: inequalities, functions, systems, exponentials, and proofs. Turn it on in Settings, under Learning.'], ['Atom en español', 'Every button, lesson and problem can be in Spanish. Pick it in Settings.']); }

  /* ---------- keep up ---------- */
  function relay() { if (st.screen === 'home') layHome(); else if (st.screen === 'map') layMap(); else if (st.screen === 'unit') layUnit(); else if (st.screen === 'locker') layLock(); else paint(); }
  var rz = 0; addEventListener('resize', function () { cancelAnimationFrame(rz); rz = requestAnimationFrame(relay); });
  /* the first words of an answer are the headline */
  var fbs = function () { $$('.fb.good,.fb.bad', app).forEach(function (f) { if (f.__w) return; f.__w = 1; var t = f.firstChild; if (!t || t.nodeType !== 3) return; var m = /^\s*([^.!?]{2,34}[.!?])(?=\s|$)/.exec(t.nodeValue); if (!m) return; var b = document.createElement('b'); b.className = 'fbh'; b.textContent = m[1]; t.nodeValue = t.nodeValue.slice(m[0].length); f.insertBefore(b, t); }); };
  new MutationObserver(function () { fbs(); chip(); }).observe(app, { childList: true, subtree: true });
  new MutationObserver(function () { if (isWorld() && unitNow() !== lastU) tokens(); R.classList.toggle('w-own', !!$('.wown', app)); paint(); if (sheet && !sheet[0].isConnected) sheet = null; }).observe(app, { childList: true });
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(relay);
  window.Worlds = { relay: relay, unit: unitNow, map: mapScreen, locker: lockerScreen, mix: mix };
  applyLook(); if (st.screen === 'home') home(); else paint();
})();
