shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 col : source_color = vec3(1.0, 0.85, 0.6);
uniform float strength = 0.16;
void fragment() {
	float across = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float along = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float dust = 0.65 + 0.35 * fbm2(vec2(UV.x * 5.0 + TIME * 0.03, UV.y * 9.0 - TIME * 0.05));
	float nearfade = smoothstep(0.25, 1.3, length(VERTEX));
	ALBEDO = col * strength * across * along * dust * nearfade;
	ALPHA = clamp(across * along * dust * nearfade, 0.0, 1.0);
}
