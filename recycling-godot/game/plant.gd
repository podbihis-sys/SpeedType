class_name Plant
extends Node3D
# Eine Halle mit laufender Maschine: Teile kommen links an, werden verarbeitet und fahren rechts verändert weiter
const Z := 1.25       # Mitte der Strecke
const GAP := 3.7      # Abstand der Teile
const END := 5.5      # hier tauchen Teile auf und verschwinden
const LOTS := {cars = ["car_0", "car_1", "car_2", "car_3", "car_4", "car_5", "car_6"], trucks = ["truck_0", "truck_1", "truck_2", "truck_3", "truck_4"]}
var city: City
var kind := ""
var way := ""
var into := ""
var out := ""
var top := 0.4        # Höhe der Strecke
var mat: ShaderMaterial
var mud: ShaderMaterial
var belt: ShaderMaterial
var items := []       # [Knoten, Rohteil, Fertigteil, Farbe]
var moving := {}
var fx: CPUParticles3D
var worker: Node3D
var arms := []
var dist := 0.0
var turn := 0
var t := randf() * 9
var guest: Pass.Guest # wer gerade bei der Maschine steht
var held: MeshInstance3D # was am Kran hängt

static func model_name(k: String, i: int) -> String: return LOTS[k][i % LOTS[k].size()] if LOTS.has(k) else k if k.begins_with("bale") or k.begins_with("w_") or k.begins_with("yard_") else "x_" + k
func setup(c: City, id: String, n: int) -> void:
	city = c; var i := Rules.at(id); var own: bool = Plants.ALL[c.world][i] != null; var q: Array = Plants.ALL[c.world][i] if own else Plants.HOME[id]; kind = q[2]; way = q[3]; into = q[4]; out = q[5]; turn = i; dist = i * 1.7
	mat = c._mat(c.world); mat.set_shader_parameter("wall_id", c.info.wall); mat.set_shader_parameter("wall", Color(q[1] if own else "#ff8f1c"))
	if own: c.put("h_%s_%d" % [q[0], n], self, mat); c.blob(self, Vector2(12.6, 6.4), 0.09, 0.42, 2.4, -4.6)
	var line := Node3D.new(); add_child(line); line.position.z = Z; c.put("line_" + way, line, mat); c.put("m_" + kind, line, mat); c.blob(line, Vector2(12.4, 4.4), 0.055, 0.35, 1.4)
	if way == "belt":
		var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(11.7, 1.62); m.mesh = p; belt = ShaderMaterial.new(); belt.shader = preload("res://shaders/belt.gdshader"); m.material_override = belt; line.add_child(m); m.position.y = 0.4
	else: top = 0.12
	for v in {wash = [["brush", -0.75, 0.1, -0.98], ["brush", 0.75, 0.1, -0.98], ["brush", -0.2, 0.1, 0.98]], press = [["plate", 0, 2.7, 0]], saw = [["blade", 0, 1.75, 0]], robot = [["arm", -0.8, 0.12, -1.6], ["arm", 0.8, 0.12, 1.6]], crane = [["magnet", 0, 0, 0]], laser = [["ring", 0, 1.0, 0]], shredder = [["roller", -0.42, 2.75, 0], ["roller", 0.42, 2.75, 0]], mixer = [["paddle", 0, 3.1, 0]]}.get(kind, []): moving.get_or_add(v[0], []).append(c.put("m_%s_%s" % [kind, v[0]], line, mat, Vector3(v[1], v[2], v[3]), 1.0, PI if v[0] == "arm" and v[3] > 0 else 0.0))
	if into == out and kind == "wash": mud = c._mat(c.world); mud.set_shader_parameter("dirt", 1.0)
	if way == "road": city.passes.add(id, self, kind, into, out, Pass.STAY if kind in Plants.STOPS else 0.0); if kind == "crane": held = MeshInstance3D.new(); held.material_override = c.look_mat; line.add_child(held)
	if way == "belt": for k in 4: var g := Node3D.new(); line.add_child(g); var a := MeshInstance3D.new(); g.add_child(a); a.material_override = mud if mud else c.look_mat; c.blob(g, Vector2(2.5, 1.5), 0.02, 0.4, 0.6); items.append([g, a, -99, false])
	worker = c.put("worker", self, null, Vector3(-3.1, 0, Z - 1.7), 0.95)
	for x in [-3.0, 3.0]: var a := Node3D.new(); add_child(a); a.position = Vector3(x, 0.05, Z - 1.75); a.scale = Vector3.ONE * 0.85; c.put("arm_base", a); arms.append([a, c.put("arm_top", a, null, Vector3(0, 0.3, 0))])
	_effect(line)
func _effect(line: Node3D) -> void:
	fx = CPUParticles3D.new(); var cols: Array = {wash = ["#ffffff", "#bfe9ff", "#7fd0ff"], press = ["#c9d5df", "#ffd02e"], saw = ["#ffd98a", "#f3dcae"], robot = ["#fff1c4", "#ffd02e"], furnace = ["#ffb347", "#ff7a12"], laser = ["#fff1c4", "#ff8ae0"], shredder = ["#c98a55", "#48d276", "#ffd02e"], mixer = ["#7fd0ff", "#ffffff"], crane = ["#ffd02e"]}[kind]
	fx.amount = 46 if kind == "wash" else 16; fx.lifetime = 0.75; fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; fx.emission_box_extents = Vector3(1.2, 0.1, 0.9) if kind == "wash" else Vector3(0.5, 0.1, 0.5); fx.direction = Vector3.DOWN if kind == "wash" else Vector3.UP; fx.spread = 30 if kind == "wash" else 65; fx.initial_velocity_min = 1.4; fx.initial_velocity_max = 3.6; fx.gravity = Vector3(0, -9, 0); fx.scale_amount_min = 0.6; fx.scale_amount_max = 1.5
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; g.offsets = range(cols.size()).map(func(i): return float(i) / cols.size()); g.colors = cols.map(func(c): return Color(c)); fx.color_initial_ramp = g
	var b: PrimitiveMesh = SphereMesh.new() if kind in ["wash", "mixer", "furnace"] else BoxMesh.new(); b.set("radius", 0.07); b.set("height", 0.14); b.set("radial_segments", 6); b.set("rings", 3)
	if b is BoxMesh: b.size = Vector3.ONE * 0.09
	var m := city._flat("#ffffff"); m.vertex_color_use_as_albedo = true; b.material = m; fx.mesh = b; fx.position = Vector3(0, {wash = 2.5, shredder = 3.0, mixer = 3.2, furnace = 2.7}.get(kind, 1.1), 0); line.add_child(fx)
	if kind == "furnace": for x in [-0.9, 0.7]: city._steam(line, Vector3(x, 4.8, -0.5))
func _show(q: Array, slot: int, done: bool) -> void:
	if q[2] == slot and q[3] == done: return
	q[2] = slot; q[3] = done; var k := out if done else into; var m := City.model(model_name(k, absi(slot * 5 + turn))); var box := m.get_aabb(); q[1].mesh = m; var s := minf(1.12, minf(2.75 / box.size.x, minf(2.0 / box.size.y, 1.55 / box.size.z))); q[1].scale = Vector3.ONE * s; q[1].position = Vector3(-box.get_center().x * s, 0, 0)
func step(dt: float, run: bool, auto: bool) -> void:
	t += dt; if run: dist += dt * (1.15 if way == "road" else 1.45)
	var stops := kind in Plants.STOPS; var f := dist / GAP; var hold := fposmod(f, 1.0); var rest := smoothstep(0.6, 0.72, hold) * (1 - smoothstep(0.92, 1.0, hold)) if stops else 1.0
	var go := floorf(f) + (smoothstep(0.0, 0.62, hold) if stops else hold); var x0 := go * GAP
	if way == "road": hold = 0.0; rest = 0.0 if not guest else smoothstep(0.02, 0.25, guest.work) * (1 - smoothstep(0.78, 1.0, guest.work)) if stops else 1.0; run = run and guest != null
	else: for k in 4:
		var q: Array = items[k]; var slot := floori(go / 4.0 + 0.5 - k / 4.0) * 4 + k; var x := x0 - slot * GAP
		# x läuft von -7,4 bis 7,4; jedes Teil wird genau in der Mitte ausgetauscht
		var done := x >= 0.0 or (stops and x > -0.02 and hold > 0.72); _show(q, slot, done and into != out); var size := clampf((END - absf(x)) * 2.2, 0, 1); q[0].visible = size > 0.01; q[0].scale = Vector3.ONE * maxf(size, 0.01); q[0].position = Vector3(x, top, 0)
		if kind == "crane": q[0].position.y += 1.15 * (1 - smoothstep(1.2, 2.6, absf(x)))
	if mud: var g := global_transform; var d := Vector2(g.basis.x.x, g.basis.x.z).normalized(); mud.set_shader_parameter("dirt_dir", d); mud.set_shader_parameter("dirt_x", Vector2(g.origin.x, g.origin.z).dot(d) - 0.1)
	if belt: belt.set_shader_parameter("shift", fmod(x0 * 20 / 11.7, 1.0))
	fx.emitting = run and rest > 0.4
	for o in moving.get("brush", []): if run: o.rotation.y += dt * (9 if o.position.z < 0 else -9)
	for o in moving.get("plate", []): o.position.y = lerpf(2.65, guest.top + 0.1 if guest else 0.75, rest)
	for o in moving.get("blade", []): if run: o.rotation.z -= dt * 14
	for o in moving.get("blade", []): o.position.y = lerpf(1.95, minf(1.9, guest.top + 0.2) if guest else 1.15, rest)
	for i in moving.get("arm", []).size(): var o: Node3D = moving.arm[i]; o.rotation.y = (PI if o.position.z > 0 else 0.0) + sin(t * 3 + i * 2) * lerpf(0.9, 0.25, rest) * float(run); o.rotation.x = lerpf(-0.25, 0.12, rest)
	if held: # Kran: Ware senkt sich auf den LKW, der darunter wartet
		var k: float = guest.work if guest else 0.0; var down := smoothstep(0.25, 0.68, k) * (1 - smoothstep(0.76, 0.98, k)); moving.magnet[0].position.y = lerpf(1.5, maxf(0.0, guest.top - 2.0) if guest else 0.0, down); held.visible = guest != null and k < 0.72 and k > 0.03
		if held.visible: held.mesh = guest.load.mesh; held.scale = guest.load.scale * minf(1, k * 8); held.position = guest.load.position + Vector3(0, 1.5 * (1 - down), 0)
	else: for o in moving.get("magnet", []): o.position.x = 0.0 if not run else lerpf(-1.7, 1.7, smoothstep(0.0, 0.62, hold)) if hold < 0.62 else lerpf(1.7, -1.7, (hold - 0.62) / 0.38)
	for o in moving.get("ring", []): o.position.x = sin(t * 2.6) * 0.95 if run else 0.0
	for i in moving.get("roller", []).size(): if run: moving.roller[i].rotation.z += dt * (5 if i else -5)
	for o in moving.get("paddle", []): if run: o.rotation.y += dt * 3.2
	worker.visible = not auto; worker.position.y = absf(sin(t * 8)) * 0.08 if run else 0.0
	for i in 2: arms[i][0].visible = auto; arms[i][1].rotation = Vector3(-0.2 - absf(sin(t * 2 + i)) * 0.3, sin(t * 2.4 + i * 2) * 0.55, 0)
