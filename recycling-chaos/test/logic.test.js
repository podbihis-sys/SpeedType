const test = require('node:test');
const assert = require('node:assert');
const L = require('../logic.js');

const rngFrom = (seed) => () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);

function play(index, seed, delay, choose) {
  const s = L.createGame(index, rngFrom(seed));
  let cool = 0;
  for (let t = 0; t < 200 && s.status === 'play'; t += 0.02) {
    L.step(s, 0.02);
    cool -= 0.02;
    if (cool <= 0 && choose(s)) cool = delay;
  }
  return s;
}

function careful(s) {
  const cap = L.LEVELS[s.index].cap;
  const full = Object.keys(s.bins).find((m) => s.bins[m].count >= cap && !s.bins[m].press);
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
