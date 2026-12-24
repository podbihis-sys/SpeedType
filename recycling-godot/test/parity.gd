extends SceneTree
func _init():
	var R = load("res://game/rules.gd"); var w: Dictionary = R.tidy({v = 3}, 1.7e12); var out := []
	for s in JSON.parse_string(FileAccess.get_file_as_string("res://test/steps.json")):
		var a: String = s[0]; var now: float = s[2]; var r = 0.0; var g = s[1]
		match a:
			"tick": for q in R.tick(w, g, now): r += q[1]
			"tap": r = float(R.tap(w, g))
			"claim": r = R.due(w); R.claim(w)
			"sides": for q in R.sides(w, now): r += q.k * 100 + q.need + R.side_have(w, q)
			"side": if w.side.list.size() > g: w.side.list[g].skip = true; r = R.side_claim(w, g)
			"chest": r = R.chest_open(w, now)
			"boost": r = float(R.boost(w, now))
			"enter": r = R.enter(w, int(g), now)
			"open": r = float(R.buy(w, "world", str(int(g))))
			"gift": w.coins += g
			"deco": r = float(R.buy(w, "deco", str(int(g))))
			_: r = float(R.buy(w, a, str(g)))
		out.append([r, w.coins, w.quest, R.rate(w, false), w.world, R.fmt(w.coins)])
	print("OUT", JSON.stringify(out, "", true, true)); quit()
