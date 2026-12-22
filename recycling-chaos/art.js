// Alle Zeichnungen. Jede Funktion malt um den Nullpunkt, Licht kommt von links oben.
(function (root) {
  const INK = '#2b1b3d';
  const MATS = {
    plastic: { name: 'Plastik', c: '#ffc72e', d: '#d99a00' },
    metal: { name: 'Metall', c: '#9fb4c7', d: '#6d8296' },
    paper: { name: 'Papier', c: '#3f8fe0', d: '#2566ad' },
    glass: { name: 'Glas', c: '#3fb56b', d: '#26834a' },
  };
  // Safari vor Version 16 kennt roundRect nicht
  const P = CanvasRenderingContext2D.prototype;
  if (!P.roundRect) P.roundRect = P.rect;
  const rr = (g, x, y, w, h, r, c) => { g.fillStyle = c; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
  const el = (g, x, y, a, b, c) => { g.fillStyle = c; g.beginPath(); g.ellipse(x, y, a, b, 0, 0, 7); g.fill(); };
  const poly = (g, p, c) => { g.fillStyle = c; g.beginPath(); p.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath(); g.fill(); };
  const line = (g, p, w, c) => { g.strokeStyle = c; g.lineWidth = w; g.lineCap = g.lineJoin = 'round'; g.beginPath(); p.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.stroke(); };
  const ring = (g, x, y, r, w, c) => { g.strokeStyle = c; g.lineWidth = w; g.beginPath(); g.arc(x, y, r, 0, 7); g.stroke(); };

  const ITEMS = {
    can(g) { rr(g, -12, -20, 24, 40, 5, '#e8432e'); rr(g, 4, -20, 8, 40, 4, '#b52c1b'); rr(g, -12, -4, 24, 9, 0, '#fff'); el(g, 0, -19, 12, 4, '#dfe7ee'); el(g, 1, -19, 4, 1.6, '#8294a5'); },
    tin(g) { rr(g, -17, -14, 34, 30, 4, '#b9c7d3'); rr(g, 6, -14, 11, 30, 4, '#8ea1b2'); for (const y of [-6, 0, 6]) rr(g, -17, y, 34, 2, 0, '#8194a5'); el(g, 0, -14, 17, 5, '#e6edf2'); el(g, 0, -14, 12, 3, '#6d7f8f'); },
    lid(g) { el(g, 0, 2, 19, 9, '#8ea1b2'); el(g, 0, -1, 19, 9, '#e3ebf1'); line(g, [[-8, -3], [6, 1]], 2, '#a9bac8'); rr(g, 13, -5, 11, 7, 3, '#cfdae3'); },
    bottle(g) { rr(g, -5, -25, 10, 7, 2, '#1b6fd0'); poly(g, [[-5, -18], [5, -18], [12, -8], [12, 20], [-12, 20], [-12, -8]], '#8fdcf5'); poly(g, [[5, -18], [12, -8], [12, 20], [5, 20]], '#5fbfe0'); rr(g, -12, -3, 24, 12, 0, '#1b6fd0'); rr(g, -9, -7, 3, 25, 2, '#ffffffaa'); },
    canister(g) { rr(g, -17, -15, 34, 35, 6, '#ff9d2e'); rr(g, 7, -15, 10, 35, 6, '#db7610'); rr(g, -5, -24, 10, 10, 2, INK); rr(g, -12, -9, 13, 7, 3, '#9b4f06'); line(g, [[-10, 6], [10, 15]], 3, '#ffc37d'); },
    cup(g) { poly(g, [[-16, -14], [16, -14], [11, 18], [-11, 18]], '#fff'); poly(g, [[6, -14], [16, -14], [11, 18], [5, 18]], '#d9d5e6'); rr(g, -18, -17, 36, 6, 3, '#f3f0fa'); el(g, -2, 2, 7, 7, '#ef4f7f'); },
    news(g) { rr(g, -19, -15, 38, 32, 3, '#cfc6b2'); rr(g, -21, -18, 36, 32, 3, '#fffaf0'); rr(g, -17, -14, 28, 6, 0, INK); rr(g, -17, -5, 12, 13, 0, '#8aa0b5'); for (const y of [-4, 1, 6]) rr(g, -1, y, 12, 2, 0, '#8d8594'); },
    box(g) { rr(g, -20, -10, 40, 28, 2, '#c98d4e'); poly(g, [[-20, -10], [-11, -21], [11, -21], [20, -10]], '#e2ad70'); rr(g, 9, -10, 11, 28, 2, '#a86f34'); rr(g, -4, -21, 8, 24, 0, '#f0d3a2'); },
    wine(g) { rr(g, -4, -27, 8, 16, 2, '#2f9e5b'); poly(g, [[-4, -13], [4, -13], [11, -4], [11, 21], [-11, 21], [-11, -4]], '#2f9e5b'); poly(g, [[4, -13], [11, -4], [11, 21], [5, 21]], '#1d7240'); rr(g, -5, -28, 10, 5, 2, '#8a1f3d'); rr(g, -11, 2, 22, 12, 0, '#fff1cf'); rr(g, -8, -4, 3, 23, 2, '#a9f0c4aa'); },
    jar(g) { rr(g, -16, -12, 32, 32, 7, '#a6ead2'); rr(g, 7, -12, 9, 32, 6, '#6fc9ab'); rr(g, -13, 0, 26, 17, 5, '#d9364f'); rr(g, -15, -20, 30, 9, 3, '#fff1cf'); rr(g, -12, -8, 3, 24, 2, '#ffffffbb'); },
    battery(g) { rr(g, -11, -17, 22, 37, 4, INK); rr(g, -11, -17, 22, 13, 4, '#ff8a1f'); rr(g, -5, -22, 10, 6, 2, '#c7ced6'); poly(g, [[3, -2], [-6, 9], [-1, 9], [-3, 18], [6, 6], [1, 6]], '#ffe14d'); },
    yogurt(g) { ITEMS.cup(g); el(g, 0, -16, 19, 6, '#8ea1b2'); el(g, 0, -18, 19, 6, '#e3ebf1'); rr(g, 13, -22, 12, 7, 3, '#cfdae3'); },
  };

  function item(g, kind, x, y, scale = 1, rot = 0) {
    g.save(); g.translate(x, y); g.rotate(rot); g.scale(scale, scale); ITEMS[kind](g); g.restore();
  }

  function cube(g, mat, x, y, s = 1) {
    const m = MATS[mat];
    g.save(); g.translate(x, y); g.scale(s, s);
    rr(g, -16, -14, 32, 28, 4, m.c); rr(g, 6, -14, 10, 28, 4, m.d);
    line(g, [[-12, -6], [-3, -9], [4, -4]], 2, '#ffffff99'); line(g, [[-11, 5], [0, 2], [8, 7]], 2, m.d);
    rr(g, -16, -2, 32, 3, 0, INK);
    g.restore();
  }

  function mark(g, mat, x, y) { // Symbol, damit Farbe nicht das einzige Merkmal ist
    const k = { plastic: 'bottle', metal: 'can', paper: 'news', glass: 'wine' }[mat];
    el(g, x, y, 22, 22, '#fff6e3'); item(g, k, x, y, 0.68);
  }

  // Parkteile in Baureihenfolge: Position (0..1, Tiefe) und Zeichnung
  const GIFTS = [
    { x: 0.23, y: 0.90, d(g) { for (const x of [-22, 17]) rr(g, x, -10, 5, 14, 1, INK); rr(g, -28, -14, 56, 6, 2, '#ffc72e'); rr(g, -28, -32, 56, 6, 2, '#ffc72e'); rr(g, -28, -23, 56, 6, 2, '#eba800'); } },
    { x: 0.40, y: 0.80, d(g) { rr(g, -2.5, -62, 5, 62, 1, '#42566b'); rr(g, -8, -4, 16, 5, 2, '#42566b'); el(g, 0, -68, 17, 17, '#fff2a866'); rr(g, -8, -78, 16, 18, 4, '#fff2a8'); rr(g, -11, -82, 22, 5, 2, '#42566b'); } },
    { x: 0.08, y: 0.74, d(g) { for (const [x, s] of [[0, 1], [32, 0.72]]) { g.save(); g.translate(x, 0); g.scale(s, s); rr(g, -4, -40, 8, 40, 2, '#8a5330'); el(g, 0, -58, 27, 27, '#1f8a55'); el(g, -6, -64, 19, 18, '#36ad6c'); g.restore(); } } },
    { x: 0.40, y: 0.95, d(g) { ring(g, -17, -11, 11, 3, INK); ring(g, 17, -11, 11, 3, INK); line(g, [[-17, -11], [-7, -28], [12, -28], [0, -11], [-17, -11]], 3.5, '#e8432e'); line(g, [[0, -11], [-9, -33]], 3, '#e8432e'); line(g, [[17, -11], [10, -35], [17, -37]], 3, '#e8432e'); rr(g, -15, -36, 13, 4, 2, INK); } },
    { x: 0.62, y: 0.93, d(g) { el(g, 0, 0, 46, 13, '#e9d3a4'); el(g, 0, 0, 40, 10, '#2aa3c9'); el(g, -8, -2, 24, 4, '#7bd6ea'); el(g, 13, -4, 7, 4, '#fff'); el(g, 19, -9, 3.5, 3.5, '#fff'); poly(g, [[22, -10], [27, -8], [22, -7]], '#ff8a1f'); } },
    { x: 0.84, y: 0.84, d(g) { line(g, [[14, 0], [14, -48]], 4, '#42566b'); line(g, [[25, 0], [25, -48]], 4, '#42566b'); for (const y of [-10, -20, -30, -40]) line(g, [[14, y], [25, y]], 3, '#42566b'); g.strokeStyle = '#ef4f7f'; g.lineWidth = 9; g.beginPath(); g.moveTo(13, -46); g.quadraticCurveTo(-8, -40, -16, -10); g.quadraticCurveTo(-19, -2, -32, -3); g.stroke(); } },
    { x: 0.86, y: 0.98, d(g) { el(g, 0, 0, 38, 8, '#6b3d22'); for (let i = -3; i <= 3; i++) { const h = 14 + (i & 1) * 6; line(g, [[i * 10, 0], [i * 10, -h]], 2.5, '#1f8a55'); el(g, i * 10, -h, 6, 6, ['#ef4f7f', '#ffc72e', '#fff'][(i + 3) % 3]); el(g, i * 10, -h, 2.2, 2.2, '#e8432e'); } } },
    { x: 0.68, y: 0.58, d(g, t) { poly(g, [[-3, -76], [3, -76], [6, 0], [-6, 0]], '#fff6e3'); poly(g, [[1, -76], [3, -76], [6, 0], [1, 0]], '#d9cdb5'); g.save(); g.translate(0, -76); g.rotate(t * 1.2); for (let i = 0; i < 3; i++) { g.rotate(2.0944); poly(g, [[-3, 0], [3, -4], [1, -38]], '#fff'); } g.restore(); el(g, 0, -76, 5, 5, '#e8432e'); } },
    { x: 0.58, y: 0.74, d(g) { rr(g, -24, -34, 48, 34, 2, '#e2ad70'); rr(g, -18, -26, 36, 14, 1, INK); rr(g, -22, -12, 44, 4, 1, '#fff6e3'); for (let i = 0; i < 6; i++) poly(g, [[-28 + i * 9.4, -34], [-18.6 + i * 9.4, -34], [-20 + i * 8, -47], [-28 + i * 9.4 + (3 - i), -47]], i % 2 ? '#fff' : '#e8432e'); } },
    { x: 0.27, y: 0.42, d(g, t) { g.translate(0, Math.sin(t) * 4); for (const x of [-8, 8]) line(g, [[x * 1.4, -20], [x, 6]], 1.5, INK); el(g, 0, -42, 28, 30, '#e8432e'); el(g, 0, -42, 17, 30, '#ffc72e'); el(g, 0, -42, 7, 30, '#ef4f7f'); rr(g, -9, 5, 18, 12, 3, '#a86f34'); } },
  ];
  const HEAP = ['tin', 'box', 'bottle', 'canister', 'news', 'can', 'jar', 'cup', 'wine', 'lid'];

  const mix = (a, b, p) => {
    const h = (c, i) => parseInt(c.slice(1 + i * 2, 3 + i * 2), 16);
    return `rgb(${[0, 1, 2].map((i) => Math.round(h(a, i) + (h(b, i) - h(a, i)) * p))})`;
  };

  // built: fertige Teile (0..10), pop: 0..1 Einblendung des neuesten Teils
  function park(g, W, H, built, pop, t) {
    const p = built / 10;
    const sky = g.createLinearGradient(0, 0, 0, H * 0.7);
    sky.addColorStop(0, mix('#d8a05e', '#46b8d2', p)); sky.addColorStop(1, mix('#f1d08c', '#d8f3e4', p));
    g.fillStyle = sky; g.fillRect(0, 0, W, H);
    el(g, W * 0.82, H * 0.3, 26, 26, '#fff0b3');
    for (const [x, y, s] of [[0.12, 0.33, 1], [0.55, 0.24, 0.8]]) {
      const cx = ((x * W + t * 3) % (W + 80)) - 30, c = mix('#c98f55', '#ffffff', p);
      el(g, cx, y * H, 26 * s, 9 * s, c); el(g, cx + 8, y * H - 7 * s, 14 * s, 11 * s, c);
    }
    const hill = (y, a, c, o) => {
      g.fillStyle = c; g.beginPath(); g.moveTo(0, H);
      for (let x = 0; x <= W; x += 10) g.lineTo(x, H * y + Math.sin(x / 62 + o) * a);
      g.lineTo(W, H); g.fill();
    };
    hill(0.52, 10, mix('#c79a62', '#a5dcae', p), 1);
    hill(0.62, 8, mix('#a87a4c', '#6cc487', p), 3.4);
    hill(0.74, 5, mix('#876040', '#3fa968', p), 5.2);
    GIFTS.map((o, i) => [o, i]).sort((a, b) => a[0].y - b[0].y).forEach(([o, i]) => {
      const x = o.x * W, y = o.y * H;
      if (i < built) {
        const s = i === built - 1 ? pop : 1;
        if (s <= 0) return;
        g.save(); g.translate(x, y); g.scale(s, s); o.d(g, t); g.restore();
      } else if (i !== 9) { // Müllhaufen, wo noch nichts steht
        const b = 0.7 + o.y * 0.45;
        g.save(); g.translate(x, y); g.scale(b, b);
        poly(g, [[-40, 4], [-26, -14], [-8, -27], [10, -24], [28, -12], [40, 4]], '#6e4c3a');
        [[-20, -9], [-3, -22], [17, -13], [2, -6]].forEach(([a, c], k) => item(g, HEAP[(i * 3 + k) % 10], a, c, 0.62, (i + k * 2) % 3 - 1));
        g.restore();
      }
    });
  }

  root.Art = { INK, MATS, GIFTS, rr, el, poly, line, item, cube, mark, park };
})(window);
