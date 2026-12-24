class_name Yard
extends Node3D
# Hochregallager, LKW-Depot und Versandzentrum der Heimatstadt: jeder Arbeitsschritt hängt am Balken der Halle
const LEVEL := 1.3
const COLS := 10
const RACK_Z := -0.9
const BAY := 2.2
const ROAD := 0.9
static var count := {rack = 17, depot = 1, ship = 0}
var city: City
var id := ""
var prog := 0.0
var last := 0.0
var fx: CPUParticles3D
var parts := 1        # Arbeitsschritte je Durchlauf
var lift: Lift
var held: Node3D
var worker: Node3D
var goods := []
var trucks := []      # [Knoten, Ladung]
var hook: Node3D
var pile := []
var t := 0.0
func setup(c: City, what: String) -> void:
	city = c; id = what; parts = maxi(1, roundi(Rules.TIME[Rules.at(id)] / 5.0)); fx = CPUParticles3D.new(); fx.emitting = false; fx.mesh = BoxMesh.new(); add_child(fx); fx.visible = false
	worker = city.put("worker", self, null, Vector3(-5.2, 0, 2.2), 0.95, 0.5)
	if id != "ship": lift = Lift.new(); add_child(lift); lift.setup(city); held = city.put("w_crate_0", self)
	match id:
		"rack":
			city.put("w_rack", self, null, Vector3(0, 0, RACK_Z)); for i in COLS * 3: goods.append(city.put("w_crate_%d" % (i * 7 % 3), self, null, Vector3(_col(i), 0.22 + (i / COLS) * LEVEL, RACK_Z)))
			city.put("w_pallet", self, null, Vector3(1.0, 0.05, 2.6)); pile = [city.put("w_crate_1", self, null, Vector3(0, 0.05, 2.6))]
		"depot":
			city.put("w_dock", self, null, Vector3(0, 0, 0.5)).scale.x = BAY / 1.9
			for i in 2: var g := Node3D.new(); add_child(g); g.scale = Vector3.ONE * Haul.K; g.rotation.y = PI / 2; city.put("w_truck_%d" % (i * 2 + 1), g); city.put("w_bed", g, null, Vector3(-0.38, 0.55, 0)); city.blob(g, Vector2(3.8, 1.9), 0.03, 0.5, 0.6); trucks.append([g, [0, 1].map(func(k): return city.put("w_crate_%d" % k, g, null, Vector3(-0.38 + (k - 0.5) * 1.04, 0.65, 0), 1 / Haul.K))])
			pile = [city.put("w_crate_2", self, null, Vector3(0, 0.05, -1.1))]
		"ship":
			city.put("line_road", self, null, Vector3(0, 0, ROAD)); city.put("m_crane", self, null, Vector3(0, 0, ROAD)); hook = city.put("m_crane_magnet", self, null, Vector3(0, 0, ROAD))
			for i in 2: var g := Node3D.new(); add_child(g); city.put("w_truck_%d" % (i * 3), g, null, Vector3.ZERO, Haul.K); city.blob(g, Vector2(3.7, 1.75), 0.035, 0.5, 0.6); trucks.append([g, _box(g)])
			held = _box(self); for i in 4: var o := _box(self); o.position = Vector3(-4.2 + (i % 2) * 6.6, 0.05 + (i / 2) * _tall(), -1.15); pile.append(o)
	last = city.w_prog.get(id, 0.0); prog = last; step(0, false, false)
func _box(p: Node3D) -> MeshInstance3D: var a := City.model("x_container_new").get_aabb(); return city.put("x_container_new", p, null, Vector3.ZERO, 1.95 / a.size.x)
func _tall() -> float: var a := City.model("x_container_new").get_aabb(); return a.size.y * 1.95 / a.size.x
func _col(i: int) -> float: var b := (i * 3) % COLS; return -4.75 + 0.5 + (b / 2) * 1.9 + (b % 2) * 0.9
func step(dt: float, run: bool, auto: bool) -> void:
	t += dt; if prog < last - 1e-9: count[id] += 1
	last = prog; city.w_prog[id] = prog; var f := prog * parts; var n: int = count[id] * parts + int(f); var p := f - int(f); worker.visible = not auto; worker.position.y = absf(sin(t * 8)) * 0.1 if run else 0.0
	match id:
		"rack": _rack(n, p)
		"depot": _depot(n, p)
		"ship": _ship(n, p)
func _rack(n: int, p: float) -> void: # Kiste holen, zum Fach fahren, hochheben, einlagern
	var s := n % (COLS * 3); var x := _col(s); var y := 0.22 + (s / COLS) * LEVEL; var side := 0.0 if x > 0 else -PI; var up := PI / 2 if x > 0 else -PI * 1.5; var S := -PI / 2; var z := 1.3; var near := RACK_Z + 1.0
	lift.run(p, [[0.0, 0, z, S, 0.0], [0.08, 0, 1.6, S, 0.0], [0.14, 0, 1.6, S, 0.2], [0.24, 0, z, side, 0.3], [0.36, x, z, side, 0.4], [0.46, x, z, up, y + 0.15], [0.56, x, near, up, y + 0.15], [0.62, x, near, up, y - 0.12], [0.7, x, z, up, y - 0.12], [0.78, x, z, side, 0.2], [0.92, 0, z, side, 0.0], [1.0, 0, z, S, 0.0]])
	held.visible = p > 0.1 and p < 0.61; held.position = lift.tip(); held.rotation.y = lift.rotation.y + PI / 2; held.mesh = goods[s].mesh; pile[0].visible = p <= 0.1 or p > 0.7; pile[0].scale = Vector3.ONE * (clampf((p - 0.7) * 6, 0.01, 1) if p > 0.7 else 1.0); pile[0].mesh = goods[s if p < 0.5 else (n + 1) % (COLS * 3)].mesh
	for i in goods.size(): var gone := smoothstep(0.02, 0.4, p) if s == 0 else 0.0; goods[i].visible = i < s or (i == s and p >= 0.61) or (s == 0 and gone < 0.98 and i > 0); goods[i].scale = Vector3.ONE * (maxf(0.02, 1 - gone) if s == 0 and i > 0 else 1.0)
func _depot(n: int, p: float) -> void: # zwei Kisten aufladen, dann fährt der volle LKW in die Halle und ein leerer kommt heraus
	var s := n % 3; var b := (n / 3) % 2; var k := -1 if b == 0 else 1; var N := PI / 2; var side := 0.0 if k > 0 else PI; var bz := 0.6 + 0.38 * Haul.K; var z := bz - (s % 2 - 0.5) * 2 * Haul.SLOT; held.visible = false
	for i in 2:
		var g: Node3D = trucks[i][0]; var mine := i == b; var out := smoothstep(0.05, 0.42, p) * (1 - smoothstep(0.55, 0.95, p)) if s == 2 and mine else 0.0; g.position = Vector3(-BAY if i == 0 else BAY, 0.05, 0.6 - out * 5.0)
		for q in 2: trucks[i][1][q].visible = mine and (s > q or (s == q and p > 0.6)) and not (s == 2 and p > 0.48)
	if s == 2: lift.pose(0, 1.2, N, 0.0); pile[0].visible = true; pile[0].scale = Vector3.ONE; return
	lift.run(p, [[0.0, 0, 1.2, N, 0.0], [0.12, 0, -0.1, N, 0.0], [0.18, 0, -0.1, N, 0.2], [0.3, 0, z, N, 0.6], [0.42, 0, z, side, 0.95], [0.54, k * (BAY - 1.0), z, side, 0.95], [0.61, k * (BAY - 1.0), z, side, 0.56], [0.72, 0, z, side, 0.56], [0.85, 0, z, N, 0.2], [1.0, 0, 1.2, N, 0.0]])
	held.visible = p > 0.15 and p <= 0.6; held.position = lift.tip(); held.rotation.y = lift.rotation.y; held.mesh = trucks[0][1][s].mesh; pile[0].visible = not held.visible; pile[0].scale = Vector3.ONE * (clampf((p - 0.6) * 5, 0.01, 1) if p > 0.6 else 1.0); pile[0].mesh = trucks[0][1][s if p < 0.5 else (s + 1) % 2].mesh
func _ship(n: int, p: float) -> void: # leerer LKW fährt vor, der Kran setzt den Container auf, voll geht es weiter
	var go := smoothstep(0.0, 0.34, p); var deck := 0.05 + 0.55 * Haul.K; var set := p >= 0.72; var down := smoothstep(0.42, 0.7, p) * (1 - smoothstep(0.76, 0.96, p)); var top := 1.5
	for i in 2:
		var now := i == n % 2; var x := -5.4 + go * 5.4 if now else go * 5.4; var g: Node3D = trucks[i][0]; g.position = Vector3(x + 0.33, 0.07, ROAD); var s := clampf((5.4 - absf(x)) * 2.2, 0, 1); g.visible = s > 0.02; g.scale = Vector3.ONE * maxf(s, 0.01)
		var o: Node3D = trucks[i][1]; o.visible = set if now else true; o.position = Vector3(-0.33, deck - 0.05, 0)
	held.visible = not set and p > 0.1; held.position = Vector3(0, deck + top * (1 - down), ROAD); held.scale = trucks[0][1].scale * minf(1, (p - 0.1) * 8) if p > 0.1 else held.scale; hook.position.y = lerpf(top, 0.0, down)
