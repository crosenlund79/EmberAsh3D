extends SceneTree
## Operation 004: main-thread responsiveness of the town, scenario by scenario.
##   godot --headless --path . -s tools/perf_town.gd -- --out=docs/bench/op004_cpu_before.md [--cold] [--label=...]
##
## Under --headless the renderer is a dummy, so a frame's wall time is the
## main thread's own work (scripts, scene tree, disk loading, mesh creation):
## exactly what makes navigation hitch. It says nothing about GPU time (see
## tools/bench_town.gd for triangles, draw calls and video memory under the
## software renderer). The town runs in a 1280 x 720 sub-viewport so screen
## sizes are real. Uses only TownMain's public navigation calls, so the same
## script measures the code before and after a change. Never part of a build.

var out := ""
var label := ""
var main: Node
var cont: SubViewportContainer
var rows: Array = []
var _last := 0
var _frames: PackedFloat32Array = PackedFloat32Array()
var _rec := false
var _proc: PackedFloat32Array = PackedFloat32Array()
var t_start := 0
var only_start := false


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--label="):
			label = a.substr(8)
		elif a == "--only-start":
			only_start = true
	t_start = Time.get_ticks_usec()
	# no idle sleep between frames: a frame's wall time is then its own work
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0
	Engine.max_fps = 0
	cont = SubViewportContainer.new()
	var sub := SubViewport.new()
	sub.size = Vector2i(1280, 720)
	cont.add_child(sub)
	root.add_child(cont)
	main = load("res://src/town/town_main.tscn").instantiate()
	sub.add_child(main)
	process_frame.connect(_tick)
	_last = Time.get_ticks_usec()
	_rec = true
	_run.call_deferred()


func _tick() -> void:
	var now := Time.get_ticks_usec()
	if _rec:
		_frames.append((now - _last) / 1000.0)
	_last = now


func _begin() -> int:
	_frames = PackedFloat32Array()
	_proc = PackedFloat32Array()
	_last = Time.get_ticks_usec()
	_rec = true
	return Time.get_ticks_usec()


func _settle(n := 20) -> void:
	for i in n:
		await process_frame


## Waits until no transition runs and the view is complete (interior built,
## district loaded), then n more frames.
func _idle(max_frames := 4000) -> void:
	for i in max_frames:
		var done: bool = not main.busy
		if done and main.has_method("loading_done"):
			done = main.loading_done()
		if done and main.selected != null and (main.selected as TownBuilding).interior == null:
			done = false
		if done:
			break
		await process_frame
	await _settle(10)


func _row(name: String, t0: int, extra := "") -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var f := _frames.duplicate()
	f.sort()
	var n := f.size()
	# no frame finished in the interval: it was one long frame
	var mx := f[n - 1] if n > 0 else ms
	var p95 := f[int(n * 0.95)] if n > 0 else 0.0
	var med := f[n / 2] if n > 0 else 0.0
	var over50 := 0
	var over100 := 0
	for x in f:
		if x > 50.0:
			over50 += 1
		if x > 100.0:
			over100 += 1
	var r := {"name": name, "ms": ms, "frames": n, "max": mx, "p95": p95, "med": med, "o50": over50, "o100": over100,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"mem": OS.get_static_memory_usage() / 1048576.0, "extra": extra}
	rows.append(r)
	printerr("%-44s %9.0f ms  %4d fr  max %7.1f  p95 %6.1f  med %5.1f  >50ms %3d  >100ms %3d  nodes %6d  mem %6.0f MB  %s" % [
		name, ms, n, mx, p95, med, over50, over100, r["nodes"], r["mem"], extra])


func _vb() -> String:
	var s := "bake: mem %d disk %d built %d" % [VoxBake.stats["mem_hits"], VoxBake.stats["disk_hits"], VoxBake.stats["built"]]
	# Operation 004 and later: the strong mesh cache's size
	var sc: Script = load("res://src/voxel/vox_bake.gd")
	for m in sc.get_script_method_list():
		if m["name"] == "cache_info":
			var ci: Dictionary = sc.call("cache_info")
			s += "; cache %d meshes %.0f MB" % [ci["lru_n"], ci["lru_mb"]]
	return s


func _run() -> void:
	# start-up: instantiate -> built (loading screen up to the first view)
	var t0 := t_start
	if not main.ready_done:
		await main.built
	_row("start-up to first view", t0, _vb())
	t0 = _begin()
	await _idle()
	_row("start-up, rest of loading", t0, _vb())
	if only_start:
		_write()
		quit()
		return
	# steady state at an overview
	t0 = _begin()
	await _settle(240)
	_row("idle 240 frames, ironhand overview", t0)
	# first visits
	for did in ["market", "lantern", "harbour"]:
		t0 = _begin()
		main.travel(did)
		await _idle()
		_row("first visit: %s" % did, t0, _vb())
	t0 = _begin()
	await _settle(240)
	_row("idle 240 frames, harbour overview", t0)
	# return visits
	for did in ["ironhand", "market"]:
		t0 = _begin()
		main.travel(did)
		await _idle()
		_row("return visit: %s" % did, t0, _vb())
	# rapid switching: a new district every 6 frames, 12 times
	t0 = _begin()
	var seq := ["lantern", "harbour", "ironhand", "market", "harbour", "lantern", "market", "ironhand", "lantern", "harbour", "market", "ironhand"]
	for did in seq:
		main.travel(did)
		await _settle(6)
	await _idle()
	_row("rapid switching x12, until settled", t0, "now %s; %s" % [main.district, _vb()])
	# buildings and floors (ironhand: the smithy; market: the inn)
	if main.district != "ironhand":
		main.travel("ironhand")
		await _idle()
	t0 = _begin()
	main.select(main._building("smithy"))
	await _idle()
	_row("open the smithy", t0, _vb())
	t0 = _begin()
	main.set_floor(1)
	await _idle()
	_row("smithy: floor 1", t0)
	t0 = _begin()
	main.set_floor(0)
	await _idle()
	_row("smithy: floor 0 again", t0)
	t0 = _begin()
	main.back()
	await _idle()
	_row("close the smithy", t0)
	t0 = _begin()
	main.travel("market")
	await _idle()
	_row("to market for the inn", t0)
	t0 = _begin()
	main.select(main._building("inn"))
	await _idle()
	_row("open the inn", t0, _vb())
	for k in [1, 2, 0]:
		t0 = _begin()
		main.set_floor(k)
		await _idle()
		_row("inn: floor %d" % k, t0)
	t0 = _begin()
	main.back()
	await _idle()
	_row("close the inn", t0)
	# open / close repeatedly
	t0 = _begin()
	for i in 4:
		main.select(main._building("inn"))
		await _idle()
		main.back()
		await _idle()
	_row("open + close the inn x4", t0)
	# night
	t0 = _begin()
	main.toggle_night()
	await _settle(120)
	_row("night on (120 frames)", t0)
	t0 = _begin()
	await _settle(240)
	_row("idle 240 frames, market night", t0)
	main.toggle_night()
	await _settle(60)
	# the Underforge
	t0 = _begin()
	main.go_under(true)
	await _idle()
	_row("go below (incl. travel to ironhand)", t0, _vb())
	t0 = _begin()
	await _settle(240)
	_row("idle 240 frames, Underforge", t0)
	t0 = _begin()
	main.go_under(false)
	await _idle()
	_row("come up", t0)
	# soak: a full round of districts, four times, then measure memory again
	t0 = _begin()
	for i in 4:
		for did in ["market", "lantern", "harbour", "ironhand"]:
			main.travel(did)
			await _idle()
		main.select(main._building("smithy"))
		await _idle()
		main.back()
		await _idle()
		main.go_under(true)
		await _idle()
		main.go_under(false)
		await _idle()
	_row("soak: 4 x (4 districts, smithy, below)", t0, _vb())
	t0 = _begin()
	await _settle(240)
	_row("idle 240 frames, after the soak", t0)
	_write()
	quit()


func _write() -> void:
	if out == "":
		return
	var s := "# Main-thread frame times: %s\n\n" % (label if label != "" else "town")
	s += "Produced by `tools/perf_town.gd` (`godot --headless --path . -s tools/perf_town.gd -- --out=%s`). Headless: the renderer is a dummy, so a frame is the main thread's own work only (scripts, scene tree, disk loading, mesh creation), no GPU. %d CPU cores. Frame times in ms. The idle sleep between frames is switched off, so the median frame is the steady per-frame work. Static memory under the dummy renderer includes mesh data that a GPU renderer keeps in video memory, so use it for trends only.\n\n" % [out, OS.get_processor_count()]
	s += "| Scenario | Duration ms | Frames | Max frame | p95 | Median | Frames > 50 ms | > 100 ms | Nodes | Static mem MB | Notes |\n|---|---|---|---|---|---|---|---|---|---|---|\n"
	for r in rows:
		s += "| %s | %.0f | %d | %.1f | %.1f | %.1f | %d | %d | %d | %.0f | %s |\n" % [r["name"], r["ms"], r["frames"], r["max"], r["p95"], r["med"], r["o50"], r["o100"], r["nodes"], r["mem"], r["extra"]]
	s += "\nVoxBake: %s\n" % str(VoxBake.stats)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(s)
	f.close()
	printerr("wrote ", out)
