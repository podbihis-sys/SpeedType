const test = require('node:test');
const assert = require('node:assert');
test('Besuche: meistens Investoren, Aufgaben selten und klein belohnt', async () => {
  const J = await import('../jobs.js');
  const kinds = Array.from({ length: 30 }, (_, k) => J.makeJob(k).kind);
  assert.equal(kinds.filter((k) => k === 'invest').length, 20);
  for (const k of ['quiz', 'clean', 'grow', 'fire', 'chase']) assert.equal(kinds.filter((q) => q === k).length, 2);
  for (const rate of [0, 5, 1e6, 1e15]) assert.ok(J.offer(rate) > J.thanks(rate) * 5);
  assert.ok(J.offer(1e6) > J.offer(1e3));
  for (let k = 0; k < 30; k++) { const c = J.crew(k); assert.equal(c.length, 3); assert.equal(typeof c[0], 'string'); }
});
