// Das Betriebsgelände: 12 Bauplätze links und rechts einer Werksstraße, Hallen wachsen mit jeder Stufe
import * as THREE from 'three';
import * as M from './models.js';
import { makeDeco } from './deco.js';

const { HALLS, PER_LAND, LANDS, DECO, look, decoLook } = window.Idle;
const { box, cyl, ball, torus, cone, lathe, rod, mesh, win, chimney } = M;
const X = 5.55, ROW = 8.4, PAD = [7.3, 7.7];
const LAND_D = ROW * PER_LAND / 2;
const place = (i) => new THREE.Vector3(i % 2 ? X : -X, 0, -Math.floor(i / 2) * ROW);
const shared = (o) => { o.userData.shared = true; return o; };
const at = (o, x, y, z, s = 1, ry = 0) => { o.position.set(x, y, z); o.scale.setScalar(s); o.rotation.y = ry; return o; };

// Halle aus n Abschnitten. Hinten auf dem Platz, vorne bleibt Hof für Ware und Maschinen.
const LOOK = {
  sort: { c: '#2f86ea', roof: 'saw' }, press: { c: '#f0502f', roof: 'round' }, rack: { c: '#ffbf1f', roof: 'tall' }, depot: { c: '#23b567', roof: 'flat' },
  shred: { c: '#7a5cf0', roof: 'saw' }, wash: { c: '#19b3c9', roof: 'round' }, melt: { c: '#6b7a8c', roof: 'saw' }, bench: { c: '#c98545', roof: 'gable' },
  bike: { c: '#ff4f86', roof: 'gable' }, robot: { c: '#e9eef2', roof: 'flat' }, power: { c: '#ffd02e', roof: 'flat' }, ship: { c: '#1c4fa8', roof: 'round' },
};
function shell(id, level) {
  const n = level + 2, { c, roof } = LOOK[id], u = 0.93, w = 0.35 + n * u, d = 3.5, h = (roof === 'tall' ? 2.4 + level * 0.55 : 1.9 + level * 0.12), z = -1.75, p = [];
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
  sort: (n) => [[[box(4.6, 0.2, 0.7, 0.08), '#2b2140', [-0.4, 0.75, 1.3]], [box(4.6, 0.1, 0.08, 0.03), '#c9d5df', [-0.4, 0.86, 1.66]], ...[-2.4, -0.4, 1.6].map((x) => [box(0.12, 0.7, 0.6, 0.03), '#5b6b7b', [x, 0.35, 1.3]])],
    [...Array.from({ length: 2 + n }, (_, i) => at(shared(M.item(['bottle', 'can', 'news', 'wine', 'canister', 'jar', 'bottle'][i])), -2.3 + i * 0.7, 0.85, 1.3, 0.62, i)), at(M.heap(2), 2.5, 0, 2.3, 0.6)]],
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

export function createSite(environment, shadows) {
  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#bfe9ff'); scene.fog = new THREE.Fog('#bfe9ff', 70, 150);
  scene.environment = environment; scene.environmentIntensity = 0.4;
  const sun = new THREE.DirectionalLight('#fff1da', 2.1), mid = -2.5 * ROW;
  sun.position.set(-18, 34, mid + 22); sun.target.position.set(0, 0, mid); sun.castShadow = shadows;
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.06; sun.shadow.radius = 4;
  Object.assign(sun.shadow.camera, { left: -26, right: 26, top: 26, bottom: -26, near: 1, far: 90 });
  scene.add(sun, sun.target, new THREE.HemisphereLight('#e4f6ff', '#9fb77c', 0.6));
  const flat = (w, d, c, x, y, z) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshStandardMaterial({ color: c, roughness: 0.95 })); m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); m.receiveShadow = true; scene.add(m); return m; };
  flat(260, 260, '#8fd06a', 0, -0.06, -40);
  flat(2.7, 150, '#4d5160', 0, 0.03, -65.4); flat(190, 2.7, '#4d5160', 0, 0.02, 8.4);
  const lines = mesh(Array.from({ length: 34 }, (_, i) => [box(0.1, 0.02, 0.9, 0.005), '#ffffff', [0, 0.045, 5 - i * 2]]).concat(Array.from({ length: 40 }, (_, i) => [box(0.9, 0.02, 0.1, 0.005), '#ffffff', [(i - 20) * 2, 0.04, 8.4]])), 'matte'); lines.castShadow = false; scene.add(lines);

  // Grundstücke
  const lands = LANDS.map((_, k) => {
    const z = -k * LAND_D - ROW / 2, w = 19.4, d = LAND_D - 0.35, ground = [-1, 1].map((q) => flat(w / 2 - 1.5, d, '#c9c4b6', q * (w / 4 + 0.75), 0, z));
    const x = w / 2, posts = [];
    for (let i = 0; i <= 8; i++) for (const q of [-1, 1]) posts.push([box(0.12, 0.8, 0.12, 0.02), '#ffffff', [q * x, 0.4, z - d / 2 + d * i / 8]]);
    for (const q of [-1, 1]) for (const y of [0.35, 0.65]) posts.push([box(0.06, 0.1, d, 0.01), '#ff8f1c', [q * x, y, z]]);
    const fence = mesh(posts); scene.add(fence);
    const wild = new THREE.Group(); scene.add(wild); // Müll auf noch nicht gekauftem Land
    for (let i = 0; i < 6; i++) wild.add(at(M.heap(i + k), (i % 2 ? 1 : -1) * (3.6 + rnd(i + k) * 4), 0, z - d / 2 + 2 + Math.floor(i / 2) * 5.4 + rnd(i) * 2, 1.25, i));
    return { z, ground, fence, wild };
  });

  // Park vor dem Werkstor
  flat(19.4, 23, '#6fc955', 0, 0.01, 21.8); flat(2.4, 23, '#ead9a8', 0, 0.05, 21.8);
  for (const z of [13.7, 28.2]) flat(16, 0.9, '#ead9a8', 0, 0.045, z);
  const hedge = mesh([...[-1, 1].flatMap((q) => Array.from({ length: 13 }, (_, i) => [box(0.9, 0.7, 1.6, 0.25), i % 2 ? '#2fae57' : '#28a04e', [q * 9.6, 0.35, 11 + i * 1.78]])), ...[-1, 1].flatMap((q) => [[box(0.5, 2.6, 0.5, 0.08), '#e9442c', [q * 2, 1.3, 10.6]], [ball(0.32, 14), '#ffc21a', [q * 2, 2.8, 10.6]]]), [box(4.4, 0.5, 0.3, 0.1), '#ffd02e', [0, 2.35, 10.6]], [torus(0.4, 0.12, 3), '#23b567', [0, 2.95, 10.6], [0, 0, 0.52]]]); scene.add(hedge);
  const PARK = [[-4.9, 12.1, 1.25], [4.6, 12.1, 1.2], [-5.9, 17, 1.1], [5.2, 16.6, 1.2], [-5.2, 21.4, 1.2], [4.7, 20.4, 1.05], [-5.1, 26, 1.25], [6.9, 25.6, 1.05], [4.6, 30.4, 1.2], [-5.4, 31.2, 1.1]];
  const deco = DECO.map((_, i) => { const [x, z, k] = PARK[i], g = new THREE.Group(); g.position.set(x, M.GIFTS[i].y ? 2.6 : 0.06, z); g.scale.setScalar(k); scene.add(g); return { g, k, n: -1, pop: 1, p: new THREE.Vector3(x, 0, z), h: [2.2, 5.4, 4.8, 2.6, 2.2, 4.6, 2, 7.6, 4.2, 7.4][i] }; });

  // Bäume und Hügel ringsum
  const green = ['#2fbf5f', '#25a854', '#48d276'], trees = [];
  for (let i = 0; i < 58; i++) {
    const q = i % 2 ? 1 : -1, x = q * (12 + rnd(i) * 13), z = 30 - rnd(i + 200) * 88, k = 0.8 + rnd(i + 90) * 0.8;
    trees.push([cyl(0.16 * k, 0.22 * k, 1.1 * k, 8), '#8a5a34', [x, 0.5 * k, z]], ...(i % 3 ? [[ball(0.95 * k, 10), green[i % 3], [x, 1.7 * k, z]], [ball(0.65 * k, 10), green[(i + 1) % 3], [x + 0.5 * k, 2.2 * k, z]]] : [[cone(0.95 * k, 1.6 * k, 9), green[1], [x, 1.6 * k, z]], [cone(0.7 * k, 1.3 * k, 9), green[0], [x, 2.4 * k, z]]]));
  }
  scene.add(mesh(trees, 'matte'));
  const hill = mesh([[-24, -76, 16, 7], [4, -84, 22, 9], [30, -78, 18, 8]].map(([x, z, r, h], i) => [ball(1, 28), green[i], [x, -0.5, z], [0, 0, 0], [r, h, r * 0.6]]), 'matte'); hill.castShadow = false; scene.add(hill);

  // Bauplätze
  const ring = new THREE.Mesh(new THREE.PlaneGeometry(PAD[0] + 0.5, PAD[1] + 0.3), new THREE.MeshBasicMaterial({ color: '#fff3b8', transparent: true, opacity: 0.85 })); ring.rotation.x = -Math.PI / 2; ring.visible = false; scene.add(ring);
  const stake = [[-1, -1], [1, -1], [-1, 1], [1, 1]].flatMap(([a, b]) => [[cyl(0.07, 0.07, 0.7, 8), '#ffffff', [a * 3.3, 0.35, b * 3.4]], [box(0.45, 0.28, 0.04, 0.01), '#e9442c', [a * 3.3 + 0.24, 0.6, b * 3.4]]]);
  const plots = HALLS.map((h, i) => {
    const p = place(i), g = new THREE.Group(); g.position.copy(p); scene.add(g);
    const pad = flat(PAD[0], PAD[1], '#dcd7c9', p.x, 0.05, p.z);
    const empty = mesh([...stake, [box(1.7, 0.5, 1.2, 0.05), '#b98a5c', [-1, 0.2, -0.6], [0, 0.4, 0]], [box(1.6, 0.18, 0.3, 0.03), '#e39a00', [1.1, 0.12, 0.5], [0, 0.3, 0]], [box(1.6, 0.18, 0.3, 0.03), '#e39a00', [1.2, 0.3, 0.4], [0, 0.1, 0]]]); empty.position.copy(p); scene.add(empty);
    return { id: h.id, p, g, pad, empty, n: -1, pop: 1, h: 1, arms: [], steam: [] };
  });
  function build(b, n) {
    b.g.traverse((o) => { if (o.isMesh && !o.userData.shared) o.geometry.dispose(); });
    b.g.clear(); b.n = n; b.arms = []; b.steam = [];
    if (!n) { b.h = 1.2; return; }
    const [parts, things = [], steam = []] = YARD[b.id](n);
    b.g.add(mesh([...shell(b.id, n), ...parts]), ...things);
    if (b.id === 'robot') for (let i = 0; i < n; i++) { const a = arm(-2.6 + i * 1.3); b.arms.push(a.userData.arm); b.g.add(a, at(shared(M.item(['can', 'bottle', 'jar', 'can', 'bottle'][i])), -2.6 + i * 1.3, 0.72, 1.2, 0.55)); }
    b.steam = steam.slice(0, b.id === 'power' ? Math.ceil(n / 2) : n); b.h = b.id === 'rack' ? 3.6 + n * 0.55 : 3.6;
  }
  const trucks = [], people = [['#ff3f7a', '#f2c29b'], ['#2f86ea', '#8d5a3b'], ['#ffd02e', '#e3a878'], ['#23b567', '#f2c29b'], ['#a35bff', '#8d5a3b'], ['#ff8f1c', '#e3a878']].map(([a, c]) => { const m = M.person(a, c); m.scale.setScalar(0.75); scene.add(m); return m; });
  const smoke = Array.from({ length: 16 }, () => { const m = new THREE.Mesh(ball(0.4, 10), new THREE.MeshStandardMaterial({ color: '#ffffff', transparent: true, roughness: 1 })); m.visible = false; scene.add(m); return m; });
  let land = 0, built = 0, fleet = 1;
  const byId = (id) => plots.find((b) => b.id === id);
  const landSpot = (id) => new THREE.Vector3(0, 0, lands[+id.slice(4)].z);
  const isDeco = (id) => id.startsWith('deco');
  const spot = (id) => (isDeco(id) ? deco[+id.slice(4)].p : id.startsWith('land') ? landSpot(id) : byId(id).p);
  const T = new THREE.Vector3();
  return {
    scene, sun, spot,
    top: (id) => (isDeco(id) ? T.copy(spot(id)).setY(deco[+id.slice(4)].n > 0 ? deco[+id.slice(4)].h : 1) : id.startsWith('land') ? T.copy(landSpot(id)).setY(1.5) : T.copy(byId(id).p).add({ x: 0, y: byId(id).h, z: byId(id).n ? -1.8 : 0 })),
    // Welcher Platz liegt unter dem Finger?
    at(p, own) {
      const d = deco.findIndex((q) => Math.hypot(p.x - q.p.x, p.z - q.p.z) < 2.1); if (d >= 0) return `deco${d}`;
      const b = plots.find((q, i) => i < (own + 1) * PER_LAND && Math.abs(p.x - q.p.x) < PAD[0] / 2 && Math.abs(p.z - q.p.z) < PAD[1] / 2 + 0.2);
      if (b) return b.id;
      return own + 1 < LANDS.length && Math.abs(p.x) < 10 && Math.abs(p.z - lands[own + 1].z) < LAND_D / 2 ? `land${own + 1}` : '';
    },
    select(id) { const b = byId(id); ring.visible = !!b; if (b) ring.position.copy(b.p).setY(0.04); },
    refresh(save, fresh) {
      land = save.land; fleet = 1 + save.trucks;
      deco.forEach((d, i) => { // neues Aussehen erst ab der nächsten Schwelle
        const n = decoLook(save.deco[i]); if (`deco${i}` === fresh) d.pop = 0.35; if (d.n === n) return;
        d.g.traverse((o) => { if (o.isMesh) o.geometry.dispose(); }); d.g.clear(); d.n = n; if (n) { d.o = makeDeco(i, n); d.g.add(d.o); d.pop = 0; } else d.g.add(mesh([[box(1.4, 0.7, 1, 0.05), '#b98a5c', [0, 0.35, 0], [0, 0.4, 0]], [box(1.5, 0.12, 1.1, 0.03), '#e39a00', [0, 0.75, 0], [0, 0.4, 0]]]));
      });
      lands.forEach((l, k) => { const own = k <= land; l.wild.visible = !own; l.fence.visible = own; for (const m of l.ground) m.material.color.set(own ? '#c9c4b6' : '#a9794f'); });
      plots.forEach((b, i) => {
        const own = i < (land + 1) * PER_LAND, n = look(save.halls[b.id]);
        if (b.n !== n) build(b, n); b.g.visible = own && n > 0; b.empty.visible = own && !n; b.pad.visible = own; if (b.id === fresh) b.pop = b.was === n ? 0.35 : 0; b.was = n;
      });
      built = plots.filter((b) => b.n > 0).length;
      while (trucks.length < fleet) { const m = M.truck(BOXES[(trucks.length + 2) % 5]); m.scale.setScalar(0.74); scene.add(m); trucks.push(m); }
    },
    update(dt, t) {
      for (const d of deco) { if (d.pop < 1) { d.pop = Math.min(1, d.pop + dt * 1.6); const w = Math.sin(d.pop * 15) * (1 - d.pop) * 0.35; d.g.scale.set(d.k * (1 - w * 0.5), d.k * Math.min(1, d.pop * 3.2) * (1 + w), d.k * (1 - w * 0.5)); } else d.g.scale.setScalar(d.k); if (d.n > 0 && d.o.userData.spin) d.o.userData.spin.rotation.z -= dt * 1.4; if (d.n > 0 && d.o.userData.float) d.o.position.y = Math.sin(t * 0.9) * 0.3; }
      for (const b of plots) {
        if (b.pop < 1) { b.pop = Math.min(1, b.pop + dt * 1.5); const q = b.pop, w = Math.sin(q * 15) * (1 - q) * 0.3; b.g.scale.set(1 - w * 0.5, Math.min(1, q * 3.2) * (1 + w), 1 - w * 0.5); } else b.g.scale.setScalar(1);
        b.arms.forEach((a, i) => { a.rotation.y = Math.sin(t * 1.5 + i) * 0.9; a.rotation.x = Math.sin(t * 2.3 + i * 2) * 0.12; });
      }
      // Von der Landstraße ins Werk, am Ende wenden und wieder hinaus
      const end = -(land + 1) * LAND_D + 2, way = [[-30, 9], [0.66, 9], [0.66, end], [-0.66, end], [-0.66, 7.8], [-30, 7.8]], seg = way.slice(1).map((q, i) => Math.abs(q[0] - way[i][0]) + Math.abs(q[1] - way[i][1])), len = seg.reduce((x, y) => x + y);
      trucks.forEach((m, i) => { let q = (t * 3.6 + i * len / trucks.length) % len, k = 0; while (q > seg[k]) q -= seg[k++]; const f = q / seg[k], [ax, az] = way[k], [bx, bz] = way[k + 1]; m.position.set(ax + (bx - ax) * f, 0.05, az + (bz - az) * f); const want = Math.atan2(-(bz - az), bx - ax), d = Math.atan2(Math.sin(want - m.rotation.y), Math.cos(want - m.rotation.y)); m.rotation.y += d * Math.min(1, dt * 9); });
      people.forEach((m, i) => { m.visible = i < 1 + built; const L = (land + 1) * LAND_D - 3, v = t * 0.9 + i * 7.3, q = v % (2 * L), up = q < L; m.position.set((i % 2 ? 1 : -1) * 1.68, 0.06 + Math.abs(Math.sin(t * 7 + i)) * 0.07, 3 - (up ? q : 2 * L - q)); m.rotation.y = up ? Math.PI : 0; });
      const src = plots.filter((b) => b.g.visible).flatMap((b) => b.steam.map((q) => [b.p.x + q[0], q[1], b.p.z + q[2]]));
      smoke.forEach((m, i) => { const s = src[i % (src.length || 1)]; m.visible = !!s; if (!s) return; const q = (t * 0.25 + i * 0.137) % 1; m.position.set(s[0] + q, s[1] + q * 2.6, s[2]); m.scale.setScalar(0.6 + q * 1.6); m.material.opacity = 0.7 * (1 - q); });
    },
  };
}
