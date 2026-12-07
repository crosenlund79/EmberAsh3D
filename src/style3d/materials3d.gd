class_name Materials3D
extends RefCounted
## Direction A material library: one ShaderMaterial per material class, all
## from shaders/stylized_surface.gdshader, parameterised from Pal.MATERIALS.

const SHADER := preload("res://shaders/stylized_surface.gdshader")

static var _cache := {}

const EXTRA := {
	"glow": {"emission_mul": 7.0, "glow_source": 0, "bump": 0.0},
	"lamp": {"emission_mul": 9.0, "glow_source": 1, "bump": 0.0},
	"rune": {"emission_mul": 4.0, "glow_source": 2, "bump": 0.0},
	"glass": {"emission_mul": 0.7, "bump": 0.0},
	"skin": {"rim_amount": 0.1, "bump": 0.4},
	"hair": {"rim_amount": 0.2},
	"cloth": {"rim_amount": 0.06},
	"stone": {"bump": 1.4},
	"brick": {"bump": 1.4},
	"eye": {"bump": 0.0},
	"water": {"bump": 0.0},
}


static func get_mat(name: String) -> Material:
	if _cache.has(name):
		return _cache[name]
	var src := Pal.mat(name if Pal.MATERIALS.has(name) else ("glow" if name == "lamp" else name))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("pattern", src["pat"])
	m.set_shader_parameter("roughness_base", src["rough"])
	m.set_shader_parameter("metallic_base", src["metal"])
	for k in EXTRA.get(name, {}):
		m.set_shader_parameter(k, EXTRA[name][k])
	_cache[name] = m
	return m
