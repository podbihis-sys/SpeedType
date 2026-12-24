// Überträgt alle 3D-Modelle der Browser-Fassung in eine Datei für Godot: node tools/export_models.cjs
// Jeder Punkt speichert statt einer Farbe nur eine Farbnummer. So kann Godot die Farben je Welt tauschen.
const { chromium } = require('playwright'); const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../recycling-chaos'), out = path.join(__dirname, 'raw'); fs.mkdirSync(out, { recursive: true }); fs.writeFileSync(path.join(out, '.gdignore'), '');
const ty = { '.js': 'text/javascript', '.mjs': 'text/javascript', '.html': 'text/html', '.css': 'text/css' };
const srv = http.createServer((q, r) => fs.readFile(q.url.startsWith('/plants.mjs') ? path.join(__dirname, 'plants.mjs') : path.join(root, q.url === '/' ? 'index.html' : q.url.split('?')[0]), (e, d) => { r.writeHead(e ? 404 : 200, { 'content-type': ty[path.extname(q.url)] || 'text/html' }); r.end(d); })).listen(0);
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 300, height: 300 } });
  p.on('pageerror', (e) => console.log('FEHLER', e.message));
  await p.addInitScript(() => { globalThis.__rows = 10; localStorage.setItem('recycling-chaos', JSON.stringify({ v: 3, tour: true, name: 'A' })); });
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForSelector('#site:not([hidden])');
  const r = await p.evaluate(async () => {
    const THREE = await import('three'), { THEMES } = await import('./themes.js'), { createSite, arm } = await import('./site.js'), M = await import('./models.js'), C = await import('./city.js'), { makeDeco } = await import('./deco.js'), map = await import('./map.js'), J = await import('./jobs.js'), I = window.Idle;
    const pal = [], index = (hex) => { let i = pal.indexOf(hex); if (i < 0) i = pal.push(hex) - 1; return i; }, meshes = [], chunks = []; let size = 0; const col = new THREE.Color();
    const kindOf = (m) => (m.isMeshBasicMaterial ? 4 : m.transparent && m.opacity < 1 ? 3 : m.metalness > 0.4 ? 2 : m.emissiveIntensity > 1 && m.emissive.getHex() ? 4 : m.roughness < 0.5 ? 1 : 0);
    // Fasst ein Objekt zu einem Netz zusammen, bezogen auf root
    function grab(name, list, { skip = [], base = null, hidden = false } = {}) {
      const inv = new THREE.Matrix4(), keys = new Map(), P = [], ix = [], mat = new THREE.Matrix4(), nm = new THREE.Matrix3(), v = new THREE.Vector3(), n = new THREE.Vector3();
      const walk = (o) => {
        if (skip.includes(o) || (!hidden && !o.visible) || o.isInstancedMesh || o.isPoints || o.isLight) return;
        if (o.isMesh && !(o.material.map)) {
          mat.multiplyMatrices(inv, o.matrixWorld); nm.getNormalMatrix(mat); const g = o.geometry, pos = g.attributes.position, nor = g.attributes.normal, c = g.attributes.color, k = kindOf(o.material), one = c ? -1 : index('#' + o.material.color.getHexString()), cnt = g.index ? g.index.count : pos.count, flip = mat.determinant() < 0;
          for (let q = 0; q < cnt; q++) {
            const i0 = flip ? q - (q % 3) + [0, 2, 1][q % 3] : q, i = g.index ? g.index.getX(i0) : i0; v.fromBufferAttribute(pos, i).applyMatrix4(mat); n.fromBufferAttribute(nor, i).applyMatrix3(nm).normalize(); const ci = one >= 0 ? one : index('#' + col.setRGB(c.getX(i), c.getY(i), c.getZ(i)).getHexString());
            const key = [v.x, v.y, v.z].map((a) => Math.round(a * 2000)).join() + '|' + [n.x, n.y, n.z].map((a) => Math.round(a * 60)).join() + '|' + ci + k; let id = keys.get(key); if (id === undefined) { id = keys.size; keys.set(key, id); P.push(v.x, v.y, v.z, n.x, n.y, n.z, ci, k); } ix.push(id);
          }
        }
        o.children.forEach(walk);
      };
      list = [list].flat(); for (const o of list) { o.updateWorldMatrix(true, true); if (base) { base.updateWorldMatrix(true, false); inv.copy(base.matrixWorld).invert(); } else if (list.length === 1 && !o.userData.keep) inv.copy(o.matrixWorld).invert(); walk(o); }
      const vb = new Float32Array(P), ib = new Uint32Array(ix); meshes.push([name, keys.size, ix.length, size]); size += vb.byteLength + ib.byteLength; chunks.push(new Uint8Array(vb.buffer), new Uint8Array(ib.buffer));
    }
    const fresh = (o) => I.tidy({ v: 3, tour: true, name: 'A', open: 4, land: 2, ...o }, Date.now()), keepHalls = THEMES[0].halls;
    // ---- Hallen, je 5 Ausbaustufen, Wandfarbe als Platzhalter ----
    THEMES[0].halls = I.HALLS.map((_, i) => '#0100' + (16 + i).toString(16));
    const all = (n) => Object.fromEntries(I.HALLS.map((h) => [h.id, n]));
    let site = createSite(null, false, fresh({}));
    I.LOOKS.forEach((n, l) => { site.refresh(fresh({ halls: all(n) })); site.plots.forEach((b) => { grab(`hall_${b.id}_${l + 1}`, b.g, { skip: [...(b.id !== 'wash' ? b.g.children.slice(1) : []) /* Maschinen und Hof baut Godot selbst */, ...b.items, b.worker, ...b.bots, ...(['press', 'depot', 'bench', 'bike'].includes(b.id) ? b.g.children[1].children.slice(b.g.children[1].children[0]?.userData.shared || ['bike'].includes(b.id) ? 0 : 1) : [])] }); }); });
    const steam = Object.fromEntries(site.plots.filter((b) => b.steam.length).map((b) => [b.id, b.steam]));
    ['plastic', 'metal', 'paper', 'glass'].forEach((k, i) => grab(`bale_${i}`, M.cube(k))); grab('yard_bench', M.GIFTS[0].make()); grab('yard_bike', M.GIFTS[3].make());
    // ---- Neue Hallen, Maschinen und Teile ----
    const X = await import('./plants.mjs');
    for (const [k, [skin, parts]] of Object.entries(X.ITEMS)) grab(`x_${k}`, M.mesh(parts, skin));
    for (const [k, f] of Object.entries(X.HOUSES)) for (let l = 1; l <= 5; l++) grab(`h_${k}_${l}`, M.mesh(f(l), 'gloss'));
    for (const [k, [still, moves]] of Object.entries(X.MACHINES)) { grab(`m_${k}`, M.mesh(still, 'gloss')); for (const q in moves) grab(`m_${k}_${q}`, M.mesh(moves[q], 'gloss')); }
    for (const k in X.SHIFT) grab(`s_${k}`, M.mesh(X.SHIFT[k], 'gloss')); X.EXTRAS.forEach(([a, b], i) => { grab(`e_${i}`, M.mesh(a, 'gloss')); grab(`e_${i}_move`, M.mesh(b, 'gloss')); }); for (const k in X.HARBOR) grab(`p_${k}`, M.mesh(X.HARBOR[k], 'gloss')); for (const k in X.WORKS) grab(`w_${k}`, M.mesh(X.WORKS[k], 'gloss')); for (const k in X.LINES) grab(`line_${k}`, M.mesh(X.LINES[k], 'matte')); X.MARKS.forEach((f, i) => grab(`mark_${i}`, M.mesh(f(), 'gloss')));
    for (const k of ['battery', 'yogurt', 'cash', 'tin', 'lid', 'box']) grab(`item_${k}`, M.item(k));
    grab('empty', site.plots[0].empty, { hidden: true }); site.plots.slice(0, 4).forEach((b, i) => grab(`wild_${i}`, b.wild, { hidden: true }));
    // ---- Parkteile ----
    for (let i = 0; i < 10; i++) for (let s = 1; s <= 4; s++) { if (i === 2) continue; let o = makeDeco(i, s); if (i === 3) { const g = new THREE.Group(); if (s > 1) g.add(o.children[o.children.length - 1]); g.add(M.mesh(X.STAND, 'gloss')); o = g; } /* Fahrräder fahren im Park, hier steht nur der Ständer */ const spin = o.userData.spin; grab(`deco_${i}_${s}`, o, { skip: spin ? [spin] : [] }); if (spin) { grab(`spin_${s}`, spin); spin.updateWorldMatrix(true, false); (window.__sp ||= {})[s] = spin.getWorldPosition(new THREE.Vector3()).toArray(); } }
    for (let s = 1; s <= 4; s++) grab(`deco_2_${s}_0`, makeDeco(2, s));
    for (let w = 1; w < 5; w++) { const lv = [1, 5, 12, 25]; const q = createSite(null, false, fresh({ world: w })); for (let s = 1; s <= 4; s++) { const d = Array(10).fill(0); d[2] = lv[s - 1]; q.refresh(fresh({ world: w, deco: d })); const o = q.deco[2].list[0]; o.scale.setScalar(1); grab(`deco_2_${s}_${w}`, o); } }
    site.refresh(fresh({})); { const o = site.deco[0].list[0]; o.scale.setScalar(1); grab('crate', o); }
    // ---- Fahrzeuge, Leute, Kleinteile ----
    const seen = {}; for (const c of site.cars) if (c.o.isMesh && c.len === 2.1 && !c.o.userData.blue) grab(`car_${seen.c = (seen.c ?? -1) + 1}`, c.o); else if (c.len === 1.7) grab(`bike_${seen.b = (seen.b ?? -1) + 1}`, c.o);
    ['police', 'fireTruck', 'ambulance'].forEach((k) => { const o = C[k](); grab(k, o, { skip: o.userData.blue }); }); grab('thief', C.sedan('#2a2433', '#ff7a12'));
    ['#e9442c', '#2f86ea', '#23b567', '#ffbf1f', '#a35bff'].forEach((c, i) => grab(`truck_${i}`, M.truck(c)));
    site.walkers.forEach((o, i) => grab(`person_${i}`, o)); site.riders.forEach((o, i) => { o.scale.setScalar(1); grab(`rider_${i}`, o); });
    const folk = [...J.PEOPLE]; for (let k = 0; k < 90; k++) { const c = J.crew(k); if (!folk.some((q) => q[0] === c[0])) folk.push(c); } folk.forEach((q, i) => grab(`npc_${i}`, M.person(q[1], q[2])));
    grab('worker', M.person('#ff8f1c', '#e3a878')); { const a = arm(0), h = a.userData.arm; grab('arm_base', a, { skip: [h] }); grab('arm_top', h); }
    for (const k of ['bottle', 'can', 'news', 'wine', 'canister', 'cup', 'jar']) grab(`item_${k}`, M.item(k)); grab('coin_heap', M.heap(2));
    { const h = C.heli(), pl = C.plane(); grab('heli', h, { skip: [h.userData.rotor, ...h.userData.blue] }); grab('rotor', h.userData.rotor); grab('plane', pl); grab('flame_0', C.flame(0)); grab('flame_1', C.flame(1)); }
    // ---- Feste Kulisse je Welt ----
    for (let w = 0; w < 5; w++) {
      const T = THEMES[w], south = T.south; let mv = []; if (south) T.south = (e) => { const r = south(e); mv = (r.movers || []).map((m) => m.o); return r; };
      const s = createSite(null, false, fresh({ world: w })); T.south = south; const dyn = [...s.plots.flatMap((q) => [q.g, q.pad, q.empty, q.wild]), ...s.cars.map((c) => c.o), ...s.walkers, ...s.riders, ...s.scene.children.slice(s.scene.children.indexOf(s.riders.at(-1)) + 1).slice(0, 3), ...mv, ...s.waste], air = s.scene.children.filter((o) => o.userData.rotor || o.userData.write);
      s.scene.userData.keep = true; window.__homes = s.homes; const flat = (o) => o.isMesh && ['PlaneGeometry', 'ShapeGeometry'].includes(o.geometry.type); const grounds = s.scene.children.filter(flat);
      grab(`world_${w}`, s.scene, { skip: [...dyn, ...air, ...grounds] }); grounds.forEach((o) => { o.userData.keep = true; }); grab(`ground_${w}`, grounds.filter((o) => !dyn.includes(o) && o.visible)); mv.forEach((o, i) => { o.position.set(0, 0, 0); grab(`boat_${i}`, o); });
    }
    const net = map.createTraffic();
    let s = ''; const all2 = new Uint8Array(size); { let o = 0; for (const c of chunks) { all2.set(c, o); o += c.length; } } for (let i = 0; i < size; i += 32768) s += String.fromCharCode(...all2.subarray(i, i + 32768));
    const hex = (v) => (/^#/.test(v) ? v.toLowerCase() : v), themes = THEMES.map((T) => ({ park: T.park, sky: T.sky, pad: T.pad, wild: T.wild, ground: T.ground, grass: T.grass, swap: Object.fromEntries(Object.entries(T.swap).map((q) => q.map(hex))), halls: T === THEMES[0] ? null : T.halls }));
    return { bin: btoa(s), info: { meshes, palette: pal, themes, steam, spin: window.__sp, homes: window.__homes, folk: folk.map((q) => q[0]), names: I.HALLS.map((h) => h.id), spots: map.SPOTS, lights: net.edges.filter((e) => net.hasLight(e.b)).length } };
  });
  fs.writeFileSync(path.join(out, 'models.bin'), Buffer.from(r.bin, 'base64')); fs.writeFileSync(path.join(out, 'models.json'), JSON.stringify(r.info));
  console.log(r.info.meshes.length, 'Netze', r.info.palette.length, 'Farben', Math.round(r.bin.length * 0.75 / 1e6), 'MB', r.info.meshes.reduce((a, m) => a + m[1], 0), 'Punkte'); console.log(r.info.meshes.filter((m) => /^(hall_ship|deco_4|car_0|person_0|world|ground|rider_0|boat_0)/.test(m[0])).map((m) => m.slice(0, 3).join(':')).join(' ')); console.log(r.info.palette.join(' ')); console.log(JSON.stringify(r.info.steam), JSON.stringify(r.info.spin));
  await b.close(); srv.close();
})();
