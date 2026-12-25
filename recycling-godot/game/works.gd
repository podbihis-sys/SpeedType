class_name Works
extends Node3D
# Sortierhalle und Presshalle der Heimatstadt. Jeder Durchlauf der Halle ist genau ein Arbeitsschritt,
# deshalb passiert auch bei einem einzelnen Tippen etwas Sichtbares.
const BINS := [-2.2, 0.1, 2.4, 4.7]
const KINDS := ["bottle", "can", "news", "wine"] # gelb Plastik, grau Metall, blau Papier, grün Glas
const LAMPS := ["#ffd02e", "#dfe9f2", "#3f9bff", "#35e07a"]
const ORDER := [0, 2, 0, 2, 1, 3, 3, 1] # so fällt in jedem Durchlauf genau ein Teil in eine Tonne
const STEP := 1.15    # so weit rückt das Sortierband je Durchlauf
const BELT := -0.4
const FULL := 8       # so viele Teile passen sichtbar in eine Tonne
const PUSH := 0.42
const LINE := 0.1
const TALL := 1.15    # Höhe eines Ballens
const STACK := 10
static var count := {sort = 26, press = 4} # Durchläufe, bleiben beim Umbau der Halle erhalten
var city: City
var id := ""
var prog := 0.0
var last := 0.0
var belt: ShaderMaterial
var fx: CPUParticles3D
var worker: Node3D
var arms := []
var t := 0.0
var items := []
var bins := []
var pushers := []
var lamp: StandardMaterial3D
var piles := []
var bale: MeshInstance3D
var done: MeshInstance3D
var stack := []
var plate: Node3D
var word: Label3D
static func arrive(k: int) -> float: return (BINS[k] + 5.0) / STEP # Durchläufe vom Einwurf bis zur Tonne
static func sorted(k: int, c: float) -> int: # wie viele Teile der Sorte k schon in der Tonne liegen
	var m := floori(c - arrive(k) - PUSH) + 1; if m <= 0: return 0
	var s := 0; for i in posmod(m, 8): if ORDER[i] == k: s += 1
	return m / 8 * 2 + s
func setup(c: City, what: String) -> void:
	city = c; id = what; var z := BELT if id == "sort" else LINE; var y := 0.87 if id == "sort" else 0.41
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(11.0, 1.3); m.mesh = p; belt = ShaderMaterial.new(); belt.shader = preload("res://shaders/belt.gdshader"); m.material_override = belt; add_child(m); m.position = Vector3(0, y, z)
	fx = CPUParticles3D.new(); fx.amount = 22; fx.lifetime = 0.6; fx.emitting = false; fx.explosiveness = 0.5; fx.direction = Vector3.UP; fx.spread = 85; fx.initial_velocity_min = 1.6; fx.initial_velocity_max = 3.4; fx.gravity = Vector3(0, -5, 0); fx.scale_amount_min = 0.5; fx.scale_amount_max = 1.3
	var b := SphereMesh.new(); b.radius = 0.12; b.height = 0.24; b.radial_segments = 6; b.rings = 3; b.material = city._flat("#fff3d6" if id == "press" else "#ffe066"); fx.mesh = b; add_child(fx)
	lamp = city._flat("#35e07a"); var l := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.3; q.height = 0.6; q.radial_segments = 14; q.rings = 7; l.mesh = q; l.material_override = lamp; add_child(l)
	worker = city.put("worker", self, null, Vector3(-4.7, 0, 2.6), 1.0, 0.5)
	for x in [-3.2, 3.6]: var a := Node3D.new(); add_child(a); a.position = Vector3(x, 0.05, z - 1.35); a.scale = Vector3.ONE * 0.85; city.put("arm_base", a); arms.append([a, city.put("arm_top", a, null, Vector3(0, 0.3, 0))])
	if id == "sort": _sort(l)
	else: _press(l)
	if not city.w_prog.has(id): city.w_prog[id] = 0.0
	last = city.w_prog[id]
func _sort(l: Node3D) -> void:
	city.put("w_sortline", self); l.position = Vector3(-3.5, 2.5, BELT); fx.amount = 8; fx.initial_velocity_max = 2.4
	for k in 4:
		var g := Node3D.new(); add_child(g); g.position = Vector3(BINS[k], 0.12, 1.35); var own := []
		for i in FULL: own.append(city.put("item_" + KINDS[k], g, null, Vector3(-0.6 + (i % 4) * 0.4, 0.2 + (i / 4) * 0.36, 0.3 - (i % 2) * 0.55), 1.0, i * 1.9)); own[i].rotation.z = 0.5 if i % 2 else -0.7
		city.put("item_" + KINDS[k], self, null, Vector3(BINS[k], 0.32, 2.2), 0.72)
		bins.append({g = g, own = own, n = -1, gone = 0.0}); pushers.append(city.put("w_pusher", self, null, Vector3(BINS[k], 0.9, BELT - 0.75)))
	for i in 16: items.append(city.put("item_" + KINDS[ORDER[i % 8]], self))
func _press(l: Node3D) -> void:
	city.put("line_belt", self, null, Vector3(0, 0, LINE)); city.put("m_press", self, null, Vector3(0, 0, LINE)); plate = city.put("m_press_plate", self, null, Vector3(0, 2.6, LINE)); l.position = Vector3(1.25, 4.15, LINE + 1.2); fx.position = Vector3(0, 0.7, LINE); fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; fx.emission_box_extents = Vector3(1.2, 0.05, 1.0); fx.direction = Vector3(0, 0.5, 1)
	for k in 3: # loser Müll: Flaschen, Dosen, Papier
		var g := Node3D.new(); add_child(g); piles.append(g)
		for i in 14: var o := city.put("item_" + KINDS[k], g, null, Vector3([-0.7, -0.25, 0.25, 0.7][i % 4] * (0.75 if i > 7 else 1.0), 0.1 + (i / 4) * 0.36, [0.4, 0.0, -0.4][i % 3] * (0.7 if i > 7 else 1.0)), 1.05, i * 2.1); o.rotation.z = [0.9, -0.6, 0.3][i % 3]
	bale = _bale(); done = _bale(); for i in STACK: var o := _bale(); _fill(o, i); o.position = _slot(i); stack.append(o)
	word = city._label(self, Vector3(2.9, 2.5, LINE + 0.4), 96, Color("#35e07a"), 0.0085); word.text = Lang.t("Gepresst!"); word.outline_size = 22; word.outline_modulate = Color("#2b2140"); word.billboard = BaseMaterial3D.BILLBOARD_ENABLED; word.no_depth_test = true
func _bale() -> MeshInstance3D: var o := MeshInstance3D.new(); o.material_override = city.look_mat; add_child(o); return o
func _fill(o: MeshInstance3D, n: int) -> void:
	o.mesh = City.model("bale_%d" % posmod(n, 3)); var a := o.mesh.get_aabb(); var k := TALL / a.size.y; o.scale = Vector3(minf(k * 1.25, 1.32 / a.size.x), k, k); o.set_meta("low", -a.position.y * k)
func _slot(i: int) -> Vector3: return Vector3(-4.0 + (i % 5) * 1.35, 0.05 + (i / 5) * TALL + float(stack[0].get_meta("low") if stack else 0.0), 2.4)
func step(dt: float, run: bool, auto: bool) -> void:
	t += dt; if prog < last - 1e-9: count[id] += 1
	last = prog; city.w_prog[id] = prog; var n: int = count[id]; var c := n + prog
	worker.visible = not auto; worker.position.y = absf(sin(t * 8)) * 0.1 if run else 0.0
	for i in 2: arms[i][0].visible = auto; arms[i][1].rotation = Vector3(-0.2 - absf(sin(t * 2 + i)) * 0.3, sin(t * 2.4 + i * 2) * 0.55, 0)
	if id == "sort": _step_sort(dt, c)
	else: _step_press(n, prog, run)
func _step_sort(dt: float, c: float) -> void:
	belt.set_shader_parameter("shift", fmod(c * STEP * 20 / 11.0, 1.0)); var push := [0.0, 0.0, 0.0, 0.0]; var seen := -1; var land := false; var n := floori(c)
	for i in 16: # die letzten eingeworfenen Teile
		var j := n - posmod(n - i, 16); var k: int = ORDER[i % 8]; var o: Node3D = items[i]; var x := -5.0 + (c - j) * STEP; var q := (c - j - arrive(k)) / PUSH; o.visible = q < 1; if q >= 1: continue
		if absf(x + 3.5) < 0.5: seen = k
		if q <= 0: o.position = Vector3(x, 0.9 + maxf(0, -4.6 - x) * 2.2, BELT); o.rotation = Vector3(0, i * 1.3, 0); o.scale = Vector3.ONE * 1.2
		else: push[k] = sin(minf(q * 1.6, 1) * PI); o.position = Vector3(BINS[k], 0.9 + sin(q * PI) * 1.1 - q * 0.35, BELT + q * 1.75); o.rotation.x = q * 5; o.scale = Vector3.ONE * (1.2 - q * 0.2); if q > 0.85: land = true; fx.position = Vector3(BINS[k], 1.1, 1.35)
	fx.emitting = land; lamp.albedo_color = Color(LAMPS[seen]) if seen >= 0 else Color("#4a4458")
	for k in 4:
		pushers[k].position.z = BELT - 0.75 + push[k] * 0.75; var b: Dictionary = bins[k]; var have := sorted(k, c) % (FULL + 1)
		if have != b.n:
			if have == 0 and b.n > 0: b.gone = 0.6 # Tonne voll: wird geleert
			b.n = have
		b.gone = maxf(0, b.gone - dt); var out: bool = b.gone > 0; b.g.scale.y = maxf(0.02, b.gone / 0.6) if out else 1.0; for i in FULL: b.own[i].visible = out or i < have
func _step_press(n: int, p: float, run: bool) -> void:
	var go := smoothstep(0.0, 0.34, p); var down := smoothstep(0.42, 0.55, p) ** 2 * (1 - smoothstep(0.66, 0.82, p)); var hit := p >= 0.55; var low: float = stack[0].get_meta("low"); var top := 0.42
	belt.set_shader_parameter("shift", fmod((n + go) * 3.6 * 20 / 11.0, 1.0)); plate.position.y = lerpf(2.6, top + TALL, down)
	for k in 3: # der eine Haufen fährt unter die Presse, der nächste rückt nach
		var g: Node3D = piles[k]; var now := k == posmod(n, 3); g.visible = (now and not hit) or (k == posmod(n + 1, 3) and go > 0.05); g.position = Vector3(-3.6 + go * 3.6 if now else -5.2 + go * 1.6, top, LINE); var s := 1.0 if now else go; g.scale = Vector3(s, s * (lerpf(1.0, 0.72, down) if now else 1.0), s)
	bale.visible = hit; if hit: _fill(bale, n); bale.position = Vector3(0, top + low, LINE); bale.scale.y *= 1 + sin(clampf((p - 0.55) / 0.12, 0, 1) * PI) * 0.12
	# Fertiger Ballen vom letzten Durchlauf: rollt heraus und hüpft auf den Stapel
	var s := posmod(n - 1, STACK); _fill(done, n - 1); var u := smoothstep(0.62, 0.92, p); var a := Vector3(go * 3.6, top + low, LINE); var b := _slot(s); done.position = a.lerp(b, u) + Vector3(0, sin(u * PI) * 1.6, 0)
	for i in STACK: var o: Node3D = stack[i]; var out := smoothstep(0.35, 0.6, p) if s == 0 else 0.0; o.visible = i < s or (s == 0 and out < 0.98); _fill(o, n - 1 - (s if s else STACK) + i); if s == 0: o.scale *= maxf(0.02, 1 - out)
	fx.emitting = run and p > 0.53 and p < 0.63; lamp.albedo_color = Color("#ff3d2e") if p > 0.38 and p < 0.55 else Color("#35e07a")
	var w := clampf((p - 0.55) / 0.4, 0, 1); word.visible = w > 0 and w < 1; word.position.y = 2.4 + w * 0.9; word.scale = Vector3.ONE * minf(1, w * 7); word.modulate.a = 1 - smoothstep(0.75, 1.0, w)
