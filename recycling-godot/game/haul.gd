class_name Haul
extends Node3D
# Fuhrpark: Die LKW holen Müll an den Häusern ab, kippen ihn vor der ersten Halle aus, laden dort die fertige Ware
# und bringen sie zur nächsten Halle, die sie braucht. Auf dem Hof belädt und entlädt ein Gabelstapler.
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
	var c: Traffic.Car; var bed: Node3D; var waste: Node3D; var state := "new"; var t := 0.0; var to := ""; var home := {}; var load := ""; var units := []; var job := []; var legs := 0; var edge: Traffic.Edge
var city: City
var trucks: Array[Truck] = []
var lifts := {}
var busy := {}
var heaps := []
var tubs := []
var done := {trash = 0, dump = 0, unit = 0, out = 0} # fürs Prüfen
func setup(c: City) -> void: city = c
func edge_of(id: String) -> Traffic.Edge:
	var p := CityMap.lot(Rules.at(id))
	for e in city.traffic.edges: if e.d.x < -0.5 and absf(e.p.y - p.z - CityMap.FRONT) < 0.1 and absf(e.p.x - e.L / 2 - p.x) < 0.1: return e
	return null
func grow(n: int) -> void:
	while trucks.size() < n:
		var c := city.traffic.add(3.2, 4.2); if not c: return
		var q := Truck.new(); q.c = c; c.node = Node3D.new(); city.add_child(c.node); city.blob(c.node, Vector2(3.7, 1.75), 0.035, 0.5, 0.6)
		var b := Node3D.new(); c.node.add_child(b); b.scale = Vector3.ONE * K; city.put("w_truck_%d" % (trucks.size() % 5), b); q.bed = Node3D.new(); b.add_child(q.bed); q.bed.position = Vector3(-1.5, 0.55, 0); city.put("w_bed", q.bed, null, Vector3(1.12, 0, 0)); q.waste = city.put("w_waste", q.bed, null, Vector3(1.12, 0.1, 0)); q.waste.visible = false; trucks.append(q)
func goods(id: String) -> String:
	if not city.world: return GOODS.get(id, "w_crate_0")
	var q: Array = Plants.ALL[city.world][Rules.at(id)]; return "w_crate_%d" % (Rules.at(id) % 3) if q[3] == "road" or Plant.LOTS.has(q[5]) else Plant.model_name(q[5], 0)
func _next(id: String, w: Dictionary) -> String:
	var l: Array = NEXT.get(id, []) if not city.world else []; var i := Rules.at(id)
	if city.world or i >= 12: for k in range(i + 1, mini(i + 4, Rules.IDS.size())): l.append(Rules.IDS[k])
	l = l.filter(func(o): return w.halls[o] > 0 and not busy.has(o)); return l.pick_random() if l else ""
func _far(q: Truck, e: Traffic.Edge) -> int: return city.traffic._routes(e).get(q.c.next, 99)
func _unit(n: String) -> Node3D: # eine Palette mit Ware
	var g := Node3D.new(); add_child(g); if n.begins_with("w_crate"): city.put(n, g); return g
	city.put("w_pallet", g); var m := City.model(n); var a := m.get_aabb(); var k := minf(0.95 / a.size.x, minf(0.85 / a.size.y, 0.9 / a.size.z)); var c := a.get_center() * k; city.put(n, g, null, Vector3(-c.x, 0.12 - a.position.y * k, -c.z), k); return g
func _go(q: Truck, e: Traffic.Edge, stop: float) -> bool:
	if not e or q.c.curve or q.c.e == e or q.c.next == e: return false
	city.traffic.visit(q.c, e, stop); q.edge = e; q.state = "drive"; return true
func _send(q: Truck, w: Dictionary) -> void: # nächstes Ziel suchen
	if q.load:
		if q.load == "waste" and not q.to: var e := edge_of(Rules.IDS[0]); var mine := _far(q, e); if trucks.any(func(o): return o != q and o.load == "waste" and not o.to and _far(o, e) < mine): q.state = "roam"; return # der nähere fährt zuerst
		if not q.to or busy.get(q.to) != q:
			var l := [Rules.IDS[0]] if q.load == "waste" else [q.to]; q.to = ""
			for o in l: if o and w.halls[o] > 0 and not busy.has(o): q.to = o; busy[o] = q
		if q.to and _go(q, edge_of(q.to), STOP): return
	else:
		if not q.home and not q.to and trucks.filter(func(o): return o.load == "waste" or o.home).size() >= 2: # genug Müllwagen unterwegs: fertige Ware abholen
			var near := 99
			for id in Rules.IDS: if w.halls[id] > 0 and not busy.has(id) and _next(id, w): var far := _far(q, edge_of(id)) + randi() % 3; if far < near: near = far; q.to = id
			if q.to: busy[q.to] = q
		if q.to and _go(q, edge_of(q.to), STOP): return
		if not q.home and not q.to:
			var h: Array = city.info.homes.filter(func(o): return (o.q < 0 or not city.harbor) and not busy.has("home%d_%d" % [o.k, o.q]) and city.blaze != o); h.sort_custom(func(a, b): return _far(q, city._before(a)) < _far(q, city._before(b))); if h: q.home = h[0]; busy["home%d_%d" % [q.home.k, q.home.q]] = q
		if q.home and _go(q, city._before(q.home), -1.0): return
	q.state = "roam"
func _free(q: Truck) -> void: for k in busy.keys(): if busy[k] == q: busy.erase(k)
# Weg vom Fahrstreifen rückwärts auf den Hof: u = 0 Straße, 1 Ladeplatz. Vorwärts hinaus ist derselbe Weg
func _path(q: Truck, u: float) -> void:
	var p: Vector3 = city.spot(q.to); var A := Vector2(p.x, p.z + LANE); var C := Vector2(p.x + DOCK.x, p.z + LANE); var B := Vector2(p.x + DOCK.x, p.z + DOCK.y); var m := 1 - u
	q.c.p = m * m * A + 2 * m * u * C + u * u * B; var d := -(m * (C - A) + u * (B - C)); q.c.a = atan2(-d.y, d.x)
func _tub(i: int, h: Dictionary) -> Vector3: return Vector3(h.q * 17.75, 0.05, city._before(h).p.y + city._before(h).d.y * CityMap.PITCH / 2 - h.q * 0.33 * K * -1 + (i - 0.5) * 1.05)
func step(dt: float, w: Dictionary) -> void:
	for i in Rules.IDS.size():
		var id: String = Rules.IDS[i]; if city.plots[i].n > 0 and not lifts.has(id): var l := Lift.new(); add_child(l); l.setup(city); var p := CityMap.lot(i); l.pose(p.x + 0.55, p.z + BED, PI, 0.0); lifts[id] = l
	for q in trucks: _truck(q, dt, w)
	for h in heaps.duplicate():
		h[1] -= dt; h[0].scale = Vector3.ONE * clampf(minf((h[2] - h[1]) * 1.1, h[1] / 1.2), 0.01, 1) * h[3]; if h[1] <= 0: h[0].queue_free(); heaps.erase(h)
func _truck(q: Truck, dt: float, w: Dictionary) -> void:
	q.t += dt; var c := q.c
	match q.state:
		"new": # die ersten LKW stehen schon beim Laden, die übrigen sind unterwegs
			q.state = "roam"
			for id in Rules.IDS: if w.halls[id] > 0 and not busy.has(id) and trucks.find(q) < 3 and lifts.has(id) and (_next(id, w) or id == Rules.IDS[0]):
				c.e.cars.erase(c); c.off = true; c.e = edge_of(id); q.to = id; busy[id] = q; _path(q, 1); _reload(q, w); break
		"roam": if q.t > 0.5: q.t = 0.0; _send(q, w)
		"drive":
			if c.e != q.edge or c.curve or c.v > 0.05 or absf(c.s - (c.stop if c.stop >= 0 else c.e.L / 2)) > 0.12: return
			q.t = 0.0
			if q.home: q.state = "trash"; for i in 2: tubs.append(city.put("w_tub", self, null, _tub(i, q.home))); q.job.append(tubs[-1])
			if q.home: var m := city.put("worker", self, null, _tub(1, q.home) + Vector3(q.home.q * 0.2, 0, 1.1), 0.95, 0.0 if q.home.q > 0 else PI); q.job.append(m)
			else: city.traffic.park(c); q.state = "back"
		"trash": # Müllabfuhr: Tonne hoch, auskippen, wieder hinstellen
			for i in 2:
				var u := clampf(q.t / LIFTUP - i, 0, 1); var o: MeshInstance3D = q.job[i]; if u > 0.55: o.mesh = City.model("w_bin")
				var a := _tub(i, q.home); var b := Vector3(c.p.x + q.home.q * 0.35, 1.75, a.z); var k := smoothstep(0.05, 0.4, u) * (1 - smoothstep(0.65, 0.98, u)); o.position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 0.5, 0); o.rotation.z = smoothstep(0.4, 0.5, u) * (1 - smoothstep(0.6, 0.7, u)) * 2.0 * q.home.q
			q.job[2].position.y = 0.05 + absf(sin(q.t * 8)) * 0.1; var full := clampf((q.t / LIFTUP - 0.45) / 1.1, 0, 1); q.waste.visible = full > 0; q.waste.scale = Vector3(1, maxf(0.05, full), 1)
			if q.t > LIFTUP * 2 + 0.2: for o in q.job: o.queue_free(); tubs.erase(o)
			if q.t > LIFTUP * 2 + 0.2: q.job = []; q.home = {}; _free(q); q.load = "waste"; q.legs = 0; city.traffic.leave(c); done.trash += 1; q.state = "roam"; q.t = 1.0
		"back":
			var u := minf(1, q.t / PARK); _path(q, smoothstep(0.0, 1.0, u)); if u >= 1: c.e.shut = false; q.t = 0.0; q.state = "tip" if q.load == "waste" else "unload" if q.load else "empty"
		"tip":
			var u := q.t / 3.4; q.bed.rotation.z = smoothstep(0.0, 0.35, u) * (1 - smoothstep(0.72, 1.0, u)) * 0.85; q.waste.position.x = 1.12 - smoothstep(0.25, 0.55, u) * 1.5; q.waste.scale = Vector3.ONE * maxf(0.01, 1 - smoothstep(0.4, 0.62, u))
			if u > 0.4 and not q.job: var p: Vector3 = city.spot(q.to); var h := city.put("w_waste", self, null, Vector3(p.x + DOCK.x, 0.05, p.z + 2.75)); heaps.append([h, 9.0, 9.0, 1.05]); q.job = [h]; done.dump += 1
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
func _reload(q: Truck, w: Dictionary) -> void: # Gibt es eine Halle, die diese Ware braucht?
	q.t = 0.0; var n := _next(q.to, w); q.legs += 1
	if q.legs > 2 and not trucks.any(func(o): return o != q and (o.load == "waste" or o.home)): n = "" # einer muss immer Müll holen
	if not n: q.state = "wait"; return
	busy[n] = q; q.job = [n]; q.load = goods(q.to); for i in 2: q.units.append(_unit(q.load))
	q.state = "load"
# Eine Palette vom Stellplatz (f = 0) auf die Ladefläche (f = 1); Abladen läuft rückwärts
func _lift(q: Truck, k: int, f: float) -> void:
	var p: Vector3 = city.spot(q.to); var l: Lift = lifts[q.to]; var z := BED + (k - 0.5) * 2 * SLOT; var x := p.x; z += p.z; var m := x + 0.55
	l.run(f, [[0.0, m, p.z + BED, PI, 0.0], [0.12, x + 0.1, z, PI, 0.0], [0.2, x + 0.1, z, PI, 0.15], [0.3, m, z, PI, 0.3], [0.5, m, z, 0.0, 0.95], [0.62, x + DOCK.x - 1.0, z, 0.0, 0.95], [0.7, x + DOCK.x - 1.0, z, 0.0, 0.56], [0.82, m, z, 0.0, 0.56], [1.0, m, p.z + BED, PI, 0.0]])
	for i in 2:
		var o: Node3D = q.units[i]; var up := q.state == "load"; var g: float = f if i == k else (1.0 if i < k else 0.0); var on := g > 0.68; var bed := o.get_parent() == q.bed
		if on != bed: o.reparent(q.bed if on else self, false)
		if on: o.position = Vector3(1.12 + (i - 0.5) * 2 * SLOT / K, 0.1, 0); o.rotation = Vector3.ZERO; o.scale = Vector3.ONE / K
		else:
			o.scale = Vector3.ONE * (minf(1, q.t * 3) if up else 1.0); if g > 0.16: o.position = l.tip(); o.rotation.y = l.rotation.y + PI
			else: o.position = Vector3(x - 0.9, 0.08, p.z + BED + (i - 0.5) * 2 * SLOT); o.rotation.y = 0.0
