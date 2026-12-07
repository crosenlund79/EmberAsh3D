extends SceneTree
## Comparable stills of both directions: same camera, same moment (the shared
## simulation is paused while the style is switched), day and night.
##   tools/xrun.sh 1920x1080 -s tools/capture.gd -- --out=screenshots [--set=quick]
## Never part of a build.

var out := "res://screenshots"
var set_name := "all"
var settle := 30
var main: Node


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--settle="):
			settle = int(a.substr(9))
		elif a.begins_with("--set="):
			set_name = a.substr(6)
	main = load("res://src/main/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var p := out.path_join(name + ".png")
	img.save_png(p)
	print("saved ", p)


func _settle(frames := 40) -> void:
	for i in frames:
		await process_frame


func _view(v: Array) -> void:
	main.camrig.set_view(v[0], v[1], v[2], v[3], true)
	main.camrig.follow = null


func _pair(name: String, settle := 30) -> void:
	main.sim.paused = true
	for s in ["3d", "vox"]:
		main.set_style(s)
		await _settle(settle)
		await _shot("%s_%s" % [name, "A_3d" if s == "3d" else "B_voxel"])
	main.sim.paused = false


const VIEWS := [
	["01_overview_day", false, [Vector3(0.0, 0.6, 0.0), 32.0, 48.0, 13.5]],
	["03_closeup_smith_day", false, [Vector3(-2.35, 0.95, -1.9), -32.0, 24.0, 3.6]],
	["04_closeup_armoury_day", false, [Vector3(3.2, 1.0, -1.0), -30.0, 22.0, 4.8]],
	["05_closeup_shop_day", false, [Vector3(2.3, 0.9, 1.4), 18.0, 30.0, 4.6]],
	["06_closeup_bench_day", false, [Vector3(-3.8, 1.0, 1.2), 70.0, 34.0, 4.2]],
	["02_overview_night", true, [Vector3(0.0, 0.6, 0.0), 32.0, 48.0, 13.5]],
	["07_closeup_forge_night", true, [Vector3(-2.5, 1.0, -2.4), -22.0, 28.0, 5.0]],
	["08_reverse_angle_night", true, [Vector3(0.0, 0.8, 1.0), 200.0, 46.0, 12.5]],
	["09_ui_day", false, [Vector3(0.0, 0.6, 0.0), 32.0, 48.0, 13.5]],
]


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out) if out.begins_with("res://") else out)
	await main.all_built
	print("build ms: ", main.dioramas["3d"].stats, " ", main.dioramas["vox"].stats, " tris ", main.tris)
	main.hud.set_visible_ui(false)
	await _settle(20)
	for v in VIEWS:
		var nm: String = v[0]
		if set_name == "quick" and not nm.begins_with("01"):
			continue
		if set_name != "all" and set_name != "quick" and not set_name.split(",").has(nm.substr(0, 2)):
			continue
		if main.lighting.night != v[1]:
			main.lighting.set_night(v[1])
			main.lighting.snap()
		main.hud.set_visible_ui(nm.begins_with("09"))
		_view(v[2])
		await _pair(nm, settle)
	quit()
