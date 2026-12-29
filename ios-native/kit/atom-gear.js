/* ===================== Atom's gear, drawn to match him =====================
   Every hat, pair of glasses and neck item gets the same navy outline Atom has, and a soft shadow where it
   touches him. Hats that cover the top of his head hide his antenna. Used by Reading, Math and the main page. */
window.AtomGear = (function () {
  var INK = '#1b2550', cache = {}, dp = null;
  // his head (a rounded square, tilted), and everything except his antenna
  var HEAD = '<clipPath id="agHead"><rect x="-37" y="-37" width="74" height="74" rx="22" transform="translate(184 105.6) rotate(42)"/></clipPath>';
  var GLASS = {"gq-glow":1,"gq-lens":1};   // see-through fills
  var KEEP = { halo: 1, headph: 1, earmuffs: 1, space: 1, flowers: 1, leafcrown: 1, e_hearts: 1, h_u1: 1, sc_proto: 1, h_u7_5: 1, h_u2: 1, tiara: 1 };
  // small repairs to a few drawings, and sizes for the ones that stuck out of the picture
  var FIX = {
    chef: function (v) { return '<circle cx="0" cy="-32" r="15" fill="url(#gq-wht)"/>' + v; },
    viking: function (v) { return v.replace('<path d="M-30 -24', '<path transform="translate(8 3)" d="M-30 -24').replace('<path d="M30 -24', '<path transform="translate(-8 3)" d="M30 -24'); }
  }, SIZE = { sgh3: .84, bdayhat: .9, viking: .9 };
  function base(id) { return String(id || '').replace(/^[rm]_/, ''); }
  function num(v, d) { v = parseFloat(v); return isNaN(v) ? d : v; }
  // a copy of the art as one flat color, a little bigger all around
  function flat(svg, col, grow) {
    dp = dp || new DOMParser();
    var doc = dp.parseFromString('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">' + svg + '</svg>', 'image/svg+xml'), out = [];
    if (doc.getElementsByTagName('parsererror').length) return '';
    (function walk(n, inh) {
      for (var c = n.firstElementChild; c; c = c.nextElementSibling) {
        var t = c.tagName; if (/^(defs|linearGradient|radialGradient|clipPath|mask|filter|text|animate|animateTransform|style|title)$/.test(t)) continue;
        var g = function (a, d) { return c.getAttribute(a) !== null ? c.getAttribute(a) : d; };
        var s = { f: g('fill', inh.f), k: g('stroke', inh.k), w: g('stroke-width', inh.w), o: inh.o * num(g('opacity', 1), 1), fo: num(g('fill-opacity', inh.fo), 1), so: num(g('stroke-opacity', inh.so), 1), x: inh.x + (c.getAttribute('transform') ? ' ' + c.getAttribute('transform') : ''), sc: inh.sc };
        var m = /scale\(\s*(-?[\d.]+)/.exec(c.getAttribute('transform') || ''); if (m) s.sc = inh.sc * Math.abs(+m[1]);
        if (t === 'g') { walk(c, s); continue; }
        if (!/^(path|rect|circle|ellipse|polygon|polyline|line)$/.test(t)) continue;
        if (c.querySelector('animate')) continue;
        var al = function (v) { var q = /rgba\([^)]*,\s*([\d.]+)\s*\)/.exec(v || ''); return q ? +q[1] : 1; };
        var gl = /url\(#([^)]+)\)/.exec(s.f || ''), hasF = !(gl && GLASS[gl[1]]) && s.f !== 'none' && s.o * s.fo * al(s.f) > .45, hasK = s.k && s.k !== 'none' && s.o * s.so * al(s.k) > .45;
        if (!hasF && !hasK) continue;
        var e = c.cloneNode(false); ['fill', 'stroke', 'stroke-width', 'opacity', 'fill-opacity', 'stroke-opacity', 'filter', 'id', 'class', 'style', 'transform', 'stroke-dasharray', 'clip-path'].forEach(function (a) { e.removeAttribute(a); });
        e.setAttribute('fill', hasF ? col : 'none'); e.setAttribute('stroke', col);
        e.setAttribute('stroke-width', ((hasK ? num(s.w, 1) : 0) + 2 * grow / s.sc).toFixed(2)); e.setAttribute('stroke-linejoin', 'round');
        if (!e.getAttribute('stroke-linecap')) e.setAttribute('stroke-linecap', 'round');
        var h = new XMLSerializer().serializeToString(e).replace(/ xmlns(:\w+)?="[^"]*"/g, '');
        out.push(s.x ? '<g transform="' + s.x.trim() + '">' + h + '</g>' : h);
      }
    })(doc.documentElement, { f: '#000', k: 'none', w: 1, o: 1, fo: 1, so: 1, x: '', sc: 1 });
    return out.join('');
  }
  // kind: hat, face or neck. tx: where it sits. Returns the finished art.
  function art(kind, id, tx, svg) {
    if (!svg) return ''; var b0 = base(id), nw = NEWG.art[b0]; if (nw && nw[0] === kind) { svg = nw[1]; tx = 'translate(184 105.6) rotate(42)'; } else if (kind === 'hat' && FIX[b0]) svg = FIX[b0](svg); if (!nw && kind === 'hat' && SIZE[b0]) svg = '<g transform="scale(' + SIZE[b0] + ')">' + svg + '</g>'; var key = kind + id + tx + svg.length; if (cache[key]) return cache[key];
    var m = /scale\(([\d.]+)\)/.exec(tx), sc = m ? +m[1] : 1, w = nw ? 1.7 : kind === 'face' ? 1.5 : 1.9, r = '';
    try {
      var o = flat(svg, INK, w / sc);
      var glass = base(id) === 'space', d = kind === 'hat' ? '-2.4 3.4' : kind === 'face' ? '-1 2.6' : '-1.4 3';
      if (!glass) r += '<g clip-path="url(#agHead)" opacity=".28"><g transform="translate(' + d + ')"><g transform="' + tx + '">' + o + '</g></g></g>';
      r += '<g transform="' + tx + '">' + o + '</g>';
    } catch (e) { r = ''; }
    return (cache[key] = r + '<g transform="' + tx + '">' + svg + '</g>');
  }
  function hidesAntenna(hat) { return !!hat && hat !== 'none' && !KEEP[base(hat)]; }
  // cut line: just above the top edge of his head
  var DEFS = HEAD + NEWG.defs + '<clipPath id="agNoAnt"><path d="M162.6-50V38.4L251.8 118.6L266 131V260H-10V-50Z"/></clipPath>';
  // CSS version of the same cut, for a plain picture of him
  var CUT = 'polygon(63.5% -20%,63.5% 15.6%,98.4% 48.2%,104% 53.3%,104% 106%,-4% 106%,-4% -20%)';
  // close-up box for the reward tiles: the new gear is bigger than the old
  var VBN = { hat: '108 -2 158 150', face: '122 46 124 117', neck: '94 72 130 123' };
  function vb(kind, id, old) { return NEWG.art[base(id)] ? VBN[kind] : old; }
  function clip(hat) { return hidesAntenna(hat) ? ' clip-path="url(#agNoAnt)"' : ''; }
  // color tile: his head, with the color on the metal only
  function head(css) { return '<span class="aghd"><img src="/atom-head-c.webp" alt=""><img src="/atom-head-b.webp" alt="" style="filter:' + css + '"></span>'; }
  var st = document.createElement('style'); st.textContent = '.aghd{position:relative;display:inline-block;height:50px;aspect-ratio:220/212}.aghd img{position:absolute!important;inset:0;width:100%!important;height:100%!important;margin:0!important;scale:none!important}'; document.head.appendChild(st);
  // the shared shapes, once per page
  function mount(defs) { if (document.getElementById('agDefs')) return; var add = function () { document.body.insertAdjacentHTML('afterbegin', '<svg id="agDefs" width="0" height="0" style="position:absolute" aria-hidden="true"><defs>' + (defs || '') + DEFS + '</defs></svg>'); }; if (document.body) add(); else document.addEventListener('DOMContentLoaded', add); }
  return { art: art, vb: vb, defs: DEFS, hidesAntenna: hidesAntenna, clip: clip, cut: function (hat) { return hidesAntenna(hat) ? 'clip-path:' + CUT : ''; }, head: head, mount: mount };
})();
