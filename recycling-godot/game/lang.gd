class_name Lang
# Sprache des Spiels. Deutsch steht im Code, andere Sprachen in lang/<Kürzel>.json (deutscher Text -> Übersetzung).
# Neue Sprache: Datei anlegen und hier eintragen. test/lang.gd prüft, ob etwas fehlt.
const ALL := [["de", "Deutsch"], ["en", "English"]]
static var code := _find()
static var words := _load()
static func _find() -> String:
	var c := OS.get_environment("RC_LANG"); if c: return c
	if FileAccess.file_exists("user://lang.txt"): c = FileAccess.get_file_as_string("user://lang.txt").strip_edges()
	else: c = OS.get_locale_language()
	return c if ALL.any(func(q): return q[0] == c) else "en"
static func _load() -> Dictionary: return {} if code == "de" else JSON.parse_string(FileAccess.get_file_as_string("res://lang/%s.json" % code))
static func use(c: String) -> void:
	code = c; words = _load(); if OS.has_environment("RC_TEST"): return
	var f := FileAccess.open("user://lang.txt", FileAccess.WRITE); if f: f.store_string(c)
	if OS.has_feature("web"): JavaScriptBridge.eval("try{localStorage.setItem('rc_lang','%s')}catch(e){}" % c)
static func t(s: String) -> String: return words.get(s, s)
static func dec(s: String) -> String: return s.replace(".", ",") if code == "de" else s # Komma oder Punkt
static func euro(s: String) -> String: return s if code == "de" else "€" + s.replace(" €", "").replace(",", ".")
const UNITS := {"Mio." = "M", "Mrd." = "B", "Bio." = "T", "Brd." = "Qa", "Trio." = "Qi", "Trd." = "Sx", "Quad." = "Sp"}
static func number(s: String) -> String: # deutsche Zahl umschreiben: 1,08 Mio. -> 1.08 M
	if code == "de": return s
	var l := s.split(" "); l[0] = l[0].replace(".", "_").replace(",", ".").replace("_", ","); return l[0] if l.size() == 1 else l[0] + " " + UNITS[l[1]]
