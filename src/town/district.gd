class_name District
extends Node3D
## Operation 003: one square district diorama of the town.
##
## Detail levels, set by Town from the camera's district:
##   "full"  the viewed district: terrain, buildings at near + far LOD, every
##           outdoor prop at near + far LOD, street lamps, window light, animals.
##   "far"   a neighbouring diorama seen past the edge: terrain, building
##           shells and roofs at the far LOD, trees and large props only, no
##           lights, no people, no animals. Cheap context, nothing more.
##   "off"   not in the scene tree's draw lists at all (visible = false).
## Near meshes are dropped when a district stops being "full"; every mesh is
## cached (memory + disk), so coming back re-instances instead of re-baking.

const PROP_FAR_VS := 1.0 / 10.0
const BIG := ["tree_autumn", "ship", "crane", "wagon", "pier", "quay_wall", "pond", "thicket", "garden_wall", "fountain", "field", "market_stall", "pen"]
const SMALL := ["barrel", "crate", "bucket", "woodpile", "bench", "signpost", "trough", "noticeboard", "sacks", "rope_coil", "bollard", "hen", "leaf_litter", "vase", "reeds", "campfire"]
static var prop_lod_dist := 24.0

var did := ""
var level := "off"
var buildings: Array = []
var props: Array = []
var prop_nodes: Array = []       # {e, root, near, far, proxy}
var lamps: Array = []            # OmniLight3D
var animals: Array = []          # {e, node}
var entrance: Node3D             # the thicket over the hidden passage
var terrain: MeshInstance3D
var water: MeshInstance3D
var _far_jobs := {}
var stats := {"terrain_tris": 0}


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


## Jobs needed to show this district at a level (already-built meshes are
## answered from the cache in microseconds).
func jobs_for(lvl: String) -> Array:
	var J := []
	if terrain == null:
		var jt := _terrain_job()
		jt["role"] = "terrain"
		J.append(jt)
	for b in buildings:
		for j in (b as TownBuilding).exterior_jobs(lvl == "full"):
			j["role"] = "building"
			j["b"] = b
			J.append(j)
	for i in props.size():
		var e: Dictionary = props[i]
		var t: String = e["type"]
		if lvl == "far" and not (t in BIG):
			continue
		var parts := _prop_parts(e)
		var vs := Furnishings.vox_size(t)
		var jf := VoxBake.job(parts, maxf(vs, PROP_FAR_VS) if not t.begins_with("tree") else 1.0 / 7.0, t + "_far")
		jf["role"] = "prop_far"
		jf["i"] = i
		J.append(jf)
		if lvl == "full":
			var jn := VoxBake.job(parts, vs, t)
			jn["role"] = "prop_near"
			jn["i"] = i
			J.append(jn)
	return J


## Apply baked jobs for a level. Only adds what is missing.
func apply(lvl: String, jobs: Array) -> void:
	var by_b := {}
	var near := {}
	var far := {}
	for j in jobs:
		match j["role"]:
			"terrain":
				terrain = MeshInstance3D.new()
				terrain.mesh = j["mesh"]
				terrain.name = "Terrain"
				add_child(terrain)
				stats["terrain_tris"] = VoxBake.tris(terrain.mesh)
				_make_plinth()
			"building":
				if not by_b.has(j["b"]):
					by_b[j["b"]] = []
				by_b[j["b"]].append(j)
			"prop_near":
				near[j["i"]] = j["mesh"]
			"prop_far":
				far[j["i"]] = j["mesh"]
	if water == null and did == "harbour":
		_make_sea()
	for b in by_b:
		(b as TownBuilding).apply_exterior(by_b[b])
	for i in far:
		_place_prop(i, near.get(i), far[i])
	level = lvl
	_apply_level()


func _place_prop(i: int, near_mesh: Mesh, far_mesh: Mesh) -> void:
	var e: Dictionary = props[i]
	var pn: Dictionary = {}
	for q in prop_nodes:
		if q["i"] == i:
			pn = q
	var t: String = e["type"]
	if pn.is_empty():
		var root := Node3D.new()
		root.position = e["pos"]
		root.rotation.y = deg_to_rad(e.get("rot", 0.0))
		add_child(root)
		pn = {"i": i, "e": e, "root": root, "near": null, "far": null, "proxy": null}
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
	if near_mesh != null and pn["near"] == null:
		var mn := MeshInstance3D.new()
		mn.mesh = near_mesh
		mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mn.visibility_range_end = prop_lod_dist
		mn.visibility_range_end_margin = 2.0
		(pn["root"] as Node3D).add_child(mn)
		pn["near"] = mn
	if e.get("lamp", false) and level != "far" and not pn.has("lamp"):
		var l := OmniLight3D.new()
		var small: bool = e.get("small", false)
		l.position = Vector3(0, -0.2, 0.5) if small else Vector3(0.45, 2.5, 0)
		l.light_color = e.get("lamp_col", Color(1.0, 0.64, 0.32))
		l.omni_range = 4.0 if small else 7.5
		l.omni_attenuation = 1.5
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 1.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		l.distance_fade_length = 12.0
		l.set_meta("base", 1.6 if small else 2.6)
		(pn["root"] as Node3D).add_child(l)
		pn["lamp"] = l
		lamps.append(l)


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


func set_level(lvl: String) -> void:
	if lvl == level:
		return
	if level == "full" and lvl != "full":
		# give the near meshes back: only the viewed district keeps them
		for b in buildings:
			(b as TownBuilding).drop_near()
		for pn in prop_nodes:
			if pn["near"] != null:
				(pn["near"] as Node).queue_free()
				pn["near"] = null
			if pn.has("lamp"):
				lamps.erase(pn["lamp"])
				(pn["lamp"] as Node).queue_free()
				pn.erase("lamp")
	level = lvl
	_apply_level()


func _apply_level() -> void:
	visible = level != "off"
	for pn in prop_nodes:
		var t: String = (pn["e"] as Dictionary)["type"]
		var show: bool = level == "full" or (level == "far" and t in BIG)
		(pn["root"] as Node3D).visible = show
		var mf: MeshInstance3D = pn["far"]
		mf.visibility_range_begin = prop_lod_dist if pn["near"] != null else 0.0
		mf.visibility_range_begin_margin = 2.0
	if level == "full":
		for b in buildings:
			(b as TownBuilding).build_spill()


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
	if level != "full":
		return
	for a in animals:
		var n: Node3D = a["node"]
		var ph: float = a["phase"]
		n.rotation.y = float(a["base_rot"]) + sin(t * 0.13 + ph) * 0.35
		n.rotation.x = sin(t * 0.7 + ph) * 0.025
		n.position.y = absf(sin(t * 0.9 + ph)) * 0.01
