/* ===================== The front door (Dec 28 2026): learnwithatom.org is two worlds side by side =====================
   Reading is the place of the book you are on, Math is the world of your unit. Atom flies along the line between them.
   The old page still builds the missions, season, badges and backup. They open in sheets from the bar. */
(function () {
  'use strict'; var R = document.documentElement, W = window.WorldArt, P = window.PageArt, $ = function (i) { return document.getElementById(i); }, wrap = document.querySelector('.wrap'); if (!W || !P || !wrap || !$('pvAtom')) return;
  var get = function (k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }, esc = function (t) { return String(t || '').replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); };
  function book() { var L = (get('pace:lib') || []).slice().sort(function (a, b) { return (b.opened || b.added || 0) - (a.opened || a.added || 0); }); return L[0] || null; }
  function unit() { var m = get('launchpad-math-v1'), n = m && m.last && m.last.unit; return W.P[n] ? n : 6; }
  var FL = '<svg aria-hidden="true" width="20" height="24" viewBox="0 0 20 24"><path d="M10 1c1 5 8 7 8 14a8 8 0 0 1-16 0c0-4 2-6 3-8 1 2 2 3 3 3 1-3 0-6 2-9z" fill="#ff8a2b"/><path d="M10 12c1 2 4 3 4 6a4 4 0 0 1-8 0c0-3 3-4 4-6z" fill="#ffe08a"/></svg>';
  var IC = { locker: '<path d="M13 2a4 4 0 0 1 4 4h4l3 6-4 2v10H6V14l-4-2 3-6h4a4 4 0 0 1 4-4z" fill="currentColor"/>', today: '<rect x="3" y="4" width="20" height="19" rx="5" fill="currentColor"/><path d="M8.500 13.500l3.200 3.200L18 10" fill="none" stroke="var(--dn)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>', badge: '<path d="M9 14 6 24l7-3.500L20 24l-3-10z" fill="currentColor"/><circle cx="13" cy="9.500" r="7.500" fill="currentColor"/><circle cx="13" cy="9.500" r="3" fill="var(--dn)"/>', more: '<circle cx="5" cy="13" r="3" fill="currentColor"/><circle cx="13" cy="13" r="3" fill="currentColor"/><circle cx="21" cy="13" r="3" fill="currentColor"/>' };
  var go = function (ink, on) { return '<svg class="dgo" aria-hidden="true" width="58" height="58" viewBox="0 0 50 50"><circle cx="25" cy="25" r="25" fill="' + on + '"/><path d="M20 15.500 35 25 20 34.500z" fill="' + ink + '"/></svg>'; };
  var D = document.createElement('div'); D.className = 'doors'; D.innerHTML = '<a class="door dr" href="/read/"><i class="dsc"></i><span class="dt"><b>Reading</b><small></small></span>' + go('#0d182a', '#ff9a4d') + '</a><a class="door dm" href="/math/"><i class="dsc"></i><span class="dt"><b>Math</b><small></small></span>' + go('#1c0d22', '#ffd34d') + '</a>' +
    '<div class="dtop"><h1>Atom</h1><button type="button" class="dday" data-d="today">' + FL + '<span></span></button></div><div class="dfig"></div><nav class="ddock" aria-label="Atom">' + [['locker', 'Locker'], ['today', 'Today'], ['badge', 'Badges'], ['more', 'More']].map(function (t) { return '<button type="button" data-d="' + t[0] + '"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 26 26">' + IC[t[0]] + '</svg><span>' + t[1] + '</span></button>'; }).join('') + '</nav>';
  wrap.parentNode.insertBefore(D, wrap); D.querySelector('.dfig').appendChild($('pvAtom')); R.classList.add('wdoors');

  function words() {
    var b = book(), n = unit(), rr = $('rank-read').textContent.trim(), rm = $('rank-math').textContent.trim(), s = +$('stkN').textContent || 0, no = /^Not/;
    D.querySelector('.dr small').textContent = b ? b.title : no.test(rr) ? 'Pick a story' : rr; D.querySelector('.dm small').innerHTML = no.test(rm) ? '<span>Start anywhere</span>' : '<span>' + W.P[n].name + '.</span> <span>' + rm + '</span>'; D.querySelector('.dday span').textContent = s + ' day' + (s === 1 ? '' : 's'); D.querySelector('.dday').setAttribute('aria-label', s + ' day streak. Open today');
    var left = document.querySelectorAll('#mList .mrow:not(.done)').length, t = D.querySelector('.ddock [data-d=today]'), e = t.querySelector('em'); if (left && !e) { e = document.createElement('em'); t.appendChild(e); } if (e) { if (left) e.textContent = left; else e.remove(); }
  }
  var last = '';
  function draw() {
    var w = innerWidth, h = innerHeight, wide = w > h && w >= 700, b = book(), rk = b ? P.pick(b.title) : 0, n = unit(), key = [w, h, rk, n].join(); R.classList.toggle('dwide', wide); if (key === last) return; last = key;
    [['.dr', function (B) { return P.scene(rk, B); }, P], ['.dm', function (B) { return W.scene(n, B); }, W]].forEach(function (d, i) {
      var e = D.querySelector(d[0]), r = e.getBoundingClientRect(), dw = Math.round(r.width), dh = Math.round(r.height), top = i && !wide ? 40 : 70, gr = dh * (wide ? .74 : i ? .72 : .66), S = Math.min(dw * (wide ? .44 : .5), (gr - top * .4) * .84), x = dw * (wide ? (i ? .56 : .46) : .66), y = top * .4 + (gr - top * .4) * .5, s = d[1]({ w: dw, h: dh, top: top, ground: gr, tx: 230, ty: -9, fx: x, fy: y, s: S, ph: false });
      var sc = e.querySelector('.dsc'); sc.style.background = s.base; sc.innerHTML = (i ? W : P).svg(s.list, dw, dh);
    });
    var c = D.querySelector('.dr').getBoundingClientRect(), z = wide ? Math.min(230, h * .34) : Math.min(132, h * .17), f = D.querySelector('.dfig'), x = wide ? c.right - 60 : w * .43, y = wide ? h * .44 : c.bottom - 26; f.style.cssText = 'width:' + z + 'px;height:' + z + 'px;left:' + (x - z / 2) + 'px;top:' + (y - z * .56) + 'px;transform:rotate(' + (wide ? 14 : 62) + 'deg)';
  }

  /* sheets: the old page's own pieces, borrowed while the sheet is open */
  var sheet = null;
  function shut() { if (!sheet) return; var q = sheet; sheet = null; q.lent.forEach(function (x) { x[1].parentNode ? x[1].parentNode.replaceChild(x[0], x[1]) : 0; }); q.s.remove(); q.c.remove(); }
  function open(title, nodes) {
    shut(); var c = document.createElement('div'), s = document.createElement('section'), lent = []; c.className = 'wscrim'; s.className = 'wsheet'; s.setAttribute('role', 'dialog'); s.setAttribute('aria-label', title); s.innerHTML = '<div class="wsh"><h2>' + title + '</h2><button type="button" class="wx" aria-label="Close"><svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5l14 14M19 5 5 19" stroke="currentColor" stroke-width="3.500" stroke-linecap="round"/></svg></button></div><div class="wsb"></div>';
    nodes.forEach(function (n) { if (!n) return; var mark = document.createComment('lent'); n.parentNode.replaceChild(mark, n); lent.push([n, mark]); s.lastChild.appendChild(n); }); document.body.appendChild(c); document.body.appendChild(s); sheet = { s: s, c: c, lent: lent }; c.onclick = shut; s.querySelector('.wx').onclick = shut;
  }
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') shut(); });
  D.addEventListener('click', function (e) { var b = e.target.closest('[data-d]'); if (!b) return; var k = b.dataset.d; if (k === 'locker') $('czBtn').click(); else if (k === 'today') { open('Today', [wrap.querySelector('.missions'), wrap.querySelector('.facts')]); var sn = +$('stkN').textContent || 0, sk = document.createElement('div'); sk.className = 'dstk'; sk.innerHTML = FL + '<span><b>' + (sn ? sn + ' day streak' : 'Start a streak') + '</b><small></small></span>'; sk.querySelector('small').textContent = sn || /done/i.test($('stkSub').textContent) ? $('stkSub').textContent : 'Do Reading and Math on the same day.'; sheet.s.lastChild.prepend(sk); } else if (k === 'badge') $('bdgBtn').click(); else open('More', [wrap.querySelector('footer')]); });

  words(); draw(); var t = 0, again = function () { cancelAnimationFrame(t); t = requestAnimationFrame(function () { words(); draw(); }); };
  addEventListener('resize', again); addEventListener('focus', again); addEventListener('pageshow', again); addEventListener('storage', again); [$('rank-read'), $('rank-math'), $('stkN'), $('mList')].forEach(function (n) { if (n) new MutationObserver(again).observe(n, { childList: true, characterData: true, subtree: true }); }); setTimeout(again, 700);
})();
