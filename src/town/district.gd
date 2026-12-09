class_name District
extends Node3D
## Operation 003: one square district diorama of the town.
##
## Operation 004, one active district: only the viewed district exists as
## visual nodes; the others are empty (their TownBuilding nodes keep only
## data), hidden and not processed. District state - who is where, what is
## open - lives in TownWorld and TownData, never here, so dropping the visuals
## loses nothing. Every mesh stays in VoxBake's caches (memory LRU + disk),
## so a return visit is fast.
##
## load_staged() raises the district in stages, cheapest and most important first,
## each stage's meshes prepared on worker threads and its nodes created a few
## milliseconds per frame:
##   1 ground      terrain, plinth, sea
##   2 buildings   exterior shells and roofs (far LOD) with shadow proxies
##   3 landmarks   trees, ships, stalls and other large props (far LOD)
##   4 townsfolk   the people outdoors (TownMain shows them from here on)
##   5 details     small props, street lamps, window light
##   6 close-up    the near LODs of buildings and props (drawn within 40 m /
##                 24 m only, so invisible at the overview)
## unload() frees every visual node. A load can be cancelled (ticket).

const PROP_FAR_VS := 1.0 / 10.0
const BIG := ["tree_autumn", "ship", "crane", "wagon", "pier", "quay_wall", "pond", "thicket", "garden_wall", "fountain", "field", "market_stall", "pen"]
const SMALL := ["barrel", "crate", "bucket", "woodpile", "bench", "signpost", "trough", "noticeboard", "sacks", "rope_coil", "bollard", "hen", "leaf_litter", "vase", "reeds", "campfire"]
const STAGES := ["", "ground", "buildings", "landmarks", "townsfolk", "details", "close-up detail"]
## Node creation per frame while loading (microseconds).
const SLICE_US := 4000
static var prop_lod_dist := 24.0

var did := ""
var stage := 0                   # stages completed (0 = nothing shown)
var buildings: Array = []
var props: Array = []
var prop_nodes: Array = []       # {i, e, root, near, far, proxy, lamp?}
var lamps: Array = []            # OmniLight3D
var animals: Array = []          # {e, node}
var entrance: Node3D             # the thicket over the hidden passage
var terrain: MeshInstance3D
var water: MeshInstance3D
var _extra: Array = []           # plinth and other plain nodes
var _slice := 0
var stats := {"terrain_tris": 0, "load_ms": 0, "stage_ms": [], "first_view_ms": 0}


func setup(id: String, all_buildings: Array) -> void:
	did = id
	name = "District_" + id
	for b in all_buildings:
		if b["district"] == id:
			var tb := TownBuilding.new()
			tb.setup(b)
			add_child(tb)
			buildings.append(tb)
	props = TownData.props(id)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func rect() -> Rect2:
	return TownData.rect(did)


func _terrain_job() -> Dictionary:
	var foot := []
	for b in buildings:
		foot.append((b as TownBuilding).footprint)
	var r := rect()
	var gen := TownTerrain.gen.bind(r, foot)
	return {"gen": gen, "key": "town_terrain_%s_v%d_%s" % [did, TownTerrain.GEN_VERSION, str([r, foot, TownData.ROADS, TownData.POND]).md5_text()]}


func _prop_parts(e: Dictionary) -> Array:
	return Furnishings.build(e["type"], e.get("params", {}))


func _prop_far_job(i: int) -> Dictionary:
	var e: Dictionary = props[i]
	var t: String = e["type"]
	var vs := Furnishings.vox_size(t)
	var j := VoxBake.job(_prop_parts(e), maxf(vs, PROP_FAR_VS) if not t.begins_with("tree") else 1.0 / 7.0, t + "_far")
	j["i"] = i
	return j


func _prop_near_job(i: int) -> Dictionary:
	var e: Dictionary = props[i]
	var t: String = e["type"]
	var j := VoxBake.job(_prop_parts(e), Furnishings.vox_size(t), t)
	j["i"] = i
	return j


## The mesh jobs of one stage (stage 4 has none: people are TownMain's).
func stage_jobs(k: int) -> Array:
	var J := []
	match k:
		1:
			J.append(_terrain_job())
		2:
			for b in buildings:
				for j in (b as TownBuilding).exterior_jobs("far"):
					j["b"] = b
					J.append(j)
		3, 5:
			for i in props.size():
				if ((props[i] as Dictionary)["type"] in BIG) == (k == 3):
					J.append(_prop_far_job(i))
		6:
			for b in buildings:
				for j in (b as TownBuilding).exterior_jobs("near"):
					j["b"] = b
					J.append(j)
			for i in props.size():
				J.append(_prop_near_job(i))
	return J


## Every job of the district (background pre-warming of the disk cache).
func all_jobs() -> Array:
	var J := []
	for k in [1, 2, 3, 5, 6]:
		J.append_array(stage_jobs(k))
	return J


## Raise the district in stages. ticket: {"cancelled", "stage", "done",
## "total"} (shared with VoxBake.build, read by the loading indicator).
## people_step: awaited at stage 4. on_stage(k): called as each stage ends.
func load_staged(tree: SceneTree, ticket: Dictionary, people_step: Callable, on_stage: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	stats["stage_ms"] = []
	_slice = Time.get_ticks_usec()
	await prepare(tree)
	if ticket.get("cancelled", false):
		return
	for k in range(stage + 1, 7):
		ticket["stage"] = k
		ticket["done"] = 0
		ticket["total"] = 0
		if k == 4:
			if people_step.is_valid():
				await people_step.call()
		else:
			var jobs := stage_jobs(k)
			await VoxBake.build(jobs, tree, Callable(), ticket)
			if ticket.get("cancelled", false):
				return
			_slice = Time.get_ticks_usec()
			await _apply_stage(k, jobs, tree, ticket)
		if ticket.get("cancelled", false):
			return
		stage = k
		(stats["stage_ms"] as Array).append(Time.get_ticks_msec() - t0)
		if on_stage.is_valid():
			on_stage.call(k)
	stats["load_ms"] = Time.get_ticks_msec() - t0


## Every building's recipes and hashes, a frame slice at a time.
func prepare(tree: SceneTree) -> void:
	for b in buildings:
		(b as TownBuilding).prepare()
		await _yield(tree)


## Yields a frame once this frame's node-creation slice is used up.
func _yield(tree: SceneTree) -> void:
	if Time.get_ticks_usec() - _slice > SLICE_US:
		await tree.process_frame
		_slice = Time.get_ticks_usec()


func _apply_stage(k: int, jobs: Array, tree: SceneTree, ticket: Dictionary) -> void:
	match k:
		1:
			terrain = MeshInstance3D.new()
			terrain.mesh = jobs[0]["mesh"]
			terrain.name = "Terrain"
			add_child(terrain)
			stats["terrain_tris"] = VoxBake.tris(terrain.mesh)
			_make_plinth()
			if did == "harbour":
				_make_sea()
		2, 6:
			var by_b := {}
			var near := {}
			for j in jobs:
				if j.has("b"):
					if not by_b.has(j["b"]):
						by_b[j["b"]] = []
					by_b[j["b"]].append(j)
				else:
					near[j["i"]] = j["mesh"]
			for b in by_b:
				(b as TownBuilding).apply_exterior(by_b[b])
				await _yield(tree)
				if ticket.get("cancelled", false):
					return
			for i in near:
				_place_near(i, near[i])
				await _yield(tree)
				if ticket.get("cancelled", false):
					return
		3, 5:
			for j in jobs:
				_place_prop(j["i"], j["mesh"])
				await _yield(tree)
				if ticket.get("cancelled", false):
					return
			if k == 5:
				for b in buildings:
					(b as TownBuilding).build_spill()


## Free every visual node; the district keeps only its data.
func unload() -> void:
	for b in buildings:
		(b as TownBuilding).free_exterior()
	for n in [terrain, water]:
		if n != null:
			(n as Node).queue_free()
	for n in _extra:
		(n as Node).queue_free()
	_extra.clear()
	for pn in prop_nodes:
		(pn["root"] as Node).queue_free()
	prop_nodes.clear()
	lamps.clear()
	animals.clear()
	terrain = null
	water = null
	entrance = null
	stage = 0
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _place_prop(i: int, far_mesh: Mesh) -> void:
	var e: Dictionary = props[i]
	var t: String = e["type"]
	var root := Node3D.new()
	root.position = e["pos"]
	root.rotation.y = deg_to_rad(e.get("rot", 0.0))
	add_child(root)
	var pn := {"i": i, "e": e, "root": root, "near": null, "far": null, "proxy": null}
	prop_nodes.append(pn)
	var mf := MeshInstance3D.new()
	mf.mesh = far_mesh
	mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if t in SMALL:
		mf.visibility_range_end = 60.0
	root.add_child(mf)
	pn["far"] = mf
	if not (t in SMALL) and not e.get("decal", false):
		var px := MeshInstance3D.new()
		px.mesh = far_mesh
		px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(px)
		pn["proxy"] = px
	if e.get("animal", false):
		animals.append({"e": e, "node": root, "base_rot": root.rotation.y, "phase": float(i) * 1.37})
	if e.get("entrance", false):
		entrance = root
	if e.get("lamp", false):
		var l := OmniLight3D.new()
		var small: bool = e.get("small", false)
		l.position = Vector3(0, -0.2, 0.5) if small else Vector3(0.45, 2.5, 0)
		l.light_color = e.get("lamp_col", Color(1.0, 0.64, 0.32))
		l.omni_range = 4.0 if small else 7.5
		l.omni_attenuation = 1.5
		l.light_energy = 0.0
		l.visible = false            # TownLighting shows it at night
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 1.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		l.distance_fade_length = 12.0
		l.set_meta("base", 1.6 if small else 2.6)
		root.add_child(l)
		pn["lamp"] = l
		lamps.append(l)


## The near LOD of a placed prop: drawn within prop_lod_dist, the far mesh beyond.
func _place_near(i: int, near_mesh: Mesh) -> void:
	for pn in prop_nodes:
		if pn["i"] != i or pn["near"] != null:
			continue
		var mn := MeshInstance3D.new()
		mn.mesh = near_mesh
		mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mn.visibility_range_end = prop_lod_dist
		mn.visibility_range_end_margin = 2.0
		(pn["root"] as Node3D).add_child(mn)
		pn["near"] = mn
		var mf: MeshInstance3D = pn["far"]
		mf.visibility_range_begin = prop_lod_dist
		mf.visibility_range_begin_margin = 2.0
		return


## The dark wooden display base under the diorama. A plain box, not voxels:
## voxelised at 1/8 m it cost 0.6 M triangles per district for a flat slab.
func _make_plinth() -> void:
	var r := rect()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2a1c14")
	mat.roughness = 0.75
	for k in 2:
		var bm := BoxMesh.new()
		bm.size = Vector3(r.size.x - 0.1, 0.5, r.size.y - 0.1) if k == 0 else Vector3(r.size.x + 0.3, 0.16, r.size.y + 0.3)
		bm.material = mat
		var pm := MeshInstance3D.new()
		pm.mesh = bm
		pm.position = Vector3(r.get_center().x, -TownTerrain.DEPTH - (0.25 if k == 0 else 0.58), r.get_center().y)
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pm.name = "Plinth"
		add_child(pm)
		_extra.append(pm)


func _make_sea() -> void:
	var r := rect()
	var pm := PlaneMesh.new()
	var z0 := TownData.SEA_Z
	pm.size = Vector2(r.size.x, r.end.y - z0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.09, 0.13, 0.14, 0.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.2
	mat.roughness = 0.08
	mat.metallic_specular = 0.8
	pm.material = mat
	water = MeshInstance3D.new()
	water.mesh = pm
	water.position = Vector3(r.get_center().x, -0.45, (z0 + r.end.y) * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.name = "Sea"
	add_child(water)


func building_at_screen(cam: Camera3D, at: Vector2) -> TownBuilding:
	var best: TownBuilding = null
	var best_d := INF
	for b in buildings:
		var tb: TownBuilding = b
		var hull := tb.screen_hull(cam)
		if hull.size() >= 3 and Geometry2D.is_point_in_polygon(at, hull):
			var dd := cam.global_position.distance_to(tb.position)
			if dd < best_d:
				best_d = dd
				best = tb
	return best


## Named outdoor things (wagons, the crane, the paddocks...) for hover labels.
func prop_at_screen(cam: Camera3D, at: Vector2) -> Dictionary:
	var best := {}
	var best_d := 46.0
	for pn in prop_nodes:
		var e: Dictionary = pn["e"]
		if not e.has("name"):
			continue
		var p: Vector3 = (e["pos"] as Vector3) + Vector3(0, 1.0, 0)
		if cam.is_position_behind(p):
			continue
		var dd := cam.unproject_position(p).distance_to(at)
		if dd < best_d:
			best_d = dd
			best = e
	return best


## Demo idle motion for the animals (whole-body sway and slow turns only:
## none of them walks, so nothing slides). Presentation only.
func update_animals(t: float) -> void:
	for a in animals:
		var n: Node3D = a["node"]
		var ph: float = a["phase"]
		n.rotation.y = float(a["base_rot"]) + sin(t * 0.13 + ph) * 0.35
		n.rotation.x = sin(t * 0.7 + ph) * 0.025
		n.position.y = absf(sin(t * 0.9 + ph)) * 0.01
