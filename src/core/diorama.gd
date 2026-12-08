class_name Diorama
extends Node3D
## Builds the whole workshop for one visual direction from the shared data:
## layout -> props, cast -> rigs + body/equipment layers, FX points -> particles.
## Both directions are instances of this same class with a different Style, so
## they are guaranteed to show the same scene. Building is incremental (await)
## so a loading screen can report progress.

signal progress(frac: float, what: String)

var style: Style
var sim: Sim
var walls := {}        # name -> {"upper": Node3D}
var rigs := {}         # actor id -> Rig
var spinners := []
var overhead := []     # roof beams: hidden from high camera angles
var grind_fx: GPUParticles3D
var spark_pool := []
var spark_i := 0
var built := false
var cut_dir := Vector3.ZERO
var stats := {"parts": 0, "build_ms": 0}
## Pilot 002: the workshop inside a village building. The village supplies the
## walls, floor slab and roof; interior props and effects go under
## `interior` (shown only while the smithy is selected), street props and the
## chimney smoke under `exterior` (always shown).
var village_mode := false
var smoke_y := 5.0
var interior: Node3D = self
var exterior: Node3D = self
const VILLAGE_SKIP := ["base_slab", "cobbles", "grass_tufts", "wall"]


func setup(s: Style, simulation: Sim) -> void:
	style = s
	sim = simulation
	name = "Diorama_" + s.id


func build() -> void:
	var t0 := Time.get_ticks_msec()
	var layout := DemoData.layout()
	if village_mode:
		interior = Node3D.new()
		interior.name = "Interior"
		add_child(interior)
		exterior = Node3D.new()
		exterior.name = "Exterior"
		add_child(exterior)
		layout = layout.filter(func(e): return not (e["type"] in VILLAGE_SKIP))
	var total := layout.size() + sim.actors.size() + 1
	var done := 0
	var slice := Time.get_ticks_msec()
	for e in layout:
		_build_prop(e)
		done += 1
		if Time.get_ticks_msec() - slice > 40:
			progress.emit(float(done) / total, e["type"])
			await get_tree().process_frame
			slice = Time.get_ticks_msec()
	for a in sim.actors:
		_build_actor(a)
		done += 1
		if Time.get_ticks_msec() - slice > 40:
			progress.emit(float(done) / total, a.data["name"])
			await get_tree().process_frame
			slice = Time.get_ticks_msec()
	_build_fx()
	if not village_mode:
		_build_roof_shadow()
	sim.loadout_changed.connect(_on_loadout)
	sim.strike.connect(_on_strike)
	built = true
	stats["build_ms"] = Time.get_ticks_msec() - t0
	progress.emit(1.0, "done")


func _key(e: Dictionary, extra := "") -> String:
	return "%s|%s|%s" % [e["type"], str(e.get("params", {})), extra]


func _build_prop(e: Dictionary) -> void:
	var type: String = e["type"]
	var params: Dictionary = e.get("params", {}).duplicate()
	var vs := Props.vox_size(type)
	var root := Node3D.new()
	root.name = type
	root.position = e["pos"]
	root.rotation.y = deg_to_rad(e.get("rot", 0.0))
	var outside: bool = (e["pos"] as Vector3).z > 4.3 or type == "shop_sign"
	(exterior if outside else interior).add_child(root)
	if e.has("wall"):
		for section in ["lower", "upper"]:
			params["section"] = section
			var parts := Props.build(type, params)
			stats["parts"] += parts.size()
			var mi := MeshInstance3D.new()
			mi.mesh = style.mesh(parts, vs, _key({"type": type, "params": params}))
			mi.name = section
			root.add_child(mi)
		walls[e["wall"]] = {"upper": root.get_node("upper"), "normal": Basis(Vector3.UP, root.rotation.y) * Vector3(0, 0, -1)}
		return
	var parts := Props.build(type, params)
	stats["parts"] += parts.size()
	var mi := MeshInstance3D.new()
	mi.mesh = style.mesh(parts, vs, _key(e))
	root.add_child(mi)
	if e.has("spin"):
		spinners.append(mi)
	if type == "beams":
		overhead.append(mi)


func _build_roof_shadow() -> void:
	# an invisible roof: the sun reaches the interior only through windows and
	# the door, which is what makes the shafts of light
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(11.0, 0.1, 9.0)
	mi.mesh = b
	mi.position = Vector3(0, 3.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


# --- characters ----------------------------------------------------------------------

func _dims_key(d: Dictionary) -> String:
	return "%s_%.3f_%.3f_%.3f" % [d["build"], d["sh"], d["g"], d["torso"]]


func _build_actor(a) -> void:
	var rig := Rig.new()
	rig.name = a.id
	add_child(rig)
	rig.setup(a.dims)
	var body := Body.parts(a.data["look"], a.dims)
	var meshes := {}
	for bone in body:
		if body[bone].is_empty():
			continue
		meshes[bone] = style.mesh(body[bone], Style.CHAR_VOX, "body|%s|%s" % [a.id, bone])
	rig.set_layer("body", meshes)
	rigs[a.id] = rig
	_dress(a)
	_place(a, rig)


func _dress(a) -> void:
	var rig: Rig = rigs[a.id]
	for slot in DemoData.SLOTS:
		var item: String = a.loadout.get(slot, "")
		var meshes := {}
		if item != "":
			var parts := Equipment.wear_parts(item, a.dims, a.data["look"])
			for bone in parts:
				var key := "eq|%s|%s|%s|%s" % [item, bone, _dims_key(a.dims), str(a.data["look"].get("cloak")) + str(a.data["look"].get("shirt"))]
				meshes[bone] = style.mesh(parts[bone], Style.CHAR_VOX, key)
		rig.set_layer(slot, meshes)
		rig.set_meta("slot_" + slot, item)


func _on_loadout(id: String) -> void:
	var a = sim.get_actor(id)
	if a == null or not rigs.has(id):
		return
	var rig: Rig = rigs[id]
	for slot in DemoData.SLOTS:
		var want: String = a.loadout.get(slot, "")
		if rig.get_meta("slot_" + slot, "") != want:
			var meshes := {}
			if want != "":
				var parts := Equipment.wear_parts(want, a.dims, a.data["look"])
				for bone in parts:
					var key := "eq|%s|%s|%s|%s" % [want, bone, _dims_key(a.dims), str(a.data["look"].get("cloak")) + str(a.data["look"].get("shirt"))]
					meshes[bone] = style.mesh(parts[bone], Style.CHAR_VOX, key)
			rig.set_layer(slot, meshes)
			rig.set_meta("slot_" + slot, want)


func _place(a, rig: Rig) -> void:
	rig.position = a.pos
	rig.rotation.y = a.yaw
	rig.apply_pose(a.pose)


# --- effects -------------------------------------------------------------------------

func _build_fx() -> void:
	var fire := style.make_fx("fire")
	fire.position = DemoData.FX["forge_fire"]
	interior.add_child(fire)
	var emb := style.make_fx("embers")
	emb.position = DemoData.FX["forge_fire"] + Vector3(0, 0.05, 0)
	interior.add_child(emb)
	var haze := style.make_fx("haze")
	haze.position = DemoData.FX["forge_fire"] + Vector3(0, 0.3, 0)
	interior.add_child(haze)
	var smoke := style.make_fx("smoke")
	smoke.position = DemoData.FX["chimney"]
	smoke.position.y = smoke_y
	exterior.add_child(smoke)
	grind_fx = style.make_fx("grind")
	grind_fx.position = DemoData.FX["grind"]
	interior.add_child(grind_fx)
	for i in 3:
		var s := style.make_fx("sparks")
		s.emitting = false
		interior.add_child(s)
		spark_pool.append(s)


func _on_strike(pos: Vector3, _power: float) -> void:
	if not visible or not interior.visible or spark_pool.is_empty():
		return
	var s: GPUParticles3D = spark_pool[spark_i % spark_pool.size()]
	spark_i += 1
	s.position = pos
	s.restart()
	s.emitting = true


func _process(delta: float) -> void:
	if not built or not visible:
		return
	for a in sim.actors:
		if rigs.has(a.id):
			_place(a, rigs[a.id])
	var tobin = sim.get_actor("tobin")
	var grinding: bool = tobin != null and tobin.state == "grind"
	if grind_fx:
		grind_fx.emitting = grinding
	for mi in spinners:
		if grinding:
			(mi as Node3D).rotate_x(-delta * 7.0)


## Hide the upper part of walls between the camera and the room (they still
## cast shadows so lighting is identical from every angle).
func update_cutaway(cam_pos: Vector3, focus: Vector3) -> void:
	var v := cam_pos - focus
	# the camera looks down over the roof beams: show only their shadows
	for mi in overhead:
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if cam_pos.y > 3.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	v.y = 0
	if v.length() < 0.01:
		return
	v = v.normalized()
	for w in walls:
		var info: Dictionary = walls[w]
		var mi: MeshInstance3D = info["upper"]
		var n: Vector3 = info["normal"]
		var hide := n.dot(v) > 0.2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func count_triangles() -> int:
	var n := 0
	var stack: Array = [self]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
			var m: Mesh = (nd as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				if arr[Mesh.ARRAY_INDEX] != null:
					n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		stack.append_array(nd.get_children())
	return n
