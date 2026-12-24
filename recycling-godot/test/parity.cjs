// Spielt dieselben 4000 Schritte mit den Browser-Regeln und mit den Godot-Regeln und vergleicht alle Zahlen
const { execFileSync } = require('child_process'), fs = require('fs'), path = require('path'), I = require('../../recycling-chaos/idle.js');
const godot = process.env.GODOT || 'godot', dir = path.join(__dirname, '..'), out = [], T = 1.7e12; let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, pick = (l) => l[Math.floor(rnd() * l.length)];
// Ziele und Nebenaufgaben ohne Sonderschicht, wie in der Godot-Fassung
I.QUESTS.splice(I.QUESTS.findIndex((q) => q.go === 'shift'), 1); I.SIDE.splice(I.SIDE.findIndex((q) => q[0] === 'shift'), 1);
// Die Godot-Fassung hat 20 statt 12 Hallen und fünf Grundstücke
const C = (n) => JSON.parse(fs.readFileSync(path.join(dir, 'game/rules.gd'), 'utf8').match(new RegExp(`const ${n} := (\\[.*?\\])\n`))[1]);
C('IDS').slice(12).forEach((id, i) => I.HALLS.push({ ...I.HALLS[11], id, cost: C('COST')[12 + i], pay: C('PAY')[12 + i], time: C('TIME')[12 + i] })); I.LANDS.splice(0, 9, ...C('LANDS'));
const w = I.tidy({ v: 3 }, T); let now = T; const ids = I.HALLS.map((h) => h.id), steps = [];
for (let i = 0; i < 4000; i++) {
  now += 500; let later = false; const a = pick(['tick', 'tick', 'tick', 'hall', 'hall', 'auto', 'deco', 'truck', 'land', 'night', 'tap', 'claim', 'sides', 'side', 'chest', 'boost', 'enter', 'open', 'gift']); let arg = '', r = 0;
  if (a === 'tick') { arg = pick([0.5, 3, 40]); r = I.tick(w, arg, now).reduce((s, q) => s + q.sum, 0); } else if (a === 'hall') { arg = pick(ids); r = +I.buy(w, 'hall', arg, pick([1, 1, 10]) && 1); } else if (a === 'auto') { arg = pick(ids); r = +I.buy(w, 'auto', arg); } else if (a === 'deco') { arg = Math.floor(rnd() * 10); r = +I.buy(w, 'deco', arg); }
  else if (a === 'tap') { arg = pick(ids); r = +I.tap(w, arg); } else if (a === 'claim') { r = I.due(w); I.claim(w); } else if (a === 'sides') r = I.sides(w, now).reduce((s, q) => s + q.k * 100 + q.need + I.sideHave(w, q), 0); else if (a === 'side') { arg = Math.floor(rnd() * 3); if (w.side.list[arg]) { w.side.list[arg].skip = true; r = I.sideClaim(w, arg); } }
  else if (a === 'chest') { r = I.chestOpen(w, now); later = r > 0; } else if (a === 'boost') r = +I.boost(w, now); else if (a === 'enter') { arg = Math.floor(rnd() * 5); r = I.enter(w, arg, now); } else if (a === 'open') { arg = w.open + 1; r = +I.buy(w, 'world', arg); } else if (a === 'gift') { arg = Math.max(100, I.rate(w, false) * 200); w.coins += arg; } else r = +I.buy(w, a);
  steps.push([a, arg, now]); if (later) now += 5 * 3600e3; out.push([r, w.coins, w.quest, I.rate(w, false), w.world, I.fmt(w.coins)]);
}
fs.writeFileSync(path.join(dir, 'test/steps.json'), JSON.stringify(steps));
const got = JSON.parse(execFileSync(godot, ['--headless', '--path', dir, '-s', 'res://test/parity.gd'], { maxBuffer: 1e9 }).toString().split('\n').find((l) => l.startsWith('OUT')).slice(3)); fs.unlinkSync(path.join(dir, 'test/steps.json'));
let bad = 0; out.forEach((o, i) => o.forEach((v, k) => { const g = got[i][k], ok = typeof v === 'number' ? Math.abs(g - v) <= Math.abs(v) * 1e-9 + 1e-6 : g === v; if (!ok && bad++ < 6) console.log('Schritt', i, steps[i], 'Feld', k, 'Browser', v, 'Godot', g); }));
console.log(bad ? `${bad} Unterschiede` : `Gleich in allen ${out.length} Schritten. Ende: Welt ${w.world}, offen bis ${w.open}, Ziel ${w.quest}, ${I.fmt(w.coins)}`); process.exit(bad ? 1 : 0);
