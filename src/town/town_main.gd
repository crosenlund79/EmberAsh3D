extends Node
## Ember & Ash — Operation 003 "Beneath the Surface": the town and the
## Underforge.
##
## Three layers, kept apart:
##   world state   TownWorld: people, places, activities, the protagonist's
##                 form and location, the four cells. Authoritative.
##   demo          TownDemo (src/town/demo/): temporary behaviour and demo
##                 controls that move world state; stands in for systems that
##                 do not exist yet. No rules.
##   presentation  this controller and the District / TownBuilding /
##                 Underforge / TownPeople / TownLighting / TownAudio /
##                 TownHud nodes. View state lives here (which district or
##                 realm is looked at, the selected building and its floor);
##                 the world never reads it.
##
## Views (see docs/IMPLEMENTATION_STATUS.md):
##   District     one square diorama in full; the other districts at a cheap
##                far level-of-detail past its edges, no lights, no people.
##   Building     a functional establishment opened: roof and upper floors
##                hidden, the active floor furnished, lit and populated.
##   Underforge   its own diorama below Ironhand Lane; the surface is hidden.
##
## Command line (after --): --district=<id> --select=<building> --floor=<k>
##   --under --form=necro --night --no-ui --no-tilt --cold
##   --pilot001 (Pilot 001 workshop) --pilot002 (Pilot 002 village)
##
## Keyboard-only test mode (DevSettings, docs/KEYBOARD_TEST_MODE.md): a
## playtesting utility. The arrows look, F is the primary action (what a left
## click would do, at the aim point: where the camera's orbit centre is drawn),
## Q / Shift+Q the secondary (aim at the next / previous target), B transforms
## (F is taken), Tab / Enter work the interface. Esc at the top level opens the
## pause / settings panel in either profile.

const OVERVIEW := {"yaw": 24.0, "pitch": 52.0, "dist": 94.0}
const UNDER_VIEW := {"focus": Vector3(-7.5, -6.6, 46.0), "yaw": 18.0, "pitch": 56.0, "dist": 46.0}
const AUTO_ENTER := 9.0
const AUTO_EXIT := 32.0

var world: TownWorld
var demo: TownDemo
var districts := {}
var underforge: Underforge
var people: TownPeople
var lighting: TownLighting
var audio: TownAudio
var camrig: CameraRig
var hud: TownHud

var district := "ironhand"
var under := false
var selected: TownBuilding = null
var house: TownBuilding = null        # a private house picked (exterior info only)
var picked = null
var ui_on := true
var ready_done := false
var busy := false
var _pending := ""
var _perf_t := 0.0
var _hover_t := 0.0
var _ctx_t := 0.0
var _edge_t := 0.0
var _t := 0.0
var _pause_was := false
var _kb_list: Array = []        # keyboard targets: [{pos, node?}]
var _kb_key := ""
var _kb_i := -1

signal built


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--pilot001" in args:
		get_tree().change_scene_to_file.call_deferred("res://src/main/main.tscn")
		return
	if "--pilot002" in args:
		get_tree().change_scene_to_file.call_deferred("res://src/village/village_main.tscn")
		return
	if "--cold" in args:
		VoxBake.use_disk = false
	for a in args:
		if a.begins_with("--district=") and TownData.DISTRICTS.has(a.substr(11)):
			district = a.substr(11)
	world = TownWorld.new()
	world.name = "TownWorld"
	add_child(world)
	demo = TownDemo.new()
	demo.name = "TownDemo"
	add_child(demo)
	demo.setup(world)
	if "--form=necro" in args:
		world.set_form("necro")
	lighting = TownLighting.new()
	add_child(lighting)
	camrig = CameraRig.new()
	camrig.min_d = 3.5
	camrig.max_d = 110.0
	camrig.far_clip = 360.0
	var all := Rect2(-24.0, -24.0, TownData.S * 2.0, TownData.S * 2.0)
	camrig.bounds = all.grow(-1.0)
	add_child(camrig)
	audio = TownAudio.new()
	add_child(audio)
	hud = TownHud.new()
	add_child(hud)
	hud.district_pressed.connect(func(d): travel(d))
	hud.realm_pressed.connect(func(): go_under(not under))
	hud.form_pressed.connect(func(): demo.toggle_form())
	hud.night_pressed.connect(toggle_night)
	hud.floor_pressed.connect(func(k): set_floor(k))
	hud.back_pressed.connect(func(): back())
	hud.menu_pressed.connect(open_menu)
	hud.menu_closed.connect(close_menu)
	hud.keyboard_mode_toggled.connect(set_keyboard_mode)
	demo.voice.connect(func(line, who): hud.say(line, who))
	world.form_changed.connect(func(_f): _refresh_ctx())
	var bl := TownData.buildings()
	for did in TownData.ORDER:
		var d := District.new()
		d.setup(did, bl)
		add_child(d)
		districts[did] = d
	underforge = Underforge.new()
	underforge.visible = false
	add_child(underforge)
	if "--night" in args:
		lighting.set_night(true)
	if "--no-tilt" in args:
		lighting.tilt_shift = false
	if "--no-ui" in args:
		ui_on = false
		hud.set_visible_ui(false)
	lighting.snap()
	_overview(false)
	await _build()
	for a in args:
		if a.begins_with("--select="):
			var b := _building(a.substr(9))
			if b:
				if b.district != district:
					await travel(b.district, true)
				var f := 0
				for q in args:
					if q.begins_with("--floor="):
						f = int(q.substr(8))
				await select(b, f)
	if "--under" in args:
		await go_under(true, true)
	ready_done = true
	_refresh_ctx()
	built.emit()


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	world.paused = true
	hud.show_loading(true, "Raising the town…", 0.0)
	# the viewed district in full, the others at their far level of detail
	var n := 0
	for did in [district] + TownData.ORDER.filter(func(x): return x != district):
		var lvl := "full" if did == district else "far"
		var label := "Raising the town — %s" % TownData.DISTRICTS[did]["name"]
		var frac := 0.08 + 0.5 * n / 4.0
		hud.show_loading(true, label, frac)
		var d: District = districts[did]
		var jobs := d.jobs_for(lvl)
		await VoxBake.build(jobs, get_tree(), func(): hud.show_loading(true, label, frac))
		d.apply(lvl, jobs)
		n += 1
	hud.show_loading(true, "The townsfolk…", 0.62)
	people = TownPeople.new()
	people.world = world
	add_child(people)
	var extra := [{"look": TownCast.BRANNOC, "loadout": {"armour": "apron_smith", "main": "smith_hammer", "off": "tongs"}},
		{"look": TownCast.NECRO, "loadout": {}}]
	await people.build(get_tree(), extra, func(): hud.show_loading(true, "The townsfolk…", 0.7))
	hud.show_loading(true, "Beneath the surface…", 0.85)
	underforge.progress.connect(func(f, what): hud.show_loading(true, "Beneath the surface — %s" % what, 0.85 + f * 0.13))
	await underforge.build(get_tree())
	underforge.visible = false
	lighting.people = people
	_apply_district()
	world.paused = false
	hud.show_loading(false)
	print("town built in %d ms (VoxBake: %s)" % [Time.get_ticks_msec() - t0, str(VoxBake.stats)])


func _building(id: String) -> TownBuilding:
	for did in districts:
		for b in (districts[did] as District).buildings:
			if (b as TownBuilding).id == id:
				return b
	return null


func _apply_district() -> void:
	var d: District = districts[district]
	lighting.lamps = d.lamps
	var sp := []
	for b in d.buildings:
		sp.append_array((b as TownBuilding).spill)
	lighting.spill = sp
	audio.set_view(district, under, lighting.night)
	hud.set_nav(district, under)


# --- navigation ---------------------------------------------------------------------

func _overview(smooth := true) -> void:
	var c := TownData.centre(district)
	camrig.follow = null
	camrig.set_view(c + Vector3(0, -1.0, 2.0), OVERVIEW["yaw"], OVERVIEW["pitch"], OVERVIEW["dist"], not smooth)


## Travel to another district: the camera glides across; the new district is
## brought to full detail and the old one dropped to its far level.
func travel(did: String, instant := false, keep_view := false) -> void:
	if under:
		await go_under(false)
	if did == district and not instant:
		back(true)
		return
	if busy:
		_pending = did
		return
	busy = true
	_deselect_now()
	picked = null
	hud.show_person(null)
	var old := district
	district = did
	if not keep_view:
		camrig.smooth = 2.6
		_overview(not instant)
	var d: District = districts[did]
	var jobs := d.jobs_for("full")
	await VoxBake.build(jobs, get_tree())
	d.apply("full", jobs)
	if old != did:
		var od: District = districts[old]
		od.set_level("far")
		var oj := od.jobs_for("far")
		await VoxBake.build(oj, get_tree())
		od.apply("far", oj)
	_apply_district()
	_refresh_ctx()
	if not instant and not keep_view:
		await get_tree().create_timer(1.2).timeout
	camrig.smooth = 7.0
	busy = false
	if _pending != "":
		var p := _pending
		_pending = ""
		travel(p)


## Surface <-> Underforge. Going down by the pond: the camera closes in on the
## thicket over the hidden opening, the screen darkens, and the Underforge
## diorama replaces the town. Coming up: back to Ironhand Lane.
func go_under(v: bool, instant := false) -> void:
	if v == under or busy:
		return
	busy = true
	_deselect_now()
	picked = null
	hud.show_person(null)
	if v:
		if district != "ironhand":
			busy = false
			await travel("ironhand", true)
			busy = true
		if not instant:
			camrig.smooth = 2.2
			camrig.set_view(TownData.HIDDEN_ENTRANCE + Vector3(0, 0.4, 0.6), rad_to_deg(camrig.yaw), 38.0, 7.0, false)
			await get_tree().create_timer(1.3).timeout
			await hud.fade_to(1.0, 0.45)
		under = true
		for did in districts:
			(districts[did] as District).visible = false
		underforge.visible = true
		lighting.set_under(true)
		lighting.snap()
		camrig.bounds = UnderforgeData.BOUNDS
		camrig.smooth = 7.0
		camrig.set_view(UnderforgeData.PASSAGE[1] + Vector3(0, 0, 2.0), UNDER_VIEW["yaw"], 46.0, 12.0, true)
		camrig.set_view(UNDER_VIEW["focus"], UNDER_VIEW["yaw"], UNDER_VIEW["pitch"], UNDER_VIEW["dist"], instant)
		if not instant:
			camrig.smooth = 1.8
			await hud.fade_to(0.0, 0.6)
			await get_tree().create_timer(1.2).timeout
			camrig.smooth = 7.0
	else:
		if not instant:
			await hud.fade_to(1.0, 0.4)
		under = false
		underforge.visible = false
		for did in districts:
			(districts[did] as District)._apply_level()
		lighting.set_under(false)
		lighting.snap()
		camrig.bounds = Rect2(-24.0, -24.0, TownData.S * 2.0, TownData.S * 2.0).grow(-1.0)
		camrig.set_view(TownData.HIDDEN_ENTRANCE + Vector3(0, 0.4, 0.6), rad_to_deg(camrig.yaw), 38.0, 8.0, true)
		_overview(not instant)
		if not instant:
			camrig.smooth = 2.0
			await hud.fade_to(0.0, 0.5)
			await get_tree().create_timer(1.2).timeout
			camrig.smooth = 7.0
	_apply_district()
	busy = false
	_refresh_ctx()


## Demo control G: the protagonist goes below or comes up; the view follows.
func demo_realm() -> void:
	demo.toggle_realm()
	var below: bool = world.protagonist.realm == "underforge"
	await go_under(below)
	if not below:
		var b := _building("smithy")
		await select(b, 0)


## Panning past a district's edge: carry on into the next diorama, keeping the view.
func _edge_travel(did: String) -> void:
	await travel(did, false, true)


func back(to_overview := true) -> void:
	camrig.follow = null
	if selected or house:
		_deselect_now()
		if to_overview:
			if under:
				camrig.set_view(UNDER_VIEW["focus"], rad_to_deg(camrig.yaw), UNDER_VIEW["pitch"], UNDER_VIEW["dist"], false)
			else:
				_overview()
	elif under:
		camrig.set_view(UNDER_VIEW["focus"], rad_to_deg(camrig.yaw), UNDER_VIEW["pitch"], UNDER_VIEW["dist"], false)
	else:
		_overview()
	picked = null
	hud.show_person(null)
	_refresh_ctx()


# --- buildings and floors -------------------------------------------------------------

func select(b: TownBuilding, f := 0) -> void:
	if b == null or under:
		return
	if not b.accessible:
		_deselect_now()
		if house != b:
			demo.private_house()
		house = b
		_refresh_ctx()
		return
	if b == selected:
		return
	_deselect_now()
	selected = b
	picked = null
	hud.show_person(null)
	camrig.follow = null
	var r := maxf(b.w, b.d)
	camrig.set_view(b.to_world(Vector3(0, float(b.bases[clampi(f, 0, b.n_storeys - 1)]) + 0.6, 0)), rad_to_deg(camrig.yaw), 54.0, clampf(r * 1.35 + 4.0, 10.0, 19.0), false)
	lighting.set_selected(b)
	_refresh_ctx()
	await b.select(get_tree(), f)
	_refresh_ctx()


func set_floor(k: int) -> void:
	if selected == null:
		return
	k = clampi(k, 0, selected.n_storeys - 1)
	if k == selected.floor:
		return
	var b := selected
	camrig.focus.y = float(b.bases[k]) + 0.6
	lighting.set_selected(b)
	_refresh_ctx()
	await b.set_floor(get_tree(), k)
	lighting.set_selected(b)
	_refresh_ctx()


func _deselect_now() -> void:
	house = null
	if selected == null:
		return
	selected.deselect()
	selected = null
	lighting.set_selected(null)


func toggle_night() -> void:
	lighting.set_night(not lighting.night)
	audio.set_view(district, under, lighting.night)
	_refresh_ctx()


# --- input -------------------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if not ready_done:
		return
	if hud.menu_open:
		if ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).keycode == KEY_ESCAPE:
			close_menu()
			get_viewport().set_input_as_handled()
		return
	var kb := DevSettings.keyboard_mode
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).keycode:
			KEY_ESCAPE:
				escape()
			KEY_N:
				toggle_night()
			KEY_F:
				if kb:
					kb_primary()
				else:
					demo.toggle_form()
			KEY_B:
				if kb:
					demo.toggle_form()
			KEY_Q:
				if kb:
					kb_secondary(-1 if (ev as InputEventKey).shift_pressed else 1)
			KEY_TAB:
				# the GUI moves focus once a button holds it; this is the first press
				if kb and get_viewport().gui_get_focus_owner() == null:
					hud.focus_first()
					get_viewport().set_input_as_handled()
			KEY_G:
				demo_realm()
			KEY_T:
				lighting.tilt_shift = not lighting.tilt_shift
			KEY_H:
				ui_on = not ui_on
				hud.set_visible_ui(ui_on)
			KEY_PAGEUP:
				if selected:
					set_floor(selected.floor + 1)
			KEY_PAGEDOWN:
				if selected:
					set_floor(selected.floor - 1)
			KEY_1, KEY_2, KEY_3, KEY_4:
				travel(TownData.ORDER[(ev as InputEventKey).keycode - KEY_1])
			KEY_SPACE:
				world.paused = not world.paused
			KEY_F12:
				screenshot("user://town_%d.png" % Time.get_ticks_msec())
	elif ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((ev as InputEventMouseButton).position)


## Esc: back out of whatever is open; at the top level (the district or the
## Underforge overview, camera at rest) it pauses and opens the settings.
func escape() -> void:
	if busy:
		return
	if selected or house or picked != null or camrig.follow != null:
		back()
		return
	var f: Vector3 = UNDER_VIEW["focus"] if under else TownData.centre(district) + Vector3(0, -1.0, 2.0)
	var d: float = UNDER_VIEW["dist"] if under else OVERVIEW["dist"]
	if camrig.focus.distance_to(f) > 1.0 or absf(camrig.dist - d) > 1.0:
		back()
		return
	open_menu()


func open_menu() -> void:
	if hud.menu_open or busy:
		return
	_pause_was = world.paused
	world.paused = true
	camrig.input_enabled = false
	DevSettings.apply_input_map(true)
	hud.show_hover("", Vector2.ZERO)
	hud.show_menu(true)


func close_menu() -> void:
	if not hud.menu_open:
		return
	hud.show_menu(false)
	world.paused = _pause_was
	camrig.input_enabled = true
	DevSettings.apply_input_map(false)


func set_keyboard_mode(on: bool) -> void:
	DevSettings.set_keyboard_mode(on, hud.menu_open)
	hud.apply_keyboard_mode(on)
	_kb_key = ""


# --- keyboard test mode: primary / secondary actions -----------------------------------

## F: what a left click does, at the aim point (no cursor, no mouse).
func kb_primary() -> void:
	_click(camrig.aim_point())


## Q / Shift+Q: aim at the next / previous thing F can act on here — the open
## establishments and the way down in a district, the people on an open
## floor, the Underforge's named places and the people below. People are
## followed, so the aim stays on them as they move.
func kb_secondary(step: int) -> void:
	if busy:
		return
	var key := "%s|%s|%s|%d|%s" % [under, district, selected.id if selected else "", selected.floor if selected else -1, camrig.dist < 30.0]
	if key != _kb_key:
		_kb_key = key
		_kb_list = _kb_targets()
		_kb_i = -1 if step > 0 else 0
	if _kb_list.is_empty():
		return
	_kb_i = posmod(_kb_i + step, _kb_list.size())
	var t: Dictionary = _kb_list[_kb_i]
	var n = t.get("node")
	if n != null and is_instance_valid(n):
		camrig.follow = n
	else:
		camrig.follow = null
		camrig.focus = t["pos"]


func _kb_targets() -> Array:
	var out := []
	if under:
		for pn in underforge.prop_nodes:
			var e: Dictionary = pn["e"]
			if e.has("name"):
				var p: Vector3 = UnderforgeData.PASSAGE[2] if e["type"] == "passage" else e["pos"]
				out.append({"pos": p})
	elif selected == null:
		var d: District = districts[district]
		for b in d.buildings:
			if (b as TownBuilding).accessible:
				out.append({"pos": (b as TownBuilding).global_position})
		if d.entrance:
			out.append({"pos": d.entrance.global_position})
	if under or selected != null or camrig.dist < 30.0:
		var v := view_state()
		for p in world.people:
			if people.shown(p, v):
				out.append({"pos": p.pos, "node": people.views[p.id]["root"]})
	# left to right as seen now, so Q sweeps across the view
	var cam := camrig.cam
	out.sort_custom(func(a, b): return cam.unproject_position(a["pos"]).x < cam.unproject_position(b["pos"]).x)
	return out


func _click(at: Vector2) -> void:
	if busy:
		return
	var p = people.person_at(camrig.cam, at)
	if p != null and (camrig._d < 30.0 or selected != null or under):
		picked = p
		hud.show_person(p)
		return
	if under:
		var e := underforge.prop_at_screen(camrig.cam, at)
		if e.get("type", "") == "passage":
			go_under(false)
		return
	var d: District = districts[district]
	var pe := d.prop_at_screen(camrig.cam, at)
	if pe.get("entrance", false):
		go_under(true)
		return
	var b := d.building_at_screen(camrig.cam, at)
	if b and b != selected:
		select(b)


func screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))


# --- per frame ------------------------------------------------------------------------

func view_state() -> Dictionary:
	return {"realm": "underforge" if under else "surface", "district": district,
		"building": selected.id if selected else "", "floor": selected.floor if selected else -1}


func _process(delta: float) -> void:
	hud.tick(delta)
	if not ready_done or people == null:
		return
	_t += delta
	var cam_pos := camrig.cam.global_position
	var vw := get_viewport().get_visible_rect().size
	var half_w := camrig._d * tan(deg_to_rad(camrig.cam.fov * 0.5)) * vw.x / maxf(1.0, vw.y)
	var free_px := (TownHud.PANEL_W + 44.0) if ui_on else 0.0
	camrig.cam.h_offset = lerpf(camrig.cam.h_offset, free_px * 0.5 / (vw.x * 0.5) * half_w, 1.0 - exp(-delta * 6.0))
	if not busy and not under:
		# zoom into an open building to enter it; zoom out to leave
		if selected == null and camrig.dist < AUTO_ENTER:
			for b in (districts[district] as District).buildings:
				if (b as TownBuilding).accessible and (b as TownBuilding).contains_xz(camrig.focus, 1.0):
					select(b)
					break
		elif selected and camrig.dist > AUTO_EXIT:
			back(false)
		# panning across a district's edge carries the view into the next one
		_edge_t -= delta
		if _edge_t <= 0.0 and selected == null:
			_edge_t = 0.4
			var here := TownData.district_at(camrig.focus)
			if here != "" and here != district and not TownData.rect(district).grow(4.0).has_point(Vector2(camrig.focus.x, camrig.focus.z)):
				_edge_travel(here)
	if selected:
		selected.update_selected(cam_pos)
	people.update(cam_pos, view_state())
	if under:
		underforge.update(_t, lighting.heat)
	else:
		(districts[district] as District).update_animals(_t)
	lighting.update_dof(camrig._d)
	hud.set_night_k(lighting.blend, lighting.under_k)
	hud.set_demo(world.form, world.protagonist.realm == "underforge", lighting.night)
	var mode := ""
	if under:
		mode = "Below ground  ·  The Underforge"
	elif selected:
		mode = "Inside  ·  %s  ·  %s" % [selected.data["name"], selected.floor_name(selected.floor)]
	else:
		mode = TownData.DISTRICTS[district]["name"] + ("  ·  Night" if lighting.night else "  ·  Autumn day")
	hud.set_mode(mode)
	_hover_t -= delta
	if _hover_t <= 0.0:
		_hover_t = 0.12
		_hover()
	_ctx_t -= delta
	if _ctx_t <= 0.0:
		_ctx_t = 0.5
		_refresh_ctx()
	_perf_t -= delta
	if _perf_t <= 0.0:
		_perf_t = 0.5
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		hud.set_perf("%d fps  ·  %.1f ms  ·  %d draw calls  ·  %.2fM triangles\npeople drawn %d detailed, %d simple; %d elsewhere (simulated, not drawn)" % [
			Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()), dc, pr / 1e6,
			people.stats["lod0"], people.stats["lod1"], people.stats["hidden"]])


func _hover() -> void:
	if hud.menu_open:
		return
	var kb := DevSettings.keyboard_mode
	var mp := camrig.aim_point() if kb else get_viewport().get_mouse_position()
	var text := ""
	# keyboard mode names the person F would pick, too
	var p = people.person_at(camrig.cam, mp) if kb else null
	if p != null and (camrig._d < 30.0 or selected != null or under):
		text = p.name
	elif under:
		var e := underforge.prop_at_screen(camrig.cam, mp)
		if not e.is_empty():
			text = e["name"] + ("  — back up to the pond" if e["type"] == "passage" else "")
	else:
		var d: District = districts[district]
		var pe := d.prop_at_screen(camrig.cam, mp)
		if pe.get("entrance", false):
			text = "A thicket by the pond  — a way down"
		else:
			var b := d.building_at_screen(camrig.cam, mp)
			if b and b != selected:
				text = b.data["name"] if b.accessible else "A private house  — not open to visitors"
			elif not pe.is_empty():
				text = pe["name"]
	hud.show_hover(text, mp)


func _who(list: Array) -> String:
	var lines := []
	for p in list:
		var act: String = {"idle": "standing", "talk": "talking", "watch": "watching", "inspect": "looking things over", "heat": "at the fire",
			"hammer": "at the anvil", "grind": "at work", "walk": "walking", "bound": "bound"}.get(p.state, p.state)
		lines.append("·  %s — %s" % [p.name, act])
	return "\n".join(lines) if not lines.is_empty() else "·  nobody at the moment"


func _refresh_ctx() -> void:
	if world == null or hud == null:
		return
	if under:
		hud.show_floors([], 0)
		var occ := world.occupants("underforge", "")
		var held := 0
		for c in world.cells:
			if c != "":
				held += 1
		var rooms := []
		for r in UnderforgeData.ROOMS:
			rooms.append("·  %s — %s" % [r["name"], r["blurb"]])
		hud.show_context("Below Ironhand Lane", "The Underforge",
			"An ancient occult sanctuary, far older than the town, made into a necromancer's workshop. The way in is the old passage from the pond; the door to the smithy above is sealed.",
			"\n".join(rooms) + "\n\nHolding cells: %d of %d occupied." % [held, TownWorld.CELLS],
			"Present:\n" + _who(occ), true)
	elif selected:
		var b := selected
		var names := []
		for k in b.n_storeys:
			names.append(b.floor_name(k))
		hud.show_floors(names, b.floor)
		var occ := []
		for p in world.inside(b.id):
			if p.floor == b.floor and p.realm == "surface":
				occ.append(p)
		var keeper: String = b.data.get("keeper", "")
		hud.show_context(b.data.get("role", "Establishment"), b.data["name"], b.data.get("blurb", ""),
			"%s  ·  floor %d of %d%s" % [b.floor_name(b.floor), b.floor + 1, b.n_storeys, ("\nKept by %s." % keeper) if keeper != "" else ""],
			"Within:\n" + _who(occ), true)
	elif house:
		hud.show_floors([], 0)
		hud.show_context("Private house", "A private house", "Somebody's home in %s. The door is shut: it is not open to visitors." % TownData.DISTRICTS[district]["name"], "", "", true)
	else:
		hud.show_floors([], 0)
		var D: Dictionary = TownData.DISTRICTS[district]
		var out := 0
		var inside := 0
		for p in world.occupants("surface", district):
			if p.building == "":
				out += 1
			else:
				inside += 1
		var est := []
		for b in (districts[district] as District).buildings:
			if (b as TownBuilding).accessible:
				est.append("·  %s — %s" % [b.data["name"], b.data.get("role", "")])
		var roads := []
		for rn in TownData.ROAD_NAMES:
			if TownData.district_at(TownData.ROAD_NAMES[rn]) == district:
				roads.append(rn)
		hud.show_context("District", D["name"], D["sub"],
			("Night. Lamps and windows are lit; most doors are shut." if lighting.night else "An autumn day in a prosperous market town.") +
			"\n%d people about, %d indoors.%s" % [out, inside, ("\nRoads leading on: " + ", ".join(roads) + ".") if not roads.is_empty() else ""],
			"Open to visitors:\n" + "\n".join(est) + "\n\nOther houses here are private homes.", false)
	if picked:
		hud.show_person(picked)
