// Lit, alpha-blended particle (smoke, steam) - soft billboard for Direction A,
// solid fading cube for Direction B (soft = 0, billboard = false).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap;
uniform float soft = 1.0;
uniform bool billboard = true;
uniform float opacity = 1.0;

varying float v_rnd;

void vertex() {
	v_rnd = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	if (billboard) {
		mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * mw;
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	float a = 1.0;
	if (soft > 0.0) {
		vec2 q = UV - vec2(0.5);
		float d = length(q) * 2.0;
		float wob = 0.12 * sin(atan(q.y, q.x) * 3.0 + v_rnd * 20.0);
		a = smoothstep(1.0, 0.2, d + wob);
	}
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * a * opacity;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
