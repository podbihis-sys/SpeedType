// Spielregeln ohne Grafik. Läuft im Browser (window.Logic) und in Node (Tests).
(function (root) {
  const KINDS = {
    can: 'metal', tin: 'metal', lid: 'metal',
    bottle: 'plastic', canister: 'plastic', cup: 'plastic',
    news: 'paper', box: 'paper',
    wine: 'glass', jar: 'glass',
    battery: 'hazard', yogurt: 'combo', cash: 'bonus',
  };
  const PICK = { metal: ['can', 'tin'], plastic: ['bottle', 'canister'], paper: ['news', 'box'], glass: ['wine', 'jar'] };
  const PRESS_TIME = 0.7;
  const LIVES = 3;
  const CASH = 15; // Münzen je Geldsack

  // travel: Sekunden über das Band, gap: Sekunden zwischen zwei Teilen (beides zu Beginn)
  // ramp: um so viel schneller läuft das Band am Ende des Levels
  const LEVELS = [
    { n: 12, travel: 5.8, gap: 1.25, ramp: 0.45, cap: 3, mats: ['plastic', 'metal'], gift: 'Parkbank', from: 'Plastikflaschen', tip: 'Tippe auf die Tonne, in die das vorderste Teil gehört. Ist sie voll, tippe sie zum Pressen an.' },
    { n: 15, travel: 5.8, gap: 1.2, ramp: 0.45, cap: 3, mats: ['plastic', 'metal', 'paper'], gift: 'Laterne', from: 'Dosen', tip: 'Neu: Papier. Presse volle Tonnen sofort, sonst nehmen sie nichts mehr an.' },
    { n: 18, travel: 5.8, gap: 1.15, ramp: 0.42, cap: 4, mats: ['plastic', 'metal', 'paper', 'glass'], gift: 'Bäume', from: 'Töpfen aus Altpapier', tip: 'Neu: Glas. Jetzt sind alle vier Tonnen im Spiel.' },
    { n: 22, travel: 5.5, gap: 1.08, ramp: 0.42, cap: 4, cash: 1, mats: ['plastic', 'metal', 'paper', 'glass'], gift: 'Fahrrad', from: 'Getränkedosen', tip: 'Neu: Geldsäcke! Tippe sie an, bevor sie vorbeifahren.' },
    { n: 22, travel: 5.6, gap: 1.1, ramp: 0.4, cap: 4, cash: 1, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 3, gift: 'Teich', from: 'Altglas-Mosaik', tip: 'Vorsicht, Batterien! Sie dürfen in keine Tonne. Tippe direkt auf die Batterie.' },
    { n: 25, travel: 5.2, gap: 1.02, ramp: 0.38, cap: 4, cash: 1, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 4, gift: 'Rutsche', from: 'Plastikkanistern', tip: 'Mehr Batterien, mehr Tempo.' },
    { n: 22, travel: 5.6, gap: 1.12, ramp: 0.38, cap: 4, cash: 1, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, gift: 'Blumenbeet', from: 'Glasflaschen', tip: 'Joghurtbecher mit Aludeckel: Tippe auf den Becher, um beides zu trennen.' },
    { n: 26, travel: 5.2, gap: 1.02, ramp: 0.36, cap: 5, cash: 1, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, battery: 3, gift: 'Windrad', from: 'Schrott', tip: 'Batterien und Becher zusammen.' },
    { n: 30, travel: 4.9, gap: 0.95, ramp: 0.34, cap: 5, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 4, battery: 4, gift: 'Kiosk', from: 'Karton', tip: 'Fast geschafft. Ruhig bleiben.' },
    { n: 36, travel: 4.6, gap: 0.9, ramp: 0.3, cap: 5, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], yogurt: 5, battery: 5, gift: 'Heißluftballon', from: 'Plastiktüten', tip: 'Das große Finale.' },
    // Welt 2: Recyclinghof
    { n: 22, travel: 5.5, gap: 1.08, ramp: 0.4, cap: 4, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 0, yogurt: 0, gift: 'Müll-LKW', from: 'Altmetall', tip: 'Willkommen auf dem Recyclinghof! Hier verdient dein Betrieb Geld.', perk: 'Dein erster LKW fährt und dein Gelände ist offen. Bau dort Hallen!' },
    { n: 24, travel: 5.4, gap: 1.06, ramp: 0.4, cap: 4, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 2, yogurt: 0, gift: 'Büro', from: 'Karton', tip: 'Mit dem Büro kannst du Manager einstellen.', perk: 'Jetzt kannst du Manager einstellen.' },
    { n: 26, travel: 5.3, gap: 1.04, ramp: 0.38, cap: 4, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 2, yogurt: 2, gift: 'Papierfabrik', from: 'Altpapier', tip: 'Die erste Anlage. Sie verdient auch, wenn du nicht spielst.' },
    { n: 26, travel: 5.2, gap: 1.02, ramp: 0.38, cap: 4, cash: 2, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 3, yogurt: 2, gift: 'Glashütte', from: 'Altglas', tip: 'Mehr Anlagen, mehr Geld.' },
    { n: 28, travel: 5.1, gap: 1.0, ramp: 0.36, cap: 5, cash: 3, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 3, yogurt: 3, gift: 'Metallschmelze', from: 'Schrott', tip: 'Ein Manager kann volle Tonnen für dich pressen.' },
    { n: 30, travel: 5.0, gap: 0.98, ramp: 0.36, cap: 5, cash: 3, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 4, yogurt: 3, gift: 'Kunststoffwerk', from: 'Plastikflaschen', tip: 'Achte auf das Tempo in der zweiten Hälfte.' },
    { n: 30, travel: 4.9, gap: 0.96, ramp: 0.35, cap: 5, cash: 3, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 4, yogurt: 4, gift: 'Solaranlage', from: 'Glas und Metall', tip: 'Größere Tonnen helfen jetzt spürbar.' },
    { n: 32, travel: 4.8, gap: 0.94, ramp: 0.34, cap: 5, cash: 3, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 5, yogurt: 4, gift: 'Verladekran', from: 'Stahlschrott', tip: 'Viele Sonderteile. Ruhig bleiben.', perk: 'Dein Betrieb verdient jetzt 20 % mehr.' },
    { n: 34, travel: 4.7, gap: 0.92, ramp: 0.33, cap: 5, cash: 4, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 5, yogurt: 5, gift: 'Lagerhalle', from: 'Wellblech', tip: 'Fast am Ziel.', perk: 'Dein Betrieb sammelt eine Stunde länger Geld.' },
    { n: 38, travel: 4.5, gap: 0.9, ramp: 0.32, cap: 5, cash: 4, mats: ['plastic', 'metal', 'paper', 'glass'], battery: 5, yogurt: 5, gift: 'Firmenzentrale', from: 'allem, was du gesammelt hast', tip: 'Das Finale von Welt 2.', perk: 'Dein Betrieb verdient jetzt 50 % mehr.' },
  ];

  // Ausbau: jede Stufe gibt einer Tonne einen Platz mehr
  const PRICES = [100, 250, 500];

  // Gekauft wird nur mit Münzen aus dem Spiel. Ändert wallet und meldet, ob es geklappt hat.
  function buy(wallet, mat) {
    const price = PRICES[wallet.up[mat] || 0];
    if (!price || wallet.coins < price) return false;
    wallet.coins -= price;
    wallet.up[mat] = (wallet.up[mat] || 0) + 1;
    return true;
  }

  // Sieg: ein Zehntel der Punkte, Niederlage: die Hälfte davon
  const coins = (s) => Math.round(s.score / (s.status === 'won' ? 10 : 20)) + s.cash;

  // ---- Betrieb (Welt 2) ----
  // level: ab so vielen geschafften Leveln in Welt 2 steht die Anlage, income: Münzen je Minute und Stufe
  const PLANTS = [
    { id: 'paper', name: 'Papierfabrik', level: 3, income: 6, price: 200 },
    { id: 'glass', name: 'Glashütte', level: 4, income: 8, price: 260 },
    { id: 'metal', name: 'Metallschmelze', level: 5, income: 10, price: 320 },
    { id: 'plastic', name: 'Kunststoffwerk', level: 6, income: 12, price: 400 },
    { id: 'solar', name: 'Solaranlage', level: 7, income: 15, price: 500 },
  ];
  const PLANT_MAX = 5;
  const TRUCKS = [0, 300, 600, 1200, 2400]; // Preis des 1. bis 5. LKW, der erste kommt mit dem Level
  const MANAGERS = [
    { id: 'press', name: 'Pia Press', job: 'Presst volle Tonnen automatisch', price: 600 },
    { id: 'safety', name: 'Willi Wachsam', job: 'Kümmert sich um Batterien und Becher', price: 900 },
    { id: 'night', name: 'Nora Nacht', job: 'Der Betrieb sammelt 8 statt 2 Stunden', price: 400 },
  ];
  // ---- Gelände: Hallen auf 12 Bauplätzen, je 4 pro Grundstück ----
  // income: Münzen je Minute und Stufe, boost: Aufschlag auf alles je Stufe, hours: längere Sammelzeit je Stufe
  const HALLS = [
    { id: 'sort', name: 'Sortierhalle', price: 250, income: 8 },
    { id: 'press', name: 'Presshalle', price: 500, income: 12 },
    { id: 'rack', name: 'Hochregallager', price: 900, hours: 1 },
    { id: 'depot', name: 'LKW-Depot', price: 1500, boost: 0.05 },
    { id: 'shred', name: 'Schredderhalle', price: 9000, income: 20 },
    { id: 'wash', name: 'Waschanlage', price: 14000, income: 26 },
    { id: 'melt', name: 'Gießerei', price: 22000, income: 34 },
    { id: 'bench', name: 'Bankfabrik', price: 32000, income: 42 },
    { id: 'bike', name: 'Fahrradfabrik', price: 110000, income: 65 },
    { id: 'robot', name: 'Roboterhalle', price: 170000, income: 85 },
    { id: 'power', name: 'Kraftwerk', price: 240000, boost: 0.08 },
    { id: 'ship', name: 'Versandzentrum', price: 320000, income: 120 },
  ];
  const HALL_MAX = 5, PER_LAND = 4;
  const LANDS = [0, 12000, 150000]; // das erste Grundstück gehört dir schon
  const hallLand = (id) => Math.floor(HALLS.findIndex((h) => h.id === id) / PER_LAND);
  const hallPrice = (w, h) => { const n = w.halls[h.id] || 0; return n < HALL_MAX ? Math.round(h.price * 3 ** n / 10) * 10 : 0; };
  const hallSum = (w, key) => HALLS.reduce((a, h) => a + (h[key] || 0) * (w.halls[h.id] || 0), 0);

  const plantLevel = (w, p, done) => (done >= p.level ? 1 + (w.plants[p.id] || 0) : 0);
  const plantPrice = (w, p) => (1 + (w.plants[p.id] || 0) < PLANT_MAX ? p.price * (1 + (w.plants[p.id] || 0)) : 0);
  const trucks = (w, done) => (done >= 1 ? 1 + w.trucks : 0);

  // Münzen pro Minute. done: geschaffte Level in Welt 2
  function income(w, done) {
    const sum = PLANTS.reduce((a, p) => a + p.income * plantLevel(w, p, done), 0) + hallSum(w, 'income');
    return sum * (1 + hallSum(w, 'boost')) * (1 + 0.25 * Math.max(0, trucks(w, done) - 1)) * (done >= 8 ? 1.2 : 1) * (done >= 10 ? 1.5 : 1);
  }
  const storeMinutes = (w, done) => (w.managers.night ? 480 : 120) + (done >= 9 ? 60 : 0) + 60 * hallSum(w, 'hours');
  // Was seit dem letzten Abholen verdient wurde
  function pending(w, done, now) {
    const min = Math.max(0, (now - w.since) / 60000);
    return Math.floor(Math.min(min, storeMinutes(w, done)) * income(w, done));
  }
  function collect(w, done, now) {
    const got = pending(w, done, now);
    w.coins += got;
    w.since = now;
    return got;
  }
  function buyBiz(w, done, type, id, now) {
    let price = 0;
    const plant = PLANTS.find((p) => p.id === id), man = MANAGERS.find((m) => m.id === id);
    if (type === 'plant' && plant && plantLevel(w, plant, done)) price = plantPrice(w, plant);
    if (type === 'truck' && done >= 1) price = TRUCKS[1 + w.trucks] || 0;
    if (type === 'manager' && man && done >= 2 && !w.managers[id]) price = man.price;
    const hall = HALLS.find((h) => h.id === id);
    if (type === 'hall' && hall && done >= 1 && hallLand(id) <= w.land) price = hallPrice(w, hall);
    if (type === 'land' && done >= 1) price = LANDS[1 + w.land] || 0;
    if (!price || w.coins < price) return false;
    collect(w, done, now); // bisher Verdientes noch zum alten Satz abrechnen
    w.coins -= price;
    if (type === 'plant') w.plants[id] = (w.plants[id] || 0) + 1;
    if (type === 'hall') w.halls[id] = (w.halls[id] || 0) + 1;
    if (type === 'land') w.land++;
    if (type === 'truck') w.trucks++;
    if (type === 'manager') w.managers[id] = true;
    return true;
  }

  function createGame(index, rng = Math.random, up = {}, managers = {}) {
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
    const real = queue.length;
    // Geldsäcke mittendrin, nie als letztes Teil
    for (let i = 0; i < (lv.cash || 0); i++) queue.splice(2 + Math.floor(rng() * (queue.length - 3)), 0, 'cash');
    const bins = {};
    for (const m of lv.mats) bins[m] = { count: 0, press: 0, wait: 0, cap: lv.cap + (up[m] || 0) };
    return {
      index, queue, bins, belt: [], nextId: 1, wait: 0.4,
      lives: LIVES, score: 0, combo: 0, bestCombo: 0, cubes: 0,
      size: queue.length, speed: 1,
      cash: 0, auto: { press: !!managers.press, safety: !!managers.safety },
      done: 0, total: real + (lv.yogurt || 0),
      status: 'play', events: [],
    };
  }

  const front = (s) => s.belt.reduce((a, b) => (b.kind !== 'cash' && (!a || b.x > a.x) ? b : a), null);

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
      if (it.kind === 'cash') continue; // verpasstes Geld kostet kein Leben
      s.done += it.kind === 'yogurt' ? 2 : 1;
      fail(s, 'spill', { item: it });
    }
    // Manager arbeiten etwas langsamer als ein flinker Spieler
    if (s.auto.press) for (const m in s.bins) {
      const b = s.bins[m];
      b.wait = b.count >= b.cap && !b.press ? b.wait + dt : 0;
      if (b.wait > 0.45) tapBin(s, m);
    }
    if (s.auto.safety) for (const it of s.belt.filter((i) => i.x > 0.4 && ['hazard', 'combo'].includes(KINDS[i.kind]))) tapItem(s, it.id);
    checkWin(s);
  }

  function tapBin(s, mat) {
    const b = s.bins[mat];
    if (s.status !== 'play' || !b || b.press > 0) return;
    const cap = b.cap;
    if (b.count >= cap) {
      b.press = PRESS_TIME;
      b.count = 0;
      s.cubes++;
      good(s, cap * 10);
      s.events.push({ type: 'press', mat, cap, combo: s.combo });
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
    if (it.kind === 'cash') {
      remove(s, it);
      s.cash += CASH;
      s.events.push({ type: 'cash', item: it });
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

  const api = { KINDS, LEVELS, LIVES, PRICES, PRESS_TIME, CASH, HALLS, HALL_MAX, PER_LAND, LANDS, hallLand, hallPrice, storeMinutes, PLANTS, PLANT_MAX, TRUCKS, MANAGERS, buy, buyBiz, coins, income, pending, collect, plantLevel, plantPrice, trucks, createGame, step, tapBin, tapItem, front, stars };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Logic = api;
})(typeof window !== 'undefined' ? window : globalThis);
