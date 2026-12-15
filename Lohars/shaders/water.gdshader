shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"
uniform float disturb = 0.0;
uniform vec3 deep_col : source_color = vec3(0.025, 0.07, 0.075);
uniform vec3 shallow_col : source_color = vec3(0.09, 0.20, 0.20);
uniform vec2 centre = vec2(0.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xz * 9.0;
	float t = TIME;
	float h = n2(p + vec2(t * 0.35, t * 0.2)) + 0.6 * n2(p * 2.3 - vec2(t * 0.5, -t * 0.3));
	float r = length(lp.xz - centre);
	float ring = sin(r * 55.0 - t * 9.0) * exp(-r * 5.0) * disturb;
	h += ring * 2.0 + disturb * 0.8 * n2(p * 4.0 + t * 3.0);
	NORMAL = bump_nrm(NORMAL, VERTEX, h * 0.004 * (1.0 + disturb * 6.0), 1.0);
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_col, shallow_col, fres * 0.5 + 0.1);
	ROUGHNESS = 0.03; SPECULAR = 0.9; METALLIC = 0.0;
	ALPHA = clamp(0.9 + fres * 0.1, 0.0, 1.0);
}
