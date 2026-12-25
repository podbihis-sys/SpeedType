extends SceneTree
# Prüft den Hafen über zwei volle Runden: Schiffe und LKW dürfen sich nie berühren. godot --headless --path . -s res://test/harbor.gd
func _init() -> void:
	var near := INF; var gap := INF; var jump := 0.0; var last := {}; var bad := 0
	for i in 2400:
		var t := i * 0.05; var l := []
		for q in Harbor.LINES: for z in [Harbor.A, Harbor.B]: for k in 2: l.append(Harbor.sail(t + q[1] + 120, k, q[0] + z)[0])
		for a in l.size():
			for b in a: if absf(l[a].x - l[b].x) < 5.4: near = minf(near, absf(l[a].y - l[b].y) - 17)
			if last.has(a) and absf(last[a].y - l[a].y) < 50: jump = maxf(jump, last[a].distance_to(l[a]))
			last[a] = l[a]
	var c := Harbor.road(0); var n := c.get_baked_length(); var stops := [0.0, Harbor.A - Harbor.HALL, Harbor.A - Harbor.B, n - 41.5, n - 18.5, n]
	for i in 200:
		var f := i / 200.0; var p := []
		for s in 5: p.append(c.sample_baked(lerpf(stops[s - 1] if s else stops[4], stops[s] if s else n, smoothstep(0.0, 0.6, f))))
		for a in 5: for b in a: var d: Vector3 = (p[a] - p[b]).abs(); gap = minf(gap, maxf(d.x - 1.25, d.z - 3.4))
	bad = int(near < 1) + int(gap < 0.2) + int(jump > 0.4); print("Abstand Schiffe ", near, ", Abstand LKW ", gap, ", größter Schritt ", jump, " Fehler ", bad); quit(bad)
