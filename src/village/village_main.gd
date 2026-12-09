extends Node
## Ember & Ash — Voxel Pilot 002: the village of Ashford.
##
## Presentation states (see docs/PILOT_002.md):
##   Overview  camera >= TIER_STREET m: whole diorama, every roof on, people as
##             one-mesh figures, small clutter and particles culled.
##   Street    closer: full-detail props and buildings nearby, animated people
##             near the camera, item auras with particles.
##   Building  one selected building: roof lifted, camera-side walls cut,
##             interior built, lit and populated. Entered by clicking a
##             building or by zooming in on one; left with Esc or by zooming
##             back out.
##
## Command line (after --): --scenario=workshop|small|village|settlement|stress
##   --night  --select=<building id>  --no-ui  --no-tilt  --pilot001

const TIER_STREET := 34.0     # camera distance: overview at or above this
const AUTO_ENTER := 10.0      # zooming closer than this onto a building opens it
const AUTO_EXIT := 30.0       # zooming out past this while inside closes it
const OVERVIEW := {"focus": Vector3(0.0, -1.0, 6.5), "yaw": 24.0, "pitch": 48.0, "dist": 74.0}

const SCENARIOS := {
	"workshop": {"tiles": 1, "pop": 0, "only_smithy": true, "title": "Single workshop"},
	"small": {"tiles": 1, "pop": 6, "title": "Small village"},
	"village": {"tiles": 1, "pop": 14, "title": "Populated village"},
	"settlement": {"tiles": 3, "pop": 14, "title": "Larger settlement (3 x 3 blocks)"},
	"stress": {"tiles": 5, "pop": 16, "title": "Stress test (5 x 5 blocks)"},
}

var wsim: Sim
var vsim: VillageSim
var village: Village
var people: PeopleView
var lighting: VillageLighting
var camrig: CameraRig
var hud: VillageHud
var selected: Building = null
var picked = null
var scenario := "village"
var ui_on := true
var ready_done := false
var _perf_t := 0.0
var _hover_t := 0.0
var _ctx_t := 0.0
var _closing: Array = []

signal built


## Stops the mesh workers on exit (quitting mid-bake used to abort).
func _exit_tree() -> void:
	VoxBake.shutdown()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--pilot001" in args:
		get_tree().change_scene_to_file.call_deferred("res://src/main/main.tscn")
		return
	for a in args:
		if a.begins_with("--scenario="):
			scenario = a.substr(11)
	if "--cold" in args:
		VoxBake.use_disk = false   # benchmark: voxelise everything, no disk cache
	if not SCENARIOS.has(scenario):
		scenario = "village"
	var sc: Dictionary = SCENARIOS[scenario]
	wsim = Sim.new()
	wsim.name = "WorkshopSim"
	add_child(wsim)
	lighting = VillageLighting.new()
	add_child(lighting)
	camrig = CameraRig.new()
	camrig.min_d = 3.5
	camrig.max_d = 100.0
	camrig.bounds = Rect2(-20.0, -12.0, 40.0, 38.0)
	camrig.far_clip = 320.0
	add_child(camrig)
	hud = VillageHud.new()
	add_child(hud)
	var n: int = sc["tiles"]
	var tiles := [Vector3.ZERO]
	for i in n:
		for j in n:
			var t := Vector3((i - n / 2) * 47.5, 0, (j - n / 2) * 45.5)
			if t != Vector3.ZERO:
				tiles.append(t)
	village = Village.new()
	village.setup(tiles, wsim)
	add_child(village)
	if "--night" in args:
		lighting.set_night(true)
		lighting.snap()
	if "--no-tilt" in args:
		lighting.tilt_shift = false
	if "--no-ui" in args:
		ui_on = false
		hud.set_visible_ui(false)
	camrig.set_view(OVERVIEW["focus"], OVERVIEW["yaw"], OVERVIEW["pitch"], OVERVIEW["dist"])
	await _build(sc, tiles)
	for a in args:
		if a.begins_with("--select="):
			select(village.by_id.get(a.substr(9)))
	if sc.get("only_smithy", false):
		_only_smithy()
	ready_done = true
	built.emit()


func _build(sc: Dictionary, tiles: Array) -> void:
	hud.show_loading(true, "Raising Ashford…", 0.0)
	wsim.paused = true
	village.progress.connect(func(f, what): hud.show_loading(true, "Raising Ashford — %s" % what, f * 0.85))
	await village.build()
	vsim = VillageSim.new()
	vsim.name = "VillageSim"
	add_child(vsim)
	vsim.setup(village.buildings, village.props, sc["pop"], tiles)
	vsim.set_night(lighting.night)
	people = PeopleView.new()
	people.sim = vsim
	people.wsim = wsim
	people.wdio = village.diorama
	people.village = village
	add_child(people)
	hud.show_loading(true, "Raising Ashford — the villagers", 0.9)
	await people.build(get_tree())
	lighting.village = village
	lighting.people = people
	wsim.paused = false
	wsim.strike.connect(func(_p, _pw): pass)
	hud.show_loading(false)
	_refresh_ctx()


func _only_smithy() -> void:
	for b in village.all_buildings:
		if b != village.smithy:
			(b as Node3D).visible = false
	for pn in village.prop_nodes:
		(pn[0] as Node3D).get_parent().visible = false
	for a in vsim.actors:
		(people.views[a.id]["root"] as Node3D).visible = false


# --- selection ----------------------------------------------------------------------

func select(b: Building) -> void:
	if b == null or b == selected:
		return
	if selected:
		_deselect_now()
	selected = b
	lighting.set_selected(b)
	b.select(get_tree())
	# frame the building: keep the turn, look down into it
	var r := maxf(b.w, b.d)
	camrig.follow = null
	camrig.set_view(b.to_world(Vector3(0, 0.6, 0)), rad_to_deg(camrig.yaw), 54.0, clampf(r * 1.35 + 3.5, 9.0, 18.0), false)
	picked = null
	hud.show_person(null)
	_refresh_ctx()


func _deselect_now() -> void:
	if selected == null:
		return
	selected.deselect()
	_closing.append(selected)
	selected = null
	lighting.set_selected(null)


func deselect(to_overview := true) -> void:
	if selected == null:
		return
	_deselect_now()
	if to_overview:
		camrig.set_view(OVERVIEW["focus"], rad_to_deg(camrig.yaw), OVERVIEW["pitch"], OVERVIEW["dist"], false)
	picked = null
	hud.show_person(null)
	_refresh_ctx()


func toggle_night() -> void:
	lighting.set_night(not lighting.night)
	if vsim:
		vsim.set_night(lighting.night)
	_refresh_ctx()


func _unhandled_input(ev: InputEvent) -> void:
	if not ready_done:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_ESCAPE:
				deselect()
			KEY_N:
				toggle_night()
			KEY_T:
				lighting.tilt_shift = not lighting.tilt_shift
			KEY_H:
				ui_on = not ui_on
				hud.set_visible_ui(ui_on)
			KEY_R:
				deselect()
				camrig.set_view(OVERVIEW["focus"], OVERVIEW["yaw"], OVERVIEW["pitch"], OVERVIEW["dist"], false)
			KEY_SPACE:
				wsim.paused = not wsim.paused
				vsim.paused = wsim.paused
			KEY_F12:
				screenshot("user://ashford_%d.png" % Time.get_ticks_msec())
			KEY_F:
				# keyboard test mode: the primary action at the aim point
				if DevSettings.keyboard_mode:
					_click(camrig.aim_point())
			KEY_TAB:
				if DevSettings.keyboard_mode and get_viewport().gui_get_focus_owner() == null:
					hud.focus_first()
	elif ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((ev as InputEventMouseButton).position)


func _click(at: Vector2) -> void:
	var sel_id := selected.id if selected else ""
	var p := people.person_at(camrig.cam, at, sel_id)
	if not p.is_empty() and camrig._d < TIER_STREET:
		picked = p["actor"]
		hud.show_person(picked)
		return
	var b := village.building_at_screen(camrig.cam, at)
	if b and b != selected:
		select(b)


func screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


# --- per frame ----------------------------------------------------------------------

func tier() -> String:
	if selected:
		return "building"
	return "overview" if camrig._d >= TIER_STREET else "street"


func _process(delta: float) -> void:
	if not ready_done or people == null:
		return
	var cam_pos := camrig.cam.global_position
	# diorama framing: the subject sits in the free space left of the panel
	var vw := get_viewport().get_visible_rect().size
	var half_w := camrig._d * tan(deg_to_rad(camrig.cam.fov * 0.5)) * vw.x / maxf(1.0, vw.y)
	var free_px := (VillageHud.PANEL_W + 44.0) if ui_on else 0.0
	camrig.cam.h_offset = lerpf(camrig.cam.h_offset, free_px * 0.5 / (vw.x * 0.5) * half_w, 1.0 - exp(-delta * 6.0))
	# zoom-driven building view
	if selected == null and camrig.dist < AUTO_ENTER:
		for b in village.buildings:
			if (b as Building).contains_xz(camrig.focus, 1.5):
				select(b)
				break
	elif selected and camrig.dist > AUTO_EXIT:
		deselect(false)
	if selected:
		selected.update_selected(delta, cam_pos)
		if selected == village.smithy:
			village.diorama.update_cutaway(cam_pos, camrig._f)
	for b in _closing.duplicate():
		(b as Building).update_selected(delta, cam_pos)
		if (b as Building).open_k <= 0.0:
			_closing.erase(b)
	people.update(delta, cam_pos, selected.id if selected else "")
	lighting.update_dof(camrig._d)
	hud.set_night_k(lighting.blend)
	hud.set_mode({"overview": "Overview", "street": "In the lanes", "building": "Inside — " + (selected.data["name"] if selected else "")}[tier()]
		+ ("  ·  Night" if lighting.night else "  ·  Day"))
	_hover_t -= delta
	if _hover_t <= 0.0:
		_hover_t = 0.12
		var mp := camrig.aim_point() if DevSettings.keyboard_mode else get_viewport().get_mouse_position()
		var b := village.building_at_screen(camrig.cam, mp)
		hud.show_hover(b.data["name"] if b and b != selected else "", mp)
	_ctx_t -= delta
	if _ctx_t <= 0.0:
		_ctx_t = 0.5
		_refresh_ctx()
	_perf_t -= delta
	if _perf_t <= 0.0:
		_perf_t = 0.5
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		hud.set_perf("%d fps  ·  %.1f ms  ·  %d draw calls  ·  %.2fM triangles\n%s  ·  people drawn %d detailed, %d simple, %d indoors unseen" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()), dc, pr / 1e6,
			SCENARIOS[scenario]["title"], people.stats["lod0"], people.stats["lod1"], people.stats["hidden"]])


func _refresh_ctx() -> void:
	if vsim == null:
		return
	if selected:
		var occ := []
		if selected.id == "smithy":
			for a in wsim.actors:
				if a.pos.z < 4.3:
					occ.append(a)
		occ.append_array(vsim.count_inside(selected.id))
		hud.show_building(selected, occ)
	else:
		var inside := 0
		for a in vsim.actors:
			if (a as VillageSim.Villager).inside != "" and (a as VillageSim.Villager).tile == Vector3.ZERO:
				inside += 1
		hud.show_village(vsim.actors.size() - inside, inside, lighting.night)
	if picked:
		hud.show_person(picked)
