/*PAGES*/
/* ===================== Book worlds on the Reading website (Dec 28 2026) =====================
   The same look as Atom Math (WORLDS.md). Every book opens onto a place (PageArt). Home, Locker and Me are new screens.
   Books is the old library. The old Rewards and Stats screens are behind "All rewards" and "More stats". Lives inside Reading's own code. */
(function () {
  if (!window.PageArt) return; const A = PageArt, R = document.documentElement, $1 = (s, r) => (r || document).querySelector(s), esc = t => String(t == null ? "" : t).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  R.classList.add("wpages");
  const hx = c => { c = c.replace("#", ""); if (c.length < 6) c = c.replace(/(.)/g, "$1$1"); return [0, 2, 4].map(i => parseInt(c.substr(i, 2), 16)); }, mix = (a, b, k) => { a = hx(a); b = hx(b); return "#" + a.map((v, i) => ("0" + Math.round(v + (b[i] - v) * k).toString(16)).slice(-2)).join(""); };
  const isWorld = () => settings.theme === "auto", first = () => lib.length ? libSorted()[0] : null;
  const now = () => { let m = null; if (document.body.dataset.screen === "reader" && bookId) m = lib.find(x => x.id === bookId); m = m || first(); return m ? A.pick(m.title) : 0; };

  /* ---------- colors ---------- */
  const PROPS = ["--bg", "--surface", "--ink", "--muted", "--line", "--btn", "--btn-ink", "--focus", "--w-night", "--w-soft", "--w-hi", "--w-band"], dark = () => { const m = getComputedStyle(R).getPropertyValue("--bg").trim(); if (!/^#/.test(m)) return true; const c = hx(m); return c[0] * .3 + c[1] * .59 + c[2] * .11 < 120; };
  function tokens() {
    const w = isWorld(), n = now(), p = A.P[n], set = (k, v) => R.style.setProperty(k, v); R.dataset.world = w ? "b" + n : "off";
    if (!w) { PROPS.forEach(k => R.style.removeProperty(k)); if (R.dataset.theme === "world") delete R.dataset.theme; const d = dark(); R.classList.toggle("w-dark", d); if (!ACCENTS[settings.accent]) R.style.removeProperty("--accent"); else set("--focus", R.style.getPropertyValue("--accent")); return; }
    R.classList.add("w-dark"); R.dataset.theme = "world"; R.style.colorScheme = "dark";
    set("--bg", p.sky[0]); set("--surface", p.sky[1]); set("--ink", "#ffffff"); set("--muted", mix(p.sky[5], "#ffffff", .62)); set("--line", p.sky[2]); set("--btn", "#ff9a4d"); set("--btn-ink", p.hill[1]);
    const a = ACCENTS[settings.accent]; set("--accent", a ? a[1] : "#ff9a4d"); set("--focus", a ? a[1] : "#ff9a4d"); set("--w-night", p.hill[1]); set("--w-soft", p.sky[2]); set("--w-hi", p.sky[3]); set("--w-band", p.band);
    const m = $1('meta[name="theme-color"]'); if (m) m.content = p.sky[0];
  }
  const t0 = applyTheme; applyTheme = function () { R.style.colorScheme = ""; t0.apply(this, arguments); try { tokens(); } catch (e) { console.error(e); } setTimeout(tokens, 40); };

  /* ---------- pictures ---------- */
  const back = document.createElement("div"); back.id = "wback"; back.setAttribute("aria-hidden", "true"); document.body.insertBefore(back, document.body.firstChild);
  const photo = () => { if (isWorld()) return null; try { for (const q of [getComputedStyle(R, "::before"), getComputedStyle(document.body), getComputedStyle(document.body, "::before"), getComputedStyle(R)]) { const i = q.backgroundImage, k = i.search(/url\(/); if (k >= 0 && /cover/.test(q.backgroundSize)) return { image: i.slice(k), pos: q.backgroundPosition.split(/,\s*/).pop() }; } } catch (e) {} return null; };
  function pal(n) { if (isWorld()) return null; const c = getComputedStyle(R), g = k => c.getPropertyValue(k).trim(), bg = g("--bg"), ac = g("--accent"), ink = g("--ink"); if (![bg, ac, ink].every(x => /^#[0-9a-f]{3,6}$/i.test(x))) return null; const d = dark(), P = A.P[n]; return { name: P.name, band: ac, sky: [0, .06, .13, .22, .36, .55, .78].map(k => mix(bg, ac, k)), hill: [mix(bg, d ? "#000000" : ac, d ? .25 : .3), mix(bg, d ? "#000000" : ink, d ? .5 : .08)], a: mix(ac, d ? "#ffffff" : "#000000", .25), b: d ? "#ffffff" : ink, light: !d }; }
  function draw(n, B) { const q = pal(n), old = A.P[n]; let s; if (q) A.P[n] = q; try { s = A.scene(n, B); } finally { A.P[n] = old; } if (q && q.light) s.list = s.list.filter(x => !(x[0] === "c" && x[3] <= 2)); s.photo = photo(); return s; }
  const rail = () => { const r = getComputedStyle(R); return R.classList.contains("as-rail") ? [parseFloat(r.getPropertyValue("--rl")) || 0, parseFloat(r.getPropertyValue("--rr")) || 0] : [0, 0]; }, mixa = (c, a) => "rgba(" + hx(c).join(",") + "," + a + ")";
  function setBack(s, W, H, gr) {
    back.className = "full"; back.style.backgroundImage = "none"; if (!s.photo) { back.style.background = s.base; back.innerHTML = A.svg(s.list, W, H); return; }
    const bg = getComputedStyle(R).getPropertyValue("--bg").trim(), g = Math.round(100 * gr / H); back.innerHTML = ""; back.style.background = bg; back.style.backgroundImage = `linear-gradient(${mixa(bg, .55)},${mixa(bg, .05)} 26%,${mixa(bg, 0)} ${Math.max(30, g - 22)}%,${mixa(bg, .86)} ${Math.min(96, g + 6)}%,${bg}),${s.photo.image}`; back.style.backgroundSize = "auto,cover"; back.style.backgroundPosition = "0 0," + (s.photo.pos || "center"); back.style.backgroundRepeat = "no-repeat";
  }
  function plain() { back.className = "plain"; back.style.backgroundImage = "none"; if (!isWorld() || document.body.dataset.screen === "reader") { back.style.background = "none"; back.innerHTML = ""; return; } const p = A.P[now()].sky, w = innerWidth, h = innerHeight, k = Math.min(1.5, Math.max(1, w / 700)), x = w * .95, y = 60; back.style.background = p[0]; back.innerHTML = A.svg([["c", x, y, 330 * k, mix(p[0], p[1], .5)], ["c", x, y, 236 * k, p[1]], ["c", x, y, 150 * k, mix(p[1], p[2], .6)]], w, h); }
  const hasCover = m => !!(m && m.cover) && !Object.values(store.get("pace:cl", {})).includes(m.id);     // the free stories get a place too
  /* a book without a picture gets its place on the front */
  const c0 = coverEl; coverEl = function (m, still) {
    if (hasCover(m)) return c0.apply(this, arguments); const d = c0.call(this, m.cover ? Object.assign({}, m, { cover: null, hq: false }) : m, still), n = A.pick(m.title), s = A.scene(n, { w: 120, h: 180, top: 0, ground: 152, tx: 0, ty: 0, fx: 67, fy: 98, s: 80 }), i = document.createElement("span"); i.className = "wcov"; i.style.background = s.base;
    i.innerHTML = A.svg(s.list, 120, 180).replace("<svg ", '<svg preserveAspectRatio="xMidYMid slice" ') + `<i style="background:linear-gradient(${mixa(s.base, .88)},${mixa(s.base, 0)} 62%)"></i>`; d.classList.add("wc"); d.prepend(i); return d;
  };

  { const o0 = openClass; openClass = async function () { await o0.apply(this, arguments); document.querySelectorAll("#classList .classrow").forEach(r => { const c = $1(".cover", r), t = $1(".ci b", r), a = $1(".ci small", r); if (c && t && !c.classList.contains("wc")) c.replaceWith(coverEl({ id: "", title: t.textContent, author: a ? a.textContent : "", k: 0 }, true)); }); }; ["classBtn", "classCard", "classCard2", "classBtn2"].forEach(id => { const b = $1("#" + id); if (b) b.onclick = () => openClass(); }); }

  /* ---------- tabs ---------- */
  const TI = { library: '<path d="M3 12 13 3l10 9v10a2 2 0 0 1-2 2h-5v-7h-6v7H5a2 2 0 0 1-2-2z" fill="currentColor"/>', shelf: '<path d="M3 4h5v19H3zM10 4h5v19h-5zM17 5.200l4.800-1.300 3.800 18-4.800 1.300z" fill="currentColor"/>', rewards: '<path d="M13 2a4 4 0 0 1 4 4h4l3 6-4 2v10H6V14l-4-2 3-6h4a4 4 0 0 1 4-4z" fill="currentColor"/>', math: '<path d="M4 7h8M8 3v8M15.500 7H23M5 16l6 6M11 16l-6 6M15.500 17H23M15.500 21.500H23" fill="none" stroke="currentColor" stroke-width="3.400" stroke-linecap="round"/>' };
  const bar = $1("#tabbar"); bar.innerHTML = [["library", "Home"], ["shelf", "Books"], ["rewards", "Locker"], ["math", "Math"]].map(t => `<button type="button" data-go="${t[0]}"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26">${TI[t[0]]}</svg><span>${t[1]}</span></button>`).join("");
  const go = g => {
    shut(); const x = $1("#xgDlg"); if (x && x.open) x.close(); if (g === "math") { location.href = "/math/"; return; } R.classList.remove("wall");
    if (g === "shelf") openShelf(); else if (g === "rewards") { if (document.body.dataset.screen !== "rewards") openRewards(); else locker(); } else { renderLibrary(); show("library"); }
  };
  bar.querySelectorAll("button").forEach(b => { b.onclick = () => go(b.dataset.go); });
  const sync = () => { const s = document.body.dataset.screen; bar.querySelectorAll("button").forEach(b => b.classList.toggle("on", b.dataset.go === (s === "stats" ? "library" : s))); };

  /* ---------- a sheet that rises from the bottom, solid ---------- */
  let sheet = null;
  function shut() { if (sheet) { sheet.forEach(e => e.remove()); sheet = null; } }
  function openSheet(title, html, wire) {
    shut(); const s = document.createElement("section"), sc = document.createElement("div"); s.className = "wsheet"; s.setAttribute("role", "dialog"); s.setAttribute("aria-label", title); sc.className = "wscrim";
    s.innerHTML = `<div class="wsh"><h2>${title}</h2><button type="button" class="wx" aria-label="Close"><svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5l14 14M19 5 5 19" stroke="currentColor" stroke-width="3.500" stroke-linecap="round"/></svg></button></div><div class="wsb">${html}</div>`;
    document.body.append(sc, s); sheet = [s, sc]; sc.onclick = shut; $1(".wx", s).onclick = shut; if (wire) wire(s); $1(".wx", s).focus({ preventScroll: true }); return s;
  }
  document.addEventListener("keydown", e => { if (e.key === "Escape" && sheet) shut(); });
  const act = (s, m) => s.querySelectorAll("[data-p]").forEach(b => { b.onclick = () => { const f = m[b.dataset.p]; if (!f) return; shut(); f(b); }; });

  /* ---------- home ---------- */
  const FL = '<svg aria-hidden="true" width="20" height="24" viewBox="0 0 20 24"><path d="M10 1c1 5 8 7 8 14a8 8 0 0 1-16 0c0-4 2-6 3-8 1 2 2 3 3 3 1-3 0-6 2-9z" fill="#ff8a2b"/><path d="M10 12c1 2 4 3 4 6a4 4 0 0 1-8 0c0-3 3-4 4-6z" fill="#ffe08a"/></svg>', GO = '<svg class="wgo" aria-hidden="true" width="50" height="50" viewBox="0 0 50 50"><circle cx="25" cy="25" r="25" fill="var(--btn-ink)"/><path d="M20 15.500 35 25 20 34.500z" fill="var(--btn)"/></svg>', BK = '<svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26"><path d="M16 4 7 13l9 9" fill="none" stroke="currentColor" stroke-width="4.500" stroke-linecap="round" stroke-linejoin="round"/></svg>', CH = '<svg aria-hidden="true" width="18" height="18" viewBox="0 0 26 26"><path d="M9 4l9 9-9 9" fill="none" stroke="currentColor" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  const ART = { books: '<path d="M3 4h7v24H3zM12.500 4h7v24h-7zM22 5.500l6.600-1.800L33.800 27l-6.600 1.800z" fill="currentColor"/>', news: '<path d="M3 5h24v22H6a3 3 0 0 1-3-3z" fill="currentColor"/><path d="M29 11h3v13a3 3 0 0 1-3 3z" fill="currentColor"/><path d="M8 11h14M8 16.500h14M8 22h8" stroke="var(--tc)" stroke-width="2.600" stroke-linecap="round"/>', game: '<path d="M10 7h14c6 0 8 6 8 13 0 5-5 7-8 3l-2-3H12l-2 3c-3 4-8 2-8-3C2 13 4 7 10 7z" fill="currentColor"/><path d="M11 11v6M8 14h6" stroke="var(--tc)" stroke-width="2.600" stroke-linecap="round"/><circle cx="24" cy="14" r="2.200" fill="var(--tc)"/>', plus: '<path d="M17 4v24M5 16h24" stroke="currentColor" stroke-width="5.500" stroke-linecap="round"/>' };
  const ico = k => `<svg aria-hidden="true" width="36" height="32" viewBox="0 0 36 32">${ART[k]}</svg>`, img = () => `<img class="wpA" src="${typeof MASCOT_URL === "string" && MASCOT_URL || "atom-rocket.png"}" alt="" width="100" height="95">`;
  const own = (sec, cls) => { const s = $1("#" + sec); let w = $1(":scope>.wown", s); if (!w) { w = document.createElement("div"); s.append(w); } w.className = "wown " + cls; return w; };
  const missions = () => { try { return isAdult() || isPlain() ? [] : questDay().ids; } catch (e) { return []; } };
  const left = m => { const p = bookPct(m); return !p.left ? "Finished" : p.pos ? `${p.pct}%. ${fmtMin(Math.max(1, Math.round(p.left / wpm)))} left.` : `About ${fmtMin(Math.max(1, Math.round(p.left / wpm)))}.`; };
  function homeW() {
    const w = own("library", "whome wread"), m = first(), r = rankInfo(metrics().w), si = streakInfo(), q = missions(), open = q.length ? q.filter(id => !questDay().done[id]).length : 0, d = dayW(todayKey()), g = goalTarget(), done = d >= g, p = Math.min(1, d / Math.max(1, g)), bx = !isAdult() && !isPlain() && boxState().n > 0, web = $1("#webBtn"), hasWeb = web && !web.hidden, kid = !isAdult() && !isReader();
    const ring = `<svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26"><circle cx="13" cy="13" r="10" fill="none" stroke="currentColor" stroke-opacity=".28" stroke-width="5"/>${p > 0 ? `<circle cx="13" cy="13" r="10" fill="none" stroke="${done ? "#7ff0b0" : "var(--btn)"}" stroke-width="5" stroke-linecap="round" stroke-dasharray="${(62.8 * p).toFixed(1)} 70" transform="rotate(-90 13 13)"/>` : ""}</svg>`;
    const tile = (k, c, a, n) => `<button type="button" class="wtile" style="--tc:${c}" data-p="${k}"><span class="wta">${ico(a)}</span><b>${n}</b></button>`, long = m && m.title.length > 20;
    w.innerHTML = `<div class="wtop"><button type="button" class="wrank" data-p="me" aria-label="${esc(r.name)}. Open my stats">${kid ? emblem(r.i, 50) : ""}<span><b>${kid ? esc(r.name) : "My stats"}</b><i class="wbar"><i style="width:${Math.max(4, r.pct)}%"></i></i></span></button><span class="wtr"><button type="button" class="wday" data-p="today" aria-label="${si.cur} day streak. Open today">${FL}<span>${si.cur} day${si.cur === 1 ? "" : "s"}</span>${open && !settings.motion ? `<em aria-label="${open} missions left">${open}</em>` : ""}</button></span></div>
      <div class="wttl${long ? " long" : ""}"><h1>${m ? esc(m.title) : "Pick a story"}</h1><span>${m ? esc(m.author || left(m)) : "Every book is its own world."}</span></div><div class="wsky"><span class="wA" aria-hidden="true">${img()}</span></div>
      <div class="wdeck">${bx ? `<button type="button" class="wstrip gold" data-p="box"><span>Mystery box: open it</span>${CH}</button>` : `<button type="button" class="wstrip" data-p="today">${ring}<span>${done ? `Goal done. ${fmt(d)} words` : `${fmt(d)} of ${fmt(g)} words today`}</span></button>`}
      <button type="button" class="wmain" data-p="read"><span><b>${!m ? "Find a book" : m.done && !bookPct(m).left ? "Read it again" : bookPct(m).pos ? "Keep reading" : "Start reading"}</b><span class="wsub">${m ? left(m) : "Free stories, ready to go"}</span></span>${GO}</button>
      <div class="wtiles">${tile("class", "#fff6d8", "books", "Stories")}${hasWeb ? tile("web", "#6fe3ff", "news", "Articles") : tile("add", "#6fe3ff", "plus", "Add a book")}${isPlain() ? tile("add", "#ffd34d", "plus", "Add a book") : tile("break", "#ffd34d", "game", "Break room")}</div></div>`;
    act(w, { me: () => { renderStats(); show("stats"); }, today, box: () => $1("#boxTile").click(), read: () => m ? openBook(m.id) : openClass(), class: openClass, web: () => web.click(), add: adding, break: () => $1("#breakBtn").click() }); layHome();
  }
  function fit(el, max, min, room) { if (window.AtomUI && AtomUI.now) AtomUI.now(el); let s = max; const set = () => el.style.setProperty("font-size", s + "px", "important"); el.style.setProperty("width", "max-content", "important"); set(); while (s > min && el.offsetWidth > room) { s -= 2; set(); } }
  function layHome() {
    const w = $1("#library>.whome"); if (!w || document.body.dataset.screen !== "library") return; const W = innerWidth, H = innerHeight, rl = rail(), wide = W >= 900 && W > H || W > H && H < 480, h1 = $1("h1", w), t = $1(".wttl", w), room = wide ? W * .5 : W - rl[0] - rl[1] - 44, big = H < 480 ? 34 : wide ? 74 : H < 620 ? 34 : W >= 700 ? 70 : 46;
    h1.classList.remove("two"); h1.style.maxWidth = "none"; h1.style.setProperty("white-space", "nowrap", "important"); fit(h1, big, Math.round(big * .72), room); if (h1.offsetWidth > room) { h1.style.setProperty("white-space", "normal", "important"); h1.style.setProperty("width", "auto", "important"); h1.style.maxWidth = room + "px"; h1.classList.add("two"); }
    const tb = t.getBoundingClientRect(), dk = $1(".wdeck", w).getBoundingClientRect(), top = tb.bottom + 4, gr = dk.top - (wide ? 34 : 14), ww = W - rl[0] - rl[1], rm = Math.max(60, gr - top), n = now();
    const B = wide ? { w: W, h: H, top, ground: gr, tx: W * .55, ty: 0, fx: rl[0] + (W - rl[0]) * .68, fy: gr * .5, s: Math.min(W * .36, gr * .72) } : { ph: true, w: W, h: H, top, ground: gr, tx: tb.right + 10, ty: tb.top, fx: rl[0] + ww * .6, fy: top + rm * .42, s: Math.max(100, Math.min(ww * .66, rm * .86)) };
    const s = draw(n, B); setBack(s, W, H, gr); const a = s.atom, z = Math.max(74, a.size), x = Math.max(z * .5, Math.min(W - rl[1] - z * .5, a.x)), sp = $1(".wstrip", w).getBoundingClientRect(), y = Math.max(z * .6, Math.min(gr, x - z * .55 < sp.right ? sp.top - z * .5 : gr, a.y));
    $1(".wA", w).style.cssText = `width:${z}px;height:${z * .95}px;left:${x - z / 2}px;top:${y - z * .5}px;transform:rotate(${a.rot}deg)${settings.motion && 0 || isPlain() ? ";visibility:hidden" : ""}`;
  }
  const r0 = renderLibrary; renderLibrary = function () { r0.apply(this, arguments); try { if (isWorld()) tokens(); homeW(); } catch (e) { console.error(e); } };

  /* ---------- today ---------- */
  function today() {
    const q = missions(), D = questDay && q.length ? questDay() : null, d = dayW(todayKey()), g = goalTarget(), se = seasonNow(), sr = seasonRank(seasonWords(se)), ev = activeEvent(), b = boxState(), si = streakInfo(), kid = !isAdult() && !isPlain(), rn = b.last && (b.last === todayKey() || b.last === todayKey(new Date(Date.now() - 864e5))) ? b.run : 0, more = 5 - rn % 5, nd = $1("#nudge");
    const barr = (v, c) => `<i class="wbar tall"><i style="width:${Math.max(v > 0 ? 4 : 0, Math.min(100, v * 100))}%${c ? ";background:" + c : ""}"></i></i>`;
    openSheet("Today", `<div class="wcard"><div class="wcr"><b>Daily goal</b><span>${fmt(d)} of ${fmt(g)} words</span></div>${barr(d / Math.max(1, g))}<p>${si.cur ? `${si.cur} day${si.cur === 1 ? "" : "s"} in a row. Your longest is ${si.longest}.` : "Reach your goal to start a streak."}</p></div>` +
      (kid && q.length ? `<div class="wcard"><div class="wcr"><b>Missions</b><span>${q.filter(id => D.done[id]).length} of ${q.length}</span></div>${q.map(id => { const Q = QUESTS[id], v = Math.min(Q.need, Q.get(D)), ok = !!D.done[id]; return `<div class="wq${ok ? " ok" : ""}"><span>${esc(Q.txt)}</span><em>${ok ? "Done" : `${fmt(v)}/${fmt(Q.need)}`}</em>${barr(ok ? 1 : v / Q.need, ok ? "#7ff0b0" : "")}</div>`; }).join("")}</div>` : "") +
      (kid && ev ? `<button type="button" class="wcard" data-p="event"><div class="wcr"><b>${esc(ev.e.name)}</b><span>${fmt(Math.min(ev.e.goal, evWords(ev.a, ev.b)))} of ${fmt(ev.e.goal)}</span></div>${barr(evWords(ev.a, ev.b) / ev.e.goal, ev.e.col)}</button>` : "") +
      (kid ? `<button type="button" class="wline" data-p="season"><i style="background:${SEASON_COL[se.idx]}">${sr.i}</i><span><b>${esc(se.name)}</b>${barr(sr.pct / 100)}</span>${CH}</button><button type="button" class="wline" data-p="box"><i class="gold">${b.n || more}</i><span><b>${b.n ? `Mystery box${b.n > 1 ? "es" : ""} to open` : `more mission day${more === 1 ? "" : "s"} to a mystery box`}</b></span>${CH}</button>` : "") +
      (nd && !nd.hidden ? `<button type="button" class="wline" data-p="backup"><i>!</i><span><b>Save a backup</b><small>So you never lose your rewards.</small></span>${CH}</button>` : ""), s => act(s, { season: openSeason, box: () => $1("#boxTile").click(), event: () => $1("#evCard").click(), backup: () => $1("#nudgeBtn").click() }));
  }
  function adding() {
    const L = [["addBtn", "Open a file", "EPUB, PDF, text or a web page file"], ["pasteBtn", "Paste text", "Type or paste anything"], ["clipBtn", "Read what you copied", "From your clipboard"], ["webBtn", "Topics and articles", "Wikipedia, or a web link"], ["class", "Free stories and classics", "Built in"], ["testBtn", "Test my speed", "Find your normal reading speed"]].filter(x => x[0] === "class" || $1("#" + x[0]) && !$1("#" + x[0]).hidden);
    openSheet("Add a book", L.map(x => `<button type="button" class="wline" data-p="${x[0]}"><span><b>${x[1]}</b><small>${x[2]}</small></span>${CH}</button>`).join(""), s => act(s, Object.fromEntries(L.map(x => [x[0], () => x[0] === "class" ? openClass() : $1("#" + x[0]).click()]))));
  }
  { const h = $1("#shelf header"); if (h) { $1("h1", h).textContent = "Books"; const b = document.createElement("button"); b.type = "button"; b.className = "wplus"; b.setAttribute("aria-label", "Add a book"); b.innerHTML = '<svg aria-hidden="true" width="22" height="22" viewBox="0 0 22 22"><path d="M11 3v16M3 11h16" stroke="currentColor" stroke-width="4" stroke-linecap="round"/></svg>'; b.onclick = adding; h.append(b); } }

  /* ---------- me ---------- */
  function me() {
    const w = own("stats", "wme wread"), kid = !isAdult() && !isReader(), r = rankInfo(metrics().w), si = streakInfo(), K = daysBack(7), days = K.map(k => [keyToDate(k).toLocaleDateString(undefined, { weekday: "narrow" }), dayW(k)]), tot = days.reduce((a, x) => a + x[1], 0), mx = Math.max(300, ...days.map(x => x[1])), sh = n => n >= 1e4 ? Math.round(n / 1e3) + "k" : n >= 1e3 ? (n / 1e3).toFixed(1) + "k" : String(n || ""), nb = lib.filter(x => x.done).length, fin = Math.max(nb, stats.finished || 0);
    w.innerHTML = `<div class="wuh"><button type="button" class="wback2" data-p="home" aria-label="Back home">${BK}</button></div><div class="wmr"><div><h1>${kid ? esc(r.name) : "My reading"}</h1><i class="wbar"><i style="width:${Math.max(3, r.pct)}%"></i></i><p>${r.next ? `${fmt(r.need)} words to ${esc(r.next)}` : "Top rank"}</p></div>${kid ? emblem(r.i, 150) : ""}</div>
      <div class="wm2"><button type="button" class="wn" style="--tc:#6fe3ff" data-p="more"><b>${fmt(metrics().w)}</b><span>words read</span></button><button type="button" class="wn" style="--tc:#ff8a6b" data-p="more"><b>${fmt(fin)}</b><span>book${fin === 1 ? "" : "s"} finished</span></button></div>
      <div class="wdays"><div><h2>${si.cur ? `${si.cur} day${si.cur === 1 ? "" : "s"} in a row` : "This week"}</h2><span>${fmt(tot)} this week</span></div><div class="wcols">${days.map(x => `<span><em>${sh(x[1])}</em><i style="height:${Math.max(4, Math.round(100 * x[1] / mx))}%"${x[1] ? "" : ' class="z"'}></i><b>${x[0]}</b></span>`).join("")}</div></div>
      ${lib.length ? `<div class="wbk"><h2>On your shelf</h2><div class="wshelf"></div></div>` : ""}<div class="wrow2"><button type="button" class="wpill big" data-p="more">More stats</button><button type="button" class="wpill big" data-p="settings">Settings and backup</button></div>`;
    { const q = $1(".wshelf", w); if (q) libSorted().slice(0, 6).forEach(m => { const b = document.createElement("button"); b.type = "button"; b.setAttribute("aria-label", "Open " + m.title); b.append(coverEl(m, true)); b.onclick = () => openBook(m.id); q.append(b); }); }
    w.querySelectorAll(".wn b").forEach(b => { const r = b.parentElement.clientWidth - 32; b.style.fontSize = ""; if (r > 0) fit(b, parseFloat(getComputedStyle(b).fontSize), 20, r); });
    { const h = $1("h1", w), bx = h.parentElement.clientWidth; if (bx) fit(h, innerHeight < 620 ? 34 : 46, 22, bx); }
    act(w, { home: () => go("library"), more: () => { R.classList.add("wall"); plain(); scrollTo(0, 0); }, settings: () => $1("#settingsBtn").click() });
  }
  { const b = $1("#statsBack"); if (b) b.addEventListener("click", e => { if (R.classList.contains("wall")) { e.stopImmediatePropagation(); e.preventDefault(); R.classList.remove("wall"); me(); plain(); } }, true); const c = $1("#rwBack"); if (c) c.addEventListener("click", e => { if (R.classList.contains("wall")) { e.stopImmediatePropagation(); e.preventDefault(); R.classList.remove("wall"); locker(); } }, true); }

  /* ---------- locker ---------- */
  const CT = [["fire", "Boosters"], ["ghat", "Hats"], ["gface", "Faces"], ["gneck", "Neck"], ["theme", "Scenes"]]; let cat = "fire";
  const themes = () => Array.from(document.querySelectorAll("#themeSeg [data-theme]"));
  function cards(k) {
    if (k === "theme") return themes().map(b => {
      const id = b.dataset.theme, lock = isLocked("theme", id), c = document.createElement("button"), th = document.createElement("span"), sw = b.querySelector(".sw"); c.type = "button"; c.className = "xcard wtheme" + (lock ? " locked" : ""); if (id !== "auto") c.dataset.theme = id; c.dataset.id = id; th.className = "xth";
      if (id === "auto") { const q = A.scene(now(), { w: 120, h: 84, top: 0, ground: 70, tx: 0, ty: 0, fx: 74, fy: 38, s: 66 }); th.style.background = q.base; th.innerHTML = A.svg(q.list, 120, 84).replace("<svg ", '<svg preserveAspectRatio="xMidYMid slice" '); } else if (sw) th.append(sw.cloneNode(true));
      c.append(th, Object.assign(document.createElement("span"), { textContent: id === "auto" ? "Worlds" : (b.querySelector(".nm") || {}).textContent || themeName(id) })); if (lock) c.append(Object.assign(document.createElement("span"), { className: "xtag", textContent: xTag("theme", id) }));
      c.setAttribute("aria-pressed", String(settings.theme === id)); c.onclick = () => { if (lockedTap("theme", id)) return; b.click(); setTimeout(() => locker(), 60); }; return c;
    }).sort((a, b) => a.classList.contains("locked") - b.classList.contains("locked"));
    const c = XCATS.find(x => x.k === k); if (!c) return []; const L = [["", k === "fire" ? "Classic fire" : "None"]].concat([...c.opts].sort((a, b) => (isLocked(k, a[0]) ? 1 : 0) - (isLocked(k, b[0]) ? 1 : 0)));
    return L.map(([id, name]) => { const lock = id && lockMsg(k, id), b = document.createElement("button"); b.type = "button"; b.className = "xcard" + (lock ? " locked" : ""); b.dataset.id = id; let th; if (id) th = xThumb(k, id); else { th = document.createElement("span"); th.className = "xth xnone"; th.innerHTML = k === "fire" ? AtomBoost.tile("") : '<svg viewBox="0 0 24 24" width="30" height="30" aria-hidden="true"><circle cx="12" cy="12" r="8" fill="none" stroke="currentColor" stroke-width="2"/><path d="M6.500 17.500l11-11" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>'; }
      if (th) b.append(th); b.append(Object.assign(document.createElement("span"), { textContent: name })); if (lock) { b.title = lock; b.append(Object.assign(document.createElement("span"), { className: "xtag", textContent: xTag(k, id) })); }
      b.setAttribute("aria-pressed", String(id ? settings[k] === id && !lock : !settings[k] || !xOk(k, settings[k]))); b.onclick = () => { if (id && lockedTap(k, id)) return; settings[k] = id; saveSettings(); applyExtras(); $1(".wgrid", $1("#rewards")).querySelectorAll(".xcard").forEach(x => x.setAttribute("aria-pressed", String(x === b))); }; return b; });
  }
  function locker(k) {
    cat = k || cat; const w = own("rewards", "wlock wread"); w.innerHTML = `<div class="wmh"><h1>Locker</h1><button type="button" class="wpill" data-p="all">All rewards</button></div><div class="wstage"><div class="wped"></div><div class="wA big">${img()}</div></div><div class="wpanel"><div class="wseg" role="tablist">${CT.map(t => `<button type="button" role="tab" data-c="${t[0]}" aria-selected="${t[0] === cat}">${t[1]}</button>`).join("")}</div><div class="wgrid xgrid"></div></div>`;
    $1(".wgrid", w).append(...cards(cat)); w.querySelectorAll("[data-c]").forEach(b => { b.onclick = () => locker(b.dataset.c); }); act(w, { all: () => { R.classList.add("wall"); plain(); scrollTo(0, 0); } }); layLock();
  }
  function layLock() { const w = $1("#rewards>.wlock"); if (!w || R.classList.contains("wall")) return; back.className = "plain"; back.style.backgroundImage = "none"; if (!isWorld()) { back.style.background = "none"; back.innerHTML = ""; return; } const p = A.P[now()].sky, g = $1(".wstage", w).getBoundingClientRect(), x = g.left + g.width / 2, y = g.top + g.height * .5, k = Math.max(g.height, 260) / 330; back.style.background = p[0]; back.innerHTML = A.svg([[330, p[1]], [240, p[2]], [165, p[3]], [105, p[4]]].map(q => ["c", x, y, q[0] * k, q[1]]), innerWidth, innerHeight); }

  /* ---------- what is on the screen ---------- */
  function paint() { const s = document.body.dataset.screen; tokens(); sync(); if (s !== "rewards") { const l = $1("#rewards>.wlock"); if (l) l.remove(); } if (s === "library") { if ($1("#library>.whome")) layHome(); else homeW(); } else if (s === "stats") { if (!R.classList.contains("wall")) me(); plain(); } else if (s === "rewards") { if (!R.classList.contains("wall")) locker(); else plain(); } else plain(); }
  const s0 = show; show = function (n) { if (n !== document.body.dataset.screen) R.classList.remove("wall"); shut(); s0.apply(this, arguments); try { paint(); } catch (e) { console.error(e); } };
  const x0 = applyExtras; applyExtras = function () { const o = x0.apply(this, arguments); setTimeout(() => { if (document.body.dataset.screen === "library") layHome(); else if (document.body.dataset.screen === "rewards") layLock(); }, 30); return o; };
  let rz = 0; const re = () => { cancelAnimationFrame(rz); rz = requestAnimationFrame(() => { const s = document.body.dataset.screen; if (s === "library") layHome(); else if (s === "rewards") layLock(); else plain(); }); }; addEventListener("resize", re); if (document.fonts && document.fonts.ready) document.fonts.ready.then(re); setTimeout(re, 900);
  new MutationObserver(re).observe(R, { attributes: true, attributeFilter: ["class"] });
  { const tb0 = $1('#themeSeg [data-theme="auto"]'); if (tb0) { const n = $1(".nm", tb0), w = $1(".sw", tb0); if (n) n.textContent = "Worlds"; if (w) { const q = A.scene(0, { w: 120, h: 60, top: 0, ground: 52, tx: 0, ty: 0, fx: 74, fy: 28, s: 48 }); w.style.cssText = "padding:0;overflow:hidden;background:" + q.base; w.innerHTML = A.svg(q.list, 120, 60).replace("<svg ", '<svg preserveAspectRatio="xMidYMid slice" style="width:100%;height:100%" '); } } }
  applyTheme(); paint();
})();
/*END-PAGES*/
