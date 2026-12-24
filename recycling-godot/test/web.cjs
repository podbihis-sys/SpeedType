// Prüft die gebaute Browser-Fassung auf einem nachgestellten Handy: Laden mit Zähler, Name eintippen, speichern. OUT=Ordner für Bilder
const http = require('http'), fs = require('fs'), path = require('path'), { chromium } = require('playwright'), dir = path.join(__dirname, '../web/dist'), out = process.env.OUT;
let bad = 0; const ok = (t, v, x = '') => { console.log(v ? 'ok  ' : 'FEHL', t, x); if (!v) bad++; };
let slow = true, broken = false; const type = { html: 'text/html', js: 'text/javascript', png: 'image/png' };
const srv = http.createServer(async (q, r) => {
  const f = path.join(dir, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!fs.existsSync(f) || (broken && f.endsWith('.gz'))) return r.writeHead(404).end();
  r.writeHead(200, { 'Content-Type': type[f.split('.').pop()] || 'application/octet-stream' }); const d = fs.readFileSync(f); if (!slow || !f.endsWith('.gz')) return r.end(d);
  for (let i = 0; i < d.length; i += 1.2e6) { r.write(d.subarray(i, i + 1.2e6)); await new Promise((n) => setTimeout(n, 150)); } r.end();
}).listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true }), log = [], shot = async (n) => out && p.screenshot({ path: path.join(out, n + '.jpg'), type: 'jpeg' });
  p.on('pageerror', (e) => log.push(e.message)); p.on('console', (m) => m.type() === 'error' && log.push(m.text().slice(0, 200)));
  const url = 'http://localhost:' + srv.address().port, gone = () => p.waitForFunction(() => !document.getElementById('load'), null, { timeout: 50000 }), text = () => p.textContent('#text');
  await p.addInitScript(() => { const l = window.__lkw = []; const f = () => { const q = document.getElementById('lane'); if (q) { const r = q.firstElementChild.getBoundingClientRect(); l.push([r.x, r.y]); } requestAnimationFrame(f); }; requestAnimationFrame(f); });
  await p.goto(url); await p.waitForTimeout(600); const a = await text(); await shot('laden1'); await p.waitForTimeout(700); const c = await text(); await shot('laden2');
  const num = (s) => +(/^([\d,]+) \/ ([\d,]+) MB heruntergeladen$/.exec(s)?.[1] || 'x').replace(',', '.'), all = fs.statSync(path.join(dir, 'engine.gz')).size + fs.statSync(path.join(dir, 'data.gz')).size;
  ok('Zähler läuft', num(c) > num(a), a + '  dann  ' + c); ok('Gesamtgröße stimmt', c.includes((all / 1e6).toFixed(1).replace('.', ',') + ' MB'));
  await p.waitForFunction((n) => document.getElementById('text')?.textContent.startsWith('Fertig'), null, { timeout: 20000 }); await gone(); ok('startet', true);
  const lkw = await p.evaluate(() => window.__lkw), back = lkw.filter((q, i) => i && q[0] < lkw[i - 1][0]).length, hop = new Set(lkw.map((q) => Math.round(q[1] * 10))).size; ok('LKW fährt nur vorwärts, hüpft nicht', !back && hop === 1 && lkw.at(-1)[0] - lkw[0][0] > 200, `${lkw.length} Bilder, rückwärts ${back}, Höhen ${hop} ` + JSON.stringify(lkw.filter((q, i) => i && (q[0] < lkw[i - 1][0] || q[1] !== lkw[i - 1][1]))));
  await p.waitForSelector('#name:not([hidden])', { timeout: 15000 }); await p.waitForTimeout(500); const box = await p.locator('#name').boundingBox(); await shot('name1');
  await p.touchscreen.tap(box.x + box.width / 2, box.y + box.height / 2); ok('Antippen öffnet echtes Textfeld', await p.evaluate(() => document.activeElement.id === 'name')); await p.keyboard.type('Jürgen'); await p.waitForTimeout(700); await shot('name2');
  await p.touchscreen.tap(195, box.y + box.height + 45); await p.waitForTimeout(1500); await shot('name3'); ok('Name angenommen', await p.evaluate(() => document.getElementById('name').hidden));
  await p.waitForTimeout(9000); slow = false; await p.reload(); await gone(); await p.waitForTimeout(2500); await shot('name4'); ok('Name nach Neuladen gespeichert', await p.evaluate(() => document.getElementById('name').hidden));
  await p.touchscreen.tap(195, 740); await p.waitForTimeout(1800); const cdp = await p.context().newCDPSession(p), touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
  await touch('touchStart', 195, 500); for (let i = 1; i < 9; i++) { await touch('touchMove', 195, 500 + i * 6); await p.waitForTimeout(40); } await touch('touchEnd'); await p.waitForTimeout(1500); await shot('tipp0');
  await touch('touchStart', 90, 385); for (const d of [3, 6, 4]) { await touch('touchMove', 90 + d, 385 + d); await p.waitForTimeout(30); } await touch('touchEnd'); await p.waitForTimeout(1500); await shot('tipp1');
  await p.context().setOffline(true); await p.waitForTimeout(1500); await shot('offline1'); await p.context().setOffline(false);
  const q = await b.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true }), n = await q.newPage(); await n.goto(url); await n.waitForSelector('#name:not([hidden])', { timeout: 40000 }); await n.tap('#name'); await n.keyboard.type('Mo'); await n.keyboard.press('Enter'); await n.waitForTimeout(1200); ok('Eingabetaste bestätigt', await n.evaluate(() => document.getElementById('name').hidden));
  ok('keine Fehler', !log.length, log.join(' | ')); broken = true; await n.reload(); await n.waitForSelector('#again:not([hidden])', { timeout: 15000 }); ok('Abbruch zeigt Knopf', (await n.textContent('#text')).includes('Verbindung')); if (out) await n.screenshot({ path: path.join(out, 'fehler.jpg'), type: 'jpeg' });
  console.log('FEHLER:', bad); await b.close(); srv.close(); process.exit(bad ? 1 : 0);
});
