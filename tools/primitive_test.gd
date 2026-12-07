extends SceneTree
## Dev check: every shape-part type in both builders, side by side.
##   xvfb-run -a godot --path . --resolution 1280x720 -s tools/primitive_test.gd -- --out=/tmp/p.png
func _init() -> void:
	var out := "user://primitive_test.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	var parts := [
		P.box(Vector3(0.4, 0.3, 0.3), Vector3(-1.2, 0.15, 0), "wood", null, Vector3(0, 20, 0), 0.03),
		P.cyl(0.18, 0.4, Vector3(-0.6, 0, 0), "stone"),
		P.sph(0.2, Vector3(0, 0.2, 0), "skin"),
		P.lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.21, 0.2), Vector2(0.17, 0.4), Vector2(0, 0.4)], Vector3(0.6, 0, 0), "wood_dark"),
		P.limb(Vector3(1.1, 0.05, 0), Vector3(1.3, 0.45, 0), 0.08, 0.04, "cloth", "#6a3030"),
		P.torus(0.15, 0.04, Vector3(-1.2, 0.6, 0.0), "iron", null, Vector3(90, 0, 0)),
		P.ext([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.2, 0.25), Vector2(0, 0.35), Vector2(-0.2, 0.25)], 0.05, Vector3(-0.6, 0.5, 0), "paint"),
		P.blade(0.5, 0.06, 0.012, 0.1, Vector3(0, 0.5, 0), "steel", null, Vector3(0, 0, -30)),
		P.box(Vector3(0.2, 0.1, 0.2), Vector3(0.6, 0.55, 0), "glow"),
	]
	var a := MeshInstance3D.new(); a.mesh = Mesh3DBuilder.build(parts); a.position = Vector3(0, 0, 0.8); root.add_child(a)
	var t0 := Time.get_ticks_msec()
	var g := Voxelizer.build(parts, 1.0 / 32.0)
	var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/voxel_surface.gdshader")
	var b := MeshInstance3D.new(); b.mesh = VoxelMesher.build_mesh(g, vm); b.position = Vector3(0, 0, -0.4); root.add_child(b)
	print("voxels ", g.count(), " in ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new(); root.add_child(cam); cam.look_at_from_position(Vector3(0.8, 1.2, 2.0), Vector3(0, 0.2, 0.2))
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; root.add_child(sun); sun.rotation_degrees = Vector3(-50, 30, 0)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.2, 0.2, 0.22)
	root.add_child(env)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
