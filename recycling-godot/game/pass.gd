class_name Pass
extends Node3D
# Durchfahrt: Autos und LKW biegen von der Straße auf den Hof, halten bei der Maschine und fahren auf der anderen Seite
# wieder auf die Straße. Niemand taucht auf dem Hof auf oder verschwindet dort.
const Z := 1.25       # Mitte der Fahrbahn auf dem Hof
const R := 1.95       # Bogen von der Straße auf den Hof
const ARC := R * 1.6232
const HALF := ARC + 5.0
const SIDE := 6.95    # Fahrspuren links und rechts vom Grundstück
const IN := 4.6       # hier biegt man ab
const OUT := 12.0     # hier fädelt man sich ein
const GATE := 9.0     # so weit rücken die anderen vor, während jemand herausfährt
const SOLO := ["cars", "trucks", "greycar", "bus_old", "bus_new", "racer", "ecar", "buggy", "rover", "snowmobile"]
const STAY := 2.6     # so lange arbeitet die Maschine
class Guest:
	var c: Traffic.Car; var id := ""; var body: MeshInstance3D; var load: MeshInstance3D; var units := []; var state := "roam"; var d := 0.0; var t := 0.0; var work := 0.0; var done := false; var mud := 0.0; var mat: ShaderMaterial; var turn := 0; var top := 0.0
var city: City
var halls := {}       # Halle -> {plant, kind, into, out, wash, stay, list, ein, aus}
var passed := {}
func setup(c: City) -> void: city = c
static func fit(m: Mesh, l: float, h: float, w: float) -> float: var a := m.get_aabb().size; return minf(1.12, minf(l / a.x, minf(h / a.y, w / a.z)))
func _edge(p: Vector3, side: int) -> Traffic.Edge:
	for e in city.traffic.edges: if e.way.is_empty() and absf(e.p.x - p.x - side * 7.7) < 0.1 and e.d.y * side > 0.5 and absf(e.at(e.L / 2).y - p.z + 0.5) < 0.6: return e
	return null
func add(id: String, plant: Node3D, kind: String, into: String, out: String, stay := STAY) -> void:
	if halls.has(id): halls[id].plant = plant; return
	var p := CityMap.lot(Rules.at(id)); var turn := CityMap.turn(p.x); var dir := Vector2(cos(turn), -sin(turn)); var h := {dir = dir, wall = CityMap.out2(Vector2(p.x, p.z)).dot(dir) - 0.1, land = CityMap.land(p.x), plant = plant, kind = kind, into = into, out = out, wash = kind == "wash", stay = stay, list = [], ein = _edge(p, -1), aus = _edge(p, 1), p = p}; halls[id] = h
	for i in (3 if halls.size() < 6 else 2): _new(id, h, i)
func _new(id: String, h: Dictionary, i: int) -> void:
	var g := Guest.new(); g.id = id; g.turn = i + Rules.at(id) * 3; g.mat = city._mat(city.world); var solo: bool = h.into in SOLO and h.out in SOLO; var n := Node3D.new(); g.body = city.put("w_truck_%d" % (g.turn % 5), n, g.mat, Vector3.ZERO, Haul.K)
	if not solo:
		if h.kind == "depot": g.units = [0, 1].map(func(k): return city.put("w_crate_%d" % k, n, null, Vector3(-0.334 + (k - 0.5) * 2 * Haul.SLOT, 0.62, 0)))
		else: g.load = city.put("w_pallet", n, g.mat)
		city.put("w_bed", n, null, Vector3(-0.334, 0.485, 0), Haul.K)
	_dress(g, h, false); var length := 3.2 if not solo else g.body.mesh.get_aabb().size.x * g.body.scale.x + 0.1; city.blob(n, Vector2(length + 0.5, 1.7), 0.035, 0.5, 0.6)
	if i < 2: g.c = Traffic.Car.new(); g.c.len = length; g.c.speed = 3.6; g.c.e = h.ein; g.c.off = true; city.traffic.cars.append(g.c); g.state = "in"; g.d = HALF - 0.5 - i * (length + 0.8) # zwei stehen beim Bau schon da
	else: g.c = city.traffic.add(length, 3.6, h.land)
	if not g.c: n.free(); return
	g.c.near = h.land; g.c.node = n; city.add_child(n); h.list.append(g)
# Aussehen vor und nach der Maschine
func _dress(g: Guest, h: Dictionary, done: bool) -> void:
	g.done = done; g.work = 0.0
	if h.kind == "depot": for u in g.units: u.visible = done
	elif g.load:
		var m := City.model(Plant.model_name(h.out if done else h.into, g.turn)); var k := fit(m, 2.1, 1.2, 1.0); var a := m.get_aabb(); g.load.mesh = m; g.load.scale = Vector3.ONE * k; g.load.position = Vector3(-0.334 - a.get_center().x * k, 0.57 - a.position.y * k, -a.get_center().z * k); g.top = 0.57 + a.size.y * k; g.load.visible = done or h.kind != "crane"
	else: var m := City.model(Plant.model_name(h.out if done else h.into, g.turn)); var k := fit(m, 2.8, 1.8, 1.2); g.body.mesh = m; g.body.scale = Vector3.ONE * k; g.body.position.x = -m.get_aabb().get_center().x * k; g.top = m.get_aabb().size.y * k
	if h.wash: g.mud = 0.0 if done else 1.0
func seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; if not cam: return false
	for q in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]: if cam.is_position_in_frustum(Vector3(p.x, 0.8, p.y) + q): return true
	return false
func _place(g: Guest, h: Dictionary) -> void:
	var p: Vector3 = h.p; var d := g.d; var c := g.c
	if d > ARC and d < HALF * 2 - ARC: c.p = Vector2(p.x - 5 + d - ARC, p.z + Z); c.a = 0.0; Traffic._show(c); return
	var last := d >= HALF; var u := (d - (HALF * 2 - ARC)) / ARC if last else d / ARC; u = clampf(u, 0, 1); var m := 1 - u; var x := SIDE if last else -SIDE
	var A := Vector2(5, Z) if last else Vector2(x, Z + R); var C := Vector2(x, Z); var B := Vector2(x, Z + R) if last else Vector2(-5, Z); var v := m * (C - A) + u * (B - C); c.p = Vector2(p.x, p.z) + m * m * A + 2 * m * u * C + u * u * B; c.a = atan2(-v.y, v.x); Traffic._show(c)
func step(dt: float, w: Dictionary) -> void:
	for id in halls:
		var h: Dictionary = halls[id]; if w.halls[id] <= 0: continue
		var run: bool = w.auto[id] or w.prog[id] > 0; h.list.sort_custom(func(a, b): return a.d > b.d); var ahead := INF; var here: Guest = null; var waiting: int = h.list.filter(func(g): return (g.state == "in" and g.d < HALF + 2) or g.state == "drive").size()
		for g in h.list:
			g.t += dt; var c: Traffic.Car = g.c; if h.wash: g.mat.set_shader_parameter("dirt", g.mud); g.mat.set_shader_parameter("dirt_dir", h.dir); g.mat.set_shader_parameter("dirt_x", h.wall if g.state == "in" and g.d < HALF + 4 else 1e6)
			if g.state == "roam":
				if g.done:
					if h.wash and not g.load: # wird unterwegs langsam wieder schmutzig
						g.mud = minf(1, g.mud + dt / 14)
						if g.mud >= 1: g.done = false; g.work = 0.0
					elif g.t > 6 and (g.t > 50 or not seen(c.pos)): _dress(g, h, false) # außer Sicht liefert er ab und lädt neu
				elif waiting < 2 and not c.curve and c.e != h.ein and c.next != h.ein: city.traffic.visit(c, h.ein, IN); g.state = "drive"; waiting += 1
			elif g.state == "drive":
				if c.e == h.ein and not c.curve and absf(c.s - IN) < 0.15 and ahead > c.len + 0.7: city.traffic.leave(c); c.off = true; g.state = "in"; g.d = 0.0; g.t = 0.0
			if g.state != "in": continue
			var v := 2.6; var stop := ahead - c.len / 2 - 0.6; var hold: float = h.stay
			if not g.done:
				if hold > 0: # unter der Maschine stehen bleiben, bis die Arbeit fertig ist
					stop = minf(stop, HALF)
					if g.d >= HALF - 0.02:
						here = g; if run: g.work += dt / hold
						if g.work >= 0.72 and h.kind != "depot" and not g.get_meta("new", false): var k: float = g.work; _dress(g, h, true); g.done = false; g.work = k; g.set_meta("new", true)
						if h.kind == "depot": for i in 2: g.units[i].visible = g.work > 0.32 + i * 0.5
						if g.work >= 1: g.done = true; g.remove_meta("new"); passed[id] = passed.get(id, 0) + 1
				elif absf(g.d - HALF) < 2.4: # langsam hindurch
					here = g; v = 1.2 if run else 0.0
					if g.d > HALF and h.into != h.out and not g.get_meta("new", false): _dress(g, h, true); g.done = false; g.set_meta("new", true)
					if g.d > HALF + 2.2: g.done = true; g.remove_meta("new"); g.mud = 0.0; passed[id] = passed.get(id, 0) + 1
			var out := HALF + 6.2 - c.len / 2; var e: Traffic.Edge = h.aus
			var turn: bool = g.d < out + 0.02 and e.cars.any(func(o): return o.wait > 12 and o.s + o.len / 2 <= GATE + 0.05) # Reißverschluss: wer auf der Straße lange wartet, ist dran
			if g.d > out - 1.2: e.gate = -1.0 if turn else GATE # erst schauen, dann einzeln einfädeln
			if g.d <= out - 0.06 or (g.d < out + 0.02 and (turn or ahead < INF or not _clear(e, c))): stop = minf(stop, out)
			g.d += clampf(minf(v, sqrt(maxf(0, stop - g.d) * 6)) * dt, 0, maxf(0, stop - g.d)); if g.d > ARC + 0.8 + c.len / 2 - 1.0 and c.e == h.ein: h.ein.cars.erase(c)
			_place(g, h); ahead = g.d - c.len / 2
			if g.d >= HALF * 2 - 0.01: c.e = e; city.traffic.enter(c, OUT); e.gate = -1.0; g.state = "roam"; g.t = 0.0; g.d = 0.0
		h.plant.guest = here
func _clear(e: Traffic.Edge, c: Traffic.Car) -> bool:
	var h: Traffic.Car = city.traffic.taken.get(e.b); if h and h.e == e and h.curve and h.u * h.size < 3.6: return false # biegt vorn gerade erst ab
	return e.cars.all(func(o): return o.rear() > OUT + c.len / 2 + Traffic.GAP or o.s + o.len / 2 <= GATE + 0.05)
