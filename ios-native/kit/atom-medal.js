/* One struck medal for every badge in Reading and Math: a metal rim that gets better the harder it was, colored enamel, a picture, and the number it took. */
window.AtomMedal = (function () {
  var n = 0, F = 'fill="currentColor"', S = 'fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"';
  var I = {
    star: '<path ' + F + ' d="M12 2.6l2.9 5.9 6.5.9-4.7 4.6 1.1 6.5L12 17.4l-5.8 3.1 1.1-6.5L2.6 9.4l6.5-.9z"/>',
    check: '<path ' + S + ' stroke-width="3" d="M4.8 12.8l4.7 4.7L19.4 6.8"/>',
    flame: '<path ' + F + ' d="M12.4 1.8c.7 3.5 5.9 6.300 5.900 11.800a6.300 6.300 0 0 1-12.600.300c0-2.300 1.100-3.900 2.300-5.200.3 1.500 1 2.300 1.900 2.700-.3-3.900.4-7.100 2.500-9.600z"/>',
    target: '<circle cx="12" cy="12" r="9" ' + S + '/><circle cx="12" cy="12" r="4.600" ' + S + '/><circle cx="12" cy="12" r="1.300" ' + F + '/>',
    layers: '<path ' + F + ' d="M12 2.500l9.500 5L12 12.500 2.500 7.500z"/><path ' + S + ' d="M3.500 12.200L12 16.700l8.500-4.500M3.500 16.500L12 21l8.500-4.500"/>',
    cal: '<path ' + F + ' fill-rule="evenodd" d="M7 2.500a1.200 1.200 0 0 1 1.200 1.200V5h7.600V3.700a1.200 1.200 0 0 1 2.400 0V5H19a2.500 2.500 0 0 1 2.500 2.500V19a2.500 2.500 0 0 1-2.500 2.500H5A2.500 2.500 0 0 1 2.500 19V7.500A2.500 2.500 0 0 1 5 5h.8V3.700A1.200 1.200 0 0 1 7 2.500zM5 10v8.600c0 .3.200.5.5.5h13c.3 0 .5-.2.5-.5V10z"/><path ' + S + ' stroke-width="1.900" d="M8.600 14.500l2.400 2.300 4.400-4.300"/>',
    bolt: '<path ' + F + ' d="M13.600 1.800L4.300 13.700h6.200l-1.200 8.500 9.400-12.300h-6.300z"/>',
    map: '<path ' + F + ' d="M12 1.800a7.200 7.200 0 0 1 7.200 7.200c0 5-7.200 13.200-7.200 13.200S4.800 14 4.800 9A7.200 7.200 0 0 1 12 1.800zm0 4.400a2.800 2.800 0 1 0 0 5.600 2.800 2.800 0 0 0 0-5.600z"/>',
    test: '<path ' + F + ' fill-rule="evenodd" d="M6 2h8.500L20 7.500V20a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2zm10.900 9.200l-1.700-1.700-4.400 4.500-2-2-1.700 1.700 3.700 3.700z"/>',
    book: '<path ' + F + ' d="M11 5.300C9.200 3.900 6.500 3.500 2.500 3.500v15c4 0 6.700.500 8.500 2zM13 5.300c1.800-1.400 4.500-1.800 8.500-1.800v15c-4 0-6.700.500-8.500 2z"/>',
    cap: '<path ' + F + ' d="M12 3.500L1.500 9 12 14.500 20 10.300V16h1.900V9.300zM5.500 12.800v4c1.500 1.600 3.800 2.500 6.500 2.500s5-.900 6.500-2.500v-4L12 16.200z"/>',
    glass: '<circle cx="10.200" cy="10.200" r="6.700" ' + S + '/><path ' + S + ' stroke-width="3.200" d="M15.400 15.400l5.400 5.400"/>',
    shield: '<path ' + F + ' d="M12 1.800l8.500 3v6.500c0 5.200-3.500 9-8.500 10.900-5-1.900-8.500-5.700-8.500-10.900V4.800z"/>',
    chip: '<path ' + F + ' fill-rule="evenodd" d="M7 5h10a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2zm2 4v6h6V9z"/><path ' + S + ' stroke-width="1.900" d="M9 2.200V5M15 2.200V5M9 19v2.800M15 19v2.800M2.200 9H5M2.200 15H5M19 9h2.800M19 15h2.800"/>',
    clock: '<circle cx="12" cy="12" r="9" ' + S + '/><path ' + S + ' d="M12 6.800V12l3.700 2.300"/>',
    books: '<path ' + F + ' d="M3 4h4.500v16.500H3zM9 6.500h4v14H9zM14.300 5.300l3.900-1 4 15.300-3.900 1z"/>',
    pen: '<path ' + F + ' d="M16.700 2.900l4.400 4.400L8.300 20.100l-5.500 1.100 1.100-5.500z"/>',
    crown: '<path ' + F + ' d="M2.500 6.500l5 4L12 3.500l4.500 7 5-4-1.800 11H4.300zM4.500 19h15v2h-15z"/>',
    flag: '<path ' + F + ' d="M4.500 2h2v1.300c4-1.800 7.500 2 13 .2v10c-5.500 1.800-9-2-13-.2V22h-2z"/>',
    gem: '<path ' + F + ' d="M6.500 3h11L22 9 12 21.500 2 9z"/>',
    cup: '<path ' + F + ' d="M7 2.500h10v2h3.500c0 4.500-1.500 7-4.300 7.600-.8 1.400-1.900 2.300-3.200 2.600v3.300h3.500v3.500h-9V18H11v-3.300c-1.300-.3-2.400-1.200-3.200-2.600C5 11.500 3.500 9 3.500 4.500H7zm0 4H5.600c.2 1.600.7 2.700 1.500 3.300zm10 0v3.300c.8-.6 1.300-1.700 1.500-3.300z"/>',
    pages: '<path ' + S + ' stroke-width="2.700" d="M4.500 5.500h15M4.500 10h15M4.500 14.500h15M4.500 19h9"/>',
    bars: '<path ' + F + ' d="M3.500 12h4v9h-4zM10 7.500h4V21h-4zM16.500 3h4v18h-4z"/>',
    eye: '<path ' + F + ' fill-rule="evenodd" d="M12 5c5 0 8.700 3.300 10.500 7-1.800 3.700-5.500 7-10.500 7S3.300 15.700 1.500 12C3.300 8.300 7 5 12 5zm0 3a4 4 0 1 0 0 8 4 4 0 0 0 0-8z"/>',
    leaf: '<path ' + F + ' d="M20.500 3c.8 9.500-3 15.500-9.500 15.500-1.500 0-2.800-.4-3.800-1.100L4.600 21 3 19.500l3-3.600C3 8.500 10.500 3.500 20.500 3z"/>',
    moon: '<path ' + F + ' d="M14.500 2.500a9.700 9.700 0 1 0 7 14.200A8.300 8.300 0 0 1 14.500 2.500z"/>',
    snow: '<path ' + S + ' d="M12 2v20M3.300 7l17.400 10M20.700 7L3.300 17M9.500 3.800L12 6.200l2.500-2.400M9.500 20.200l2.500-2.400 2.500 2.400"/>',
    heart: '<path ' + F + ' d="M12 21C5.500 16.500 2 13 2 8.700 2 5.600 4.300 3.500 7 3.500c2 0 3.900 1 5 3 1.100-2 3-3 5-3 2.700 0 5 2.100 5 5.200 0 4.300-3.500 7.800-10 12.300z"/>',
    pi: '<path ' + S + ' stroke-width="2.800" d="M4 7.500C5 6 6 5.500 8 5.500h12M9 5.500c0 6-.7 10-3 13M15.500 5.500v9.500c0 2.500 1.500 3.800 4 2.800"/>',
    flower: '<g ' + F + '><circle cx="12" cy="6" r="3.800"/><circle cx="17.700" cy="10.200" r="3.800"/><circle cx="15.500" cy="17" r="3.800"/><circle cx="8.500" cy="17" r="3.800"/><circle cx="6.300" cy="10.200" r="3.800"/></g>',
    globe: '<circle cx="12" cy="12" r="9.300" ' + S + ' stroke-width="2"/><path ' + S + ' stroke-width="2" d="M2.700 12h18.600M12 2.700c5 5.600 5 13 0 18.600M12 2.700c-5 5.600-5 13 0 18.600"/>',
    sun: '<circle cx="12" cy="12" r="4.700" ' + F + '/><path ' + S + ' d="M12 1.800v2.400M12 19.800v2.400M1.800 12h2.400M19.800 12h2.400M4.800 4.800l1.700 1.700M17.500 17.500l1.700 1.700M4.800 19.200l1.700-1.700M17.500 6.500l1.700-1.700"/>'
  };
  var ONE = { first: ['star', 0], c1000: ['check', 2], learnAll: ['cap', 3], perfect: ['star', 2], master: ['crown', 3], mission: ['flag', 1], gold: ['shield', 2], diamond: ['gem', 3], champ: ['cup', 2], w10k: ['pages', 0], w100k: ['pages', 2], w1m: ['pages', 3], steady: ['bars', 1], day5k: ['cup', 2],
    ev_patch: ['leaf', 1], ev_spooky: ['moon', 1], ev_thanks: ['leaf', 1], ev_snow: ['snow', 1], ev_fresh: ['star', 1], ev_hearts: ['heart', 1], ev_piday: ['pi', 1], ev_bloom: ['flower', 1], ev_earth: ['globe', 1], ev_summer: ['sun', 1] };
  var MANY = { streak: ['flame', 10, 20, 99], c: ['check', 250, 1000, 2500], days: ['cal', 14, 42, 100], str: ['flame', 14, 42, 100], rapid: ['bolt', 15, 25, 35], surv: ['layers', 10, 25, 99], place: ['map', 5, 10, 99], topic: ['target', 9, 99, 99], unit: ['layers', 1, 10, 99], test: ['test', 1, 5, 10], learn: ['book', 10, 30, 99], myst: ['glass', 5, 15, 30], boss: ['shield', 1, 4, 9], robot: ['chip', 1, 2, 10], hour: ['clock', 10, 50, 99], book: ['books', 5, 25, 50], journal: ['pen', 1, 99, 99] };
  var METAL = [['#f0b98a', '#b06a34', '#7a431c'], ['#f4f7fb', '#a9b4c4', '#6d7889'], ['#ffe9a3', '#dda520', '#94640a'], ['#cfe8ff', '#5b8fd6', '#2a4d8f']];
  function kind(id) {
    if (ONE[id]) return ONE[id]; var m = /^([a-z]+?)(\d+)$/i.exec(id), k = m && MANY[m[1]], v = m ? +m[2] : 0;
    return k ? [k[0], v >= k[3] ? 3 : v >= k[2] ? 2 : v >= k[1] ? 1 : 0] : /^wk_/.test(id) ? ['cal', 1] : /^s_/.test(id) ? ['eye', 1] : ['star', 1];
  }
  var EDGE = (function () { var p = ''; for (var i = 0; i < 144; i++) { var a = i / 144 * 2 * Math.PI, d = 30 * (.965 + .035 * Math.cos(a * 18)); p += (i ? 'L' : 'M') + (32 + d * Math.sin(a)).toFixed(2) + ' ' + (32 - d * Math.cos(a)).toFixed(2); } return p + 'z'; })();
  /* id, the number for the plate ('' for none), enamel color, earned or not, size in px */
  function svg(id, mark, color, on, size) {
    var k = kind(id), m = METAL[k[1]], u = 'amd' + (++n), num = /^ev_|^perfect$/.test(id) ? '' : (String(mark == null ? '' : mark).match(/^\d[\d.]*[kKM]?/) || [''])[0], up = num && num !== '1';
    var w = 9 + num.length * 5.6, ink = 'var(--muted)', line = 'var(--line)';
    return '<svg class="amd" viewBox="0 0 64 64" width="' + size + '" height="' + size + '" aria-hidden="true">' +
      (on ? '<defs><linearGradient id="' + u + '" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="' + m[0] + '"/><stop offset=".5" stop-color="' + m[1] + '"/><stop offset="1" stop-color="' + m[2] + '"/></linearGradient><linearGradient id="' + u + 'b" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="' + m[0] + '"/><stop offset=".5" stop-color="' + m[1] + '"/><stop offset="1" stop-color="' + m[2] + '"/></linearGradient><linearGradient id="' + u + 'c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".34"/><stop offset=".55" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>' : '') +
      '<path d="' + EDGE + '" ' + (on ? 'fill="url(#' + u + ')"' : 'style="fill:' + line + '"') + '/><circle cx="32" cy="32" r="26.500" ' + (on ? 'fill="url(#' + u + 'b)"' : 'style="fill:' + ink + ';opacity:.12"') + '/>' +
      '<circle cx="32" cy="32" r="24" ' + (on ? 'style="fill:' + color + '"' : 'style="fill:var(--card,var(--surface))"') + '/>' + (on ? '<circle cx="32" cy="32" r="24" fill="url(#' + u + 'c)"/>' : '') +
      '<g transform="translate(20 ' + (up ? 16.500 : 20) + ')" style="color:' + (on ? '#fff' : ink) + (on ? '' : ';opacity:.45') + '">' + I[k[0]] + '</g>' +
      (up ? '<rect x="' + (32 - w / 2) + '" y="45.500" width="' + w + '" height="13" rx="6.500" ' + (on ? 'fill="' + m[1] + '" stroke="' + m[2] + '"' : 'style="fill:var(--bg,var(--paper));stroke:' + line + '"') + '/><text x="32" y="55.300" text-anchor="middle" font-family="ui-rounded,system-ui,sans-serif" font-weight="800" font-size="10" style="fill:' + (on ? '#1b1712' : ink) + '">' + num + '</text>' : '') + '</svg>';
  }
  return { svg: svg };
})();
