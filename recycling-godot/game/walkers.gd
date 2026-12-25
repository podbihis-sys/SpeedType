class_name Walkers
# Leute im Park: biegen an jeder Kreuzung zufällig ab, bleiben mal stehen, gehen durch die Tore hinaus und herein
var pts: PackedVector2Array = []
var kinds := []
var to := []
var list := []
func _add(x: float, z: float, kind: String) -> int: pts.append(Vector2(x, z)); kinds.append(kind); to.append([]); return pts.size() - 1
func _link(a: int, b: int) -> void: to[a].append(b); to[b].append(a)
func _loop(rx: float, rz: float, n: int, kind: String) -> Array:
	var l := []
	for i in n: l.append(_add(cos(TAU * i / n) * rx, 27 + sin(TAU * i / n) * rz, kind))
	for i in n: _link(l[i], l[(i + 1) % n])
	return l
func _init() -> void:
	var r := _loop(8.6, 11.5, 24, "ring"); var p := _loop(5.9, 4.3, 16, "pond")
	for q in [[0, 0], [6, 4], [12, 8], [18, 12]]: _link(r[q[0]], p[q[1]])
	for q in [[18, 0, 9.7, "gate"], [13, -13.6, 24, "gate"], [23, 13.6, 24, "gate"], [6, 0, 41.4, "stop"], [10, -9.5, 32.9, "stop"], [2, 9.7, 33.3, "stop"]]: _link(r[q[0]], _add(q[1], q[2], q[3]))
func _ok(bike: bool, i: int) -> bool: return not bike or kinds[i] in ["ring", "gate"]
func _next(w, a: int, from: int) -> int:
	var l: Array = to[a].filter(func(i): return _ok(w.bike, i)); var q := l.filter(func(i): return i != from); return (q if q.size() else l).pick_random()
func add(speed: float, bike := false) -> Dictionary:
	var w := {speed = speed, bike = bike, p = Vector2.ZERO, a = 0.0, off = 0.55 if bike else 0.3, s = 0.0, wait = 0.0, out = false, from = 0, to = 0}
	w.from = range(pts.size()).filter(func(i): return _ok(bike, i)).pick_random(); w.to = _next(w, w.from, -1); w.p = pts[w.from]; list.append(w); return w
func step(dt: float) -> void:
	for w in list:
		if w.wait > 0:
			w.wait -= dt
			if w.wait <= 0 and w.out: w.out = false; w.from = range(pts.size()).filter(func(i): return kinds[i] == "gate").pick_random(); w.to = _next(w, w.from, -1); w.s = 0.0; w.p = pts[w.from]
			continue
		var slow: bool = w.bike and list.any(func(o): return o.bike and o != w and not o.out and (o.p - w.p).length() < 1.7 and (o.p - w.p).dot(Vector2(cos(w.a), -sin(w.a))) > 0.3 and cos(o.a - w.a) > 0.3) # nicht auffahren
		var A := pts[w.from]; var B := pts[w.to]; w.s += w.speed * dt * (0.35 if slow else 1.0)
		if w.s >= A.distance_to(B):
			var was: int = w.from; w.s -= A.distance_to(B); w.from = w.to
			if kinds[w.from] == "gate": w.out = true; w.wait = 1 + randf() * 4; continue
			if not w.bike and (kinds[w.from] == "stop" or (kinds[w.from] == "pond" and randf() < 0.05)): w.wait = 2 + randf() * 4
			w.to = _next(w, w.from, was); A = pts[w.from]; B = pts[w.to]
		var d := (B - A).normalized(); var k := 1 - exp(-dt * 7)
		w.p += (A + d * w.s + Vector2(-d.y, d.x) * w.off - w.p) * k + d * w.speed * dt * (1 - k)
		w.a = lerp_angle(w.a, atan2(-d.y, d.x), minf(1, dt * 6))
