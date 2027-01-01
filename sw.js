/* learnwithatom.org main page offline helper.
   Opens the saved page right away (fast on slow Wi-Fi), then checks quietly for a newer one.
   When there is one, the page shows "Atom has an update". Unchanged pages cost almost nothing to check. */
const CACHE = "atom-home-fast1", OLD = "atom-home-", PAGE = "/";
const FILES = ["/es.js?v=9dd4495d", "/archivo.woff2", "/atom-rocket.png", "/atom-rocket.webp", "/atom-rocket-body.webp", "/atom-head-c.webp", "/atom-head-b.webp", "/manifest.json"];
// a school filter can answer with its own "blocked" page: only keep pages that are really Atom
const real = async r => { if (!r || !r.ok || r.redirected || r.type !== "basic") return false; try { return (await r.clone().text()).includes('name="atom-build"'); } catch (e) { return false; } };
const getPage = () => fetch(PAGE, { cache: "no-cache" });
self.addEventListener("install", e => { e.waitUntil((async () => {
  const c = await caches.open(CACHE), p = await getPage(); if (!(await real(p))) throw new Error("not Atom"); await c.put(PAGE, p);
  for (const f of FILES) { try { await c.add(new Request(f, { cache: "no-cache" })); } catch (x) {} }
  await self.skipWaiting(); })()); });
self.addEventListener("activate", e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith(OLD) && k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
async function refresh(tell) {
  try {
    const r = await getPage(); if (!(await real(r))) return null;
    const c = await caches.open(CACHE), old = await c.match(PAGE), a = await r.clone().text(), b = old ? await old.text() : "";
    if (a !== b) { await c.put(PAGE, r.clone()); if (tell && b) for (const w of await self.clients.matchAll({ type: "window" })) w.postMessage({ type: "atom-update" }); }
    return r;
  } catch (e) { return null; }
}
self.addEventListener("message", e => { if (!e.data || e.data.type !== "atom-refresh") return; e.waitUntil(refresh(false).then(() => { if (e.ports && e.ports[0]) e.ports[0].postMessage("ok"); })); });
self.addEventListener("fetch", e => {
  const r = e.request, u = new URL(r.url);
  if (r.method !== "GET" || u.origin !== self.location.origin || u.searchParams.has("fresh") || u.pathname === "/version.json" || /^\/(read|math)(\/|$)/.test(u.pathname)) return;
  if (u.pathname === PAGE || u.pathname === PAGE + "index.html" || (r.mode === "navigate" && !/\.\w+$/.test(u.pathname))) {
    e.respondWith((async () => {
      const hit = await (await caches.open(CACHE)).match(PAGE);
      if (hit) { e.waitUntil(new Promise(k => setTimeout(k, 1500)).then(() => refresh(true))); return hit; }
      return (await refresh(false)) || fetch(r);
    })());
    return;
  }
  // pictures and other files: saved copy first
  e.respondWith((async () => {
    const c = await caches.open(CACHE), v = u.searchParams.has("v"), hit = await c.match(r, { ignoreSearch: !v }); if (hit) return hit;
    // "?v=" files: a new version replaces the old one. With no internet, the old one still works.
    try { const res = await fetch(r); if (res && res.ok && res.type === "basic") { if (v) await c.delete(r, { ignoreSearch: true }); c.put(r, res.clone()).catch(() => {}); } return res; }
    catch (x) { const old = await c.match(r, { ignoreSearch: true }); if (old) return old; throw x; }
  })());
});
