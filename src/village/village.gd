class_name Village
extends Node3D
## Pilot 002: builds the village block(s) from VillageData. Every mesh goes
## through VoxBake (threaded, memory + disk cached), so identical things are
## one mesh however often they appear, and a second start loads instead of
## voxelising. Optional extra tiles (benchmark "settlement" scenarios) reuse
## every mesh of the first block; only tile 0 is interactive.

signal progress(frac: float, what: String)

## Props: far LOD voxel size, and the swap distance. See docs/PILOT_002.md.
const PROP_FAR_VS := 1.0 / 10.0
static var prop_lod_dist := 24.0
static var prop_cull_small := 60.0   # clutter (barrels, crates...) beyond this is not drawn
const SMALL := ["barrel", "crate", "bucket", "woodpile", "bench", "signpost", "trough", "noticeboard", "sacks"]

var tiles: Array = [Vector3.ZERO]
var buildings: Array = []          # tile 0 Building nodes
var by_id := {}
var all_buildings: Array = []      # every tile
var props: Array = []
var lamp_lights: Array = []
var prop_nodes: Array = []
var smithy: Building
var diorama: Diorama
var wsim: Sim
var built := false
var stats := {"build_ms": 0, "jobs": 0, "terrain_tris": 0, "prop_tris_near": 0, "prop_tris_far": 0}


func setup(t: Array, workshop_sim: Sim) -> void:
	tiles = t
	wsim = workshop_sim


func build() -> void:
	var t0 := Time.get_ticks_msec()
	var tree := get_tree()
	var data := VillageData.buildings()
	props = VillageData.props()
	# buildings (setup is cheap: recipe parts only)
	for t in tiles:
		for b in data:
			var bd: Dictionary = (b as Dictionary).duplicate(true)
			bd["pos"] = (b["pos"] as Vector3) + t
			var bn := Building.new()
			bn.setup(bd)
			add_child(bn)
			all_buildings.append(bn)
			if t == Vector3.ZERO:
				buildings.append(bn)
				by_id[bn.id] = bn
	smithy = by_id["smithy"]
	# --- jobs ---
	var jobs := []
	var foot := []
	for b in buildings:
		foot.append((b as Building).footprint)
	var gen := Terrain.gen.bind(VillageData.BLOCK, Terrain.lanes(data), Vector2(1.0, 11.2), Vector2(8.5, 5.6), foot)
	var jt := {"gen": gen, "key": "terrain_%s" % str([VillageData.BLOCK, Terrain.lanes(data), foot]).md5_text()}
	jobs.append(jt)
	var jp := VoxBake.job(Terrain.plinth(VillageData.BLOCK), 1.0 / 8.0, "plinth")
	jobs.append(jp)
	var bjobs := {}
	for b in buildings:
		bjobs[b.id] = (b as Building).exterior_jobs()
		jobs.append_array(bjobs[b.id])
	var pjobs := []
	for e in props:
		var t: String = e["type"]
		var parts := VillageProps.build(t, e.get("params", {}))
		var vs := VillageProps.vox_size(t)
		var jn := VoxBake.job(parts, vs, t)
		var jf := VoxBake.job(parts, maxf(vs, PROP_FAR_VS) if t.begins_with("tree") == false else 1.0 / 7.0, t + "_far")
		pjobs.append([e, jn, jf])
		jobs.append(jn)
		jobs.append(jf)
	stats["jobs"] = jobs.size()
	progress.emit(0.05, "voxelising the village")
	var n0: int = VoxBake.stats["built"]
	await VoxBake.build(jobs, tree, func(): progress.emit(0.1 + 0.6 * clampf(float(VoxBake.stats["built"] - n0) / maxf(1.0, jobs.size()), 0.0, 1.0), "voxelising the village"))
	# --- instances ---
	for t in tiles:
		var tm := MeshInstance3D.new()
		tm.mesh = jt["mesh"]
		tm.position = t
		tm.name = "Terrain"
		add_child(tm)
		var pm := MeshInstance3D.new()
		pm.mesh = jp["mesh"]
		pm.position = t
		add_child(pm)
		for pj in pjobs:
			_place_prop(pj[0], pj[1]["mesh"], pj[2]["mesh"], t)
	stats["terrain_tris"] = VoxBake.tris(jt["mesh"])
	for pj in pjobs:
		stats["prop_tris_near"] += VoxBake.tris(pj[1]["mesh"])
		stats["prop_tris_far"] += VoxBake.tris(pj[2]["mesh"])
	for b in all_buildings:
		var bb: Building = b
		var src: Array = bjobs[bb.id]
		bb.apply_exterior(src)
		bb.build_spill()
	progress.emit(0.75, "the smithy")
	await _build_smithy()
	built = true
	stats["build_ms"] = Time.get_ticks_msec() - t0
	progress.emit(1.0, "done")


func _place_prop(e: Dictionary, near: Mesh, far: Mesh, t: Vector3) -> void:
	var root := Node3D.new()
	root.position = (e["pos"] as Vector3) + t
	root.rotation.y = deg_to_rad(e.get("rot", 0.0))
	add_child(root)
	var type: String = e["type"]
	var mn := MeshInstance3D.new()
	mn.mesh = near
	mn.visibility_range_end = prop_lod_dist
	mn.visibility_range_end_margin = 2.0
	root.add_child(mn)
	var mf := MeshInstance3D.new()
	mf.mesh = far
	mf.visibility_range_begin = prop_lod_dist
	mf.visibility_range_begin_margin = 2.0
	if type in SMALL:
		mf.visibility_range_end = prop_cull_small
		# small clutter casts no shadow from far away
		mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mf)
	var px := MeshInstance3D.new()
	px.mesh = far
	px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if type in SMALL:
		px.visibility_range_end = prop_cull_small
	root.add_child(px)
	prop_nodes.append([mn, mf, type, px])
	apply_prop_shadows(prop_nodes[-1])
	if e.get("lamp", false):
		var l := OmniLight3D.new()
		l.position = Vector3(0.45, 2.5, 0)
		l.light_color = Color(1.0, 0.64, 0.32)
		l.omni_range = 7.5
		l.omni_attenuation = 1.5
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 1.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.distance_fade_length = 12.0
		l.set_meta("base", 2.6)
		root.add_child(l)
		lamp_lights.append(l)


func apply_prop_shadows(pn: Array) -> void:
	var cs := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Building.shadow_proxy else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	(pn[0] as GeometryInstance3D).cast_shadow = cs
	if not (pn[2] in SMALL):
		(pn[1] as GeometryInstance3D).cast_shadow = cs
	(pn[3] as Node3D).visible = Building.shadow_proxy


func set_shadow_proxy(on: bool) -> void:
	Building.shadow_proxy = on
	for b in all_buildings:
		(b as Building).apply_shadows()
	for pn in prop_nodes:
		apply_prop_shadows(pn)


func set_prop_lod(dist: float, enabled := true) -> void:
	prop_lod_dist = dist
	for pn in prop_nodes:
		(pn[0] as GeometryInstance3D).visibility_range_end = dist if enabled else 0.0
		(pn[1] as GeometryInstance3D).visibility_range_begin = dist
		(pn[1] as GeometryInstance3D).visible = enabled


## The smithy is Pilot 001's workshop: its props, effects and people, inside a
## village building shell. Its interior props stay built (the workshop has
## people working in it all the time) but are only shown while selected.
func _build_smithy() -> void:
	# Pilot 001's Diorama asks for its meshes one by one (synchronously); bake
	# them all first on the worker threads so it only hits the cache.
	var warm := []
	for e in DemoData.layout():
		if e["type"] in Diorama.VILLAGE_SKIP:
			continue
		warm.append(VoxBake.job(Props.build(e["type"], e.get("params", {}).duplicate()), Props.vox_size(e["type"])))
	for a in wsim.actors:
		var body := Body.parts(a.data["look"], a.dims)
		for bone in body:
			if not (body[bone] as Array).is_empty():
				warm.append(VoxBake.job(body[bone], Style.CHAR_VOX))
		var items: Array = a.loadout.values()
		items.append_array((VillageData.CAST_KIT.get(a.id, {}) as Dictionary).values())
		for item in items:
			var wp := Equipment.wear_parts(item, a.dims, a.data["look"])
			for bone in wp:
				warm.append(VoxBake.job(wp[bone], Style.CHAR_VOX))
	await VoxBake.build(warm, get_tree())
	diorama = Diorama.new()
	diorama.village_mode = true
	diorama.smoke_y = smithy.ridge + 1.1
	diorama.setup(Style.make("vox"), wsim)
	add_child(diorama)
	diorama.progress.connect(func(f, what): progress.emit(0.75 + 0.25 * f, "the smithy — " + str(what)))
	await diorama.build()
	var smoke: Node3D = diorama.exterior.get_child(diorama.exterior.get_child_count() - 1)
	smoke.position = Vector3(-2.6, smithy.ridge + 1.1, -3.55)
	diorama.interior.visible = false
	smithy.diorama = diorama


func building_at_screen(cam: Camera3D, at: Vector2) -> Building:
	# pick by the projected footprint + height: precise enough for buildings
	var best: Building = null
	var best_d := INF
	for b in buildings:
		var bb: Building = b
		var hit := false
		var pts := []
		for c in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			for y in [0.0, bb.h]:
				var p := bb.to_world(Vector3(c.x * (bb.w * 0.5 + 0.3), y, c.z * (bb.d * 0.5 + 0.3)))
				if cam.is_position_behind(p):
					continue
				pts.append(cam.unproject_position(p))
		var peak := bb.to_world(Vector3(0, bb.ridge, 0))
		if not cam.is_position_behind(peak):
			pts.append(cam.unproject_position(peak))
		if pts.size() < 3:
			continue
		var hull := Geometry2D.convex_hull(PackedVector2Array(pts))
		hit = Geometry2D.is_point_in_polygon(at, hull)
		if hit:
			var d := cam.global_position.distance_to(bb.position)
			if d < best_d:
				best_d = d
				best = bb
	return best


func count_triangles_visible(cam_pos: Vector3) -> int:
	# what the LOD rules would draw from cam_pos (approximation for reports)
	var n := 0
	var stack: Array = [self]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is Node3D and not (nd as Node3D).visible:
			continue
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
			var mi := nd as MeshInstance3D
			var d := cam_pos.distance_to(mi.global_position)
			var ok := true
			if mi.visibility_range_end > 0.0 and d > mi.visibility_range_end:
				ok = false
			if mi.visibility_range_begin > 0.0 and d < mi.visibility_range_begin:
				ok = false
			if ok and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				n += VoxBake.tris(mi.mesh)
		stack.append_array(nd.get_children())
	return n
