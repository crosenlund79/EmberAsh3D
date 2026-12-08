class_name PeopleView
extends Node3D
## Pilot 002: draws the villagers that VillageSim simulates, and decides which
## of the smithy's own people (Pilot 001 Sim + Diorama rigs) are shown.
##
## Visibility rule: a person outdoors is drawn; a person inside a building is
## drawn only while that building is the selected one. Simulation never stops.
##
## Level of detail per person:
##   LOD0 (camera < char_lod m): the full Pilot 001 rig at 1/48 m voxels, 16
##        bones, animated every frame, held-item aura with particles. Created on
##        demand from cached meshes and freed again when the camera leaves.
##   LOD1 (farther): a flipbook of merged meshes at 1/16 m (CharFrames): the
##        idle pose and 8 frames of the walk cycle, picked from the walk phase,
##        moved and turned by the simulation. One draw call. (Pilot 002 used a
##        single rest-pose mesh here: the cause of the "gliding" playtest note.)

static var char_lod := 24.0
const LOD1_VS := 1.0 / 16.0

var sim: VillageSim
var wsim: Sim
var wdio: Diorama
var village: Village
var views := {}               # villager id -> {root, lod1, rig, aura, lantern}
var lod1_mesh := {}           # look key -> [Mesh] (CharFrames order)
var body_meshes := {}         # look key -> {"body": {bone: Mesh}, slot: {bone: Mesh}}
var w_auras := {}             # smithy actor id -> Aura
var stats := {"lod0": 0, "lod1": 0, "hidden": 0, "build_ms": 0}
var force_lod := -1           # benchmark: -1 auto, 0 or 1
var _acc := 0.0


func _look_key(v) -> String:
	return "%s|%s" % [str(v.data["look"]), str(v.loadout)]


func build(tree: SceneTree, progress: Callable = Callable()) -> void:
	var t0 := Time.get_ticks_msec()
	# one set of meshes per distinct look + kit, shared by every copy
	var reps := {}
	for v in sim.actors:
		var k := _look_key(v)
		if not reps.has(k):
			reps[k] = v
	var jobs := []
	for k in reps:
		var v = reps[k]
		var body := Body.parts(v.data["look"], v.dims)
		var layers := [body]
		var per := {"body": {}}
		for bone in body:
			if (body[bone] as Array).is_empty():
				continue
			var j := VoxBake.job(body[bone], Style.CHAR_VOX, "body")
			j["k"] = k; j["layer"] = "body"; j["bone"] = bone
			jobs.append(j)
		for slot in DemoData.SLOTS:
			var item: String = v.loadout.get(slot, "")
			if item == "":
				continue
			var wp := Equipment.wear_parts(item, v.dims, v.data["look"])
			for bone in wp:
				var j := VoxBake.job(wp[bone], Style.CHAR_VOX, "eq")
				j["k"] = k; j["layer"] = slot; j["bone"] = bone
				jobs.append(j)
			layers.append(wp)
		if v.lantern:
			layers.append({"hand_l": Props.lantern(Vector3(0, -0.42, 0.06))})
		var poses := CharFrames.poses(v.dims, v.holds_main, v.upright_left)
		for fi in poses.size():
			var jm := VoxBake.job(CharFrames.posed(layers, v.dims, poses[fi]), LOD1_VS, "lod1")
			jm["k"] = k; jm["layer"] = "_lod1"; jm["frame"] = fi
			jobs.append(jm)
		body_meshes[k] = per
	await VoxBake.build(jobs, tree, progress)
	for j in jobs:
		var k: String = j["k"]
		if j["layer"] == "_lod1":
			if not lod1_mesh.has(k):
				lod1_mesh[k] = []
				(lod1_mesh[k] as Array).resize(1 + CharFrames.WALK_FRAMES)
			lod1_mesh[k][j["frame"]] = j["mesh"]
			continue
		var per: Dictionary = body_meshes[k]
		if not per.has(j["layer"]):
			per[j["layer"]] = {}
		per[j["layer"]][j["bone"]] = j["mesh"]
	for v in sim.actors:
		var root := Node3D.new()
		root.name = v.id
		add_child(root)
		var mi := MeshInstance3D.new()
		mi.mesh = lod1_mesh[_look_key(v)][0]
		root.add_child(mi)
		var view := {"root": root, "lod1": mi, "rig": null, "aura": null, "lantern": null}
		if v.lantern:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.66, 0.34)
			l.omni_range = 5.5
			l.omni_attenuation = 1.4
			l.light_energy = 0.0
			l.shadow_enabled = false
			l.position = Vector3(0.3, 0.95, 0.25)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 60.0
			l.distance_fade_length = 10.0
			root.add_child(l)
			view["lantern"] = l
		views[v.id] = view
	# the smithy's people: Pilot 002 kits (every element of magic on show)
	for id in VillageData.CAST_KIT:
		for slot in VillageData.CAST_KIT[id]:
			wsim.set_item(id, slot, VillageData.CAST_KIT[id][slot])
	wsim.loadout_changed.connect(_w_aura)
	for a in wsim.actors:
		_w_aura(a.id)
	stats["build_ms"] = Time.get_ticks_msec() - t0


func _make_rig(v) -> Rig:
	var rig := Rig.new()
	rig.setup(v.dims)
	var per: Dictionary = body_meshes[_look_key(v)]
	for layer in per:
		rig.set_layer(layer, per[layer])
	return rig


func _attach_aura(rig: Rig, item: String) -> Aura:
	var el := Equipment.ench(item)
	if el == "":
		return null
	var it: Dictionary = DemoData.ITEMS.get(item, {})
	var hand := "hand_l" if it.get("hand", "r") == "l" else "hand_r"
	var au := Aura.make(el, Equipment.ench_span(item), true)
	au.position = Vector3(0, -0.055, 0.005)
	if not (it.get("kind", "") in ["bow", "staff"]):
		au.rotation_degrees = Equipment.FIST
	(rig.bones[hand] as Node3D).add_child(au)
	return au


func _w_aura(id: String) -> void:
	if w_auras.has(id):
		if is_instance_valid(w_auras[id]):
			(w_auras[id] as Node).queue_free()
		w_auras.erase(id)
	var a = wsim.get_actor(id)
	var rig: Rig = wdio.rigs.get(id)
	if a == null or rig == null:
		return
	var au := _attach_aura(rig, a.loadout.get("main", ""))
	if au:
		w_auras[id] = au


func set_night_k(k: float) -> void:
	for id in views:
		var l: OmniLight3D = views[id]["lantern"]
		if l:
			l.light_energy = 2.2 * k


func update(delta: float, cam_pos: Vector3, selected_id: String) -> void:
	# smithy people: outside the walls, or the smithy is open
	for a in wsim.actors:
		var rig: Rig = wdio.rigs.get(a.id)
		if rig:
			rig.visible = selected_id == "smithy" or a.pos.z > 4.35
	var l0 := 0
	var l1 := 0
	var hid := 0
	for v in sim.actors:
		var view: Dictionary = views[v.id]
		var root: Node3D = view["root"]
		var shown: bool = v.inside == "" or (v.inside == selected_id and v.tile == Vector3.ZERO)
		root.visible = shown
		if not shown:
			hid += 1
			if view["rig"] != null:
				_drop_rig(view)
			continue
		var wp: Vector3 = v.pos + v.tile
		root.position = wp
		root.rotation.y = v.yaw
		var dist := cam_pos.distance_to(wp + Vector3(0, 1, 0))
		var want0: bool = dist < char_lod or v.inside != ""
		if force_lod >= 0:
			want0 = force_lod == 0
		elif view["rig"] != null and dist < char_lod + 3.0:
			want0 = true   # hysteresis
		if want0:
			if view["rig"] == null:
				var rig := _make_rig(v)
				root.add_child(rig)
				view["rig"] = rig
				view["aura"] = _attach_aura(rig, v.loadout.get("main", ""))
			(view["rig"] as Rig).apply_pose(v.pose)
			(view["lod1"] as Node3D).visible = false
			l0 += 1
		else:
			if view["rig"] != null:
				_drop_rig(view)
			var lod1: MeshInstance3D = view["lod1"]
			lod1.visible = true
			lod1.mesh = lod1_mesh[_look_key(v)][CharFrames.frame_of(v.state, v.walk_phase)]
			l1 += 1
	stats["lod0"] = l0
	stats["lod1"] = l1
	stats["hidden"] = hid


func _drop_rig(view: Dictionary) -> void:
	(view["rig"] as Node).queue_free()
	view["rig"] = null
	view["aura"] = null


func person_at(cam: Camera3D, at: Vector2, selected_id: String) -> Dictionary:
	var best := {}
	var best_d := 40.0
	for v in sim.actors:
		if not (views[v.id]["root"] as Node3D).visible or v.tile != Vector3.ZERO:
			continue
		var d := _screen_d(cam, v.pos + Vector3(0, v.dims["height"] * 0.6, 0), at)
		if d < best_d:
			best_d = d
			best = {"actor": v, "smithy": false}
	for a in wsim.actors:
		var rig: Rig = wdio.rigs.get(a.id)
		if rig == null or not rig.visible:
			continue
		var d := _screen_d(cam, a.pos + Vector3(0, a.dims["height"] * 0.6, 0), at)
		if d < best_d:
			best_d = d
			best = {"actor": a, "smithy": true}
	return best


func _screen_d(cam: Camera3D, p: Vector3, at: Vector2) -> float:
	if cam.is_position_behind(p):
		return 1e9
	return cam.unproject_position(p).distance_to(at)
