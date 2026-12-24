class_name Stats
extends Node
# Zählt ohne Namen, was angetippt, gekauft und als Werbung geschaut wird.
# Auf dem Gerät immer; an den Server nur, wenn URL und KEY gesetzt sind und der Spieler zugestimmt hat.
static var URL := ""  # z. B. https://xyz.supabase.co/rest/v1/events
static var KEY := ""  # öffentlicher Schlüssel, darf nur Zeilen anlegen (siehe admin/schema.sql)
const VERSION := "0.3"
var path := "user://stats.json"
var d := {}
var http: HTTPRequest
var busy := false
var next := 30.0
var dirty := 0.0

func setup(file := "user://stats.json") -> void:
	path = file; d = {}
	if path and FileAccess.file_exists(path): var q = JSON.parse_string(FileAccess.get_file_as_string(path)); if q is Dictionary: d = q
	for k in ["count", "sum"]: if not d.get(k) is Dictionary: d[k] = {}
	for k in ["log", "queue"]: if not d.get(k) is Array: d[k] = []
	if not d.get("id") is String: d.id = _uuid()
	if not d.get("minutes") is float: d.minutes = 0.0
	if not d.get("ok") is float: d.ok = 0.0 # 0 nicht gefragt, 1 ja, 2 nein
	http = HTTPRequest.new(); http.timeout = 15; add_child(http); http.request_completed.connect(_sent)
static func _uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16); b[6] = b[6] & 0x0f | 0x40; b[8] = b[8] & 0x3f | 0x80; var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20)]
static func online() -> bool: return URL != "" and KEY != ""
func ask_needed() -> bool: return online() and d.ok == 0
func allow(yes: bool) -> void:
	d.ok = 1.0 if yes else 2.0
	if not yes: d.queue.clear(); d.id = _uuid() # Widerruf: nichts Offenes senden, Kennung wegwerfen
	store()
# name: start, tap, ad_offer, ad_done, ad_cancel, buy_offer, buy_done, buy_cancel, tour, world
func event(name_: String, detail := "", w := {}, value := 0.0) -> void:
	var k := "%s|%s" % [name_, detail]; d.count[k] = d.count.get(k, 0.0) + 1; if value: d.sum[k] = d.sum.get(k, 0.0) + value
	var e := {name = name_, detail = detail.left(40), value = value, minute = int(d.minutes), world = int(w.get("world", 0)), quest = int(w.get("quest", 0))}
	if name_.begins_with("ad_") or name_.begins_with("buy_"):
		var l := e.duplicate(); l.at = Time.get_unix_time_from_system(); d.log.append(l); if d.log.size() > 200: d.log.pop_front()
	if online() and d.ok == 1:
		e.player = d.id; e.version = VERSION; e.at = Time.get_datetime_string_from_system(true) + "Z"; d.queue.append(e); if d.queue.size() > 500: d.queue.pop_front()
	if dirty <= 0: dirty = 5.0
func amount(name_: String, detail := "") -> int:
	if detail: return int(d.count.get("%s|%s" % [name_, detail], 0))
	var n := 0; for k in d.count: if k.begins_with(name_ + "|"): n += int(d.count[k])
	return n
# Häufigste zuerst: [[Bezeichnung, Anzahl], …]
func top(name_: String) -> Array:
	var l := []; for k in d.count: if k.begins_with(name_ + "|"): l.append([k.substr(name_.length() + 1), int(d.count[k])])
	l.sort_custom(func(a, b): return a[1] > b[1]); return l
func store() -> void:
	if not path: return
	var f := FileAccess.open(path, FileAccess.WRITE); if f: f.store_string(JSON.stringify(d))
func clear() -> void: d.count = {}; d.sum = {}; d.log = []; store()
func _process(dt: float) -> void:
	d.minutes += dt / 60; if dirty > 0: dirty -= dt; if dirty <= 0: store()
	next -= dt; if next > 0 or busy or not online() or d.ok != 1 or d.queue.is_empty(): return
	next = 60; busy = true; http.set_meta("n", mini(100, d.queue.size()))
	if http.request(URL, ["Content-Type: application/json", "apikey: " + KEY, "Prefer: return=minimal"], HTTPClient.METHOD_POST, JSON.stringify(d.queue.slice(0, 100))) != OK: busy = false
func _sent(result: int, code: int, _h, _b) -> void:
	busy = false; if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code > 299: next = 300; return # später noch einmal
	d.queue = d.queue.slice(http.get_meta("n")); store()
