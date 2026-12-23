const test = require('node:test');
const assert = require('node:assert');
const I = require('../idle.js');
const fresh = (o) => Object.assign(I.tidy(null, 0), o);
const H = 3600e3;

test('Halle läuft von Hand einmal, mit Automat immer weiter', () => {
  const w = fresh();
  assert.equal(I.tick(w, 5, 0).length, 0);
  assert.ok(I.tap(w, 'sort'));
  assert.equal(I.tap(w, 'sort'), false); // läuft schon
  assert.deepEqual(I.tick(w, 1.6, 0), [{ id: 'sort', sum: 1 }]);
  assert.equal(I.tick(w, 5, 0).length, 0); // wartet wieder
  w.coins = 1e3;
  assert.ok(I.buy(w, 'auto', 'sort'));
  assert.equal(I.tick(w, 6, 0)[0].sum, 4);
});
test('Mehrfachkauf kostet genau so viel wie Einzelkäufe', () => {
  const a = fresh({ coins: 1e9 }), h = I.HALLS[0]; let sum = 0;
  for (let i = 0; i < 10; i++) { sum += I.cost(h, 1 + i); }
  assert.ok(Math.abs(sum - I.cost(h, 1, 10)) <= 10);
  const n = I.most(h, 1, 5000);
  assert.ok(I.cost(h, 1, n) <= 5000 && I.cost(h, 1, n + 1) > 5000);
  assert.ok(I.buy(a, 'hall', 'sort', 10)); assert.equal(a.halls.sort, 11);
});
test('Schwellen verdoppeln den Verdienst und ändern das Aussehen', () => {
  const w = fresh(), h = I.HALLS[0];
  w.halls.sort = 9; const a = I.pay(w, h); w.halls.sort = 10; const b = I.pay(w, h);
  assert.ok(Math.abs(b / a - 2 * 10 / 9) < 1e-9);
  assert.deepEqual([0, 1, 9, 10, 25, 50, 100].map(I.look), [0, 1, 1, 2, 3, 4, 5]);
  assert.deepEqual([0, 1, 5, 12, 25].map(I.decoLook), [0, 1, 2, 3, 4]);
});
test('Grundstück, Geld und Obergrenzen werden geprüft', () => {
  const w = fresh();
  assert.equal(I.buy(w, 'hall', 'press'), false);
  w.coins = 1e30;
  assert.equal(I.buy(w, 'hall', 'shred'), false);
  assert.equal(I.buy(w, 'auto', 'press'), false); // Halle fehlt
  assert.ok(I.buy(w, 'land')); assert.ok(I.buy(w, 'hall', 'shred')); assert.ok(I.buy(w, 'land')); assert.equal(I.buy(w, 'land'), false);
  let n = 0; while (I.buy(w, 'deco', 0)) n++; assert.equal(n, I.DECO_MAX);
  assert.ok(Math.abs(I.mult(w) - (1 + 0.03 * I.DECO_MAX)) < 1e-9);
});
test('Ohne dich: nur Automaten, höchstens 2 bzw. 8 Stunden, Boost zählt anteilig', () => {
  const w = fresh();
  assert.equal(I.offline(w, H), 0);
  w.auto.sort = true; const r = I.rate(w);
  assert.equal(I.offline(w, H), Math.floor(r * 3600));
  assert.equal(I.offline(w, 50 * H), Math.floor(r * 7200));
  w.night = true; assert.equal(I.offline(w, 50 * H), Math.floor(r * 8 * 3600));
  w.boost = H; assert.equal(I.offline(w, 50 * H), Math.floor(r * 9 * 3600));
  assert.equal(I.offline(fresh({ since: 5 * H, auto: { sort: true } }), H), 0); // Uhr zurückgestellt
});
test('Boost: Verdienst mal zwei, stapelt bis 8 Stunden', () => {
  const w = fresh(); w.auto.sort = true;
  let n = 0; while (I.boost(w, 0)) n++;
  assert.equal(n, 4); assert.equal(w.boost, 8 * H);
  assert.equal(I.tick(w, 1.6, 0)[0].sum, 2);
});
test('Aufgaben: Belohnung nur nach Erfüllung, Ziel bleibt fest, gehen nie aus', () => {
  const w = fresh();
  assert.equal(I.claim(w), 0);
  Object.assign(w, { earned: 1, coins: 1e200, shifts: 1 });
  while (I.buy(w, 'land')); for (const h of I.HALLS) { I.buy(w, 'hall', h.id); }
  for (let k = 0; k < 60; k++) {
    const q = I.quest(w); assert.ok(I.questText(w, q) && q.need > 0);
    if (w.quest >= I.QUESTS.length) { I.buy(w, 'hall', 'sort'); assert.equal(I.quest(w).need, q.need); }
    for (let j = 0; j < 400 && I.quest(w).have(w) < I.quest(w).need; j++) {
      if (q.go in w.halls) { if (/utomat/.test(q.text)) I.buy(w, 'auto', q.go); else I.buy(w, 'hall', q.go); } else if (q.go.startsWith('deco')) I.buy(w, 'deco', +q.go.slice(4)); else if (q.go === 'world') I.buy(w, 'world', 1); else I.buy(w, 'truck');
    }
    assert.ok(I.claim(w) > 0, q.text);
  }
});
test('kaputte und alte Spielstände werden sicher gelesen', () => {
  for (const d of [null, {}, { coins: 500, halls: { sort: 5 } }, { v: 3, coins: 'x', land: 99, deco: 'x', prog: { sort: 7 }, since: 9e15 }]) {
    const w = I.tidy(d, 1000);
    assert.ok(w.halls.sort >= 1 && Number.isFinite(w.coins) && w.deco.length === 10 && w.land <= 2 && w.since <= 1000);
  }
  const w = fresh({ coins: 12.5 }); w.halls.sort = 7;
  assert.deepEqual(I.tidy(JSON.parse(JSON.stringify(w)), 0), w);
});
test('große Zahlen bleiben lesbar', () => {
  assert.equal(I.fmt(12345), '12.345'); assert.equal(I.fmt(1.5e6), '1,5 Mio.'); assert.equal(I.fmt(2.345e12), '2,34 Bio.');
});
test('Name: wird gesäubert, gekürzt und bleibt gespeichert', () => {
  const I2 = require('../idle.js');
  assert.equal(I2.cleanName('  Max\n  Muster  '), 'Max Muster');
  assert.equal(I2.cleanName('   '), ''); assert.equal(I2.cleanName(5), '');
  assert.equal([...I2.cleanName('😀'.repeat(30))].length, 14);
  assert.equal(I2.tidy({ v: 3, name: 'Ayşe' }, 1).name, 'Ayşe'); assert.equal(I2.tidy({ v: 3 }, 1).name, '');
});
