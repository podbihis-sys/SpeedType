// Hauptansicht des Idle-Spiels: Gelände, Schilder, Bau-Leiste, Menüs, Werbung und Shop (beides nur Testbetrieb)
import * as THREE from 'three';
import { createSite } from './site.js';
import { crew, makeJob, offer, thanks } from './jobs.js';
import { createTour } from './tour.js';
import { PITCH } from './map.js';

const I = window.Idle, L = window.Logic, $ = (id) => document.getElementById(id), V = (x, y, z) => new THREE.Vector3(x, y, z);
const fmt = I.fmt, HOUR = 3600e3;
const ROBOT = [300, 1e4, 1e6, 1e8, 1e10], HELP = [['press', 'Pia Press', 'Presst volle Tonnen für dich', 2e3], ['safety', 'Willi Wachsam', 'Kümmert sich um Batterien und Becher', 5e3]];
const BINS = [['plastic', 'Plastik', '#ffbf1f'], ['metal', 'Metall', '#a9bccd'], ['paper', 'Papier', '#2f86ea'], ['glass', 'Glas', '#23b567']];
const PACKS = [['Handvoll Münzen', '1,99 €', 2, 2e3], ['Geldsack', '4,99 €', 8, 1e4], ['Container voll', '9,99 €', 24, 5e4], ['LKW-Ladung', '19,99 €', 72, 2e5]];
const hexes = ['#ffd02e', '#ffbf1f', '#fff1b0'], party = ['#ffd02e', '#ff3f7a', '#2f86ea', '#23b567', '#ffffff'];

export function createTycoon({ save, store, audio, camera, scene, shadows, bits, note, screen, calm, vibrate, toShifts, isSite }) {
  let site = createSite(scene.environment, shadows, save);
  const tags = new Map(), noted = {};
  const eye = { x: 0, z: 0, zoom: 1 }, wantP = V(0, 0, 0), wantL = V(0, 0, 0), look = V(0, 0, 0);
  let picked = '', amount = 1, sheetNow = '', clock = 0, saved = 0, away = 0, adTimer = 0, after = null;

  // ---- Kamera ----
  const HOME = 0, PARK = 25, WIDE = 1.75;
  const clamp = () => { eye.zoom = Math.max(0.45, Math.min(WIDE, eye.zoom)); eye.x = Math.max(-21, Math.min(21, eye.x)); eye.z = Math.max(-5.2 * PITCH, Math.min(40, eye.z)); };
  function pose() {
    const half = Math.tan(camera.fov * Math.PI / 360), d = Math.max(34, Math.min(76, 13.6 / (half * camera.aspect))) * eye.zoom;
    wantL.set(eye.x, 0, eye.z + d * 0.06); wantP.set(eye.x, d * 0.78, eye.z + d * 0.06 + d * 0.62);
  }
  function move(dt) { pose(); const k = calm ? 1 : 1 - Math.exp(-dt * (dragging ? 22 : 4.5)); camera.position.lerp(wantP, k); look.lerp(wantL, k); camera.lookAt(look); camera.updateMatrixWorld(); }
  function focus(id, zoom = 0.62) { const p = site.spot(id), own = !!save.halls[id] || I.at(id); eye.zoom = Math.min(eye.zoom, zoom); eye.x = p.x * 0.9; eye.z = p.z + (own ? (innerHeight < 500 ? -10 : 1) : 4); clamp(); }

  // ---- Schilder ----
  const parts = (html) => { const e = document.createElement('button'); e.innerHTML = html; $('tags').append(e); return e; };
  for (const h of I.HALLS) { const e = parts('<b></b><span></span><i><u></u></i>'); e.dataset.k = h.id; tags.set(h.id, e); }
  I.DECO.forEach((_, i) => { const e = parts('<b></b><span></span>'); e.dataset.k = `deco${i}`; tags.set(`deco${i}`, e); });
  I.LANDS.forEach((_, i) => { if (i) { const e = parts('<span></span>'); e.dataset.k = `land${i}`; tags.set(`land${i}`, e); } });
  { const e = parts('<b>!</b><span></span>'); e.dataset.k = 'npc'; e.className = 'npc'; tags.set('npc', e); }
  { const e = parts('<b>!</b><span>Antippen!</span>'); e.dataset.k = 'thief'; e.className = 'npc'; tags.set('thief', e); }
  const put = (e, t) => { if (e.textContent !== t) e.textContent = t; };
  function writeTags() {
    for (const h of I.HALLS) {
      const e = tags.get(h.id), n = save.halls[h.id], wait = n && !save.auto[h.id] && !save.prog[h.id], cost = I.cost(h, n);
      e.dataset.off = I.landOf(h.id) > save.land ? '1' : '';
      const c = `${n ? 'built' : 'free'}${save.coins >= cost ? ' can' : ''}${wait ? ' tap' : ''}`; if (e.className !== c) e.className = c;
      put(e.children[0], n ? String(n) : '+'); put(e.children[1], n ? (wait ? 'Antippen!' : fmt(I.pay(save, h) * (I.boosted(save, Date.now()) ? 2 : 1))) : `${I.hallName(save, h.id)}\n${fmt(cost)}`);
      e.setAttribute('aria-label', n ? `${I.hallName(save, h.id)}, Stufe ${n}` : `${I.hallName(save, h.id)} bauen für ${fmt(cost)}`);
    }
    I.DECO.forEach((d, i) => { const e = tags.get(`deco${i}`), n = save.deco[i], cost = I.price(save, 'deco', i), c = `${n ? 'park' : 'free'}${cost && save.coins >= cost ? ' can' : ''}`; if (e.className !== c) e.className = c; put(e.children[0], n ? String(n) : '+'); put(e.children[1], n ? d.name : `${d.name}\n${fmt(cost)}`); });
    I.LANDS.forEach((p, i) => { if (!i) return; const e = tags.get(`land${i}`); e.dataset.off = i === save.land + 1 ? '' : '1'; e.className = save.coins >= p ? 'free can' : 'free'; put(e.children[0], `Neues Land\n${fmt(p)}`); });
    const n = tags.get('npc'); n.dataset.off = visit && !visit.run ? '' : '1'; if (visit) put(n.children[1], visit.who[0]); tags.get('thief').dataset.off = visit?.run && site.thief ? '' : '1';
    for (const [k, e] of tags) { e.setAttribute('aria-pressed', k === picked); if (!e.dataset.off) { e.classList.remove('mini'); e.w = e.offsetWidth; e.h = e.offsetHeight; } }
    // Freie Fläche zwischen Kopfzeile und Leiste
    free[0] = Math.max(...['goals', 'visit', 'jobbar'].map((id) => $(id).getBoundingClientRect().bottom)) + 6; free[1] = $('dock').getBoundingClientRect().top - 4; block = ['side', 'world', 'map'].map((id) => $(id).getBoundingClientRect()).filter((b) => b.width);
    placeTags();
  }
  // Schilder dürfen sich nie überlappen: wichtige zuerst, der Rest wird klein oder verschwindet
  const free = [0, 0]; let block = [];
  const rank = (k, e) => (k === picked ? 0 : k === 'npc' || k === 'thief' ? 1 : e.classList.contains('tap') ? 2 : save.halls[k] ? 3 : e.classList.contains('can') ? 4 : 5);
  function placeTags() {
    const w = innerWidth, used = block.map((r) => [r.left - 4, r.top - 4, r.right + 4, r.bottom + 4]);
    { const [a, b] = site.signBox().map(screen); used.push([a[0], a[1], b[0], b[1]]); }
    const list = [...tags].map(([k, e]) => ({ k, e, r: rank(k, e) })).sort((a, b) => a.r - b.r);
    for (const { k, e } of list) {
      let ok = false;
      if (!e.dataset.off && !(k.startsWith('deco') && visit?.run && ['clean', 'chase'].includes(visit.job.kind))) {
        const [x, y] = screen(site.top(k)), seen = eye.zoom > 1.25 && !save.halls[k] && k !== 'npc' && k !== 'thief' && !k.startsWith('land') && !e.classList.contains('can');
        for (const mini of [false, true]) {
          if (mini ? !k.startsWith('deco') || e.classList.contains('free') : seen) continue;
          const bw = mini ? 40 : e.w, bh = mini ? 40 : e.h, R = [x - bw / 2 - 3, y - bh - 3, x + bw / 2 + 3, y + 3];
          if (R[0] < 0 || R[2] > w || R[1] < free[0] || R[3] > free[1] || used.some((u) => R[0] < u[2] && R[2] > u[0] && R[1] < u[3] && R[3] > u[1])) continue;
          used.push(R); ok = true; e.classList.toggle('mini', mini); e.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -100%)`; break;
        }
      }
      e.style.visibility = ok ? '' : 'hidden';
      if (ok && save.halls[k]) e.children[2].firstChild.style.transform = `scaleX(${(save.prog[k] || 0).toFixed(3)})`;
    }
  }

  // ---- Leiste zum Bauen ----
  function pick(id) { if (id && talking) talk(false); picked = id; site.select(id); $('plot').hidden = !id; writePanel(); writeTags(); }
  const many = (h) => (amount === 'max' ? I.most(h, save.halls[h.id], save.coins) : amount);
  function writePanel() {
    if (!picked) return;
    const h = I.at(picked), deco = picked.startsWith('deco'), i = +picked.slice(4), b = $('build');
    let name, lv = '', info, from = 0, to = 0, n = 0, price, act, auto = 0;
    if (h) {
      n = save.halls[h.id]; const k = n ? many(h) : 1; to = I.nextMile(n); from = I.MILES.filter((m) => m <= n).pop() || 0; name = I.hallName(save, h.id); lv = n ? `Stufe ${n}` : '';
      info = !n ? `Bringt ${fmt(h.pay * I.mult(save))} Münzen alle ${fmt2(h.time)} Sekunden.` : to ? `Ab Stufe ${to}: doppelter Verdienst${I.LOOKS.includes(to) ? ' und neues Aussehen' : ''}` : 'Alle Ziele erreicht';
      price = I.cost(h, n, k); act = n ? `Ausbauen +${k}` : 'Bauen'; auto = I.price(save, 'auto', h.id);
    } else if (deco) {
      const d = I.DECO[i]; n = save.deco[i]; to = I.DECO_LOOKS.find((m) => m > n) || 0; from = I.DECO_LOOKS.filter((m) => m <= n).pop() || 0; name = d.name; lv = n ? `Stufe ${n}` : '';
      info = !n ? `Jede Stufe: +${I.decoStep(save) * 100} % auf den ganzen Verdienst.` : `Alles verdient +${Math.round(n * I.decoStep(save) * 100)} %. ${to ? `Neues Aussehen ab Stufe ${to}.` : 'Schönstes Aussehen erreicht.'}`; price = I.price(save, 'deco', i); act = n ? 'Verbessern' : 'Bauen';
    } else { name = 'Neues Land'; info = 'Vier neue Bauplätze für größere Hallen.'; price = I.price(save, 'land'); act = 'Kaufen'; }
    put($('plotname'), name); put($('plotlv'), lv); put($('plotinfo'), info);
    $('meter').hidden = !to || !n; $('meter').firstElementChild.style.width = to ? `${100 * (n - from) / (to - from)}%` : '0';
    b.disabled = !price || save.coins < price; put(b.children[0], price ? act : 'Voll ausgebaut'); put(b.children[1], price ? fmt(price) : '');
    $('many').hidden = !h || !n; put($('many'), amount === 'max' ? 'Max' : `×${amount}`);
    const rate = I.rate(save, false), lack = price - save.coins; $('topup').hidden = !(price && lack > 0 && lack > rate * 60 && save.tour); if (!$('topup').hidden) put($('topup'), `Dir fehlen ${fmt(lack)}. Münzen holen`);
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
  $('topup').onclick = () => { audio.wake(); audio.fx('tap'); pick(''); sheet('shop'); };
  $('shut').onclick = () => pick('');
  function choose(id) {
    audio.wake(); if (id === 'npc') return meet(); if (id === 'thief') return hit(); if (!id) return pick('');
    if (I.tap(save, id)) { audio.fx('hazard'); vibrate(10); } else audio.fx('tap');
    if (id !== picked) { pick(id); const [x, y] = screen(site.top(id)); if (eye.zoom > 1.25 || y < free[0] + 60 || y > innerHeight - 380 || x < 50 || x > innerWidth - 50) focus(id, 0.8); } else writeTags();
  }

  // ---- Kopfzeile, Aufgabe, Boost ----
  const left = (ms) => { const m = Math.ceil(ms / 60000); return m >= 60 ? `${Math.floor(m / 60)} Std. ${m % 60} Min.` : `${m} Min.`; };
  function top() {
    const now = Date.now(), on = I.boosted(save, now), q = I.quest(save), have = Math.min(q.need, q.have(save)), done = have >= q.need, r = I.rate(save) * (on ? 2 : 1);
    put($('cash'), fmt(save.coins)); put($('rate'), r >= 1 || !r ? `${fmt(r)} pro Sekunde` : `${fmt2(Math.round(r * 10) / 10)} pro Sekunde`);
    $('quest').classList.toggle('done', done); put($('questtext'), done ? `Geschafft! Hol dir ${fmt(I.due(save))} Münzen` : I.questText(save, q)); put($('questnum'), done ? '' : q.need > 1 ? `${have}/${q.need}` : ''); $('questbar').style.transform = `scaleX(${have / q.need})`;
    put($('boosttime'), on ? left(save.boost - now) : 'Werbung'); $('boost').classList.toggle('on', on); $('boost').disabled = !I.canBoost(save, now);
    const list = I.sides(save, now); $('side').classList.toggle('dot', I.chestReady(save) || list.some((q) => !q.got && I.sideHave(save, q) >= q.need)); { const p = I.price(save, 'world', save.open + 1); $('world').classList.toggle('dot', p > 0 && p <= save.coins); }
    $('tabteam').classList.toggle('dot', I.HALLS.some((h) => { const p = I.price(save, 'auto', h.id); return p && p <= save.coins; }));
  }
  $('quest').onclick = () => {
    audio.wake(); const r = I.claim(save); if (r) { store(); audio.fx('cash'); vibrate(20); bits.burst(V(eye.x, 3, eye.z), hexes, 60, 2.2, 10); note(V(eye.x, 2, eye.z), `+${fmt(r)}`, 'big'); return top(); }
    const { go } = I.quest(save); audio.fx('tap'); if (go === 'shift') return toShifts(); if (go === 'team') return sheet('team'); if (go === 'world') return sheet('world'); const id = go === 'land' ? `land${save.land + 1}` : go; focus(id); pick(id);
  };
  $('boost').onclick = () => { audio.wake(); ad('Doppelter Verdienst für 2 Stunden', () => { I.boost(save, Date.now()); store(); audio.fx('turbo'); top(); }); };

  // ---- Fenster ----
  const row = (key, color, name, info, price, state) => `<li><i style="background:${color}"></i><span>${name}<small>${info}</small></span><button data-b="${key}" ${typeof price === 'number' ? `data-p="${price}"` : ''} ${price == null || (typeof price === 'number' && save.coins < price) ? 'disabled' : ''}>${price == null ? state : typeof price === 'number' ? fmt(price) : price}</button></li>`;
  const escape = (s) => s.replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`);
  const head = (t) => `<li class="head">${t}</li>`;
  const packSum = (p) => Math.max(p[3], I.rate(save) * p[2] * 3600);
  const freeSum = () => Math.max(100, I.rate(save) * 600), freeWait = () => save.free + HOUR / 2 - Date.now();
  const starter = () => Math.max(1e4, I.rate(save) * 4 * 3600), PLANETS = ['#5cc04c', '#19b3c9', '#e8a04a', '#8fc7ea', '#6f64d8'];
  // Neben dem Text der Knopf, der gerade passt: abholen, mit Werbung überspringen oder erledigt
  const sideRow = (q, i) => { const have = I.sideHave(save, q), ready = have >= q.need, ad = I.SIDE[q.k][0] === 'ad'; return row(`side:${i}`, q.got ? '#b9ad93' : ready ? '#1b9e45' : '#ff8f1c', I.sideText(q), `${fmt(have)} von ${fmt(q.need)} · Belohnung ${fmt(I.sidePay(save))}`, q.got ? null : ready ? 'Abholen' : ad ? 'Ansehen' : 'Werbung: fertig', 'Erledigt'); };
  const sideKey = () => save.side.list.map((q) => `${q.k}${q.got}${I.sideHave(save, q) >= q.need}`).join() + save.side.chest;
  let shownKey = '';
  const SHEETS = {
    side: () => { const list = I.sides(save, Date.now()), wait = save.side.next - Date.now(); shownKey = sideKey(); return ['Nebenaufgaben', '<li class="hint">Schaffe alle drei, dann öffnest du die Truhe. Mit Werbung geht es schneller, ohne geht es auch.</li>' + list.map(sideRow).join('')
      + head('Truhe') + row('chest:', '#ffc21a', `${fmt(I.chestPay(save))} Münzen`, save.side.chest ? 'Schon geöffnet' : `${list.filter((q) => q.got).length} von 3 Aufgaben geschafft`, I.chestReady(save) ? 'Werbung: öffnen' : null, save.side.chest ? 'Leer' : 'Zu')
      + (save.side.chest ? row('newside:', '#2f86ea', 'Neue Aufgaben', `Kommen von selbst in ${left(Math.max(0, wait))}`, 'Werbung: sofort') : '')]; },
    world: () => ['Welten', '<li class="hint">Jede Welt hat eigene Münzen und Hallen. Automaten verdienen auch dort weiter, wo du gerade nicht bist.</li>' + I.WORLDS.map((q, i) => { const w = i === save.world ? save : save.worlds[i], n = w ? I.HALLS.filter((h) => w.halls[h.id]).length : 0, open = i <= save.open, next = i === save.open + 1;
      return row(`world:${i}`, PLANETS[i], `${q.name}${save.medals[i] ? ' <em>Pokal</em>' : ''}`, open ? `${n || 1} von 12 Hallen. ${q.perk}` : q.perk, i === save.world ? null : open ? 'Hinreisen' : next ? q.cost : null, i === save.world ? 'Du bist hier' : 'Noch zu'); }).join('') + `<li class="hint">Welt geschafft? Wer alle 12 Hallen baut, bekommt einen Pokal: +${I.MEDAL * 100} % Verdienst in allen Welten. Danach geht der Ausbau endlos weiter.</li>`],
    team: () => ['Automaten', head('Hallen laufen allein') + I.HALLS.filter((h) => save.halls[h.id]).map((h) => row(`auto:${h.id}`, '#a35bff', I.hallName(save, h.id), save.auto[h.id] ? 'Läuft allein' : 'Muss angetippt werden', save.auto[h.id] ? null : I.price(save, 'auto', h.id), 'Läuft')).join('')
      + head('Betrieb') + row('truck:', '#ff8f1c', `${save.trucks + 1} von ${I.TRUCKS.length} LKW`, `Jeder weitere: +${save.world === 1 ? 50 : 25} % Verdienst`, I.price(save, 'truck') || null, 'Voll') + row('night:', '#1c4fa8', 'Nachtschicht', save.world === 4 ? '24 statt 6 Stunden Verdienst ohne dich' : '8 statt 2 Stunden Verdienst ohne dich', I.price(save, 'night') || null, 'Läuft')
      + head('Sonderschicht') + row('robot:', '#23b567', `Sortier-Automat${save.robot ? `, Stufe ${save.robot}` : ''}`, 'Sortiert den Müll selbst', ROBOT[save.robot] ?? null, 'Voll')
      + HELP.map(([id, n, t, p]) => row(`help:${id}`, '#ff4f86', n, t, save.managers[id] ? null : p, 'Dabei')).join('') + BINS.map(([m, n, c]) => row(`bin:${m}`, c, `Tonne ${n}`, save.up[m] ? `+${save.up[m]} Plätze` : 'Jede Stufe: ein Platz mehr', L.PRICES[save.up[m]] ?? null, 'Voll')).join('') + head('Hilfe') + row('name:', '#ff4f86', 'Dein Name', escape(save.name), 'Ändern') + row('tour:', '#1f9fd8', 'Einführung', 'Zeigt dir noch einmal alles', 'Starten')],
    shop: () => ['Münz-Shop', '<li class="hint">Testbetrieb: Käufe sind hier kostenlos, es wird nichts abgebucht.</li>' + head('Gratis')
      + row('free:', '#23b567', `${fmt(freeSum())} Münzen`, 'Für ein kurzes Werbevideo', freeWait() > 0 ? null : 'Ansehen', left(freeWait()))
      + head('Münzen kaufen') + (save.starter ? '' : row('starter:', '#ff4f86', 'Starterpaket', `${fmt(starter())} Münzen und 2 Stunden doppelt, nur einmal`, '2,99 €')) + PACKS.map((p, i) => row(`pack:${i}`, '#ffc21a', p[0], `${fmt(packSum(p))} Münzen`, p[1])).join('') + head('Extra') + row('noads:', '#e9442c', 'Werbefrei', 'Belohnungen sofort, ohne Video', save.noads ? null : '3,99 €', 'Aktiv')],
  };
  function sheet(name) { if (name && talking) talk(false); sheetNow = name; $('sheet').hidden = !name; if (!name) return; const [t, html] = SHEETS[name](), keep = $('list').scrollTop; put($('sheetname'), t); $('list').innerHTML = html; $('list').scrollTop = keep; }
  $('sheetshut').onclick = () => { audio.fx('tap'); sheet(''); };
  $('list').onclick = (e) => {
    const b = e.target.closest('button'); if (!b || b.disabled) return; const [type, id] = b.dataset.b.split(':'); let ok = false; audio.wake();
    const spend = (p, f) => { if (save.coins < p) return false; save.coins -= p; f(); return true; };
    if (['auto', 'truck', 'night'].includes(type)) ok = I.buy(save, type, id);
    if (type === 'robot') ok = spend(ROBOT[save.robot], () => { save.robot++; save.autoOn = true; });
    if (type === 'name') { sheet(''); return askName(); }
    if (type === 'tour') { sheet(''); return tour.start(); }
    if (type === 'help') ok = spend(HELP.find((h) => h[0] === id)[3], () => { save.managers[id] = true; });
    if (type === 'bin') ok = L.buy(save, id);
    if (type === 'free') return ad(`${fmt(freeSum())} Münzen gratis`, () => { const s = freeSum(); save.free = Date.now(); give(s); sheet('shop'); });
    if (type === 'side') {
      const i = +id, q = save.side.list[i], n = I.sideClaim(save, i);
      if (n) { store(); audio.fx('cash'); bits.burst(V(eye.x, 3, eye.z), hexes, 60, 2.2, 10); top(); sheet('side'); return ask('Geschafft!', `Du bekommst ${fmt(n)} Münzen. Mit einem Werbevideo bekommst du das Fünffache.`, 'Mal 5 (Werbung)', () => ad(`${fmt(n * 4)} Münzen zusätzlich`, () => { give(n * 4); sheet('side'); }), 'Reicht mir'); }
      return ad(I.SIDE[q.k][0] === 'ad' ? 'ein Schritt für deine Nebenaufgabe' : `Aufgabe geschafft: ${I.sideText(q)}`, () => { if (I.SIDE[q.k][0] !== 'ad') q.skip = true; store(); top(); sheet('side'); });
    }
    if (type === 'chest') return ad(`die Truhe mit ${fmt(I.chestPay(save))} Münzen`, () => { const n = I.chestOpen(save, Date.now()); if (n) { store(); audio.fx('won'); vibrate(40); bits.burst(V(eye.x, 3, eye.z), party, 110, 2.4, 10); } top(); sheet('side'); });
    if (type === 'newside') return ad('drei neue Nebenaufgaben', () => { if (save.side.chest) save.side.next = 1; I.sides(save, Date.now()); store(); top(); sheet('side'); });
    if (type === 'world') { const i = +id; if (i > save.open) { if (!I.buy(save, 'world', i)) return; store(); audio.fx('won'); } return travel(i); }
    if (type === 'starter') return ask('Testkauf', 'Im App Store kostet das Starterpaket später 2,99 €. Hier bekommst du es kostenlos zum Ausprobieren.', 'Kostenlos testen', () => { if (save.starter) return; save.starter = true; const n = starter(); save.boost = Math.max(Date.now(), save.boost) + 2 * HOUR; give(n); sheet('shop'); });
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
    const all = done; done = () => { I.tally(save, 'ad'); all(); };
    if (save.noads) return done();
    let n = 5; ask('Werbeplatz (Test)', `Hier läuft in der App ein Werbevideo. Deine Belohnung: ${what}.`, `Noch ${n} Sekunden`, done); $('yes').disabled = true; $('box').classList.add('ad');
    adTimer = setInterval(() => { n--; put($('yes'), n > 0 ? `Noch ${n} Sekunden` : 'Belohnung holen'); if (n <= 0) { $('yes').disabled = false; clearInterval(adTimer); } }, 1000);
  }
  $('yes').onclick = () => { const f = after; close(); audio.wake(); f?.(); };
  $('no').onclick = () => { close(); audio.fx('tap'); };
  function welcome() { const n = away; away = 0; ask(`Willkommen zurück, ${save.name}!`, `${I.WORLDS[save.world].name}: ${fmt(n)} Münzen sind ohne dich dazugekommen.`, 'Verdoppeln (Werbung)', () => ad(`noch einmal ${fmt(n)} Münzen`, () => give(n)), 'Danke'); }

  // ---- Personen mit Aufgaben ----
  const PLACES = [[-2.6, 5.4], [0, 12.9], [2.6, 5.4], [-11, 24.3], [0, 40.9], [11, 24.3]];
  let visit = null, talking = false, wait = 40;
  const prize = () => thanks(I.rate(save, false)), levels = () => I.HALLS.reduce((a, h) => a + save.halls[h.id], 0);
  function come() {
    const k = save.jobs, job = makeJob(k), who = crew(k), [x, z] = job.kind === 'fire' ? site.fire(k) : PLACES[k % PLACES.length];
    visit = { who, job, left: 100, run: false }; site.person(who, x, z); audio.fx(['fire', 'chase'].includes(job.kind) ? 'siren' : 'land'); showVisit();
  }
  function showVisit() { $('visit').hidden = !visit || visit.run || talking; $('jobbar').hidden = !visit?.run; if (visit) { put($('visitname'), { fire: `Feuer! ${save.name}, wir brauchen dich!`, chase: `Einsatz! Hilf der Polizei, ${save.name}!`, invest: `${visit.who[0]} hat Geld für dich, ${save.name}!` }[visit.job.kind] || `${visit.who[0]} braucht dich, ${save.name}!`); $('face').style.background = $('talkface').style.background = `radial-gradient(circle at 50% 42%, ${visit.who[2]} 0 34%, ${visit.who[1]} 36%)`; } writeTags(); }
  function leave() { if (!visit) return; site.endFire(); site.endChase(); visit = null; wait = 150; save.jobs++; store(); site.person(null); site.waste.forEach((o) => { o.visible = false; }); talk(false); showVisit(); }
  function talk(on) { if (!on && visit?.done) { visit.done = false; return leave(); } talking = on; $('talk').hidden = !on; showVisit(); }
  const option = (label, f, cls = '') => { const b = document.createElement('button'); b.textContent = label; b.className = cls; b.onclick = () => { audio.wake(); f(); }; $('talkbtns').append(b); };
  function say(text, opts) { visit.said = !opts.some((o) => o[0] === 'Heute nicht' || o[0] === 'Nein danke' || visit.job.answers?.includes(o[0])); put($('talkname'), visit.who[0]); put($('talktext'), text); $('talkbtns').replaceChildren(); for (const o of opts) option(...o); }
  const hi = () => `Hallo ${save.name}! `;
  function meet() {
    if (!visit || visit.run) return; audio.fx('tap'); sheet(''); pick(''); focus('npc', 0.5); talk(true); const { job } = visit;
    if (job.kind === 'invest') {
      const n = offer(I.rate(save, false));
      return say(`${hi()}Dein Betrieb gefällt mir. Ich investiere ${fmt(n)} Münzen. Schau dafür ein kurzes Werbevideo an.`, [['Werbung ansehen', () => ad(`${fmt(n)} Münzen von ${visit.who[0]}`, () => { if (!visit || visit.done) return; visit.done = true; I.tally(save, 'invest'); give(n); vibrate(40); say(`Abgemacht! ${fmt(n)} Münzen gehören dir. Viel Erfolg, ${save.name}!`, [['Danke!', leave, 'yes']]); }), 'yes'], ['Nein danke', leave]]);
    }
    if (job.kind === 'quiz') say(`${hi()}${job.ask}. Belohnung: ${fmt(prize())} Münzen.`, job.answers.map((a, i) => [a, () => answer(i)]));
    else say(`${hi()}${job.ask} Belohnung: ${fmt(prize())} Münzen.`, [['Ja, gern!', begin, 'yes'], ['Heute nicht', leave]]);
  }
  function answer(i) {
    if (visit.done) return; visit.done = true; I.tally(save, 'help');
    const { job } = visit, ok = i === job.right, n = ok ? prize() : Math.ceil(prize() / 4); give(n); audio.fx(ok ? 'land' : 'tap');
    say(ok ? `Richtig, ${job.answers[job.right]}! Danke! Du bekommst ${fmt(n)} Münzen.` : `Fast! Richtig ist: ${job.answers[job.right]}. Für deine Hilfe gibt es trotzdem ${fmt(n)} Münzen.`, ok ? more(n, 'Tschüss!') : [['Tschüss!', leave, 'yes']]);
  }
  function begin() {
    visit.run = true; visit.left = visit.job.secs; visit.have = 0; visit.base = levels(); talk(false);
    if (visit.job.kind === 'clean') { site.waste.forEach((o) => { o.visible = true; }); eye.x = 0; eye.z = 25; eye.zoom = 0.75; clamp(); }
    else if (visit.job.kind === 'fire') { site.help(); audio.fx('siren'); const f = site.flames[1].position; eye.x = f.x - Math.sign(f.x) * 2; eye.z = f.z + 1; eye.zoom = 0.5; clamp(); }
    else if (visit.job.kind === 'chase') { visit.run = site.chase(); audio.fx('siren'); eye.zoom = 0.6; if (!visit.run) return leave(); }
    else home(HOME);
    writeJob();
  }
  function writeJob() { put($('jobtext'), visit.job.text); put($('jobnum'), `${visit.have}/${visit.job.need}`); put($('jobtime'), `${Math.ceil(visit.left)} s`); $('jobfill').style.transform = `scaleX(${visit.left / visit.job.secs})`; }
  // Kleine Belohnung sofort, der große Teil nur mit Werbung
  const more = (n, bye) => [[`Mal 5 (Werbung)`, () => ad(`${fmt(n * 4)} Münzen zusätzlich`, () => { if (!visit?.done || visit.more) return; visit.more = true; give(n * 4); say(`Noch einmal ${fmt(n * 4)} Münzen für dich. Danke, ${save.name}!`, [['Tschüss!', leave, 'yes']]); }), 'yes'], [bye, leave]];
  let spray = 0, hitAt = -9;
  const WATER = ['#9fdcff', '#5fb8ff', '#ffffff'];
  function douse(f) { f.visible = false; visit.have++; audio.fx('hazard'); vibrate(10); bits.burst(f.position.clone(), WATER, 22, 1, 5); writeJob(); }
  function hit() { if (!visit?.run || !site.thief || t0 - hitAt < 0.25) return; hitAt = t0; visit.have++; site.thief.speed += 0.35; audio.wake(); audio.fx('split'); vibrate(15); bits.burst(site.spot('thief').setY(1), party, 16, 1, 5); writeJob(); }
  function stepVisit(dt) {
    if (naming || traveling || tour.on || !$('box').hidden || sheetNow) return;
    if (!visit) { if (save.tour && (wait -= dt) <= 0) come(); return; }
    if (talking) return;
    visit.left -= dt; if (!visit.run) { if (visit.left <= 0) leave(); return; }
    if (visit.job.kind === 'grow') visit.have = Math.min(visit.job.need, levels() - visit.base);
    if (visit.job.kind === 'fire' && site.engineThere() && (spray += dt) > 3) { spray = 0; const f = site.flames.find((q) => q.visible); if (f) { bits.burst(site.engineAt().clone(), WATER, 14, 1, 6); douse(f); } }
    if (visit.job.kind === 'chase' && !dragging) { const p = site.spot('thief'); eye.x = p.x; eye.z = p.z; clamp(); }
    writeJob();
    if (visit.have >= visit.job.need) { const n = prize(), what = { fire: 'Das Feuer ist aus! ', chase: 'Wir haben ihn! ' }[visit.job.kind] || ''; visit.done = true; I.tally(save, 'help'); give(n); audio.fx('land'); vibrate(40); visit.run = false; if (what) site.endChase(); talk(true); pick(''); say(`${what}Super gemacht, ${save.name}, vielen Dank! Hier sind ${fmt(n)} Münzen.`, more(n, 'Gern geschehen!')); }
    else if (visit.left <= 0) { visit.run = false; talk(true); pick(''); site.waste.forEach((o) => { o.visible = false; }); site.endChase(); site.endFire(); visit.done = true; say('Schade, die Zeit ist um. Beim nächsten Mal klappt es bestimmt!', [['Bis bald!', leave, 'yes']]); }
  }
  function collect(x, y) {
    if (!visit?.run || !['clean', 'fire', 'chase'].includes(visit.job.kind)) return false;
    if (visit.job.kind === 'chase') { const [a, b] = screen(site.spot('thief').setY(0.6)); if (Math.hypot(a - x, b - y) < 60) hit(); return true; }
    const fire = visit.job.kind === 'fire';
    let best = null, d = 44; for (const o of fire ? site.flames : site.waste) { if (!o.visible) continue; const [a, b] = screen(o.position.clone()), q = Math.hypot(a - x, b - y); if (q < d) { d = q; best = o; } }
    if (!best) return true; if (fire) { audio.wake(); douse(best); return true; } best.visible = false; visit.have++; audio.wake(); audio.fx('cash'); vibrate(10); bits.burst(best.position.clone().setY(0.6), party, 14, 0.9, 5); writeJob(); return true;
  }
  $('visit').onclick = () => { audio.wake(); meet(); };
  $('talkshut').onclick = () => { audio.fx('tap'); if (visit.said) leave(); else talk(false); };

  // ---- Reise in eine andere Welt ----
  let traveling = false;
  function travel(i) {
    if (traveling || i === save.world) return; traveling = true; if (visit) { visit.done = false; leave(); } sheet(''); pick('');
    put($('tripname'), I.WORLDS[i].name); put($('trippark'), I.WORLDS[i].perk); $('trip').hidden = false; audio.fx('air');
    setTimeout(() => {
      const n = I.enter(save, i, Date.now()), old = site; store(); old.scene.remove(bits.mesh); const lit = old.sun.castShadow; old.dispose(); for (const k in noted) delete noted[k];
      site = createSite(scene.environment, lit, save); site.scene.add(bits.mesh); site.refresh(save); wait = 40; away = n >= 1 ? n : 0; home(HOME); pose(); camera.position.copy(wantP).add(V(0, calm ? 0 : 26, calm ? 0 : 16)); look.copy(wantL); top(); writeTags();
      setTimeout(() => { $('trip').hidden = true; traveling = false; }, 700);
    }, 80);
  }
  function finale() {
    save.party = false; store(); audio.fx('won'); vibrate(60); bits.burst(V(eye.x, 4, eye.z), party, 140, 3, 12);
    const rest = I.WORLDS.some((_, i) => !save.medals[i]);
    ask(`${I.WORLDS[save.world].name} geschafft!`, `Pokal für dich, ${save.name}! Du verdienst jetzt in allen Welten +${I.MEDAL * 100} %. ${rest ? 'Reise weiter oder baue hier endlos aus.' : 'Alle fünf Welten sind geschafft! Der Ausbau geht endlos weiter.'}`, 'Zu den Welten', () => sheet('world'), 'Hier weiterbauen');
  }

  // ---- Name des Spielers ----
  let naming = false;
  function askName() { naming = true; $('namebox').hidden = false; $('nameinput').value = save.name; $('nameok').disabled = !save.name; $('nameinput').focus({ preventScroll: true }); }
  $('nameinput').oninput = () => { $('nameok').disabled = !I.cleanName($('nameinput').value); };
  $('nameform').onsubmit = (e) => {
    e.preventDefault(); const n = I.cleanName($('nameinput').value); if (!n) return;
    save.name = n; store(); naming = false; $('nameinput').blur(); $('namebox').hidden = true; scrollTo(0, 0); audio.wake(); audio.fx('land'); site.refresh(save); if (!save.tour && !tour.on) tour.start();
  };

  // ---- Reiter ----
  function home(z) { eye.x = 0; eye.z = z; eye.zoom = 1; }
  for (const id of ['side', 'world']) $(id).onclick = () => { audio.wake(); audio.fx('tap'); pick(''); sheet(id); };
  $('map').onclick = () => { audio.wake(); audio.fx('tap'); pick(''); if (eye.zoom > 1.25) eye.zoom = 1; else { eye.zoom = WIDE; eye.x = 0; eye.z = Math.min(2, Math.max(-52, eye.z - 12)); } };
  for (const [id, f] of [['tabhalls', () => { sheet(''); pick(''); home(HOME); }], ['tabteam', () => sheet('team')], ['tabpark', () => { sheet(''); pick(''); home(PARK); }], ['tabshift', () => toShifts()], ['tabshop', () => sheet('shop')], ['plus', () => sheet('shop')]]) $(id).onclick = () => { audio.wake(); audio.fx('tap'); f(); };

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
    const p = ray.ray.intersectPlane(plane, V(0, 0, 0)); if (collect(e.clientX, e.clientY)) return; choose((p && site.at(p, save.land)) || '');
  };
  addEventListener('pointerup', lift); addEventListener('pointercancel', lift);
  $('tags').onclick = (e) => { const b = e.target.closest('button'); if (b && !moved) choose(b.dataset.k); };
  $('view').addEventListener('wheel', (e) => { if (!isSite()) return; e.preventDefault(); if (e.ctrlKey) eye.zoom *= 1 + e.deltaY * 0.01; else eye.z += e.deltaY * 0.03; clamp(); }, { passive: false });

  const tour = createTour({ save, store, audio, tags, pick, sheet, focus, home, give, free, spots: { HOME, PARK }, rewrite: writeTags });
  site.refresh(save);
  return {
    come, get visit() { return visit; }, tour,
    get site() { return site; }, eye, ad, sheet, travel, busy: () => naming || traveling || !$('box').hidden,
    // Verdienst läuft immer, auch während einer Sonderschicht
    step(dt) {
      const now = Date.now(), gap = now - save.since;
      if (gap > 5000) { const n = I.offline(save, now); save.coins += n; save.earned += n; save.since = now; if (gap > 60000 && n >= 1) away += n; store(); }
      for (const { id, sum } of I.tick(save, Math.max(dt, Math.min(5, gap / 1000)), now)) {
        if (!isSite() || sheetNow || tags.get(id).style.visibility || t0 - (noted[id] || -9) < 1.2) continue;
        noted[id] = t0; { const [nx, ny] = screen(site.bins(id)); if (eye.zoom < 1.25 && ny > free[0] + 50 && ny < free[1] && nx > 30 && nx < innerWidth - 30) note(site.bins(id).clone(), `+${fmt(sum)}`, 'gold small'); } if (!save.auto[id]) { audio.fx('cash'); bits.burst(site.spot(id).clone().setY(2), hexes, 10, 0.8, 5); }
      }
      t0 += dt; if ((saved += dt) > 5) { saved = 0; store(); }
    },
    open() {
      site.scene.add(bits.mesh); site.refresh(save); $('site').hidden = $('tags').hidden = false; sheet(''); pick(''); top(); if (!save.name) askName(); else if (!save.tour && !tour.on) tour.start();
      Object.assign(eye, { x: 0, z: HOME, zoom: 1 }); showVisit(); pose(); camera.position.copy(wantP); if (!calm) camera.position.add(V(0, 20, 12)); look.copy(wantL);
    },
    close() { $('site').hidden = $('tags').hidden = true; sheet(''); },
    update(dt, t) {
      site.update(dt, t, eye); move(dt); placeTags(); stepVisit(dt); if ($('box').hidden) tour.update(dt);
      if ((clock += dt) > 0.2) { clock = 0; writeTags(); writePanel(); top(); if (sheetNow) for (const b of $('list').querySelectorAll('[data-p]')) b.disabled = save.coins < +b.dataset.p; if (sheetNow === 'side' && $('box').hidden && sideKey() !== shownKey) sheet('side'); if ($('box').hidden && !naming && !traveling && !tour.on && !talking) { if (save.party) finale(); else if (away) welcome(); } }
    },
  };
}
let t0 = 0;
