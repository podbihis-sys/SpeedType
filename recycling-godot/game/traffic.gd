class_name Traffic
# Verkehr, der sich nie berührt: eine Kreuzung gehört immer nur einem Fahrzeug, Ampeln schalten, Blaulicht bekommt Grün
const R := 3.0
const IN := 1.6
const LANE := 0.75
const GAP := 0.7
class Edge:
	var p: Vector2; var d: Vector2; var L: float; var a: int; var b: int; var n: Vector2; var land := 0; var land2 := 0; var p2: Vector2; var d2: Vector2; var n2: Vector2; var way: PackedVector2Array; var far: PackedFloat32Array # way: Kurve in der Welt, nur bei Straßen zwischen den Vierteln
	var cars := []; var gate := -1.0; var shut := false # gate: so weit dürfen die anderen vor, shut: gesperrt, solange ein LKW rangiert
	func at(s: float) -> Vector2: return p + d * s + n if way.is_empty() or s < L / 2 else p2 - d2 * (L - s) + n2
	func side(k: float) -> int: return land if k < L / 2 else land2
	func pose(s: float) -> Vector3: # Ort und Richtung in der Welt: x, z, Winkel
		if way.is_empty(): var q := CityMap.out2(at(s)); return Vector3(q.x, q.y, atan2(-d.y, d.x) + CityMap.turn(p.x))
		var i := clampi(far.bsearch(clampf(s, 0, L)), 1, far.size() - 1); var u := clampf((s - far[i - 1]) / maxf(far[i] - far[i - 1], 1e-4), 0, 1); var v := way[i] - way[i - 1]; var a0 := (way[i] - way[maxi(0, i - 2)]).angle(); var a1 := (way[mini(way.size() - 1, i + 1)] - way[i - 1]).angle(); var w := lerp_angle(a0, a1, u)
		var c := way[i - 1] + v * u + Vector2(-sin(w), cos(w)) * LANE; return Vector3(c.x, c.y, -w)
class Car:
	var len: float; var speed: float; var v := 0.0; var e: Edge; var s := 0.0; var next: Edge; var curve := []; var size := 1.0; var u := 0.0; var p := Vector2.ZERO; var a := 0.0
	var land := 0; var pos := Vector2.ZERO; var ang := 0.0 # Block der logischen Lage; Ort und Richtung in der Welt
	var goal: Edge; var hold := false; var siren := false; var way := {}; var node: Node3D
	var wait := 0.0; var near := INF; var stop := -1.0; var off := false # Haltepunkt (-1 = Mitte), steht auf einem Hof
	func rear() -> float: return s - len / 2 - (3.0 if stop >= 0 and e == goal else 0.0) # wer gleich rückwärts fährt, bekommt Platz
var edges: Array[Edge] = []
var out := {}
var cars: Array[Car] = []
var taken := {}
var first := {}
var clock := 0.0
var seen := Callable() # neue Fahrzeuge kommen dort dazu, wo man gerade nicht hinschaut
func _edge(a: int, b: int, p: Vector2, q: Vector2, land: int) -> Edge:
	var e := Edge.new(); e.p = p; e.p2 = q; e.L = p.distance_to(q); e.d = (q - p) / e.L; e.d2 = e.d; e.a = a; e.b = b; e.n = Vector2(-e.d.y, e.d.x) * LANE; e.n2 = e.n; e.land = land; e.land2 = land
	edges.append(e); out.get_or_add(a, []).append(e); return e
static func node(k: int, i: int, j: int) -> int: return k * 100 + i * 10 + j
func _init() -> void:
	if CityMap.world < 0: CityMap.use(0)
	for k in CityMap.blocks.size():
		var g: Dictionary = CityMap.blocks[k]; var pairs := []
		for j in g.lines.size(): for i in g.cols.size():
			if i + 1 < g.cols.size(): pairs.append([i, j, i + 1, j])
			if j + 1 < g.lines.size() and (k != CityMap.PARK or i != 1): pairs.append([i, j, i, j + 1])
		for q in pairs: var A := Vector2(g.cols[q[0]], g.lines[q[1]]); var B := Vector2(g.cols[q[2]], g.lines[q[3]]); _edge(node(k, q[0], q[1]), node(k, q[2], q[3]), A, B, k); _edge(node(k, q[2], q[3]), node(k, q[0], q[1]), B, A, k)
	for r in CityMap.WORLDS[CityMap.world].roads: _bend(r.slice(0, 4), r.slice(4)); _bend(r.slice(4), r.slice(0, 4))
# Kurvige Straße zwischen zwei Vierteln. Die ersten und letzten Meter sind gerade, dort gilt die gerade Rechnung der Blöcke
const STUB := 7.5
static func curve(f: Array, g: Array) -> PackedVector2Array:
	var F: Dictionary = CityMap.blocks[f[0]]; var G: Dictionary = CityMap.blocks[g[0]]; var df: Vector2 = CityMap.DIR[f[3]]; var dg: Vector2 = CityMap.DIR[g[3]]
	var A := Vector2(F.cols[f[1]], F.lines[f[2]]); var B := Vector2(G.cols[g[1]], G.lines[g[2]]); var a0 := CityMap.out2(A); var a1 := CityMap.out2(A + df * STUB); var b1 := CityMap.out2(B + dg * STUB); var b0 := CityMap.out2(B)
	var k := a1.distance_to(b1) * 0.42; var c := a1 + (a1 - a0).normalized() * k; var d := b1 + (b1 - b0).normalized() * k; var l: PackedVector2Array = [a0]
	for i in 41: l.append(a1.bezier_interpolate(c, d, b1, i / 40.0))
	l.append(b0); return l
func _bend(f: Array, g: Array) -> void:
	var F: Dictionary = CityMap.blocks[f[0]]; var G: Dictionary = CityMap.blocks[g[0]]; var A := Vector2(F.cols[f[1]], F.lines[f[2]]); var B := Vector2(G.cols[g[1]], G.lines[g[2]])
	var e := _edge(node(f[0], f[1], f[2]), node(g[0], g[1], g[2]), A, A + CityMap.DIR[f[3]], f[0]); e.way = curve(f, g); e.p2 = B; e.d2 = -CityMap.DIR[g[3]]; e.n2 = Vector2(-e.d2.y, e.d2.x) * LANE; e.land2 = g[0]; var s := 0.0; e.far = [0.0]
	for i in range(1, e.way.size()): s += e.way[i].distance_to(e.way[i - 1]); e.far.append(s)
	e.L = s
func has_light(n: int) -> bool: return out[n].size() > 2
func light(e: Edge) -> String:
	if first.has(e.b): return "g" if (first[e.b].d2.x == 0) == (e.d2.x == 0) else "r"
	var q := fmod(clock + (e.b / 10 % 10 + e.b % 10) * 2.3, 15); var s := fmod(q + 7.5, 15) if e.d2.x else q
	return "g" if s < 5.8 else "y" if s < 6.8 else "r"
func _routes(goal: Edge) -> Dictionary:
	var dist := {goal: 0}; var todo := [goal]; var i := 0
	while i < todo.size():
		var g: Edge = todo[i]; i += 1
		for e in edges: if e.b == g.a and e.a != g.b and not dist.has(e): dist[e] = dist[g] + 1; todo.append(e)
	return dist
func _choose(e: Edge, c: Car) -> Edge:
	var o: Array = out[e.b].filter(func(f): return f.b != e.a)
	if c.goal and e != c.goal: return o.reduce(func(a, f): return f if c.way.get(f, 99) < c.way.get(a, 99) else a)
	if c.near < INF: var l := o.filter(func(f): return f.land2 == int(c.near) or f.land == int(c.near) and e.land2 != int(c.near)); if l: return l.pick_random() # bleibt in der Nähe seiner Halle
	return o.pick_random()
func send(c: Car, goal: Edge, hold := false) -> void:
	c.goal = goal; c.hold = hold; c.siren = goal != null
	if goal: c.way = _routes(goal); if not c.curve and taken.get(c.e.b) != c: c.next = _choose(c.e, c)
# Ein LKW fährt an seinen Haltepunkt, ohne Blaulicht
func visit(c: Car, goal: Edge, stop: float) -> void: send(c, goal, true); c.siren = false; c.stop = stop
func leave(c: Car) -> void: send(c, null); c.stop = -1.0
func park(c: Car) -> void: c.e.cars.erase(c); c.e.shut = true; c.off = true; c.v = 0.0; leave(c)
func clear(c: Car, s: float) -> bool: return not c.e.cars.any(func(o): return o.rear() < s + c.len / 2 + GAP) and not taken.values().any(func(q): return q.next == c.e and q != c)
func enter(c: Car, s: float) -> void: c.e.cars.append(c); c.e.shut = false; c.off = false; c.s = s; c.v = 0.0; c.next = _choose(c.e, c)
func remove(c: Car) -> void: cars.erase(c); c.e.cars.erase(c); if taken.get(c.e.b) == c: taken.erase(c.e.b)
func add(length: float, speed: float, near := INF) -> Car: # near: möglichst in diesem Viertel
	for k in 60:
		var e: Edge = edges.pick_random(); var s := R + length / 2 + 0.2
		if e.way: continue
		if k < 50 and seen.is_valid() and seen.call(CityMap.out2(e.at(s))): continue
		if k < 40 and near < INF and e.land != int(near): continue
		if e.shut or e.cars.any(func(o): return o.rear() < s + length / 2 + GAP) or taken.values().any(func(q): return q.next == e): continue
		var c := Car.new(); c.len = length; c.speed = speed; c.e = e; c.s = s; c.next = _choose(e, c); e.cars.append(c); cars.append(c); c.p = e.at(s); c.a = atan2(-e.d.y, e.d.x); _show(c); return c
	return null
func _turn(c: Car) -> void:
	var e := c.e; var f := c.next; var A := e.at(e.L - R - c.len / 2); var B := f.at(R + c.len / 2); var straight := absf(e.d2.dot(f.d)) > 0.5
	var C := (A + B) / 2 if straight else Vector2(B.x, A.y) if e.d2.x else Vector2(A.x, B.y); var a := A if straight else e.at(e.L - IN); var b := B if straight else f.at(IN)
	var l1 := A.distance_to(a); var l2 := A.distance_to(B) if straight else a.distance_to(b) * 1.12; var l3 := b.distance_to(B); c.curve = [A, a, C, b, B, l1, l2, l3]; c.size = l1 + l2 + l3; c.u = 0
func step(dt: float) -> void:
	clock += dt; first.clear()
	for c in cars: if c.siren and not c.curve and not (c.hold and c.e == c.goal): first[c.e.b] = c.e
	var line: Array[Car] = cars.duplicate(); line.sort_custom(func(a, b): return a.wait > b.wait) # wer am längsten steht, darf zuerst
	for c in line:
		if c.off: continue
		c.wait = c.wait + dt if c.v < 0.05 else 0.0
		if c.curve:
			c.v = minf(c.speed * (1.5 if c.siren else 0.7), c.v + dt * 4); c.u += c.v * dt / c.size
			if c.u >= 1: taken.erase(c.e.b); c.e = c.next; c.s = R + c.len / 2; c.e.cars.append(c); c.curve = []; c.next = _choose(c.e, c)
		else:
			var e := c.e; var stop := e.L - R - c.len / 2; var room := stop - c.s
			if c.hold and e == c.goal: room = maxf(0, minf(room, (c.stop if c.stop >= 0 else e.L / 2) - c.s))
			if e.gate >= 0 and c.s + c.len / 2 <= e.gate + 0.02: room = minf(room, maxf(0, e.gate - c.len / 2 - c.s))
			for o in e.cars: if o != c and o.s > c.s: room = minf(room, o.rear() - c.s - c.len / 2 - GAP)
			var h: Car = taken.get(e.b)
			if h and h != c and h.e == e: room = minf(room, h.s + (h.u * h.size * 0.8 if h.curve else 0.0) - h.len / 2 - c.s - c.len / 2 - GAP)
			var need := R + c.len + GAP
			if c.wait > (16 if c.goal else 8) and not c.siren and taken.get(e.b) != c and (c.next.shut or c.next.cars.any(func(o): return o.rear() <= need)): # vorn ist alles voll: eine freie Straße nehmen
				var free: Array = out[e.b].filter(func(f): return f.b != e.a and f != c.next and not f.shut and f.cars.all(func(o): return o.rear() > need) and (not c.goal or (c.next != c.goal and c.way.get(f, 99) <= c.way.get(c.next, 99) + 3)))
				if free: c.next = free.pick_random()
			var go := c.s > stop - 2.5 and not taken.has(e.b) and (c.siren or not has_light(e.b) or light(e) == "g") and room >= stop - c.s - 1e-4 and not c.next.shut and c.next.cars.all(func(o): return o.rear() > need)
			if go or taken.get(e.b) == c: taken[e.b] = c; room = minf(room, stop - c.s) + 3
			c.v = maxf(0, minf(minf(c.speed * (2 if c.siren else 1), c.v + dt * 3), sqrt(maxf(0, room) * 5)))
			c.s += minf(c.v * dt, maxf(0, stop - c.s if taken.get(e.b) == c else room))
			if taken.get(e.b) == c and c.s >= stop - 1e-4: e.cars.erase(c); _turn(c)
		if c.curve:
			var q: Array = c.curve; var s: float = c.u * c.size
			if s < q[5]: c.p = q[0].lerp(q[1], s / q[5]); c.a = atan2(-c.e.d2.y, c.e.d2.x)
			elif s > q[5] + q[6]: c.p = q[3].lerp(q[4], minf(1, (s - q[5] - q[6]) / maxf(q[7], 1e-6))); c.a = atan2(-c.next.d.y, c.next.d.x)
			else: var t: float = (s - q[5]) / q[6]; var m := 1 - t; c.p = m * m * q[1] + 2 * m * t * q[2] + t * t * q[3]; var d: Vector2 = m * (q[2] - q[1]) + t * (q[3] - q[2]); c.a = atan2(-d.y, d.x)
			_show(c)
		else: c.p = c.e.at(c.s); var w := c.e.pose(c.s); c.pos = Vector2(w.x, w.y); c.ang = w.z; var h := c.e.d if c.s < c.e.L / 2 else c.e.d2; c.a = atan2(-h.y, h.x)
static func _show(c: Car) -> void: c.pos = CityMap.out2(c.p); c.ang = c.a + CityMap.turn(c.p.x) # logische Lage in die Welt übertragen
