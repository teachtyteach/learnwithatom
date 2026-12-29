/* ===================== Boosters: rewards that change Atom's fire (how each one looks and moves is in atom-live.js) =====================
   math: [id, name, what it takes].  read: [id, name, rank needed] or [id, name, what it takes (words), test name, number].  sea: the season set, one for each season. */
window.AtomBoost = (function () {
  var B = {
    math: [['burner', 'Blue burner', 'Solved 50'], ['pixel', '8-bit', 'Streak 5'], ['volt', 'Lightning', 'QP 25'], ['ion', 'Ion drive', 'Silver V'], ['slime', 'Slime', 'Boss 1'], ['plasma', 'Plasma', 'Gold V'], ['frost', 'Deep freeze', 'Platinum V'], ['confetti', 'Confetti cannon', 'Units 5'], ['lava', 'Lava', 'Emerald V'], ['rainbow', 'Rainbow', 'Diamond V'], ['dark', 'Dark matter', 'Champion I'], ['nova', 'Supernova', 'Master']],
    read: [['candle', 'Candlelight', 1], ['ink', 'Midnight ink', 4], ['blossom', 'Cherry blossom', 7], ['fairy', 'Fairy dust', 10], ['letters', 'Loose letters', 13], ['leaves', 'Leaf storm', 16], ['music', 'Soundtrack', 20], ['hearts', 'Heart burst', 24], ['aurora', 'Northern lights', 30], ['ghost', 'Ghost story', 'Finish 2 books', 'books', 2], ['magic', 'Spellbook', 'Reach a 7-day streak', 'streak', 7], ['dragon', "Dragon's breath", 'Finish 10 books', 'books', 10]],
    sea: { math: [['bos1', 'Wolf shadow'], ['bos2', 'Mech thrusters'], ['bos3', 'Phantom flame'], ['bos4', 'Kraken bubbles']], read: [['bor0', 'Firefly trail'], ['bor1', 'Comet tail'], ['bor2', 'Snow globe'], ['bor3', 'Sunburst']] }
  };
  B.of = function (app) { return B[app].concat(B.sea[app]); };
  B.tile = function (id) { return window.AtomLive ? AtomLive.tile(id === 'none' ? '' : id) : ''; };
  B.home = function () { return B.of('read').map(function (b) { return ['r_' + b[0], b[1], ['r:j~' + b[0]], 0]; }).concat(B.of('math').map(function (b) { return ['m_' + b[0], b[1], ['m:j~' + b[0]], 0]; })); };
  return B;
})();
