shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.24, 0.26, 0.29);
uniform vec3 rust_color : source_color = vec3(0.32, 0.15, 0.07);
uniform float rust = 0.25;
uniform float wear = 0.5;
uniform float metallic_amt = 0.92;
uniform float face_y = -100.0; // local y above which up-facing surfaces are polished work faces
uniform float tex_scale = 1.0;
uniform float heat = 0.0;
varying vec3 lpos;
varying vec3 lnrm;

void vertex() { lpos = VERTEX; lnrm = NORMAL; }

void fragment() {
	vec3 p = lpos * 14.0 * tex_scale;
	float pits = fbm3(p * 2.2);
	float scr = fbm2(vec2(lpos.x * 140.0 * tex_scale + lpos.z * 20.0, lpos.y * 9.0 + lpos.z * 90.0 * tex_scale));
	float blot = fbm3(lpos * 6.0 * tex_scale + 3.0);
	float rustm = smoothstep(0.55, 0.8, blot) * rust;
	vec3 alb = base_color * (0.7 + 0.6 * pits);
	float rough = 0.42 + 0.32 * pits;
	float polish = 0.0;
	if (lnrm.y > 0.9 && lpos.y > face_y) {
		polish = 1.0;
		float marks = smoothstep(0.62, 0.9, n3(vec3(lpos.x * 70.0, lpos.z * 70.0, 1.0)));
		alb = mix(base_color * 1.55, vec3(0.08, 0.075, 0.07), marks * 0.55);
		rough = mix(0.16, 0.5, marks) + scr * 0.12;
	}
	alb = mix(alb, rust_color * (0.7 + 0.6 * pits), rustm);
	rough = mix(rough, 0.85, rustm);
	alb *= 1.0 - 0.25 * wear * smoothstep(0.4, 0.9, pits);
	ALBEDO = alb; ROUGHNESS = clamp(rough, 0.05, 1.0); METALLIC = mix(metallic_amt, 0.15, rustm);
	float h = (pits * 0.6 + scr * 0.4) * 0.0012;
	NORMAL = bump_nrm(NORMAL, VERTEX, h, 1.0);
	EMISSION = vec3(1.0, 0.35, 0.06) * heat * (0.4 + pits);
}
