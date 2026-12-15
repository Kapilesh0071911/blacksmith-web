shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"

uniform float surface_temp : hint_range(25.0, 1400.0) = 25.0;
uniform float core_temp : hint_range(25.0, 1400.0) = 25.0;
uniform float fold_layers : hint_range(1.0, 64.0) = 1.0;
uniform float flux_glaze : hint_range(0.0, 1.0) = 0.0;
uniform float rainbow_masterwork : hint_range(0.0, 1.0) = 0.0;
uniform float quenched : hint_range(0.0, 1.0) = 0.0;
uniform float hrc_tint : hint_range(0.0, 1.0) = 0.0;
uniform float looseness : hint_range(0.0, 1.0) = 0.0;
varying vec3 lp;

vec3 blackbody(float temp) {
	if (temp < 480.0) return vec3(0.0);
	float t = clamp((temp - 480.0) / 820.0, 0.0, 1.0);
	vec3 c0 = vec3(0.35, 0.02, 0.005); vec3 c1 = vec3(0.90, 0.12, 0.015); vec3 c2 = vec3(1.0, 0.42, 0.06);
	vec3 c3 = vec3(1.0, 0.78, 0.26); vec3 c4 = vec3(1.0, 0.95, 0.78);
	if (t < 0.22) return mix(c0, c1, t / 0.22);
	if (t < 0.5) return mix(c1, c2, (t - 0.22) / 0.28);
	if (t < 0.78) return mix(c2, c3, (t - 0.5) / 0.28);
	return mix(c3, c4, (t - 0.78) / 0.22);
}
void vertex() { lp = VERTEX; }
void fragment() {
	float polish = clamp(COLOR.r, 0.0, 1.0);
	float bevel = COLOR.g;
	float dimp = n3(lp * vec3(260.0, 260.0, 260.0));
	float mott = fbm3(lp * 85.0);
	float blotch = fbm3(lp * 14.0 + 3.0);
	// forged scale: blue-black to brown mottling
	vec3 scale_col = mix(vec3(0.045, 0.048, 0.06), vec3(0.20, 0.145, 0.105), smoothstep(0.35, 0.75, mott * 0.7 + blotch * 0.5));
	scale_col *= 0.7 + 0.5 * dimp;
	scale_col = mix(scale_col, scale_col * vec3(0.7, 0.78, 1.0), quenched * 0.7);
	// polished steel with grind lines along the blade and etched layers
	float lines = fbm2(vec2(lp.x * 12.0, (lp.z + lp.y) * 1100.0));
	float warp = fbm2(vec2(lp.x * 26.0, lp.z * 90.0));
	float bands = 0.5 + 0.5 * sin((lp.z * 520.0 + warp * 9.0 + sin(lp.x * 38.0) * 1.6) * (0.55 + log2(max(fold_layers, 1.0)) * 0.55));
	float damask = (fold_layers > 1.5) ? bands : 0.5;
	vec3 steel = mix(vec3(0.58, 0.61, 0.65), vec3(0.88, 0.91, 0.94), lines);
	steel = mix(steel * 0.55, steel, smoothstep(0.1, 0.9, damask) * clamp((fold_layers - 1.0) * 0.5 + 0.2, 0.2, 1.0) + 0.0);
	steel = mix(steel, steel * vec3(1.06, 1.0, 0.92), hrc_tint);
	float edge_sheen = bevel * smoothstep(0.55, 1.0, UV.y);
	steel += edge_sheen * 0.22;
	float seam = looseness * smoothstep(0.72, 1.0, 0.5 + 0.5 * sin(lp.y * 2600.0 + fbm2(vec2(lp.x * 40.0, lp.z * 40.0)) * 5.0));
	steel *= 1.0 - seam * 0.6;
	float scale_amt = 1.0 - polish;
	vec3 alb = mix(steel, scale_col, scale_amt);
	ALBEDO = alb * (surface_temp > 600.0 ? mix(1.0, 0.25, clamp((surface_temp - 600.0) / 500.0, 0.0, 1.0)) : 1.0);
	METALLIC = mix(0.30, 0.97, polish);
	ROUGHNESS = clamp(mix(0.78, 0.14, polish) + (dimp - 0.5) * 0.18 * scale_amt - flux_glaze * 0.2 + lines * 0.08 * polish, 0.05, 1.0);
	float hh = looseness * dimp * 0.0005 + (dimp * 0.00045 + mott * 0.0004) * scale_amt + lines * 0.00008 * polish;
	NORMAL = bump_nrm(NORMAL, VERTEX, hh, 1.0);
	float lt = mix(surface_temp, core_temp, 0.35);
	vec3 glow = blackbody(lt);
	float variation = 0.72 + 0.5 * fbm3(lp * 40.0 + TIME * 0.15);
	float inten = 0.8 + clamp((lt - 500.0) / 800.0, 0.0, 1.0) * 3.2;
	vec3 prism = 0.5 + 0.5 * cos(TIME * 2.0 + lp.x * 14.0 + vec3(0.0, 2.0, 4.0));
	EMISSION = glow * inten * variation * (0.6 + 0.4 * scale_amt) + vec3(0.0);
}
