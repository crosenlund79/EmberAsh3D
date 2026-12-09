class_name DevSettings
extends RefCounted
## Development and playtesting settings: not game options. Persisted in
## user://settings.cfg (section "dev"), so a tester's choice survives restarts
## and carries into the pilots.
##
## Keyboard-only test mode (see docs/KEYBOARD_TEST_MODE.md): a testing utility
## for remote sessions where the mouse cannot be captured (e.g. a cloud PC in a
## browser). When it is on:
##   - the arrow keys turn and tilt the camera (instead of right-drag), at
##     look_sens; Q / E no longer turn the camera;
##   - F / Q stand in for the mouse buttons (each scene decides what they do);
##   - interface buttons take keyboard focus with a visible frame: Tab /
##     Shift+Tab move it, Enter presses (Space is kept for pause);
##   - nothing reads the mouse position, capture or clicks (the mouse still
##     works if one is there).
## The standard profile is untouched when the mode is off.
##
## Performance overlay (Operation 004, F3): frame time, draw calls, memory,
## nodes, the loaded district and its load time, cache statistics. A
## developer readout, off by default.

const PATH := "user://settings.cfg"
const SENS_MIN := 0.25
const SENS_MAX := 3.0
## Camera turn rates at sensitivity 1.0 (radians per second).
const YAW_RATE := 1.6
const PITCH_RATE := 0.9

static var keyboard_mode := false
static var look_sens := 1.0
static var perf_overlay := false
static var _loaded := false
static var _orig := {}          # ui action -> its default events, kept to restore


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		keyboard_mode = bool(cf.get_value("dev", "keyboard_test_mode", false))
		look_sens = clampf(float(cf.get_value("dev", "keyboard_look_sensitivity", 1.0)), SENS_MIN, SENS_MAX)
		perf_overlay = bool(cf.get_value("dev", "perf_overlay", false))
	apply_input_map(false)


static func save() -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)   # keep any other sections
	cf.set_value("dev", "keyboard_test_mode", keyboard_mode)
	cf.set_value("dev", "keyboard_look_sensitivity", look_sens)
	cf.set_value("dev", "perf_overlay", perf_overlay)
	cf.save(PATH)


static func set_keyboard_mode(on: bool, menu_open := false) -> void:
	keyboard_mode = on
	save()
	apply_input_map(menu_open)


static func set_perf_overlay(on: bool) -> void:
	perf_overlay = on
	save()


static func set_look_sens(v: float) -> void:
	look_sens = clampf(v, SENS_MIN, SENS_MAX)
	save()


## Keyboard mode and the GUI share keys, so while the mode is on (and no menu
## is open) the arrows are taken out of the ui_* focus actions — they turn the
## camera, they must not also walk the focus — and Space is taken out of
## ui_accept so that it still pauses while a button holds focus. A menu gets
## the arrows back (sliders). Mode off: the defaults, exactly as they were.
static func apply_input_map(menu_open: bool) -> void:
	var strip_arrows := keyboard_mode and not menu_open
	var strip_space := keyboard_mode
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		if not InputMap.has_action(a):
			continue
		if not _orig.has(a):
			_orig[a] = InputMap.action_get_events(a)
		InputMap.action_erase_events(a)
		for e in _orig[a]:
			if e is InputEventKey:
				var k := (e as InputEventKey).keycode if (e as InputEventKey).keycode != KEY_NONE else (e as InputEventKey).physical_keycode
				if strip_arrows and k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
					continue
				if strip_space and a == "ui_accept" and k == KEY_SPACE:
					continue
			InputMap.action_add_event(a, e)
