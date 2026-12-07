// Additive, unshaded, camera-facing particle (fire, embers, sparks) for
// Direction A. Soft radial falloff; colour from the particle colour ramp.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float intensity = 3.0;
uniform float soft = 1.0;
uniform bool billboard = true;

void vertex() {
	if (billboard) {
		mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * mw;
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	float a = 1.0;
	if (soft > 0.0) {
		float d = length(UV - vec2(0.5)) * 2.0;
		a = pow(clamp(1.0 - d, 0.0, 1.0), 1.6);
	}
	ALBEDO = COLOR.rgb * COLOR.a * a * intensity;
}
