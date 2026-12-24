class_name Sfx
extends Node
# Töne: Aufnahmen (CC0) plus ein selbst erzeugter Marimba-Klang, dazu leise Hintergrundmusik
const PENTA := [0, 2, 4, 7, 9]
var on := true
var pool: Array[AudioStreamPlayer] = []
var wood: AudioStreamWAV
var beat := 0.0
var note := 0
func _ready() -> void:
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	wood = AudioStreamWAV.new(); wood.format = AudioStreamWAV.FORMAT_16_BITS; wood.mix_rate = 22050; var d := PackedByteArray(); d.resize(22050)
	for i in 11025:
		var s := i / 22050.0; var v := (sin(TAU * 523.25 * s) * exp(-s * 9) + 0.35 * sin(TAU * 523.25 * 3.93 * s) * exp(-s * 26) + 0.12 * sin(TAU * 523.25 * 9.2 * s) * exp(-s * 50)) * minf(1, s * 600) * 0.62
		d.encode_s16(i * 2, int(clampf(v, -1, 1) * 32000))
	wood.data = d
func _play(s: AudioStream, vol: float, rate := 1.0, after := 0.0) -> void:
	if not on: return
	if after > 0: await get_tree().create_timer(after).timeout
	for p in pool: if not p.playing: p.stream = s; p.volume_db = linear_to_db(vol); p.pitch_scale = rate; p.play(); return
func hit(midi: int, vol := 0.2, after := 0.0) -> void: _play(wood, vol, 2.0 ** ((midi - 72) / 12.0), after)
func file(n: String, vol := 0.5, rate := 1.0, after := 0.0) -> void: _play(load("res://sounds/%s.mp3" % n), vol, rate, after)
func fx(n: String) -> void:
	match n:
		"tap": hit(76, 0.2)
		"start": file("metal2", 0.35); hit(79, 0.2); hit(86, 0.2, 0.08)
		"cash": file("bell", 0.3, 1.5); for i in 3: hit([88, 91, 96][i], 0.15, i * 0.05)
		"land": file("slam", 0.55, 0.7); file("bell", 0.28, 1.2, 0.05)
		"won": for i in 7: hit([60, 64, 67, 72, 76, 79, 84][i], 0.3, 0.05 + i * 0.085)
		"turbo": for i in 4: hit([72, 76, 79, 84][i], 0.2, i * 0.06)
		"air": file("air", 0.5)
		"siren": for i in 6: hit([69, 74][i % 2], 0.4, i * 0.3)
func _process(dt: float) -> void:
	beat += dt; if beat < 0.42 or not on: return
	beat = 0.0; note += 1; var bar := (note / 8) % 4; var root: int = [48, 45, 41, 43][bar]
	if note % 4 == 0: hit(root + 12, 0.09)
	if [1, 0, 1, 1, 0, 1, 0, 1][note % 8] and randf() < 0.8: hit(root + 24 + PENTA[(note * 3 + bar) % 5], 0.045)
