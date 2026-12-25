class_name CityMap
# Karte in Zahlen. Jede Welt besteht aus sechs Blöcken: fünf Viertel mit je vier Grundstücken und der Park (Block 5).
# Gerechnet wird gerade ("logisch", jeder Block 1000 m neben dem anderen), gezeichnet wird mit dem Transform des Blocks:
# So stehen die Viertel frei und gedreht in der Landschaft, und Verkehr, Höfe und Stapler rechnen trotzdem einfach.
const PITCH := 16.6
const LOT := Vector2(12.2, 13.4)
const FRONT := 7.8
const PARK_END := 47.6
const PARK := 5
const FAR := 1000.0
const TRASH := [Vector2(-5.9, 23.4), Vector2(5.9, 23.4), Vector2(-6.2, 27), Vector2(6.2, 27), Vector2(-5.9, 30.6), Vector2(5.9, 30.6), Vector2(0, 23.2), Vector2(0, 31.2)]
# Blockarten: Spalten und Linien der Straßen
const KIND := {
	A = {cols = [-15.4, 0.0, 15.4], lines = [7.8, -8.8, -25.4]},                 # 2 x 2 Hallen
	V = {cols = [-7.7, 7.7], lines = [7.8, -8.8, -25.4, -42.0, -58.6]},          # 4 Hallen hintereinander
	P = {cols = [-15.4, 0.0, 15.4], lines = [7.8, 47.6]},
}
const DIR := {"x+": Vector2(1, 0), "x-": Vector2(-1, 0), "z+": Vector2(0, 1), "z-": Vector2(0, -1)}
# Je Welt: Blöcke [Art, x, z, Drehung], Verbindungen [Block, Spalte, Linie, Richtung, Block, Spalte, Linie, Richtung]
const WORLDS := [
	{blocks = [["A", -78, -25, 14], ["A", 90, -39, -15], ["A", -18, -74, -10], ["A", 57, -93, 12], ["A", 31, -157, 1], ["P", 0, 0, 0]],
		roads = [[5, 0, 0, "x-", 0, 2, 1, "x+"], [5, 2, 0, "x+", 1, 0, 1, "x-"], [5, 0, 0, "z-", 2, 1, 0, "z+"], [5, 2, 0, "z-", 3, 1, 0, "z+"], [2, 2, 1, "x+", 3, 0, 1, "x-"], [2, 1, 2, "z-", 4, 0, 0, "z+"], [3, 1, 2, "z-", 4, 2, 0, "z+"], [0, 1, 2, "z-", 2, 0, 1, "x-"], [1, 1, 2, "z-", 3, 2, 1, "x+"]]},
	{blocks = [["A", 4, -61, -8], ["A", -71, -41, 14], ["A", -79, -106, -6], ["V", -5, -146, 10], ["A", -80, -162, 8], ["P", 0, 0, 0]],
		roads = [[5, 0, 0, "z-", 0, 0, 0, "z+"], [5, 2, 0, "z-", 0, 2, 0, "z+"], [5, 0, 1, "x-", 1, 1, 0, "z+"], [1, 2, 1, "x+", 0, 0, 1, "x-"], [1, 1, 2, "z-", 2, 1, 0, "z+"], [2, 2, 1, "x+", 3, 0, 1, "x-"], [0, 0, 2, "z-", 3, 0, 0, "z+"], [0, 2, 2, "z-", 3, 1, 0, "z+"], [2, 1, 2, "z-", 4, 1, 0, "z+"], [4, 2, 1, "x+", 3, 0, 3, "x-"]]},
	{blocks = [["A", 0, -68, 8], ["A", 78, -52, -20], ["V", -74, -90, 12], ["A", 18, -150, 14], ["A", -40, -192, -10], ["P", 0, 0, 0]],
		roads = [[5, 0, 0, "z-", 0, 0, 0, "z+"], [5, 2, 0, "z-", 0, 2, 0, "z+"], [5, 2, 0, "x+", 1, 1, 0, "z+"], [0, 2, 1, "x+", 1, 0, 1, "x-"], [5, 0, 0, "x-", 2, 1, 0, "z+"], [0, 0, 1, "x-", 2, 1, 1, "x+"], [1, 1, 2, "z-", 3, 2, 0, "z+"], [0, 1, 2, "z-", 3, 0, 0, "z+"], [3, 1, 2, "z-", 4, 2, 1, "x+"], [2, 1, 4, "z-", 4, 0, 0, "z+"]]},
	{blocks = [["A", -76, -37, 16], ["A", 81, -42, -16], ["V", -44, -138, -12], ["V", 81, -149, 12], ["A", 20, -211, 0], ["P", 0, 0, 0]],
		roads = [[5, 0, 0, "x-", 0, 2, 0, "x+"], [5, 2, 0, "x+", 1, 0, 0, "x-"], [0, 2, 1, "x+", 1, 0, 1, "x-"], [0, 1, 2, "z-", 2, 0, 0, "z+"], [1, 1, 2, "z-", 3, 1, 0, "z+"], [2, 1, 1, "x+", 3, 0, 1, "x-"], [2, 1, 4, "z-", 4, 0, 1, "x-"], [3, 0, 4, "z-", 4, 2, 1, "x+"]]},
	{blocks = [["A", -1, 58, 0], ["A", -79, 14, 14], ["A", 76, 25, -14], ["A", -50, -93, -14], ["A", 27, -71, 14], ["P", 0, 0, 0]],
		roads = [[5, 1, 1, "z+", 0, 1, 2, "z-"], [5, 0, 1, "x-", 1, 2, 1, "x+"], [5, 2, 1, "x+", 2, 0, 1, "x-"], [5, 0, 0, "z-", 3, 2, 0, "z+"], [5, 2, 0, "z-", 4, 0, 0, "z+"], [0, 0, 1, "x-", 1, 1, 0, "z+"], [0, 2, 1, "x+", 2, 1, 0, "z+"], [1, 1, 2, "z-", 3, 0, 0, "z+"], [2, 1, 2, "z-", 4, 2, 0, "z+"], [3, 2, 1, "x+", 4, 0, 1, "x-"]]},
]
static var world := -1
static var blocks := []   # {kind, cols, lines, off, xf, half}
static var homes := []    # Häuser zum Vermieten, vier je Viertel: {i, land, k, q, col, x, z, h}
static var area := Rect2()
static func use(w: int) -> void:
	if w == world: return
	world = w; blocks = []; homes = []; area = Rect2(WORLDS[w].blocks[5][1], WORLDS[w].blocks[5][2], 0, 0)
	for k in 6:
		var b: Array = WORLDS[w].blocks[k]; var g: Dictionary = KIND[b[0]]; var mid: float = (g.lines[0] + g.lines[-1]) / 2; var off := k * FAR
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])), Vector3(b[1], 0, b[2])) * Transform3D(Basis.IDENTITY, Vector3(-off, 0, -mid))
		blocks.append({kind = b[0], cols = g.cols.map(func(x): return x + off), lines = g.lines, off = off, xf = xf, half = Vector2(g.cols[-1] + (9.6 if k < PARK else 2.2), absf(g.lines[0] - g.lines[-1]) / 2 + 2.2), at = Vector2(b[1], b[2]), rot = deg_to_rad(b[3])}); area = area.expand(Vector2(b[1], b[2]))
		if k == PARK: continue
		for j in 4:
			var q := -1.0 if j % 2 == 0 else 1.0; var row: int = j / 2 if b[0] == "A" else j; var col: float = g.cols[0 if q < 0 else -1] + off
			homes.append({i = homes.size(), land = k, k = k * 4 + row, q = q, col = col, x = col + q * 6.2, z = FRONT - (row + 0.5) * PITCH - 1.5, mid = FRONT - (row + 0.5) * PITCH, h = 2.6})
static func lot(i: int) -> Vector3:
	var k := i / 4; var j := i % 4; var x := k * FAR
	return Vector3(x, 0, -j * PITCH) if blocks[k].kind == "V" else Vector3(x + (7.7 if j % 2 else -7.7), 0, -(j / 2) * PITCH)
static func land(x: float) -> int: return clampi(roundi(x / FAR), 0, 5)
static func out(p: Vector3) -> Vector3: return blocks[land(p.x)].xf * p          # logisch -> Welt
static func out2(p: Vector2) -> Vector2: var q := out(Vector3(p.x, 0, p.y)); return Vector2(q.x, q.z)
static func inn(p: Vector3, k: int) -> Vector3: return blocks[k].xf.affine_inverse() * p # Welt -> logisch
static func turn(x: float) -> float: return blocks[land(x)].rot
