// Hauptansicht des Idle-Spiels: Gelände, Schilder, Bau-Leiste, Menüs, Werbung und Shop (beides nur Testbetrieb)
import * as THREE from 'three';
import { createSite } from './site.js';

const I = window.Idle, L = window.Logic, $ = (id) => document.getElementById(id), V = (x, y, z) => new THREE.Vector3(x, y, z);
const fmt = I.fmt, HOUR = 3600e3;
const ROBOT = [300, 1e4, 1e6, 1e8, 1e10], HELP = [['press', 'Pia Press', 'Presst volle Tonnen für dich', 2e3], ['safety', 'Willi Wachsam', 'Kümmert sich um Batterien und Becher', 5e3]];
const BINS = [['plastic', 'Plastik', '#ffbf1f'], ['metal', 'Metall', '#a9bccd'], ['paper', 'Papier', '#2f86ea'], ['glass', 'Glas', '#23b567']];
const PACKS = [['Handvoll Münzen', '1,99 €', 2, 2e3], ['Geldsack', '4,99 €', 8, 1e4], ['Container voll', '9,99 €', 24, 5e4], ['LKW-Ladung', '19,99 €', 72, 2e5]];
const hexes = ['#ffd02e', '#ffbf1f', '#fff1b0'], party = ['#ffd02e', '#ff3f7a', '#2f86ea', '#23b567', '#ffffff'];

export function createTycoon({ save, store, audio, camera, scene, shadows, bits, note, screen, calm, vibrate, toShifts, isSite }) {
  const site = createSite(scene.environment, shadows), tags = new Map(), noted = {};
  const eye = { x: 0, z: -7, zoom: 1 }, wantP = V(0, 0, 0), wantL = V(0, 0, 0), look = V(0, 0, 0);
  let picked = '', amount = 1, sheetNow = '', clock = 0, saved = 0, away = 0, adTimer = 0, after = null;

  // ---- Kamera ----
  const clamp = () => { eye.zoom = Math.max(0.5, Math.min(1.25, eye.zoom)); const mx = 9 * Math.max(0, 1.05 - eye.zoom) * 1.6; eye.x = Math.max(-mx, Math.min(mx, eye.x)); eye.z = Math.max(-44, Math.min(20, eye.z)); };
  function pose() {
    const half = Math.tan(camera.fov * Math.PI / 360), d = Math.max(26, Math.min(50, 9.9 / (half * camera.aspect))) * eye.zoom;
    wantL.set(eye.x, 0, eye.z + d * 0.1); wantP.set(eye.x, d * 0.76, eye.z + d * 0.1 + d * 0.65);
  }
  function move(dt) { pose(); const k = calm ? 1 : 1 - Math.exp(-dt * (dragging ? 22 : 4.5)); camera.position.lerp(wantP, k); look.lerp(wantL, k); camera.lookAt(look); camera.updateMatrixWorld(); }
  function focus(id) { const p = site.spot(id); eye.z = p.z - 3; if (eye.zoom < 0.9) eye.x = p.x; clamp(); }

  // ---- Schilder ----
  const parts = (html) => { const e = document.createElement('button'); e.innerHTML = html; $('tags').append(e); return e; };
  for (const h of I.HALLS) { const e = parts('<b></b><span></span><i><u></u></i>'); e.dataset.k = h.id; tags.set(h.id, e); }
  I.DECO.forEach((_, i) => { const e = parts('<b></b><span></span>'); e.dataset.k = `deco${i}`; tags.set(`deco${i}`, e); });
  I.LANDS.forEach((_, i) => { if (i) { const e = parts('<span></span>'); e.dataset.k = `land${i}`; tags.set(`land${i}`, e); } });
  const put = (e, t) => { if (e.textContent !== t) e.textContent = t; };
  function writeTags() {
    for (const h of I.HALLS) {
      const e = tags.get(h.id), n = save.halls[h.id], wait = n && !save.auto[h.id] && !save.prog[h.id], cost = I.cost(h, n);
      e.dataset.off = I.landOf(h.id) > save.land ? '1' : '';
      const c = `${n ? 'built' : 'free'}${save.coins >= cost ? ' can' : ''}${wait ? ' tap' : ''}`; if (e.className !== c) e.className = c;
      put(e.children[0], n ? String(n) : '+'); put(e.children[1], n ? (wait ? 'Antippen!' : fmt(I.pay(save, h) * (I.boosted(save, Date.now()) ? 2 : 1))) : `${h.name}\n${fmt(cost)}`);
      e.setAttribute('aria-label', n ? `${h.name}, Stufe ${n}` : `${h.name} bauen für ${fmt(cost)}`);
    }
    I.DECO.forEach((d, i) => { const e = tags.get(`deco${i}`), n = save.deco[i], cost = I.price(save, 'deco', i), c = `${n ? 'park' : 'free'}${cost && save.coins >= cost ? ' can' : ''}`; if (e.className !== c) e.className = c; put(e.children[0], n ? String(n) : '+'); put(e.children[1], n ? d.name : `${d.name}\n${fmt(cost)}`); });
    I.LANDS.forEach((p, i) => { if (!i) return; const e = tags.get(`land${i}`); e.dataset.off = i === save.land + 1 ? '' : '1'; e.className = save.coins >= p ? 'free can' : 'free'; put(e.children[0], `Neues Land\n${fmt(p)}`); });
    for (const [k, e] of tags) e.setAttribute('aria-pressed', k === picked);
  }
  function placeTags() {
    const w = innerWidth, h = innerHeight;
    for (const [k, e] of tags) {
      const [x, y] = screen(site.top(k)), on = !e.dataset.off && y > 165 && y < h - 60 && x > -40 && x < w + 40;
      e.style.visibility = on ? '' : 'hidden'; if (!on) continue;
      e.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -100%)`;
      if (save.halls[k]) e.children[2].firstChild.style.transform = `scaleX(${(save.prog[k] || 0).toFixed(3)})`;
    }
  }

  // ---- Leiste zum Bauen ----
  function pick(id) { picked = id; site.select(id); $('plot').hidden = !id; writePanel(); writeTags(); }
  const many = (h) => (amount === 'max' ? I.most(h, save.halls[h.id], save.coins) : amount);
  function writePanel() {
    if (!picked) return;
    const h = I.at(picked), deco = picked.startsWith('deco'), i = +picked.slice(4), b = $('build');
    let name, lv = '', info, from = 0, to = 0, n = 0, price, act, auto = 0;
    if (h) {
      n = save.halls[h.id]; const k = n ? many(h) : 1; to = I.nextMile(n); from = I.MILES.filter((m) => m <= n).pop() || 0; name = h.name; lv = n ? `Stufe ${n}` : '';
      info = !n ? `Bringt ${fmt(h.pay * I.mult(save))} Münzen alle ${fmt2(h.time)} Sekunden.` : to ? `Ab Stufe ${to}: doppelter Verdienst${I.LOOKS.includes(to) ? ' und neues Aussehen' : ''}` : 'Alle Ziele erreicht';
      price = I.cost(h, n, k); act = n ? `Ausbauen +${k}` : 'Bauen'; auto = I.price(save, 'auto', h.id);
    } else if (deco) {
      const d = I.DECO[i]; n = save.deco[i]; to = I.DECO_LOOKS.find((m) => m > n) || 0; from = I.DECO_LOOKS.filter((m) => m <= n).pop() || 0; name = d.name; lv = n ? `Stufe ${n}` : '';
      info = !n ? 'Jede Stufe: +3 % auf den ganzen Verdienst.' : `Alles verdient +${n * 3} %. ${to ? `Neues Aussehen ab Stufe ${to}.` : 'Schönstes Aussehen erreicht.'}`; price = I.price(save, 'deco', i); act = n ? 'Verbessern' : 'Bauen';
    } else { name = 'Neues Land'; info = 'Vier neue Bauplätze für größere Hallen.'; price = I.price(save, 'land'); act = 'Kaufen'; }
    put($('plotname'), name); put($('plotlv'), lv); put($('plotinfo'), info);
    $('meter').hidden = !to || !n; $('meter').firstElementChild.style.width = to ? `${100 * (n - from) / (to - from)}%` : '0';
    b.disabled = !price || save.coins < price; put(b.children[0], price ? act : 'Voll ausgebaut'); put(b.children[1], price ? fmt(price) : '');
    $('many').hidden = !h || !n; put($('many'), amount === 'max' ? 'Max' : `×${amount}`);
    $('robot').hidden = !auto; $('robot').disabled = save.coins < auto; put($('robot').children[1], fmt(auto));
  }
  const fmt2 = (n) => n.toLocaleString('de-DE');
  function got(id, looks) {
    store(); audio.wake(); audio.fx(looks ? 'land' : 'tap'); vibrate(looks ? 40 : 10); site.refresh(save, id);
    const p = site.spot(id).clone(); if (!id.startsWith('land')) p.y = 1.5;
    bits.burst(p, looks ? party : hexes, looks ? 110 : 16, looks ? 2.2 : 1, looks ? 9 : 5);
    if (looks && !id.startsWith('land')) note(site.top(id).clone(), id.startsWith('deco') || save.halls[id] > 1 ? 'Neues Aussehen!' : 'Gebaut!', 'big');
    writePanel(); writeTags(); top();
  }
  $('build').onclick = () => {
    const h = I.at(picked), id = picked;
    if (h) { const n = save.halls[id], k = n ? many(h) : 1, m = I.nextMile(n); if (I.buy(save, 'hall', id, k)) { const now = save.halls[id], looks = I.look(now) > I.look(n); if (!looks && m && now >= m) note(site.top(id).clone(), 'Verdienst ×2!', 'big'); got(id, looks); } }
    else if (id.startsWith('deco')) { const i = +id.slice(4), a = I.decoLook(save.deco[i]); if (I.buy(save, 'deco', i)) got(id, I.decoLook(save.deco[i]) > a); }
    else if (I.buy(save, 'land')) { got(id, true); pick(''); }
  };
  $('many').onclick = () => { amount = amount === 1 ? 10 : amount === 10 ? 'max' : 1; audio.fx('tap'); writePanel(); };
  $('robot').onclick = () => { if (I.buy(save, 'auto', picked)) { got(picked, false); audio.fx('land'); note(site.top(picked).clone(), 'Läuft jetzt allein!', 'big'); } };
  $('shut').onclick = () => pick('');
  function choose(id) {
    audio.wake(); if (!id) return pick('');
    if (I.tap(save, id)) { audio.fx('hazard'); vibrate(10); } else audio.fx('tap');
    if (id !== picked) { const y = screen(site.top(id))[1]; if (y < 150 || y > innerHeight - 330) focus(id); pick(id); } else writeTags();
  }

  // ---- Kopfzeile, Aufgabe, Boost ----
  const left = (ms) => { const m = Math.ceil(ms / 60000); return m >= 60 ? `${Math.floor(m / 60)} Std. ${m % 60} Min.` : `${m} Min.`; };
  function top() {
    const now = Date.now(), on = I.boosted(save, now), q = I.quest(save), have = Math.min(q.need, q.have(save)), done = have >= q.need, r = I.rate(save) * (on ? 2 : 1);
    put($('cash'), fmt(save.coins)); put($('rate'), r >= 1 || !r ? `${fmt(r)} pro Sekunde` : `${fmt2(Math.round(r * 10) / 10)} pro Sekunde`);
    $('quest').classList.toggle('done', done); put($('questtext'), done ? `Geschafft! Hol dir ${fmt(I.reward(save))} Münzen` : q.text); put($('questnum'), done ? '' : q.need > 1 ? `${have}/${q.need}` : ''); $('questbar').style.transform = `scaleX(${have / q.need})`;
    put($('boosttime'), on ? left(save.boost - now) : 'Werbung'); $('boost').classList.toggle('on', on); $('boost').disabled = !I.canBoost(save, now);
    $('tabteam').classList.toggle('dot', I.HALLS.some((h) => { const p = I.price(save, 'auto', h.id); return p && p <= save.coins; }));
  }
  $('quest').onclick = () => {
    audio.wake(); const r = I.claim(save); if (r) { store(); audio.fx('cash'); vibrate(20); bits.burst(V(eye.x, 3, eye.z), hexes, 60, 2.2, 10); note(V(eye.x, 2, eye.z), `+${fmt(r)}`, 'big'); return top(); }
    const { go } = I.quest(save); audio.fx('tap'); if (go === 'shift') return toShifts(); if (go === 'team') return sheet('team'); const id = go === 'land' ? `land${save.land + 1}` : go; focus(id); pick(id);
  };
  $('boost').onclick = () => { audio.wake(); ad('Doppelter Verdienst für 2 Stunden', () => { I.boost(save, Date.now()); store(); audio.fx('turbo'); top(); }); };

  // ---- Fenster ----
  const row = (key, color, name, info, price, state) => `<li><i style="background:${color}"></i><span>${name}<small>${info}</small></span><button data-b="${key}" ${typeof price === 'number' ? `data-p="${price}"` : ''} ${price == null || (typeof price === 'number' && save.coins < price) ? 'disabled' : ''}>${price == null ? state : typeof price === 'number' ? fmt(price) : price}</button></li>`;
  const head = (t) => `<li class="head">${t}</li>`;
  const packSum = (p) => Math.max(p[3], I.rate(save) * p[2] * 3600);
  const freeSum = () => Math.max(100, I.rate(save) * 600), freeWait = () => save.free + HOUR / 2 - Date.now();
  const SHEETS = {
    team: () => ['Automaten', head('Hallen laufen allein') + I.HALLS.filter((h) => save.halls[h.id]).map((h) => row(`auto:${h.id}`, '#a35bff', h.name, save.auto[h.id] ? 'Läuft allein' : 'Muss angetippt werden', save.auto[h.id] ? null : I.price(save, 'auto', h.id), 'Läuft')).join('')
      + head('Betrieb') + row('truck:', '#ff8f1c', `${save.trucks + 1} von ${I.TRUCKS.length} LKW`, 'Jeder weitere: +25 % Verdienst', I.price(save, 'truck') || null, 'Voll') + row('night:', '#1c4fa8', 'Nachtschicht', '8 statt 2 Stunden Verdienst ohne dich', I.price(save, 'night') || null, 'Läuft')
      + head('Sonderschicht') + row('robot:', '#23b567', `Sortier-Automat${save.robot ? `, Stufe ${save.robot}` : ''}`, 'Sortiert den Müll selbst', ROBOT[save.robot] ?? null, 'Voll')
      + HELP.map(([id, n, t, p]) => row(`help:${id}`, '#ff4f86', n, t, save.managers[id] ? null : p, 'Dabei')).join('') + BINS.map(([m, n, c]) => row(`bin:${m}`, c, `Tonne ${n}`, save.up[m] ? `+${save.up[m]} Plätze` : 'Jede Stufe: ein Platz mehr', L.PRICES[save.up[m]] ?? null, 'Voll')).join('')],
    shop: () => ['Münz-Shop', '<li class="hint">Testbetrieb: Käufe sind hier kostenlos, es wird nichts abgebucht.</li>' + head('Gratis')
      + row('free:', '#23b567', `${fmt(freeSum())} Münzen`, 'Für ein kurzes Werbevideo', freeWait() > 0 ? null : 'Ansehen', left(freeWait()))
      + head('Münzen kaufen') + PACKS.map((p, i) => row(`pack:${i}`, '#ffc21a', p[0], `${fmt(packSum(p))} Münzen`, p[1])).join('') + head('Extra') + row('noads:', '#e9442c', 'Werbefrei', 'Belohnungen sofort, ohne Video', save.noads ? null : '3,99 €', 'Aktiv')],
  };
  function sheet(name) { sheetNow = name; $('sheet').hidden = !name; if (!name) return; const [t, html] = SHEETS[name](), keep = $('list').scrollTop; put($('sheetname'), t); $('list').innerHTML = html; $('list').scrollTop = keep; }
  $('sheetshut').onclick = () => { audio.fx('tap'); sheet(''); };
  $('list').onclick = (e) => {
    const b = e.target.closest('button'); if (!b || b.disabled) return; const [type, id] = b.dataset.b.split(':'); let ok = false; audio.wake();
    const spend = (p, f) => { if (save.coins < p) return false; save.coins -= p; f(); return true; };
    if (['auto', 'truck', 'night'].includes(type)) ok = I.buy(save, type, id);
    if (type === 'robot') ok = spend(ROBOT[save.robot], () => { save.robot++; save.autoOn = true; });
    if (type === 'help') ok = spend(HELP.find((h) => h[0] === id)[3], () => { save.managers[id] = true; });
    if (type === 'bin') ok = L.buy(save, id);
    if (type === 'free') return ad(`${fmt(freeSum())} Münzen gratis`, () => { const s = freeSum(); save.free = Date.now(); give(s); sheet('shop'); });
    if (type === 'pack') { const p = PACKS[id]; return ask('Testkauf', `Im App Store kostet „${p[0]}“ später ${p[1]}. Hier bekommst du die Münzen kostenlos zum Ausprobieren.`, 'Kostenlos testen', () => { give(packSum(p)); sheet('shop'); }); }
    if (type === 'noads') return ask('Testkauf', 'Im App Store kostet „Werbefrei“ später 3,99 €. Hier kannst du es kostenlos ausprobieren.', 'Kostenlos testen', () => { save.noads = true; store(); sheet('shop'); });
    if (ok) { store(); audio.fx('land'); vibrate(20); site.refresh(save); sheet(sheetNow); top(); writeTags(); }
  };
  function give(n) { save.coins += n; store(); audio.fx('cash'); bits.burst(V(eye.x, 3, eye.z), hexes, 90, 2.4, 10); top(); }

  // Rückfrage und Werbeplatz benutzen dasselbe Fenster
  function box(title, text, yes, no) { $('box').hidden = false; put($('boxname'), title); put($('boxtext'), text); put($('yes'), yes); $('yes').disabled = false; put($('no'), no); $('no').hidden = !no; $('box').classList.remove('ad'); }
  function close() { clearInterval(adTimer); $('box').hidden = true; after = null; }
  function ask(title, text, yes, done, no = 'Abbrechen') { box(title, text, yes, no); after = done; }
  function ad(what, done) {
    if (save.noads) return done();
    let n = 5; ask('Werbeplatz (Test)', `Hier läuft in der App ein Werbevideo. Deine Belohnung: ${what}.`, `Noch ${n} Sekunden`, done); $('yes').disabled = true; $('box').classList.add('ad');
    adTimer = setInterval(() => { n--; put($('yes'), n > 0 ? `Noch ${n} Sekunden` : 'Belohnung holen'); if (n <= 0) { $('yes').disabled = false; clearInterval(adTimer); } }, 1000);
  }
  $('yes').onclick = () => { const f = after; close(); audio.wake(); f?.(); };
  $('no').onclick = () => { close(); audio.fx('tap'); };
  function welcome() { const n = away; away = 0; ask('Willkommen zurück!', `Dein Hof hat ohne dich ${fmt(n)} Münzen verdient.`, 'Verdoppeln (Werbung)', () => ad(`noch einmal ${fmt(n)} Münzen`, () => give(n)), 'Danke'); }

  // ---- Reiter ----
  for (const [id, f] of [['tabhalls', () => { sheet(''); pick(''); eye.z = -7; eye.x = 0; }], ['tabteam', () => sheet('team')], ['tabpark', () => { sheet(''); pick(''); eye.z = 18; eye.x = 0; }], ['tabshift', () => toShifts()], ['tabshop', () => sheet('shop')], ['plus', () => sheet('shop')]]) $(id).onclick = () => { audio.wake(); audio.fx('tap'); f(); };

  // ---- Wischen und Zoomen ----
  const fingers = new Map(); let moved = false, dragging = false, spread = 0;
  const plane = new THREE.Plane(V(0, 1, 0), 0), ray = new THREE.Raycaster();
  for (const el of [$('view'), $('tags')]) el.addEventListener('pointerdown', (e) => { if (!isSite()) return; if (!fingers.size) moved = false; fingers.set(e.pointerId, [e.clientX, e.clientY, e.clientX, e.clientY]); spread = 0; });
  addEventListener('pointermove', (e) => {
    const f = fingers.get(e.pointerId); if (!f || !isSite()) return;
    const dx = e.clientX - f[0], dy = e.clientY - f[1]; f[0] = e.clientX; f[1] = e.clientY;
    if (Math.hypot(f[0] - f[2], f[1] - f[3]) > 9) moved = dragging = true;
    const per = 2 * Math.tan(camera.fov * Math.PI / 360) * wantP.distanceTo(wantL) / innerHeight;
    if (fingers.size > 1) { const [a, b] = [...fingers.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (spread && d > 10) eye.zoom *= spread / d; spread = d; moved = true; }
    if (moved) { eye.x -= dx * per / fingers.size; eye.z -= dy * per * 1.28 / fingers.size; clamp(); }
  });
  const lift = (e) => {
    const f = fingers.get(e.pointerId); fingers.delete(e.pointerId); spread = 0; if (!fingers.size) dragging = false;
    if (!f || moved || !isSite() || e.type !== 'pointerup' || e.target !== $('view')) return;
    const r = $('view').getBoundingClientRect(); ray.setFromCamera({ x: (e.clientX - r.left) / r.width * 2 - 1, y: 1 - (e.clientY - r.top) / r.height * 2 }, camera);
    const p = ray.ray.intersectPlane(plane, V(0, 0, 0)); choose((p && site.at(p, save.land)) || '');
  };
  addEventListener('pointerup', lift); addEventListener('pointercancel', lift);
  $('tags').onclick = (e) => { const b = e.target.closest('button'); if (b && !moved) choose(b.dataset.k); };
  $('view').addEventListener('wheel', (e) => { if (!isSite()) return; e.preventDefault(); if (e.ctrlKey) eye.zoom *= 1 + e.deltaY * 0.01; else eye.z += e.deltaY * 0.03; clamp(); }, { passive: false });

  site.refresh(save);
  return {
    site, eye, ad, sheet, busy: () => !$('box').hidden,
    // Verdienst läuft immer, auch während einer Sonderschicht
    step(dt) {
      const now = Date.now(), gap = now - save.since;
      if (gap > 5000) { const n = I.offline(save, now); save.coins += n; save.earned += n; save.since = now; if (gap > 60000 && n >= 1) away += n; store(); }
      for (const { id, sum } of I.tick(save, Math.max(dt, Math.min(5, gap / 1000)), now)) {
        if (!isSite() || sheetNow || tags.get(id).style.visibility || t0 - (noted[id] || -9) < 1.2) continue;
        noted[id] = t0; note(site.top(id).clone(), `+${fmt(sum)}`, 'gold small'); if (!save.auto[id]) { audio.fx('cash'); bits.burst(site.spot(id).clone().setY(2), hexes, 10, 0.8, 5); }
      }
      t0 += dt; if ((saved += dt) > 5) { saved = 0; store(); }
    },
    open() {
      site.scene.add(bits.mesh); site.refresh(save); $('site').hidden = $('tags').hidden = false; sheet(''); pick(''); top();
      Object.assign(eye, { x: 0, z: -7, zoom: 1 }); pose(); camera.position.copy(wantP); if (!calm) camera.position.add(V(0, 20, 12)); look.copy(wantL);
    },
    close() { $('site').hidden = $('tags').hidden = true; sheet(''); },
    update(dt, t) {
      site.update(dt, t); move(dt); placeTags();
      if ((clock += dt) > 0.2) { clock = 0; writeTags(); writePanel(); top(); if (sheetNow) for (const b of $('list').querySelectorAll('[data-p]')) b.disabled = save.coins < +b.dataset.p; if (away && $('box').hidden) welcome(); }
    },
  };
}
let t0 = 0;
