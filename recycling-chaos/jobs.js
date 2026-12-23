// Personen, die ab und zu auftauchen und um Hilfe bitten
export const PEOPLE = [
  ['Oma Erna', '#ff4f86', '#f2c29b'], ['Herr Yilmaz', '#2f86ea', '#c98d62'], ['Lina', '#ffbf1f', '#f2c29b'], ['Bürgermeister Kurt', '#22304a', '#e3a878'], ['Amara', '#a35bff', '#8d5a3b'], ['Postbote Ben', '#ff8f1c', '#e3a878'],
];
const BINS = ['Gelbe Tonne', 'Papiertonne', 'Glascontainer', 'Restmüll'];
export const QUIZ = [
  ['Joghurtbecher', 0], ['alte Zeitung', 1], ['leeres Marmeladenglas', 2], ['Kassenbon', 3], ['Konservendose', 0], ['zerbrochenes Trinkglas', 3], ['Eierkarton aus Pappe', 1],
  ['leere Shampooflasche', 0], ['Backpapier', 3], ['Weinflasche ohne Pfand', 2], ['Milchkarton', 0], ['kaputte Tasse', 3], ['Versandkarton', 1],
];
// Liefert einen Auftrag: quiz (Frage), clean (Müll im Park antippen) oder grow (Hallen ausbauen)
export function makeJob(k, rng = Math.random) {
  const kind = ['quiz', 'clean', 'grow'][k % 3];
  if (kind === 'quiz') { const [what, right] = QUIZ[Math.floor(rng() * QUIZ.length)]; return { kind, what, right, answers: BINS, ask: `Hilf mir kurz: Wohin gehört das? ${what[0].toUpperCase()}${what.slice(1)}` }; }
  if (kind === 'clean') return { kind, need: 8, secs: 45, ask: 'Im Park liegt Müll auf der Wiese! Sammelst du die 8 Teile in 45 Sekunden ein?', text: 'Tippe den Müll im Park an' };
  return { kind, need: 5, secs: 120, ask: 'Zeig mir, wie dein Betrieb wächst: Schaffst du 5 neue Hallen-Stufen in 2 Minuten?', text: 'Baue Hallen aus' };
}
