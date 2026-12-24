class_name Kit
# Bausteine der Bedienung: Farben, Knöpfe, Tafeln
const INK := Color("#2b1b3d")
const PAPER := Color("#fff6e3")
const SUN := Color("#ffc72e")
const GREEN := Color("#1b9e45")
const VIOLET := Color("#7a3df0")
const RED := Color("#e0402c")
const SOFT := Color("#ead9b4")
const BROWN := Color("#7a5a30")
static var title: Font = preload("res://fonts/LilitaOne-Regular.ttf")
static var bold: Font = _bold()
static func _bold() -> Font: var f := FontVariation.new(); f.base_font = preload("res://fonts/Nunito.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 850}; return f
static func style(c: Color, r := 16, depth := 0, pad := Vector2(12, 8), border := Color(0, 0, 0, 0), shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.content_margin_left = pad.x; s.content_margin_right = pad.x; s.content_margin_top = pad.y; s.content_margin_bottom = pad.y + depth; s.anti_aliasing_size = 0.7
	if depth: s.border_color = c.darkened(0.28); s.border_width_bottom = depth; s.border_blend = false
	if border.a: s.border_color = border; s.set_border_width_all(3)
	if shadow: s.shadow_color = Color(0.1, 0.05, 0.2, 0.28); s.shadow_size = shadow; s.shadow_offset = Vector2(0, shadow * 0.5)
	return s
static func label(t: String, size := 15, c := INK, f: Font = null) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else bold); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func wrap(t: String, size := 15, c := INK) -> Label: var l := label(t, size, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
static func button(t: String, c: Color, fn: Callable, size := 15, ink := Color.WHITE, f: Font = null) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", f if f else bold); b.add_theme_font_size_override("font_size", size); paint(b, c, ink); b.custom_minimum_size.y = 46; b.pressed.connect(fn)
	b.button_down.connect(func(): b.pivot_offset = b.size / 2; b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.95, 0.05)); b.button_up.connect(func(): b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.18)); return b
static func paint(b: Button, c: Color, ink := Color.WHITE) -> void:
	if b.has_meta("c") and b.get_meta("c") == c: return
	b.set_meta("c", c); var s := style(c, 15, 4, Vector2(12, 7)); var p := style(c.darkened(0.06), 15, 2, Vector2(12, 8)); b.add_theme_stylebox_override("normal", s); b.add_theme_stylebox_override("hover", s); b.add_theme_stylebox_override("pressed", p); b.add_theme_stylebox_override("disabled", style(SOFT, 15, 4, Vector2(12, 7)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", BROWN)
static func panel(c: Color, r := 20, pad := Vector2(14, 12), shadow := 6, border := Color(0, 0, 0, 0)) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", style(c, r, 0, pad, border, shadow)); return p
static func row(gap := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", gap); h.mouse_filter = Control.MOUSE_FILTER_PASS; return h
static func col(gap := 6) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", gap); v.mouse_filter = Control.MOUSE_FILTER_PASS; return v
static func icon(n: String, size := 26, c := Color.WHITE) -> TextureRect: var t := TextureRect.new(); t.texture = load("res://icons/%s.svg" % n); t.custom_minimum_size = Vector2(size, size); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
static func bar(c: Color, h := 9) -> ProgressBar: var p := ProgressBar.new(); p.show_percentage = false; p.max_value = 1; p.step = 0; p.custom_minimum_size.y = h; p.add_theme_stylebox_override("background", style(Color("#e2d2ab"), h / 2, 0, Vector2.ZERO)); p.add_theme_stylebox_override("fill", style(c, h / 2, 0, Vector2.ZERO)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
static func dot() -> Panel: var p := Panel.new(); p.add_theme_stylebox_override("panel", style(Color("#ff4a34"), 9, 0, Vector2.ZERO, Color.WHITE)); p.size = Vector2(18, 18); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.visible = false; return p
