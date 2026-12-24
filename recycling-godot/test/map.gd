extends SceneTree
# Prüft die Lage der Viertel in allen Welten: nichts überlappt, keine Kurve ist zu eng, keine Straße läuft durch ein Viertel
var bad_all := 0
func _init() -> void:
	for w in 5:
		CityMap.use(w); var bad := 0
		for k in 6:
			var b: Dictionary = CityMap.blocks[k]
			for o in k: for i in range(-12, 13): for j in range(-12, 13):
				var p: Vector2 = (b.at + (Vector2(i, j) / 12.0 * b.half).rotated(-b.rot) - CityMap.blocks[o].at).rotated(CityMap.blocks[o].rot); if absf(p.x) < CityMap.blocks[o].half.x + 2 and absf(p.y) < CityMap.blocks[o].half.y + 2: bad += 1
		if bad: bad_all += 1; print("Welt ", w, " Blöcke überlappen: ", bad)
		var t := Traffic.new(); var hit := {}
		for e in t.edges: if e.way:
			var tight := INF
			for i in range(2, e.way.size() - 2): var a: Vector2 = e.way[i] - e.way[i - 1]; var c: Vector2 = e.way[i + 1] - e.way[i]; tight = minf(tight, a.length() / maxf(absf(a.angle_to(c)), 1e-4))
			if tight < 9: bad_all += 1; print("Welt ", w, " enge Kurve ", e.a, "-", e.b, " r=", snappedf(tight, .1))
			for i in e.way.size():
				for k in 6: var b: Dictionary = CityMap.blocks[k]; var p: Vector2 = (e.way[i] - b.at).rotated(b.rot); if absf(p.x) < b.half.x + 1.5 and absf(p.y) < b.half.y + 1.5 and not (k == e.land and i < 6) and not (k == e.land2 and i > e.way.size() - 7): hit["%d-%d in %d" % [e.a, e.b, k]] = 1
				for f in t.edges: if f.way and f.a != e.a and f.b != e.b and f.a != e.b and f.b != e.a: for q in f.way: if q.distance_to(e.way[i]) < 4.5: hit["%d-%d kreuzt %d-%d" % [e.a, e.b, f.a, f.b]] = 1
		if hit: bad_all += 1; print("Welt ", w, " ", hit.keys())
		for n in t.out: if t.out[n].size() > 4: bad_all += 1; print("Welt ", w, " Knoten zu voll ", n)
	print("FEHLER: ", bad_all); quit(bad_all)
