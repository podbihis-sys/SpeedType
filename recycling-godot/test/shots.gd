extends Node
# Macht Bilder: RC_OUT=Ordner RC_WORLD=0 RC_SHOTS="name,x,z,zoom,fenster,auswahl;..." godot --path . res://test/shots.tscn
func _ready() -> void:
	var world := int(OS.get_environment("RC_WORLD")); var low := OS.has_environment("RC_NEW"); var d := {v = 3, world = world, open = 4, land = 4, coins = 4.2e7, earned = 1e9, halls = {}, auto = {}, mach = {}, homes = [1, 3, 6, 9, 2, 10, 0, 4, 7, 1, 3, 9, 5, 6, 2, 1, 10, 3, 0, 6], deco = [12, 9, 25, 14, 12, 8, 12, 13, 9, 6], trucks = 3, name = "Sam", tour = true, quest = 14, medals = [true, true, true, true, true]}
	for i in 20: d.halls[Rules.IDS[i]] = [120, 62, 55, 30, 27, 26, 12, 11, 60, 55, 30, 110, 55, 60, 30, 28, 120, 60, 12, 5][i]; d.auto[Rules.IDS[i]] = i < 14; d.mach[Rules.IDS[i]] = 3 - i % 4 if i < 12 else 0
	if OS.has_environment("RC_LAND"): d.land = int(OS.get_environment("RC_LAND"))
	if low: d = {v = 3, name = "Sam", tour = true, coins = 40}
	if not low: d.event = {week = Weekly.week(Time.get_unix_time_from_system() * 1000), pts = 130, got = 2, seen = true}; d.cups = [true, true, false, true, true]
	OS.set_environment("RC_TEST", "1"); OS.set_environment("RC_SAVE", JSON.stringify(d)); var m = load("res://game/main.tscn").instantiate(); add_child(m); await get_tree().create_timer(0.5).timeout
	if OS.has_environment("RC_FINDS"): m._event_step(); var spots: Array = m.city.find_spots(int(OS.get_environment("RC_FINDS"))); for i in range(3, spots.size()): var g := Node3D.new(); m.city.add_child(g); m.city.finds.append(g)
	if OS.has_environment("RC_FINDS"): m.find_week = -1; m._event_step(); m.find_in = 1e9; var sp: Array = m.city.find_spots(int(OS.get_environment("RC_FINDS"))); for i in sp.size(): m.city.finds[i].position = sp[i]; m.city.finds[i].visible = true
	if OS.has_environment("RC_STATS"): for q in [["ad_offer", "Investor", 9], ["ad_done", "Investor", 7], ["ad_offer", "Truhe", 4], ["ad_done", "Truhe", 4], ["buy_offer", "Geldsack", 3], ["buy_done", "Geldsack", 1], ["buy_cancel", "Geldsack", 2], ["tap", "Halle", 41], ["tap", "Ausbauen", 33], ["tap", "Karte", 6]]: for i in q[2]: m.stats.event(q[0], q[1], m.w, 4.99 if q[0].begins_with("buy") else 0.0)
	for s in OS.get_environment("RC_SHOTS").split(";"):
		var q := s.split(",")
		var t := Time.get_ticks_msec(); var n := Engine.get_frames_drawn()
		if q[4] == "shift": # Name, Level, Handgriffe
			m.shift.start(); m.shift.level = int(q[1]); m.shift._menu(); if int(q[2]): m.shift.play()
			for i in int(q[2]): m.shift.step(0.1); if i % 5 == 0: m.shift.s._robot(9)
		elif q[4] == "haul": # Name, Zustand, Zeit im Zustand, Zoom: wartet, bis ein LKW gerade das tut
			var hit = null
			for i in 9000:
				m.city.haul.step(0.05, m.w); m.city.passes.step(0.05, m.w); m.city.traffic.step(0.05); for o in m.city.haul.trucks: if o.state == q[1] and absf(o.t - float(q[2])) < 0.03: hit = o
				if hit: break
			if not hit: print(q[0], " nicht gefunden"); continue
			m.eye = Vector3(hit.c.pos.x, float(q[3]), hit.c.pos.y + 1); m._pose(1000); m.city.step(0.001, m.w, m.eye); m._write_tags(); m.set_process(false); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_environment("RC_OUT"), q[0]], 0.9); m.set_process(true); continue
		else:
			m.N.promo.visible = false; m.open("" if q[4] in ["map", "promo"] else q[4]); if q[4] == "promo": m.w.deal = {id = q[5], until = m.now() + 9e6, pos = 1}; m.promo()
			m.w.count.hall = 99.0; m.pick(q[5] if q.size() > 5 and q[4] != "promo" else ""); m.eye = Vector3(float(q[1]), float(q[3]), float(q[2])); if q[4] == "map": m.overview()
			m._pose(1000); m._write_tags(); if OS.has_environment("RC_T"): m.city.t = float(OS.get_environment("RC_T"))
		await get_tree().create_timer(1.2).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_environment("RC_OUT"), q[0]], 0.9); print(q[0], " Bilder/s ", (Engine.get_frames_drawn() - n) * 1000.0 / (Time.get_ticks_msec() - t), " Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
