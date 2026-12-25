// Personen, die ab und zu auftauchen und um Hilfe bitten
export const PEOPLE = [
  ['Oma Erna', '#ff4f86', '#f2c29b'], ['Herr Yilmaz', '#2f86ea', '#c98d62'], ['Lina', '#ffbf1f', '#f2c29b'], ['Bürgermeister Kurt', '#22304a', '#e3a878'], ['Amara', '#a35bff', '#8d5a3b'], ['Postbote Ben', '#ff8f1c', '#e3a878'],
];
const BINS = ['Gelbe Tonne', 'Papiertonne', 'Glascontainer', 'Restmüll'];
export const QUIZ = [
  ['Joghurtbecher', 0], ['alte Zeitung', 1], ['leeres Marmeladenglas', 2], ['Kassenbon', 3], ['Konservendose', 0], ['zerbrochenes Trinkglas', 3], ['Eierkarton aus Pappe', 1],
  ['leere Shampooflasche', 0], ['Backpapier', 3], ['Weinflasche ohne Pfand', 2], ['Milchkarton', 0], ['kaputte Tasse', 3], ['Versandkarton', 1],
];
const CREW = { fire: ['Feuerwehrfrau Lea', '#e02418', '#f2c29b'], chase: ['Polizist Cem', '#1c4fd8', '#c98d62'], invest: [['Frau Goldmann', '#c79200', '#e3a878'], ['Herr Reich', '#22304a', '#f2c29b'], ['Frau Okoye', '#6b35d9', '#8d5a3b']] };
// Zwei von drei Besuchen sind Investoren (Werbung), dazwischen eine Aufgabe mit kleiner Belohnung
export const ORDER = ['quiz', 'fire', 'clean', 'chase', 'grow'].flatMap((m) => ['invest', 'invest', m]);
export const thanks = (rate) => Math.max(20, Math.ceil(rate * 15)); // 15 Sekunden Verdienst, mit Werbung mal fünf
export function crew(k) { const c = CREW[ORDER[k % ORDER.length]]; return !c ? PEOPLE[Math.floor(k / 3) % PEOPLE.length] : Array.isArray(c[0]) ? c[(k - Math.floor(k / 3)) % c.length] : c; }
// Angebot der Investoren: 15 Minuten Verdienst, wächst also mit dem Spielstand
export const offer = (rate) => Math.max(250, Math.ceil(rate * 900));
// Liefert einen Auftrag: quiz (Frage), clean (Müll), grow (ausbauen), fire (löschen), chase (Auto stoppen), invest (Werbung ansehen)
export function makeJob(k, rng = Math.random) {
  const kind = ORDER[k % ORDER.length];
  if (kind === 'quiz') { const [what, right] = QUIZ[Math.floor(rng() * QUIZ.length)]; return { kind, what, right, answers: BINS, ask: `Hilf mir kurz: Wohin gehört das? ${what[0].toUpperCase()}${what.slice(1)}` }; }
  if (kind === 'clean') return { kind, need: 8, secs: 45, ask: 'Im Park liegt Müll auf der Wiese! Sammelst du die 8 Teile in 45 Sekunden ein?', text: 'Tippe den Müll im Park an' };
  if (kind === 'fire') return { kind, need: 8, secs: 60, ask: 'Im Wohnhaus brennt es! Tippe auf die Flammen und hilf uns löschen.', text: 'Tippe auf die Flammen' };
  if (kind === 'chase') return { kind, need: 5, secs: 60, ask: 'Ein Müllsünder kippt Müll auf die Straße und flieht! Tippe 5-mal auf sein Auto, dann stoppen wir ihn.', text: 'Tippe auf das Auto' };
  if (kind === 'invest') return { kind };
  return { kind, need: 5, secs: 120, ask: 'Zeig mir, wie dein Betrieb wächst: Schaffst du 5 neue Hallen-Stufen in 2 Minuten?', text: 'Baue Hallen aus' };
}
