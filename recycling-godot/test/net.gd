extends SceneTree
# Prüft die Erkennung in der App-Fassung am echten Netz: godot --headless --path . -s res://test/net.gd
func _init(): run()
func run():
	await process_frame; var n := Net.new(); root.add_child(n); var t := 0.0
	while not n.known and t < 12: await create_timer(0.2).timeout; t += 0.2
	print("bekannt ", n.known, " online ", n.on, " nach ", t); quit()
