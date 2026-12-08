extends SceneTree
## Development aid: renders one recipe group as voxels from a few angles.
##   tools/xrun.sh 960x540 -s tools/preview.gd -- --what=house --out=/tmp/x

var out := "/tmp"
var what := "house"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--what="):
			what = a.substr(7)
	_run.call_deferred()


func _add(parts: Array, vs: float, pos := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxBake.mesh_now(parts, vs)
	mi.position = pos
	root.add_child(mi)


func _run() -> void:
	VoxBake.use_disk = false
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#2a2622")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.58, 0.55)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -130, 0)
	sun.shadow_enabled = true
	sun.light_energy = 2.0
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	var t0 := Time.get_ticks_msec()
	var focus := Vector3(0, 2, 0)
	var dist := 16.0
	match what:
		"house", "thatch", "slate":
			var spec := {"w": 7.0, "d": 5.0, "h": 3.0, "roof": "shingle" if what == "house" else what, "chimney": 1.8, "seed": 3,
				"walls": {"front": {"door": -1.2, "windows": [1.6]}, "left": {"windows": [0.0]}, "back": {"windows": [-1.5]}}}
			var b := Buildings.build(spec)
			for g in ["shell_low", "shell_up", "roof", "floor"]:
				_add(b[g], 1.0 / 24.0 if g != "roof" else 1.0 / 24.0)
		_:
			var parts := VillageProps.build(what, {"seed": 2})
			_add(parts, VillageProps.vox_size(what))
			var ab := AABB()
			for p in parts:
				ab = ab.merge(Voxelizer.part_aabb(p))
			focus = ab.get_center()
			dist = maxf(3.0, ab.size.length() * 1.6)
	print("built in ms ", Time.get_ticks_msec() - t0)
	var i := 0
	for yaw in [30.0, 150.0, 250.0]:
		var p := 35.0
		cam.position = focus + Vector3(sin(deg_to_rad(yaw)) * cos(deg_to_rad(p)), sin(deg_to_rad(p)), cos(deg_to_rad(yaw)) * cos(deg_to_rad(p))) * dist
		cam.look_at(focus)
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/prev_%s_%d.png" % [out, what, i])
		i += 1
	quit()
