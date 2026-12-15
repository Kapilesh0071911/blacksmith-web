shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/noise.gdshaderinc"
uniform float heat = 0.5;
uniform float pulse_speed = 1.4;
varying vec3 lp;
varying float rid;
void vertex() {
	rid = h31(MODEL_MATRIX[3].xyz * 31.7);
	VERTEX += NORMAL * (n3(VERTEX * 38.0 + rid * 9.0) - 0.5) * 0.35 * length(vec3(MODEL_MATRIX[0].x, MODEL_MATRIX[1].y, MODEL_MATRIX[2].z)) * 0.3;
	lp = VERTEX;
}
void fragment() {
	float cr = voro(lp.xz * 55.0 + lp.y * 40.0 + rid * 20.0).x;
	float cracks = 1.0 - smoothstep(0.0, 0.22, cr);
	float flick = 0.65 + 0.35 * sin(TIME * pulse_speed * (1.0 + rid * 2.0) + rid * 40.0) * (0.6 + 0.4 * n2(vec2(TIME * 2.0, rid * 30.0)));
	float local_heat = heat * (0.45 + 0.9 * rid) * flick;
	float glow = clamp(cracks * local_heat * 1.6 + smoothstep(0.7, 1.0, rid) * local_heat * 0.6, 0.0, 1.0);
	ALBEDO = vec3(0.035, 0.03, 0.028) * (0.6 + fbm3(lp * 70.0));
	ROUGHNESS = 0.85;
	vec3 hot = mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.62, 0.15), glow);
	EMISSION = hot * glow * (1.2 + 3.0 * heat);
}
