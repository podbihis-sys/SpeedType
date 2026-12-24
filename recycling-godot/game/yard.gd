class_name Yard
extends Node3D
# Hochregallager und LKW-Depot der Heimatstadt: jeder Arbeitsschritt hängt am Balken der Halle
const LEVEL := 1.3
const COLS := 10
const RACK_Z := -0.9
const NORTH := -0.75
static var count := {rack = 17, depot = 0}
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
var guest: Pass.Guest
var pile := []
var t := 0.0
func setup(c: City, what: String) -> void:
	city = c; id = what; parts = maxi(1, roundi(Rules.TIME[Rules.at(id)] / 5.0)); fx = CPUParticles3D.new(); fx.emitting = false; fx.mesh = BoxMesh.new(); add_child(fx); fx.visible = false
	worker = city.put("worker", self, null, Vector3(-5.2, 0, 2.2), 0.95, 0.5)
	lift = Lift.new(); add_child(lift); lift.setup(city); held = city.put("w_crate_0", self)
	match id:
		"rack":
			city.put("w_rack", self, null, Vector3(0, 0, RACK_Z)); for i in COLS * 3: goods.append(city.put("w_crate_%d" % (i * 7 % 3), self, null, Vector3(_col(i), 0.22 + (i / COLS) * LEVEL, RACK_Z)))
			city.put("w_pallet", self, null, Vector3(1.0, 0.05, 2.6)); pile = [city.put("w_crate_1", self, null, Vector3(0, 0.05, 2.6))]
		"depot":
			city.put("line_road", self, null, Vector3(0, 0, Pass.Z)); pile = [city.put("w_crate_2", self, null, Vector3(2.4, 0.05, NORTH))]; for i in 4: city.put("w_crate_%d" % (i % 3), self, null, Vector3(3.6 + (i % 2) * 0.95, 0.05 + (i / 2) * 0.78, NORTH))
			city.passes.add(id, self, "depot", "", "", 7.0)
	last = city.w_prog.get(id, 0.0); prog = last; step(0, false, false)
func _col(i: int) -> float: var b := (i * 3) % COLS; return -4.75 + 0.5 + (b / 2) * 1.9 + (b % 2) * 0.9
func step(dt: float, run: bool, auto: bool) -> void:
	t += dt; if prog < last - 1e-9: count[id] += 1
	last = prog; city.w_prog[id] = prog; var f := prog * parts; var n: int = count[id] * parts + int(f); var p := f - int(f); worker.visible = not auto; worker.position.y = absf(sin(t * 8)) * 0.1 if run else 0.0
	match id:
		"rack": _rack(n, p)
		"depot": _depot()
func _rack(n: int, p: float) -> void: # Kiste holen, zum Fach fahren, hochheben, einlagern
	var s := n % (COLS * 3); var x := _col(s); var y := 0.22 + (s / COLS) * LEVEL; var side := 0.0 if x > 0 else -PI; var up := PI / 2 if x > 0 else -PI * 1.5; var S := -PI / 2; var z := 1.3; var near := RACK_Z + 1.0
	lift.run(p, [[0.0, 0, z, S, 0.0], [0.08, 0, 1.6, S, 0.0], [0.14, 0, 1.6, S, 0.2], [0.24, 0, z, side, 0.3], [0.36, x, z, side, 0.4], [0.46, x, z, up, y + 0.15], [0.56, x, near, up, y + 0.15], [0.62, x, near, up, y - 0.12], [0.7, x, z, up, y - 0.12], [0.78, x, z, side, 0.2], [0.92, 0, z, side, 0.0], [1.0, 0, z, S, 0.0]])
	held.visible = p > 0.1 and p < 0.61; held.position = lift.tip(); held.rotation.y = lift.rotation.y + PI / 2; held.mesh = goods[s].mesh; pile[0].visible = p <= 0.1 or p > 0.7; pile[0].scale = Vector3.ONE * (clampf((p - 0.7) * 6, 0.01, 1) if p > 0.7 else 1.0); pile[0].mesh = goods[s if p < 0.5 else (n + 1) % (COLS * 3)].mesh
	for i in goods.size(): var gone := smoothstep(0.02, 0.4, p) if s == 0 else 0.0; goods[i].visible = i < s or (i == s and p >= 0.61) or (s == 0 and gone < 0.98 and i > 0); goods[i].scale = Vector3.ONE * (maxf(0.02, 1 - gone) if s == 0 and i > 0 else 1.0)
func _depot() -> void: # der LKW kommt von der Straße, bekommt zwei Kisten und fährt wieder los
	var w: float = guest.work * 2 if guest else 0.0; var k := mini(1, int(w)); var p := clampf(w - k, 0, 1); var x := -0.334 + (k - 0.5) * 2 * Haul.SLOT; var S := -PI / 2; var z := NORTH
	lift.run(p, [[0.0, 0.9, z, 0.0, 0.0], [0.1, 1.4, z, 0.0, 0.0], [0.18, 1.4, z, 0.0, 0.2], [0.28, x, z, 0.0, 0.4], [0.42, x, z, S, 0.95], [0.56, x, Pass.Z - 1.0, S, 0.95], [0.64, x, Pass.Z - 1.0, S, 0.56], [0.76, x, z, S, 0.56], [1.0, 0.9, z, 0.0, 0.0]])
	held.visible = p > 0.13 and p <= 0.64; held.position = lift.tip(); held.rotation.y = lift.rotation.y; held.mesh = City.model("w_crate_%d" % k); pile[0].visible = not held.visible; pile[0].scale = Vector3.ONE * (clampf((p - 0.64) * 6, 0.01, 1) if p > 0.64 else 1.0); pile[0].mesh = City.model("w_crate_%d" % (k if p < 0.5 else 1 - k))
