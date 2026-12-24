// Ablaufplan der Start-Show: legt jede Bewegung auf Takt und Liedzeilen des Intros und schreibt intro/show.json.
// Browser (web/index.html) und App (game/intro.gd) spielen dieselbe Datei ab. Aufruf: node tools/show.mjs
import { readFileSync, writeFileSync } from 'fs';
const dir = new URL('../intro/', import.meta.url), sheet = JSON.parse(readFileSync(new URL('sheet.json', dir)));
const LEN = 14, BEAT = 60 / 127.6, b = (k) => 0.083 + k * BEAT; // Schlag k in Sekunden
const LIN = 0, OUT = 1, IN = 2, BACK = 3, SOFT = 4; // Bewegungsart bis zum nächsten Punkt
const actors = [], bg = [];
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
// Taucht auf und federt
const pop = (s, w, x, y, t, end, o = {}) => add(s, w, 1, [hide(t - 0.02, x, y, { sx: 0.5, sy: 0.1 }), P(t, x, y, { sx: 0.5, sy: 0.1, e: OUT }), P(t + 0.12, x, y, { sx: 0.86, sy: 1.18, e: SOFT }), P(t + 0.24, x, y, { sx: 1.08, sy: 0.93, e: SOFT }), P(t + 0.36, x, y), ...(o.dance ? dance(x, y, t + 0.45, end) : []), ...(end < LEN ? [P(end - 0.01, x, y), hide(end, x, y)] : [P(LEN, x, y)])]);
// Wippt im Takt
function dance(x, y, from, to, high = 0, odd = 0) { const l = []; for (let k = 0; b(k) < to - 0.12; k++) if (b(k) > from && (k % 2 === odd || !high)) { l.push(P(b(k) - 0.02, x, y, { sx: 1.06, sy: 0.93, e: OUT }), P(b(k) + BEAT * 0.42, x, y - high, { sx: 0.97, sy: 1.04, e: IN }), P(b(k) + BEAT * 0.86, x, y, {})); } return l; }
// Wurf im Bogen
const arc = (x0, y0, x1, y1, high, t0, t1, spin = 0, s0 = 1, s1 = 1) => Array.from({ length: 9 }, (_, i) => { const u = i / 8; return P(t0 + (t1 - t0) * u, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u - 4 * high * u * (1 - u), { r: spin * u, s: s0 + (s1 - s0) * u }); });
const scene = (t, sky, land, from) => bg.push([Math.round(t * 1000) / 1000, sky, land, from]);
const FLOOR = 452, G = [];

// 1  "Hey! Hey! Let's go!" – die Müllabfuhr rollt an
scene(0, '#2f9bea', '#3b3052', 0);
line([['HEY!', 0.3], ['HEY!', b(2) - 0.05]], 124, 0, 1.98, { h: 82 }); line([["LET'S", 1.44], ['GO!', 1.74]], 204, 0, 1.98, { h: 72 });
for (const [s, x, k] of [['p0', 44, 0], ['p3', 316, 1]]) add(s, 42, 1, [P(0, x, 404), ...dance(x, 404, 0, 2, 26, k), P(1.98, x, 404), hide(2.05, x, 404)]);
{ const go = (dx, dy) => [P(0, -170 + dx, FLOOR + dy, { e: OUT }), P(b(2), 176 + dx, FLOOR + dy, { sx: 1, e: SOFT }), P(b(2) + 0.16, 184 + dx, FLOOR + dy, { sx: 0.95, sy: 1.05, e: SOFT }), P(b(2) + 0.34, 180 + dx, FLOOR + dy), P(b(3) - 0.02, 180 + dx, FLOOR + dy, { e: IN }), P(2.05, 520 + dx, FLOOR + dy), hide(2.06, 520 + dx, FLOOR + dy)];
  add('muell', 128, 1, go(-34, -42)); add('lkw', 230, 1, go(0, 0)); }

// 2  "Pick it up, sort it right" – alles fliegt in die richtige Tonne
scene(b(4), '#19b06a', '#0f7a4a', 1);
line([['PICK', 2.08], ['IT', 2.34], ['UP', 2.56]], 104, 1.99, 3.99); line([['SORT', 2.98], ['IT', 3.28], ['RIGHT', 3.5]], 168, 1.99, 3.99);
add('tonne', 118, 1, [hide(2.0, 62, 330), P(2.02, 62, 330, { s: 0.3, e: BACK }), P(2.26, 62, 330), P(b(5) - 0.1, 62, 330, { e: BACK }), P(b(5) + 0.1, 62, 322, { r: 24 }), ...[5.5, 6, 6.5, 7, 7.5].flatMap((k) => [P(b(k), 62, 318, { r: 32 }), P(b(k) + 0.1, 62, 324, { r: 22 })]), P(3.95, 62, 326, { r: 24 }), hide(4.03, 62, 326)]);
const bins = [58, 139, 220, 301], fall = [['flasche', 0, 30], ['dose', 1, 28], ['zeitung', 2, 46], ['glas', 3, 36], ['becher', 0, 38], ['karton', 2, 46]];
fall.forEach(([s, i, w], n) => { const t = b(5 + n * 0.5), e = t + 0.42; add(s, w, 0, [hide(t - 0.01, 92, 296, { s: 0.5 }), ...arc(92, 296, bins[i], 392, 62 + i * 8, t, e, 300, 0.7, 1), hide(e + 0.02, bins[i], 402)]); });
bins.forEach((x, i) => add('b' + i, 76, 1, [hide(2.0, x, 498), ...[P(2.04 + i * 0.05, x, 640, { e: BACK }), P(2.34 + i * 0.05, x, 498)], ...fall.flatMap(([, j], n) => j === i ? [P(b(5 + n * 0.5) + 0.4, x, 498, { e: OUT }), P(b(5 + n * 0.5) + 0.48, x, 498, { sx: 1.12, sy: 0.86, e: BACK }), P(b(5 + n * 0.5) + 0.66, x, 498)] : []), P(3.98, x, 498), hide(4.04, x, 498)]));

// 3  "Turn that trash to gold tonight!" – die Presse macht Gold
scene(b(8) + 0.1, '#7a3ff2', '#4d22ad', 2);
line([['TURN', 4.04], ['THAT', 4.28], ['TRASH', 4.5]], 96, 4.0, 6.0); line([['TO', 4.8], ['GOLD', 5.0], ['TONIGHT!', 5.4]], 158, 4.0, 6.0);
const slam = b(10.5), px = 180, py = 500; // der stärkste Schlag im Lied
add('muell', 122, 1, [hide(3.98, px, 470), P(4.02, px, 300, { s: 0.6, e: IN }), P(4.26, px, 474), P(4.32, px, 474, { sx: 1.1, sy: 0.85, e: OUT }), P(4.44, px, 474), P(slam - 0.03, px, 474, { e: IN }), P(slam + 0.02, px, 474, { sx: 1.15, sy: 0.25 }), hide(slam + 0.03, px, 474)]);
add('ballen0', 92, 1, [hide(slam + 0.01, px, 474), P(slam + 0.02, px, 474, { sx: 1.25, sy: 0.4, e: BACK }), P(slam + 0.3, px, 474), ...arc(px, 474, 420, 440, 70, b(12), b(12) + 0.42, 120), hide(6.16, 420, 440)]);
{ const up = 398, mid = 414, low = 440, o = { e: IN }; add('platte', 104, 1, [hide(3.98, px, up), P(4.02, px, up), P(b(9.5), px, up, { e: SOFT }), P(b(9.5) + 0.14, px, mid, { e: SOFT }), P(b(10), px, up - 4, o), P(slam, px, low, { e: OUT }), P(slam + 0.12, px, low - 6), P(slam + 0.2, px, low - 4, { e: SOFT }), P(slam + 0.6, px, up), P(6.02, px, up), hide(6.12, px, up)]); }
add('press', 196, 1, [hide(3.98, px, py), P(4.0, px, py + 200, { e: BACK }), P(4.24, px, py), P(slam, px, py, { e: OUT }), P(slam + 0.07, px, py, { sx: 1.05, sy: 0.95, e: BACK }), P(slam + 0.3, px, py), P(6.02, px, py), hide(6.12, px, py)]);
for (let i = 0; i < 14; i++) { const side = i % 2 ? 1 : -1, x = px + side * (50 + (i * 37) % 120), t = slam + (i % 4) * 0.05 + (i > 7 ? 0.42 : 0); add('muenze', 30 + (i * 7) % 14, 0, [hide(t - 0.01, px, 440), ...arc(px + side * 24, 440, x, 560, 170 + (i * 53) % 90, t, t + 0.72, side * 260), hide(t + 0.73, x, 560)]); }

// 4  "Build it up, watch it grow" – die Stadt wächst auf jeden Schlag
scene(b(12.5) + 0.02, '#58c8ff', '#4fbf45', 3);
line([['BUILD', 6.07], ['IT', 6.32], ['UP', 6.54]], 104, 6.01, 7.78); line([['WATCH', 6.94], ['IT', 7.18], ['GROW', 7.4]], 168, 6.01, 7.78);
pop('kuppel', 128, 66, 330, b(13.5), 7.8); pop('presse5', 128, 296, 336, b(14), 7.8);
{ const x = 180, y = 446, g = [b(12.5) + 0.08, b(13), b(14.5), 7.8]; ['halle1', 'halle3', 'halle5'].forEach((s, i) => pop(s, [128, 158, 196][i], x, y, g[i], g[i + 1] + (i < 2 ? 0.05 : 0))); }
pop('wasch', 132, 64, 492, b(15), 7.8); pop('robo', 132, 300, 492, b(15.5), 7.8); pop('d5', 84, 184, 528, b(16), 7.8);

// 5  "Recycling-Chaos, here we go!" – großer Auftritt für den Namen
scene(b(16.5), '#ff8f1c', '#d9650a', 0);
const ring = [['flasche', 34], ['muenze', 40], ['dose', 32], ['karton', 50], ['glas', 38], ['muenze', 40], ['becher', 42], ['zeitung', 50]];
ring.forEach(([s, w], i) => { const l = [], t0 = b(18); for (let k = 0; k <= 12; k++) { const t = t0 + (10.02 - t0) * k / 12, a = (i / 8 + (k / 12) * 0.62) * Math.PI * 2, r = 1 - (1 - Math.min(1, k / 3)) ** 3; l.push(P(t, 180 + Math.cos(a) * 158 * r, 226 + Math.sin(a) * 134 * r, { r: 40 * Math.sin(a * 2), s: 0.3 + 0.7 * r })); } add(s, w, 0, [hide(t0 - 0.02, 180, 226, { s: 0.2 }), l, hide(10.06, 180, 226)]); });
line([['Recycling-', 7.84]], 180, 7.79, 10.05, { h: 92, max: 310 }); line([['Chaos', b(18)]], 262, 7.79, 10.05, { h: 104 });
line([['HERE', 9.04], ['WE', 9.26], ['GO!', 9.5]], 392, 7.79, 10.05, { h: 62 });
[['polizei', 104, 8.6], ['auto', 104, 8.95]].forEach(([s, w, t]) => add(s, w, 1, [hide(t - 0.01, -80, 486), P(t, -80, 486), P(t + 1.25, 450, 486), hide(t + 1.26, 450, 486)]));

// 6  "Oh-oh-oh! Let's recycle!" – alle tanzen
scene(b(21) + 0.1, '#ff3f7a', '#b51e55', 1);
line([['OH', 10.12], ['OH', 10.5], ['OH', 10.92]], 132, 10.04, 12.28, { h: 74, gap: 16 }); line([["LET'S", 11.34], ['RECYCLE!', 11.62]], 212, 10.04, 12.28);
[['mia', 0], ['p0', 1], ['p3', 2], ['p4', 3]].forEach(([s, i]) => { const x = 54 + i * 84, y = 500; add(s, 54, 1, [hide(10.08, x, y), P(10.1 + i * 0.04, x, 700, { e: BACK }), P(10.36 + i * 0.04, x, y), ...dance(x, y, 10.42, 12.2, 34, i % 2), P(12.24, x, y), hide(12.32, x, y)]); });
add('heli', 120, 0, [hide(10.29, -90, 70), P(10.3, -90, 70, { r: 6 }), P(12.2, 450, 44, { r: 6 }), hide(12.21, 450, 44)]);

// 7  "Hey!" – Schlussbild, bleibt stehen, bis das Spiel bereit ist
scene(b(26), '#1b9e45', '#12803a', 2);
const end = (s, w, x, y, t) => pop(s, w, x, y, t, LEN);
end('kuppel', 116, 58, 356, b(26) + 0.02); end('presse5', 116, 302, 356, b(26) + 0.04); end('halle5', 176, 180, 372, b(26) + 0.06);
add('w_Recycling', 246, 0, [hide(b(26), 180, 104, { s: 0.3 }), P(b(26) + 0.02, 180, 104, { s: 0.3, r: -4, e: BACK }), P(b(26) + 0.26, 180, 104, { r: -4 }), P(LEN, 180, 104, { r: -4 })]);
add('y_Chaos', 206, 0, [hide(b(26.5) - 0.02, 180, 178, { s: 0.3 }), P(b(26.5), 180, 178, { s: 0.3, r: 3, e: BACK }), P(b(26.5) + 0.26, 180, 178, { r: 3 }), P(LEN, 180, 178, { r: 3 })]);
line([['HEY!', b(26.5)]], 252, b(26) + 0.05, LEN + 1, { h: 58 });
{ const drive = (dx, dy) => [hide(b(26), -160 + dx, FLOOR + dy), P(b(26) + 0.01, -160 + dx, FLOOR + dy, { e: OUT }), P(b(27.5), 186 + dx, FLOOR + dy, { e: SOFT }), P(b(27.5) + 0.2, 180 + dx, FLOOR + dy), P(LEN, 180 + dx, FLOOR + dy)]; add('ballen0', 56, 1, drive(-58, -36)); add('ballen2', 56, 1, drive(-10, -34)); add('lkw', 206, 1, drive(0, 0)); }
[['mia', 34, 474, 0], ['p0', 74, 486, 1], ['p3', 290, 486, 0], ['p4', 328, 474, 1]].forEach(([s, x, y, k]) => add(s, 40, 1, [hide(b(26) + 0.1, x, y), P(b(26) + 0.12, x, y, { sy: 0.2, e: BACK }), P(b(26) + 0.36, x, y), ...dance(x, y, b(26.9), 13.6, 24, k), P(LEN, x, y)]));
const paper = ['#ffd02e', '#ff3f7a', '#2f9bea', '#ffffff', '#ff8f1c'];
for (let i = 0; i < 26; i++) { const x = 12 + (i * 67) % 340, t = b(26.5) + (i % 5) * 0.05, y = 60 + (i * 89) % 330; add('', 9, 0, [hide(t - 0.01, 180, 150), P(t, 180, 150, { e: OUT }), P(t + 0.32, x, y - 60, { r: 200 }), P(LEN, x + ((i % 3) - 1) * 12, y, { r: 420 + i * 30 })], { c: paper[i % 5], h: 14 }); }

const text = (a) => /^[wy]_/.test(a.s); actors.sort((p, q) => text(p) - text(q)); // Schrift liegt immer oben
actors.forEach((a) => { const l = a.k; if (l[0][0] > 0) l.unshift([0, ...l[0].slice(1, 6), 0, 0]); if (l.at(-1)[0] < LEN) l.push([LEN, ...l.at(-1).slice(1, 7), 0]); for (let i = 1; i < l.length; i++) if (l[i][0] <= l[i - 1][0]) l[i][0] = Math.round((l[i - 1][0] + 0.001) * 1000) / 1000; if (l.at(-1)[0] > LEN) throw new Error('zu lang: ' + a.s); });
writeFileSync(new URL('show.json', dir), JSON.stringify({ len: LEN, w: 360, h: 640, size: sheet.size, at: sheet.at, bg, actors })); console.log(actors.length, 'Figuren', JSON.stringify(actors).length, 'Zeichen');
