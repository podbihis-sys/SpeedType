extends Node
# Prüft den Fuhrpark in allen Welten: niemand berührt sich, nichts springt, jede LKW-Fahrt geht voran.
# godot --headless --path . res://test/haul.tscn
func _ready() -> void:
	seed(7 + int(OS.get_environment("RC_SEED"))); var bad := 0
	var only := OS.get_environment("RC_WORLD")
	for world in (range(5) if only == "" else [int(only)]):
		for mode in [0, 1, 2]: # alles gekauft mit fünf LKW, nur die erste Halle, alles mit einem LKW
			var few: bool = mode == 1; var one: bool = mode == 2
			var d := {v = 3, world = world, open = 4, land = 0 if few else 4, coins = 1e6, halls = {}, auto = {}, trucks = 4, name = "Sam", tour = true, deco = [3, 0, 0, 12, 0, 0, 0, 0, 0, 0]}
			for i in 20: if i < 1 or not few: d.halls[Rules.IDS[i]] = 30; d.auto[Rules.IDS[i]] = true
			var w := {halls = {}, auto = {}, prog = {}, mach = {}, deco = d.deco, homes = [], trucks = 4, land = d.land, world = world}
			w.homes.resize(20); w.homes.fill(1)
			for id in Rules.IDS: w.halls[id] = d.halls.get(id, 0); w.auto[id] = true; w.prog[id] = 0.0; w.mach[id] = 0
			var c := City.new(); add_child(c); c.setup(world, "Sam"); if one: w.trucks = 0
			c.refresh(w); var hit := 0; var jump := 0.0; var fork := 0.0; var idle := {}; var worst := 0.0; var slow := 0.0; var still := {}; var last := {}
			for f in (2400 if few else 6000):
				for i in 20: var id: String = Rules.IDS[i]; w.prog[id] = fmod(w.prog[id] + 0.05 / Rules.TIME[i], 1.0)
				c.haul.step(0.05, w); c.passes.step(0.05, w); c.traffic.step(0.05); var l := c.traffic.cars
				for a in l.size():
					if last.has(l[a]): jump = maxf(jump, last[l[a]].distance_to(l[a].pos))
					last[l[a]] = l[a].pos
					for b in a:
						if l[a].pos.distance_to(l[b].pos) > 4.2: continue
						var ends := func(o): return [-1, 0, 1].map(func(k): return o.pos + Vector2(cos(o.ang), -sin(o.ang)) * k * (o.len / 2 - 0.45))
						var touch := false; for p in ends.call(l[a]): for q in ends.call(l[b]): if p.distance_to(q) < 0.8: touch = true
						hit += int(touch)
						if touch and not last.has([l[a], l[b]]): last[[l[a], l[b]]] = 1; print("  Berührung ", snappedf(f * 0.05, 0.1), " ", _who(c, l[a]), " / ", _who(c, l[b]))
				for id in c.haul.lifts: var o: Lift = c.haul.lifts[id]; if last.has(o): fork = maxf(fork, last[o].distance_to(o.position));
				for id in c.haul.lifts: last[c.haul.lifts[id]] = c.haul.lifts[id].position
				for q in c.haul.trucks: var key: String = q.state + str(q.job.size()); if last.get(q) != key: last[q] = key; idle[q] = 0.0
				for o in l: still[o] = 0.0 if o.v > 0.05 or o.off else still.get(o, 0.0) + 0.05; slow = maxf(slow, still[o])
				if f % 200 == 0: for o in l: if still.get(o, 0.0) > 30: print("  Stau ", roundi(still[o]), " s ", _who(c, o), " gate ", c.passes.halls.values().any(func(h): return h.aus == o.e and o.e.gate >= 0), " shut ", o.next.shut, " s ", snappedf(o.s, 0.1), " frei ", not c.traffic.taken.has(o.e.b), " vorn ", o.next.cars.map(func(x): return snappedf(x.rear(), 0.1)), " Hof ", c.passes.halls.values().filter(func(h): return h.aus == o.e).map(func(h): return h.list.map(func(g): return [g.state, snappedf(g.d, 0.01), g.done, snappedf(g.work, 0.01)])), " Straße ", o.e.cars.map(func(x): return [snappedf(x.s, 0.01), x.off]))
				for q in c.haul.trucks: idle[q] += 0.05; worst = maxf(worst, idle[q])
				if f % 300 == 0: for q in c.haul.trucks: if idle[q] > 70: print("  Lange ", roundi(idle[q]), " ", q.role, " ", q.state, " nach ", q.to, " ", q.home, " ", q.c.p, " Schritte ", q.c.way.get(q.c.next), " Halt ", q.c.goal != null)
			if OS.get_environment("RC_WHO"): for id in c.passes.halls: print("  Halle ", id, " ", c.passes.passed.get(id, 0), " ", c.passes.halls[id].list.map(func(g): return [g.state, snappedf(g.d, 0.1), roundi(g.t), g.done, g.c.p]))
			var o: Dictionary = c.haul.done; var durch: int = c.passes.passed.values().reduce(func(a, b): return a + b, 0); var fail := int(hit > 0) + int(jump > 0.7) + int(fork > 0.35) + int(worst > 130) + int(slow > 60) + int(o.dump < (2 if few or one else 3)) + int(one and c.passes.halls.keys().any(func(id): return c.passes.passed.get(id, 0) <= c.passes.halls[id].list.size())) + int(not few and (o.unit < (16 if one else 27) or o.out < (8 if one else 13) or o.sold < (2 if one else 4) or durch < c.passes.halls.size() * 3)); bad += fail
			print("Welt ", world, [" voll", " nur eine Halle", " ein LKW"][mode], ": Müll geholt ", o.trash, ", gekippt ", o.dump, ", Paletten ", o.unit, ", Kunden ", o.sold, ", Durchfahrten ", durch, " an ", c.passes.halls.size(), " Hallen, Abfahrten ", o.out, ", Berührungen ", hit, ", größter Sprung ", snappedf(jump, 0.01), "/", snappedf(fork, 0.01), ", längster Stau ", roundi(slow), " s, längste Wartezeit ", roundi(worst), " s", " FEHLER" if fail else ""); c.free()
	print("FEHLER: ", bad); get_tree().quit(bad)
func _who(c: City, o: Traffic.Car) -> String:
	for q in c.haul.trucks: if q.c == o: return "LKW %s %s %s" % [q.role, q.state, o.p]
	for id in c.passes.halls: for g in c.passes.halls[id].list: if g.c == o: return "Gast %s %s d%.1f %s Halle %s" % [id, g.state, g.d, o.p, c.passes.halls[id].p]
	return "Auto %s len %.1f" % [o.p, o.len]
