class_name Land
extends Node3D
# Landschaft jeder Welt: Boden, Wasser, Straßen, Brücken, Bäume, Berge, Häuser und die Wolken über gesperrten Vierteln
static var QUAY := Transform3D(Basis(Vector3.UP, deg_to_rad(3)), Vector3(17, 0, -26)) # Hafen an der Ostküste
# Boden, Wiese, Platz, Gehweg, Straße, Linie, Wasser, Ufer
const LOOK := [
	["#7cc459", "#6cbc4c", "#c4cfa0", "#d9d3c3", "#5d6270", "#f2efe4", "#3da5e0", "#e3cf9a"],
	["#f0d99c", "#8fd062", "#f6e6bd", "#efe4cb", "#71727c", "#fff6e0", "#27b3cf", "#fbecc0"],
	["#e2ad66", "#a9bf5a", "#eec98c", "#ecd5a8", "#6a5a54", "#ffe3a8", "#5fb7c4", "#d59a58"],
	["#e9f2fa", "#dfeaf4", "#f4f8fc", "#cdd6e0", "#75808f", "#ffffff", "#a9dcf2", "#f7fbff"],
	["#8a8da6", "#58b58c", "#a2a6be", "#c3c7dc", "#4d5070", "#ffe27a", "#6f64d8", "#7b7e98"],
]
const STREETS := [["Lindenweg", "Rosenweg", "Bachstraße", "Bergstraße", "Schlossallee"], ["Möwenweg", "Dünenweg", "Kapitänsweg", "Leuchtturmweg", "Ankerstraße"], ["Kaktusweg", "Schluchtweg", "Oasenstraße", "Goldgräberweg", "Canyonallee"], ["Tannenweg", "Rentierweg", "Zimtstraße", "Eisweg", "Sternenallee"], ["Kraterweg", "Mondstraße", "Orbitweg", "Kometenweg", "Galaxieallee"]]
var city: City
var w := 0
var look: Array
var b := Brush.new()
var mat: ShaderMaterial
var pale: ShaderMaterial
var wet: Array[PackedVector2Array] = []
var homes := []
var clouds := []
var masts := Brush.new()
var movers := []
var t := 0.0
static func home_name(world: int, i: int) -> String: return "%s %d" % [Lang.t(STREETS[world][i / 4]), i % 4 + 1]
func _mat(dim := 0.0) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = preload("res://shaders/land.gdshader"); m.set_shader_parameter("noise", preload("res://models/noise.png")); m.set_shader_parameter("dim", dim); return m
func col(i: int) -> Color: return Color(look[i])
func show_mesh(m: Mesh, shadow := true, on: Node3D = self) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; if not shadow: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(o); return o
func setup(c: City) -> void:
	city = c; w = c.world; look = LOOK[w]; mat = _mat(); pale = _mat(0.55); seed(100 + w)
	[_town, _bay, _desert, _winter, _moon][w].call(); _streets(); _park(); show_mesh(b.mesh(), false); _blocks(); _wild(); _homes(); _clouds(); randomize()

# ---- Prüfen, ob ein Platz frei ist ----
func clear(p: Vector2, r: float) -> bool:
	for k in 6: var g: Dictionary = CityMap.blocks[k]; var q: Vector2 = (p - g.at).rotated(g.rot); if absf(q.x) < g.half.x + r and absf(q.y) < g.half.y + r: return false
	for e in city.traffic.edges: if e.way and e.a < e.b: for i in range(0, e.way.size(), 2): if e.way[i].distance_to(p) < r + 3.4: return false
	for l in wet: if Geometry2D.is_point_in_polygon(p, l): return false
	for l in wet: for i in range(0, l.size(), 2): if l[i].distance_to(p) < r + 1.2: return false
	return true
func water(l: PackedVector2Array, bank := 1.8, kind := 1, c = null) -> void:
	var o := Geometry2D.offset_polygon(l, bank, Geometry2D.JOIN_ROUND); if o: b.poly(o[0], 0.014, col(7), 2)
	b.poly(l, 0.024, c if c != null else col(6), kind); wet.append(l)
func ground(r := 520.0) -> void: b.rect(0, -60, r * 2, r * 2, 0, col(0), 2)
func hill(b_: Brush, p: Vector2, r: float, h: float, c: Color, top = null, k := 9) -> void: # Berg aus schrägen Flächen
	var last := []; for j in 4:
		var y: float = h * [0.0, 0.38, 0.74, 1.0][j]; var q: float = r * [1.0, 0.68, 0.33, 0.04][j]; var row := []; for i in k: var a := TAU * i / k + j * 0.3; var m := q * randf_range(0.82, 1.15); row.append(Vector3(p.x + cos(a) * m, maxf(0, y + (randf_range(-0.05, 0.05) * h if j else 0.0)), p.y + sin(a) * m))
		if j: for i in k: var o := Vector3(p.x, h * 0.2, p.y); var d: Color = top if top != null and j == 3 else c.lerp(top, 0.35) if top != null and j == 2 and i % 2 else c.lightened(0.05 * j); b_.quad(last[i], last[(i + 1) % k], row[(i + 1) % k], row[i], d.darkened(randf() * 0.07), 0, o)
		last = row
func mesa(b_: Brush, p: Vector2, r: float, h: float) -> void: # Tafelberg mit Gesteinsschichten
	var y := 0.0; var k := 9; var q := r; var turn := randf() * TAU
	for j in 5: var s: float = h * [0.3, 0.16, 0.24, 0.12, 0.18][j]; b_.cone(Vector3(p.x, y, p.y), q, q * 0.95, s, Color(["#b8643a", "#d98a52", "#c06f40", "#e0a066", "#c97a48"][j]), k, 0, Color("#e6b070"), turn + j * 0.1); y += s; q *= 0.93
func crater(b_: Brush, p: Vector2, r: float, h: float, c: Color) -> void:
	var k := 22; for i in k:
		var o := Vector3(p.x, -4, p.y); var a := func(q, m, y): var e: float = TAU * q / k; return Vector3(p.x + cos(e) * m, y * (0.8 + 0.4 * absf(sin(e * 3 + p.x))), p.y + sin(e) * m)
		b_.quad(a.call(i, r * 1.25, 0.0), a.call(i + 1, r * 1.25, 0.0), a.call(i + 1, r, h), a.call(i, r, h), c, 0, o); var n := Vector3(p.x, h * 6, p.y); var A: Vector3 = a.call(i, r, h); var B: Vector3 = a.call(i + 1, r, h); var C: Vector3 = a.call(i + 1, r * 0.8, 0.03); var D: Vector3 = a.call(i, r * 0.8, 0.03); b_.quad(A, B, C, D, c.darkened(0.18), 0, (A + C) / 2 - (n - (A + C) / 2).normalized())
	b_.poly(Brush.ring(p.x, p.y, r * 0.82, r * 0.82, 22), 0.03, c.darkened(0.22), 2)

# ---- Die fünf Landschaften ----
func _town() -> void:
	ground(); var river := Brush.smooth([Vector2(-70, -330), Vector2(-52, -230), Vector2(-24, -170), Vector2(-62, -122), Vector2(-54, -78), Vector2(-46, -40), Vector2(-33, -8), Vector2(-38, 26), Vector2(-14, 52), Vector2(34, 60), Vector2(62, 96), Vector2(120, 190), Vector2(150, 330)], 9)
	var l := Geometry2D.offset_polyline(river, 4.6, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT); water(l[0]); water(Brush.ring(52, 24, 17, 11, 30, 0.12))
	for q in [[-130, -110, 34, 22, 12], [-150, -84, 26, 20, -8], [128, -118, 34, 24, 8], [150, 20, 30, 26, 14], [-120, 40, 38, 20, -10], [-24, 92, 30, 20, 6]]: # Felder
		var y := 0.01; for i in 6: b.xf = Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])), Vector3(q[0], y, q[1])); b.rect(0, (i - 2.5) * q[3] / 6, q[2], q[3] / 6, 0, Color(["#d9c25a", "#b7cf5b"][i % 2] if q[2] > 32 else ["#93c94f", "#a9d65f"][i % 2]), 2)
		b.xf = Transform3D.IDENTITY
	var m := Brush.new(); for i in 26: var a := lerpf(-3.6, 0.5, i / 25.0); var r := randf_range(215, 275); hill(m, Vector2(cos(a) * r * 1.1, sin(a) * r - 60), randf_range(32, 60), randf_range(18, 46), Color("#6fae5c"), Color("#e8eef2") if i % 3 == 0 else Color("#8cc56c"))
	show_mesh(m.mesh()); city.put("mark_0", self, city.look_mat, Vector3(-2, 0, -118))
func _bay() -> void: # Küste: Osten Hafen, Süden Strand. Alles jenseits der Linie ist Meer
	b.rect(0, -60, 1040, 1040, Harbor.SEA, col(6), 1); var coast := Brush.smooth([Vector2(62, -330), Vector2(56, -240), Vector2(44, -204), Vector2(38, -176), Vector2(37, -120), Vector2(38, -60), Vector2(40, 0), Vector2(44, 14), Vector2(36, 34), Vector2(12, 40), Vector2(-20, 38), Vector2(-52, 44), Vector2(-86, 34), Vector2(-120, 48), Vector2(-160, 40), Vector2(-240, 70), Vector2(-420, 60)], 8)
	var shore := coast.duplicate(); shore.append(Vector2(-520, 40)); shore.append(Vector2(-520, -580)); shore.append(Vector2(90, -580)); shore.append(Vector2(74, -400))
	var o := Geometry2D.offset_polygon(shore, 3.2, Geometry2D.JOIN_ROUND); b.poly(o[0], -0.34, Color("#8fe0dc"), 1); b.poly(shore, 0, col(0), 2); var s := Brush.new(); for i in coast.size() - 1: var A := coast[i]; var B := coast[i + 1]; s.quad(Vector3(A.x, 0, A.y), Vector3(B.x, 0, B.y), Vector3(B.x, -0.7, B.y), Vector3(A.x, -0.7, A.y), col(7).darkened(0.1), 0, Vector3((A.x + B.x) / 2 - 3, -0.3, (A.y + B.y) / 2 - 3))
	wet.append(Geometry2D.clip_polygons(PackedVector2Array([Vector2(-420, 300), Vector2(400, 300), Vector2(400, -400), Vector2(-420, -400)]), shore)[0]); var g := Geometry2D.offset_polygon(shore, -13, Geometry2D.JOIN_ROUND); if g: b.poly(g[0], 0.008, Color("#a5d870"), 2)
	var i := Vector2(78, 34); b.poly(Brush.ring(i.x, i.y, 17, 12, 24, 0.12), -0.3, Color("#8fe0dc"), 1); s.cone(Vector3(i.x, -0.7, i.y), 14, 11, 1.1, col(7), 14); s.cone(Vector3(i.x, 0.35, i.y), 8.5, 7, 0.7, Color("#8fd062"), 11); var y := 1.05 # Insel mit Leuchtturm
	for k in 5: s.cone(Vector3(i.x, y, i.y), 2.0 - k * 0.22, 1.78 - k * 0.22, 2.2, Color.WHITE if k % 2 else Color("#e2473a"), 12); y += 2.2
	s.cone(Vector3(i.x, y, i.y), 1.5, 1.5, 0.3, Color("#3b3f4e"), 12); s.cone(Vector3(i.x, y + 0.3, i.y), 0.75, 0.75, 1.3, Color("#ffe27a"), 10, 4); s.cone(Vector3(i.x, y + 1.6, i.y), 1.1, 0.05, 1.0, Color("#e2473a"), 10); s.box(Vector3(i.x - 4, 1.05, i.y + 1.5), Vector3(3.2, 1.7, 2.6), Color.WHITE); s.roof(Vector3(i.x - 4, 2.75, i.y + 1.5), Vector3(3.8, 1.2, 3.2), Color("#2f8fc4"), Color.WHITE)
	show_mesh(s.mesh()); city.put("mark_1", self, city.look_mat, Vector3(104, Harbor.SEA, -36)); var pier := PackedVector2Array(); for q in [Vector2(15, -128), Vector2(25, -128), Vector2(25, 24), Vector2(15, 24)]: var p := QUAY * Vector3(q.x, 0, q.y); pier.append(Vector2(p.x, p.z))
	wet.append(pier)
	for q in [[-34, 34], [-26, 33], [-60, 36], [-70, 33], [0, 33], [22, 32]]: _parasol(Vector2(q[0], q[1]))
	var m := Brush.new(); for k in 9: hill(m, Vector2(-150 - (k % 3) * 34, -250 + k * 30), randf_range(26, 44), randf_range(12, 26), Color("#86c46a"), Color("#a6d88a"))
	for k in 7: hill(m, Vector2(-100 + k * 28, -290 - (k % 2) * 24), randf_range(26, 42), randf_range(14, 28), Color("#7cbc62"), Color("#a6d88a"))
	show_mesh(m.mesh())
func _parasol(p: Vector2) -> void:
	var s := Brush.new(); var c: Color = [Color("#ff5b4d"), Color("#2f9be0"), Color("#ffc22e")].pick_random(); s.cone(Vector3(p.x, 0, p.y), 0.08, 0.06, 2.4, Color.WHITE, 5); s.cone(Vector3(p.x, 2.1, p.y), 1.7, 0.05, 0.75, c, 8); s.box(Vector3(p.x + 1.6, 0.03, p.y + 0.4), Vector3(1.0, 0.06, 2.2), [Color("#ffffff"), Color("#ffe08a"), Color("#a5e6ff")].pick_random()); show_mesh(s.mesh())
func _desert() -> void:
	ground(); var bed := Geometry2D.offset_polyline(Brush.smooth([Vector2(-240, 60), Vector2(-120, 20), Vector2(-60, 36), Vector2(-20, 44), Vector2(50, 40), Vector2(80, 8), Vector2(130, 0), Vector2(240, 40)], 9), 6, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT); b.poly(bed[0], 0.012, Color("#cf9450"), 2); water(Brush.ring(42, 24, 12, 8, 26, 0.14)) # Trockenes Flussbett mit Oase
	var pit := Vector2.ZERO; for r in range(0, 90, 6): for k in 16: var p := Vector2(66, -100) + Vector2.from_angle(TAU * k / 16) * r; if pit == Vector2.ZERO and clear(p, 27): pit = p
	var m := Brush.new(); crater(m, pit, 21, 3.2, Color("#c9824c")); var piles := ["x_wreck", "x_tire_old", "x_engine_old", "x_bus_old", "x_barrel_oil", "x_plane_old", "x_boxes"] # Schrottkrater
	for i in 34: var a := randf() * TAU; var r := sqrt(randf()) * 12; var y := maxf(0, 4.5 - r * 0.5) * randf(); var q := city.put(piles[i % 6], self, city.look_mat, Vector3(pit.x + cos(a) * r, y, pit.y + sin(a) * r), randf_range(1.0, 1.7), randf() * TAU); q.rotation.x = randf_range(-0.3, 0.3)
	for i in 80: # Tafelberge bilden Schluchten
		var p := Vector2(randf_range(-170, 170), randf_range(-290, 60)); var r := randf_range(8, 20); if clear(p, r + 2) and p.distance_to(pit) > r + 28 and not Geometry2D.is_point_in_polygon(p, bed[0]) and (p.y < 6 or absf(p.x) > 90): mesa(m, p, r, randf_range(7, 24) * (0.55 if p.y > -60 else 1.0)); wet.append(Brush.ring(p.x, p.y, r, r, 12))
	wet.append(Brush.ring(pit.x, pit.y, 26, 26)); show_mesh(m.mesh()); city.put("mark_2", self, city.look_mat, Vector3(-38, 0, -24))
func _winter() -> void:
	ground(); water(Brush.ring(8, -84, 34, 27, 40, 0.1), 2.2, 6); var m := Brush.new(); hill(m, Vector2(-128, -128), 46, 58, Color("#8b9db3"), Color.WHITE, 12)
	for i in 30: var a := lerpf(-3.7, 0.55, i / 29.0); var r := randf_range(200, 265); hill(m, Vector2(cos(a) * r, sin(a) * r * 1.2 - 90), randf_range(30, 58), randf_range(26, 62), Color("#93a6bc"), Color.WHITE)
	show_mesh(m.mesh()); var path := PackedVector2Array(); for i in 60: var u := i / 59.0; path.append(Vector2(-86 - u * 6 + sin(u * 19) * (13 - u * 7), -74 - u * 34)) # Serpentine zum Berg
	b.band(path, 0.02, 2.4, Color("#c9d3df")); city.put("mark_3", self, city.look_mat, Vector3(20, 0, -176)) # Riesenbaum auf dem Festplatz
	for i in 5: var o := city.put("person_%d" % i, self, null, Vector3.ZERO); movers.append([o, "skate", i]) # Leute auf dem See
func _moon() -> void:
	ground(); var m := Brush.new(); var k := 40
	for i in k: var a := TAU * i / k; hill(m, Vector2(cos(a) * 185, -20 + sin(a) * 175), randf_range(26, 40), randf_range(14, 34), Color("#7a7d96"), Color("#a3a6bf")) # Rand des großen Kraters
	for i in 60: var p := Vector2(randf_range(-150, 150), randf_range(-160, 110)); var r := randf_range(4, 13); if clear(p, r * 1.3 + 1): crater(m, p, r, r * 0.16, Color("#8f92ab")); wet.append(Brush.ring(p.x, p.y, r * 1.3, r * 1.3, 12))
	for q in [[-12, -132], [70, -118], [-112, -40], [118, -20]]: # Wohnkuppeln und Funkmasten in der Ferne
		if clear(Vector2(q[0], q[1]), 1): m.cone(Vector3(q[0], 0, q[1]), 6.4, 6, 0.8, Color("#c3c7dc"), 14); m.ball(Vector3(q[0], 0.8, q[1]), Vector3(5.6, 4.6, 5.6), Color("#8fd0ee"), 14, 5, 0.0, 3); m.cone(Vector3(q[0] + 8, 0, q[1]), 0.25, 0.1, 9, Color("#dfe3f4"), 5); m.ball(Vector3(q[0] + 8, 9, q[1]), Vector3(0.4, 0.4, 0.4), Color("#ff6b5e"), 6, 3, -1.0, 4)
	var e := Vector3(-90, 70, -260); m.ball(e, Vector3(22, 22, 22), Color("#3f8fe0"), 18, 12, -1.0, 4); for i in 9: var d := Vector3(randf_range(-0.8, 0.8), randf_range(-0.7, 0.7), 1).normalized(); m.ball(e + d * 18.5, Vector3(6, 4.6, 5), Color("#58b85e"), 8, 6, -1.0, 4) # Erde
	show_mesh(m.mesh()); city.put("mark_4", self, city.look_mat, Vector3(-14, 0, -46))
	b.poly(Brush.ring(0, 0, 31, 34, 40), 0.006, Color("#9a9db6"), 2)

# ---- Straßen ----
func _streets() -> void:
	for k in 5: var g: Dictionary = CityMap.blocks[k]; b.xf = g.xf; var mid: float = (g.lines[0] + g.lines[-1]) / 2; b.poly(Brush.soft(g.off, mid, g.half.x * 2 + 2, g.half.y * 2 + 2, 5), 0.02, col(2), 2)
	for pass_ in 3:
		for k in 6:
			var g: Dictionary = CityMap.blocks[k]; b.xf = g.xf
			for e in city.traffic.edges: if e.land == k and e.way.is_empty() and e.a < e.b:
				var B := e.p + e.d * e.L; var cross := Vector2(-e.d.y, e.d.x)
				if pass_ == 0: b.band([e.p - e.d * 2.05, B + e.d * 2.05], 0.034, 4.1, col(3))
				elif pass_ == 1: b.band([e.p - e.d * 1.5, B + e.d * 1.5], 0.052, 3.0, col(4), 5)
				else: _dashes([e.p + e.d * 3.2, B - e.d * 3.2]); for q in [[e.p + e.d * 2.1, e.a], [B - e.d * 2.1, e.b]]: if city.traffic.has_light(q[1]): for i in 5: var o: Vector2 = q[0] + cross * (i - 2) * 0.56; b.band([o - e.d * 0.5, o + e.d * 0.5], 0.066, 0.32, col(5))
		b.xf = Transform3D.IDENTITY
		for e in city.traffic.edges: if e.way and e.a < e.b:
			var l := e.way.slice(1, e.way.size() - 1); var A := e.way[0]; var Z := e.way[-1]; var full := PackedVector2Array([A + (l[0] - A).normalized() * 1.4]); full.append_array(l); full.append(Z + (l[-1] - Z).normalized() * 1.4)
			if pass_ == 0: b.band(full, 0.034, 4.1, col(3)); _bridge(e.way); _lamps(e.way)
			elif pass_ == 1: b.band(full, 0.052, 3.0, col(4), 5)
			else: var mid := PackedVector2Array([A + (l[0] - A).normalized() * 3.2]); mid.append_array(l.slice(0)); mid.append(Z + (l[-1] - Z).normalized() * 3.2); _dashes(mid)
func _dashes(l: PackedVector2Array) -> void:
	var s := 0.0; for i in range(1, l.size()):
		var d := l[i].distance_to(l[i - 1]); var n := maxi(1, roundi(d / 1.0)); var h := (l[i] - l[i - 1]) / n; for k in n: if int(s) % 2 == 0: b.band([l[i - 1] + h * (k + 0.1), l[i - 1] + h * (k + 0.95)], 0.066, 0.13, col(5))
		s += n
func _bridge(l: PackedVector2Array) -> void: # Geländer, wo die Straße über Wasser führt
	var m := Brush.new()
	for i in range(1, l.size()): var p := (l[i] + l[i - 1]) / 2; if wet.any(func(q): return Geometry2D.is_point_in_polygon(p, q)): for s in [-1, 1]: var d := l[i] - l[i - 1]; var o: Vector2 = Vector2(-d.y, d.x).normalized() * s * 2.15; m.xf = Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(p.x + o.x, 0, p.y + o.y)); m.box(Vector3.ZERO, Vector3(d.length() + 0.1, 0.35, 0.3), Color("#cdbfa6")); m.box(Vector3(0, 0.72, 0), Vector3(d.length() + 0.1, 0.12, 0.16), Color("#a9552f")); m.box(Vector3(0, 0.3, 0), Vector3(0.18, 0.5, 0.14), Color("#a9552f"))
	if m.v: show_mesh(m.mesh())
func _lamps(l: PackedVector2Array) -> void:
	var s := 0.0; for i in range(2, l.size() - 2): s += l[i].distance_to(l[i - 1]); if s > 9: s = 0; var d := (l[i + 1] - l[i]).normalized(); var p := l[i] + Vector2(-d.y, d.x) * 2.3 * (1 if i % 2 else -1); masts.cone(Vector3(p.x, 0, p.y), 0.09, 0.06, 2.6, Color("#454a5c"), 5); masts.ball(Vector3(p.x, 2.75, p.y), Vector3(0.24, 0.24, 0.24), Color("#ffe9ad"), 6, 3, -1.0, 4)
func pole(p: Vector2) -> void: masts.cone(Vector3(p.x, 0, p.y), 0.07, 0.07, 1.6, Color("#3b3f4e"), 5); masts.box(Vector3(p.x, 1.55, p.y), Vector3(0.34, 1.12, 0.34), Color("#2b2e3b"))
func poles_done() -> void: show_mesh(masts.mesh())

# ---- Park: Wiese, Wege, Tor und Hecke ----
func _park() -> void:
	b.xf = city.block[CityMap.PARK].transform * Transform3D(Basis.IDENTITY, Vector3(CityMap.PARK * CityMap.FAR, 0, 0)); b.poly(Brush.soft(0, 27.7, 27.2, 36.2, 2.5), 0.02, col(1), 2); var way := Color("#ecd9ac") if w < 3 else Color("#d3dbe6") if w == 3 else Color("#b9bdd6"); var pts: PackedVector2Array = city.park.pts
	for i in pts.size(): b.poly(Brush.ring(pts[i].x, pts[i].y, 0.85, 0.85, 10), 0.036, way); for k in city.park.to[i]: if k > i: b.band([pts[i], pts[k]], 0.036, 1.7, way)
	b.xf = Transform3D.IDENTITY; var m := Brush.new(); var hedge := Color("#3f8f3f") if w < 2 else Color("#7f9a48") if w == 2 else Color("#5d8f7a") if w == 3 else Color("#7f86b8")
	for q in [[-7.6, 10, 11.2, 0.6], [7.6, 10, 11.2, 0.6], [0, 45.4, 26.4, 0.6], [-13.2, 16.2, 0.6, 12.6], [13.2, 16.2, 0.6, 12.6], [-13.2, 35.6, 0.6, 19.8], [13.2, 35.6, 0.6, 19.8]]: m.box(Vector3(q[0], 0, q[1]), Vector3(q[2], 0.75, q[3]), hedge, Color.WHITE if w == 3 else hedge.lightened(0.1))
	for x in [-3.0, 3.0]: m.box(Vector3(x, 0, 10), Vector3(0.55, 3.1, 0.55), Color("#a9552f") if w < 4 else Color("#cfd5ee")); m.ball(Vector3(x, 3.95, 10), Vector3(0.3, 0.3, 0.3), Color("#ffd23d"), 7, 4)
	m.box(Vector3(0, 3.0, 10), Vector3(6.6, 0.95, 0.3), Color("#14693a") if w != 3 else Color("#a83232")); show_mesh(m.mesh(), true, city.green)

# ---- Grundstücke der Häuser ----
func _blocks() -> void:
	var m := Brush.new(); var fence := Color("#ffffff") if w != 2 else Color("#b98a5a")
	for h in CityMap.homes:
		m.xf = CityMap.blocks[h.land].xf; var x: float = h.x + h.q * 0.2; m.poly(Brush.soft(x, h.z, 7.8, 11.6, 0.8), 0.045, col(1), 2); m.rect(h.x - h.q * 3.4, h.z + 1.1, 1.8, 1.2, 0.06, col(3))
		for q in [[x + h.q * 3.8, h.z, 0.12, 11.4], [x, h.z - 5.7, 7.6, 0.12], [x, h.z + 5.7, 7.6, 0.12]]: m.box(Vector3(q[0], 0.1, q[1]), Vector3(q[2], 0.55, q[3]), fence)
		for q in [[2.6, 4.6], [2.8, -4.7], [-2.2, -4.8]]: m.ball(Vector3(x + h.q * q[0], 0.4, h.z + q[1]), Vector3(0.75, 0.75, 0.75), Color(["#4aa14a", "#5bb04a", "#8a9a4a", "#6f9f8d", "#5a78c8"][w]).lightened(randf() * 0.12), 7, 4)
	show_mesh(m.mesh())

# ---- Bäume, Steine, Kakteen in Gruppen ----
func _tree(kind: int) -> ArrayMesh:
	var m := Brush.new(); var trunk := Color("#8a5a3a")
	match "%d%d" % [w, kind]:
		"00": m.cone(Vector3.ZERO, 0.28, 0.2, 1.4, trunk, 6); m.ball(Vector3(0, 2.4, 0), Vector3(1.4, 1.35, 1.4), Color("#4fa843"), 7, 5); m.ball(Vector3(0.7, 1.9, 0.5), Vector3(0.9, 0.85, 0.9), Color("#5fb84d"), 6, 4)
		"01", "10": 
			if w == 0: m.cone(Vector3.ZERO, 0.22, 0.18, 0.9, trunk, 5); for i in 3: m.cone(Vector3(0, 0.7 + i * 0.95, 0), 1.35 - i * 0.35, 0.05, 1.5, Color("#3a8a4a").lightened(i * 0.06), 7, 0, null, i * 0.4)
			else:
				for i in 4: m.cone(Vector3(i * i * 0.06, i * 0.85, 0), 0.24 - i * 0.03, 0.2 - i * 0.03, 0.9, Color("#b78a5c"), 6)
				for i in 7: var a := TAU * i / 7; var d := Vector3(cos(a), 0, sin(a)); var c := Vector3(0.6, 3.5, 0); var s := Vector3(-d.z, 0, d.x) * 0.38; var A := c + d * 1.0 + Vector3(0, 0.35, 0); var B := c + d * 2.1 + Vector3(0, -0.55, 0); for up in [1, -1]: m.quad(c, A + s, B, A - s, Color("#3fa652") if i % 2 else Color("#54b85c"), 0, c + Vector3(0, -4 * up, 0))
				for i in 3: m.ball(Vector3(0.6 + cos(i * 2.1) * 0.25, 3.3, sin(i * 2.1) * 0.25), Vector3(0.2, 0.2, 0.2), Color("#8a5a34"), 5, 3)
		"11": m.ball(Vector3(0, 0.35, 0), Vector3(1.1, 0.8, 1.0), Color("#6fbf56"), 7, 4); m.ball(Vector3(0.8, 0.25, 0.4), Vector3(0.6, 0.5, 0.6), Color("#86cf62"), 6, 3); m.ball(Vector3(0.1, 1.05, 0.3), Vector3(0.18, 0.18, 0.18), Color("#ff6f91"), 5, 3); m.ball(Vector3(-0.5, 0.8, 0.5), Vector3(0.18, 0.18, 0.18), Color("#ffd23d"), 5, 3)
		"20": m.cone(Vector3.ZERO, 0.36, 0.32, 2.4, Color("#5d9a4c"), 7); m.ball(Vector3(0, 2.4, 0), Vector3(0.32, 0.35, 0.32), Color("#6aab55"), 7, 3, 0.0); for q in [-1, 1]: m.box(Vector3(q * 0.6, 1.0 + q * 0.2, 0), Vector3(0.8, 0.34, 0.34), Color("#5d9a4c")); m.cone(Vector3(q * 0.95, 1.05 + q * 0.2, 0), 0.22, 0.2, 1.0, Color("#5d9a4c"), 6)
		"21": m.ball(Vector3(0, 0.3, 0), Vector3(1.2, 0.9, 1.0), Color("#c27a48"), 6, 3); m.ball(Vector3(1.0, 0.15, 0.3), Vector3(0.6, 0.5, 0.7), Color("#d48f58"), 5, 3)
		"30": m.cone(Vector3.ZERO, 0.22, 0.18, 0.9, trunk, 5); for i in 3: m.cone(Vector3(0, 0.7 + i * 0.95, 0), 1.35 - i * 0.35, 0.3 - i * 0.12, 1.1, Color("#3f7f63"), 7, 0, null, i * 0.4); m.cone(Vector3(0, 1.25 + i * 0.95, 0), 0.95 - i * 0.28, 0.06, 0.62, Color.WHITE, 7, 0, null, i * 0.4)
		"31": m.ball(Vector3(0, 0.1, 0), Vector3(1.5, 0.7, 1.2), Color.WHITE, 7, 3); m.ball(Vector3(1.0, 0.05, 0.4), Vector3(0.8, 0.45, 0.8), Color("#eef5fc"), 6, 3)
		"40": for i in 5: var a := i * 1.3; m.xf = Transform3D(Basis.from_euler(Vector3(cos(a) * 0.4, 0, sin(a) * 0.4)), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35)); m.cone(Vector3.ZERO, 0.32, 0.26, 1.0 + i % 3 * 0.5, Color(["#8f7bff", "#5fd6e8", "#c58bff"][i % 3]), 5, 4); m.cone(Vector3(0, 1.0 + i % 3 * 0.5, 0), 0.26, 0.0, 0.5, Color(["#a996ff", "#8fe6f2", "#d9adff"][i % 3]), 5, 4)
		_: m.ball(Vector3(0, 0.25, 0), Vector3(1.3, 0.9, 1.1), Color("#777a93"), 6, 3); m.ball(Vector3(1.1, 0.1, 0.5), Vector3(0.7, 0.5, 0.6), Color("#8b8ea8"), 5, 3)
	return m.mesh()
func _wild() -> void:
	var wood := FastNoiseLite.new(); wood.seed = w; wood.frequency = 0.032
	for kind in 2:
		var l := []; for i in 4000:
			if l.size() > [900, 520, 300, 900, 170][w] / (1 if kind == 0 else 2): break
			var p := Vector2(randf_range(-165, 165), randf_range(-270, 95)); if wood.get_noise_2d(p.x, p.y + kind * 500) < (0.08 if w in [0, 3] else 0.0 if w == 1 else -0.2) or not clear(p, 1.6): continue
			l.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.45)), Vector3(p.x, 0, p.y)))
		var cells := {}; for x in l: cells.get_or_add(Vector2i(floori(x.origin.x / 60), floori(x.origin.z / 60)), []).append(x) # in Feldern, damit nur gezeichnet wird, was im Bild ist
		var tree := _tree(kind)
		for k in cells:
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = tree; m.instance_count = cells[k].size(); for i in cells[k].size(): m.set_instance_transform(i, cells[k][i])
			var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = mat; add_child(o)

# ---- Häuser und Miete ----
func _homes() -> void:
	for h in CityMap.homes: var g := Node3D.new(); city.block[h.land].add_child(g); g.position = Vector3(h.x + h.q * 0.3, 0.05, h.z); g.rotation.y = -h.q * PI / 2; homes.append({h = h, g = g, n = -1, m = show_mesh(null, true, g), s = -1, pop = 1.0})
	for q in homes: city.blob(q.g, Vector2(8, 7), 0.03, 0.4, 1.2)
func show_homes(s: Dictionary, fresh := "") -> void:
	for i in homes.size():
		var q: Dictionary = homes[i]; var n: int = s.homes[i]; var k := Homes.look(n); if fresh == "home%d" % i: q.pop = 0.0 if q.s != k else 0.35
		q.n = n; if q.s != k: q.s = k; q.m.mesh = Homes.mesh(w, k, i)
		q.m.material_override = mat if n else pale
func home_at(i: int) -> Vector3: var h: Dictionary = CityMap.homes[i]; return CityMap.out(Vector3(h.x, 0, h.z))
func home_top(i: int) -> float: return Homes.TOP[maxi(0, homes[i].s)]
func hit(from: Vector3, dir: Vector3, lands: int) -> Array: # Haus, das der Finger trifft
	var best := ["", INF]
	for i in homes.size():
		var h: Dictionary = homes[i].h; if h.land > lands: continue
		var x: Transform3D = CityMap.blocks[h.land].xf.affine_inverse(); var f := x * from; var q = AABB(Vector3(h.x - 3, 0, h.z - 3.4), Vector3(6, home_top(i), 6.8)).intersects_ray(f, x.basis * dir); if q != null and f.distance_to(q) < best[1]: best = ["home%d" % i, f.distance_to(q)]
	return best

# ---- Wolken über gesperrten Vierteln ----
func _clouds() -> void:
	var m := Brush.new(); m.ball(Vector3.ZERO, Vector3(1, 0.62, 1), [Color.WHITE, Color.WHITE, Color("#f2cf9c"), Color.WHITE, Color("#8f86c8")][w], 9, 6); var ball := m.mesh()
	for k in 5:
		var g: Dictionary = CityMap.blocks[k]; var l := []; for x in range(-3, 4): for z in range(-3, 4): var p: Vector2 = Vector2(x / 3.0 * (g.half.x + 1), z / 3.0 * (g.half.y + 1)).rotated(-g.rot) + g.at; l.append([Vector3(p.x + randf_range(-2, 2), randf_range(5.5, 8.5) - absf(x) * 0.6, p.y + randf_range(-2, 2)), randf_range(5.2, 7.6), Vector3(x + randf_range(-0.5, 0.5), 0.6, z).normalized()])
		var o := MultiMeshInstance3D.new(); o.multimesh = MultiMesh.new(); o.multimesh.transform_format = MultiMesh.TRANSFORM_3D; o.multimesh.mesh = ball; o.multimesh.instance_count = l.size(); o.material_override = mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); clouds.append({o = o, l = l, on = true, u = 0.0})
func uncover(n: int) -> void:
	for k in 5: var c: Dictionary = clouds[k]; if t == 0 and k <= n: c.on = false; c.u = 1.0
	for k in 5: clouds[k].on = k > n; city.block[k].visible = k <= n or clouds[k].u > 0

static func sail(s: float, i: int) -> Vector3: return Vector3(fmod(s * (0.9 + i * 0.15) + i * 70, 280) - 170, Harbor.SEA + sin(s * 1.2 + i) * 0.12, 62 + i * 6)
func step(dt: float, eye: Vector3) -> void:
	for k in 5:
		var c: Dictionary = clouds[k]; if not c.on and c.u >= 1: c.o.visible = false; continue
		if not c.on: c.u = minf(1, c.u + dt * 0.55); city.block[k].visible = true
		c.o.visible = true; for i in c.l.size(): var q: Array = c.l[i]; var u: float = smoothstep(0.0, 1.0, c.u); var s: float = q[1] * maxf(0.001, 1 - u); c.o.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), q[0] + q[2] * u * 34 + Vector3(sin(t * 0.3 + i) * 0.8, sin(t * 0.5 + i * 2) * 0.4, 0)))
	t += dt
	for q in homes: if q.pop < 1: q.pop = minf(1, q.pop + dt * 1.5); var e: float = sin(q.pop * 15) * (1 - q.pop) * 0.3; q.m.scale = Vector3(1 - e * 0.3, maxf(0.01, minf(1, q.pop * 3.2) * (1 + e)), 1 - e * 0.3)
	for q in movers: var a: float = t * (0.16 + q[2] * 0.03) + q[2] * 1.3; var r: float = 0.45 + q[2] * 0.11; q[0].position = Vector3(8 + cos(a) * 34 * r, 0.03, -84 + sin(a) * 27 * r); q[0].rotation.y = atan2(-cos(a) * 27, -sin(a) * 34) + PI / 2; q[0].rotation.z = sin(t * 3 + q[2]) * 0.1
