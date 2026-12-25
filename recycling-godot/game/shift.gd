class_name Shift
extends Node3D
# Die Sonderschicht: selbst sortieren über den Dächern der eigenen Stadt. Regeln stehen in sort.gd
const LOW := -4.4
const HALF := 4.35
const BZ := 2.95
const COLORS := ["#ffbf1f", "#a9bccd", "#2f86ea", "#23b567"]
var m                 # Spiel (main.gd)
var on := false
var mode := ""        # menu, play, pause, end
var s: Sort
var level := 0
var prize := 0.0
var doubled := false
var bins := {}
var things := {}
var belt: ShaderMaterial
var hud: Control
var card: Control
var H := {}
var shake := 0.0
var ending := 0.0
var roll := 0.0
var far := 20.0
var mid := 0.0
var fitted := Vector2.ZERO

func _init(main) -> void: m = main
func open() -> bool: return m.w.stars.slice(0, 10).filter(func(q): return q > 0).size() >= 3
func unlocked(i: int) -> bool: return i == 0 or m.w.stars[i - 1] > 0 or m.w.stars[i] > 0 or (i == 10 and open())
func start() -> void:
	if on: return
	m.open(""); m.pick(""); on = true; position = Vector3(0, 17, 44); m.N.safe.visible = false; m.tag_layer.visible = false
	var line := put("s_machine", self); line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var p := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(HALF * 2 + 0.2, 1.5); p.mesh = q; belt = ShaderMaterial.new(); belt.shader = preload("res://shaders/belt.gdshader"); p.material_override = belt; add_child(p); p.position.y = 0.03
	_hud(); level = 0; for i in 20: if unlocked(i): level = i
	_menu()
func stop() -> void:
	on = false; mode = ""; for c in get_children(): c.queue_free()
	bins = {}; things = {}; s = null; hud.queue_free(); hud = null; m.N.safe.visible = true; m.tag_layer.visible = true; m.home(); m._pose(1000); m._top(); m._write_tags(); m._full_check()
func put(n: String, parent: Node3D, pos := Vector3.ZERO, k := 1.0) -> MeshInstance3D: return m.city.put(n, parent, null, pos, k)

# ---- Bedienung ----
func _hud() -> void:
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.ui.add_child(hud); m.ui.move_child(hud, 1)
	var safe := MarginContainer.new(); safe.set_anchors_preset(Control.PRESET_FULL_RECT); safe.mouse_filter = Control.MOUSE_FILTER_IGNORE; for k in ["left", "right", "top", "bottom"]: safe.add_theme_constant_override("margin_" + k, m.N.safe.get_theme_constant("margin_" + k))
	hud.add_child(safe); var v := Kit.col(8); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; safe.add_child(v); H.top = v
	var p := Kit.panel(Kit.INK, 18, Vector2(12, 7), 6, Color.WHITE); v.add_child(p); var c := Kit.col(5); p.add_child(c); var r := Kit.row(8); c.add_child(r); H.name = Kit.label("", 18, Color.WHITE, Kit.title); r.add_child(H.name); H.score = Kit.label("0", 18, Kit.SUN, Kit.title); H.score.size_flags_horizontal = Control.SIZE_EXPAND_FILL; H.score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(H.score); H.hearts = []; for i in 3: var h := Kit.icon("heart", 24, Color("#ff5f7a")); r.add_child(h); H.hearts.append(h)
	var b := Kit.button("", Kit.INK, func(): m.sfx.fx("tap"); pause()); b.icon = load("res://icons/pause.svg"); b.expand_icon = true; b.custom_minimum_size = Vector2(46, 44); r.add_child(b); H.bar = Kit.bar(Color("#4fd67a"), 8); c.add_child(H.bar)
	H.tip = Kit.panel(Color("#dff1ff"), 14, Vector2(12, 8), 3); H.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE; H.tt = Kit.wrap("", 15); H.tip.add_child(H.tt); v.add_child(H.tip)
	H.auto = Kit.button("", Kit.VIOLET, func(): m.w.autoOn = not m.w.autoOn; s.auto.sort = Sort.ROBOT[m.w.robot - 1] if m.w.autoOn else 0.0; _auto(), 14); H.auto.size_flags_horizontal = Control.SIZE_SHRINK_END; v.add_child(H.auto)
	card = ColorRect.new(); card.color = Color(Kit.INK, 0.45); card.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(card); var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); card.add_child(cc); var box := Kit.panel(Kit.PAPER, 26, Vector2(18, 18), 12); box.custom_minimum_size.x = 352; cc.add_child(box); H.box = Kit.col(10); box.add_child(H.box)
func _auto() -> void: H.auto.visible = m.w.robot > 0; H.auto.text = Lang.t("Automat sortiert") if m.w.autoOn else Lang.t("Automat ist aus")
func _card(title: String, text: String) -> void:
	card.visible = true; H.top.visible = false; for c in H.box.get_children(): H.box.remove_child(c); c.queue_free()
	var l := Kit.label(title, 26, Kit.INK, Kit.title); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; H.box.add_child(l); if text: var t := Kit.wrap(text, 16); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; H.box.add_child(t)
func _button(t: String, c: Color, fn: Callable, ink := Color.WHITE) -> void: var b := Kit.button(t, c, func(): m.sfx.fx("tap"); fn.call(), 18, ink); b.custom_minimum_size.y = 56; H.box.add_child(b)
func _menu() -> void:
	mode = "menu"; _load(level); _card(Lang.t("Sonderschicht"), Lang.t(Sort.LEVELS[level][9])); var zone := level / 10
	var tabs := Kit.row(8); H.box.add_child(tabs)
	for z in 2: var b := Kit.button([Lang.t("Park"), Lang.t("Recyclinghof")][z], Kit.VIOLET if z == zone else Color("#f3dcae"), func(): m.sfx.fx("tap"); level = z * 10; _last(z); _menu(), 15, Color.WHITE if z == zone else Kit.INK); b.disabled = z == 1 and not open(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tabs.add_child(b)
	if not open(): H.box.add_child(Kit.wrap(Lang.t("Der Recyclinghof öffnet nach drei gewonnenen Schichten."), 13, Kit.BROWN))
	var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); H.box.add_child(g)
	for k in 10:
		var i := zone * 10 + k; var b := Kit.button(str(i + 1), Kit.GREEN if i == level else Color("#f3dcae"), func(): m.sfx.fx("tap"); level = i; _menu(), 18, Color.WHITE if i == level else Kit.INK); b.disabled = not unlocked(i); b.custom_minimum_size = Vector2(58, 58); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(b)
		var r := Kit.row(0); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); r.position = Vector2(8, 38); for q in m.w.stars[i]: r.add_child(Kit.icon("star", 13, Color("#ffe27a") if i == level else Color("#d99400")))
	_button(Lang.t("Schicht %d starten") % (level + 1), Kit.RED, play); _button(Lang.t("Zurück zur Stadt"), Color("#f3dcae"), stop, Kit.INK)
func _last(z: int) -> void: for i in range(z * 10, z * 10 + 10): if unlocked(i): level = i
func play() -> void:
	mode = "play"; prize = 0; doubled = false; m.stats.event("tap", "Schicht starten", m.w); _load(level); card.visible = false; H.top.visible = true; H.name.text = Lang.t("Schicht %d") % (level + 1); H.tt.text = Lang.t(Sort.LEVELS[level][9]); H.tip.visible = true; _auto(); m.sfx.fx("start")
func pause() -> void:
	if mode != "play" or s.status != "play": return
	mode = "pause"; _card(Lang.t("Pause"), ""); _button(Lang.t("Weiter"), Kit.RED, func(): mode = "play"; card.visible = false; H.top.visible = true); _button(Lang.t("Neu starten"), Color("#f3dcae"), play, Kit.INK); _button(Lang.t("Aufhören"), Color("#f3dcae"), _menu, Kit.INK)
func _end() -> void:
	mode = "end"; var won := s.status == "won"; _card(Lang.t("Geschafft!") if won else Lang.t("Zu viel danebengegangen"), Lang.t("Du bekommst %s Münzen.") % Rules.fmt(prize))
	if won: var r := Kit.row(6); r.alignment = BoxContainer.ALIGNMENT_CENTER; H.box.add_child(r); H.box.move_child(r, 1); for i in 3: r.add_child(Kit.icon("star", 46, Color("#ffb21e") if i < s.stars() else Color("#e4d3ac")))
	if not doubled and m.net.on: _button(Lang.t("Verdoppeln (Werbung)"), Kit.VIOLET, func(): m.ad(Lang.t("noch einmal %s Münzen") % Rules.fmt(prize), "Schicht verdoppeln", _double))
	if won and level < 19 and unlocked(level + 1): _button(Lang.t("Nächste Schicht"), Kit.RED, func(): level += 1; _menu())
	else: _button(Lang.t("Noch einmal"), Kit.RED, play)
	_button(Lang.t("Zurück zur Stadt"), Color("#f3dcae"), stop, Kit.INK)

func _double() -> void: if on and mode == "end" and not doubled: doubled = true; m.give(prize); _end()

# ---- Spielfeld ----
func _load(i: int) -> void:
	for o in things.values(): o.queue_free()
	for b in bins.values(): b.g.queue_free()
	things = {}; bins = {}; ending = 0; s = Sort.new(); s.setup(i, randf, m.w.up, m.w.managers, m.w.robot if m.w.autoOn else 0); var n := s.bins.size(); var k := 0
	for q in s.bins:
		var size: float = [0, 0, 1.4, 1.2, 1.0][n]; var g := Node3D.new(); add_child(g); g.position = Vector3((k - (n - 1) / 2.0) * 2.12 * [0, 0, 1.75, 1.34, 1.0][n], LOW, BZ); g.scale = Vector3.ONE * size; var c := Sort.MATS.find(q); put("s_bin_%d" % c, g)
		var ink := Color.WHITE if c > 1 else Kit.INK; var l: Label3D = m.city._label(g, Vector3(0, 0.76, 0.79), 90, ink, 0.0045); l.text = Lang.t(Sort.NAMES[c]); var t: Label3D = m.city._label(g, Vector3(0, 0.36, 0.79), 90, ink, 0.0037)
		var ram := put("s_ram", g, Vector3(0, 3.4, 0)); ram.visible = false; bins[q] = {g = g, t = t, ram = ram, size = size, c = c, items = [], hop = 0.0}; k += 1
	_labels()
func _labels() -> void:
	for q in bins: var b: Dictionary = bins[q]; var r: Dictionary = s.bins[q]; b.t.text = Lang.t("PRESSEN!") if r.count >= r.cap else Lang.t("%d von %d") % [r.count, r.cap]
func _x(x: float) -> float: return -HALF + 0.25 + x * (HALF * 2 - 0.25)
func _slot(i: int, cap: int) -> Vector3: var row := 3 if cap > 4 else 2; return Vector3((i % row - (row - 1) / 2.0) * (0.5 if row == 3 else 0.72), 0.35 + (i / row) * 0.72, 0.05 + (i % 2) * 0.12)
func _fly(o: Node3D, to: Vector3, h: float, secs: float, end: Callable) -> void:
	var a := o.position; var r := o.rotation; var q := o.create_tween(); q.tween_method(func(u: float): o.position = a.lerp(to, u) + Vector3(0, sin(u * PI) * h, 0); o.rotation = r + Vector3(u * TAU, 0, u * 2), 0.0, 1.0, secs); q.tween_callback(end)
func _stamp(b: Dictionary, old: Array) -> void: # Presse unten: Teile weg, Ballen fliegt heraus
	for o in old: if is_instance_valid(o): o.queue_free()
	shake = 1.0; Input.vibrate_handheld(40); m.sfx.file("slam", 0.5); m.city.burst(position + b.g.position + Vector3(0, 1.2, 0.7), [COLORS[b.c], "#ffffff"], 30, 5)
	var cube := put("bale_%d" % b.c, self, b.g.position + Vector3(0, 1.2, 0.8), 0.9); _fly(cube, b.g.position + Vector3(1.0, -6, 6), 3.0, 0.7, cube.queue_free)
func _events() -> void:
	for e in s.events:
		match e.type:
			"sort":
				var b: Dictionary = bins[e.mat]; var o: Node3D = things[e.item.id]; things.erase(e.item.id); var at := _slot(b.items.size(), s.bins[e.mat].cap); b.items.append(o)
				_fly(o, b.g.position + at * b.size, 1.6, 0.24, func(): if is_instance_valid(b.g): o.reparent(b.g); o.position = at; o.rotation = Vector3(0, at.x * 3, 0.15); o.scale = Vector3.ONE * 0.62; b.hop = 1.0)
				m.sfx.hit(72 + [0, 2, 4, 7, 9][s.combo % 5] + (12 if s.combo > 9 else 0), 0.28); if e.full: m.sfx.hit(91, 0.25, 0.1)
				if s.combo > 4 and s.combo % 5 == 0: m.note(Lang.t("Serie ×%d") % mini(5, 1 + s.combo / 5), position + Vector3(0, 1.8, 0), true)
			"press":
				var b: Dictionary = bins[e.mat]; var old: Array = b.items; b.items = []; b.ram.visible = true; b.ram.position.y = 3.4; var q: Tween = b.ram.create_tween(); q.tween_property(b.ram, "position:y", 0.75, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				q.tween_callback(_stamp.bind(b, old))
				q.tween_interval(0.12); q.tween_property(b.ram, "position:y", 3.4, 0.3); q.tween_callback(func(): b.ram.visible = false); m.note("+%d" % (e.cap * 10), position + b.g.position + Vector3(0, 3.4, 0))
			"wrong", "spill":
				var o: Node3D = things[e.item.id]; things.erase(e.item.id); var bad: bool = e.type == "wrong"; var to: Vector3 = bins[e.mat].g.position + Vector3(0, 3, 0) if bad else Vector3(HALF + 1.6, LOW, 2.5); shake = 0.7; m.sfx.file("slam", 0.35, 0.6); Input.vibrate_handheld(80)
				m.note({"battery": Lang.t("Batterie!"), "yogurt": Lang.t("Erst trennen!")}.get(e.item.kind, Lang.t("Falsche Tonne!")) if bad else Lang.t("Verpasst!"), position + (to if bad else Vector3(HALF - 1.2, 1.6, 0)))
				_fly(o, to, 1.4, 0.25, func(): _fly(o, to + Vector3(1.5, -6, 5), 2.5, 0.6, o.queue_free) if bad else o.queue_free())
			"hazard", "cash": var o: Node3D = things[e.item.id]; things.erase(e.item.id); m.sfx.fx("cash" if e.type == "cash" else "start"); m.city.burst(position + o.position, m.GOLD if e.type == "cash" else ["#ff7a12", "#ffffff"], 20, 5); m.note(Lang.t("+%d Münzen") % Sort.CASH if e.type == "cash" else Lang.t("Sicher!"), position + o.position + Vector3(0, 1, 0)); _fly(o, o.position + Vector3(0, 7, -3), 1.0, 0.5, o.queue_free)
			"split": things[e.item.id].mesh = City.model("item_cup"); m.sfx.fx("start"); m.city.burst(position + things[e.item.id].position, ["#ffffff", "#ff3f7a"], 14, 4)
			"won", "lost":
				var c := s.coins(); prize = ceilf(maxf(c, Rules.rate(m.w, false) * c * 1.2)); m.w.coins += prize; m.w.earned += prize; ending = 1.1; m.stats.event("tap", "Schicht gewonnen" if e.type == "won" else "Schicht verloren", m.w)
				if e.type == "won": m.w.stars[level] = maxi(m.w.stars[level], s.stars()); m.w.shifts += 1; Rules.tally(m.w, "shift"); m.sfx.fx("won"); m.city.burst(position + Vector3(0, 2, 0), m.PARTY, 110, 10)
				m.store()
	s.events.clear(); _labels()
func input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch and e.pressed) or mode != "play" or m.N.box.visible: return
	H.tip.visible = H.tip.visible and s.done < 3; var best := -1; var near := 52.0
	for it in s.belt: if it.kind in ["battery", "yogurt", "cash"]: var d: float = m.screen(position + Vector3(_x(it.x), 0.5, 0)).distance_to(e.position); if d < near: near = d; best = it.id
	if best >= 0: s.tap_item(best); _events(); return
	if e.position.y < m.screen(position + Vector3(0, -0.7, 0.9)).y: return # auf dem Band selbst passiert sonst nichts
	var mat := ""; near = 1e9
	for q in bins: var d: float = absf(m.screen(position + bins[q].g.position + Vector3(0, 1.3, 0)).x - e.position.x); if d < near: near = d; mat = q
	s.tap_bin(mat); _events()
func step(dt: float) -> void:
	if mode == "play" or mode == "end":
		var fast: bool = s.status == "play" and not m.N.box.visible; if fast or s.status != "play": s.step(dt)
		if s.events.size(): _events()
		if fast: roll += dt * s.speed / s.lv[1] * (HALF * 2 - 0.25); belt.set_shader_parameter("shift", fmod(roll * 20 / (HALF * 2 + 0.2), 1.0))
		if ending > 0: ending -= dt; if ending <= 0: _end()
		H.score.text = "%d" % s.score; H.bar.value = float(s.done) / s.total; for i in 3: H.hearts[i].modulate.a = 1.0 if i < s.lives else 0.22
	for it in s.belt:
		if not things.has(it.id): things[it.id] = put("item_" + it.kind, self, Vector3.ZERO, 0.95); things[it.id].rotation.y = it.id * 1.3
		var o: Node3D = things[it.id]; var special: bool = it.kind in ["battery", "yogurt", "cash"]; o.position = Vector3(_x(it.x), 0.06 + (absf(sin(m.city.t * 6)) * 0.16 if special else 0.0), 0); o.scale = Vector3.ONE * 0.95 * minf(1, it.x * 14 + 0.05)
	var f = s.front() if mode == "play" else null; if f != null and things.has(f.id): things[f.id].scale = Vector3.ONE * (1.08 + sin(m.city.t * 9) * 0.05)
	for b in bins.values(): b.hop = maxf(0, b.hop - dt * 4); b.g.scale = Vector3(1 + b.hop * 0.05, 1 - sin(b.hop * PI) * 0.07, 1 + b.hop * 0.05) * b.size
	_camera(dt)
func _fit() -> void: # Abstand und Höhe so, dass Tonnen und Band die Breite füllen und unten sitzen
	var cam: Camera3D = m.cam; var a: float = minf(m.view().aspect(), 0.64); var pitch := 0.45; var dir := Vector3(0, sin(pitch), cos(pitch)); var c := Vector3(0, LOW + 1.4, BZ + 0.7); far = 4.3 / (tan(deg_to_rad(cam.fov) / 2) * a); var v: Vector2 = m.view()
	for k in 5:
		var lo := -4.0; var hi := 16.0
		for i in 18:
			mid = (lo + hi) / 2; _aim(c + Vector3(0, mid, 0), dir); if cam.unproject_position(position + Vector3(0, LOW - 0.15, BZ + 0.8)).y < v.y * 0.955: lo = mid
			else: hi = mid
		var w := maxf(cam.unproject_position(position + Vector3(4.32, LOW + 1, BZ + 0.7)).x, cam.unproject_position(position + Vector3(4.75, 0, 0.8)).x) - v.x / 2; far *= w / (v.y * a / 2) / 0.97
	fitted = v
func _aim(c: Vector3, dir: Vector3) -> void: m.cam.position = position + c + dir * far; m.cam.look_at(position + c)
func _camera(dt: float) -> void:
	if fitted != m.view(): _fit()
	shake = maxf(0, shake - dt * 4); _aim(Vector3(0, LOW + 1.4 + mid, BZ + 0.7), Vector3(0, sin(0.45), cos(0.45))); m.cam.position += Vector3(sin(m.city.t * 70), cos(m.city.t * 57), 0) * shake * 0.12; m.city.sun.directional_shadow_max_distance = far * 1.6
