shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform float intensity = 1.0;
uniform float seed = 0.0;
uniform vec3 core_col : source_color = vec3(1.0, 0.92, 0.55);
uniform vec3 mid_col : source_color = vec3(1.0, 0.42, 0.07);
uniform vec3 tip_col : source_color = vec3(0.55, 0.08, 0.01);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * (1.1 + 0.3 * sin(seed * 7.0));
	float dx = UV.x - 0.5;
	float wob = (fbm2(vec2(UV.x * 2.5 + seed * 13.0, y * 2.2 - t * 1.7)) - 0.5);
	dx += wob * 0.55 * y;
	float w = mix(0.34, 0.02, pow(y, 0.75));
	float shape = 1.0 - smoothstep(w * 0.25, w, abs(dx));
	float flick = fbm2(vec2(UV.x * 3.0 + seed * 5.0, y * 3.0 - t * 2.6));
	float top = 1.0 - smoothstep(0.35, 0.98, y + (flick - 0.5) * 0.55 + (1.0 - intensity) * 0.35);
	float a = shape * top * intensity;
	float k = clamp(y * 1.4 + (flick - 0.5) * 0.5, 0.0, 1.0);
	vec3 col = mix(core_col, mid_col, smoothstep(0.05, 0.45, k));
	col = mix(col, tip_col, smoothstep(0.45, 1.0, k));
	ALBEDO = col * a * 2.4;
	ALPHA = clamp(a, 0.0, 1.0);
}
