class_name City
extends Node3D
# Die sichtbare Welt: Boden, Hallen, Park, Verkehr, Leute, Himmel und Licht
const S := 1.3
const BELT_Z := -0.75
const BIN_X := [-2.5, -0.35, 1.8, 3.95]
const ITEMS := [["bottle", 0], ["can", 1], ["news", 2], ["wine", 3], ["canister", 0]]
const HEIGHT := [1.9, 4.2, 4.0, 2.2, 3.4, 4.4, 1.8, 6.9, 4.0, 7.0]
# Lichtstimmung je Welt: Sonne, Stärke, Himmel oben, Horizont, Umgebungslicht, leuchtende Fenster, Sonnenrichtung
const MOOD := [
	["#ffe9c4", 1.15, "#3f8fe8", "#bfe0fb", 0.42, 0.0, Vector3(-18, 36, 20)],
	["#ffedc0", 1.2, "#2fa8f0", "#bdebfa", 0.44, 0.0, Vector3(-14, 38, 18)],
	["#ffd59a", 1.25, "#5fb0e8", "#ffdcb0", 0.4, 0.0, Vector3(-24, 26, 16)],
	["#ffdcc2", 0.8, "#6f98d8", "#cfdcf5", 0.46, 0.5, Vector3(-24, 24, 16)],
	["#eaf0ff", 1.15, "#0b0a24", "#2c2a5c", 0.55, 0.7, Vector3(-20, 30, 14)],
]
static var cache := {}
var info: Dictionary
var world := 0
var look_mat: ShaderMaterial   # Farben der Welt
var raw_mat: ShaderMaterial    # Kulisse, Farben schon passend
var plots := []
var deco := []
var traffic := Traffic.new()
var park := Walkers.new()
var walkers := []
var riders := []
var sitters := []
var boats := []
var harbor: Harbor
var w_prog := {} # letzter Stand von Sortier- und Presshalle
var beat := {}
var thief: Traffic.Car
var lamps: MultiMesh
var spots := []
var fleet := 0
var heli: Node3D
var rotor: Node3D
var plane: Node3D
var npc: Node3D
var flames := []
var waste := []
var blaze := {}
var mark: MeshInstance3D
var sign_label: Label3D
var banner: Label3D
var sun: DirectionalLight3D
var env: Environment
var snow: CPUParticles3D
var t := 0.0
var coin_at := {}
var air := 0.0
var chased: Traffic.Edge

static func model(n: String) -> Mesh:
	if not cache.has(n): cache[n] = load("res://models/%s.res" % n)
	return cache[n]
func put(n: String, parent: Node3D, mat: Material = null, pos := Vector3.ZERO, k := 1.0, ry := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = model(n); m.material_override = mat if mat else look_mat; parent.add_child(m); m.position = pos; m.scale = Vector3.ONE * k; m.rotation.y = ry; return m
func blob(parent: Node3D, size: Vector2, y := 0.07, strength := 0.42, edge := 0.9, z := 0.0) -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = size; m.mesh = p; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/blob.gdshader")
	s.set_shader_parameter("size", size); s.set_shader_parameter("edge", edge); s.set_shader_parameter("strength", strength); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(m); m.position = Vector3(0, y, z)
func _mat(row: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/toon.gdshader"); m.set_shader_parameter("pal", preload("res://models/palette.png")); m.set_shader_parameter("noise", preload("res://models/noise.png")); m.set_shader_parameter("row", float(row)); return m
func _plane(w: float, d: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(w, d); m.mesh = p; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = pos; return m

func setup(w: int, player: String) -> void:
	world = w; info = JSON.parse_string(FileAccess.get_file_as_string("res://models/info.json")); look_mat = _mat(w); raw_mat = _mat(5)
	_light()
	put("ground_%d" % w, self, raw_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; put("world_%d" % w, self, raw_mat)
	put("mark_%d" % w, self, look_mat, Vector3(0, 0, CityMap.FRONT - CityMap.ROWS * CityMap.PITCH - 9), 1.0).position.y = Harbor.SEA if w == 1 else 0.0 # Wahrzeichen am Ende der Hauptstraße
	mark = _plane(CityMap.LOT.x - 0.1, CityMap.LOT.y - 0.1, _flat("#fff3b8"), Vector3.ZERO); mark.visible = false
	# Grundstücke
	for i in Rules.IDS.size():
		var p := CityMap.lot(i); var g := Node3D.new(); add_child(g); g.position = p
		var pads := []
		for k in 2:
			var c: Color = preload("res://models/palette.png").get_image().get_pixel(int(info.pads[w][k]), 5); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/pad.gdshader"); m.set_shader_parameter("color", c); m.set_shader_parameter("grain", preload("res://models/grain.png"))
			pads.append(_plane(CityMap.LOT.x - 0.7, CityMap.LOT.y - 0.7, m, p + Vector3(0, 0.045, -0.5)))
		plots.append({id = Rules.IDS[i], p = p, g = g, pads = pads, empty = put("empty", self, null, p), wild = put("wild_0", self, null, p, 1.0, i * PI), n = -1, pop = 1.0, h = 1.6, phase = randf(), items = [], bots = [], belt = null, plant = null, extras = [], m = 0})
	for i in 10: deco.append({i = i, list = [], key = "", n = 0, pop = 1.0, spin = []})
	# Schild am Parktor und Banner
	sign_label = _label(self, Vector3(0, 3.5, 10.12), 96, Color.WHITE, 0.0092)
	# Verkehr
	for i in 11: _drive("car_%d" % (i % 7), 2.1, 3.6 + randf() * 0.8)
	for i in 6: _drive("bike_%d" % (i % 4), 1.7, 2.7)
	for q in [["police", 2.1, 3.8, -0.1, 1.14, 0.24], ["fireTruck", 3.4, 3.2, 1.1, 1.62, 0.32], ["ambulance", 2.5, 3.6, 0.5, 1.5, 0.3]]:
		var c := _drive(q[0], q[1], q[2]); beat[q[0]] = c; if c: _siren(c.node, q[3], q[4], q[5])
	_lights()
	for i in 8: var n := put("person_%d" % i, self); blob(n, Vector2(1, 1), 0.03, 0.4, 0.5); walkers.append([n, park.add(0.85 + (i % 4) * 0.12)])
	for i in 6: riders.append([put("rider_%d" % i, self, null, Vector3.ZERO, 0.92), park.add(2.1 + (i % 3) * 0.25, true)])
	for i in 3: sitters.append(put("person_%d" % [4, 1, 2][i], self, null, Vector3.ZERO, 0.85))
	if w == 1: for i in 4: boats.append(put("boat_%d" % i, self, raw_mat))
	heli = Node3D.new(); add_child(heli); heli.scale = Vector3.ONE * 0.85; heli.position = Vector3(20, 11, -10); put("heli", heli); rotor = put("rotor", heli, null, Vector3(0, 1.28, 0)); _siren(heli, -0.4, -0.86, 0.2)
	plane = Node3D.new(); add_child(plane); put("plane", plane); banner = _label(plane, Vector3(-9.6, 0, 0), 110, Color("#c93524"), 0.0085, Color("#fff6e3")); banner.rotation.x = -0.75
	for i in 8: var f := put("flame_%d" % (i % 2), self); f.visible = false; flames.append(f); var o := put("item_%s" % ["bottle", "can", "news", "cup", "jar", "canister", "can", "bottle"][i], self, null, Vector3(CityMap.TRASH[i].x, 0.06, CityMap.TRASH[i].y), 1.25); o.visible = false; waste.append(o)
	if w == 1: harbor = Harbor.new(); add_child(harbor); harbor.setup(self)
	if w == 3: _snow()
	set_player(player)
func set_player(n: String) -> void:
	sign_label.text = "%s von %s" % [info.themes[world].park, n] if n else info.themes[world].park; sign_label.pixel_size = minf(0.0092, 5.5 / maxf(1, sign_label.font.get_string_size(sign_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sign_label.font_size).x)); sign_label.position = Vector3(0, 3.55, 10.14); sign_label.no_depth_test = true
	banner.text = "  %s räumt die Stadt auf!  " % n if n else "  Recycling-Chaos  "
func _flat(c: String) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; return m
func _label(parent: Node3D, pos: Vector3, size: int, c: Color, px: float, back := Color(0, 0, 0, 0)) -> Label3D:
	var l := Label3D.new(); l.font = preload("res://fonts/LilitaOne-Regular.ttf"); l.font_size = size; l.modulate = c; l.outline_size = 0; l.pixel_size = px; l.position = pos; l.double_sided = true; parent.add_child(l)
	if back.a: var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(12, 1.5, 0.06); q.mesh = b; q.material_override = _flat("#" + back.to_html(false)); q.position.z = -0.06; l.add_child(q)
	return l
func _light() -> void:
	var m: Array = MOOD[world]; sun = DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(m[6], Vector3.ZERO); sun.light_color = Color(m[0]); sun.light_energy = m[1]; sun.shadow_enabled = true; sun.shadow_blur = 1.3; sun.shadow_opacity = 0.86; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 110; sun.directional_shadow_fade_start = 0.95; sun.shadow_normal_bias = 1.6; sun.shadow_bias = 0.04
	env = Environment.new(); var e := WorldEnvironment.new(); e.environment = env; add_child(e); var sky := Sky.new(); var s := ProceduralSkyMaterial.new(); s.sky_top_color = Color(m[2]); s.sky_horizon_color = Color(m[3]); s.ground_horizon_color = Color(m[3]); s.ground_bottom_color = Color(m[3]).darkened(0.25); s.sun_angle_max = 0; sky.sky_material = s; sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = m[4]; env.ambient_light_sky_contribution = 0.75; env.ambient_light_color = Color("#cfd6ff") if world == 4 else Color("#fff4e6")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 0.92; env.tonemap_white = 1.5; env.adjustment_enabled = true; env.adjustment_saturation = 1.05; env.adjustment_contrast = 1.05
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if world < 3 else Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 95; env.fog_depth_end = 260; env.fog_light_color = Color(m[3]); env.fog_density = 0.85; env.fog_sky_affect = 0
	RenderingServer.global_shader_parameter_set("day_glow", m[5])
	# Im Browser zählt Godot Sonne und Umgebung anders zusammen, deshalb dort schwächer
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": sun.light_energy *= 0.36; sun.shadow_opacity = 1.0; env.ambient_light_energy *= 0.72; env.glow_enabled = false; env.adjustment_saturation = 0.9
func _snow() -> void:
	snow = CPUParticles3D.new(); snow.amount = 260; snow.lifetime = 9; snow.preprocess = 9; snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; snow.emission_box_extents = Vector3(26, 0.5, 30); snow.direction = Vector3(0.2, -1, 0); snow.spread = 12; snow.gravity = Vector3.ZERO; snow.initial_velocity_min = 2; snow.initial_velocity_max = 3.4
	var q := QuadMesh.new(); q.size = Vector2(0.24, 0.24); var m := _flat("#ffffff"); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = preload("res://models/puff.png"); q.material = m; snow.mesh = q; add_child(snow)
func _siren(o: Node3D, x: float, y: float, w: float) -> void:
	var l := []
	for k in [-1, 1]: var m := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = 0.15; b.height = 0.3; b.radial_segments = 8; b.rings = 4; m.mesh = b; var q := _flat("#1e6bff"); m.material_override = q; m.position = Vector3(x, y, k * w); o.add_child(m); l.append(m)
	o.set_meta("blue", l)
func _blink(o: Node3D, on: bool) -> void:
	var i := 0
	for m in o.get_meta("blue"): var hot := on and int(t * 7 + i) % 2 == 0; m.material_override.albedo_color = Color(2.2, 3.0, 4.0) if hot else Color("#1e6bff"); m.scale = Vector3.ONE * (1.9 if hot else 1.0); i += 1
func _drive(n: String, length: float, speed: float) -> Traffic.Car:
	var c := traffic.add(length, speed); if not c: return null
	c.node = Node3D.new(); add_child(c.node); put(n, c.node, null, Vector3.ZERO, 0.88 if n.begins_with("truck") else 1.0); blob(c.node, Vector2(length + 0.7, 1.75), 0.035, 0.5, 0.6); return c
func _lights() -> void:
	for e in traffic.edges: if traffic.has_light(e.b): spots.append([e, e.p.x + e.d.x * (e.L - 2) - e.d.y * 2.02, e.p.y + e.d.y * (e.L - 2) + e.d.x * 2.02, ""])
	lamps = MultiMesh.new(); lamps.transform_format = MultiMesh.TRANSFORM_3D; lamps.use_colors = true; var b := SphereMesh.new(); b.radius = 0.2; b.height = 0.4; b.radial_segments = 8; b.rings = 4; lamps.mesh = b; lamps.instance_count = spots.size() * 3
	for i in spots.size(): for k in 3: lamps.set_instance_transform(i * 3 + k, Transform3D(Basis.IDENTITY, Vector3(spots[i][1], 2.48 - k * 0.33, spots[i][2])))
	var m := MultiMeshInstance3D.new(); m.multimesh = lamps; var q := _flat("#ffffff"); q.vertex_color_use_as_albedo = true; m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

# ---- Hallen und Parkteile nach Spielstand ----
func _build(b: Dictionary, n: int) -> void:
	for c in b.g.get_children(): c.queue_free()
	b.n = n; b.items = []; b.bots = []; b.belt = null; b.plant = null; b.extras = []; if not n: b.h = 1.6; return
	_extras(b)
	var i := Rules.at(b.id); if Plants.ALL[world][i]: var p := Plant.new(); b.g.add_child(p); p.setup(self, b.id, n); b.plant = p; b.h = 5.0; return
	put("hall_%s_%d" % [b.id, n], b.g); blob(b.g, Vector2(13, 8.4), 0.09, 0.45, 2.6, -4.2)
	if b.id in ["sort", "press"]: var p := Works.new(); b.g.add_child(p); p.setup(self, b.id); b.plant = p; b.h = 4.6; return
	var y := Node3D.new(); b.g.add_child(y); y.scale = Vector3.ONE * S; y.position.z = 0.7
	match b.id:
		"depot": for k in n: put("truck_%d" % k, y, null, Vector3(-2.48 + k * 1.24, 0.08, 1.9), 0.72, -PI / 2)
		"bench": for k in mini(4, 1 + int(n * 0.8)): put("yard_bench", y, null, Vector3(-2.4 + (k % 2) * 2.3, 0.08, 1.2 + (k / 2) * 1.3), 0.72)
		"bike": for k in n: put("yard_bike", y, null, Vector3(-2.5 + k * 1.25, 0.08, 1.7), 0.72, 0.9)
	var top := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(10.2, 0.92); top.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/belt.gdshader"); top.material_override = m; b.g.add_child(top); top.position = Vector3(0, 0.89, BELT_Z); b.belt = m
	for k in ITEMS: b.items.append(put("item_" + k[0], b.g))
	b.worker = put("worker", b.g, null, Vector3(0.7, 0, -1.75), 0.95)
	for x in [-1.4, 2.9]: var a := Node3D.new(); b.g.add_child(a); a.position = Vector3(x, 0.1, -1.72) + Vector3(0, 0.08, 2.4) * 0; a.scale = Vector3.ONE * 0.85; a.rotation.y = PI; put("arm_base", a); var h := put("arm_top", a, null, Vector3(0, 0.3, 0)); b.bots.append([a, h])
	b.h = 4.4 + n * 0.72 if b.id == "rack" else 4.6
	for s in (info.steam.get(b.id, []) as Array).slice(0, ceili(n / 2.0) if b.id == "power" else n): _steam(b.g, Vector3(s[0] * S, s[1] * S, (1.2 if b.id == "melt" else 0.7) + s[2] * S))
# Zugekaufte Maschinen stehen vorn auf dem Grundstück
func _extras(b: Dictionary) -> void:
	for o in b.extras: o[0].queue_free()
	b.extras = []
	for k in b.m: var o := Node3D.new(); b.g.add_child(o); o.position = Vector3([4.7, -4.7, 0.0][k], 0.05, 4.6) if k < 2 or not b.id in ["sort", "press"] or world else Vector3(-4.6, 0.05, 2.0); put("e_%d" % k, o); blob(o, Vector2(2.4, 2.2), 0.02, 0.4, 0.8); b.extras.append([o, put("e_%d_move" % k, o, null, [Vector3(0, 1.1, 0.5), Vector3(0, 1, 0), Vector3(0, 3.05, 0)][k])])
func _steam(parent: Node3D, pos: Vector3, dark := false) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = 9; p.lifetime = 3.2; p.preprocess = 3; p.direction = Vector3(0.35, 1, 0); p.spread = 8; p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.8; p.initial_velocity_max = 1.2; p.scale_amount_min = 1.2; p.scale_amount_max = 1.9
	var c := Curve.new(); c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(1, 1)); p.scale_amount_curve = c; var g := Gradient.new(); var b := Color("#59525f") if dark else Color.WHITE; g.set_color(0, Color(b, 0.75)); g.set_color(1, Color(b, 0)); p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1.5, 1.5); var m := _flat("#ffffff"); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_texture = preload("res://models/puff.png"); q.material = m; p.mesh = q; parent.add_child(p); p.position = pos; return p
func _plant(d: Dictionary, n: int) -> void:
	var style := Rules.deco_look(n); var some := maxi(1, mini(info.spots[d.i].size(), n)); var key := "%d/%d" % [style, some]; if d.key == key: return
	d.key = key; d.n = n; d.spin = []; for o in d.list: o.queue_free()
	d.list = []
	for s in info.spots[d.i].slice(0, some):
		var k: float = s[2] if n else 0.9; var o := Node3D.new(); add_child(o); o.position = Vector3(s[0], 2.4 if n and d.i == 9 else 0.05, s[1]); o.rotation.y = s[3] if n and s.size() > 3 else 0.0; o.set_meta("k", k); d.list.append(o)
		if not n: put("crate", o); continue
		put("deco_2_%d_%d" % [style, world] if d.i == 2 else "deco_%d_%d" % [d.i, style], o)
		if d.i in [0, 3, 8]: blob(o, Vector2(3, 2.4), 0.03, 0.4, 0.9)
		if d.i == 7: var v: Array = info.spin[str(style)]; d.spin.append(put("spin_%d" % style, o, null, Vector3(v[0], v[1], v[2])))
func refresh(w: Dictionary, fresh := "") -> void:
	for i in 10: var d: Dictionary = deco[i]; var was: String = d.key; _plant(d, w.deco[i]); if fresh == "deco%d" % i: d.pop = 0.35 if was == d.key else 0.0
	for i in plots.size():
		var b: Dictionary = plots[i]; var own: bool = i < (w.land + 1) * Rules.PER_LAND; var n := Rules.look(w.halls[b.id]); var was: int = b.n
		var mach: int = w.mach[b.id]; if b.n != n: b.m = mach; _build(b, n)
		elif b.m != mach: b.m = mach; _extras(b)
		b.g.visible = own and n > 0; b.empty.visible = own and not n; b.wild.visible = not own; b.pads[0].visible = own; b.pads[1].visible = not own; if fresh == b.id: b.pop = 0.35 if was == n else 0.0
	while fleet < w.trucks + 1:
		if not _drive("truck_%d" % ((fleet + 2) % 5), 3.2, 3.1): break
		fleet += 1

# ---- Orte ----
func spot(id: String) -> Vector3:
	if id == "npc": return npc.position if npc else Vector3.ZERO
	if id == "thief": return Vector3(thief.p.x, 0, thief.p.y) if thief else Vector3.ZERO
	if id.begins_with("deco"): var s: Array = info.spots[int(id.substr(4))][0]; return Vector3(s[0], 0, s[1])
	if id.begins_with("land"): return Vector3(0, 0, -(int(id.substr(4)) * 2 + 0.5) * CityMap.PITCH)
	return plots[Rules.at(id)].p
func top(id: String) -> Vector3:
	var p := spot(id)
	if id == "npc": return Vector3(p.x, 2.6, p.z)
	if id == "thief": return p + Vector3(0, 1.9, 0)
	if id.begins_with("deco"): var i := int(id.substr(4)); return p + Vector3(0, HEIGHT[i] if deco[i].n else 1.3, 0)
	if id.begins_with("land"): return p + Vector3(0, 1, 0)
	var b: Dictionary = plots[Rules.at(id)]; return p + Vector3(0, b.h, -4.4 if b.n > 0 else -0.8)
# Was der Finger trifft: erst Gebäude und Parkteile in ihrer Höhe, dann der Boden
func hit(from: Vector3, dir: Vector3, land: int) -> String:
	var best := ""; var near := INF
	for i in plots.size():
		var b: Dictionary = plots[i]; if i / Rules.PER_LAND > land or b.n <= 0: continue
		var q = AABB(b.p + Vector3(-5.6, 0, -7), Vector3(11.2, b.h, 5.8)).intersects_ray(from, dir); if q != null and from.distance_to(q) < near: near = from.distance_to(q); best = b.id
	for d in deco: if d.n: for s in info.spots[d.i].slice(0, d.n): for k in [0.35, 0.7]:
		var y: float = HEIGHT[d.i] * k; var p := from - dir * (from.y - y) / dir.y; if Vector2(p.x - s[0], p.z - s[1]).length() < 1.5 and from.distance_to(p) < near: near = from.distance_to(p); best = "deco%d" % d.i
	return best if best else at(from - dir * from.y / dir.y, land)
func at(p: Vector3, land: int) -> String:
	for d in deco: for s in info.spots[d.i].slice(0, maxi(1, d.n)): if Vector2(p.x - s[0], p.z - s[1]).length() < (4.0 if d.i == 4 else 1.8): return "deco%d" % d.i
	for i in plots.size():
		var q: Vector3 = plots[i].p; if absf(p.x - q.x) >= CityMap.LOT.x / 2 or absf(p.z - q.z + 0.5) >= CityMap.LOT.y / 2: continue
		var l := i / Rules.PER_LAND; return plots[i].id if l <= land else "land%d" % l if l == land + 1 else ""
	return ""
func select(id: String) -> void: var i := Rules.at(id); mark.visible = i >= 0; if i >= 0: mark.position = plots[i].p + Vector3(0, 0.03, -0.5)
func person(i: int, pos := Vector2.ZERO) -> void:
	if npc: npc.queue_free(); npc = null
	if i >= 0: npc = put("npc_%d" % i, self, null, Vector3(pos.x, 0.06, pos.y), 1.35)
func burst(pos: Vector3, colors: Array, n := 30, power := 5.0) -> void:
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 0.95; p.amount = n; p.lifetime = 1.3; p.direction = Vector3.UP; p.spread = 55; p.initial_velocity_min = power * 0.6; p.initial_velocity_max = power * 1.5; p.gravity = Vector3(0, -14, 0); p.angular_velocity_min = -400; p.angular_velocity_max = 400; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 1.0
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; g.offsets = range(colors.size()).map(func(i): return float(i) / colors.size()); g.colors = colors.map(func(c): return Color(c)); p.color_initial_ramp = g
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(0.7, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	var b := BoxMesh.new(); b.size = Vector3(0.3, 0.06, 0.3); var m := _flat("#ffffff"); m.vertex_color_use_as_albedo = true; b.material = m; p.mesh = b; add_child(p); p.position = pos; p.emitting = true; p.finished.connect(p.queue_free)

# ---- Einsätze ----
var home_smoke: CPUParticles3D
func fire(i: int) -> Vector2:
	var homes: Array = info.homes.filter(func(h): return h.x < 0 or not harbor); blaze = homes[i % homes.size()] # am Hafen steht rechts kein Haus
	for k in 8: flames[k].visible = true; flames[k].position = Vector3(blaze.x + [-1.5, 0, 1.5, -1.5, 0, 1.5, -0.8, 0.8][k], 1.3 + (k / 3) * 1.4 if k < 6 else blaze.h + 1, blaze.z + (2.7 if k < 6 else 1.6))
	home_smoke = _steam(self, Vector3(blaze.x, blaze.h + 1.6, blaze.z + 1.5), true); home_smoke.amount = 20; return Vector2(blaze.x - blaze.q * 3.1, blaze.z + 3.2)
func _before(h) -> Traffic.Edge:
	for e in traffic.edges: if absf(e.p.x - h.q * 15.4) < 0.1 and roundi(e.d.y) == -int(h.q) and absf(e.p.y + e.d.y * e.L / 2 - (CityMap.FRONT - (h.k + 0.5) * CityMap.PITCH)) < 0.5: return e
	return null
func help() -> void: if beat.fireTruck: traffic.send(beat.fireTruck, _before(blaze), true)
func engine_there() -> bool: var c: Traffic.Car = beat.fireTruck; return c and blaze and c.e == _before(blaze) and not c.curve and absf(c.s - c.e.L / 2) < 1.5
func end_fire() -> void:
	blaze = {}; for f in flames: f.visible = false
	if home_smoke: home_smoke.queue_free(); home_smoke = null
	if beat.fireTruck: traffic.send(beat.fireTruck, null)
func chase() -> bool:
	if not thief: thief = _drive("thief", 2.1, 2.6)
	return thief != null
func end_chase() -> void:
	if thief: traffic.remove(thief); thief.node.queue_free(); thief = null
	if beat.police: traffic.send(beat.police, null)
	chased = null

func step(dt: float, w: Dictionary, eye: Vector3) -> void:
	t += dt
	for d in deco:
		if d.pop < 1: d.pop = minf(1, d.pop + dt * 1.6)
		var q: float = sin(d.pop * 15) * (1 - d.pop) * 0.35; var up: float = maxf(0.01, minf(1, d.pop * 3.2) * (1 + q))
		for o in d.list: var k: float = o.get_meta("k"); o.scale = Vector3(k * (1 - q * 0.5), k * up, k * (1 - q * 0.5)); if d.i == 9 and d.n: o.position.y = 2.4 + sin(t * 0.9) * 0.3
		for o in d.spin: o.rotation.z -= dt * 1.4
	for b in plots:
		if not b.g.visible: continue
		if b.pop < 1: b.pop = minf(1, b.pop + dt * 1.5); var q: float = sin(b.pop * 15) * (1 - b.pop) * 0.3; b.g.scale = Vector3(1 - q * 0.3, maxf(0.01, minf(1, b.pop * 3.2) * (1 + q)), 1 - q * 0.3)
		if absf(b.p.z - eye.z) > 45:
			if b.plant: b.plant.fx.emitting = false
			continue
		var auto: bool = w.auto[b.id]; var run: bool = auto or w.prog[b.id] > 0; if run:
			for k in b.extras.size():
				var o: Node3D = b.extras[k][1]
				match k:
					0: o.rotation.z -= dt * 3
					1: o.position.y = 1 + absf(sin(t * 5)) * 0.35
					2: o.rotation.y += dt * 2.5
		if b.plant is Works: b.plant.prog = w.prog[b.id]
		if b.plant: b.plant.step(dt, run, auto); continue
		if run: b.phase = fmod(b.phase + dt * 0.15, 1); b.belt.set_shader_parameter("shift", fmod(b.phase * 200 / 10.2 , 1.0))
		var grab := 0.0
		for k in 5:
			var u := fmod(b.phase + k / 5.0, 1); var bx: float = BIN_X[ITEMS[k][1]]; var q: float = (u - (bx + 5) / 10) / 0.07; var o: Node3D = b.items[k]; o.visible = q < 1 and u > 0.05
			if q <= 0: o.position = Vector3(-5 + u * 10, 0.9, BELT_Z); o.rotation = Vector3(0, k * 1.3, 0); o.scale = Vector3.ONE * 0.72
			elif q < 1: grab = 1 - q; o.position = Vector3(bx, 0.9 + sin(q * PI) * 0.9 - q * 0.6, BELT_Z + q * 1.53); o.rotation.x = q * 4; o.scale = Vector3.ONE * (0.72 - q * 0.15)
		b.worker.visible = not auto; b.worker.position.y = absf(sin(t * 8)) * 0.08 if run else 0.0
		for i in 2: b.bots[i][0].visible = auto; b.bots[i][1].rotation = Vector3(-0.15 - grab * 0.35, sin(t * 2.4 + i * 2) * 0.55, 0)
	if thief and thief.e != chased: chased = thief.e; if beat.police: traffic.send(beat.police, thief.e)
	for i in spots.size():
		var s := traffic.light(spots[i][0]); if s == spots[i][3]: continue
		spots[i][3] = s; for k in 3: lamps.set_instance_color(i * 3 + k, [Color(2.4, 0.25, 0.15), Color(2.2, 1.5, 0.1), Color(0.3, 2.4, 0.7)][k] if s == "ryg"[k] else [Color("#4a1512"), Color("#4a3a10"), Color("#0f3d1c")][k])
	for c in beat.values(): if c: _blink(c.node, c.siren)
	# Hubschrauber: Rundflug, bei einer Verfolgung über dem Auto, bei Feuer am Haus
	air += dt * 0.16; var aim := Vector3(thief.p.x + 4, 7, thief.p.y - 4.5) if thief else Vector3(blaze.x - blaze.q * 3, 12, blaze.z - 5) if blaze else Vector3(sin(air) * 25, 11.5, -14 + cos(air * 0.7) * 40)
	var h := aim - heli.position; var y := h.y; h.y = 0; if h.length() > 0.05: heli.position += h.normalized() * minf(h.length(), dt * minf(12, 1 + h.length() * 1.4)); if h.length() > 0.6: heli.rotation.y = lerp_angle(heli.rotation.y, atan2(-h.z, h.x), minf(1, dt * 2.5))
	heli.position.y += y * minf(1, dt * 1.5); rotor.rotation.y = t * 23; _blink(heli, thief != null or not blaze.is_empty())
	var px := fmod(t + 20, 40) * 8 - 75; plane.visible = px < 85; plane.position = Vector3(px, 13.5 + sin(t) * 0.3, [16, -9, 33, -26][int((t + 20) / 40) % 4]); plane.rotation.x = sin(t * 0.8) * 0.06
	for i in 8: if flames[i].visible: flames[i].scale = Vector3(1 + sin(t * 9 + i * 2) * 0.14, 1 + sin(t * 13 + i) * 0.22, 1)
	traffic.step(minf(dt, 0.1)); for c in traffic.cars: c.node.position = Vector3(c.p.x, 0.05, c.p.y); c.node.rotation.y = c.a
	park.step(minf(dt, 0.1))
	for i in 8: var q: Dictionary = walkers[i][1]; var n: Node3D = walkers[i][0]; n.visible = not q.out; n.position = Vector3(q.p.x, 0.06 + (0.0 if q.wait > 0 else absf(sin(t * 7 + i)) * 0.07), q.p.y); n.rotation.y = q.a + PI / 2
	for i in 6: var q: Dictionary = riders[i][1]; var n: Node3D = riders[i][0]; n.visible = i < ceili(w.deco[3] / 2.0) and not q.out; n.position = Vector3(q.p.x, 0.06, q.p.y); n.rotation.y = q.a
	for i in boats.size(): boats[i].position = Vector3(fmod(t * (0.9 + i * 0.15) + i * 14, 56) - 28, Harbor.SEA + sin(t * 1.2 + i) * 0.12, CityMap.PARK_END + 10 + i * 3.4); boats[i].rotation.z = sin(t + i) * 0.05
	for i in 3: var s: Array = info.spots[0][i * 2]; var ry: float = s[3] if s.size() > 3 else 0.0; sitters[i].visible = w.deco[0] > i * 2; sitters[i].position = Vector3(s[0] + sin(ry) * 0.12 + 0.35 * cos(ry), 0.34, s[1] + cos(ry) * 0.12); sitters[i].rotation.y = ry
	if harbor: harbor.step(t)
	if snow: snow.position = Vector3(eye.x, 24, eye.z + 4)
	if npc: npc.position.y = 0.06 + absf(sin(t * 4)) * 0.18
	for i in 8: if waste[i].visible: waste[i].rotation.y = t * 1.5 + i
