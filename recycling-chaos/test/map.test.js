const test = require('node:test');
const assert = require('node:assert');
const rngFrom = (a) => () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
// Überlappen sich zwei gedrehte Rechtecke? (Trennachsen)
const hit = (a, b) => {
  const box = (c) => { const u = [Math.cos(c.a), -Math.sin(c.a)], v = [-u[1], u[0]]; return { c: [c.x, c.z], u, v, h: [c.len / 2, c.w / 2] }; };
  const A = box(a), B = box(b), dot = (p, q) => p[0] * q[0] + p[1] * q[1], d = [B.c[0] - A.c[0], B.c[1] - A.c[1]];
  return [A.u, A.v, B.u, B.v].every((n) => Math.abs(dot(d, n)) < [A, B].reduce((s, k) => s + k.h[0] * Math.abs(dot(k.u, n)) + k.h[1] * Math.abs(dot(k.v, n)), 0));
};
test('Verkehr: 15 Minuten lang berührt sich nichts, und alle kommen voran', async () => {
  const { createTraffic } = await import('../map.js');
  for (const seed of [1, 2, 3]) {
    const t = createTraffic(rngFrom(seed)), way = [];
    for (let i = 0; i < 19; i++) { const kind = i % 3, c = t.add([3.2, 2.1, 1.7][kind], [3.2, 4, 2.8][kind]); assert.ok(c); c.w = [1.05, 0.95, 0.5][kind]; way.push(0); }
    let last = t.cars.map((c) => [c.x, c.z]);
    for (let i = 0; i < 15 * 60 * 30; i++) {
      t.step(1 / 30);
      t.cars.forEach((c, k) => { if (i) way[k] += Math.hypot(c.x - last[k][0], c.z - last[k][1]); last[k] = [c.x, c.z]; });
      if (i % 3 === 0) for (let a = 0; a < t.cars.length; a++) for (let b = a + 1; b < a + t.cars.length && b < t.cars.length; b++) assert.ok(!hit(t.cars[a], t.cars[b]), `Zusammenstoß ${a}/${b} nach ${i / 30} s`);
    }
    assert.ok(Math.min(...way) > 500, `steht im Stau: ${Math.min(...way)}`);
  }
});
test('Ampeln: niemand fährt bei Rot los, längs und quer nie zugleich grün', async () => {
  const { createTraffic } = await import('../map.js');
  const t = createTraffic(rngFrom(4)), was = new Map(); for (let i = 0; i < 20; i++) t.add(2.1, 3.6);
  for (let i = 0; i < 6000; i++) {
    const lit = new Map(t.edges.map((e) => [e, t.light(e)]));
    for (const a of t.edges) for (const b of t.edges) if (a.b === b.b && !a.d[0] !== !b.d[0]) assert.ok(!(lit.get(a) === 'g' && lit.get(b) !== 'r'));
    t.step(1 / 30);
    for (const c of t.cars) { if (c.curve && !was.get(c) && t.hasLight(c.e.b)) assert.ok(t.light(c.e) === 'g' || c.green > i - 90, `bei Rot gefahren: ${i - c.green} Bilder, ${i}`); was.set(c, !!c.curve); if (!c.curve && t.light(c.e) === 'g') c.green = i; }
  }
});
test('Einsatz: die Feuerwehr findet jedes Ziel, hält dort und fährt danach weiter', async () => {
  const { createTraffic } = await import('../map.js');
  const t = createTraffic(rngFrom(5)); for (let i = 0; i < 22; i++) t.add(2.1, 3.6);
  const c = t.add(3.2, 3.2); let worst = 0;
  for (let k = 0; k < 12; k++) {
    const goal = t.edges[(k * 37) % t.edges.length]; t.send(c, goal, true); let n = 0;
    while (!(c.e === goal && !c.curve && Math.abs(c.s - goal.L / 2) < 0.6 && c.v < 0.4) && n < 30 * 120) { if (c.e === goal && c.s > goal.L / 2 + 0.7) { t.send(c, goal, true); } t.step(1 / 30); n++; }
    worst = Math.max(worst, n / 30); t.send(c, null); for (let i = 0; i < 300; i++) t.step(1 / 30);
  }
  assert.ok(worst < 60, `zu langsam: ${worst} s`);
});
test('Parkteile haben Abstand und liegen neben dem Rundweg', async () => {
  const { SPOTS, RING } = await import('../map.js');
  const rad = [1.35, 0.6, 2.4, 1.6, 2.2, 1.9, 1.5, 1.7, 1.8, 1.7], all = SPOTS.flatMap((l, i) => l.map((p) => ({ i, p, r: rad[i] })));
  for (let a = 0; a < all.length; a++) {
    for (let b = a + 1; b < all.length; b++) { const A = all[a], B = all[b]; if (A.i === 4 || B.i === 4) continue; const d = Math.hypot(A.p[0] - B.p[0], A.p[1] - B.p[1]); assert.ok(d >= A.r + B.r, `Teil ${A.i} und ${B.i}: ${d.toFixed(1)}`); }
    const [x, z] = all[a].p; assert.ok(Math.abs(x) + all[a].r < 14.2 && z > 10 && z < 46, `Teil ${all[a].i} im Park`);
    if (all[a].i !== 4) { let near = 99; for (let q = 0; q < 6.3; q += 0.02) near = Math.min(near, Math.hypot(RING.x + Math.cos(q) * RING.rx - x, RING.z + Math.sin(q) * RING.rz - z)); assert.ok(near > 1.3 + all[a].r * 0.45, `Teil ${all[a].i} auf dem Weg: ${near.toFixed(1)}`); }
  }
});
test('Parkwege: hängen zusammen, führen an nichts gegen, und Leute nutzen alle Wege', async () => {
  const { WAYS, SPOTS, createWalkers } = await import('../map.js');
  const { nodes, links } = WAYS, seen = new Set([0]), todo = [0]; for (const a of todo) for (const b of nodes[a].to) if (!seen.has(b)) { seen.add(b); todo.push(b); }
  assert.equal(seen.size, nodes.length);
  const rad = [1.35, 0.6, 2.2, 1.6, 0, 1.7, 1.5, 1.4, 1.6, 1.5];
  for (const [a, b] of links) for (let k = 0; k <= 1; k += 0.1) { const x = nodes[a].x + (nodes[b].x - nodes[a].x) * k, z = nodes[a].z + (nodes[b].z - nodes[a].z) * k; SPOTS.forEach((l, i) => rad[i] && l.forEach(([sx, sz]) => assert.ok(Math.hypot(x - sx, z - sz) > rad[i] + 0.3, `Weg bei ${x.toFixed(1)}/${z.toFixed(1)} zu nah an Teil ${i}`))); }
  const w = createWalkers(rngFrom(3)), used = new Set(); for (let i = 0; i < 10; i++) w.add(1); for (let i = 0; i < 5; i++) w.add(2.4, true);
  for (let i = 0; i < 30 * 600; i++) { w.step(1 / 30); for (const p of w.list) { used.add(Math.min(p.from, p.to) + '-' + Math.max(p.from, p.to)); if (p.bike) assert.notEqual(nodes[p.to].type, 'pond'); assert.ok(Math.abs(p.x) < 14.5 && p.z > 9 && p.z < 43); } }
  for (const [a, b] of links) assert.ok(used.has(Math.min(a, b) + '-' + Math.max(a, b)), 'Weg nie benutzt');
});
