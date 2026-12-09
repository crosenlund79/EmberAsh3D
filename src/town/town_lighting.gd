class_name TownLighting
extends Node3D
## Operation 003 light for the town and the Underforge (after Pilot 002's
## VillageLighting).
##
## Day: low autumn sun, amber haze, saturated leaf colour; the diorama stands
## in a dim room (the dark around it is the interface's space).
## Night: genuinely dark. Ambient light drops to a few percent; the moon draws
## edges; the town reads through lamps, lit windows and the forge.
## Underforge: no sky at all. Near-black ambient with a cold violet cast; the
## furnace's restrained purple, a brazier and candles do the rest.
##
## Cost rules: only the sun casts shadows outdoors; street lamps, window spill
## and lanterns exist only in the viewed district, are shadowless and fade
## with distance; one shadowed point light exists inside the selected floor
## and one below ground. Lit windows, candles and runes are emissive material.

var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var cam_attr: CameraAttributesPractical
var room_fog_vol: FogVolume
var room_fog: FogMaterial
var night := false
var under := false
var blend := 0.0
var under_k := 0.0
var tilt_shift := true
var lamps: Array = []         # active district's street lamps (OmniLight3D, meta base)
var spill: Array = []         # active district's window spill
var selected: TownBuilding
var people: TownPeople
var _lamp_k_prev := 1.0
var _lamps_hidden := -1        # lamps + spill known hidden (by day), or -1
var heat := 1.0
var _t := 0.0

const DAY := {
	"bg": Color("#1e1a17"), "amb": Color(0.66, 0.62, 0.56), "amb_e": 0.5,
	"sun": Color(1.0, 0.85, 0.66), "sun_e": 3.0, "sun_rot": Vector3(-36, -132, 0),
	"fill": Color(0.7, 0.76, 0.9), "fill_e": 0.3,
	"fog": Color(0.74, 0.7, 0.64), "fog_d": 0.0016, "room_fog": 0.045, "exposure": 1.0, "lamp": 0.0,
	"glow": 0.45, "sat": 1.02,
}
const NIGHT := {
	"bg": Color("#040509"), "amb": Color(0.22, 0.27, 0.44), "amb_e": 0.085,
	"sun": Color(0.5, 0.6, 0.95), "sun_e": 0.38, "sun_rot": Vector3(-54, -150, 0),
	"fill": Color(0.34, 0.42, 0.7), "fill_e": 0.04,
	"fog": Color(0.28, 0.32, 0.48), "fog_d": 0.006, "room_fog": 0.06, "exposure": 1.1, "lamp": 1.0,
	"glow": 1.0, "sat": 0.9,
}
## Below ground: no sky. The diorama is read by a dim, cool light from
## above (the same convention as the cut-away surface interiors: the viewer
## looks into a cut block), a low ambient, and the purple furnace, seal and
## braziers. Operation 003 review: with ambient 0.07 and no fill the rooms
## rendered black apart from emissive details.
const UNDER := {
	"bg": Color("#030205"), "amb": Color(0.34, 0.3, 0.44), "amb_e": 0.32,
	"fill": Color(0.62, 0.56, 0.82), "fill_e": 0.42,
	"fog": Color(0.32, 0.24, 0.44), "fog_d": 0.010, "glow": 1.1, "exposure": 1.2, "sat": 0.86,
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
	env.volumetric_fog_length = 140.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.0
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
	_apply()


func set_night(v: bool) -> void:
	night = v


func set_under(v: bool) -> void:
	under = v


func snap() -> void:
	blend = 1.0 if night else 0.0
	under_k = 1.0 if under else 0.0
	_apply()


## Interior haze for the selected building's active floor (only it).
func set_selected(b: TownBuilding) -> void:
	selected = b
	_place_room_fog()


func _place_room_fog() -> void:
	var b := selected
	room_fog_vol.visible = b != null and not under
	if b == null:
		return
	var k := b.floor
	var y0: float = b.bases[k]
	var y1: float = b.bases[k + 1]
	room_fog_vol.global_position = b.to_world(Vector3(0, (y0 + y1) * 0.5, 0))
	room_fog_vol.rotation.y = b.rotation.y
	room_fog_vol.size = Vector3(b.w - 0.1, y1 - y0, TownBuildings.depth_of(b.spec, k) - 0.1)


func _process(delta: float) -> void:
	_t += delta
	var dirty := false
	var target := 1.0 if night else 0.0
	if absf(blend - target) > 0.001:
		blend = move_toward(blend, target, delta * 0.7)
		dirty = true
	var ut := 1.0 if under else 0.0
	if absf(under_k - ut) > 0.001:
		under_k = move_toward(under_k, ut, delta * 1.6)
		dirty = true
	if dirty:
		_apply()
	var lamp_k: float = smoothstep(0.25, 0.85, blend) * (1.0 - under_k)
	heat = 0.82 + 0.12 * sin(_t * 9.3) * sin(_t * 3.7) + 0.08 * sin(_t * 17.0)
	RenderingServer.global_shader_parameter_set("forge_heat", heat)
	# Operation 004: by day the lamps are off and stay hidden (created hidden),
	# so there is nothing to update; only lit lamps flicker per frame
	var lamps_on := lamp_k > 0.01
	if people and (lamps_on or _lamp_k_prev > 0.01):
		people.set_night_k(lamp_k)
	_lamp_k_prev = lamp_k
	if not lamps_on and _lamps_hidden == lamps.size() + spill.size():
		pass
	else:
		_update_lamps(lamp_k)
	if selected:
		for l in selected.lights_in:
			if not is_instance_valid(l):
				continue
			var ol := l as OmniLight3D
			var base: float = ol.get_meta("base")
			if ol.get_meta("fire", false):
				ol.light_energy = base * heat
			else:
				ol.light_energy = base * lerpf(0.45, 1.0, blend)


func _update_lamps(lamp_k: float) -> void:
	var i := 0
	_lamps_hidden = 0 if lamp_k > 0.01 else lamps.size() + spill.size()
	for l in lamps:
		if not is_instance_valid(l):
			continue
		i += 1
		var g := 0.93 + 0.07 * sin(_t * 6.3 + i * 1.7)
		(l as OmniLight3D).light_energy = float(l.get_meta("base")) * g * lamp_k
		(l as OmniLight3D).visible = lamp_k > 0.01
	for l in spill:
		if not is_instance_valid(l):
			continue
		i += 1
		(l as OmniLight3D).light_energy = float(l.get_meta("base")) * lamp_k * (0.9 + 0.1 * sin(_t * 4.1 + i))
		(l as OmniLight3D).visible = lamp_k > 0.01


func _apply() -> void:
	var k := blend
	var c := func(key: String) -> Variant:
		var a = DAY[key]
		var b = NIGHT[key]
		var v: Variant
		if a is Color:
			v = (a as Color).lerp(b, k)
		elif a is Vector3:
			v = (a as Vector3).lerp(b, k)
		else:
			v = lerpf(a, b, k)
		if UNDER.has(key):
			var u = UNDER[key]
			if u is Color:
				v = (v as Color).lerp(u, under_k)
			else:
				v = lerpf(v, u, under_k)
		return v
	env.background_color = c.call("bg")
	env.ambient_light_color = c.call("amb")
	env.ambient_light_energy = c.call("amb_e")
	env.tonemap_exposure = c.call("exposure")
	env.volumetric_fog_albedo = c.call("fog")
	env.volumetric_fog_density = c.call("fog_d")
	env.adjustment_saturation = c.call("sat")
	room_fog.density = c.call("room_fog")
	room_fog.albedo = c.call("fog")
	env.glow_intensity = c.call("glow")
	sun.light_color = c.call("sun")
	sun.light_energy = (c.call("sun_e") as float) * (1.0 - under_k)
	sun.visible = under_k < 0.999
	sun.rotation_degrees = c.call("sun_rot")
	fill.light_color = c.call("fill")
	fill.light_energy = c.call("fill_e")
	# lit windows glow at night; below ground there are no windows to see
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
