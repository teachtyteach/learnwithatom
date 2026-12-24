/* Finds the article on a web page and gives back clean paragraphs. No page is ever shown, and nothing on it can run.
   readArticle(html, address) -> {"title","by","site","words","chapters":[{"title","text"}]} */
globalThis.readArticle = function (html, url) {
  var VOID = {}, RAW = {}, BLOCK = {}, SHUTP = {};
  'area base br col embed hr img input link meta param source track wbr'.split(' ').forEach(function (t) { VOID[t] = 1; });
  'script style title noscript textarea svg math template iframe object video audio select button canvas map dialog'.split(' ').forEach(function (t) { RAW[t] = 1; });
  'p div h1 h2 h3 h4 h5 h6 li ul ol dl dt dd blockquote section article main table thead tbody tr td th pre hr figure figcaption header footer aside nav form fieldset address center details summary body'.split(' ').forEach(function (t) { BLOCK[t] = 1; });
  var NAMED = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ', ensp: ' ', emsp: ' ', thinsp: ' ', shy: '', zwnj: '', zwj: '', mdash: '—', ndash: '–', lsquo: '‘', rsquo: '’', sbquo: '‚', ldquo: '“', rdquo: '”', bdquo: '„', hellip: '…', bull: '•', middot: '·', deg: '°', copy: '©', reg: '®', trade: '™', times: '×', divide: '÷', minus: '−', plusmn: '±', frac12: '½', frac14: '¼', frac34: '¾', cent: '¢', pound: '£', euro: '€', yen: '¥', sect: '§', para: '¶', laquo: '«', raquo: '»', iexcl: '¡', iquest: '¿',
    agrave: 'à', aacute: 'á', acirc: 'â', atilde: 'ã', auml: 'ä', aring: 'å', aelig: 'æ', ccedil: 'ç', egrave: 'è', eacute: 'é', ecirc: 'ê', euml: 'ë', igrave: 'ì', iacute: 'í', icirc: 'î', iuml: 'ï', ntilde: 'ñ', ograve: 'ò', oacute: 'ó', ocirc: 'ô', otilde: 'õ', ouml: 'ö', oslash: 'ø', ugrave: 'ù', uacute: 'ú', ucirc: 'û', uuml: 'ü', yacute: 'ý', szlig: 'ß', Aacute: 'Á', Eacute: 'É', Iacute: 'Í', Oacute: 'Ó', Uacute: 'Ú', Ntilde: 'Ñ', Ouml: 'Ö', Uuml: 'Ü', Auml: 'Ä', alpha: 'α', beta: 'β', pi: 'π' };
  function words(t) { var m = t.match(/\S+/g); return m ? m.length : 0; }
  function dec(t) { return t.indexOf('&') < 0 ? t : t.replace(/&(#x?[0-9a-f]+|[a-z][a-z0-9]*);?/gi, function (a, k) { if (k[0] === '#') { var n = /^#x/i.test(k) ? parseInt(k.slice(2), 16) : parseInt(k.slice(1), 10); try { return n > 0 ? String.fromCodePoint(n) : ''; } catch (e) { return ''; } } return Object.prototype.hasOwnProperty.call(NAMED, k) ? NAMED[k] : a; }); }
  function att(tag, name) { var m = new RegExp('(?:^|\\s)' + name + '\\s*=\\s*("([^"]*)"|\'([^\']*)\'|([^\\s>]+))', 'i').exec(tag); return m ? dec(m[2] !== undefined ? m[2] : m[3] !== undefined ? m[3] : m[4]) : ''; }
  html = String(html).slice(0, 4000000);

  /* 1. the page as a tree */
  var root = { t: '#', c: '', k: [], p: null }, cur = root, i = 0, n = html.length, meta = {}, title = '', ld = [];
  function text(s) { if (s) cur.k.push(s); }
  function open(t, tag) { var e = { t: t, c: '', k: [], p: cur }; if (tag) { e.c = (att(tag, 'class') + ' ' + att(tag, 'id') + ' ' + att(tag, 'role')).trim(); e.off = /(?:^|\s)hidden(?:\s|=|$)/i.test(tag.replace(/"[^"]*"|'[^']*'/g, '""')) || /display\s*:\s*none/i.test(att(tag, 'style')) || (t !== 'a' && att(tag, 'aria-hidden') === 'true'); } cur.k.push(e); return e; }
  function shut(set, stop) { for (var e = cur; e && e.p; e = e.p) { if (set[e.t]) { cur = e.p; return; } if (stop[e.t]) return; } }
  while (i < n) {
    var a = html.indexOf('<', i); if (a < 0) { text(html.slice(i)); break; }
    if (a > i) text(html.slice(i, a));
    if (html.substr(a, 4) === '<!--') { var z = html.indexOf('-->', a + 4); i = z < 0 ? n : z + 3; continue; }
    if (!/[a-z\/!?]/i.test(html[a + 1] || '')) { text('<'); i = a + 1; continue; }
    var j = a + 1, q = ''; while (j < n) { var ch = html[j]; if (q) { if (ch === q) q = ''; } else if ((ch === '"' || ch === "'") && html[j - 1] === '=') q = ch; else if (ch === '>') break; j++; if (j - a > 60000) { j = html.indexOf('>', a); if (j < 0) j = n; break; } }
    var tag = html.slice(a + 1, j), end = tag[0] === '/', name = (/^\/?([a-z][a-z0-9:-]*)/i.exec(tag) || ['', ''])[1].toLowerCase(); i = j + 1; if (!name) continue;
    if (end) { if (VOID[name]) continue; for (var e = cur; e.p && e.t !== name; e = e.p) if ((e.t === 'td' || e.t === 'article' || e.t === 'main' || e.t === 'body') && !{ table: 1, tr: 1, tbody: 1, body: 1, html: 1, main: 1, article: 1 }[name]) { e = root; break; } if (e.p) cur = e.p; continue; }
    if (name === 'meta') { var key = (att(tag, 'property') || att(tag, 'name')).toLowerCase(); if (key && !meta[key]) meta[key] = att(tag, 'content'); continue; }
    if (name === 'br') { cur.k.push({ t: 'br', c: '', k: [], p: cur }); continue; }
    if (VOID[name]) continue;
    if (RAW[name]) {
      if (/\/$/.test(tag)) continue; var re = new RegExp('</' + name + '\\s*>', 'ig'); re.lastIndex = i; var m = re.exec(html), body = html.slice(i, m ? m.index : name === 'title' ? i : n);
      if (name === 'title' && !title) title = dec(body); if (name === 'script' && /ld\+json/i.test(tag)) ld.push(body);
      if (!m && name !== 'script' && name !== 'style') continue; i = m ? m.index + m[0].length : n; text(' '); continue;
    }
    if (BLOCK[name]) { if (name === 'li') shut({ li: 1 }, { ul: 1, ol: 1 }); else if (name === 'tr') shut({ tr: 1 }, { table: 1 }); else if (name === 'td' || name === 'th') shut({ td: 1, th: 1 }, { tr: 1, table: 1 }); else if (name === 'dt' || name === 'dd') shut({ dt: 1, dd: 1 }, { dl: 1 }); else if (/^h[1-6]$/.test(name)) { shut({ h1: 1, h2: 1, h3: 1, h4: 1, h5: 1, h6: 1 }, { div: 1, section: 1, article: 1, td: 1, li: 1 }); } if (!{ td: 1, th: 1, tr: 1, tbody: 1, thead: 1 }[name]) shut({ p: 1 }, { table: 1, div: 1, section: 1, article: 1, td: 1, li: 1, blockquote: 1, button: 1 }); }
    var el = open(name, tag); if (!/\/$/.test(tag) || BLOCK[name]) cur = el;
  }

  /* 2. take out what is not the article */
  var BAD = /(?:^| )(?:ad|ads|advert\w*|sponsor\w*|promo\w*|newsletter\w*|subscri\w+|signup|sign up|social\w*|share\w*|sharing|related\w*|recirc\w*|recommend\w*|trending|popular|most read|comments?|comment\w*|disqus\w*|sidebar\w*|breadcrumbs?|cookies?|consent|menu\w*|nav|navs|navbar|navigation|footer|masthead|toolbar|pagination|pager|caption\w*|credits?|byline\w*|tags|tag list|taglist|modal|popup|overlay|skip \w+|sr only|screen reader\w*|visually hidden|visuallyhidden|toc|infobox\w*|navbox\w*|reflist|references?|hatnote|metadata|editsection|ambox|sistersitebox|noprint|ipa|rss|more stories|read more|readmore|read next|outbrain|taboola|widget\w*|donat\w*|paywall|shortdescription|mbox\w*|gallery|thumb\w*|timestamp|dateline|contentinfo|complementary|banner|search|dialog)(?= |$)/;
  function cls(c) { return c ? ' ' + c.replace(/([a-z])([A-Z])/g, '$1 $2').replace(/[^A-Za-z0-9]+/g, ' ').toLowerCase() + ' ' : ''; }
  function len(e) { if (typeof e === 'string') return e.length > 1 ? e.replace(/\s+/g, ' ').length : 0; if (e.n === undefined) { var s = 0; for (var x = 0; x < e.k.length; x++) s += len(e.k[x]); e.n = s; } return e.n; }
  var all = Math.max(1, len(root)), DROP = { nav: 1, footer: 1, aside: 1, figcaption: 1, dialog: 1, address: 1, sup: 0 };
  (function prune(e) {
    e.k = e.k.filter(function (k) {
      if (typeof k === 'string') return true; var small = len(k) < all * .4, c = cls(k.c);
      if (small && (k.off || DROP[k.t] || (c && BAD.test(c) && !/^(?:html|body|article|main)$/.test(k.t)))) return false;
      if (k.t === 'sup' && /^\s*\[?\s*(?:\d+|[a-z]|note \d+|citation needed)\s*\]?\s*$/i.test(flat(k))) return !(/\[/.test(flat(k)) || /ref|cite|note/.test(c));
      if (k.t === 'header' && small && len(k) < 600 && k.p && k.p.t !== 'article') return false;
      prune(k); return true;
    });
  })(root);
  function flat(e) { return typeof e === 'string' ? e : e.k.map(flat).join(''); }
  function links(e) { if (typeof e === 'string') return 0; if (e.t === 'a') return flat(e).trim().length; var s = 0; for (var x = 0; x < e.k.length; x++) s += links(e.k[x]); return s; }
  function hasBlock(e) { return e.k.some(function (k) { return typeof k !== 'string' && k.t !== 'br' && (BLOCK[k.t] || hasBlock(k)); }); }
  function clean(t) { return dec(t).replace(/[\u200b\u200c\u200d\ufeff\u00ad]/g, '').replace(/\[(?:\d+|[a-z]|note \d+|citation needed|edit)\]/gi, '').replace(/\([;,:\s]*\)/g, '').replace(/\(\s*[;,]\s*/g, '(').replace(/\s+/g, ' ').replace(/\s+([,.;:!?)])/g, '$1').trim(); }

  /* 3. good paragraphs, then the smallest part of the page that holds most of them */
  function good(e) { if (e.g !== undefined) return e.g; var g = 0;
    if (/^(?:p|blockquote|pre|dd)$/.test(e.t) || (/^(?:div|td|section|article|li|center|main|body)$/.test(e.t) && !hasBlock(e))) { var t = clean(flat(e)), l = t.length; if (l >= (e.t === 'li' ? 120 : 60) && links(e) < l * .4 && /[.!?:;"”’)…]/.test(t)) g = l; }
    if (!g || hasBlock(e)) { var s = 0; e.k.forEach(function (k) { if (typeof k !== 'string') s += good(k); }); /* old pages: bare text with <br><br> in a div */ var bare = 0; if (!/^(?:p|blockquote|pre|dd)$/.test(e.t)) { var own = e.k.map(function (k) { return typeof k === 'string' ? k : k.t === 'br' || BLOCK[k.t] ? '\n' : flat(k); }).join(''); own.split(/\n+/).forEach(function (x) { x = clean(x); if (x.length > 100) bare += x.length; }); } g = Math.max(g, s + (hasBlock(e) ? bare : 0)); }
    return e.g = g; }
  var total = good(root), at = root;
  for (;;) { var next = null; at.k.forEach(function (k) { if (typeof k !== 'string' && good(k) >= good(at) * .72 && (!next || good(k) > good(next))) next = k; }); if (!next || /^(?:p|blockquote|li|pre|dd|tr|td|ul|ol)$/.test(next.t) && good(next) > 0 && !hasBlock(next)) break; at = next; }

  /* 4. read it out in order */
  var out = [], line = '';
  function push(kind) { var t = clean(line); line = ''; if (t) out.push([kind, t]); }
  (function walk(e, kind) {
    e.k.forEach(function (k, x) {
      if (typeof k === 'string') { line += k; return; }
      if (k.t === 'br') { var nx = e.k[x + 1]; if (nx && typeof nx === 'string' && !nx.trim()) nx = e.k[x + 2]; if (nx && nx.t === 'br') push(kind); else line += ' '; return; }
      if (k.t === 'hr') { push(kind); return; }
      if (k.t === 'table' && good(k) < 200) { push(kind); return; }
      if ((k.t === 'ul' || k.t === 'ol') && len(k) > 0 && links(k) > len(k) * .6) { push(kind); return; }
      if (BLOCK[k.t]) { push(kind); var kd = /^h[1-6]$/.test(k.t) ? k.t : k.t === 'li' ? 'li' : /^(?:p|blockquote|pre|dd)$/.test(k.t) ? 'p' : 'div'; walk(k, kd); push(kd); return; }
      walk(k, kind);
    });
  })(at, 'div'); push('div');
  var END = /^(?:references?|see also|external links?|other websites|notes?|footnotes?|further reading|more reading|sources?|bibliography|citations?|works cited|related (?:pages|articles|stories|content|links|topics|posts|reading)|more (?:from|on|in|stories|like this)\b.*|read (?:more|next)\b.*|recommended\b.*|you (?:may|might) (?:also )?(?:like|enjoy)\b.*|most (?:read|popular)|comments?|leave a (?:reply|comment)|share this\b.*|about the authors?|topics|tags|explore more|up next)\s*:?$/i;
  var JUNK = /^(?:advertisement|advert|ad|sponsored|skip to|click here|tap here|read more|read next|see also|related:|more:|watch:|listen:|follow us|follow |share |sign up|signup|subscribe|log ?in|join our|get our|download our|photo(?:graph)?s? (?:by|:|courtesy)|image (?:by|:|credit|courtesy|source)|credit:|getty|copyright|©|all rights reserved|this article (?:was originally|originally)|continue reading|loading|print$|email$|share$|tweet$|save$|listen$|by [A-Z][\w.'’-]+ [A-Z][\w.'’-]+$|(?:published|updated|posted|last (?:updated|modified|edited))\b)/i;
  var ttl = clean(meta['og:title'] || meta['twitter:title'] || ''); var h1 = (function f(e) { if (typeof e === 'string') return ''; if (e.t === 'h1') return clean(flat(e)); for (var x = 0; x < e.k.length; x++) { var r = f(e.k[x]); if (r) return r; } return ''; })(root), site = clean(meta['og:site_name'] || meta['application-name'] || '');
  if (!ttl) ttl = h1 || clean(title); if (h1 && h1.length > 5 && ttl.indexOf(h1) === 0) ttl = h1;
  var host = String(url || '').replace(/^https?:\/\//i, '').split(/[\/?#]/)[0].replace(/^(?:www|m|amp)\./, '');
  ttl = ttl.replace(/\s+[|–—·»-]\s+[^|–—·»]{2,40}$/, function (x) { var tail = x.replace(/^\s+[|–—·»-]\s+/, '').toLowerCase(), b = host.split('.')[0]; return (site && tail === site.toLowerCase()) || tail.replace(/[^a-z0-9]/g, '').indexOf(b.replace(/-/g, '')) >= 0 || /\|/.test(x) || /^(?:wikipedia|britannica|cnn|npr|bbc|history|nasa)\b/.test(tail) ? '' : x; }).trim();
  function many(k) { return out.filter(function (o) { return o[0] === k && !END.test(o[1]); }).length; }
  var top = many('h2') < 3 && many('h3') >= 3 ? 3 : 2;
  var parts = [{ title: '', text: [] }], skip = 0, seen = {};
  out.forEach(function (o) {
    var k = o[0], t = o[1], lv = /^h/.test(k) ? +k[1] : 0;
    if (lv) { if (skip && lv > skip) return; skip = 0; if (END.test(t)) { skip = lv; return; } if (lv === 1 || t === ttl) { if (t === ttl || t === h1) return; } if (t.length > 160) { parts[parts.length - 1].text.push(t); return; } if (lv <= top) parts.push({ title: t.replace(/[.:]$/, ''), text: [] }); else parts[parts.length - 1].text.push(/[.!?:]$/.test(t) ? t : t + '.'); return; }
    if (skip) return; if (t.length < 200 && JUNK.test(t)) return; if (seen[t] && t.length > 30) return; seen[t] = 1;
    var w = words(t); if (k === 'div' && w < 6) return; if (w < 3 && !/[.!?”"]$/.test(t)) return; if (!/[A-Za-z0-9\u00c0-\uffff]/.test(t)) return;
    parts[parts.length - 1].text.push(t);
  });
  parts = parts.filter(function (p) { return p.text.length && p.text.some(function (t) { return !(/^.{1,120}\.$/.test(t) && words(t) < 6) || p.text.length > 1; }); });
  var count = parts.reduce(function (s, p) { return s + words(p.text.join(' ')); }, 0);

  /* 5. some news sites also keep the whole story in a data note */
  if (count < 150) ld.forEach(function (t) { try { (function f(o) { if (!o || typeof o !== 'object') return; if (typeof o.articleBody === 'string') { var b = o.articleBody.split(/\n+/).map(clean).filter(Boolean), w = words(b.join(' ')); if (w > count + 50) { parts = [{ title: '', text: b }]; count = w; if (o.headline) ttl = clean(String(o.headline)); } } Object.keys(o).forEach(function (k) { f(o[k]); }); })(JSON.parse(t)); } catch (e) {} });

  if (total < 250 && !(count >= 150 && ld.length)) count = 0;   // a front page or an empty app page, not an article

  /* long pieces with sections become chapters. short ones read straight through */
  if (parts.length > 2 && count > 700) { if (!parts[0].title) parts[0].title = 'Start'; }
  else parts = [{ title: '', text: [].concat.apply([], parts.map(function (p, x) { return (p.title && x ? [/[.!?:]$/.test(p.title) ? p.title : p.title + '.'] : []).concat(p.text); })) }];
  var by = clean(meta.author || meta['parsely-author'] || meta['article:author'] || meta['dc.creator'] || ''); if (/https?:|@|\//.test(by) || by.length > 80) by = '';
  return JSON.stringify({ title: (ttl || host).slice(0, 120), by: by || site || host, site: site || host, words: count, chapters: parts.map(function (p) { return { title: p.title.slice(0, 90), text: p.text.join('\n\n') }; }) });
};
