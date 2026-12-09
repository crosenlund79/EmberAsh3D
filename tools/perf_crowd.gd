extends SceneTree
## Operation 004: main-thread frame time against population size. Run once per
## size (the town reads --crowd=N: N times the demo walkers); appends rows.
##   godot --headless --path . -s tools/perf_crowd.gd -- --out=docs/bench/op004_crowd.md --crowd=4
## Headless (dummy renderer): the simulation (TownDemo moving everyone) and
## the people's presentation (LOD choice, rig posing, flipbook frames) only.
## Never part of a build.

var out := "res://docs/bench/op004_crowd.md"
var crowd := 1
var main: Node


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--crowd="):
			crowd = int(a.substr(8))
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = 0
	main = load("res://src/town/town_main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _idle() -> void:
	for i in 3:
		await process_frame
	while not main.loading_done():
		await process_frame


func _measure(name: String) -> String:
	for i in 30:
		await process_frame
	var ts := []
	var t := Time.get_ticks_usec()
	var l0 := 0
	var l1 := 0
	for i in 240:
		await process_frame
		var n := Time.get_ticks_usec()
		ts.append((n - t) / 1000.0)
		t = n
		l0 = maxi(l0, main.people.stats["lod0"])
		l1 = maxi(l1, main.people.stats["lod1"])
	ts.sort()
	return "| %d | %d | %s | %d | %d | %.1f | %.1f | %.1f |" % [crowd, main.world.people.size(), name, l0, l1, ts[120], ts[int(ts.size() * 0.95)], ts[-1]]


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _idle()
	main._prewarm["cancelled"] = true
	var rows := []
	await main.travel("market", true)
	await _idle()
	main.camrig.snap()
	rows.append(await _measure("Market Cross overview, day"))
	main.camrig.follow = null
	main.camrig.set_view(Vector3(-4, 0.5, -4), 30.0, 32.0, 16.0, true)
	rows.append(await _measure("Market Cross street level, day"))
	main.toggle_night()
	main.lighting.snap()
	rows.append(await _measure("Market Cross street level, night"))
	var exists := FileAccess.file_exists(out)
	var f := FileAccess.open(out, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if not exists:
		f.store_string("# Population sizes: main-thread frame time\n\nProduced by `tools/perf_crowd.gd` (`--crowd=N`: N times the demo walkers on every route; the people indoors and below ground stay as they are). Headless (dummy renderer), 4 CPU cores; frame times in ms, relative only. People drawn: the most at once over the measured frames (rig = close detail, flipbook = distant).\n\n| Crowd | People simulated | View | Drawn, rig | Drawn, flipbook | Median | p95 | Max |\n|---|---|---|---|---|---|---|---|\n")
	f.seek_end()
	f.store_string("\n".join(rows) + "\n")
	f.close()
	for r in rows:
		printerr(r)
	quit()
