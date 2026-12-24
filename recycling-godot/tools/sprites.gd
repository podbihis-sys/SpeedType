extends Node
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(512, 512); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0, 0, 0, 0); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.75; vp.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -35, 0); sun.light_energy = 0.9; vp.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = 0.1; cam.far = 200; vp.add_child(cam); cam.make_current()
	var c := City.new(); var look := c._mat(int(OS.get_environment("RC_ROW")))
	for q in OS.get_environment("RC_SPR").split(";"):
		var f := q.split(","); var g := Node3D.new(); vp.add_child(g); var box := AABB(); var first := true
		for n in f[0].split("+"): var m := MeshInstance3D.new(); m.mesh = City.model(n); m.material_override = look; g.add_child(m); box = m.mesh.get_aabb() if first else box.merge(m.mesh.get_aabb()); first = false
		g.rotation.y = deg_to_rad(float(f[1])); var pitch := deg_to_rad(float(f[2])); var r := box.size.length() / 2; var mid := g.basis * box.get_center()
		cam.size = r * 2.05; cam.position = mid + Vector3(0, sin(pitch), cos(pitch)) * 60; cam.look_at(mid)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("RC_OUT"), f[3]]); g.queue_free()
	c.free(); get_tree().quit()
