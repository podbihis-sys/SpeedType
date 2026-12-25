class_name Weekly
# Wochen-Event: jede Woche (Montag bis Sonntag) ein Thema. Punkte gibt es fürs Spielen, dafür zehn Preise und am Ende einen Pokal.
# Name, Fundstück in der Stadt, was diese Woche doppelt zählt, Farbe, Name des Fundstücks
const LIST := [
	["Flaschen-Woche", "bottle", "shift", "#2fa8e0", "Flasche gefunden"],
	["Batterie-Woche", "battery", "help", "#ff8f1c", "Batterie gefunden"],
	["Zeitungs-Woche", "news", "quest", "#8a6cf0", "Zeitung gefunden"],
	["Dosen-Woche", "can", "item", "#e5484d", "Dose gefunden"],
	["Becher-Woche", "cup", "deco", "#23b567", "Becher gefunden"],
]
const POINTS := {item = 1, deco = 3, quest = 5, shift = 10, help = 10, film = 20}
const WAYS := [["deco", "Park verbessern"], ["quest", "Ziel abholen"], ["shift", "Schicht gewinnen"], ["help", "Jemandem helfen"]]
const FILMS := 5 # Videos für Punkte je Tag
# Punkte, Art, Menge: Münzen in Minuten Verdienst, doppelter Verdienst in Stunden, Pokal (wer ihn schon hat: Münzen)
const STEPS := [[10, "coins", 10], [25, "coins", 15], [50, "boost", 2], [80, "coins", 25], [120, "coins", 40], [170, "boost", 2], [230, "coins", 60], [300, "coins", 90], [380, "boost", 4], [480, "cup", 240]]
const CUP := 0.05 # so viel mehr verdient alles je Pokal

static func week(now: float) -> int: return floori((Rules.day(now) + 3) / 7.0) # 1. Januar 1970 war ein Donnerstag
static func left(now: float) -> float: return (week(now) * 7 + 4) * 864e5 - now - Time.get_time_zone_from_system().bias * 6e4
static func fresh(k := 0) -> Dictionary: return {week = k, pts = 0, got = 0, day = 0, films = 0, seen = false}
static func on(w) -> bool: return w.event.week > 0 and (w.quest >= 4 or w.open > 0)
static func theme(w) -> Array: return LIST[int(w.event.week) % LIST.size()]
static func worth(w, kind: String) -> int: return POINTS[kind] * (2 if theme(w)[2] == kind else 1)
static func add(w, kind: String) -> int:
	if not POINTS.has(kind) or not w.has("event") or not on(w): return 0
	var n := worth(w, kind); w.event.pts += n; return n
static func reached(w) -> int: return STEPS.filter(func(q): return w.event.pts >= q[0]).size()
static func ready(w) -> int: return reached(w) - int(w.event.got) # so viele Preise liegen bereit
static func films(w, now: float) -> int: return FILMS - int(w.event.films) if w.event.day == Rules.day(now) else FILMS
static func film(w, now: float) -> int:
	if films(w, now) < 1: return 0
	if w.event.day != Rules.day(now): w.event.day = Rules.day(now); w.event.films = 0
	w.event.films += 1; return add(w, "film")
static func has_cup(w) -> bool: return w.cups[int(w.event.week) % LIST.size()]
static func coins(w, i: int) -> float: return 0.0 if STEPS[i][1] == "boost" or STEPS[i][1] == "cup" and not has_cup(w) else maxf(100.0 * (i + 1), ceilf(Rules.rate(w, false) * 60 * STEPS[i][2]))
# Nächsten Preis geben: [Art, Münzen]
static func claim(w, now: float) -> Array:
	if ready(w) < 1: return []
	var i := int(w.event.got); var n := coins(w, i); var kind: String = "coins" if n else STEPS[i][1]; w.event.got = i + 1; w.coins += n
	if kind == "boost": w.boost = minf(now + Rules.BOOST_MAX * Rules.HOUR, maxf(now, w.boost) + STEPS[i][2] * Rules.HOUR)
	elif kind == "cup": w.cups[int(w.event.week) % LIST.size()] = true
	return [kind, n]
# Neue Woche: liegen gebliebene Preise gutschreiben, dann von vorn. Gibt [Anzahl Preise, Münzen] zurück
static func roll(w, now: float) -> Array:
	var n := 0; var sum := 0.0
	while w.event.week and ready(w) > 0: sum += claim(w, now)[1]; n += 1
	w.event = fresh(week(now)); return [n, sum]
static func tidy(d, now: float) -> Dictionary:
	if not d is Dictionary: return fresh()
	var q := fresh(int(Rules.num(d.get("week"), 0, 1e5))); if q.week > week(now): q.week = 0
	q.pts = int(Rules.num(d.get("pts"), 0, 1e6)); q.day = int(Rules.num(d.get("day"), 0, 1e7)); q.films = int(Rules.num(d.get("films"), 0, FILMS)); q.seen = d.get("seen") == true
	q.got = mini(int(Rules.num(d.get("got"), 0, STEPS.size())), STEPS.filter(func(s): return q.pts >= s[0]).size()); return q
