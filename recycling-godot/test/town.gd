extends SceneTree
# Fünf Minuten Verkehr und Parkwege: nichts berührt sich, alle bleiben auf den Wegen
func _init():
	seed(5); var t := Traffic.new(); for i in 18: t.add([2.1, 1.7, 3.2, 3.4][i % 4], 3.0 + i % 3 * 0.5)
	var hit := 0; var moved := 0.0; var g := Walkers.new(); for i in 14: g.add(1.0 + i % 2, i % 2 == 1)
	var far := 0
	for f in 9000:
		t.step(1 / 30.0); g.step(1 / 30.0)
		for a in t.cars.size():
			moved += t.cars[a].v / 30
			for b in a:
				var A := t.cars[a]; var B := t.cars[b]; if A.p.distance_to(B.p) > 4: continue
				var ends := func(c): return [-1, 0, 1].map(func(k): return c.p + Vector2(cos(c.a), -sin(c.a)) * k * (c.len / 2 - 0.45))
				for p in ends.call(A): for q in ends.call(B): if p.distance_to(q) < 0.8: hit += 1
		for w in g.list: if absf(w.p.x) > 14.5 or w.p.y < 9 or w.p.y > 43: far += 1
	print("Berührungen ", hit, ", gefahren ", roundi(moved), ", außerhalb ", far, " von ", g.list.size()); quit(1 if hit or far or moved < 3000 else 0)
