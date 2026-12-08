extends SceneTree
## Keyboard-only test mode, driven by key events alone (no mouse event is ever
## sent): the settings panel, persistence, arrow look, F / Q, Tab / Enter,
## Esc, and the standard profile before and after.
##   godot --headless --path . -s tools/test_keyboard.gd
## (logic only: input, focus, picking maths; the dummy renderer keeps it fast.
## It also runs under tools/xrun.sh, slowly.)
## Restores the mode to off when it ends. Never part of a build.

var main: Node
var cont: SubViewportContainer
var fails := 0


func _init() -> void:
	# --headless fixes the window at 64 x 64 px, where every pixel-radius pick
	# reaches across the screen: the town runs in a 1280 x 720 SubViewport
	# (key events reach it through the container)
	cont = SubViewportContainer.new()
	var sub := SubViewport.new()
	sub.size = Vector2i(1280, 720)
	cont.add_child(sub)
	root.add_child(cont)
	main = load("res://src/town/town_main.tscn").instantiate()
	sub.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	printerr(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		fails += 1


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func _ev(k: Key, down: bool, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.shift_pressed = shift
	Input.parse_input_event(e)


## Frames until cond holds and no transition is running (or max frames).
func _until(cond: Callable, max_frames := 600) -> void:
	for i in max_frames:
		if cond.call() and not main.busy:
			return
		await process_frame


func _key(k: Key, shift := false) -> void:
	_ev(k, true, shift)
	await _frames(2)
	_ev(k, false, shift)
	await _frames(2)


var _rate := 0.0


## Holds a key for about secs. _rate: the camera's yaw change per second of
## frame time over the frames certainly inside the hold (software rendering
## runs a few frames a second, so the wall clock says little).
func _hold(k: Key, secs: float) -> void:
	_ev(k, true)
	await process_frame
	await process_frame
	var ys: Array = []
	var ds: Array = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0 or ys.size() < 4:
		ys.append(main.camrig.yaw)
		ds.append(main.get_process_delta_time())
		await process_frame
	_ev(k, false)
	await _frames(2)
	var dy := 0.0
	var dt := 0.0
	for i in ys.size() - 1:
		dy += float(ys[i + 1]) - float(ys[i])
		dt += float(ds[i])
	_rate = dy / maxf(dt, 0.0001)


func _focus() -> Control:
	return main.get_viewport().gui_get_focus_owner()


func _has_key(action: String, k: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and ((e as InputEventKey).keycode == k or (e as InputEventKey).physical_keycode == k):
			return true
	return false


func _at_rest() -> void:
	# Esc until the pause panel opens (each press backs out one level)
	for i in 6:
		if main.hud.menu_open:
			return
		await _key(KEY_ESCAPE)
		await _until(func(): return true)


func _run() -> void:
	if not main.ready_done:
		await main.built
	await _frames(10)
	main.camrig.snap()
	var hud: TownHud = main.hud
	DevSettings.set_keyboard_mode(false)
	hud.apply_keyboard_mode(false)

	printerr("standard profile")
	_ok(_has_key("ui_left", KEY_LEFT) and _has_key("ui_accept", KEY_SPACE), "default ui actions intact")
	var form0: String = main.world.form
	await _key(KEY_F)
	await _frames(5)
	_ok(main.world.form != form0, "F transforms (standard)")
	await _key(KEY_F)
	await _frames(5)
	var y0: float = main.camrig.yaw
	await _hold(KEY_LEFT, 0.3)
	_ok(is_equal_approx(main.camrig.yaw, y0), "arrows do not turn the camera (standard)")
	_ok(hud.form_btn.focus_mode == Control.FOCUS_NONE, "interface buttons take no focus (standard)")

	printerr("pause / settings panel by keyboard")
	await _at_rest()
	_ok(hud.menu_open and main.world.paused, "Esc at the top level opens the paused settings panel")
	_ok(_focus() == hud.menu_resume, "panel focuses Resume")
	await _key(KEY_TAB)
	_ok(_focus() == hud.menu_kb, "Tab wraps to the keyboard-mode switch")
	await _key(KEY_ENTER)
	_ok(DevSettings.keyboard_mode, "Enter switches keyboard-only test mode on")
	var cf := ConfigFile.new()
	cf.load(DevSettings.PATH)
	_ok(cf.get_value("dev", "keyboard_test_mode", false) == true, "the choice is saved to settings.cfg")
	await _key(KEY_TAB)
	_ok(_focus() == hud.menu_sens, "Tab moves to the sensitivity slider")
	var s0 := DevSettings.look_sens
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	_ok(DevSettings.look_sens > s0, "Right arrow raises look sensitivity in the panel (%.2f -> %.2f)" % [s0, DevSettings.look_sens])
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_ok(is_equal_approx(DevSettings.look_sens, s0), "Left arrow lowers it again")
	await _key(KEY_TAB, true)
	_ok(_focus() == hud.menu_kb, "Shift+Tab moves back")
	await _key(KEY_ESCAPE)
	_ok(not hud.menu_open and not main.world.paused, "Esc closes the panel and unpauses")
	_ok(not _has_key("ui_left", KEY_LEFT) and not _has_key("ui_accept", KEY_SPACE), "arrows and Space taken out of the ui actions")

	printerr("persistence")
	DevSettings._loaded = false
	DevSettings.keyboard_mode = false
	DevSettings.ensure_loaded()
	_ok(DevSettings.keyboard_mode, "reloaded from settings.cfg")

	printerr("keyboard look")
	y0 = main.camrig.yaw
	await _hold(KEY_LEFT, 0.4)
	_ok(absf(_rate - DevSettings.YAW_RATE) < 0.15 * DevSettings.YAW_RATE, "held Left turns steadily at the set rate (%.2f rad/s; %.2f expected)" % [_rate, DevSettings.YAW_RATE])
	var p0: float = main.camrig.pitch
	await _hold(KEY_DOWN, 0.3)
	_ok(main.camrig.pitch > p0, "held Down tilts")
	DevSettings.look_sens = 2.0
	y0 = main.camrig.yaw
	await _hold(KEY_RIGHT, 0.4)
	_ok(absf(-_rate - 2.0 * DevSettings.YAW_RATE) < 0.3 * DevSettings.YAW_RATE, "sensitivity 2.0 turns twice as fast (%.2f rad/s)" % -_rate)
	DevSettings.set_look_sens(1.0)
	y0 = main.camrig.yaw
	await _hold(KEY_Q, 0.3)
	_ok(is_equal_approx(main.camrig.yaw, y0), "Q does not turn the camera")

	printerr("Q / F: aim and act")
	await _at_rest()
	await _key(KEY_ESCAPE)
	var chosen = null
	for i in 12:
		await _key(KEY_Q)
		main.camrig.snap()
		await _frames(2)
		var b: TownBuilding = main.districts[main.district].building_at_screen(main.camrig.cam, main.camrig.aim_point())
		if b and b.accessible:
			chosen = b
			break
	_ok(chosen != null, "Q aims at an open establishment%s" % ((" (" + chosen.data["name"] + ")") if chosen else ""))
	await _key(KEY_F)
	await _until(func(): return main.selected == chosen, 400)
	await _frames(5)
	_ok(main.selected != null and main.selected == chosen, "F opens it")
	if main.selected and main.selected.n_storeys > 1:
		var fl: int = main.selected.floor
		await _key(KEY_TAB)
		var steps := 0
		while steps < 20 and not (hud.floor_btns.has(_focus()) and not (_focus() as Button).button_pressed):
			await _key(KEY_TAB)
			steps += 1
		_ok(hud.floor_btns.has(_focus()), "Tab reaches the floor selector")
		await _key(KEY_ENTER)
		await _until(func(): return main.selected.floor != fl, 300)
		await _frames(5)
		_ok(main.selected.floor != fl, "Enter changes floor (%d -> %d)" % [fl, main.selected.floor])
		await _frames(40)
		_ok(hud.floor_btns.has(_focus()), "focus stays on the floor selector")
		var pz: bool = main.world.paused
		await _key(KEY_SPACE)
		_ok(main.world.paused != pz, "Space pauses even with a button focused")
		await _key(KEY_SPACE)
	var people_q := false
	for i in 8:
		await _key(KEY_Q)
		await _frames(2)
		if main.camrig.follow != null:
			people_q = true
			break
	_ok(people_q, "Q aims at (and follows) a person inside")
	if people_q:
		await _frames(30)
		main.camrig.snap()
		await _frames(2)
		await _key(KEY_F)
		await _frames(5)
		_ok(main.picked != null, "F picks the person%s" % ((" (" + main.picked.name + ")") if main.picked else ""))
	await _key(KEY_ESCAPE)
	await _until(func(): return main.selected == null, 300)
	_ok(main.selected == null, "Esc goes back")
	var form1: String = main.world.form
	await _key(KEY_B)
	await _frames(5)
	_ok(main.world.form != form1, "B transforms in keyboard mode")
	await _key(KEY_F)
	await _frames(5)
	_ok(main.world.form != form1, "F no longer transforms in keyboard mode")
	await _key(KEY_B)
	await _key(KEY_G)
	await _until(func(): return main.under, 900)
	await _frames(5)
	_ok(main.under, "G goes below")
	var found_pass := false
	for i in 10:
		await _key(KEY_Q)
		main.camrig.snap()
		await _frames(2)
		var e: Dictionary = main.underforge.prop_at_screen(main.camrig.cam, main.camrig.aim_point())
		if e.get("type", "") == "passage" and main.people.person_at(main.camrig.cam, main.camrig.aim_point()) == null:
			found_pass = true
			break
	_ok(found_pass, "Q aims at the passage below")
	if found_pass:
		await _key(KEY_F)
		await _until(func(): return not main.under, 900)
		await _frames(5)
		_ok(not main.under, "F on the passage goes back up")

	printerr("switching off")
	await _at_rest()
	await _key(KEY_TAB)
	_ok(_focus() == hud.menu_kb, "panel reachable again")
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	_ok(not DevSettings.keyboard_mode and _has_key("ui_left", KEY_LEFT) and _has_key("ui_accept", KEY_SPACE), "off: standard ui actions restored")
	_ok(hud.form_btn.focus_mode == Control.FOCUS_NONE, "off: buttons take no focus again")
	printerr("keyboard test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
