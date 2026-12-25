extends SceneTree
# Spielt nur mit dem grünen Knopf und misst, wann welches Viertel frei wird. Tippt die ersten 2 Stunden mit, danach alle 30 s
func _init():
	for wld in [int(OS.get_environment("RC_WORLD"))]:
		var w := Rules.tidy({}, 0.0); w.tour = true; w.world = wld; var t := 0.0; var out := []; var n := {}; var idle := 0.0; var last := 0.0
		while t < 3600 * 40 and not w.medals[wld]:
			var dt := 1.0 if t < 3600 else 15.0; Rules.tick(w, dt, t * 1000); t += dt
			if t < 7200 or true:
				for id in Rules.IDS: if w.halls[id] and not w.auto[id]: Rules.tap(w, id)
			if int(t) % 3: continue
			Rules.claim(w)
			for k in 6:
				var b := Rules.best(w, false); if b.is_empty() or w.coins < b[2]: break
				var l: int = w.land; if not Rules.buy(w, b[0], b[1]): break
				n[b[0]] = n.get(b[0], 0) + 1; idle = maxf(idle, t - last); last = t; if w.land > l: out.append("%d: %.1f h (Miete %d %%)" % [w.land, t / 3600, 100 * Rules.rents(w) / Rules.rate(w)]); print(out[-1])
		print("Welt ", wld, " ", out, " fertig ", snappedf(t / 3600, 0.1), " h, Käufe ", n, " Münzen ", Rules.fmt(w.coins), " Verdienst ", Rules.fmt(Rules.rate(w)), " will ", Rules.best(w, false), " ", w.halls.values(), " längste Pause min ", roundi(idle / 60), " Ziel ", w.quest)
	quit()
