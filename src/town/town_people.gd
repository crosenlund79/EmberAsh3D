class_name TownPeople
extends Node3D
## Operation 003: draws the people of TownWorld. Presentation only: it reads
## world state (who, where, doing what, posed how) and the view state that
## TownMain hands it (realm, district, selected building and floor); it never
## writes either.
##
## Drawn: the people of the viewed realm and district who are outdoors, plus
## those inside the selected building on its active floor. Everyone else
## (other districts, closed buildings, other floors, the Underforge while the
## surface is shown and vice versa) costs nothing to draw: no node is visible
## and no rig exists. The simulation goes on for all of them.
##
## Level of detail (outdoor people, by camera distance):
##   LOD0  < char_lod m: the shared 16-bone rig at 1/48 m voxels, posed every
##         frame from the world's pose. Created on demand, freed again.
##   LOD1  farther: CharFrames flipbook at 1/16 m (idle + 8 walk frames)
##         picked from the walk phase: the feet plant at the pace of travel.
## People indoors, below ground and bound captives always use LOD0.

static var char_lod := 22.0
const LOD1_VS := 1.0 / 16.0

var world: TownWorld
var views := {}               # person id -> {root, lod1, rig, key, lantern}
var lod1_mesh := {}           # look key -> [Mesh]
var body_meshes := {}         # look key -> {layer: {bone: Mesh}}
var stats := {"lod0": 0, "lod1": 0, "hidden": 0, "build_ms": 0, "looks": 0}
var force_lod := -1


static func look_key(look: Dictionary, loadout: Dictionary) -> String:
	return "%s|%s" % [str(look), str(loadout)]


func _key(p) -> String:
	return look_key(p.look, p.loadout)


## Bake every distinct look + kit once (cached on disk by VoxBake).
## extra: additional {look, loadout} pairs to prepare (the protagonist's other form).
func build(tree: SceneTree, extra: Array, progress: Callable = Callable()) -> void:
	var t0 := Time.get_ticks_msec()
	var reps := {}
	for p in world.people:
		var k := _key(p)
		if not reps.has(k):
			reps[k] = {"look": p.look, "loadout": p.loadout, "holds": p.holds_main, "lantern": p.role == "watch"}
	for e in extra:
		var k := look_key(e["look"], e["loadout"])
		if not reps.has(k):
			reps[k] = {"look": e["look"], "loadout": e["loadout"], "holds": false, "lantern": false}
	var jobs := []
	for k in reps:
		P._seed = absi(hash(k) % 100000) * 1000    # order-independent recipes (cache keys)
		var r: Dictionary = reps[k]
		var look: Dictionary = r["look"]
		var dims := Forms.dims(look)
		var body := Forms.parts(look, dims)
		var layers := [body]
		body_meshes[k] = {"body": {}}
		for bone in body:
			if (body[bone] as Array).is_empty():
				continue
			var j := VoxBake.job(body[bone], Style.CHAR_VOX, "body")
			j["k"] = k; j["layer"] = "body"; j["bone"] = bone
			jobs.append(j)
		for slot in DemoData.SLOTS:
			var item: String = (r["loadout"] as Dictionary).get(slot, "")
			if item == "":
				continue
			var wp := Equipment.wear_parts(item, dims, look)
			for bone in wp:
				var j := VoxBake.job(wp[bone], Style.CHAR_VOX, "eq")
				j["k"] = k; j["layer"] = slot; j["bone"] = bone
				jobs.append(j)
			layers.append(wp)
		if r["lantern"]:
			layers.append({"hand_l": Props.lantern(Vector3(0, -0.42, 0.06))})
		var poses := CharFrames.poses(dims, r["holds"], false)
		for fi in poses.size():
			var jm := VoxBake.job(CharFrames.posed(layers, dims, poses[fi]), LOD1_VS, "lod1")
			jm["k"] = k; jm["layer"] = "_lod1"; jm["frame"] = fi
			jobs.append(jm)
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
	for p in world.people:
		var root := Node3D.new()
		root.name = p.id
		root.visible = false
		add_child(root)
		var mi := MeshInstance3D.new()
		root.add_child(mi)
		var view := {"root": root, "lod1": mi, "rig": null, "key": "", "lantern": null}
		if p.role == "watch":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.66, 0.34)
			l.omni_range = 5.5
			l.omni_attenuation = 1.4
			l.light_energy = 0.0
			l.shadow_enabled = false
			l.position = Vector3(-0.3, 0.95, 0.25)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 50.0
			l.distance_fade_length = 10.0
			root.add_child(l)
			view["lantern"] = l
		views[p.id] = view
	stats["looks"] = reps.size()
	stats["build_ms"] = Time.get_ticks_msec() - t0


func _make_rig(p) -> Rig:
	var rig := Rig.new()
	rig.setup(p.dims)
	var per: Dictionary = body_meshes.get(_key(p), {})
	for layer in per:
		rig.set_layer(layer, per[layer])
	return rig


func set_night_k(k: float) -> void:
	for id in views:
		var l: OmniLight3D = views[id]["lantern"]
		if l:
			l.light_energy = 2.0 * k
			l.visible = k > 0.01


## v: {realm, district, building, floor}
func shown(p, v: Dictionary) -> bool:
	if p.realm != v["realm"]:
		return false
	if p.realm == "underforge":
		return true
	if p.district != v["district"]:
		return false
	return p.building == "" or (p.building == v["building"] and p.floor == v["floor"])


func update(cam_pos: Vector3, v: Dictionary) -> void:
	if views.is_empty():
		return    # still being built (Operation 004: the town shows before its people)
	var l0 := 0
	var l1 := 0
	var hid := 0
	for p in world.people:
		var view: Dictionary = views[p.id]
		var root: Node3D = view["root"]
		var show := shown(p, v)
		root.visible = show
		if not show:
			hid += 1
			if view["rig"] != null:
				_drop_rig(view)
			continue
		root.position = p.pos
		root.rotation.y = p.yaw
		var k := _key(p)
		if view["key"] != k:
			view["key"] = k
			if view["rig"] != null:
				_drop_rig(view)
		var dist := cam_pos.distance_to(p.pos + Vector3(0, 1, 0))
		var want0: bool = dist < char_lod or p.building != "" or p.realm != "surface" or p.bound
		if force_lod >= 0 and not p.bound:
			want0 = force_lod == 0
		elif view["rig"] != null and dist < char_lod + 3.0:
			want0 = true   # hysteresis
		if want0:
			if view["rig"] == null:
				var rig := _make_rig(p)
				root.add_child(rig)
				view["rig"] = rig
			(view["rig"] as Rig).apply_pose(p.pose)
			(view["lod1"] as Node3D).visible = false
			l0 += 1
		else:
			if view["rig"] != null:
				_drop_rig(view)
			var lod1: MeshInstance3D = view["lod1"]
			lod1.visible = true
			var frames: Array = lod1_mesh.get(k, [])
			if not frames.is_empty():
				lod1.mesh = frames[CharFrames.frame_of(p.state, p.walk_phase)]
			l1 += 1
	stats["lod0"] = l0
	stats["lod1"] = l1
	stats["hidden"] = hid


func _drop_rig(view: Dictionary) -> void:
	(view["rig"] as Node).queue_free()
	view["rig"] = null


func person_at(cam: Camera3D, at: Vector2) -> Object:
	var best: Object = null
	var best_d := 36.0
	for p in world.people:
		if not views.has(p.id) or not (views[p.id]["root"] as Node3D).visible:
			continue
		var q: Vector3 = p.pos + Vector3(0, float(p.dims["height"]) * 0.6, 0)
		if cam.is_position_behind(q):
			continue
		var d := cam.unproject_position(q).distance_to(at)
		if d < best_d:
			best_d = d
			best = p
	return best
