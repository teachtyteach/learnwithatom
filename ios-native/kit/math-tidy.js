/* The answer a student typed stays on the screen after Check. It used to turn back into a "?" */
(function () {
  if (typeof check !== 'function' || typeof practice !== 'function') return;
  var kept = null, IDS = ['a1', 'a2'];
  function put() {
    if (!kept || kept.p !== st.p || !st.done) return;
    IDS.forEach(function (id, i) { var e = document.getElementById(id); if (!e || !kept.v[i]) return; if (!e.value) e.value = kept.v[i]; if (kept.ok !== null) e.classList.add(kept.ok ? 'aok' : 'ano'); });
  }
  var c0 = check; check = function () {
    var p = st.p, was = st.done, v = IDS.map(function (id) { var e = document.getElementById(id); return e ? e.value : ''; });
    if (!was && v[0]) kept = { p: p, v: v, ok: null };
    var r = c0.apply(this, arguments);
    if (!was && st.done && kept && kept.p === p) { var f = document.querySelector('#fb .fb'); kept.ok = f ? /good|ok/.test(f.className) : null; put(); }
    return r;
  };
  var p0 = practice; practice = function () { var r = p0.apply(this, arguments); put(); return r; };
  /* 10^6 is written the way it looks on paper */
  function powers() {
    var q = document.querySelector('.qcard') || document.getElementById('app'); if (!q || q.textContent.indexOf('^') < 0) return;
    var w = document.createTreeWalker(q, 4), L = [], n; while ((n = w.nextNode())) if (/\^/.test(n.nodeValue) && !n.parentNode.closest('input,textarea,svg,script,style')) L.push(n);
    L.forEach(function (n) {
      var f = document.createDocumentFragment(), s = n.nodeValue, i = 0; s.replace(/\^\(?([\u2212-]?(?:\d+|[a-z?]))\)?/g, function (m, e, k) { f.appendChild(document.createTextNode(s.slice(i, k))); var u = document.createElement('sup'); u.textContent = e; f.appendChild(u); i = k + m.length; return m; });
      if (i) { f.appendChild(document.createTextNode(s.slice(i))); n.parentNode.replaceChild(f, n); }
    });
  }
  if (document.createTreeWalker && window.MutationObserver) { var A = document.getElementById('app'); if (A) new MutationObserver(function () { try { powers(); } catch (e) {} }).observe(A, { childList: true, subtree: true }); }
  /* a lesson opens even when the last question came from another unit */
  if (typeof startLesson === 'function') { var s0 = startLesson; startLesson = function (id) {
    var here = function (u) { return u && u.topics.some(function (x) { return x[0] === id; }); };
    if (id && !here(uOf(st.unit))) { var u = UNITS.filter(here)[0]; if (u) st.unit = u.n; }
    return s0.apply(this, arguments);
  }; }
})();
