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

  const at = (id) => HALLS.find((h) => h.id === id);
  const landOf = (id) => Math.floor(HALLS.findIndex((h) => h.id === id) / PER_LAND);
  const count = (list, n) => list.filter((k) => n >= k).length;
  const look = (n) => count(LOOKS, n);
  const decoLook = (n) => count(DECO_LOOKS, n);
  const nextMile = (n) => MILES.find((k) => k > n) || 0;

  const cost = (h, n, k = 1) => Math.ceil(h.cost * GROW ** n * (GROW ** k - 1) / (GROW - 1));
  // Wie viele Stufen sind auf einmal bezahlbar?
  const most = (h, n, coins) => Math.max(1, Math.floor(Math.log(coins * (GROW - 1) / (h.cost * GROW ** n) + 1 + 1e-9) / Math.log(GROW)));
  const autoCost = (h) => h.cost * 12;
  const decoCost = (w, i) => (w.deco[i] < DECO_MAX ? Math.ceil(DECO[i].cost * DECO_GROW ** w.deco[i]) : 0);

  const decoBonus = (w) => 0.03 * w.deco.reduce((a, b) => a + b, 0);
  const mult = (w) => (1 + 0.25 * w.trucks) * (1 + decoBonus(w));
  const boosted = (w, now) => now < w.boost;
  const pay = (w, h) => h.pay * w.halls[h.id] * 2 ** count(MILES, w.halls[h.id]) * mult(w);
  // Münzen je Sekunde ohne Boost. auto: nur Hallen mit Automat
  const rate = (w, auto = true) => HALLS.reduce((a, h) => a + (w.halls[h.id] && (!auto || w.auto[h.id]) ? pay(w, h) / h.time : 0), 0);

  // Startet eine Halle ohne Automat von Hand
  function tap(w, id) {
    if (!w.halls[id] || w.auto[id] || w.prog[id] > 0) return false;
    w.prog[id] = 1e-6;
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
        w.coins += sum; w.earned += sum; out.push({ id: h.id, sum });
        p = w.auto[h.id] ? p % 1 : 0;
      }
      w.prog[h.id] = p;
    }
    w.since = now;
    return out;
  }
  const offlineHours = (w) => (w.night ? 8 : 2);
  function offline(w, now) {
    const sec = Math.min(Math.max(0, now - w.since) / 1000, offlineHours(w) * 3600);
    const extra = Math.max(0, Math.min(sec, (w.boost - w.since) / 1000)); // Boost läuft auch ohne dich
    return Math.floor(rate(w) * (sec + extra));
  }

  function price(w, type, id, k = 1) {
    if (type === 'hall') return at(id) && landOf(id) <= w.land ? cost(at(id), w.halls[id], k) : 0;
    if (type === 'auto') return at(id) && w.halls[id] && !w.auto[id] ? autoCost(at(id)) : 0;
    if (type === 'land') return LANDS[w.land + 1] || 0;
    if (type === 'truck') return TRUCKS[w.trucks + 1] || 0;
    if (type === 'night') return w.night ? 0 : NIGHT;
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
    return true;
  }
  const canBoost = (w, now) => w.boost - now < (BOOST_MAX - BOOST_HOURS) * 3600e3 + 1;
  function boost(w, now) {
    if (!canBoost(w, now)) return false;
    w.boost = Math.max(now, w.boost) + BOOST_HOURS * 3600e3;
    return true;
  }

  // Aufgaben: führen neue Spieler durch alle Funktionen, danach immer weiter zur nächsten Halle
  const hallQ = (id, n) => ({ go: id, text: n > 1 ? `${at(id).name} auf Stufe ${n}` : `Baue: ${at(id).name}`, have: (w) => w.halls[id], need: n });
  const QUESTS = [
    { go: 'sort', text: 'Tippe auf die Sortierhalle', have: (w) => (w.earned > 0 ? 1 : 0), need: 1 },
    hallQ('sort', 5),
    { go: 'sort', text: 'Kaufe den ersten Automaten', have: (w) => (w.auto.sort ? 1 : 0), need: 1 },
    hallQ('press', 1), hallQ('sort', 10),
    { go: 'press', text: 'Automat für die Presshalle', have: (w) => (w.auto.press ? 1 : 0), need: 1 },
    { go: 'deco0', text: 'Verbessere die Parkbank auf Stufe 5', have: (w) => w.deco[0], need: 5 },
    hallQ('rack', 1),
    { go: 'shift', text: 'Gewinne eine Sonderschicht', have: (w) => w.shifts, need: 1 },
    hallQ('press', 25), hallQ('depot', 1),
    { go: 'team', text: 'Kaufe einen zweiten LKW', have: (w) => w.trucks, need: 1 },
    { go: 'deco1', text: 'Verbessere die Laterne auf Stufe 5', have: (w) => w.deco[1], need: 5 },
    { go: 'land', text: 'Kaufe das zweite Grundstück', have: (w) => w.land, need: 1 },
    hallQ('shred', 1), hallQ('shred', 10), hallQ('wash', 1),
  ];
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
  function claim(w) {
    const q = quest(w);
    if (q.have(w) < q.need) return 0;
    const r = reward(w); w.coins += r; w.quest++;
    return r;
  }

  const num = (v, lo, hi, d = lo) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : d);
  // Spielername: ohne Steuerzeichen und doppelte Leerzeichen, höchstens 14 Zeichen
  const cleanName = (v) => (typeof v === 'string' ? [...v.replace(/[\p{C}\s]+/gu, ' ').trim()].slice(0, 14).join('').trim() : '');
  // Prüft einen gespeicherten Stand. Ältere Spielstände ohne Idle-Teil fangen hier neu an.
  function tidy(d, now) {
    if (d?.v !== 3) d = {};
    const each = (f) => Object.fromEntries(HALLS.map((h) => [h.id, f(h.id)]));
    const land = num(d.land, 0, LANDS.length - 1) | 0;
    return {
      v: 3, coins: num(d.coins, 0, 1e300), earned: num(d.earned, 0, 1e300), land,
      halls: each((id) => (landOf(id) > land ? 0 : num(d.halls?.[id], id === 'sort' ? 1 : 0, 5000) | 0)),
      auto: each((id) => d.auto?.[id] === true), prog: each((id) => num(d.prog?.[id], 0, 0.999)),
      deco: DECO.map((_, i) => num(d.deco?.[i], 0, DECO_MAX) | 0),
      trucks: num(d.trucks, 0, TRUCKS.length - 1) | 0, night: d.night === true, noads: d.noads === true,
      boost: num(d.boost, 0, now + BOOST_MAX * 3600e3), shifts: num(d.shifts, 0, 1e9) | 0, jobs: num(d.jobs, 0, 1e9) | 0, tour: d.tour === true, name: cleanName(d.name), quest: num(d.quest, 0, 1e6) | 0,
      questFor: num(d.questFor, -1, 1e6), questN: num(d.questN, 0, 1e6), since: num(d.since, 0, now, now),
    };
  }

  const UNITS = [[1e18, 'Trio.'], [1e15, 'Brd.'], [1e12, 'Bio.'], [1e9, 'Mrd.'], [1e6, 'Mio.']];
  function fmt(n) {
    const u = UNITS.find(([k]) => n >= k);
    if (!u) return Math.floor(n).toLocaleString('de-DE');
    const v = n / u[0];
    if (v >= 1e5) return v.toExponential(1).replace('.', ',').replace('e+', 'e') + ' ' + u[1];
    return `${(Math.floor(v * 100) / 100).toLocaleString('de-DE', { maximumFractionDigits: v < 10 ? 2 : v < 100 ? 1 : 0 })} ${u[1]}`;
  }

  const api = { HALLS, LANDS, PER_LAND, MILES, LOOKS, TRUCKS, DECO, DECO_LOOKS, DECO_MAX, QUESTS, at, landOf, look, decoLook, nextMile, cost, most, decoBonus, mult, boosted, pay, rate, tap, tick, offline, offlineHours, price, buy, canBoost, boost, quest, reward, claim, tidy, cleanName, fmt };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Idle = api;
})(typeof window !== 'undefined' ? window : globalThis);
