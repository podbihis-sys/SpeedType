// Ton: echte Aufnahmen (sounds/) plus Musik, die mit dem Band schneller wird.
const FILES = ['glass1', 'glass2', 'metal1', 'metal2', 'paper1', 'paper2', 'plastic1', 'plastic2', 'slam', 'air', 'spill', 'bell', 'machine',
  ...['glass', 'metal', 'paper', 'plastic'].flatMap((m) => [`crush_${m}1`, `crush_${m}2`])];
const hz = (n) => 440 * 2 ** ((n - 69) / 12);
// Vier Takte, warme Akkorde. Alle Spieltöne liegen in derselben Tonart (C-Dur-Pentatonik).
const CHORDS = [[48, 64, 67, 71, 74], [45, 64, 67, 72, 76], [41, 65, 69, 72, 76], [43, 62, 67, 71, 74]];
const RIFF = [1, -1, 3, -1, 2, -1, 4, 3, -1, 2, -1, 3, 1, -1, 4, -1];
const PENTA = [0, 2, 4, 7, 9];

export function createAudio() {
  let ac, master, fx, music, room, noise, hum, timer, on = true;
  let step = 0, next = 0, speed = 1, layer = 0, humAt = 0;
  const buf = {};

  function init() {
    ac = new (window.AudioContext || window.webkitAudioContext)();
    const comp = ac.createDynamicsCompressor();
    comp.threshold.value = -14; comp.ratio.value = 4; comp.release.value = 0.18;
    master = ac.createGain(); master.gain.value = 0.9; master.connect(comp).connect(ac.destination);
    fx = ac.createGain(); fx.connect(master);
    music = ac.createGain(); music.gain.value = 0.5; music.connect(master);
    // Kurzer Raumhall, damit nichts trocken klingt
    const ir = ac.createBuffer(2, ac.sampleRate * 1.1, ac.sampleRate);
    for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length) ** 3.5; }
    room = ac.createConvolver(); room.buffer = ir;
    const wet = ac.createGain(); wet.gain.value = 0.22; room.connect(wet).connect(master);
    noise = ac.createBuffer(1, ac.sampleRate * 0.3, ac.sampleRate);
    const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    for (const f of FILES) {
      fetch(`sounds/${f}.mp3`).then((r) => r.arrayBuffer()).then((a) => new Promise((ok, no) => ac.decodeAudioData(a, ok, no)))
        .then((b) => { buf[f] = b; if (f === 'machine') startHum(); }).catch(() => {});
    }
    next = ac.currentTime + 0.1;
    timer = setInterval(schedule, 50);
  }

  function startHum() {
    const s = ac.createBufferSource(); s.buffer = buf.machine; s.loop = true;
    s.loopStart = 0.2; s.loopEnd = s.buffer.duration - 0.2;
    hum = { s, g: ac.createGain() }; hum.g.gain.value = 0;
    s.connect(hum.g).connect(master); s.start(); humAt = 0;
  }

  function play(name, { vol = 1, rate = 1, at = 0, pan = 0, wet = 0.5 } = {}) {
    if (!ac || !on || !buf[name]) return;
    const s = ac.createBufferSource(), g = ac.createGain();
    s.buffer = buf[name]; s.playbackRate.value = rate * (0.95 + Math.random() * 0.1); g.gain.value = vol;
    let out = g;
    if (ac.createStereoPanner) { out = ac.createStereoPanner(); out.pan.value = pan; g.connect(out); }
    s.connect(g); out.connect(fx);
    const w = ac.createGain(); w.gain.value = wet; out.connect(w).connect(room);
    s.start(ac.currentTime + at);
  }

  // Marimba: Grundton plus kurzer heller Anschlag
  function mallet(n, t, vol, dest, len = 0.5) {
    for (const [m, v, l] of [[1, 1, len], [3.93, 0.28, len * 0.28], [9.2, 0.08, 0.05]]) {
      const o = ac.createOscillator(), g = ac.createGain();
      o.frequency.value = hz(n) * m;
      g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(vol * v, t + 0.004); g.gain.exponentialRampToValueAtTime(0.0001, t + l);
      o.connect(g); g.connect(dest); if (m === 1) g.connect(room);
      o.start(t); o.stop(t + l + 0.02);
    }
  }
  function bass(n, t) {
    const o = ac.createOscillator(), f = ac.createBiquadFilter(), g = ac.createGain();
    o.type = 'triangle'; o.frequency.value = hz(n); f.frequency.value = 420;
    g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.42, t + 0.012); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.34);
    o.connect(f).connect(g).connect(music); o.start(t); o.stop(t + 0.36);
  }
  function kick(t, vol, dest) {
    const o = ac.createOscillator(), g = ac.createGain();
    o.frequency.setValueAtTime(130, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.11);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.24);
    o.connect(g).connect(dest); o.start(t); o.stop(t + 0.26);
  }
  function shaker(t, vol, freq = 7500, len = 0.05) {
    const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
    s.buffer = noise; f.type = 'highpass'; f.frequency.value = freq;
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
    s.connect(f).connect(g).connect(music); s.start(t, Math.random() * 0.2, len + 0.02);
  }

  // layer 0: Menü, 1: Spiel, 2: Endspurt
  function schedule() {
    if (!on || ac.state !== 'running') return;
    if (next < ac.currentTime) next = ac.currentTime + 0.05;
    while (next < ac.currentTime + 0.16) {
      const i = step % 16, bar = Math.floor(step / 16) % 4, ch = CHORDS[bar], t = next;
      const r = RIFF[(i + bar * 2) % 16];
      if (r > 0 && (layer || i % 4 === 0 || i % 8 === 6)) mallet(ch[r], t, i % 4 ? 0.13 : 0.19, music);
      if (layer) {
        if (i === 0 || i === 6 || i === 10) bass(ch[0] - 12 + (i === 10 ? 7 : 0), t);
        if (i % 4 === 0) kick(t, i % 8 ? 0.34 : 0.5, music);
        shaker(t, i % 4 === 2 ? 0.13 : 0.045);
        if (i % 8 === 4) shaker(t, 0.2, 2200, 0.1);
      }
      if (layer > 1 && i % 2 === 0) mallet(ch[1 + ((i / 2) % 4)] + 12, t, 0.07, music, 0.25);
      next += 60 / (100 * speed) / 4 * (i % 2 ? 0.92 : 1.08); // leichter Swing
      step++;
    }
  }

  const duck = () => { const t = ac.currentTime; music.gain.cancelScheduledValues(t); music.gain.setValueAtTime(0.16, t); music.gain.linearRampToValueAtTime(0.5, t + 0.5); };
  const two = (n) => n + (Math.random() < 0.5 ? 1 : 2);

  const FX = {
    sort(e, pan) {
      play(two(e.mat), { vol: e.mat === 'paper' ? 0.9 : 0.6, pan, at: 0.2 });
      const k = Math.min(e.combo - 1, 14);
      mallet(72 + PENTA[k % 5] + 12 * Math.floor(k / 5), ac.currentTime + 0.2, 0.2, fx);
    },
    full(e, pan) { mallet(84, ac.currentTime + 0.3, 0.16, fx, 0.3); mallet(91, ac.currentTime + 0.4, 0.16, fx, 0.4); play('air', { vol: 0.25, pan, at: 0.25, rate: 1.4 }); },
    press(e, pan) {
      duck();
      play('air', { vol: 0.5, pan });
      kick(ac.currentTime + 0.15, 0.9, fx);
      play('slam', { vol: 0.95, pan, at: 0.14, rate: 0.8 });
      play(`crush_${e.mat}1`, { vol: 0.95, pan, at: 0.15 });
      play(`crush_${e.mat}2`, { vol: 0.75, pan, at: 0.19, rate: 0.9 });
      play('air', { vol: 0.3, pan, at: 0.5, rate: 0.7 });
    },
    wrong(e, pan) { play('slam', { vol: 0.5, pan, at: 0.18, rate: 1.3 }); mallet(51, ac.currentTime + 0.18, 0.35, fx, 0.3); mallet(50, ac.currentTime + 0.3, 0.35, fx, 0.45); },
    spill() { play('spill', { vol: 0.8, pan: 0.7, at: 0.25 }); mallet(48, ac.currentTime + 0.2, 0.35, fx, 0.4); },
    hazard() { play('air', { vol: 0.4 }); play('metal2', { vol: 0.5, at: 0.25 }); mallet(79, ac.currentTime + 0.2, 0.2, fx); mallet(86, ac.currentTime + 0.28, 0.2, fx); },
    split() { play('plastic1', { vol: 0.8 }); play('metal1', { vol: 0.35, at: 0.04, rate: 1.5 }); mallet(81, ac.currentTime + 0.05, 0.18, fx); },
    turbo() { [72, 76, 79, 84].forEach((n, i) => mallet(n, ac.currentTime + i * 0.06, 0.16, fx, 0.3)); play('air', { vol: 0.4, rate: 0.8 }); },
    cash() { play('bell', { vol: 0.35, rate: 1.5 }); [88, 91, 96].forEach((n, i) => mallet(n, ac.currentTime + i * 0.05, 0.13, fx, 0.25)); },
    won() { [60, 64, 67, 72, 76, 79, 84].forEach((n, i) => mallet(n, ac.currentTime + 0.1 + i * 0.085, 0.28, fx, 0.9)); play('bell', { vol: 0.35, at: 0.75 }); },
    land() { play('slam', { vol: 0.7, rate: 0.7 }); play('bell', { vol: 0.3, at: 0.05, rate: 1.2 }); },
    lost() { [67, 64, 60, 55].forEach((n, i) => mallet(n, ac.currentTime + i * 0.16, 0.26, fx, 0.6)); },
    siren() { for (let i = 0; i < 6; i++) { const o = ac.createOscillator(), f = ac.createBiquadFilter(), g = ac.createGain(), t = ac.currentTime + i * 0.42; o.type = 'sawtooth'; o.frequency.value = i % 2 ? 585 : 440; f.frequency.value = 1300; g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.07, t + 0.03); g.gain.setValueAtTime(0.07, t + 0.36); g.gain.linearRampToValueAtTime(0.0001, t + 0.42); o.connect(f).connect(g); g.connect(fx); g.connect(room); o.start(t); o.stop(t + 0.44); } },
    tap() { mallet(76, ac.currentTime, 0.18, fx, 0.2); },
  };

  return {
    wake() {
      if (!on) return;
      try { if (!ac) init(); if (ac.state !== 'running') ac.resume().catch(() => {}); } catch { /* ohne Ton weiterspielen */ }
    },
    enable(v) { on = v; if (ac) { if (v) { next = 0; this.wake(); } else ac.suspend().catch(() => {}); } },
    sleep() { ac?.suspend().catch(() => {}); },
    fx(name, e = {}, pan = 0) { if (ac && on && ac.state === 'running') FX[name]?.(e, pan); },
    mood(l, v = 1) {
      const same = l === layer && Math.abs(v - humAt) < 0.02;
      layer = l; speed = v;
      if (hum && !same) {
        humAt = v; hum.g.gain.setTargetAtTime(l ? 0.16 : 0, ac.currentTime, 0.3); hum.s.playbackRate.value = 0.8 * v; }
    },
    get loaded() { return Object.keys(buf).length; },
  };
}
