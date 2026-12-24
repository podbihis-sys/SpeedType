class_name Sort
# Regeln der Sonderschicht (gleiche Werte wie logic.js der Browser-Fassung): Müll vom Band in die richtige Tonne
const KINDS := {can = "metal", tin = "metal", lid = "metal", bottle = "plastic", canister = "plastic", cup = "plastic", news = "paper", box = "paper", wine = "glass", jar = "glass", battery = "hazard", yogurt = "combo", cash = "bonus"}
const PICK := {metal = ["can", "tin"], plastic = ["bottle", "canister"], paper = ["news", "box"], glass = ["wine", "jar"]}
const MATS := ["plastic", "metal", "paper", "glass"]
const NAMES := ["Plastik", "Metall", "Papier", "Glas"]
const PRESS_TIME := 0.7
const LIVES := 3
const CASH := 15
const PRICES := [100.0, 250.0, 500.0]                       # je Tonne ein Platz mehr
const ROBOT := [1.1, 0.85, 0.65, 0.5, 0.36]                 # Sekunden je Handgriff
const ROBOT_PRICE := [300.0, 1e4, 1e6, 1e8, 1e10]
const HELP := [["press", "Pia Press", "Presst volle Tonnen für dich", 2e3], ["safety", "Willi Wachsam", "Kümmert sich um Batterien und Becher", 5e3]]
# Teile, Sekunden übers Band, Abstand, Tempozuwachs, Plätze, Tonnen, Geldsäcke, Batterien, Becher, Hinweis
const LEVELS := [
	[12, 5.8, 1.25, 0.45, 3, 2, 0, 0, 0, "Tippe auf die Tonne, in die das vorderste Teil gehört. Ist sie voll, tippe sie zum Pressen an."],
	[15, 5.8, 1.2, 0.45, 3, 3, 0, 0, 0, "Neu: Papier. Presse volle Tonnen sofort, sonst nehmen sie nichts mehr an."],
	[18, 5.8, 1.15, 0.42, 4, 4, 0, 0, 0, "Neu: Glas. Jetzt sind alle vier Tonnen im Spiel."],
	[22, 5.5, 1.08, 0.42, 4, 4, 1, 0, 0, "Neu: Geldsäcke! Tippe sie an, bevor sie vorbeifahren."],
	[22, 5.6, 1.1, 0.4, 4, 4, 1, 3, 0, "Vorsicht, Batterien! Sie dürfen in keine Tonne. Tippe direkt auf die Batterie."],
	[25, 5.2, 1.02, 0.38, 4, 4, 1, 4, 0, "Mehr Batterien, mehr Tempo."],
	[22, 5.6, 1.12, 0.38, 4, 4, 1, 0, 4, "Joghurtbecher mit Aludeckel: Tippe auf den Becher, um beides zu trennen."],
	[26, 5.2, 1.02, 0.36, 5, 4, 1, 3, 4, "Batterien und Becher zusammen."],
	[30, 4.9, 0.95, 0.34, 5, 4, 2, 4, 4, "Fast geschafft. Ruhig bleiben."],
	[36, 4.6, 0.9, 0.3, 5, 4, 2, 5, 5, "Das große Finale."],
	[22, 5.5, 1.08, 0.4, 4, 4, 2, 0, 0, "Willkommen auf dem Hof! Hier läuft das Band schneller."],
	[24, 5.4, 1.06, 0.4, 4, 4, 2, 2, 0, "Batterien sind wieder dabei. Tippe sie direkt an."],
	[26, 5.3, 1.04, 0.38, 4, 4, 2, 2, 2, "Batterien und Becher im Wechsel."],
	[26, 5.2, 1.02, 0.38, 4, 4, 2, 3, 2, "Mehr Batterien. Schau zweimal hin."],
	[28, 5.1, 1, 0.36, 5, 4, 3, 3, 3, "Viele Becher. Erst trennen, dann sortieren."],
	[30, 5, 0.98, 0.36, 5, 4, 3, 4, 3, "Achte auf das Tempo in der zweiten Hälfte."],
	[30, 4.9, 0.96, 0.35, 5, 4, 3, 4, 4, "Größere Tonnen helfen jetzt spürbar."],
	[32, 4.8, 0.94, 0.34, 5, 4, 3, 5, 4, "Viele Sonderteile. Ruhig bleiben."],
	[34, 4.7, 0.92, 0.33, 5, 4, 4, 5, 5, "Fast am Ziel."],
	[38, 4.5, 0.9, 0.32, 5, 4, 4, 5, 5, "Das Finale von Welt 2."]
]
var lv: Array
var index := 0
var rng: Callable
var queue := []
var bins := {}
var belt := []
var next_id := 1
var wait := 0.4
var lives := LIVES
var score := 0
var combo := 0
var size := 1
var speed := 1.0
var cash := 0
var auto := {}
var done := 0
var total := 0
var status := "play"
var events := []

func setup(i: int, r: Callable, up := {}, managers := {}, robot := 0) -> void:
	index = i; lv = LEVELS[i]; rng = r; var mats := MATS.slice(0, int(lv[5]))
	for k in int(lv[0] - lv[7] - lv[8]):
		var mat := ""
		while true: # nie mehr als zwei gleiche hintereinander
			mat = mats[int(rng.call() * mats.size())]; if not (k > 1 and KINDS[queue[k - 1]] == mat and KINDS[queue[k - 2]] == mat): break
		queue.append(PICK[mat][int(rng.call() * PICK[mat].size())])
	for q in [["battery", lv[7]], ["yogurt", lv[8]]]: for k in int(q[1]): _slip(q[0], queue.size() - 1)
	total = queue.size() + int(lv[8])
	for k in int(lv[6]): _slip("cash", queue.size() - 3)
	for m in mats: bins[m] = {count = 0, press = 0.0, wait = 0.0, cap = int(lv[4]) + int(up.get(m, 0))}
	size = queue.size(); auto = {press = managers.get("press", false), safety = managers.get("safety", false), sort = ROBOT[robot - 1] if robot else 0.0, wait = 0.0}
func _slip(kind: String, room: int) -> void: queue.insert(mini(queue.size(), 2 + int(rng.call() * room)), kind)
func front():
	var f = null
	for b in belt: if b.kind != "cash" and (f == null or b.x > f.x): f = b
	return f
func _fail(type: String, it: Dictionary, mat := "") -> void:
	lives -= 1; combo = 0; events.append({type = type, item = it, mat = mat})
	if lives <= 0: status = "lost"; events.append({type = "lost"})
func _good(points: int) -> void: combo += 1; score += points * mini(5, 1 + combo / 5)
func _win() -> void: if status == "play" and queue.is_empty() and belt.is_empty(): status = "won"; events.append({type = "won"})
func step(dt: float) -> void:
	for b in bins.values(): if b.press > 0: b.press = maxf(0, b.press - dt)
	if status != "play": return
	speed = 1 + lv[3] * (1 - float(queue.size()) / size)
	for it in belt: it.x += dt * speed / lv[1]
	wait -= dt * speed
	if wait <= 0 and queue.size(): var kind: String = queue.pop_front(); belt.append({id = next_id, kind = kind, x = 0.0}); next_id += 1; wait += lv[2] * (1.7 if kind == "yogurt" else 1.0)
	for it in belt.filter(func(i): return i.x >= 1):
		if status != "play": break
		belt.erase(it); if it.kind == "cash": continue # verpasstes Geld kostet kein Herz
		done += 2 if it.kind == "yogurt" else 1; _fail("spill", it)
	if auto.press:
		for m in bins: var b: Dictionary = bins[m]; b.wait = b.wait + dt if b.count >= b.cap and not b.press else 0.0; if b.wait > 0.45: tap_bin(m)
	if auto.safety: for it in belt.filter(func(i): return i.x > 0.4 and KINDS[i.kind] in ["hazard", "combo"]): tap_item(it.id)
	if auto.sort: _robot(dt)
	_win()
func _robot(dt: float) -> void:
	auto.wait -= dt; if auto.wait > 0: return
	var full := ""; for m in bins: if full == "" and bins[m].count >= bins[m].cap and not bins[m].press: full = m
	var did := false; var f = front()
	if full: tap_bin(full); did = true
	elif f != null and f.x > 0.35:
		var k: String = KINDS[f.kind]
		if not bins.has(k): did = tap_item(f.id)
		elif not bins[k].press: tap_bin(k); did = true
	if not did: for i in belt: if i.kind == "cash" and i.x > 0.4: did = tap_item(i.id); break
	if did: auto.wait = auto.sort
func tap_bin(mat: String) -> void:
	if status != "play" or not bins.has(mat) or bins[mat].press > 0: return
	var b: Dictionary = bins[mat]
	if b.count >= b.cap: b.press = PRESS_TIME; b.count = 0; _good(b.cap * 10); events.append({type = "press", mat = mat, cap = b.cap}); return
	var it = front(); if it == null: return
	belt.erase(it); done += 2 if it.kind == "yogurt" else 1
	if KINDS[it.kind] == mat: b.count += 1; _good(10); events.append({type = "sort", mat = mat, item = it, full = b.count >= b.cap})
	else: _fail("wrong", it, mat)
	_win()
func tap_item(id: int) -> bool:
	if status != "play": return false
	for it in belt:
		if it.id != id: continue
		match it.kind:
			"battery": belt.erase(it); done += 1; _good(20); events.append({type = "hazard", item = it}); _win(); return true
			"cash": belt.erase(it); cash += CASH; events.append({type = "cash", item = it}); _win(); return true
			"yogurt": it.kind = "cup"; belt.append({id = next_id, kind = "lid", x = it.x - 0.12}); next_id += 1; score += 10; events.append({type = "split", item = it}); return true
		return false
	return false
func stars() -> int: return lives if status == "won" else 0
func coins() -> int: return roundi(score / (10.0 if status == "won" else 20.0)) + cash
