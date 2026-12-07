// Ember & Ash - Direction A (stylized 3D) procedural surface.
// One shader for every material class: the pattern (wood grain, stone, cloth
// weave, brushed metal, leather, skin, hair, glow, plaster, earth, glass) is
// computed from CUSTOM0 = part-local grain coordinate (xyz) + part seed (w), so
// props need no UVs or texture sets. Vertex colour (sRGB) is the part tint.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform int pattern = 0;
uniform float roughness_base = 0.8;
uniform float metallic_base = 0.0;
uniform float bump = 1.0;
uniform float variation = 1.0;
uniform float rim_amount = 0.0;
uniform float emission_mul = 0.0;
// 0: forge glow (forge_heat), 1: lamp glow (lamp_glow, bright at night), 2: steady
uniform int glow_source = 0;

global uniform float lamp_glow;
global uniform float forge_heat;

varying vec4 v_g;
varying vec3 v_obj;
varying vec3 v_world;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	v_g = CUSTOM0;
	v_obj = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = to_linear(COLOR.rgb);
	vec3 g = v_g.xyz;
	float seed = v_g.w;
	vec3 sp = g + vec3(seed * 3.7, seed * 1.3, seed * 2.1);
	float h = 0.0;          // height for bump
	float rough = roughness_base;
	float metal = metallic_base;
	vec3 col = base;
	vec3 emit = vec3(0.0);
	// per-part tone variation: every plank, stone and strap differs a little
	float part_var = (fract(sin(seed * 12.9898) * 43758.5453) - 0.5) * 0.16 * variation;

	if (pattern == 1) { // wood: long grain along x, rings, occasional knots
		float grain = fbm(vec3(sp.x * 1.6, sp.y * 38.0, sp.z * 38.0));
		float fine = vnoise(vec3(sp.x * 4.0, sp.y * 160.0, sp.z * 160.0));
		float rings = sin((sp.y * 52.0 + sp.z * 31.0) + grain * 9.0) * 0.5 + 0.5;
		float knot = smoothstep(0.78, 0.92, vnoise(sp * vec3(3.0, 9.0, 9.0)));
		float t = 0.78 + 0.22 * grain + 0.1 * rings - 0.06 * fine - 0.22 * knot;
		col = base * t * (1.0 + part_var);
		h = rings * 0.35 + fine * 0.4 - knot * 0.6;
		rough = roughness_base - 0.08 * rings;
	} else if (pattern == 2) { // stone / brick / coal
		float n1 = fbm(sp * 9.0);
		float n2 = fbm(sp * 34.0);
		float pits = smoothstep(0.62, 0.75, vnoise(sp * 60.0));
		col = base * (0.78 + 0.32 * n1 + 0.1 * n2 - 0.18 * pits) * (1.0 + part_var * 1.4);
		h = n1 * 0.7 + n2 * 0.5 - pits * 0.6;
	} else if (pattern == 3) { // cloth: weave + soft blotches
		vec2 w = vec2(sp.x + sp.z, sp.y) * 300.0;
		float weave = sin(w.x) * sin(w.y);
		float fade = 1.0 - clamp(fwidth(w.x) * 0.25, 0.0, 1.0);
		float blot = fbm(sp * 6.0);
		col = base * (0.86 + 0.2 * blot + 0.03 * weave * fade) * (1.0 + part_var);
		h = weave * fade * 0.06 + blot * 0.4;
	} else if (pattern == 4) { // metal: brushed, hammer dents, darkened recesses
		float brush = vnoise(vec3(sp.x * 3.0, sp.y * 220.0, sp.z * 220.0));
		float dents = fbm(sp * 22.0);
		col = base * (0.86 + 0.14 * brush + 0.12 * dents);
		rough = clamp(roughness_base + (brush - 0.5) * 0.18 + (dents - 0.5) * 0.2, 0.05, 1.0);
		h = dents * 0.5 + brush * 0.15;
	} else if (pattern == 5) { // leather: pores and worn patches
		float pores = vnoise(sp * 140.0);
		float wear = fbm(sp * 7.0);
		col = base * (0.8 + 0.35 * wear - 0.08 * pores) * (1.0 + part_var);
		rough = roughness_base - wear * 0.2;
		h = pores * 0.3 + wear * 0.3;
	} else if (pattern == 6) { // skin: warm, soft, faint mottling
		float m = fbm(sp * 14.0);
		col = base * (0.95 + 0.08 * m);
		h = m * 0.1;
	} else if (pattern == 7) { // hair: strands along y
		float strands = vnoise(vec3(sp.x * 120.0, sp.y * 6.0, sp.z * 120.0));
		col = base * (0.78 + 0.36 * strands);
		h = strands * 0.4;
		rough = 0.55;
	} else if (pattern == 8) { // glow: coals, embers, candle flames, runes
		float n = fbm(sp * 14.0 + vec3(0.0, TIME * 0.35, 0.0));
		float flick = 0.75 + 0.25 * sin(TIME * 7.0 + seed * 5.0) * sin(TIME * 3.1 + seed);
		float src = glow_source == 0 ? forge_heat : (glow_source == 1 ? lamp_glow : 1.0);
		col = base * 0.25;
		emit = base * emission_mul * src * (0.45 + 0.9 * n) * flick;
	} else if (pattern == 9) { // plaster: stains, soot creeping up from the floor
		float n = fbm(sp * 3.0);
		float stain = smoothstep(0.55, 0.8, fbm(sp * 1.2 + 4.0));
		float soot = 1.0 - smoothstep(0.0, 1.4, v_world.y);
		col = base * (0.9 + 0.12 * n - 0.12 * stain) * (1.0 - 0.25 * soot);
		h = n * 0.4;
	} else if (pattern == 10) { // earth / grass
		float n = fbm(sp * 8.0);
		float n2 = vnoise(sp * 50.0);
		col = base * (0.72 + 0.45 * n + 0.08 * n2);
		h = n + n2 * 0.4;
	} else if (pattern == 11) { // glass / water
		col = base;
		rough = roughness_base;
		emit = base * emission_mul * lamp_glow;
	} else {
		col = base * (1.0 + part_var * 0.5);
	}

	// derivative bump mapping (Mikkelsen) - fine relief without normal maps
	if (bump > 0.0) {
		float hb = h * 0.0025 * bump;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dFdx(hb) * r1 + dFdy(hb) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit;
	if (rim_amount > 0.0) {
		RIM = rim_amount;
		RIM_TINT = 0.6;
	}
}
