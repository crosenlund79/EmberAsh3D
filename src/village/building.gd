class_name Building
extends Node3D
## Pilot 002: one village building and its presentation rules.
##
##  Closed (overview / street): exterior shell + roof only, at two voxel-size
##  LODs swapped by GeometryInstance3D visibility ranges. Nothing inside the
##  building exists in the scene tree: no furniture, no interior lights, no
##  people meshes (the people are still simulated, see VillageSim).
##
##  Selected: the roof lifts away (it keeps casting its shadow, so the room
##  stays lit only through windows and door), the walls facing the camera are
##  cut down to a stub, a finer 1/24 m shell replaces the LOD shell, and the
##  interior (floor, furniture, lights with shadows, effects, relics) is
##  instanced. Deselecting frees the interior again; meshes stay cached.

signal opened

const VS_SEL := 1.0 / 24.0
const VS_NEAR := 1.0 / 16.0
const VS_FAR := 1.0 / 10.0
## Distance (camera -> building) at which the shell drops from 1/16 to 1/8 m.
## Chosen from the measurements in docs/PILOT_002.md (pixel size of a voxel
## and the triangle budget of the overview); kept tunable for the benchmark.
static var lod_dist := 40.0
static var lod_enabled := true
## Interior light policy (benchmarked): 0 = every interior light shadowed (cube),
## 1 = only the main fire shadowed, dual paraboloid; others shadowless.
static var shadow_mode := 1
## Shadow proxies (benchmarked): the sun's shadow pass draws the coarse 1/8 m
## shell instead of whatever LOD the camera sees; the visible meshes cast none.
static var shadow_proxy := true
var proxy_nodes: Array = []
const SIDES := ["front", "back", "left", "right"]

var data := {}
var spec := {}
var id := ""
var kind := ""
var w := 7.0
var d := 5.0
var h := 3.0
var ridge := 5.0
var footprint := Rect2()      # world XZ bounds (axis aligned)
var door_world := Vector3.ZERO
var door_out := Vector3.ZERO  # a point on the street just outside the door

var groups := {}              # "shell_low", "shell_up", "roof", "floor", "up_<side>" -> parts
var near_nodes: Array = []
var far_nodes: Array = []
var roof_nodes: Array = []
var sel_root: Node3D
var sel_up := {}              # side -> MeshInstance3D
var interior: Node3D
var lights_in: Array = []
var spill: Array = []         # window light, night only, never shadowed
var auras: Array = []
var diorama: Diorama          # the smithy reuses Pilot 001's workshop interior
var selected := false
var open_k := 0.0             # 0 closed .. 1 roof fully away
var _build_id := 0
var stats := {"open_ms": 0, "interior_tris": 0, "shell_tris_near": 0, "shell_tris_far": 0, "roof_tris_near": 0, "roof_tris_far": 0}


func setup(b: Dictionary) -> void:
	data = b
	spec = b["spec"]
	id = b["id"]
	kind = b["kind"]
	name = "Building_" + id
	w = spec.get("w", 7.0)
	d = spec.get("d", 5.0)
	h = spec.get("h", 3.0)
	var pitch: float = spec.get("pitch", 48.0 if spec.get("roof", "") == "thatch" else 42.0)
	ridge = h + (d * 0.5 + Buildings.T) * tan(deg_to_rad(pitch))
	position = b["pos"]
	rotation.y = deg_to_rad(b["rot"])
	groups = Buildings.build(spec)
	# world footprint (axis aligned bounds of the rotated rectangle)
	var hw := w * 0.5 + Buildings.T
	var hd := d * 0.5 + Buildings.T
	var bas := Basis(Vector3.UP, rotation.y)
	var r := Rect2(Vector2(position.x, position.z), Vector2.ZERO)
	for c in [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(hw, 0, hd)]:
		var q: Vector3 = position + bas * c
		r = r.expand(Vector2(q.x, q.z))
	footprint = r
	var door_x: float = (spec.get("walls", {}).get("front", {}) as Dictionary).get("door", 0.0)
	door_world = to_world(Vector3(door_x, 0, d * 0.5 + Buildings.T))
	door_out = to_world(Vector3(door_x, 0, d * 0.5 + Buildings.T + 1.1))


func to_world(local: Vector3) -> Vector3:
	return position + Basis(Vector3.UP, rotation.y) * local


func to_local_dir(world_dir: Vector3) -> Vector3:
	return Basis(Vector3.UP, -rotation.y) * world_dir


func contains_xz(p: Vector3, grow := 0.0) -> bool:
	var l := Basis(Vector3.UP, -rotation.y) * (p - position)
	return absf(l.x) < w * 0.5 + grow and absf(l.z) < d * 0.5 + grow


## Jobs for the always-present exterior (two LODs).
func exterior_jobs() -> Array:
	var J := []
	for vs in [VS_NEAR, VS_FAR]:
		for g in ["shell_low", "shell_up", "roof"]:
			var j := VoxBake.job(groups[g], vs, "%s|%s" % [id, g])
			j["group"] = g
			j["lod"] = "near" if vs == VS_NEAR else "far"
			J.append(j)
	return J


func apply_exterior(jobs: Array) -> void:
	for j in jobs:
		var mi := MeshInstance3D.new()
		mi.mesh = j["mesh"]
		mi.name = "%s_%s" % [j["group"], j["lod"]]
		add_child(mi)
		var t := VoxBake.tris(mi.mesh)
		if j["lod"] == "near":
			near_nodes.append(mi)
			stats["shell_tris_near" if j["group"] != "roof" else "roof_tris_near"] += t
		else:
			far_nodes.append(mi)
			stats["shell_tris_far" if j["group"] != "roof" else "roof_tris_far"] += t
		if j["group"] == "roof":
			roof_nodes.append(mi)
		if j["lod"] == "far":
			var px := MeshInstance3D.new()
			px.mesh = j["mesh"]
			px.name = "shadow_" + j["group"]
			px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			px.set_meta("roof", j["group"] == "roof")
			add_child(px)
			proxy_nodes.append(px)
	apply_lod()
	apply_shadows()


func apply_shadows() -> void:
	var cs := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if shadow_proxy else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for mi in near_nodes + far_nodes:
		(mi as GeometryInstance3D).cast_shadow = cs
	for px in proxy_nodes:
		(px as Node3D).visible = shadow_proxy and (not selected or px.get_meta("roof"))


## Visibility ranges: the GPU-side culling does the LOD swap, no script cost.
func apply_lod() -> void:
	for mi in near_nodes:
		(mi as GeometryInstance3D).visibility_range_end = lod_dist if lod_enabled else 0.0
		(mi as GeometryInstance3D).visibility_range_end_margin = 2.0
	for mi in far_nodes:
		(mi as GeometryInstance3D).visibility_range_begin = lod_dist
		(mi as GeometryInstance3D).visibility_range_begin_margin = 2.0
		(mi as GeometryInstance3D).visible = lod_enabled
	if not lod_enabled:
		for mi in far_nodes:
			(mi as GeometryInstance3D).visible = false


## Shadowless light pools in front of lit windows: the village at night.
func build_spill() -> void:
	if not spec.get("lit", true):
		return
	var walls: Dictionary = spec.get("walls", {})
	var n := 0
	for side in ["front", "left", "right", "back"]:
		for wx in (walls.get(side, {}) as Dictionary).get("windows", []):
			if n >= 3:
				return
			var local: Vector3
			match side:
				"front": local = Vector3(wx, 1.5, d * 0.5 + 0.9)
				"back": local = Vector3(wx, 1.5, -d * 0.5 - 0.9)
				"left": local = Vector3(-w * 0.5 - 0.9, 1.5, wx)
				"right": local = Vector3(w * 0.5 + 0.9, 1.5, wx)
			var l := OmniLight3D.new()
			l.position = local
			l.light_color = Color(1.0, 0.62, 0.3)
			l.omni_range = 3.6
			l.omni_attenuation = 1.6
			l.shadow_enabled = false
			l.light_energy = 0.0
			l.light_volumetric_fog_energy = 0.4
			l.distance_fade_enabled = true
			l.distance_fade_begin = 50.0
			l.distance_fade_length = 10.0
			l.set_meta("base", 1.1)
			add_child(l)
			spill.append(l)
			n += 1


# --- selection -------------------------------------------------------------------

func select(tree: SceneTree) -> void:
	if selected:
		return
	selected = true
	_build_id += 1
	var my := _build_id
	var t0 := Time.get_ticks_msec()
	for mi in near_nodes + far_nodes:
		if not (mi in roof_nodes):
			(mi as Node3D).visible = false
	apply_shadows()
	# immediate fallback while the fine shell is prepared: the near-LOD stub
	sel_root = Node3D.new()
	sel_root.name = "Selected"
	add_child(sel_root)
	var fb := MeshInstance3D.new()
	fb.mesh = (near_nodes[0] as MeshInstance3D).mesh   # shell_low near
	sel_root.add_child(fb)
	# fine shell + interior, threaded, cached
	var jobs := []
	var jl := VoxBake.job(groups["shell_low"], VS_SEL, id + "|low_sel")
	jobs.append(jl)
	var side_jobs := {}
	for side in SIDES:
		var js := VoxBake.job(groups["up_" + side], VS_SEL, id + "|up_" + side)
		side_jobs[side] = js
		jobs.append(js)
	var jf := VoxBake.job(groups["floor"], VS_SEL, id + "|floor")
	if kind != "workshop":
		jobs.append(jf)
	var furn := []
	if kind != "workshop":
		for e in VillageData.interior(data):
			var t: String = e["type"]
			var j := VoxBake.job(VillageProps.build(t, e.get("params", {})), VillageProps.vox_size(t), t)
			j["e"] = e
			furn.append(j)
	else:
		for e in VillageData.SMITHY_RELICS:
			var j := VoxBake.job(VillageProps.build("relic_stand", {"item": e["item"]}), VillageProps.vox_size("relic_stand"), "relic")
			j["e"] = {"type": "relic_stand", "pos": e["pos"], "rot": e["rot"], "relic": e["item"]}
			furn.append(j)
	jobs.append_array(furn)
	await VoxBake.build(jobs, tree)
	if my != _build_id or not selected:
		return
	fb.queue_free()
	var low := MeshInstance3D.new()
	low.mesh = jl["mesh"]
	sel_root.add_child(low)
	for side in SIDES:
		var mi := MeshInstance3D.new()
		mi.mesh = side_jobs[side]["mesh"]
		mi.name = "up_" + side
		sel_root.add_child(mi)
		sel_up[side] = mi
	interior = Node3D.new()
	interior.name = "Interior"
	add_child(interior)
	if kind != "workshop":
		var fl := MeshInstance3D.new()
		fl.mesh = jf["mesh"]
		interior.add_child(fl)
	var tris := 0
	for j in furn:
		var e: Dictionary = j["e"]
		var mi := MeshInstance3D.new()
		mi.mesh = j["mesh"]
		mi.position = e["pos"]
		mi.rotation.y = deg_to_rad(e.get("rot", 0.0))
		interior.add_child(mi)
		tris += VoxBake.tris(mi.mesh)
		if e.has("relic"):
			var el := Equipment.ench(e["relic"])
			if el != "":
				var au := Aura.make(el, Equipment.ench_span(e["relic"]), true)
				au.position = Vector3(0, 1.08, 0)
				mi.add_child(au)
				auras.append(au)
	_interior_lights()
	if diorama:
		diorama.interior.visible = true
	stats["open_ms"] = Time.get_ticks_msec() - t0
	stats["interior_tris"] = tris
	opened.emit()


func deselect() -> void:
	if not selected:
		return
	selected = false
	_build_id += 1
	for mi in near_nodes + far_nodes:
		(mi as Node3D).visible = true
	apply_lod()
	apply_shadows()
	if sel_root:
		sel_root.queue_free()
		sel_root = null
	sel_up.clear()
	if interior:
		interior.queue_free()
		interior = null
	lights_in.clear()
	auras.clear()
	if diorama:
		diorama.interior.visible = false


func _light(pos: Vector3, col: Color, energy: float, rng: float, shadow := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	l.shadow_bias = 0.05
	l.shadow_blur = 1.5
	# measured: cube shadows cost 6 passes per light, dual paraboloid 2
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID if shadow_mode == 1 else OmniLight3D.SHADOW_CUBE
	l.light_volumetric_fog_energy = 0.9
	l.set_meta("base", energy)
	interior.add_child(l)
	lights_in.append(l)
	return l


func _interior_lights() -> void:
	match kind:
		"workshop":
			for k in ["forge", "lantern_a", "lantern_b"]:
				var L: Dictionary = DemoData.LIGHTS[k]
				var l := _light(L["pos"], L["col"], L["energy"], L["range"], k == "forge" or shadow_mode == 0)
				l.set_meta("fire", k == "forge")
				l.set_meta("lamp", k != "forge")
		"tavern":
			var l := _light(Vector3(w * 0.5 - 1.0, 0.7, 0.6), Color(1.0, 0.52, 0.22), 3.2, 7.0)
			l.set_meta("fire", true)
			for p in [Vector3(-1.5, h - 0.6, 0.5), Vector3(1.8, h - 0.6, 0.0)]:
				_light(p, Color(1.0, 0.72, 0.42), 1.8, 5.5, shadow_mode == 0).set_meta("lamp", true)
		_:
			var l := _light(Vector3(-w * 0.5 + 1.0, 0.7, -0.4), Color(1.0, 0.52, 0.22), 2.6, 6.0)
			l.set_meta("fire", true)
			_light(Vector3(0.6, h - 0.5, 0.6), Color(1.0, 0.72, 0.42), 0.9, 4.5, false).set_meta("lamp", true)
	for e in (VillageData.interior(data) if kind != "workshop" else []):
		if e["type"] == "hearth":
			var fx := Style.make("vox").make_fx("fire")
			var hp: Vector3 = e["pos"]
			fx.position = hp + Basis(Vector3.UP, deg_to_rad(e.get("rot", 0.0))) * Vector3(0, 0.35, 0.1)
			fx.scale = Vector3.ONE * 0.6
			interior.add_child(fx)


## Per frame while selected: roof lift animation and camera-side cutaway.
func update_selected(delta: float, cam_pos: Vector3) -> void:
	var target := 1.0 if selected else 0.0
	if absf(open_k - target) > 0.0005:
		open_k = move_toward(open_k, target, delta * 2.6)
		var e := open_k * open_k * (3.0 - 2.0 * open_k)
		for mi in roof_nodes:
			(mi as Node3D).position.y = e * 3.2
			(mi as Node3D).scale = Vector3.ONE * (1.0 - 0.15 * e)
			(mi as Node3D).visible = open_k < 0.98 or not selected
		if selected and open_k >= 0.98:
			# fully open: the roof keeps casting its shadow from where it belongs
			for mi in roof_nodes:
				(mi as Node3D).position.y = 0.0
				(mi as Node3D).scale = Vector3.ONE
				# with proxies the roof's shadow is already cast by its proxy
				(mi as Node3D).visible = not shadow_proxy
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if not selected:
		return
	var v := to_local_dir(cam_pos - position)
	v.y = 0.0
	if v.length() < 0.01:
		return
	v = v.normalized()
	var normals := {"front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0)}
	for side in sel_up:
		var hide: bool = (normals[side] as Vector3).dot(v) > 0.2
		(sel_up[side] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
