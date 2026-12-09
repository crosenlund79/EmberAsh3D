extends SceneTree
## Operation 003 stills: districts, docks, interiors, both forms, the Underforge.
##   tools/xrun.sh 1920x1080 -s tools/capture_town.gd -- --out=screenshots/op003 [--set=quick|all|smithy|under|op004]  (smithy: 06-07, 15-18; under: 22-26)
## Never part of a build.

var out := "res://screenshots/op003"
var set_name := "all"
var main: Node


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--set="):
			set_name = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://src/town/town_main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _shot(name: String, wait := true) -> void:
	# Operation 004: districts load in stages; shoot the finished view
	while wait and main.has_method("loading_done") and not main.loading_done():
		await process_frame
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var p := out.path_join(name + ".png")
	img.save_png(p)
	printerr("saved ", p, "  tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" people=", main.people.stats)


func _settle(frames := 20) -> void:
	for i in frames:
		await process_frame


func _view(f: Vector3, yaw: float, pitch: float, d: float) -> void:
	main.camrig.follow = null
	main.camrig.set_view(f, yaw, pitch, d, true)


func _night(on: bool) -> void:
	if main.lighting.night != on:
		main.toggle_night()
	main.lighting.snap()


func _travel(did: String) -> void:
	await main.travel(did, true)
	main.camrig.snap()
	await _settle(15)


func _open(id: String, floor := 0) -> void:
	var b: TownBuilding = main._building(id)
	if b.district != main.district:
		await _travel(b.district)
	if main.selected == b:
		await main.set_floor(floor)
	else:
		await main.select(b, floor)
	main.camrig.snap()
	await _settle(20)


func _prot() -> Vector3:
	return main.world.protagonist.pos


## Close-ups of both forms at the anvil, camera in front of the protagonist,
## turned yaw_off degrees from the way he faces.
const FORM_YAW := -40.0

func _forms(yaw_off: float, suffix: String) -> void:
	var yaw := rad_to_deg(main.world.protagonist.yaw) + yaw_off
	_view(_prot() + Vector3(0, 1.0, 0), yaw, 20.0, 3.6)
	await _settle(25)
	await _shot("16_brannoc_human_close" + suffix)
	main.demo.toggle_form()
	await _settle(25)
	await _shot("17_necrosmith_in_smithy_close" + suffix)
	main.demo.toggle_form()
	await _settle(5)


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _settle(10)
	main.camrig.snap()
	await _settle(10)
	await _shot("01_ironhand_overview_day")
	if set_name == "quick":
		quit()
		return
	if set_name == "op004":
		# the loading indicator while a district is raised, and the F3 overlay
		DevSettings.perf_overlay = true
		main._perf_t = 0.0
		await _settle(5)
		await _shot("op004_perf_overlay_ironhand")
		# a real load, slowed to a voxelising (no cache) one so that a frame
		# of the software renderer lands while it is still under way
		VoxBake.clear_memory()
		VoxBake.use_disk = false
		main.travel("market")
		while main._ticket.is_empty() or int(main._ticket.get("stage_done", 0)) < 2:
			await process_frame
		await _settle(2)
		await _shot("op004_loading_indicator_market", false)
		VoxBake.use_disk = true
		DevSettings.perf_overlay = false
		quit()
		return
	if set_name == "under":
		await _below()
		quit()
		return
	if set_name == "smithy":
		for e in [["inn", 0, "06_inn_taproom"], ["inn", 1, "07_inn_rooms_upstairs"]]:
			await _open(e[0], e[1])
			await _shot(e[2])
		main.back()
		await _smithy()
		quit()
		return
	# every district, day
	for did in ["market", "lantern", "harbour"]:
		await _travel(did)
		await _shot("02_%s_overview_day" % did)
	# the docks, closer
	_view(Vector3(48, 0, 55), 20.0, 38.0, 30.0)
	await _settle(25)
	await _shot("03_harbour_docks")
	_view(Vector3(31, 0, 51), -25.0, 42.0, 18.0)
	await _settle(25)
	await _shot("04_harbour_animal_pens")
	# street level in the market
	await _travel("market")
	_view(Vector3(-4, 0.5, -4), 30.0, 32.0, 20.0)
	await _settle(25)
	await _shot("05_market_square_street")
	# interiors
	for e in [["inn", 0, "06_inn_taproom"], ["inn", 1, "07_inn_rooms_upstairs"], ["barnaby", 0, "08_card_house"],
			["velvet", 0, "09_velvet_lantern_salon"], ["gulls", 0, "10_gulls_nest"], ["menagerie", 0, "11_menagerie"],
			["warehouse", 0, "12_warehouse"], ["pell", 0, "13_provisions_shop"], ["chapel", 0, "14_chapel"]]:
		await _open(e[0], e[1])
		await _shot(e[2])
	main.back()
	await _smithy()
	main.back()
	await _settle(5)
	# the pond and the thicket
	_view(TownData.HIDDEN_ENTRANCE + Vector3(2, 0, 1), 200.0, 40.0, 12.0)
	await _settle(25)
	await _shot("19_pond_hidden_entrance")
	# night
	await _travel("market")
	_night(true)
	await _settle(30)
	await _shot("20_market_night")
	await _travel("lantern")
	await _shot("21_lantern_row_night")
	_night(false)
	await _below()
	quit()


## The Underforge shots (22-26).
func _below() -> void:
	main.demo.toggle_form()
	main.demo.toggle_realm()
	await main.go_under(true, true)
	main.camrig.snap()
	await _settle(30)
	await _shot("22_underforge_overview")
	_view(UnderforgeData.forge_xz() + Vector3(0, 0.8, 1.2), 15.0, 56.0, 8.5)
	await _settle(25)
	await _shot("23_underforge_furnace_necrosmith")
	_view(Vector3(-0.2, -6.6, 44.5), 20.0, 64.0, 13.0)
	await _settle(25)
	await _shot("24_underforge_cells")
	_view(Vector3(-16.2, -6.5, 44.4), -30.0, 44.0, 11.0)
	await _settle(25)
	await _shot("25_underforge_sanctuary")
	_view(UnderforgeData.seal_xz() + Vector3(-0.8, -0.5, 0), -75.0, 24.0, 6.5)
	await _settle(25)
	await _shot("26_underforge_sealed_door_from_below")


## The smithy and both forms (15-18).
func _smithy() -> void:
	await _open("smithy", 0)
	await _shot("15_smithy_ground_brannoc")
	await _forms(FORM_YAW, "")
	main.back()
	await _settle(5)
	await _open("smithy", 1)
	await _shot("18_smithy_quarters_upstairs")
