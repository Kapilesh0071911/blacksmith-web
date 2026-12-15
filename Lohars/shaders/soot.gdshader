shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform float opacity = 0.6;
uniform float seed = 0.0;
uniform vec3 tint : source_color = vec3(0.01, 0.008, 0.007);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float n = fbm2(p * 6.0 + seed);
	float m = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.7);
	ALBEDO = tint;
	ALPHA = m * opacity * (0.7 + 0.5 * fbm2(p * 22.0 + seed));
}
