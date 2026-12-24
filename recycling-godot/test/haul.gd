extends Node
# Prüft den Fuhrpark in allen Welten: niemand berührt sich, nichts springt, jede LKW-Fahrt geht voran.
# godot --headless --path . res://test/haul.tscn
func _ready() -> void:
	seed(7); var bad := 0
	var only := OS.get_environment("RC_WORLD")
	for world in (range(5) if only == "" else [int(only)]):
		for mode in [0, 1, 2]: # alles gekauft mit fünf LKW, nur die erste Halle, alles mit einem LKW
			var few: bool = mode == 1; var one: bool = mode == 2
			var d := {v = 3, world = world, open = 4, land = 0 if few else 4, coins = 1e6, halls = {}, auto = {}, trucks = 4, name = "Sam", tour = true, deco = [3, 0, 0, 12, 0, 0, 0, 0, 0, 0]}
			for i in 20: if i < 1 or not few: d.halls[Rules.IDS[i]] = 30; d.auto[Rules.IDS[i]] = true
			var w := {halls = {}, auto = {}, prog = {}, mach = {}, deco = d.deco, trucks = 4, land = d.land, world = world}
			for id in Rules.IDS: w.halls[id] = d.halls.get(id, 0); w.auto[id] = true; w.prog[id] = 0.0; w.mach[id] = 0
			var c := City.new(); add_child(c); c.setup(world, "Sam"); if one: w.trucks = 0
			c.refresh(w); var hit := 0; var jump := 0.0; var fork := 0.0; var idle := {}; var worst := 0.0; var last := {}
			for f in (2400 if few else 6000 if one else 3600):
				for i in 20: var id: String = Rules.IDS[i]; w.prog[id] = fmod(w.prog[id] + 0.05 / Rules.TIME[i], 1.0)
				c.haul.step(0.05, w); c.traffic.step(0.05); var l := c.traffic.cars
				for a in l.size():
					if last.has(l[a]): jump = maxf(jump, last[l[a]].distance_to(l[a].p))
					last[l[a]] = l[a].p
					for b in a:
						if l[a].p.distance_to(l[b].p) > 4.2: continue
						var ends := func(o): return [-1, 0, 1].map(func(k): return o.p + Vector2(cos(o.a), -sin(o.a)) * k * (o.len / 2 - 0.45))
						var touch := false; for p in ends.call(l[a]): for q in ends.call(l[b]): if p.distance_to(q) < 0.8: touch = true
						hit += int(touch)
				for id in c.haul.lifts: var o: Lift = c.haul.lifts[id]; if last.has(o): fork = maxf(fork, last[o].distance_to(o.position));
				for id in c.haul.lifts: last[c.haul.lifts[id]] = c.haul.lifts[id].position
				for q in c.haul.trucks: var key: String = q.state + str(q.job.size()); if last.get(q) != key: last[q] = key; idle[q] = 0.0
				for q in c.haul.trucks: idle[q] += 0.05; worst = maxf(worst, idle[q])
			var o: Dictionary = c.haul.done; var fail := int(hit > 0) + int(jump > 0.7) + int(fork > 0.35) + int(worst > 130) + int(o.dump < (1 if few or one else 2)) + int(not few and (o.unit < (4 if one else 8) or o.out < (3 if one else 8))); bad += fail
			print("Welt ", world, [" voll", " nur eine Halle", " ein LKW"][mode], ": Müll geholt ", o.trash, ", gekippt ", o.dump, ", Paletten ", o.unit, ", Abfahrten ", o.out, ", Berührungen ", hit, ", größter Sprung ", snappedf(jump, 0.01), "/", snappedf(fork, 0.01), ", längste Wartezeit ", roundi(worst), " s", " FEHLER" if fail else ""); c.free()
	print("FEHLER: ", bad); get_tree().quit(bad)
