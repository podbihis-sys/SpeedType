extends SceneTree
# Baut aus tools/raw/models.* fertige Godot-Netze: godot --headless --path . -s res://tools/build_models.gd
const WATER := ["#21b6e6", "#22b8f0", "#35b9dd", "#a9dcf2"]
const GLASS := ["#9be4ff", "#7fc4e6", "#bfe9ff", "#5f7f96", "#e6f6ff", "#7fd4f5"]
const WARM := ["#ffd98a", "#fff1c4", "#fff0b0"]
const HALLS := ["#2f86ea", "#f0502f", "#ffbf1f", "#23b567", "#7a5cf0", "#19b3c9", "#6b7a8c", "#c98545", "#ff4f86", "#e9eef2", "#ffd02e", "#1c4fa8"]
func _init():
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/raw/models.json")); var bin := FileAccess.get_file_as_bytes("res://tools/raw/models.bin"); var pal: Array = info.palette
	for t in info.themes: for k in ["pad", "wild"]: if not pal.has(t[k]): pal.append(t[k])
	assert(pal.size() <= 512)
	var img := Image.create(512, 8, false, Image.FORMAT_RGB8)
	for i in pal.size():
		var hex: String = pal[i]
		for r in 6:
			var c := hex; if r < 5: c = info.themes[r].swap.get(hex, hex)
			if hex.begins_with("#0100") and hex != "#01002f": var h := ("0x" + hex.substr(5)).hex_to_int() - 16; c = info.themes[r].halls[h] if r < 5 and r > 0 else HALLS[h]
			img.set_pixel(i, r, Color(c))
	img.save_png("res://models/palette.png")
	var grass := {}; for t in info.themes: grass[t.grass] = 8.0; grass[t.ground] = 9.0
	var total := 0
	for m in info.meshes:
		var n := int(m[1]); var f := bin.slice(int(m[3]), int(m[3]) + n * 32).to_float32_array(); var ix := bin.slice(int(m[3]) + n * 32, int(m[3]) + n * 32 + int(m[2]) * 4).to_int32_array()
		var pos := PackedVector3Array(); var nor := PackedVector3Array(); var uv := PackedVector2Array(); pos.resize(n); nor.resize(n); uv.resize(n)
		for i in n:
			var o := i * 8; var hex: String = pal[int(f[o + 6])]; var k := f[o + 7]
			if m[0].begins_with("ground"): k = grass.get(hex, 5.0 if WATER.has(hex) else 0.0)
			elif WATER.has(hex): k = 5.0
			elif GLASS.has(hex): k = 6.0
			elif WARM.has(hex): k = 7.0
			pos[i] = Vector3(f[o], f[o + 1], f[o + 2]); nor[i] = Vector3(f[o + 3], f[o + 4], f[o + 5]); uv[i] = Vector2((f[o + 6] + 0.5) / 512, (k + 0.5) / 16)
		for i in range(0, ix.size(), 3): var t := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t # Godot dreht andersherum
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pos; a[Mesh.ARRAY_NORMAL] = nor; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if not m[0].begins_with("world") and not m[0].begins_with("ground") else 0)
		if n > 900 and not m[0].begins_with("world"): im.generate_lods(35, 0, [])
		var mesh := im.get_mesh(); ResourceSaver.save(mesh, "res://models/%s.res" % m[0], ResourceSaver.FLAG_COMPRESS); total += n
	info.wall = pal.find("#01002f"); info.erase("meshes"); info.erase("palette"); info.pads = info.themes.map(func(t): return [pal.find(t.pad), pal.find(t.wild)]); for t in info.themes: t.erase("swap"); t.erase("halls")
	var o := FileAccess.open("res://models/info.json", FileAccess.WRITE); o.store_string(JSON.stringify(info)); print("fertig, Punkte: ", total); quit()
