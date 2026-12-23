// 3D-Darstellung, Eingabe und Menüs. Regeln: logic.js, Modelle: models.js, Ton: audio.js
import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import * as M from './models.js';
import { createSite } from './site.js';
import { createAudio } from './audio.js';

const { LEVELS, KINDS, PRESS_TIME } = window.Logic;
const $ = (id) => document.getElementById(id);
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const audio = createAudio();
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const lerp = (a, b, k) => a + (b - a) * k;
const special = (it) => ['hazard', 'combo', 'bonus'].includes(KINDS[it.kind]);

// ---- Fortschritt (nur in diesem Browser) ----
const tidy = (d) => {
  const up = {}; for (const m in M.MATS) up[m] = Math.min(Logic.PRICES.length, Math.max(0, d?.up?.[m] | 0));
  return { stars: Array.isArray(d?.stars) ? d.stars.slice(0, LEVELS.length) : [], sound: d?.sound !== false, coins: Number.isFinite(d?.coins) ? Math.max(0, d.coins) : 100, up, // 100 Münzen Startguthaben
    plants: Object.fromEntries(Logic.PLANTS.map((p) => [p.id, Math.min(Logic.PLANT_MAX - 1, Math.max(0, d?.plants?.[p.id] | 0))])),
    trucks: Math.min(Logic.TRUCKS.length - 1, Math.max(0, d?.trucks | 0)),
    managers: Object.fromEntries(Logic.MANAGERS.map((m) => [m.id, d?.managers?.[m.id] === true])),
    halls: Object.fromEntries(Logic.HALLS.map((h) => [h.id, Math.min(Logic.HALL_MAX, Math.max(0, d?.halls?.[h.id] | 0))])),
    land: Math.min(Logic.LANDS.length - 1, Math.max(0, d?.land | 0)),
    since: Number.isFinite(d?.since) ? Math.min(d.since, Date.now()) : Date.now(), zone: d?.zone === 1 ? 1 : 0 };
};
let save = tidy();
try { save = tidy(JSON.parse(localStorage.getItem('recycling-chaos'))); } catch { /* ohne Speicher spielen */ }
const store = () => { try { localStorage.setItem('recycling-chaos', JSON.stringify(save)); } catch { /* s. o. */ } };
// Geschaffte Level einer Welt (je 10). Welt 2 öffnet nach drei Leveln in Welt 1.
const cleared = (z = zone) => { let n = 0; while (n < 10 && save.stars[z * 10 + n] > 0) n++; return n; };
const unlocked = (z) => z === 0 || cleared(0) >= 3 || cleared(1) > 0;
const levelName = (i) => (i < 10 ? `Level ${i + 1}` : `Level 2-${i - 9}`);
const lastOf = () => cur % 10 === 9;
let zone = save.zone;

let mode = 'menu'; // menu | shop | site | intro | play | pause | end
let cur = 0, s = null, built = 0, t = 0;
let world = 0, tinted = -1;
let endIn = 0, hold = 0, shownAt = 0, shake = 0, turbo = false;

// ---- Szene ----
const renderer = new THREE.WebGLRenderer({ canvas: $('view'), antialias: true, powerPreference: 'high-performance' });
renderer.toneMapping = THREE.NeutralToneMapping;
renderer.toneMappingExposure = 1;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
scene.environment = new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.38;
$('view').addEventListener('webglcontextrestored', () => { scene.environment = new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), 0.04).texture; if (site) site.scene.environment = scene.environment; });
scene.fog = new THREE.Fog('#ffffff', 42, 100);
const camera = new THREE.PerspectiveCamera(46, 1, 1, 200);
const sun = new THREE.DirectionalLight('#fff0d6', 2.1);
sun.position.set(-9, 17, 9); sun.target.position.set(0, -1, -5);
sun.castShadow = true; sun.shadow.mapSize.set(1536, 1536); sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.04; sun.shadow.radius = 5;
Object.assign(sun.shadow.camera, { left: -13, right: 13, top: 14, bottom: -14, near: 1, far: 50 });
const fill = new THREE.HemisphereLight('#dff4ff', '#b98a5e', 0.55);
scene.add(sun, sun.target, fill);

// Himmel
const skyCv = document.createElement('canvas'); skyCv.width = 4; skyCv.height = 256;
const skyTex = new THREE.CanvasTexture(skyCv); skyTex.colorSpace = THREE.SRGBColorSpace; 
const sky = new THREE.Mesh(new THREE.SphereGeometry(150, 24, 32), new THREE.MeshBasicMaterial({ map: skyTex, side: THREE.BackSide, fog: false, toneMapped: false })); scene.add(sky);
const mix = (a, b, p) => new THREE.Color(a).lerp(new THREE.Color(b), p);

// Gelände
const GY = -0.6;
const ground = new THREE.Mesh(new THREE.PlaneGeometry(160, 90), new THREE.MeshStandardMaterial({ roughness: 0.95 }));
ground.rotation.x = -Math.PI / 2; ground.position.set(0, GY, -46.5); ground.receiveShadow = true; scene.add(ground);
const hills = [[-16, -34, 13, 5.5], [2, -40, 18, 7], [19, -33, 14, 6], [-32, -42, 20, 9], [36, -44, 22, 9]].map(([x, z, r, h], i) => {
  const m = new THREE.Mesh(M.ball(1, 36), new THREE.MeshStandardMaterial({ roughness: 1 }));
  m.scale.set(r, h, r * 0.6); m.position.set(x, GY - 0.5, z); m.userData.i = i; scene.add(m); return m;
});
const clouds = [[-9, 11, -34, 1.5], [6, 13.5, -38, 1.9], [15, 10, -32, 1.2], [-20, 14, -40, 2]].map(([x, y, z, k]) => { const c = M.cloud(); c.castShadow = false; c.material = c.material.clone(); c.position.set(x, y, z); c.scale.setScalar(k); scene.add(c); return c; });
const green = new THREE.Group(); green.position.y = GY; green.add(M.tufts(), M.bushes()); scene.add(green);
const people = [['#ff3f7a', '#f2c29b'], ['#2f86ea', '#8d5a3b'], ['#ffd02e', '#e3a878'], ['#a35bff', '#f2c29b']].map(([a, b], i) => { const p = M.person(a, b); p.userData.i = i; scene.add(p); return p; });

const zones = []; // wird erst gebaut, wenn man die Welt betritt
let gifts = [];
const spot = () => M.ZONES[zone][cur % 10];
const smoke = Array.from({ length: 12 }, () => { const m = new THREE.Mesh(M.ball(0.3, 10), new THREE.MeshStandardMaterial({ color: '#ffffff', transparent: true, opacity: 0.6, roughness: 1 })); m.visible = false; scene.add(m); return m; });
const road = new THREE.Group(); road.visible = false; scene.add(road);
{
  const r = new THREE.Mesh(new THREE.PlaneGeometry(90, 2.1), new THREE.MeshStandardMaterial({ color: '#4d5160', roughness: 0.9 })); r.rotation.x = -Math.PI / 2; r.position.set(0, GY + 0.02, -5.1); r.receiveShadow = true; road.add(r);
  const d = M.mesh(Array.from({ length: 24 }, (_, i) => [M.box(0.8, 0.02, 0.1, 0.005), '#ffffff', [(i - 12) * 1.8, GY + 0.035, -5.1]]), 'matte'); d.castShadow = false; road.add(d);
}
const trucks = [];
function enterZone(z) {
  zone = save.zone = z;
  zones[z] ??= M.ZONES[z].map((g, i) => {
  const o = g.make(), h = g.y ? null : M.heap(i + z * 4);
  o.position.set(g.p[0], GY + (g.y || 0), g.p[1]); o.scale.setScalar(g.s); scene.add(o);
  if (h) { h.position.set(g.p[0], GY, g.p[1]); h.scale.setScalar(0.85 + -g.p[1] * 0.03); h.rotation.y = i; scene.add(h); }
  return { o, h, drop: 1, s: g.s, y: GY + (g.y || 0) };
  });
  gifts = zones[z];
  zones.forEach((list, k) => list.forEach((g) => { if (k !== z) { g.o.visible = false; if (g.h) g.h.visible = false; } else if (g.h) g.h.userData.k = undefined; }));
  road.visible = z === 1; built = cleared(); tinted = -1; world = built / 10;
}
function syncTrucks() {
  const n = zone === 1 ? Logic.trucks(save, built) : 0;
  while (trucks.length < n) { const m = M.truck(['#23b567', '#ff8f1c', '#2f86ea', '#ff3f7a', '#a35bff'][trucks.length]); m.scale.setScalar(0.82); scene.add(m); trucks.push(m); }
  trucks.forEach((m, i) => { m.visible = i < n; });
}

// ---- Maschine ----
const paint = (c, r = 0.35, metal = 0) => new THREE.MeshStandardMaterial({ color: c, roughness: r, metalness: metal });
const add = (geo, mat, x, y, z, parent = scene) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = m.receiveShadow = true; parent.add(m); return m; };
const RED = paint('#e9361f'), DARK = paint('#2b2140', 0.5), STEEL = paint('#c9d5df', 0.25, 0.8);
const FLOOR = -4.4, BELT = 4.35;
add(M.box(60, 3.9, 2.4, 0.15), RED, 0, FLOOR + 1.95, -0.35);
add(M.box(60, 0.3, 7, 0.1), paint('#c22a17', 0.6), 0, FLOOR - 0.15, 3.4);
add(M.box(60, 0.22, 0.2, 0.08), paint('#ffd02e'), 0, -0.72, 0.9);
{
  const bolts = [];
  for (let i = -9; i <= 9; i++) for (const y of [-1.15, -3.9]) bolts.push([M.cyl(0.09, 0.09, 0.08, 10), '#8f1d10', [i * 1.03 + 0.5, y, 0.88], [1.57, 0, 0]]);
  scene.add(M.mesh(bolts));
}
// Band mit Rippen
const ribs = document.createElement('canvas'); ribs.width = 64; ribs.height = 8;
{ const c = ribs.getContext('2d'); c.fillStyle = '#3b3052'; c.fillRect(0, 0, 64, 8); c.fillStyle = '#54466f'; c.fillRect(0, 0, 10, 8); c.fillStyle = '#271f3a'; c.fillRect(10, 0, 5, 8); }
const beltTex = new THREE.CanvasTexture(ribs); beltTex.wrapS = THREE.RepeatWrapping; beltTex.repeat.x = 17; beltTex.colorSpace = THREE.SRGBColorSpace;
const belt = add(new THREE.PlaneGeometry(BELT * 2 + 0.2, 1.5), new THREE.MeshStandardMaterial({ map: beltTex, roughness: 0.6 }), 0, 0.02, 0); belt.rotation.x = -Math.PI / 2; belt.castShadow = false;
add(M.box(BELT * 2 + 0.2, 0.5, 1.5, 0.2), DARK, 0, -0.25, 0);
for (const z of [-0.82, 0.82]) add(M.box(BELT * 2 + 0.7, 0.24, 0.14, 0.06), STEEL, 0, -0.02, z);
const rollers = Array.from({ length: 9 }, (_, i) => { const r = add(M.cyl(0.17, 0.17, 0.12, 6), STEEL, -4 + i, -0.27, 0.82); r.rotation.x = Math.PI / 2; return r; });
// Tor, aus dem der Müll kommt, und Warnlampe am Ende
const gate = new THREE.Group(); scene.add(gate); gate.position.set(-BELT - 0.1, 0, 0);
add(M.box(0.8, 2.1, 0.3, 0.1), RED, 0, 0.85, -0.95, gate); add(M.box(0.8, 2.1, 0.3, 0.1), RED, 0, 0.85, 0.95, gate); add(M.box(1, 0.5, 2.4, 0.16), paint('#ffd02e'), 0, 1.95, 0, gate);
const lampMat = new THREE.MeshStandardMaterial({ color: '#ff5a3c', emissive: '#ff2200', emissiveIntensity: 0, roughness: 0.2 });
add(M.cyl(0.22, 0.26, 0.16), DARK, BELT - 0.1, 0.12, -0.98); add(M.ball(0.21), lampMat, BELT - 0.1, 0.32, -0.98);
for (let i = 0; i < 6; i++) add(M.box(0.2, 0.05, 0.28, 0.02), i % 2 ? DARK : paint('#ffd02e'), 3.05 + i * 0.24, 0.11, 0.82).castShadow = false;

// ---- Tonnen mit Presse ----
const BZ = 2.95, BW = 1.86, BH = 2.75, BD = 1.4;
const glassMat = new THREE.MeshStandardMaterial({ color: '#dff6ff', transparent: true, opacity: 0.16, roughness: 0.03, depthWrite: false });
let bins = {};
function makeBin(m, x, size) {
  const g = new THREE.Group(); g.position.set(x, FLOOR, BZ); scene.add(g);
  const c = M.MATS[m], body = paint(c.c, 0.3, m === 'metal' ? 0.45 : 0), glow = paint(c.c, 0.3, m === 'metal' ? 0.45 : 0); glow.emissive.set('#ffffff'); glow.emissiveIntensity = 0;
  add(M.box(BW, 0.16, BD, 0.06), body, 0, 0.08, 0, g);
  for (const k of [-1, 1]) add(M.box(0.13, BH, BD, 0.05), body, k * (BW / 2 - 0.065), BH / 2, 0, g);
  add(M.box(BW, BH, 0.12, 0.05), body, 0, BH / 2, -BD / 2 + 0.06, g);
  const pane = add(M.box(BW - 0.24, BH - 0.9, 0.05, 0.02), glassMat, 0, 0.9 + (BH - 0.9) / 2, BD / 2 - 0.05, g); pane.castShadow = false;
  for (const z of [-BD / 2, BD / 2]) add(M.box(BW + 0.16, 0.2, 0.2, 0.08), glow, 0, BH, z, g);
  for (const k of [-1, 1]) add(M.box(0.2, 0.2, BD + 0.1, 0.08), glow, k * (BW / 2), BH, 0, g);
  const cv = document.createElement('canvas'); cv.width = 384; cv.height = 192;
  const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 4;
  add(M.box(BW, 0.96, 0.14, 0.07), body, 0, 0.48, BD / 2, g);
  const label = new THREE.Mesh(new THREE.PlaneGeometry(BW - 0.08, (BW - 0.08) / 2), new THREE.MeshBasicMaterial({ map: tex, transparent: true, toneMapped: false }));
  label.position.set(0, 0.47, BD / 2 + 0.08); g.add(label);
  const ram = new THREE.Group(); g.add(ram);
  add(M.box(BW - 0.36, 0.26, BD - 0.3, 0.06), STEEL, 0, 0, 0, ram); add(M.box(BW - 0.36, 0.09, BD - 0.28, 0.03), paint('#ffd02e'), 0, 0.1, 0, ram); add(M.cyl(0.17, 0.17, 1.8), STEEL, 0, 1, 0, ram); add(M.box(0.8, 0.3, 0.6, 0.1), RED, 0, 1.95, 0, ram);
  ram.visible = false;
  return { m, g, glow, cv, tex, ram, key: '', items: [], size, x, hop: 0 };
}
function setBins() {
  const list = LEVELS[cur].mats;
  if (Object.keys(bins).join() !== list.join()) {
    for (const b of Object.values(bins)) {
      for (const o of b.items) b.g.remove(o); // Müllteile teilen sich ihre Formen
      scene.remove(b.g); b.tex.dispose();
      b.g.traverse((o) => { if (o.isMesh) { o.geometry.dispose(); if (![glassMat, STEEL, RED].includes(o.material)) o.material.dispose(); } });
    }
    bins = {}; const size = [0, 0, 1.4, 1.2, 1][list.length]; list.forEach((m, i) => { bins[m] = makeBin(m, (i - (list.length - 1) / 2) * 2.12 * [0, 0, 1.75, 1.34, 1][list.length], size); });
  }
  for (const b of Object.values(bins)) { for (const o of b.items) b.g.remove(o); b.items = []; b.key = ''; }
}
function label(b, count, cap) {
  const full = count >= cap, key = `${count}/${cap}/${fontsReady}`;
  if (b.key === key) return; b.key = key;
  const g = b.cv.getContext('2d'), c = M.MATS[b.m]; g.clearRect(0, 0, 384, 192);
  if (full) { g.fillStyle = '#fff'; g.beginPath(); g.rect(14, 14, 356, 164); g.fill(); }
  g.fillStyle = full ? '#d3230d' : c.ink; g.textAlign = 'center'; g.font = '400 76px "Lilita One", "Arial Black", sans-serif';
  g.fillText(full ? 'PRESSEN' : c.name, 192, 98, 340);
  for (let i = 0; i < cap; i++) { g.globalAlpha = i < count ? 1 : 0.28; g.beginPath(); g.arc(192 + (i - (cap - 1) / 2) * Math.min(44, 340 / cap), 144, Math.min(14, 130 / cap), 0, 7); g.fill(); }
  g.globalAlpha = 1; b.tex.needsUpdate = true;
}
const slot = (j, cap) => V((j % 2 ? 1 : -1) * 0.4, 0.9 + Math.floor(j / 2) * Math.min(0.62, 1.55 / Math.ceil(cap / 2)), 0.12 - (j % 2) * 0.12);
function drop(b, kind, j) { const o = M.item(kind); o.position.copy(slot(j, s.bins[b.m].cap)); o.rotation.set(0.15 * ((j * 7) % 3 - 1), j * 1.3, 0.3 * ((j * 5) % 3 - 1)); o.scale.setScalar(0.8); b.g.add(o); b.items.push(o); return o; }

// ---- Effekte ----
const N = 220, bits = new THREE.InstancedMesh(new THREE.BoxGeometry(0.2, 0.2, 0.08), new THREE.MeshStandardMaterial({ roughness: 0.4 }), N);
bits.frustumCulled = false; scene.add(bits);
const bit = Array.from({ length: N }, () => ({ life: 0, p: V(0, 0, 0), v: V(0, 0, 0), r: V(0, 0, 0), s: 1 })); let bi = 0;
const D = new THREE.Object3D(); D.scale.setScalar(0); D.updateMatrix(); const D0 = D.matrix.clone();
for (let i = 0; i < N; i++) { bits.setMatrixAt(i, D.matrix); bits.setColorAt(i, new THREE.Color('#fff')); }
function burst(p, colors, n, power = 1, up = 4) {
  if (calm) return;
  for (let i = 0; i < n; i++) {
    const b = bit[bi]; b.life = 0.7 + Math.random() * 0.8; b.p.copy(p); b.s = 0.5 + Math.random();
    const a = Math.random() * 6.283, v = (1 + Math.random() * 4) * power;
    b.v.set(Math.cos(a) * v, up * (0.5 + Math.random()), Math.sin(a) * v * 0.7 + 1); b.r.set(a, v, a * 2);
    bits.setColorAt(bi, new THREE.Color(colors[i % colors.length])); bi = (bi + 1) % N;
  }
  bits.instanceColor.needsUpdate = true;
}
let fly = []; // { o, a, b, h, p, d, wait, spin, end }
const send = (f) => { f.p = 0; f.wait ||= 0; fly.push(f); };
const ndc = V(0, 0, 0);
const screen = (p) => { ndc.copy(p).project(camera); const r = $('view').getBoundingClientRect(); return [(ndc.x + 1) / 2 * r.width, (1 - ndc.y) / 2 * r.height]; };
function note(p, text, cls = '') {
  const [x, y] = screen(p), e = document.createElement('b'), w = $('notes').clientWidth;
  e.textContent = text; e.className = cls; e.style.left = `${Math.max(80, Math.min(w - 80, x))}px`; e.style.top = `${y}px`;
  $('notes').append(e); setTimeout(() => e.remove(), 1000);
}
const vibrate = (ms) => { try { if (save.sound) navigator.vibrate?.(ms); } catch { /* nicht erlaubt */ } };

// ---- Teile auf dem Band ----
const onBelt = new Map();
const beltX = (x) => -BELT + 0.25 + x * (BELT * 2 - 0.25);
const ringMat = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.9, toneMapped: false });
const ringM = new THREE.Mesh(M.torus(0.62, 0.06, 36), ringMat); ringM.rotation.x = Math.PI / 2; scene.add(ringM);
const arrow = new THREE.Mesh(new THREE.ConeGeometry(0.24, 0.4, 4), ringMat); arrow.rotation.x = Math.PI; scene.add(arrow);
function syncBelt() {
  const live = new Set(), first = s && Logic.front(s);
  for (const it of s?.belt || []) {
    live.add(it.id);
    let o = onBelt.get(it.id);
    if (!o || o.userData.kind !== it.kind) { if (o) scene.remove(o); o = M.item(it.kind); o.userData.kind = it.kind; o.userData.born = t; onBelt.set(it.id, o); scene.add(o); }
    const age = Math.min(1, (t - o.userData.born) * 6), hot = special(it) && !calm ? Math.sin(t * 10) * 0.07 : 0;
    o.position.set(beltX(it.x), 0.04 + (calm ? 0 : Math.abs(Math.sin(t * 13 + it.id)) * 0.025 * s.speed), 0);
    o.rotation.y = it.id * 1.7 + (special(it) ? 0 : 0.4 * it.x); if (special(it)) o.rotation.y = Math.sin(t * 5) * 0.4;
    o.scale.setScalar((1.02 + hot) * (0.4 + 0.6 * age));
  }
  for (const [id, o] of onBelt) if (!live.has(id)) { scene.remove(o); onBelt.delete(id); }
  const show = !!first && mode === 'play';
  ringM.visible = arrow.visible = show;
  if (show) {
    const x = beltX(first.x), danger = first.x > 0.68;
    ringM.position.set(x, 0.1, 0); arrow.position.set(x, 1.75 + Math.sin(t * 8) * 0.1, 0); arrow.rotation.y = t * 3;
    ringMat.color.set(special(first) ? '#ffe14d' : danger ? '#ff5a3c' : '#ffffff');
  }
  lampMat.emissiveIntensity = show && first.x > 0.68 ? 2 + Math.sin(t * 22) * 2 : 0;
}

function handle() {
  for (const e of s.events.splice(0)) {
    const b = bins[e.mat], bx = b ? b.x : 0;
    audio.fx(e.type, e, bx / 6);
    const from = e.item && V(beltX(e.item.x), 0.05, 0), o = e.item && M.item(e.item.kind);
    if (o) o.position.copy(from);
    if (e.type === 'sort') {
      const j = b.items.length, target = drop(b, e.item.kind, j); target.visible = false; scene.add(o);
      send({ o, a: from, b: b.g.position.clone().addScaledVector(slot(j, s.bins[e.mat].cap), b.size), h: 1.5, d: 0.24, spin: 7, end: () => { target.visible = true; b.hop = 1; burst(V(bx, FLOOR + BH * b.size, BZ), ['#ffffff', M.MATS[b.m].c], 5, 0.5, 2); if (e.full) audio.fx('full', e, bx / 6); } });
      if (e.combo >= 5 && e.combo % 5 === 0) { note(V(0, 2.6, 0), `${e.combo}er-Serie!`, 'big'); vibrate(20); }
    } else if (e.type === 'press') {
      for (const f of fly) if (f.o.parent === scene && !f.cube && Math.abs(f.b.x - bx) < 0.6 && f.b.y < -1) f.p = 1;
      const q = M.cube(e.mat), g = spot();
      const at = b.g.position.clone().add(V(0, 0.8, 0.1));
      setTimeout(() => { shake = calm ? 0 : 1; vibrate(45); burst(V(bx, FLOOR + 1.3, BZ + 0.7), [M.MATS[e.mat].c, '#ffffff', M.MATS[e.mat].c], 34, 1.1, 5); }, 150);
      send({ o: q, cube: 1, a: at, b: V(g.p[0], GY + 0.5, g.p[1]), h: 6, d: 0.95, wait: 0.42, spin: 8, start: () => scene.add(q), end: () => burst(V(g.p[0], GY + 0.6, g.p[1]), ['#ffe14d', '#ffffff'], 14, 0.7, 3) });
      note(V(bx, -1.2, BZ), `+${e.cap * 10}`, 'gold');
    } else if (e.type === 'wrong') {
      scene.add(o); const k = KINDS[e.item.kind];
      send({ o, a: from, b: V(bx, FLOOR + BH * b.size + 0.1, BZ), h: 1.5, d: 0.22, spin: 7, end: () => { shake = calm ? 0 : 0.6; scene.add(o); send({ o, a: V(bx, FLOOR + BH * b.size + 0.1, BZ), b: V(bx + 1.5, FLOOR - 3, 8), h: 3, d: 0.6, spin: 14 }); } });
      note(V(bx, -0.9, BZ), k === 'hazard' ? 'Batterie!' : k === 'combo' ? 'Erst trennen!' : 'Falsche Tonne!', 'bad'); vibrate(90); hurt();
    } else if (e.type === 'spill') {
      scene.add(o); send({ o, a: from, b: V(BELT + 1.6, FLOOR, 2.5), h: 0.6, d: 0.45, spin: 9 });
      note(V(BELT - 1, 1.6, 0), 'Verpasst!', 'bad'); vibrate(90); hurt();
    } else if (e.type === 'hazard') {
      scene.add(o); send({ o, a: from, b: V(from.x * 0.4, 9, -3), h: 1, d: 0.5, spin: 12 });
      burst(from.clone().add(V(0, 0.6, 0)), ['#ffe14d', '#ff7a12'], 16, 0.8); note(from.clone().add(V(0, 1.6, 0)), 'Gesichert!', 'gold');
    } else if (e.type === 'cash') {
      scene.add(o); send({ o, a: from, b: V(4, 9, -2), h: 1, d: 0.55, spin: 10 });
      burst(from.clone().add(V(0, 0.7, 0)), ['#ffd02e', '#ffbf1f'], 18, 0.8, 5); note(from.clone().add(V(0, 1.6, 0)), `+${Logic.CASH} Münzen`, 'gold');
    } else if (e.type === 'split') {
      burst(from.clone().add(V(0, 0.8, 0)), ['#ffffff', '#dfe8ef'], 14, 0.8); note(from.clone().add(V(0, 1.6, 0)), 'Getrennt!', 'gold');
    } else if (e.type === 'won') {
      if (zone === 1) Logic.collect(save, built, Date.now()); // neue Anlagen zählen erst ab jetzt
      save.stars[cur] = Math.max(save.stars[cur] || 0, Logic.stars(s)); save.coins += Logic.coins(s); store();
      endIn = calm ? 1 : 2.5; const nb = cleared();
      if (nb > built) { built = nb; const g = gifts[built - 1]; g.drop = 0; g.wait = calm ? 0 : 0.8; paintWorld(); }
      audio.mood(0);
    } else if (e.type === 'lost') { save.coins += Logic.coins(s); store(); endIn = 1.1; audio.mood(0); }
  }
}
function hurt() { $('hurt').classList.remove('on'); void $('hurt').offsetWidth; $('hurt').classList.add('on'); }

// ---- Welt je nach Fortschritt ----
function paintWorld() {
  syncTrucks();
  gifts.forEach((g, i) => { g.o.visible = i < built; if (g.h) g.h.userData.gone = i < built; });
}
function tintWorld(p) {
  const y = zone === 1, top = mix(y ? '#74808c' : '#c98a4b', y ? '#2f8df0' : '#1f9fe8', p), low = mix(y ? '#cfcabb' : '#f6d9a0', y ? '#ffeccb' : '#d3f3ff', p), g = skyCv.getContext('2d'), gr = g.createLinearGradient(0, 0, 0, 256);
  gr.addColorStop(0, `#${top.getHexString()}`); gr.addColorStop(0.25, `#${top.getHexString()}`); gr.addColorStop(0.49, `#${low.getHexString()}`); g.fillStyle = gr; g.fillRect(0, 0, 4, 256); skyTex.needsUpdate = true;
  scene.fog.color.copy(low); ground.material.color.copy(mix(y ? '#8d8478' : '#a9794f', y ? '#a9cf8a' : '#58c957', p));
  hills.forEach((h, i) => h.material.color.copy(mix(y ? (i % 2 ? '#8b8a86' : '#9d9a92') : i % 2 ? '#b98a5c' : '#c79868', i % 2 ? '#4fbf63' : '#7ad873', p)));
  clouds.forEach((c) => c.material.color.copy(mix(y ? '#a9aaa8' : '#e6b98a', '#ffffff', p)));
  green.scale.set(1, Math.max(0.001, Math.min(1, p * 1.5)), 1); green.visible = p > 0.04;
  people.forEach((m, i) => { m.visible = p > 0.22 + i * 0.18; });
  people.forEach((m) => { if (y) m.visible = false; });
  sun.color.copy(mix('#ffd9a3', '#fff4e0', p));
}

// ---- Kamera ----
const look = V(0, 0, 0), base = { p: V(0, 0, 0), l: V(0, 0, 0) }, park = { p: V(0, 0, 0), l: V(0, 0, 0) };
function resize() {
  const w = innerWidth, h = innerHeight; if (!w || !h) return;
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, quality)); renderer.setSize(w, h, false);
  camera.aspect = w / h; camera.updateProjectionMatrix();
  const p0 = camera.position.clone(), q0 = camera.quaternion.clone();
  // Spielfeld so einpassen, dass vier Tonnen in die Breite und bis unten passen
  const half = Math.tan(camera.fov * Math.PI / 360), a = Math.min(camera.aspect, 0.64), pitch = 0.45;
  const dir = V(0, Math.sin(pitch), Math.cos(pitch)), c = V(0, FLOOR + 1.4, BZ + 0.7);
  let lo = 0, d = 4.3 / (half * a);
  for (let k = 0; k < 5; k++) {
   lo = -4; let hi = 14;
   for (let i = 0; i < 20; i++) { // Bildmitte so weit anheben, bis die Tonnen am unteren Rand sitzen
    const m = (lo + hi) / 2; camera.position.copy(c).addScaledVector(dir, d).add(V(0, m, 0)); camera.lookAt(c.x, c.y + m, c.z); camera.updateMatrixWorld();
    ndc.set(0, FLOOR - 0.15, BZ + 0.8).project(camera); if (ndc.y > -0.96) lo = m; else hi = m;
   }
   // Abstand anpassen, bis Tonnen und Band die Breite füllen
   const w = Math.max(ndc.set(4.32, FLOOR + 1, BZ + 0.7).project(camera).x, ndc.set(4.75, 0, 0.8).project(camera).x);
   d *= w * camera.aspect / a / 0.98;
  }
  base.p.copy(camera.position); base.l.set(c.x, c.y + lo, c.z);
  const pd = Math.max(1, 0.5 / a);
  if (mode !== 'play' && mode !== 'pause') { camera.position.copy(p0); camera.quaternion.copy(q0); }
  park.p.set(0, 7.5, 11 * pd); park.l.set(0, -3.4, -9);
}
let quality = 2, camK = 1;
const wantP = V(0, 0, 0), wantL = V(0, 0, 0);
function moveCamera(dt) {
  if (['menu', 'shop', 'intro'].includes(mode)) { wantP.copy(park.p); wantL.copy(park.l); if (!calm) wantP.x += Math.sin(t * 0.25) * 2.2; }
  else if ((mode === 'end' || endIn > 0) && s?.status === 'won' && lastOf()) {
    // Finale: der ganze Park im Bild
    wantP.set(calm ? 0 : Math.sin(t * 0.4) * 3, 10, 14); wantL.set(0, -3.5, -12);
  } else if ((mode === 'end' || endIn > 0) && s?.status === 'won') {
    const g = spot(), y = GY + (g.y || 0); wantP.set(g.p[0] * 0.55 + (calm ? 0 : Math.sin(t * 0.4) * 1.2), y + 6, g.p[1] + 15.5); wantL.set(g.p[0] * 0.9, y - 2.2, g.p[1]);
  } else { wantP.copy(base.p); wantL.copy(base.l); }
  const k = calm ? 1 : 1 - Math.exp(-dt * 3.6);
  camera.position.sub(shakeOff).lerp(wantP, k); look.lerp(wantL, k);
  shake *= Math.exp(-dt * 8); shakeOff.set((Math.random() - 0.5) * shake * 0.5, (Math.random() - 0.5) * shake * 0.7, 0);
  camera.position.add(shakeOff); camera.lookAt(look);
}
const shakeOff = V(0, 0, 0);

// ---- Ablauf ----
function updateBits(dt) {
  bits.visible = bit.some((b) => b.life > 0);
  bit.forEach((b, i) => {
    if (b.life <= 0) return;
    b.life -= dt; b.v.y -= 13 * dt; b.p.addScaledVector(b.v, dt); D.position.copy(b.p); D.rotation.set(b.r.x + t * 7, b.r.y + t * 5, b.r.z); D.scale.setScalar(b.life > 0 ? b.s * Math.min(1, b.life * 3) : 0); D.updateMatrix(); bits.setMatrixAt(i, D.matrix);
  });
  if (bits.visible) bits.instanceMatrix.needsUpdate = true;
}
function update(dt) {
  if (mode === 'pause') { syncBelt(); return; }
  t += dt;
  if (mode === 'site') { updateBits(dt); site.update(dt, t); moveSite(dt); placeTags(); return; }
  if (mode === 'play') {
    if (hold > 0) hold -= dt; else Logic.step(s, dt);
    if (hold <= 0 && s.status === 'play') {
      const v = dt * s.speed / LEVELS[cur].travel * (BELT * 2 - 0.25); beltTex.offset.x -= v * 17 / (BELT * 2 + 0.2); for (const r of rollers) r.rotation.y -= v * 4;
      audio.mood(s.queue.length < s.size * 0.4 ? 2 : 1, s.speed);
      if (!turbo && s.queue.length <= s.size / 2) { turbo = true; note(V(0, 2.8, 0), 'Schneller!', 'big'); audio.fx('turbo'); }
    }
    handle(); hud();
    if (endIn > 0 && (endIn -= dt) <= 0) finish();
  }
  syncBelt();
  for (const b of Object.values(bins)) {
    const st = s?.bins[b.m] || { count: 0, press: 0, cap: LEVELS[cur].cap + save.up[b.m] }, cap = st.cap, full = st.count >= cap;
    label(b, st.count, cap);
    const k = st.press > 0 ? 1 - st.press / PRESS_TIME : 0, r = st.press > 0 ? (k < 0.22 ? (k / 0.22) ** 3 : k < 0.45 ? 1 : 1 - ((k - 0.45) / 0.55) ** 2) : 0;
    b.ram.visible = r > 0.001; b.ram.position.y = lerp(BH + 1.4, 1.12, r);
    if (st.press > 0) { const top = b.ram.position.y; for (const o of b.items) { const q = Math.max(0.1, Math.min(1, (top - 0.2) / BH)); o.scale.set(0.8 * (1.3 - q * 0.3), 0.8 * q, 0.8 * (1.3 - q * 0.3)); o.position.y = Math.min(o.position.y, Math.max(0.2, top - 0.3)); } if (k > 0.5) { for (const o of b.items) b.g.remove(o); b.items = []; } }
    b.glow.emissiveIntensity = full ? 0.45 + Math.sin(t * 12) * 0.35 : 0;
    b.hop = Math.max(0, b.hop - dt * 5); const w = calm ? 0 : b.hop;
    b.g.scale.set(1 + w * 0.05, 1 - w * 0.06 + (full && !calm ? Math.sin(t * 12) * 0.012 : 0), 1 + w * 0.05).multiplyScalar(b.size);
    b.g.scale.y *= 1 + save.up[b.m] * 0.06; // ausgebaute Tonnen sind sichtbar höher
    b.g.rotation.z = full && !calm ? Math.sin(t * 34) * 0.012 : 0;
  }
  for (const f of [...fly]) {
    if (f.wait > 0) { f.wait -= dt; if (f.wait <= 0) f.start?.(); continue; }
    f.p = Math.min(1, f.p + dt / f.d); const q = f.p;
    f.o.position.lerpVectors(f.a, f.b, q); f.o.position.y += Math.sin(q * Math.PI) * f.h;
    f.o.rotation.x += dt * f.spin * 0.6; f.o.rotation.z += dt * f.spin * 0.5;
    if (f.cube) f.o.scale.setScalar(1.25 - Math.abs(q - 0.15) * 0.5);
    if (q >= 1) { scene.remove(f.o); fly.splice(fly.indexOf(f), 1); f.end?.(); }
  }
  updateBits(dt);

  // Park
  world = calm ? built / 10 : lerp(world, built / 10, Math.min(1, dt * 1.6));
  if (Math.abs(world - tinted) > 0.004) { tinted = world; tintWorld(world); }
  gifts.forEach((g, i) => {
    if (g.h) { const k = g.h.userData.gone ? Math.max(0, (g.h.userData.k ?? 1) - dt * 1.6) : 1; g.h.userData.k = k; g.h.visible = k > 0.01; g.h.position.y = GY - (1 - k) * 1.6; }
    if (g.wait > 0) { g.wait -= dt; g.o.visible = false; if (g.wait <= 0) g.o.visible = true; else return; }
    if (g.drop < 1) {
      const was = g.drop; g.drop = Math.min(1, g.drop + dt * 1.3); const q = g.drop;
      const fall = q < 0.45 ? 1 - (q / 0.45) ** 2 : 0, wob = q < 0.45 ? 0 : Math.sin((q - 0.45) * 22) * (1 - q) * 0.45;
      g.o.position.y = g.y + fall * 9; g.o.scale.set(g.s * (1 + wob), g.s * (1 - wob), g.s * (1 + wob));
      if (was < 0.45 && q >= 0.45) { audio.fx('land'); shake = calm ? 0 : 0.7; const p = V(g.o.position.x, g.y + 1.5, g.o.position.z + 1); burst(p, ['#ffd02e', '#ff3f7a', '#2f86ea', '#23b567', '#ffffff'], 90, 1.5, 8); }
    } else { g.o.position.y = g.y + (g.o.userData.float && !calm ? Math.sin(t * 0.9) * 0.35 : 0); g.o.scale.setScalar(g.s); }
    if (g.o.userData.spin && !calm) g.o.userData.spin.rotation.z -= dt * 1.4;
  });
  if (!calm) clouds.forEach((c, i) => { c.position.x += dt * (0.25 + i * 0.08); if (c.position.x > 32) c.position.x = -32; });
  trucks.forEach((m, i) => { const w = 34, x = ((t * 2.6 + i * w / trucks.length) % w) - w / 2; m.position.set(x, GY + (calm ? 0 : Math.abs(Math.sin(t * 9 + i)) * 0.03), -5.1); });
  { // Dampf aus den Schornsteinen fertiger Anlagen
    const src = zone === 1 && !calm ? M.ZONES[1].filter((g, i) => g.smoke && i < built) : [];
    smoke.forEach((m, i) => { const g = src[i % (src.length || 1)]; m.visible = !!g; if (!g) return; const q = (t * 0.28 + i * 0.137) % 1; m.position.set(g.p[0] + g.smoke[0] * g.s + q * 0.9, GY + g.smoke[1] * g.s + q * 2.4, g.p[1] + g.smoke[2] * g.s); m.scale.setScalar(0.5 + q * 1.5); m.material.opacity = 0.65 * (1 - q); });
  }
  people.forEach((m, i) => { const w = t * (0.22 + i * 0.05) + i * 2, x = Math.sin(w) * 5.5; m.position.set(x, GY + (calm ? 0 : Math.abs(Math.sin(t * 6 + i)) * 0.1), -13.6 - i * 0.5 + Math.sin(w * 2) * 0.3); m.rotation.y = Math.cos(w) > 0 ? 1.57 : -1.57; });
  moveCamera(dt);
}

let last = 0, slow = 0, frames = 0;
function frame(now) {
  requestAnimationFrame(frame);
  const raw = (now - last) / 1000 || 0; last = now;
  update(Math.min(0.05, raw)); renderer.render(mode === 'site' ? site.scene : scene, camera);
  // Schwächere Handys: Auflösung und danach Schatten herunternehmen
  frames++; if (raw < 0.5 && raw > 1 / 26) slow++; // 30 Bilder/s im Stromsparmodus sind in Ordnung
  if (frames >= 90) { if (slow > 55 && quality > 1) { quality = quality > 1.5 ? 1.5 : 1; resize(); } else if (slow > 55 && sun.castShadow) { sun.castShadow = false; if (site) site.sun.castShadow = false; } frames = slow = 0; }
}

let hudKey = '';
function hud() {
  const key = [cur, s.lives, s.score, s.done, s.combo].join(); if (key === hudKey) return; hudKey = key;
  $('level').textContent = levelName(cur);
  $('lives').textContent = '♥'.repeat(s.lives) + '♡'.repeat(Logic.LIVES - s.lives); $('lives').setAttribute('aria-label', `${s.lives} Leben`);
  $('score').textContent = s.score; $('bar').firstElementChild.style.width = `${100 * s.done / s.total}%`;
  const x = Math.min(5, 1 + Math.floor(s.combo / 5)); $('combo').textContent = x > 1 ? `×${x}` : ''; $('combo').hidden = x < 2;
}
function show(title, text, go, { stars = -1, levels = false, menu = false, shop = false, offer = false } = {}) {
  shownAt = performance.now(); $('hud').hidden = $('bar').hidden = true; $('card').hidden = false; $('card').scrollTop = 0;
  $('card').style.animation = 'none'; void $('card').offsetWidth; $('card').style.animation = '';
  $('title').textContent = title; $('text').textContent = text; $('text').hidden = !text; $('go').textContent = go; $('stars').hidden = stars < 0;
  if (stars >= 0) { $('stars').setAttribute('aria-label', `${stars} von 3 Sternen`); $('stars').innerHTML = [0, 1, 2].map((i) => `<b class="${i < stars ? 'on' : ''}">★</b>`).join(''); }
  $('menu').hidden = !menu; $('levels').hidden = !levels; $('shop').hidden = !shop; $('upgrade').hidden = !offer; $('upgrade').textContent = firmDone() ? 'Dein Gelände' : 'Betrieb'; $('sound').hidden = shop;
  $('coins').hidden = !(shop || offer); money();
  $('worlds').hidden = !levels; for (const b of $('worlds').children) { const z = +b.dataset.z; b.disabled = !unlocked(z); b.setAttribute('aria-pressed', z === zone); }
  $('worlds').lastElementChild.lastElementChild.textContent = unlocked(1) ? 'Recyclinghof' : 'nach Level 3';
  $('collect').hidden = true;
  if (levels) { const open = cleared(); $('levels').innerHTML = LEVELS.slice(0, 10).map((_, k) => [k + zone * 10, k]).map(([i, k]) => `<button data-i="${i}" ${k > open ? 'disabled' : ''} ${i === cur ? 'aria-current="true"' : ''} aria-label="${levelName(i)}, ${save.stars[i] || 0} Sterne">${k + 1}<small>${'★'.repeat(save.stars[i] || 0) || '·'}</small></button>`).join(''); }
}
const num = (n) => (n < 1e6 ? Math.floor(n).toLocaleString('de-DE') : `${(Math.floor(n / 1e4) / 100).toLocaleString('de-DE')} Mio.`);
const coinText = (n) => `${num(n)} ${n === 1 ? 'Münze' : 'Münzen'}`;
const firmDone = () => cleared(1);
function money() {
  const rate = Logic.income(save, firmDone()), got = Logic.pending(save, firmDone(), Date.now());
  $('coins').textContent = `${num(save.coins)} Münzen${rate ? ` · +${num(rate)} pro Minute` : ''}`;
  $('collect').hidden = !['menu', 'shop'].includes(mode) || got < 1; $('collect').textContent = `${coinText(got)} abholen`;
  if (mode === 'site') {
    $('cash').textContent = num(save.coins); $('rate').textContent = `+${num(rate)} pro Minute`;
    $('fetch').disabled = got < 1; $('fetch').textContent = got < 1 ? 'Noch nichts verdient' : `${coinText(got)} abholen`;
    for (const [key, e] of tags) e.classList.toggle('can', !!e.dataset.price && +e.dataset.price <= save.coins);
  }
}
setInterval(() => { if (['menu', 'shop', 'site'].includes(mode)) money(); }, 1000);
function openShop(focus) {
  mode = 'shop';
  const keep = $('card').scrollTop, done = firmDone();
  show('Dein Betrieb', done ? '' : 'Dein Gelände mit Hallen, LKW und Managern öffnet nach Level 2-1.', 'Fertig', { shop: true }); money();
  const row = (key, color, name, info, price, lock) => `<li><i style="background:${color}"></i><span>${name}<small>${info}</small></span><button data-m="${key}" ${lock || !price || save.coins < price ? 'disabled' : ''} aria-label="${name}: ${lock || (price ? `kaufen für ${price} Münzen` : 'fertig')}">${lock || (price ? `${num(price)} Münzen` : key.startsWith('manager') ? 'Eingestellt' : 'Voll')}</button></li>`;
  const firm = !done ? '' : `<li class="head">Anlagen</li>${Logic.PLANTS.map((p) => { const n = Logic.plantLevel(save, p, done); return row(`plant:${p.id}`, { paper: '#2f86ea', glass: '#23b567', metal: '#7d8da0', plastic: '#ffbf1f', solar: '#1c4fa8' }[p.id], p.name, n ? `Stufe ${n}, ${p.income * n} pro Minute` : `${p.income} pro Minute`, Logic.plantPrice(save, p), n ? '' : `Level 2-${p.level}`); }).join('')}
    <li class="head">LKW</li>${row('truck:', '#ff8f1c', `${Logic.trucks(save, done)} von 5 LKW`, 'Jeder weitere bringt 25 % mehr', Logic.TRUCKS[1 + save.trucks] || 0)}
    <li class="head">Manager</li>${Logic.MANAGERS.map((m) => row(`manager:${m.id}`, '#a35bff', m.name, m.job, save.managers[m.id] ? 0 : m.price, done < 2 ? 'Level 2-2' : '')).join('')}`;
  $('shop').innerHTML = firm + '<li class="head">Größere Tonnen</li>' + Object.entries(M.MATS).map(([m, c]) => {
    const n = save.up[m], price = Logic.PRICES[n];
    return `<li><i style="background:${c.c}"></i><span>${c.name}<small>${n ? `+${n} ${n > 1 ? 'Plätze' : 'Platz'}` : 'Standard'}</small></span><button data-m="bin:${m}" ${!price || save.coins < price ? 'disabled' : ''} aria-label="${c.name} ausbauen${price ? `, ${price} Münzen` : ', voll ausgebaut'}">${price ? `${num(price)} Münzen` : 'Voll'}</button></li>`;
  }).join('');
  if (focus) $('card').scrollTop = keep;
  if (focus) ($('shop').querySelector(`[data-m="${focus}"]:not(:disabled)`) || $('go')).focus({ preventScroll: true });
}

// ---- Gelände: eigene 3D-Szene zum Wischen und Bauen ----
let site = null, picked = '', fromSite = false;
const tags = new Map(), eye = { x: 0, z: -10, zoom: 1 };
const nearZ = -2, farZ = -44;
const clampEye = () => { eye.zoom = Math.max(0.5, Math.min(1.25, eye.zoom)); const mx = 9 * Math.max(0, 1.05 - eye.zoom) * 1.6; eye.x = Math.max(-mx, Math.min(mx, eye.x)); eye.z = Math.max(farZ, Math.min(nearZ, eye.z)); };
function openSite(id = '') {
  if (!site) { site = createSite(scene.environment, sun.castShadow); makeTags(); }
  clearFx(); s = null; mode = 'site'; fromSite = false; site.scene.add(bits); site.refresh(save);
  $('card').hidden = $('hud').hidden = $('bar').hidden = true; $('site').hidden = $('tags').hidden = false;
  Object.assign(eye, { x: 0, z: -10, zoom: 1 }); sitePose(); camera.position.copy(wantP); if (!calm) camera.position.add(V(0, 22, 14)); look.copy(wantL);
  pick(id);
}
function closeSite() { $('site').hidden = $('tags').hidden = true; scene.add(bits); for (const b of bit) b.life = 0; for (let i = 0; i < N; i++) bits.setMatrixAt(i, D0); bits.instanceMatrix.needsUpdate = true; camera.position.copy(park.p); look.copy(park.l); }
function sitePose() {
  const half = Math.tan(camera.fov * Math.PI / 360), d = Math.max(26, Math.min(50, 9.9 / (half * camera.aspect))) * eye.zoom;
  // Blickpunkt etwas tiefer setzen, weil unten die Leiste liegt
  wantL.set(eye.x, 0, eye.z + d * 0.14); wantP.set(eye.x, d * 0.78, eye.z + d * 0.14 + d * 0.63);
}
function moveSite(dt) {
  sitePose(); const k = calm ? 1 : 1 - Math.exp(-dt * (dragging ? 22 : 4.5));
  camera.position.lerp(wantP, k); look.lerp(wantL, k); camera.lookAt(look); camera.updateMatrixWorld();
}
function makeTags() {
  const make = (key) => { const e = document.createElement('button'); e.dataset.k = key; $('tags').append(e); tags.set(key, e); };
  for (const h of Logic.HALLS) make(h.id);
  Logic.LANDS.forEach((_, i) => { if (i) make(`land${i}`); });
}
function placeTags() {
  const w = innerWidth, h = innerHeight;
  for (const [key, e] of tags) {
    const [x, y] = screen(site.top(key)), on = !e.dataset.off && y > 60 && y < h - 40 && x > -60 && x < w + 60;
    e.style.visibility = on ? '' : 'hidden'; if (on) e.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -100%)`;
  }
}
const effect = (h, n) => h.income ? `+${num(h.income * n)} pro Minute` : h.boost ? `alles +${Math.round(h.boost * n * 100)} %` : `sammelt ${n} ${n === 1 ? 'Stunde' : 'Stunden'} länger`;
function pick(id) {
  picked = id; site.select(id);
  for (const h of Logic.HALLS) {
    const e = tags.get(h.id), n = save.halls[h.id], land = Logic.hallLand(h.id), price = Logic.hallPrice(save, h);
    e.dataset.off = land > save.land ? '1' : ''; e.dataset.price = price || ''; e.className = n ? 'built' : 'free'; e.setAttribute('aria-pressed', id === h.id);
    e.innerHTML = n ? `${h.name}<small>Stufe ${n}</small>` : `${h.name}<small>${num(price)}</small>`;
  }
  Logic.LANDS.forEach((price, i) => { if (!i) return; const e = tags.get(`land${i}`); e.dataset.off = i === save.land + 1 ? '' : '1'; e.dataset.price = price; e.className = 'land'; e.setAttribute('aria-pressed', id === `land${i}`); e.innerHTML = `Neues Land<small>${num(price)}</small>`; });
  const h = Logic.HALLS.find((q) => q.id === id), land = id.startsWith('land');
  let name = 'Dein Gelände', info = 'Wische zum Umsehen, tippe zum Bauen.', price = 0, act = '';
  if (h) {
    const n = save.halls[id]; name = h.name; price = Logic.hallPrice(save, h); act = n ? 'Ausbauen' : 'Bauen';
    info = !n ? `Neue Halle: ${effect(h, 1)}` : price ? `Stufe ${n}: ${effect(h, n)}. Danach: ${effect(h, n + 1)}` : `Voll ausgebaut: ${effect(h, n)}`;
  } else if (land) { name = 'Neues Land'; price = Logic.LANDS[1 + save.land] || 0; act = 'Kaufen'; info = 'Vier neue Bauplätze für größere Hallen.'; }
  $('plotname').textContent = name; $('plotinfo').textContent = info; $('build').hidden = !id;
  $('build').disabled = !price || price > save.coins;
  $('build').textContent = !price ? 'Voll ausgebaut' : price > save.coins ? `Dir fehlen ${num(price - save.coins)} Münzen` : `${act} für ${num(price)} Münzen`;
  money();
}
function choose(id) { audio.wake(); audio.fx('tap'); pick(id); if (!id) return; const p = site.spot(id); eye.z = p.z - 5; if (eye.zoom < 0.9) eye.x = p.x; clampEye(); }
$('tags').onclick = (e) => { const b = e.target.closest('button'); if (b && !moved) choose(b.dataset.k); };
$('build').onclick = () => {
  const id = picked, land = id.startsWith('land'); if (!Logic.buyBiz(save, firmDone(), land ? 'land' : 'hall', id, Date.now())) return pick(id);
  store(); audio.wake(); audio.fx('land'); vibrate(40);
  const p = site.spot(id).clone(); site.refresh(save, id); burst(p.setY(1), ['#ffd02e', '#ff3f7a', '#2f86ea', '#23b567', '#e9dcc3'], 110, land ? 3 : 2, 9);
  pick(land ? '' : id);
};
$('fetch').onclick = () => { const got = Logic.collect(save, firmDone(), Date.now()); if (!got) return; store(); audio.wake(); audio.fx('cash'); vibrate(20); burst(V(eye.x, 3, eye.z), ['#ffd02e', '#ffbf1f', '#fff1b0'], 90, 2.4, 10); pick(picked); };
$('leave').onclick = () => { audio.wake(); audio.fx('tap'); closeSite(); toMenu(); };
$('team').onclick = () => { audio.wake(); audio.fx('tap'); closeSite(); fromSite = true; openShop(); };
// Wischen, mit zwei Fingern oder Mausrad zoomen
const fingers = new Map(); let moved = false, dragging = false, spread = 0;
const plane = new THREE.Plane(V(0, 1, 0), 0), ray = new THREE.Raycaster();
for (const el of [$('view'), $('tags')]) el.addEventListener('pointerdown', (e) => { if (mode !== 'site') return; if (!fingers.size) moved = false; fingers.set(e.pointerId, [e.clientX, e.clientY, e.clientX, e.clientY]); spread = 0; });
addEventListener('pointermove', (e) => {
  const f = fingers.get(e.pointerId); if (!f || mode !== 'site') return;
  const dx = e.clientX - f[0], dy = e.clientY - f[1]; f[0] = e.clientX; f[1] = e.clientY;
  if (Math.hypot(f[0] - f[2], f[1] - f[3]) > 9) moved = dragging = true;
  const per = 2 * Math.tan(camera.fov * Math.PI / 360) * wantP.distanceTo(wantL) / innerHeight;
  if (fingers.size > 1) { const [a, b] = [...fingers.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (spread && d > 10) eye.zoom *= spread / d; spread = d; moved = true; }
  if (moved) { eye.x -= dx * per / fingers.size; eye.z -= dy * per * 1.28 / fingers.size; clampEye(); }
});
const lift = (e) => {
  const f = fingers.get(e.pointerId); fingers.delete(e.pointerId); spread = 0; if (!fingers.size) dragging = false;
  if (!f || moved || mode !== 'site' || e.type !== 'pointerup' || e.target !== $('view')) return;
  const r = $('view').getBoundingClientRect(); ray.setFromCamera({ x: (e.clientX - r.left) / r.width * 2 - 1, y: 1 - (e.clientY - r.top) / r.height * 2 }, camera);
  const p = ray.ray.intersectPlane(plane, V(0, 0, 0)); choose((p && site.at(p, save.land)) || '');
};
addEventListener('pointerup', lift); addEventListener('pointercancel', lift);
$('view').addEventListener('wheel', (e) => { if (mode !== 'site') return; e.preventDefault(); if (e.ctrlKey) eye.zoom *= 1 + e.deltaY * 0.01; else eye.z += e.deltaY * 0.03; clampEye(); }, { passive: false });

function clearFx() { for (const f of fly) scene.remove(f.o); fly = []; endIn = hold = 0; $('notes').textContent = ''; for (const g of gifts) { g.drop = 1; g.wait = 0; } paintWorld(); }
function toMenu() {
  mode = 'menu'; s = null; built = cleared(); cur = zone * 10 + Math.min(built, 9); clearFx(); setBins(); audio.mood(0);
  show('Recycling-Chaos', save.stars.length ? '' : 'Sortieren, zerquetschen, Park bauen.', `${levelName(cur)} spielen`, { levels: true, offer: true });
}
function intro(i) { cur = i; mode = 'intro'; s = null; built = cleared(); clearFx(); setBins(); audio.mood(0); show(`${levelName(i)}: ${LEVELS[i].gift}`, LEVELS[i].tip, 'Los', { menu: true }); }
function start() { clearFx(); setBins(); hudKey = ''; turbo = false; s = Logic.createGame(cur, Math.random, save.up, save.managers); hold = calm ? 0 : 0.7; resume(); }
function resume() { mode = 'play'; $('card').hidden = true; $('hud').hidden = $('bar').hidden = false; hud(); audio.wake(); }
function pause() { if (mode !== 'play' || s.status !== 'play') return; mode = 'pause'; audio.mood(0); show('Pause', LEVELS[cur].tip, 'Weiter', { menu: true }); }
const perk = (lv) => { const p = zone === 1 && Logic.PLANTS.find((q) => q.name === lv.gift); return p ? `Verdient ${p.income} Münzen pro Minute.` : lv.perk; };
function finish() {
  const lv = LEVELS[cur], n = Logic.stars(s), end = lastOf(); mode = 'end';
  if (!n) return show('Zu viel Chaos!', `Du hast ${s.done} von ${s.total} Teilen geschafft und ${Logic.coins(s)} Münzen verdient. Gleich noch mal?`, 'Noch mal', { menu: true, offer: true });
  show(end ? (zone ? 'Dein Hof ist fertig!' : 'Der Park ist fertig!') : `Gebaut: ${lv.gift}`, `Hergestellt aus ${lv.from}. ${s.score} Punkte, +${Logic.coins(s)} Münzen.${perk(lv) ? ` ${perk(lv)}` : ''}`, end ? (zone ? 'Zum Hof' : 'Zum Park') : 'Weiter', { stars: n, menu: !end, offer: true });
}

// ---- Eingabe ----
// Wer noch auf die Tonnen tippt, soll nicht aus Versehen die Karte wegdrücken
$('card').addEventListener('click', (e) => { if (['end', 'pause'].includes(mode) && performance.now() - shownAt < 450) e.stopPropagation(); }, true);
$('go').onclick = () => {
  audio.wake(); audio.fx('tap');
  if (mode === 'menu') intro(cur); else if (mode === 'shop') { if (fromSite) openSite(); else toMenu(); } else if (mode === 'intro') start();
  else if (mode === 'pause') { resume(); hold = 1; note(V(0, 2.4, 0), 'Bereit?', 'big'); }
  else if (mode === 'end') { if (s.status === 'lost') start(); else if (lastOf()) toMenu(); else intro(cur + 1); }
};
$('worlds').onclick = (e) => { const b = e.target.closest('button'); if (!b || b.disabled || +b.dataset.z === zone) return; audio.wake(); audio.fx('tap'); enterZone(+b.dataset.z); store(); toMenu(); };
$('collect').onclick = () => { if (Logic.collect(save, firmDone(), Date.now())) { store(); audio.wake(); audio.fx('cash'); burst(V(0, 2, -4), ['#ffd02e', '#ffbf1f', '#ffffff'], 50, 1.4, 8); } if (mode === 'shop') openShop('x'); else money(); };
$('upgrade').onclick = () => { audio.wake(); audio.fx('tap'); if (firmDone()) return openSite(); clearFx(); s = null; setBins(); fromSite = false; openShop(); };
$('shop').onclick = (e) => { const m = e.target.closest('button')?.dataset.m; if (!m) return; const [type, id] = m.split(':');
  if (type === 'bin' ? Logic.buy(save, id) : Logic.buyBiz(save, firmDone(), type, id, Date.now())) { store(); syncTrucks(); audio.wake(); audio.fx('land'); openShop(m); } };
$('menu').onclick = toMenu; $('pause').onclick = pause;
$('levels').onclick = (e) => { const b = e.target.closest('button'); if (b && !b.disabled) { audio.wake(); audio.fx('tap'); intro(+b.dataset.i); } };
const soundLabel = () => { $('sound').textContent = save.sound ? 'Ton an' : 'Ton aus'; $('sound').setAttribute('aria-pressed', save.sound); };
$('sound').onclick = () => { save.sound = !save.sound; store(); soundLabel(); audio.enable(save.sound); audio.wake(); audio.fx('tap'); };
$('view').addEventListener('pointerdown', (e) => {
  if (mode !== 'play') return; e.preventDefault(); audio.wake();
  const r = $('view').getBoundingClientRect(), x = e.clientX - r.left, y = e.clientY - r.top;
  const near = s.belt.filter(special).map((i) => { const [a, b] = screen(V(beltX(i.x), 0.5, 0)); return [Math.hypot(a - x, b - y), i]; }).sort((a, b) => a[0] - b[0])[0];
  if (near && near[0] < 48) Logic.tapItem(s, near[1].id);
  else if (y > screen(V(0, -0.9, 0.9))[1]) {
    const b = Object.values(bins).map((q) => [Math.abs(screen(V(q.x, FLOOR + 1.3, BZ))[0] - x), q.m]).sort((a, c) => a[0] - c[0])[0]; Logic.tapBin(s, b[1]);
  }
  handle();
});
addEventListener('keydown', (e) => {
  if (mode === 'site' && e.key === 'Escape') $('leave').click();
  if (e.repeat || mode !== 'play') return; const m = LEVELS[cur].mats[+e.key - 1];
  if (m) Logic.tapBin(s, m);
  else if (e.key === ' ') { e.preventDefault(); const it = s.belt.filter(special).sort((a, b) => b.x - a.x)[0]; if (it) Logic.tapItem(s, it.id); }
  else if (e.key === 'Escape') pause();
  handle();
});
document.addEventListener('visibilitychange', () => { if (document.hidden) { pause(); audio.sleep(); } else audio.wake(); });
addEventListener('blur', pause); addEventListener('resize', resize);
let fontsReady = false; document.fonts?.load('400 40px "Lilita One"').then(() => { fontsReady = true; }).catch(() => {});

// Beim Neuladen durch eine neue Version geht das laufende Level nicht verloren
function boot(d) {
  if (d?.save) save = tidy(d.save); soundLabel(); audio.enable(save.sound);
  if (d?.s && LEVELS[d.cur]) save.zone = d.cur >= 10 ? 1 : 0;
  enterZone(unlocked(save.zone) ? save.zone : 0); resize(); $('load').remove();
  if (d?.s && LEVELS[d.cur] && d.s.status === 'play' && d.s.auto && Object.values(d.s.bins).every((b) => b.cap)) {
    cur = d.cur; built = cleared(); clearFx(); setBins(); s = { ...d.s, events: [] };
    const KIND = { plastic: 'bottle', metal: 'can', paper: 'news', glass: 'wine' };
    for (const m in s.bins) for (let j = 0; j < s.bins[m].count; j++) drop(bins[m], KIND[m], j);
    mode = 'play'; pause();
  } else toMenu();
  world = built / 10; camera.position.copy(park.p); look.copy(park.l);
  requestAnimationFrame(frame);
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => ({ cur, s, save }));
window.__debug = { get s() { return s; }, screen, V, beltX, get bins() { return bins; }, get info() { return renderer.info.render; }, audio, FLOOR, BZ, update, get site() { return site; }, get mode() { return mode; }, eye };
if (hot?.ready) hot.ready(boot); else boot(hot?.data);
