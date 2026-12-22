// Darstellung, Eingabe, Ton und Menüs. Die Regeln stehen in logic.js.
{
  const { LEVELS, KINDS, PRESS_TIME } = Logic;
  const A = Art;
  const $ = (id) => document.getElementById(id);
  const cv = $('view'), g = cv.getContext('2d');
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const W = 400; // logische Breite, die Höhe folgt dem Bildschirm
  let H = 700, scale = 1;

  // ---- Fortschritt (nur in diesem Browser) ----
  let save = { stars: [], sound: true };
  try { const d = JSON.parse(localStorage.getItem('recycling-chaos')); if (d && Array.isArray(d.stars)) save = { stars: d.stars.slice(0, LEVELS.length), sound: d.sound !== false }; } catch {}
  const store = () => { try { localStorage.setItem('recycling-chaos', JSON.stringify(save)); } catch {} };
  const cleared = () => { let n = 0; while (n < LEVELS.length && save.stars[n] > 0) n++; return n; };

  let mode = 'menu'; // menu | intro | play | pause | end
  let cur = Math.min(cleared(), LEVELS.length - 1);
  let s = null;
  let built = cleared(), pop = 1;
  let fly = [], bits = [], notes = [], shake = 0, endIn = 0, t = 0, roll = 0;
  let hold = 0; // Atempause nach dem Fortsetzen, Tippen geht schon
  let shownAt = 0;

  // ---- Ton ----
  let ac = null, noiseBuf = null;
  function wake() {
    if (!save.sound) return;
    try {
      ac = ac || new (window.AudioContext || window.webkitAudioContext)();
      if (ac.state !== 'running') ac.resume().catch(() => {});
    } catch {}
  }
  function tone(f, len, type = 'sine', vol = 0.15, to = f, at = 0) {
    if (!ac || !save.sound) return;
    const o = ac.createOscillator(), v = ac.createGain(), n = ac.currentTime + at;
    o.type = type; o.frequency.setValueAtTime(f, n); o.frequency.exponentialRampToValueAtTime(to, n + len);
    v.gain.setValueAtTime(vol, n); v.gain.exponentialRampToValueAtTime(0.001, n + len);
    o.connect(v).connect(ac.destination); o.start(n); o.stop(n + len);
  }
  function noise(len, freq, vol, at = 0) {
    if (!ac || !save.sound) return;
    if (!noiseBuf) { noiseBuf = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }
    const b = ac.createBufferSource(), f = ac.createBiquadFilter(), v = ac.createGain(), n = ac.currentTime + at;
    b.buffer = noiseBuf; f.type = 'bandpass'; f.frequency.value = freq;
    v.gain.setValueAtTime(vol, n); v.gain.exponentialRampToValueAtTime(0.001, n + len);
    b.connect(f).connect(v).connect(ac.destination); b.start(n, Math.random() * 0.4, len);
  }
  const SFX = {
    sort: (e) => tone(330 * 2 ** (Math.min(e.combo, 14) / 12), 0.14, 'triangle', 0.2),
    full: () => { tone(880, 0.09, 'square', 0.05); tone(1174, 0.12, 'square', 0.05, 1174, 0.1); },
    press: (e) => {
      noise(0.16, 900, 0.3, 0.05); tone(110, 0.3, 'sine', 0.5, 38, 0.18);
      ({ glass: () => { for (let i = 0; i < 5; i++) tone(1900 + Math.random() * 1600, 0.12, 'triangle', 0.07, 1500, 0.2 + i * 0.03); },
        metal: () => { noise(0.35, 2600, 0.5, 0.2); tone(210, 0.3, 'square', 0.07, 90, 0.2); },
        paper: () => noise(0.3, 5000, 0.4, 0.2),
        plastic: () => { for (let i = 0; i < 4; i++) noise(0.06, 1500 + i * 500, 0.6, 0.2 + i * 0.05); } })[e.mat]();
    },
    wrong: () => tone(170, 0.35, 'sawtooth', 0.13, 80),
    spill: () => { noise(0.3, 400, 0.6); tone(140, 0.35, 'sawtooth', 0.1, 60); },
    hazard: () => tone(500, 0.22, 'square', 0.07, 1300),
    split: () => { noise(0.12, 3500, 0.5); tone(700, 0.1, 'triangle', 0.15, 1000); },
    won: () => [523, 659, 784, 1047].forEach((f, i) => tone(f, 0.35, 'triangle', 0.2, f, i * 0.11)),
    lost: () => [392, 330, 262].forEach((f, i) => tone(f, 0.4, 'triangle', 0.18, f, i * 0.17)),
  };

  // ---- Maße ----
  const parkH = () => H * 0.4;
  const beltY = () => parkH() + Math.max(62, H * 0.1);
  const binTop = () => beltY() + Math.max(76, H * 0.12);
  const binBot = () => H - 18;
  const beltX = (x) => 12 + x * (W - 40);
  const binX = (i, n) => (W / n) * (i + 0.5);
  const binW = (n) => Math.min(112, W / n - 12);
  const mats = () => LEVELS[cur].mats;

  function resize() {
    const r = cv.getBoundingClientRect(), d = Math.min(devicePixelRatio || 1, 2.5);
    if (!r.width || !r.height) return;
    cv.width = Math.round(r.width * d); cv.height = Math.round(r.height * d);
    scale = cv.width / W; H = cv.height / scale;
  }
  const sizeWatch = new ResizeObserver(resize); sizeWatch.observe(cv);
  resize();

  // ---- Effekte ----
  function burst(x, y, color, n, power = 1) {
    if (calm.matches) return;
    for (let i = 0; i < n; i++) {
      const a = Math.random() * 6.28, v = (60 + Math.random() * 190) * power;
      bits.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 90, r: 2 + Math.random() * 5, a, life: 0.8, c: color });
    }
  }
  const note = (x, y, text, c = '#fff') => notes.push({ x, y, text, c, life: 1.1 });

  function handle() {
    for (const e of s.events.splice(0)) {
      SFX[e.type]?.(e);
      const i = mats().indexOf(e.mat), bx = binX(i, mats().length);
      const from = e.item && { x: beltX(e.item.x), y: beltY() - 20 };
      if (e.type === 'sort') {
        fly.push({ kind: e.item.kind, ...from, tx: bx, ty: binTop() + 20, p: 0, d: 0.2 });
        if (e.full) SFX.full();
        if (e.combo % 5 === 0) note(W / 2, beltY() - 62, `${e.combo}er-Serie!`, '#ffe14d');
      } else if (e.type === 'press') {
        if (!calm.matches) shake = 9;
        fly.push({ cube: e.mat, x: bx, y: binBot() - 40, tx: A.GIFTS[cur].x * W, ty: A.GIFTS[cur].y * parkH() - 12, p: 0, d: 0.75, wait: 0.35 });
        burst(bx, binBot() - 50, A.MATS[e.mat].c, 22);
        note(bx, binTop() - 14, `+${LEVELS[cur].cap * 10}`);
      } else if (e.type === 'wrong') {
        fly.push({ kind: e.item.kind, ...from, tx: bx, ty: binTop() - 10, p: 0, d: 0.2, bounce: true });
        note(bx, binTop() - 16, KINDS[e.item.kind] === 'hazard' ? 'Batterie!' : KINDS[e.item.kind] === 'combo' ? 'Erst trennen!' : 'Falsche Tonne!');
        if (!calm.matches) shake = 6;
      } else if (e.type === 'spill') {
        fly.push({ kind: e.item.kind, ...from, tx: W + 30, ty: beltY() + 90, p: 0, d: 0.4 });
        note(W - 70, beltY() - 52, 'Übergelaufen!');
        if (!calm.matches) shake = 6;
      } else if (e.type === 'hazard') {
        fly.push({ kind: 'battery', ...from, tx: W / 2, ty: parkH() + 4, p: 0, d: 0.28 });
        note(from.x, from.y - 40, 'Gesichert!', '#ffe14d');
      } else if (e.type === 'split') {
        burst(from.x, from.y, '#ffffff', 10, 0.7);
        note(from.x, from.y - 40, 'Getrennt!', '#ffe14d');
      } else if (e.type === 'won' || e.type === 'lost') {
        endIn = 1.1;
        if (e.type === 'won') { save.stars[cur] = Math.max(save.stars[cur] || 0, Logic.stars(s)); store(); }
      }
    }
  }

  // ---- Zeichnen ----
  function machine() {
    const y0 = parkH(), by = beltY(), n = mats().length;
    A.rr(g, 0, y0, W, H - y0, 0, '#e8432e');
    A.rr(g, 0, y0, W, 9, 0, '#ff7a5c');
    A.rr(g, 0, by + 34, W, H, 0, '#c93524');
    for (const x of [10, W - 10]) for (const y of [y0 + 22, by + 50, H - 12]) A.el(g, x, y, 3.5, 3.5, '#8f2015');
    // Sonderbox für Batterien
    A.rr(g, W / 2 - 34, y0 - 7, 68, 15, 5, A.INK); A.rr(g, W / 2 - 26, y0 - 2, 52, 5, 2, '#ff8a1f');
    // Band
    A.rr(g, -10, by, W + 4, 26, 13, A.INK); A.rr(g, -10, by, W + 4, 9, 6, '#55406d');
    for (let x = (roll % 26) - 26; x < W - 14; x += 26) if (x > -6) A.rr(g, x, by + 2, 3, 6, 1, '#8a73a6');
    for (let x = 18; x < W; x += 52) { A.el(g, x, by + 17, 6, 6, '#8a73a6'); A.el(g, x, by + 17, 2, 2, A.INK); }
    // Gefahrenzone am Bandende
    g.save(); g.beginPath(); g.rect(W - 84, by + 26, 84, 7); g.clip();
    for (let x = W - 100; x < W + 10; x += 16) A.poly(g, [[x, by + 33], [x + 8, by + 26], [x + 16, by + 26], [x + 8, by + 33]], '#ffe14d');
    g.restore();

    mats().forEach((m, i) => bin(m, binX(i, n), binW(n)));
  }

  function bin(m, x, w) {
    const c = A.MATS[m], b = s ? s.bins[m] : { count: 0, press: 0 }, cap = LEVELS[cur].cap;
    const top = binTop(), bot = binBot(), h = bot - top, full = b.count >= cap;
    const wob = full && mode === 'play' && !calm.matches ? Math.sin(t * 26) * 1.6 : 0;
    const k = b.press > 0 ? 1 - b.press / PRESS_TIME : 0;
    const ram = b.press > 0 ? (k < 0.3 ? (k / 0.3) ** 2 : 1 - ((k - 0.3) / 0.7) ** 2) : 0;
    g.save(); g.translate(x + wob, 0);
    A.rr(g, -w / 2 - 5, top - 12, w + 10, 14, 5, A.INK);
    A.rr(g, -w / 2, top, w, h, 8, '#4b1712'); // Innenraum
    const base = bot - 50, room = h - 72;
    const count = b.press > 0 && k < 0.3 ? cap : b.count;
    const kinds = { plastic: ['bottle', 'canister'], metal: ['can', 'tin'], paper: ['news', 'box'], glass: ['wine', 'jar'] }[m];
    const squash = Math.max(0.12, 1 - ram);
    for (let j = 0; j < count; j++) {
      const row = Math.floor(j / 2), one = j === cap - 1 && cap % 2;
      const px = one ? 0 : (j % 2 ? 1 : -1) * w * 0.2, py = base - 16 - row * Math.min(30, room / Math.ceil(cap / 2)) * squash;
      g.save(); g.translate(px, py); g.scale(0.82, 0.82 * squash); A.item(g, kinds[j % 2], 0, 0, 1, ((j * 7) % 5 - 2) * 0.12); g.restore();
    }
    if (ram > 0) { // Stempel der Presse
      const ry = top + ram * (h - 80);
      A.rr(g, -7, top - 6, 14, ry - top + 8, 0, '#8ea1b2'); A.rr(g, 1, top - 6, 6, ry - top + 8, 0, '#6d8296');
      A.rr(g, -w / 2 + 4, ry, w - 8, 18, 3, '#dfe7ee'); A.rr(g, -w / 2 + 4, ry + 12, w - 8, 6, 3, '#8ea1b2');
    }
    // Front mit Symbol und Name
    A.rr(g, -w / 2, bot - 50, w, 50, 8, full ? '#fff' : c.c); A.rr(g, w / 2 - 12, bot - 50, 12, 50, 8, full ? '#e6dcc6' : c.d);
    g.fillStyle = A.INK; g.textAlign = 'center';
    g.font = '400 17px "Lilita One", "Arial Black", sans-serif';
    g.fillText(full ? 'Pressen!' : c.name, -2, bot - 27);
    for (let j = 0; j < cap; j++) A.el(g, (j - (cap - 1) / 2) * 12 - 2, bot - 14, 4, 4, j < b.count ? A.INK : '#2b1b3d40');
    if (!full && !count && !ram) A.mark(g, m, 0, top + (h - 50) / 2);
    g.restore();
  }

  function draw() {
    g.setTransform(scale, 0, 0, scale, 0, 0);
    g.clearRect(0, 0, W, H);
    g.save();
    if (shake > 0.3) g.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake);
    A.park(g, W, parkH() + 4, built, pop, calm.matches ? 0 : t);
    machine();
    if (s) {
      const first = Logic.front(s), y = beltY() - 20;
      for (const it of s.belt) {
        const x = beltX(it.x);
        if (it === first && mode === 'play') {
          A.el(g, x, y - 2, 31, 31, it.x > 0.72 ? '#ffe14d' : '#ffffff55');
          A.poly(g, [[x - 8, y - 50], [x + 8, y - 50], [x, y - 40]], '#fff');
        }
        const hot = ['hazard', 'combo'].includes(KINDS[it.kind]) && !calm.matches;
        A.item(g, it.kind, x, y, hot ? 1.05 + Math.sin(t * 9) * 0.08 : 1.05);
      }
    }
    for (const f of fly) {
      if (f.wait > 0) continue;
      const q = f.p, x = f.x + (f.tx - f.x) * q, y = f.y + (f.ty - f.y) * q - Math.sin(q * 3.14) * (f.cube ? 70 : 34);
      if (f.cube) A.cube(g, f.cube, x, y, 1.15 - q * 0.6); else A.item(g, f.kind, x, y, 1, q * 4);
    }
    for (const b of bits) { g.save(); g.globalAlpha = Math.min(1, b.life * 2); g.translate(b.x, b.y); g.rotate(b.a); A.rr(g, -b.r, -b.r, b.r * 2, b.r * 2, 1, b.c); g.restore(); }
    g.textAlign = 'center'; g.font = '400 21px "Lilita One", "Arial Black", sans-serif'; g.lineJoin = 'round';
    for (const n of notes) {
      const half = g.measureText(n.text).width / 2 + 8, x = Math.max(half, Math.min(W - half, n.x));
      g.globalAlpha = Math.min(1, n.life * 2.5); g.lineWidth = 5; g.strokeStyle = A.INK;
      g.strokeText(n.text, x, n.y); g.fillStyle = n.c; g.fillText(n.text, x, n.y);
    }
    g.globalAlpha = 1;
    g.restore();
  }

  // ---- Ablauf ----
  function update(dt) {
    t += dt;
    if (mode === 'play') {
      if (hold > 0) hold -= dt; else Logic.step(s, dt);
      if (s.status === 'play' && hold <= 0) roll += dt * (W / LEVELS[cur].travel);
      handle(); hud();
      if (endIn > 0 && (endIn -= dt) <= 0) finish();
    }
    if (mode === 'pause') return;
    if (pop < 1) pop = Math.min(1, pop + dt * 2.2);
    for (const f of fly) {
      if (f.wait > 0) { f.wait -= dt; continue; }
      f.p += dt / f.d;
      if (f.p >= 1 && f.bounce) Object.assign(f, { x: f.tx, y: f.ty, ty: H + 60, tx: f.tx + 40, p: 0, d: 0.5, bounce: false });
    }
    fly = fly.filter((f) => f.p < 1);
    for (const b of bits) { b.vy += 620 * dt; b.x += b.vx * dt; b.y += b.vy * dt; b.a += dt * 6; b.life -= dt; }
    bits = bits.filter((b) => b.life > 0);
    for (const n of notes) { n.y -= dt * 26; n.life -= dt; }
    notes = notes.filter((n) => n.life > 0);
    shake *= Math.max(0, 1 - dt * 9);
  }

  let last = 0;
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000 || 0); last = now;
    update(dt); draw();
    requestAnimationFrame(frame);
  }

  let hudKey = '';
  function hud() {
    const key = [cur, s.lives, s.score, s.done].join();
    if (key === hudKey) return;
    hudKey = key;
    $('level').textContent = `Level ${cur + 1}`;
    $('lives').textContent = '♥'.repeat(s.lives) + '♡'.repeat(Logic.LIVES - s.lives);
    $('lives').setAttribute('aria-label', `${s.lives} Leben`);
    $('score').textContent = s.score;
    $('bar').firstElementChild.style.width = `${(100 * s.done) / s.total}%`;
  }

  function show(title, text, go, { stars = -1, levels = false, menu = false } = {}) {
    shownAt = performance.now();
    $('hud').hidden = $('bar').hidden = true;
    $('card').hidden = false; $('card').scrollTop = 0;
    $('title').textContent = title; $('text').textContent = text; $('go').textContent = go;
    $('stars').hidden = stars < 0;
    if (stars >= 0) {
      $('stars').setAttribute('aria-label', `${stars} von 3 Sternen`);
      $('stars').innerHTML = [0, 1, 2].map((i) => (i < stars ? '<b>★</b>' : '★')).join('');
    }
    $('menu').hidden = !menu;
    $('levels').hidden = !levels;
    if (levels) {
      const open = cleared();
      $('levels').innerHTML = LEVELS.map((_, i) => `<button data-i="${i}" ${i > open ? 'disabled' : ''} ${i === cur ? 'aria-current="true"' : ''} aria-label="Level ${i + 1}, ${save.stars[i] || 0} Sterne">${i + 1}<small>${'★'.repeat(save.stars[i] || 0) || '·'}</small></button>`).join('');
    }
  }

  function clearFx() { fly = []; bits = []; notes = []; shake = 0; endIn = 0; }

  function toMenu() {
    mode = 'menu'; s = null; clearFx(); built = cleared(); pop = 1;
    cur = Math.min(built, LEVELS.length - 1);
    show('Recycling-Chaos', built === LEVELS.length ? 'Dein Park ist fertig. Hol dir überall drei Sterne!' : 'Sortiere den Müll, zerquetsche ihn in der Presse und baue aus der Müllhalde einen Park.', `Level ${cur + 1} spielen`, { levels: true });
  }

  function intro(i) {
    cur = i; mode = 'intro'; s = null; clearFx(); built = cleared(); pop = 1;
    show(`Level ${i + 1}: ${LEVELS[i].gift}`, LEVELS[i].tip, 'Los', { menu: true });
  }

  function start() {
    clearFx(); hudKey = ''; hold = 0;
    s = Logic.createGame(cur); resume();
  }
  function resume() { mode = 'play'; $('card').hidden = true; $('hud').hidden = $('bar').hidden = false; hud(); }

  function pause() {
    if (mode !== 'play' || s.status !== 'play') return;
    mode = 'pause';
    show('Pause', LEVELS[cur].tip, 'Weiter', { menu: true });
  }

  function finish() {
    const lv = LEVELS[cur], n = Logic.stars(s), before = built;
    mode = 'end';
    if (!n) return show('Band übergelaufen', `Du hast ${s.done} von ${s.total} Teilen geschafft. Gleich noch mal?`, 'Noch mal', { menu: true });
    built = cleared();
    if (built > before) { pop = calm.matches ? 1 : 0.01; burst(A.GIFTS[cur].x * W, A.GIFTS[cur].y * parkH() - 20, '#ffe14d', 30); }
    const last = cur === LEVELS.length - 1;
    show(last ? 'Der Park ist fertig!' : `Gebaut: ${lv.gift}`, `Hergestellt aus ${lv.from}. ${s.score} Punkte, längste Serie ${s.bestCombo}.`, last ? 'Zum Park' : 'Weiter', { stars: n, menu: !last });
  }

  // Wer noch auf die Tonnen tippt, soll nicht aus Versehen die Karte wegdrücken
  $('card').addEventListener('click', (e) => {
    if (['end', 'pause'].includes(mode) && performance.now() - shownAt < 450) e.stopPropagation();
  }, true);
  $('go').onclick = () => {
    wake();
    if (mode === 'menu') intro(cur);
    else if (mode === 'intro') start();
    else if (mode === 'pause') { resume(); hold = 1; note(W / 2, beltY() - 62, 'Bereit?'); }
    else if (mode === 'end') s.status === 'lost' ? start() : cur === LEVELS.length - 1 ? toMenu() : intro(cur + 1);
  };
  $('menu').onclick = toMenu;
  $('pause').onclick = pause;
  $('levels').onclick = (e) => { const b = e.target.closest('button'); if (b && !b.disabled) { wake(); intro(+b.dataset.i); } };
  const soundLabel = () => { $('sound').textContent = save.sound ? 'Ton an' : 'Ton aus'; $('sound').setAttribute('aria-pressed', save.sound); };
  $('sound').onclick = () => { save.sound = !save.sound; store(); soundLabel(); wake(); tone(660, 0.12, 'triangle'); };

  function special() {
    const it = s.belt.filter((i) => ['hazard', 'combo'].includes(KINDS[i.kind])).sort((a, b) => b.x - a.x)[0];
    if (it) Logic.tapItem(s, it.id);
  }

  cv.addEventListener('pointerdown', (e) => {
    if (mode !== 'play') return;
    e.preventDefault(); wake();
    const r = cv.getBoundingClientRect(), x = ((e.clientX - r.left) * W) / r.width, y = ((e.clientY - r.top) * H) / r.height;
    if (y >= binTop() - 16) {
      const n = mats().length;
      Logic.tapBin(s, mats()[Math.max(0, Math.min(n - 1, Math.floor((x * n) / W)))]);
    } else if (y > beltY() - 62 && y < beltY() + 36) {
      const near = s.belt.filter((i) => ['hazard', 'combo'].includes(KINDS[i.kind])).map((i) => [Math.abs(beltX(i.x) - x), i]).sort((a, b) => a[0] - b[0])[0];
      if (near && near[0] < 36) Logic.tapItem(s, near[1].id);
    }
    handle();
  });
  addEventListener('keydown', (e) => {
    if (e.repeat || mode !== 'play') return;
    const m = mats()[+e.key - 1];
    if (m) Logic.tapBin(s, m);
    else if (e.key === ' ') { e.preventDefault(); special(); }
    else if (e.key === 'Escape') pause();
    handle();
  });
  document.addEventListener('visibilitychange', () => { if (document.hidden) pause(); });
  addEventListener('blur', pause);

  // Beim Neuladen durch eine neue Version geht das laufende Level nicht verloren
  function boot(d) {
    if (d?.save) save = d.save;
    soundLabel();
    if (d && d.s && LEVELS[d.cur] && d.s.status === 'play') { built = cleared(); cur = d.cur; s = { ...d.s, events: [] }; mode = 'play'; pause(); } else toMenu();
    requestAnimationFrame(frame);
  }
  const hot = window.claude?.hot;
  hot?.snapshot?.(() => ({ cur, s, save }));
  if (hot?.ready) hot.ready(boot); else boot(hot?.data);
}
