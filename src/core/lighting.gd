class_name Lighting
extends Node3D
## Shared lighting for both directions: one environment, one sun/moon, the
## same point lights in the same places, the same flicker. Switching style never
## changes the light, so the two directions are compared under equal conditions.
## Warm, atmospheric day (shafts of sun through the windows, volumetric haze)
## and a Gothic-noir night (forge, lanterns and moonlight).

var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var lights := {}
var flash: OmniLight3D
var night := false
var blend := 0.0          # 0 day .. 1 night (animated)
var tilt_shift := true
var cam_attr: CameraAttributesPractical
var _flash_e := 0.0
var room_fog: FogMaterial
var _t := 0.0

const DAY := {
	"bg": Color("#2e2620"), "amb": Color(0.62, 0.55, 0.46), "amb_e": 0.42,
	"sun": Color(1.0, 0.86, 0.66), "sun_e": 3.4, "sun_rot": Vector3(-34, -118, 0),
	"fill": Color(0.75, 0.8, 0.9), "fill_e": 0.35,
	"fog": Color(0.8, 0.72, 0.62), "fog_d": 0.0015, "room_fog": 0.05, "exposure": 1.0, "lamp": 0.25, "lights": 0.55,
}
const NIGHT := {
	"bg": Color("#0c0d14"), "amb": Color(0.22, 0.27, 0.42), "amb_e": 0.32,
	"sun": Color(0.55, 0.66, 1.0), "sun_e": 0.55, "sun_rot": Vector3(-40, -140, 0),
	"fill": Color(0.4, 0.48, 0.72), "fill_e": 0.12,
	"fog": Color(0.45, 0.5, 0.7), "fog_d": 0.004, "room_fog": 0.06, "exposure": 1.15, "lamp": 1.0, "lights": 1.0,
}


func _ready() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.9
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.95
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.volumetric_fog_enabled = true
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.06
	world_env.environment = env
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_amount = 0.06
	world_env.camera_attributes = cam_attr
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.2
	sun.light_volumetric_fog_energy = 2.4
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-75, 30, 0)
	fill.light_specular = 0.1
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)

	for k in DemoData.LIGHTS:
		var d: Dictionary = DemoData.LIGHTS[k]
		var l := OmniLight3D.new()
		l.position = d["pos"]
		l.light_color = d["col"]
		l.light_energy = d["energy"]
		l.omni_range = d["range"]
		l.omni_attenuation = 1.3
		l.shadow_enabled = k != "street"
		l.shadow_bias = 0.05
		l.shadow_blur = 1.5
		l.light_volumetric_fog_energy = 1.2 if k == "forge" else 0.8
		add_child(l)
		lights[k] = l
	# haze only inside the workshop: light shafts without washing out the view
	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fv.size = Vector3(9.9, 3.5, 7.9)
	fv.position = Vector3(0, 1.75, 0)
	room_fog = FogMaterial.new()
	room_fog.edge_fade = 0.4
	fv.material = room_fog
	add_child(fv)
	flash = OmniLight3D.new()
	flash.position = DemoData.FX["anvil"] + Vector3(0, 0.2, 0)
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.omni_range = 4.0
	flash.light_energy = 0.0
	add_child(flash)
	_apply(0.0)


func set_night(v: bool) -> void:
	night = v


func snap() -> void:
	blend = 1.0 if night else 0.0
	_apply(blend)


func strike_flash(power := 1.0) -> void:
	_flash_e = 3.0 * power


func _process(delta: float) -> void:
	_t += delta
	var target := 1.0 if night else 0.0
	if absf(blend - target) > 0.001:
		blend = move_toward(blend, target, delta * 0.8)
		_apply(blend)
	# fire flicker: forge and lanterns breathe; global shader params drive the
	# emissive coals, flames and lamp glass of both directions identically
	var f := 0.82 + 0.12 * sin(_t * 9.3) * sin(_t * 3.7) + 0.08 * sin(_t * 17.0)
	var lamp_k: float = lerpf(DAY["lights"], NIGHT["lights"], blend)
	(lights["forge"] as OmniLight3D).light_energy = DemoData.LIGHTS["forge"]["energy"] * f
	for k in ["lantern_a", "lantern_b", "street"]:
		var g := 0.92 + 0.08 * sin(_t * 7.1 + k.length())
		(lights[k] as OmniLight3D).light_energy = DemoData.LIGHTS[k]["energy"] * g * lamp_k * (0.0 if k == "street" and blend < 0.3 else 1.0)
	RenderingServer.global_shader_parameter_set("forge_heat", f)
	_flash_e = maxf(0.0, _flash_e - delta * 14.0)
	flash.light_energy = _flash_e


func _apply(k: float) -> void:
	var c := func(key: String) -> Variant:
		var a = DAY[key]
		var b = NIGHT[key]
		if a is Color:
			return (a as Color).lerp(b, k)
		if a is Vector3:
			return (a as Vector3).lerp(b, k)
		return lerpf(a, b, k)
	env.background_color = c.call("bg")
	env.ambient_light_color = c.call("amb")
	env.ambient_light_energy = c.call("amb_e")
	env.tonemap_exposure = c.call("exposure")
	env.volumetric_fog_albedo = c.call("fog")
	env.volumetric_fog_density = c.call("fog_d")
	room_fog.density = c.call("room_fog")
	room_fog.albedo = c.call("fog")
	env.glow_intensity = lerpf(0.5, 0.9, k)
	sun.light_color = c.call("sun")
	sun.light_energy = c.call("sun_e")
	sun.rotation_degrees = c.call("sun_rot")
	fill.light_color = c.call("fill")
	fill.light_energy = c.call("fill_e")
	RenderingServer.global_shader_parameter_set("lamp_glow", c.call("lamp"))


## Tilt-shift depth of field keyed to the camera distance (miniature look).
func update_dof(dist: float) -> void:
	cam_attr.dof_blur_far_enabled = tilt_shift
	cam_attr.dof_blur_near_enabled = tilt_shift
	cam_attr.dof_blur_far_distance = dist * 1.18
	cam_attr.dof_blur_far_transition = dist * 0.9
	cam_attr.dof_blur_near_distance = maxf(0.5, dist * 0.55)
	cam_attr.dof_blur_near_transition = dist * 0.35
