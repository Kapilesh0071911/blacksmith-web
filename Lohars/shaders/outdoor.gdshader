shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform float offset = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = vec2(lp.x * 0.12 + offset, lp.y * 0.18 + 0.5);
	vec3 sky_top = vec3(0.32, 0.52, 0.95);
	vec3 sky_hor = vec3(0.95, 0.9, 0.78);
	vec3 col = mix(sky_hor, sky_top, smoothstep(0.35, 1.0, p.y));
	float cl = fbm2(vec2(p.x * 3.0 + TIME * 0.01, p.y * 7.0));
	col = mix(col, vec3(1.0), smoothstep(0.55, 0.8, cl) * 0.6 * smoothstep(0.4, 0.8, p.y));
	float hill = 0.40 + 0.05 * sin(p.x * 7.0) + 0.04 * fbm2(vec2(p.x * 9.0, 1.0));
	col = mix(col, vec3(0.30, 0.42, 0.32), step(p.y, hill));
	float trees = 0.33 + 0.10 * fbm2(vec2(p.x * 22.0, 4.0));
	col = mix(col, vec3(0.08, 0.18, 0.08), step(p.y, trees) * step(0.0, sin(p.x * 3.0 + 1.0)));
	float grass = 0.22;
	col = mix(col, vec3(0.35, 0.45, 0.2), step(p.y, grass));
	ALBEDO = col * 3.2;
}
