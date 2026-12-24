class_name Wheel
extends Control
# Glücksrad mit acht gleich großen Feldern. Der Gewinn steht vor dem Drehen fest, das Rad hält genau dort
const COLORS := ["#ff8f1c", "#7a3df0", "#23b567", "#2f86ea", "#ff4f86", "#ffc021", "#19b3c9", "#e0402c"]
var texts := []
var turn := 0.0
func _init() -> void: custom_minimum_size = Vector2(300, 318); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
func spin(k: int, done: Callable) -> void:
	var n := texts.size(); var aim := -(k + 0.5) * TAU / n; var from := fmod(turn, TAU); aim = from + fposmod(aim - from, TAU) + TAU * 5
	var q := create_tween(); q.tween_method(func(a): turn = a; queue_redraw(), from, aim, 3.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT); q.tween_interval(0.35); q.tween_callback(done)
func _draw() -> void:
	var c := Vector2(150, 166); var n := texts.size(); if not n: return
	draw_circle(c, 146, Kit.INK)
	for i in n:
		var l := PackedVector2Array([c]); for k in 9: l.append(c + Vector2.from_angle(turn - PI / 2 + TAU * (i + k / 8.0) / n) * 138)
		draw_colored_polygon(l, Color(COLORS[i % 8])); var a := turn - PI / 2 + TAU * (i + 0.5) / n; var s := Kit.bold.get_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_set_transform(c + Vector2.from_angle(a) * 84, a); draw_string_outline(Kit.bold, Vector2(-s.x / 2, 5), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Kit.INK); draw_string(Kit.bold, Vector2(-s.x / 2, 5), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE); draw_set_transform(Vector2.ZERO)
	draw_circle(c, 24, Kit.INK); draw_circle(c, 17, Kit.SUN); draw_colored_polygon([c + Vector2(-15, -160), c + Vector2(15, -160), c + Vector2(0, -126)], Color.WHITE)
