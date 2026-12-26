if (typeof queueMicrotask === 'undefined') globalThis.queueMicrotask = function (f) { Promise.resolve().then(f); };
/* A tiny stand-in for a browser page, so the website's own math, ranks and rewards code runs inside the iPhone app.
   Nothing here draws anything. The app's screens are native. */
var window = globalThis, self = globalThis;
(function () {
  function El(tag) { this.tagName = String(tag || 'div').toUpperCase(); this._c = {}; this.dataset = {}; this.innerHTML = ''; this.textContent = ''; this.value = ''; this.hidden = false; this.disabled = false; this.className = ''; this.children = []; this.childNodes = []; this.attributes = [];
    var st = {}; this.style = { setProperty: function (k, v) { st[k] = v; }, removeProperty: function (k) { delete st[k]; }, getPropertyValue: function (k) { return st[k] || ''; } }; }
  var no = function () {};
  El.prototype = { nodeType: 1, get classList() { var c = this._c; return { add: function () { for (var i = 0; i < arguments.length; i++) c[arguments[i]] = 1; }, remove: function () { for (var i = 0; i < arguments.length; i++) delete c[arguments[i]]; }, toggle: function (k, on) { if (on === undefined) on = !c[k]; if (on) c[k] = 1; else delete c[k]; return on; }, contains: function (k) { return !!c[k]; } }; },
    addEventListener: no, removeEventListener: no, dispatchEvent: no, click: no, focus: no, blur: no, select: no, remove: no, scrollIntoView: no, animate: function () { return { finished: Promise.resolve(), cancel: no }; }, showModal: no, close: no,
    setAttribute: function (k, v) { this['@' + k] = String(v); }, getAttribute: function (k) { return this['@' + k] === undefined ? null : this['@' + k]; }, removeAttribute: function (k) { delete this['@' + k]; }, hasAttribute: function (k) { return this['@' + k] !== undefined; },
    appendChild: function (e) { return e; }, append: no, prepend: no, before: no, after: no, insertBefore: function (e) { return e; }, replaceWith: no, replaceChildren: no, removeChild: no, insertAdjacentHTML: function (w, h) { this.innerHTML += h; }, insertAdjacentElement: function (w, e) { return e; }, insertAdjacentText: no,
    querySelector: function () { return new El(); }, querySelectorAll: function () { return []; }, getElementsByTagName: function () { return []; }, closest: function () { return null; }, matches: function () { return false; }, contains: function () { return false; }, cloneNode: function () { return new El(this.tagName); },
    getBoundingClientRect: function () { return { left: 0, top: 0, right: 0, bottom: 0, width: 0, height: 0, x: 0, y: 0 }; }, getContext: function () { return null; }, offsetWidth: 0, offsetHeight: 0, clientWidth: 0, scrollHeight: 0, parentNode: null, firstChild: null, nextElementSibling: null, isConnected: false, content: '', toString: function () { return ''; } };
  var ids = {}, doc = new El('document');
  doc.getElementById = function (id) { return ids[id] || (ids[id] = new El()); };
  doc.createElement = function (t) { return new El(t); }; doc.createElementNS = function (n, t) { return new El(t); }; doc.createTextNode = function () { return new El('#text'); }; doc.createDocumentFragment = function () { return new El(); };
  doc.createTreeWalker = function () { return { nextNode: function () { return null; } }; }; doc.createRange = function () { return new El(); };
  doc.body = new El('body'); doc.head = new El('head'); doc.documentElement = new El('html'); doc.cookie = ''; doc.title = 'Atom'; doc.readyState = 'complete'; doc.visibilityState = 'visible'; doc.fonts = { ready: Promise.resolve(), load: function () { return Promise.resolve(); }, add: no }; doc.activeElement = doc.body; doc.styleSheets = []; doc.referrer = '';
  globalThis.document = doc; globalThis.HTMLDialogElement = globalThis.HTMLInputElement = globalThis.SVGElement = El; globalThis.Element = globalThis.HTMLElement = globalThis.Node = El; globalThis.NodeFilter = { SHOW_TEXT: 4, FILTER_ACCEPT: 1, FILTER_REJECT: 2 };
  var mem = globalThis.__store || {}; globalThis.__store = mem;
  /* what changed since the app last asked, and changes coming from the other half of the app */
  globalThis.__changes = function () { var o = {}, c = globalThis.__touched || {}; Object.keys(c).forEach(function (k) { o[k] = Object.prototype.hasOwnProperty.call(mem, k) ? mem[k] : null; }); globalThis.__touched = {}; return JSON.stringify(o); };
  globalThis.__apply = function (t) { var o = JSON.parse(t); Object.keys(o).forEach(function (k) { if (o[k] === null) delete mem[k]; else mem[k] = o[k]; }); };
  globalThis.localStorage = { getItem: function (k) { return Object.prototype.hasOwnProperty.call(mem, k) ? mem[k] : null; }, setItem: function (k, v) { mem[k] = String(v); if (globalThis.__saved) globalThis.__saved(k); }, removeItem: function (k) { delete mem[k]; if (globalThis.__saved) globalThis.__saved(k); }, key: function (i) { return Object.keys(mem)[i] || null; }, get length() { return Object.keys(mem).length; }, clear: no };
  globalThis.sessionStorage = { getItem: function () { return null; }, setItem: no, removeItem: no };
  globalThis.location = { href: 'https://app/' + (globalThis.__app || 'math') + '/', origin: 'https://app', protocol: 'https:', host: 'app', hostname: 'app', pathname: '/' + (globalThis.__app || 'math') + '/', search: '', hash: '', reload: no, replace: no, assign: no }; globalThis.history = { replaceState: no, pushState: no, back: no };
  var nav = { userAgent: 'AtomApp', platform: 'iPhone', standalone: true, vibrate: no, onLine: false, language: 'en-US', languages: ['en-US'], maxTouchPoints: 5 }; try { Object.defineProperty(globalThis, 'navigator', { value: nav, configurable: true, writable: true }); } catch (e) { globalThis.navigator = nav; }
  globalThis.matchMedia = function (q) { return { matches: /prefers-color-scheme: dark/.test(q) ? !!globalThis.__dark : /reduce/.test(q), addEventListener: no, addListener: no, removeEventListener: no }; };
  /* nothing in here may run on its own clock: the app drives everything */
  /* small bits of housekeeping the two apps share (profile, season, unlocks) are kept in a list and run when the app asks */
  var jobs = globalThis.__jobs = [], soon = globalThis.__soon = [], MINE = /pushProfile|takeProfile|publish\(|publishLook|pushSeason|\btick\b/;
  globalThis.setTimeout = function (f, ms) { if (typeof f !== 'function') return 0; if (!ms) { if (soon.length < 400) soon.push(f); } return 0; };
  globalThis.setInterval = function (f) { if (typeof f === 'function' && (f === globalThis.pushProfile || MINE.test(String(f)))) jobs.push(f); return 0; };
  globalThis.__runSoon = function () { var n = 0; while (soon.length && n++ < 400) { try { soon.shift()(); } catch (e) {} } };
  globalThis.__runJobs = function () { jobs.forEach(function (f) { try { f(); } catch (e) {} }); };
  globalThis.clearTimeout = no; globalThis.clearInterval = no; globalThis.requestAnimationFrame = function () { return 0; }; globalThis.cancelAnimationFrame = no; globalThis.requestIdleCallback = function () { return 0; }; 
  globalThis.MutationObserver = globalThis.ResizeObserver = globalThis.IntersectionObserver = function () { this.observe = this.disconnect = this.unobserve = no; this.takeRecords = function () { return []; }; };
  globalThis.addEventListener = globalThis.removeEventListener = globalThis.dispatchEvent = globalThis.scrollTo = globalThis.scrollBy = globalThis.alert = globalThis.print = no; globalThis.confirm = function () { return false; }; globalThis.open = no;
  globalThis.getComputedStyle = function () { return { getPropertyValue: function () { return ''; } }; }; globalThis.innerWidth = 390; globalThis.innerHeight = 800; globalThis.devicePixelRatio = 3; globalThis.scrollY = 0;
  globalThis.fetch = function () { return new Promise(no); }; globalThis.Image = function () { return new El('img'); }; globalThis.CustomEvent = globalThis.Event = function (t) { this.type = t; }; globalThis.performance = globalThis.performance || { now: function () { return Date.now(); } };
  globalThis.CSS = { supports: function () { return true; }, escape: String }; globalThis.caches = undefined; globalThis.screen = { width: 390, height: 844 }; globalThis.parent = globalThis; globalThis.top = globalThis; globalThis.name = '';
  globalThis.File = globalThis.Blob = function (parts, name) { this.name = name || ''; this.text = async function () { return parts.join(''); }; };
  if (!globalThis.console) globalThis.console = { log: no, warn: no, error: no, info: no };
  var B = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  globalThis.btoa = globalThis.btoa || function (s) { var o = ''; for (var i = 0; i < s.length; i += 3) { var a = s.charCodeAt(i), b = s.charCodeAt(i + 1), c = s.charCodeAt(i + 2); o += B[a >> 2] + B[(a & 3) << 4 | b >> 4] + (i + 1 < s.length ? B[(b & 15) << 2 | c >> 6] : '=') + (i + 2 < s.length ? B[c & 63] : '='); } return o; };
  globalThis.atob = globalThis.atob || function (s) { s = String(s).replace(/=+$/, ''); var o = '', n = 0, b = 0; for (var i = 0; i < s.length; i++) { var k = B.indexOf(s[i]); if (k < 0) continue; n = n << 6 | k; b += 6; if (b >= 8) { b -= 8; o += String.fromCharCode(n >> b & 255); } } return o; };
})();
