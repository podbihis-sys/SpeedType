// Spielregeln ohne Grafik. Läuft im Browser (window.Logic) und in Node (Tests).
(function (root) {
  const KINDS = {
    can: 'metal', tin: 'metal', lid: 'metal',
    bottle: 'plastic', canister: 'plastic', cup: 'plastic',
    news: 'paper', box: 'paper',
    wine: 'glass', jar: 'glass',
    battery: 'hazard', yogurt: 'combo',
  };
  const PICK = { metal: ['can', 'tin'], plastic: ['bottle', 'canister'], paper: ['news', 'box'], glass: ['wine', 'jar'] };
  const PRESS_TIME = 0.7;
  const LIVES = 3;

  // travel: Sekunden über das Band, gap: Sekunden zwischen zwei Teilen (beides zu Beginn)
  // ramp: um so viel schneller läuft das Band am Ende des Levels
  const LEVELS = [
    { n: 12, travel: 5.8, gap: 1.25, ramp: 0.45, cap: 3, mats: ['plastic', 'metal'], gift: 'Parkbank', from: 'Plastikflaschen', tip: 'Tippe auf die Tonne, in die das vorderste Teil gehört. Ist sie voll, tippe sie zum Pressen an.' },
    { n: 15, travel: 5.8, gap: 1.2, ramp: 0.45, cap: 3, mats: ['plastic', 'metal', 'paper'], gift: 'Laterne', from: 'Dosen', tip: 'Neu: Papier. Presse volle Tonnen sofort, sonst nehmen sie nichts mehr an.' },
    { n: 18, travel: 5.8, gap: 1.15, ramp: 0.42, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], gift: 'Bäume', from: 'Töpfen aus Altpapier', tip: 'Neu: Glas. Jetzt sind alle vier Tonnen im Spiel.' },
    { n: 22, travel: 5.5, gap: 1.08, ramp: 0.42, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], gift: 'Fahrrad', from: 'Getränkedosen', tip: 'Das Band zieht im Lauf des Levels immer stärker an.' },
    { n: 22, travel: 5.6, gap: 1.1, ramp: 0.4, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 3, gift: 'Teich', from: 'Altglas-Mosaik', tip: 'Vorsicht, Batterien! Sie dürfen in keine Tonne. Tippe direkt auf die Batterie.' },
    { n: 25, travel: 5.2, gap: 1.02, ramp: 0.38, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 4, gift: 'Rutsche', from: 'Plastikkanistern', tip: 'Mehr Batterien, mehr Tempo.' },
    { n: 22, travel: 5.6, gap: 1.12, ramp: 0.38, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, gift: 'Blumenbeet', from: 'Glasflaschen', tip: 'Joghurtbecher mit Aludeckel: Tippe auf den Becher, um beides zu trennen.' },
    { n: 26, travel: 5.2, gap: 1.02, ramp: 0.36, cap: 5, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, battery: 3, gift: 'Windrad', from: 'Schrott', tip: 'Batterien und Becher zusammen.' },
    { n: 30, travel: 4.9, gap: 0.95, ramp: 0.34, cap: 5, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, battery: 4, gift: 'Kiosk', from: 'Karton', tip: 'Fast geschafft. Ruhig bleiben.' },
    { n: 36, travel: 4.6, gap: 0.9, ramp: 0.3, cap: 5, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 5, battery: 5, gift: 'Heißluftballon', from: 'Plastiktüten', tip: 'Das große Finale.' },
  ];

  function createGame(index, rng = Math.random) {
    const lv = LEVELS[index];
    const queue = [];
    const specials = (lv.battery || 0) + (lv.yogurt || 0);
    for (let i = 0; i < lv.n - specials; i++) {
      let mat;
      // Nie mehr als zwei gleiche Materialien hintereinander
      do mat = lv.mats[Math.floor(rng() * lv.mats.length)];
      while (i > 1 && KINDS[queue[i - 1]] === mat && KINDS[queue[i - 2]] === mat);
      queue.push(PICK[mat][Math.floor(rng() * PICK[mat].length)]);
    }
    // Sonderteile nie als allererstes
    const add = (kind, n) => { for (let i = 0; i < n; i++) queue.splice(2 + Math.floor(rng() * (queue.length - 1)), 0, kind); };
    add('battery', lv.battery || 0);
    add('yogurt', lv.yogurt || 0);
    const bins = {};
    for (const m of lv.mats) bins[m] = { count: 0, press: 0 };
    return {
      index, queue, bins, belt: [], nextId: 1, wait: 0.4,
      lives: LIVES, score: 0, combo: 0, bestCombo: 0, cubes: 0,
      size: queue.length, speed: 1,
      done: 0, total: queue.length + (lv.yogurt || 0),
      status: 'play', events: [],
    };
  }

  const front = (s) => s.belt.reduce((a, b) => (!a || b.x > a.x ? b : a), null);

  function fail(s, type, data) {
    s.lives--;
    s.combo = 0;
    s.events.push({ type, ...data });
    if (s.lives <= 0) { s.status = 'lost'; s.events.push({ type: 'lost' }); }
  }

  function good(s, points) {
    s.combo++;
    s.bestCombo = Math.max(s.bestCombo, s.combo);
    s.score += points * Math.min(5, 1 + Math.floor(s.combo / 5));
  }

  function remove(s, item) { s.belt.splice(s.belt.indexOf(item), 1); }

  function checkWin(s) {
    if (s.status === 'play' && !s.queue.length && !s.belt.length) {
      s.status = 'won';
      s.events.push({ type: 'won' });
    }
  }

  // Das Band beschleunigt gleichmäßig, je mehr Teile schon gekommen sind
  const speedOf = (s) => 1 + LEVELS[s.index].ramp * (1 - s.queue.length / s.size);

  function step(s, dt) {
    // Eine laufende Presse fährt auch nach dem Levelende noch hoch
    for (const m in s.bins) {
      const b = s.bins[m];
      if (b.press > 0) b.press = Math.max(0, b.press - dt);
    }
    if (s.status !== 'play') return;
    const lv = LEVELS[s.index];
    s.speed = speedOf(s);
    for (const it of s.belt) it.x += (dt * s.speed) / lv.travel;
    s.wait -= dt * s.speed;
    if (s.wait <= 0 && s.queue.length) {
      const kind = s.queue.shift();
      s.belt.push({ id: s.nextId++, kind, x: 0 });
      // Nach einem Becher mehr Luft, weil daraus zwei Teile werden
      s.wait += lv.gap * (kind === 'yogurt' ? 1.7 : 1);
    }
    for (const it of s.belt.filter((i) => i.x >= 1)) {
      if (s.status !== 'play') break;
      remove(s, it);
      s.done += it.kind === 'yogurt' ? 2 : 1;
      fail(s, 'spill', { item: it });
    }
    checkWin(s);
  }

  function tapBin(s, mat) {
    const b = s.bins[mat];
    if (s.status !== 'play' || !b || b.press > 0) return;
    const cap = LEVELS[s.index].cap;
    if (b.count >= cap) {
      b.press = PRESS_TIME;
      b.count = 0;
      s.cubes++;
      good(s, cap * 10);
      s.events.push({ type: 'press', mat, combo: s.combo });
      return;
    }
    const it = front(s);
    if (!it) return;
    remove(s, it);
    s.done += it.kind === 'yogurt' ? 2 : 1;
    if (KINDS[it.kind] === mat) {
      b.count++;
      good(s, 10);
      s.events.push({ type: 'sort', mat, item: it, combo: s.combo, full: b.count >= cap });
    } else {
      fail(s, 'wrong', { mat, item: it });
    }
    checkWin(s);
  }

  function tapItem(s, id) {
    const it = s.belt.find((i) => i.id === id);
    if (s.status !== 'play' || !it) return false;
    if (it.kind === 'battery') {
      remove(s, it);
      s.done++;
      good(s, 20);
      s.events.push({ type: 'hazard', item: it, combo: s.combo });
      checkWin(s);
      return true;
    }
    if (it.kind === 'yogurt') {
      it.kind = 'cup';
      s.belt.push({ id: s.nextId++, kind: 'lid', x: it.x - 0.12 });
      s.score += 10;
      s.events.push({ type: 'split', item: it });
      return true;
    }
    return false;
  }

  const stars = (s) => (s.status === 'won' ? s.lives : 0);

  const api = { KINDS, LEVELS, LIVES, PRESS_TIME, createGame, step, tapBin, tapItem, front, stars };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Logic = api;
})(typeof window !== 'undefined' ? window : globalThis);
