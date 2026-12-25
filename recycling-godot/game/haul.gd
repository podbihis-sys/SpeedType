class_name Haul
extends Node3D
# Fuhrpark mit festen Aufgaben: einer ist die Müllabfuhr, einer fährt von der ersten zur zweiten Halle (Sortieren -> Pressen),
# einer von dort ins Lager und einer vom Lager zum Kunden, der bezahlt. Gekaufte LKW versorgen die übrigen Hallen.
const ROLES := ["trash", "sort", "press", "rack"] # Müllabfuhr und die Halle, an der geladen wird
const DOCK := Vector2(2.6, 4.6)  # Ladeplatz auf dem Grundstück, der LKW steht mit dem Heck zur Halle
const LANE := 7.05               # Fahrspur vor dem Grundstück
const STOP := 7.7                # Haltepunkt auf dieser Spur, von hier wird rückwärts eingeparkt
const BED := 4.27                # Mitte der Ladefläche auf dem Hof
const SLOT := 0.46
const K := 0.88
const UNIT := 4.0                # Sekunden je Palette
const PARK := 2.6
const LIFTUP := 2.0              # eine Mülltonne leeren
const NEXT := {sort = ["press"], press = ["rack", "melt", "shred"], rack = ["depot", "ship"], depot = ["ship"], shred = ["melt", "power"], melt = ["bench", "bike", "robot"], bench = ["ship"], bike = ["ship"], robot = ["ship"], power = ["robot"]}
const GOODS := {sort = "w_crate_0", press = "bale_1", rack = "w_crate_1", depot = "w_crate_2", shred = "x_tins", melt = "x_beams", bench = "yard_bench", bike = "yard_bike", robot = "x_android", power = "x_battery_new"}
class Truck:
	var c: Traffic.Car; var bed: Node3D; var waste: Node3D; var state := "new"; var t := 0.0; var to := ""; var home := {}; var sign: Node3D; var load := ""; var units := []; var job := []; var role := "free"; var edge: Traffic.Edge
signal sold(pos: Vector3) # der Kunde hat bezahlt
var city: City
var trucks: Array[Truck] = []
var lifts := {}
var busy := {}
var heaps := []
var tubs := []
var done := {trash = 0, dump = 0, unit = 0, out = 0, sold = 0} # fürs Prüfen
func setup(c: City) -> void: city = c
func edge_of(id: String) -> Traffic.Edge:
	var p := CityMap.lot(Rules.at(id))
	for e in city.traffic.edges: if e.way.is_empty() and e.d.x < -0.5 and absf(e.p.y - p.z - CityMap.FRONT) < 0.1 and absf(e.p.x - e.L / 2 - p.x) < 0.1: return e
	return null
func grow(w: Dictionary) -> void: # jede Aufgabe bekommt ihren LKW, sobald die Hallen dafür stehen
	var want := ["trash"]; if w.halls[ROLES[2]] > 0: want.append(ROLES[1])
	if w.halls[ROLES[3]] > 0: want.append_array(ROLES.slice(2) if w.halls[ROLES[2]] > 0 else [ROLES[3]])
	for i in w.trucks: want.append("free")
	for r in ROLES + ["free"]:
		while trucks.filter(func(q): return q.role == r).size() < want.count(r): if not _add(r): return
func _add(role: String) -> bool:
	var c := city.traffic.add(3.2, 4.9, 0 if role != "free" else INF); if not c: return false
	var q := Truck.new(); q.c = c; q.role = role; c.node = Node3D.new(); city.add_child(c.node); city.blob(c.node, Vector2(3.7, 1.75), 0.035, 0.5, 0.6)
	if role != "free": c.near = 0 # wartet in der Nähe der ersten Hallen
	var b := Node3D.new(); c.node.add_child(b); b.scale = Vector3.ONE * K; city.put("w_truck_%d" % ([2, 0, 1, 3][ROLES.find(role)] if role != "free" else 4), b); q.bed = Node3D.new(); b.add_child(q.bed); q.bed.position = Vector3(-1.5, 0.55, 0); city.put("w_bed", q.bed, null, Vector3(1.12, 0, 0)); q.waste = city.put("w_waste", q.bed, null, Vector3(1.12, 0.1, 0)); q.waste.visible = false; trucks.append(q)
	if role != "free": var l := city._label(c.node, Vector3(0, 2.15, 0), 64, Color.WHITE, 0.0072); l.text = _task(ROLES.find(role)); l.outline_size = 20; l.outline_modulate = Color("#2b2140"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return true
func _task(i: int) -> String: # was auf dem Schild steht
	var n: Array = Rules.WORLDS[city.world].halls; return [Lang.t("Müllabfuhr"), Lang.t("Fährt zu: %s") % Lang.t(n[1]), Lang.t("Fährt zu: %s") % Lang.t(n[2]), Lang.t("Fährt zum Kunden")][i]
func goods(id: String) -> String:
	if not city.world: return GOODS.get(id, "w_crate_0")
	var q: Array = Plants.ALL[city.world][Rules.at(id)]; return "w_crate_%d" % (Rules.at(id) % 3) if q[3] == "road" or Plant.LOTS.has(q[5]) else Plant.model_name(q[5], 0)
func _next(q: Truck, id: String, w: Dictionary) -> String: # wohin mit der Ware dieser Halle?
	if q.role == "sort": return ROLES[2]
	if q.role == "press": return ROLES[3]
	if q.role == "rack": return "kunde"
	if q.role == "trash" or id == ROLES[1]: return ""
	if randf() < 0.4: return "kunde" # auch Zusatz-LKW verdienen beim Kunden
	var l: Array = NEXT.get(id, []).duplicate() if not city.world else []; var i := Rules.at(id)
	if city.world or i >= 12: for k in range(i + 1, mini(i + 4, Rules.IDS.size())): l.append(Rules.IDS[k])
	l = l.filter(func(o): return w.halls[o] > 0 and not o in ROLES); return l.pick_random() if l else "kunde"
func _far(q: Truck, e: Traffic.Edge) -> int: return city.traffic._routes(e).get(q.c.next, 99)
func _yard(q: Truck) -> Node3D: return city.block[Rules.land_of(q.to)] # hier steht alles, was zum Hof dieser Halle gehört
func _street(q: Truck) -> Node3D: return city.block[q.home.land]
func _unit(n: String, on: Node3D) -> Node3D: # eine Palette mit Ware
	var g := Node3D.new(); on.add_child(g); if n.begins_with("w_crate"): city.put(n, g); return g
	city.put("w_pallet", g); var m := City.model(n); var a := m.get_aabb(); var k := minf(0.95 / a.size.x, minf(0.85 / a.size.y, 0.9 / a.size.z)); var c := a.get_center() * k; city.put(n, g, null, Vector3(-c.x, 0.12 - a.position.y * k, -c.z), k); return g
func _go(q: Truck, e: Traffic.Edge, stop: float) -> bool:
	if not e or q.c.curve or q.c.e == e or q.c.next == e: return false
	city.traffic.visit(q.c, e, stop); q.edge = e; q.state = "drive"; return true
func _place_free(h: Dictionary) -> bool: return not busy.has("home%d" % h.i) and (not city.blaze or city.blaze.i != h.i)
func _visit(q: Truck, lands: int) -> void: # nächstes freies Haus am Straßenrand
	if q.home: return
	var l := CityMap.homes.filter(func(h): return h.land <= lands and _place_free(h)); l.shuffle(); l = l.slice(0, 5) # nicht immer dieselbe Straße
	l.sort_custom(func(a, b): return _far(q, city._before(a)) < _far(q, city._before(b))); if l: q.home = l[0]; busy["home%d" % q.home.i] = q
func _send(q: Truck, w: Dictionary) -> void: # nächstes Ziel suchen
	q.state = "roam"
	if q.load == "" and not q.to: # leer: Müll oder Ware holen
		if q.role == "trash": _visit(q, 0 if randf() < 0.75 else w.land)
		elif q.role != "free": q.to = q.role
		else:
			var near := 99
			for id in Rules.IDS: if w.halls[id] > 0 and not id in ROLES and not trucks.any(func(o): return o != q and o.to == id): var far := _far(q, edge_of(id)) + randi() % 6; if far < near: near = far; q.to = id
			if not q.to: _visit(q, w.land)
	elif q.load == "waste": q.to = ROLES[1]
	elif q.to == "kunde":
		_visit(q, w.land); if q.home and not q.sign: var p := _tub(0, q.home); q.sign = Node3D.new(); _street(q).add_child(q.sign); q.sign.position = p + Vector3(q.home.q * 0.2, 0, -1.15); city.put("person_%d" % ((q.home.i + 3) % 8), q.sign, null, Vector3.ZERO, 0.95, 0.0 if q.home.q > 0 else PI); var l := city._label(q.sign, Vector3(0, 2.3, 0), 80, Color("#ffd02e"), 0.0085); l.text = Lang.t("Kunde"); l.outline_size = 22; l.outline_modulate = Color("#2b2140"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if q.home: _go(q, city._before(q.home), -1.0)
	elif q.to and w.halls.get(q.to, 0) > 0: _go(q, edge_of(q.to), STOP)
func _free(q: Truck) -> void: for k in busy.keys(): if busy[k] == q: busy.erase(k)
# Weg vom Fahrstreifen rückwärts auf den Hof: u = 0 Straße, 1 Ladeplatz. Vorwärts hinaus ist derselbe Weg
func _path(q: Truck, u: float) -> void:
	var p := CityMap.lot(Rules.at(q.to)); var A := Vector2(p.x, p.z + LANE); var C := Vector2(p.x + DOCK.x, p.z + LANE); var B := Vector2(p.x + DOCK.x, p.z + DOCK.y); var m := 1 - u
	q.c.p = m * m * A + 2 * m * u * C + u * u * B; var d := -(m * (C - A) + u * (B - C)); q.c.a = atan2(-d.y, d.x); Traffic._show(q.c)
func _tub(i: int, h: Dictionary) -> Vector3: return Vector3(h.col + h.q * 2.35, 0.05, city._before(h).p.y + city._before(h).d.y * CityMap.PITCH / 2 - h.q * 0.33 * K * -1 + (i - 0.5) * 1.05)
func step(dt: float, w: Dictionary) -> void:
	for i in Rules.IDS.size():
		var id: String = Rules.IDS[i]; if city.plots[i].n > 0 and not lifts.has(id): var l := Lift.new(); city.block[i / Rules.PER_LAND].add_child(l); l.setup(city); var p := CityMap.lot(i); l.pose(p.x + 0.55, p.z + BED, PI, 0.0); lifts[id] = l
	for q in trucks: _truck(q, dt, w)
	for h in heaps.duplicate():
		h[1] -= dt; h[0].scale = Vector3.ONE * clampf(minf((h[2] - h[1]) * 1.1, h[1] / 1.2), 0.01, 1) * h[3]; if h[1] <= 0: h[0].queue_free(); heaps.erase(h)
func _truck(q: Truck, dt: float, w: Dictionary) -> void:
	q.t += dt; var c := q.c
	match q.state:
		"new": # wer neu ist, steht schon an seiner Halle, wenn dort Platz ist
			q.state = "roam"; var id: String = ROLES[1] if q.role == "trash" else q.role
			if q.role == "free": for o in Rules.IDS: if Rules.at(o) > 2 and w.halls[o] > 0 and not busy.has(o): id = o; break
			if w.halls.get(id, 0) > 0 and not busy.has(id) and lifts.has(id) and city.traffic.taken.get(c.e.b) != c:
				c.e.cars.erase(c); c.off = true; c.e = edge_of(id); q.to = id; busy[id] = q; _path(q, 1); q.t = 0.0
				if q.role == "trash": q.load = "waste"; q.waste.visible = true; q.state = "tip"
				else: _reload(q, w)
		"roam": if q.t > 0.5: q.t = 0.0; _send(q, w)
		"drive":
			if not q.home and busy.get(q.to) != q and (c.e == q.edge or c.next == q.edge or c.way.get(c.next, 99) <= 2): # kurz vorher den Ladeplatz sichern, sonst eine Runde drehen
				if busy.has(q.to): city.traffic.leave(c); q.state = "roam"; q.t = -3.0; return
				busy[q.to] = q
			if c.e != q.edge or c.curve or c.v > 0.05 or absf(c.s - (c.stop if c.stop >= 0 else c.e.L / 2)) > 0.12: return
			q.t = 0.0
			if not q.home: city.traffic.park(c); q.state = "back"; return
			if q.load: q.state = "kunde"; return
			q.state = "trash"; for i in 2: tubs.append(city.put("w_tub", _street(q), null, _tub(i, q.home))); q.job.append(tubs[-1])
			q.job.append(city.put("worker", _street(q), null, _tub(1, q.home) + Vector3(q.home.q * 0.2, 0, 1.1), 0.95, 0.0 if q.home.q > 0 else PI))
		"kunde": # Ware an den Straßenrand stellen, der Kunde bezahlt
			for i in q.units.size():
				var o: Node3D = q.units[i]; var u := smoothstep(0.0, 1.0, clampf(q.t / 1.6 - i * 0.9, 0, 1)); if u <= 0: continue
				if o.get_parent() == q.bed: o.set_meta("from", _street(q).to_local(o.global_position)); o.reparent(_street(q), false); o.scale = Vector3.ONE; o.rotation = Vector3.ZERO
				o.position = (o.get_meta("from") as Vector3).lerp(_tub(i, q.home) + Vector3(0, 0.02, 0), u) + Vector3(0, sin(u * PI) * 0.9, 0)
			if q.sign: q.sign.position.y = 0.05 + absf(sin(q.t * 7)) * 0.16
			if q.t < 3.4: return
			for o in q.units: heaps.append([o, 5.0, 9.0, 1.0])
			heaps.append([q.sign, 5.0, 9.0, 1.0]); sold.emit(CityMap.out(_tub(1, q.home) + Vector3(0, 1.8, 0))); done.sold += 1; q.sign = null; q.units = []; q.load = ""; q.to = ""; q.home = {}; _free(q); city.traffic.leave(c); q.state = "roam"; q.t = 0.0
		"trash": # Müllabfuhr: Tonne hoch, auskippen, wieder hinstellen
			for i in 2:
				var u := clampf(q.t / LIFTUP - i, 0, 1); var o: MeshInstance3D = q.job[i]; if u > 0.55: o.mesh = City.model("w_bin")
				var a := _tub(i, q.home); var b := Vector3(c.p.x + q.home.q * 0.35, 1.75, a.z); var k := smoothstep(0.05, 0.4, u) * (1 - smoothstep(0.65, 0.98, u)); o.position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 0.5, 0); o.rotation.z = smoothstep(0.4, 0.5, u) * (1 - smoothstep(0.6, 0.7, u)) * 2.0 * q.home.q
			q.job[2].position.y = 0.05 + absf(sin(q.t * 8)) * 0.1; var full := clampf((q.t / LIFTUP - 0.45) / 1.1, 0, 1); q.waste.visible = full > 0; q.waste.scale = Vector3(1, maxf(0.05, full), 1)
			if q.t > LIFTUP * 2 + 0.2: for o in q.job: o.queue_free(); tubs.erase(o)
			if q.t > LIFTUP * 2 + 0.2: q.job = []; q.home = {}; _free(q); q.load = "waste"; city.traffic.leave(c); done.trash += 1; q.state = "roam"; q.t = 1.0
		"back":
			var u := minf(1, q.t / PARK); _path(q, smoothstep(0.0, 1.0, u)); if u >= 1: c.e.shut = false; q.t = 0.0; q.state = "tip" if q.load == "waste" else "unload" if q.load else "empty"
		"tip":
			var u := q.t / 3.4; q.bed.rotation.z = smoothstep(0.0, 0.35, u) * (1 - smoothstep(0.72, 1.0, u)) * 0.85; q.waste.position.x = 1.12 - smoothstep(0.25, 0.55, u) * 1.5; q.waste.scale = Vector3.ONE * maxf(0.01, 1 - smoothstep(0.4, 0.62, u))
			if u > 0.4 and not q.job: var p := CityMap.lot(Rules.at(q.to)); var h := city.put("w_waste", _yard(q), null, Vector3(p.x + DOCK.x, 0.05, p.z + 2.75)); heaps.append([h, 9.0, 9.0, 1.05]); q.job = [h]; done.dump += 1
			if u >= 1: q.job = []; q.waste.visible = false; q.waste.position.x = 1.12; q.bed.rotation.z = 0.0; q.load = ""; _reload(q, w)
		"empty": _reload(q, w)
		"unload", "load":
			var up := q.state == "load"; var i := mini(1, int(q.t / UNIT)); var u := clampf(q.t / UNIT - i, 0, 1); var k := i if up else 1 - i; _lift(q, k, u if up else 1 - u)
			if q.t >= UNIT * 2:
				done.unit += 2; if up: q.state = "wait"; q.t = 0.0; return
				for o in q.units: heaps.append([o, 1.2, 9.0, 1.0])
				q.units = []; q.load = ""; _reload(q, w)
		"wait": # erst hinaus, wenn die Straße frei ist
			c.e.shut = true; if city.traffic.clear(c, STOP): q.state = "out"; q.t = 0.0
		"out":
			var u := minf(1, q.t / PARK); _path(q, 1 - smoothstep(0.0, 1.0, u)); if u < 1: return
			city.traffic.enter(c, STOP); done.out += 1; var here := q.to; q.to = q.job.pop_back() if q.job else ""; busy.erase(here); q.state = "roam"; q.t = 1.0
func _reload(q: Truck, w: Dictionary) -> void: # an der eigenen Ladehalle (oder frei) gleich neue Ware mitnehmen
	q.t = 0.0; var n := _next(q, q.to, w) if q.role in ["free", q.to] else ""; if not n: q.state = "wait"; return
	q.job = [n]; q.load = goods(q.to); for i in 2: q.units.append(_unit(q.load, _yard(q)))
	q.state = "load"
# Eine Palette vom Stellplatz (f = 0) auf die Ladefläche (f = 1); Abladen läuft rückwärts
func _lift(q: Truck, k: int, f: float) -> void:
	var p := CityMap.lot(Rules.at(q.to)); var l: Lift = lifts[q.to]; var z := BED + (k - 0.5) * 2 * SLOT; var x := p.x; z += p.z; var m := x + 0.55
	l.run(f, [[0.0, m, p.z + BED, PI, 0.0], [0.12, x + 0.1, z, PI, 0.0], [0.2, x + 0.1, z, PI, 0.15], [0.3, m, z, PI, 0.3], [0.5, m, z, 0.0, 0.95], [0.62, x + DOCK.x - 1.0, z, 0.0, 0.95], [0.7, x + DOCK.x - 1.0, z, 0.0, 0.56], [0.82, m, z, 0.0, 0.56], [1.0, m, p.z + BED, PI, 0.0]])
	for i in 2:
		var o: Node3D = q.units[i]; var up := q.state == "load"; var g: float = f if i == k else (1.0 if i < k else 0.0); var on := g > 0.68; var bed := o.get_parent() == q.bed
		if on != bed: o.reparent(q.bed if on else _yard(q), false)
		if on: o.position = Vector3(1.12 + (i - 0.5) * 2 * SLOT / K, 0.1, 0); o.rotation = Vector3.ZERO; o.scale = Vector3.ONE / K
		else:
			o.scale = Vector3.ONE * (minf(1, q.t * 3) if up else 1.0); if g > 0.16: o.position = l.tip(); o.rotation.y = l.rotation.y + PI
			else: o.position = Vector3(x - 0.9, 0.08, p.z + BED + (i - 0.5) * 2 * SLOT); o.rotation.y = 0.0
