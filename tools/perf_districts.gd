extends SceneTree
## Operation 004: district load times, from the disk cache and from memory
## (or, with --cold, with no cache at all: every mesh voxelised on the spot).
##   godot --headless --path . -s tools/perf_districts.gd -- --out=docs/bench/op004_district_loads.md [--cold]
## "View" is the time until the district's structure stands (ground,
## buildings, landmarks: the fade lifts then, or at most 0.6 s later for the
## townsfolk and small details); "all" is until every stage, close-up detail
## included, is done. Add the fade itself (0.15 s out, 0.2 s in) for what a
## player waits. Headless (dummy renderer), 4 cores: relative numbers.
## Never part of a build.

var out := "res://docs/bench/op004_district_loads.md"
var cold := false
var main: Node
var rows: Array = []


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a == "--cold":
			cold = true
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	main = load("res://src/town/town_main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _idle() -> void:
	for i in 3:
		await process_frame
	while not main.loading_done():
		await process_frame


func _go(did: String, how: String) -> void:
	var t0 := Time.get_ticks_msec()
	await main.travel(did, true)
	await _idle()
	var ll: Dictionary = main.last_load
	var row := "| %s | %s | %.2f | %.2f | %.2f |" % [TownData.DISTRICTS[did]["name"], how, ll["first_view_ms"] / 1000.0, ll["ms"] / 1000.0, (Time.get_ticks_msec() - t0) / 1000.0]
	rows.append(row)
	printerr(row)


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _idle()
	# don't let the background pre-warm compete with the measurement
	main._prewarm["cancelled"] = true
	for did in ["market", "lantern", "harbour", "ironhand"]:
		VoxBake.clear_memory()
		await _go(did, "no cache (voxelised)" if cold else "disk cache")
		if not cold:
			var other: String = "market" if did != "market" else "lantern"
			await _go(other, "(away)")
			rows.pop_back()
			await _go(did, "memory (return visit)")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("# District load times%s\n\nProduced by `tools/perf_districts.gd`%s. Headless (dummy renderer, so mesh upload runs on the main thread a few ms per frame), 4 CPU cores; relative numbers. Seconds. *View*: the district's structure stands (ground, buildings, landmarks) and the fade can lift (it waits at most 0.6 s more for the townsfolk and small details). *All stages*: close-up detail included. *Wall*: the whole call, including freeing the previous district.\n\n" % [
		", no cache" if cold else "", " with `--cold`" if cold else ""])
	f.store_string("| District | From | View | All stages | Wall |\n|---|---|---|---|---|\n")
	f.store_string("\n".join(rows) + "\n")
	f.store_string("\nVoxBake: %s\n" % str(VoxBake.stats))
	f.close()
	printerr("wrote ", out)
	quit()
