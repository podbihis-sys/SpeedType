class_name Harbor
extends Node3D
# Hafen: Müllschiff legt an, der Greifer lädt auf LKW um, die Umschlaghalle macht daraus Ware, der zweite Kran belädt das Frachtschiff.
# Alles hängt nur an der Uhr t, deshalb passen Schiff, Kran und LKW immer zusammen.
const ROUND := 60.0   # alle 60 s neue Schiffe
const WORK := 42.0    # so lange liegen sie am Kai
const BEAT := 5.0     # ein Kranspiel
const LOADS := 8
const KAI := 20.2     # Mitte der Kräne
const OUT := 21.2     # Fahrspur nach Norden, unter dem Kran
const BACK := 19.2    # Fahrspur zurück
const BERTH := 25.6
const SEA := -0.5
const LINES := [[0.0, 0.0], [-78.0, 26.0]] # zwei gleiche Anlagen: Lage und Zeitversatz
const A := -6.0       # Liegeplatz Müll
const B := -34.0      # Liegeplatz Ware
const HALL := -20.0
const SLOTS := [Vector2(3.4, -1), Vector2(3.4, 1), Vector2(0.8, -1), Vector2(0.8, 1), Vector2(-1.8, -1), Vector2(-1.8, 1), Vector2(-4.2, -1), Vector2(-4.2, 1)]
var lines := []
var gulls := []
var buoys := []
static func ramp(q: float) -> float: # Kranspiele seit dem Anlegen, sanft an und aus
	q = clampf(q, 0, WORK); return (q * q / 4 if q < 2 else 40 - (WORK - q) * (WORK - q) / 4 if q > WORK - 2 else q - 1) / BEAT
static func far(s: float) -> float: return 0.35 * s * s if s < 8 else 22.4 + (s - 8) * 5.6
# Schiff k (0/1) an einem Liegeplatz: Ort, Drehung und ob es liegt (0), geht (1) oder kommt (-1)
static func sail(t: float, k: int, z: float) -> Array:
	var p := fposmod(t - k * ROUND, ROUND * 2); if p < WORK: return [Vector2(BERTH, z), 0.0, 0]
	var go := p < WORK + 39; var d := far(p - WORK if go else ROUND * 2 - p); var u := clampf((d - 1) / 30, 0, 1); var x := BERTH + 9 * u * u * (3 - 2 * u)
	return [Vector2(x, z - d if go else z + d), (-1 if go else 1) * 9 * 6 * u * (1 - u) / 30, 1 if go else -1]
static func key(f: float, l: Array) -> float:
	for i in range(1, l.size()): if f <= l[i][0]: return lerpf(l[i - 1][1], l[i][1], smoothstep(l[i - 1][0], l[i][0], f))
	return l.back()[1]
# Rundkurs der LKW: Kran, Halle, Kran, zwei Wartepunkte auf dem Rückweg
static func road(z0: float) -> Curve3D:
	var c := Curve3D.new(); c.bake_interval = 0.4; var r := 1.0
	c.add_point(Vector3(OUT, 0, A)); c.add_point(Vector3(OUT, 0, HALL)); c.add_point(Vector3(OUT, 0, B)); c.add_point(Vector3(OUT, 0, B - 4.5), Vector3.ZERO, Vector3(0, 0, -r * 1.3)); c.add_point(Vector3(BACK, 0, B - 4.5), Vector3(0, 0, -r * 1.3), Vector3.ZERO)
	c.add_point(Vector3(BACK, 0, -1.5), Vector3.ZERO, Vector3(0, 0, r * 1.3)); c.add_point(Vector3(OUT, 0, -1.5), Vector3(0, 0, r * 1.3), Vector3.ZERO); c.add_point(Vector3(OUT, 0, A))
	for i in c.point_count: c.set_point_position(i, c.get_point_position(i) + Vector3(0, 0.05, z0))
	return c
func setup(city: City) -> void:
	var put := func(n: String, p: Node3D, pos := Vector3.ZERO, k := 1.0, ry := 0.0) -> MeshInstance3D: return city.put("p_" + n, p, null, pos, k, ry)
	put.call("quay", self)
	for q in LINES:
		var L := {z = q[0], off = q[1], ships = [], lorries = [], cranes = [], road = road(q[0])}; put.call("shed", self, Vector3(22.62, 0.05, L.z + HALL), 1.0, PI / 2)
		for berth in 2: for k in 2:
			var s := Node3D.new(); add_child(s); s.rotation.y = PI / 2; put.call("feeder" if berth else "bulk", s); var wake: Node3D = put.call("wake", s, Vector3(0, 0.06, 0)); var cargo := []
			if berth: for i in LOADS: cargo.append(put.call("box_%d" % ((i + 3) % 4), s, Vector3(SLOTS[i].x, 1.9, SLOTS[i].y)))
			else: cargo.append(put.call("pile", s, Vector3(0.4, 2.2, 0)))
			L.ships.append({n = s, k = k, z = L.z + (B if berth else A), box = berth == 1, cargo = cargo, wake = wake})
		for berth in 2:
			var g := Node3D.new(); add_child(g); g.position = Vector3(KAI, 0.05, L.z + (B if berth else A)); put.call("box_crane" if berth else "grab_crane", g); var tr := Node3D.new(); g.add_child(tr); put.call("trolley", tr); var rope: Node3D = put.call("rope", tr); var hook := Node3D.new(); tr.add_child(hook)
			var tool: Node3D = put.call("spreader" if berth else "grab", hook); tool.rotation.y = PI / 2; var load := []
			if berth: for i in 4: load.append(put.call("box_%d" % i, hook, Vector3(0, -1, 0), 1.0, PI / 2))
			else: load.append(put.call("handful", hook))
			L.cranes.append({n = g, tr = tr, rope = rope, hook = hook, load = load, z = g.position.z})
		for i in 5:
			var l := Node3D.new(); add_child(l); put.call("lorry", l); city.blob(l, Vector2(3.9, 1.75), 0.02, 0.5, 0.6); var cargo := [put.call("heap", l)]; for k in 4: cargo.append(put.call("box_%d" % k, l, Vector3(-0.4, 0.74, 0)))
			L.lorries.append({n = l, cargo = cargo})
		lines.append(L)
	for i in 5: gulls.append(put.call("gull", self, Vector3.ZERO, 1.3))
	for i in 7: var b: Node3D = put.call("buoy", self, Vector3(31 if i % 2 else 39, SEA, 34 - i * 27)); buoys.append(b)
	for i in 3: city.put("boat_%d" % i, self, city.raw_mat, Vector3(25.4, SEA, 15.4 + i * 6.5))
	for l in LINES: for i in 2: city.put("worker", self, null, Vector3(18.3, 0.05, l[0] + [A + 1.6, B - 1.6][i]), 0.95, -0.4 + i)
static func show_one(l: Array, i: int) -> void: for k in l.size(): l[k].visible = k == i
func step(t: float) -> void:
	for L in lines:
		var q: float = t + L.off + ROUND * 2; var c := ramp(fmod(q, ROUND)); var total := floori(q / ROUND) * LOADS + c; var n := floori(total); var f := total - n
		for s in L.ships:
			var o := sail(q, s.k, s.z); s.n.position = Vector3(o[0].x, SEA + sin(t * 1.1 + s.z) * 0.05, o[0].y); s.n.rotation = Vector3(0, PI / 2 + o[1], sin(t * 0.8 + s.z) * 0.006); s.wake.visible = o[2] != 0
			if s.box: var have := LOADS if o[2] > 0 else 0 if o[2] < 0 else clampi(floori(c - 0.15) + 1, 0, LOADS); for i in LOADS: s.cargo[i].visible = i < have
			else: var left := 0.0 if o[2] > 0 else 1.0 if o[2] < 0 else 1 - clampf((c - 0.18) / (LOADS - 0.8), 0, 1); s.cargo[0].visible = left > 0.02; s.cargo[0].scale.y = maxf(left, 0.02)
		# Greifer: Schiff -> LKW
		var g: Dictionary = L.cranes[0]; var over := key(f, [[0, 1], [0.3, 1], [0.56, 0], [0.8, 0], [1, 1]]); var up := key(f, [[0, 1], [0.08, 1], [0.2, 0], [0.32, 1], [0.58, 1], [0.68, 0], [0.75, 0], [0.86, 1], [1, 1]]); var at := n if f < 0.5 else n + 1
		_crane(g, over, lerpf(1.7 if over > 0.5 else 2.0, 5.4, up), OUT, BERTH + [0.6, -0.6][at % 2], [-2.6, 2.2, -0.6, 3.2, 0.6, -1.8, 1.6, -3.0][at % 8]); g.load[0].visible = f > 0.2 and f < 0.72
		# Containerkran: LKW -> Schiff
		var b: Dictionary = L.cranes[1]; over = key(f, [[0, 1], [0.17, 1], [0.42, 0], [0.76, 0], [1, 1]]); up = key(f, [[0, 1], [0.04, 1], [0.13, 0], [0.17, 0], [0.28, 1], [0.52, 1], [0.65, 0], [0.69, 0], [0.8, 1], [1, 1]]); var slot: Vector2 = SLOTS[(n if f < 0.5 else n + 1) % LOADS]
		_crane(b, over, lerpf(2.4 if over > 0.5 else 1.79, 5.6, up), OUT, BERTH + slot.y, -slot.x); show_one(b.load, n % 4 if f >= 0.67 else (n + 3) % 4 if f < 0.15 else -1)
		# LKW: rücken bei jedem Kranspiel einen Halt weiter
		var length: float = L.road.get_baked_length(); var stops := [0.0, A - HALL, A - B, length - 41.5, length - 18.5, length]
		for i in 5:
			var l: Dictionary = L.lorries[i]; var s := posmod(n + i, 5); var from: float = stops[s - 1] if s else stops[4]; var to: float = stops[s] if s else length; var d := lerpf(from, to, smoothstep(0.0, 0.6, f)); var p: Vector3 = L.road.sample_baked(d); var h: Vector3 = L.road.sample_baked(fmod(d + 0.5, length)) - L.road.sample_baked(fposmod(d - 0.5, length))
			l.n.position = p; l.n.rotation.y = atan2(-h.z, h.x); show_one(l.cargo, [0 if f > 0.72 else -1, 0 if f < 0.8 else 1 + (n + 1) % 4, 1 + n % 4 if f < 0.67 else -1, -1, -1][s])
			for k in 5: l.cargo[k].scale = Vector3.ONE * (1.0 if s != 1 else maxf(0.02, 1 - smoothstep(0.64, 0.8, f)) if k == 0 else maxf(0.02, smoothstep(0.8, 0.95, f)))
	for i in gulls.size(): var a := t * (0.35 + i * 0.05) + i * 1.3; var r := 5.0 + i * 1.7; gulls[i].position = Vector3(27 + cos(a) * r, 7.5 + sin(t * 0.7 + i) * 0.8, -14 - i * 17 + sin(a) * r * 1.6); gulls[i].rotation = Vector3(sin(t * 5 + i) * 0.12, atan2(-cos(a) * 1.6, -sin(a)), 0)
	for i in buoys.size(): buoys[i].position.y = SEA + sin(t * 1.3 + i) * 0.07; buoys[i].rotation.z = sin(t + i * 2) * 0.09
func _crane(g: Dictionary, over: float, y: float, near: float, away: float, dz: float) -> void:
	g.n.position.z = g.z + dz * over; g.tr.position.x = lerpf(near, away, over) - KAI; g.hook.position.y = y; g.rope.position.y = y + 0.3; g.rope.scale.y = maxf(0.1, 6.9 - y - 0.3)
