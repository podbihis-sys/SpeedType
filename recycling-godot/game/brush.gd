class_name Brush
# Zeichnet Körper aus Dreiecken mit Eckenfarben in ein einziges Netz. xf = aktuelle Lage
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var xf := Transform3D.IDENTITY
static var web := RenderingServer.get_current_rendering_method() == "gl_compatibility"
func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, kind := 0, away = null) -> void: # away: Punkt im Innern des Körpers, sonst zeigt die Fläche nach oben
	a = xf * a; b = xf * b; d = xf * d; var m := (d - a).cross(b - a); if m.length_squared() < 1e-12: return
	if m.dot((a + b + d) / 3 - xf * away if away != null else Vector3.UP) < 0: var t := b; b = d; d = t; m = -m
	m = m.normalized(); if not web: col = col.srgb_to_linear() # der Browser-Weg rechnet Eckenfarben selbst um
	for p in [a, b, d]: v.append(p); n.append(m); c.append(col); u.append(Vector2(kind, 0))
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, kind := 0, away = null) -> void: tri(a, b, d, col, kind, away); tri(a, d, e, col, kind, away)
func box(p: Vector3, s: Vector3, col: Color, top = null, kind := 0) -> void: # p = Mitte unten
	var h := s / 2; var o := p + Vector3(0, h.y, 0); var a := func(x, y, z): return o + Vector3(x * h.x, y * h.y, z * h.z)
	quad(a.call(-1, 1, -1), a.call(1, 1, -1), a.call(1, 1, 1), a.call(-1, 1, 1), top if top != null else col, kind, o)
	for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]: var x: int = q[0]; var z: int = q[1]; quad(a.call(x - z, -1, z + x), a.call(x + z, -1, z - x), a.call(x + z, 1, z - x), a.call(x - z, 1, z + x), col, kind, o)
func roof(p: Vector3, s: Vector3, col: Color, gable: Color, hip := 0.0) -> void: # First längs x
	var h := s / 2; var A := p + Vector3(-h.x, 0, -h.z); var B := p + Vector3(h.x, 0, -h.z); var C := p + Vector3(h.x, 0, h.z); var D := p + Vector3(-h.x, 0, h.z); var L := p + Vector3(-h.x + hip, s.y, 0); var R := p + Vector3(h.x - hip, s.y, 0); var o := p + Vector3(0, s.y * 0.3, 0)
	quad(D, C, R, L, col, 0, o); quad(A, B, R, L, col, 0, o); tri(A, D, L, gable, 0, o); tri(B, C, R, gable, 0, o); quad(A, B, C, D, col.darkened(0.3), 0, o)
func cone(p: Vector3, r0: float, r1: float, h: float, col: Color, k := 8, kind := 0, top = null, turn := 0.0) -> void:
	var o := p + Vector3(0, h * 0.4, 0)
	for i in k:
		var a := turn + TAU * i / k; var b := turn + TAU * (i + 1) / k; var A := Vector3(cos(a), 0, sin(a)); var B := Vector3(cos(b), 0, sin(b)); var H := Vector3(0, h, 0)
		quad(p + A * r0, p + B * r0, p + B * r1 + H, p + A * r1 + H, col, kind, o); if r1 > 0: tri(p + H, p + A * r1 + H, p + B * r1 + H, top if top != null else col, kind, o)
func ball(p: Vector3, r: Vector3, col: Color, k := 7, rows := 4, from := -1.0, kind := 0) -> void: # from 0 = halbe Kugel
	for j in rows:
		var e := lerpf(asin(from), PI / 2, float(j) / rows); var f := lerpf(asin(from), PI / 2, float(j + 1) / rows)
		for i in k:
			var a := TAU * (i + j * 0.5) / k; var b := TAU * (i + 1 + j * 0.5) / k; var s := func(q, w): return p + Vector3(cos(q) * cos(w) * r.x, sin(w) * r.y, sin(q) * cos(w) * r.z)
			var a2 := TAU * (i + 0.5 + j * 0.5) / k; var b2 := TAU * (i + 1.5 + j * 0.5) / k; tri(s.call(a, e), s.call(b, e), s.call(a2, f), col, kind, p); if j < rows - 1: tri(s.call(b, e), s.call(a2, f), s.call(b2, f), col, kind, p)
func poly(l: PackedVector2Array, y: float, col: Color, kind := 0) -> void: var t := Geometry2D.triangulate_polygon(l); for i in range(0, t.size(), 3): tri(Vector3(l[t[i]].x, y, l[t[i]].y), Vector3(l[t[i + 1]].x, y, l[t[i + 1]].y), Vector3(l[t[i + 2]].x, y, l[t[i + 2]].y), col, kind)
func band(l: PackedVector2Array, y: float, w: float, col: Color, kind := 0, off := 0.0) -> void: # Streifen entlang einer Linie
	var s := []; for i in l.size(): var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized(); s.append([l[i] + Vector2(-d.y, d.x) * (off + w / 2), l[i] + Vector2(-d.y, d.x) * (off - w / 2)])
	var q := func(p): return Vector3(p.x, y, p.y)
	for i in range(1, s.size()): quad(q.call(s[i - 1][0]), q.call(s[i][0]), q.call(s[i][1]), q.call(s[i - 1][1]), col, kind)
func rect(x: float, z: float, w: float, d: float, y: float, col: Color, kind := 0) -> void: poly([Vector2(x - w / 2, z - d / 2), Vector2(x + w / 2, z - d / 2), Vector2(x + w / 2, z + d / 2), Vector2(x - w / 2, z + d / 2)], y, col, kind)
static func soft(x: float, z: float, w: float, d: float, r: float) -> PackedVector2Array: # abgerundetes Rechteck
	var l := PackedVector2Array(); var k := [[1, 1], [-1, 1], [-1, -1], [1, -1]]
	for j in 4:
		for i in 7: var a := PI / 2 * (j + i / 6.0); l.append(Vector2(x + k[j][0] * (w / 2 - r) + cos(a) * r, z + k[j][1] * (d / 2 - r) + sin(a) * r))
	return l
static func ring(x: float, z: float, rx: float, rz: float, k := 28, wob := 0.0) -> PackedVector2Array:
	var l := PackedVector2Array(); for i in k: var a := TAU * i / k; var q := 1 + wob * (sin(a * 3 + x) * 0.6 + sin(a * 5 + z) * 0.4); l.append(Vector2(x + cos(a) * rx * q, z + sin(a) * rz * q))
	return l
static func smooth(l: Array, k := 8) -> PackedVector2Array: # weiche Linie durch alle Punkte
	var o := PackedVector2Array()
	for i in l.size() - 1: for j in k: o.append((l[i] as Vector2).cubic_interpolate(l[i + 1], l[maxi(0, i - 1)], l[mini(l.size() - 1, i + 2)], float(j) / k))
	o.append(l[-1]); return o
func mesh() -> ArrayMesh:
	var m := ArrayMesh.new(); if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
