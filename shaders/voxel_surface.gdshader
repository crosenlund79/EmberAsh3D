// Ember & Ash - Direction B (detailed voxel) surface.
// Based on VoxelRacing's voxel_model.gdshader (itself from SirensWentQuiet's
// voxel_surface): sRGB vertex colour with baked AO in alpha, a per-voxel bevel
// from UV2 (face corner) that fades out when voxels get small on screen, and a
// soft inner highlight so every voxel reads as a little hand-placed block.
// EmberAsh3D: UV.x emit kind (1 forge glow, 2 lamp glow, 3 steady glow),
// UV.y surface (1 metal, 0.5 glass/water).
// Operation 004: the mesher writes a compact vertex (see voxel_mesher.gd):
// CUSTOM0 = sRGB colour + AO, CUSTOM1 = UV2 x 32/255 and the face direction,
// gloss and emit kind packed in z. The vertex stage unpacks them into the
// same values the old COLOR / UV / UV2 / NORMAL attributes carried.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform float bevel = 0.3;
global uniform float lamp_glow;
global uniform float forge_heat;

varying vec3 v_obj;
varying vec4 v_col;
varying vec2 v_uv2;
varying vec2 v_kind;

const vec3 DIRS[6] = vec3[6](vec3(1.0, 0.0, 0.0), vec3(-1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0),
		vec3(0.0, -1.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, -1.0));

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	int z = int(CUSTOM1.z * 255.0 + 0.5);
	NORMAL = DIRS[z & 7];
	v_obj = VERTEX - NORMAL * 0.001;
	v_col = CUSTOM0;
	v_uv2 = CUSTOM1.xy * (255.0 / 32.0);
	// x = emit kind (0..3), y = surface (1 metal, 0.5 glass)
	v_kind = vec2(float(z >> 5), float((z >> 3) & 3) * 0.5);
}

void fragment() {
	vec3 c = to_linear(v_col.rgb);
	// UV2 = corner (0..1) + 2 * mask; mask bit 1 = low edge flat, bit 2 = high edge flat
	vec2 m = floor(v_uv2 * 0.5 + 0.001);
	vec2 uv = v_uv2 - m * 2.0;
	vec2 lo_flat = mod(m, 2.0);
	vec2 hi_flat = step(1.5, m);
	vec2 lo = mix(uv, vec2(1.0), lo_flat);
	vec2 hi = mix(1.0 - uv, vec2(1.0), hi_flat);
	vec2 e2 = min(lo, hi);
	float edge = min(e2.x, e2.y);
	// a whisper of the voxel grid on flat runs keeps the medium legible up close
	vec2 g2 = min(uv, 1.0 - uv);
	float grid = min(g2.x, g2.y);
	float px = length(fwidth(uv));
	float show = 1.0 - smoothstep(0.35, 0.75, px);
	c *= 1.0 - bevel * show * (1.0 - smoothstep(0.0, 0.16, edge));
	c *= 1.0 + 0.09 * show * smoothstep(0.1, 0.18, edge) * (1.0 - smoothstep(0.22, 0.34, edge));
	c *= 1.0 - 0.05 * show * (1.0 - smoothstep(0.0, 0.07, grid));
	float metal = step(0.75, v_kind.y);
	float glass = step(0.25, v_kind.y) * (1.0 - metal);
	ALBEDO = c;
	AO = v_col.a;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = mix(mix(0.86, 0.12, glass), 0.34, metal);
	METALLIC = metal * 0.8;
	SPECULAR = mix(0.4, 0.7, max(metal, glass));
	float kind = v_kind.x;
	if (kind > 0.5) {
		// glow voxels flicker cell by cell (coals breathe, flames dance)
		vec3 cell = floor(v_obj * 40.0);
		float rnd = hash13(cell);
		float flick = 0.7 + 0.3 * sin(TIME * (2.0 + rnd * 5.0) + rnd * 40.0);
		float src = kind < 1.5 ? forge_heat : (kind < 2.5 ? lamp_glow : 1.0);
		float mul = kind < 1.5 ? 7.0 : (kind < 2.5 ? 9.0 : 4.0);
		ALBEDO = c * 0.3;
		EMISSION = c * mul * src * flick * (0.5 + rnd * 0.8);
	}
}
