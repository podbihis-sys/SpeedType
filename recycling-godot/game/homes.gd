class_name Homes
# Häuser zum Vermieten: Aussehen je Welt und Stufe. Vorn ist +z, höchstens 7 breit und 6 tief
const LOOKS := [0, 1, 3, 6, 9] # ab dieser Stufe neues Aussehen
const TOP := [3.2, 3.8, 5.2, 7.6, 11.0]
const PAINT := [["#f4c06a", "#e98a72", "#8fc3e8", "#a9d18e"], ["#ffffff", "#ffd9a0", "#9fe0e6", "#ffb3a3"], ["#e8b98a", "#d99a6c", "#f0d2a0", "#c98f6a"], ["#c9875a", "#b56b48", "#d8a878", "#a85a4a"], ["#eef1fa", "#cfd6ef", "#dfe9f5", "#e6d9f4"]]
const ROOF := [["#c9503c", "#8a4b38", "#4e6f96", "#7a5548"], ["#2f8fc4", "#e2574c", "#2aa79a", "#f0a030"], ["#a8583a", "#8c4a34", "#c07040", "#7d5a48"], ["#ffffff", "#ffffff", "#f4f9ff", "#ffffff"], ["#7f8bd8", "#58c4d8", "#b58be0", "#6fa0e8"]]
const GLASS := Color("#9fd4f2")
static var cache := {}
static func look(n: int) -> int: return LOOKS.filter(func(k): return n >= k).size() - 1
static func mesh(w: int, s: int, i: int) -> ArrayMesh:
	var key := "%d/%d/%d" % [w, s, i % 4]; if cache.has(key): return cache[key]
	var b := Brush.new(); var wall := Color(PAINT[w][i % 4]); var top := Color(ROOF[w][i % 4]); if s == 0: wall = wall.lerp(Color("#a59c90"), 0.45); top = top.lerp(Color("#8d8478"), 0.4)
	if w == 4: _moon(b, s, wall, top)
	else:
		match s:
			0: _body(b, Vector3(0, 0, 0), Vector3(4.4, 1.9, 3.6), wall, 1, 2); _roof(b, w, Vector3(0, 1.9, 0), Vector3(5.0, 1.2, 4.3), top, wall); _door(b, 0.9, 1.8, Color("#6b4a36"))
			1: _body(b, Vector3.ZERO, Vector3(5.0, 2.1, 4.0), wall, 1, 2); _roof(b, w, Vector3(0, 2.1, 0), Vector3(5.7, 1.5, 4.8), top, wall); _door(b, 1.1, 2.0, Color("#8a3f2d")); b.box(Vector3(-1.5, 2.6, -0.8), Vector3(0.6, 1.4, 0.6), Color("#a5654e"))
			2:
				_body(b, Vector3(-0.6, 0, 0), Vector3(4.8, 3.6, 4.2), wall, 2, 2); _roof(b, w, Vector3(-0.6, 3.6, 0), Vector3(5.5, 1.6, 5.0), top, wall); b.box(Vector3(2.7, 0, -0.2), Vector3(2.0, 1.9, 3.4), wall.lightened(0.15), top); b.box(Vector3(2.7, 0, 1.55), Vector3(1.5, 1.5, 0.12), Color("#e9e4da"))
				b.box(Vector3(-0.6, 1.8, 2.4), Vector3(2.4, 0.12, 0.8), Color.WHITE); b.box(Vector3(-0.6, 1.92, 2.75), Vector3(2.4, 0.5, 0.08), Color("#dfe6ea")); _door(b, -0.6, 2.1, Color("#3d6a8c"))
			3:
				_body(b, Vector3.ZERO, Vector3(6.2, 6.2, 4.6), wall, 4, 4); b.box(Vector3(0, 6.2, 0), Vector3(6.6, 0.35, 5.0), top); b.box(Vector3(-1.8, 6.55, -0.6), Vector3(1.6, 0.9, 1.6), wall.darkened(0.15)); _door(b, 0, 2.3, Color("#3a3f55"))
				for y in 3: for x in [-1.9, 1.9]: b.box(Vector3(x, 1.55 + y * 1.5, 2.6), Vector3(1.7, 0.1, 0.7), Color.WHITE); b.box(Vector3(x, 1.65 + y * 1.5, 2.92), Vector3(1.7, 0.42, 0.07), top.lightened(0.25))
				if w == 3: b.box(Vector3(0, 6.55, 0), Vector3(6.4, 0.18, 4.8), Color.WHITE)
			4:
				_body(b, Vector3.ZERO, Vector3(6.4, 3.0, 5.2), wall.darkened(0.12), 2, 4); _body(b, Vector3(0, 3.0, 0), Vector3(5.2, 6.4, 4.2), wall, 4, 3); b.box(Vector3(0, 9.4, 0), Vector3(5.6, 0.4, 4.6), top); b.box(Vector3(0, 9.8, 0), Vector3(3.0, 0.9, 2.4), wall.lightened(0.2), top); b.cone(Vector3(1.0, 10.7, 0), 0.07, 0.03, 1.8, Color("#c9ced8"), 5); _door(b, 0, 2.6, Color("#2d3148"))
				for x in [-2.6, 2.6]: b.ball(Vector3(x, 3.3, 1.9), Vector3(0.5, 0.5, 0.5), Color("#4fae52"), 6, 3)
				if w == 3: b.box(Vector3(0, 9.8, 0), Vector3(5.4, 0.16, 4.4), Color.WHITE)
	cache[key] = b.mesh(); return cache[key]
static func _door(b: Brush, x: float, z: float, c: Color) -> void: b.box(Vector3(x, 0, z + 0.03), Vector3(0.8, 1.35, 0.1), c); b.box(Vector3(x, 0, z + 0.45), Vector3(1.2, 0.12, 0.8), Color("#d8d2c6"))
static func _body(b: Brush, p: Vector3, s: Vector3, wall: Color, rows: int, cols: int) -> void: # Wände mit Fenstern auf allen vier Seiten
	b.box(p, s, wall); if p.y == 0: b.box(p, Vector3(s.x + 0.12, 0.25, s.z + 0.12), wall.darkened(0.3))
	for r in rows:
		var y := p.y + s.y * (r + 0.32) / rows; var h := minf(0.95, s.y / rows * 0.5)
		for k in cols: var x := p.x + s.x * ((k + 0.5) / cols - 0.5); for q in [1, -1]: if r or p.y or cols < 3 or absf(x) > 0.9: if not (q == 1 and r == 0 and p.y == 0 and cols == 2 and k == 1): b.box(Vector3(x, y - 0.07, p.z + q * s.z / 2), Vector3(0.94, h + 0.14, 0.08), Color("#fbf7ee")); b.box(Vector3(x, y, p.z + q * (s.z / 2 + 0.03)), Vector3(0.76, h, 0.08), GLASS, null, 3)
		for k in 2: var z := p.z + s.z * ((k + 0.5) / 2 - 0.5); for q in [1, -1]: b.box(Vector3(p.x + q * s.x / 2, y - 0.07, z), Vector3(0.08, h + 0.14, 0.94), Color("#fbf7ee")); b.box(Vector3(p.x + q * (s.x / 2 + 0.03), y, z), Vector3(0.08, h, 0.76), GLASS, null, 3)
static func _roof(b: Brush, w: int, p: Vector3, s: Vector3, top: Color, wall: Color) -> void:
	if w == 2: b.box(p, Vector3(s.x - 0.3, 0.4, s.z - 0.3), top); for x in [-1.4, 0.0, 1.4]: b.box(p + Vector3(x, -0.35, s.z / 2 - 0.1), Vector3(0.16, 0.16, 0.7), Color("#7a4b32")) # Lehmhaus mit flachem Dach
	else: b.roof(p, s, top, wall, 0.9 if w == 1 else 0.0)
	if w == 3: for x in 6: b.box(p + Vector3(-s.x / 2 + 0.4 + x * (s.x - 0.8) / 5, -0.12, s.z / 2), Vector3(0.14, 0.14, 0.14), [Color("#ff4d4d"), Color("#ffd23d"), Color("#4dd06a")][x % 3], null, 4) # Lichterkette
static func _moon(b: Brush, s: int, wall: Color, top: Color) -> void:
	var r: float = [1.7, 2.1, 2.4, 2.6, 2.6][s]; b.cone(Vector3.ZERO, r + 0.45, r + 0.3, 0.45, Color("#8d92ad"), 12)
	if s >= 3: var h := 2.2 if s == 3 else 5.0; b.cone(Vector3(0, 0.45, 0), r, r, h, wall, 12); for y in int(h / 1.3): b.cone(Vector3(0, 0.95 + y * 1.35, 0), r + 0.04, r + 0.04, 0.55, GLASS, 12, 3)
	var y0 := 0.45 + (0.0 if s < 3 else 2.2 if s == 3 else 5.0); b.cone(Vector3(0, y0, 0), r + 0.08, r + 0.08, 0.3, top, 12); b.ball(Vector3(0, y0 + 0.3, 0), Vector3(r, r * 0.8, r), GLASS.lerp(top, 0.25) if s else wall, 12, 4, 0.0, 3 if s else 0)
	b.cone(Vector3(0, y0 + 0.3 + r * 0.8, 0), 0.05, 0.03, 0.9, Color("#c9ced8"), 5); b.box(Vector3(0, 0, r + 0.3), Vector3(1.3, 1.4, 1.0), wall.darkened(0.1), top); b.box(Vector3(0, 0, r + 0.83), Vector3(0.7, 1.05, 0.06), Color("#59608a"))
	if s >= 2: for q in [-1, 1]: b.cone(Vector3(q * 2.7, 0, -0.6), 0.9, 0.9, 0.7, wall, 9); b.ball(Vector3(q * 2.7, 0.7, -0.6), Vector3(0.9, 0.8, 0.9), GLASS.lerp(top, 0.3), 9, 3, 0.0, 3)
