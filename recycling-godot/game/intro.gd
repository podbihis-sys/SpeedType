extends Control
# Start-Show der App: spielt intro/show.json im Takt des Intro-Liedes ab und baut am Schluss die Stadt auf.
# Im Browser läuft dieselbe Show schon beim Herunterladen (web/index.html), dort geht es hier gleich weiter.
const TIPS := ["Tippe eine Halle an, dann läuft sie los.", "Ein Automat lässt eine Halle von allein laufen.", "Deine Stadt verdient weiter, wenn du weg bist.", "In der Schicht sortierst du selbst am Band.", "Jede Welt hat eigene Hallen. Schau dir die Schrottwüste an!"]
var plan: Dictionary
var sheet: Texture2D
var song := AudioStreamPlayer.new()
var skip: Button
var mute := false
var t := 0.0
var end := false
var bold := Kit._bold()
var main: Node
var tune: AudioStreamPlayer
func _ready() -> void:
	if OS.has_feature("web"): get_tree().change_scene_to_file.call_deferred("res://game/main.tscn"); return
	set_anchors_preset(PRESET_FULL_RECT); plan = load("res://intro/show.json").data; sheet = load("res://intro/show.webp"); add_child(song)
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) if FileAccess.file_exists("user://save.json") else null
	mute = d is Dictionary and d.get("mute", false); song.stream = load("res://sounds/intro.ogg"); song.volume_db = -80.0 if mute else -1.0; song.play()
	if d is Dictionary and d.get("name", ""): skip = Kit.button("Überspringen", Color("#2b1b3dcc"), _stop, 12, Color.WHITE); add_child(skip); skip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 14); skip.position.y = 14 + DisplayServer.get_display_safe_area().position.y * size.y / maxf(1, DisplayServer.window_get_size().y)
	ResourceLoader.load_threaded_request("res://game/main.tscn")
func _stop() -> void: song.stop(); t = plan.len; skip.visible = false
func _process(dt: float) -> void:
	if not plan or end: return
	var heard := song.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() if song.playing else 0.0
	t = minf(plan.len, maxf(t, heard) if song.playing and absf(heard - t) < 0.5 else t + minf(dt, 0.1)); queue_redraw()
	if t > 13.95 and not main and not tune: # das Schlussbild steht, das Hintergrundlied beginnt: jetzt darf der Aufbau kurz haken
		if skip: skip.visible = false
		tune = Sfx.song(); get_tree().root.add_child(tune); tune.play(); tune.stream_paused = mute; await RenderingServer.frame_post_draw; main = (ResourceLoader.load_threaded_get("res://game/main.tscn") as PackedScene).instantiate(); main.process_mode = PROCESS_MODE_DISABLED; z_index = 100; get_tree().root.add_child(main); main.ui.get_parent().visible = false
	if t >= plan.len and main and main.is_node_ready():
		end = true; main.process_mode = PROCESS_MODE_INHERIT; await get_tree().create_timer(0.15).timeout; main.ui.get_parent().visible = true; main.sfx.music(tune); get_tree().current_scene = main; queue_free()
static func ease_of(u: float, e: int) -> float: # wie die Kurven im Browser
	match e:
		1: return 1 - pow(1 - u, 3)
		2: return u * u * u
		3: return 1 + 2.7 * pow(u - 1, 3) + 1.7 * pow(u - 1, 2)
		4: return smoothstep(0.0, 1.0, u)
	return u
static func at(k: Array, now: float) -> Array: # Lage zur Zeit now zwischen zwei Punkten
	var i := 1; while i < k.size() - 1 and k[i][0] < now: i += 1
	var a: Array = k[i - 1]; var b: Array = k[i]; var u := ease_of(clampf((now - a[0]) / maxf(b[0] - a[0], 1e-4), 0, 1), int(a[7])); return range(1, 7).map(func(n): return a[n] + (b[n] - a[n]) * u)
func _draw() -> void:
	if not plan: return
	var u := minf(size.x / plan.w, size.y / plan.h); var mid := size / 2
	for i in plan.bg.size(): # die neue Szene schiebt sich über die alte
		var g: Array = plan.bg[i]; if t < g[0] - 0.12 or (i + 1 < plan.bg.size() and t > plan.bg[i + 1][0] + 0.3): continue
		var v := 1.0 if not i else ease_of(clampf((t - g[0] + 0.12) / 0.28, 0, 1), 1); var o: Vector2 = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)][int(g[3])] * size * (1 - v)
		draw_rect(Rect2(o, size), Color(g[1])); draw_rect(Rect2(o + Vector2(0, mid.y + u * 76), Vector2(size.x, size.y)), Color(g[2]))
	for a in plan.actors:
		var q := at(a.k, t); if q[5] <= 0.01: continue
		var w: float = a.w * u; var r = plan.at.get(a.s); var h: float = w * r[3] / r[2] if r else a.h * u
		draw_set_transform(mid + Vector2(q[0] - plan.w / 2, q[1] - plan.h / 2) * u, deg_to_rad(q[4]), Vector2(q[2], q[3])); var box := Rect2(-w / 2, -h if a.foot else -h / 2, w, h)
		if r: draw_texture_rect_region(sheet, box, Rect2(r[0], r[1], r[2], r[3]), Color(1, 1, 1, clampf(q[5], 0, 1)))
		else: draw_rect(box, Color(a.c))
	draw_set_transform(Vector2.ZERO); var f: Font = bold; var y := size.y - u * 62; var l := minf(300 * u, size.x * 0.8); var x := mid.x - l / 2
	draw_style_box(_bar(Color("#2b1b3d66"), 9 * u), Rect2(x, y, l, 16 * u)); draw_style_box(_bar(Color("#ffc72e"), 9 * u), Rect2(x, y, maxf(16 * u, l * t / plan.len), 16 * u))
	draw_string(f, Vector2(0, y + 40 * u), "Tipp: " + TIPS[int(t / 4) % TIPS.size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(13 * u), Color.WHITE)
func _bar(c: Color, r: float) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(r)); return s
