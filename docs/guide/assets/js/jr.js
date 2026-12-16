/* ------------------------------------------------------------------
   Analogizer Jr. — pixel-art mascot engine.

   A cartridge-shaped character drawn on a 40 x 38 pixel grid. Body,
   brows, eyes, mouth, arms, props and floating effects are separate
   layers, so a pose is only a recipe:
       { eyes: 'happy', mouth: 'grin', arms: { R: 'thumbs' }, fx: ['sparks'] }
   Everything renders to inline SVG rectangles: no images, no libraries.

   API
     Jr.create(host, { track, blink, sleep, xmas }) -> instance
        .set(pose)            show a pose
        .react(pose, ms)      show a pose, then fall back to idle
        .talk(ms)             animate the mouth for ms milliseconds
        .look(dx, dy)         eyes, -1..1 (when the pose allows it)
        .destroy()
     Jr.POSES                 pose table (with English / Spanish labels)
     Jr.isXmas()              true from 1 December to 6 January (the Santa-hat look)
   Christmas look: every pose also exists with a Santa hat, white brows and a white
   beard. It is chosen by the date of the visitor's browser; add ?xmas=1 (or ?xmas=0)
   to any page address to force it on (or off) for the rest of the browsing session.
   Original sprite, inspired by the Analogizer cartridge character.
   ------------------------------------------------------------------ */
(function () {
  'use strict';
  const W = 40, H = 38, OX = 4, OY = 4;      // canvas size and offset of the local grid
  function xmasNow() {                          // 1 Dec .. 6 Jan, or the ?xmas=1|0 override
    let o = null;
    try {
      const m = /[?&]xmas=([^&#]*)/.exec(location.search);
      if (m) { o = m[1]; sessionStorage.setItem('jr-xmas', o); } else o = sessionStorage.getItem('jr-xmas');
    } catch (e) { /* no storage / no location: use the date */ }
    if (o === '1' || o === 'on') return true;
    if (o === '0' || o === 'off') return false;
    const d = new Date(), mo = d.getMonth() + 1;
    return mo === 12 || (mo === 1 && d.getDate() <= 6);
  }
  const REDUCED = !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);
  const PAL = {
    k: '#0b0905', a: '#ffc10e', o: '#ff9800', y: '#ffe94a', w: '#ffffff', r: '#ff5a5f', R: '#ff3b30',
    b: '#2f6bff', p: '#ff7eb6', s: '#8fd8ff', g: '#aeb7c9', G: '#5d667a', c: '#38e0e0', m: '#ff55d6', n: '#3bd67f', H: '#d50000'
  };

  /* ---------------- layers of pixels ---------------- */
  function Layer() { this.m = {}; }
  const P = Layer.prototype;
  P.set = function (x, y, c) { this.m[x + ',' + y] = c; return this; };
  P.has = function (x, y) { return (x + ',' + y) in this.m; };
  P.del = function (x, y) { delete this.m[x + ',' + y]; return this; };
  P.rect = function (x, y, w, h, c) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(x + i, y + j, c); return this; };
  P.blob = function (x, y, w, h, c) {            // rectangle with rounded corners
    this.rect(x, y, w, h, c);
    if (w >= 3 && h >= 3) { this.del(x, y); this.del(x + w - 1, y); this.del(x, y + h - 1); this.del(x + w - 1, y + h - 1); }
    return this;
  };
  P.pts = function (list, c) { for (let i = 0; i < list.length; i += 2) this.set(list[i], list[i + 1], c); return this; };
  P.line = function (x0, y0, x1, y1, c, t) {
    t = t || 1;
    const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
    let err = dx + dy;
    for (;;) {
      this.rect(x0, y0, t, t, c);
      if (x0 === x1 && y0 === y1) break;
      const e2 = 2 * err;
      if (e2 >= dy) { err += dy; x0 += sx; }
      if (e2 <= dx) { err += dx; y0 += sy; }
    }
    return this;
  };
  P.pat = function (x, y, rows) {                // rows of palette letters, '.' is empty
    rows.forEach((r, j) => { for (let i = 0; i < r.length; i++) if (r[i] !== '.' && r[i] !== ' ') this.set(x + i, y + j, r[i]); });
    return this;
  };
  P.outline = function (c) {                     // 1 px outline around whatever is drawn
    const add = [];
    Object.keys(this.m).forEach(k => {
      const p = k.split(','), x = +p[0], y = +p[1];
      for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if ((i || j) && !this.has(x + i, y + j)) add.push([x + i, y + j]);
    });
    add.forEach(a => this.set(a[0], a[1], c));
    return this;
  };
  P.mirror = function () {                       // the sprite is 32 wide: x -> 31 - x
    const L = new Layer();
    Object.keys(this.m).forEach(k => { const p = k.split(','); L.set(31 - p[0], +p[1], this.m[k]); });
    return L;
  };
  P.rects = function () {
    const rows = {};
    Object.keys(this.m).forEach(k => { const p = k.split(','); (rows[p[1]] = rows[p[1]] || []).push([+p[0], this.m[k]]); });
    const runs = [];
    Object.keys(rows).forEach(y => {
      const r = rows[y].sort((a, b) => a[0] - b[0]);
      let i = 0;
      while (i < r.length) {
        let j = i;
        while (j + 1 < r.length && r[j + 1][0] === r[j][0] + 1 && r[j + 1][1] === r[i][1]) j++;
        runs.push({ x: r[i][0], y: +y, w: j - i + 1, h: 1, c: r[i][1] });
        i = j + 1;
      }
    });
    runs.sort((a, b) => a.y - b.y);
    const open = {}, out = [];
    runs.forEach(r => {
      const key = r.x + ':' + r.w + ':' + r.c, prev = open[key];
      if (prev && prev.y + prev.h === r.y) prev.h++; else { open[key] = r; out.push(r); }
    });
    return out;
  };
  P.svg = function () {
    return this.rects().map(r => '<rect x="' + (r.x + OX) + '" y="' + (r.y + OY) + '" width="' + r.w + '" height="' + r.h + '" fill="' + (PAL[r.c] || r.c) + '"/>').join('');
  };
  const svgOf = L => L.svg();

  /* ---------------- body: label, logo and cartridge ---------------- */
  function body() {
    const L = new Layer();
    L.rect(2, 2, 28, 7, 'k').rect(3, 3, 26, 5, 'o').rect(3, 3, 1, 5, 'y').rect(3, 7, 26, 1, 'y');
    L.pat(5, 3, ['...kky...', '..kkoky..', '.kkyooky.', 'kkkkkkkky']);
    L.rect(5, 8, 22, 23, 'k').rect(6, 9, 20, 21, 'a').rect(6, 9, 1, 21, 'o');
    L.rect(7, 28, 2, 2, 'y').rect(23, 28, 2, 2, 'y').rect(9, 28, 1, 2, 'o').rect(22, 28, 1, 2, 'o').rect(9, 28, 14, 1, 'o');
    return L;
  }
  function shadow() {
    return '<rect x="' + (8 + OX) + '" y="' + (31 + OY) + '" width="16" height="1" fill="#000" fill-opacity=".35"/>' +
           '<rect x="' + (10 + OX) + '" y="' + (32 + OY) + '" width="12" height="1" fill="#000" fill-opacity=".25"/>';
  }

  /* ---------------- face parts (absolute local coordinates) ---------------- */
  const EYE_L = {                                 // big eye: 6 x 6 at (10,13)
    open: () => new Layer().pat(10, 13, ['.kkkk.', 'kkkkkk', 'kkkkkk', 'kkkkkk', 'kkkkkk', '.kkkk.'])
      .pts([11, 14, 11, 15, 14, 17], 'w').set(11, 17, 'y'),
    blink: () => new Layer().pat(10, 17, ['kkkkkk', '.kkkk.']),
    happy: () => new Layer().pat(10, 15, ['.kkkk.', 'kk..kk']),
    wide: () => new Layer().pat(10, 13, ['.kkkk.', 'kwwwwk', 'kwkkwk', 'kwkkwk', 'kwwwwk', '.kkkk.']),
    heart: () => new Layer().pat(9, 14, ['.pp.pp.', 'ppppppp', 'ppppppp', '.ppppp.', '..ppp..', '...p...']),
    sleep: () => new Layer().pat(10, 17, ['k....k', '.kkkk.'])
  };
  const EYE_R = {                                 // small eye: 5 x 5 at (17,14)
    open: () => new Layer().pat(17, 14, ['.kkk.', 'kkkkk', 'kkkkk', 'kkkkk', '.kkk.'])
      .pts([18, 15, 18, 16, 20, 17], 'w').set(18, 17, 'y'),
    blink: () => new Layer().pat(17, 17, ['kkkkk', '.kkk.']),
    happy: () => new Layer().pat(17, 16, ['.kkk.', 'kk.kk']),
    wide: () => new Layer().pat(17, 14, ['.kkk.', 'kwwwk', 'kwkwk', 'kwwwk', '.kkk.']),
    heart: () => new Layer().pat(17, 15, ['pp.pp', 'ppppp', '.ppp.', '..p..']),
    sleep: () => new Layer().pat(17, 17, ['k...k', '.kkk.'])
  };
  const BROW_L = {
    idle: () => new Layer().pts([11, 10, 12, 10, 13, 10, 10, 11, 14, 11], 'k'),
    up: () => new Layer().rect(10, 10, 5, 1, 'k'),
    worry: () => new Layer().pts([10, 11, 11, 11, 12, 11, 13, 10, 14, 10], 'k'),
    flat: () => new Layer().rect(10, 11, 5, 1, 'k'),
    quiz: () => new Layer().rect(10, 10, 5, 1, 'k')
  };
  const BROW_R = {
    idle: () => new Layer().pts([16, 11, 17, 11, 18, 11, 19, 11, 20, 12, 21, 12], 'k'),
    up: () => new Layer().rect(17, 11, 5, 1, 'k'),
    worry: () => new Layer().pts([17, 11, 18, 11, 19, 12, 20, 12, 21, 12], 'k'),
    flat: () => new Layer().rect(17, 12, 5, 1, 'k'),
    quiz: () => new Layer().pts([17, 13, 18, 13, 19, 12, 20, 12, 21, 12], 'k')
  };
  const ARC = [8, 16, 8, 17, 8, 18, 9, 19, 10, 20, 11, 20, 12, 21, 13, 21, 14, 22, 15, 22, 16, 22, 17, 22, 18, 22, 19, 22, 20, 22, 21, 22, 22, 22, 23, 22, 24, 21, 25, 20, 25, 19, 24, 19];
  function smileBase(noDash) {
    const L = new Layer().pts(ARC, 'k').pts([7, 14, 8, 14, 7, 15], 'k');   // arc + cheek tick
    L.rect(15, 23, 8, 1, 'k');
    if (!noDash) L.rect(18, 25, 5, 1, 'k');
    return L;
  }
  const MOUTH = {
    smile: nd => smileBase(nd),
    mid: nd => smileBase(nd).rect(12, 20, 13, 1, 'k'),
    grin: nd => smileBase(nd).rect(12, 20, 13, 1, 'k').rect(14, 21, 10, 1, 'k').rect(16, 21, 6, 1, 'r'),
    o: () => new Layer().pat(14, 20, ['.kk.', 'kkkk', 'kkkk', '.kk.']),
    smirk: () => new Layer().rect(15, 22, 5, 1, 'k').set(20, 21, 'k').set(21, 20, 'k'),
    flat: () => new Layer().rect(13, 22, 6, 1, 'k'),
    frown: () => new Layer().pat(12, 21, ['..kkkk..', '.k....k.', 'k......k']),
    wavy: () => new Layer().pat(12, 21, ['k.k.k.k.', '.k.k.k.k']),
    zz: () => new Layer().pat(14, 21, ['.kk.', 'k..k', '.kk.'])
  };
  const TALK = { smile: ['smile', 'mid', 'grin', 'mid'], grin: ['grin', 'mid', 'smile', 'mid'], frown: ['frown', 'o', 'frown', 'flat'], wavy: ['wavy', 'o', 'wavy', 'flat'], o: ['o', 'flat', 'o', 'smirk'], smirk: ['smirk', 'o', 'flat', 'o'], flat: ['flat', 'o', 'flat', 'smirk'], zz: ['zz', 'o', 'zz', 'flat'] };

  /* ---------------- arms (right side; the left side is a mirror) ---------------- */
  function arm(kind) {
    const B = new Layer(), F = new Layer();       // B: behind the body, F: in front of it
    switch (kind) {
      case 'rest': B.rect(27, 19, 2, 6, 'a'); break;
      case 'hold': B.line(26, 23, 29, 21, 'a', 2); break;
      case 'upS': B.line(26, 22, 29, 18, 'a', 2).blob(28, 13, 4, 5, 'a'); break;
      case 'waveA': B.line(26, 23, 29, 17, 'a', 2).blob(28, 12, 5, 5, 'a'); break;
      case 'waveB': B.line(26, 23, 30, 17, 'a', 2).blob(30, 12, 5, 5, 'a'); break;
      case 'upA': B.line(26, 22, 31, 14, 'a', 2).blob(30, 9, 5, 5, 'a'); break;
      case 'upB': B.line(26, 22, 32, 15, 'a', 2).blob(31, 10, 5, 5, 'a'); break;
      case 'thumbs': B.line(26, 23, 30, 22, 'a', 2).blob(29, 18, 6, 5, 'a').rect(29, 14, 3, 5, 'a').rect(31, 20, 4, 1, 'o').rect(31, 22, 3, 1, 'o'); break;
      case 'point': B.line(26, 22, 31, 22, 'a', 2).blob(30, 20, 4, 4, 'a').rect(34, 21, 2, 2, 'a'); break;
      case 'pointB': B.line(26, 22, 31, 22, 'a', 2).blob(30, 20, 4, 4, 'a').rect(34, 21, 2, 2, 'a').rect(33, 21, 1, 2, 'a'); break;
      case 'pointUp': B.line(26, 24, 30, 23, 'a', 2).blob(29, 19, 5, 5, 'a').rect(30, 13, 2, 7, 'a').rect(31, 21, 3, 1, 'o').rect(31, 23, 2, 1, 'o'); break;
      case 'shrug': B.line(26, 25, 31, 23, 'a', 2).rect(31, 20, 5, 4, 'a').pts([31, 19, 33, 19, 35, 19], 'a'); break;
      case 'chin': F.line(26, 29, 23, 26, 'a', 2).blob(19, 23, 5, 5, 'a').rect(20, 26, 3, 1, 'o'); break;
      default: break;
    }
    B.outline('k'); F.outline('k');
    return { B, F };
  }
  const armCache = {};
  function armOf(kind, side) {
    const key = kind + side;
    if (!armCache[key]) { const a = arm(kind); armCache[key] = side === 'L' ? { B: a.B.mirror(), F: a.F.mirror() } : a; }
    return armCache[key];
  }

  /* ---------------- props held in front ---------------- */
  const PROPS = {
    mag: () => {                                  // magnifier in the right hand
      const L = new Layer();
      L.line(30, 17, 28, 20, 'o', 2).outline('k');
      const ring = new Layer().pat(29, 10, ['.GGGGG.', 'GwwsssG', 'GwssssG', 'GsssssG', 'GsssssG', 'GsssssG', '.GGGGG.']).outline('k');
      const hand = new Layer().blob(26, 18, 4, 4, 'a').outline('k');
      Object.keys(ring.m).forEach(k => { const p = k.split(','); L.set(+p[0], +p[1], ring.m[k]); });
      Object.keys(hand.m).forEach(k => { const p = k.split(','); L.set(+p[0], +p[1], hand.m[k]); });
      return L;
    },
    pad: () => {                                  // gamepad in both hands
      const L = new Layer();
      L.blob(9, 25, 14, 4, 'g').pts([12, 25, 11, 26, 12, 26, 13, 26, 12, 27], 'G').set(19, 27, 'R').set(21, 26, 'b').rect(15, 27, 2, 1, 'G');
      L.outline('k');
      const hands = new Layer().rect(7, 25, 3, 4, 'a').rect(22, 25, 3, 4, 'a').outline('k');
      Object.keys(hands.m).forEach(k => { const p = k.split(','); L.set(+p[0], +p[1], hands.m[k]); });
      return L;
    },
    crt: () => {                                  // tiny CRT with colour bars
      const L = new Layer();
      L.rect(28, 11, 8, 7, 'g').rect(29, 12, 1, 3, 'w').rect(30, 12, 1, 3, 'y').rect(31, 12, 1, 3, 'c').rect(32, 12, 1, 3, 'n').rect(33, 12, 1, 3, 'm').rect(34, 12, 1, 3, 'R');
      L.pts([29, 15, 31, 15, 33, 15], 'b').pts([30, 15, 32, 15, 34, 15], 'k').set(34, 16, 'R').rect(30, 18, 4, 1, 'G');
      L.outline('k');
      const hand = new Layer().blob(29, 19, 4, 4, 'a').outline('k');
      Object.keys(hand.m).forEach(k => { const p = k.split(','); L.set(+p[0], +p[1], hand.m[k]); });
      return L;
    }
  };

  /* ---------------- floating effects ---------------- */
  const spark = (x, y) => new Layer().pts([x, y - 1, x - 1, y, x + 1, y, x, y + 1], 'y').set(x, y, 'w');
  const FX = {
    q: () => '<g class="fx-bob">' + svgOf(new Layer().pat(31, -3, ['.www.', 'w...w', '....w', '...w.', '..w..', '.....', '..w..'])) + '</g>',
    excl: () => '<g class="fx-bob">' + svgOf(new Layer().pat(33, -3, ['yy', 'yy', 'yy', 'yy', '..', 'yy', 'yy'])) + '</g>',
    dots: () => ['d1', 'd2', 'd3'].map((c, i) => '<g class="' + c + '">' + svgOf(new Layer().rect(28 + i * 3, -1, 2, 2, 'w')) + '</g>').join(''),
    zzz: () => '<g class="z1">' + svgOf(new Layer().pat(30, 4, ['wwww', '..w.', '.w..', 'wwww'])) + '</g><g class="z2">' + svgOf(new Layer().pat(31, -3, ['wwwww', '...w.', '..w..', '.w...', 'wwwww'])) + '</g>',
    hearts: () => '<g class="h1">' + svgOf(new Layer().pat(31, -4, ['.p.p.', 'ppppp', '.ppp.', '..p..'])) + '</g><g class="h2">' + svgOf(new Layer().pat(-2, -2, ['.p.p.', 'ppppp', '.ppp.', '..p..'])) + '</g>',
    sparks: () => '<g class="tw1">' + svgOf(spark(0, 0)) + '</g><g class="tw2">' + svgOf(spark(33, 3)) + '</g><g class="tw3">' + svgOf(spark(-2, 15)) + '</g>',
    spark1: () => '<g class="tw1">' + svgOf(spark(33, 2)) + '</g>',
    spark2: () => '<g class="tw1">' + svgOf(spark(34, 11)) + '</g>',
    spark3: () => '<g class="tw2">' + svgOf(spark(32, 4)) + '</g>',
    sweat: () => '<g class="fx-bob">' + svgOf(new Layer().pat(28, 12, ['.s.', 'sss', 'sss', '.s.'])) + '</g>',
    bulb: () => svgOf(new Layer().pat(31, -4, ['.yyy.', 'yywyy', 'yyyyy', '.yyy.', '.ggg.', '..G..'])) + '<g class="tw1">' + svgOf(new Layer().pts([29, -2, 29, -4, 30, -3], 'y')) + '</g>',
    cross: () => '<g class="tw1">' + svgOf(new Layer().pat(31, 5, ['..R..', '..R..', 'RR.RR', '..R..', '..R..'])) + '</g>'
  };


  /* ---------------- Christmas look: Santa hat, white brows and beard ---------------- */
  const XM = (function () {
    const HAT = { x: 2, y: -9, rows: ["............RRRRRRRRRRRR..........", ".........RRRRRRRRRRRRRRRR.........", ".......RRRRRRRRRRRRHHHHRRR........", "......RRRRRRRRRRHHHHHHHHRR........", "....RRRRRRRRRRRHHHHHHHkkRR...kkk..", "...RRRRRRRRRRHHHHHHHHk..kRRRH.wwk.", "..RRRRRRRRRRRHHHHHHHHk....HHwwwwgk", "..RRRRRRRRRRHHHHHHHHHk.....Hwwwwgk", ".RRRRRRRRRRRHHHHHHHHHHHkk...Hgggk.", ".wwwwwwwwwwwwwwwwwwwwwgggkk..kkk..", "wwwwwwwwwwwwwwwwwwwwwwwwwggk......"] };
    const BEARD = { x: 7, y: 13, rows: ["ww.................", "..w................", ".w.................", "w.w................", "w.w................", "w.w..............ww", "ww.wwwwwwwwwwwwww.w", ".ww...............w", "..www.............w", "....www..........wg", "......ww........wwg", ".......wwwwwwwwwwg.", "........wwwwwwwg...", "....ww.wwwwwg......", "....wwwwwwwg.......", "......wwwwg........"] };
    const OVER = [[18, 25, "w"], [19, 25, "w"], [20, 25, "w"], [21, 25, "w"], [22, 25, "g"], [25, 19, "w"], [25, 20, "w"]];                                // beard pixels that cover the mouth's chin lines
    const TICK = [7, 14, 8, 14, 7, 15];
    const arcCells = ARC.concat(TICK);
    const chinDash = [];
    for (let i = 15; i < 23; i++) chinDash.push(i, 23);
    for (let i = 18; i < 23; i++) chinDash.push(i, 25);
    return {
      hat: () => new Layer().pat(HAT.x, HAT.y, HAT.rows),
      brows: kind => {                              // same shape as the black brow: 3 white pixels + 2 grey
        const L = new Layer();
        [BROW_L[kind](), BROW_R[kind]()].forEach(b => {
          Object.keys(b.m).map(k => k.split(',').map(Number)).sort((p, q) => p[0] - q[0] || p[1] - q[1])
            .forEach((c, i) => L.set(c[0], c[1], i < 3 ? 'w' : 'g'));
        });
        return L;
      },
      beard: arc => {                               // arc: the mouth has the smile arc; otherwise fill its place
        const L = new Layer().pat(BEARD.x, BEARD.y, BEARD.rows);
        if (!arc) {                                 // no smile arc: the beard becomes a solid white mass under the eyes
          for (let i = 0; i < arcCells.length; i += 2) if (!L.has(arcCells[i], arcCells[i + 1])) L.set(arcCells[i], arcCells[i + 1], 'w');
          for (let i = 0; i < chinDash.length; i += 2) if (!L.has(chinDash[i], chinDash[i + 1])) L.set(chinDash[i], chinDash[i + 1], 'w');
          for (let y = 20; y <= 28; y++) {          // fill every row between its first and last beard pixel
            let a = 99, b = -99;
            for (let x = 5; x <= 27; x++) if (L.has(x, y)) { a = Math.min(a, x); b = Math.max(b, x); }
            for (let x = a; x <= b; x++) if (!L.has(x, y)) L.set(x, y, 'w');
          }
        }
        return L;
      },
      over: () => { const L = new Layer(); OVER.forEach(o => L.set(o[0], o[1], o[2])); return L; }
    };
  })();
  const ARCMOUTH = { smile: true, mid: true, grin: true };
  // floating effects that would sit on the pompom are moved to the top-left, above the hat's slope
  const XFX = {
    q: () => '<g class="fx-bob">' + svgOf(new Layer().pat(-3, -8, ['.www.', 'w...w', '....w', '...w.', '..w..', '.....', '..w..'])) + '</g>',
    excl: () => '<g class="fx-bob">' + svgOf(new Layer().pat(-1, -8, ['yy', 'yy', 'yy', 'yy', '..', 'yy', 'yy'])) + '</g>',
    dots: () => ['d1', 'd2', 'd3'].map((c, i) => '<g class="' + c + '">' + svgOf(new Layer().rect(-3 + i * 3, -5, 2, 2, 'w')) + '</g>').join(''),
    zzz: () => '<g class="z1">' + svgOf(new Layer().pat(-1, -4, ['wwww', '..w.', '.w..', 'wwww'])) + '</g><g class="z2">' + svgOf(new Layer().pat(-3, -9, ['wwwww', '...w.', '..w..', '.w...', 'wwwww'])) + '</g>',
    hearts: () => '<g class="h1">' + svgOf(new Layer().pat(-2, -7, ['.p.p.', 'ppppp', '.ppp.', '..p..'])) + '</g><g class="h2">' + svgOf(new Layer().pat(-4, -3, ['.p.p.', 'ppppp', '.ppp.', '..p..'])) + '</g>',
    sparks: () => '<g class="tw1">' + svgOf(spark(0, 0)) + '</g><g class="tw2">' + svgOf(spark(-2, -6)) + '</g><g class="tw3">' + svgOf(spark(-2, 15)) + '</g>',
    spark1: () => '<g class="tw1">' + svgOf(spark(-2, -6)) + '</g>',
    spark3: () => '<g class="tw2">' + svgOf(spark(-2, -6)) + '</g>',
    bulb: () => svgOf(new Layer().pat(-4, -9, ['.yyy.', 'yywyy', 'yyyyy', '.yyy.', '.ggg.', '..G..'])) + '<g class="tw1">' + svgOf(new Layer().pts([2, -7, 2, -9, 1, -8], 'y')) + '</g>'
  };
  const fxOfX = f => (XFX[f] || FX[f])();

  /* ---------------- poses ---------------- */
  const A = (l, r) => ({ L: l, R: r });
  const POSES = {
    idle: { eyes: 'open', brows: 'idle', mouth: 'smile', arms: A('rest', 'rest'), motion: 'bob',
      label: { en: 'Idle', es: 'En reposo' }, use: { en: 'Waiting. Blinks and follows your cursor.', es: 'Esperando. Parpadea y sigue el cursor.' } },
    wave: { eyes: 'open', brows: 'up', mouth: 'grin', arms: [A('rest', 'waveA'), A('rest', 'waveB')], motion: 'bob', fx: ['spark1'],
      label: { en: 'Wave', es: 'Saludo' }, use: { en: 'Hello: when the chat opens, on hover, and when you say hi.', es: 'Hola: al abrir el chat, al pasar el ratón y cuando saludas.' } },
    listen: { eyes: 'open', look: [0, 1], brows: 'up', mouth: 'flat', arms: A('rest', 'rest'), motion: 'bob',
      label: { en: 'Listening', es: 'Escuchando' }, use: { en: 'While you type: looks down at the box.', es: 'Mientras escribes: mira hacia la caja de texto.' } },
    think: { eyes: 'open', look: [1, -1], brows: 'quiz', mouth: 'smirk', arms: A('rest', 'chin'), motion: 'breathe', fx: ['dots'],
      label: { en: 'Thinking', es: 'Pensando' }, use: { en: 'Working out your kit.', es: 'Calculando tu kit.' } },
    search: { eyes: 'open', look: [1, 0], brows: 'idle', mouth: 'smirk', arms: A('rest', 'hold'), prop: 'mag', motion: 'bob',
      label: { en: 'Searching', es: 'Buscando' }, use: { en: 'Looking it up in the docs (cores, FAQ).', es: 'Buscándolo en la documentación (cores, FAQ).' } },
    explain: { eyes: 'open', brows: 'up', mouth: 'smile', arms: A('rest', 'pointUp'), motion: 'bob',
      label: { en: 'Explaining', es: 'Explicando' }, use: { en: 'A documented answer: what is SOG, how to configure…', es: 'Una respuesta documentada: qué es SOG, cómo configurar…' } },
    idea: { eyes: 'open', brows: 'up', mouth: 'grin', arms: A('rest', 'pointUp'), motion: 'bob', fx: ['bulb'],
      label: { en: 'Idea!', es: '¡Idea!' }, use: { en: 'A handy tip: power, USB 3 cable rule, revisions.', es: 'Un consejo útil: alimentación, regla del cable USB 3, revisiones.' } },
    thumbs: { eyes: 'open', brows: 'up', mouth: 'grin', arms: A('rest', 'thumbs'), motion: 'bob', fx: ['spark2'],
      label: { en: 'Thumbs up', es: 'Pulgar arriba' }, use: { en: 'Your kit is ready.', es: 'Tu kit está listo.' } },
    point: { eyes: 'open', look: [1, 0], brows: 'idle', mouth: 'smile', arms: [A('rest', 'point'), A('rest', 'pointB')], motion: 'bob',
      label: { en: 'Pointing', es: 'Señalando' }, use: { en: 'Look over there: lists and links (cores, news).', es: 'Mira allí: listas y enlaces (cores, novedades).' } },
    happy: { eyes: 'happy', brows: 'up', mouth: 'grin', arms: A('rest', 'rest'), motion: 'sway', fx: ['sparks'],
      label: { en: 'Happy', es: 'Contento' }, use: { en: 'Good news: found what you asked for.', es: 'Buenas noticias: encontró lo que pedías.' } },
    cheer: { eyes: 'happy', brows: 'up', mouth: 'grin', arms: [A('upA', 'upA'), A('upB', 'upB')], motion: 'hop', fx: ['sparks'],
      label: { en: 'Cheer', es: 'Celebración' }, use: { en: 'Click him in the chat header for a surprise.', es: 'Haz clic en él, en la cabecera del chat, para una sorpresa.' } },
    wink: { eyes: ['open', 'happy'], brows: 'idle', mouth: 'grin', arms: A('rest', 'rest'), motion: 'sway', fx: ['spark3'], noBlink: true,
      label: { en: 'Wink', es: 'Guiño' }, use: { en: 'Fresh start / cheeky replies.', es: 'Empezar de nuevo / respuestas con guiño.' } },
    surprised: { eyes: 'wide', brows: 'up', mouth: 'o', arms: [A('upS', 'upS')], motion: 'hop', fx: ['excl'],
      label: { en: 'Surprised', es: 'Sorpresa' }, use: { en: 'Woken up, or a surprising question.', es: 'Despertado de golpe, o una pregunta sorprendente.' } },
    confused: { eyes: 'open', brows: 'quiz', mouth: 'wavy', arms: A('shrug', 'shrug'), motion: 'shake', fx: ['q'],
      label: { en: 'Confused', es: 'Confundido' }, use: { en: 'Not in the docs — he would rather not guess.', es: 'No está en la documentación: prefiere no inventar.' } },
    sorry: { eyes: 'open', tear: true, brows: 'worry', mouth: 'frown', arms: A('rest', 'rest'), motion: 'droop', fx: ['sweat'],
      label: { en: 'Sorry', es: 'Lo siento' }, use: { en: 'The wiki does not cover it, or nothing matches.', es: 'La wiki no lo cubre, o no hay coincidencias.' } },
    love: { eyes: 'heart', brows: 'idle', mouth: 'smile', arms: A('rest', 'rest'), motion: 'sway', fx: ['hearts'],
      label: { en: 'Love', es: 'Cariño' }, use: { en: 'When you say thanks.', es: 'Cuando das las gracias.' } },
    sleep: { eyes: 'sleep', brows: 'flat', mouth: 'zz', arms: A('rest', 'rest'), motion: 'breathe', fx: ['zzz'], noDash: true,
      label: { en: 'Asleep', es: 'Dormido' }, use: { en: 'After a minute of silence.', es: 'Tras un minuto de silencio.' } },
    pad: { eyes: 'open', look: [0, 1], brows: 'up', mouth: 'smile', arms: A('rest', 'rest'), prop: 'pad', noDash: true, motion: 'bob',
      label: { en: 'Controller', es: 'Mando' }, use: { en: 'Questions about pads and SNAC adapters.', es: 'Preguntas sobre mandos y adaptadores SNAC.' } },
    crt: { eyes: 'open', look: [1, 0], brows: 'idle', mouth: 'smile', arms: A('rest', 'hold'), prop: 'crt', motion: 'bob',
      label: { en: 'Display', es: 'Pantalla' }, use: { en: 'Questions about TVs, cables and video outputs.', es: 'Preguntas sobre TV, cables y salidas de vídeo.' } },
    aim: { eyes: 'open', look: [1, -1], brows: 'flat', mouth: 'smirk', arms: A('rest', 'pointUp'), motion: 'bob', fx: ['cross'],
      label: { en: 'Light gun', es: 'Pistola de luz' }, use: { en: 'GunCon, Zapper and Light Phaser questions.', es: 'Preguntas sobre GunCon, Zapper y Light Phaser.' } }
  };
  const ORDER = ['idle', 'wave', 'listen', 'think', 'search', 'explain', 'idea', 'thumbs', 'point', 'happy', 'cheer', 'wink', 'surprised', 'confused', 'sorry', 'love', 'sleep', 'pad', 'crt', 'aim'];

  /* ---------------- compose a pose into SVG strings ---------------- */
  const cache = {};
  const memo = (key, fn) => cache[key] || (cache[key] = fn());
  function eyesLayer(l, r) {
    const L = new Layer();
    [EYE_L[l](), EYE_R[r]()].forEach(e => Object.keys(e.m).forEach(k => { const p = k.split(','); L.set(+p[0], +p[1], e.m[k]); }));
    if ((l === 'open' || l === 'wide') && (r === 'open' || r === 'wide')) L.set(16, 16, 'k');
    return L;
  }
  const eyeKinds = p => (Array.isArray(p.eyes) ? p.eyes : [p.eyes, p.eyes]);
  function eyesSvg(p, kinds) {
    const k = kinds || eyeKinds(p);
    let s = memo('e:' + k.join(), () => svgOf(eyesLayer(k[0], k[1])));
    if (p.tear && !kinds) s += '<rect x="' + (10 + OX) + '" y="' + (19 + OY) + '" width="1" height="2" fill="' + PAL.s + '"/><rect x="' + (21 + OX) + '" y="' + (19 + OY) + '" width="1" height="2" fill="' + PAL.s + '"/>';
    return s;
  }
  function mouthSvg(kind, noDash) { return memo('m:' + kind + noDash, () => svgOf(MOUTH[kind](noDash))); }
  function browsSvg(p) { return memo('b:' + p.brows, () => svgOf(BROW_L[p.brows]()) + svgOf(BROW_R[p.brows]())); }
  const framesOf = p => (Array.isArray(p.arms) ? p.arms : [p.arms]);
  function armsSvg(p, part) {
    const fr = framesOf(p);
    return fr.map((f, i) => {
      const s = ['L', 'R'].map(side => svgOf(armOf(f[side], side)[part])).join('');
      return fr.length > 1 ? '<g class="jr-f jr-f' + i + '">' + s + '</g>' : s;
    }).join('');
  }
  function compile(name) {
    return memo('pose:' + name, () => {
      const p = POSES[name];
      let front = armsSvg(p, 'F');
      if (p.prop) front += memo('prop:' + p.prop, () => svgOf(PROPS[p.prop]()));
      return {
        back: armsSvg(p, 'B'), front, brows: browsSvg(p), eyes: eyesSvg(p), mouth: mouthSvg(p.mouth, p.noDash),
        fx: (p.fx || []).map(f => FX[f]()).join('')
      };
    });
  }
  const BODY = svgOf(body());

  function mouthSvgX(kind, noDash) { return memo('xm:' + kind + noDash, () => svgOf(MOUTH[kind](noDash)) + (ARCMOUTH[kind] ? svgOf(XM.over()) : '')); }
  function compileX(name) {
    return memo('xpose:' + name, () => {
      const p = POSES[name], c = compile(name), arc = !!ARCMOUTH[p.mouth];
      return {
        back: c.back, front: c.front, eyes: c.eyes,
        hat: memo('xhat', () => svgOf(XM.hat())),
        brows: memo('xb:' + p.brows + arc, () => svgOf(XM.beard(arc)) + svgOf(XM.brows(p.brows))),
        mouth: mouthSvgX(p.mouth, p.noDash),
        fx: (p.fx || []).map(fxOfX).join('')
      };
    });
  }


  function markup(name, extra, xmas) {            // static SVG (used by the character sheet / tests)
    const x = xmas === undefined ? xmasNow() : !!xmas, c = x ? compileX(name) : compile(name);
    return '<svg viewBox="0 0 ' + W + ' ' + H + '" xmlns="http://www.w3.org/2000/svg" shape-rendering="crispEdges" aria-hidden="true"' + (extra || '') + '>' +
      shadow() + '<g>' + c.back + (x ? BODY + c.hat : BODY) + c.brows + c.eyes + c.mouth + c.front + '</g>' + '<g>' + c.fx + '</g></svg>';
  }

  /* ---------------- live instance ---------------- */
  const live = [];
  let mx = 0, my = 0, raf = 0, hasPointer = false;
  function onPointer(e) {
    mx = e.clientX; my = e.clientY; hasPointer = true;
    live.forEach(i => i.touch());
    if (!raf) raf = requestAnimationFrame(() => { raf = 0; live.forEach(i => i.follow()); });
  }
  if (!REDUCED) document.addEventListener('pointermove', onPointer, { passive: true });

  function create(host, opts) {
    opts = opts || {};
    const xmas = opts.xmas === undefined ? xmasNow() : !!opts.xmas;
    const mouthOf = xmas ? mouthSvgX : mouthSvg;
    const track = opts.track !== false && !REDUCED, doBlink = opts.blink !== false && !REDUCED, canSleep = !!opts.sleep && !REDUCED;
    host.classList.add('jr');
    if (xmas) host.classList.add('xmas');
    host.innerHTML = '<svg viewBox="0 0 ' + W + ' ' + H + '" xmlns="http://www.w3.org/2000/svg" shape-rendering="crispEdges" aria-hidden="true" focusable="false">' +
      '<g class="jr-shadow">' + shadow() + '</g><g class="jr-all"><g class="jr-back"></g><g class="jr-body">' + (xmas ? BODY + memo('xhat', () => svgOf(XM.hat())) : BODY) + '</g><g class="jr-brows"></g>' +
      '<g class="jr-eyes"><g class="jr-eyes-in"></g></g><g class="jr-mouth"></g><g class="jr-front"></g></g><g class="jr-fx"></g></svg>';
    const q = s => host.querySelector(s);
    const g = { back: q('.jr-back'), brows: q('.jr-brows'), eyes: q('.jr-eyes-in'), mouth: q('.jr-mouth'), front: q('.jr-front'), fx: q('.jr-fx') };
    const inst = { host, name: 'idle', base: 'idle', def: null, dx: 0, dy: 0, xmas };
    let timers = { blink: 0, talk: 0, back: 0, sleep: 0 }, sleeping = false, lastTouch = Date.now(), prevBeforeSleep = 'idle';

    inst.set = function (name) {
      const p = POSES[name] || POSES.idle; if (!POSES[name]) name = 'idle';
      const c = xmas ? compileX(name) : compile(name);
      inst.name = name; inst.def = p;
      host.setAttribute('data-pose', name); host.setAttribute('data-motion', p.motion || 'bob');
      g.back.innerHTML = c.back; g.brows.innerHTML = c.brows; g.eyes.innerHTML = c.eyes; g.mouth.innerHTML = c.mouth; g.front.innerHTML = c.front; g.fx.innerHTML = c.fx;
      inst.follow();
      return inst;
    };
    inst.look = function (dx, dy) {
      const p = inst.def, k = eyeKinds(p), ok = (k[0] === 'open' || k[0] === 'wide') && !p.look;
      if (p.look) { dx = p.look[0]; dy = p.look[1]; } else if (!ok) { dx = 0; dy = 0; }
      inst.dx = dx; inst.dy = dy;
      g.eyes.setAttribute('transform', 'translate(' + dx + ' ' + dy + ')');
    };
    inst.follow = function () {
      const p = inst.def; if (!p) return;
      if (p.look || !track || !hasPointer) return inst.look(0, 0);
      const r = host.getBoundingClientRect(); if (!r.width) return;
      const ux = Math.max(60, r.width * 0.9), cx = r.left + r.width / 2, cy = r.top + r.height * 0.45;
      const f = v => (v > 1 ? 1 : v < -1 ? -1 : Math.round(v));
      inst.look(f((mx - cx) / ux), f((my - cy) / ux));
    };
    inst.talk = function (ms) {
      clearInterval(timers.talk);
      if (REDUCED) return;
      const p = inst.def, frames = TALK[p.mouth] || [p.mouth]; let i = 0;
      const end = Date.now() + ms;
      timers.talk = setInterval(() => {
        if (Date.now() > end) { clearInterval(timers.talk); g.mouth.innerHTML = mouthOf(inst.def.mouth, inst.def.noDash); return; }
        i = (i + 1) % frames.length; g.mouth.innerHTML = mouthOf(frames[i], inst.def.noDash);
      }, 120);
    };
    inst.stopTalk = function () { clearInterval(timers.talk); g.mouth.innerHTML = mouthOf(inst.def.mouth, inst.def.noDash); };
    inst.react = function (name, ms) {
      clearTimeout(timers.back); wake(true); inst.set(name);
      if (ms) timers.back = setTimeout(() => inst.set(inst.base), ms);
      return inst;
    };
    inst.setBase = function (name) { inst.base = name; return inst; };

    function scheduleBlink() {
      if (!doBlink) return;
      timers.blink = setTimeout(() => {
        const p = inst.def;
        if (p && !p.noBlink && !sleeping && (p.eyes === 'open' || p.eyes === 'wide')) {
          g.eyes.innerHTML = eyesSvg(p, ['blink', 'blink']);
          setTimeout(() => { if (inst.def === p) g.eyes.innerHTML = eyesSvg(p); }, 130);
        }
        scheduleBlink();
      }, 2200 + Math.random() * 3400);
    }
    function wake(silent) {
      lastTouch = Date.now();
      if (sleeping) { sleeping = false; if (!silent) { inst.react('surprised', 900); setTimeout(() => inst.react('wave', 1400), 950); } }
    }
    inst.touch = function () { if (sleeping) wake(); else lastTouch = Date.now(); };
    function watchSleep() {
      if (!canSleep) return;
      timers.sleep = setInterval(() => {
        if (!sleeping && Date.now() - lastTouch > (opts.sleepAfter || 75000)) { sleeping = true; prevBeforeSleep = inst.name; inst.set('sleep'); }
      }, 3000);
    }
    inst.destroy = function () {
      Object.keys(timers).forEach(k => { clearTimeout(timers[k]); clearInterval(timers[k]); });
      const i = live.indexOf(inst); if (i >= 0) live.splice(i, 1);
    };
    live.push(inst);
    inst.set(opts.pose || 'idle'); inst.base = opts.pose || 'idle';
    scheduleBlink(); watchSleep();
    return inst;
  }

  window.Jr = { create, markup, POSES, ORDER, PAL, W, H, isXmas: xmasNow };
})();
