// Idle-Wirtschaft ohne Anzeige: Hallen, Automaten, Park, Boost, Aufgaben. Läuft im Browser (window.Idle) und in Node.
(function (root) {
  // cost: Preis der ersten Stufe, pay: Münzen je Durchlauf und Stufe, time: Sekunden je Durchlauf
  const HALLS = [
    ['sort', 'Sortierhalle', 8, 1, 1.5], ['press', 'Presshalle', 120, 7, 3], ['rack', 'Hochregallager', 1500, 40, 5], ['depot', 'LKW-Depot', 18000, 260, 8],
    ['shred', 'Schredderhalle', 240000, 1500, 12], ['wash', 'Waschanlage', 3.2e6, 9000, 16], ['melt', 'Gießerei', 4.4e7, 55000, 22], ['bench', 'Bankfabrik', 6e8, 340000, 30],
    ['bike', 'Fahrradfabrik', 9e9, 2.3e6, 40], ['robot', 'Roboterhalle', 1.4e11, 1.6e7, 50], ['power', 'Kraftwerk', 2.2e12, 1.1e8, 60], ['ship', 'Versandzentrum', 3.5e13, 8e8, 75],
  ].map(([id, name, cost, pay, time]) => ({ id, name, cost, pay, time }));
  const GROW = 1.14, PER_LAND = 4;
  const LANDS = [0, 9e4, 2.5e9];
  const MILES = [10, 25, 50, 100, 150, 200, 300, 400, 500]; // ab hier jeweils doppelter Verdienst
  const LOOKS = [1, 10, 25, 50, 100]; // ab diesen Stufen sieht die Halle anders aus
  const TRUCKS = [0, 5e3, 1e6, 3e8, 2e11]; // jeder weitere LKW: +25 %
  const NIGHT = 2e4; // Nachtschicht: 8 statt 2 Stunden Verdienst ohne dich
  const DECO = [
    ['Parkbank', 200], ['Laterne', 900], ['Bäume', 5e3], ['Fahrrad', 4e4], ['Teich', 4e5], ['Rutsche', 5e6], ['Blumenbeet', 7e7], ['Windrad', 1e9], ['Kiosk', 2e10], ['Ballon', 5e11],
  ].map(([name, cost]) => ({ name, cost }));
  const DECO_GROW = 1.45, DECO_LOOKS = [1, 5, 12, 25], DECO_MAX = 40;
  const BOOST_HOURS = 2, BOOST_MAX = 8;

  // Welten: Name, Preis (in Münzen der Welt, in der man gerade ist), Besonderheit, Hallennamen
  const WORLDS = [
    { name: 'Heimatstadt', cost: 0, perk: 'Hier fing alles an', halls: HALLS.map((h) => h.name) },
    { name: 'Strandbucht', cost: 2e6, perk: 'Jeder LKW bringt +50 % statt +25 %', halls: ['Strandreinigung', 'Dosenpresse', 'Muschellager', 'Bootsdepot', 'Netzschredder', 'Salzwäsche', 'Glasbläserei', 'Liegestuhlfabrik', 'Surfbrettwerk', 'Roboterhalle', 'Wellenkraftwerk', 'Hafenversand'] },
    { name: 'Wüstenoase', cost: 5e7, perk: 'Automaten kosten nur die Hälfte', halls: ['Schrottsammler', 'Blechpresse', 'Containerlager', 'Truck-Depot', 'Reifenschredder', 'Sandwäsche', 'Metallgießerei', 'Zeltfabrik', 'Buggywerk', 'Roboterhalle', 'Solarkraftwerk', 'Karawanenversand'] },
    { name: 'Winterdorf', cost: 2e9, perk: 'Der Park bringt +6 % statt +3 %', halls: ['Sortierhütte', 'Kartonpresse', 'Geschenklager', 'Schlittendepot', 'Holzschredder', 'Schmelzwasserwerk', 'Kerzengießerei', 'Skifabrik', 'Schlittenwerk', 'Roboterhalle', 'Erdwärmewerk', 'Geschenkversand'] },
    { name: 'Mondbasis', cost: 1e11, perk: 'Verdient 6 statt 2 Stunden ohne dich', halls: ['Schrottstation', 'Satellitenpresse', 'Modullager', 'Raketendepot', 'Trümmerschredder', 'Staubwäsche', 'Sternenschmelze', 'Raumanzugfabrik', 'Mondautowerk', 'Roboterhalle', 'Fusionskraftwerk', 'Planetenversand'] },
  ];
  const MEDAL = 0.5; // jede geschaffte Welt: +50 % in allen Welten
  const hallName = (w, id) => WORLDS[w.world].halls[HALLS.findIndex((h) => h.id === id)];
  const finished = (w) => HALLS.every((h) => w.halls[h.id] > 0);
  const at = (id) => HALLS.find((h) => h.id === id);
  const landOf = (id) => Math.floor(HALLS.findIndex((h) => h.id === id) / PER_LAND);
  const count = (list, n) => list.filter((k) => n >= k).length;
  const look = (n) => count(LOOKS, n);
  const decoLook = (n) => count(DECO_LOOKS, n);
  const nextMile = (n) => MILES.find((k) => k > n) || 0;

  const cost = (h, n, k = 1) => Math.ceil(h.cost * GROW ** n * (GROW ** k - 1) / (GROW - 1) * (1 - 1e-12));
  // Wie viele Stufen sind auf einmal bezahlbar?
  const most = (h, n, coins) => Math.max(1, Math.floor(Math.log(coins * (GROW - 1) / (h.cost * GROW ** n) + 1 + 1e-9) / Math.log(GROW)));
  const autoCost = (w, h) => h.cost * (w.world === 2 ? 6 : 12);
  const decoCost = (w, i) => (w.deco[i] < DECO_MAX ? Math.ceil(DECO[i].cost * DECO_GROW ** w.deco[i]) : 0);

  const decoStep = (w) => (w.world === 3 ? 0.06 : 0.03);
  const decoBonus = (w) => decoStep(w) * w.deco.reduce((a, b) => a + b, 0);
  const mult = (w) => (1 + (w.world === 1 ? 0.5 : 0.25) * w.trucks) * (1 + decoBonus(w)) * (1 + MEDAL * w.medals.filter(Boolean).length);
  const boosted = (w, now) => now < w.boost;
  const pay = (w, h) => h.pay * w.halls[h.id] * 2 ** count(MILES, w.halls[h.id]) * mult(w);
  // Münzen je Sekunde ohne Boost. auto: nur Hallen mit Automat
  const rate = (w, auto = true) => HALLS.reduce((a, h) => a + (w.halls[h.id] && (!auto || w.auto[h.id]) ? pay(w, h) / h.time : 0), 0);

  // Startet eine Halle ohne Automat von Hand
  function tap(w, id) {
    if (!w.halls[id] || w.auto[id] || w.prog[id] > 0) return false;
    w.prog[id] = 1e-6; tally(w, 'tap');
    return true;
  }
  // Lässt Zeit vergehen, gibt die fertigen Durchläufe zurück
  function tick(w, dt, now) {
    const out = [], k = boosted(w, now) ? 2 : 1;
    for (const h of HALLS) {
      if (!w.halls[h.id]) continue;
      if (!w.prog[h.id] && !w.auto[h.id]) continue;
      let p = (w.prog[h.id] || 0) + dt / h.time;
      if (p >= 1) {
        const runs = w.auto[h.id] ? Math.floor(p) : 1, sum = pay(w, h) * runs * k;
        w.coins += sum; w.earned += sum; tally(w, 'earn', sum); out.push({ id: h.id, sum });
        p = w.auto[h.id] ? p % 1 : 0;
      }
      w.prog[h.id] = p;
    }
    w.since = now;
    return out;
  }
  const offlineHours = (w) => (w.night ? 8 : 2) * (w.world === 4 ? 3 : 1);
  function offline(w, now) {
    const sec = Math.min(Math.max(0, now - w.since) / 1000, offlineHours(w) * 3600);
    const extra = Math.max(0, Math.min(sec, (w.boost - w.since) / 1000)); // Boost läuft auch ohne dich
    return Math.floor(rate(w) * (sec + extra));
  }

  function price(w, type, id, k = 1) {
    if (type === 'hall') return at(id) && landOf(id) <= w.land ? cost(at(id), w.halls[id], k) : 0;
    if (type === 'auto') return at(id) && w.halls[id] && !w.auto[id] ? autoCost(w, at(id)) : 0;
    if (type === 'land') return LANDS[w.land + 1] || 0;
    if (type === 'truck') return TRUCKS[w.trucks + 1] || 0;
    if (type === 'night') return w.night ? 0 : NIGHT;
    if (type === 'world') return +id === w.open + 1 && WORLDS[id] ? WORLDS[id].cost : 0;
    if (type === 'deco') return DECO[id] ? decoCost(w, +id) : 0;
    return 0;
  }
  function buy(w, type, id, k = 1) {
    const p = price(w, type, id, k);
    if (!p || w.coins < p) return false;
    w.coins -= p;
    if (type === 'hall') w.halls[id] += k;
    if (type === 'auto') w.auto[id] = true;
    if (type === 'land') w.land++;
    if (type === 'truck') w.trucks++;
    if (type === 'night') w.night = true;
    if (type === 'deco') w.deco[id]++;
    if (type === 'world') w.open = +id;
    if (type === 'hall') tally(w, 'hall', k);
    if (type === 'deco') tally(w, 'deco');
    if (type === 'hall' && !w.medals[w.world] && finished(w)) { w.medals[w.world] = true; w.party = true; }
    return true;
  }
  // ---- Welten wechseln: jede hat eigene Münzen, Hallen und Aufgaben ----
  const OWN = ['coins', 'earned', 'land', 'halls', 'auto', 'prog', 'deco', 'trucks', 'night', 'quest', 'questFor', 'questN', 'since'];
  function enter(w, i, now) {
    if (i === w.world || i > w.open || !WORLDS[i]) return -1;
    w.worlds[w.world] = Object.fromEntries(OWN.map((k) => [k, w[k]])); w.worlds[w.world].since = now;
    Object.assign(w, own(w.worlds[i] || {}, now)); w.worlds[i] = null; w.world = i; tally(w, 'travel');
    const n = offline(w, now); w.coins += n; w.earned += n; w.since = now; return n;
  }

  // ---- Nebenaufgaben: immer drei zugleich, danach eine Truhe ----
  const SIDE = [
    ['hall', () => 15, 'Baue 15 Hallen-Stufen'], ['deco', () => 2, 'Verschönere den Park 2-mal'], ['invest', () => 1, 'Nimm das Angebot eines Investors an'],
    ['shift', () => 1, 'Gewinne eine Sonderschicht'], ['earn', (w) => Math.max(500, Math.ceil(rate(w, false) * 900)), 'Verdiene Münzen'], ['ad', () => 2, 'Schau 2 Werbevideos'],
    ['help', () => 1, 'Hilf jemandem in der Stadt'], ['hall', () => 40, 'Baue 40 Hallen-Stufen'], ['travel', () => 1, 'Besuche eine andere Welt'],
    ['tap', () => 20, 'Starte Hallen 20-mal von Hand'], ['deco', () => 4, 'Verschönere den Park 4-mal'], ['quest', () => 2, 'Erfülle 2 Ziele'],
  ];
  const SIDE_WAIT = 4 * 3600e3;
  const tally = (w, kind, n = 1) => { w.count[kind] = (w.count[kind] || 0) + n; };
  const doable = (w, kind) => (kind === 'travel' ? w.open > 0 : kind !== 'tap' || HALLS.some((h) => w.halls[h.id] && !w.auto[h.id]));
  // Neue Aufgaben, wenn keine da sind oder die Wartezeit nach der Truhe um ist
  function sides(w, now) {
    if (w.side.list.length && !(w.side.next && now >= w.side.next)) return w.side.list;
    const list = [];
    for (let i = 0; list.length < 3 && i < SIDE.length * 2; i++) { const k = (w.side.pos + i) % SIDE.length; if (doable(w, SIDE[k][0]) && !list.some((q) => SIDE[q.k][0] === SIDE[k][0])) list.push({ k, need: SIDE[k][1](w), from: w.count[SIDE[k][0]] || 0, got: false, skip: false }); if (list.length === 3) w.side.pos = (k + 1) % SIDE.length; }
    w.side.list = list; w.side.next = 0; w.side.chest = false; return list;
  }
  const sideHave = (w, q) => (q.skip ? q.need : Math.min(q.need, Math.floor((w.count[SIDE[q.k][0]] || 0) - q.from)));
  const sideText = (q) => (SIDE[q.k][0] === 'earn' ? `Verdiene ${fmt(q.need)} Münzen` : SIDE[q.k][2]);
  const sidePay = (w) => Math.max(30, Math.ceil(rate(w, false) * 60)), chestPay = (w) => Math.max(500, Math.ceil(rate(w, false) * 1800));
  function sideClaim(w, i) { const q = w.side.list[i]; if (!q || q.got || sideHave(w, q) < q.need) return 0; q.got = true; const n = sidePay(w); w.coins += n; return n; }
  const chestReady = (w) => w.side.list.length > 0 && w.side.list.every((q) => q.got) && !w.side.chest;
  function chestOpen(w, now) { if (!chestReady(w)) return 0; w.side.chest = true; w.side.next = now + SIDE_WAIT; const n = chestPay(w); w.coins += n; return n; }

  const canBoost = (w, now) => w.boost - now < (BOOST_MAX - BOOST_HOURS) * 3600e3 + 1;
  function boost(w, now) {
    if (!canBoost(w, now)) return false;
    w.boost = Math.max(now, w.boost) + BOOST_HOURS * 3600e3;
    return true;
  }

  // Aufgaben: führen neue Spieler durch alle Funktionen, danach immer weiter zur nächsten Halle
  const hallQ = (id, n) => ({ go: id, hall: id, text: '', have: (w) => w.halls[id], need: n });
  const QUESTS = [
    { go: 'sort', text: 'Tippe auf deine erste Halle', have: (w) => (w.earned > 0 ? 1 : 0), need: 1 },
    hallQ('sort', 5),
    { go: 'sort', text: 'Kaufe den ersten Automaten', have: (w) => (w.auto.sort ? 1 : 0), need: 1 },
    hallQ('press', 1), hallQ('sort', 10),
    { go: 'press', text: 'Automat für die zweite Halle', have: (w) => (w.auto.press ? 1 : 0), need: 1 },
    { go: 'deco0', text: 'Verbessere die Parkbank auf Stufe 5', have: (w) => w.deco[0], need: 5 },
    hallQ('rack', 1),
    { go: 'shift', text: 'Gewinne eine Sonderschicht', have: (w) => w.shifts, need: 1 },
    hallQ('press', 25), hallQ('depot', 1),
    { go: 'team', text: 'Kaufe einen zweiten LKW', have: (w) => w.trucks, need: 1 },
    { go: 'deco1', text: 'Verbessere die Laterne auf Stufe 5', have: (w) => w.deco[1], need: 5 },
    { go: 'land', text: 'Kaufe das zweite Grundstück', have: (w) => w.land, need: 1 },
    hallQ('shred', 1), hallQ('shred', 10), hallQ('wash', 1),
    { go: 'world', text: 'Entdecke die Strandbucht', have: (w) => w.open, need: 1 },
  ];
  const questText = (w, q) => (q.hall ? (q.need > 1 ? `${hallName(w, q.hall)} auf Stufe ${q.need}` : `Baue: ${hallName(w, q.hall)}`) : q.text);
  function quest(w) {
    if (QUESTS[w.quest]) return QUESTS[w.quest];
    const open = HALLS.find((h) => !w.halls[h.id]);
    if (open && landOf(open.id) > w.land) return { go: 'land', text: 'Kaufe das nächste Grundstück', have: (q) => q.land, need: landOf(open.id) };
    // Feste Folge, damit ein Ziel nicht wechselt, während man darauf spart
    const k = w.quest - QUESTS.length, built = HALLS.filter((h) => w.halls[h.id]);
    if (open && k % 3 === 0) return hallQ(open.id, 1);
    const h = built[k % built.length], n = w.questFor === w.quest ? w.questN : nextMile(w.halls[h.id]) || w.halls[h.id] + 50;
    w.questFor = w.quest; w.questN = n;
    return hallQ(h.id, n);
  }
  const reward = (w) => Math.ceil(Math.max(5 * (w.quest + 1), rate(w, false) * 30));
  // Holt alle fertigen Ziele auf einmal ab, damit man nicht mehrmals tippen muss
  function claim(w) {
    let sum = 0;
    for (let i = 0; i < 30; i++) { const q = quest(w); if (q.have(w) < q.need) break; const n = reward(w); w.coins += n; w.quest++; sum += n; tally(w, 'quest'); }
    return sum;
  }
  const due = (w) => claim({ ...w, count: { ...w.count } });

  const num = (v, lo, hi, d = lo) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : d);
  // Spielername: ohne Steuerzeichen und doppelte Leerzeichen, höchstens 14 Zeichen
  const cleanName = (v) => (typeof v === 'string' ? [...v.replace(/[\p{C}\s]+/gu, ' ').trim()].slice(0, 14).join('').trim() : '');
  // Prüft einen gespeicherten Stand. Ältere Spielstände ohne Idle-Teil fangen hier neu an.
  const each = (f) => Object.fromEntries(HALLS.map((h) => [h.id, f(h.id)]));
  // Der Teil des Spielstands, den jede Welt für sich hat
  function own(d, now) {
    const land = num(d.land, 0, LANDS.length - 1) | 0;
    return {
      coins: num(d.coins, 0, 1e300), earned: num(d.earned, 0, 1e300), land,
      halls: each((id) => (landOf(id) > land ? 0 : num(d.halls?.[id], id === 'sort' ? 1 : 0, 5000) | 0)),
      auto: each((id) => d.auto?.[id] === true), prog: each((id) => num(d.prog?.[id], 0, 0.999)),
      deco: DECO.map((_, i) => num(d.deco?.[i], 0, DECO_MAX) | 0),
      trucks: num(d.trucks, 0, TRUCKS.length - 1) | 0, night: d.night === true, quest: num(d.quest, 0, 1e6) | 0,
      questFor: num(d.questFor, -1, 1e6), questN: num(d.questN, 0, 1e6), since: num(d.since, 0, now, now),
    };
  }
  function tidy(d, now) {
    if (d?.v !== 3) d = {};
    const open = num(d.open, 0, WORLDS.length - 1) | 0, world = num(d.world, 0, open) | 0, list = Array.isArray(d.side?.list) ? d.side.list.filter((q) => SIDE[q?.k]).slice(0, 3) : [];
    const w = {
      v: 3, ...own(d, now), world, open, worlds: WORLDS.map((_, i) => (i !== world && i <= open && d.worlds?.[i] ? own(d.worlds[i], now) : null)),
      medals: WORLDS.map((_, i) => d.medals?.[i] === true), party: d.party === true, starter: d.starter === true,
      count: Object.fromEntries(['hall', 'deco', 'shift', 'ad', 'help', 'invest', 'earn', 'travel', 'tap', 'quest'].map((k) => [k, num(d.count?.[k], 0, 1e300)])),
      side: { list: list.map((q) => ({ k: q.k, need: num(q.need, 1, 1e300, 1), from: num(q.from, 0, 1e300), got: q.got === true, skip: q.skip === true })), pos: num(d.side?.pos, 0, SIDE.length - 1) | 0, next: num(d.side?.next, 0, now + SIDE_WAIT), chest: d.side?.chest === true },
      noads: d.noads === true, boost: num(d.boost, 0, now + BOOST_MAX * 3600e3), shifts: num(d.shifts, 0, 1e9) | 0, jobs: num(d.jobs, 0, 1e9) | 0, tour: d.tour === true, name: cleanName(d.name),
    };
    if (!w.medals[world] && finished(w)) w.medals[world] = w.party = true; // alter Stand, schon durchgespielt
    return w;
  }

  const UNITS = [[1e24, 'Quad.'], [1e21, 'Trd.'], [1e18, 'Trio.'], [1e15, 'Brd.'], [1e12, 'Bio.'], [1e9, 'Mrd.'], [1e6, 'Mio.']];
  function fmt(n) {
    const u = UNITS.find(([k]) => n >= k);
    if (!u) return Math.floor(n).toLocaleString('de-DE');
    const v = n / u[0];
    if (v >= 1e5) return v.toExponential(1).replace('.', ',').replace('e+', 'e') + ' ' + u[1];
    return `${(Math.floor(v * 100) / 100).toLocaleString('de-DE', { maximumFractionDigits: v < 10 ? 2 : v < 100 ? 1 : 0 })} ${u[1]}`;
  }

  const api = { HALLS,  SIDE, LANDS, PER_LAND, MILES, LOOKS, TRUCKS, DECO, DECO_LOOKS, DECO_MAX, QUESTS, at, landOf, look, decoLook, nextMile, cost, most, decoBonus, mult, boosted, pay, rate, tap, tick, offline, offlineHours, price, buy, canBoost, boost, quest, reward, claim, due, questText, tidy, cleanName, fmt, WORLDS, MEDAL, hallName, finished, enter, decoStep, SIDE, sides, sideHave, sideText, sidePay, sideClaim, chestReady, chestPay, chestOpen, tally, doable };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Idle = api;
})(typeof window !== 'undefined' ? window : globalThis);
