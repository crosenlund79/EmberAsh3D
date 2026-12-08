class_name CameraRig
extends Node3D
## Elevated gameplay camera: orbit (yaw), tilt (pitch), zoom and pan with
## smoothing. State is independent of the visual direction, so switching style
## keeps the exact view.
##   Mouse: wheel zoom, right-drag rotate/tilt, middle-drag pan.
##   Keys:  Q/E rotate, W/A/S/D pan, Z/X zoom, R reset.
##   Keyboard-only test mode (DevSettings): the arrows turn and tilt instead
##   of right-drag, at the adjustable look sensitivity; Q/E do not turn (Q is
##   the scene's secondary action there).

var cam: Camera3D
var focus := Vector3(0.0, 0.6, 0.0)
var yaw := deg_to_rad(32.0)
var pitch := deg_to_rad(48.0)
var dist := 13.5
var _f := Vector3.ZERO
var _y := 0.0
var _p := 0.0
var _d := 0.0
var _drag_rot := false
var _drag_pan := false
var follow: Node3D = null
## Pilot 002: limits are per scene (the village needs a far overview).
var min_d := 2.2
var max_d := 26.0
var bounds := Rect2(-7.0, -6.0, 14.0, 13.0)
var far_clip := 120.0
## Operation 003: follow rate (per second); lowered for long travels.
var smooth := 7.0
## Off while a menu is open: no key moves the camera.
var input_enabled := true

const DEFAULT := {"focus": Vector3(0.0, 0.6, 0.0), "yaw": 32.0, "pitch": 48.0, "dist": 13.5}


func _ready() -> void:
	DevSettings.ensure_loaded()
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	snap()


func set_view(f: Vector3, yaw_deg: float, pitch_deg: float, d: float, instant := true) -> void:
	focus = f
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	dist = d
	if instant:
		snap()


func reset() -> void:
	follow = null
	set_view(DEFAULT["focus"], DEFAULT["yaw"], DEFAULT["pitch"], DEFAULT["dist"], false)


func snap() -> void:
	_f = focus
	_y = yaw
	_p = pitch
	_d = dist
	_update_cam()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = clampf(dist * 0.9, min_d, max_d)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = clampf(dist * 1.1, min_d, max_d)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_rot = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag_pan = mb.pressed
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if _drag_rot:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch + mm.relative.y * 0.004, deg_to_rad(18), deg_to_rad(80))
		elif _drag_pan:
			_pan(Vector2(-mm.relative.x, -mm.relative.y) * dist * 0.0012)


func _pan(v: Vector2) -> void:
	follow = null
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	focus += right * v.x - fwd * v.y
	focus.x = clampf(focus.x, bounds.position.x, bounds.end.x)
	focus.z = clampf(focus.z, bounds.position.y, bounds.end.y)


func _process(delta: float) -> void:
	if input_enabled:
		_keys(delta)
	if follow != null and is_instance_valid(follow):
		focus = follow.global_position + Vector3(0, 1.0, 0)
	var s := 1.0 - exp(-delta * smooth)
	_f = _f.lerp(focus, s)
	_y = lerp_angle(_y, yaw, s)
	_p = lerpf(_p, pitch, s)
	_d = lerpf(_d, dist, s)
	_update_cam()


func _keys(delta: float) -> void:
	if DevSettings.keyboard_mode:
		# arrows stand in for right-drag: held keys turn at a steady rate, the
		# usual smoothing below keeps it soft
		var ls := DevSettings.look_sens
		if Input.is_key_pressed(KEY_LEFT):
			yaw += DevSettings.YAW_RATE * ls * delta
		if Input.is_key_pressed(KEY_RIGHT):
			yaw -= DevSettings.YAW_RATE * ls * delta
		if Input.is_key_pressed(KEY_UP):
			pitch = clampf(pitch - DevSettings.PITCH_RATE * ls * delta, deg_to_rad(18), deg_to_rad(80))
		if Input.is_key_pressed(KEY_DOWN):
			pitch = clampf(pitch + DevSettings.PITCH_RATE * ls * delta, deg_to_rad(18), deg_to_rad(80))
	else:
		if Input.is_key_pressed(KEY_Q):
			yaw += 1.4 * delta
		if Input.is_key_pressed(KEY_E):
			yaw -= 1.4 * delta
	var pv := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		pv.x -= 1
	if Input.is_key_pressed(KEY_D):
		pv.x += 1
	if Input.is_key_pressed(KEY_W):
		pv.y -= 1
	if Input.is_key_pressed(KEY_S):
		pv.y += 1
	if pv != Vector2.ZERO:
		_pan(pv * dist * 0.5 * delta)
	if Input.is_key_pressed(KEY_Z):
		dist = clampf(dist * (1.0 - delta), min_d, max_d)
	if Input.is_key_pressed(KEY_X):
		dist = clampf(dist * (1.0 + delta), min_d, max_d)


func _update_cam() -> void:
	var off := Vector3(sin(_y) * cos(_p), sin(_p), cos(_y) * cos(_p)) * _d
	cam.far = far_clip
	cam.global_position = _f + off
	cam.look_at(_f, Vector3.UP)


## The screen point the keyboard aims with: where the orbit centre is drawn.
func aim_point() -> Vector2:
	if cam.is_position_behind(_f):
		return cam.get_viewport().get_visible_rect().size * 0.5
	return cam.unproject_position(_f)


func get_state() -> Dictionary:
	return {"focus": focus, "yaw": rad_to_deg(yaw), "pitch": rad_to_deg(pitch), "dist": dist}
