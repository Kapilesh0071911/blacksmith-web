shader_type sky;
uniform vec3 win1 = vec3(-0.5, 0.45, 0.9);   // dir.x/dir.z, centre y, size
uniform float fire_glow = 1.0;
uniform float sun_energy = 7.0;
void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	vec3 col = mix(vec3(0.050, 0.030, 0.020), vec3(0.16, 0.125, 0.10), smoothstep(-0.8, 0.5, up));
	col = mix(col, vec3(0.035, 0.022, 0.016), smoothstep(-0.05, -0.9, up));
	// far wall windows (cool daylight)
	if (d.z < -0.05) {
		vec2 p = d.xy / (-d.z);
		float m1 = smoothstep(0.02, 0.0, abs(p.x + 0.55) - 0.30) * smoothstep(0.02, 0.0, abs(p.y - 0.45) - 0.55);
		float m2 = smoothstep(0.02, 0.0, abs(p.x - 1.7) - 0.30) * smoothstep(0.02, 0.0, abs(p.y - 0.45) - 0.55);
		col += vec3(0.78, 0.86, 1.0) * sun_energy * max(m1, m2) * 0.55;
	}
	// forge glow (left) and lantern glow
	col += vec3(1.0, 0.42, 0.12) * fire_glow * pow(max(dot(d, normalize(vec3(-1.0, -0.1, 0.35))), 0.0), 5.0) * 1.7;
	col += vec3(1.0, 0.62, 0.28) * pow(max(dot(d, normalize(vec3(0.5, 0.55, 0.3))), 0.0), 40.0) * 3.5;
	col += vec3(1.0, 0.7, 0.4) * pow(max(dot(d, normalize(vec3(0.0, 1.0, 0.3))), 0.0), 8.0) * 0.18;
	COLOR = col;
}
