extends Node3D
# Spielablauf und Bedienung: Kamera, Schilder, Menüs, Besucher, Test-Werbung und Test-Shop
const PARTY := ["#ffd02e", "#ff3f7a", "#2f86ea", "#23b567", "#ffffff"]
const GOLD := ["#ffd02e", "#ffbf1f", "#fff1b0"]
const FULL_EVERY := 12     # nach so vielen Bauten kommt eine Vollbild-Werbung
const FULL_PAUSE := 180e3  # aber höchstens alle drei Minuten
const POP_PAUSE := 25.0    # Sekunden zwischen zwei Fenstern, die von selbst aufgehen
const PLANETS := ["#5cc04c", "#19b3c9", "#e8a04a", "#8fc7ea", "#6f64d8"]
const PLACES := [Vector2(-2.6, 5.4), Vector2(0, 12.9), Vector2(2.6, 5.4), Vector2(-11, 24.3), Vector2(0, 40.9), Vector2(11, 24.3)]
const FOLK := ["Oma Erna", "Herr Yilmaz", "Lina", "Bürgermeister Kurt", "Amara", "Postbote Ben"]
const BINS := ["Gelbe Tonne", "Papiertonne", "Glascontainer", "Restmüll"]
const QUIZ := [["Joghurtbecher", 0], ["Alte Zeitung", 1], ["Leeres Marmeladenglas", 2], ["Kassenbon", 3], ["Konservendose", 0], ["Zerbrochenes Trinkglas", 3], ["Eierkarton aus Pappe", 1], ["Leere Shampooflasche", 0], ["Backpapier", 3], ["Weinflasche ohne Pfand", 2], ["Milchkarton", 0], ["Kaputte Tasse", 3], ["Versandkarton", 1]]
const TOUR := [["Hallo %s! Ich bin Mia und zeige dir kurz, was es hier alles gibt.", "", ""], ["Das ist deine erste Halle. Tippe sie an, dann läuft das Band und du verdienst Münzen.", "sort", ""], ["Mit Münzen baust du Hallen aus. Ab bestimmten Stufen sehen sie anders aus und verdienen doppelt.", "press", ""], ["Mit einem Automaten läuft eine Halle ganz von allein. Danach kannst du ihr drei Maschinen kaufen, jede verdoppelt den Verdienst.", "", "team"], ["Auch die Häuser kannst du kaufen. Die Mieter zahlen dir dann Miete, ganz von allein.", "home0", ""], ["Alle Hallen gebaut und alle Häuser vermietet? Dann verdient das ganze Viertel mehr. Unter den Wolken warten vier weitere Viertel.", "", "map"], ["Hier ist dein Park. Jedes Teil, das du verbesserst, erhöht den Verdienst.", "deco4", ""], ["Drei Nebenaufgaben warten hier. Schaffst du alle, öffnest du die Truhe.", "", "side"], ["In der Schicht sortierst du selbst und verdienst viele Münzen auf einmal.", "", "shift"], ["Später reist du in andere Welten: Hafen, Autoschrott, Weihnachtsdorf und Mond.", "", "world"], ["Dieser Knopf kennt immer den besten Kauf. Ist er grün, tippe drauf. Ist er grau, lohnt sich das Sparen.", "", "best"], ["Hier steht immer dein nächstes Ziel. Wenn es grün ist, hol dir die Belohnung. Viel Spaß!", "", "quest"]]
var w: Dictionary
var city: City
var cam := Camera3D.new()
var sfx := Sfx.new()
var stats := Stats.new()
var shift := Shift.new(self)
var net := Net.new()
var offer := [] # offenes Angebot: [ad oder buy, Bezeichnung, Preis]
var ui := Control.new()
var tag_layer := Control.new()
var notes := Control.new()
var eye := Vector3(0, 1, 0) # x, Zoom, z
var look := Vector3.ZERO
var picked := ""
var amount := 1
var sheet := ""
var away := 0.0
var traveling := false
var tags := {}
var N := {} # wichtige Knoten der Bedienung
var fingers := {}
var pinch := 0.0
const TAP := 14.0 # so weit darf der Finger beim Tippen verrutschen
var moved := 0.0
var start := Vector2.ZERO
var slow := 0.0
var saved := 0.0
var visit := {}
var wait := 40.0
var tour := -1
var naming := false
var web_name = JavaScriptBridge.get_interface("rcName") if OS.has_feature("web") else null
var web_show = JavaScriptBridge.get_interface("rcShow") if OS.has_feature("web") else null # Start-Show der Seite
var shown_frames := 0
var side_key := ""
var ad_left := -1.0
var ad_done := Callable()
var test := false
var built := 0
var last_ad := 0.0
var full_in := -1.0
var pop_in := 6.0
var full_left := -1.0
var wheel_busy := false
var rent_in := 3.0
var best := []

static func now() -> float: return Time.get_unix_time_from_system() * 1000
func _ready() -> void:
	randomize(); test = OS.has_environment("RC_TEST"); var d = null
	if FileAccess.file_exists("user://save.json"): d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	if OS.has_environment("RC_SAVE"): d = JSON.parse_string(OS.get_environment("RC_SAVE"))
	w = Rules.tidy(d, now()); away = Rules.offline(w, now()); w.coins += away; w.earned += away; if away < 1 or now() - w.since < 60000: away = 0.0
	w.since = now()
	add_child(cam); cam.fov = 46; cam.near = 4; cam.far = 1100; cam.make_current(); add_child(net); net.changed.connect(_net_changed); add_child(stats); stats.setup("" if test else "user://stats.json"); stats.event("start", "", w); add_child(sfx); sfx.on = not w.mute
	var layer := CanvasLayer.new(); add_child(layer)
	for c in [tag_layer, notes, ui]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(c)
	add_child(shift); _build_ui(); _load_city(); home()
	if test: net.fixed = true; net.put(true)
	_pose(1000)
	if not w.name: _ask_name()
	elif not w.tour: _tour(0)
func store() -> void:
	if test: return
	var f := FileAccess.open("user://save.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(w, "", true, true))
func _notification(what: int) -> void: 
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]: fingers.clear() # sonst bleibt ein Finger hängen
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and w: store(); stats.store(); shift.pause()
func _load_city() -> void:
	if city: city.queue_free()
	city = City.new(); add_child(city); city.setup(w.world, w.name); city.refresh(w); city.haul.sold.connect(_sold); city.show_cups(w.cups, Weekly.LIST); find_week = -1

# ---- Kamera ----
func view() -> Vector2: return get_viewport().get_visible_rect().size
func _clamp() -> void: var a := CityMap.area.grow(18); eye.y = clampf(eye.y, 0.45, 7.0); eye.x = clampf(eye.x, a.position.x, a.end.x + (26 if w.world == 1 else 0)); eye.z = clampf(eye.z, a.position.y, a.end.y + 14)
func _pose(dt: float) -> void:
	var d := clampf(13.6 / (tan(deg_to_rad(cam.fov) / 2) * view().aspect()), 34, 76) * eye.y; var k := 1 - exp(-dt * (22.0 if fingers else 4.5))
	look = look.lerp(Vector3(eye.x, 0, eye.z + d * 0.06), k); cam.position = cam.position.lerp(Vector3(eye.x, d * 0.78, eye.z + d * 0.68), k); if cam.position.distance_to(look) > 1: cam.look_at(look)
	city.sun.directional_shadow_max_distance = minf(d * 1.75, 210); city.env.fog_depth_begin = maxf(95, d * 1.4); city.env.fog_depth_end = maxf(260, d * 3.4)
func home(land := 0, zoom := 1.0) -> void: var p: Vector2 = CityMap.blocks[land].at; eye = Vector3(p.x, zoom, p.y + 1); _clamp() # 0 bis 4 Viertel, 5 Park
func overview() -> void: var p := CityMap.area.get_center(); var d := 13.6 / (tan(deg_to_rad(cam.fov) / 2) * view().aspect()); eye = Vector3(p.x, clampf(maxf((CityMap.area.size.x + 60) / 27, (CityMap.area.size.y + 70) / d), 3.0, 7.0), p.y - 4); _clamp()
func far_out() -> bool: return eye.y > 1.9 # Übersicht: nur noch die Viertel beschriften
func focus(id: String, zoom := 0.62) -> void: var p := city.spot(id); eye = Vector3(p.x, minf(eye.y, zoom), p.z + 1); _clamp()
func screen(p: Vector3) -> Vector2: return cam.unproject_position(p)
func ground(s: Vector2) -> Vector3: var o := cam.project_ray_origin(s); var d := cam.project_ray_normal(s); return o - d * o.y / d.y
func _unhandled_input(e: InputEvent) -> void:
	if shift.on: shift.input(e); return
	if e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
			if fingers.size() == 1: moved = 0.0; start = e.position
			else: moved = INF
		else:
			fingers.erase(e.index); if fingers.is_empty() and moved < TAP and not e.canceled: tap_at(e.position)
		pinch = 0.0
	elif e is InputEventScreenDrag and fingers.has(e.index) and not blocked():
		fingers[e.index] = e.position; moved = maxf(moved, start.distance_to(e.position))
		if fingers.size() >= 2: var l := fingers.values(); var gap: float = l[0].distance_to(l[1]); if pinch: eye.y *= pinch / maxf(gap, 1); _clamp()
		if fingers.size() >= 2: pinch = fingers.values()[0].distance_to(fingers.values()[1])
		elif moved >= TAP and moved < INF: var a := ground(e.position - e.relative); var b := ground(e.position); var top := 9 * maxf(1, eye.y); eye.x += clampf(a.x - b.x, -top, top); eye.z += clampf(a.z - b.z, -top, top); _clamp()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not blocked(): eye.y *= 0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1; _clamp()
func blocked() -> bool: return shift.on or N.promo.visible or N.full.visible or naming or traveling or N.box.visible or sheet != "" or tour >= 0
func tap_at(s: Vector2) -> void:
	if tour >= 0 and N.box.visible == false and sheet == "": sfx.fx("tap"); _tour(tour + 1); return
	if blocked(): return
	if visit.get("run", false):
		if visit.kind == "chase" and city.thief and screen(city.spot("thief") + Vector3(0, 0.6, 0)).distance_to(s) < 60: _hit(); return
		for o in (city.flames if visit.kind == "fire" else city.waste if visit.kind == "clean" else []): if o.visible and screen(o.global_position).distance_to(s) < 44: _collect(o); return
	var best := ""; var near := INF # Schilder zuerst, mit etwas Rand für dicke Finger
	for id in tags: if tags[id].b.visible: var r := Rect2(tags[id].b.position, tags[id].b.size).grow(7); var d := r.get_center().distance_to(s); if r.has_point(s) and d < near: near = d; best = id
	if not best: # Fundstück zum Wochen-Event
		for o in city.finds: if o.visible and not far_out() and screen(o.global_position + Vector3(0, 0.7, 0)).distance_to(s) < 38: _find(o); return
	choose(best if best else city.hit(cam.project_ray_origin(s), cam.project_ray_normal(s), w.land))

# ---- Schilder: überlappen nie ----
func _tag(id: String) -> Control:
	var b := Control.new(); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; var p := Kit.panel(Kit.INK, 13, Vector2(6, 5), 4, Color.WHITE); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(p); var h := Kit.row(6); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	var n := Kit.panel(Kit.GREEN, 8, Vector2(7, 2), 0); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; var nl := Kit.label("1", 15, Color.WHITE); n.add_child(nl); h.add_child(n); var v := Kit.col(2); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; var tl := Kit.label("", 14, Color.WHITE); v.add_child(tl); var br := Kit.bar(Color("#4fd67a"), 5); v.add_child(br); h.add_child(v); var u := Kit.icon("up", 18); u.visible = false; h.add_child(u); tag_layer.add_child(b); b.set_meta("id", id)
	tags[id] = {b = b, u = u, can = false, p = p, n = n, nl = nl, tl = tl, br = br, v = v, off = false, look = "", rank = 9}; return b
func _extra(id: String) -> bool: var p := Rules.price(w, "mach" if w.auto[id] else "auto", id); return p > 0 and w.coins >= p # Automat oder Maschine bezahlbar
func _write_tags() -> void:
	var tm := now(); var far := far_out()
	for i in Rules.IDS.size():
		var id: String = Rules.IDS[i]; var q: Dictionary = tags[id]; var n: int = w.halls[id]; var c := Rules.cost(i, n); var idle: bool = n and not w.auto[id] and not w.prog[id]; q.off = Rules.land_of(id) > w.land or far; var film: bool = n > 0 and net.on and Rules.film(w, id)
		_look(q, "tap" if idle else "film" if film else "hall" if n else "free", w.coins >= c or film or (n > 0 and _extra(id)), str(n) if n else "+", Lang.t("Antippen!") if idle else Rules.fmt(Rules.pay(w, id) * (2 if Rules.boosted(w, tm) else 1)) if n else "%s\n%s" % [Rules.hall_name(w, id), Rules.fmt(c)]); q.br.visible = n > 0 and not idle; q.rank = 2 if idle else 3 if n else 4 if w.coins >= c else 5
	for i in 10:
		var q: Dictionary = tags["deco%d" % i]; var n: int = w.deco[i]; var c := Rules.price(w, "deco", str(i)); _look(q, "park" if n else "free", c > 0 and w.coins >= c, str(n) if n else "+", Lang.t(Rules.DECO[i][0]) if n else "%s\n%s" % [Lang.t(Rules.DECO[i][0]), Rules.fmt(c)]); q.br.visible = false; q.rank = 3 if n else 4 if w.coins >= c else 5; q.off = far or visit.get("run", false) and visit.kind in ["clean", "chase"]
	for i in Rules.HOMES:
		var q: Dictionary = tags["home%d" % i]; var n: int = w.homes[i]; var c := Rules.price(w, "home", str(i)); var can: bool = c > 0 and w.coins >= c; q.off = far or i / 4 > w.land or not (can or eye.y < 0.85 or picked == "home%d" % i); if q.off: continue
		_look(q, "home" if n else "free", can, str(n) if n else "+", Lang.t("%s/Min.") % Rules.fmt(Rules.rent(w, i) * 60) if n else Lang.t("Haus\n%s") % Rules.fmt(c)); q.br.visible = false; q.rank = 4 if can else 6
	for i in Rules.LANDS.size():
		var q: Dictionary = tags["land%d" % i]; q.off = i > w.land + 1 or (i <= w.land and not far); if q.off: continue
		if i > w.land: _look(q, "free", w.coins >= Rules.LANDS[i], "+", "%s\n%s" % [Lang.t(Rules.TOWNS[w.world][i]), Rules.fmt(Rules.LANDS[i])]); q.rank = 1 if far else 4; continue
		var have := Rules.town_have(w, i); _look(q, "park" if have == 8 else "hall", best and _land_of(best) == i, "%d/8" % have, Lang.t(Rules.TOWNS[w.world][i])); q.rank = 1
	var v: Dictionary = tags.npc; v.off = visit.is_empty() or visit.run or not city.npc; v.rank = 1; if visit: _look(v, "npc", false, "!", visit.who)
	v = tags.thief; v.off = city.thief == null; v.rank = 1; _look(v, "npc", false, "!", Lang.t("Antippen!"))
	if picked and tags.has(picked): tags[picked].rank = 0
	_place_tags()
func _look(q: Dictionary, kind: String, can: bool, n: String, t: String) -> void:
	if q.nl.text != n: q.nl.text = n
	if q.tl.text != t: q.tl.text = t
	q.can = can; q.u.visible = can
	var k := "%s%s%s" % [kind, can, picked == q.b.get_meta("id")]; if q.look == k: return
	q.look = k; var back: Color = {tap = Color("#ffc021"), hall = Kit.INK, film = Kit.VIOLET, home = Color("#b4552d"), free = Color("#f3e6c8") if can else Color("#dccfb4"), park = Color("#14693a"), npc = Color("#ff4f86")}[kind]; var light: bool = kind in ["hall", "park", "npc", "film", "home"]
	q.p.add_theme_stylebox_override("panel", Kit.style(back, 13, 0, Vector2(6, 5), Kit.SUN if picked == q.b.get_meta("id") else Color.WHITE, 4)); q.n.add_theme_stylebox_override("panel", Kit.style(Kit.GREEN if can else Color("#2f86ea") if kind in ["hall", "park", "tap", "home", "film"] else Kit.INK if kind == "npc" else Color("#a8997a"), 8, 0, Vector2(7, 2))); q.tl.add_theme_color_override("font_color", Color.WHITE if light else Kit.INK)
func _place_tags() -> void:
	var size := view(); var used: Array[Rect2] = [Rect2(screen(city.green.to_global(Vector3(-3.2, 4.3, 10))), Vector2.ZERO).expand(screen(city.green.to_global(Vector3(3.2, 2.75, 10))))]; var up: float = N.head.get_global_rect().end.y + 6; var down: float = (N.plot if N.plot.visible else N.talk if N.talk.visible else N.dock).get_global_rect().position.y - 4
	for k in ["side", "shift", "map", "best", "deal", "wheel", "gift", "event"]: if N[k].is_visible_in_tree(): used.append(N[k].get_global_rect().grow(4))
	var list := tags.values(); list.sort_custom(func(a, b): return a.rank < b.rank)
	for q in list:
		var ok := false; var id: String = q.b.get_meta("id")
		if not q.off and not (eye.y > 1.5 and q.rank == 5) and not cam.is_position_behind(city.top(id)):
			var at := screen(city.top(id))
			for mode in ([0, 1] if id.begins_with("deco") and q.rank < 4 else [0]) + ([2, 3, 4] if q.can else []): # ganz, nur Stufe, nur der grüne Pfeil
				q.v.visible = mode == 0; q.n.visible = mode < 2; q.p.reset_size(); var s: Vector2 = q.p.get_combined_minimum_size(); var r := Rect2(at + Vector2([0, 0, 0, -30, 30][mode] - s.x / 2, -s.y), s).grow(3)
				if far_out(): # Übersicht: Schild notfalls daneben oder darunter, damit jedes Viertel beschriftet ist
					for o in [Vector2.ZERO, Vector2(-40, 0), Vector2(40, 0), Vector2(0, 46), Vector2(-50, 40), Vector2(50, 40), Vector2(-90, 10), Vector2(90, 10), Vector2(0, 80)]: var z := r; z.position += o; z.position.x = clampf(z.position.x, 4, size.x - z.size.x - 4); if z.position.y >= up and z.end.y <= down and not used.any(func(u): return u.intersects(z)): r = z; break
				if r.position.x < 0 or r.end.x > size.x or r.position.y < up or r.end.y > down or used.any(func(u): return u.intersects(r)): continue
				used.append(r); ok = true; q.p.size = s; q.b.size = s; q.b.position = r.position + Vector2(3, 3); break
		q.b.visible = ok
		if ok and q.br.visible and w.prog.has(id): q.br.value = w.prog[id]

# ---- Aufbau der Bedienung ----
func _tool(name_: String, icon: String, text: String, fn: Callable) -> Button:
	var b := Kit.button("", Kit.PAPER, func(): sfx.fx("tap"); fn.call(), 12, Kit.INK); b.custom_minimum_size = Vector2(76, 60); var v := Kit.col(0); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_bottom = -4; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v); v.add_child(Kit.icon(icon, 26, Kit.INK)); var l := Kit.label(text, 12); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var d := Kit.dot(); b.add_child(d); d.position = Vector2(64, -6); N[name_] = b; N[name_ + "_dot"] = d; return b
func _build_ui() -> void:
	for id in Rules.IDS: _tag(id)
	for i in 10: _tag("deco%d" % i)
	for i in Rules.HOMES: _tag("home%d" % i)
	for i in ["land0", "land1", "land2", "land3", "land4", "npc", "thief"]: _tag(i); tags[i].br.visible = false
	var safe := MarginContainer.new(); safe.set_anchors_preset(Control.PRESET_FULL_RECT); safe.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(safe); N.safe = safe
	var all := VBoxContainer.new(); all.mouse_filter = Control.MOUSE_FILTER_IGNORE; all.add_theme_constant_override("separation", 0); safe.add_child(all)
	# Kopf
	var head := Kit.col(6); N.head = head; all.add_child(head); var h1 := Kit.row(8); head.add_child(h1); var purse := Kit.panel(Kit.INK, 18, Vector2(10, 5), 6, Color.WHITE); purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h1.add_child(purse); var pr := Kit.row(9); purse.add_child(pr); pr.add_child(Kit.icon("coin", 36)); var pv := Kit.col(-4); pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pr.add_child(pv)
	N.cash = Kit.label("0", 25, Color.WHITE, Kit.title); N.rate = Kit.label("", 13, Color("#9df0ae")); pv.add_child(N.cash); pv.add_child(N.rate); var plus := Kit.button("+", Kit.GREEN, func(): sfx.fx("tap"); act("Plus bei Münzen"); open("shop"), 26, Color.WHITE, Kit.title); plus.custom_minimum_size = Vector2(46, 44); pr.add_child(plus)
	var snd := Kit.button("", Kit.PAPER, func(): act("Ton"); w.mute = not w.mute; sfx.on = not w.mute; N.snd.modulate.a = 0.55 if w.mute else 1.0; store(), 12, Kit.INK); snd.icon = load("res://icons/sound.svg"); snd.expand_icon = true; snd.custom_minimum_size = Vector2(50, 54); snd.modulate.a = 0.55 if w.mute else 1.0; N.snd = snd; h1.add_child(snd)
	var h2 := Kit.row(8); head.add_child(h2); N.quest = Kit.button("", Kit.PAPER, _claim, 14, Kit.INK); N.quest.size_flags_horizontal = Control.SIZE_EXPAND_FILL; N.quest.custom_minimum_size.y = 54; h2.add_child(N.quest); var qv := Kit.col(4); qv.set_anchors_preset(Control.PRESET_FULL_RECT); qv.offset_left = 12; qv.offset_right = -12; qv.offset_bottom = -4; qv.alignment = BoxContainer.ALIGNMENT_CENTER; qv.mouse_filter = Control.MOUSE_FILTER_IGNORE; N.quest.add_child(qv)
	var qh := Kit.row(4); qh.mouse_filter = Control.MOUSE_FILTER_IGNORE; qv.add_child(qh); N.qt = Kit.label("", 15); N.qt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; N.qt.clip_text = true; N.qt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; qh.add_child(N.qt); N.qn = Kit.label("", 14); qh.add_child(N.qn); N.qb = Kit.bar(Kit.GREEN, 7); qv.add_child(N.qb)
	N.boost = Kit.button("", Kit.VIOLET, func(): ad(Lang.t("Doppelter Verdienst für 2 Stunden"), "Doppelter Verdienst", func(): Rules.boost(w, now()); store(); sfx.fx("turbo"); _top())); N.boost.custom_minimum_size = Vector2(84, 54); h2.add_child(N.boost); var bv := Kit.col(-5); bv.set_anchors_preset(Control.PRESET_FULL_RECT); bv.offset_bottom = -4; bv.alignment = BoxContainer.ALIGNMENT_CENTER; bv.mouse_filter = Control.MOUSE_FILTER_IGNORE; N.boost.add_child(bv); N.b1 = Kit.label("×2", 21, Color.WHITE, Kit.title); N.b2 = Kit.label(Lang.t("Werbung"), 12, Color.WHITE); for l in [N.b1, N.b2]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bv.add_child(l)
	N.visit = Kit.button("", Color("#ff4f86"), func(): act("Besucher"); meet(), 15); N.visit.visible = false; N.visit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; head.add_child(N.visit)
	N.job = Kit.panel(Kit.INK, 16, Vector2(12, 7), 5, Color.WHITE); N.job.visible = false; head.add_child(N.job); var jv := Kit.col(4); N.job.add_child(jv); N.jt = Kit.label("", 15, Color.WHITE); jv.add_child(N.jt); N.jb = Kit.bar(Kit.SUN, 7); jv.add_child(N.jb)
	var gap := Control.new(); gap.size_flags_vertical = Control.SIZE_EXPAND_FILL; gap.mouse_filter = Control.MOUSE_FILTER_IGNORE; all.add_child(gap)
	# Knöpfe über der Leiste
	N.tools = Kit.row(8); N.tools.mouse_filter = Control.MOUSE_FILTER_IGNORE; all.add_child(N.tools); N.tools.add_child(_tool("side", "side", Lang.t("Aufgaben"), func(): act("Aufgaben"); open("side"))); N.tools.add_child(_tool("shift", "shift", Lang.t("Schicht"), func(): act("Sonderschicht"); shift.start())); var g2 := Control.new(); g2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g2.mouse_filter = Control.MOUSE_FILTER_IGNORE; N.tools.add_child(g2)
	N.best = Kit.button("", Kit.GREEN, _buy_best, 13); N.best.custom_minimum_size = Vector2(122, 60); N.best.clip_text = true; N.best.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; g2.custom_minimum_size = Vector2(122, 60); N.best.set_anchors_preset(Control.PRESET_FULL_RECT); g2.add_child(N.best)
	N.tools.add_child(_tool("map", "map", Lang.t("Karte"), func(): act("Karte"); pick(""); if far_out(): home(_near())
	else: overview()))
	var quick := Kit.col(8); quick.mouse_filter = Control.MOUSE_FILTER_IGNORE; gap.add_child(quick); quick.set_anchors_preset(Control.PRESET_TOP_RIGHT); quick.grow_horizontal = Control.GROW_DIRECTION_BEGIN; quick.offset_top = 10
	quick.add_child(_tool("deal", "sale", "", func(): act("Aktion"); promo())); quick.add_child(_tool("gift", "gift", Lang.t("Bonus"), func(): act("Tagesbonus"); open("gift"))); quick.add_child(_tool("wheel", "wheel", Lang.t("Glücksrad"), func(): act("Glücksrad"); open("wheel"))); Kit.paint(N.deal, Color("#ff4f86")); N.deal_t = N.deal.find_children("*", "Label", true, false)[0]; N.deal_t.add_theme_color_override("font_color", Color.WHITE); N.deal.find_children("*", "TextureRect", true, false)[0].modulate = Color.WHITE
	var ev := _tool("event", "cup", "", func(): act("Event"); open("event")); gap.add_child(ev); ev.set_anchors_preset(Control.PRESET_TOP_LEFT); ev.offset_top = 10; N.event_t = ev.find_children("*", "Label", true, false)[0]; N.event_t.add_theme_color_override("font_color", Color.WHITE); ev.find_children("*", "TextureRect", true, false)[0].modulate = Color.WHITE; ev.visible = false
	var sp := Control.new(); sp.custom_minimum_size.y = 8; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; all.add_child(sp)
	# Bautafel
	N.plot = Kit.panel(Kit.PAPER, 22, Vector2(16, 12), 8); all.add_child(N.plot); var v := Kit.col(8); N.plot.add_child(v); var ph := Kit.row(8); v.add_child(ph); N.pn = Kit.label("", 22, Kit.INK, Kit.title); ph.add_child(N.pn); N.pl = Kit.label("", 15, Kit.BROWN); N.pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ph.add_child(N.pl); ph.add_child(_close(func(): pick("")))
	N.pb = Kit.bar(Color("#ffb21e"), 11); v.add_child(N.pb); N.pi = Kit.wrap("", 15); v.add_child(N.pi); N.more = Kit.button("", Kit.VIOLET, func(): sfx.fx("tap"); act("Münzen fehlen"); pick(""); open("shop"), 15); v.add_child(N.more); var pb := Kit.row(8); v.add_child(pb); N.build = Kit.button("", Kit.GREEN, _buy, 18); N.build.size_flags_horizontal = Control.SIZE_EXPAND_FILL; N.build.custom_minimum_size.y = 60; pb.add_child(N.build); N.many = Kit.button("×1", Color("#f3dcae"), func(): amount = 10 if amount == 1 else 0 if amount == 10 else 1; sfx.fx("tap"); _panel(), 15, Kit.INK); N.many.custom_minimum_size.x = 58; pb.add_child(N.many); N.auto = Kit.button("", Kit.VIOLET, _buy_auto, 15); N.auto.custom_minimum_size.x = 112; pb.add_child(N.auto); N.plot.visible = false
	# Gespräch
	N.talk = Kit.panel(Kit.PAPER, 22, Vector2(16, 14), 8); all.add_child(N.talk); var tv := Kit.col(8); N.talk.add_child(tv); N.tn = Kit.label("", 22, Kit.INK, Kit.title); tv.add_child(N.tn); N.tt = Kit.wrap("", 16); tv.add_child(N.tt); N.tb = Kit.col(7); tv.add_child(N.tb); N.talk.visible = false
	var sp2 := Control.new(); sp2.custom_minimum_size.y = 8; sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE; all.add_child(sp2)
	# Leiste
	N.dock = Kit.panel(Kit.INK, 22, Vector2(4, 4), 6, Color.WHITE); all.add_child(N.dock); var dr := Kit.row(0); N.dock.add_child(dr)
	for q in [["halls", "Hallen", func(): pick(""); var k := _near(); home((k + 1) % (w.land + 1) if not far_out() and CityMap.blocks[k].at.distance_to(Vector2(eye.x, eye.z)) < 9 else k)], ["team", "Technik", func(): open("team")], ["park", "Park", func(): pick(""); home(5, 0.95)], ["world", "Welten", func(): open("world")], ["shop", "Shop", func(): open("shop")]]:
		var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 54; b.pressed.connect(func(): sfx.fx("tap"); act("Menü " + q[1]); q[2].call()); dr.add_child(b); var bx := Kit.col(1); bx.set_anchors_preset(Control.PRESET_FULL_RECT); bx.alignment = BoxContainer.ALIGNMENT_CENTER; bx.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bx); bx.add_child(Kit.icon(q[0], 25)); var l := Kit.label(Lang.t(q[1]), 12, Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bx.add_child(l); var dt := Kit.dot(); b.add_child(dt); dt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); dt.position += Vector2(12, 3); dt.size = Vector2(16, 16); N[q[0]] = b; N[q[0] + "_dot"] = dt; var up := Kit.icon("up", 19); b.add_child(up); up.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); up.position += Vector2(18, 0); up.visible = false; N[q[0] + "_up"] = up
	# Fenster
	N.sheet = _shade(); N.box = _shade(0.6); N.trip = _shade(1.0); N.promo = _shade(0.6)
	var sh := Kit.panel(Kit.PAPER, 26, Vector2(14, 14), 10); sh.set_anchors_preset(Control.PRESET_FULL_RECT); N.sheet_panel = sh; N.sheet.add_child(sh); var sv := Kit.col(8); sh.add_child(sv); var st := Kit.row(8); sv.add_child(st); N.sn = Kit.label("", 27, Kit.INK, Kit.title); N.sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL; st.add_child(N.sn); st.add_child(_close(func(): sfx.fx("tap"); open("")))
	N.scroll = ScrollContainer.new(); N.scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; N.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sv.add_child(N.scroll); N.list = Kit.col(9); N.list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; N.scroll.add_child(N.list)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); N.box.add_child(cc); var bp := Kit.panel(Kit.PAPER, 26, Vector2(20, 20), 14); bp.custom_minimum_size.x = 340; cc.add_child(bp); var bc := Kit.col(12); bp.add_child(bc); N.bn = Kit.label("", 25, Kit.INK, Kit.title); N.bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; N.bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bc.add_child(N.bn); N.bt = Kit.wrap("", 16); N.bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bc.add_child(N.bt)
	N.name = LineEdit.new(); N.name.max_length = 14; N.name.placeholder_text = Lang.t("Dein Name"); N.name.alignment = HORIZONTAL_ALIGNMENT_CENTER; N.name.add_theme_font_override("font", Kit.bold); N.name.add_theme_font_size_override("font_size", 20); N.name.add_theme_color_override("font_color", Kit.INK); N.name.add_theme_color_override("caret_color", Kit.INK); N.name.add_theme_color_override("font_placeholder_color", Color(Kit.BROWN, 0.6)); N.name.add_theme_stylebox_override("normal", Kit.style(Color.WHITE, 14, 0, Vector2(12, 10), Kit.SOFT)); N.name.add_theme_stylebox_override("focus", Kit.style(Color.WHITE, 14, 0, Vector2(12, 10), Kit.VIOLET)); bc.add_child(N.name)
	N.name.text_changed.connect(func(s): N.yes.disabled = Rules.clean_name(s) == ""); N.name.text_submitted.connect(func(_s): if not N.yes.disabled: _yes())
	N.yes = Kit.button("", Kit.RED, _yes, 19); N.yes.custom_minimum_size.y = 58; bc.add_child(N.yes); N.no = Kit.button("", Color("#f3dcae"), func(): sfx.fx("tap"); _offer("cancel"); _close_box(), 16, Kit.INK); bc.add_child(N.no)
	var tc := CenterContainer.new(); tc.set_anchors_preset(Control.PRESET_FULL_RECT); N.trip.add_child(tc); var tcv := Kit.col(8); tc.add_child(tcv); N.t1 = Kit.label(Lang.t("Reise nach"), 17, Color.WHITE); N.t2 = Kit.label("", 42, Kit.SUN, Kit.title); N.t3 = Kit.label("", 15, Color.WHITE); for l in [N.t1, N.t2, N.t3]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tcv.add_child(l)
	N.full = _shade(1.0); var fc := CenterContainer.new(); fc.set_anchors_preset(Control.PRESET_FULL_RECT); N.full.add_child(fc); var fv := Kit.col(16); fv.custom_minimum_size.x = 300; fc.add_child(fv); N.f1 = Kit.wrap(Lang.t("Werbeplatz (Test)"), 30, Kit.SUN); N.f2 = Kit.wrap(Lang.t("Hier läuft in der App eine Vollbild-Werbung. Danach gibt es ein kleines Dankeschön."), 17, Color.WHITE); N.f3 = Kit.button("", Kit.GREEN, _full_done, 18); N.f3.custom_minimum_size.y = 58; for l in [N.f1, N.f2]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; fv.add_child(l)
	fv.add_child(N.f3)
	N.ring = Panel.new(); N.ring.add_theme_stylebox_override("panel", Kit.style(Color(1, 1, 1, 0.12), 18, 0, Vector2.ZERO, Kit.SUN)); N.ring.mouse_filter = Control.MOUSE_FILTER_IGNORE; N.ring.visible = false; ui.add_child(N.ring)
	get_viewport().size_changed.connect(_fit); _fit()
func speak(c: String) -> void: # andere Sprache: Bedienung und Schilder neu aufbauen
	if c == Lang.code: return
	stats.event("tap", "Sprache " + c, w); Lang.use(c); if visit: visit.done = false; leave()
	open(""); pick(""); get_viewport().size_changed.disconnect(_fit); for l in [ui, tag_layer, notes]: for k in l.get_children(): l.remove_child(k); k.queue_free()
	tags.clear(); N.clear(); _build_ui(); _load_city(); _top(); _write_tags(); _fit_tools(); open("team")
func _close(fn: Callable) -> Button:
	var b := Kit.button("×", Kit.PAPER, fn, 26, Kit.INK); b.custom_minimum_size = Vector2(44, 44)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	return b
func _shade(a := 0.0) -> Control: var c := ColorRect.new(); c.color = Color(Kit.INK, a); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.visible = false; ui.add_child(c); return c
func _fit() -> void:
	var s := view(); var side := maxf(8, (s.x - 480) / 2); var win := Vector2(DisplayServer.window_get_size()); var safe := DisplayServer.get_display_safe_area(); var k := s.y / maxf(1, win.y); var up := 8.0; var down := 8.0
	if OS.has_feature("mobile"): up += safe.position.y * k; down += maxf(0, win.y - safe.end.y) * k
	for q in [["left", side], ["right", side], ["top", up], ["bottom", down]]: N.safe.add_theme_constant_override("margin_" + q[0], int(q[1]))
	sharp = 1.9 / maxf(1.0, win.y / maxf(1, s.y)); _quality()
	N.sheet_panel.offset_left = side - 8; N.sheet_panel.offset_right = 8 - side; N.sheet_panel.offset_top = up + 62; N.sheet_panel.offset_bottom = 26

# Bildqualität: höchstens so fein wie nötig, bei weniger als 28 Bildern pro Sekunde gröber
var sharp := 1.0
var ease_off := 0
var laps := 0.0
func _quality() -> void: get_viewport().scaling_3d_scale = clampf(minf(1, sharp) * [1.0, 0.8, 0.65, 0.5][ease_off], 0.4, 1.0); get_viewport().msaa_3d = Viewport.MSAA_4X if ease_off == 0 else Viewport.MSAA_2X if ease_off < 3 else Viewport.MSAA_DISABLED
func _watch(dt: float) -> void:
	laps += dt; if laps < 4: return
	laps = 0; if city.t > 5 and Engine.get_frames_per_second() < 28 and ease_off < 3 and not test: ease_off += 1; _quality(); city.sun.directional_shadow_max_distance *= 0.8

# ---- Hinweise ----
# Ein LKW hat Ware zum Kunden gebracht: so viel, wie alle Hallen in 12 Sekunden schaffen
func _sold(pos: Vector3) -> void:
	var n := maxf(50, floorf(Rules.rate(w, false) * 12)) * (2 if Rules.boosted(w, now()) else 1); w.coins += n; w.earned += n; Rules.tally(w, "earn", n)
	if not shift.on and not N.sheet.visible and cam.is_position_in_frustum(pos): note(Lang.t("Kunde bezahlt: +") + Rules.fmt(n), pos); city.burst(pos, GOLD, 24, 5); sfx.fx("cash")
func note(t: String, pos: Vector3, big := false) -> void:
	var l := Kit.label(t, 34 if big else 21, Kit.SUN, Kit.title); l.add_theme_constant_override("outline_size", 10 if big else 7); l.add_theme_color_override("font_outline_color", Kit.INK); notes.add_child(l); l.reset_size(); var p := screen(pos) - l.size / 2; p.x = clampf(p.x, 6, maxf(6, view().x - l.size.x - 6)); l.position = p; l.pivot_offset = l.size / 2; l.scale = Vector2.ONE * 0.3
	var q := l.create_tween(); q.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); q.parallel().tween_property(l, "position:y", p.y - 50, 1.0).set_ease(Tween.EASE_OUT); q.tween_property(l, "modulate:a", 0.0, 0.25); q.tween_callback(l.queue_free)
func here(y := 2.0) -> Vector3: return Vector3(eye.x, y, eye.z)
func give(n: float) -> void: w.coins += n; store(); sfx.fx("cash"); city.burst(here(3), GOLD, 60, 8); _top()

# ---- Auswählen, Bauen ----
func pick(id: String) -> void:
	if id and N.talk.visible: _talk(false)
	picked = id; city.select(id); N.plot.visible = id != ""; _fit_tools(); _panel(); _write_tags.call_deferred()
func _fit_tools() -> void: N.dock.visible = true; N.tools.visible = not N.talk.visible
func choose(id: String) -> void:
	if id == "npc": act("Besucher"); meet(); return
	if id == "thief": _hit(); return
	if id == "": pick(""); return
	if id.begins_with("land") and int(id.substr(4)) <= w.land: act("Viertel"); pick(""); home(int(id.substr(4))); return
	act("Halle" if Rules.at(id) >= 0 else "Parkteil" if id.begins_with("deco") else "Haus" if id.begins_with("home") else "Neues Land"); sfx.fx("start" if Rules.tap(w, id) else "tap")
	if id == picked: _write_tags(); return
	pick(id); var s := screen(city.top(id)); if eye.y > 1.25 or s.y < 170 or s.y > view().y - 380 or s.x < 50 or s.x > view().x - 50: focus(id, 0.8)
func _film() -> bool: return Rules.at(picked) >= 0 and w.halls[picked] > 0 and net.on and Rules.film(w, picked)
func _count() -> int: var k := Rules.most(Rules.at(picked), w.halls[picked], w.coins) if amount == 0 else amount; return maxi(1, Rules.room(w, picked, k)) if net.on else k
func _panel() -> void:
	if picked == "": return
	var i := Rules.at(picked); var n := 0; var price := 0.0; var act := Lang.t("Bauen"); var to := 0; var from := 0; var auto := Rules.price(w, _next(), picked) if i >= 0 else 0.0
	if i >= 0:
		n = w.halls[picked]; var k := _count() if n else 1; to = Rules.next_mile(n); from = Rules.MILES.filter(func(m): return m <= n).back() if n >= 10 else 0; N.pn.text = Rules.hall_name(w, picked); price = Rules.price(w, "hall", picked, k); act = Lang.t("Ausbauen +%d") % k if n else Lang.t("Bauen")
		var one := w.duplicate(); one.halls = w.halls.duplicate(); one.halls[picked] = maxi(1, n); N.pi.text = (Lang.t("Ab Stufe %d: doppelter Verdienst%s") % [to, Lang.t(" und neues Aussehen") if Rules.LOOKS.has(to) else ""] if to else Lang.t("Bringt %s Münzen je Durchlauf.") % Rules.fmt(Rules.pay(w, picked))) if n else Lang.t("Bringt %s Münzen alle %s Sekunden.") % [Rules.fmt(Rules.pay(one, picked)), Lang.dec(str(Rules.TIME[i]).trim_suffix(".0"))]
	elif picked.begins_with("deco"):
		var d := int(picked.substr(4)); n = w.deco[d]; for m in Rules.DECO_LOOKS: if m > n and not to: to = m
		from = 0; for m in Rules.DECO_LOOKS: if m <= n: from = m
		N.pn.text = Lang.t(Rules.DECO[d][0]); price = Rules.price(w, "deco", str(d)); act = Lang.t("Verbessern") if n else Lang.t("Aufstellen"); var p := roundi(Rules.deco_step(w) * 100); N.pi.text = Lang.t("Alles verdient +%d %%.%s") % [n * p, Lang.t(" Neues Aussehen ab Stufe %d.") % to if to else ""] if n else Lang.t("Jede Stufe: +%d %% auf den ganzen Verdienst.") % p
	elif picked.begins_with("home"):
		var h := int(picked.substr(4)); n = w.homes[h]; price = Rules.price(w, "home", str(h)); act = Lang.t("Ausbauen") if n else Lang.t("Kaufen"); N.pn.text = Land.home_name(w.world, h); for m in Homes.LOOKS: if m > n and not to: to = m
		if to == 1: to = 0
		from = 0; for m in Homes.LOOKS: if m <= n: from = m
		var one := w.duplicate(); one.homes = w.homes.duplicate(); one.homes[h] = mini(Rules.HOME_MAX, n + 1); var next := Rules.fmt(Rules.rent(one, h) * 60); var have := Rules.town_have(w, h / 4)
		N.pi.text = (Lang.t("Miete: %s pro Minute%s") % [Rules.fmt(Rules.rent(w, h) * 60), Lang.t(", danach %s.") % next if price else "."] if n else Lang.t("Bringt %s Münzen Miete pro Minute, ganz von allein.") % next) + ("" if have == 8 else Lang.t(" %s: %d von 8 fertig, dann verdient hier alles +25 %%.") % [Lang.t(Rules.TOWNS[w.world][h / 4]), have])
	else: N.pn.text = Lang.t(Rules.TOWNS[w.world][mini(4, w.land + 1)]); price = Rules.price(w, "land"); act = Lang.t("Freischalten"); N.pi.text = Lang.t("Die Wolken ziehen weg: Platz für vier Hallen und vier Häuser.")
	N.pl.text = Lang.t("Stufe %d") % n if n else ""; N.pb.visible = n > 0 and to > 0; if to: N.pb.value = float(n - from) / (to - from)
	var film := _film(); if film: N.pi.text = Lang.t("Stufe %d gibt es nur mit einem Werbevideo, dafür gratis und mit doppeltem Verdienst.") % (n + 1); price = 0.0
	Kit.paint(N.build, Kit.VIOLET if film else Kit.GREEN); N.build.text = Lang.t("Stufe %d gratis\nWerbevideo") % (n + 1) if film else "%s\n%s" % [act, Rules.fmt(price)] if price else Lang.t("Voll ausgebaut"); N.build.disabled = not film and (not price or w.coins < price); N.many.visible = i >= 0 and n > 0 and not film; N.many.text = Lang.t("Max") if amount == 0 else "×%d" % amount; N.auto.visible = auto > 0; N.auto.disabled = w.coins < auto; if auto > 0: N.auto.text = "%s\n%s" % [Lang.t("Automat") if _next() == "auto" else Lang.t(Rules.MACH[w.mach[picked]][0]), Rules.fmt(auto)]
	var lack: float = price - w.coins; N.more.visible = price > 0 and lack > 0 and lack > Rules.rate(w, false) * 60 and w.tour; N.more.text = Lang.t("Dir fehlen %s. Münzen holen") % Rules.fmt(lack)
func _got(id: String, looks: bool) -> void:
	act("Ausbauen" if Rules.at(id) >= 0 else "Park verbessern" if id.begins_with("deco") else "Haus ausbauen" if id.begins_with("home") else "Land kaufen"); built += 1; store(); sfx.fx("land" if looks else "tap"); if looks: Input.vibrate_handheld(40)
	city.refresh(w, id); var p := city.spot(id); p.y = 1.5; city.burst(p, PARTY if looks else GOLD, 70 if looks else 14, 9 if looks else 5)
	if looks and not id.begins_with("land"): note(Lang.t("Mieter ziehen ein!") if id.begins_with("home") and w.homes[int(id.substr(4))] == 1 else Lang.t("Neues Aussehen!") if not id in w.halls or w.halls[id] > 1 else Lang.t("Gebaut!"), city.top(id), true)
	_panel(); _write_tags(); _top()
func _buy() -> void:
	var id := picked
	if _film(): _film_buy(id); return
	if Rules.at(id) >= 0:
		var n: int = w.halls[id]; var m := Rules.next_mile(n); if not Rules.buy(w, "hall", id, _count() if n else 1): return
		var looks := Rules.look(w.halls[id]) > Rules.look(n); if not looks and m and w.halls[id] >= m: note(Lang.t("Verdienst ×2!"), city.top(id), true)
		_got(id, looks)
	elif id.begins_with("deco"):
		var i := id.substr(4); var a := Rules.deco_look(w.deco[int(i)])
		if Rules.buy(w, "deco", i): _got(id, Rules.deco_look(w.deco[int(i)]) > a)
	elif id.begins_with("home"):
		var i := int(id.substr(4)); var a := Homes.look(w.homes[i]); if Rules.buy(w, "home", str(i)): _got(id, Homes.look(w.homes[i]) > a)
	elif Rules.buy(w, "land"): _got(id, true); pick(""); home(w.land, 1.15); note(Lang.t("%s ist frei!") % Lang.t(Rules.TOWNS[w.world][w.land]), here(), true)
func _film_buy(id: String) -> void:
	var n: int = w.halls[id] + 1; ad(Lang.t("Stufe %d für %s, gratis und mit doppeltem Verdienst") % [n, Rules.hall_name(w, id)], "Werbestufe", func():
		if w.halls[id] + 1 != n: return
		var looks := Rules.look(n) > Rules.look(n - 1); Rules.film_buy(w, id); _got(id, looks); if not looks: note(Lang.t("Verdienst ×2!"), city.top(id), true))
func _near() -> int: # Viertel, das gerade in der Mitte ist
	var k := 0; for i in w.land + 1: if CityMap.blocks[i].at.distance_to(Vector2(eye.x, eye.z)) < CityMap.blocks[k].at.distance_to(Vector2(eye.x, eye.z)): k = i
	return k
func _land_of(q: Array) -> int: return w.land + 1 if q[0] == "land" else int(q[1]) / 4 if q[0] == "home" else -1 if q[0] in ["deco", "truck"] else Rules.land_of(q[1])
func _buy_best() -> void: # der grüne Knopf: das lohnt sich gerade am meisten
	best = Rules.best(w, net.on); if best.is_empty(): return
	act("Bester Kauf"); var type: String = best[0]; var id: String = best[1]
	if w.coins < best[2]: note(Lang.t("Noch %s sparen") % Rules.fmt(best[2] - w.coins), here()); return
	if type == "truck": Rules.buy(w, "truck"); act("LKW kaufen"); store(); city.refresh(w); sfx.fx("land"); note(Lang.t("Neuer LKW! Alles bringt mehr"), here(), true); _top(); _write_tags(); return
	if type == "land": pick("land%d" % (w.land + 1)); _buy(); return
	var tag := type + id if type in ["home", "deco"] else id; var p := city.spot(tag); var s := screen(p); if far_out() or s.x < 40 or s.x > view().x - 40 or s.y < 170 or s.y > view().y - 260: focus(tag, 0.9)
	pick(""); if type == "hall" and net.on and w.halls[id] > 0 and Rules.film(w, id): _film_buy(id); return
	picked = tag; var was := amount; amount = 1
	if type in ["auto", "mach"]: _buy_auto()
	else: _buy()
	amount = was; pick("")
func _next() -> String: return "mach" if picked and w.auto.get(picked, false) else "auto" # erst der Automat, dann die Maschinen
func _buy_auto() -> void:
	var what := _next(); if not Rules.buy(w, what, picked): return
	act("Automat kaufen" if what == "auto" else "Maschine kaufen"); built += 1; store(); city.refresh(w, picked); _panel(); _write_tags(); _top(); sfx.fx("land"); note(Lang.t("Läuft jetzt allein!") if what == "auto" else Lang.t("Verdienst ×2!"), city.top(picked), true)

# ---- Kopfzeile ----
func _can(l: Array, type: String) -> bool: return l.any(func(id): var p := Rules.price(w, type, id); return p > 0 and p <= w.coins)
static func left(ms: float) -> String: var m := ceili(ms / 60000); return Lang.t("%d Std. %d Min.") % [m / 60, m % 60] if m >= 60 else Lang.t("%d Min.") % m
func _top() -> void:
	var tm := now(); var on := Rules.boosted(w, tm); var q := Rules.quest(w); var have := mini(q[3], Rules.have(w, q)); var done: bool = have >= q[3]; var r := Rules.rate(w) * (2 if on else 1)
	N.cash.text = Rules.fmt(w.coins); N.rate.text = Lang.t("%s pro Sekunde") % (Rules.fmt(r) if r >= 10 or r == 0 else Lang.dec("%.1f" % r)); Kit.paint(N.quest, Color("#58d06f") if done else Kit.PAPER, Kit.INK); N.qt.text = Lang.t("Hol dir %s Münzen!") % Rules.fmt(Rules.due(w)) if done else Rules.quest_text(w, q); N.qn.text = "%d/%d" % [have, q[3]] if q[3] > 1 and not done else ""; N.qb.value = float(have) / q[3]
	N.b2.text = left(w.boost - tm).replace(" Std. ", " h ").replace(" Min.", " min") if on else Lang.t("Offline") if net.known and not net.on else Lang.t("Werbung"); Kit.paint(N.boost, Color("#c98500") if on else Kit.VIOLET); N.boost.disabled = not net.on or not Rules.can_boost(w, tm); for l in [N.b1, N.b2]: l.add_theme_color_override("font_color", Kit.BROWN if N.boost.disabled and not on else Color.WHITE)
	N.shift_dot.visible = w.shifts == 0 and w.quest >= 7; N.side_dot.visible = Rules.chest_ready(w) or Rules.sides(w, tm).any(func(s): return not s.got and Rules.side_have(w, s) >= s.need); var p := Rules.price(w, "world", str(w.open + 1)) if w.open < 4 else 0.0; N.world_dot.visible = p > 0 and p <= w.coins; N.team_up.visible = Rules.IDS.any(func(id): return w.halls[id] > 0 and _extra(id)); N.halls_up.visible = _can(Rules.IDS, "hall") or _can(range(Rules.HOMES).map(str), "home"); _quick(tm); N.park_up.visible = _can(range(10).map(str), "deco")
func _claim() -> void:
	act("Ziel"); var r := Rules.claim(w); if r: store(); sfx.fx("cash"); city.burst(here(3), GOLD, 50, 8); note("+" + Rules.fmt(r), here(), true); _top(); return
	sfx.fx("tap"); var go: String = Rules.quest(w)[0]
	if go == "shift": shift.start(); return
	if go in ["team", "world"]: open(go); return
	var id := "land%d" % (w.land + 1) if go == "land" else go; focus(id); pick(id)

# ---- Menüs ----
func _row(c: String, t: String, info: String, act, fn: Callable, off := "") -> void:
	var p := Kit.panel(Color("#fffdf6"), 16, Vector2(11, 9), 2); N.list.add_child(p); var h := Kit.row(11); p.add_child(h); var i := Panel.new(); i.custom_minimum_size = Vector2(32, 32); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; i.add_theme_stylebox_override("panel", Kit.style(Color(c), 10, 4)); h.add_child(i); var v := Kit.col(-1); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(Kit.wrap(t, 16)); if info: v.add_child(Kit.wrap(info, 13, Kit.BROWN))
	var b := Kit.button(off if act == null else Rules.fmt(act) if act is float else act, Kit.GREEN, fn, 14); b.disabled = act == null or (act is float and w.coins < act); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.x = 92; b.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(b); p.mouse_filter = Control.MOUSE_FILTER_PASS
func _fact(t: String, info: String, n) -> void:
	var p := Kit.panel(Color("#fffdf6"), 14, Vector2(12, 7), 1); p.mouse_filter = Control.MOUSE_FILTER_PASS; N.list.add_child(p); var h := Kit.row(10); p.add_child(h); var v := Kit.col(-1); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Kit.wrap(t, 15)); if info: v.add_child(Kit.wrap(info, 13, Kit.BROWN))
	var l := Kit.label(str(n), 19, Kit.INK, Kit.title); h.add_child(l)
func _head(t: String) -> void: N.list.add_child(Kit.label(t, 19, Kit.INK, Kit.title))
func _hint(t: String) -> void: var p := Kit.panel(Color("#dff1ff"), 14, Vector2(12, 9), 0); p.add_child(Kit.wrap(t, 14)); p.mouse_filter = Control.MOUSE_FILTER_PASS; N.list.add_child(p)
func _gear(cost: float, fn: Callable) -> void:
	if w.coins < cost: return
	w.coins -= cost; fn.call(); act("Schicht ausbauen"); store(); sfx.fx("land"); open("team"); _top()
func _spend(type: String, id := "") -> void: if Rules.buy(w, type, id): act({auto = Lang.t("Automat kaufen"), mach = Lang.t("Maschine kaufen"), truck = Lang.t("LKW kaufen"), night = Lang.t("Nachtschicht kaufen")}[type]); store(); sfx.fx("land"); city.refresh(w); open(sheet); _top()
func open(name_: String) -> void:
	if name_: pick(""); if N.talk.visible: _talk(false)
	var fresh := name_ != sheet; sheet = name_; N.sheet.visible = name_ != ""; for c in N.list.get_children(): N.list.remove_child(c); c.queue_free()
	if fresh: N.scroll.scroll_vertical = 0
	N.sn.text = {side = Lang.t("Nebenaufgaben"), world = Lang.t("Welten"), team = Lang.t("Automaten und Maschinen"), shop = Lang.t("Shop"), gift = Lang.t("Tagesbonus"), wheel = Lang.t("Glücksrad"), stats = Lang.t("Auswertung"), event = Lang.t(Weekly.theme(w)[0])}.get(name_, "")
	match name_:
		"side":
			var list := Rules.sides(w, now()); side_key = _side_key(); _hint(Lang.t("Schaffe alle drei, dann öffnest du die Truhe. Mit Werbung geht es schneller, ohne geht es auch.") if net.on else Lang.t("Du bist offline. Truhe und Werbung gibt es wieder, sobald du Internet hast."))
			for i in list.size(): var q: Dictionary = list[i]; var h := Rules.side_have(w, q); var ready: bool = h >= q.need; var film: bool = Rules.SIDE[q.k][0] == "ad"; _row("#b9ad93" if q.got else "#1b9e45" if ready else "#ff8f1c", Rules.side_text(q), Lang.t("%s von %s · Belohnung %s") % [Rules.fmt(h), Rules.fmt(q.need), Rules.fmt(Rules.side_pay(w))], null if q.got or not (ready or net.on) else Lang.t("Abholen") if ready else Lang.t("Ansehen") if film else Lang.t("Werbung:\nfertig"), _side.bind(i), Lang.t("Erledigt") if q.got else Lang.t("Offline"))
			_head(Lang.t("Truhe")); _row("#ffc21a", Rules.fmt(Rules.chest_pay(w)) + Lang.t(" Münzen"), Lang.t("Schon geöffnet") if w.side.chest else Lang.t("%d von 3 Aufgaben geschafft") % list.filter(func(q): return q.got).size(), Lang.t("Werbung:\nöffnen") if Rules.chest_ready(w) and net.on else null, func(): ad(Lang.t("die Truhe mit %s Münzen") % Rules.fmt(Rules.chest_pay(w)), "Truhe", func(): if Rules.chest_open(w, now()): store(); sfx.fx("won"); city.burst(here(3), PARTY, 90, 9)
			; _top(); open("side")), Lang.t("Leer") if w.side.chest else Lang.t("Offline") if Rules.chest_ready(w) else Lang.t("Zu"))
			if w.side.chest: _row("#2f86ea", Lang.t("Neue Aufgaben"), Lang.t("Kommen von selbst in ") + left(maxf(0, w.side.next - now())), Lang.t("Werbung:\nsofort") if net.on else null, func(): ad(Lang.t("drei neue Nebenaufgaben"), "Neue Aufgaben", func(): if w.side.chest: w.side.next = 1.0
			; Rules.sides(w, now()); store(); _top(); open("side")), Lang.t("Offline"))
		"world":
			_hint(Lang.t("Jede Welt hat eigene Münzen und Hallen. Automaten verdienen auch dort weiter, wo du gerade nicht bist."))
			for i in 5: var q: Dictionary = Rules.WORLDS[i]; var o = w if i == w.world else w.worlds[i]; var n := Rules.IDS.filter(func(id): return o.halls[id] > 0).size() if o else 1; _row(PLANETS[i], Lang.t(q.name) + (Lang.t("  ·  Pokal") if w.medals[i] else ""), Lang.t("%d von 20 Hallen. %s") % [n, Lang.t(q.perk)] if i <= w.open else Lang.t(q.perk), null if i == w.world else Lang.t("Hinreisen") if i <= w.open else q.cost if i == w.open + 1 else null, func(): if i <= w.open or Rules.buy(w, "world", str(i)): travel(i)
			, Lang.t("Du bist hier") if i == w.world else Lang.t("Noch zu"))
			_hint(Lang.t("Welt geschafft? Wer alle 20 Hallen baut, bekommt einen Pokal: +50 % Verdienst in allen Welten. Danach geht der Ausbau endlos weiter."))
		"team":
			var hand := Rules.IDS.filter(func(id): return w.halls[id] and not w.auto[id]); var full := Rules.IDS.filter(func(id): return w.mach[id] == 3).size()
			_head(Lang.t("Automaten: Halle läuft allein")); for id in hand: _row("#a35bff", Rules.hall_name(w, id), Lang.t("Muss angetippt werden"), Rules.price(w, "auto", id), _spend.bind("auto", id))
			if hand.is_empty(): _hint(Lang.t("Alle gebauten Hallen laufen allein."))
			_head(Lang.t("Maschinen: Halle verdient doppelt")); for id in Rules.IDS: if w.auto[id] and w.mach[id] < 3: _row("#19b3c9", Lang.t("%s für %s") % [Lang.t(Rules.MACH[w.mach[id]][0]), Rules.hall_name(w, id)], Lang.t("%d von 3 Maschinen") % w.mach[id], Rules.price(w, "mach", id), _spend.bind("mach", id))
			if full: _hint(Lang.t("%d Hallen haben schon alle drei Maschinen.") % full if full > 1 else Lang.t("Eine Halle hat schon alle drei Maschinen."))
			var tp := Rules.price(w, "truck"); _head(Lang.t("Betrieb")); _row("#ff8f1c", Lang.t("%d von 4 Zusatz-LKW") % w.trucks, Lang.t("Jeder weitere: +%d %% Verdienst") % (50 if w.world == 1 else 25), tp if tp else null, _spend.bind("truck"), Lang.t("Voll")); _row("#1c4fa8", Lang.t("Nachtschicht"), Lang.t("24 statt 6 Stunden Verdienst ohne dich") if w.world == 4 else Lang.t("8 statt 2 Stunden Verdienst ohne dich"), null if w.night else Rules.NIGHT, _spend.bind("night"), Lang.t("Läuft"))
			_head(Lang.t("Sonderschicht")); _row("#23b567", Lang.t("Sortier-Automat") + (Lang.t(", Stufe %d") % w.robot if w.robot else ""), Lang.t("Sortiert den Müll in der Schicht selbst"), Sort.ROBOT_PRICE[w.robot] if w.robot < 5 else null, func(): _gear(Sort.ROBOT_PRICE[w.robot], func(): w.robot += 1; w.autoOn = true), Lang.t("Voll"))
			for q in Sort.HELP: _row("#ff4f86", q[1], Lang.t(q[2]), null if w.managers[q[0]] else q[3], func(): _gear(q[3], func(): w.managers[q[0]] = true), Lang.t("Dabei"))
			for i in 4: var k: String = Sort.MATS[i]; var u: int = w.up[k]; _row(Shift.COLORS[i], Lang.t("Tonne ") + Lang.t(Sort.NAMES[i]), Lang.t("+%d Plätze") % u if u > 1 else Lang.t("+1 Platz") if u else Lang.t("Jede Stufe: ein Platz mehr"), Sort.PRICES[u] if u < 3 else null, func(): _gear(Sort.PRICES[u], func(): w.up[k] += 1), Lang.t("Voll"))
			_head(Lang.t("Sprache")); for q in Lang.ALL: _row("#2f86ea", q[1], Lang.t("Aktiv") if q[0] == Lang.code else "", null if q[0] == Lang.code else Lang.t("Wählen"), speak.bind(q[0]), "✓")
			_head(Lang.t("Hilfe")); _row("#ff4f86", Lang.t("Dein Name"), w.name, Lang.t("Ändern"), func(): open(""); _ask_name()); _row("#1f9fd8", Lang.t("Einführung"), Lang.t("Zeigt dir noch einmal alles"), Lang.t("Starten"), func(): open(""); _tour(0))
			if Stats.online(): _row("#6fae3f", Lang.t("Nutzungsdaten"), Lang.t("Werden ohne Namen gesendet") if stats.d.ok == 1 else Lang.t("Werden nicht gesendet"), Lang.t("Ausschalten") if stats.d.ok == 1 else Lang.t("Einschalten"), func(): stats.allow(stats.d.ok != 1); open("team"))
			_row("#5b6b7b", Lang.t("Auswertung"), Lang.t("Nur in der Testversion: was auf diesem Gerät genutzt wird"), Lang.t("Öffnen"), func(): open("stats"))
		"stats":
			var ads := stats.amount("ad_done"); var buys := stats.amount("buy_done"); _hint(Lang.t("Zählung auf diesem Gerät seit %d Spielminuten. Käufe und Werbung sind hier nur Tests.") % int(stats.d.minutes))
			_head(Lang.t("Werbung: %d von %d zu Ende geschaut") % [ads, stats.amount("ad_offer")]); for q in stats.top("ad_offer"): _fact(Lang.t(q[0]), Lang.t("%d geschaut, %d abgebrochen") % [stats.amount("ad_done", q[0]), stats.amount("ad_cancel", q[0])], q[1])
			_head(Lang.t("Käufe: %d von %d abgeschlossen") % [buys, stats.amount("buy_offer")]); for q in stats.top("buy_offer"): _fact(Lang.t(q[0]), Lang.t("%d gekauft, %d abgebrochen") % [stats.amount("buy_done", q[0]), stats.amount("buy_cancel", q[0])], q[1])
			_head(Lang.t("Wann zuletzt")); var last: Array = stats.d.log.filter(func(e): return e.name in ["ad_done", "buy_done"]); last.reverse(); if last.is_empty(): _hint(Lang.t("Noch kein Kauf und keine Werbung."))
			for e in last.slice(0, 8): var c := Time.get_datetime_dict_from_unix_time(int(e.at) + Time.get_time_zone_from_system().bias * 60); _fact(Lang.t(e.detail), Lang.t("%02d.%02d. um %02d:%02d Uhr, nach %d Spielminuten") % [c.day, c.month, c.hour, c.minute, int(e.minute)], Lang.t("Werbung") if e.name == "ad_done" else Lang.euro(("%.2f €" % e.value).replace(".", ",")))
			_head(Lang.t("Am meisten getippt")); for q in stats.top("tap").slice(0, 15): _fact(Lang.t(q[0]), "", q[1])
			_row("#e9442c", Lang.t("Zählung löschen"), Lang.t("Beginnt wieder bei null"), Lang.t("Löschen"), func(): stats.clear(); open("stats"))
		"shop" when not net.on: _hint(Lang.t("Du bist offline. Der Shop und Gratis-Münzen öffnen wieder, sobald du Internet hast. Dein Betrieb läuft ganz normal weiter."))
		"shop":
			var tm := now(); var hold: float = w.free + Rules.HOUR / 2 - tm; var free := maxf(100, Rules.rate(w) * 600); _hint(Lang.t("Testbetrieb: Käufe sind hier kostenlos, es wird nichts abgebucht."))
			if Rules.deal_on(w, tm): _head(Lang.t("Aktion, noch ") + left(w.deal.until - tm)); _deal_row(w.deal.id)
			_head(Lang.t("Heute im Angebot")); for id in Rules.deals_today(w, tm): _deal_row(id)
			_head(Lang.t("Gratis")); var turns := Rules.wheel_left(w, tm); _row("#23b567", Rules.fmt(free) + Lang.t(" Münzen"), Lang.t("Für ein kurzes Werbevideo"), null if hold > 0 else Lang.t("Ansehen"), func(): ad(Rules.fmt(free) + Lang.t(" Münzen gratis"), "Gratis-Münzen", func(): w.free = now(); give(free); open("shop")), left(hold))
			_row("#7a3df0", Lang.t("Glücksrad"), Lang.t("Jeden Tag einmal gratis drehen"), Lang.t("Drehen") if turns[0] + turns[1] else null, open.bind("wheel"), Lang.t("Morgen")); _row("#ffc21a", Lang.t("Tagesbonus"), Lang.t("Jeden Tag mehr, bis Tag 7"), Lang.t("Abholen") if Rules.daily_ready(w, tm) else null, open.bind("gift"), Lang.t("Morgen"))
		"event": _event_sheet()
		"gift" when not net.on: _hint(Lang.t("Du bist offline. Den Tagesbonus gibt es wieder, sobald du Internet hast."))
		"gift":
			var ready := Rules.daily_ready(w, now()); _hint(Lang.t("Jeden Tag ein Geschenk. Verpasst du einen Tag, geht es trotzdem dort weiter, wo du warst.")); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 9); g.add_theme_constant_override("v_separation", 9); N.list.add_child(g)
			for i in 7: var is_now: bool = i == w.daily.n and ready; var got: bool = i < w.daily.n or (not ready and w.daily.n == 0 and w.daily.day > 0); var p := Kit.panel(Color("#ffe9a8") if is_now else Color("#d7efd2") if got else Color("#fffdf6"), 16, Vector2(12, 9), 2); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(p); var v := Kit.col(0); p.add_child(v); v.add_child(Kit.label(Lang.t("Tag %d%s") % [i + 1, Lang.t(" (heute)") if is_now else Lang.t(", abgeholt") if got else ""], 13, Kit.BROWN)); v.add_child(Kit.label(Rules.fmt(Rules.daily_pay(w, i)), 21, Kit.INK, Kit.title))
			if ready: var n := Rules.daily_pay(w, w.daily.n); var one := Kit.button(Lang.t("Abholen: %s") % Rules.fmt(n), Kit.GREEN, _gift.bind(1), 18); var more := Kit.button(Lang.t("Mal 3 (Werbung): %s") % Rules.fmt(n * 3), Kit.VIOLET, _gift.bind(3), 18); for q in [more, one]: q.custom_minimum_size.y = 58; N.list.add_child(q)
			else: _hint(Lang.t("Morgen wartet Tag %d auf dich.") % (int(w.daily.n) + 1))
		"wheel" when not net.on: _hint(Lang.t("Du bist offline. Das Glücksrad dreht sich wieder, sobald du Internet hast."))
		"wheel":
			var turns := Rules.wheel_left(w, now()); var wh := Wheel.new(); wh.texts = range(8).map(func(k): return Rules.wheel_text(w, k)); N.wheel_c = wh; N.list.add_child(wh); wheel_busy = false
			if turns[0]: var q := Kit.button(Lang.t("Gratis drehen"), Kit.GREEN, _spin.bind(false), 19); q.custom_minimum_size.y = 60; N.list.add_child(q)
			elif turns[1]: var q := Kit.button(Lang.t("Noch einmal drehen (Werbung)"), Kit.VIOLET, func(): if not wheel_busy: ad(Lang.t("eine Drehung am Glücksrad"), "Glücksrad", _spin.bind(true)), 18); q.custom_minimum_size.y = 60; N.list.add_child(q)
			else: _hint(Lang.t("Für heute ist Schluss. Morgen drehst du wieder gratis."))
			_hint(Lang.t("Alle acht Felder sind gleich groß und gleich wahrscheinlich (je 12,5 %%). Heute noch %d Drehungen, davon %d gratis.") % [turns[0] + turns[1], turns[0]])
func _deal_row(id: String) -> void: var q := Rules.deal(id); _row("#ff4f86", Lang.t(q[1]), " · ".join(Rules.deal_text(w, id)), Lang.euro(q[2]), _deal_buy.bind(id))
func _deal_buy(id: String) -> void:
	var q := Rules.deal(id); _test_buy(q[1], q[2], func():
		if not Rules.deal_fits(w, id): return
		N.promo.visible = false; var land: int = w.land; Rules.deal_give(w, id, now()); store(); city.refresh(w); sfx.fx("won"); city.burst(here(3), PARTY, 90, 9); _top(); _write_tags(); if w.land > land: home(w.land))
func _gift(k: int) -> void:
	var take := func(): var n := Rules.daily_claim(w, now()); if n: w.coins += n * (k - 1); store(); sfx.fx("won"); city.burst(here(3), GOLD, 80, 9); open(""); note("+" + Rules.fmt(n * k), here(), true); _top()
	if k == 1: act("Tagesbonus abholen"); take.call()
	else: ad(Rules.fmt(Rules.daily_pay(w, w.daily.n) * 3) + Lang.t(" Münzen Tagesbonus"), "Tagesbonus mal 3", take)
# ---- Wochen-Event ----
var find_week := -1
var find_in := 6.0
func _days(ms: float) -> String: return Lang.t("%d Tage") % ceili(ms / 864e5) if ms > 1728e5 else left(ms)
func _event_sheet() -> void:
	var th := Weekly.theme(w); var tm := now(); var got: int = w.event.got; var next := Weekly.reached(w); var size := Weekly.STEPS.size(); var pts: int = w.event.pts
	var p := Kit.panel(Color(th[3]), 20, Vector2(15, 12), 4); N.list.add_child(p); var v := Kit.col(6); p.add_child(v); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.icon("cup", 34)); var l := Kit.label(Lang.t("%d Punkte") % pts, 25, Color.WHITE, Kit.title); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(Kit.label(Lang.t("Noch %s") % _days(Weekly.left(tm)), 14, Color.WHITE))
	var bar := Kit.bar(Kit.SUN, 11); v.add_child(bar); var from: int = Weekly.STEPS[next - 1][0] if next else 0; bar.value = 1.0 if next == size else float(pts - from) / (Weekly.STEPS[next][0] - from); v.add_child(Kit.wrap(Lang.t("Alle Preise erreicht. Nächste Woche kommt ein neues Event!") if next == size else Lang.t("Noch %d Punkte bis zum nächsten Preis") % (Weekly.STEPS[next][0] - pts), 14, Color.WHITE))
	if not net.on: _hint(Lang.t("Du bist offline. Punkte sammeln geht trotzdem, Preise holst du ab, sobald du Internet hast."))
	elif got < size and Weekly.ready(w): var b := Kit.button(Lang.t("Preis abholen (%d)") % Weekly.ready(w), Kit.GREEN, _event_claim, 19); b.custom_minimum_size.y = 58; N.list.add_child(b)
	var free := Weekly.films(w, tm); if next < size: _row("#7a3df0", Lang.t("+%d Punkte") % Weekly.worth(w, "film"), Lang.t("Kurzes Werbevideo, heute noch %d-mal") % free if free else Lang.t("Morgen gibt es wieder Videos"), Lang.t("Ansehen") if net.on and free else null, func(): ad(Lang.t("%d Punkte für das Event") % Weekly.worth(w, "film"), "Event-Punkte", func(): Weekly.film(w, now()); store(); sfx.fx("won"); _top(); open("event")), Lang.t("Morgen") if net.on else Lang.t("Offline"))
	_head(Lang.t("So bekommst du Punkte")); _fact(Lang.t(th[4]), Lang.t("Liegt in der Stadt und im Park, einfach antippen") + (Lang.t(". Zählt diese Woche doppelt!") if th[2] == "item" else ""), "+%d" % Weekly.worth(w, "item"))
	for q in Weekly.WAYS: _fact(Lang.t(q[1]), Lang.t("Zählt diese Woche doppelt!") if th[2] == q[0] else "", "+%d" % Weekly.worth(w, q[0]))
	_head(Lang.t("Preise"))
	for i in size: var q: Array = Weekly.STEPS[i]; var n := Weekly.coins(w, i); _fact(("✓ " if i < got else "") + (Lang.t("%s Münzen") % Rules.fmt(n) if n else Lang.t("%d Stunden doppelter Verdienst") % q[2] if q[1] == "boost" else Lang.t("Goldener Pokal für deinen Park")), Lang.t("Abgeholt") if i < got else Lang.t("Liegt bereit") if i < next else Lang.t("+5 % Verdienst in allen Welten, für immer") if q[1] == "cup" and not n else "", "%d" % q[0])
	_hint(Lang.t("Pokale: %d von %d. Jede Woche kommt ein anderes Event mit eigenem Pokal. Nicht abgeholte Preise schreiben wir dir am Montag gut.") % [w.cups.count(true), w.cups.size()])
func _event_claim() -> void:
	if not net.on: offline(); return
	var r := Weekly.claim(w, now()); if not r: return
	act("Event-Preis"); store(); sfx.fx("won"); city.burst(here(3), PARTY, 90, 9); _top(); var n: float = r[1]
	if r[0] == "cup": city.show_cups(w.cups, Weekly.LIST); open(""); home(5, 0.95); ask(Lang.t("Goldener Pokal!"), Lang.t("Er steht jetzt in deinem Park, %s. Alles verdient ab sofort 5 %% mehr.") % w.name, Lang.t("Super!"), Callable(), ""); return
	open("event")
	if n: ask(Lang.t("Geschafft!"), Lang.t("Du bekommst %s Münzen.") % Rules.fmt(n), Lang.t("Verdoppeln (Werbung)"), func(): ad(Lang.t("noch einmal %s Münzen") % Rules.fmt(n), "Event-Preis doppelt", func(): give(n); open("event")), Lang.t("Danke"))
	else: ask(Lang.t("Geschafft!"), Lang.t("Dein Verdienst läuft jetzt doppelt."), Lang.t("Super!"), Callable(), "")
func _find(o: Node3D) -> void: # Fundstück eingesammelt
	o.visible = false; var n := Weekly.add(w, "item"); act("Fundstück"); sfx.fx("start"); city.burst(o.global_position + Vector3(0, 0.8, 0), [Weekly.theme(w)[3], "#ffffff"], 18, 5); note("+%d" % n, o.global_position + Vector3(0, 1.4, 0), true); _top()
func _event_step() -> void: # viermal je Sekunde
	if w.tour and Weekly.week(now()) != w.event.week and not blocked() and not N.talk.visible and visit.is_empty():
		var r := Weekly.roll(w, now()); store(); city.show_cups(w.cups, Weekly.LIST); _top(); if r[0]: ask(Lang.t("Event vorbei!"), Lang.t("Du hattest noch %d Preise offen. Wir haben sie dir gutgeschrieben, %s Münzen sind dabei.") % [r[0], Rules.fmt(r[1])], Lang.t("Danke"), Callable(), "")
	var on: bool = w.tour and Weekly.on(w); N.event.visible = on; if not on: return
	var th := Weekly.theme(w); var k := mini(Weekly.reached(w), Weekly.STEPS.size() - 1); N.event_t.text = "%d/%d" % [w.event.pts, Weekly.STEPS[k][0]]; N.event_dot.visible = net.on and Weekly.ready(w) > 0
	if find_week != w.event.week: find_week = w.event.week; Kit.paint(N.event, Color(th[3])); city.theme(th[1], th[3]); for o in city.finds: o.visible = false
	find_in -= 0.25; if find_in > 0 or far_out() or shift.on: return
	find_in = 12.0; var here_ := Vector2(eye.x, eye.z); var g = null
	for o in city.finds: if not o.visible or Vector2(o.position.x, o.position.z).distance_to(here_) > 34: g = o; break # zu weit weg: hierher holen
	var b := _near(); if CityMap.blocks[CityMap.PARK].at.distance_to(here_) < CityMap.blocks[b].at.distance_to(here_): b = CityMap.PARK
	var free := city.find_spots(b).filter(func(p): return not city.finds.any(func(o): return o.visible and o != g and o.position.distance_to(p) < 5)); if g and free: g.position = free.pick_random(); g.visible = true
func _spin(_film_: bool) -> void:
	if wheel_busy or sheet != "wheel": return
	var k := Rules.wheel_spin(w, now()); if k < 0: return
	var text := Rules.wheel_text(w, k); var n := Rules.wheel_coins(w, k); wheel_busy = true; Rules.wheel_give(w, k, now()); store(); act("Rad gedreht"); sfx.fx("turbo"); N.wheel_c.spin(k, func(): wheel_busy = false; sfx.fx("won"); _top(); if sheet == "wheel": open("wheel"); ask(Lang.t("Gewonnen!"), Lang.t("%s gehören dir, %s!") % [Rules.fmt(n) + Lang.t(" Münzen") if Rules.WHEEL[k][1] == "coins" else text, w.name], Lang.t("Super!"), Callable(), ""))
# Aktion als Fenster: was drin ist, was es kostet und bis wann sie wirklich läuft
func promo() -> void:
	if not net.on: offline(); return
	if not Rules.deal_on(w, now()): open("shop"); return
	var q := Rules.deal(w.deal.id); pick(""); for c in N.promo.get_children(): N.promo.remove_child(c); c.queue_free()
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); N.promo.add_child(cc); var p := Kit.panel(Color("#ff4f86"), 28, Vector2(18, 18), 14, Color.WHITE); p.custom_minimum_size.x = 344; cc.add_child(p); var v := Kit.col(11); p.add_child(v)
	var h := Kit.row(8); v.add_child(h); h.add_child(Kit.icon("sale", 46)); var t := Kit.wrap(Lang.t(q[1]), 29, Color.WHITE); t.add_theme_font_override("font", Kit.title); h.add_child(t); h.add_child(_close(func(): sfx.fx("tap"); act("Aktion geschlossen"); N.promo.visible = false))
	for s in Rules.deal_text(w, q[0]): var r := Kit.panel(Color.WHITE, 15, Vector2(12, 10), 0); v.add_child(r); var rr := Kit.row(9); r.add_child(rr); rr.add_child(Kit.icon("star", 24, Color("#ffb21e"))); rr.add_child(Kit.wrap(s, 17))
	var buy := Kit.button(Lang.t("%s (Testkauf)") % Lang.euro(q[2]), Kit.GREEN, _deal_buy.bind(q[0]), 21); buy.custom_minimum_size.y = 62; v.add_child(buy); var end := Time.get_datetime_dict_from_unix_time(int(w.deal.until / 1000) + Time.get_time_zone_from_system().bias * 60); N.promo_t = Kit.wrap(Lang.t("Läuft bis %02d:%02d Uhr. Du verpasst nichts, das Spiel geht auch ohne.") % [end.hour, end.minute], 14, Color.WHITE); N.promo_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(N.promo_t)
	stats.event("deal_show", q[1], w); N.promo.visible = true; sfx.fx("land")
func _quick(tm: float) -> void: # Knöpfe rechts und der grüne Knopf unten
	var on: bool = net.on and w.tour; var deal: bool = on and Rules.deal_on(w, tm); N.deal.visible = deal; if deal: var m := ceili((w.deal.until - tm) / 60000); N.deal_t.text = Lang.t("%d:%02d Std.") % [m / 60, m % 60]
	var turns := Rules.wheel_left(w, tm); N.gift.visible = on and Rules.daily_ready(w, tm); N.gift_dot.visible = true; N.wheel.visible = on and turns[0] + turns[1] > 0; N.wheel_dot.visible = turns[0] > 0
	best = Rules.best(w, net.on); N.best.visible = not best.is_empty() or tour >= 0; if best.is_empty(): N.best.text = Lang.t("Bester\nKauf"); return
	var id: String = best[1]; var film: bool = best[0] == "hall" and net.on and w.halls[id] > 0 and Rules.film(w, id); var save: bool = w.coins < best[2]; Kit.paint(N.best, Kit.VIOLET if film else Color("#8a7f98") if save else Kit.GREEN)
	N.best.text = "%s\n%s" % [{hall = Rules.hall_name(w, id) if best[0] == "hall" else "", deco = Lang.t(Rules.DECO[int(id)][0]) if best[0] == "deco" else "", truck = Lang.t("Neuer LKW"), auto = Lang.t("Automat"), mach = Lang.t("Maschine"), land = Lang.t("Neues Viertel"), home = Lang.t("Haus") + (" +1" if best[0] == "home" and w.homes[int(id)] else Lang.t(" kaufen"))}[best[0]], Lang.t("Werbevideo") if film else (Lang.t("spare %s") if save else "%s") % Rules.fmt(best[2])]
# ---- Vollbild-Werbung: nach einigen Bauten fällig, kommt aber nur in ruhigen Momenten (nach Schicht, Reise oder Besucher), nie mitten im Bauen ----
func _full_check() -> void: if built >= FULL_EVERY and full_in < 0 and net.on and w.tour and w.quest >= 6 and now() - last_ad > FULL_PAUSE: full_in = 1.5; note(Lang.t("Gleich kommt kurz Werbung"), here(), false)
func _full_show() -> void: last_ad = now(); built = 0; stats.event("ad_offer", "Vollbild", w); N.full.visible = true; full_left = 5.0; N.f3.disabled = true
func _full_done() -> void: var n := maxf(50, ceilf(Rules.rate(w, false) * 60)); N.full.visible = false; full_left = -1.0; Rules.tally(w, "ad"); stats.event("ad_done", "Vollbild", w); give(n); note(Lang.t("Danke! +") + Rules.fmt(n), here(), true); pop_in = maxf(pop_in, POP_PAUSE)
func _pops(dt: float) -> void: # Fenster von selbst: nie in der Einführung, nie zwei kurz nacheinander
	if N.full.visible and full_left > 0: full_left -= dt; N.f3.disabled = full_left > 0; N.f3.text = Lang.t("Weiter in %d") % ceili(full_left) if full_left > 0 else Lang.t("Weiterspielen")
	if blocked() or N.talk.visible or visit.get("run", false) or not w.tour or not net.on: return
	if full_in > 0:
		full_in -= dt; if full_in <= 0: full_in = -1.0; if not picked and fingers.is_empty(): _full_show() # spielt gerade weiter: auf den nächsten ruhigen Moment warten
		return
	pop_in -= dt; if pop_in > 0 or picked or away or test and pop_in > -900: return
	if w.quest >= 6 and Weekly.on(w) and not w.event.seen: w.event.seen = true; pop_in = POP_PAUSE; store(); open("event"); return # neues Event einmal vorstellen
	if w.quest >= 4 and Rules.daily_ready(w, now()) and not gift_shown: gift_shown = true; pop_in = POP_PAUSE; open("gift"); return
	if w.quest >= 8 and Rules.deal_next(w, now()): pop_in = POP_PAUSE; store(); promo()
var gift_shown := false
func _test_buy(what: String, cost: String, done: Callable) -> void:
	if not net.on: offline(); return
	var name_ := what; var euro := float(cost.replace(",", ".")); stats.event("buy_offer", name_, w, euro)
	ask(Lang.t("Testkauf"), Lang.t("Im App Store kostet %s später %s. Hier bekommst du es kostenlos zum Ausprobieren.") % [Lang.t("„%s“") % Lang.t(what), Lang.euro(cost)], Lang.t("Kostenlos testen"), func(): done.call(); open("shop")); offer = ["buy", name_, euro]
func _side_key() -> String: return str(w.side.list.map(func(q): return [q.k, q.got, Rules.side_have(w, q) >= q.need]), w.side.chest)
func _side(i: int) -> void:
	var q: Dictionary = w.side.list[i]; var n := Rules.side_claim(w, i); var film: bool = Rules.SIDE[q.k][0] == "ad"
	if n: store(); sfx.fx("cash"); _top(); open("side"); if n and not net.on: ask(Lang.t("Geschafft!"), Lang.t("Du bekommst %s Münzen.") % Rules.fmt(n), Lang.t("Danke"), Callable(), "")
	elif n: ask(Lang.t("Geschafft!"), Lang.t("Du bekommst %s Münzen. Mit einem Werbevideo bekommst du das Fünffache.") % Rules.fmt(n), Lang.t("Mal 5 (Werbung)"), func(): ad(Rules.fmt(n * 4) + Lang.t(" Münzen zusätzlich"), "Mal 5 Aufgabe", func(): give(n * 4); open("side")), Lang.t("Reicht mir"))
	if n: return
	ad(Lang.t("ein Schritt für deine Nebenaufgabe") if film else Lang.t("Aufgabe geschafft: ") + Rules.side_text(q), "Nebenaufgabe", _side_done.bind(q, film))
func _side_done(q: Dictionary, film: bool) -> void:
	if not film: q.skip = true
	store(); _top(); open("side")

# ---- Rückfrage und Werbeplatz ----
func ask(t: String, text: String, yes: String, done: Callable, no := Lang.t("Abbrechen")) -> void: N.bn.text = t; N.bt.text = text; N.yes.text = yes; N.yes.disabled = false; N.no.text = no; N.no.visible = no != ""; N.name.visible = naming; N.box.visible = true; ad_done = done; ad_left = -1.0; offer = []
func offline() -> void: ask(Lang.t("Du bist offline"), Lang.t("Werbung, Investoren, Extra-Münzen und Shop brauchen Internet. Dein Betrieb läuft ganz normal weiter."), Lang.t("Alles klar"), Callable(), "")
func _net_changed() -> void: # Verbindung weg oder wieder da: offene Menüs neu zeichnen, wartende Besucher gehen
	_top(); if sheet in ["side", "shop"]: open(sheet)
	if not net.on and visit and not visit.run and not visit.done: visit.done = false; leave()
func ad(what: String, place: String, done: Callable) -> void:
	if not net.on: offline(); return
	var all := func(): Rules.tally(w, "ad"); last_ad = now(); built = 0; done.call()
	stats.event("ad_offer", place, w)
	ask(Lang.t("Werbeplatz (Test)"), Lang.t("Hier läuft in der App ein Werbevideo. Deine Belohnung: %s.") % what, Lang.t("Noch 5 Sekunden"), all); offer = ["ad", place, 0.0]; ad_left = 5.0; N.yes.disabled = true
func _close_box() -> void: N.box.visible = false; ad_left = -1.0; ad_done = Callable()
func _offer(end: String) -> void: if offer: stats.event("%s_%s" % [offer[0], end], offer[1], w, offer[2]); offer = []
func act(what: String) -> void: stats.event("tap", what, w)
func _yes() -> void: _offer("done"); var f := ad_done; _close_box(); if f.is_valid(): f.call()
func _ask_name() -> void:
	naming = true; N.name.text = w.name; ask(Lang.t("Wie heißt du?"), Lang.t("Dein Name steht am Parktor und auf dem Flugzeug."), Lang.t("Los geht's"), func(): _web_done(); naming = false; w.name = Rules.clean_name(N.name.text); store(); city.set_player(w.name); if not w.tour: _tour(0)
	, ""); N.yes.disabled = w.name == ""

# ---- Einführung ----
func _tour(i: int) -> void:
	stats.event("tour", "Schritt %d" % (i + 1) if i < TOUR.size() else "Fertig" if i == TOUR.size() else "Übersprungen", w); tour = i if i < TOUR.size() else -1; N.talk.visible = tour >= 0; _fit_tools(); if tour < 0: w.tour = true; store(); home(); _consent(); return
	var q: Array = TOUR[i]; pick(""); if q[1]: focus(q[1], 0.8)
	else: home()
	N.tn.text = Lang.t("Mia"); var tx := Lang.t(q[0]); N.tt.text = tx % w.name if tx.contains("%s") else tx; _options([[Lang.t("Weiter") if i < TOUR.size() - 1 else Lang.t("Spielen"), func(): sfx.fx("tap"); _tour(i + 1), true]] + ([[Lang.t("Überspringen"), func(): _tour(99), false]] if i == 0 else [])); N.tools.visible = true
func _web_name() -> void: # Browser: echtes Eingabefeld der Seite über das gemalte legen, sonst öffnet sich keine Tastatur
	if not web_name: return
	var r: Rect2 = N.name.get_global_rect(); var v := view(); N.name.focus_mode = Control.FOCUS_NONE; web_name.show(r.position.x / v.x, r.position.y / v.y, r.size.x / v.x, r.size.y / v.y, N.name.text); N.name.text = str(web_name.value)
	if web_name.done: web_name.done = false; if Rules.clean_name(N.name.text): _yes()
func _web_done() -> void: if web_name: N.name.text = str(web_name.value); web_name.hide()
func _consent() -> void: if stats.ask_needed(): ask(Lang.t("Hilfst du mit?"), Lang.t("Dürfen wir zählen, welche Knöpfe, Käufe und Werbeplätze genutzt werden? Dein Name wird nicht gesendet. Du kannst das jederzeit unter Technik ändern."), Lang.t("Ja, gern"), func(): stats.allow(true), Lang.t("Nein")); N.no.pressed.connect(func(): if stats.d.ok == 0: stats.allow(false), CONNECT_ONE_SHOT)
func _options(l: Array) -> void:
	for c in N.tb.get_children(): N.tb.remove_child(c); c.queue_free()
	for o in l: N.tb.add_child(Kit.button(o[0], Kit.RED if o[2] else Color("#f3dcae"), o[1], 17, Color.WHITE if o[2] else Kit.INK))

# ---- Besucher ----
func _levels() -> int: return w.halls.values().reduce(func(a, b): return a + b, 0)
func _prize() -> float: return maxf(20, ceilf(Rules.rate(w, false) * 15))
func come() -> void:
	var k: int = w.jobs; var kind: String = "invest" if k % 3 < 2 else ["quiz", "fire", "clean", "chase", "grow"][(k / 3) % 5]; var i := (k / 3) % 6; var who: String = FOLK[i]
	if kind == "invest": i = (k - k / 3) % 3; who = ["Frau Goldmann", "Herr Reich", "Frau Okoye"][i]
	elif kind == "fire": who = "Feuerwehrfrau Lea"
	elif kind == "chase": who = "Polizist Cem"
	visit = {kind = kind, who = who, left = 100.0, run = false, done = false, more = false, have = 0, need = {clean = 8, fire = 8, chase = 5, grow = 5}.get(kind, 0), secs = {clean = 45.0, fire = 60.0, chase = 60.0, grow = 120.0}.get(kind, 0.0)}
	city.person((city.info.folk as Array).find(who), city.fire(k) if kind == "fire" else PLACES[k % 6]); sfx.fx("siren" if kind in ["fire", "chase"] else "land"); _show_visit()
func _show_visit() -> void:
	N.visit.visible = not visit.is_empty() and not visit.run and not N.talk.visible; N.job.visible = visit.get("run", false); if visit: N.visit.text = {fire = Lang.t("Feuer! %s, wir brauchen dich!") % w.name, chase = Lang.t("Einsatz! Hilf der Polizei, %s!") % w.name, invest = Lang.t("%s hat Geld für dich, %s!") % [Lang.t(visit.who), w.name]}.get(visit.kind, Lang.t("%s braucht dich, %s!") % [Lang.t(visit.who), w.name])
	_write_tags.call_deferred()
func leave() -> void:
	if visit.is_empty(): return
	city.end_fire(); city.end_chase(); visit = {}; wait = 150; w.jobs += 1; store(); city.person(-1); for o in city.waste: o.visible = false
	_talk(false)
func _talk(on: bool) -> void:
	if not on and visit.get("done", false): visit.done = false; leave(); _full_check(); return # Belohnung gibt es nur einmal
	N.talk.visible = on; _fit_tools(); _show_visit()
func say(t: String, l: Array) -> void: N.tn.text = Lang.t(visit.who); N.tt.text = t; _options(l)
func meet() -> void:
	if visit.is_empty() or visit.run or visit.done: return
	sfx.fx("tap"); open(""); pick(""); focus("npc", 0.5); _talk(true); var hi := Lang.t("Hallo %s! ") % w.name; var no := [Lang.t("Heute nicht"), leave, false]
	match visit.kind:
		"invest":
			var n := maxf(250, ceilf(Rules.rate(w, false) * 900)); say(Lang.t("%sDein Betrieb gefällt mir. Ich investiere %s Münzen. Schau dafür ein kurzes Werbevideo an.") % [hi, Rules.fmt(n)], [[Lang.t("Werbung ansehen"), func(): ad(Lang.t("%s Münzen von %s") % [Rules.fmt(n), Lang.t(visit.get("who", ""))], "Investor", func(): if visit and not visit.done: visit.done = true; Rules.tally(w, "invest"); give(n); say(Lang.t("Abgemacht! %s Münzen gehören dir. Viel Erfolg, %s!") % [Rules.fmt(n), w.name], [[Lang.t("Danke!"), leave, true]])
			), true], [Lang.t("Nein danke"), leave, false]])
		"quiz":
			if not visit.has("q"): visit.q = QUIZ.pick_random()
			var l := []; for i in 4: l.append([Lang.t(BINS[i]), _answer.bind(i), false])
			say(Lang.t("%sWohin gehört das? %s. Belohnung: %s Münzen.") % [hi, Lang.t(visit.q[0]), Rules.fmt(_prize())], l)
		_: say(Lang.t("%s%s Belohnung: %s Münzen.") % [hi, {clean = Lang.t("Im Park liegt Müll! Sammelst du die 8 Teile in 45 Sekunden ein?"), fire = Lang.t("Im Wohnhaus brennt es! Tippe auf die Flammen und hilf uns löschen."), chase = Lang.t("Ein Müllsünder flieht! Tippe 5-mal auf sein Auto, dann stoppen wir ihn."), grow = Lang.t("Schaffst du 5 neue Hallen-Stufen in 2 Minuten?")}[visit.kind], Rules.fmt(_prize())], [[Lang.t("Ja, gern!"), _begin, true], no])
func _more(n: float, bye: String) -> Array: return [[bye, leave, true]] if not net.on else [[Lang.t("Mal 5 (Werbung)"), func(): ad(Rules.fmt(n * 4) + Lang.t(" Münzen zusätzlich"), "Mal 5 Besucher", func(): if visit.get("done", false) and not visit.more: visit.more = true; give(n * 4); say(Lang.t("Noch einmal %s Münzen für dich. Danke, %s!") % [Rules.fmt(n * 4), w.name], [[Lang.t("Tschüss!"), leave, true]])
), true], [bye, leave, false]]
func _answer(i: int) -> void:
	if visit.done: return
	visit.done = true; Rules.tally(w, "help"); var ok: bool = i == visit.q[1]; var n := _prize() if ok else ceilf(_prize() / 4); give(n)
	say(Lang.t("Richtig, %s! Danke! Du bekommst %s Münzen.") % [Lang.t(BINS[i]), Rules.fmt(n)] if ok else Lang.t("Fast! Richtig ist: %s. Für deine Hilfe gibt es trotzdem %s Münzen.") % [Lang.t(BINS[visit.q[1]]), Rules.fmt(n)], _more(n, Lang.t("Tschüss!")) if ok else [[Lang.t("Tschüss!"), leave, true]])
func _begin() -> void:
	visit.run = true; visit.left = visit.secs; visit.base = _levels(); N.talk.visible = false; _fit_tools()
	match visit.kind:
		"clean": for o in city.waste: o.visible = true
		"fire": city.help(); sfx.fx("siren"); var f: Vector3 = city.flames[1].global_position; eye = Vector3(f.x, 0.5, f.z + 1)
		"chase": sfx.fx("siren"); eye.y = 0.6; if not city.chase(): leave(); return
		"grow": home()
	if visit.kind == "clean": home(5, 0.75)
	_clamp(); _show_visit()
func _collect(o: Node3D) -> void: o.visible = false; visit.have += 1; sfx.fx("start"); city.burst(o.global_position, ["#9fdcff", "#5fb8ff", "#ffffff"] if visit.kind == "fire" else GOLD, 18, 5)
var hit_at := 0.0
func _hit() -> void: if visit.get("run", false) and city.thief and city.t - hit_at > 0.25: hit_at = city.t; visit.have += 1; city.thief.speed += 0.35; sfx.file("slam", 0.5, 1.3); city.burst(city.spot("thief") + Vector3(0, 1, 0), PARTY, 16, 5)
var spray := 0.0
func _step_visit(dt: float) -> void:
	if blocked(): return
	if visit.is_empty(): wait -= dt; if wait <= 0 and w.tour and net.on: come()
	if visit.is_empty() or N.talk.visible: return
	visit.left -= dt; if not visit.run: if visit.left <= 0: leave()
	if not visit.get("run", false): return
	if visit.kind == "grow": visit.have = mini(5, _levels() - visit.base)
	if visit.kind == "fire" and city.engine_there(): spray += dt; if spray > 3: spray = 0; for f in city.flames: if f.visible: _collect(f); break
	if visit.kind == "chase" and fingers.is_empty(): var p := city.spot("thief"); eye.x = p.x; eye.z = p.z; _clamp()
	N.jt.text = "%s  ·  %d/%d  ·  %d s" % [{clean = Lang.t("Tippe den Müll an"), fire = Lang.t("Tippe auf die Flammen"), chase = Lang.t("Tippe auf das Auto"), grow = Lang.t("Baue Hallen aus")}[visit.kind], visit.have, visit.need, ceili(visit.left)]; N.jb.value = visit.left / visit.secs
	var ok: bool = visit.have >= visit.need; if not ok and visit.left > 0: return
	visit.run = false; pick(""); city.end_chase(); for o in city.waste: o.visible = false
	if ok: var n := _prize(); Rules.tally(w, "help"); give(n); sfx.fx("land"); _talk(true); visit.done = true; say(Lang.t("%sSuper gemacht, %s, vielen Dank! Hier sind %s Münzen.") % [{fire = Lang.t("Das Feuer ist aus! "), chase = Lang.t("Wir haben ihn! ")}.get(visit.kind, ""), w.name, Rules.fmt(n)], _more(n, Lang.t("Gern geschehen!")))
	else: city.end_fire(); _talk(true); visit.done = true; say(Lang.t("Schade, die Zeit ist um. Beim nächsten Mal klappt es bestimmt!"), [[Lang.t("Bis bald!"), leave, true]])

# ---- Reise in eine andere Welt ----
func travel(i: int) -> void:
	if traveling or i == w.world: return
	stats.event("world", Rules.WORLDS[i].name, w); traveling = true; if visit: visit.done = false; leave()
	open(""); pick(""); N.t2.text = Lang.t(Rules.WORLDS[i].name); N.t3.text = Lang.t(Rules.WORLDS[i].perk); N.trip.visible = true; N.trip.modulate.a = 1; sfx.fx("air"); await get_tree().create_timer(0.15).timeout
	var n := Rules.enter(w, i, now()); store(); _load_city(); wait = 40; away = n if n >= 1 else 0.0; home(); _pose(1000); cam.position += Vector3(0, 26, 16); _top(); _write_tags()
	await get_tree().create_timer(0.6).timeout; var q := create_tween(); q.tween_property(N.trip, "modulate:a", 0.0, 0.35); await q.finished; N.trip.visible = false; traveling = false; _full_check()
func _finale() -> void:
	w.party = false; store(); sfx.fx("won"); city.burst(here(4), PARTY, 140, 11); var rest: bool = w.medals.has(false)
	ask(Lang.t("%s geschafft!") % Lang.t(Rules.WORLDS[w.world].name), Lang.t("Pokal für dich, %s! Du verdienst jetzt in allen Welten +50 %%. %s") % [w.name, Lang.t("Reise weiter oder baue hier endlos aus.") if rest else Lang.t("Alle fünf Welten sind geschafft! Der Ausbau geht endlos weiter.")], Lang.t("Zu den Welten"), func(): open("world"), Lang.t("Hier weiterbauen"))

func _process(dt: float) -> void:
	if web_show: # hinter der Start-Show nur ein paar Bilder zum Vorbereiten zeichnen, dann warten
		if web_show.on: shown_frames += 1; RenderingServer.render_loop_enabled = shown_frames < 8; if shown_frames > 3: return
		else: RenderingServer.render_loop_enabled = true; web_show = null
	dt = minf(dt, 0.1); var shown := 0
	if now() - w.since > 5000: # App war im Hintergrund: die Zeit trotzdem gutschreiben
		var gone := Rules.offline(w, now()); w.coins += gone; w.earned += gone; w.since = now()
	if w.tour and stats.ask_needed() and not blocked(): _consent()
	for q in Rules.tick(w, dt, now()): var p := city.spot(q[0]) + Vector3(1.8, 1.6, 0.8); if not shift.on and shown < 2 and eye.y < 1.25 and cam.is_position_in_frustum(p) and city.t - city.coin_at.get(q[0], -9.0) > 2.2 and not N.sheet.visible: var s := screen(p); if s.y > 190 and s.y < view().y - 160: city.coin_at[q[0]] = city.t; shown += 1; note("+" + Rules.fmt(q[1]), p)
	_watch(dt); city.step(dt, w, eye); _pops(dt)
	rent_in -= dt; if rent_in < 0 and not blocked() and not far_out(): rent_in = 2.6; var own := range(Rules.HOMES).filter(func(i): return w.homes[i] > 0 and cam.is_position_in_frustum(city.top("home%d" % i))); if own: var i: int = own.pick_random(); note(Lang.t("Miete +") + Rules.fmt(Rules.rent(w, i) * 2.6 * own.size()), city.top("home%d" % i))
	if shift.on: shift.step(dt)
	else: _pose(dt); _step_visit(dt); _place_tags()
	if ad_left > 0: ad_left -= dt; N.yes.text = Lang.t("Noch %d Sekunden") % ceili(ad_left) if ad_left > 0 else Lang.t("Belohnung holen"); N.yes.disabled = ad_left > 0
	var target: Control = N.get(TOUR[tour][2]) if tour >= 0 and TOUR[tour][2] else null; N.ring.visible = target != null; if target: var r := target.get_global_rect().grow(5 + sin(city.t * 5) * 2); N.ring.position = r.position; N.ring.size = r.size
	slow += dt; saved += dt; if saved > 8: saved = 0; store()
	if slow < 0.25: return
	if naming: _web_name(); N.yes.disabled = Rules.clean_name(N.name.text) == "" # Handy-Tastaturen melden Änderungen nicht
	slow = 0; _event_step(); _top(); _panel(); if not shift.on: _write_tags()
	if sheet == "side" and not N.box.visible and side_key != _side_key(): open("side")
	if not blocked() and not N.talk.visible:
		if w.party: _finale()
		elif away and net.known: var n := away; away = 0; ask(Lang.t("Willkommen zurück, %s!") % w.name, Lang.t("%s: %s Münzen sind ohne dich dazugekommen.") % [Lang.t(Rules.WORLDS[w.world].name), Rules.fmt(n)], Lang.t("Verdoppeln (Werbung)") if net.on else Lang.t("Danke"), (func(): ad(Lang.t("noch einmal %s Münzen") % Rules.fmt(n), "Willkommen zurück", func(): give(n))) if net.on else Callable(), Lang.t("Danke") if net.on else "")
