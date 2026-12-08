extends SceneTree
## Pilot 002 measurements. One scenario per process (the scene reads it):
##   tools/xrun.sh 1280x720 -s tools/bench_village.gd -- --scenario=village --no-tilt --no-ui --out=docs/bench [--lodtest] [--toggles]
## Records, per case: wall frame time, renderer CPU / GPU time, draw calls,
## primitives (incl. shadow passes), memory; plus build/cache timings and
## the CPU cost of the simulation itself. --lodtest renders the same view
## with fine and coarse LOD forced at several distances and compares pixels.
## Never part of a build.

var out := "res://docs/bench"
var main: Node
var res := {}
var vp: RID
var do_lod := false
var do_toggles := false
var settle := 4
var frames := 6


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a == "--lodtest":
			do_lod = true
		elif a == "--toggles":
			do_toggles = true
		elif a.begins_with("--frames="):
			frames = int(a.substr(9))
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://src/village/village_main.tscn").instantiate()
	res["t_start"] = Time.get_ticks_msec()
	root.add_child(main)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _measure(name: String) -> Dictionary:
	await _wait(settle)
	var t := []
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		t.append((now - last) / 1000.0)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	t.sort()
	var r := {
		"frame_ms_median": t[t.size() / 2],
		"frame_ms_min": t[0],
		"render_cpu_ms": cpu / frames,
		"render_gpu_ms": gpu / frames,
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"video_mem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"static_mem_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"people_lod0": main.people.stats["lod0"],
		"people_lod1": main.people.stats["lod1"],
		"people_hidden": main.people.stats["hidden"],
		"tier": main.tier(),
	}
	res[name] = r
	printerr("%-28s %8.0f ms  cpu %7.1f  gpu %7.1f  draws %5d  prims %9d  vmem %6.0f MB  people %d/%d/%d" % [name, r["frame_ms_median"], r["render_cpu_ms"], r["render_gpu_ms"],
		r["draw_calls"], r["primitives"], r["video_mem_mb"], r["people_lod0"], r["people_lod1"], r["people_hidden"]])
	return r


func _view(f: Vector3, yaw: float, pitch: float, d: float) -> void:
	main.camrig.set_view(f, yaw, pitch, d, true)
	main.camrig.follow = null


func _night(on: bool) -> void:
	if main.lighting.night != on:
		main.toggle_night()
	main.lighting.snap()


func _open(id: String) -> void:
	var b: Building = main.village.by_id[id]
	var t0 := Time.get_ticks_msec()
	main.select(b)
	if b.interior == null:
		await b.opened
	res["open_ms_" + id] = Time.get_ticks_msec() - t0
	main.camrig.snap()
	await _wait(2)
	# the roof animation must have finished
	while b.open_k < 0.99:
		await process_frame


func _overview() -> void:
	var O: Dictionary = main.OVERVIEW
	_view(O["focus"], O["yaw"], O["pitch"], O["dist"])


func _street() -> void:
	_view(Vector3(0.5, 0.6, 10.5), 28.0, 36.0, 19.0)


func _run() -> void:
	if not main.ready_done:
		await main.built
	res["t_ready_ms"] = Time.get_ticks_msec() - int(res["t_start"])
	res["scenario"] = main.scenario
	res["voxbake"] = VoxBake.stats.duplicate()
	res["village"] = main.village.stats.duplicate()
	res["people_build_ms"] = main.people.stats["build_ms"]
	res["people"] = main.vsim.actors.size() + main.wsim.actors.size()
	res["buildings"] = main.village.all_buildings.size()
	var sb: Building = main.village.smithy
	res["house_tris"] = sb.stats.duplicate()
	vp = root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	printerr("ready in %d ms  voxbake %s" % [res["t_ready_ms"], str(VoxBake.stats)])
	_sim_cost()
	if "--ready-only" in OS.get_cmdline_user_args():
		await _open("smithy")
		await _open("tavern")
		res["voxbake_after_open"] = VoxBake.stats.duplicate()
		_save()
		printerr("cold: ready %d ms, open smithy %d ms, open tavern %d ms" % [res["t_ready_ms"], res["open_ms_smithy"], res["open_ms_tavern"]])
		quit()
		return
	if do_lod and not do_toggles:
		await _lodtest()
		_save()
		printerr("wrote lodtest")
		quit()
		return
	if main.scenario != "workshop":
		_night(false)
		_overview()
		await _measure("overview_day")
		_night(true)
		await _measure("overview_night")
		_street()
		await _measure("street_night")
		_night(false)
		await _measure("street_day")
	await _open("smithy")
	await _measure("selected_smithy_day")
	_night(true)
	await _measure("selected_smithy_night")
	_save()
	if do_toggles:
		await _toggles()
		_save()
	if do_lod:
		await _lodtest()
	_save()
	printerr("wrote ", out.path_join("bench_%s.json" % main.scenario))
	quit()


func _save() -> void:
	var f := FileAccess.open(out.path_join("bench_%s.json" % main.scenario), FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "  "))
	f.close()


## CPU cost of keeping everybody alive, independent of what is drawn.
func _sim_cost() -> void:
	var n := 120
	var t0 := Time.get_ticks_usec()
	for i in n:
		main.vsim._process(1.0 / 60.0)
	var t1 := Time.get_ticks_usec()
	for i in n:
		main.wsim._process(1.0 / 60.0)
	var t2 := Time.get_ticks_usec()
	var cam: Vector3 = main.camrig.cam.global_position
	for i in 20:
		main.people.update(1.0 / 60.0, cam, "")
	var t3 := Time.get_ticks_usec()
	res["sim_village_ms_per_tick"] = (t1 - t0) / 1000.0 / n
	res["sim_workshop_ms_per_tick"] = (t2 - t1) / 1000.0 / n
	res["people_view_ms_per_frame"] = (t3 - t2) / 1000.0 / 20
	printerr("sim: village %.3f ms/tick (%d villagers), workshop %.3f ms/tick, view %.3f ms/frame" % [res["sim_village_ms_per_tick"], main.vsim.actors.size(), res["sim_workshop_ms_per_tick"], res["people_view_ms_per_frame"]])


## What individual features cost, at night (everything on).
func _toggles() -> void:
	var b: Building = main.village.smithy
	# interior shadows: every light shadowed with cubes vs the default policy
	main.deselect(false)
	await _wait(2)
	Building.shadow_mode = 0
	await _open("smithy")
	await _measure("selected_night_all_shadows_cube")
	main.deselect(false)
	await _wait(2)
	Building.shadow_mode = 1
	await _open("smithy")
	await _measure("selected_night_policy")
	main.deselect(false)
	await _wait(4)
	_overview()
	await _measure("overview_night_ref")
	# LOD off: everything at its finest exterior LOD
	Building.lod_enabled = false
	for bb in main.village.all_buildings:
		(bb as Building).apply_lod()
	main.village.set_prop_lod(1000.0, true)
	main.people.force_lod = 0
	await _measure("overview_night_no_lod")
	_street()
	await _measure("street_night_no_lod")
	Building.lod_enabled = true
	for bb in main.village.all_buildings:
		(bb as Building).apply_lod()
	main.village.set_prop_lod(24.0, true)
	main.people.force_lod = -1
	await _measure("street_night_ref")
	# point lights off (lamps, windows, lanterns)
	for l in main.village.lamp_lights:
		(l as Node3D).visible = false
	for bb in main.village.all_buildings:
		for l in (bb as Building).spill:
			(l as Node3D).visible = false
	main.lighting.village = null
	await _measure("street_night_no_point_lights")
	main.lighting.village = main.village
	# volumetric fog, SSAO, glow
	main.lighting.env.volumetric_fog_enabled = false
	await _measure("street_night_no_volfog")
	main.lighting.env.volumetric_fog_enabled = true
	main.lighting.env.ssao_enabled = false
	await _measure("street_night_no_ssao")
	main.lighting.env.ssao_enabled = true
	main.lighting.sun.shadow_enabled = false
	await _measure("street_night_no_sun_shadow")
	main.lighting.sun.shadow_enabled = true
	main.village.set_shadow_proxy(false)
	await _measure("street_night_full_res_shadows")
	_overview()
	await _measure("overview_night_full_res_shadows")
	main.village.set_shadow_proxy(true)
	await _measure("overview_night_shadow_proxy")
	_street()
	# auras: particles off
	var parts := []
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is GPUParticles3D and nd.get_parent() is Aura:
			parts.append(nd)
		stack.append_array(nd.get_children())
	for p in parts:
		(p as Node3D).visible = false
	await _measure("street_night_no_aura_particles")
	for p in parts:
		if is_instance_valid(p):
			(p as Node3D).visible = true


## Same view, fine vs coarse LOD forced, at several distances: how different
## do the pictures look, and what does it save?
func _lodtest() -> void:
	main.deselect(false)
	_night(false)
	main.wsim.paused = true
	main.vsim.paused = true
	await _wait(4)
	var lt := {}
	var target: Building = main.village.by_id["miller"]
	var focus := target.to_world(Vector3(0, 1.5, 0))
	for cat in ["buildings", "props", "people"]:
		var rows := []
		for d in [10.0, 15.0, 20.0, 25.0, 30.0, 40.0, 55.0, 75.0]:
			var f := focus
			if cat == "people":
				f = _a_person_focus()
				if d > 40.0:
					continue
			elif cat == "props":
				f = Vector3(1.0, 0.8, 12.0)
			_view(f, 210.0 if cat == "buildings" else 30.0, 35.0, d)
			_force(cat, 0)
			await _wait(3)
			var a := root.get_viewport().get_texture().get_image()
			var pa := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			_force(cat, 1)
			await _wait(3)
			var b := root.get_viewport().get_texture().get_image()
			var pb := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var dm := _diff(a, b)
			rows.append({"dist": d, "mean_diff": dm[0], "changed_px_pct": dm[1], "prims_fine": pa, "prims_coarse": pb})
			printerr("lod %-9s d=%4.0f  mean diff %.4f  changed px %.2f%%  prims %d -> %d" % [cat, d, dm[0], dm[1], pa, pb])
			if d == 25.0 or d == 55.0:
				a.save_png(out.path_join("lod_%s_%d_fine.png" % [cat, int(d)]))
				b.save_png(out.path_join("lod_%s_%d_coarse.png" % [cat, int(d)]))
		lt[cat] = rows
		_force(cat, -1)
	res["lodtest"] = lt


func _a_person_focus() -> Vector3:
	for a in main.vsim.actors:
		if a.inside == "" and a.tile == Vector3.ZERO:
			return a.pos + Vector3(0, 0.9, 0)
	return Vector3(1, 0.9, 11)


func _force(cat: String, lod: int) -> void:
	match cat:
		"buildings":
			Building.lod_dist = 1000.0 if lod == 0 else (0.01 if lod == 1 else 40.0)
			for bb in main.village.all_buildings:
				(bb as Building).apply_lod()
		"props":
			main.village.set_prop_lod(1000.0 if lod == 0 else (0.01 if lod == 1 else 24.0), true)
		"people":
			main.people.force_lod = lod
			main.people.update(0.0, main.camrig.cam.global_position, "")


func _diff(a: Image, b: Image) -> Array:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da := a.get_data()
	var db := b.get_data()
	var sum := 0
	var changed := 0
	var n := da.size() / 3
	for i in range(0, da.size(), 3):
		var d := absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2])
		sum += d
		if d > 36:
			changed += 1
	return [float(sum) / (n * 3.0 * 255.0), 100.0 * changed / n]
