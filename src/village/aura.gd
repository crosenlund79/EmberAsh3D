class_name Aura
extends Node3D
## Pilot 002: the visible enchantment of a magical item. Three layers, each
## cheap and each with its own level of detail:
##   1. glow voxels in the item mesh itself (Equipment._ench_parts) - always,
##      even in the far overview;
##   2. a small, shadowless light that fades out with camera distance
##      (OmniLight3D distance fade) - shows at night as a coloured pool;
##   3. particles (tiny glowing voxels, mist, arcs, orbiting rune cubes),
##      drawn only within `near` metres of the camera (visibility range).
## The aura is placed in the item frame: +Y along the blade from the grip.

const PARTICLE_RANGE := 26.0
const LIGHT_RANGE := 34.0

var element := ""
var span := [0.0, 0.5, 0.05]
var light: OmniLight3D
var arcs: MeshInstance3D
var _im: ImmediateMesh
var _ring: Node3D
var _t := 0.0
var _burst := 0.0
var _next := 1.0
var _arc_t := 0.0
var _base_energy := 0.6

static var _mats := {}


static func make(el: String, sp: Array, with_light := true) -> Aura:
	var a := Aura.new()
	a.element = el
	a.span = sp
	a.name = "Aura_" + el
	a._build(with_light)
	return a


func _cube_mat(additive: bool, strength: float) -> ShaderMaterial:
	var k := "%s_%.2f" % [additive, strength]
	if _mats.has(k):
		return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/particle_add.gdshader" if additive else "res://shaders/particle_mix.gdshader")
	m.set_shader_parameter("billboard", not additive)
	m.set_shader_parameter("soft", 0.0 if additive else 1.0)
	if additive:
		m.set_shader_parameter("intensity", strength)
	else:
		m.set_shader_parameter("opacity", strength)
	_mats[k] = m
	return m


func _particles(amount: int, life: float, box: Vector3, vel: Vector3, vrand: float, grav: Vector3,
		size: Vector2, cols: Array, additive: bool, strength: float, turb := 0.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.randomness = 0.6
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = vel.normalized() if vel.length() > 0.0 else Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = vel.length() * (1.0 - vrand)
	pm.initial_velocity_max = vel.length() * (1.0 + vrand)
	pm.gravity = grav
	pm.scale_min = size.x
	pm.scale_max = size.y
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	if turb > 0.0:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = turb
		pm.turbulence_noise_scale = 1.2
	var g := Gradient.new()
	g.set_color(0, cols[0])
	for i in range(1, cols.size() - 1):
		g.add_point(float(i) / float(cols.size() - 1), cols[i])
	g.set_color(g.get_point_count() - 1, cols[cols.size() - 1])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var mesh: PrimitiveMesh
	if additive:
		mesh = BoxMesh.new()
		(mesh as BoxMesh).size = Vector3.ONE
	else:
		mesh = QuadMesh.new()
	mesh.material = _cube_mat(additive, strength)
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = PARTICLE_RANGE
	p.visibility_range_end_margin = 4.0
	p.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	p.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2))
	p.local_coords = false
	return p


func _build(with_light: bool) -> void:
	var y0: float = span[0]
	var y1: float = span[1]
	var r: float = span[2]
	var mid := Vector3(0, (y0 + y1) * 0.5, 0)
	var box := Vector3(r, (y1 - y0) * 0.5, r)
	var lc: Color = Equipment.ENCH[element]["light"]
	var p: GPUParticles3D
	match element:
		"fire":
			p = _particles(22, 1.1, box, Vector3(0, 0.35, 0), 0.5, Vector3(0, 0.5, 0), Vector2(0.012, 0.024),
				[Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.45, 0.12, 0.9), Color(0.5, 0.08, 0.02, 0.0)], true, 4.0, 0.6)
			add_child(p)
			p.position = mid
		"frost":
			p = _particles(14, 2.2, box, Vector3(0, -0.05, 0), 0.8, Vector3(0, -0.12, 0), Vector2(0.01, 0.018),
				[Color(0.85, 0.95, 1.0, 0.0), Color(0.75, 0.9, 1.0, 0.9), Color(0.6, 0.8, 1.0, 0.0)], true, 2.5, 0.2)
			add_child(p)
			p.position = mid
			var mist := _particles(6, 3.0, box * 1.2, Vector3(0, -0.04, 0), 0.5, Vector3(0, -0.06, 0), Vector2(0.12, 0.2),
				[Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.18), Color(0.8, 0.9, 1.0, 0.0)], false, 1.0, 0.1)
			add_child(mist)
			mist.position = mid
		"lightning":
			p = _particles(8, 0.35, box, Vector3(0, 0.0, 0), 1.0, Vector3.ZERO, Vector2(0.01, 0.016),
				[Color(0.9, 0.95, 1.0, 1.0), Color(0.6, 0.7, 1.0, 0.0)], true, 5.0)
			p.explosiveness = 0.8
			add_child(p)
			p.position = mid
			_im = ImmediateMesh.new()
			arcs = MeshInstance3D.new()
			arcs.mesh = _im
			var am := StandardMaterial3D.new()
			am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			am.albedo_color = Color(0.85, 0.9, 1.0)
			am.emission_enabled = true
			am.emission = Color(0.6, 0.75, 1.0)
			am.emission_energy_multiplier = 6.0
			arcs.material_override = am
			arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arcs.visibility_range_end = PARTICLE_RANGE
			add_child(arcs)
		"poison":
			p = _particles(12, 2.4, box, Vector3(0, 0.12, 0), 0.6, Vector3(0, 0.08, 0), Vector2(0.05, 0.1),
				[Color(0.45, 0.65, 0.15, 0.0), Color(0.5, 0.75, 0.2, 0.35), Color(0.3, 0.45, 0.1, 0.0)], false, 1.0, 0.9)
			add_child(p)
			p.position = mid
			var drip := _particles(5, 1.2, box * Vector3(0.5, 0.8, 0.5), Vector3(0, -0.2, 0), 0.4, Vector3(0, -1.5, 0), Vector2(0.008, 0.012),
				[Color(0.6, 0.95, 0.25, 1.0), Color(0.4, 0.7, 0.1, 0.0)], true, 3.0)
			add_child(drip)
			drip.position = mid
		"holy":
			p = _particles(16, 2.8, box * 1.3, Vector3(0, 0.12, 0), 0.5, Vector3(0, 0.05, 0), Vector2(0.008, 0.016),
				[Color(1.0, 0.95, 0.7, 0.0), Color(1.0, 0.88, 0.55, 0.9), Color(1.0, 0.8, 0.4, 0.0)], true, 3.0, 0.15)
			add_child(p)
			p.position = mid
			var halo := _particles(3, 2.0, box * 0.3, Vector3.ZERO, 0.0, Vector3.ZERO, Vector2(0.35, 0.45),
				[Color(1.0, 0.9, 0.6, 0.0), Color(1.0, 0.88, 0.55, 0.12), Color(1.0, 0.9, 0.6, 0.0)], false, 1.0)
			add_child(halo)
			halo.position = mid
		"cursed":
			p = _particles(14, 2.6, box * 1.2, Vector3(0, 0.05, 0), 0.7, Vector3(0, -0.03, 0), Vector2(0.07, 0.14),
				[Color(0.06, 0.02, 0.1, 0.0), Color(0.1, 0.03, 0.14, 0.55), Color(0.04, 0.0, 0.06, 0.0)], false, 1.0, 1.1)
			add_child(p)
			p.position = mid
			var motes := _particles(8, 2.0, box, Vector3(0, -0.08, 0), 0.5, Vector3(0, -0.05, 0), Vector2(0.008, 0.014),
				[Color(0.7, 0.3, 1.0, 0.0), Color(0.6, 0.25, 0.9, 1.0), Color(0.3, 0.05, 0.5, 0.0)], true, 3.0, 0.4)
			add_child(motes)
			motes.position = mid
		"arcane":
			p = _particles(10, 2.0, box, Vector3(0, 0.08, 0), 0.6, Vector3(0, 0.03, 0), Vector2(0.008, 0.014),
				[Color(0.6, 0.7, 1.0, 0.0), Color(0.55, 0.65, 1.0, 1.0), Color(0.7, 0.5, 1.0, 0.0)], true, 3.0, 0.3)
			add_child(p)
			p.position = mid
			# a slow ring of rune cubes orbiting the enchanted part
			_ring = Node3D.new()
			_ring.position = mid
			add_child(_ring)
			var bm := BoxMesh.new()
			bm.size = Vector3(0.018, 0.018, 0.004)
			bm.material = _cube_mat(true, 3.5)
			for i in 6:
				var c := MeshInstance3D.new()
				c.mesh = bm
				var a := TAU * i / 6.0
				c.position = Vector3(cos(a), 0.0, sin(a)) * (r + 0.07)
				c.rotation.y = -a
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				c.visibility_range_end = PARTICLE_RANGE
				_ring.add_child(c)
	if with_light:
		light = OmniLight3D.new()
		light.light_color = lc
		_base_energy = {"fire": 0.8, "frost": 0.55, "lightning": 0.35, "poison": 0.45, "holy": 0.8, "cursed": 0.6, "arcane": 0.55}[element]
		light.light_energy = _base_energy
		light.omni_range = 1.9 if element != "holy" else 2.4
		light.omni_attenuation = 1.6
		light.shadow_enabled = false
		light.light_specular = 0.3
		light.light_volumetric_fog_energy = 0.4
		light.distance_fade_enabled = true
		light.distance_fade_begin = LIGHT_RANGE
		light.distance_fade_length = 8.0
		if element == "cursed":
			light.light_negative = false
		light.position = mid
		add_child(light)
	_next = randf_range(0.4, 2.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if light:
		var f := 1.0
		match element:
			"fire":
				f = 0.8 + 0.2 * sin(_t * 11.0) * sin(_t * 4.3)
			"holy":
				f = 0.9 + 0.1 * sin(_t * 1.3)
			"cursed":
				f = 0.7 + 0.3 * absf(sin(_t * 0.7))
			"arcane":
				f = 0.85 + 0.15 * sin(_t * 2.1)
			"lightning":
				f = 0.4 + (3.5 if _burst > 0.0 else 0.0)
		light.light_energy = _base_energy * f
	if _ring:
		_ring.rotation.y += delta * 0.9
		_ring.position.y = (span[0] + span[1]) * 0.5 + 0.03 * sin(_t * 1.4)
	if arcs:
		_next -= delta
		if _burst > 0.0:
			_burst -= delta
			_arc_t -= delta
			if _arc_t <= 0.0:
				_arc_t = 0.05
				_draw_arcs()
			if _burst <= 0.0:
				_im.clear_surfaces()
		elif _next <= 0.0:
			_burst = randf_range(0.12, 0.3)
			_next = randf_range(0.7, 2.6)


func _draw_arcs() -> void:
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_LINES)
	var y0: float = span[0]
	var y1: float = span[1]
	var r: float = span[2]
	for k in 2:
		var a := Vector3(randf_range(-r, r), randf_range(y0, y1), randf_range(-r, r))
		var b := Vector3(randf_range(-r, r) * 2.5, randf_range(y0, y1), randf_range(-r, r) * 2.5)
		var prev := a
		for s in range(1, 6):
			var t := s / 5.0
			var q := a.lerp(b, t) + Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), randf_range(-0.03, 0.03)) * (1.0 - absf(t - 0.5) * 2.0 + 0.3)
			_im.surface_add_vertex(prev)
			_im.surface_add_vertex(q)
			prev = q
	_im.surface_end()
