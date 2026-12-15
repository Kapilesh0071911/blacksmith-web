shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.55, 0.52, 0.5);
uniform float alpha_mul = 0.5;
uniform float lit = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float n = fbm2(p * 3.5 + COLOR.rg * 40.0 + TIME * 0.05);
	float m = smoothstep(1.0, 0.15, r + (n - 0.5) * 0.7);
	ALBEDO = tint * (0.75 + 0.5 * n) + vec3(1.0, 0.45, 0.15) * lit * (1.0 - r);
	ALPHA = clamp(m * COLOR.a * alpha_mul, 0.0, 1.0);
}
