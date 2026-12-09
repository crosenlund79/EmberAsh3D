class_name TownBuilding
extends Node3D
## Operation 003: one town building and its presentation rules, extending
## Pilot 002's (see Building) to several storeys.
##
##  Closed: every storey's exterior shell and the roof, at two voxel-size LODs
##  (GPU visibility ranges). Nothing inside exists in the scene tree.
##  Selected, active floor f (accessible buildings only):
##   - the roof and every storey above f are not drawn; they keep casting the
##     sun's shadow (coarse proxies), so the room stays shaded as indoors;
##   - storeys below f show their exterior shell;
##   - storey f is drawn finer (1/24 m), its camera-side walls cut to a stub,
##     with its floor, furniture, lights and effects. Other floors' interiors
##     do not exist. Changing floor frees one interior and builds the next.
## Whether a building is selected, and which floor, is presentation state:
## the simulation (WorldState) never reads it.

signal opened

const VS_SEL := 1.0 / 24.0
const VS_NEAR := 1.0 / 16.0
const VS_FAR := 1.0 / 10.0
const SIDES := ["front", "back", "left", "right"]
static var lod_dist := 40.0

var data := {}
var spec := {}
var id := ""
var kind := ""
var district := ""
var w := 7.0
var d := 5.0
var h := 3.0           # eave height
var ridge := 5.0
var bases: Array = []
var n_storeys := 1
var footprint := Rect2()
var door_out := Vector3.ZERO
var groups := {}
var hashes := {}       # group -> VoxBake.hash_parts (memoised; filled in the background)
var accessible := false

var storey_near: Array = []    # per storey: MeshInstance3D (near LOD shell)
var storey_far: Array = []
var storey_proxy: Array = []   # per storey: shadow-only far shell
var roof_nodes: Array = []     # [near, far]
var roof_proxy: MeshInstance3D
var exterior_ready := false
var spill: Array = []

var selected := false
var floor := 0
var sel_root: Node3D
var sel_up := {}
var interior: Node3D
var lights_in: Array = []
var fx_nodes: Array = []
var _build_id := 0
var stats := {"open_ms": 0, "interior_tris": 0}


func setup(b: Dictionary) -> void:
	data = b
	spec = b["spec"]
	id = b["id"]
	kind = b["kind"]
	district = b["district"]
	name = "Building_" + id
	accessible = TownData.accessible(b)
	w = spec["w"]
	d = spec["d"]
	n_storeys = (spec["storeys"] as Array).size()
	bases = TownBuildings.storey_bases(spec)
	h = bases[-1]
	var dtop := TownBuildings.depth_of(spec, n_storeys - 1)
	var pitch: float = spec.get("pitch", 48.0 if spec.get("roof", "") == "thatch" else 42.0)
	ridge = h + (dtop * 0.5 + TownBuildings.T) * tan(deg_to_rad(pitch))
	position = b["pos"]
	rotation.y = deg_to_rad(b["rot"])
	var hw := w * 0.5 + TownBuildings.T
	var hd := d * 0.5 + TownBuildings.T
	var bas := Basis(Vector3.UP, rotation.y)
	var r := Rect2(Vector2(position.x, position.z), Vector2.ZERO)
	for c in [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(hw, 0, hd)]:
		var q: Vector3 = position + bas * c
		r = r.expand(Vector2(q.x, q.z))
	footprint = r
	var dx: float = ((spec["storeys"][0] as Dictionary).get("walls", {}).get("front", {}) as Dictionary).get("door", 0.0)
	door_out = to_world(Vector3(dx, 0, d * 0.5 + TownBuildings.T + 1.0))


## The voxel recipes (made on first use, not at start-up: 70 buildings cost
## ~0.65 s of main thread) and their content hashes (memoised: hashing a
## district's recipes cost ~0.5 s per visit before Operation 004).
func prepare() -> void:
	if groups.is_empty():
		_make_groups()
	for g in groups:
		if groups[g] is Array and not hashes.has(g):
			hashes[g] = VoxBake.hash_parts(groups[g])


## P._seed (each part's noise seed) is a running counter: start it from the
## building's id so the recipe, and its cache key, never depend on which
## buildings were made before it.
func _make_groups() -> void:
	P._seed = absi(hash(id) % 100000) * 1000
	groups = TownBuildings.build(spec)


## A job for one of this building's recipe groups, with its memoised hash.
func _gjob(g: String, vs: float, tag: String) -> Dictionary:
	if groups.is_empty():
		_make_groups()
	if not hashes.has(g):
		hashes[g] = VoxBake.hash_parts(groups[g])
	var j := VoxBake.job(groups[g], vs, tag)
	j["hash"] = hashes[g]
	return j


func to_world(local: Vector3) -> Vector3:
	return position + Basis(Vector3.UP, rotation.y) * local


func local_of(world: Vector3) -> Vector3:
	return Basis(Vector3.UP, -rotation.y) * (world - position)


func contains_xz(p: Vector3, grow := 0.0) -> bool:
	var l := local_of(p)
	return absf(l.x) < w * 0.5 + grow and absf(l.z) < d * 0.5 + grow


func floor_name(k: int) -> String:
	if accessible:
		return (data["floors"][k] as Dictionary)["name"]
	return ""


## The exterior's jobs at one LOD: "far" (the overview) or "near" (close up).
func exterior_jobs(lod: String) -> Array:
	var J := []
	for vs in ([VS_NEAR] if lod == "near" else [VS_FAR]):
		for k in n_storeys:
			var j := _gjob("s%d_shell" % k, vs, "%s|s%d" % [id, k])
			j["k"] = k
			j["lod"] = "near" if vs == VS_NEAR else "far"
			J.append(j)
		var jr := _gjob("roof", vs, id + "|roof")
		jr["k"] = -1
		jr["lod"] = "near" if vs == VS_NEAR else "far"
		J.append(jr)
	return J


func apply_exterior(jobs: Array) -> void:
	if storey_far.is_empty():
		storey_near.resize(n_storeys)
		storey_far.resize(n_storeys)
		storey_proxy.resize(n_storeys)
		roof_nodes = [null, null]
	for j in jobs:
		var k: int = j["k"]
		var near: bool = j["lod"] == "near"
		var slot: Array = (storey_near if near else storey_far) if k >= 0 else roof_nodes
		var idx := k if k >= 0 else (0 if near else 1)
		if slot[idx] != null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = j["mesh"]
		mi.set_meta("vs", j["vs"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "%s_%s" % ["roof" if k < 0 else "s%d" % k, j["lod"]]
		add_child(mi)
		slot[idx] = mi
		if not near:
			var px := MeshInstance3D.new()
			px.mesh = j["mesh"]
			px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			px.name = "shadow_" + mi.name
			add_child(px)
			if k >= 0:
				storey_proxy[k] = px
			else:
				roof_proxy = px
	exterior_ready = true
	_apply_view()


## Free the exterior's nodes (the district is no longer the active one). The
## meshes stay in VoxBake's caches.
func free_exterior() -> void:
	deselect()
	for arr in [storey_near, storey_far, storey_proxy, roof_nodes]:
		for n in arr:
			if n != null:
				(n as Node).queue_free()
	if roof_proxy != null:
		roof_proxy.queue_free()
	storey_near = []
	storey_far = []
	storey_proxy = []
	roof_nodes = []
	roof_proxy = null
	for l in spill:
		(l as Node).queue_free()
	spill.clear()
	exterior_ready = false


func has_near() -> bool:
	return storey_near.size() > 0 and storey_near[0] != null


## Which meshes the camera sees, from the selection state.
func _apply_view() -> void:
	var has_n := has_near()
	for k in n_storeys:
		var mn: MeshInstance3D = storey_near[k] if storey_near.size() > k else null
		var mf: MeshInstance3D = storey_far[k] if storey_far.size() > k else null
		var show := not selected or k < floor
		if mn:
			mn.visible = show
			mn.visibility_range_end = lod_dist if not selected else 0.0
			mn.visibility_range_end_margin = 2.0
		if mf:
			mf.visible = show and (not selected or not has_n)
			mf.visibility_range_begin = lod_dist if has_n and not selected else 0.0
			mf.visibility_range_begin_margin = 2.0
	var rn: MeshInstance3D = roof_nodes[0] if roof_nodes.size() > 0 else null
	var rf: MeshInstance3D = roof_nodes[1] if roof_nodes.size() > 1 else null
	if rn:
		rn.visible = not selected
		rn.visibility_range_end = lod_dist
		rn.visibility_range_end_margin = 2.0
	if rf:
		rf.visible = not selected
		rf.visibility_range_begin = lod_dist if has_n else 0.0
		rf.visibility_range_begin_margin = 2.0


## Shadowless warm light at lit windows (night only; the active district).
func build_spill() -> void:
	if not spec.get("lit", true) or not spill.is_empty():
		return
	var n := 0
	for k in mini(n_storeys, 2):
		var walls: Dictionary = (spec["storeys"][k] as Dictionary).get("walls", {})
		for side in ["front", "left", "right"]:
			for wx in (walls.get(side, {}) as Dictionary).get("windows", []):
				if n >= 2:
					return
				var y: float = bases[k] + 1.4
				var dk := TownBuildings.depth_of(spec, k)
				var local: Vector3
				match side:
					"front": local = Vector3(wx, y, dk * 0.5 + 1.0)
					"left": local = Vector3(-w * 0.5 - 1.0, y, -float(wx))
					"right": local = Vector3(w * 0.5 + 1.0, y, float(wx))
				var l := OmniLight3D.new()
				l.position = local
				l.light_color = Color(1.0, 0.6, 0.28)
				l.omni_range = 3.8
				l.omni_attenuation = 1.6
				l.shadow_enabled = false
				l.light_energy = 0.0
				l.visible = false            # TownLighting shows it at night
				l.light_volumetric_fog_energy = 0.4
				l.distance_fade_enabled = true
				l.distance_fade_begin = 55.0
				l.distance_fade_length = 10.0
				l.set_meta("base", 1.2)
				add_child(l)
				spill.append(l)
				n += 1


# --- selection and floors ----------------------------------------------------------

func select(tree: SceneTree, f := 0) -> void:
	if not accessible:
		return
	selected = true
	floor = clampi(f, 0, n_storeys - 1)
	_apply_view()
	await _build_floor(tree)


func set_floor(tree: SceneTree, f: int) -> void:
	f = clampi(f, 0, n_storeys - 1)
	if not selected or f == floor:
		return
	floor = f
	_free_interior()
	_apply_view()
	await _build_floor(tree)


func deselect() -> void:
	if not selected:
		return
	selected = false
	_build_id += 1
	_free_interior()
	floor = 0
	_apply_view()


func _free_interior() -> void:
	_build_id += 1
	if sel_root:
		sel_root.queue_free()
		sel_root = null
	sel_up.clear()
	if interior:
		interior.queue_free()
		interior = null
	lights_in.clear()
	fx_nodes.clear()


func _build_floor(tree: SceneTree) -> void:
	var my := _build_id
	var t0 := Time.get_ticks_msec()
	var k := floor
	sel_root = Node3D.new()
	sel_root.name = "Floor%d" % k
	add_child(sel_root)
	# immediate stand-in while the fine meshes are prepared: the near shell stub
	var fb := MeshInstance3D.new()
	if storey_near.size() > k and storey_near[k] != null:
		fb.mesh = (storey_near[k] as MeshInstance3D).mesh
	elif storey_far.size() > k and storey_far[k] != null:
		fb.mesh = (storey_far[k] as MeshInstance3D).mesh
	sel_root.add_child(fb)
	var S := _floor_set(k)
	var jobs: Array = S["jobs"]
	var jl: Dictionary = S["low"]
	var side_jobs: Dictionary = S["sides"]
	var jf: Dictionary = S["floor"]
	var furn: Array = S["furn"]
	await VoxBake.build(jobs, tree)
	if my != _build_id or not selected:
		return
	fb.queue_free()
	var base: float = bases[k]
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
	interior.position.y = base
	add_child(interior)
	var fl := MeshInstance3D.new()
	fl.mesh = jf["mesh"]
	interior.add_child(fl)
	var tris := VoxBake.tris(fl.mesh)
	var fires := []
	var lamps := []
	for j in furn:
		var e: Dictionary = j["e"]
		var mi := MeshInstance3D.new()
		mi.mesh = j["mesh"]
		mi.position = e["pos"]
		mi.rotation.y = deg_to_rad(e.get("rot", 0.0))
		interior.add_child(mi)
		tris += VoxBake.tris(mi.mesh)
		match e["type"]:
			"forge", "hearth", "fireplace":
				fires.append(e)
			"chandelier", "lantern_hanging", "candle_holder":
				lamps.append(e)
	_interior_lights(fires, lamps, k)
	stats["open_ms"] = Time.get_ticks_msec() - t0
	stats["interior_tris"] = tris
	opened.emit()


## The mesh jobs of one floor's interior (also used to pre-warm the disk cache).
func floor_jobs(k: int) -> Array:
	return _floor_set(k)["jobs"]


func _floor_set(k: int) -> Dictionary:
	var jobs := []
	var jl := _gjob("s%d_low" % k, VS_SEL, "%s|s%d_low" % [id, k])
	jobs.append(jl)
	var side_jobs := {}
	for side in SIDES:
		var js := _gjob("s%d_up_%s" % [k, side], VS_SEL, "%s|s%d_%s" % [id, k, side])
		side_jobs[side] = js
		jobs.append(js)
	var jf := _gjob("s%d_floor" % k, VS_SEL, "%s|s%d_floor" % [id, k])
	jobs.append(jf)
	var inter := TownData.interior(data, k)
	var furn := []
	for e in inter["furn"]:
		var t: String = e["type"]
		var j := VoxBake.job(Furnishings.build(t, e.get("params", {})), Furnishings.vox_size(t), t)
		j["e"] = e
		furn.append(j)
	jobs.append_array(furn)
	return {"jobs": jobs, "low": jl, "sides": side_jobs, "floor": jf, "furn": furn}


func _light(pos: Vector3, col: Color, energy: float, rng: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	l.shadow_bias = 0.05
	l.shadow_blur = 1.5
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.light_volumetric_fog_energy = 0.9
	l.set_meta("base", energy)
	interior.add_child(l)
	lights_in.append(l)
	return l


## One shadowed fire light (the forge or the hearth), at most two shadowless
## lamp lights; candles and windows glow by emissive material only.
func _interior_lights(fires: Array, lamps: Array, k: int) -> void:
	var hh: float = float(bases[k + 1]) - float(bases[k])
	var shadowed := false
	for e in fires:
		var rot := Basis(Vector3.UP, deg_to_rad(e.get("rot", 0.0)))
		var p: Vector3 = e["pos"]
		var forge: bool = e["type"] == "forge"
		var lp := p + rot * Vector3(0, 0.9 if forge else 0.6, 0.6 if forge else 0.5)
		var l := _light(lp, Color(1.0, 0.5, 0.2) if forge else Color(1.0, 0.55, 0.24), 4.2 if forge else 2.8, 9.0 if forge else 6.5, not shadowed)
		l.set_meta("fire", true)
		shadowed = true
		var fx := Style.make("vox").make_fx("fire")
		fx.position = p + rot * Vector3(0, 0.95 if forge else 0.35, 0.05 if forge else 0.1)
		fx.scale = Vector3.ONE * (0.8 if forge else 0.55)
		interior.add_child(fx)
		fx_nodes.append(fx)
		if forge:
			var em := Style.make("vox").make_fx("embers")
			em.position = p + Vector3(0, 1.1, 0)
			interior.add_child(em)
			fx_nodes.append(em)
	var n := 0
	for e in lamps:
		if n >= 2:
			break
		var p: Vector3 = e["pos"]
		var y: float = p.y - 0.6 if p.y > 1.0 else 1.3
		_light(Vector3(p.x, y, p.z), Color(1.0, 0.7, 0.4), 1.5, 5.0, false).set_meta("lamp", true)
		n += 1
	if fires.is_empty() and n == 0:
		_light(Vector3(0, hh - 0.6, 0), Color(1.0, 0.72, 0.45), 1.2, 6.0, false).set_meta("lamp", true)


## Per frame while selected: camera-side cutaway of the active floor.
func update_selected(cam_pos: Vector3) -> void:
	if not selected or sel_up.is_empty():
		return
	var v := Basis(Vector3.UP, -rotation.y) * (cam_pos - position)
	v.y = 0.0
	if v.length() < 0.01:
		return
	v = v.normalized()
	var normals := {"front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0)}
	for side in sel_up:
		var hide: bool = (normals[side] as Vector3).dot(v) > 0.2
		(sel_up[side] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Screen picking by projected footprint and height.
func screen_hull(cam: Camera3D) -> PackedVector2Array:
	var pts := []
	for c in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		for y in [0.0, h]:
			var p := to_world(Vector3(c.x * (w * 0.5 + 0.3), y, c.z * (d * 0.5 + 0.3)))
			if not cam.is_position_behind(p):
				pts.append(cam.unproject_position(p))
	var peak := to_world(Vector3(0, ridge, 0))
	if not cam.is_position_behind(peak):
		pts.append(cam.unproject_position(peak))
	if pts.size() < 3:
		return PackedVector2Array()
	return Geometry2D.convex_hull(PackedVector2Array(pts))
