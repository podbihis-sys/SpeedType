extends Node
# Bilder der Start-Show in der App: RC_OUT=Ordner RC_AT="0.5,5.1" godot --path . res://test/intro.tscn
func _ready() -> void:
	var i = load("res://game/intro.tscn").instantiate(); add_child(i); i.set_process(false); i.song.stop()
	for t in OS.get_environment("RC_AT").split(","): i.t = float(t); i.queue_redraw(); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/app%s.png" % [OS.get_environment("RC_OUT"), t])
	i.t = 13.5; i.set_process(true); var t0 := Time.get_ticks_msec(); while is_instance_valid(i): await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/app_spiel.png" % OS.get_environment("RC_OUT")); var m = get_tree().current_scene
	print("Übergabe nach ", Time.get_ticks_msec() - t0, " ms, Lied läuft ", m.sfx.tune.playing, ", stumm schaltet ", (func(): m.sfx.on = false; return m.sfx.tune.stream_paused).call()); get_tree().quit()
