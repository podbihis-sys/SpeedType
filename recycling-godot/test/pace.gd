extends SceneTree
# Wie lange dauert eine Welt? Kauft immer das, was sich am schnellsten lohnt. Zeiten bei laufendem Betrieb, ohne Werbung und Käufe
func _init():
	var w: Dictionary = Rules.tidy({v = 3}, 0.0); var t := 0.0; var seen := {}; var steps := 0
	while w.halls.h20 == 0 and steps < 60000:
		steps += 1; var r := maxf(0.6, Rules.rate(w, false)); var best := INF; var what := []
		for id in Rules.IDS:
			for kind in ["hall", "mach"]:
				var p := Rules.price(w, kind, id); if p <= 0: continue
				var now := Rules.pay(w, id); var o := w.duplicate(); o[{hall = "halls", mach = "mach"}[kind]] = (w.halls if kind == "hall" else w.mach).duplicate()
				# Hallen bis zur nächsten Verdopplung mitdenken
				var gain := 0.0; if kind == "hall": o.halls[id] += 1; gain = (Rules.pay(o, id) - now) / Rules.TIME[Rules.at(id)]
				else: gain = now / Rules.TIME[Rules.at(id)]
				var back := maxf(0, p - w.coins) / r + p / maxf(gain, 1e-9)
				if back < best: best = back; what = [kind, id, p]
		for kind in ["land", "truck"]: var p := Rules.price(w, kind); if p and p < r * 600: what = [kind, "", p]; break
		for i in 10: var p := Rules.price(w, "deco", str(i)); if p and p < r * 20: what = ["deco", str(i), p]
		var need := maxf(0, what[2] - w.coins) / r; t += need; w.coins += need * r + Rules.reward(w) * 0.0; w.coins = maxf(w.coins, what[2]); Rules.buy(w, what[0], what[1])
		if what[0] == "hall" and w.halls[what[1]] == 1 and not seen.has(what[1]): seen[what[1]] = t; print("Halle %d nach %.1f Std." % [Rules.at(what[1]) + 1, t / 3600])
		if t > 3600.0 * 24 * 60: break
	print("Schritte ", steps, " Zeit ", snappedf(t / 3600, 0.1), " Std."); quit()
