const test = require('node:test');
const assert = require('node:assert');
const L = require('../logic.js');

const rngFrom = (seed) => () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);

function play(index, seed, delay, choose, up) {
  const s = L.createGame(index, rngFrom(seed), up);
  let cool = 0;
  for (let t = 0; t < 200 && s.status === 'play'; t += 0.02) {
    L.step(s, 0.02);
    cool -= 0.02;
    if (cool <= 0 && choose(s)) cool = delay;
  }
  return s;
}

function careful(s) {
  const full = Object.keys(s.bins).find((m) => s.bins[m].count >= s.bins[m].cap && !s.bins[m].press);
  if (full) return L.tapBin(s, full), true;
  const it = L.front(s);
  if (!it || it.x < 0.05) return false;
  const mat = L.KINDS[it.kind];
  if (mat === 'hazard' || mat === 'combo') return L.tapItem(s, it.id);
  if (s.bins[mat].press) return false;
  return L.tapBin(s, mat), true;
}

test('jedes Level ist mit 0,42 s je Aktion ohne Fehler schaffbar', () => {
  for (let i = 0; i < L.LEVELS.length; i++)
    for (let seed = 1; seed <= 50; seed++) {
      const s = play(i, seed, 0.42, careful);
      assert.equal(L.stars(s), 3, `Level ${i + 1}, Seed ${seed}: ${s.status}, Leben ${s.lives}`);
      assert.equal(s.done, s.total);
    }
});

test('Raten und Nichtstun verlieren', () => {
  for (let i = 0; i < L.LEVELS.length; i++) {
    assert.equal(play(i, 7, 1, () => false).status, 'lost');
  }
  const r = rngFrom(99);
  let won = 0;
  for (let seed = 1; seed <= 100; seed++) {
    const s = play(3, seed, 0.5, (g) => (L.tapBin(g, L.LEVELS[3].mats[Math.floor(r() * 4)]), true));
    if (s.status === 'won') won++;
  }
  assert.ok(won <= 2, `durch Raten gewonnen: ${won}`);
});

const put = (s, kind, x = 0.5) => { const it = { id: s.nextId++, kind, x }; s.belt.push(it); return it; };

test('volle Tonne nimmt nichts an, sondern presst', () => {
  const s = L.createGame(0);
  s.bins.metal.count = 3;
  put(s, 'can');
  L.tapBin(s, 'metal');
  assert.equal(s.belt.length, 1);
  assert.equal(s.cubes, 1);
  L.tapBin(s, 'metal'); // während des Pressens gesperrt
  assert.equal(s.belt.length, 1);
  assert.equal(s.lives, 3);
});

test('falsche Tonne und Batterie in der Tonne kosten je ein Leben', () => {
  const s = L.createGame(4);
  put(s, 'can'); L.tapBin(s, 'paper');
  put(s, 'battery'); L.tapBin(s, 'metal');
  assert.equal(s.lives, 1);
  assert.equal(s.combo, 0);
});

test('Becher wird in Plastik und Metall getrennt', () => {
  const s = L.createGame(6);
  const y = put(s, 'yogurt');
  assert.ok(L.tapItem(s, y.id));
  assert.deepEqual(s.belt.map((i) => i.kind).sort(), ['cup', 'lid']);
  L.tapBin(s, 'plastic'); L.tapBin(s, 'metal');
  assert.equal(s.belt.length, 0);
  assert.equal(s.lives, 3);
});

test('nach der Niederlage passiert nichts mehr', () => {
  const s = L.createGame(0);
  for (let i = 0; i < 4; i++) put(s, 'can', 1.1);
  L.step(s, 0.01);
  assert.equal(s.status, 'lost');
  assert.equal(s.lives, 0);
  L.tapBin(s, 'metal');
  assert.equal(s.lives, 0);
});

test('früh getrennter Becher: Deckel liegt mit Abstand hinter dem Becher', () => {
  const s = L.createGame(6);
  const y = put(s, 'yogurt', 0.01);
  L.tapItem(s, y.id);
  const lid = s.belt.find((i) => i.kind === 'lid');
  assert.ok(y.x - lid.x > 0.1);
  assert.equal(L.front(s), y);
});

test('das Band wird im Lauf des Levels schneller', () => {
  for (let i = 0; i < L.LEVELS.length; i++) {
    const s = L.createGame(i, rngFrom(3));
    L.step(s, 0.01);
    const start = s.speed;
    s.queue.length = 0;
    put(s, 'can', 0);
    L.step(s, 0.01);
    assert.ok(start < 1.05 && s.speed >= 1.3, `Level ${i + 1}: ${start} -> ${s.speed}`);
  }
});

test('Ausbau: kostet Münzen, hat ein Ende und macht die Tonne größer', () => {
  const w = { coins: 360, up: {} };
  assert.ok(L.buy(w, 'glass'));
  assert.ok(L.buy(w, 'glass'));
  assert.deepEqual(w, { coins: 10, up: { glass: 2 } });
  assert.equal(L.buy(w, 'paper'), false); // zu wenig Münzen
  w.coins = 9999;
  assert.ok(L.buy(w, 'glass'));
  assert.equal(L.buy(w, 'glass'), false); // voll ausgebaut
  const s = L.createGame(3, Math.random, w.up);
  assert.equal(s.bins.glass.cap, L.LEVELS[3].cap + 3);
  assert.equal(s.bins.paper.cap, L.LEVELS[3].cap);
});

test('voll ausgebaut wird seltener gepresst und bleibt schaffbar', () => {
  const up = { plastic: 3, metal: 3, paper: 3, glass: 3 };
  for (let seed = 1; seed <= 20; seed++) {
    const a = play(9, seed, 0.42, careful), b = play(9, seed, 0.42, careful, up);
    assert.equal(b.status, 'won');
    assert.ok(b.cubes < a.cubes);
  }
});

const firm = (o) => ({ coins: 0, up: {}, plants: {}, trucks: 0, managers: {}, halls: {}, land: 0, since: 0, ...o });

test('Betrieb verdient über die Zeit, aber nicht unbegrenzt', () => {
  const w = firm(), min = 60000;
  assert.equal(L.pending(w, 2, 60 * min), 0); // noch keine Anlage
  assert.equal(L.pending(w, 3, 10 * min), 60);
  assert.equal(L.pending(w, 3, 9999 * min), 720); // Lager nach 2 Stunden voll
  assert.equal(L.pending(firm({ managers: { night: true } }), 3, 9999 * min), 2880);
  assert.equal(L.pending(firm({ since: 5 * min }), 3, 0), 0); // Uhr zurückgestellt
  assert.equal(L.collect(w, 3, 10 * min), 60);
  assert.equal(L.collect(w, 3, 10 * min), 0);
  assert.equal(w.coins, 60);
});

test('Käufe im Betrieb: freigeschaltet, bezahlbar und mit Obergrenze', () => {
  const w = firm({ coins: 1e6 });
  assert.equal(L.buyBiz(w, 1, 'manager', 'press', 0), false); // erst mit Büro
  assert.equal(L.buyBiz(w, 2, 'plant', 'paper', 0), false); // noch nicht gebaut
  assert.equal(L.buyBiz(firm(), 10, 'truck', '', 0), false); // kein Geld
  assert.ok(L.buyBiz(w, 2, 'manager', 'press', 0));
  assert.equal(L.buyBiz(w, 2, 'manager', 'press', 0), false);
  let n = 0;
  while (L.buyBiz(w, 10, 'plant', 'paper', 0)) n++;
  assert.equal(n, L.PLANT_MAX - 1);
  n = 0;
  while (L.buyBiz(w, 10, 'truck', '', 0)) n++;
  assert.equal(L.trucks(w, 10), 5);
});

test('Manager pressen und sichern selbst', () => {
  const s = L.createGame(14, rngFrom(2), {}, { press: true, safety: true });
  s.bins.metal.count = s.bins.metal.cap;
  put(s, 'battery', 0.39);
  for (let i = 0; i < 40; i++) L.step(s, 0.02);
  assert.equal(s.cubes, 1);
  assert.ok(!s.belt.some((i) => i.kind === 'battery'));
  assert.equal(s.lives, 3);
});

test('Geldsack: antippen bringt Münzen, verpassen kostet nichts', () => {
  const s = L.createGame(12);
  const a = put(s, 'cash', 0.9), can = put(s, 'can', 0.2);
  assert.equal(L.front(s), can);
  L.tapItem(s, a.id);
  assert.equal(s.cash, L.CASH);
  put(s, 'cash', 0.999);
  L.step(s, 0.05);
  assert.equal(s.lives, 3);
});

test('Hallen: nur auf eigenem Land, werden teurer, wirken auf Verdienst und Sammelzeit', () => {
  const w = firm({ coins: 1e9 });
  assert.equal(L.buyBiz(w, 0, 'hall', 'sort', 0), false); // Gelände noch zu
  assert.ok(L.buyBiz(w, 1, 'hall', 'sort', 0));
  assert.equal(L.income(w, 1), 8);
  assert.equal(L.buyBiz(w, 1, 'hall', 'shred', 0), false); // Land fehlt
  assert.ok(L.buyBiz(w, 1, 'land', '', 0));
  assert.ok(L.buyBiz(w, 1, 'hall', 'shred', 0));
  assert.equal(L.income(w, 1), 28);
  assert.ok(L.buyBiz(w, 1, 'hall', 'depot', 0));
  assert.ok(Math.abs(L.income(w, 1) - 28 * 1.05) < 1e-9);
  assert.ok(L.buyBiz(w, 1, 'hall', 'rack', 0));
  assert.equal(L.storeMinutes(w, 1), 180);
  let last = 0, n = 0;
  for (;;) { const p = L.hallPrice(w, L.HALLS[0]); if (!L.buyBiz(w, 1, 'hall', 'sort', 0)) break; assert.ok(p > last); last = p; n++; }
  assert.equal(n, L.HALL_MAX - 1);
  assert.ok(L.buyBiz(w, 1, 'land', '', 0));
  assert.equal(L.buyBiz(w, 1, 'land', '', 0), false);
});
