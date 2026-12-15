shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"

uniform int mode = 0; // 0 brick, 1 flagstone, 2 wood, 3 plaster/clay
uniform bool use_world = true;
uniform vec3 color_a : source_color = vec3(0.36, 0.17, 0.11);
uniform vec3 color_b : source_color = vec3(0.50, 0.26, 0.16);
uniform vec3 color_c : source_color = vec3(0.16, 0.14, 0.12);
uniform float tex_scale = 1.0;
uniform vec3 grain_axis = vec3(1.0, 0.0, 0.0);
uniform vec3 across_axis = vec3(0.0, 0.0, 1.0);
uniform vec3 ring_center = vec3(0.0);
uniform float plank_w = 0.0;
uniform float bump_h = 0.004;
uniform float soot = 0.55;
uniform float emission_glow = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.4, 0.1);
uniform vec3 glow_pos = vec3(-1.35, 1.0, 0.2);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	if (use_world) { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
	else { wpos = VERTEX; wnrm = NORMAL; }
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv;
	if (mode == 2) { uv = vec2(dot(wpos, grain_axis), dot(wpos, across_axis)); }
	else if (an.y > an.x && an.y > an.z) { uv = wpos.xz; }
	else if (an.x > an.z) { uv = wpos.zy; }
	else { uv = wpos.xy; }
	uv *= tex_scale;
	vec3 alb = color_a; float h = 0.0; float rough = 0.9;
	if (mode == 0) {
		vec2 p = uv / vec2(0.225, 0.075);
		p.y += (fbm2(uv * 6.0) - 0.5) * 0.05;
		float row = floor(p.y); p.x += mod(row, 2.0) * 0.5; p.x += (h11(row) - 0.5);
		vec2 id = floor(p); vec2 f = fract(p);
		float mx = min(f.x, 1.0 - f.x) * 0.225; float my = min(f.y, 1.0 - f.y) * 0.075;
		float edge = min(mx, my) + (fbm2(uv * 50.0) - 0.5) * 0.0035;
		float mortar = 1.0 - smoothstep(0.0025, 0.0085, edge);
		float r1 = h21(id); float r2 = h21(id + 17.0);
		vec3 brick = mix(color_a, color_b, r1) * (0.72 + 0.55 * fbm2(uv * 38.0 + r2 * 9.0));
		brick = mix(brick, brick * vec3(0.7, 0.62, 0.58), smoothstep(0.7, 1.0, r2) * 0.8);
		alb = mix(brick, color_c * (0.6 + 0.8 * fbm2(uv * 90.0)), mortar);
		h = (1.0 - mortar) * (0.55 + 0.45 * fbm2(uv * 45.0)) - mortar * 0.15;
		rough = mix(0.86, 0.97, mortar);
	} else if (mode == 1) {
		vec2 v = voro(uv * 2.2);
		float gap = 1.0 - smoothstep(0.02, 0.075, v.x);
		float tone = h21(vec2(v.y * 91.0, 3.0));
		vec3 stone = mix(color_a, color_b, tone) * (0.6 + 0.7 * fbm2(uv * 24.0));
		stone *= 0.85 + 0.25 * fbm2(uv * 3.0);
		alb = mix(stone, color_c * 0.6, gap);
		h = (1.0 - gap) * (0.6 + 0.4 * fbm2(uv * 30.0)) * (0.7 + 0.3 * smoothstep(0.0, 0.5, v.x));
		rough = mix(0.8, 0.96, gap);
	} else if (mode == 2) {
		vec2 q = uv;
		float pid = 0.0; float gapm = 0.0;
		if (plank_w > 0.0) { float pc = q.y / plank_w; pid = floor(pc); float fr = fract(pc); gapm = 1.0 - smoothstep(0.0, 0.03, min(fr, 1.0 - fr)); q.x += h11(pid) * 7.0; }
		vec3 an2 = abs(wnrm); vec3 ga = abs(normalize(grain_axis));
		float endgrain = step(0.85, dot(an2, ga));
		float rings;
		if (endgrain > 0.5) {
			vec3 rel = wpos - ring_center;
			float rr = length(rel - dot(rel, grain_axis) * grain_axis) * tex_scale;
			rr += (fbm2(rel.xz * 18.0 + rel.yy * 3.0) - 0.5) * 0.9;
			rings = 0.5 + 0.5 * sin(rr * 90.0);
			h = rings * 0.4;
		} else {
			float warp = fbm2(vec2(q.x * 1.3, q.y * 5.0));
			rings = 0.5 + 0.5 * sin((q.y * 30.0 + warp * 7.0 + fbm2(vec2(q.x * 0.6, q.y * 2.0)) * 5.0));
			float fine = fbm2(vec2(q.x * 9.0, q.y * 90.0));
			h = rings * 0.3 + fine * 0.7;
		}
		alb = mix(color_a, color_b, rings) * (0.75 + 0.5 * fbm2(q * vec2(2.0, 40.0)));
		alb = mix(alb, color_c, gapm * 0.9);
		rough = 0.62 + 0.25 * fbm2(q * 20.0);
		h -= gapm * 0.8;
	} else {
		float st = fbm2(uv * 3.0); float gr = fbm2(uv * 60.0);
		alb = mix(color_a, color_b, st) * (0.8 + 0.4 * gr);
		h = gr * 0.5; rough = 0.93;
	}
	float height_dirt = smoothstep(1.7, 3.6, wpos.y);
	alb *= mix(1.0, 0.45, soot * height_dirt);
	alb *= mix(0.62, 1.0, smoothstep(0.0, 0.55, wpos.y));
	alb *= 0.85 + 0.3 * fbm2(uv * 1.7 + 4.0);
	ALBEDO = alb; ROUGHNESS = rough; METALLIC = 0.0; SPECULAR = 0.35;
	NORMAL = bump_nrm(NORMAL, VERTEX, h * bump_h, 1.0);
	if (emission_glow > 0.0) {
		float d = length(wpos - glow_pos);
		EMISSION = glow_color * emission_glow * alb * exp(-d * 1.6);
	}
}
