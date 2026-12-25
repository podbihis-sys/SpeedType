// Einführung: Mia zeigt Schritt für Schritt, was es alles gibt
const $ = (id) => document.getElementById(id);
export function createTour({ save, store, audio, tags, pick, sheet, focus, home, give, free, spots, rewrite }) {
  const need = (n) => { if (save.coins < n) give(n - Math.floor(save.coins)); };
  // at: Element oder Schild zum Hervorheben, done: Schritt endet von selbst, sonst mit „Weiter“
  const STEPS = [
    { text: () => `Hallo ${save.name}! Willkommen auf deinem Recyclinghof! Ich bin Mia und zeige dir kurz, was es hier alles gibt.`, go: () => home(spots.HOME), next: 'Los geht’s' },
    { text: 'Das ist deine Sortierhalle. Tippe auf das Schild, dann läuft das Band und der Müll wird sortiert.', at: () => tags.get('sort'), go: () => { focus('sort', 0.62); base = save.earned; }, done: () => save.earned > base },
    { text: 'Deine ersten Münzen! Ich lege noch welche dazu. Baue die Halle zweimal aus, dann verdient sie mehr.', at: () => $('build'), go: () => { need(40); focus('sort', 0.62); pick('sort'); base = save.halls.sort; }, done: () => save.halls.sort >= base + 2 },
    { text: 'Jetzt ein Automat: Roboterarme sortieren dann allein, auch wenn du weg bist.', at: () => $('robot'), go: () => { need(100); focus('sort', 0.62); pick('sort'); }, done: () => save.auto.sort },
    { text: 'Hier baust du weitere Hallen. Insgesamt sind es 12, jede hat ihr eigenes Sortierband.', at: () => tags.get('press'), go: () => { pick(''); focus('press', 0.62); } },
    { text: 'Das ist der Stadtpark. Bänke, Laternen und alles andere bringen mehr Verdienst. Mit mehr Stufen kommen neue dazu und sie sehen anders aus.', go: () => { pick(''); home(spots.PARK); } },
    { text: 'Hier kaufst du Automaten, LKW und die Nachtschicht.', at: () => $('tabteam'), go: () => home(spots.HOME) },
    { text: 'In der Schicht sortierst du selbst und verdienst viele Münzen auf einmal.', at: () => $('tabshift') },
    { text: 'Damit verdienst du 2 Stunden lang doppelt.', at: () => $('boost') },
    { text: 'Hier warten drei Nebenaufgaben. Schaffst du alle, öffnest du die Truhe.', at: () => $('side') },
    { text: 'Später reist du hier in andere Welten: Strand, Wüste, Winter und Mond.', at: () => $('world') },
    { text: 'Mit der Karte siehst du die ganze Stadt. Mit zwei Fingern kannst du zoomen.', at: () => $('map') },
    { text: 'Ab und zu kommen Investoren mit Geld oder jemand braucht deine Hilfe. Dann erscheint oben eine Nachricht. Tippe darauf und du bist direkt bei der Person.', go: () => home(spots.HOME) },
    { text: 'Hier steht immer dein nächstes Ziel. Wenn es grün ist, hol dir die Belohnung. Viel Spaß!', at: () => $('quest'), next: 'Spielen' },
  ];
  let i = -1, base = 0, lost = 0, shown = 0;
  function show(k) {
    i = k; lost = 0; shown = 0; const s = STEPS[k]; $('coach').hidden = !s;
    if (!s) { i = -1; save.tour = true; store(); pick(''); home(spots.HOME); return; }
    s.go?.(); $('coach').classList.toggle('info', !s.done); $('coachtext').textContent = typeof s.text === 'function' ? s.text() : s.text; $('coachstep').textContent = `${k + 1} von ${STEPS.length}`;
    $('coachnext').hidden = !!s.done; $('coachnext').textContent = s.next || 'Weiter'; rewrite(); place();
  }
  function place() {
    const s = STEPS[i], e = s.at?.(), b = $('bubble'), ring = $('ring'), h = b.offsetHeight, H = innerHeight;
    const on = e && !e.closest('[hidden]') && e.style.visibility !== 'hidden', r = on && e.getBoundingClientRect(), g = 6;
    if (on) { ring.style.cssText = `width:${r.width + g * 2}px;height:${r.height + g * 2}px;transform:translate(${r.left - g}px,${r.top - g}px)`; } else ring.style.cssText = 'width:0;height:0;border:0;transform:translate(-50px,-50px)';
    if (!on && e) return false;
    // Sprechblase nie über das gezeigte Teil legen
    const plot = $('plot').getBoundingClientRect(), low = $('dock').contains(e) && plot.height ? plot.top : on ? r.top : 0;
    const y = !on || (r.bottom < H / 2 && r.bottom + h < H - 130) ? H - h - 100 : r.top > H / 2 ? Math.max(8, low - h - 22) : Math.min(H - h - 12, r.bottom + 22);
    // Flacher Bildschirm: neben das Schild statt darunter
    const side = !!on && H < 500 && !$('dock').contains(e) && !$('goals').contains(e); b.classList.toggle('side', side);
    if (side) { b.style.left = r.left + r.width / 2 > innerWidth / 2 ? '162px' : `${innerWidth - 162}px`; b.style.transform = `translate(-50%, ${Math.max(80, H - b.offsetHeight - 70)}px)`; }
    else { b.style.left = ''; b.style.transform = `translate(-50%, ${Math.round(y)}px)`; }
    return true;
  }
  $('coachnext').onclick = () => { audio.wake(); audio.fx('tap'); show(i + 1); };
  $('coachskip').onclick = () => { audio.wake(); audio.fx('tap'); show(STEPS.length); };
  return {
    get on() { return i >= 0; }, get step() { return i; }, steps: STEPS.length,
    start() { sheet(''); show(0); },
    update(dt) {
      if (i < 0) return; const s = STEPS[i]; shown += dt;
      if (s.done?.() && shown > 0.3) return show(i + 1);
      if (place()) lost = 0; else if ((lost += dt) > 1.5) { lost = 0; const b = base; s.go?.(); base = b; } // weggewischt: zurückführen
    },
  };
}
