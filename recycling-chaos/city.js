// Einsatzfahrzeuge, Hubschrauber, Flugzeug, Ampeln und Feuer
import * as THREE from 'three';
import * as M from './models.js';
const { box, cyl, ball, cone, mesh } = M;
const cube = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const lampGeo = new THREE.SphereGeometry(0.15, 8, 6), BLUE = new THREE.MeshBasicMaterial({ color: '#1e6bff' }), PALE = new THREE.MeshBasicMaterial({ color: '#bfe0ff' });
function siren(g, x, y, w) { g.userData.blue = [-1, 1].map((k) => { const m = new THREE.Mesh(lampGeo, BLUE); m.position.set(x, y, k * w); g.add(m); return m; }); return g; }
export function blink(g, on, t) { g.userData.blue.forEach((m, i) => { const hot = on && Math.floor(t * 7 + i) % 2 === 0; m.material = hot ? PALE : BLUE; m.scale.setScalar(hot ? 1.9 : 1); }); }
const wheels = (xs, r = 0.21, w = 0.42) => xs.flatMap((x) => [-w, w].map((z) => [cyl(r, r, 0.14, 12), '#22202e', [x, r, z], [1.57, 0, 0]]));
export const sedan = (c, stripe) => mesh([[box(2, 0.42, 0.92, 0.14), c, [0, 0.42, 0]], [box(1.1, 0.4, 0.8, 0.14), '#5f7f96', [-0.1, 0.78, 0]], [box(0.95, 0.1, 0.74, 0.04), c, [-0.1, 1, 0]], ...(stripe ? [[cube(1.7, 0.18, 0.96), stripe, [0, 0.46, 0]]] : []), ...wheels([-0.62, 0.62]), ...[-0.28, 0.28].flatMap((z) => [[cube(0.06, 0.12, 0.18), '#fff3a0', [1, 0.46, z]], [cube(0.06, 0.12, 0.18), '#ff4a3c', [-1, 0.46, z]]])]);
export const police = () => siren(sedan('#ffffff', '#1c4fd8'), -0.1, 1.14, 0.24);
export const fireTruck = () => siren(mesh([[box(0.95, 1.1, 1.05, 0.14), '#e02418', [1.1, 0.95, 0]], [box(0.4, 0.4, 1.07, 0.05), '#5f7f96', [1.4, 1.2, 0]], [box(2.1, 1, 1.05, 0.08), '#e02418', [-0.45, 0.9, 0]], [cube(3.1, 0.16, 1.08), '#ffffff', [0, 0.72, 0]], [cube(3, 0.14, 0.85), '#2b2140', [0, 0.36, 0]],
  ...[-0.26, 0.26].map((z) => [cube(2.7, 0.08, 0.08), '#e6ebf0', [-0.3, 1.58, z]]), ...[0, 1, 2, 3, 4, 5].map((i) => [cube(0.07, 0.07, 0.5), '#e6ebf0', [-1.45 + i * 0.46, 1.58, 0]]), ...wheels([-0.95, 1.05], 0.3, 0.48)]), 1.1, 1.62, 0.32);
export const ambulance = () => siren(mesh([[box(0.8, 0.9, 1, 0.14), '#ffffff', [0.85, 0.8, 0]], [box(0.35, 0.34, 1.02, 0.05), '#5f7f96', [1.08, 1, 0]], [box(1.6, 1.15, 1.05, 0.08), '#ffffff', [-0.35, 0.92, 0]], [cube(2.4, 0.16, 1.08), '#ff5a1f', [0, 0.68, 0]], ...[-0.54, 0.54].flatMap((z) => [[cube(0.4, 0.13, 0.02), '#e02418', [-0.35, 1.12, z]], [cube(0.13, 0.4, 0.02), '#e02418', [-0.35, 1.12, z]]]), ...wheels([-0.75, 0.85], 0.26, 0.46)]), 0.5, 1.5, 0.3);
export function heli() {
  const g = mesh([[ball(1, 18), '#1c4fd8', [0, 0, 0], [0, 0, 0], [1.35, 0.85, 0.85]], [ball(0.8, 16), '#bfe9ff', [0.62, 0.1, 0], [0, 0, 0], [1, 0.8, 0.9]], [cyl(0.09, 0.24, 2.4, 10), '#1c4fd8', [-2, 0.15, 0], [0, 0, 1.57]], [cube(0.5, 0.9, 0.08), '#ffffff', [-3.1, 0.5, 0]], [cyl(0.09, 0.09, 0.5, 8), '#5b6b7b', [0, 1, 0]], ...[-0.65, 0.65].flatMap((z) => [[cube(2.1, 0.08, 0.1), '#2b2140', [0.1, -1.15, z]], [cube(0.08, 0.5, 0.08), '#2b2140', [0.6, -0.9, z * 0.9]], [cube(0.08, 0.5, 0.08), '#2b2140', [-0.5, -0.9, z * 0.9]]])]);
  const r = mesh([[cube(5.2, 0.05, 0.24), '#2b2140', [0, 0, 0]], [cube(0.24, 0.05, 5.2), '#2b2140', [0, 0, 0]]]); r.position.y = 1.28; g.add(r); g.userData.rotor = r; return siren(g, -0.4, -0.86, 0.2);
}
export function plane() {
  const g = new THREE.Group(), b = mesh([[ball(1, 18), '#ffffff', [0, 0, 0], [0, 0, 0], [2.7, 0.55, 0.55]], [box(0.95, 0.12, 6, 0.05), '#e9442c', [0.2, 0.1, 0]], [box(0.6, 0.1, 2.2, 0.04), '#e9442c', [-2.2, 0.15, 0]], [box(0.7, 0.95, 0.1, 0.04), '#e9442c', [-2.3, 0.6, 0]], [cube(0.7, 0.3, 0.7), '#5f7f96', [1.3, 0.35, 0]], ...[-1.7, 1.7].map((z) => [cyl(0.24, 0.2, 0.9, 12), '#ffc21a', [0.5, -0.1, z], [0, 0, 1.57]])]);
  // Werbebanner mit dem Namen des Spielers
  const c = document.createElement('canvas'); c.width = 1024; c.height = 128; const tex = new THREE.CanvasTexture(c); tex.colorSpace = THREE.SRGBColorSpace;
  const f = new THREE.Mesh(new THREE.PlaneGeometry(12, 1.5), new THREE.MeshBasicMaterial({ map: tex, side: THREE.DoubleSide })); f.rotation.x = -0.75; f.position.set(-9.6, 0, 0); g.add(b, f); g.add(mesh([[cube(1.3, 0.04, 0.04), '#2b2140', [-3, 0, 0]]]));
  g.userData.write = (text) => { const q = c.getContext('2d'); let s = 88; q.fillStyle = '#fff6e3'; q.fillRect(0, 0, 1024, 128); q.fillStyle = '#c93524'; q.textAlign = 'center'; q.textBaseline = 'middle'; do q.font = `400 ${s}px "Lilita One", "Arial Black", sans-serif`; while (q.measureText(text).width > 980 && (s -= 4) > 30); q.fillText(text, 512, 68); tex.needsUpdate = true; };
  return g;
}
// Ampeln: ein Mast je Zufahrt, Lampen als ein einziges Objekt
export function makeLights(net, scene) {
  const poles = [], spots = [], D = new THREE.Object3D(), col = new THREE.Color(), ON = { r: '#ff2d1c', y: '#ffc400', g: '#2dff6a' }, OFF = { r: '#4a1512', y: '#4a3a10', g: '#0f3d1c' };
  for (const e of net.edges) { if (!net.hasLight(e.b)) continue; const [dx, dz] = e.d, x = e.p[0] + dx * (e.L - 2) - dz * 2.02, z = e.p[1] + dz * (e.L - 2) + dx * 2.02; poles.push([new THREE.CylinderGeometry(0.06, 0.08, 1.7, 6), '#3c4354', [x, 0.85, z]], [cube(0.34, 1.04, 0.34), '#262b38', [x, 2.15, z]]); spots.push([e, x, z]); }
  scene.add(mesh(poles));
  const lamps = new THREE.InstancedMesh(new THREE.SphereGeometry(0.225, 8, 6), new THREE.MeshBasicMaterial(), spots.length * 3); lamps.frustumCulled = false;
  const now = spots.map(() => '');
  spots.forEach(([, x, z], i) => ['r', 'y', 'g'].forEach((c, k) => { D.position.set(x, 2.48 - k * 0.33, z); D.updateMatrix(); lamps.setMatrixAt(i * 3 + k, D.matrix); lamps.setColorAt(i * 3 + k, col.set(OFF[c])); })); scene.add(lamps);
  return () => { spots.forEach(([e], i) => { const s = net.light(e); if (s === now[i]) return; now[i] = s; ['r', 'y', 'g'].forEach((c, k) => lamps.setColorAt(i * 3 + k, col.set((s === c ? ON : OFF)[c]))); lamps.instanceColor.needsUpdate = true; }); };
}
export function flame(i) { const m = new THREE.Group(); m.add(new THREE.Mesh(new THREE.ConeGeometry(0.62, 1.7, 8), new THREE.MeshBasicMaterial({ color: i % 2 ? '#ff5a12' : '#ff7a12' })), new THREE.Mesh(new THREE.ConeGeometry(0.36, 1.05, 8), new THREE.MeshBasicMaterial({ color: '#ffd83a' }))); m.children[1].position.set(0, -0.2, 0.32); return m; }
