shader_type canvas_item;
uniform float strength = 0.62;
uniform float hot = 0.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 d = UV - 0.5; d.x *= 1.15;
	float v = smoothstep(0.30, 0.95, length(d));
	float grain = (hash(UV * 1400.0 + TIME) - 0.5) * 0.045;
	vec3 tint = mix(vec3(0.0), vec3(0.25, 0.05, 0.0), hot);
	COLOR = vec4(tint, v * strength + grain * 0.5 + 0.0);
	COLOR.a = clamp(COLOR.a, 0.0, 1.0);
}
