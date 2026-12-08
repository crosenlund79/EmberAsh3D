class_name Style
extends RefCounted
## A visual direction = a strategy for turning shared recipes into geometry and
## shared effect definitions into particles. Diorama, Sim, Lighting, camera
## and UI are identical for both directions; only this object differs.

const CHAR_VOX := 1.0 / 48.0

var id := ""
var title := ""
var subtitle := ""
var _cache := {}


static func make(which: String) -> Style:
	var s := Style.new()
	s.id = which
	if which == "3d":
		s.title = "Direction A — Stylized 3D"
		s.subtitle = "Smooth bevelled geometry, procedural surface shading"
	else:
		s.title = "Direction B — Detailed Voxel"
		s.subtitle = "Voxelised recipes, baked occlusion, bevelled voxels"
	return s


func is_voxel() -> bool:
	return id == "vox"


## Mesh for a list of parts. vs = voxel size (ignored by Direction A).
func mesh(parts: Array, vs: float, key := "") -> Mesh:
	if key != "" and _cache.has(key):
		return _cache[key]
	var m: Mesh
	if is_voxel():
		m = VoxBake.mesh_now(parts, vs)   # Pilot 002: memory + disk cache
	else:
		m = Mesh3DBuilder.build(parts)
	if key != "":
		_cache[key] = m
	return m


static var _vm: ShaderMaterial


static func _vox_mat() -> ShaderMaterial:
	if _vm == null:
		_vm = ShaderMaterial.new()
		_vm.shader = load("res://shaders/voxel_surface.gdshader")
	return _vm


# --- particles: one shared definition per effect, two draw passes --------------------

func particle_draw(kind: String) -> Mesh:
	var additive := kind in ["fire", "embers", "sparks", "grind"]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/particle_add.gdshader" if additive else "res://shaders/particle_mix.gdshader")
	var m: Mesh
	if is_voxel():
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		m = b
		mat.set_shader_parameter("billboard", false)
		mat.set_shader_parameter("soft", 0.0)
		if additive:
			mat.set_shader_parameter("intensity", 2.2 if kind == "fire" else 4.0)
		else:
			mat.set_shader_parameter("opacity", 0.75)
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		m = q
		if additive:
			mat.set_shader_parameter("intensity", 1.5 if kind == "fire" else 5.0)
	(m as PrimitiveMesh).material = mat
	return m


func make_fx(kind: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	var vox := is_voxel()
	pm.particle_flag_disable_z = false
	var ramp := Gradient.new()
	match kind:
		"fire":
			p.amount = 70 if not vox else 90
			p.lifetime = 0.85
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.36, 0.02, 0.18)
			pm.direction = Vector3.UP
			pm.spread = 12.0
			pm.initial_velocity_min = 0.3
			pm.initial_velocity_max = 0.7
			pm.gravity = Vector3(0, 0.9, 0)
			pm.scale_min = 0.22 if not vox else 0.05
			pm.scale_max = 0.38 if not vox else 0.09
			ramp.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
			ramp.add_point(0.35, Color(1.0, 0.5, 0.15, 0.9))
			ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.1, 0.02, 0.0))
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 0.4
			pm.turbulence_noise_scale = 2.0
		"embers":
			p.amount = 40
			p.lifetime = 2.8
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.4, 0.05, 0.22)
			pm.direction = Vector3.UP
			pm.spread = 25.0
			pm.initial_velocity_min = 0.4
			pm.initial_velocity_max = 1.1
			pm.gravity = Vector3(0, 0.15, 0)
			pm.scale_min = 0.025 if not vox else 0.018
			pm.scale_max = 0.05 if not vox else 0.03
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 1.4
			pm.turbulence_noise_scale = 1.4
			ramp.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
			ramp.add_point(0.7, Color(1.0, 0.35, 0.08, 0.8))
			ramp.set_color(ramp.get_point_count() - 1, Color(0.4, 0.05, 0.0, 0.0))
		"smoke":
			p.amount = 26
			p.lifetime = 6.0
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.18
			pm.direction = Vector3(0.15, 1, 0.1)
			pm.spread = 10.0
			pm.initial_velocity_min = 0.35
			pm.initial_velocity_max = 0.55
			pm.gravity = Vector3(0.12, 0.05, 0.06)
			pm.scale_min = 0.5 if not vox else 0.16
			pm.scale_max = 0.7 if not vox else 0.26
			var sc := Curve.new()
			sc.add_point(Vector2(0, 0.5))
			sc.add_point(Vector2(1, 1.8))
			var ct := CurveTexture.new()
			ct.curve = sc
			pm.scale_curve = ct
			ramp.set_color(0, Color(0.42, 0.38, 0.35, 0.0))
			ramp.add_point(0.12, Color(0.42, 0.39, 0.36, 0.55))
			ramp.set_color(ramp.get_point_count() - 1, Color(0.55, 0.52, 0.5, 0.0))
		"haze":
			p.amount = 10
			p.lifetime = 4.0
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.4, 0.05, 0.2)
			pm.direction = Vector3.UP
			pm.initial_velocity_min = 0.2
			pm.initial_velocity_max = 0.3
			pm.gravity = Vector3(0, 0.05, 0)
			pm.scale_min = 0.35 if not vox else 0.12
			pm.scale_max = 0.5 if not vox else 0.18
			ramp.set_color(0, Color(0.35, 0.32, 0.3, 0.0))
			ramp.add_point(0.3, Color(0.35, 0.32, 0.3, 0.3))
			ramp.set_color(ramp.get_point_count() - 1, Color(0.4, 0.38, 0.36, 0.0))
		"sparks":
			p.amount = 46
			p.lifetime = 0.75
			p.one_shot = true
			p.explosiveness = 0.95
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.03
			pm.direction = Vector3(0, 1, 0.3)
			pm.spread = 75.0
			pm.initial_velocity_min = 1.6
			pm.initial_velocity_max = 3.6
			pm.gravity = Vector3(0, -7.0, 0)
			pm.scale_min = 0.02 if not vox else 0.016
			pm.scale_max = 0.04 if not vox else 0.026
			ramp.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
			ramp.add_point(0.5, Color(1.0, 0.6, 0.2, 1.0))
			ramp.set_color(ramp.get_point_count() - 1, Color(0.8, 0.2, 0.02, 0.0))
		"grind":
			p.amount = 50
			p.lifetime = 0.5
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
			pm.direction = Vector3(-0.2, 0.25, 1.0)
			pm.spread = 18.0
			pm.initial_velocity_min = 1.8
			pm.initial_velocity_max = 3.0
			pm.gravity = Vector3(0, -6.0, 0)
			pm.scale_min = 0.015 if not vox else 0.014
			pm.scale_max = 0.03 if not vox else 0.022
			ramp.set_color(0, Color(1.0, 0.95, 0.75, 1.0))
			ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.45, 0.1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	p.draw_pass_1 = particle_draw(kind)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 8, 6))
	return p
