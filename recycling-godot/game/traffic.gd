class_name Traffic
# Verkehr, der sich nie berührt: eine Kreuzung gehört immer nur einem Fahrzeug, Ampeln schalten, Blaulicht bekommt Grün
const R := 3.0
const IN := 1.6
const LANE := 0.75
const GAP := 0.7
class Edge:
	var p: Vector2; var d: Vector2; var L: float; var a: int; var b: int; var n: Vector2; var cars := []; var gate := -1.0; var shut := false # gate: so weit dürfen die anderen vor, shut: gesperrt, solange ein LKW rangiert
	func at(s: float) -> Vector2: return p + d * s + n
class Car:
	var len: float; var speed: float; var v := 0.0; var e: Edge; var s := 0.0; var next: Edge; var curve := []; var size := 1.0; var u := 0.0; var p := Vector2.ZERO; var a := 0.0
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
func _link(a: Vector2i, b: Vector2i, lines: Array) -> void:
	for q in [[a, b], [b, a]]:
		var e := Edge.new(); var B := Vector2(CityMap.COLS[q[1].x], lines[q[1].y]); e.p = Vector2(CityMap.COLS[q[0].x], lines[q[0].y]); e.L = e.p.distance_to(B); e.d = (B - e.p) / e.L; e.a = q[0].x * 100 + q[0].y; e.b = q[1].x * 100 + q[1].y; e.n = Vector2(-e.d.y, e.d.x) * LANE
		edges.append(e); out.get_or_add(e.a, []).append(e)
func _init() -> void:
	var l := CityMap.lines(); var last := l.size() - 1
	for k in l.size(): for i in 2: _link(Vector2i(i, k), Vector2i(i + 1, k), l)
	for i in 3: for k in CityMap.ROWS: _link(Vector2i(i, k), Vector2i(i, k + 1), l)
	_link(Vector2i(0, 0), Vector2i(0, last), l); _link(Vector2i(2, 0), Vector2i(2, last), l)
func has_light(n: int) -> bool: return out[n].size() > 2
func light(e: Edge) -> String:
	if first.has(e.b): return "g" if (first[e.b].d.x == 0) == (e.d.x == 0) else "r"
	var q := fmod(clock + (e.b / 100 + e.b % 100) * 2.3, 15); var s := fmod(q + 7.5, 15) if e.d.x else q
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
	if c.near < INF: var l := o.filter(func(f): return absf(f.at(f.L / 2).y - c.near) < 30); if l: return l.pick_random() # bleibt in der Nähe seiner Halle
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
func add(length: float, speed: float, near := INF) -> Car: # near: möglichst in der Nähe dieser Reihe
	for k in 60:
		var e: Edge = edges.pick_random(); var s := R + length / 2 + 0.2
		if k < 50 and seen.is_valid() and seen.call(e.at(s)): continue
		if k < 40 and near < INF and absf(e.at(e.L / 2).y - near) > 25: continue
		if e.shut or e.cars.any(func(o): return o.rear() < s + length / 2 + GAP) or taken.values().any(func(q): return q.next == e): continue
		var c := Car.new(); c.len = length; c.speed = speed; c.e = e; c.s = s; c.next = _choose(e, c); e.cars.append(c); cars.append(c); return c
	return null
func _turn(c: Car) -> void:
	var e := c.e; var f := c.next; var A := e.at(e.L - R - c.len / 2); var B := f.at(R + c.len / 2); var straight := absf(e.d.dot(f.d)) > 0.5
	var C := (A + B) / 2 if straight else Vector2(B.x, A.y) if e.d.x else Vector2(A.x, B.y); var a := A if straight else e.at(e.L - IN); var b := B if straight else f.at(IN)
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
			if s < q[5]: c.p = q[0].lerp(q[1], s / q[5]); c.a = atan2(-c.e.d.y, c.e.d.x)
			elif s > q[5] + q[6]: c.p = q[3].lerp(q[4], minf(1, (s - q[5] - q[6]) / maxf(q[7], 1e-6))); c.a = atan2(-c.next.d.y, c.next.d.x)
			else: var t: float = (s - q[5]) / q[6]; var m := 1 - t; c.p = m * m * q[1] + 2 * m * t * q[2] + t * t * q[3]; var d: Vector2 = m * (q[2] - q[1]) + t * (q[3] - q[2]); c.a = atan2(-d.y, d.x)
		else: c.p = c.e.at(c.s); c.a = atan2(-c.e.d.y, c.e.d.x)
