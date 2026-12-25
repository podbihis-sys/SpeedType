class_name Net
extends Node
# Weiß, ob das Gerät gerade Internet hat. Ohne Internet läuft das Spiel weiter, aber ohne Werbung, Investoren, Extra-Münzen und Shop.
# Im Browser sagt es der Browser selbst. In der App wird alle paar Sekunden eine leere Seite von Google abgefragt, ohne Angaben zum Spieler.
const CHECK := "https://connectivitycheck.gstatic.com/generate_204" # antwortet mit 204; WLAN-Anmeldeseiten antworten anders
signal changed
var on := false
var known := false
var fixed := false # im Test von Hand gesetzt
var next := 0.0
var http: HTTPRequest
var browser = JavaScriptBridge.get_interface("navigator") if OS.has_feature("web") else null
func _ready() -> void:
	if not browser: http = HTTPRequest.new(); http.timeout = 5; http.max_redirects = 0; add_child(http); http.request_completed.connect(func(result, code, _h, _b): put(result == HTTPRequest.RESULT_SUCCESS and code == 204))
func put(v: bool) -> void:
	next = 25.0 if v else 6.0
	if known and v == on: return
	on = v; known = true; changed.emit()
func _process(dt: float) -> void:
	if fixed: return
	if browser: put(browser.onLine != false); return
	next -= dt; if next > 0: return
	next = 10; if http.request(CHECK, [], HTTPClient.METHOD_HEAD) != OK: put(false)
