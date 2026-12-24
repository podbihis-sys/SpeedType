// Karte in Zahlen: Straßennetz, Grundstücke, Park. Dazu der Verkehr, der sich nie überlappt.
export const STREET = 3.2, LOT = [12.2, 13.4], PITCH = LOT[1] + STREET, COLS = [-15.4, 0, 15.4], ROWS = globalThis.__rows || 6; // die Godot-Fassung ist länger
export const FRONT = 7.8, PARK_END = 47.6; // Straße vor den Hallen, Straße hinter dem Park
export const LINES = [...Array.from({ length: ROWS + 1 }, (_, k) => FRONT - k * PITCH), PARK_END]; // Querstraßen
export const lot = (i) => [i % 2 ? 7.7 : -7.7, -Math.floor(i / 2) * PITCH];
export const RING = { x: 0, z: 27, rx: 8.6, rz: 11.5 }; // Rundweg im Park
// Standorte der Parkteile: [x, z, Größe, Drehung]. Mit jeder Stufe kommt ein Standort dazu.
export const SPOTS = [
  [[-3.6, 13.9, 1.1], [3.6, 13.9, 1.1], [-11, 27.2, 1.1, 1.571], [11, 27.2, 1.1, -1.571], [-3.6, 40.4, 1.1], [3.6, 40.4, 1.1]],
  [[-7.2, 16.6, 0.95], [7.2, 16.6, 0.95], [-1.9, 11.6, 0.95], [1.9, 11.6, 0.95], [-7.2, 37.6, 0.95], [7.2, 37.6, 0.95]],
  [[-11.6, 12.2, 0.85], [10.7, 12.2, 0.85], [-11.6, 40.6, 0.85], [10.7, 40.6, 0.85]],
  [[-11.6, 21.4, 1.15]],
  [[0, 27, 1.9]],
  [[-11.6, 33, 1.15]],
  [[-2.9, 20, 1.05], [2.9, 20, 1.05], [-2.9, 34.6, 1.05], [2.9, 34.6, 1.05]],
  [[11.6, 34, 1.1]],
  [[11.4, 21.4, 1.15]],
  [[0, 43.7, 1]],
];
export const TRASH = [[-5.9, 23.4], [5.9, 23.4], [-6.2, 27], [6.2, 27], [-5.9, 30.6], [5.9, 30.6], [0, 23.2], [0, 31.2]];

// ---- Wegenetz im Park: Rundweg, Weg um den Teich, Verbindungen, Tore und Stichwege ----
export const POND = { x: 0, z: 27, rx: 5.9, rz: 4.3 };
export const WAYS = (() => {
  const nodes = [], links = [], add = (x, z, type) => nodes.push({ x, z, type, to: [] }) - 1;
  const link = (a, b, type) => { nodes[a].to.push(b); nodes[b].to.push(a); links.push([a, b, type]); };
  const loop = (r, n, type) => { const l = Array.from({ length: n }, (_, i) => add(r.x + Math.cos(i / n * 2 * Math.PI) * r.rx, r.z + Math.sin(i / n * 2 * Math.PI) * r.rz, type)); l.forEach((a, i) => link(a, l[(i + 1) % n], type)); return l; };
  const ring = loop(RING, 24, 'ring'), pond = loop(POND, 16, 'pond');
  for (const [a, b] of [[0, 0], [6, 4], [12, 8], [18, 12]]) link(ring[a], pond[b], 'path');
  link(ring[18], add(0, 9.7, 'gate'), 'path'); link(ring[13], add(-13.6, 24, 'gate'), 'path'); link(ring[23], add(13.6, 24, 'gate'), 'path');
  link(ring[6], add(0, 41.4, 'stop'), 'path'); link(ring[10], add(-9.5, 32.9, 'stop'), 'path'); link(ring[2], add(9.7, 33.3, 'stop'), 'path');
  return { nodes, links };
})();
// Leute im Park: biegen an jeder Kreuzung zufällig ab, bleiben mal stehen, gehen durch die Tore hinaus und herein
export function createWalkers(rng = Math.random) {
  const N = WAYS.nodes, gates = N.map((n, i) => i).filter((i) => N[i].type === 'gate'), list = [], pick = (l) => l[Math.floor(rng() * l.length)];
  const ok = (w, i) => !w.bike || ['ring', 'gate'].includes(N[i].type);
  const next = (w, a, from) => { const l = N[a].to.filter((i) => ok(w, i)), q = l.filter((i) => i !== from); return pick(q.length ? q : l); };
  return {
    list,
    add(speed, bike = false) { const w = { speed, bike, x: 0, z: 0, a: 0, off: bike ? 0.55 : 0.3, s: 0, wait: 0, out: false }; do w.from = Math.floor(rng() * N.length); while (!ok(w, w.from)); w.to = next(w, w.from, -1); [w.x, w.z] = [N[w.from].x, N[w.from].z]; list.push(w); return w; },
    step(dt) {
      for (const w of list) {
        if (w.wait > 0) { w.wait -= dt; if (w.wait <= 0 && w.out) { w.out = false; w.from = pick(gates); w.to = next(w, w.from, -1); w.s = 0; w.x = N[w.from].x; w.z = N[w.from].z; } continue; }
        let A = N[w.from], B = N[w.to], L = Math.hypot(B.x - A.x, B.z - A.z); w.s += w.speed * dt;
        if (w.s >= L) {
          const was = w.from; w.from = w.to; w.s -= L;
          if (B.type === 'gate') { w.out = true; w.wait = 1 + rng() * 4; continue; }
          if (!w.bike && (B.type === 'stop' || (B.type === 'pond' && rng() < 0.05))) w.wait = 2 + rng() * 4;
          w.to = next(w, w.from, was); A = N[w.from]; B = N[w.to]; L = Math.hypot(B.x - A.x, B.z - A.z);
        }
        const dx = (B.x - A.x) / L, dz = (B.z - A.z) / L, k = 1 - Math.exp(-dt * 7);
        w.x += (A.x + dx * w.s - dz * w.off - w.x) * k + dx * w.speed * dt * (1 - k); w.z += (A.z + dz * w.s + dx * w.off - w.z) * k + dz * w.speed * dt * (1 - k);
        const turn = Math.atan2(-dz, dx) - w.a; w.a += Math.atan2(Math.sin(turn), Math.cos(turn)) * Math.min(1, dt * 6);
      }
    },
  };
}

const R = 3, IN = 1.6, LANE = 0.75, GAP = 0.7;
export function createTraffic(rng = Math.random) {
  const edges = [], out = new Map(), key = (i, k) => i * 100 + k;
  const link = (a, b) => { const p = [COLS[a[0]], LINES[a[1]]], q = [COLS[b[0]], LINES[b[1]]], L = Math.hypot(q[0] - p[0], q[1] - p[1]), d = [(q[0] - p[0]) / L, (q[1] - p[1]) / L]; const e = { p, d, L, a: key(...a), b: key(...b), n: [-d[1] * LANE, d[0] * LANE], cars: [] }; edges.push(e); if (!out.has(e.a)) out.set(e.a, []); out.get(e.a).push(e); };
  const both = (a, b) => { link(a, b); link(b, a); };
  const last = LINES.length - 1; // Park-Querstraße
  LINES.forEach((_, k) => { for (let i = 0; i < 2; i++) both([i, k], [i + 1, k]); });
  for (let i = 0; i < 3; i++) for (let k = 0; k < ROWS; k++) both([i, k], [i, k + 1]);
  both([0, 0], [0, last]); both([2, 0], [2, last]);
  const taken = new Map(), cars = [];
  const at = (e, s) => [e.p[0] + e.d[0] * s + e.n[0], e.p[1] + e.d[1] * s + e.n[1]];
  function turn(c) {
    const e = c.e, f = c.next, A = at(e, e.L - R - c.len / 2), B = at(f, R + c.len / 2);
    const straight = Math.abs(e.d[0] * f.d[0] + e.d[1] * f.d[1]) > 0.5;
    // Kurvenpunkt: Schnitt der beiden Fahrspuren
    const C = straight ? [(A[0] + B[0]) / 2, (A[1] + B[1]) / 2] : e.d[0] ? [B[0], A[1]] : [A[0], B[1]];
    // Erst mitten auf der Kreuzung einlenken, damit das Heck nicht ausschert
    const a = straight ? A : at(e, e.L - IN), b = straight ? B : at(f, IN), gap = (p, q) => Math.hypot(q[0] - p[0], q[1] - p[1]), l1 = gap(A, a), l2 = straight ? gap(A, B) : gap(a, b) * 1.12, l3 = gap(b, B);
    c.curve = [A, a, C, b, B, l1, l2, l3]; c.size = l1 + l2 + l3; c.u = 0;
  }
  // Ampeln an jeder Kreuzung mit mindestens drei Straßen: längs grün, gelb, quer grün, gelb
  let clock = 0;
  const hasLight = (n) => out.get(n).length > 2;
  const first = new Map(); // Blaulicht bekommt Grün
  function light(e) { const p = first.get(e.b); if (p) return !p.d[0] === !e.d[0] ? 'g' : 'r'; const q = (clock + (Math.floor(e.b / 100) + e.b % 100) * 2.3) % 15, s = e.d[0] ? (q + 7.5) % 15 : q; return s < 5.8 ? 'g' : s < 6.8 ? 'y' : 'r'; }
  // Wegsuche für Einsatzfahrzeuge: Zahl der Straßenstücke bis zum Ziel
  function routes(goal) { const dist = new Map([[goal, 0]]), todo = [goal]; for (const g of todo) for (const e of edges) if (e.b === g.a && e.a !== g.b && !dist.has(e)) { dist.set(e, dist.get(g) + 1); todo.push(e); } return dist; }
  const choose = (e, c) => { const o = out.get(e.b).filter((f) => f.b !== e.a); if (c?.goal && e !== c.goal) return o.reduce((a, f) => ((c.way.get(f) ?? 99) < (c.way.get(a) ?? 99) ? f : a)); return o[Math.floor(rng() * o.length)]; };
  return {
    cars, edges, light, hasLight,
    // Einsatz: schickt ein Fahrzeug mit Blaulicht zu einem Straßenstück, dort hält es (hold)
    send(c, goal, hold = false) { c.goal = goal; c.hold = hold; c.siren = !!goal; if (goal) { c.way = routes(goal); if (!c.curve && taken.get(c.e.b) !== c) c.next = choose(c.e, c); } },
    remove(c) { cars.splice(cars.indexOf(c), 1); const i = c.e.cars.indexOf(c); if (i >= 0) c.e.cars.splice(i, 1); if (taken.get(c.e.b) === c) taken.delete(c.e.b); },
    // Setzt ein Fahrzeug auf ein freies Stück Straße
    add(len, speed) {
      for (let k = 0; k < 60; k++) {
        const e = edges[Math.floor(rng() * edges.length)], s = R + len / 2 + 0.2; if (e.cars.some((o) => o.s - o.len / 2 < s + len / 2 + GAP) || [...taken.values()].some((c) => c.next === e)) continue;
        const c = { len, speed, v: 0, e, s, next: choose(e), curve: null, u: 0, x: 0, z: 0, a: 0 }; e.cars.push(c); cars.push(c); return c;
      }
      return null;
    },
    step(dt) {
      clock += dt; first.clear(); for (const c of cars) if (c.siren && !c.curve && !(c.hold && c.e === c.goal)) first.set(c.e.b, c.e);
      for (const c of cars) {
        if (c.curve) {
          c.v = Math.min(c.speed * (c.siren ? 1.5 : 0.7), c.v + dt * 4); c.u += c.v * dt / c.size;
          if (c.u >= 1) { taken.delete(c.e.b); c.e = c.next; c.s = R + c.len / 2; c.e.cars.push(c); c.curve = null; c.next = choose(c.e, c); }
        } else {
          const e = c.e, stop = e.L - R - c.len / 2; let room = stop - c.s;
          if (c.hold && e === c.goal) room = Math.max(0, Math.min(room, e.L / 2 - c.s));
          for (const o of e.cars) if (o !== c && o.s > c.s) room = Math.min(room, o.s - o.len / 2 - c.s - c.len / 2 - GAP);
          const h = taken.get(e.b); if (h && h !== c && h.e === e) room = Math.min(room, h.s + (h.curve ? h.u * h.size * 0.8 : 0) - h.len / 2 - c.s - c.len / 2 - GAP); // fährt gerade vor mir ab
          const f = c.next, need = R + c.len + GAP, go = c.s > stop - 2.5 && !taken.has(e.b) && (c.siren || !hasLight(e.b) || light(e) === 'g') && f.cars.every((o) => o.s - o.len / 2 > need) && room >= stop - c.s - 1e-6;
          if (go || taken.get(e.b) === c) { taken.set(e.b, c); room = Math.min(room, stop - c.s) + 3; }
          c.v = Math.max(0, Math.min(c.speed * (c.siren ? 2 : 1), c.v + dt * 3, Math.sqrt(Math.max(0, room) * 5)));
          c.s += Math.min(c.v * dt, Math.max(0, taken.get(e.b) === c ? stop - c.s : room));
          if (taken.get(e.b) === c && c.s >= stop - 1e-6) { e.cars.splice(e.cars.indexOf(c), 1); turn(c); }
        }
        if (c.curve) {
          const [A, a, C, b, B, l1, l2, l3] = c.curve, s = c.u * c.size;
          const line = (p, q, k) => { c.x = p[0] + (q[0] - p[0]) * k; c.z = p[1] + (q[1] - p[1]) * k; };
          if (s < l1) { line(A, a, s / l1); c.a = Math.atan2(-c.e.d[1], c.e.d[0]); }
          else if (s > l1 + l2) { line(b, B, Math.min(1, (s - l1 - l2) / l3)); c.a = Math.atan2(-c.next.d[1], c.next.d[0]); }
          else { const q = (s - l1) / l2, m = 1 - q; c.x = m * m * a[0] + 2 * m * q * C[0] + q * q * b[0]; c.z = m * m * a[1] + 2 * m * q * C[1] + q * q * b[1]; c.a = Math.atan2(-(m * (C[1] - a[1]) + q * (b[1] - C[1])), m * (C[0] - a[0]) + q * (b[0] - C[0])); }
        }
        else { [c.x, c.z] = at(c.e, c.s); c.a = Math.atan2(-c.e.d[1], c.e.d[0]); }
      }
    },
  };
}
