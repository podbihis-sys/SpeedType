// Alle 3D-Modelle, aus Grundformen gebaut. Jedes Modell wird zu einem Netz verschmolzen (schnell auf Handys).
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

export const MATS = {
  plastic: { name: 'Plastik', c: '#ffbf1f', ink: '#3a2600' },
  metal: { name: 'Metall', c: '#a9bccd', ink: '#1f2c38' },
  paper: { name: 'Papier', c: '#2f86ea', ink: '#ffffff' },
  glass: { name: 'Glas', c: '#23b567', ink: '#ffffff' },
};

const std = (o) => new THREE.MeshStandardMaterial({ vertexColors: true, ...o });
export const SKIN = {
  matte: std({ roughness: 0.75 }),
  gloss: std({ roughness: 0.28 }),
  metal: std({ roughness: 0.27, metalness: 0.72 }),
  clear: std({ roughness: 0.08, transparent: true, opacity: 0.8 }),
};

const box = (w, h, d, r = 0.06) => new RoundedBoxGeometry(w, h, d, 2, Math.min(r, w / 2.01, h / 2.01, d / 2.01));
const cyl = (a, b, h, n = 20) => new THREE.CylinderGeometry(a, b, h, n);
const ball = (r, n = 16) => new THREE.SphereGeometry(r, n, Math.ceil(n * 0.7));
const torus = (r, t, n = 24) => new THREE.TorusGeometry(r, t, 8, n);
const cone = (r, h, n = 12) => new THREE.ConeGeometry(r, h, n);
const lathe = (p, n = 22) => new THREE.LatheGeometry(p.map(([x, y]) => new THREE.Vector2(x, y)), n);
const tube = (p, r, n = 24) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(p.map((v) => new THREE.Vector3(...v))), n, r, 8);
const rod = (a, b, r) => new THREE.TubeGeometry(new THREE.LineCurve3(new THREE.Vector3(...a), new THREE.Vector3(...b)), 1, r, 8);

// Teile: [Form, Farbe, Position, Drehung, Skalierung]
const O = new THREE.Object3D();
let swap = {}; // Farbtausch für ausgebaute Parkteile
export function painted(map, make) { const was = swap; swap = { ...was, ...map }; try { return make(); } finally { swap = was; } }
export function bake(parts) {
  return mergeGeometries(parts.map(([geo, color, p = [0, 0, 0], r = [0, 0, 0], s = 1]) => {
    const g = geo.index ? geo.toNonIndexed() : geo.clone();
    O.position.set(...p); O.rotation.set(...r); Array.isArray(s) ? O.scale.set(...s) : O.scale.setScalar(s);
    O.updateMatrix(); g.applyMatrix4(O.matrix);
    const c = new THREE.Color(swap[color] || color), n = g.attributes.position.count, a = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) c.toArray(a, i * 3);
    for (const k of Object.keys(g.attributes)) if (k !== 'position' && k !== 'normal') g.deleteAttribute(k);
    g.setAttribute('color', new THREE.BufferAttribute(a, 3));
    return g;
  }));
}

// ---- Müllteile, etwa 1,1 Einheiten hoch, Boden bei y = 0 ----
const ITEM = {
  can: ['metal', () => [
    [lathe([[0, 0], [0.24, 0], [0.31, 0.08], [0.31, 0.92], [0.24, 1.02], [0.22, 0.99], [0, 0.99]]), '#e6edf3'],
    [cyl(0.318, 0.318, 0.7), '#e8321f', [0, 0.5, 0]], [cyl(0.322, 0.322, 0.16), '#ffffff', [0, 0.5, 0]],
    [torus(0.07, 0.02, 12), '#c2ccd6', [0, 1.01, 0.06], [1.57, 0, 0]]]],
  tin: ['metal', () => [
    [cyl(0.42, 0.42, 0.78, 26), '#d5dee6', [0, 0.41, 0]],
    ...[0.2, 0.33, 0.46, 0.59].map((y) => [torus(0.425, 0.022, 26), '#f1f5f8', [0, y, 0], [1.57, 0, 0]]),
    [torus(0.41, 0.035, 26), '#ffffff', [0, 0.8, 0], [1.57, 0, 0]], [cyl(0.37, 0.37, 0.03), '#8d9aa6', [0, 0.79, 0]],
    [cyl(0.37, 0.37, 0.03), '#eef3f7', [0, 1.0, -0.36], [1.25, 0, 0]]]],
  lid: ['metal', () => [
    [cyl(0.44, 0.44, 0.05, 26), '#f3f7fa', [0, 0.12, 0]], [torus(0.43, 0.04, 26), '#cfd9e2', [0, 0.12, 0], [1.57, 0, 0]],
    [box(0.26, 0.05, 0.2), '#dfe7ee', [0.5, 0.15, 0], [0, 0, 0.25]]]],
  bottle: ['clear', () => [
    [lathe([[0, 0], [0.26, 0], [0.31, 0.07], [0.31, 0.3], [0.28, 0.36], [0.31, 0.42], [0.31, 0.68], [0.24, 0.88], [0.11, 1.03], [0.11, 1.12], [0, 1.12]]), '#5fd0ff'],
    [cyl(0.32, 0.32, 0.25), '#1667e0', [0, 0.55, 0]], [cyl(0.325, 0.325, 0.07), '#ffffff', [0, 0.55, 0]], [cyl(0.14, 0.14, 0.13), '#ff4b2e', [0, 1.17, 0]]]],
  canister: ['gloss', () => [
    [box(0.74, 0.82, 0.46, 0.12), '#ff8f1c', [0, 0.41, 0]], [box(0.4, 0.34, 0.04), '#fff3da', [0, 0.36, 0.235]], [box(0.22, 0.07, 0.05), '#e8321f', [0, 0.4, 0.25]],
    [tube([[-0.28, 0.8, 0], [-0.25, 1.0, 0], [0, 1.03, 0], [0.12, 0.82, 0]], 0.055), '#ff8f1c'], [cyl(0.11, 0.11, 0.2), '#2b1b3d', [0.24, 0.9, 0]]]],
  cup: ['gloss', () => [
    [lathe([[0, 0], [0.27, 0], [0.4, 0.74], [0.45, 0.76], [0.45, 0.8], [0.38, 0.8], [0.26, 0.1], [0, 0.1]]), '#ffffff'],
    [cyl(0.372, 0.312, 0.34), '#ff3f7a', [0, 0.38, 0]], [ball(0.12, 10), '#ffd23e', [0, 0.38, 0.29], [0, 0, 0], [1, 1, 0.6]]]],
  news: ['matte', () => [
    [cyl(0.24, 0.24, 1.0, 22), '#f7f1e3', [0, 0.26, 0], [0, 0, 1.57]], [cyl(0.17, 0.17, 1.01, 22), '#b9b2a2', [0, 0.26, 0], [0, 0, 1.57]], [cyl(0.1, 0.1, 1.02), '#f7f1e3', [0, 0.26, 0], [0, 0, 1.57]],
    [cyl(0.247, 0.247, 0.12, 22), '#e8321f', [0, 0.26, 0], [0, 0, 1.57]],
    ...[-0.36, -0.28, -0.2, 0.2, 0.28, 0.36].map((x) => [cyl(0.2435, 0.2435, 0.035, 22), '#59606b', [x, 0.26, 0], [0, 0, 1.57]])]],
  box: ['matte', () => [
    [box(0.82, 0.6, 0.62, 0.03), '#d39452', [0, 0.3, 0]], [box(0.83, 0.05, 0.16, 0.01), '#f3dcae', [0, 0.59, 0]], [box(0.16, 0.2, 0.63, 0.01), '#f3dcae', [0, 0.5, 0]],
    [box(0.8, 0.03, 0.3, 0.01), '#e3ab69', [0, 0.68, -0.4], [0.9, 0, 0]], [box(0.8, 0.03, 0.3, 0.01), '#e3ab69', [0, 0.66, 0.42], [-0.7, 0, 0]]]],
  wine: ['clear', () => [
    [lathe([[0, 0], [0.24, 0], [0.28, 0.05], [0.28, 0.6], [0.24, 0.72], [0.1, 0.86], [0.095, 1.16], [0, 1.16]]), '#12a555'],
    [cyl(0.287, 0.287, 0.3), '#fff0cc', [0, 0.34, 0]], [cyl(0.29, 0.29, 0.06), '#a01c3c', [0, 0.4, 0]], [cyl(0.115, 0.11, 0.2), '#a01c3c', [0, 1.1, 0]]]],
  jar: ['clear', () => [
    [lathe([[0, 0], [0.33, 0], [0.39, 0.08], [0.39, 0.58], [0.3, 0.72], [0.3, 0.76], [0, 0.76]]), '#9cf0d8'],
    [cyl(0.34, 0.34, 0.44), '#ff3d55', [0, 0.29, 0]], [cyl(0.34, 0.34, 0.16, 22), '#ffffff', [0, 0.82, 0]], [cyl(0.345, 0.345, 0.05, 22), '#e8321f', [0, 0.8, 0]]]],
  battery: ['metal', () => [
    [cyl(0.27, 0.27, 0.72), '#2c2c3a', [0, 0.36, 0]], [cyl(0.275, 0.275, 0.26), '#ff7a12', [0, 0.82, 0]], [cyl(0.1, 0.1, 0.12), '#eef3f7', [0, 1.0, 0]],
    [box(0.11, 0.3, 0.03, 0.01), '#ffe14d', [0.03, 0.5, 0.27], [0, 0, -0.45]], [box(0.11, 0.3, 0.03, 0.01), '#ffe14d', [-0.03, 0.28, 0.27], [0, 0, -0.45]]]],
  cash: ['gloss', () => [
    [ball(0.42, 18), '#2fae5a', [0, 0.38, 0], [0, 0, 0], [1, 0.92, 0.9]], [cone(0.26, 0.4, 14), '#2fae5a', [0, 0.86, 0], [3.14, 0, 0]], [torus(0.13, 0.05, 16), '#ffd02e', [0, 0.76, 0], [1.57, 0, 0]],
    [cyl(0.23, 0.23, 0.06, 24), '#ffd02e', [0, 0.4, 0.37], [1.57, 0, 0]], [box(0.07, 0.24, 0.05, 0.01), '#b87900', [0, 0.4, 0.4]], [cyl(0.2, 0.2, 0.07, 24), '#ffd02e', [0.5, 0.05, 0.2]], [cyl(0.2, 0.2, 0.07, 24), '#ffbf1f', [0.48, 0.12, 0.2]]]],
  yogurt: ['gloss', () => [...ITEM.cup[1](),
    [cyl(0.47, 0.47, 0.05, 26), '#dfe8ef', [0, 0.83, 0]], [torus(0.46, 0.03, 26), '#ffffff', [0, 0.83, 0], [1.57, 0, 0]], [box(0.26, 0.05, 0.2), '#ffffff', [0.52, 0.88, 0.05], [0, 0, 0.4]]]],
};
const geoCache = {};
export function item(kind) {
  const [skin, parts] = ITEM[kind];
  const m = new THREE.Mesh(geoCache[kind] ??= bake(parts()), SKIN[skin]);
  m.castShadow = true;
  return m;
}
export function cube(mat) {
  const c = new THREE.Color(MATS[mat].c), dark = '#' + c.clone().multiplyScalar(0.55).getHexString();
  const g = geoCache['q' + mat] ??= bake([
    [box(0.95, 0.8, 0.95, 0.08), MATS[mat].c],
    ...Array.from({ length: 14 }, (_, i) => [box(0.34, 0.2, 0.34, 0.05), i % 3 ? MATS[mat].c : dark, [Math.sin(i * 2.4) * 0.34, ((i % 5) - 2) * 0.15, Math.cos(i * 2.4) * 0.34], [i, i * 2, i * 3]]),
    [box(1.04, 0.09, 1.04, 0.02), '#2b1b3d', [0, 0.18, 0]], [box(1.04, 0.09, 1.04, 0.02), '#2b1b3d', [0, -0.18, 0]]]);
  const m = new THREE.Mesh(g, SKIN[mat === 'metal' ? 'metal' : 'gloss']); m.castShadow = true; return m;
}

// ---- Parkteile in Baureihenfolge ----
const mesh = (parts, skin = 'gloss') => { const m = new THREE.Mesh(bake(parts), SKIN[skin]); m.castShadow = m.receiveShadow = true; return m; };
const leaf = ['#2fbf5f', '#25a854', '#48d276'];
const tree = (x, z, s) => [
  [cyl(0.16 * s, 0.24 * s, 1.7 * s, 10), '#8a5230', [x, 0.85 * s, z]], [cyl(0.55 * s, 0.42 * s, 0.4 * s, 14), '#d9b483', [x, 0.2 * s, z]],
  ...[[0, 2.5, 0, 1], [-0.65, 2.1, 0.2, 0.68], [0.65, 2.2, 0.1, 0.72], [0.1, 3.1, -0.1, 0.72], [0.1, 2.05, 0.6, 0.6]].map(([a, b, c, r], i) => [ball(r * s, 14), leaf[i % 3], [x + a * s, b * s, z + c * s]])];
export const GIFTS = [
  { p: [-3.3, -5.6], s: 1.25, make: () => mesh([...[0, 1, 2].map((i) => [box(2, 0.11, 0.22), i % 2 ? '#ffb300' : '#ffd02e', [0, 0.62, i * 0.27 - 0.2]]), ...[0, 1].map((i) => [box(2, 0.24, 0.1), i ? '#ffd02e' : '#ffb300', [0, 0.92 + i * 0.32, -0.38], [-0.15, 0, 0]]), ...[-0.8, 0.8].flatMap((x) => [[box(0.12, 0.62, 0.65), '#33284a', [x, 0.31, 0]], [box(0.12, 0.8, 0.1), '#33284a', [x, 0.95, -0.44], [-0.15, 0, 0]]])]) },
  { p: [-1.3, -8.4], s: 1.3, make: () => { const g = mesh([[cyl(0.3, 0.38, 0.25), '#2f4858', [0, 0.12, 0]], [cyl(0.07, 0.1, 3), '#2f4858', [0, 1.6, 0]], [torus(0.16, 0.05), '#2f4858', [0, 0.7, 0], [1.57, 0, 0]], [cone(0.42, 0.3, 6), '#2f4858', [0, 3.75, 0]], [cyl(0.34, 0.2, 0.08, 6), '#2f4858', [0, 3.05, 0]]], 'metal'); const l = new THREE.Mesh(cyl(0.3, 0.19, 0.5, 6), new THREE.MeshStandardMaterial({ color: '#fff0b0', emissive: '#ffc94d', emissiveIntensity: 1.5 })); l.position.y = 3.35; g.add(l); return g; } },
  { p: [-6.0, -11], s: 1.25, make: () => mesh([...tree(0, 0, 1.15), ...tree(2.4, 1.4, 0.8), ...tree(-1.6, 2.6, 0.7)], 'matte') },
  { p: [-0.3, -5.4], s: 1.15, make: () => mesh([...[-0.8, 0.8].flatMap((x) => [[torus(0.48, 0.06, 30), '#22202e', [x, 0.52, 0]], [torus(0.41, 0.022, 30), '#e9eef2', [x, 0.52, 0]], ...[0, 1, 2, 3].map((i) => [cyl(0.012, 0.012, 0.86, 5), '#e9eef2', [x, 0.52, 0], [0, 0, i * 0.785]])]), ...[[[-0.8, 0.52, 0], [-0.35, 1.2, 0]], [[-0.35, 1.2, 0], [0.55, 1.2, 0]], [[0.55, 1.2, 0], [0, 0.5, 0]], [[0, 0.5, 0], [-0.8, 0.52, 0]], [[0, 0.5, 0], [-0.42, 1.36, 0]], [[0.8, 0.52, 0], [0.48, 1.5, 0]]].map(([a, b]) => [rod(a, b, 0.055), '#f03a24']), [box(0.42, 0.1, 0.2), '#22202e', [-0.44, 1.42, 0]], [rod([0.48, 1.5, -0.32], [0.48, 1.5, 0.32], 0.045), '#22202e'], [box(0.36, 0.28, 0.36), '#d39452', [0.86, 1.28, 0]]]) },
  { p: [2.5, -6.5], s: 1.2, make: () => { const st = Array.from({ length: 20 }, (_, i) => { const a = i / 20 * 6.283; return [ball(0.26 + (i % 3) * 0.05, 8), ['#e9dcc4', '#d6c5a8', '#5fd0b4'][i % 3], [Math.cos(a) * 1.75, 0.08, Math.sin(a) * 1.1], [i, i, 0], [1, 0.7, 1]]; }); const duck = (x, z, r) => [[ball(0.24, 12), '#ffffff', [x, 0.26, z], [0, r, 0], [1.3, 0.85, 0.9]], [ball(0.15, 12), '#ffffff', [x + Math.cos(r) * 0.26, 0.52, z - Math.sin(r) * 0.26]], [cone(0.06, 0.16, 8), '#ff8f1c', [x + Math.cos(r) * 0.44, 0.5, z - Math.sin(r) * 0.44], [0, r, -1.57]]]; const g = mesh([...st, ...duck(-0.3, 0.2, 0.3), ...duck(0.7, -0.2, 2.6)]); const w = new THREE.Mesh(cyl(1, 1, 0.08, 40), new THREE.MeshStandardMaterial({ color: '#21b6e6', roughness: 0.05, metalness: 0.1 })); w.scale.set(1.72, 1, 1.08); w.position.y = 0.06; g.add(w); return g; } },
  { p: [5.7, -9.6], s: 1.3, make: () => mesh([...[-0.4, 0.4].map((x) => [cyl(0.07, 0.07, 2.5), '#ffd02e', [x, 1.25, -1]]), ...[0.4, 0.8, 1.2, 1.6, 2].map((y) => [rod([-0.4, y, -1], [0.4, y, -1], 0.05), '#ffffff']), [box(1, 0.1, 0.7), '#2f86ea', [0, 2, -0.75]], [cone(0.85, 0.7, 4), '#2f86ea', [0, 2.95, -0.8], [0, 0.785, 0]], ...[-0.4, 0.4].map((x) => [cyl(0.05, 0.05, 0.9), '#ffd02e', [x, 2.4, -0.45]]), ...Array.from({ length: 16 }, (_, i) => { const t = i / 15, y = 1.95 * (1 - t) ** 1.25 + 0.12, z = -0.4 + t * 2.7; return [[box(0.74, 0.1, 0.26, 0.03), '#ff3f7a', [0, y, z], [0.62 * (1 - t), 0, 0]], [box(0.09, 0.26, 0.27, 0.03), '#ff6f9a', [-0.4, y + 0.1, z], [0.62 * (1 - t), 0, 0]], [box(0.09, 0.26, 0.27, 0.03), '#ff6f9a', [0.4, y + 0.1, z], [0.62 * (1 - t), 0, 0]]]; }).flat()]) },
  { p: [5.0, -5.6], s: 1.15, make: () => mesh([[box(2.6, 0.3, 1.2, 0.12), '#7a4a2c', [0, 0.13, 0]], ...Array.from({ length: 12 }, (_, i) => [cyl(0.09, 0.12, 0.4, 10), '#16b063', [-1.25 + i * 0.227, 0.2, 0.62]]), ...Array.from({ length: 21 }, (_, i) => { const x = -1.08 + (i % 7) * 0.36 + (i > 6 && i < 14 ? 0.15 : 0), z = -0.35 + Math.floor(i / 7) * 0.32, h = 0.75 + ((i * 7) % 5) * 0.1, c = ['#ff3f7a', '#ffd02e', '#ffffff', '#ff7a12', '#a35bff'][(i * 3) % 5]; return [[cyl(0.03, 0.03, h, 6), '#25a854', [x, h / 2 + 0.1, z]], ...[0, 1, 2, 3, 4].map((k) => [ball(0.09, 7), c, [x + Math.cos(k * 1.257) * 0.12, h + 0.12, z + Math.sin(k * 1.257) * 0.12]]), [ball(0.075, 7), '#ffb300', [x, h + 0.17, z + 0.03]]]; }).flat()], 'matte') },
  { p: [3.6, -17], s: 1.7, make: () => { const g = mesh([[cyl(0.14, 0.32, 5.2, 16), '#ffffff', [0, 2.6, 0]], [box(0.42, 0.42, 0.8, 0.15), '#ffffff', [0, 5.25, 0.1]], [cyl(0.33, 0.33, 0.25), '#f03a24', [0, 0.12, 0]]]); const r = mesh([[ball(0.24, 14), '#f03a24'], ...[0, 1, 2].map((i) => [box(0.3, 2.3, 0.06, 0.03), '#ffffff', [Math.sin(i * 2.094) * 1.25, Math.cos(i * 2.094) * 1.25, 0], [0, 0, -i * 2.094]])]); r.position.set(0, 5.25, 0.62); g.add(r); g.userData.spin = r; return g; } },
  { p: [1.3, -11.6], s: 1.3, make: () => mesh([[box(2.5, 1.15, 1.4, 0.05), '#d39452', [0, 0.58, 0]], [box(2.7, 0.12, 1.65, 0.05), '#fff3da', [0, 1.18, 0]], ...[-1.12, 1.12].map((x) => [box(0.14, 1.3, 0.14), '#b87a3d', [x, 1.8, 0.55]]), [box(2.4, 1.3, 0.12), '#b87a3d', [0, 1.8, -0.6]], ...Array.from({ length: 9 }, (_, i) => [box(0.33, 0.1, 1.95, 0.04), i % 2 ? '#ffffff' : '#f03a24', [-1.32 + i * 0.33, 2.58, 0.15], [0.28, 0, 0]]), [box(1.5, 0.5, 0.08), '#2f86ea', [0, 0.62, 0.72]], [ball(0.2, 10), '#ff7a12', [-0.7, 1.4, 0.45]], [ball(0.2, 10), '#ff7a12', [-0.35, 1.4, 0.5]], [cyl(0.12, 0.1, 0.45), '#ffffff', [0.5, 1.45, 0.5]]]) },
  { p: [-4.6, -15], y: 6.2, s: 1.5, make: () => { const cols = ['#f03a24', '#ffd02e', '#ff3f7a', '#ffffff']; const g = mesh([...Array.from({ length: 12 }, (_, i) => [new THREE.SphereGeometry(1.5, 3, 20, i / 12 * 6.283, 0.524), cols[i % 4], [0, 1.9, 0], [0, 0, 0], [1, 1.12, 1]]), [cyl(0.5, 0.32, 0.35, 14), '#f03a24', [0, 0.32, 0]], [box(0.7, 0.55, 0.7, 0.1), '#b87a3d', [0, -0.75, 0]], [box(0.8, 0.12, 0.8, 0.05), '#e3ab69', [0, -0.48, 0]], ...[[-1, -1], [1, -1], [-1, 1], [1, 1]].map(([x, z]) => [rod([x * 0.32, -0.45, z * 0.32], [x * 0.36, 0.3, z * 0.36], 0.02), '#4a3020'])]); g.userData.float = 1; return g; } },
];

// ---- Welt 2: Recyclinghof ----
const win = (n, y, z, w = 0.42, gap = 0.62, c = '#8fe0ff') => Array.from({ length: n }, (_, i) => [box(w, 0.42, 0.06, 0.02), c, [(i - (n - 1) / 2) * gap, y, z]]);
const chimney = (x, z, h, c = '#f7f1e3') => [[cyl(0.17, 0.24, h, 14), c, [x, h / 2, z]], [cyl(0.2, 0.2, 0.2, 14), '#f03a24', [x, h - 0.3, z]]];
const saw = (w, d, y, n, c) => Array.from({ length: n }, (_, i) => [cyl(w / n * 0.62, w / n * 0.62, d, 3), c, [(i - (n - 1) / 2) * w / n, y, 0], [1.57, 0.52, 0]]);
export const truck = (c = '#23b567') => mesh([
  [box(0.95, 1.05, 1.1, 0.14), '#ffffff', [1.35, 0.98, 0]], [box(0.5, 0.42, 1.12, 0.06), '#7fd4f5', [1.6, 1.2, 0]], [box(0.98, 0.2, 1.14, 0.05), c, [1.35, 0.58, 0]],
  [box(2.3, 1.35, 1.2, 0.16), c, [-0.35, 1.2, 0]], [box(0.35, 1.1, 1.05, 0.1), '#2b2140', [-1.55, 1.1, 0]], [box(3.4, 0.16, 0.9, 0.05), '#2b2140', [0, 0.42, 0]],
  ...[-0.61, 0.61].flatMap((z) => [[torus(0.3, 0.075, 3), '#ffffff', [-0.35, 1.2, z], [0, 0, 0.52]], ...[-0.95, 1.3, -0.25].map((x) => [cyl(0.32, 0.32, 0.2, 18), '#22202e', [x, 0.32, z * 0.86], [1.57, 0, 0]]), ...[-0.95, 1.3, -0.25].map((x) => [cyl(0.15, 0.15, 0.22, 12), '#d5dee6', [x, 0.32, z * 0.87], [1.57, 0, 0]])]),
  ...[-0.35, 0.35].map((z) => [ball(0.09, 8), '#ffe14d', [1.83, 0.62, z]]), [cyl(0.09, 0.09, 0.16), '#ff8f1c', [1.35, 1.57, 0]]]);
const YARD = [
  { p: [-4.7, -7.6], s: 0.95, make: () => truck() },
  { p: [-4.6, -11.2], s: 1.15, make: () => mesh([[box(2.8, 2.4, 2, 0.08), '#ffffff', [0, 1.2, 0]], [box(3, 0.2, 2.2, 0.06), '#2f86ea', [0, 2.45, 0]], ...win(4, 1.85, 1.01), ...win(2, 0.95, 1.01, 0.5, 1.9), [box(0.7, 1.1, 0.08, 0.03), '#2b2140', [0, 0.55, 1.01]], [box(1.1, 0.1, 0.6, 0.04), '#ffd02e', [0, 1.25, 1.25]], [box(0.8, 0.45, 0.8, 0.06), '#c9d5df', [0.8, 2.75, -0.3]]]) },
  { p: [0.1, -9.6], s: 1.15, smoke: [0.95, 3.4, -0.5], make: () => mesh([[box(2.9, 1.5, 1.8, 0.06), '#2f86ea', [0, 0.75, 0]], ...saw(2.9, 1.8, 1.72, 3, '#ffffff'), ...chimney(0.95, -0.5, 3.3), ...win(3, 0.95, 0.91, 0.5, 0.8), ...[0, 1, 2].map((i) => [cyl(0.3, 0.3, 0.8, 18), i % 2 ? '#e9e2d0' : '#fffaf0', [-0.9 + i * 0.64, 0.3, 1.35], [0, 0, 1.57]]), [cyl(0.3, 0.3, 0.8, 18), '#fffaf0', [-0.55, 0.82, 1.35], [0, 0, 1.57]]]) },
  { p: [4.5, -9.6], s: 1.15, smoke: [-0.8, 3.6, -0.4], make: () => mesh([[box(2.6, 1.5, 1.8, 0.06), '#23b567', [0, 0.75, 0]], [ball(1, 22), '#a8f0d4', [0.35, 1.45, 0], [0, 0, 0], [1, 0.85, 0.85]], ...chimney(-0.8, -0.4, 3.5), ...win(3, 0.95, 0.91, 0.45, 0.72, '#ffb347'), ...[0, 1, 2, 3].map((i) => [lathe([[0, 0], [0.13, 0], [0.13, 0.42], [0.05, 0.6], [0.05, 0.75], [0, 0.75]], 12), ['#12a555', '#9cf0d8', '#b8651b', '#ffffff'][i], [-0.75 + i * 0.4, 0, 1.3]])]) },
  { p: [-0.7, -14.2], s: 1.35, smoke: [-1, 4, -0.3], make: () => mesh([[box(3, 1.7, 1.9, 0.06), '#7d8da0', [0, 0.85, 0]], [box(3.2, 0.2, 2.1, 0.05), '#4c5a6b', [0, 1.75, 0]], ...chimney(-1, -0.3, 3.9, '#c9d5df'), ...chimney(-0.45, -0.3, 3.2, '#c9d5df'), [lathe([[0, 0], [0.45, 0], [0.65, 0.9], [0.6, 0.95], [0, 0.85]], 20), '#4c5a6b', [0.75, 1.85, 0.2]], [cyl(0.55, 0.55, 0.05, 20), '#ff7a12', [0.75, 2.78, 0.2]], ...win(3, 1.05, 0.96, 0.5, 0.85, '#ff9a3c')]) },
  { p: [4.2, -14], s: 1.35, make: () => mesh([[box(2.8, 1.4, 1.8, 0.06), '#ffbf1f', [0, 0.7, 0]], [box(3, 0.16, 2, 0.05), '#e39a00', [0, 1.45, 0]], ...[-0.85, 0, 0.85].flatMap((x, i) => [[cyl(0.36, 0.36, 1.5, 20), ['#ff3f7a', '#5fd0ff', '#ff8f1c'][i], [x, 2.25, -0.2]], [ball(0.36, 16), '#ffffff', [x, 3, -0.2], [0, 0, 0], [1, 0.5, 1]]]), ...win(3, 0.85, 0.91, 0.5, 0.82)]) },
  { p: [1.7, -7.5], s: 0.95, make: () => mesh([-1.1, 0.1, 1.3].flatMap((x) => [[cyl(0.06, 0.06, 0.8), '#5b6b7b', [x, 0.4, -0.1]], [box(1.1, 0.07, 1, 0.02), '#e9eef2', [x, 0.86, 0], [0.75, 0, 0]], [box(1.02, 0.05, 0.92, 0.02), '#1c4fa8', [x, 0.9, 0.03], [0.75, 0, 0]], ...[-0.17, 0.17].map((k) => [box(0.03, 0.06, 0.92, 0.01), '#9cc7ff', [x + k, 0.905, 0.035], [0.75, 0, 0]])]), 'gloss') },
  { p: [7.2, -12.4], s: 1.3, make: () => mesh([[box(1.1, 0.3, 1.1, 0.06), '#4c5a6b', [0, 0.15, 0]], ...[-0.2, 0.2].flatMap((x) => [-0.2, 0.2].map((z) => [cyl(0.05, 0.05, 5), '#ffd02e', [x, 2.6, z]])), ...Array.from({ length: 9 }, (_, i) => [rod([-0.2, 0.4 + i * 0.52, 0.2], [0.2, 0.92 + i * 0.52, 0.2], 0.035), '#e39a00']), [box(4.4, 0.24, 0.36, 0.04), '#ffd02e', [-1.1, 5.2, 0]], [box(0.8, 0.6, 0.6, 0.06), '#5b6b7b', [1.1, 5, 0]], [box(0.6, 0.6, 0.6, 0.08), '#ffffff', [0, 4.75, 0.3]], [cyl(0.025, 0.025, 1.9), '#22202e', [-2.6, 4.2, 0]], [box(0.7, 0.55, 0.7, 0.05), '#a9bccd', [-2.6, 3, 0]]]) },
  { p: [-6.3, -16.8], s: 1.5, make: () => mesh([[box(3.4, 1.6, 2.4, 0.05), '#f03a24', [0, 0.8, 0]], [cyl(1.25, 1.25, 3.5, 26), '#ffffff', [0, 1.5, 0], [0, 0, 1.57], [0.8, 1, 1]], [box(1.5, 1.2, 0.08, 0.02), '#c9d5df', [0, 0.6, 1.21]], ...[0.25, 0.5, 0.75, 1].map((y) => [box(1.5, 0.04, 0.1, 0.01), '#8ea1b2', [0, y, 1.22]])]) },
  { p: [1.4, -19.5], s: 1.7, make: () => mesh([[box(2.2, 5, 2, 0.12), '#1f9fd8', [0, 2.5, 0]], [box(1.4, 6.2, 1.5, 0.12), '#ffffff', [0.9, 3.1, -0.4]], ...Array.from({ length: 7 }, (_, i) => [box(2.24, 0.1, 2.04, 0.02), '#ffffff', [0, 0.7 + i * 0.62, 0]]), [torus(0.5, 0.13, 3), '#23b567', [0.9, 5.6, 0.4], [0, 0, 0.52]], [cyl(0.04, 0.04, 1.3), '#e9eef2', [0.9, 6.8, -0.4]], [ball(0.12, 10), '#f03a24', [0.9, 7.5, -0.4]]]) },
];
export const ZONES = [GIFTS, YARD];

export function heap(i) { // Müllhaufen, wo noch nichts gebaut ist
  const kinds = ['tin', 'box', 'bottle', 'canister', 'news', 'can', 'jar', 'cup', 'wine', 'lid'];
  const parts = [[ball(1.5, 12), '#6b4a38', [0, -0.55, 0], [0, i, 0], [1.1, 0.75, 0.8]], [ball(0.9, 10), '#7d5841', [0.8, -0.3, 0.2], [0, 0, 0], [1, 0.7, 0.8]]];
  for (let k = 0; k < 13; k++) {
    const a = k * 2.4 + i, r = 0.25 + (k % 6) * 0.26, y = 0.55 - r * 0.36;
    for (const [g, c, p = [0, 0, 0], ro = [0, 0, 0], s = 1] of ITEM[kinds[(i * 3 + k * 7) % 10]][1]()) {
      const inner = new THREE.Object3D(), outer = new THREE.Object3D();
      inner.position.set(...p); inner.rotation.set(...ro); Array.isArray(s) ? inner.scale.set(...s) : inner.scale.setScalar(s); inner.updateMatrix();
      outer.position.set(Math.cos(a) * r * 1.15, y, Math.sin(a) * r * 0.75); outer.rotation.set(k, k * 2, k * 1.3); outer.scale.setScalar(0.72); outer.updateMatrix();
      const q = g.index ? g.toNonIndexed() : g.clone(); q.applyMatrix4(outer.matrix.multiply(inner.matrix));
      parts.push([q, c]);
    }
  }
  return mesh(parts, 'gloss');
}
export const cloud = () => mesh([[ball(1, 14), '#ffffff'], [ball(0.75, 14), '#ffffff', [1.05, -0.15, 0]], [ball(0.65, 14), '#ffffff', [-1, -0.2, 0.1]], [ball(0.5, 12), '#ffffff', [1.8, -0.3, 0]]], 'matte');
export const person = (shirt, skin) => mesh([[new THREE.CapsuleGeometry(0.26, 0.5, 6, 14), shirt, [0, 0.75, 0]], [ball(0.24, 14), skin, [0, 1.45, 0]], [ball(0.255, 14), '#4a2c1c', [0, 1.52, -0.04], [0, 0, 0], [1, 0.8, 1]], ...[-0.13, 0.13].map((x) => [cyl(0.09, 0.09, 0.4, 8), '#2f4858', [x, 0.2, 0]])]);
export const tufts = () => mesh(Array.from({ length: 90 }, (_, i) => { const x = ((i * 7.31) % 26) - 13, z = -4.3 - ((i * 3.77) % 17), c = i % 6 === 0; return c ? [ball(0.13, 7), ['#ffffff', '#ffd02e', '#ff8fb0'][i % 3], [x, 0.16, z]] : [cone(0.13, 0.42, 5), leaf[i % 3], [x, 0.18, z]]; }), 'matte');
export const bushes = () => mesh([[-9, -8], [9, -8], [-10, -14], [10, -13], [-8.6, -5], [8.8, -5], [0, -20], [-3, -21], [8, -19]].flatMap(([x, z]) => [[ball(1, 12), leaf[0], [x, 0.4, z]], [ball(0.75, 12), leaf[2], [x + 0.8, 0.3, z + 0.2]], [ball(0.7, 12), leaf[1], [x - 0.8, 0.3, z + 0.1]]]), 'matte');
export { box, cyl, ball, torus, cone, lathe, rod, mesh, win, chimney, saw };
