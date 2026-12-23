const test = require('node:test');
const assert = require('node:assert');
const I = require('../idle.js');
const T = 1e12, all = (n) => Object.fromEntries(I.HALLS.map((h) => [h.id, n]));
test('Welten: der Reihe nach kaufen, hin und her springen, nichts geht verloren', () => {
  const w = I.tidy({ v: 3, coins: 3e6, halls: { sort: 20 }, auto: { sort: true } }, T);
  assert.equal(I.price(w, 'world', 2), 0); assert.equal(I.enter(w, 1, T), -1); assert.ok(I.buy(w, 'world', 1)); assert.equal(w.coins, 1e6);
  assert.equal(I.enter(w, 1, T), 0); assert.equal(w.world, 1); assert.equal(w.coins, 0); assert.equal(w.halls.sort, 1); w.coins = 77;
  const n = I.enter(w, 0, T + 3600e3); assert.ok(n > 0, 'Verdienst in der anderen Welt'); assert.equal(w.coins, 1e6 + n); assert.equal(w.halls.sort, 20);
  const back = I.tidy(JSON.parse(JSON.stringify(w)), T + 3600e3); I.enter(back, 1, T + 3600e3); assert.equal(back.coins, 77);
  assert.equal(I.enter(back, 1, T), -1);
});
test('Alte Spielstände behalten ihre Heimatstadt', () => {
  const w = I.tidy({ v: 3, coins: 500, halls: { sort: 12, press: 3 }, quest: 5 }, T); assert.equal(w.world, 0); assert.equal(w.coins, 500); assert.equal(w.halls.press, 3); assert.equal(w.quest, 5);
});
test('Durchgespielt: Pokal einmal, +50 % in allen Welten', () => {
  const w = I.tidy({ v: 3, coins: 1e300, land: 2, halls: { ...all(1), ship: 0 } }, T), before = I.mult(w);
  assert.equal(w.party, false); I.buy(w, 'hall', 'ship'); assert.ok(w.party && w.medals[0]); assert.ok(Math.abs(I.mult(w) / before - 1.5) < 1e-9); w.party = false; I.buy(w, 'hall', 'ship'); assert.equal(w.party, false);
});
test('Besonderheiten der Welten wirken', () => {
  const w = (world, o = {}) => I.tidy({ v: 3, open: 4, world, halls: { sort: 1 }, trucks: 2, deco: [5], ...o }, T);
  assert.ok(I.mult(w(1)) > I.mult(w(0))); assert.equal(I.price(w(2), 'auto', 'sort') * 2, I.price(w(0), 'auto', 'sort')); assert.ok(I.decoBonus(w(3)) === 2 * I.decoBonus(w(0))); assert.equal(I.offlineHours(w(4)), 6);
  for (const q of I.WORLDS) assert.equal(new Set(q.halls).size, 12);
});
test('Ziele: alle fertigen auf einmal, danach nichts mehr', () => {
  const w = I.tidy({ v: 3, earned: 5, halls: { sort: 6 }, auto: { sort: true } }, T), d = I.due(w), c = w.coins;
  assert.ok(d > 0); assert.equal(w.quest, 0); assert.equal(I.claim(w), d); assert.equal(w.coins, c + d); assert.equal(w.quest, 3); assert.equal(I.claim(w), 0); assert.equal(I.due(w), 0);
});
test('Nebenaufgaben: jede Belohnung und die Truhe gibt es genau einmal', () => {
  const w = I.tidy({ v: 3, halls: { sort: 5 } }, T); let l = I.sides(w, T); assert.equal(l.length, 3); assert.equal(I.sideClaim(w, 0), 0); assert.equal(I.chestOpen(w, T), 0);
  w.coins = 1e9; for (let i = 0; i < 15; i++) I.buy(w, 'hall', 'sort'); assert.ok(I.sideClaim(w, 0) > 0); assert.equal(I.sideClaim(w, 0), 0);
  l[1].skip = l[2].skip = true; I.sideClaim(w, 1); I.sideClaim(w, 2); assert.ok(I.chestOpen(w, T) > 0); assert.equal(I.chestOpen(w, T), 0);
  assert.equal(I.sides(w, T + 1000), l); const k = l.map((q) => q.k); l = I.sides(w, T + 5 * 3600e3); assert.notDeepEqual(l.map((q) => q.k), k); assert.ok(l.every((q) => I.sideHave(w, q) === 0));
  for (let r = 0; r < 12; r++) { l.forEach((q) => { q.got = true; }); I.chestOpen(w, T); w.side.next = 1; l = I.sides(w, T); assert.equal(l.length, 3); assert.ok(l.every((q) => I.doable(w, I.SIDE[q.k][0]))); }
  assert.deepEqual(I.tidy(JSON.parse(JSON.stringify(w)), T).side, w.side);
});
