extends SceneTree
# Spielt alle Abläufe durch: godot --path . --rendering-method gl_compatibility --resolution 390x844 -s res://test/play.gd
var bad := 0
var m
func ok(what: String, v: bool) -> void: print("ok   " if v else "FEHL ", what); if not v: bad += 1
func press(label: String) -> bool:
	for b in m.ui.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and b.text.replace("\n", " ").begins_with(label): b.pressed.emit(); return true
	print("     Knopf fehlt: ", label); return false
func wait(s: float) -> void: await create_timer(s).timeout
func film() -> void: m.ad_left = 0.01; await wait(0.1); ok("Werbung liefert Belohnung", press("Belohnung"))
func fresh(d: Dictionary) -> void:
	if m: m.queue_free(); await process_frame
	OS.set_environment("RC_TEST", "1"); OS.set_environment("RC_SAVE", JSON.stringify(d)); m = load("res://game/main.tscn").instantiate(); root.add_child(m); await wait(0.3); m.find_in = 1e9
func tap(p: Vector2) -> void:
	for on in [true, false]: var e := InputEventScreenTouch.new(); e.position = p; e.pressed = on; m._unhandled_input(e)
func drag(a: Vector2, b: Vector2, steps := 6) -> void:
	var e := InputEventScreenTouch.new(); e.position = a; e.pressed = true; m._unhandled_input(e)
	for i in steps: var q := InputEventScreenDrag.new(); q.relative = (b - a) / steps; q.position = a.lerp(b, (i + 1.0) / steps); m._unhandled_input(q)
	e = InputEventScreenTouch.new(); e.position = b; m._unhandled_input(e)
func _initialize() -> void:
	run()
func run() -> void:
	Lang.code = "de"; Lang.words = {}
	# Erster Start: Name, Einführung, erste Halle
	await fresh({}); ok("fragt nach dem Namen", m.naming and m.N.yes.disabled); m.N.name.text = "  Kim  "; m.N.name.text_changed.emit("Kim"); press("Los geht's"); ok("Name übernommen", m.w.name == "Kim" and m.city.sign_label.text.contains("Kim"))
	for i in m.TOUR.size(): await wait(0.05); press("Weiter" if i < m.TOUR.size() - 1 else "Spielen")
	ok("Einführung fertig", m.w.tour and m.tour < 0); await wait(1.5); tap(m.screen(m.city.spot("sort"))); ok("Halle angetippt läuft", m.w.prog.sort > 0 and m.picked == "sort"); await wait(2.0); ok("Münze verdient", m.w.coins >= 1)
	m.w.coins = 500; m._panel(); press("Ausbauen"); ok("Halle ausgebaut", m.w.halls.sort == 2); press("Automat"); ok("Automat gekauft", m.w.auto.sort); var c: float = m.w.coins; await wait(2); ok("läuft allein", m.w.coins > c)
	# Ziele: genau eine Belohnung
	m.pick(""); m.w.halls.sort = 30; m._top(); var due: float = Rules.due(m.w); c = m.w.coins; m.w.auto.sort = false; m.w.prog.sort = 0.0; m._claim(); var once: float = m.w.coins - c; m._claim(); m._claim(); ok("Zielbelohnung nur einmal", once > 0 and absf(m.w.coins - c - once) < 1 and due > 0)
	# Sortieren und Pressen: jeder Durchlauf ein sichtbarer Schritt
	m.w.auto.sort = false; m.w.prog.sort = 0.0; m.w.halls.press = 1; m.w.prog.press = 0.0; m.city.refresh(m.w); await wait(0.2); var so: Works = m.city.plots[0].plant; var pr: Works = m.city.plots[1].plant; var had: int = Works.count.sort; var good := true
	for step in range(had, had + 24):
		var inside := 0; for k in 4: inside += Works.sorted(k, step + 0.999) - Works.sorted(k, step - 0.001)
		good = good and inside == 1
		m.w.prog.sort = 0.5; await wait(0.03); m.w.prog.sort = 0.0; await wait(0.03)
	ok("Jeder Durchlauf sortiert genau ein Teil", good and Works.count.sort == had + 24); var full := true; for k in 4: full = full and so.bins[k].n == Works.sorted(k, Works.count.sort) % 9
	ok("Tonnen zeigen das Sortierte", full)
	pr.prog = 0.3; pr.step(0.01, true, false); var loose: bool = not pr.bale.visible and pr.piles.any(func(g): return g.visible) and pr.plate.position.y > 2.4; pr.prog = 0.58; pr.step(0.01, true, false); ok("Presse: aus losem Müll wird ein Ballen", loose and pr.bale.visible and pr.plate.position.y < 1.7 and pr.word.visible)
	pr.prog = 0.99; pr.step(0.01, true, false); var there: int = pr.stack.filter(func(o): return o.visible).size(); pr.prog = 0.0; pr.step(0.01, true, false); pr.prog = 0.01; pr.step(0.01, true, false); ok("Ballenstapel wächst", pr.stack.filter(func(o): return o.visible).size() == there + 1); m.w.halls.press = 0; m.w.prog.sort = 0.0; m.city.refresh(m.w)
	# Regal, Depot, Versand, Fuhrpark und Fahrräder
	var kept: Dictionary = m.w.duplicate(true); m.w.land = 4; for id in ["press", "rack", "depot", "shred", "melt", "bench", "bike", "robot", "power", "ship"]: m.w.halls[id] = 1
	m.w.deco[3] = 5; m.city.refresh(m.w); await wait(0.2); var Y := func(id): return m.city.plots[Rules.at(id)].plant
	ok("Jede Halle hat ihren eigenen Ablauf", ["shred", "melt", "bench", "bike", "robot", "power", "ship"].all(func(id): return Y.call(id) is Plant) and ["rack", "depot"].all(func(id): return Y.call(id) is Yard))
	var rg: Yard = Y.call("rack"); var full_of := func(): return rg.goods.filter(func(o): return o.visible).size()
	rg.prog = 0.05; rg.step(0.01, true, true); var before: int = full_of.call(); rg.prog = 0.4; rg.step(0.01, true, true); var carry := rg.held.visible; rg.prog = 0.95; rg.step(0.01, true, true); ok("Stapler lagert eine Kiste ins Regal ein", carry and not rg.held.visible and full_of.call() == before + 1)
	var seen_in := {}; var never := true; var paid: float = m.w.coins; for id in ["wash", "depot", "ship"]: m.w.halls[id] = 1; m.w.auto[id] = true
	m.w.halls.press = 1; m.city.refresh(m.w); var H: Haul = m.city.haul
	for i in 5000:
		H.step(0.05, m.w); m.city.passes.step(0.05, m.w); m.city.traffic.step(0.05)
		for id in m.city.passes.halls: for g in m.city.passes.halls[id].list: never = never and g.c.node.visible; if g.state == "in" and g.d > Pass.HALF + 3 and (g.units.all(func(u): return u.visible) if g.units else g.load.visible if g.load else g.mud == 0): seen_in[id] = true
		if H.done.trash and H.done.dump and H.done.unit > 3 and H.done.sold and seen_in.size() > 2: break
	ok("Waschstraße, Depot und Versand: von der Straße herein, fertig wieder hinaus", never and ["wash", "depot", "ship"].all(func(id): return seen_in.has(id)))
	ok("Kunde bezahlt die Lieferung", H.done.sold > 0 and m.w.coins > paid); ok("Vier LKW mit festen Aufgaben", Haul.ROLES.all(func(r): return H.trucks.any(func(q): return q.role == r)))
	ok("LKW holen Müll, kippen ihn aus und liefern Ware", m.city.haul.done.trash > 0 and m.city.haul.done.dump > 0 and m.city.haul.done.unit > 3)
	ok("Fahrräder im Park werden gefahren", m.city.riders.filter(func(q): return q[0].visible or q[1].out).size() >= 5)
	for k in kept: m.w[k] = kept[k]
	m.city.refresh(m.w); await wait(0.1)
	# Antippen wie mit einem echten Finger
	m.pick(""); m.home(); await wait(1.5); var mid: Vector2 = m.view() / 2; var z0: float = m.eye.z; drag(mid, mid + Vector2(0, 60)); ok("Karte verschoben, nichts gewählt (%.1f, %s)" % [z0 - m.eye.z, m.picked], m.eye.z < z0 - 1 and m.picked == ""); await wait(1.2)
	var tg: Control = m.tags.sort.b; ok("Schild der Halle da", tg.visible); tap(tg.position + tg.size / 2); ok("Schild nach dem Verschieben antippbar", m.picked == "sort"); m.pick(""); await wait(0.2)
	var roof: Vector2 = m.screen(m.city.spot("sort") + Vector3(0, 3.6, -5.2)); m.tags.sort.b.visible = false; tap(roof); ok("Dach antippbar", m.picked == "sort"); m.pick(""); await wait(0.2)
	var spot: Vector2 = m.screen(m.city.spot("sort")); drag(spot, spot + Vector2(7, 6), 9); ok("Wackliger Finger zählt als Tippen", m.picked == "sort"); m.pick("")
	m.w.coins = 1e6; m._write_tags(); ok("Grüner Pfeil bei Ausbau", m.tags.sort.u.visible and m.tags.sort.b.visible); m._top(); ok("Pfeil im Menü", m.N.halls_up.visible); m.w.coins = 0.0; m._write_tags(); m._top(); ok("Kein Pfeil ohne Münzen", not m.tags.sort.u.visible and not m.N.halls_up.visible)
	# Fortgeschritten
	var d := {v = 3, open = 0, land = 2, coins = 5e6, halls = {}, auto = {}, name = "Sam", tour = true, quest = 14}; for id in Rules.IDS: d.halls[id] = 0 if id == "ship" else 5 if Rules.at(id) < 12 else 0
	await fresh(d); var used := 0; for o in m.tags.values(): if o.b.visible: used += 1
	var over := 0; var l: Array = m.tags.values().filter(func(q): return q.b.visible); for i in l.size(): for k in i: if l[i].b.get_rect().intersects(l[k].b.get_rect()): over += 1
	ok("Schilder sichtbar, keins überlappt (%d)" % used, used > 1 and over == 0)
	for s in ["side", "world", "team", "shop"]: m.open(s); await wait(0.05); ok("Menü " + s, m.N.list.get_child_count() > 3 and m.N.list.get_combined_minimum_size().x <= m.N.scroll.size.x + 1)
	m.open("side"); press("Werbung: fertig"); await film(); press("Abholen"); c = m.w.coins; ok("Nebenaufgabe einmal", m.w.side.list[0].got and not Rules.side_claim(m.w, 0)); press("Mal 5"); await film(); ok("Mal 5 gutgeschrieben", m.w.coins > c)
	for q in m.w.side.list: q.got = true
	m.open("side"); press("Werbung: öffnen"); await film(); ok("Truhe einmal offen", m.w.side.chest and not Rules.chest_open(m.w, m.now())); press("Werbung: sofort"); await film(); ok("neue Nebenaufgaben", not m.w.side.chest)
	m.open("shop"); c = m.w.coins; ok("Keine Münzliste, kein „Werbefrei“", not m.N.list.find_children("*", "Label", true, false).any(func(o): return o.text.contains("Werbefrei") or o.text.contains("Handvoll"))); m._deal_buy(Rules.DEALS[0][0]); press("Kostenlos testen"); ok("Testkauf", m.w.coins > c and Rules.boosted(m.w, m.now())); m.open("")
	# Häuser und Miete
	m.w.homes.fill(0); m.w.coins = 1e12; var r0 := Rules.rate(m.w); m.choose("home0"); ok("Haus-Fenster mit Straßenname", m.N.pn.text == Land.home_name(0, 0)); press("Kaufen"); ok("Haus gekauft, bringt Miete", m.w.homes[0] == 1 and Rules.rate(m.w) > r0 and Rules.rents(m.w) > 0); press("Ausbauen"); ok("Haus ausgebaut", m.w.homes[0] == 2); m.pick("")
	m.w.auto = m.w.auto.duplicate(); var autos: Dictionary = m.w.auto; m.w.auto = {}; for id in Rules.IDS: m.w.auto[id] = false; m.w.prog[id] = 0.0
	m.w.coins = 0.0; await wait(1.0); ok("Miete kommt ohne Hallen", m.w.coins > 0); m.w.auto = autos; m.w.homes = [1, 1, 1, 0] + range(16).map(func(_i): return 0); var pay1 := Rules.pay(m.w, "sort"); m.w.homes[3] = 1; ok("Viertel fertig: +25 %", Rules.town(m.w, 0) and absf(Rules.pay(m.w, "sort") / pay1 - 1.25) < 1e-6)
	# Übersicht: jedes Viertel anfliegen
	m.overview(); await wait(1.0); var seen: int = range(3).filter(func(i): return m.tags["land%d" % i].b.visible).size(); m.choose("land1"); ok("Übersicht zeigt Viertel, Antippen fliegt hin (%d)" % seen, seen >= 2 and Vector2(m.eye.x, m.eye.z).distance_to(CityMap.blocks[1].at) < 3 and not m.far_out() and m.picked == "")
	# Bester Kauf mit einem Tipp
	m.w.coins = 0.0; m._quick(m.now()); ok("Bester Kauf: spart, wenn das Geld fehlt", m.N.best.text.contains("spare")); m._buy_best(); m.w.coins = 1e9; m._quick(m.now()); var b: Array = Rules.best(m.w, true); m._buy_best(); ok("Bester Kauf kauft wirklich (%s)" % [b], b and m.w.coins < 1e9 and m.picked == ""); m.home(); m.w.coins = 0.0
	# Werbestufe: nur mit Video, doppelt so viel Verdienst, offline ganz normal
	var hc: float = m.w.count.get("hall", 0.0); m.w.count.hall = 99.0; m.w.halls.sort = 9; m.w.coins = 1e12; m.choose("sort"); c = m.w.coins; pay1 = Rules.pay(m.w, "sort"); ok("Stufe 10 nur mit Werbung", m.N.build.text.contains("Werbevideo") and not m.N.many.visible); press("Stufe 10 gratis"); await film(); ok("Werbestufe gratis und doppelt", m.w.halls.sort == 10 and m.w.coins >= c and Rules.pay(m.w, "sort") > pay1 * 2)
	m.w.halls.sort = 8; m.amount = 10; m._panel(); press("Ausbauen +1"); ok("×10 hält vor der Werbestufe an", m.w.halls.sort == 9); m.amount = 1; m.net.put(false); m._panel(); press("Ausbauen +1"); ok("offline: Werbestufe normal kaufbar", m.w.halls.sort == 10); m.net.put(true); m.pick(""); m.w.halls.sort = 5; m.w.count.hall = hc
	# Vollbild-Werbung nach vielen Bauten, nie sofort hintereinander
	m.built = m.FULL_EVERY; m.last_ad = 0.0; m.w.coins = 1e12; m.choose("sort"); press("Ausbauen +1"); m.pick(""); m.w.halls.sort = 5; await wait(2.0); ok("mitten im Bauen keine Werbung", not m.N.full.visible); m._full_check(); m.pick("sort"); await wait(1.7); ok("wer weiterspielt, wird nicht unterbrochen", not m.N.full.visible and m.built > 0); m.pick(""); m._full_check(); await wait(2.4); ok("Vollbild-Werbung nach %d Bauten" % m.FULL_EVERY, m.N.full.visible and m.N.f3.disabled); m.full_left = 0.01; await wait(0.1); c = m.w.coins; press("Weiterspielen"); ok("  mit Dankeschön", not m.N.full.visible and m.w.coins > c); m.built = 99; m._full_check(); ok("  danach drei Minuten Ruhe", m.full_in < 0); m.built = 0
	# Tagesbonus und Glücksrad
	m.open("gift"); c = m.w.coins; press("Mal 3"); await film(); ok("Tagesbonus dreifach, nur einmal", m.w.coins >= c + 300 and not Rules.daily_ready(m.w, m.now()) and Rules.daily_claim(m.w, m.now()) == 0); m.open("wheel"); press("Gratis drehen"); await wait(4.2); ok("Glücksrad gedreht", m.w.wheel.n == 1 and m.N.box.visible); press("Super!")
	for k in 3: m.open("wheel"); press("Noch einmal drehen"); await film(); await wait(4.2); press("Super!")
	m.open("wheel"); ok("danach Schluss bis morgen", Rules.wheel_left(m.w, m.now()) == [0, 0] and Rules.wheel_spin(m.w, m.now()) < 0); m.open("")
	# Aktion: Fenster kommt von selbst, lässt sich schließen, endet wirklich
	m.w.deal = {id = "", until = 0.0, pos = 1}; m.w.event.seen = true; m.pop_in = -1000.0; await wait(0.15); ok("Aktion öffnet sich", m.N.promo.visible and Rules.deal_on(m.w, m.now())); m.N.promo.visible = false; m._top(); ok("Aktions-Knopf mit Restzeit", m.N.deal.visible and m.N.deal_t.text.contains("Std.")); m.w.deal.until = m.now() - 1; m._top(); ok("Aktion endet wirklich, dann Pause", not m.N.deal.visible and not Rules.deal_next(m.w, m.now()))
	m.w.homes.fill(1); m._deal_buy("rent"); press("Kostenlos testen"); ok("Vermieter-Paket baut Häuser aus", m.w.homes[0] == 2); m.net.put(false); m.promo(); ok("offline: keine Aktion", not m.N.promo.visible); press("Alles klar"); m.net.put(true); m.open("")
	m.w.land = 1; m.w.coins = 1e12; m.choose("land2"); press("Freischalten"); ok("Grundstück gekauft", m.w.land == 2 and m.picked == ""); m.choose("deco3"); press("Aufstellen"); ok("Park aufgestellt", m.w.deco[3] == 1 and m.w.land == 2); m.pick("")
	m.w.coins = 1e12; m.choose("sort"); m.amount = 10; m._panel(); press("Ausbauen +10"); ok("10 Stufen auf einmal", m.w.halls.sort == 15); m.amount = 1; m.pick("")
	m.w.coins = 1e12; m.w.auto.sort = true; m.pick("sort"); var pay0 := Rules.pay(m.w, "sort"); press("Filteranlage"); ok("Maschine verdoppelt", m.w.mach.sort == 1 and Rules.pay(m.w, "sort") == pay0 * 2 and m.city.plots[0].extras.size() == 1); m.pick("")
	m.w.coins = 1e30; m.pick("sort"); for k in 2: press(Rules.MACH[m.w.mach.sort][0]); m.w.coins = 1e30
	ok("alle drei Maschinen", m.w.mach.sort == 3); m.w.coins = 0.0; m._panel(); ok("Knöpfe danach richtig", not m.N.auto.visible and m.N.build.disabled); m.w.coins = 1e12; m.pick("")
	# Hintergrundzeit
	m.w.since = m.now() - 600000; var bg: float = Rules.offline(m.w, m.now()); c = m.w.coins; await wait(0.1); ok("Zeit im Hintergrund gutgeschrieben", bg > 0 and m.w.coins >= c + bg)
	# Sonderschicht: Level 1 gewinnen, verdoppeln, Level 2 verlieren
	m.w.trucks = 0; m.shift.start(); await wait(0.1); ok("Schicht offen, Stadt gesperrt", m.shift.on and m.blocked() and not m.N.safe.visible and not m.shift.unlocked(1) and not m.shift.open()); press("Schicht 1 starten")
	var sh = m.shift; sh.s.auto.sort = 0.4; for k in 900: sh.step(0.05)
	ok("Schicht gewonnen", sh.mode == "end" and m.w.stars[0] == 3 and m.w.shifts == 1 and sh.prize > 0); c = m.w.coins; press("Verdoppeln"); await film(); ok("Schicht verdoppelt, nur einmal", m.w.coins >= c + sh.prize and not press("Verdoppeln"))
	press("Nächste Schicht"); press("Schicht 2 starten"); for k in 900: sh.step(0.05)
	ok("Schicht verloren", sh.mode == "end" and m.w.stars[1] == 0 and m.w.shifts == 1); press("Noch einmal"); await wait(1.2); var it = sh.s.front(); var bn: String = Sort.KINDS[it.kind]
	var ev := InputEventScreenTouch.new(); ev.pressed = true; ev.position = m.screen(sh.position + sh.bins[bn].g.position + Vector3(0, 1.3, 0)); m._unhandled_input(ev); ok("Tonne angetippt", sh.s.bins[bn].count == 1 and sh.s.lives == 3)
	sh.pause(); ok("Pause", sh.mode == "pause"); press("Aufhören"); press("Zurück zur Stadt"); await wait(0.1); ok("zurück in der Stadt", not sh.on and m.N.safe.visible and not m.blocked() and sh.get_child_count() == 0)
	m.open("team"); c = m.w.coins; press("300"); ok("Sortier-Automat gekauft", m.w.robot == 1 and m.w.coins < c); m.open("")
	var alt := Rules.tidy({v = 3, open = 1, quest = 9, questFor = 9, side = {list = []}, worlds = [null, {quest = 12}]}, m.now()); ok("alter Spielstand: Ziele verschoben", alt.quest == 10 and alt.questFor == 10 and alt.worlds[1].quest == 13 and alt.shifts == 0)
	# Welt fertig
	m.w.land = 4; for id in Rules.IDS: if Rules.at(id) > 11: m.w.halls[id] = 1
	m.city.refresh(m.w); await wait(0.2)
	m.w.coins = 1e15; m.choose("ship"); press("Bauen"); m.pick(""); await wait(0.6); ok("Pokal", m.w.medals[0] and m.N.box.visible); press("Zu den Welten"); await wait(0.1); m.w.coins = 1e15; press("2 Mio."); await wait(2.0); ok("Reise in Welt 2", m.w.world == 1 and not m.traveling); ok("Pokal bleibt", m.w.medals[0]); m.travel(0); await wait(2.0); ok("Zurück in Welt 1", m.w.world == 0 and m.w.halls.ship == 1)
	# Besucher: jeder Auftrag, Belohnung nur einmal
	for q in [[0, "invest"], [2, "quiz"], [5, "fire"], [8, "clean"], [11, "chase"], [14, "grow"]]:
		m.w.jobs = q[0]; m.come(); await wait(0.05); m.meet(); ok("Besucher " + q[1], m.visit.kind == q[1] and m.N.talk.visible); c = m.w.coins
		if q[1] == "invest": press("Werbung ansehen"); await film()
		elif q[1] == "quiz": press(m.BINS[m.visit.q[1]])
		else:
			press("Ja, gern"); await wait(0.05)
			if q[1] == "grow": m.w.halls.sort += 5
			elif q[1] == "chase": for i in 5: m.hit_at = -9; m._hit()
			else: for o in (m.city.flames if q[1] == "fire" else m.city.waste): m._collect(o)
			await wait(0.15)
		ok("  Belohnung", m.w.coins > c and m.visit.get("done", false)); m.meet(); m._talk(false); ok("  danach weg", m.visit.is_empty() and m.wait > 100)
	# Ohne Internet: Spiel läuft, aber keine Werbung, Investoren, Extra-Münzen, kein Shop
	m.leave(); m.pick(""); m.open(""); m.w.jobs = 0; m.come(); m.net.put(false); await wait(0.1); ok("offline: Investor geht", m.visit.is_empty()); m.wait = 0.0; await wait(0.3); ok("offline: keiner kommt", m.visit.is_empty() and not m.N.visit.visible)
	c = m.w.coins; m.w.boost = 0.0; m._top(); ok("offline: Verdoppler gesperrt", m.N.boost.disabled and m.N.b2.text == "Offline"); var am: int = m.stats.amount("ad_offer"); m.ad("x", "x", func(): m.give(1e20)); ok("offline: keine Werbung", m.stats.amount("ad_offer") == am and m.N.bn.text == "Du bist offline"); press("Alles klar")
	m.open("shop"); ok("offline: Shop zu", m.N.list.get_child_count() == 1); m.open("side"); m.w.side.list[0].got = false; m.w.side.list[0].skip = true; m.open("side"); press("Abholen"); ok("offline: Aufgabe ohne Mal 5", m.N.yes.text == "Danke" and not m.N.no.visible); press("Danke")
	m.open(""); m.w.auto.sort = true; m.w.halls.sort = maxi(1, m.w.halls.sort); c = m.w.coins; await wait(2.5); ok("offline: Stadt verdient weiter", m.w.coins > c); m.away = 500.0; await wait(0.5); ok("offline: Rückkehr ohne Verdoppeln", m.N.box.visible and m.N.yes.text == "Danke" and not m.N.no.visible); press("Danke")
	m.open("shop"); m.net.put(true); ok("wieder online: Shop offen", m.N.list.get_child_count() > 5); m.open("")
	# Zählung für die Auswertung
	var s = m.stats; ok("Werbung gezählt", s.amount("ad_offer") >= 5 and s.amount("ad_done") == s.amount("ad_offer") and s.amount("ad_done", "Investor") == 1); ok("Kauf gezählt", s.amount("buy_done", "Starterpaket") == 1 and s.d.log.any(func(e): return e.name == "buy_done" and absf(e.value - 2.99) < 0.001))
	m._deal_buy("mega"); press("Abbrechen"); ok("Abbruch gezählt", s.amount("buy_cancel", Rules.deal("mega")[1]) == 1 and s.amount("buy_done", Rules.deal("mega")[1]) == 0); m.open("shop"); m.w.free = 0.0; m.open("shop"); press("Ansehen"); press("Abbrechen"); ok("Werbung abgebrochen", s.amount("ad_cancel", "Gratis-Münzen") == 1)
	ok("Tipps gezählt", s.amount("tap", "Ausbauen") > 0 and s.amount("tap", "Halle") > 0); ok("nichts zum Senden ohne Server", s.d.queue.is_empty()); m.open("stats"); await wait(0.1); ok("Auswertung", m.N.list.get_child_count() > 12 and m.N.list.get_combined_minimum_size().x <= m.N.scroll.size.x + 1); m.open("")
	# Wochen-Event: Punkte, Preise, Pokal, neue Woche
	m.open(""); m.pick(""); m.w.tour = true; m.w.quest = 14; m.w.cups = [false, false, false, false, false]; m.w.event = Weekly.fresh(Weekly.week(m.now())); m._event_step(); ok("Event-Knopf da", m.N.event.visible and m.N.event_t.text == "0/10" and not m.N.event_dot.visible)
	m.home(); m._pose(1000); m.find_in = 0.0; m._event_step(); m.find_in = 1e9; var fo = m.city.finds.filter(func(o): return o.visible); ok("Fundstück liegt in der Stadt", fo.size() == 1); m.eye = Vector3(fo[0].position.x, 0.8, fo[0].position.z); m._pose(1000); await wait(0.1); tap(m.screen(fo[0].global_position + Vector3(0, 0.7, 0))); ok("Fundstück bringt Punkte", not fo[0].visible and m.w.event.pts == Weekly.worth(m.w, "item"))
	var e0: int = m.w.event.pts; m.w.halls.sort = maxi(m.w.halls.sort, 30); Rules.due(m.w); m._top(); ok("Vorschau gibt keine Punkte", m.w.event.pts == e0); Rules.tally(m.w, "shift"); Rules.tally(m.w, "hall", 50); ok("Schicht zählt, Ausbauen nicht", m.w.event.pts == e0 + Weekly.worth(m.w, "shift")); m.open("event"); e0 = m.w.event.pts; press("Ansehen"); await film(); ok("Video bringt Punkte", m.w.event.pts == e0 + 20 and m.w.event.films == 1)
	m.w.event.films = 5; m.w.event.day = Rules.day(m.now()); m.open("event"); ok("höchstens fünf Videos am Tag", Weekly.film(m.w, m.now()) == 0 and m.sheet == "event" and not m.N.list.find_children("*", "Button", true, false).any(func(o): return o.text == "Ansehen"))
	m.w.event.pts = 10; m.open("event"); c = m.w.coins; press("Preis abholen"); var got1: float = m.w.coins - c; ok("Preis abgeholt", got1 >= 100 and m.w.event.got == 1); press("Verdoppeln"); await film(); ok("Preis verdoppelt", absf(m.w.coins - c - got1 * 2) < got1 * 0.6 and Weekly.claim(m.w, m.now()).is_empty() and m.w.event.got == 1)
	m.net.put(false); m.w.event.pts = 480; m.open("event"); ok("offline kein Preis", not m.N.list.find_children("*", "Button", true, false).any(func(o): return o.text.begins_with("Preis abholen") or o.text == "Ansehen")); m.net.put(true)
	var mu := Rules.mult(m.w); m.open("event"); for k in 9: m._event_claim(); m._close_box()
	ok("Pokal im Park", m.w.event.got == 10 and m.w.cups.count(true) == 1 and m.city.cups.size() == 1 and is_equal_approx(Rules.mult(m.w), mu * 1.05) and Rules.boosted(m.w, m.now()) and m.w.boost <= m.now() + Rules.BOOST_MAX * Rules.HOUR + 1)
	m.open(""); m.w.event = Weekly.fresh(Weekly.week(m.now()) - 1); m.w.event.pts = 30; c = m.w.coins; m._event_step(); ok("neue Woche: offene Preise gutgeschrieben", m.w.coins > c and m.w.event.pts == 0 and m.w.event.week == Weekly.week(m.now()) and m.N.box.visible); m._close_box()
	var back := Rules.tidy(JSON.parse_string(JSON.stringify(m.w)), m.now()); var junk := Rules.tidy({v = 3, event = {week = "x", pts = 1e99, got = 99, films = -4}, cups = [1, true]}, m.now()); ok("Event wird gespeichert, Unsinn nicht", back.event.week == m.w.event.week and back.cups == m.w.cups and junk.event.week == 0 and junk.event.films == 0 and junk.cups == [false, true, false, false, false])
	var mo := Weekly.left(m.now()); ok("Woche endet am Montag", mo > 0 and mo <= 7 * 864e5 and Weekly.week(m.now() + mo - 1000) == Weekly.week(m.now()) and Weekly.week(m.now() + mo + 1000) == Weekly.week(m.now()) + 1)
	# Sprache wechseln: alles sofort auf Englisch und wieder zurück
	m.speak("en"); await wait(0.6); var en: String = " ".join(m.ui.find_children("*", "Label", true, false).map(func(o): return o.text)); ok("Englisch", m.N.sn.text == "Automation and machines" and en.contains("Plants") and not en.contains("Hallen") and Rules.fmt(1.5e6) == "1.5 M" and Rules.fmt(1234) == "1,234" and Lang.euro("2,99 €") == "€2.99")
	m.open("shop"); ok("Shop auf Englisch", m.N.list.find_children("*", "Button", true, false).any(func(o): return o.text.begins_with("€"))); m.open(""); m.w.coins = 1e12; m.choose("sort"); var hs: int = m.w.halls.sort; press("Upgrade +1"); ok("nach dem Wechsel spielbar", m.w.halls.sort == hs + 1); m.pick(""); m.w.name = "Kim"; m.city.set_player("Kim"); ok("Schild am Park", m.city.sign_label.text == "Park of Kim"); m.speak("de"); await wait(0.5); ok("wieder Deutsch", m.N.sn.text == "Automaten und Maschinen" and m.city.sign_label.text == "Park von Kim"); m.open("")
	# Speichern und wieder laden
	var t: Dictionary = Rules.tidy(JSON.parse_string(JSON.stringify(m.w, "", true, true)), m.now()); if t.halls != m.w.halls or t.coins != m.w.coins or t.medals != m.w.medals: print("     ", t.halls == m.w.halls, t.medals == m.w.medals, " ", t.coins - m.w.coins, " ", m.w.coins)
	ok("Spielstand gleich", absf(t.coins - m.w.coins) <= m.w.coins * 1e-14 and t.medals == m.w.medals and t.worlds[1] != null and t.halls == m.w.halls)
	print("FEHLER: %d" % bad); quit(1 if bad else 0)
