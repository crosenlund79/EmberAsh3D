class_name VillageLighting
extends Node3D
## Pilot 002 light for the village diorama.
##
## Day: low warm sun, soft haze, the block standing in a dim "display room"
## (the dark deadspace around it is where the interface lives).
## Night: genuinely dark, not day-with-a-blue-tint. Ambient light drops to a
## few percent, the moon only draws edges and silhouettes, and the village is
## read through isolated pools of warm light: windows, lamp posts, the forge,
## the watchman's lantern, and the cold colours of enchanted items.
##
## Cost rules: only the sun casts shadows outdoors; street lamps, window spill,
## lanterns and auras are shadowless and fade out with distance; shadowed
## point lights exist only inside the selected building; the interior haze
## (FogVolume) exists only for the selected building.

var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var cam_attr: CameraAttributesPractical
var room_fog_vol: FogVolume
var room_fog: FogMaterial
var night := false
var blend := 0.0
var tilt_shift := true
var village: Village
var people: PeopleView
var selected: Building
var _t := 0.0

const DAY := {
	"bg": Color("#211d1a"), "amb": Color(0.66, 0.6, 0.52), "amb_e": 0.5,
	"sun": Color(1.0, 0.86, 0.68), "sun_e": 3.1, "sun_rot": Vector3(-38, -128, 0),
	"fill": Color(0.72, 0.78, 0.9), "fill_e": 0.32,
	"fog": Color(0.78, 0.7, 0.6), "fog_d": 0.0035, "room_fog": 0.045, "exposure": 1.0, "lamp": 0.0, "lights": 0.0,
	"glow": 0.45,
}
const NIGHT := {
	"bg": Color("#050609"), "amb": Color(0.24, 0.29, 0.46), "amb_e": 0.1,
	"sun": Color(0.52, 0.62, 0.95), "sun_e": 0.42, "sun_rot": Vector3(-52, -150, 0),
	"fill": Color(0.36, 0.44, 0.7), "fill_e": 0.05,
	"fog": Color(0.3, 0.34, 0.5), "fog_d": 0.006, "room_fog": 0.06, "exposure": 1.1, "lamp": 1.0, "lights": 1.0,
	"glow": 1.0,
}


func _ready() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_detail = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.95
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.volumetric_fog_enabled = true
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 0.94
	world_env.environment = env
	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_amount = 0.05
	world_env.camera_attributes = cam_attr
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.light_volumetric_fog_energy = 1.6
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-70, 40, 0)
	fill.light_specular = 0.1
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
	room_fog_vol = FogVolume.new()
	room_fog_vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	room_fog = FogMaterial.new()
	room_fog.edge_fade = 0.4
	room_fog_vol.material = room_fog
	room_fog_vol.visible = false
	add_child(room_fog_vol)
	_apply(0.0)


func set_night(v: bool) -> void:
	night = v


func snap() -> void:
	blend = 1.0 if night else 0.0
	_apply(blend)


## Interior haze follows the selected building (and only exists for it).
func set_selected(b: Building) -> void:
	selected = b
	room_fog_vol.visible = b != null
	if b:
		room_fog_vol.global_position = b.to_world(Vector3(0, b.h * 0.5, 0))
		room_fog_vol.rotation.y = b.rotation.y
		room_fog_vol.size = Vector3(b.w - 0.1, b.h, b.d - 0.1)


func _process(delta: float) -> void:
	_t += delta
	var target := 1.0 if night else 0.0
	if absf(blend - target) > 0.001:
		blend = move_toward(blend, target, delta * 0.7)
		_apply(blend)
	var lamp_k: float = smoothstep(0.25, 0.85, blend)
	var f := 0.82 + 0.12 * sin(_t * 9.3) * sin(_t * 3.7) + 0.08 * sin(_t * 17.0)
	RenderingServer.global_shader_parameter_set("forge_heat", f)
	if village == null:
		return
	var i := 0
	for l in village.lamp_lights:
		i += 1
		var g := 0.93 + 0.07 * sin(_t * 6.3 + i * 1.7)
		(l as OmniLight3D).light_energy = float(l.get_meta("base")) * g * lamp_k
		(l as OmniLight3D).visible = lamp_k > 0.01
	for b in village.all_buildings:
		for l in (b as Building).spill:
			i += 1
			(l as OmniLight3D).light_energy = float(l.get_meta("base")) * lamp_k * (0.9 + 0.1 * sin(_t * 4.1 + i))
			(l as OmniLight3D).visible = lamp_k > 0.01
	if selected:
		for l in selected.lights_in:
			var ol := l as OmniLight3D
			var base: float = ol.get_meta("base")
			if ol.get_meta("fire", false):
				ol.light_energy = base * f
			else:
				ol.light_energy = base * lerpf(0.45, 1.0, blend)
	if people:
		people.set_night_k(lamp_k)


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
	env.glow_intensity = c.call("glow")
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
	cam_attr.dof_blur_far_distance = dist * 1.2
	cam_attr.dof_blur_far_transition = dist * 0.9
	cam_attr.dof_blur_near_distance = maxf(0.5, dist * 0.5)
	cam_attr.dof_blur_near_transition = dist * 0.3
	sun.directional_shadow_max_distance = clampf(dist * 1.8 + 10.0, 30.0, 110.0)
