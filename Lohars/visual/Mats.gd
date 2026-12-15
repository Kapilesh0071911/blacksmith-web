class_name Mats
extends RefCounted
## Material factories (procedural PBR, no image assets).

static func room(mode: int, a: Color, b: Color, c: Color, tex_scale: float = 1.0, world: bool = true, extra: Dictionary = {}) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/room.gdshader") as Shader
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("color_c", c)
	m.set_shader_parameter("tex_scale", tex_scale)
	m.set_shader_parameter("use_world", world)
	for k: Variant in extra.keys():
		m.set_shader_parameter(str(k), extra[k])
	return m

static func metal(base: Color, rust: float = 0.2, face_y: float = -100.0, wear: float = 0.5, metallic: float = 0.92, tex_scale: float = 1.0) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/metal.gdshader") as Shader
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("rust", rust)
	m.set_shader_parameter("face_y", face_y)
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("metallic_amt", metallic)
	m.set_shader_parameter("tex_scale", tex_scale)
	return m

static func wood(a: Color, b: Color, axis: Vector3 = Vector3(0, 1, 0), across: Vector3 = Vector3(1, 0, 0), world: bool = false, scale: float = 1.0, plank: float = 0.0) -> ShaderMaterial:
	return room(2, a, b, a * 0.35, scale, world, {"grain_axis": axis, "across_axis": across, "plank_w": plank, "bump_h": 0.0025, "soot": 0.3})

static func leather(c: Color) -> ShaderMaterial:
	return room(3, c, c * 1.5, c * 0.4, 6.0, false, {"bump_h": 0.0035, "soot": 0.0})

static func cloth(c: Color) -> ShaderMaterial:
	return room(3, c, c * 1.35, c * 0.4, 30.0, false, {"bump_h": 0.0015, "soot": 0.0})

static func emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c * 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

static func shader_mat(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load(path) as Shader
	for k: Variant in params.keys():
		m.set_shader_parameter(str(k), params[k])
	return m
