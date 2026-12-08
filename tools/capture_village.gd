extends SceneTree
## Pilot 002 stills: overview, lanes, opened buildings, day and night, magic.
##   tools/xrun.sh 1920x1080 -s tools/capture_village.gd -- --out=screenshots/pilot002 [--set=quick|all] [--scenario=village]
## Never part of a build.

var out := "res://screenshots/pilot002"
var set_name := "all"
var main: Node


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--set="):
			set_name = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://src/village/village_main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var p := out.path_join(name + ".png")
	img.save_png(p)
	printerr("saved ", p, "  tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _settle(frames := 20) -> void:
	for i in frames:
		await process_frame


func _view(f: Vector3, yaw: float, pitch: float, d: float) -> void:
	main.camrig.set_view(f, yaw, pitch, d, true)
	main.camrig.follow = null


func _night(on: bool) -> void:
	if main.lighting.night != on:
		main.toggle_night()
	main.lighting.snap()


func _open(id: String) -> void:
	var b: Building = main.village.by_id[id]
	main.select(b)
	if b.interior == null:
		await b.opened
	main.camrig.snap()
	await _settle(30)


func _actor_pos(id: String) -> Vector3:
	for a in main.wsim.actors:
		if a.id == id:
			return a.pos
	for a in main.vsim.actors:
		if (a.id as String).begins_with(id + "_"):
			return a.pos
	return Vector3.ZERO


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _settle(10)
	var O: Dictionary = main.OVERVIEW
	_view(O["focus"], O["yaw"], O["pitch"], O["dist"])
	await _settle(20)
	await _shot("01_overview_day")
	if set_name == "fix":
		_night(true)
		await _settle(20)
		await _shot("02_overview_night")
		_view(Vector3(0.5, 0.6, 10.5), 28.0, 36.0, 19.0)
		await _settle(20)
		await _shot("04_lanes_night")
		await _lineup()
		quit()
		return
	if set_name == "quick":
		_night(true)
		await _settle(10)
		await _shot("02_overview_night")
		await _open("smithy")
		await _shot("05_smithy_open_day_q")
		quit()
		return
	_night(true)
	await _settle(20)
	await _shot("02_overview_night")
	_night(false)
	_view(Vector3(0.5, 0.6, 10.5), 28.0, 36.0, 19.0)
	await _settle(20)
	await _shot("03_lanes_day")
	_night(true)
	await _settle(20)
	await _shot("04_lanes_night")
	_night(false)
	await _open("smithy")
	await _shot("05_smithy_open_day")
	_night(true)
	await _settle(20)
	await _shot("06_smithy_open_night")
	main.deselect(false)
	await _open("tavern")
	await _shot("07_tavern_open_night")
	_night(false)
	main.deselect(false)
	await _open("reeve")
	await _shot("08_house_open_day")
	main.deselect(false)
	# magic close-ups at night: the smithy's adventurers and the village
	_night(true)
	await _open("smithy")
	main.wsim.paused = true
	main.vsim.paused = true
	var p := _actor_pos("borin")
	_view(p + Vector3(0, 1.0, 0), 20.0, 22.0, 3.8)
	await _settle(30)
	await _shot("09_magic_lightning_night")
	p = _actor_pos("sigrun")
	_view(p + Vector3(0, 1.0, 0), -30.0, 20.0, 3.8)
	await _settle(30)
	await _shot("10_magic_frost_night")
	_view(Vector3(2.2, 1.0, 3.2), 0.0, 24.0, 4.0)
	await _settle(30)
	await _shot("11_magic_relics_night")
	main.deselect(false)
	p = _actor_pos("priest")
	_view(p + Vector3(0, 1.0, 0), 40.0, 22.0, 4.2)
	await _settle(30)
	await _shot("12_magic_holy_villager_night")
	await _lineup()
	main.wsim.paused = false
	main.vsim.paused = false
	quit()


## Every element side by side on the square at night: the smithy's
## adventurers and three villagers, paused in their idle pose.
func _lineup() -> void:
	main.deselect(false)
	_night(true)
	main.wsim.paused = true
	main.vsim.paused = true
	var who := [["w", "sigrun"], ["w", "varn"], ["w", "borin"], ["w", "pip"], ["v", "priest"], ["v", "stranger"], ["v", "hedge"]]
	var x0 := -3.3
	var c := Vector3(-1.0, 0, 6.7)
	for i in who.size():
		var a = null
		if who[i][0] == "w":
			a = main.wsim.get_actor(who[i][1])
		else:
			for v in main.vsim.actors:
				if (v.id as String).begins_with(who[i][1] + "_"):
					a = v
					v.inside = ""
		if a == null:
			continue
		a.pos = c + Vector3(x0 + i * 1.1, 0, 0.25 * sin(i * 1.7))
		a.yaw = 0.0
		a.path.clear()
		a.state = "idle"
		a.pose = Anim.target("idle", a, 0.6 + i)
	_view(c + Vector3(0, 0.95, 0), -20.0, 14.0, 6.6)
	await _settle(40)
	await _shot("13_magic_lineup_night")
	_night(false)
	await _settle(30)
	await _shot("14_magic_lineup_day")
