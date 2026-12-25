// Ablaufplan der Start-Show: legt jede Bewegung auf Takt und Liedzeilen des Intros und schreibt intro/show.json.
// Browser (web/index.html) und App (game/intro.gd) spielen dieselbe Datei ab. Aufruf: node tools/show.mjs
import { readFileSync, writeFileSync } from 'fs';
const dir = new URL('../intro/', import.meta.url), sheet = JSON.parse(readFileSync(new URL('sheet.json', dir)));
const LEN = 14, BEAT = 60 / 127.6, b = (k) => 0.083 + k * BEAT; // Schlag k in Sekunden
const LIN = 0, OUT = 1, IN = 2, BACK = 3, SOFT = 4; // Bewegungsart bis zum nächsten Punkt
const actors = [];
// Punkt: [Zeit, x, y, Breite, Höhe, Drehung, Deckkraft, Art]
const P = (t, x, y, o = {}) => [t, x, y, (o.s ?? 1) * (o.sx ?? 1), (o.s ?? 1) * (o.sy ?? 1), o.r ?? 0, o.o ?? 1, o.e ?? LIN];
const add = (s, w, foot, keys, more = {}) => { const all = keys.flatMap((k) => (Array.isArray(k[0]) ? k : [k])), last = all.at(-1), l = all.filter((k) => last[6] || k[0] <= last[0]).map((k) => k.map((v) => Math.round(v * 1000) / 1000)).sort((p, q) => p[0] - q[0]); actors.push({ s, w, foot: foot ? 1 : 0, k: l, ...more }); };
const hide = (t, x, y, o = {}) => P(t, x, y, { ...o, o: 0 });
// Ganze Zeile steht sofort da, jedes Wort leuchtet gelb auf, sobald es gesungen wird: words = [[Wort, Zeit], ...]
const line = (words, y, from, end, { h = 60, max = 334, gap = 7 } = {}) => {
  const size = words.map(([w]) => sheet.at['w_' + w]), sum = size.reduce((q, r) => q + r[2] * h / r[3], 0), k = Math.min(1, (max - gap * (words.length - 1)) / sum); let x = 180 - (sum * k + gap * (words.length - 1)) / 2;
  words.forEach(([w, t], i) => { const wide = size[i][2] * h / size[i][3] * k, m = x + wide / 2; x += wide + gap;
    const rest = (o) => (end >= LEN ? [P(LEN, m, y, o)] : [P(end - 0.08, m, y, o), hide(end, m, y)]);
    add('w_' + w, wide, 0, [...(from ? [hide(from - 0.02, m, y, { s: 0.7 })] : []), P(from, m, y, { s: from ? 0.7 : 1, e: BACK }), P(from + 0.16, m, y), ...rest()]);
    add('y_' + w, wide, 0, [hide(t - 0.02, m, y), P(t, m, y, { e: OUT }), P(t + 0.09, m, y - 5, { s: 1.14, e: SOFT }), P(t + 0.28, m, y, { s: 1.04 }), ...rest({ s: 1.04 })]); }); };
// Wurf im Bogen
const arc = (x0, y0, x1, y1, high, t0, t1, spin = 0, s0 = 1, s1 = 1) => Array.from({ length: 9 }, (_, i) => { const u = i / 8; return P(t0 + (t1 - t0) * u, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u - 4 * high * u * (1 - u), { r: spin * u, s: s0 + (s1 - s0) * u }); });

// Unter dem Text läuft das Intro-Video (tools/film.sh), je Liedzeile eine Szene. Hier liegen Text, Münzen und Konfetti darüber.
// 1  Alle jubeln vor der Müllabfuhr
line([['HEY!', 0.3], ['HEY!', b(2) - 0.05]], 60, 0, 1.98, { h: 76 }); line([["LET'S", 1.44], ['GO!', 1.74]], 134, 0, 1.98, { h: 68 });
// 2  Tonnen
line([['PICK', 2.08], ['IT', 2.34], ['UP', 2.56]], 44, 1.99, 3.99, { h: 58 }); line([['SORT', 2.98], ['IT', 3.28], ['RIGHT', 3.5]], 102, 1.99, 3.99, { h: 58 });
// 3  Die Presse schlägt bei 5,02 s auf: Münzen spritzen heraus
line([['TURN', 4.04], ['THAT', 4.28], ['TRASH', 4.5]], 60, 4.0, 5.98); line([['TO', 4.8], ['GOLD', 5.0], ['TONIGHT!', 5.4]], 120, 4.0, 5.98);
for (let i = 0; i < 26; i++) { const side = i % 2 ? 1 : -1, x = 180 + side * (30 + (i * 47) % 170), t = 5.03 + (i % 5) * 0.03 + (i > 14 ? 0.3 : 0); add('muenze', 26 + (i * 7) % 20, 0, [hide(t - 0.01, 180, 440, { s: 0.4 }), ...arc(180 + side * 30, 440, x, 690, 150 + (i * 53) % 130, t, Math.min(5.96, t + 0.8), side * 300, 0.5, 1.15), hide(5.98, x, 690)]); }
// 4  Die Stadt wächst
line([['BUILD', 6.07], ['IT', 6.32], ['UP', 6.54]], 56, 6.01, 7.97); line([['WATCH', 6.94], ['IT', 7.18], ['GROW', 7.4]], 118, 6.01, 7.97);
// 5  Großer Auftritt für den Namen
line([['Recycling-', 7.84]], 62, 8.0, 9.98, { h: 92, max: 316 }); line([['Chaos', b(18)]], 140, 8.0, 9.98, { h: 104 });
line([['HERE', 9.04], ['WE', 9.26], ['GO!', 9.5]], 226, 8.0, 9.98, { h: 58 });
// 6  Alle tanzen, der Hubschrauber fliegt oben durchs Bild: Text darunter
line([['OH', 10.12], ['OH', 10.5], ['OH', 10.92]], 176, 10.0, 12.0, { h: 70, gap: 16 }); line([["LET'S", 11.34], ['RECYCLE!', 11.62]], 244, 10.0, 12.0, { h: 60 });
// 7  Schlussbild mit Konfetti
add('w_Recycling', 262, 0, [hide(12.0, 180, 58, { s: 0.3 }), P(12.02, 180, 58, { s: 0.3, r: -4, e: BACK }), P(12.28, 180, 58, { r: -4 }), P(LEN, 180, 58, { r: -4 })]);
add('y_Chaos', 214, 0, [hide(12.1, 180, 136, { s: 0.3 }), P(12.12, 180, 136, { s: 0.3, r: 3, e: BACK }), P(12.38, 180, 136, { r: 3 }), P(LEN, 180, 136, { r: 3 })]);
line([['HEY!', 12.3]], 222, 12.03, LEN + 1, { h: 66 });
const paper = ['#ffd02e', '#ff3f7a', '#2f9bea', '#ffffff', '#ff8f1c'];
for (let i = 0; i < 40; i++) { const x = 8 + (i * 67) % 346, t = b(26.5) + (i % 5) * 0.05, y = 90 + (i * 89) % 520; add('', 9, 0, [hide(t - 0.01, 180, 210), P(t, 180, 210, { e: OUT }), P(t + 0.32, x, y - 90, { r: 200 }), P(LEN, x + ((i % 3) - 1) * 16, y + 30, { r: 420 + i * 30 })], { c: paper[i % 5], h: 14 }); }

const text = (a) => /^[wy]_/.test(a.s); actors.sort((p, q) => text(p) - text(q)); // Schrift liegt immer oben
actors.forEach((a) => { const l = a.k; if (l[0][0] > 0) l.unshift([0, ...l[0].slice(1, 6), 0, 0]); if (l.at(-1)[0] < LEN) l.push([LEN, ...l.at(-1).slice(1, 7), 0]); for (let i = 1; i < l.length; i++) if (l[i][0] <= l[i - 1][0]) l[i][0] = Math.round((l[i - 1][0] + 0.001) * 1000) / 1000; if (l.at(-1)[0] > LEN) throw new Error('zu lang: ' + a.s); });
writeFileSync(new URL('show.json', dir), JSON.stringify({ len: LEN, w: 360, h: 640, size: sheet.size, at: sheet.at, actors })); console.log(actors.length, 'Figuren', JSON.stringify(actors).length, 'Zeichen');
