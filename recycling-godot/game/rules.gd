class_name Rules
# Spielregeln ohne Anzeige: Hallen, Automaten, Park, Welten, Ziele, Nebenaufgaben. w ist der Spielstand (Dictionary).
# Zeiten in Millisekunden, gleiches Format wie idle.js der Browser-Fassung.
const IDS := ["sort", "press", "rack", "depot", "shred", "wash", "melt", "bench", "bike", "robot", "power", "ship", "h13", "h14", "h15", "h16", "h17", "h18", "h19", "h20"]
const COST := [8.0, 120.0, 1500.0, 18000.0, 240000.0, 3.2e6, 4.4e7, 6e8, 9e9, 1.4e11, 2.2e12, 3.5e13, 4e13, 2e14, 1e15, 4.5e15, 2e16, 9e16, 4e17, 1.8e18]
const PAY := [1.0, 7.0, 40.0, 260.0, 1500.0, 9000.0, 55000.0, 340000.0, 2.3e6, 1.6e7, 1.1e8, 8e8, 1.5e10, 7e10, 3.3e11, 1.5e12, 7e12, 3.3e13, 1.6e14, 7.5e14]
const TIME := [1.5, 3.0, 5.0, 8.0, 12.0, 16.0, 22.0, 30.0, 40.0, 50.0, 60.0, 75.0, 75.0, 80.0, 80.0, 85.0, 85.0, 90.0, 90.0, 90.0]
const GROW := 1.14
const PER_LAND := 4
const LANDS := [0.0, 9e4, 2.5e9, 1e13, 8e15]
# Maschinen zum Dazukaufen: Name, Preis als Vielfaches des Hallenpreises. Jede verdoppelt den Verdienst ihrer Halle.
const MACH := [["Filteranlage", 60.0], ["Turbomotor", 4000.0], ["Steuerturm", 3e5]]
const MILES := [10, 25, 50, 100, 150, 200, 300, 400, 500]
const LOOKS := [1, 10, 25, 50, 100]
const TRUCKS := [0.0, 5e3, 1e6, 3e8, 2e11]
const NIGHT := 2e4
const DECO := [["Parkbank", 200.0], ["Laterne", 900.0], ["Bäume", 5e3], ["Fahrrad", 4e4], ["Teich", 4e5], ["Rutsche", 5e6], ["Blumenbeet", 7e7], ["Windrad", 1e9], ["Kiosk", 2e10], ["Ballon", 5e11]]
const DECO_GROW := 1.45
const DECO_LOOKS := [1, 5, 12, 25]
const DECO_MAX := 40
const HOUR := 3600e3
const BOOST_HOURS := 2.0
const BOOST_MAX := 8.0
const MEDAL := 0.5
const SIDE_WAIT := 4 * 3600e3
const WORLDS := [
	{name = "Heimatstadt", cost = 0.0, perk = "Hier fing alles an", halls = ["Sortierhalle", "Presshalle", "Hochregallager", "LKW-Depot", "Schredderhalle", "Autowaschstraße", "Gießerei", "Bankfabrik", "Fahrradfabrik", "Roboterhalle", "Kraftwerk", "Versandzentrum", "Papierfabrik", "Glashütte", "Elektrowerkstatt", "Kompostwerk", "Sägewerk", "Kleiderfabrik", "Autowerkstatt", "Buswerkstatt"]},
	{name = "Hafenbucht", cost = 2e6, perk = "Jeder LKW bringt +50 % statt +25 %", halls = ["Netzschredder", "Dosenpresse", "Muschelmühle", "Bootswäsche", "Bojenwerk", "Containerhafen", "Schiffsabbruch", "Ölabscheider", "Liegestuhlwerk", "Bootswerft", "Glasbläserei", "Surfbrettwerk", "Containerlack", "Motorenwerk", "Korallenzucht", "Klärwerk", "Leuchtturmwerk", "Stahlpresse", "U-Boot-Werft", "Jachthafen"]},
	{name = "Schrottwüste", cost = 5e7, perk = "Automaten kosten nur die Hälfte", halls = ["Schrottplatz", "Autopresse", "Reifenwerk", "Autowaschstraße", "Motorenwerk", "Felgenschmiede", "Scheibenwerk", "Lackiererei", "Altölwerk", "Batteriewerk", "Karosseriewerk", "Autoschredder", "Flugzeugfriedhof", "Buswerkstatt", "Buggywerk", "LKW-Wäsche", "Solarwerk", "Rennwagenwerk", "Goldschmelze", "E-Auto-Werk"]},
	{name = "Weihnachtsdorf", cost = 2e9, perk = "Der Park bringt +6 % statt +3 %", halls = ["Sägewerk", "Kartonpresse", "Papierfabrik", "Schneemobilwäsche", "Kerzengießerei", "Schlittenwerk", "Teddyklinik", "Pelletwerk", "Kugelbläserei", "Pulloverfabrik", "Skifabrik", "Kühlschrankwerk", "Baumhäckselei", "Modellbahnwerk", "Schaukelpferdwerk", "Schneemobilwerk", "Fernsehwerkstatt", "Autowaschstraße", "Geschenkfabrik", "Geschenkhafen"]},
	{name = "Mondbasis", cost = 1e11, perk = "Verdient 6 statt 2 Stunden ohne dich", halls = ["Satellitenfang", "Trümmerpresse", "Mondsteinmühle", "Roverwäsche", "Kristallschliff", "Satellitenwerk", "Sauerstoffwerk", "Solarwerk", "Raumanzugwerk", "Chipfabrik", "Androidenwerk", "Roverwerk", "Raketenabbruch", "Treibstoffwerk", "Akkuwerk", "Mondgarten", "Goldschmelze", "Teleskopwerk", "Raketenwerft", "Raumstationswerft"]},
]
const OWN := ["coins", "earned", "land", "halls", "auto", "mach", "prog", "deco", "trucks", "night", "quest", "questFor", "questN", "since"]
# Art, Anzahl, Text
const SIDE := [["hall", 15, "Baue 15 Hallen-Stufen"], ["deco", 2, "Verschönere den Park 2-mal"], ["invest", 1, "Nimm das Angebot eines Investors an"], ["shift", 1, "Gewinne eine Sonderschicht"], ["earn", 0, "Verdiene Münzen"], ["ad", 2, "Schau 2 Werbevideos"], ["help", 1, "Hilf jemandem in der Stadt"], ["hall", 40, "Baue 40 Hallen-Stufen"], ["travel", 1, "Besuche eine andere Welt"], ["tap", 20, "Starte Hallen 20-mal von Hand"], ["deco", 4, "Verschönere den Park 4-mal"], ["quest", 2, "Erfülle 2 Ziele"]]
# Ziele: [wohin, Art, Bezug, Anzahl, Text]
const QUESTS := [["sort", "earned", "", 1, "Tippe auf deine erste Halle"], ["sort", "hall", "sort", 5, ""], ["sort", "auto", "sort", 1, "Kaufe den ersten Automaten"], ["press", "hall", "press", 1, ""], ["sort", "hall", "sort", 10, ""], ["press", "auto", "press", 1, "Automat für die zweite Halle"], ["deco0", "deco", "0", 5, "Verbessere die Parkbank auf Stufe 5"], ["rack", "hall", "rack", 1, ""], ["shift", "shifts", "", 1, "Gewinne eine Sonderschicht"], ["press", "hall", "press", 25, ""], ["depot", "hall", "depot", 1, ""], ["team", "trucks", "", 1, "Kaufe einen zweiten LKW"], ["deco1", "deco", "1", 5, "Verbessere die Laterne auf Stufe 5"], ["land", "land", "", 1, "Kaufe das zweite Grundstück"], ["shred", "hall", "shred", 1, ""], ["shred", "hall", "shred", 10, ""], ["wash", "hall", "wash", 1, ""], ["world", "open", "", 1, "Entdecke die Hafenbucht"]]

static func at(id: String) -> int: return IDS.find(id)
static func land_of(id: String) -> int: return at(id) / PER_LAND
static func count(list: Array, n) -> int: return list.filter(func(k): return n >= k).size()
static func look(n) -> int: return count(LOOKS, n)
static func deco_look(n) -> int: return count(DECO_LOOKS, n)
static func next_mile(n) -> int:
	for k in MILES: if k > n: return k
	return 0
static func hall_name(w, id: String) -> String: return WORLDS[w.world].halls[at(id)]
static func finished(w) -> bool: return IDS.all(func(id): return w.halls[id] > 0)
static func cost(i: int, n: int, k := 1) -> float: return ceilf(COST[i] * GROW ** n * (GROW ** k - 1) / (GROW - 1) * (1 - 1e-12))
static func most(i: int, n: int, coins: float) -> int: return maxi(1, floori(log(coins * (GROW - 1) / (COST[i] * GROW ** n) + 1 + 1e-9) / log(GROW)))
static func deco_step(w) -> float: return 0.06 if w.world == 3 else 0.03
static func deco_bonus(w) -> float: return deco_step(w) * w.deco.reduce(func(a, b): return a + b, 0)
static func mult(w) -> float: return (1 + (0.5 if w.world == 1 else 0.25) * w.trucks) * (1 + deco_bonus(w)) * (1 + MEDAL * w.medals.count(true))
static func boosted(w, now: float) -> bool: return now < w.boost
static func pay(w, id: String) -> float: return PAY[at(id)] * w.halls[id] * 2.0 ** (count(MILES, w.halls[id]) + w.mach[id]) * mult(w)
static func rate(w, auto := true) -> float:
	var a := 0.0
	for i in IDS.size(): if w.halls[IDS[i]] and (not auto or w.auto[IDS[i]]): a += pay(w, IDS[i]) / TIME[i]
	return a
static func tally(w, kind: String, n := 1.0) -> void: w.count[kind] = w.count.get(kind, 0.0) + n

static func tap(w, id: String) -> bool:
	if not w.halls.get(id, 0) or w.auto[id] or w.prog[id] > 0: return false
	w.prog[id] = 1e-6; tally(w, "tap"); return true
static func tick(w, dt: float, now: float) -> Array:
	var out := []; var k := 2 if boosted(w, now) else 1
	for i in IDS.size():
		var id: String = IDS[i]
		if not w.halls[id] or (not w.prog[id] and not w.auto[id]): continue
		var p: float = w.prog[id] + dt / TIME[i]
		if p >= 1:
			var sum: float = pay(w, id) * (floorf(p) if w.auto[id] else 1.0) * k
			w.coins += sum; w.earned += sum; tally(w, "earn", sum); out.append([id, sum]); p = fmod(p, 1) if w.auto[id] else 0.0
		w.prog[id] = p
	w.since = now
	return out
static func offline_hours(w) -> float: return (8.0 if w.night else 2.0) * (3 if w.world == 4 else 1)
static func offline(w, now: float) -> float:
	var sec := minf(maxf(0, now - w.since) / 1000, offline_hours(w) * 3600)
	return floorf(rate(w) * (sec + maxf(0, minf(sec, (w.boost - w.since) / 1000))))

static func price(w, type: String, id := "", k := 1) -> float:
	match type:
		"hall": return cost(at(id), w.halls[id], k) if at(id) >= 0 and land_of(id) <= w.land else 0.0
		"auto": return COST[at(id)] * (6 if w.world == 2 else 12) if at(id) >= 0 and w.halls[id] and not w.auto[id] else 0.0
		"mach": return COST[at(id)] * MACH[w.mach[id]][1] if at(id) >= 0 and w.halls[id] and w.mach[id] < MACH.size() else 0.0
		"land": return LANDS[w.land + 1] if w.land + 1 < LANDS.size() else 0.0
		"truck": return TRUCKS[w.trucks + 1] if w.trucks + 1 < TRUCKS.size() else 0.0
		"night": return 0.0 if w.night else NIGHT
		"world": return WORLDS[int(id)].cost if int(id) == w.open + 1 and int(id) < WORLDS.size() else 0.0
		"deco": return ceilf(DECO[int(id)][1] * DECO_GROW ** w.deco[int(id)]) if w.deco[int(id)] < DECO_MAX else 0.0
	return 0.0
static func buy(w, type: String, id := "", k := 1) -> bool:
	var p := price(w, type, id, k)
	if not p or w.coins < p: return false
	w.coins -= p
	match type:
		"hall":
			w.halls[id] += k; tally(w, "hall", k)
			if not w.medals[w.world] and finished(w): w.medals[w.world] = true; w.party = true
		"auto": w.auto[id] = true
		"mach": w.mach[id] += 1; tally(w, "mach")
		"land": w.land += 1
		"truck": w.trucks += 1
		"night": w.night = true
		"world": w.open = int(id)
		"deco": w.deco[int(id)] += 1; tally(w, "deco")
	return true
static func enter(w, i: int, now: float) -> float:
	if i == w.world or i > w.open or i >= WORLDS.size(): return -1.0
	var keep := {}
	for k in OWN: keep[k] = w[k]
	keep.since = now; w.worlds[w.world] = keep
	w.merge(own(w.worlds[i] if w.worlds[i] else {}, now), true); w.worlds[i] = null; w.world = i; tally(w, "travel")
	var n := offline(w, now); w.coins += n; w.earned += n; w.since = now
	return n

static func doable(w, kind: String) -> bool:
	if kind == "travel": return w.open > 0
	return kind != "tap" or IDS.any(func(id): return w.halls[id] and not w.auto[id])
static func sides(w, now: float) -> Array:
	if w.side.list.size() and not (w.side.next and now >= w.side.next): return w.side.list
	var list := []; var i := 0; var start: int = w.side.pos
	while list.size() < 3 and i < SIDE.size() * 2:
		var k: int = (start + i) % SIDE.size(); var kind: String = SIDE[k][0]
		if doable(w, kind) and not list.any(func(q): return SIDE[q.k][0] == kind):
			list.append({k = k, need = float(SIDE[k][1]) if SIDE[k][1] else maxf(500, ceilf(rate(w, false) * 900)), from = float(w.count.get(kind, 0)), got = false, skip = false})
		if list.size() == 3: w.side.pos = (k + 1) % SIDE.size()
		i += 1
	w.side.list = list; w.side.next = 0.0; w.side.chest = false
	return list
static func side_have(w, q) -> float: return q.need if q.skip else minf(q.need, floorf(w.count.get(SIDE[q.k][0], 0) - q.from))
static func side_text(q) -> String: return "Verdiene %s Münzen" % fmt(q.need) if SIDE[q.k][0] == "earn" else SIDE[q.k][2]
static func side_pay(w) -> float: return maxf(30, ceilf(rate(w, false) * 60))
static func chest_pay(w) -> float: return maxf(500, ceilf(rate(w, false) * 1800))
static func side_claim(w, i: int) -> float:
	var q = w.side.list[i]
	if q.got or side_have(w, q) < q.need: return 0.0
	q.got = true; var n := side_pay(w); w.coins += n; return n
static func chest_ready(w) -> bool: return w.side.list.size() > 0 and w.side.list.all(func(q): return q.got) and not w.side.chest
static func chest_open(w, now: float) -> float:
	if not chest_ready(w): return 0.0
	w.side.chest = true; w.side.next = now + SIDE_WAIT; var n := chest_pay(w); w.coins += n; return n
static func can_boost(w, now: float) -> bool: return w.boost - now < (BOOST_MAX - BOOST_HOURS) * HOUR + 1
static func boost(w, now: float) -> bool:
	if not can_boost(w, now): return false
	w.boost = maxf(now, w.boost) + BOOST_HOURS * HOUR; return true

static func quest(w) -> Array:
	if w.quest < QUESTS.size(): return QUESTS[w.quest]
	var open := ""; var built := []
	for id in IDS:
		if w.halls[id]: built.append(id)
		elif not open: open = id
	if open and land_of(open) > w.land: return ["land", "land", "", land_of(open), "Kaufe das nächste Grundstück"]
	var k: int = w.quest - QUESTS.size()
	if open and k % 3 == 0: return [open, "hall", open, 1, ""]
	var h: String = built[k % built.size()]; var n: int = w.questN if w.questFor == w.quest else (next_mile(w.halls[h]) if next_mile(w.halls[h]) else w.halls[h] + 50)
	w.questFor = w.quest; w.questN = n
	return [h, "hall", h, n, ""]
static func have(w, q: Array) -> int:
	match q[1]:
		"earned": return 1 if w.earned > 0 else 0
		"hall": return w.halls[q[2]]
		"auto": return 1 if w.auto[q[2]] else 0
		"deco": return w.deco[int(q[2])]
	return w[q[1]]
static func quest_text(w, q: Array) -> String:
	if q[4]: return q[4]
	return "%s auf Stufe %d" % [hall_name(w, q[2]), q[3]] if q[3] > 1 else "Baue: " + hall_name(w, q[2])
static func reward(w) -> float: return ceilf(maxf(5 * (w.quest + 1), rate(w, false) * 30))
static func claim(w) -> float:
	var sum := 0.0
	for i in 30:
		var q := quest(w)
		if have(w, q) < q[3]: break
		var n := reward(w); w.coins += n; w.quest += 1; sum += n; tally(w, "quest")
	return sum
static func due(w) -> float:
	var c: Dictionary = w.duplicate(); c.count = w.count.duplicate(); return claim(c)

static func num(v, lo: float, hi: float, d = null) -> float:
	return clampf(v, lo, hi) if (v is float or v is int) and is_finite(v) else (lo if d == null else float(d))
static func clean_name(v) -> String:
	if not v is String: return ""
	var s := ""
	for c in v: s += c if c.unicode_at(0) > 32 and c.unicode_at(0) != 127 else " "
	while s.contains("  "): s = s.replace("  ", " ")
	return s.strip_edges().left(14).strip_edges()
static func own(d: Dictionary, now: float) -> Dictionary:
	var land := int(num(d.get("land"), 0, LANDS.size() - 1)); var dd = d.get("deco"); var o := {coins = num(d.get("coins"), 0, 1e300), earned = num(d.get("earned"), 0, 1e300), land = land, halls = {}, auto = {}, mach = {}, prog = {}, deco = [],
		trucks = int(num(d.get("trucks"), 0, TRUCKS.size() - 1)), night = d.get("night") == true, quest = int(num(d.get("quest"), 0, 1e6)), questFor = int(num(d.get("questFor"), -1, 1e6)), questN = int(num(d.get("questN"), 0, 1e6)), since = num(d.get("since"), 0, now, now)}
	for id in IDS:
		o.halls[id] = 0 if land_of(id) > land else int(num(_sub(d, "halls").get(id), 1 if id == "sort" else 0, 5000))
		o.auto[id] = _sub(d, "auto").get(id) == true; o.mach[id] = int(num(_sub(d, "mach").get(id), 0, MACH.size())) if o.halls[id] else 0; o.prog[id] = num(_sub(d, "prog").get(id), 0, 0.999)
	for i in DECO.size(): o.deco.append(int(num(dd[i], 0, DECO_MAX)) if dd is Array and i < dd.size() else 0)
	return o
static func _sub(d: Dictionary, k: String) -> Dictionary: return d[k] if d.get(k) is Dictionary else {}
static func tidy(d, now: float) -> Dictionary:
	if not d is Dictionary or d.get("v") != 3: d = {}
	if d and not d.has("shifts") and d.has("quest"): # Stand ohne Sonderschicht: Ziele eins weiter, neue Nebenaufgaben
		d = d.duplicate(true); d.side = {}; for q in [d] + (d.worlds if d.get("worlds") is Array else []): if q is Dictionary and num(q.get("quest"), 0, 1e6) >= 8: q.quest = q.quest + 1; q.questFor = num(q.get("questFor"), -1, 1e6) + 1
	var open := int(num(d.get("open"), 0, WORLDS.size() - 1)); var world := int(num(d.get("world"), 0, open)); var w := own(d, now); var ws = d.get("worlds"); var md = d.get("medals"); var sd := _sub(d, "side"); var list := []
	if sd.get("list") is Array:
		for q in sd.list: if q is Dictionary and list.size() < 3 and num(q.get("k"), -1, 99) >= 0 and q.k < SIDE.size(): list.append({k = int(q.k), need = num(q.get("need"), 1, 1e300, 1), from = num(q.get("from"), 0, 1e300), got = q.get("got") == true, skip = q.get("skip") == true})
	w.merge({v = 3, world = world, open = open, worlds = [], medals = [], count = {}, side = {list = list, pos = int(num(sd.get("pos"), 0, SIDE.size() - 1)), next = num(sd.get("next"), 0, now + SIDE_WAIT), chest = sd.get("chest") == true}, party = d.get("party") == true, starter = d.get("starter") == true, noads = d.get("noads") == true,
		boost = num(d.get("boost"), 0, now + BOOST_MAX * HOUR), shifts = int(num(d.get("shifts"), 0, 1e9)), robot = int(num(d.get("robot"), 0, 5)), autoOn = d.get("autoOn") != false, stars = [], up = {}, managers = {}, jobs = int(num(d.get("jobs"), 0, 1e9)), free = num(d.get("free"), 0, now), tour = d.get("tour") == true, mute = d.get("mute") == true, name = clean_name(d.get("name"))})
	for i in 20: w.stars.append(int(num(d.stars[i], 0, 3)) if d.get("stars") is Array and i < d.stars.size() else 0)
	for m in ["plastic", "metal", "paper", "glass"]: w.up[m] = int(num(_sub(d, "up").get(m), 0, 3))
	for m in ["press", "safety"]: w.managers[m] = _sub(d, "managers").get(m) == true
	for i in WORLDS.size():
		w.worlds.append(own(ws[i], now) if ws is Array and i < ws.size() and ws[i] is Dictionary and i != world and i <= open else null)
		w.medals.append(md is Array and i < md.size() and md[i] == true)
	for k in ["hall", "deco", "ad", "help", "invest", "earn", "travel", "tap", "quest", "mach", "shift"]: w.count[k] = num(_sub(d, "count").get(k), 0, 1e300)
	if not w.medals[world] and finished(w): w.medals[world] = true; w.party = true
	return w

static func dots(n: float) -> String:
	var s := "%d" % n; var i := s.length() - 3
	while i > 0: s = s.insert(i, "."); i -= 3
	return s
static func fmt(n: float) -> String:
	for u in [[1e24, "Quad."], [1e21, "Trd."], [1e18, "Trio."], [1e15, "Brd."], [1e12, "Bio."], [1e9, "Mrd."], [1e6, "Mio."]]:
		if n < u[0]: continue
		var v: float = n / u[0]
		if v >= 1e5: var e := floori(log(v) / log(10) + 1e-9); return ("%.1fe%d %s" % [v / 10.0 ** e, e, u[1]]).replace(".", ",").replace("Quad,", "Quad.")
		v = floorf(v * 100) / 100
		if v >= 100: return "%s %s" % [dots(roundf(v)), u[1]]
		var t := "%.2f" % v if v < 10 else "%.1f" % (floorf(v * 10 + 0.5 + 1e-9) / 10)
		return "%s %s" % [t.rstrip("0").rstrip(".").replace(".", ","), u[1]]
	return dots(floorf(n))
