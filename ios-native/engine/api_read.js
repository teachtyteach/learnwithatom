/* What the native reading screens talk to. Lives inside Atom Reading's own code, so ranks, goals, seasons and rewards are the website's. */
globalThis.NATR = (function () {
  var out = { toasts: [], celeb: null }, books = [], opened = null;
  var PHOTO = { stem: 1, season: 1 }; if (__TN.auto) __TN.auto = "Worlds";
  toast = function (m) { out.toasts.push(String(m)); };
  toastQ = function (m) { m = String(m); if (/^Season reward|^Event reward|^New unlocks/.test(m) && /(bar|bars|bookmark|frame|cover|covers|bookplate|look|flair|ambience|card|backdrop|effect|icon)$/i.test(m)) return; if (/^Quest done/.test(m)) return; out.toasts.push(m); };
  toastLater = function (m) { toastQ(m); };
  var chime0 = chime;
  confetti = buzz = chime = sfx = play = pause = ambStart = ambStop = applyGear = renderBoxTile = renderQuestRow = renderShowcase = function () {};
  showCeremony = function (r) { var ul = []; for (var l = Math.max(0, r.i - 4); l <= r.i; l++) ul.push.apply(ul, unlockList(l)); out.celeb = { rank: r.name, img: rimg(r.i), old: rimg(Math.max(0, r.i - 1)), big: Math.floor(rankFam(r.i) / 2), prizes: prizes2(r.i), tier: true, unlocks: ul.slice(0, 6) }; };
  dbPut = async function (rec) { books.push(rec); return true; }; dbGet = async function () { return null; }; dbDel = async function () {};
  if (settings.mode !== "student") { settings.mode = "student"; settings.viewStudent = false; saveSettings(); }
  if (PHOTO[settings.theme]) { settings.theme = "auto"; saveSettings(); }
  var ONLY = { theme: 1, ghat: 1, gface: 1, gneck: 1, fire: 1, atomc: 1, title: 1, nflair: 1, stamp: 1, accent: 1, font: 1, pivot: 1, wfx: 1, greet: 1, conf: 1, chime: 1 }, FEW = {};
  Object.keys(UNLOCK).forEach(function (k) { if (ONLY[k]) FEW[k] = UNLOCK[k]; });
  var ul0 = unlockList; unlockList = function (f) { var X = XCATS.slice(), I = UNLOCK.icon; XCATS.splice.apply(XCATS, [0, X.length].concat(X.filter(function (c) { return ONLY[c.k]; }))); UNLOCK.icon = {}; try { return ul0(f); } finally { XCATS.splice.apply(XCATS, [0, XCATS.length].concat(X)); UNLOCK.icon = I; } };
  /* three reading missions a day */
  var words = function () { return metrics().w; };
  questDay = function () {
    var k = todayKey(), q = store.get("pace:q", null);
    if (!q || q.d !== k || !q.nat) {
      var h = parseInt(hash("q" + k), 36) || 7, pick = [];
      [["min10", "w1500", "goal", "min20"], ["define", "hear", "bm", "run3", "recap"], ["two", "chap", "newb", "run3", "w3000"]].forEach(function (g) { var o = g.filter(function (id) { return pick.indexOf(id) < 0; }); pick.push(o[h % o.length]); h = Math.floor(h / 7) + 3; });
      q = { d: k, ids: pick, c: q && q.d === k ? q.c : {}, done: {}, nat: 1 }; store.set("pace:q", q);
    }
    return q;
  };
  questCheck = function (announce) {
    var q = questDay(), got = 0;
    q.ids.forEach(function (id) { var Q = QUESTS[id]; if (!Q || q.done[id] || Q.get(q) < Q.need) return; q.done[id] = Date.now(); got += Q_REWARD; if (announce) toastQ("Mission done: " + Q.txt); });
    if (!q.all && q.ids.every(function (id) { return q.done[id]; })) {
      q.all = 1; got += Q_ALL; if (announce) toastQ("All 3 missions done!");
      var b = store.get("pace:nbox", { run: 0, last: "" }), y = new Date(); y.setDate(y.getDate() - 1);
      if (b.last !== q.d) { b.run = b.last === todayKey(y) ? b.run + 1 : 1; b.last = q.d; if (b.run % 5 === 0) { AtomLocker.addBoxes(1); toastQ("Mystery box earned! Open it in Rewards."); } store.set("pace:nbox", b); }
    }
    store.set("pace:q", q);
    if (got) { var se = seasonNow(), qb = store.get("pace:qb", {}); qb[se.n] = (qb[se.n] || 0) + got; store.set("pace:qb", qb); seasonSync(!announce); }
  };
  function boxRun() { var b = store.get("pace:nbox", { run: 0, last: "" }), y = new Date(); y.setDate(y.getDate() - 1); return b.last === todayKey() || b.last === todayKey(y) ? b.run % 5 : 0; }

  function rimg(i) { var f = rankFam(i); return "rk_" + f + "_" + (f >= RANKS.length - 1 ? "I" : ROMAN[4 - i % 5]); }
  function art(k, id) { if (!id) return ""; if (k === "fire") return "bo_" + String(id).replace(/^[mr]_/, ""); var b = k === "stamp" ? "st_" : "g_" + { ghat: "hat", gface: "face", gneck: "neck", atomc: "atomc" }[k] + "_"; return /^m_/.test(id) ? b + id.slice(2) : b + "r_" + id; }
  /* what a new rank opened, best things first, with a picture, so it can be put on right there */
  function prizes2(i) { var ord = ["fire", "ghat", "gface", "gneck", "theme", "atomc", "stamp", "conf", "nflair", "wfx", "accent", "pivot", "font", "chime", "title", "greet"], P = []; for (var l = Math.max(0, i - 4); l <= i; l++) CATS.forEach(function (c) { var U = UNLOCK[c[0]] || {}; opts(c[0]).forEach(function (o) { if (o[0] && U[o[0]] === l && !isLocked(c[0], o[0])) { var v = item(c[0], o); P.push({ cat: OUT[c[0]] || c[0], k: c[0], id: v.id, name: v.name, img: v.img, c: v.c }); } }); }); return P.sort(function (a, b) { return ord.indexOf(a.k) - ord.indexOf(b.k); }); }
  function flush() { try { __runSoon(); } catch (e) {} if (badgeBatch.length) { var a = badgeBatch.splice(0); a.forEach(function (n) { out.toasts.push("Badge earned: " + n); }); } }
  function pack(v) { flush(); v.toasts = out.toasts.filter(function (t, i, a) { return a.indexOf(t) === i; }); v.celeb = out.celeb; out = { toasts: [], celeb: null }; return JSON.stringify(v); }
  function tidy(m) { return String(m).replace(/ to unlock this\b.*$/, "").replace(/\. Keep reading!$/, "").replace(/ rank$/, ""); }

  /* ---- books ---- */
  function info(m) { var p = bookPct(m); return { id: m.id, title: m.title, author: m.author || "", pct: m.done && !p.left ? 100 : p.pct, pos: p.pos, total: p.total, mins: Math.max(p.left ? 1 : 0, Math.round(p.left / wpm * PACE)), state: shelfState(m), color: m.k == null ? parseInt(hash(m.title), 36) % 6 : m.k % 6, cover: !!m.hascover, goal: m.goal || "" }; }
  function cur1() { return libSorted()[0]; }
  function readerState() {
    var k = chapterIndexAt(cur), ce = chapters.length ? (chapters[k + 1] ? chapters[k + 1].start : tokens.length) : tokens.length;
    return { pos: cur, words: sessionWords, day: dayW(todayKey()), goal: goalTarget(), chapter: chapters.length > 1 ? k : -1, minsLeft: Math.round((tokens.length - cur) / wpm * PACE), chapterLeft: Math.round((ce - cur) / wpm * PACE), wpm: wpm, cap: speedCap() };
  }
  function days(n) { var o = [], now = new Date(); for (var i = n - 1; i >= 0; i--) { var d = new Date(now); d.setDate(d.getDate() - i); o.push(d); } return o; }

  /* ---- rewards ---- */
  var CATS = [["theme", "Themes", "Colors and scenes for the whole app"], ["ghat", "Hats", "For Atom"], ["gface", "Glasses", "For Atom"], ["gneck", "Neckwear", "For Atom"], ["fire", "Boosters", "Change his fire"], ["atomc", "Atom colors", "Paint jobs and glows"], ["title", "Titles", "Shown under your name"], ["nflair", "Name styles", "Color for your name"], ["stamp", "Stamps", "A pin next to your name"], ["accent", "Accent colors", "Buttons and highlights"], ["font", "Reading fonts", "How the words look"], ["pivot", "Focus letter", "The letter your eye lands on"], ["wfx", "Word effects", "While you read"], ["conf", "Confetti", "When you finish or rank up"], ["chime", "Win sounds", "When you finish or rank up"], ["greet", "Greetings", "How Atom says hi"]];
  var OUT = { ghat: "hat", gface: "face", gneck: "neck" }, IN = { hat: "ghat", face: "gface", neck: "gneck" };
  var FONTN = { serif: "Serif", sans: "Sans", mono: "Mono", typewriter: "Typewriter", book: "Book", rounded: "Rounded", slab: "Slab", lexend: "Lexend", dyslexic: "OpenDyslexic" };
  var KEY = { pivot: "pivotColor" };
  /* confetti: one picture and its colors. chime: the notes the website plays, written down instead of played. */
  var GLYPH = { stars: "⭐️", leaves: "🍃", hearts: "❤️", sparks: "✨", atoms: "⚛️", pumpkin: "🎃", boo: "👻", flakes: "❄️", petals: "🌸", fireworks: "🎆", suns: "☀️", seeds: "🌱", embers: "🔥", pixels: "🟪", bubbles: "🫧", scA0: "🍁", scA1: "💫", scA2: "♠️", scA3: "🪙", scB0: "🪶", scB1: "🚀", scB2: "🎩", scB3: "💎", kcopper: "🪙", nuggets: "🪙", kbronze: "🥉", ksilver: "✨", glass: "💠", kgold: "⭐️", pollen: "🌼", kplat: "💿", glints: "✨", kemer: "💚", shards: "🧊", kdiam: "💎", kchamp: "🏆",
    m_confetti: "", m_bubbles: "🫧", m_stars: "⭐️", m_sparks: "✨", m_gold: "🪙", m_powers: "x²", m_pi: "π", m_prism: "🔷", m_rockets: "🚀", m_fire: "🎆", m_bolts: "⚡️", m_digits: "7", m_robots: "🤖", m_stars2: "🌟", m_halloween_m2: "🦇", m_halloween_s5: "👻", m_thanksgiving_m2: "🍂", m_thanksgiving_s5: "🦃", m_winter_m2: "❄️", m_winter_s5: "🎁", m_piday_m2: "🥧", m_piday_s5: "🫐", m_spring_m2: "🌸", m_spring_s5: "🦋", m_ev_patch: "🎃", m_ev_spooky: "👻", m_ev_snow: "❄️", m_ev_bloom: "🌷", m_ev_fresh: "🌿", m_ev_summer: "☀️", m_ev_piday: "🥧", m_cf_s1: "🌱", m_cf_s2: "🔥", m_cf_s3: "✨", m_cf_s4: "🪙", m_cf_g1: "🍂", m_cf_g2: "🔥", m_cf_g3: "🪄", m_cf_g4: "🏅", m_cf_w5: "🌻", m_cf_w11: "🎃", m_cf_w17: "❄️", m_cf_w23: "💖", m_cf_w29: "🥧", m_cf_w35: "😎" };
  function notes(id) {
    if (!id) return []; var L = [], keep = actx, ctx = { currentTime: 0, state: "running", sampleRate: 44100, resume: function () {}, destination: {} };
    function param(v, put) { return { get value() { return v; }, set value(x) { v = x; put(x, 0); }, setValueAtTime: function (x, t) { v = x; put(x, t); }, linearRampToValueAtTime: function (x, t) { put(x, t); }, exponentialRampToValueAtTime: function (x, t) { put(x, t); }, setTargetAtTime: function (x, t) { put(x, t); }, cancelScheduledValues: function () {} }; }
    function join(a, b) { a.to = b; if (a.osc && b && b.gain) a.osc.g = b.peak; return b; }
    ctx.createGain = function () { var n = { peak: { v: 0 } }; n.gain = param(1, function (x) { n.peak.v = Math.max(n.peak.v, x); }); n.connect = function (b) { return join(n, b); }; return n; };
    ctx.createOscillator = function () { var o = { type: "sine", f: 440, f2: 0, t: 0, d: .2, g: null }, n = { osc: o }; Object.defineProperty(n, "type", { set: function (x) { o.type = x; }, get: function () { return o.type; } });
      var first = true; n.frequency = param(440, function (x) { if (first) { o.f = x; first = false; } else if (x !== o.f) o.f2 = x; }); n.detune = param(0, function () {}); n.connect = function (b) { return join(n, b); }; n.start = function (t) { o.t = t || 0; L.push(o); }; n.stop = function (t) { o.d = Math.max(.03, t - o.t); }; return n; };
    ctx.createBiquadFilter = function () { var n = { frequency: param(1, function () {}), Q: param(1, function () {}), gain: null }; n.connect = function (b) { return b; }; return n; };
    ctx.createBuffer = function (c, len) { return { getChannelData: function () { return new Float32Array(Math.min(len, 10)); } }; }; ctx.createBufferSource = function () { return { connect: function (b) { return b; }, start: function () {}, stop: function () {}, playbackRate: param(1, function () {}) }; };
    try { actx = ctx; chime0(id); } catch (e) {} actx = keep;
    return L.slice(0, 40).map(function (o) { return [Math.round(o.f * 10) / 10, Math.round(o.f2 * 10) / 10, Math.round(o.t * 1000) / 1000, Math.round(o.d * 1000) / 1000, { sine: 0, triangle: 1, square: 2, sawtooth: 3 }[o.type] || 0, Math.round(Math.min(.4, o.g ? o.g.v : .1) * 1000) / 1000]; });
  }
  function hexes(s) { return (String(s || "").match(/#[0-9a-f]{6}\b|#[0-9a-f]{3}\b/gi) || []).slice(0, 6); }
  function nf(id) { var g = hexes(SP_GRAD[id]); return g.length > 1 ? g : (__NF[id] || []); }
  function opts(k) {
    if (k === "theme") return Object.keys(__TN).filter(function (t) { return !PHOTO[t]; }).map(function (t) { return [t, __TN[t], __TG[t]]; });
    if (k === "accent") return [["default", "Theme color"]].concat(Object.keys(ACCENTS).map(function (a) { return [a, a.replace(/^m_/, "").replace(/_.*$/, "").replace(/^./, function (c) { return c.toUpperCase(); })]; }));
    if (k === "font") return FONTS.map(function (f) { return [f, FONTN[f] || f]; });
    if (k === "pivot") return [["accent", "Match theme"]].concat(Object.keys(PIVOTCOL).map(function (p) { return [p, cap1(p)]; }));
    var c = XCATS.find(function (c) { return c.k === k; }), L = c ? c.opts.slice() : [];
    if (k === "nflair") L = L.filter(function (o) { return nf(o[0]).length > 1; });
    return [["", "None"]].concat(L);
  }
  function using(k) { var v = k === "theme" ? settings.theme : k === "accent" ? settings.accent : k === "font" ? settings.font : k === "pivot" ? settings.pivotColor || "accent" : xGet(k); if (k === "accent" && !v) v = "default"; return isLocked(k, v) ? "" : v || ""; }
  function from(k, id) { return /^m_|^bx_|^th_s/.test(id) || (k === "theme" && __TG[id] === "From Atom Math"); }
  function item(k, o) {
    var id = o[0], m = id ? lockMsg(k, id) : "", f = needFam(k, id), sp = EXTRA_SPECIAL[k] && EXTRA_SPECIAL[k][id], v = { id: id || "none", name: k === "title" && id && TITLE_TIERS[id] && !m ? titleName(id) : o[1], on: !m, use: using(k) === id, need: m ? (/Atom Math/.test(m) ? "Earn it in Math" : tidy(m)) : "", have: -1, of: 0, img: "", c: [], group: o[2] || "" };
    if (m && f && !sp && f > lvlNow()) { v.have = Math.round(words()); v.of = LEVELS[f][0]; v.need = "Reach " + LEVELS[f][1]; }
    if (id && (OUT[k] || k === "atomc" || k === "stamp" || k === "fire")) v.img = art(k, id); if (k === "fire" && !id) { v.img = "bo_classic"; v.name = "Classic fire"; }
    if (k === "accent" && ACCENTS[id]) v.c = ACCENTS[id]; if (k === "nflair") v.c = nf(id); if (k === "pivot") v.c = PIVOTCOL[id] ? [PIVOTCOL[id]] : [];
    if (k === "conf") v.img = id ? GLYPH[id] || "🎊" : "";
    if (k === "greet" && GREET[id]) v.need = v.on ? GREET[id][0][1] + ", " + GREET[id][1] : v.need;
    return v;
  }
  function shown(k) { var secret = {}; return opts(k).filter(function (o) { if (!o[0]) return true; return !(/secret/i.test(lockMsg(k, o[0])) && isLocked(k, o[0])); }); }
  function greeting() { var h = new Date().getHours(), gi = h < 5 ? 0 : h < 12 ? 1 : h < 17 ? 2 : 3, x = GREET[xGet("greet")]; return x ? x[0][gi] : ["Up late", "Good morning", "Good afternoon", "Good evening"][gi]; }
  function sync() { try { __runJobs(); __runSoon(); } catch (e) {} }

  var A = {
    /* a new day, or coming back from Math */
    wake: function () { memoClear(); lvlCache = null; try { afterStats(); applyCap(); } catch (e) {} sync(); flush(); out.toasts = out.toasts.filter(function (t) { return !/restored/i.test(t); }); return ""; },
    home: function () {
      var w = words(), r = rankInfo(w), se = seasonNow(), sw = seasonWords(se), sr = seasonRank(sw), q = questDay(), wk = curWeek(), ev = activeEvent(), c = cur1(), si = streakInfo();
      return pack({ name: String(settings.name || "").trim().split(/\s+/)[0] || "", hello: greeting(), rank: r.name, img: rimg(r.i), lo: LEVELS[r.i][0], hi: LEVELS[r.i + 1] ? LEVELS[r.i + 1][0] : w, words: w, nextRank: r.next, title: xGet("title") ? titleName(xGet("title")) : "", stamp: art("stamp", xGet("stamp")), streak: si.cur, day: dayW(todayKey()), goal: goalTarget(), book: c ? info(c) : null, recent: libSorted().slice(1, 5).map(info), count: lib.length,
        missions: q.ids.map(function (id) { var Q = QUESTS[id]; return { id: id, text: Q.txt, have: q.done[id] ? Q.need : Math.min(Q.need, Math.round(Q.get(q))), of: Q.need }; }), weekly: { name: wk.c.name, text: wk.c.desc, have: Math.min(wk.c.goal, Math.round(wk.v)), of: wk.c.goal },
        season: { name: se.name, color: SEASON_COL[se.idx], level: sr.i, xp: sr.pct, need: 100 }, boxes: AtomLocker.boxes(), boxDays: 5 - boxRun(),
        event: ev ? { name: ev.e.name, color: ev.e.col, have: Math.min(ev.e.goal, evWords(ev.a, ev.b)), of: ev.e.goal, left: Math.round((keyToDate(ev.b) - keyToDate(evToday())) / 864e5) } : null });
    },
    books: function () { return JSON.stringify(libSorted().map(info)); },
    /* title, author, cover number, [{title,text}] -> tokens; the app keeps the text in its own file */
    add: function (title, author, k, json, hasCover, libId) {
      var chs = JSON.parse(json), bk = chs.length === 1 && !chs[0].title ? bookFromText(String(chs[0].text || "")) : bookFromSegs(chs.map(function (x) { return { title: x.title || "", text: x.text || "", loose: !!x.loose }; })), o = bk.tokens, c = bk.chapters;
      if (!o.length) return "{}"; o[o.length - 1].end = true;
      title = String(title || "My text").trim().slice(0, 120) || "My text";
      var id = hash(title + "|" + o.length + "|" + o.slice(0, 60).map(function (t) { return t.w; }).join(" ")), m = lib.find(function (x) { return x.id === id; });
      if (!m) { m = { id: id, title: title, added: Date.now(), opened: 0 }; lib.push(m); }
      m.title = title; m.total = o.length; m.nch = c.length; if (bk.start) m.start = bk.start; else delete m.start; if (author) m.author = author; if (k >= 0) m.k = k; if (hasCover) m.hascover = 1; saveLib();
      if (libId) { var g = store.get("pace:cl", {}); g[libId] = id; store.set("pace:cl", g); }
      return JSON.stringify({ id: id, title: title, text: tokText(o), chapters: c, total: o.length });
    },
    have: function () { return JSON.stringify(store.get("pace:cl", {})); },
    remove: function (id) { lib = lib.filter(function (x) { return x.id !== id; }); saveLib(); ["pos", "bm", "rd", "jr"].forEach(function (k) { store.del("pace:" + k + ":" + id); }); delete stats.books[id]; store.set("pace:stats", stats); return "ok"; },
    rename: function (id, t) { var m = lib.find(function (x) { return x.id === id; }); if (m && String(t).trim()) { m.title = String(t).trim().slice(0, 120); saveLib(); } return "ok"; },
    open: function (id, text, chs) {
      var m = lib.find(function (x) { return x.id === id; }); if (!m) return "{}";
      if (!m.opened && !store.get("pace:pos:" + id, 0)) questBump("newb");
      tokens = tokensFromText(text); chapters = JSON.parse(chs || "[]"); bookId = id; docKey = "pace:pos:" + id;
      cur = Math.max(0, Math.min(store.get(docKey, m.start || 0), tokens.length - 1)); bms = store.get("pace:bm:" + id, []);
      readRanges = store.get("pace:rd:" + id, null); if (!Array.isArray(readRanges)) readRanges = cur > (m.start || 0) ? [[m.start || 0, cur - 1]] : [];
      shownWords = sessionWords = playedMs = wordsSince = sessBacks = coachMark = 0; m.opened = Date.now(); saveLib();
      return pack(Object.assign(readerState(), { id: id, title: m.title, total: tokens.length, start: m.start || 0, marks: bms.map(function (b) { return b.i; }), chapters: chapters.map(function (c, i) { return { i: i, title: c.title, start: c.start, mins: Math.round(((chapters[i + 1] ? chapters[i + 1].start : tokens.length) - c.start) / wpm * PACE) }; }) }));
    },
    /* words a...b were just shown, over ms of reading; run = ms since play was tapped */
    read: function (a, b, ms, run) {
      if (!bookId || b < a) return "{}"; a = Math.max(0, a | 0); b = Math.min(tokens.length - 1, b | 0);
      var nw = newWordsIn(a, b), k0 = chapterIndexAt(a), v = { recap: null, finished: null }; markRead(a, b); shownWords += b - a + 1; sessionWords += nw; playedMs += ms; playing = false;
      cur = Math.min(tokens.length - 1, b + 1); questMax("run", run || 0); commitStats(Math.min(ms, 600000), nw); save();
      var end = b >= tokens.length - 1, k1 = chapterIndexAt(cur), ask = null;
      if (chapters.length > 1 && (k1 > k0 || end)) { questBump("chap"); var cs = chapters[k0].start, ce = chapters[k0 + 1] ? chapters[k0 + 1].start : tokens.length; if (ce - cs >= 200 && readFrac(cs, ce) >= .6 && !BK_INTRO.test(chapters[k0].title)) ask = chapters[k0].title; }
      if (end) { questBump("chap"); var was = (curMeta() || {}).done; finishBook(); var m = curMeta(); if (m && m.done && !was) { var bk = stats.books[m.id] || {}, ks = Object.keys(bk).sort(); v.finished = { title: m.title, words: ks.reduce(function (s, k) { return s + bk[k]; }, 0), days: ks.length ? Math.max(1, Math.round((keyToDate(todayKey()) - keyToDate(ks[0])) / 864e5) + 1) : 1, books: stats.finished || 1, wpm: playedMs > 10000 ? Math.round(shownWords / (playedMs / 60000)) : 0 }; ask = m.title; } else v.ended = true; }
      if (ask !== null && recapOn()) v.recap = { chapter: ask, ask: RECAP_P[(journal(bookId).length + (parseInt(hash(bookId), 36) || 0)) % RECAP_P.length] };
      return pack(Object.assign(readerState(), v));
    },
    seek: function (i, back) { if (!bookId) return "{}"; cur = Math.max(0, Math.min(tokens.length - 1, i | 0)); if (back) sessBacks++; save(); return pack(readerState()); },
    /* after a pause: maybe a new speed to try */
    rest: function () { prCheck(); var w = shownWords - coachMark, v = readerState(); v.tryWpm = 0; if (settings.coach && w >= 200) { var per = sessBacks / (w / 100); coachMark = shownWords; sessBacks = 0; if (per <= .6 && wpm < speedCap()) v.tryWpm = wpm + 25; else if (per >= 3 && wpm > 50) v.tryWpm = wpm - 25; } return pack(v); },
    speed: function (n) { setWpm(+n); return pack(readerState()); },
    mark: function (i) { var h = bms.findIndex(function (b) { return Math.abs(b.i - i) <= 10; }); if (h >= 0) bms.splice(h, 1); else { bms.push({ i: i, t: Date.now(), s: snippet(i) }); bms.sort(function (a, b) { return a.i - b.i; }); questBump("bm"); } store.set("pace:bm:" + bookId, bms); return pack(Object.assign(readerState(), { marks: bms.map(function (b) { return b.i; }) })); },
    did: function (k) { questBump(k); return pack({}); },
    recap: function (ch, q, t) { t = String(t).trim(); if (t.length < 8) return "short"; var a = journal(bookId); a.push({ c: ch, p: q, t: t.slice(0, 400), d: todayKey() }); store.set(jKey(bookId), a); var d = store.get("pace:jd", {}); d[todayKey()] = (d[todayKey()] || 0) + 1; store.set("pace:jd", d); checkBadges(); questBump("recap"); return pack({}); },
    journal: function () { return JSON.stringify(lib.filter(function (m) { return journal(m.id).length; }).map(function (m) { return { id: m.id, title: m.title, notes: journal(m.id).map(function (j, i) { return { id: i, chapter: j.c || "", ask: j.p, text: j.t, day: keyToDate(j.d).toLocaleDateString("en-US", { month: "short", day: "numeric" }) }; }) }; })); },
    close: function () { if (bookId) { save(); prCheck(); } bookId = ""; docKey = ""; tokens = []; chapters = []; sync(); return pack({}); },
    /* ---- the break room: word games, quiet scenes, Wrapped ---- */
    fun: function () {
      var l = lvlNow(), d = dayW(todayKey()), g = goalTarget(), best = store.get("pace:arc", {}) || {}, last = "", lk = "";
      Object.keys(stats.books).forEach(function (id) { var ks = Object.keys(stats.books[id]).sort(), k = ks[ks.length - 1] || ""; if (k >= lk && lib.some(function (m) { return m.id === id; })) { lk = k; last = id; } });
      return JSON.stringify({ day: d, goal: g, book: last || (cur1() || {}).id || "", need: l >= FUN_LVL.arcade ? "" : LEVELS[FUN_LVL.arcade][1], wrapNeed: l >= FUN_LVL.wrapped ? "" : LEVELS[FUN_LVL.wrapped][1],
        games: ARC_GAMES.map(function (x) { return { id: x[0], name: x[1], sub: x[2], need: l >= x[3] ? "" : LEVELS[x[3]][1], best: best[x[0]] || 0, of: x[0] === "scramble" ? 5 : 8 }; }),
        calm: CALM.map(function (x) { return { id: x[0], name: x[1], need: l >= x[2] ? "" : LEVELS[x[2]][1] }; }) });
    },
    /* one game: clue, word, and what is on the buttons. text = a piece of the book being read */
    arcade: function (kind, text) {
      if (!DICT) return "[]"; var out = {}, n = 0, ok = function (w) { return /^[a-z]{5,8}$/.test(w) && !BADW.test(w) && DICT.d[w] && DICT.d[w][0] && DICT.d[w][0][1] && !BADW.test(DICT.d[w][0][1]) && DICT.d[w][0][1].length < 120 && DICT.d[w][0][1].toLowerCase().indexOf(w.slice(0, 5)) < 0; };
      (String(text || "").match(/[A-Za-z]+/g) || []).forEach(function (w) { if (w === w.toLowerCase() && !out[w] && ok(w)) { out[w] = 1; n++; } });
      if (n < 30) { var all = Object.keys(DICT.d), at = Math.floor(Math.random() * all.length); for (var i = 0; i < all.length && n < 300; i++) { var w = all[(at + i * 37) % all.length]; if (!out[w] && ok(w)) { out[w] = 1; n++; } } }
      var pool = shuf(Object.keys(out)), rounds = kind === "scramble" ? 5 : 8;
      return JSON.stringify(pool.slice(0, rounds).map(function (w) {
        var r = { word: w, clue: DICT.d[w][0][1], tiles: [], gap: -1 };
        if (kind === "scramble") { do { r.tiles = shuf(w.split("")); } while (r.tiles.join("") === w); }
        else if (kind === "missing") { r.gap = 1 + Math.floor(Math.random() * (w.length - 2)); var ch = w[r.gap], fits = function (x) { return !!DICT.d[w.slice(0, r.gap) + x + w.slice(r.gap + 1)]; }; r.tiles = shuf([ch].concat(shuf("abcdefghijklmnopqrstuvwxyz".split("").filter(function (x) { return x !== ch && w.indexOf(x) < 0 && !fits(x); })).slice(0, 3))); }
        else r.tiles = shuf([w].concat(shuf(pool.filter(function (x) { return x !== w; })).slice(0, 3)));
        return r;
      }));
    },
    played: function (kind, score) { var b = store.get("pace:arc", {}) || {}; if (score > (b[kind] || 0)) { b[kind] = score; store.set("pace:arc", b); } questBump("arc"); return pack({}); },
    wrapped: function (per) {
      var d = wrapData(per), s = wrapSlides(d); return JSON.stringify({ empty: !d.w, slides: s.map(function (x) { return { top: x[0], big: x[1], sub: x[2] }; }), color: SEASON_COL[d.se.idx], when: per === "all" ? "All time" : "Season " + d.se.n + ": " + d.se.name, name: settings.name ? settings.name + "’s reading" : "My reading", words: fmt(d.w), time: hm(d.ms), days: String(d.days), run: String(d.longest), book: d.top ? d.top.t : "" });
    },
    dict: function (t) { DICT = JSON.parse(t); return "ok"; },
    define: function (w) { var r = DICT ? dictFind(w) : null; questBump("define"); var sh = String(w).replace(/^[^\p{L}]+|[^\p{L}]+$/gu, "") || String(w); return pack({ word: sh, base: r && r.defs && r.base !== r.word ? r.base : "", defs: r && r.defs ? r.defs.slice(0, 6).map(function (d) { return { kind: ({ n: "noun", v: "verb", adj: "adjective", adv: "adverb", prep: "preposition", pron: "pronoun", conj: "conjunction", art: "article" })[d[0]] || d[0], text: d[1] }; }) : [] }); },

    stats: function () {
      var m = metrics(), si = streakInfo(), pr = store.get("pace:pr", {}) || {}, o = {}; Object.keys(stats.days).forEach(function (k) { var p = k.split("-").map(Number); o[p[0] + "-" + p[1] + "-" + p[2]] = Math.round(stats.days[k].w); });
      return JSON.stringify({ words: m.w, minutes: Math.round(m.ms / 60000), streak: si.cur, longest: si.longest, books: m.books, wpm: wpmOf(m.w, m.ms) || 0, best: m.best, sitting: pr.sess || 0, longestMin: pr.long || 0, fastest: pr.wpm || 0, goal: goalTarget(), week: days(7).map(function (d, i) { return { d: (localStorage.getItem("atom:lang") === "es" ? "DLMMJVS" : "SMTWTFS")[d.getDay()], n: Math.round(dayW(todayKey(d))), today: i === 6 }; }), days: o });
    },
    badges: function () {
      var got = store.get("pace:badges", {}), sec = store.get("pace:sec", {}), L = BADGES.map(function (b) { var g = b.goal >= 1e6 ? b.goal / 1e6 + "M" : b.goal >= 1000 ? b.goal / 1000 + "k" : String(b.goal); return { id: b.id, name: b.name, how: b.desc, mark: /^str|days/.test(b.id + (b.unit || "")) ? g + "d" : /^hour/.test(b.id) ? g + "h" : g, color: /^str|steady|journal/.test(b.id) ? "#f08a24" : /^book/.test(b.id) ? "#2f8cf5" : /^hour/.test(b.id) ? "#7c4fe0" : "#1f8a4c", on: !!got[b.id] }; });
      EVENTS.forEach(function (e) { L.push({ id: "ev_" + e.id, name: e.name, how: "Read " + fmt(e.goal) + " words during the event", mark: "★", color: e.col, on: evHas(e.id) }); });
      Object.keys(store.get("pace:wk", {})).sort().reverse().slice(0, 12).forEach(function (k) { var c = WEEKLY.find(function (x) { return x.id === store.get("pace:wk", {})[k].id; }) || WEEKLY[0]; L.push({ id: "wk_" + k, name: c.name, how: "Weekly challenge, " + keyToDate(k).toLocaleDateString("en-US", { month: "short", day: "numeric" }), mark: "W", color: "#0f9aa8", on: true }); });
      SECRETS.forEach(function (s) { if (sec[s.id]) L.push({ id: "s_" + s.id, name: s.name, how: s.hint, mark: "?", color: "#d6327f", on: true }); });
      return JSON.stringify(L);
    },
    cats: function () { return JSON.stringify(CATS.map(function (c) { var L = shown(c[0]).filter(function (o) { return o[0] && o[0] !== "default" && o[0] !== "accent"; }), u = using(c[0]), n = opts(c[0]).find(function (o) { return o[0] === u; }), v = /^(ghat|gface|gneck|fire|stamp|conf)$/.test(c[0]) ? L.filter(function (o) { return !isLocked(c[0], o[0]); }).concat(n && u ? [n] : []).map(function (o) { return item(c[0], o).img; }).filter(Boolean).pop() || "" : ""; return { id: OUT[c[0]] || c[0], pic: v, name: c[1], sub: c[2], have: L.filter(function (o) { return !isLocked(c[0], o[0]); }).length, of: L.length, using: n ? n[1] : "None" }; })); },
    items: function (k) { k = IN[k] || k; return JSON.stringify(shown(k).map(function (o) { return item(k, o); })); },
    equip: function (k, id) { k = IN[k] || k; if (id === "none") id = ""; if (id && isLocked(k, id)) return "no"; settings[KEY[k] || k] = id; saveSettings(); sync(); return "ok"; },
    look: function () { var a = ACCENTS[using("accent")], th = using("theme") || "auto", n = nf(xGet("nflair")); return JSON.stringify({ theme: PHOTO[th] ? "auto" : th, hat: art("ghat", xGet("ghat")), face: art("gface", xGet("gface")), neck: art("gneck", xGet("gneck")), fire: String(xGet("fire") || "").replace(/^[mr]_/, ""), color: xGet("atomc") ? art("atomc", xGet("atomc")) : "g_base_x", accent: a || [], celeb: GLYPH[xGet("conf")] || "", win: notes(xGet("chime")), stamp: art("stamp", xGet("stamp")), title: xGet("title") ? titleName(xGet("title")) : rankInfo(words()).name + " reader", sound: { type: "triangle", mul: 1, len: 1, gap: 0, vol: 1 }, name: n, font: using("font") || "serif", pivot: PIVOTCOL[using("pivot")] || "", wfx: xGet("wfx") || "" }); },
    season: function () {
      var se = seasonNow(), w = seasonWords(se), r = seasonRank(w), pk = Math.max(srStore()[se.n] || 0, r.i), have = {}; CATS.forEach(function (c) { have[c[0]] = c[1]; });
      return JSON.stringify({ name: se.name, color: SEASON_COL[se.idx], level: r.i, max: S_MAX, xp: Math.round(r.pct), need: 100, mins: r.next ? Math.max(1, Math.ceil(r.need / S_PER_MIN)) : 0, ends: se.last.toLocaleDateString("en-US", { month: "short", day: "numeric" }),
        items: S_ITEMS.filter(function (x) { return have[x[0]]; }).sort(function (a, b) { return a[1] - b[1]; }).map(function (x) { var id = x[2][se.idx], o = opts(x[0]).find(function (o) { return o[0] === id; }); return { lvl: x[1], cat: OUT[x[0]] || x[0], label: ({ gface: "Glasses", gneck: "Neckwear" })[x[0]] || have[x[0]].replace(/s$/, ""), id: id, name: o ? o[1] : cap1(String(S_NAMES[id] || id)), got: pk >= x[1], img: x[0] === "theme" ? "th_" + id : OUT[x[0]] || x[0] === "atomc" || x[0] === "stamp" || x[0] === "fire" ? art(x[0], id) : x[0] === "conf" ? GLYPH[id] || "🎊" : "", c: x[0] === "nflair" ? nf(id) : [] }; }),
        passes: EVENTS.map(function (e) { var y = todayKey().slice(0, 4), win = evWin(e, y), on = todayKey() >= win[0] && todayKey() <= win[1], mo = function (k) { return keyToDate(k).toLocaleDateString("en-US", { month: "short", day: "numeric" }); }; return { id: e.id, name: e.name, emoji: { pumpkin: "🎃", ghost: "👻", book: "📖", snow: "❄️", star: "⭐️", heart: "❤️", flower: "🌸", leaf: "🌿", sun: "☀️" }[e.icon] || "⭐️", state: on ? "active" : todayKey() > win[1] ? "over" : "soon", when: mo(win[0]) + " to " + mo(win[1]), have: on ? Math.min(e.goal, evWords(win[0], win[1])) : 0, goal: e.goal, unit: "words", items: evTiers(e).reduce(function (a, t) { return a.concat(t.items.filter(function (i) { return i.kind === "badge" || have[i.kind]; }).map(function (i) { return { need: Math.round(e.goal * t.pct / 100), name: i.name, cat: i.kind === "badge" ? "Badge" : have[i.kind], got: evPeak(e.id) >= t.pct }; })); }, []) }; }) });
    },
    box: function () { if (AtomLocker.boxes() < 1) return "{}"; AtomLocker.useBox(); var b = store.get("pace:box", {}); b.own = b.own || {}; var it = boxRoll(), dupe = !!b.own[it[1]], pts = it[3] === "rare" ? 800 : it[3] === "legendary" ? 1500 : 500;
      if (!dupe) { b.own[it[1]] = Date.now(); store.set("pace:box", b); } else { var se = seasonNow(), qb = store.get("pace:qb", {}); qb[se.n] = (qb[se.n] || 0) + pts; store.set("pace:qb", qb); seasonSync(true); }
      sync(); return pack({ cat: OUT[it[0]], id: it[1], img: art(it[0], it[1]), name: it[2], tier: BOX_RARE[it[3]][0], color: BOX_RARE[it[3]][1], dupe: dupe, left: AtomLocker.boxes() }); },
    settings: function () { return JSON.stringify({ name: settings.name || "", goal: goalTarget(), weekdays: !!settings.schoolDays, chunk: settings.chunk || 1, size: fs, pivotOn: settings.pivot !== false, bold: !!settings.bionic, ramp: settings.ramp !== false, coach: settings.coach !== false, recap: settings.recap !== false, rewind: settings.rewind || 0, ls: +settings.ls || 0, eyes: settings.eyes == null ? 20 : settings.eyes, web: settings.grab !== false, cap: speedCap(), free: !!store.get("pace:pw", false), next: (function () { var c = speedCap(), n = SPEED_TIERS.find(function (t) { return t[1] > c; }); return n ? "Read " + fmt(n[0]) + " words to unlock " + n[1] + " wpm" : ""; })() }); },
    set: function (k, v) { v = JSON.parse(v); if (k === "size") setFs(Math.max(24, Math.min(96, +v))); else if (k === "goal") settings.goal = Math.max(1000, +v || 1000); else settings[{ name: "name", weekdays: "schoolDays", chunk: "chunk", pivotOn: "pivot", bold: "bionic", ramp: "ramp", coach: "coach", recap: "recap", rewind: "rewind", ls: "ls", eyes: "eyes", web: "grab" }[k]] = v; saveSettings(); sync(); return "ok"; },
    free: function (on) { store.set("pace:pw", !!on); applyCap(); return "ok"; },
    /* a backup from the website or the old app. Books come back through takeBooks. */
    restore: function (t) { try { var d = JSON.parse(t); if (!d || d.format !== "pace-backup" || !Array.isArray(d.books)) return "no"; books = []; confirm = function () { return true; }; globalThis.confirm = function () { return true; }; restoreBackup({ text: async function () { return t; } }); return "ok"; } catch (e) { return "no"; } },
    takeBooks: function () { var b = books; books = []; out = { toasts: [], celeb: null }; var pic = {}; lib.forEach(function (m) { if (m.cover && /^data:image/.test(m.cover)) { pic[m.id] = m.cover.split(',')[1] || ''; delete m.cover; m.hascover = 1; } }); saveLib(); return JSON.stringify(b.filter(function (x) { return x.text; }).map(function (x) { return { id: x.id, title: x.title || "", text: x.text, chapters: (x.chapters || []).map(function (c) { return { title: String(c.title || ""), start: c.start, depth: c.depth || 0 }; }), total: x.total || 0, cover: pic[x.id] || "" }; })); },
    debug: function (s) { return String(eval(s)); }
  };
  function memoClear() { try { stats = store.get("pace:stats", null) || stats; } catch (e) {} }
  try { afterStats(); } catch (e) {} out = { toasts: [], celeb: null }; books = [];
  return A;
})();
