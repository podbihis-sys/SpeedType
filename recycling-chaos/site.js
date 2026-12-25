// Die Karte in 3D: Hallen mit laufendem Sortierband, Straßennetz mit Verkehr, Stadtpark, Personen
import * as THREE from 'three';
import * as M from './models.js';
import { makeDeco } from './deco.js';
import * as C from './city.js';
import { createTraffic, lot, LOT, LINES, COLS, STREET, PITCH, ROWS, FRONT, PARK_END, RING, POND, WAYS, SPOTS, TRASH, createWalkers } from './map.js';
import { THEMES, house } from './themes.js';

const { HALLS, PER_LAND, LANDS, DECO, look, decoLook } = window.Idle;
const { box, cyl, ball, torus, cone, lathe, rod, mesh, win, chimney } = M;
const shared = (o) => { o.userData.shared = true; return o; };
const at = (o, x, y, z, s = 1, ry = 0) => { o.position.set(x, y, z); o.scale.setScalar(s); o.rotation.y = ry; return o; };

// Halle aus n Abschnitten. Hinten auf dem Platz, vorne bleibt Hof für Ware und Maschinen.
const LOOK = {
  sort: { c: '#2f86ea', roof: 'saw' }, press: { c: '#f0502f', roof: 'round' }, rack: { c: '#ffbf1f', roof: 'tall' }, depot: { c: '#23b567', roof: 'flat' },
  shred: { c: '#7a5cf0', roof: 'saw' }, wash: { c: '#19b3c9', roof: 'round' }, melt: { c: '#6b7a8c', roof: 'saw' }, bench: { c: '#c98545', roof: 'gable' },
  bike: { c: '#ff4f86', roof: 'gable' }, robot: { c: '#e9eef2', roof: 'flat' }, power: { c: '#ffd02e', roof: 'flat' }, ship: { c: '#1c4fa8', roof: 'round' },
};
function shell(id, level, T) {
  const n = level + 2, { roof } = LOOK[id], c = T.halls?.[HALLS.findIndex((h) => h.id === id)] || LOOK[id].c, u = 0.93, w = 0.35 + n * u, d = 3.5, h = (roof === 'tall' ? 2.4 + level * 0.55 : 1.9 + level * 0.12), z = -1.75, p = [];
  p.push([box(w + 0.3, 0.16, d + 0.3, 0.04), '#8c8f99', [0, 0.08, z]], [box(w, h, d, 0.08), c, [0, h / 2 + 0.1, z]], [box(w + 0.02, 0.28, d + 0.02, 0.03), '#ffffff', [0, h - 0.25, z]]);
  for (let i = 0; i < n; i++) {
    const x = (i - (n - 1) / 2) * u;
    if (roof === 'saw') p.push([cyl(u * 0.66, u * 0.66, d + 0.1, 3), '#f7f1e3', [x, h + 0.42, z], [1.57, 0.52, 0]], [box(0.06, 0.5, d - 0.5, 0.02), '#7fd4f5', [x + u * 0.47, h + 0.3, z]]);
    if (roof === 'gable') p.push([box(u + 0.04, 0.12, d * 0.62, 0.03), i % 2 ? '#e9442c' : '#f7604a', [x, h + 0.55, z + d * 0.26], [0.55, 0, 0]], [box(u + 0.04, 0.12, d * 0.62, 0.03), i % 2 ? '#e9442c' : '#f7604a', [x, h + 0.55, z - d * 0.26], [-0.55, 0, 0]]);
    if (roof === 'flat' || roof === 'tall') p.push([box(0.62, 0.34, 0.62, 0.06), '#c9d5df', [x, h + 0.36, z - 0.5]], [cyl(0.2, 0.2, 0.08, 14), '#5b6b7b', [x, h + 0.56, z - 0.5]]);
    // Rolltore und Fenster im Wechsel
    if (i % 2 === 0) p.push([box(0.78, 1.15, 0.08, 0.02), '#3a3350', [x, 0.7, z + d / 2 + 0.03]], ...[0.45, 0.75, 1.05].map((y) => [box(0.72, 0.05, 0.1, 0.01), '#8d86a8', [x, y, z + d / 2 + 0.05]]), [box(0.86, 0.1, 0.4, 0.03), '#ffd02e', [x, 1.38, z + d / 2 + 0.16]]);
    else p.push([box(0.66, 0.5, 0.08, 0.02), '#9be4ff', [x, 0.95, z + d / 2 + 0.03]]);
    if (roof === 'tall') for (let y = 1.75; y < h - 0.5; y += 0.55) p.push([box(0.66, 0.3, 0.08, 0.02), '#fff1c4', [x, y, z + d / 2 + 0.03]]);
  }
  if (roof === 'round') p.push([cyl(d * 0.51, d * 0.51, w + 0.12, 26), '#eef3f6', [0, h + 0.02, z], [0, 0, 1.57], [0.52, 1, 1]], ...Array.from({ length: n + 1 }, (_, i) => [cyl(d * 0.52, d * 0.52, 0.12, 26), '#b9c7d2', [(i - n / 2) * u, h + 0.02, z], [0, 0, 1.57], [0.53, 1, 1]]));
  if (roof === 'flat' || roof === 'tall') p.push([box(w + 0.16, 0.16, d + 0.16, 0.04), '#f7f1e3', [0, h + 0.14, z]]);
  return p;
}
const rnd = (i) => { const v = Math.sin(i * 91.7) * 4375.5; return v - Math.floor(v); };
const MATS = ['plastic', 'metal', 'paper', 'glass'], BOXES = ['#e9442c', '#2f86ea', '#23b567', '#ffbf1f', '#a35bff'];

// Was im Hof steht. Rückgabe: [feste Teile, einzelne Objekte, Dampfquellen]
const YARD = {
  sort: (n) => [Array.from({ length: Math.min(5, n + 1) }, (_, i) => i).flatMap((i) => [[box(0.95, 0.8, 0.8, 0.05), BOXES[i % 5], [-2.7 + i * 1.12, 0.48, 1.7]], [box(1.02, 0.12, 0.88, 0.03), '#ffffff', [-2.7 + i * 1.12, 0.92, 1.7]]]), [at(M.heap(2), 3, 0, 1.7, 0.5)]],
  press: (n) => [[], Array.from({ length: n * 3 }, (_, i) => at(shared(M.cube(MATS[i % 4])), -2.7 + (i % 6) * 1.02, 0.42 + Math.floor(i / 6) * 0.8, 1.6 + (i % 2) * 0.1, 0.95, 0.06 * (i % 3)))],
  rack: (n) => [Array.from({ length: n + 1 }, (_, i) => i).flatMap((i) => [[box(0.9, 0.12, 0.8, 0.02), '#b9793e', [-2.5 + i * 1, 0.1, 1.7]], [box(0.8, 0.7, 0.7, 0.04), BOXES[i % 5], [-2.5 + i * 1, 0.52, 1.7]], ...(i % 2 ? [[box(0.7, 0.55, 0.62, 0.04), '#d59a5b', [-2.5 + i * 1, 1.14, 1.7]]] : [])]), []],
  depot: (n) => [Array.from({ length: 6 }, (_, i) => [box(0.07, 0.02, 2.8, 0.005), '#ffffff', [-3.1 + i * 1.24, 0.09, 1.9]]), Array.from({ length: n }, (_, i) => at(M.truck(BOXES[i]), -2.48 + i * 1.24, 0.08, 1.9, 0.72, -Math.PI / 2))],
  shred: (n) => [[[lathe([[0.25, 0], [0.4, 0.1], [1.05, 1.1], [1.1, 1.15], [0.95, 1.12], [0.3, 0.1]], 22), '#ffbf1f', [-2, 1, 1.5]], [box(1.1, 1, 1.1, 0.08), '#4c5a6b', [-2, 0.5, 1.5]], ...Array.from({ length: 14 + n * 9 }, (_, i) => { const a = rnd(i) * 6.3, r = rnd(i + 50) * 1.3; return [box(0.3, 0.1, 0.22, 0.02), ['#c9d5df', '#8ea1b2', '#e9442c', '#5fd0ff'][i % 4], [1.2 + Math.cos(a) * r * 1.4, 0.15 + (1.3 - r) * 0.65 * rnd(i + 9), 1.6 + Math.sin(a) * r * 0.8], [a, r, a]]; })], []],
  wash: (n) => [Array.from({ length: n }, (_, i) => -2.6 + i * 1.28).flatMap((x) => [[cyl(0.56, 0.56, 0.8, 24), '#ffffff', [x, 0.4, 1.6]], [cyl(0.48, 0.48, 0.06, 24), '#22b8f0', [x, 0.82, 1.6]], [ball(0.12, 8), '#ffffff', [x + 0.2, 0.88, 1.7]], [ball(0.09, 8), '#ffffff', [x - 0.15, 0.88, 1.45]], [rod([x, 0.6, 1.05], [x, 0.6, 0], 0.09), '#5b6b7b']]), []],
  melt: (n) => [[...Array.from({ length: Math.min(3, n) }, (_, i) => chimney(-1.4 + i * 0.75, -3.1, 4.6 - i * 0.6, '#c9d5df')).flat(), ...Array.from({ length: 1 + Math.floor(n / 2) }, (_, i) => -1.9 + i * 1.9).flatMap((x) => [[lathe([[0, 0], [0.42, 0], [0.62, 0.85], [0.56, 0.9], [0, 0.8]], 20), '#3b4654', [x, 0.25, 1.6]], [cyl(0.53, 0.53, 0.05, 20), '#ff7a12', [x, 1.1, 1.6]], [box(1.5, 0.25, 1, 0.05), '#5b6b7b', [x, 0.13, 1.6]]])], [], [[-1.4, 4.8, -3.1], [-0.65, 4.2, -3.1]]],
  bench: (n) => [[[box(1.1, 0.5, 0.8, 0.03), '#b9793e', [2.5, 0.3, 1.8]], [box(1, 0.4, 0.7, 0.03), '#d59a5b', [2.5, 0.75, 1.8]]], Array.from({ length: Math.min(4, 1 + Math.floor(n * 0.8)) }, (_, i) => at(M.GIFTS[0].make(), -2.4 + (i % 2) * 2.3, 0.08, 1.2 + Math.floor(i / 2) * 1.3, 0.72))],
  bike: (n) => [[], Array.from({ length: n }, (_, i) => at(M.GIFTS[3].make(), -2.5 + i * 1.25, 0.08, 1.7, 0.72, 0.9))],
  robot: (n) => [[[box(5.8, 0.24, 0.8, 0.08), '#2b2140', [0, 0.6, 1.2]], [box(5.8, 0.1, 0.08, 0.03), '#c9d5df', [0, 0.74, 1.62]]], []],
  power: (n) => [[...Array.from({ length: Math.min(2, Math.ceil(n / 2)) }, (_, i) => [lathe([[1.05, 0], [0.75, 1.5], [0.72, 2.1], [0.86, 2.8], [0.78, 2.8], [0.64, 2.1], [0.9, 0]], 28), '#f4f6f8', [-2.2 + i * 2.2, 0.08, 1.4]]), ...Array.from({ length: n }, (_, i) => [box(0.85, 0.06, 0.8, 0.02), '#1c4fa8', [1.7 + (i % 2) * 0.95, 0.5, 0.6 + Math.floor(i / 2) * 0.95], [0.5, 0, 0]])], [], [[-2.2, 3, 1.4], [0, 3, 1.4]]],
  ship: (n) => [[...Array.from({ length: n * 2 }, (_, i) => [box(1.9, 0.75, 0.8, 0.04), BOXES[i % 5], [-2.2 + (i % 3) * 2.05, 0.46 + Math.floor(i / 3) * 0.78, 1.7]]), ...[-3.3, 3.3].flatMap((x) => [[box(0.18, 3.7, 0.18, 0.03), '#ffd02e', [x, 1.85, 1]], [box(0.18, 3.7, 0.18, 0.03), '#ffd02e', [x, 1.85, 2.5]], [box(0.2, 0.2, 1.7, 0.03), '#ffd02e', [x, 3.7, 1.75]]]), [box(6.9, 0.3, 0.34, 0.04), '#ffd02e', [0, 3.85, 1.75]]], []],
};
// Roboterarm mit eigenem Gelenk
export function arm(x) {
  const g = new THREE.Group(); g.position.set(x, 0.08, 2.4);
  g.add(mesh([[cyl(0.42, 0.5, 0.3, 20), '#3a3350', [0, 0.15, 0]]]));
  const a = new THREE.Group(); a.position.y = 0.3; g.add(a);
  a.add(mesh([[ball(0.32, 16), '#ff8f1c', [0, 0.1, 0]], [rod([0, 0.1, 0], [0, 1.3, 0.35], 0.16), '#ff8f1c'], [ball(0.24, 14), '#3a3350', [0, 1.3, 0.35]], [rod([0, 1.3, 0.35], [0, 1.2, -0.75], 0.12), '#ff8f1c'], [box(0.3, 0.3, 0.12, 0.03), '#3a3350', [0, 1.1, -0.78]]]));
  g.userData.arm = a; return g;
}


// ---- Kulisse aus einfachen Kisten (wenige Dreiecke) ----
const cube = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const car = (c) => mesh([[box(2, 0.42, 0.92, 0.14), c, [0, 0.42, 0]], [box(1.1, 0.4, 0.8, 0.14), '#e6f6ff', [-0.1, 0.78, 0]], [box(0.95, 0.1, 0.74, 0.04), c, [-0.1, 1, 0]], ...[-0.62, 0.62].flatMap((x) => [-0.42, 0.42].map((z) => [cyl(0.21, 0.21, 0.14, 12), '#22202e', [x, 0.22, z], [1.57, 0, 0]])), ...[-0.28, 0.28].flatMap((z) => [[box(0.06, 0.12, 0.18, 0.02), '#fff3a0', [1, 0.46, z]], [box(0.06, 0.12, 0.18, 0.02), '#ff4a3c', [-1, 0.46, z]]])]);
function rider(shirt, skin, frame) { const g = new THREE.Group(), b = M.painted({ '#f03a24': frame }, () => M.GIFTS[3].make()), p = M.person(shirt, skin); b.scale.setScalar(0.72); p.position.set(-0.22, 0.62, 0); p.scale.setScalar(0.62); p.rotation.set(0, Math.PI / 2, 0); g.add(b, p); return g; }
const S = 1.3, BELT_Z = -0.75, BIN_X = [-2.5, -0.35, 1.8, 3.95], RUN = [-5, 5], KIND = [['bottle', 0], ['can', 1], ['news', 2], ['wine', 3], ['canister', 0]];
const beltBase = [
  [cube(10.3, 0.3, 0.95), '#2b2140', [0, 0.72, BELT_Z]], ...[-0.5, 0.5].map((z) => [cube(10.4, 0.14, 0.08), '#c9d5df', [0, 0.92, BELT_Z + z]]), ...[-4.4, -1.4, 1.4, 4.4].map((x) => [cube(0.16, 0.62, 0.8), '#5b6b7b', [x, 0.31, BELT_Z]]),
  [box(1, 1.1, 1.3, 0.12), '#e9361f', [-5.15, 1.5, BELT_Z]], [cube(0.2, 0.75, 0.9), '#2b2140', [-4.66, 1.35, BELT_Z]], [cube(1.15, 0.16, 1.45), '#ffd02e', [-5.15, 2.1, BELT_Z]], [cube(0.8, 1, 1), '#8c8f99', [-5.15, 0.5, BELT_Z]],
  ...BIN_X.flatMap((x, i) => { const c = ['#ffbf1f', '#a9bccd', '#2f86ea', '#23b567'][i]; return [[cube(1.3, 0.12, 1.05), c, [x, 0.12, 0.78]], [cube(1.3, 0.72, 0.1), c, [x, 0.42, 1.27]], [cube(1.3, 0.72, 0.1), c, [x, 0.42, 0.29]], ...[-0.6, 0.6].map((k) => [cube(0.1, 0.72, 1.05), c, [x + k, 0.42, 0.78]]), [cube(1.42, 0.1, 0.14), '#ffffff', [x, 0.8, 1.3]]]; }),
];
const ribs = document.createElement('canvas'); ribs.width = 32; ribs.height = 4;
{ const c = ribs.getContext('2d'); c.fillStyle = '#4b3f66'; c.fillRect(0, 0, 32, 4); c.fillStyle = '#8576a8'; c.fillRect(0, 0, 6, 4); }

export const createSite = (environment, shadows, save) => { const T = THEMES[save.world]; return M.painted(T.swap, () => buildSite(environment, shadows, save, T)); };
function buildSite(environment, shadows, save, look3d) {
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(look3d.sky); scene.fog = new THREE.Fog(look3d.sky, 130, 320);
  scene.environment = environment; scene.environmentIntensity = 0.4;
  const sun = new THREE.DirectionalLight('#fff1da', 2.1); sun.castShadow = shadows;
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.05; sun.shadow.radius = 4;
  Object.assign(sun.shadow.camera, { left: -27, right: 27, top: 27, bottom: -27, near: 1, far: 100 });
  scene.add(sun, sun.target, new THREE.HemisphereLight('#e4f6ff', '#9fb77c', 0.6));
  const flat = (w, d, c, x, y, z) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshStandardMaterial({ color: c, roughness: 0.95 })); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); m.receiveShadow = true; scene.add(m); return m; };
  const still = (parts, shade = true) => { const m = mesh(parts, 'matte'); m.castShadow = shade; scene.add(m); return m; };
  const TOP = LINES[ROWS], midZ = (TOP + PARK_END) / 2, longZ = PARK_END - TOP;

  // ---- Boden und Straßen ----
  const dock = look3d.dock && globalThis.__rows, EDGE = 22.9; // Hafen: das Land endet am Kai, ringsum liegt Wasser
  const more = -91.8 - TOP; if (dock) { const n = TOP - 3.2, s = PARK_END + 7; flat(160 + EDGE, s - n, look3d.ground, (EDGE - 160) / 2, -0.08, (s + n) / 2); flat(460, 460, '#35b9dd', 0, -0.5, -60); } else flat(320, 320 + more, look3d.ground, 0, -0.08, -30 - more / 2);
  const tar = look3d.tar, road = [], line = [], dash = (x, z, along) => line.push([cube(along ? 0.9 : 0.1, 0.02, along ? 0.1 : 0.9), '#ffffff', [x, 0.05, z]]);
  for (const x of COLS) { const l = x ? longZ : FRONT - TOP, z = x ? midZ : (FRONT + TOP) / 2; road.push([cube(STREET + 0.9, 0.04, l + STREET + 0.9), look3d.walk, [x, -0.015, z]], [cube(STREET, 0.05, l + STREET), tar, [x, 0.005, z]]); }
  const wide = dock ? 82.4 : 130, mid = dock ? -23.8 : 0; for (const z of LINES) road.push([cube(wide, 0.04, STREET + 0.9), look3d.walk, [mid, -0.012, z]], [cube(wide, 0.05, STREET), tar, [mid, 0.008, z]]);
  for (const x of COLS) for (let k = 0; k < LINES.length; k++) {
    const z = LINES[k], up = LINES[k + 1];
    if (k < ROWS) for (let q = z - 4; q > up + 3.6; q -= 1.9) dash(x, q, false);
    for (const [dx, dz] of [[0, 1], [0, -1], [1, 0], [-1, 0]]) { // Zebrastreifen an jeder Kreuzung
      if ((!x && k === 0 && dz === 1) || (!x && k === LINES.length - 1 && dz) || (k === LINES.length - 1 && dz === 1) || (k === ROWS && dz === -1) || (dock && x > 1 && dx === 1)) continue;
      for (let i = -3; i <= 3; i++) line.push([cube(dx ? 0.75 : 0.24, 0.02, dx ? 0.24 : 0.75), '#ffffff', [x + dx * 2.35 + (dz ? i * 0.43 : 0), 0.052, z + dz * 2.35 + (dx ? i * 0.43 : 0)]]);
    }
  }
  for (const x of [COLS[0], COLS[2]]) for (let q = PARK_END - 4; q > FRONT + 3.6; q -= 1.9) dash(x, q, false);
  for (const z of LINES) for (let x = -62; x < (dock ? 13 : 63); x += 1.9) if (COLS.every((c) => Math.abs(x - c) > 3.4)) dash(x, z, true);
  still(road, false); still(line, false);

  // ---- Stadt und Bäume ringsum ----
  const homes = [], town = [], tree = (x, z, k, i) => town.push(...look3d.plant(x, z, k, i));
  let n0 = 0;
  for (let k = -3; k < ROWS; k++) for (const q of dock ? [-1] : [-1, 1]) for (const c of [0, 1, 2]) {
    if (c === 0 && k >= 0 && k < 3) homes.push({ x: q * 21.6, z: -k * PITCH - 2, q, k, h: 2.6 + Math.floor(rnd(n0 + 8) * 4) * 1.3 });
    const z = k < 0 ? 17.5 + (k + 3) * 11.5 : -k * PITCH, x = q * (21.6 + c * 7.6); n0++;
    town.push(...house(look3d, x, z - 2, n0)); tree(x + 3.6, z + 3.4, 0.9 + rnd(n0) * 0.4, n0); if (k >= 0) tree(x - 1, z + 4.2, 0.7, n0 + 1);
  }
  const south = look3d.south?.(PARK_END); if (south) town.push(...south.parts.filter((q) => !dock || q[2][0] < 18));
  else for (let i = 0; i < 7; i++) { town.push(...house(look3d, -21.6 + i * 7.2, PARK_END + 5.6, i + 40)); tree(-18 + i * 7.2, PARK_END + 4.2, 0.8, i); }
  if (!dock) for (let i = 0; i < 40; i++) tree((rnd(i) - 0.5) * 90, TOP - 5 - rnd(i + 60) * 14, 1 + rnd(i + 30), i);
  if (dock) flat(160 + EDGE, 1, '#eafcff', (EDGE - 160) / 2, -0.03, south.sea - 0.4);
  else if (south?.sea) { flat(320, 130, '#35b9dd', 0, 0.015, south.sea + 65); flat(320, 1.2, '#eafcff', 0, 0.02, south.sea); }
  for (const m of south?.movers || []) scene.add(m.o);
  if (look3d.moon) for (let i = 0; i < 26; i++) { const x = (i % 2 ? 1 : -1) * (19 + rnd(i) * 26), z = TOP + rnd(i + 9) * 130; town.push([new THREE.TorusGeometry(0.9 + rnd(i + 3) * 0.7, 0.2, 5, 14), '#a7abc0', [x, 0, z + 6], [1.571, 0, 0], [1, 1, 0.7]]); }
  if (look3d.snow || look3d.roof === 'flat') for (let i = 0; i < 16; i++) tree((i % 2 ? 1 : -1) * (12 + rnd(i) * 17), PARK_END + 6 + rnd(i + 5) * 24, 0.9 + rnd(i + 2) * 0.6, i + 1);
  if (!south) for (let i = 0; i < 26; i++) tree((rnd(i + 11) - 0.5) * 80, PARK_END + 11 + rnd(i + 70) * 12, 1 + rnd(i + 40) * 0.6, i);
  still(town);
  const hill = mesh([[-34, TOP - 30.2, 26, 12], [6, TOP - 38.2, 34, 15], [44, TOP - 32.2, 28, 13]].map(([x, z, a, h], i) => [ball(1, 28), look3d.hill[i], [x, -0.5, z], [0, 0, 0], [a, h, a * 0.6]]), 'matte'); hill.castShadow = false; scene.add(hill);

  // ---- Stadtpark ----
  flat(27.4, PARK_END - FRONT - 4.2, look3d.grass, 0, 0.02, (PARK_END + FRONT) / 2);
  const ring = (R, a, b, c, y) => { const s = new THREE.Shape(); s.absellipse(0, 0, R.rx + a, R.rz + a, 0, Math.PI * 2); const h = new THREE.Path(); h.absellipse(0, 0, R.rx + b, R.rz + b, 0, Math.PI * 2); s.holes.push(h); const m = new THREE.Mesh(new THREE.ShapeGeometry(s, 48), new THREE.MeshStandardMaterial({ color: c, roughness: 0.95 })); m.rotation.x = -Math.PI / 2; m.position.set(R.x, y, R.z); m.receiveShadow = true; scene.add(m); };
  ring(RING, 1.05, -1.05, look3d.path, 0.045); ring(RING, 0.95, 0.08, '#d9785f', 0.055); ring(POND, 0.55, -0.55, look3d.path, 0.04); // Rundweg mit Radweg, Weg um den Teich
  const ways = []; for (const [a, b, type] of WAYS.links) if (type === 'path') { const A = WAYS.nodes[a], B = WAYS.nodes[b], dx = B.x - A.x, dz = B.z - A.z, L = Math.hypot(dx, dz); ways.push([cube(L + 0.3, 0.05, B.type === 'gate' ? 1.9 : 1.4), look3d.path, [(A.x + B.x) / 2, 0.012, (A.z + B.z) / 2], [0, Math.atan2(-dz, dx), 0]]); if (B.type === 'stop') ways.push([new THREE.CylinderGeometry(1, 1, 0.05, 20), look3d.path, [B.x, 0.012, B.z]]); }
  still(ways, false);
  still([...[-1, 1].flatMap((q) => [...Array.from({ length: 19 }, (_, i) => i).filter((i) => i !== 7).map((i) => [box(0.6, 0.75, 1.75, 0.2), i % 2 ? '#2fae57' : '#28a04e', [q * 13.6, 0.35, 10.6 + i * 1.92]]), ...Array.from({ length: 6 }, (_, i) => [box(1.85, 0.75, 0.6, 0.2), i % 2 ? '#2fae57' : '#28a04e', [q * (3 + i * 1.95), 0.35, 9.9]])]), ...Array.from({ length: 14 }, (_, i) => [box(1.85, 0.6, 0.6, 0.2), i % 2 ? '#2fae57' : '#28a04e', [-12.7 + i * 1.95, 0.3, 45.6]])]);
  scene.add(mesh([...[-1, 1].flatMap((q) => [[box(0.45, 2.7, 0.45, 0.08), '#17904f', [q * 1.6, 1.35, 9.9]], [ball(0.3, 14), '#ffc21a', [q * 1.6, 2.9, 9.9]]]), [box(6.4, 1.5, 0.26, 0.12), '#ffffff', [0, 3.5, 9.9]], [box(6.1, 1.2, 0.3, 0.1), '#17904f', [0, 3.5, 9.92]]]));
  // Schild über dem Parktor mit dem Namen des Spielers
  const board = document.createElement('canvas'); board.width = 768; board.height = 148;
  const boardTex = new THREE.CanvasTexture(board); boardTex.colorSpace = THREE.SRGBColorSpace; boardTex.anisotropy = 4;
  const sign = new THREE.Mesh(new THREE.PlaneGeometry(6, 1.156), new THREE.MeshBasicMaterial({ map: boardTex })); sign.position.set(0, 3.5, 10.09); scene.add(sign);
  let signed = null;
  function writeSign(name) {
    if (signed === name) return; signed = name; const c = board.getContext('2d'), text = name ? `${look3d.park} von ${name}` : look3d.park; let size = 92;
    c.fillStyle = look3d.swap['#17904f'] || '#17904f'; c.fillRect(0, 0, 768, 148); c.fillStyle = '#ffffff'; c.textAlign = 'center'; c.textBaseline = 'middle';
    do c.font = `400 ${size}px "Lilita One", "Arial Black", sans-serif`; while (c.measureText(text).width > 730 && (size -= 4) > 30);
    c.fillText(text, 384, 78); boardTex.needsUpdate = true;
  }
  document.fonts?.load('92px "Lilita One"').then(() => { const n = signed; signed = null; if (n !== null) { writeSign(n); plane.userData.write(plane.userData.text); } }).catch(() => {});

  // Parkteile: jede Stufe bringt einen weiteren Standort, ab bestimmten Stufen ein neues Aussehen
  const deco = DECO.map((_, i) => ({ i, list: [], key: '', pop: 1, n: 0, p: new THREE.Vector3(SPOTS[i][0][0], 0, SPOTS[i][0][1]), h: [1.9, 4.2, 4, 2.2, 3.4, 4.4, 1.8, 6.9, 4, 7][i] }));
  // Parkbäume passen zur Welt: Palmen, Kakteen, Tannen oder Kristalle, mit jeder Aussehens-Stufe größer und dichter
  const grove = (style) => mesh([[0, 0, 1.25], [2.1, 1.3, 0.85], [-1.5, 2.3, 0.75], [1.2, -1.6, 0.7], [-1.9, -0.9, 0.65]].slice(0, 3 + Math.min(2, style)).flatMap(([x, z, k], i) => look3d.plant(x, z, k * (1 + style * 0.08), i + 1)), 'matte');
  function plant(d, n) {
    const style = decoLook(n), some = Math.max(1, Math.min(SPOTS[d.i].length, n)), key = `${style}/${some}`; if (d.key === key) return; d.key = key; d.n = n;
    if (d.list[0]) d.list[0].traverse((o) => { if (o.isMesh) o.geometry.dispose(); });
    for (const o of d.list) scene.remove(o); d.list = [];
    const first = n && d.i === 2 && save.world ? grove(style) : n ? makeDeco(d.i, style) : mesh([[box(1.4, 0.7, 1, 0.05), '#b98a5c', [0, 0.35, 0], [0, 0.4, 0]], [box(1.5, 0.12, 1.1, 0.03), '#e39a00', [0, 0.75, 0], [0, 0.4, 0]]]);
    SPOTS[d.i].slice(0, some).forEach(([x, z, k, ry = 0], j) => { const o = j ? first.clone() : first; at(o, x, n && M.GIFTS[d.i].y ? 2.4 : 0.05, z, n ? k : 0.9, n ? ry : 0); o.userData = first.userData; o.userData.k = 0; o.name = String(n ? k : 0.9); scene.add(o); d.list.push(o); });
  }

  // ---- Grundstücke ----
  const mark = new THREE.Mesh(new THREE.PlaneGeometry(LOT[0] - 0.1, LOT[1] - 0.1), new THREE.MeshBasicMaterial({ color: '#fff3b8' })); mark.rotation.x = -Math.PI / 2; mark.visible = false; scene.add(mark);
  const plots = HALLS.map((h, i) => {
    const [x, z] = lot(i), p = new THREE.Vector3(x, 0, z), g = new THREE.Group(); g.position.copy(p); scene.add(g);
    const pad = flat(LOT[0] - 0.7, LOT[1] - 0.7, look3d.pad, x, 0.045, z - 0.5);
    const empty = mesh([...[[-1, -1], [1, -1], [-1, 1], [1, 1]].flatMap(([a, b]) => [[cyl(0.09, 0.09, 1, 8), '#ffffff', [a * 5.2, 0.5, b * 5.6 - 0.5]], [box(0.7, 0.42, 0.05, 0.01), '#e9442c', [a * 5.2 + 0.36, 0.85, b * 5.6 - 0.5]]]), [box(2.6, 0.7, 1.8, 0.05), '#b98a5c', [-1.6, 0.35, -1.4], [0, 0.4, 0]], [box(2.4, 0.24, 0.4, 0.03), '#e39a00', [1.8, 0.16, 1], [0, 0.3, 0]], [box(2.4, 0.24, 0.4, 0.03), '#e39a00', [1.9, 0.4, 0.9], [0, 0.1, 0]], [cone(0.35, 0.8, 12), '#ff7a12', [3.6, 0.42, -2]], [cone(0.35, 0.8, 12), '#ff7a12', [-3.8, 0.42, 1.8]]]); empty.position.copy(p); scene.add(empty);
    const wild = new THREE.Group(); wild.position.copy(p); scene.add(wild); for (let k = 0; k < 4; k++) wild.add(at(M.heap(i + k), k % 2 ? 2.8 : -2.8, 0, k > 1 ? 2.4 : -3.2, 1.15, k + i));
    return { id: h.id, p, g, pad, empty, wild, n: -1, pop: 1, h: 1, arms: [], steam: [], items: [], phase: rnd(i) };
  });
  function build(b, n) {
    b.g.traverse((o) => { if (o.isMesh && !o.userData.shared) o.geometry.dispose(); }); b.tex?.dispose();
    b.g.clear(); b.n = n; b.arms = []; b.steam = []; b.items = [];
    if (!n) { b.h = 1.6; return; }
    const [parts, things = [], steam = []] = YARD[b.id](n), hall = new THREE.Group(), yard = new THREE.Group();
    hall.scale.setScalar(S); hall.position.z = -2.2; hall.add(mesh(shell(b.id, n, look3d)));
    yard.scale.setScalar(S); yard.position.z = 0.7; if (parts.length) yard.add(mesh(parts)); if (things.length) yard.add(...things);
    if (b.id === 'melt') yard.position.z = 1.2;
    if (b.id === 'robot') for (let i = 0; i < n; i++) { const a = arm(-2.6 + i * 1.3); b.arms.push(a.userData.arm); yard.add(a, at(shared(M.item(['can', 'bottle', 'jar', 'can', 'bottle'][i])), -2.6 + i * 1.3, 0.72, 1.2, 0.55)); }
    // Sortierband vor der Halle
    b.tex = new THREE.CanvasTexture(ribs); b.tex.wrapS = THREE.RepeatWrapping; b.tex.repeat.x = 20; b.tex.colorSpace = THREE.SRGBColorSpace;
    const top = new THREE.Mesh(new THREE.PlaneGeometry(10.2, 0.92), new THREE.MeshStandardMaterial({ map: b.tex, roughness: 0.6 })); top.rotation.x = -Math.PI / 2; top.position.set(0, 0.885, BELT_Z); top.receiveShadow = true;
    b.g.add(hall, yard, mesh(beltBase), top);
    for (const [kind] of KIND) { const o = shared(M.item(kind)); b.items.push(o); b.g.add(o); }
    b.worker = at(M.person('#ff8f1c', '#e3a878'), 0.7, 0, -1.75, 0.95); b.bots = [-1.4, 2.9].map((x) => { const a = arm(0); at(a, x, 0.1, -1.72, 0.85, Math.PI); b.g.add(a); return a; }); b.g.add(b.worker);
    b.steam = steam.slice(0, b.id === 'power' ? Math.ceil(n / 2) : n); b.h = b.id === 'rack' ? 4.4 + n * 0.72 : 4.6;
  }
  const byId = (id) => plots.find((b) => b.id === id);

  // ---- Verkehr: LKW, Autos und Räder auf den Straßen ----
  const net = createTraffic(), cars = [], drive = (o, len, speed) => { const c = net.add(len, speed); if (!c) return null; c.o = o; scene.add(o); cars.push(c); return c; };
  ['#e9442c', '#ffbf1f', '#5fd0ff', '#ffffff', '#7a5cf0', '#23b567', '#ff7ab0'].forEach((c) => drive(car(c), 2.1, 3.6 + rnd(c.length + cars.length) * 0.8));
  [['#ff3f7a', '#f2c29b', '#1f9fd8'], ['#1f9fd8', '#8d5a3b', '#ffbf1f'], ['#23b567', '#e3a878', '#a35bff'], ['#ffbf1f', '#f2c29b', '#e9442c']].forEach((a) => drive(rider(...a), 1.7, 2.7));
  const beat = [[C.police(), 2.1, 3.8], [C.fireTruck(), 3.4, 3.2], [C.ambulance(), 2.5, 3.6]].map((a) => drive(...a)), [cop, engine] = beat;
  const lamps = C.makeLights(net, scene);
  // Luftverkehr und Einsätze
  const heli = C.heli(), plane = C.plane(); heli.scale.setScalar(0.85); scene.add(heli, plane); heli.position.set(20, 11, -10); let air = 0, thief = null, blaze = null, followed = null;
  const flames = Array.from({ length: 8 }, (_, i) => { const f = C.flame(i); f.visible = false; scene.add(f); return f; });
  // Straßenstück vor einem Haus: rechts geht es nach hinten, links nach vorn
  const before = (h) => net.edges.find((e) => Math.abs(e.p[0] - h.q * 15.4) < 0.1 && e.d[1] === -h.q && Math.abs(e.p[1] + e.d[1] * e.L / 2 - (FRONT - (h.k + 0.5) * PITCH)) < 0.5);
  let fleet = 0;
  // ---- Leute: Spaziergänger, Radfahrer im Park, Sitzende ----
  const folk = [['#ff3f7a', '#f2c29b'], ['#2f86ea', '#8d5a3b'], ['#ffd02e', '#e3a878'], ['#23b567', '#f2c29b'], ['#a35bff', '#8d5a3b'], ['#ff8f1c', '#e3a878'], ['#19b3c9', '#f2c29b'], ['#e9442c', '#c98d62']];
  const walkers = folk.map(([a, c]) => { const m = M.person(a, c); scene.add(m); return m; });
  const riders = folk.slice(0, 6).map(([a, c], i) => { const m = rider(c === '#f2c29b' ? '#1f9fd8' : a, c, folk[(i + 3) % 8][0]); m.scale.setScalar(0.92); scene.add(m); return m; });
  const sitters = folk.slice(0, 3).map(([a, c]) => { const m = M.person(c === '#f2c29b' ? '#6b35d9' : a, c); m.scale.setScalar(0.85); scene.add(m); return m; });
  const crowd = createWalkers(), onFoot = walkers.map((_, i) => crowd.add(0.85 + (i % 4) * 0.12)), onBike = riders.map((_, i) => crowd.add(2.1 + (i % 3) * 0.25, true));
  const flakes = look3d.snow && new THREE.Points(new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(Float32Array.from({ length: 1500 }, (_, i) => (i % 3 === 1 ? Math.random() * 26 : (Math.random() - 0.5) * 60)), 3)), new THREE.PointsMaterial({ color: '#ffffff', size: 0.32, transparent: true, opacity: 0.9, depthWrite: false })); if (flakes) { flakes.frustumCulled = false; scene.add(flakes); }

  // ---- Person mit Bitte und Müll zum Einsammeln ----
  let npc = null; const waste = TRASH.map(([x, z], i) => { const o = at(M.item(['bottle', 'can', 'news', 'cup', 'jar', 'canister', 'can', 'bottle'][i]), x, 0.06, z, 1.25, i); o.visible = false; scene.add(o); return o; });
  const smoke = Array.from({ length: 16 }, () => { const m = new THREE.Mesh(new THREE.IcosahedronGeometry(0.5, 1), new THREE.MeshStandardMaterial({ color: '#ffffff', transparent: true, roughness: 1 })); m.visible = false; scene.add(m); return m; });
  let land = 0;
  const isDeco = (id) => id.startsWith('deco'), landSpot = (id) => new THREE.Vector3(0, 0, -(+id.slice(4) * 2 + 0.5) * PITCH);
  const spot = (id) => (id === 'thief' ? new THREE.Vector3(thief?.x || 0, 0, thief?.z || 0) : id === 'npc' ? npc.position : isDeco(id) ? deco[+id.slice(4)].p : id.startsWith('land') ? landSpot(id) : byId(id).p);
  const T = new THREE.Vector3();
  function clearNpc() { if (npc) { scene.remove(npc); npc.traverse((o) => { if (o.isMesh) o.geometry.dispose(); }); npc = null; } }
  return {
    scene, sun, spot, waste, plots, deco, cars, walkers, riders,
    top: (id) => (id === 'thief' ? T.set(thief?.x || 0, 1.9, thief?.z || 0) : id === 'npc' ? T.copy(npc.position).setY(2.6) : isDeco(id) ? T.copy(spot(id)).setY(deco[+id.slice(4)].n ? deco[+id.slice(4)].h : 1.3) : id.startsWith('land') ? T.copy(landSpot(id)).setY(1) : T.copy(byId(id).p).add({ x: 0, y: byId(id).h, z: byId(id).n > 0 ? -4.4 : -0.8 })),
    bins: (id) => T.copy(byId(id).p).add({ x: 1.8, y: 1.6, z: 0.8 }),
    // Was liegt unter dem Finger?
    at(p, own) {
      const d = deco.find((q) => SPOTS[q.i].slice(0, Math.max(1, q.n)).some(([x, z]) => Math.hypot(p.x - x, p.z - z) < (q.i === 4 ? 4 : 1.8))); if (d) return `deco${d.i}`;
      const i = plots.findIndex((q) => Math.abs(p.x - q.p.x) < LOT[0] / 2 && Math.abs(p.z - q.p.z + 0.5) < LOT[1] / 2), l = Math.floor(i / PER_LAND);
      return i < 0 ? '' : l <= own ? plots[i].id : l === own + 1 && LANDS[l] ? `land${l}` : '';
    },
    select(id) { const b = byId(id); mark.visible = !!b; if (b) mark.position.copy(b.p).add({ x: 0, y: 0.03, z: -0.5 }); },
    person(look3, x, z) { clearNpc(); if (!look3) return; npc = M.person(look3[1], look3[2]); npc.position.set(x, 0.06, z); npc.scale.setScalar(1.35); scene.add(npc); },
    flames, homes, get thief() { return thief; },
    // Feuer in einem Wohnhaus: gibt den Platz für die Feuerwehrfrau zurück
    fire(i) { blaze = homes[i % homes.length]; const { x, z, h } = blaze; flames.forEach((f, k) => { f.visible = true; f.position.set(x + [-1.5, 0, 1.5, -1.5, 0, 1.5, -0.8, 0.8][k], k < 6 ? 1.3 + Math.floor(k / 3) * 1.4 : h + 1, z + (k < 6 ? 2.7 : 1.6)); }); return [x - blaze.q * 3.1, z + 3.2]; },
    help() { net.send(engine, before(blaze), true); },
    engineThere: () => !!blaze && engine.e === before(blaze) && !engine.curve && Math.abs(engine.s - engine.e.L / 2) < 1.5,
    engineAt: () => T.set(engine.x, 1.7, engine.z), endFire() { blaze = null; flames.forEach((f) => { f.visible = false; }); net.send(engine, null); },
    chase() { thief ||= drive(C.sedan('#2a2433', '#ff7a12'), 2.1, 2.6); return !!thief; },
    endChase() { if (thief) { net.remove(thief); cars.splice(cars.indexOf(thief), 1); scene.remove(thief.o); thief.o.traverse((o) => { if (o.isMesh) o.geometry.dispose(); }); thief = null; } net.send(cop, null); followed = null; },
    signBox: () => [T.set(-3.2, 4.3, 10).clone(), T.set(3.2, 2.75, 10).clone()],
    hasPerson: () => !!npc,
    refresh(save, fresh) { return M.painted(look3d.swap, () => this.fill(save, fresh)); },
    dispose() { scene.traverse((o) => { o.geometry?.dispose(); for (const m of [o.material].flat()) if (m) { m.map?.dispose(); m.dispose(); } o.dispose?.(); }); },
    fill(save, fresh) {
      land = save.land; writeSign(save.name); if (plane.userData.name !== save.name) { plane.userData.name = save.name; plane.userData.write(plane.userData.text = save.name ? `${save.name} räumt die Stadt auf!` : 'Recycling-Chaos'); }
      deco.forEach((d, i) => { const was = d.key; plant(d, save.deco[i]); if (`deco${i}` === fresh) d.pop = was === d.key ? 0.35 : 0; });
      plots.forEach((b, i) => {
        const own = i < (land + 1) * PER_LAND, n = look(save.halls[b.id]);
        if (b.n !== n) build(b, n); b.g.visible = own && n > 0; b.empty.visible = own && !n; b.wild.visible = !own; b.pad.material.color.set(own ? look3d.pad : look3d.wild); if (b.id === fresh) b.pop = b.was === n ? 0.35 : 0; b.was = n;
      });
      while (fleet < save.trucks + 1) { const m = M.truck(BOXES[(fleet + 2) % 5]); m.scale.setScalar(0.88); if (!drive(m, 3.2, 3.1)) break; fleet++; }
    },
    update(dt, t, eye) {
      const ex = Math.round(eye.x / 3) * 3, ez = Math.round(eye.z / 3) * 3; sun.position.set(ex - 18, 38, ez + 20); sun.target.position.set(ex, 0, ez);
      for (const d of deco) {
        if (d.pop < 1) d.pop = Math.min(1, d.pop + dt * 1.6); const w = Math.sin(d.pop * 15) * (1 - d.pop) * 0.35, up = Math.min(1, d.pop * 3.2) * (1 + w);
        for (const o of d.list) { const k = +o.name; o.scale.set(k * (1 - w * 0.5), k * up, k * (1 - w * 0.5)); if (d.n && o.userData.float) o.position.y = 2.4 + Math.sin(t * 0.9) * 0.3; }
        if (d.n && d.list[0].userData.spin) d.list[0].userData.spin.rotation.z -= dt * 1.4;
      }
      for (const b of plots) {
        if (!b.g.visible) continue;
        if (b.pop < 1) { b.pop = Math.min(1, b.pop + dt * 1.5); const q = b.pop, w = Math.sin(q * 15) * (1 - q) * 0.3; b.g.scale.set(1 - w * 0.3, Math.min(1, q * 3.2) * (1 + w), 1 - w * 0.3); } else b.g.scale.setScalar(1);
        const auto = save.auto[b.id], run = auto || save.prog[b.id] > 0; if (Math.abs(b.p.z - eye.z) > 45) continue;
        if (run) { b.phase = (b.phase + dt * 0.15) % 1; b.tex.offset.x -= dt * 0.15 * (RUN[1] - RUN[0]) * 20 / 10.2; }
        let grab = 0;
        b.items.forEach((o, k) => { // auf dem Band fahren, vor der passenden Tonne hineinfallen
          const u = (b.phase + k / KIND.length) % 1, bx = BIN_X[KIND[k][1]], end = (bx - RUN[0]) / (RUN[1] - RUN[0]), q = (u - end) / 0.07;
          o.visible = q < 1 && u > 0.05; if (!o.visible) return;
          if (q <= 0) { o.position.set(RUN[0] + u * (RUN[1] - RUN[0]), 0.9, BELT_Z); o.rotation.set(0, k * 1.3, 0); o.scale.setScalar(0.72); }
          else { grab = 1 - q; o.position.set(bx, 0.9 + Math.sin(q * Math.PI) * 0.9 - q * 0.6, BELT_Z + q * 1.53); o.rotation.x = q * 4; o.scale.setScalar(0.72 - q * 0.15); }
        });
        b.worker.visible = !auto; b.worker.position.y = run ? Math.abs(Math.sin(t * 8)) * 0.08 : 0;
        b.bots.forEach((a, i) => { a.visible = auto; a.userData.arm.rotation.set(-0.15 - grab * 0.35, Math.sin(t * 2.4 + i * 2) * 0.55, 0); });
        b.arms.forEach((a, i) => { a.rotation.y = Math.sin(t * 1.5 + i) * 0.9; a.rotation.x = Math.sin(t * 2.3 + i * 2) * 0.12; });
      }
      if (thief && thief.e !== followed) { followed = thief.e; net.send(cop, thief.e); }
      lamps(); for (const c of beat) if (c) C.blink(c.o, c.siren, t);
      // Hubschrauber: Rundflug, bei einer Verfolgung über dem Auto, bei Feuer am Haus
      air += dt * 0.16; const aim = thief ? [thief.x + 4, 7, thief.z - 4.5] : blaze ? [blaze.x - blaze.q * 3, 12, blaze.z - 5] : [Math.sin(air) * 25, 11.5, -14 + Math.cos(air * 0.7) * 40], hx = aim[0] - heli.position.x, hz = aim[2] - heli.position.z, away = Math.hypot(hx, hz);
      if (away > 0.05) { const go = Math.min(away, dt * Math.min(12, 1 + away * 1.4)); heli.position.x += hx / away * go; heli.position.z += hz / away * go; let turn = Math.atan2(-hz, hx) - heli.rotation.y; turn = Math.atan2(Math.sin(turn), Math.cos(turn)); if (away > 0.6) heli.rotation.y += turn * Math.min(1, dt * 2.5); }
      heli.position.y += (aim[1] + Math.sin(t * 1.3) * 0.25 - heli.position.y) * Math.min(1, dt * 1.5); heli.userData.rotor.rotation.y = t * 23; C.blink(heli, !!(thief || blaze), t);
      // Flugzeug mit Banner: alle 40 Sekunden, jedes Mal über eine andere Straße
      const lane = Math.floor(t / 40), px = (t % 40) * 8 - 75; plane.visible = px < 85; plane.position.set(px, 13.5 + Math.sin(t) * 0.3, [16, -9, 33, -26][lane % 4]); plane.rotation.x = Math.sin(t * 0.8) * 0.06;
      flames.forEach((f, i) => { if (f.visible) f.scale.set(1 + Math.sin(t * 9 + i * 2) * 0.14, 1 + Math.sin(t * 13 + i) * 0.22, 1); });
      net.step(Math.min(dt, 0.1)); for (const c of cars) { c.o.position.set(c.x, 0.05, c.z); c.o.rotation.y = c.a; }
      crowd.step(Math.min(dt, 0.1));
      walkers.forEach((m, i) => { const w = onFoot[i]; m.visible = !w.out; m.position.set(w.x, 0.06 + (w.wait > 0 ? 0 : Math.abs(Math.sin(t * 7 + i)) * 0.07), w.z); m.rotation.y = w.a + Math.PI / 2; });
      const many = Math.min(riders.length, Math.ceil(save.deco[3] / 2)); riders.forEach((m, i) => { const w = onBike[i]; m.visible = i < many && !w.out; m.position.set(w.x, 0.06, w.z); m.rotation.y = w.a; });
      for (const m of south?.movers || []) { const [x, y, z, r] = m.at(t); m.o.position.set(x, y, z); m.o.rotation.z = r; }
      if (flakes) { const p = flakes.geometry.attributes.position; for (let i = 0; i < p.count; i++) { const y = p.getY(i) - dt * (2 + i % 5 * 0.4); p.setY(i, y < 0 ? 26 : y); p.setX(i, p.getX(i) + Math.sin(t + i) * dt * 0.4); } p.needsUpdate = true; flakes.position.set(ex, 0, ez + 8); }
      sitters.forEach((m, i) => { const q = SPOTS[0][i * 2]; m.visible = save.deco[0] > i * 2; const ry = q[3] || 0; m.position.set(q[0] + Math.sin(ry) * 0.12 + 0.35 * Math.cos(ry), 0.34, q[1] + Math.cos(ry) * 0.12); m.rotation.y = ry; });
      if (npc) { npc.position.y = 0.06 + Math.abs(Math.sin(t * 4)) * 0.18; }
      waste.forEach((o, i) => { if (o.visible) o.rotation.y = t * 1.5 + i; });
      const src = blaze ? flames.filter((f) => f.visible).map((f) => [f.position.x, f.position.y + 1, f.position.z]) : plots.filter((b) => b.g.visible).flatMap((b) => b.steam.map((q) => (b.id === 'melt' ? [b.p.x + q[0] * S, q[1] * S, b.p.z + 1.2 + q[2] * S] : [b.p.x + q[0] * S, q[1] * S, b.p.z + 0.7 + q[2] * S])));
      smoke.forEach((m, i) => { const s = src[i % (src.length || 1)]; m.visible = !!s; if (!s) return; const q = (t * 0.25 + i * 0.137) % 1; m.position.set(s[0] + q, s[1] + q * 2.6, s[2]); m.scale.setScalar(0.6 + q * 1.6); m.material.opacity = 0.7 * (1 - q); });
    },
  };
}
