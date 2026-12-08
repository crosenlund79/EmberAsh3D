extends Node
## Ember & Ash — The Art of Ash: one executable, two visual directions of the
## same workshop. Shared: Sim (life), Lighting, CameraRig, HUD. Per direction:
## a Diorama built with its Style. Switching only toggles which Diorama is
## visible; camera, time of day, characters and their poses are untouched.
##
## Command line (after --): --style=vox  --night  --no-ui  --no-tilt

var sim: Sim
var lighting: Lighting
var camrig: CameraRig
var hud: Hud
var dioramas := {}
var style_id := "3d"
var selected := 0
var ui_on := true
var ready_ids := {}
var _perf_t := 0.0
var tris := {}

signal all_built


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	sim = Sim.new()
	sim.name = "Sim"
	add_child(sim)
	lighting = Lighting.new()
	add_child(lighting)
	camrig = CameraRig.new()
	add_child(camrig)
	hud = Hud.new()
	add_child(hud)
	for id in ["3d", "vox"]:
		var d := Diorama.new()
		d.setup(Style.make(id), sim)
		d.visible = false
		add_child(d)
		dioramas[id] = d
	sim.strike.connect(func(_p, pw): lighting.strike_flash(pw))
	hud.style_pressed.connect(set_style)
	hud.night_pressed.connect(toggle_night)
	hud.tilt_pressed.connect(toggle_tilt)
	hud.select_pressed.connect(func(step): select(selected + step))
	hud.slot_pressed.connect(cycle_slot)
	hud.random_pressed.connect(func(): sim.randomize_loadout(sim.actors[selected].id))
	hud.follow_pressed.connect(func(): camrig.follow = dioramas[style_id].rigs.get(sim.actors[selected].id))
	sim.loadout_changed.connect(func(_id): hud.set_actor(sim.actors[selected]))
	if "--night" in args:
		lighting.set_night(true)
		lighting.snap()
	if "--no-tilt" in args:
		lighting.tilt_shift = false
	if "--no-ui" in args:
		ui_on = false
		hud.set_visible_ui(false)
	for a in args:
		if a.begins_with("--style="):
			style_id = a.substr(8)
	hud.set_night(lighting.night)
	select(2)
	_build_all()


func _build_all() -> void:
	var first := style_id
	var second := "vox" if first == "3d" else "3d"
	hud.show_loading(true, "Raising the workshop…", 0.0)
	var d1: Diorama = dioramas[first]
	d1.progress.connect(func(f, what): hud.show_loading(true, "Building %s — %s" % [d1.style.title, what], f))
	sim.paused = true
	await d1.build()
	ready_ids[first] = true
	hud.show_loading(false)
	set_style(first)
	sim.paused = false
	var d2: Diorama = dioramas[second]
	d2.progress.connect(func(f, _w):
		hud.bg_status.text = "" if f >= 1.0 else "Preparing %s… %d%%" % [d2.style.title, int(f * 100)])
	await d2.build()
	ready_ids[second] = true
	hud.bg_status.text = ""
	if style_id == second:
		set_style(second)
	for id in dioramas:
		tris[id] = (dioramas[id] as Diorama).count_triangles()
	all_built.emit()


func set_style(id: String) -> void:
	style_id = id
	hud.set_style(dioramas[id].style)
	if not ready_ids.has(id):
		hud.show_loading(true, "Still building %s — one moment" % dioramas[id].style.title, 0.5)
		return
	hud.show_loading(false)
	for k in dioramas:
		(dioramas[k] as Diorama).visible = k == id
	if camrig.follow != null:
		camrig.follow = dioramas[id].rigs.get(sim.actors[selected].id)


func toggle_night() -> void:
	lighting.set_night(not lighting.night)
	hud.set_night(lighting.night)


func toggle_tilt() -> void:
	lighting.tilt_shift = not lighting.tilt_shift
	hud.btn_tilt.set_pressed_no_signal(lighting.tilt_shift)


func select(i: int) -> void:
	selected = posmod(i, sim.actors.size())
	hud.set_actor(sim.actors[selected])
	if camrig.follow != null:
		camrig.follow = dioramas[style_id].rigs.get(sim.actors[selected].id)


func cycle_slot(slot: String, step: int) -> void:
	var a = sim.actors[selected]
	var opts := DemoData.items_for_slot(slot)
	var cur: String = a.loadout.get(slot, "")
	var i := opts.find(cur)
	sim.set_item(a.id, slot, opts[posmod(i + step, opts.size())])


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_TAB:
				# keyboard test mode: Tab walks the interface (1 / 2 still switch)
				if DevSettings.keyboard_mode:
					if get_viewport().gui_get_focus_owner() == null:
						hud.focus_first()
				else:
					set_style("vox" if style_id == "3d" else "3d")
			KEY_1:
				set_style("3d")
			KEY_2:
				set_style("vox")
			KEY_N:
				toggle_night()
			KEY_T:
				toggle_tilt()
			KEY_H:
				ui_on = not ui_on
				hud.set_visible_ui(ui_on)
			KEY_C:
				select(selected + 1)
			KEY_K:
				sim.randomize_loadout(sim.actors[selected].id)
			KEY_F:
				camrig.follow = null if camrig.follow != null else dioramas[style_id].rigs.get(sim.actors[selected].id)
			KEY_R:
				camrig.reset()
			KEY_SPACE:
				sim.paused = not sim.paused
			KEY_F12:
				screenshot("user://ember_ash_%s_%d.png" % [style_id, Time.get_ticks_msec()])
	elif ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_pick((ev as InputEventMouseButton).position)


func _pick(at: Vector2) -> void:
	var best := -1
	var best_d := 70.0
	for i in sim.actors.size():
		var a = sim.actors[i]
		var p: Vector3 = a.pos + Vector3(0, a.dims["height"] * 0.6, 0)
		if camrig.cam.is_position_behind(p):
			continue
		var s := camrig.cam.unproject_position(p)
		var d := s.distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		select(best)


func screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


func _process(delta: float) -> void:
	var d: Diorama = dioramas[style_id]
	d.update_cutaway(camrig.cam.global_position, camrig._f)
	lighting.update_dof(camrig._d)
	_perf_t -= delta
	if _perf_t <= 0.0:
		_perf_t = 0.5
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var t := "%d fps  ·  %.1f ms  ·  %d draw calls  ·  %.2fM primitives" % [Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()), dc, pr / 1e6]
		if d.built:
			t += "\nbuilt in %.1f s from %d shape parts" % [d.stats["build_ms"] / 1000.0, d.stats["parts"]]
		hud.set_perf(t)
