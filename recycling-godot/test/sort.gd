extends SceneTree
func lcg(seed_: int) -> Callable: var s := [seed_]; return func(): s[0] = s[0] * 16807 % 2147483647; return s[0] / 2147483647.0
func _init():
	for run in 100:
		var i := run % 20; var mode := run / 20; var s := Sort.new(); s.setup(i, lcg(run + 11), {paper = mode}, {press = mode == 1, safety = mode == 2}, run % 6 if mode > 2 else 0); var act := lcg(run + 501); var trace := 0
		for k in 4000:
			if s.status != "play": break
			s.step(0.02)
			if act.call() < 0.03:
				var f = s.front()
				if f != null:
					var q: String = Sort.KINDS[f.kind]
					if s.bins.has(q): s.tap_bin("metal" if act.call() < 0.06 else q)
					else: s.tap_item(f.id)
			trace = (trace * 31 + s.score * 7 + s.done * 3 + s.belt.size() + s.lives) % 1000003
		print("RUN ", ",".join([s.status, s.score, s.lives, s.done, s.total, s.cash, s.stars(), s.coins(), trace, s.events.size()].map(func(v): return str(v))))
	quit()
