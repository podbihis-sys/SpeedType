extends SceneTree
# Sendet echte Ereignisse an einen Testserver: RC_URL=http://127.0.0.1:8099 godot --headless --path . -s res://test/send.gd
func _init(): run()
func run():
	await process_frame; Stats.URL = OS.get_environment("RC_URL"); Stats.KEY = "test"; var s := Stats.new(); root.add_child(s); s.setup("")
	s.event("tour", "Schritt 1"); var before: int = s.d.queue.size(); s.allow(true); s.event("tap", "Halle", {world = 2, quest = 7}); s.event("buy_done", "Geldsack", {}, 4.99); s.d.queue.append({name = "tap", at = "2020-01-01T00:00:00Z"}); s.next = 0.0
	await create_timer(2.0).timeout; var sent: bool = s.d.queue.is_empty(); s.event("tap", "Karte"); s.allow(false); var kept: int = s.d.queue.size() + s.early.size(); s.event("tap", "nach dem Nein"); print("OK" if before == 0 and sent and kept == 0 and s.d.queue.is_empty() else "FEHLER %s %s %s" % [before, sent, kept]); quit()
