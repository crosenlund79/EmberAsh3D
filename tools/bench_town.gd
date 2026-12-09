extends SceneTree
## Operation 003 measurements: per view, triangles, draw calls, frame time
## (mean and 95th percentile over a fixed number of frames), static memory,
## video memory and people drawn. Writes a markdown table.
##   tools/xrun.sh 1280x720 -s tools/bench_town.gd -- --out=docs/bench/op003_software.md
## In the cloud container this runs on lavapipe (a CPU Vulkan driver): frame
## times are relative only, never a statement about real GPUs.
## Never part of a build.

var out := "res://docs/bench/op003.md"
var title := "Operation 003 measurements"
var main: Node
var rows: Array = []
const FRAMES := 30


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--title="):
			title = a.substr(8)
	main = load("res://src/town/town_main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _settle(n := 20) -> void:
	for i in n:
		await process_frame


func _measure(name: String) -> void:
	# Operation 004: districts load in stages; measure the finished view
	while main.has_method("loading_done") and not main.loading_done():
		await process_frame
	await _settle(30)
	var ts := []
	var t_prev := Time.get_ticks_usec()
	var tris := 0
	var draws := 0
	for i in FRAMES:
		await process_frame
		var t := Time.get_ticks_usec()
		ts.append((t - t_prev) / 1000.0)
		t_prev = t
		tris = maxi(tris, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	ts.sort()
	var mean := 0.0
	for v in ts:
		mean += v
	mean /= ts.size()
	var p95: float = ts[int(ts.size() * 0.95)]
	var vmem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
	var smem := OS.get_static_memory_usage() / 1048576.0
	var ps: Dictionary = main.people.stats
	var row := "| %s | %.2f | %d | %.1f | %.1f | %d | %d | %d | %.0f | %.0f |" % [name, tris / 1e6, draws, mean, p95, ps["lod0"], ps["lod1"], ps["hidden"], smem, vmem]
	rows.append(row)
	printerr(row)


func _view(f: Vector3, yaw: float, pitch: float, d: float) -> void:
	main.camrig.follow = null
	main.camrig.set_view(f, yaw, pitch, d, true)


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _settle(10)
	for did in ["ironhand", "market", "lantern", "harbour"]:
		await main.travel(did, true)
		main.camrig.snap()
		await _measure("%s overview, day" % did)
	_view(Vector3(48, 0, 50), 20.0, 34.0, 22.0)
	await _measure("harbour street level, day")
	main.toggle_night()
	main.lighting.snap()
	await main.travel("lantern", true)
	main.camrig.snap()
	await _measure("lantern overview, night")
	_view(Vector3(48, 0, 2), 30.0, 32.0, 20.0)
	await _measure("lantern street level, night")
	await main.select(main._building("inn"), 0)
	main.camrig.snap()
	await _measure("inn taproom open, night")
	await main.set_floor(1)
	await _measure("inn guest rooms (floor 2), night")
	main.toggle_night()
	main.lighting.snap()
	await main.travel("ironhand", true)
	await main.select(main._building("smithy"), 0)
	main.camrig.snap()
	await _measure("smithy open, day")
	await main.go_under(true, true)
	main.camrig.snap()
	await _measure("Underforge overview")
	_view(UnderforgeData.forge_xz() + Vector3(0, 0.8, 1.2), 15.0, 56.0, 8.5)
	await _measure("Underforge furnace close")
	# back to where the tour started: memory should return near its first value
	await main.go_under(false, true)
	main.back()
	await main.travel("ironhand", true)
	main.camrig.snap()
	await _measure("ironhand overview, day, after the tour")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("# %s\n\nRenderer: %s / %s. Resolution %s. %d frames per view.\n\n" % [title,
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), str(root.get_viewport().get_visible_rect().size), FRAMES])
	f.store_string("| View | Triangles (M) | Draw calls | Frame ms (mean) | Frame ms (p95) | People rig | People flipbook | People not drawn | Static mem MB | Video mem MB |\n|---|---|---|---|---|---|---|---|---|---|\n")
	f.store_string("\n".join(rows) + "\n")
	f.store_string("\nVoxBake: %s\n" % str(VoxBake.stats))
	f.close()
	printerr("wrote ", out)
	quit()
