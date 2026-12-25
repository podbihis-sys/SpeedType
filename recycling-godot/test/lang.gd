extends SceneTree
# Prüft die Übersetzungen: jeder Text im Spiel hat in jeder Sprache eine Fassung mit denselben Platzhaltern
func _init():
	var all := {}; var re := RegEx.create_from_string("Lang\\.t\\(\"([^\"]*)\"\\)")
	for f in DirAccess.get_files_at("res://game"): if f.ends_with(".gd"): for m in re.search_all(FileAccess.get_file_as_string("res://game/" + f)): all[m.get_string(1).c_unescape()] = f
	var M = load("res://game/main.gd").get_script_constant_map(); var add := func(l): for s in l: all[s] = "Liste"
	add.call(M.FOLK + M.BINS + M.QUIZ.map(func(q): return q[0]) + M.TOUR.map(func(q): return q[0])); add.call(["Frau Goldmann", "Herr Reich", "Frau Okoye", "Feuerwehrfrau Lea", "Polizist Cem", "Hallen", "Technik", "Park", "Welten", "Shop"])
	for q in Rules.WORLDS: add.call(q.halls + [q.name, q.perk])
	for q in Rules.TOWNS + Land.STREETS: add.call(q)
	add.call((Rules.MACH + Rules.DECO).map(func(q): return q[0]) + Rules.DEALS.map(func(q): return q[1]) + Rules.SIDE.map(func(q): return q[2]) + Rules.QUESTS.filter(func(q): return q[4]).map(func(q): return q[4]) + Rules.WHEEL.filter(func(q): return q[1] != "coins").map(func(q): return q[0]))
	add.call(Weekly.LIST.map(func(q): return q[0]) + Weekly.LIST.map(func(q): return q[4]) + Weekly.WAYS.map(func(q): return q[1])); add.call(Sort.NAMES + Sort.HELP.map(func(q): return q[2]) + Sort.LEVELS.map(func(q): return q[9]) + load("res://game/intro.gd").get_script_constant_map().TIPS); add.call(JSON.parse_string(FileAccess.get_file_as_string("res://models/info.json")).themes.map(func(q): return q.park))
	if OS.has_environment("RC_KEYS"): FileAccess.open(OS.get_environment("RC_KEYS"), FileAccess.WRITE).store_string(JSON.stringify(all.keys(), " ")); print(all.size(), " Texte"); quit(); return
	var bad := 0; var ph := RegEx.create_from_string("%[-0-9.]*[sdf%]"); var marks := func(s): return ph.search_all(s).map(func(m): return m.get_string())
	for q in Lang.ALL: if q[0] != "de":
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://lang/%s.json" % q[0]))
		for s in all: if not d.has(s): bad += 1; print(q[0], " fehlt: ", s)
		for s in d: if not all.has(s): print(q[0], " unbenutzt: ", s)
		for s in d: if marks.call(s) != marks.call(d[s]): bad += 1; print(q[0], " Platzhalter: ", s)
	print("Texte ", all.size(), ", FEHLER: ", bad); quit(bad)
