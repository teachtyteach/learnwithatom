/* What the native screens talk to. Every call returns plain JSON. */
var NAT = (function () {
  'use strict';
  var out = { toasts: [], sounds: [], celeb: null }, seq = 0, fb = null, res = null, lessonShown = 0;
  /* ---- the app is for anyone: every unit is open, no class calendar, no classroom-only extras ---- */
  unitOpen = function (n) { return +n !== 10 || unitPassed(10) || volOpen(); }; gated = function () { return false; };   // Volume waits for exponents and roots PACING.length = 0; if (typeof REVIEW !== 'undefined') REVIEW.length = 0;
  focusMaybe = function () { return null; }; focusEntry = function () { return null; };
  (function () { var i = MISSIONS.findIndex(function (m) { return m.id === 'surv'; }); if (i >= 0) MISSIONS.splice(i, 1); })();
  (function () { for (var i = MISSIONS.length - 1; i >= 0; i--) if (/^r_/.test(MISSIONS[i].id)) MISSIONS.splice(i, 1); })();
  todaysMissions = function () { var h = 7, c = today(); for (var i = 0; i < c.length; i++) h = (h * 31 + c.charCodeAt(i)) >>> 0; var pool = MISSIONS.filter(function (m) { return m.id !== 'major'; }), o = [MISSIONS.find(function (m) { return m.id === 'major'; })]; while (o.length < 3) { h = (h * 1103515245 + 12345) >>> 0; o.push(pool.splice(h % pool.length, 1)[0]); } return o; };
  LOCKER.theme.items.forEach(function (i) { if (i[0] === 'auto') i[1] = 'Worlds'; });
  S.teacher = false; S.welcomed = true; S.sound = true; S.pref = S.pref || {};
  toast = function (m, k) { out.toasts.push([strip(m), k || '']); };
  sfx = function (k) { out.sounds.push(k); };
  celebrate = showCeleb = function () { var r = rankInfo(rpNow()); out.celeb = { rank: r.full, img: rankImg(), old: oldImg(), big: Math.floor(Math.max(0, TIERS.indexOf(r.tier)) / 2), prizes: prizes(st.newUnlocks || []), tier: r.div === 'V' || !!S.master, unlocks: (st.newUnlocks || []).map(function (x) { return strip(typeof x === 'string' ? x : x.name || (x.it && x.it[1]) || x[1] || ''); }).filter(Boolean).slice(0, 6) }; st.newUnlocks = []; };
  showMaster = function () { var L = []; CATS.forEach(function (c) { LOCKER[c[0]].items.forEach(function (i) { if (i[2] === 'Master') L.push(LOCKER[c[0]].name + ': ' + i[1]); }); }); var m = S.master; S.master = null; var o = rankImg(); S.master = m; out.celeb = { rank: 'Master of 8th Grade', img: 'rk_master', old: o, big: 3, prizes: prizes(L), tier: true, unlocks: [] }; };
  feedback = function (kind, html) { fb = { kind: kind, html: String(html) }; };
  practice = function () {}; arena = function () {}; qrRender = function () {}; preDraw = function () {}; decorate = function () {}; renderActions = function () {}; lessonIntro = function () {}; home = function () { st.screen = 'home'; st.mode = null; };
  countdown = function (done) { S.__go = null; NAT._cd = done; };
  function strip(h) { return String(h == null ? '' : h).replace(/<svg[\s\S]*?<\/svg>/g, '').replace(/<span class="ureq">[\s\S]*?<\/span>/g, '').replace(/<br\s*\/?>/g, ' ').replace(/<[^>]*>/g, '').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&nbsp;/g, ' ').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/\s+/g, ' ').trim(); }
  function rankImg() { if (S.master) return 'rk_master'; var r = rankInfo(rpNow()); return 'rk_' + TIERS.indexOf(r.tier) + '_' + r.div; }
  function oldImg() { var i = Math.max(0, rankIdx(rpNow()) - 1), r = rankInfo(rpOfIdx(i)); return 'rk_' + TIERS.indexOf(r.tier) + '_' + r.div; }
  /* what was just won, best things first, with a picture, so it can be put on right there */
  function prizes(L) { var ord = ['fire', 'hat', 'face', 'neck', 'theme', 'atomc', 'stamp', 'celeb', 'accent', 'sound', 'title'], P = []; L.forEach(function (x) { var k = strip(typeof x === 'string' ? x : '').split(': '), c = CATS.find(function (c) { return LOCKER[c[0]].name === k[0]; }), it = c && LOCKER[c[0]].items.find(function (i) { return strip(i[1]) === k.slice(1).join(': ') && usable(c[0], i) && unlocked(i); }); if (it) { var o = item(c[0], it); P.push({ cat: c[0], id: o.id, name: o.name, img: o.img, c: o.c }); } }); return P.sort(function (a, b) { return ord.indexOf(a.cat) - ord.indexOf(b.cat); }); }
  function names(L) { return L.filter(function (x) { var k = String(x).split(': '), c = CATS.find(function (c) { return LOCKER[c[0]].name === k[0]; }); return c && LOCKER[c[0]].items.some(function (i) { return i[1] === k.slice(1).join(': ') && usable(c[0], i); }); }).map(strip).slice(0, 8); }
  function U(n) { return uOf(+n); }
  function tname(id) { var L = UNITS.concat(HONORS); for (var i = 0; i < L.length; i++) for (var j = 0; j < L[i].topics.length; j++) if (L[i].topics[j][0] === id) return L[i].topics[j][1]; var f = FOUND.topics.find(function (t) { return t[0] === id; }); return f ? f[1] : id; }

  /* ---- things to unlock ---- */
  var SKIP = /^(LS|Robots|DoNow|DNWeek|Own|Combo) ?/;
  function parts(req) { req = String(req); return req.indexOf('Either ') === 0 ? req.slice(7).split('|') : [req]; }
  function usable(cat, it) { if (cat === 'theme' && (it[3] === 'Photo' || it[0] === 'stem' || it[0] === 'season')) return false; if (!it[2]) return true; var p = parts(it[2]).filter(function (r) { return !SKIP.test(r); }); if (!p.length) return false; if (/^Secret /.test(p[0]) || isSecretItem(it)) return unlocked(it); return true; }
  function label(it) { if (!it[2]) return ''; var r = parts(it[2]).filter(function (x) { return !SKIP.test(x); })[0]; try { return strip(reqLabel(r)).replace(/^\d+ (?=[A-Z])/, '').replace('Unlock it in Atom Reading', 'Earn it in Reading').replace(/^Reach level (\d+) in a (.+) season$/, '$2 pass, level $1').replace('Triangles, Similarity & Congruence', 'Triangles'); } catch (e) { return r; } }
  var ART = { hat: 1, face: 1, neck: 1, atomc: 1, stamp: 1, fire: 1 };
  function bare(id) { return String(id).replace(/^[mr]_/, ''); }
  function item(cat, it) {
    var on = unlocked(it), pg = null; if (!on) { try { pg = reqProgress(parts(it[2]).filter(function (x) { return !SKIP.test(x); })[0]); } catch (e) {} }
    var o = { id: it[0], name: strip(it[1]), on: !!on, use: S.look[cat] === it[0] || (it[0] === 'none' && !S.look[cat]), need: on ? '' : label(it), have: pg ? Math.min(pg[0], pg[1]) : -1, of: pg ? pg[1] : 0, img: '', c: [], group: it[3] && typeof it[3] === 'string' ? it[3] : '' };
    if (ART[cat] && it[0] !== 'none') o.img = cat === 'fire' ? 'bo_' + bare(it[0]) : cat === 'stamp' ? 'st_' + it[0] : 'g_' + cat + '_' + it[0]; if (cat === 'fire' && it[0] === 'none') o.img = 'bo_classic';
    if (cat === 'accent' && it[0] !== 'theme') o.c = [it[3][0], it[4][0]];
    if (cat === 'celeb') o.img = (typeof EMOJI_CEL !== 'undefined' && EMOJI_CEL[it[0]]) || '🎉';
    return o;
  }
  var CATS = [['theme', 'Themes', 'Colors and scenes for the whole app'], ['hat', 'Hats', 'For Atom'], ['face', 'Glasses', 'For Atom'], ['neck', 'Neckwear', 'For Atom'], ['fire', 'Boosters', 'Change his fire'], ['atomc', 'Atom colors', 'Paint jobs and glows'], ['title', 'Titles', 'Shown under your name'], ['stamp', 'Stamps', 'A pin next to your name'], ['accent', 'Accent colors', 'Buttons and highlights'], ['celeb', 'Rank-up effects', 'When you rank up'], ['sound', 'Sound packs', 'Right and wrong answers']];
  function list(cat) { return LOCKER[cat].items.filter(function (it) { return usable(cat, it); }); }

  /* ---- the question on screen ---- */
  function work(w, n) { return w ? workHTML(w, n) : ''; }
  function pw(s) { return typeof s === 'string' ? s.replace(/\(([\u2212-]?[\d.]+), (?=[\u2212-]?[\d.]+\))/g, '($1,\u00a0').replace(/\^\(?([\u2212-]?(?:\d+|[a-z?]))\)?/g, '<sup>$1</sup>') : Array.isArray(s) ? s.map(pw) : s; }   // 10^6 is written the way it looks on paper
  /* Spanish under a line, only where it says something the English does not already show (not under "x = 4") */
  function also(h) { var t = es(h); return t && t !== h ? pw(t) : ''; }
  function solution(p) { var o = solution0(p); return { lead: pw(o.lead), steps: pw(o.steps), work: o.work, leadES: also(o.lead), stepsES: (o.steps || []).map(also) }; }
  function solution0(p) { if (p.fixRight) return { lead: p.steps[0], steps: p.fixRight, work: '' }; if (p.fix) return { lead: p.steps[0], steps: [], work: work(p.work) }; if (p.work) return { lead: '', steps: [], work: work(p.work) }; return { lead: '', steps: p.steps || [], work: '' }; }
  function es(h) { if (!esWant() || !window.AtomES) return ''; try { return AtomES.tr(h) || ''; } catch (e) { return ''; } }
  function qjson(p) { return { ask: pw(p.ask), askES: pw(es(p.ask)), eq: pw(p.eq || ''), eq2: pw(p.eq2 || ''), vis: p.vis || '', type: p.type, fmt: p.fmt || '', choices: pw(p.choices || []), choicesES: pw((p.choices || []).map(es)), topic: p.topic, right: p.type === 'choice' ? p.choices.indexOf(p.a) : -1, rights: p.right || [], show: pw(String(p.show)) }; }
  /* lesson notes in Spanish. Words around a fraction are changed one piece at a time. */
  function spoken(h) { h = String(h); if (h.indexOf('<') < 0) return AtomUI.ui(h); return h.replace(/(^|>)([^<>]*[A-Za-z]{2}[^<>]*)(?=<|$)/g, function (m, a, t) { return a + AtomUI.ui(t); }); }
  /* a lesson that moves: every step has words and the pictures to go through */
  function scene4(v) { if (!v || !v.steps) return null; return { h: v.h, steps: v.steps.map(function (x) { return { say: x.say, es: es(x.say), fr: x.fr.map(function (F) { return F.map(function (q) { var o = { id: q.id, k: q.k, p: q.p.map(function (n) { return Math.round(n * 100) / 100; }), o: q.o == null ? 1 : q.o, c: q.c || 'ink', w: q.w || 0 }; if (q.t) o.t = String(q.t); if (q.f) o.f = q.f; if (q.d) o.d = true; if (q.h) o.h = true; if (q.b) o.b = q.b; if (q.arc) o.arc = q.arc; return o; }); }) }; }) }; }
  var MODE = function () { return st.mode === null ? (st.p && st.p.mystery ? 'mystery' : 'practice') : st.mode; };
  function view() {
    if (res) return pack({ screen: 'result', result: res });
    if (st.mode === 'lesson' && st.screen === 'lesson') { var L = st.lesson, c = LESSONS[L.id] || ['', []], p0 = L.ex, tot = exTotal(p0); return pack({ screen: 'lesson', un: st.unit != null && WorldArt.P[st.unit] ? st.unit : null, lesson: { mv: scene4(L.mv), id: L.id, name: tname(L.id), unit: st.unit ? unitLabel(st.unit) : 'Foundations', idea: c[0], ideaES: esWant() ? spoken(c[0]) : '', keys: c[1].map(function (k) { return uiEs() ? spoken(k) : k; }), q: qjson(p0), sol: { lead: '', steps: p0.work ? [] : p0.steps.slice(0, L.shown), work: p0.work && L.shown ? work(p0.work, L.shown) : '' }, shown: L.shown, total: tot, answer: String(p0.show) } }); }
    if (st.screen === 'countdown' && st.run) return pack({ screen: 'count', mode: 'rapid', title: 'Speed Run' });   // 3-2-1
    var p = st.p; if (!p) return pack({ screen: 'none' });
    var m = MODE(), v = { screen: 'question', mode: m, id: seq, un: (m === 'practice' || m === 'lesson' || m === 'test' || m === 'mystery') && st.unit != null && WorldArt.P[st.unit] ? st.unit : null, title: tname(p.topic), unit: st.unit ? unitLabel(st.unit) : 'Foundations', sub: '', i: 0, n: 0, q: qjson(p), done: !!st.done, tries: st.tries, hint: '', hintSteps: [], hintWork: '', canHint: false, hintLabel: '', skip: false, lives: -1, hp: -1, boss: '', until: 0, score: -1, correct: st.sess ? st.sess.c : 0, total: st.sess ? st.sess.t : 0, streak: st.sess ? st.sess.streak : 0, rp: st.sess ? st.sess.rp : 0, mastered: topicMastered(p.topic), need: goalOf(p.topic)[0], have: goalRight(p.topic), warmStart: p.ramp === 0, fb: null, next: 'Next' };
    if (m === 'practice' || m === 'mist' || m === 'lesson') { v.canHint = !st.done && (st.hintLevel === 0 || (st.hintLevel === 1 && !!firstStep(p))); v.hintLabel = st.hintLevel ? 'First step' : 'Hint'; }
    if (st.hintLevel > 0) { v.hint = pw(p.hint); v.hintES = pw(es(p.hint)); if (st.hintLevel > 1) { var fs = firstStep(p); if (p.work) { v.hintWork = work(p.work, 1); } else { v.hintSteps = pw(fs || []); v.hintStepsES = (fs || []).map(also); } } }
    if (m === 'test') { v.i = S.testing.i; v.n = S.testing.queue.length; v.sub = 'Unit test'; v.next = v.i >= v.n - 1 ? 'See results' : 'Next'; if (S8.inFT()) { v.sub = (S.testing.mini ? 'Mini test' : 'Practice test') + ' · Part ' + S8.part(v.i); v.unit = S8.part(v.i) === 1 ? 'No calculator' : 'Calculator is OK'; } }
    if (m === 'warm') { v.i = st.warm.i; v.n = WARM_N; v.sub = 'Daily warm-up'; v.next = !st.warm.ok ? 'Try a new one' : v.i >= WARM_N - 1 ? 'Finish' : 'Next'; }
    if (m === 'mist') { v.i = st.mq.i; v.n = st.mq.q.length; v.sub = st.mq.rv ? 'Smart Review' : 'Fix my mistakes'; v.next = v.i >= v.n - 1 ? 'Finish' : 'Next'; }
    if (m === 'lesson') { v.i = st.lesson.got; v.n = LESSON_NEED; v.sub = 'Your turn'; v.next = st.lesson.got >= LESSON_NEED ? 'Finish lesson' : 'Next'; }
    if (m === 'pre') { var P = S.pre, cap = Math.max(3, Math.floor(PRE_N / P.units.length)); v.sub = 'Starting check'; v.i = Math.round(1000 * (P.ui + Math.min(.95, P.un / cap)) / P.units.length); v.n = 1000; v.skip = true; }
    if (m === 'mystery') { v.sub = 'Mystery problem'; v.next = 'Done'; }
    if (m === 'rapid') { v.sub = 'Speed Run'; v.until = st.run.end || 0; v.score = st.run.score; }
    if (m === 'boss') { var R = st.qr; v.sub = R.B.name; v.i = R.i; v.n = R.queue.length; v.lives = R.lives; v.hp = Math.max(0, BOSS_HP - R.ok) / BOSS_HP; v.boss = R.B.col; v.until = R.end || 0; v.next = R.over ? 'See result' : 'Next'; v.score = R.ok; }
    if (m === 'gap') { v.sub = 'Finding the gap'; v.title = 'For ' + tname(S.gapC.from); v.i = S.gapC.n; v.n = GAP_MAX; v.skip = true; v.skipLabel = 'I don’t know this one'; }
    if (m === 'mist' && st.mq.t10) { v.sub = 'Today’s 10'; v.track = st.mq.res.map(function (x) { return !!x[1]; }); v.next = v.i >= v.n - 1 ? 'See results' : 'Next'; }
    if (p.type === 'drag') v.drag = drag(p);
    if (p.type === 'multi') v.ms = st.done ? st.ms || [] : [];
    v.fm = S8.fm(); v.calc = P9.calcOn() && !st.done; v.pad = P9.padOn() && !st.done;
    if (P9.more()) v.next = 'Part ' + P9.AB[p.part + 1];
    if (st.done && fb && fb.kind === 'bad' && (m === 'practice' || m === 'mist') && gapWant(p.topic)) v.gapOffer = p.topic;
    if (typeof LN !== 'undefined') { v.lnKind = LN.sync(); v.ln = LN.on && LN.L.p === p && (!st.done || LN.L.done) ? LN.view() : null; }
    if (fb) v.fb = feed(p, m); return pack(v);
  }
  /* hands-on graphs, as plain data */
  function drag(p) { var d = p.drag, pt = function (a) { return { x: a[0], y: a[1], l: a[2] || '' }; }, ok = !!st.done && !!st.dr && !!p.ok(st.dr);
    return { box: d.box, h: d.h.map(pt), old: (d.old || []).map(pt), ans: d.ans.map(pt), fixed: (d.fixed || []).map(pt), dots: (d.dots || []).map(pt), at: st.done && st.dr ? st.dr.map(pt) : null, poly: !!d.poly, group: !!d.group, pivot: !!d.pivot, star: d.star == null ? -1 : d.star,
      line: (d.line || []).map(function (e) { return Array.isArray(e) ? { h: -1, x: e[0], y: e[1] } : { h: e, x: 0, y: 0 }; }), lines: (d.lines || []).map(function (L) { return { m: L.m, b: L.b }; }), mirror: d.mirror ? { m: d.mirror.m == null ? null : d.mirror.m, b: d.mirror.b == null ? 0 : d.mirror.b } : null, good: ok }; }
  function capture(f) { var g = grade, r = null; grade = function (c) { r = !!c; }; try { f(); } finally { grade = g; } return r; }
  function gapTake(r) { if (r == null || st.done) return view(); st.done = true; out.sounds.push(r ? 'good' : 'tick'); gapMark(r); fresh(); return view(); }
  gapDraw = function () {};
  gapResults = function () { var g = gapPlan(); if (!g) return; st.mode = null; st.screen = 'results'; sfx('mission');
    result('gap', { good: false, title: g.gap ? 'Found it: ' + g.gapName : 'Your basics are strong', text: g.gap ? g.name + ' gets easier once this one is solid. It takes about 5 minutes.' : 'So the tricky part is ' + g.name + ' itself. A quick lesson should clear it up.', again: g.gap ? 'Fix ' + g.gapName : 'Start the lesson', topic: g.id, path: g.gap ? g.path : [], solid: g.ok }); };
  /* plain text that still looks like math: 3², 10⁻⁴, 1/9 */
  var UP = { '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹', '−': '⁻', '-': '⁻', 'n': 'ⁿ', 'x': 'ˣ', '+': '⁺' };
  function flat(h) { return strip(String(h || '').replace(/<span class="fr"><span>([\s\S]*?)<\/span><span>([\s\S]*?)<\/span><\/span>/g, '$1/$2').replace(/<sup>([\s\S]*?)<\/sup>/g, function (m, a) { var t = strip(a); return /^[0-9−\-nx+]+$/.test(t) ? t.replace(/./g, function (c) { return UP[c]; }) : '^' + t; })); }
  function feed(p, m) {
    var h = fb.html, rp = (h.match(/rptag[^>]*>([+−-]?\d+) RP/) || [])[1] || '', o = { kind: fb.kind, title: '', note: '', rp: rp, sol: null, why: '', final: !!st.done };
    if (fb.kind === 'hint') { if (/^(Type a number|Fill in|Drag )/.test(h)) { o.kind = 'info'; o.title = strip(h); return o; } return null; }
    if (fb.kind === 'good') { o.title = strip(h.split('<span class="rptag')[0]) || 'Correct!'; if (st.sess && st.sess.streak >= 3 && (m === 'practice' || m === 'mist')) o.note = st.sess.streak + ' in a row'; if (st.justMastered) o.note = 'Topic mastered!'; return o; }
    if (!st.done) { o.title = 'Not quite'; o.note = strip(h).replace(/^Not quite\. /, '').replace(' Tap Hint if you are stuck.', ''); }
    else { o.title = /Time is up/.test(h) ? 'Time is up' : m === 'test' ? 'Not this time' : 'Let’s look at it'; o.answer = pw(String(p.show)); if (m !== 'test' && m !== 'rapid') o.sol = solution(p); if (/Too fast/.test(h)) o.note = 'Too fast. Quick misses cost double.'; if (/warm start/.test(h)) o.note = 'Warm start: no RP lost.'; }
    if (m !== 'test' && m !== 'pre') try { o.why = flat(whyWrong(p, st.typed == null ? null : [].concat(st.typed)) || ''); } catch (e) {} if (!o.why && p.type !== 'choice' && st.typed != null && m !== 'test') try { o.why = flat(whyWrong(p, st.typed) || ''); } catch (e) {}
    if (o.why && esWant()) try { o.whyES = flat(AtomES.tr(o.why) || AtomUI.ui(o.why)); if (o.whyES === o.why) o.whyES = ''; } catch (e) {}
    return o;
  }
  /* one sound at a time: the biggest one. The rank sound waits for him to land. */
  var LOUD = { rank: 6, badge: 5, mission: 4, end: 3, good: 2, bad: 2, tick: 1 };
  function loudest(L, c) { var b = null; L.forEach(function (k) { if (c && LOUD[k] > 3) return; if (!b || (LOUD[k] || 0) > (LOUD[b] || 0)) b = k; }); return b ? [b] : []; }
  function pack(v) { v.toasts = out.toasts; v.sounds = loudest(out.sounds, out.celeb); v.celeb = out.celeb; out = { toasts: [], sounds: [], celeb: null }; return JSON.stringify(v); }
  function fresh() { seq++; fb = null; }
  function result(kind, o) { o.kind = kind; o.rows = o.rows || []; o.unit = o.unit || 0; o.topic = o.topic || ''; o.again = o.again || ''; o.good = !!o.good; ['big', 'title', 'text'].forEach(function (k) { o[k] = o[k] == null ? '' : String(o[k]); }); res = o; }
  testResults = function (u, r) { st.screen = 'results'; var L = S.tests[u.n].lastRes || {};
    result('test', { good: r.passed, big: Math.round(r.pct * 100) + '%', title: r.passed ? (r.pct === 1 ? 'Perfect score' : 'Unit complete') : 'Not yet', text: r.right + ' of ' + r.tot + ' right. 80% passes.', rp: r.rp || 0, unlocks: names(r.fresh), prizes: prizes(r.fresh || []), pct: Math.round(r.pct * 100), unit: u.n, note: r.passed ? (r.missed.length ? 'Practice the missed topics, then go for 100%.' : '') : 'Get 4 of 5 right on each marked topic. Then take it again tomorrow.', rows: u.topics.map(function (t) { var a = L[t[0]] || []; return { id: t[0], name: t[1], ok: a.every(Boolean), text: a.filter(Boolean).length + ' of ' + a.length }; }) }); };
  S8.ends = function (R, old) { st.screen = 'results'; var L = S8.rows(R), pc = Math.round(100 * R.r / R.t), up = old ? pc - Math.round(100 * old.r / old.t) : 0; sfx(pc >= 80 ? 'rank' : 'end'); checkBadges();
    result('ftest', { good: pc >= 80, big: pc + '%', title: S8.title(R), text: R.r + ' of ' + R.t + ' right' + (old ? up > 0 ? ', up ' + up + ' points' : up < 0 ? ', down ' + -up + ' points' : ', the same as last time' : ''), pct: pc, rows: L.map(function (x) { return { id: x.miss[0] || x.u.topics[0][0], name: x.u.name, ok: x.ok, text: x.r + ' of ' + x.t }; }) }); };
  masteredScreen = function (id) { var u = unitOfTopic(id), left = u.topics.filter(function (t) { return !topicMastered(t[0]); }), T0 = S.tests[u.n]; st.screen = 'mastered'; st.mode = null; sfx('mission');
    result('mastered', { good: true, big: '', title: tname(id), text: left.length ? (u.topics.length - left.length) + ' of ' + u.topics.length + ' topics mastered in ' + unitLabel(u.n) + '.' : 'Every topic in this unit is mastered.', rp: Math.round(topicBudget(id)), unit: u.n, topic: left.length ? left[0][0] : '', again: left.length ? 'Next: ' + left[0][1] : (T0 && T0.passed ? '' : 'Take the unit test') }); };
  finishLesson = function () { var F = S.gapFix; if (F && F.id === st.lesson.id) { S.lessons[F.id] = S.lessons[F.id] || today(); save(); if (F.from === F.id) { gapBack(); return; } st.mode = null; sfx('mission'); var fresh = !(T(F.from).gapGoal || topicMastered(F.from)); gapGrant();
      result('gapdone', { good: true, title: 'Gap closed', text: tname(F.id) + ' is solid. Now ' + tname(F.from) + ' should feel different.' + (fresh ? ' Fresh start: get 4 of 5 right to master it.' : ''), again: 'Back to ' + tname(F.from), topic: F.from }); return; }
    var id = st.lesson.id, first = !S.lessons[id], g = 0; if (first) { S.lessons[id] = today(); g = applyRP(LESSON_RP, null); } save(); st.mode = null; sfx('mission'); result('lesson', { good: true, title: 'Lesson complete', big: '', text: tname(id), rp: g, unit: st.unit, topic: id, again: 'Practice it' }); checkBadges(); };
  (function () { var f = finishWarm; finishWarm = function () { var m = st.warm.misses, s0 = S.shields || 0; f.apply(this, arguments); var n = dayStreak(); result('warm', { good: true, big: String(n), title: n === 1 ? 'Streak started' : 'Day streak', text: (m ? 'All 3 right after ' + m + (m > 1 ? ' redos.' : ' redo.') : '3 for 3 on the first try.') + ((S.shields || 0) > s0 ? ' You earned a streak shield.' : ' Come back tomorrow.') }); };
    var d = mistDone; mistDone = function () { var q = st.mq, c = st.sess.c, n = q.q.length, by = {}; (q.res || []).forEach(function (x) { (by[x[0]] = by[x[0]] || []).push(x[1]); }); d.apply(this, arguments); st.mode = null; if (q.rv) result(q.t10 ? 't10' : 'review', { streak: q.t10 ? dayStreak() : 0, rp: q.t10 && q.rp > 0 ? Math.round(q.rp) : 0, good: c >= n * .7, big: c + '/' + n, title: c === n ? 'Perfect' : c >= n * .7 ? 'Strong work' : 'Good practice', text: 'Right on the first try', again: q.t10 ? 'Do 10 more' : 'Another 8', rows: Object.keys(by).map(function (id) { return { id: id, name: tname(id), ok: by[id].every(Boolean), text: by[id].every(Boolean) ? 'Solid' : 'Look again' }; }) }); else { var left = mistTotal(); result('mist', { good: q.fixed > 0, big: String(q.fixed), title: q.fixed === 1 ? 'Mistake fixed' : 'Mistakes fixed', text: left ? left + ' left' : 'All clear!', again: left ? 'Keep going' : '' }); } };
    var e = endRun; endRun = function () { var R = st.run; if (!R) return; var prev = S.best.rapid[R.unit] || 0; e.apply(this, arguments); result('rapid', { good: R.score > prev, big: String(R.score), title: R.score > prev && R.score > 0 ? 'New personal best'   : 'Speed Run', text: 'Right in 60 seconds' + (R.score + R.miss ? ' · ' + Math.round(100 * R.score / (R.score + R.miss)) + '% accuracy' : '') + (R.score > prev ? '' : ' · Best: ' + prev), again: 'Play again' }); checkMissions(); };
    var b = qrResult; qrResult = function () { var R = st.qr; b.apply(this, arguments); result('boss', { good: R.win, big: R.ok + '/' + R.queue.length, title: R.win ? R.B.name + ' is defeated!' : R.B.name + ' wins this round', text: R.win ? 'Boss beaten this week.' : 'Get 6 right before you run out of hearts.', again: R.win ? '' : 'Try again' }); }; })();
  preResults = function () { st.screen = 'results'; st.mode = null; var H = (S.preHist || []).slice(-1)[0]; if (!H) return; var ids = Object.keys(H.st), c = function (k) { return ids.filter(function (i) { return H.st[i] === k; }).length; }, nx = preNextTopic();
    result('pre', { good: true, big: '', title: 'Your path is ready', text: 'Know it ' + c('k') + ' · Almost ' + c('a') + ' · Start here ' + c('s'), k: c('k'), a: c('a'), s: c('s'), topic: nx ? nx.topic : '', again: nx ? 'Start: ' + nx.nm : '', rows: ids.map(function (id) { return { id: id, name: tname(id), ok: H.st[id] === 'k', text: { k: 'Know it', a: 'Almost', s: 'Start here' }[H.st[id]] }; }) }); };

  var A = {
    view: view,
    /* start something */
    go: function (mode, arg, arg2) {
      res = null; fresh(); st.mode = null; st.screen = 'home'; st.p = null; st.justMastered = null; st.focusBack = null; st.sess = { c: 0, t: 0, streak: 0, rp: 0 };
      if (mode === 'practice') { var u = arg === 'mix' ? U(arg2) : unitOfTopic(arg); st.unit = u.n; st.topic = arg; if (arg !== 'mix') S.last = { unit: u.n, topic: arg }; save(); st.screen = 'practice'; newProblem(); }
      else if (mode === 'lesson') { st.unit = unitOfTopic(arg).n; startLesson(arg); }
      else if (mode === 'test') { st.unit = +arg; startTest(); } else if (mode === 'ftest') S8.start(arg);
      else if (mode === 'warm') startWarm(); else if (mode === 'review') startReview(); else if (mode === 'mist') startMist(); else if (mode === 'mystery') mysteryStart();
      else if (mode === 'boss') startQR('boss');
      else if (mode === 't10') t10Start(); else if (mode === 't10more') t10Start(true); else if (mode === 'gap') gapStart(arg); else if (mode === 'gapfix') gapFix(); else if (mode === 'gapback') gapBack();
      else if (mode === 'rapid') { if (arg) st.unit = +arg; startRun('rapid', !arg); st.run.end = 0; }
      else if (mode === 'pre') { if (arg && !S.pre) { var L = JSON.parse(arg); preUnits = function () { return L; }; } preStart(); }
      return view(); },
    begin: function () { if (NAT._cd) { var d = NAT._cd; NAT._cd = null; fresh(); d(); } return view(); },   // after the 3-2-1
    answer: function (a, b) { if (st.done) return view(); if (typeof LN !== "undefined" && LN.on) LN.stop(); fb = null; document.getElementById('a1').value = a; document.getElementById('a2').value = b == null ? '' : b; if (st.mode === 'gap') return gapTake(capture(check)); if (st.mode === 'pre') { var k = S.pre && S.pre.n; preAnswer(null); if (S.pre === null || !S.pre || S.pre.n !== k) fresh(); } else check(); return view(); },
    /* line by line and the story coach */
    lnPick: function (i) { if (st.done || !LN.on) return view(); fb = null; LN.pick(i); return A._ln(); },
    lnCheck: function (t) { if (st.done || !LN.on) return view(); fb = null; LN.check(JSON.parse(t)); return A._ln(); },
    lnTap: function (n) { if (!st.done && LN.on) LN.tap(n); return view(); },
    lnFlip: function () { if (!st.done) { fb = null; LN.flip(); } return view(); },
    _ln: function () { if (LN.L.done) LN.finish(); else sfx(LN.L.mk === 'bad' ? 'bad' : 'tick'); return view(); },
    choose: function (i) { if (st.done) return view(); fb = null; st.typed = st.p && st.p.whys ? st.p.choices[i] : null; if (st.mode === 'gap') return gapTake(st.p.choices[i] === st.p.a); if (st.mode === 'pre') { preAnswer({ dataset: { choice: String(i) } }); fresh(); } else grade(st.p.choices[i] === st.p.a, i); return view(); },
    hint: function () { if (!st.done) { st.hintLevel++; fb = null; } return view(); },
    multi: function (t) { if (st.done || !st.p || st.p.type !== 'multi') return view(); fb = null; S8.check(JSON.parse(t)); return view(); },
    drag: function (t) { if (st.done || !st.p || st.p.type !== 'drag') return view(); fb = null; DG.check(JSON.parse(t)); return view(); },
    skip: function () { if (st.mode === 'gap') { if (!st.done) { st.done = true; out.sounds.push('tick'); gapMark(false, true); fresh(); } return view(); } if (st.mode === 'pre' && !st.done) { st.done = true; preMark(S.pre, st.p.topic, false, true); save(); preAsk(); fresh(); } return view(); },
    timeUp: function () { if (st.mode === 'rapid') endRun(); else if (st.mode === 'boss' && !st.done) gradeQR(false, null, true); return view(); },
    next: function () { var m = MODE(); fresh(); if (P9.partNext()) return view();
      if (st.mode === 'lesson') { if (st.screen === 'lesson') { lessonTurn(); st.screen = 'practice'; } else lessonNext(); }
      else if (m === 'test') nextTest(); else if (m === 'warm') warmNext(); else if (m === 'mist') mistNext(); else if (m === 'boss') qrNext();
      else if (m === 'mystery') result('mystery', { good: mysteryState() === 'win', big: '', title: mysteryState() === 'win' ? 'Mystery solved' : 'Not this time', text: 'A new one shows up tomorrow.' });
      else newProblem(); return view(); },
    step: function (all) { st.lesson.shown = all ? exTotal(st.lesson.ex) : Math.min(exTotal(st.lesson.ex), st.lesson.shown + 1); return view(); },
    example: function () { var L = st.lesson; st.single = 1; L.ex = lessonExample(L.id); st.single = 0; L.shown = 0; L.n = (L.n || 0) + 1; L.mv = MV.build(L.id, L.ex, L.n); return view(); },
    calc: function (t, ans) { var c = P9.calc(t, +ans || 0); return JSON.stringify({ text: c.text, v: c.v == null ? null : String(c.v), err: c.err || '' }); },
    leave: function () { S.gapC = null; if (st.mode === 'lesson') S.gapFix = null; res = null; fb = null; if (st.mode === 'rapid') { st.run = null; } st.mode = null; st.screen = 'home'; st.p = null; S8.settle(); save(); return pack({ screen: 'none' }); },
    word: function (w) { var k = String(w).toLowerCase(), g = GLOSS[k] || GLOSS[k.replace(/s$/, '')] || GLOSS[k.replace(/es$/, '')], e = GLOSS_ES[k] || GLOSS_ES[k.replace(/s$/, '')] || GLOSS_ES[k.replace(/es$/, '')]; return JSON.stringify({ def: strip(g || ''), es: e ? e[0] : '', esDef: e ? strip(e[1]) : '' }); },
    words: function () { return JSON.stringify(GKEYS); },

    /* the four formulas a grade 8 test hands out */
    forms: function () { return JSON.stringify(S8.forms().map(function (f) { return { name: f[0], text: f[1], pic: f[2] }; })); },
    home: function () { try { if (st.mode === null) S8.settle(); applyShields(); checkMissions(); } catch (e) {} var rp = rpNow(), r = rankInfo(rp), l = null, d = D(), w = weekNow(), se = seaNow(), lv = seaLevel(seaXP(se)), cs = curSeason();
      if (S.last && !topicMastered(S.last.topic)) l = S.last; var nx = null; if (!l) { var H = (S.preHist || []).length && preNextTopic(); if (H) l = { unit: H.unit, topic: H.topic }; else for (var i = 0; i < UNITS.length && !l; i++) if (unitOpen(UNITS[i].n)) for (var j = 0; j < UNITS[i].topics.length; j++) if (!topicMastered(UNITS[i].topics[j][0])) { l = { unit: UNITS[i].n, topic: UNITS[i].topics[j][0] }; break; } }
      return pack({ name: S.name || '', hello: greeting(), rp: rp, rank: S.master ? 'Master of 8th Grade' : r.full, img: rankImg(), lo: r.lo, hi: r.hi || rp, nextRank: r.next || '', title: strip(lookItem('title')[1]), stamp: S.look.stamp && S.look.stamp !== 'none' ? 'st_' + S.look.stamp : '', t10: (function () { var s = t10Now(); return { have: s ? s.res.length : 0, of: s ? s.q.length : T10_N, done: !!(s && s.done) }; })(), streak: dayStreak(), shields: S.shields || 0, warm: warmDone(), started: totalSolved() > 0,
        go: l ? { topic: l.topic, unit: l.unit, name: tname(l.topic), label: unitLabel(l.unit), first: totalSolved() === 0 } : null, pre: S.pre ? 1 : (S.preHist || []).length ? 0 : 2,
        missions: todaysMissions().map(function (m) { return { id: m.id, text: m.txt, have: Math.min(m.val(d), m.goal), of: m.goal }; }), weekly: { name: w.c.name, text: w.c.txt, have: w.v, of: w.c.goal },
        mistakes: mistTotal(), review: rvPool().due.length + rvPool().weak.length, canReview: rvPick().length > 0 && totalSolved() >= 10, mystery: mysteryState() || '', boss: { name: bossNow().name, color: bossNow().col, beat: !!S.bosses[bossNow().wk], unit: bossNow().unit },
        season: { name: se.name, color: SEA_COL[se.idx], level: lv, xp: seaXP(se) - seaNeed(lv), need: SEA_STEP }, pass: cs && seasonStateOf(cs) === 'active' ? { id: cs.id, name: cs.name, emoji: cs.emoji, have: Math.min(seasonTasks(cs.id), 15), of: 15 } : null, best: S.stats.rapidBest || 0, ftest: { ready: S8.ready(), sub: S8.sub(), going: S8.going(), last: S8.hist()[0] ? Math.round(100 * S8.hist()[0].r / S8.hist()[0].t) : -1 }, world: S.last && WorldArt.P[S.last.unit] ? S.last.unit : l && WorldArt.P[l.unit] ? l.unit : 1 }); },
    /* Worlds: every unit is a place. The website and the app draw the very same shapes (WorldArt) */
    worlds: function () { var F = { 1: 'Solving equations', 4: 'Linear equations' }; return JSON.stringify(Object.keys(WorldArt.P).map(function (n) { var p = WorldArt.P[n]; return { n: +n, name: p.name, long: F[n] || p.name, band: p.band, sky: p.sky, hill: p.hill }; }).concat(PageArt.P.map(function (p, k) { return { n: -1 - k, name: p.name, long: p.name, band: p.band, sky: p.sky, hill: p.hill }; }))); },     // below zero: Reading's book worlds
    scene: function (n, box, th) { n = +n; var A = n < 0 ? PageArt : WorldArt; if (n < 0) n = -1 - n; var b = JSON.parse(box), t = th ? JSON.parse(th) : null, old = A.P[n], s; if (!old) return '';
      if (t) { var m = function (a, c, k) { var h = function (x) { return [1, 3, 5].map(function (i) { return parseInt(x.substr(i, 2), 16); }); }; a = h(a); c = h(c); return '#' + a.map(function (v, i) { return ('0' + Math.round(v + (c[i] - v) * k).toString(16)).slice(-2); }).join(''); };
        A.P[n] = { name: old.name, band: old.band, sky: [0, .06, .13, .22, .36, .55, .78].map(function (k) { return m(t.bg, t.accent, k); }), hill: [m(t.bg, t.dark ? '#000000' : t.accent, t.dark ? .25 : .3), m(t.bg, t.dark ? '#000000' : t.ink, t.dark ? .5 : .08)], a: m(t.accent, t.dark ? '#ffffff' : '#000000', .25), b: t.dark ? '#ffffff' : t.ink }; }
      try { s = A.scene(n, b); } finally { A.P[n] = old; }
      if (t && !t.dark) s.list = s.list.filter(function (x) { return !(x[0] === 'c' && x[3] <= 2); }); if (t && t.photo) s.list = [];
      return JSON.stringify({ base: s.base, list: WorldArt.pack(s.list), atom: s.atom }); },
    map: function (w, h, rows) { var M = WorldArt.map(+w, +h, JSON.parse(rows)); return JSON.stringify({ base: M.base, list: WorldArt.pack(M.list), atom: M.atom }); },
    icons: function () { var o = {}; Object.keys(WorldArt.ICON).forEach(function (k) { o[k] = WorldArt.pack(WorldArt.icon(k, '@a', '@b')); }); return JSON.stringify(o); },
    units: function () { if (st.mode === null) S8.settle(); return JSON.stringify(UNITS.concat(H9.on() ? HONORS : []).map(function (u) { var t = S.tests[u.n], m = um(u.n); return { open: unitOpen(u.n), steps: u.n === 10 && !unitOpen(10) ? [{ text: 'Pass the Exponents test', done: unitPassed(8), unit: 8 }, { text: 'Master Square & cube roots', done: topicMastered('roots'), unit: 8 }] : null, n: u.n, label: unitLabel(u.n), name: u.name, color: m[0], glyph: m[1], mastered: u.topics.filter(function (x) { return topicMastered(x[0]); }).length, passed: !!(t && t.passed), perfect: !!(t && t.perfect), best: t ? Math.round((t.best || 0) * 100) : 0, ready: u.topics.every(function (x) { return topicMastered(x[0]); }) || !!(t && t.passed), testing: !!(S.testing && S.testing.unit === u.n), test: u.topics.length * TEST_PER_TOPIC, wait: !!(t && !t.passed && t.last === today()), flags: flaggedIn(u).length,
      topics: u.topics.map(function (x) { var id = x[0]; return { id: id, name: x[1], mastered: topicMastered(id), have: Math.min(goalRight(id), goalOf(id)[0]), need: goalOf(id)[0], flag: !!T(id).flag, right: T(id).c, lesson: !!S.lessons[id] }; }) }; })); },
    stats: function () { var days = S.days || {}, wk = [], now = new Date(); for (var i = 6; i >= 0; i--) { var d = new Date(now); d.setDate(d.getDate() - i); wk.push({ d: (uiEs() ? 'DLMMJVS' : 'SMTWTFS')[d.getDay()], n: days[dayKey(d)] || 0, today: i === 0 }); }
      var c = {}; Object.keys(days).forEach(function (k) { c[k] = days[k]; });
      return JSON.stringify({ right: totalSolved(), streak: dayStreak(), dayBest: S.stats.dayBest || dayStreak(), row: S.stats.streakBest || 0, mastered: UNITS.reduce(function (a, u) { return a + u.topics.filter(function (x) { return topicMastered(x[0]); }).length; }, 0), topics: UNITS.reduce(function (a, u) { return a + u.topics.length; }, 0), tests: unitsPassed(), units: UNITS.length, quick: S.stats.rapidBest || 0, mystery: S.mysteryWins || 0, week: wk, days: c }); },
    badges: function () { return JSON.stringify(BADGES.filter(function (b) { return S.badges[b[0]] || (!b[6] && !/tower|robot|ranked|reading|do-now|teacher|homework/i.test(b[1] + ' ' + b[2])); }).map(function (b) { var c = String(b[4] || ''); return { id: b[0], name: strip(b[1]), how: strip(b[2]), mark: strip(b[3]), color: /^#/.test(c) ? c : { champion: '#c455ff', diamond: '#3b82f6', emerald: '#10b981', platinum: '#22b8cf', gold: '#d69a0c', silver: '#8795a8', bronze: '#b06a34', copper: '#a8542b', flame: '#f08a24', accent: '#d7372b' }[(c.match(/--(?:r-)?(\w+)/) || [])[1]] || '#5b6b8c', on: !!S.badges[b[0]] }; })); },
    cats: function () { return JSON.stringify(CATS.map(function (c) { var L = list(c[0]).filter(function (i) { return i[0] !== 'none' && i[0] !== 'theme'; }), u = LOCKER[c[0]].items.find(function (i) { return i[0] === S.look[c[0]]; }), v = /^(hat|face|neck|fire|stamp|celeb)$/.test(c[0]) ? L.filter(unlocked).concat(u && unlocked(u) ? [u] : []).map(function (i) { return item(c[0], i).img; }).filter(Boolean).pop() || '' : ''; return { id: c[0], pic: v, name: c[1], sub: c[2], have: L.filter(unlocked).length, of: L.length, using: u ? strip(u[1]) : 'None' }; })); },
    items: function (cat) { return JSON.stringify(list(cat).map(function (i) { return item(cat, i); })); },
    equip: function (cat, id) { var it = LOCKER[cat].items.find(function (i) { return i[0] === id; }); if (it && unlocked(it)) { S.look[cat] = id; save(); } return A.look(); },
    look: function () { var g = function (c) { var k = S.look[c], it = LOCKER[c].items.find(function (i) { return i[0] === k; }); return it && unlocked(it) && k !== 'none' ? k : ''; }, a = LOCKER.accent.items.find(function (i) { return i[0] === S.look.accent; }), pk = SND_PACKS[g('sound') || 'classic'] || SND_PACKS.classic, h = g('hat');
      return JSON.stringify({ theme: usable('theme', LOCKER.theme.items.find(function (i) { return i[0] === (g('theme') || 'auto'); }) || ['auto', '', null]) ? g('theme') || 'auto' : 'auto', hat: h ? 'g_hat_' + h : '', face: g('face') ? 'g_face_' + g('face') : '', neck: g('neck') ? 'g_neck_' + g('neck') : '', fire: bare(g('fire')), color: g('atomc') ? 'g_atomc_' + g('atomc') : 'g_base_x', accent: a && a[0] !== 'theme' && unlocked(a) ? [a[3][0], a[4][0]] : [], celeb: EMOJI_CEL[g('celeb')] || '', stamp: g('stamp') ? 'st_' + g('stamp') : '', title: strip(lookItem('title')[1]), sound: { type: pk.type || 'sine', mul: pk.mul || 1, len: pk.len || 1, gap: pk.gap || 0, vol: pk.vol || 1 } }); },
    season: function () { var se = seaNow(), xp = seaXP(se), lv = seaLevel(xp), cs = curSeason(), P = SEASONS.map(function (s) { return { id: s.id, name: s.name, emoji: s.emoji, state: seasonStateOf(s), when: fmtRange(s), have: Math.min(15, seasonTasks(s.id)), items: s.items.filter(function (i) { return !i.secret && LOCKER[i.cat] && CATS.some(function (c) { return c[0] === i.cat; }); }).map(function (i) { return { need: i.need, name: strip(i.name), cat: (CATS.find(function (c) { return c[0] === i.cat; }) || [0, ''])[1], got: seasonTasks(s.id) >= i.need }; }) }; });
      return JSON.stringify({ name: se.name, color: SEA_COL[se.idx], level: lv, max: SEA_MAX, xp: xp - seaNeed(lv), need: SEA_STEP, ends: preDay(se.b), items: SEA_ITEMS.map(function (it) { var id = it.pre + (se.idx + 1), L = LOCKER[it.cat] && LOCKER[it.cat].items.find(function (x) { return x[0] === id; }); return { lvl: it.lvl, cat: it.cat, label: CAT_LABEL[it.cat] || it.cat, id: id, name: L ? strip(L[1]) : it.nm(se.idx), got: !!(L && unlocked(L)), img: ART[it.cat] ? (it.cat === 'fire' ? 'bo_' + id : it.cat === 'stamp' ? 'st_' + id : 'g_' + it.cat + '_' + id) : it.cat === 'theme' ? 'th_' + id : it.cat === 'celeb' ? (EMOJI_CEL[id] || '🎉') : '' }; }).filter(function (x) { return CATS.some(function (c) { return c[0] === x.cat; }); }), passes: P }); },
    settings: function () { return JSON.stringify({ name: S.name || '', spanish: esWant(), lang: uiEs() ? 'es' : 'en', honors: !!S.pref.honors, ramp: PREF('ramp', true), sound: S.pref.snd !== false, haptics: S.pref.hap !== false, simple: !!S.pref.simple, reminder: S.pref.rem || '' }); },
    set: function (k, v) { v = JSON.parse(v); if (k === 'name') S.name = String(v).slice(0, 30); else if (k === 'lang') { localStorage.setItem('atom:lang', v === 'es' ? 'es' : 'en'); S.pref.esq = v === 'es'; if (v === 'es') AtomUI.dates(); } else S.pref[{ honors: 'honors', spanish: 'esq', ramp: 'ramp', sound: 'snd', haptics: 'hap', simple: 'simple', reminder: 'rem' }[k]] = v; save(); return A.settings(); },
    exportAll: function () { save(); return JSON.stringify(S); },
    importAll: function (t) { try { t = String(t).trim(); if (t.indexOf('LPM1:') === 0) t = JSON.stringify(dec64(t)); var o = JSON.parse(t); if (typeof o === 'string') o = JSON.parse(o); if (o.math) o = typeof o.math === 'string' ? JSON.parse(o.math) : o.math; if (o.S) o = o.S; if (!o || !o.topics) return 'no'; o.teacher = false; localStorage.setItem(KEY, JSON.stringify(o)); return 'ok'; } catch (e) { return 'no'; } },
    peek: function () { return String(globalThis.__e); },
    preInfo: function () { return JSON.stringify(UNITS.map(function (u) { return { n: u.n, label: unitLabel(u.n), name: u.name }; })); }
  };
  if (uiEs()) AtomUI.dates();
  try { applyShields(); checkBadges(); } catch (e) {} out = { toasts: [], sounds: [], celeb: null };
  return A;
})();
