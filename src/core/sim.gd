class_name Sim
extends Node
## Demonstration "life" for the diorama: who goes where and does what. This
## is presentation-independent state (positions, activities, smoothed poses,
## loadouts) that BOTH visual directions read every frame, so switching style
## keeps every character exactly where and how it was. It is deliberately not
## Ember & Ash's simulation - it stands in for it, the way the real game's
## Game.state would drive a 3D or voxel world layer.

signal loadout_changed(actor_id: String)
signal strike(pos: Vector3, power: float)

const CELL := 0.2
## Distance covered per walk cycle (metres) for a body: twice the distance a
## planted ankle travels back relative to the hips during one stance (Anim
## walk cycle), measured on the body's own skeleton. Walk phase advances by
## distance walked / stride_len * TAU, so the feet keep pace with the ground.
## Pilot 001/002 used a fixed 1.45 hip heights for every build, about 16%
## short for an average human and different again for halflings and dwarves:
## the legs cycled faster than the body moved (Operation 003 gliding fix).
static var _stride_cache := {}

static func stride_len(dims: Dictionary) -> float:
	var key := str([dims["hip_h"], dims["th"], dims["shin"]])
	if _stride_cache.has(key):
		return _stride_cache[key]
	var a := Actor.new()
	a.dims = dims
	a.walk_phase = PI * 0.5
	var front: Vector3 = (CharFrames.bone_xforms(dims, Anim.target("walk", a, 0.0))["ft_l"] as Transform3D).origin
	a.walk_phase = PI * 1.5
	var back: Vector3 = (CharFrames.bone_xforms(dims, Anim.target("walk", a, 0.0))["ft_l"] as Transform3D).origin
	var L := 2.0 * (front.z - back.z)
	_stride_cache[key] = L
	return L
const GRID_ORG := Vector2(-6.6, -4.2)
const GRID_SIZE := Vector2i(66, 54)
const BROWSE := ["rack", "plate", "mail", "table_n", "table_s", "barrel", "shields", "counter_a", "counter_b", "watch", "watch2", "bench", "centre"]


class Actor:
	extends RefCounted
	var id := ""
	var data := {}
	var dims := {}
	var pos := Vector3.ZERO
	var yaw := 0.0
	var state := "idle"
	var act := ""
	var t := 0.0
	var timer := 0.0
	var path: Array = []
	var walk_phase := 0.0
	var phase := 0.0
	var pose := {}
	var loadout := {}
	var base_main := ""
	var holds_main := false
	var upright_left := false
	var speed := 1.05
	var goal := ""
	var face := Vector3.ZERO
	var outside := 0.0
	var last_strike := 0.0


var actors: Array = []
var grid := AStarGrid2D.new()
var reserved := {}
var time := 0.0
var rng := RandomNumberGenerator.new()
var paused := false


func _ready() -> void:
	rng.seed = 20261207
	_build_grid()
	var cast := DemoData.cast()
	var starts := ["anvil", "grind", "rack", "table_s", "plate", "watch", "counter_a", "centre"]
	for i in cast.size():
		var c: Dictionary = cast[i]
		var a := Actor.new()
		a.id = c["id"]
		a.data = c
		a.dims = Body.dims(c["look"])
		a.loadout = c["loadout"].duplicate()
		a.base_main = a.loadout.get("main", "")
		a.phase = rng.randf() * TAU
		a.speed = 1.05 * clampf(a.dims["hip_h"] / 0.9, 0.65, 1.1)
		var poi: String = c.get("anchor", starts[i])
		a.goal = poi
		reserved[poi] = a.id
		var P0: Dictionary = DemoData.POI[poi]
		a.pos = P0["pos"]
		a.face = P0["face"]
		a.yaw = _yaw_to(a.pos, a.face)
		_begin(a, poi, rng.randf_range(4.0, 12.0))
		a.t = rng.randf() * 5.0
		_refresh_flags(a)
		a.pose = Anim.target(a.state, a, a.t)
		actors.append(a)


func get_actor(id: String) -> Actor:
	for a in actors:
		if a.id == id:
			return a
	return null


func set_item(id: String, slot: String, item: String) -> void:
	var a := get_actor(id)
	if a == null:
		return
	if item == "":
		a.loadout.erase(slot)
	else:
		a.loadout[slot] = item
	if slot == "main":
		a.base_main = item
	_refresh_flags(a)
	loadout_changed.emit(id)


func randomize_loadout(id: String) -> void:
	var a := get_actor(id)
	if a == null or a.data.has("anchor"):
		return
	for slot in DemoData.SLOTS:
		var opts := DemoData.items_for_slot(slot)
		if slot == "cloak" and a.data["look"].get("cloak") == null:
			continue
		var pick: String = opts[rng.randi_range(0, opts.size() - 1)]
		if slot in ["main", "armour"] and pick == "":
			pick = opts[1]
		if pick == "":
			a.loadout.erase(slot)
		else:
			a.loadout[slot] = pick
	# a two-handed weapon or a bow leaves no hand for a shield
	var m: String = a.loadout.get("main", "")
	if m in ["sword_great", "axe_great", "bow_hunting", "staff_ashwood", "spear"]:
		a.loadout.erase("off")
	a.base_main = a.loadout.get("main", "")
	_refresh_flags(a)
	loadout_changed.emit(id)


func _refresh_flags(a: Actor) -> void:
	var m: String = a.loadout.get("main", "")
	var it: Dictionary = DemoData.ITEMS.get(m, {})
	a.holds_main = m != "" and it.get("hand", "r") == "r" and not a.data.has("anchor")
	a.upright_left = m != "" and it.get("hand", "r") == "l"


# --- navigation --------------------------------------------------------------------

func _build_grid() -> void:
	grid.region = Rect2i(Vector2i.ZERO, GRID_SIZE)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in GRID_SIZE.x:
		for y in GRID_SIZE.y:
			var w := _cell_world(Vector2i(x, y))
			var inside := w.x > -4.75 and w.x < 4.75 and w.y > -3.8 and w.y < 3.75
			var door := w.x > -2.05 and w.x < -1.15 and w.y >= 3.6 and w.y < 4.7
			var street := w.y > 4.7 and w.y < 6.3 and w.x > -6.2 and w.x < 6.2
			if not (inside or door or street):
				grid.set_point_solid(Vector2i(x, y), true)
	for e in DemoData.layout():
		var t: String = e["type"]
		if not DemoData.FOOT.has(t):
			continue
		var f: Vector2 = DemoData.FOOT[t]
		var rot := deg_to_rad(e.get("rot", 0.0))
		var p: Vector3 = e["pos"]
		var hx := f.x * 0.5 + 0.18
		var hz := f.y * 0.5 + 0.18
		var b := Basis(Vector3.UP, rot)
		for x in GRID_SIZE.x:
			for y in GRID_SIZE.y:
				var w := _cell_world(Vector2i(x, y))
				var l := b.inverse() * (Vector3(w.x, 0, w.y) - Vector3(p.x, 0, p.z))
				if absf(l.x) < hx and absf(l.z) < hz:
					grid.set_point_solid(Vector2i(x, y), true)
	# keep every activity spot reachable
	for k in DemoData.POI:
		var c := _cell_of(DemoData.POI[k]["pos"])
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var q := c + Vector2i(dx, dy)
				if grid.is_in_boundsv(q) and (dx == 0 or dy == 0):
					grid.set_point_solid(q, false)


func _cell_world(c: Vector2i) -> Vector2:
	return GRID_ORG + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func _cell_of(p: Vector3) -> Vector2i:
	var v := ((Vector2(p.x, p.z) - GRID_ORG) / CELL).floor()
	return Vector2i(clampi(int(v.x), 0, GRID_SIZE.x - 1), clampi(int(v.y), 0, GRID_SIZE.y - 1))


func _path(from: Vector3, to: Vector3) -> Array:
	var ids := grid.get_id_path(_cell_of(from), _cell_of(to), true)
	var pts := []
	for c in ids:
		var w := _cell_world(c)
		pts.append(Vector3(w.x, 0, w.y))
	if pts.size() > 0:
		pts[pts.size() - 1] = to
	else:
		pts.append(to)
	# string-pull: drop points while the straight line stays clear
	var out := [from]
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not _clear(out[out.size() - 1], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j + 1
	out.remove_at(0)
	return out


func _clear(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) / (CELL * 0.5)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / maxf(1.0, float(n)))
		if grid.is_point_solid(_cell_of(p)):
			return false
	return true


# --- behaviour ---------------------------------------------------------------------

func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(d.x, d.z)


func _begin(a: Actor, poi: String, dur: float) -> void:
	var P0: Dictionary = DemoData.POI[poi]
	a.act = poi
	a.state = P0["anim"]
	a.face = P0["face"]
	a.t = 0.0
	a.timer = dur
	if a.state == "try":
		var opts: Array = P0["item_from"]
		a.loadout["main"] = opts[rng.randi_range(0, opts.size() - 1)]
		_refresh_flags(a)
		a.holds_main = true
		loadout_changed.emit(a.id)


func _end_activity(a: Actor) -> void:
	if a.state == "try":
		if a.base_main == "":
			a.loadout.erase("main")
		else:
			a.loadout["main"] = a.base_main
		_refresh_flags(a)
		loadout_changed.emit(a.id)


func _choose_next(a: Actor) -> void:
	reserved.erase(a.act)
	if a.data.has("anchor"):
		var anchor: String = a.data["anchor"]
		var alt: String = a.data.get("alt", anchor)
		var nxt := alt if a.act == anchor else anchor
		_go(a, nxt)
		return
	if rng.randf() < 0.1 and a.outside <= 0.0:
		_go(a, "street")
		return
	var free := []
	for k in BROWSE:
		if not reserved.has(k) and k != a.act:
			free.append(k)
	if free.is_empty():
		_begin(a, a.act, 4.0)
		reserved[a.act] = a.id
		return
	_go(a, free[rng.randi_range(0, free.size() - 1)])


func _go(a: Actor, poi: String) -> void:
	reserved[poi] = a.id
	a.goal = poi
	a.path = _path(a.pos, DemoData.POI[poi]["pos"])
	a.state = "walk"
	a.t = 0.0


func _process(delta: float) -> void:
	if paused:
		return
	delta = minf(delta, 0.1)
	time += delta
	for a in actors:
		_update(a, delta)


func _update(a: Actor, dt: float) -> void:
	a.t += dt
	var target_yaw := a.yaw
	if a.state == "walk":
		if a.path.is_empty():
			if a.goal == "street":
				a.act = "street"
				reserved.erase("street")
				a.outside = 6.0
				a.state = "idle"
				a.timer = 5.0
				a.face = DemoData.POI["street"]["face"]
			else:
				var dur := rng.randf_range(7.0, 14.0)
				if a.data.has("anchor"):
					dur = 18.0 if a.goal == a.data["anchor"] else 7.0
				_begin(a, a.goal, dur)
		else:
			var tgt: Vector3 = a.path[0]
			var d := tgt - a.pos
			d.y = 0
			var step := a.speed * dt
			if d.length() <= step:
				a.pos = tgt
				a.path.remove_at(0)
			else:
				a.pos += d.normalized() * step
				target_yaw = atan2(d.x, d.z)
			a.walk_phase += step / stride_len(a.dims) * TAU
	else:
		target_yaw = _yaw_to(a.pos, a.face)
		a.timer -= dt
		if a.act == "street" and a.timer <= 0.0:
			# back in from the street, sometimes with new gear from "home"
			if rng.randf() < 0.6:
				randomize_loadout(a.id)
			a.outside = 0.0
			_choose_next(a)
		elif a.timer <= 0.0:
			_end_activity(a)
			_choose_next(a)
	a.yaw = lerp_angle(a.yaw, target_yaw, 1.0 - exp(-dt * 7.0))
	# pose: animation target, head turned toward what the character looks at
	var tp := Anim.target(a.state, a, a.t)
	if a.state != "walk" and a.state != "hammer":
		var rel := wrapf(_yaw_to(a.pos, a.face) - a.yaw, -PI, PI)
		var h: Vector3 = tp["head"]
		tp["head"] = Vector3(h.x, clampf(h.y * 0.4 + rel, -0.8, 0.8), h.z)
	var rate := 22.0 if a.state in ["hammer", "try"] else (30.0 if a.state == "walk" else 9.0)
	var k := 1.0 - exp(-dt * rate)
	for b in tp:
		if b == "_bob":
			a.pose[b] = lerpf(a.pose.get(b, 0.0), tp[b], k)
		else:
			a.pose[b] = (a.pose.get(b, Vector3.ZERO) as Vector3).lerp(tp[b], k)
	# hammer strikes: sparks, a flash, the clang of the anvil
	if a.state == "hammer":
		var ph := Anim.strike_phase(a.t)
		if ph >= 0.68 and a.last_strike < 0.68:
			strike.emit(DemoData.FX["anvil"], 1.0)
		a.last_strike = ph
