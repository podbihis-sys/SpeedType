// Spielt alle 20 Schichten mehrfach mit den Browser-Regeln und den Godot-Regeln und vergleicht jeden Schritt
process.env.RC_LANG = 'de';
const { execFileSync } = require('child_process'), path = require('path'), L = require('../../recycling-chaos/logic.js'), godot = process.env.GODOT || 'godot';
const lcg = (s) => () => (s = (s * 16807) % 2147483647) / 2147483647, sum = [];
for (let run = 0; run < 100; run++) {
  const i = run % 20, robot = run % 6, mode = Math.floor(run / 20), s = L.createGame(i, lcg(run + 11), { paper: mode }, { press: mode === 1, safety: mode === 2 }, mode > 2 ? robot : 0), act = lcg(run + 501); let trace = 0;
  for (let k = 0; k < 4000 && s.status === 'play'; k++) { L.step(s, 0.02); if (act() < 0.03) { const f = L.front(s); if (f) { const q = L.KINDS[f.kind]; if (s.bins[q]) L.tapBin(s, act() < 0.06 ? 'metal' : q); else L.tapItem(s, f.id); } } trace = (trace * 31 + s.score * 7 + s.done * 3 + s.belt.length + s.lives) % 1000003; }
  sum.push([s.status, s.score, s.lives, s.done, s.total, s.cash, L.stars(s), L.coins(s), trace, s.events.length].join());
}
const got = execFileSync(godot, ['--headless', '--path', path.join(__dirname, '..'), '-s', 'res://test/sort.gd']).toString().split('\n').filter((l) => l.startsWith('RUN ')).map((l) => l.slice(4));
const bad = sum.filter((v, i) => v !== got[i]); console.log(bad.length ? `${bad.length} Unterschiede, erster: ${sum.findIndex((v, i) => v !== got[i])} ${bad[0]} / ${got[sum.indexOf(bad[0])]}` : `Gleich in ${sum.length} Schichten, gewonnen: ${sum.filter((v) => v.startsWith('won')).length}`); process.exit(bad.length ? 1 : 0);
