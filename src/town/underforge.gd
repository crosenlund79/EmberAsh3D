class_name Underforge
extends Node3D
## Operation 003: the Underforge diorama. A separate scene branch, shown only
## while the view is below ground. Operation 004: its nodes exist only then -
## build() raises it when the view goes below (its meshes come from VoxBake's
## caches after the first visit) and unload() frees it on the way up, so
## while hidden it costs nothing. The surface district is unloaded while it
## is shown.
##
## Lights: the furnace is the one shadowed light (purple); a brazier and the
## seal add small shadowless purple; two candle groups add small warm points.
## Everything else glows by emissive material only. The rooms themselves are
## read by TownLighting's dim, cool fill from above and a low ambient (the
## UNDER preset): without them only the emissive details showed (Operation 003
## review).

signal progress(frac: float, what: String)

const VS_ROCK := 0.25

var built := false
var lights: Array = []          # {light, base, kind}
var fx: Array = []
var prop_nodes: Array = []
var stats := {"tris": 0, "build_ms": 0}


func _ready() -> void:
	visible = false
	name = "Underforge"


static func _c(c: Color) -> int:
	return (int(clampf(c.r, 0, 1) * 255.0) << 16) | (int(clampf(c.g, 0, 1) * 255.0) << 8) | int(clampf(c.b, 0, 1) * 255.0)


static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The rock mass, cut at CUT, with the rooms, the stair trench and the passage
## carved out. Thread-safe.
static func rock_gen() -> VoxelGrid:
	var B := UnderforgeData.BOUNDS
	var y_bot := UnderforgeData.UY - 2.5
	var nx := int(B.size.x / VS_ROCK)
	var nz := int(B.size.y / VS_ROCK)
	var ny := int((UnderforgeData.CUT - y_bot) / VS_ROCK)
	var g := VoxelGrid.new(Vector3i(nx, ny, nz), VS_ROCK, Vector3(B.position.x, y_bot, B.position.y))
	var rock := Color("#3e3a36")
	var rock2 := Color("#4a443e")
	var vein := Color("#2e2a28")
	var flag := Color("#4e4a44")
	var flag2 := Color("#5a554e")
	var earth := Color("#3a2e24")
	var floor_i := int((UnderforgeData.UY - y_bot) / VS_ROCK)   # first air layer index in rooms
	var pts: Array = UnderforgeData.PASSAGE
	for z in nz:
		for x in nx:
			var wx := B.position.x + (x + 0.5) * VS_ROCK
			var wz := B.position.y + (z + 0.5) * VS_ROCK
			var p := Vector2(wx, wz)
			var room := ""
			for r in UnderforgeData.ROOMS:
				if (r["rect"] as Rect2).has_point(p):
					room = r["id"]
			for dr in UnderforgeData.DOORS:
				if (dr as Rect2).has_point(p):
					room = "door"
			var stair := absf(wz - UnderforgeData.STAIR_Z) < UnderforgeData.STAIR_W * 0.5 + 0.4 and wx > UnderforgeData.STAIR_X0 - 0.4 and wx < UnderforgeData.stair_x1() + 1.4
			# passage: floor height of the nearest segment
			var pas_y := 99.0
			for i in pts.size() - 1:
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var d := _seg_d(p, Vector2(a.x, a.z), Vector2(b.x, b.z))
				if d < UnderforgeData.PASSAGE_R + 0.5:
					var ab := Vector2(b.x - a.x, b.z - a.z)
					var t := clampf((p - Vector2(a.x, a.z)).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
					pas_y = minf(pas_y, lerpf(a.y, b.y, t) - 0.3)
			for y in ny:
				var wy := y_bot + (y + 0.5) * VS_ROCK
				var air := false
				if room != "" and y >= floor_i:
					air = true
				if stair and y >= floor_i:
					air = true
				if pas_y < 98.0 and wy > pas_y:
					air = true
				if air:
					continue
				var c := rock.lerp(rock2, Voxelizer.hash3(x / 2, y, z / 2))
				if Voxelizer.hash3(x + y * 3, y, z - y * 2) < 0.07:
					c = vein
				if y == ny - 1:
					c = c.lightened(0.08)    # the section face reads as cut
				if y == floor_i - 1 and room != "":
					if room == "dig":
						c = earth.lerp(rock, Voxelizer.hash3(x, 1, z) * 0.5)
					else:
						var fx := x / 3
						var fz := (z + (fx % 2) * 1) / 3
						c = flag.lerp(flag2, Voxelizer.hash3(fx, 7, fz)).darkened(0.25 if (x % 3 == 0 or z % 3 == 0) else 0.0)
				var i := g.idx(x + 1, y + 1, z + 1)
				g.mat[i] = 1
				g.col[i] = _c(c)
	return g


func jobs() -> Array:
	return _jobs()[0]


func _jobs() -> Array:
	var jobs := []
	var jr := {"gen": Underforge.rock_gen, "key": "underforge_rock_%s" % str([UnderforgeData.ROOMS, UnderforgeData.DOORS, UnderforgeData.PASSAGE, UnderforgeData.CUT]).md5_text()}
	jobs.append(jr)
	P._seed = 7_000_000
	var jw := VoxBake.job(UnderforgeProps.room_walls({}), UnderforgeProps.vox_size("room_walls"), "uf_walls")
	jobs.append(jw)
	var L := UnderforgeData.props()
	var pj := []
	for e in L:
		var t: String = e["type"]
		var j := VoxBake.job(UnderforgeProps.build(t, e.get("params", {})), UnderforgeProps.vox_size(t), "uf_" + t)
		j["e"] = e
		pj.append(j)
	jobs.append_array(pj)
	return [jobs, jr, jw, pj]


## ticket: optional VoxBake ticket (progress, cancellation).
func build(tree: SceneTree, ticket = null) -> void:
	if built:
		return
	var t0 := Time.get_ticks_msec()
	progress.emit(0.0, "the rock")
	var J := _jobs()
	var jobs: Array = J[0]
	var jr: Dictionary = J[1]
	var jw: Dictionary = J[2]
	var pj: Array = J[3]
	var t := {} if ticket == null else (ticket as Dictionary)
	await VoxBake.build(jobs, tree, func(): progress.emit(0.5, "the Underforge"), t)
	if t.get("cancelled", false):
		return
	var rm := MeshInstance3D.new()
	rm.mesh = jr["mesh"]
	rm.name = "Rock"
	add_child(rm)
	var wm := MeshInstance3D.new()
	wm.mesh = jw["mesh"]
	add_child(wm)
	stats["tris"] = VoxBake.tris(rm.mesh) + VoxBake.tris(wm.mesh)
	for j in pj:
		var e: Dictionary = j["e"]
		var mi := MeshInstance3D.new()
		mi.mesh = j["mesh"]
		mi.position = e["pos"]
		mi.rotation.y = deg_to_rad(e.get("rot", 0.0))
		add_child(mi)
		prop_nodes.append({"e": e, "node": mi})
		stats["tris"] += VoxBake.tris(mi.mesh)
	_lights()
	_outline()
	built = true
	stats["build_ms"] = Time.get_ticks_msec() - t0
	progress.emit(1.0, "done")


## Free every node (the view has gone back up). Meshes stay cached.
func unload() -> void:
	for c in get_children():
		c.queue_free()
	lights.clear()
	fx.clear()
	prop_nodes.clear()
	built = false
	visible = false


func _add_light(pos: Vector3, col: Color, energy: float, rng: float, shadow: bool, kind: String) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.shadow_bias = 0.05
	l.shadow_blur = 1.6
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.light_volumetric_fog_energy = 1.2
	add_child(l)
	lights.append({"light": l, "base": energy, "kind": kind})
	return l


func _lights() -> void:
	var f := UnderforgeData.forge_xz()
	_add_light(f + Vector3(0, 1.3, 1.8), Color(0.62, 0.36, 1.0), 7.0, 13.0, true, "furnace")
	_add_light(Vector3(5.6, UnderforgeData.UY + 1.2, 44.5), Color(0.55, 0.3, 0.9), 1.3, 5.0, false, "brazier")
	_add_light(UnderforgeData.seal_xz() + Vector3(-0.8, 1.0, 0), Color(0.62, 0.4, 1.0), 0.9, 3.5, false, "seal")
	_add_light(Vector3(-16.2, UnderforgeData.UY + 0.6, 48.4), Color(1.0, 0.62, 0.3), 1.2, 4.5, false, "candle")
	_add_light(Vector3(-12.9, UnderforgeData.UY + 1.3, 46.2), Color(1.0, 0.62, 0.3), 0.8, 3.5, false, "candle")
	_add_light(Vector3(-16.2, UnderforgeData.UY + 0.4, 44.4), Color(0.5, 0.3, 0.85), 0.6, 4.0, false, "ring")
	var em := Style.make("vox").make_fx("embers")
	em.position = f + Vector3(0, 1.4, 0)
	add_child(em)
	fx.append(em)


## A faint outline at street level: the smithy's walls and the pond, so the
## relationship between the two dioramas reads at a glance.
func _outline() -> void:
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.62, 0.36, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var hw := 4.5 + TownBuildings.T
	var hd := 3.5 + TownBuildings.T
	var cs := [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(hw, 0, hd), Vector3(-hw, 0, hd)]
	for i in 4:
		im.surface_add_vertex(UnderforgeData.smithy_to_world(cs[i]))
		im.surface_add_vertex(UnderforgeData.smithy_to_world(cs[(i + 1) % 4]))
	var f := UnderforgeData.forge_xz()
	for k in 2:
		im.surface_add_vertex(Vector3(f.x, UnderforgeData.CUT, f.z))
		im.surface_add_vertex(Vector3(f.x, 0.0, f.z))
	var pc: Vector2 = TownData.POND["c"]
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		im.surface_add_vertex(Vector3(pc.x + cos(a) * TownData.POND["rx"], 0, pc.y + sin(a) * TownData.POND["rz"]))
		im.surface_add_vertex(Vector3(pc.x + cos(b) * TownData.POND["rx"], 0, pc.y + sin(b) * TownData.POND["rz"]))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "SurfaceOutline"
	add_child(mi)


func update(t: float, heat: float) -> void:
	if not visible:
		return
	for L in lights:
		var l: OmniLight3D = L["light"]
		var base: float = L["base"]
		match L["kind"]:
			"furnace":
				l.light_energy = base * (0.75 + 0.25 * heat)
			"candle":
				l.light_energy = base * (0.9 + 0.1 * sin(t * 11.0 + l.position.x))
			"seal", "ring":
				l.light_energy = base * (0.8 + 0.2 * sin(t * 0.8))


func prop_at_screen(cam: Camera3D, at: Vector2) -> Dictionary:
	var best := {}
	var best_d := 50.0
	for pn in prop_nodes:
		var e: Dictionary = pn["e"]
		if not e.has("name"):
			continue
		var p: Vector3 = (e["pos"] as Vector3) + Vector3(0, 1.0, 0)
		if e["type"] == "passage":
			p = (UnderforgeData.PASSAGE[2] as Vector3) + Vector3(0, 1, 0)
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(at)
		if d < best_d:
			best_d = d
			best = e
	return best
