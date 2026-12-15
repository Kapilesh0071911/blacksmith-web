class_name Workshop
extends Node3D
## Builds the whole smithy procedurally and animates its moving parts.

const MPM: float = 0.0021
var sun: DirectionalLight3D
var hearth_light: OmniLight3D
var lantern_lights: Array[OmniLight3D] = []
var flames: Array[MeshInstance3D] = []
var coal_mat: ShaderMaterial
var crucible_pivot: Node3D
var crucible_glow: StandardMaterial3D
var mold_glow: StandardMaterial3D
var furnace_mouth: StandardMaterial3D
var molten_stream: MeshInstance3D
var bellows_top: Node3D
var bellows_handle: Node3D
var water_mat: ShaderMaterial
var quench_mat: ShaderMaterial
var turntable: Node3D
var display_spot: SpotLight3D
var file_dust: GPUParticles3D
var oil_mode: bool = false
var wheel: Node3D
var anvil_sparks: GPUParticles3D
var grind_sparks: GPUParticles3D
var quench_steam: GPUParticles3D
var quench_bubbles: GPUParticles3D
var forge_smoke: GPUParticles3D
var forge_embers: GPUParticles3D
var chimney_smoke: GPUParticles3D
var anvil_top_y: float = 0.89
var lantern_nodes: Array[Node3D] = []
var _t: float = 0.0
var _bellows_squash: float = 0.0
var _disturb: float = 0.0

func _mi(mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	(parent if parent != null else self).add_child(m)
	return m

func _box(size: Vector3, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	return _mi(b, mat, pos, rot_deg, parent)

func _bbox(mn: Vector3, mx: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	return _box(mx - mn, mat, (mn + mx) * 0.5, Vector3.ZERO, parent)

func build() -> void:
	_environment()
	_room()
	_smelt_station()
	_hearth_station()
	_anvil_station()
	_quench_station()
	_grind_station()
	_handle_station()
	_wall_decor()
	WorkshopExtras.build(self)
	_lights_and_fx()

# ---------------------------------------------------------------- environment
func _environment() -> void:
	var sky: Sky = Sky.new()
	var sm: ShaderMaterial = Mats.shader_mat("res://shaders/interior_sky.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.075, 0.05)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		env.ssao_enabled = true
		env.ssao_intensity = 2.5
		env.ssil_enabled = true
		env.ssr_enabled = true
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(1, 0.8, 0.6)
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)

# ---------------------------------------------------------------- room shell
func _room() -> void:
	var brick: ShaderMaterial = Mats.room(0, Color(0.24, 0.15, 0.125), Color(0.33, 0.22, 0.18), Color(0.32, 0.30, 0.28))
	var stone: ShaderMaterial = Mats.room(1, Color(0.27, 0.25, 0.23), Color(0.40, 0.36, 0.31), Color(0.06, 0.05, 0.045), 1.0, true, {"bump_h": 0.012})
	var planks: ShaderMaterial = Mats.wood(Color(0.20, 0.12, 0.07), Color(0.34, 0.21, 0.11), Vector3(1, 0, 0), Vector3(0, 0, 1), true, 1.0, 0.22)
	var beam: ShaderMaterial = Mats.wood(Color(0.16, 0.10, 0.06), Color(0.28, 0.18, 0.10), Vector3(1, 0, 0), Vector3(0, 1, 0), true, 1.0)
	_bbox(Vector3(-5.4, -0.3, -2.6), Vector3(7.8, 0.0, 3.6), stone)
	# back wall with two window openings (so the sun can enter and cast real shadows)
	var wins: Array[Rect2] = [Rect2(-2.55, 1.15, 1.1, 1.55), Rect2(1.45, 1.15, 1.1, 1.55), Rect2(4.3, 1.15, 1.1, 1.55)]
	var cur: float = -5.4
	var H: float = 4.3
	for w: Rect2 in wins:
		_bbox(Vector3(cur, 0, -2.4), Vector3(w.position.x, H, -2.0), brick)
		_bbox(Vector3(w.position.x, 0, -2.4), Vector3(w.end.x, w.position.y, -2.0), brick)
		_bbox(Vector3(w.position.x, w.end.y, -2.4), Vector3(w.end.x, H, -2.0), brick)
		cur = w.end.x
		_window_frame(w)
	_bbox(Vector3(cur, 0, -2.4), Vector3(7.8, H, -2.0), brick)
	_bbox(Vector3(-5.6, 0, -2.4), Vector3(-5.2, H, 3.6), brick)
	_bbox(Vector3(7.4, 0, -2.4), Vector3(7.8, H, 3.6), brick)
	_bbox(Vector3(-5.4, 0, 3.2), Vector3(7.8, H, 3.6), brick)
	_bbox(Vector3(-5.4, H, -2.6), Vector3(7.8, H + 0.2, 3.6), planks)
	# beams
	_box(Vector3(13.2, 0.3, 0.3), beam, Vector3(1.2, H - 0.2, -1.1))
	for x: float in [-4.0, -1.8, 0.6, 3.0, 5.3, 7.0]:
		_box(Vector3(0.24, 0.3, 5.8), beam, Vector3(x, H - 0.17, 0.5))
	for x: float in [-4.9, 5.8, 7.2]:
		_box(Vector3(0.4, H, 0.4), beam, Vector3(x, H * 0.5, -1.8))
	# skirting + wall wear
	_bbox(Vector3(-5.2, 0.0, -2.0), Vector3(7.4, 0.14, -1.94), Mats.room(1, Color(0.2, 0.18, 0.16), Color(0.3, 0.27, 0.23), Color(0.05, 0.04, 0.04), 1.4))

func _window_frame(w: Rect2) -> void:
	var wood: ShaderMaterial = Mats.wood(Color(0.17, 0.1, 0.06), Color(0.3, 0.19, 0.1), Vector3(0, 1, 0), Vector3(1, 0, 0), true)
	var iron: ShaderMaterial = Mats.metal(Color(0.11, 0.11, 0.12), 0.1, -100.0, 0.8)
	var cx: float = w.position.x + w.size.x * 0.5
	var cy: float = w.position.y + w.size.y * 0.5
	_box(Vector3(w.size.x + 0.24, 0.1, 0.44), wood, Vector3(cx, w.position.y - 0.05, -2.2))
	_box(Vector3(w.size.x + 0.24, 0.1, 0.44), wood, Vector3(cx, w.end.y + 0.05, -2.2))
	_box(Vector3(0.06, w.size.y, 0.06), iron, Vector3(cx, cy, -2.15))
	_box(Vector3(w.size.x, 0.05, 0.06), iron, Vector3(cx, cy + 0.2, -2.15))
	for i: int in range(5):
		_box(Vector3(0.022, w.size.y, 0.022), iron, Vector3(w.position.x + w.size.x * (i + 0.5) / 5.0, cy, -2.05))
	var bg: MeshInstance3D = _box(Vector3(w.size.x + 7.0, w.size.y + 5.0, 0.02), Mats.shader_mat("res://shaders/outdoor.gdshader", {"offset": cx * 0.15}), Vector3(cx, cy + 0.8, -5.2))
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- stations
func _smelt_station() -> void:
	var x: float = -2.65
	var clay: ShaderMaterial = Mats.room(3, Color(0.42, 0.25, 0.16), Color(0.55, 0.34, 0.22), Color(0.2, 0.12, 0.08), 1.0, false, {"bump_h": 0.006, "soot": 0.0})
	var stone: ShaderMaterial = Mats.room(1, Color(0.30, 0.27, 0.24), Color(0.44, 0.39, 0.34), Color(0.07, 0.06, 0.05), 1.6, false, {"bump_h": 0.01})
	var iron: ShaderMaterial = Mats.metal(Color(0.14, 0.14, 0.16), 0.2, -100.0, 0.8)
	_box(Vector3(0.95, 0.72, 0.55), stone, Vector3(x, 0.36, 0.0))
	# bloomery stack behind
	var prof: Array = [Vector2(0.0, 0.0), Vector2(0.44, 0.0), Vector2(0.44, 0.06), Vector2(0.37, 0.12), Vector2(0.31, 0.75), Vector2(0.34, 0.8), Vector2(0.28, 0.86), Vector2(0.24, 1.2), Vector2(0.2, 1.62), Vector2(0.0, 1.62)]
	_mi(ProcMesh.lathe(prof, 28), clay, Vector3(x - 0.72, 0.0, -0.78))
	furnace_mouth = Mats.emissive(Color(1.0, 0.36, 0.06), 3.0)
	var mouth: QuadMesh = QuadMesh.new()
	mouth.size = Vector2(0.24, 0.26)
	var mm: MeshInstance3D = _mi(mouth, furnace_mouth, Vector3(x - 0.72 + 0.1, 0.38, -0.78 + 0.34), Vector3(0, 18, 0))
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0.34, 0.06, 0.05), iron, Vector3(x - 0.72 + 0.1, 0.52, -0.78 + 0.35), Vector3(0, 18, 0))
	# ingot mold
	var mold_p: PackedVector2Array = ProcMesh.chamfer_rect(0.62, 0.07, 0.012)
	_mi(ProcMesh.extrude(mold_p, 0.22), iron, Vector3(x, 0.755, 0.02))
	mold_glow = Mats.emissive(Color(1.0, 0.4, 0.06), 0.0)
	var mg: BoxMesh = BoxMesh.new(); mg.size = Vector3(0.54, 0.004, 0.14)
	_mi(mg, mold_glow, Vector3(x, 0.792, 0.02))
	# crucible cradle + crucible
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.03, 0.42, 0.03), iron, Vector3(x + 0.34 + sx * 0.0, 0.93, sx * 0.14))
	crucible_pivot = Node3D.new()
	crucible_pivot.position = Vector3(x + 0.34, 1.10, 0.0)
	add_child(crucible_pivot)
	var cprof: Array = [Vector2(0.0, -0.1), Vector2(0.065, -0.1), Vector2(0.085, -0.04), Vector2(0.105, 0.05), Vector2(0.1, 0.1), Vector2(0.115, 0.105), Vector2(0.115, 0.115), Vector2(0.095, 0.115), Vector2(0.085, 0.09), Vector2(0.0, 0.07)]
	_mi(ProcMesh.lathe(cprof, 24), Mats.room(3, Color(0.13, 0.12, 0.12), Color(0.24, 0.2, 0.18), Color(0.05, 0.05, 0.05), 1.0, false, {"bump_h": 0.004, "soot": 0.0}), Vector3(-0.0, 0.0, 0.0), Vector3.ZERO, crucible_pivot)
	crucible_glow = Mats.emissive(Color(1.0, 0.55, 0.12), 0.0)
	var disc: CylinderMesh = CylinderMesh.new(); disc.top_radius = 0.088; disc.bottom_radius = 0.088; disc.height = 0.004
	_mi(disc, crucible_glow, Vector3(0, 0.082, 0), Vector3.ZERO, crucible_pivot)
	# molten stream
	var cyl: CylinderMesh = CylinderMesh.new(); cyl.top_radius = 0.012; cyl.bottom_radius = 0.016; cyl.height = 0.32
	molten_stream = _mi(cyl, Mats.emissive(Color(1.0, 0.62, 0.15), 5.0), Vector3(x + 0.24, 0.95, 0.0))
	molten_stream.visible = false
	molten_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hearth_station() -> void:
	var x: float = -1.35
	var brick: ShaderMaterial = Mats.room(0, Color(0.25, 0.14, 0.11), Color(0.34, 0.2, 0.15), Color(0.28, 0.26, 0.24), 1.0, true, {"soot": 0.9})
	var iron: ShaderMaterial = Mats.metal(Color(0.15, 0.15, 0.17), 0.15, -100.0, 0.8)
	_bbox(Vector3(x - 0.62, 0.0, -0.46), Vector3(x + 0.62, 0.78, 0.38), brick)
	_bbox(Vector3(x - 0.62, 0.78, -0.46), Vector3(x + 0.62, 0.9, -0.34), brick)
	_bbox(Vector3(x - 0.62, 0.78, 0.26), Vector3(x + 0.62, 0.86, 0.38), brick)
	_bbox(Vector3(x - 0.62, 0.78, -0.46), Vector3(x - 0.5, 0.88, 0.38), brick)
	_bbox(Vector3(x + 0.5, 0.78, -0.46), Vector3(x + 0.62, 0.88, 0.38), brick)
	# coal bed
	coal_mat = Mats.shader_mat("res://shaders/coals.gdshader", {"heat": 0.4})
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sph: SphereMesh = SphereMesh.new(); sph.radial_segments = 7; sph.rings = 4; sph.radius = 0.5; sph.height = 1.0
	mm.mesh = sph
	mm.instance_count = 220
	var rng: RandomNumberGenerator = RandomNumberGenerator.new(); rng.seed = 7
	for i: int in range(220):
		var px: float = rng.randf_range(-0.46, 0.46); var pz: float = rng.randf_range(-0.24, 0.20)
		var heap: float = 0.07 * (1.0 - pow(px / 0.5, 2.0)) * (1.0 - pow((pz + 0.02) / 0.3, 2.0))
		var s: Vector3 = Vector3(rng.randf_range(0.04, 0.075), rng.randf_range(0.03, 0.055), rng.randf_range(0.04, 0.075))
		var b: Basis = Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(s)
		mm.set_instance_transform(i, Transform3D(b, Vector3(x + px, 0.8 + maxf(heap, 0.0) + rng.randf_range(0.0, 0.025), -0.02 + pz)))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm; mmi.material_override = coal_mat
	add_child(mmi)
	# flames
	for i: int in range(9):
		var q: QuadMesh = QuadMesh.new(); q.size = Vector2(0.20, 0.36); q.center_offset = Vector3(0, 0.18, 0)
		var mat: ShaderMaterial = Mats.shader_mat("res://shaders/flame.gdshader", {"seed": float(i) * 1.7, "intensity": 0.6})
		var f: MeshInstance3D = _mi(q, mat, Vector3(x + rng.randf_range(-0.32, 0.32), 0.86, -0.02 + rng.randf_range(-0.16, 0.12)))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(f)
	# tuyere pipe + hood + chimney
	var pipe: Array = [Vector3(x - 0.5, 0.74, -0.38), Vector3(x - 0.22, 0.82, -0.3), Vector3(x - 0.05, 0.83, -0.2)]
	_mi(ProcMesh.tube(pipe, [0.028, 0.026, 0.022], 10), iron, Vector3.ZERO)
	var hp: Array = [Vector2(0.95, 1.9), Vector2(0.78, 2.1), Vector2(0.5, 2.6), Vector2(0.33, 3.0), Vector2(0.33, 4.35)]
	var hood: MeshInstance3D = _mi(ProcMesh.lathe(hp, 4), brick, Vector3(x, 0.0, -1.15), Vector3(0, 45, 0))
	hood.scale = Vector3(1.0, 1.0, 0.95)
	_box(Vector3(1.5, 0.1, 0.06), iron, Vector3(x, 1.88, -0.38))
	# bellows
	var bl: Node3D = Node3D.new(); bl.position = Vector3(x - 1.12, 0.46, -0.52); bl.rotation_degrees = Vector3(0, 12, 0); add_child(bl)
	var wood: ShaderMaterial = Mats.wood(Color(0.22, 0.13, 0.07), Color(0.36, 0.22, 0.11), Vector3(1, 0, 0), Vector3(0, 0, 1), false)
	var lea: ShaderMaterial = Mats.leather(Color(0.2, 0.11, 0.06))
	_box(Vector3(0.9, 0.05, 0.4), wood, Vector3(0, -0.14, 0), Vector3.ZERO, bl)
	bellows_top = Node3D.new(); bellows_top.position = Vector3(0, 0.1, 0); bl.add_child(bellows_top)
	_box(Vector3(0.9, 0.05, 0.4), wood, Vector3(0, 0.0, 0), Vector3.ZERO, bellows_top)
	var folds: Node3D = Node3D.new(); folds.name = "folds"; bl.add_child(folds)
	for i: int in range(5):
		var fb: BoxMesh = BoxMesh.new(); fb.size = Vector3(0.84, 0.05, 0.36)
		_mi(fb, lea, Vector3(0, -0.11 + i * 0.05, 0), Vector3.ZERO, folds)
	bellows_handle = Node3D.new(); bellows_handle.position = Vector3(-0.45, 0.04, 0); bellows_top.add_child(bellows_handle)
	_box(Vector3(0.7, 0.03, 0.04), wood, Vector3(-0.3, 0.0, 0.0), Vector3(0, 0, 8), bellows_handle)
	_mi(ProcMesh.tube([Vector3(0.45, -0.14, 0), Vector3(0.7, -0.05, -0.08), Vector3(0.78, 0.2, -0.28)], [0.03, 0.028, 0.026], 10), iron, Vector3.ZERO, Vector3.ZERO, bl)

func _anvil_station() -> void:
	var stump_prof: Array = [Vector2(0.0, 0.0), Vector2(0.285, 0.0), Vector2(0.30, 0.03), Vector2(0.27, 0.12), Vector2(0.255, 0.3), Vector2(0.265, 0.48), Vector2(0.255, 0.5), Vector2(0.0, 0.5)]
	var bark: ShaderMaterial = Mats.wood(Color(0.15, 0.1, 0.06), Color(0.27, 0.18, 0.1), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 1.0)
	bark.set_shader_parameter("ring_center", Vector3(0, 0.5, 0))
	bark.set_shader_parameter("tex_scale", 1.0)
	_mi(ProcMesh.lathe(stump_prof, 36), bark, Vector3(0, 0, 0))
	var iron: ShaderMaterial = Mats.metal(Color(0.20, 0.215, 0.24), 0.05, 0.385, 0.6, 0.93, 1.0)
	var anv: Node3D = Node3D.new(); anv.position = Vector3(0, 0.5, 0); add_child(anv)
	var body: PackedVector2Array = PackedVector2Array([Vector2(-0.20, 0.0), Vector2(0.20, 0.0), Vector2(0.22, 0.05), Vector2(0.15, 0.09), Vector2(0.115, 0.16), Vector2(0.115, 0.24), Vector2(0.16, 0.285), Vector2(0.40, 0.30), Vector2(0.40, 0.345), Vector2(0.28, 0.355), Vector2(0.28, 0.335), Vector2(-0.30, 0.335), Vector2(-0.30, 0.26), Vector2(-0.15, 0.24), Vector2(-0.115, 0.16), Vector2(-0.15, 0.09), Vector2(-0.22, 0.05)])
	_mi(ProcMesh.extrude(body, 0.105), iron, Vector3.ZERO, Vector3.ZERO, anv)
	_mi(ProcMesh.extrude(ProcMesh.chamfer_rect(0.58, 0.055, 0.006), 0.14), iron, Vector3(-0.01, 0.3625, 0.0), Vector3.ZERO, anv)
	var hprof: Array = [Vector2(0.062, 0.0), Vector2(0.055, 0.10), Vector2(0.04, 0.2), Vector2(0.026, 0.3), Vector2(0.012, 0.38), Vector2(0.0, 0.42)]
	var horn: MeshInstance3D = _mi(ProcMesh.lathe(hprof, 20), iron, Vector3(-0.30, 0.3625, 0.0), Vector3(0, 0, 90), anv)
	horn.scale = Vector3(0.92, 1.0, 1.0)
	var hole: BoxMesh = BoxMesh.new(); hole.size = Vector3(0.026, 0.002, 0.026)
	_mi(hole, Mats.emissive(Color(0.0, 0.0, 0.0), 0.0), Vector3(0.2, 0.391, 0.0), Vector3.ZERO, anv)
	var ph: CylinderMesh = CylinderMesh.new(); ph.top_radius = 0.009; ph.bottom_radius = 0.009; ph.height = 0.002
	_mi(ph, Mats.emissive(Color(0, 0, 0), 0.0), Vector3(0.12, 0.391, 0.0), Vector3.ZERO, anv)
	# iron strap bands on the stump
	for yy: float in [0.08, 0.42]:
		var ring: CylinderMesh = CylinderMesh.new(); ring.top_radius = 0.292 - yy * 0.1; ring.bottom_radius = ring.top_radius; ring.height = 0.035
		_mi(ring, Mats.metal(Color(0.12, 0.12, 0.13), 0.35, -100.0, 0.9), Vector3(0, yy, 0))

func _quench_station() -> void:
	var x: float = 2.45
	var wood: ShaderMaterial = Mats.wood(Color(0.20, 0.12, 0.07), Color(0.36, 0.22, 0.11), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 1.0, 0.1)
	var prof: Array = [Vector2(0.0, 0.0), Vector2(0.255, 0.0), Vector2(0.265, 0.06), Vector2(0.30, 0.4), Vector2(0.27, 0.8), Vector2(0.272, 0.85), Vector2(0.245, 0.85), Vector2(0.245, 0.8), Vector2(0.27, 0.4), Vector2(0.24, 0.06), Vector2(0.0, 0.06)]
	_mi(ProcMesh.lathe(prof, 36), wood, Vector3(x, 0.0, 0.0))
	var hoop: Mesh
	for yy: float in [0.08, 0.28, 0.62, 0.78]:
		var t: TorusMesh = TorusMesh.new()
		var r: float = lerpf(0.262, 0.30, 1.0 - absf(yy - 0.4) / 0.4 * 0.7) if yy < 0.9 else 0.27
		var rr: float = 0.258 + 0.045 * (1.0 - pow((yy - 0.4) / 0.45, 2.0))
		t.inner_radius = rr + 0.002; t.outer_radius = rr + 0.012; t.rings = 36; t.ring_segments = 6
		var hm: MeshInstance3D = _mi(t, Mats.metal(Color(0.15, 0.15, 0.16), 0.3, -100.0, 0.9), Vector3(x, yy, 0.0))
		hm.scale = Vector3(1, 1.8, 1)
	water_mat = Mats.shader_mat("res://shaders/water.gdshader", {"centre": Vector2(0, 0)})
	quench_mat = water_mat
	var wd: CylinderMesh = CylinderMesh.new(); wd.top_radius = 0.246; wd.bottom_radius = 0.246; wd.height = 0.004; wd.radial_segments = 48
	_mi(wd, water_mat, Vector3(x, 0.75, 0.0))
	# bucket and ladle
	var bp: Array = [Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.15, 0.26), Vector2(0.145, 0.26), Vector2(0.105, 0.012), Vector2(0.0, 0.012)]
	_mi(ProcMesh.lathe(bp, 24), Mats.metal(Color(0.3, 0.3, 0.32), 0.45, -100.0, 0.9), Vector3(x + 0.62, 0.0, 0.18))

func _grind_station() -> void:
	var x: float = 3.55
	var wood: ShaderMaterial = Mats.wood(Color(0.2, 0.12, 0.07), Color(0.35, 0.22, 0.11), Vector3(0, 1, 0), Vector3(1, 0, 0), false)
	var iron: ShaderMaterial = Mats.metal(Color(0.16, 0.16, 0.18), 0.25, -100.0, 0.8)
	var stone: ShaderMaterial = Mats.room(3, Color(0.50, 0.46, 0.40), Color(0.62, 0.58, 0.5), Color(0.3, 0.28, 0.25), 2.0, false, {"bump_h": 0.004, "soot": 0.0})
	for sx: float in [-0.34, 0.34]:
		_box(Vector3(0.09, 0.95, 0.1), wood, Vector3(x + sx, 0.475, -0.02))
	_box(Vector3(0.82, 0.07, 0.34), wood, Vector3(x, 0.18, -0.02))
	_box(Vector3(0.82, 0.06, 0.1), wood, Vector3(x, 0.92, -0.02))
	wheel = Node3D.new(); wheel.position = Vector3(x, 0.9, -0.02); add_child(wheel)
	var wp: Array = [Vector2(0.0, -0.045), Vector2(0.3, -0.045), Vector2(0.305, -0.04), Vector2(0.305, 0.04), Vector2(0.3, 0.045), Vector2(0.0, 0.045)]
	_mi(ProcMesh.lathe(wp, 48), stone, Vector3.ZERO, Vector3(90, 0, 0), wheel)
	var ax: CylinderMesh = CylinderMesh.new(); ax.top_radius = 0.02; ax.bottom_radius = 0.02; ax.height = 0.9
	_mi(ax, iron, Vector3.ZERO, Vector3(90, 0, 0), wheel)
	_box(Vector3(0.28, 0.02, 0.02), iron, Vector3(0.14, 0.0, 0.1), Vector3.ZERO, wheel)
	# water trough
	_box(Vector3(0.7, 0.14, 0.32), wood, Vector3(x, 0.55, -0.02))
	var wtr: BoxMesh = BoxMesh.new(); wtr.size = Vector3(0.62, 0.004, 0.24)
	_mi(wtr, Mats.shader_mat("res://shaders/water.gdshader", {}), Vector3(x, 0.617, -0.02))

func _handle_station() -> void:
	var x: float = 4.75
	var wood: ShaderMaterial = Mats.wood(Color(0.24, 0.15, 0.08), Color(0.42, 0.27, 0.14), Vector3(1, 0, 0), Vector3(0, 0, 1), false, 1.0, 0.16)
	var leg: ShaderMaterial = Mats.wood(Color(0.2, 0.12, 0.07), Color(0.34, 0.21, 0.1), Vector3(0, 1, 0), Vector3(1, 0, 0), false)
	var iron: ShaderMaterial = Mats.metal(Color(0.17, 0.17, 0.19), 0.2, -100.0, 0.8)
	_box(Vector3(1.4, 0.07, 0.7), wood, Vector3(x, 0.8, 0.0))
	for sx: float in [-0.62, 0.62]:
		for sz: float in [-0.27, 0.27]:
			_box(Vector3(0.08, 0.77, 0.08), leg, Vector3(x + sx, 0.385, sz))
	_box(Vector3(1.3, 0.1, 0.03), leg, Vector3(x, 0.55, 0.28))
	_box(Vector3(1.3, 0.1, 0.03), leg, Vector3(x, 0.55, -0.28))
	# vise
	_box(Vector3(0.14, 0.12, 0.16), iron, Vector3(x - 0.55, 0.9, -0.12))
	_box(Vector3(0.03, 0.14, 0.15), iron, Vector3(x - 0.62, 0.95, -0.12))
	_mi(ProcMesh.tube([Vector3(x - 0.48, 0.9, -0.12), Vector3(x - 0.3, 0.9, -0.12)], [0.013, 0.013], 8), iron, Vector3.ZERO)
	# files, mallet, jar, lamp
	for i: int in range(3):
		_box(Vector3(0.3, 0.012, 0.03), iron, Vector3(x + 0.32, 0.842 + i * 0.012, -0.2 + i * 0.07), Vector3(0, 8 * i - 8, 0))
	var jar: Array = [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.06), Vector2(0.045, 0.13), Vector2(0.03, 0.15), Vector2(0.04, 0.17), Vector2(0.0, 0.17)]
	_mi(ProcMesh.lathe(jar, 20), Mats.room(3, Color(0.34, 0.2, 0.12), Color(0.5, 0.3, 0.18), Color(0.12, 0.07, 0.05), 1.0, false, {"soot": 0.0}), Vector3(x + 0.55, 0.835, 0.2))
	var lamp: Node3D = Node3D.new(); lamp.position = Vector3(x + 0.1, 0.835, -0.22); add_child(lamp)
	_mi(ProcMesh.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.065, 0.025), Vector2(0.03, 0.06), Vector2(0.0, 0.065)], 16), Mats.metal(Color(0.5, 0.36, 0.14), 0.0, -100.0, 0.5, 0.95), Vector3.ZERO, Vector3.ZERO, lamp)
	var lf: QuadMesh = QuadMesh.new(); lf.size = Vector2(0.05, 0.09); lf.center_offset = Vector3(0, 0.045, 0)
	var lm: MeshInstance3D = _mi(lf, Mats.shader_mat("res://shaders/flame.gdshader", {"seed": 3.1, "intensity": 0.7}), Vector3(0, 0.07, 0), Vector3.ZERO, lamp)
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.append(lm)
	var ll: OmniLight3D = OmniLight3D.new(); ll.light_color = Color(1.0, 0.65, 0.3); ll.light_energy = 0.9; ll.omni_range = 2.4; ll.position = Vector3(0, 0.14, 0)
	lamp.add_child(ll); lantern_lights.append(ll)
	# tang-guard blank rack: small pegs board behind the bench
	_box(Vector3(1.2, 0.08, 0.04), wood, Vector3(x, 1.55, -1.93))

func _wall_decor() -> void:
	var wood: ShaderMaterial = Mats.wood(Color(0.2, 0.12, 0.07), Color(0.36, 0.22, 0.11), Vector3(1, 0, 0), Vector3(0, 1, 0), false, 1.0)
	var iron: ShaderMaterial = Mats.metal(Color(0.15, 0.15, 0.17), 0.2, -100.0, 0.8)
	# tool rack behind the anvil
	_box(Vector3(1.9, 0.07, 0.05), wood, Vector3(0.2, 1.75, -1.95))
	_box(Vector3(1.9, 0.07, 0.05), wood, Vector3(0.2, 1.35, -1.95))
	for i: int in range(5):
		var t: Node3D = Tools.tongs()
		t.position = Vector3(-0.55 + i * 0.22, 1.72 - 0.02, -1.88)
		t.rotation_degrees = Vector3(0, 0, 90 + i * 2)
		t.scale = Vector3(1.0, 1.0, 1.0)
		add_child(t)
	for i: int in range(3):
		var h: Node3D = Tools.hammer()
		h.position = Vector3(0.62 + i * 0.22, 1.34, -1.86)
		h.rotation_degrees = Vector3(0, 0, 0)
		add_child(h)
	# shelf with jars near the window
	_box(Vector3(1.4, 0.05, 0.3), wood, Vector3(-3.9, 1.5, -1.8))
	var jar: Array = [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.075, 0.08), Vector2(0.055, 0.17), Vector2(0.035, 0.2), Vector2(0.05, 0.22), Vector2(0.0, 0.22)]
	var jm: ShaderMaterial = Mats.room(3, Color(0.3, 0.19, 0.12), Color(0.46, 0.3, 0.2), Color(0.1, 0.06, 0.05), 1.0, false, {"soot": 0.0})
	for i: int in range(5):
		_mi(ProcMesh.lathe(jar, 18), jm, Vector3(-4.45 + i * 0.22, 1.525, -1.78))
	# crates, sacks, coal pile
	var crate: ShaderMaterial = Mats.wood(Color(0.24, 0.15, 0.08), Color(0.42, 0.28, 0.15), Vector3(1, 0, 0), Vector3(0, 1, 0), true, 1.0, 0.12)
	_box(Vector3(0.6, 0.5, 0.5), crate, Vector3(7.0, 0.25, -1.5), Vector3(0, 12, 0))
	_box(Vector3(0.5, 0.4, 0.5), crate, Vector3(7.1, 0.7, -1.45), Vector3(0, -8, 0))
	var sack: Array = [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.26, 0.14), Vector2(0.24, 0.4), Vector2(0.15, 0.62), Vector2(0.07, 0.7), Vector2(0.0, 0.7)]
	_mi(ProcMesh.lathe(sack, 20), Mats.cloth(Color(0.42, 0.34, 0.22)), Vector3(-4.3, 0.0, -1.5))
	_mi(ProcMesh.lathe(sack, 20), Mats.cloth(Color(0.36, 0.28, 0.18)), Vector3(-4.0, 0.0, -1.62), Vector3(0, 40, 0))
	var pile: MultiMesh = MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	var sph: SphereMesh = SphereMesh.new(); sph.radial_segments = 6; sph.rings = 3; sph.radius = 0.5; sph.height = 1.0
	pile.mesh = sph; pile.instance_count = 140
	var rng: RandomNumberGenerator = RandomNumberGenerator.new(); rng.seed = 11
	for i: int in range(140):
		var a: float = rng.randf() * TAU; var r: float = sqrt(rng.randf()) * 0.5
		var hh: float = 0.34 * (1.0 - r / 0.5)
		var b: Basis = Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, rng.randf() * 3)).scaled(Vector3(rng.randf_range(0.05, 0.1), rng.randf_range(0.04, 0.08), rng.randf_range(0.05, 0.1)))
		pile.set_instance_transform(i, Transform3D(b, Vector3(-2.2 + cos(a) * r, 0.03 + hh * rng.randf_range(0.7, 1.0), -1.45 + sin(a) * r * 0.8)))
	var pm: MultiMeshInstance3D = MultiMeshInstance3D.new(); pm.multimesh = pile
	var cm: StandardMaterial3D = StandardMaterial3D.new(); cm.albedo_color = Color(0.03, 0.03, 0.032); cm.roughness = 0.45; cm.metallic = 0.2
	pm.material_override = cm; add_child(pm)
	# hanging lanterns on chains
	for lx: float in [0.9, -3.3, 3.2, 5.6]:
		var ln: Node3D = Node3D.new(); ln.position = Vector3(lx, 3.0, -0.2); add_child(ln); lantern_nodes.append(ln)
		_mi(ProcMesh.tube([Vector3(0, 1.0, 0), Vector3(0, 0.0, 0)], [0.006, 0.006], 6), iron, Vector3.ZERO, Vector3.ZERO, ln)
		_mi(ProcMesh.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.09, 0.03), Vector2(0.09, 0.2), Vector2(0.05, 0.24), Vector2(0.0, 0.26)], 6), iron, Vector3(0, -0.28, 0), Vector3.ZERO, ln)
		var glass: CylinderMesh = CylinderMesh.new(); glass.top_radius = 0.06; glass.bottom_radius = 0.06; glass.height = 0.17; glass.radial_segments = 8
		_mi(glass, Mats.emissive(Color(1.0, 0.7, 0.3), 3.0), Vector3(0, -0.2, 0), Vector3.ZERO, ln)
		var l: OmniLight3D = OmniLight3D.new(); l.light_color = Color(1.0, 0.68, 0.34); l.light_energy = 1.6; l.omni_range = 5.0; l.position = Vector3(0, -0.2, 0.1)
		ln.add_child(l); lantern_lights.append(l)

func _lights_and_fx() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 2.1
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	sun.shadow_bias = 0.03
	sun.shadow_blur = 1.6
	add_child(sun)
	sun.global_transform = Transform3D(Basis.looking_at(Vector3(0.28, -0.52, 0.8).normalized(), Vector3.UP), Vector3.ZERO)
	for kx: float in [-2.65, 0.0, 1.2, 2.45, 3.55, 4.75]:
		var sp: SpotLight3D = SpotLight3D.new()
		sp.light_color = Color(1.0, 0.92, 0.8); sp.light_energy = 5.0; sp.spot_range = 4.0; sp.spot_angle = 38.0; sp.spot_attenuation = 0.8
		sp.shadow_enabled = (kx == 0.0)
		sp.position = Vector3(kx + 0.1, 2.6, 1.3)
		add_child(sp)
		sp.look_at(Vector3(kx, 0.85, 0.0), Vector3.UP)
	hearth_light = OmniLight3D.new()
	hearth_light.light_color = Color(1.0, 0.45, 0.12)
	hearth_light.light_energy = 3.0
	hearth_light.omni_range = 4.5
	hearth_light.shadow_enabled = true
	hearth_light.position = Vector3(-1.35, 1.25, 0.1)
	add_child(hearth_light)
	for x: float in [-2.65, -1.35, 0.0, 1.2, 2.45, 3.55, 4.75, 6.1]:
		var fl: OmniLight3D = OmniLight3D.new()
		fl.light_color = Color(1.0, 0.86, 0.7); fl.light_energy = 1.1; fl.omni_range = 3.4
		fl.position = Vector3(x, 1.95, 1.2)
		add_child(fl)
	anvil_sparks = FX.sparks(90, true, 0.75, Vector2(1.5, 4.5), 80.0)
	add_child(anvil_sparks)
	grind_sparks = FX.sparks(120, false, 0.45, Vector2(1.5, 3.8), 28.0)
	add_child(grind_sparks)
	quench_steam = FX.puffs(36, 1.8, Color(0.86, 0.9, 0.93), 0.12, 0.5, Vector2(0.5, 1.1), 22.0, Vector3(0, 0.25, 0), 0.5)
	quench_steam.one_shot = true; quench_steam.explosiveness = 0.55
	quench_steam.position = Vector3(2.45, 0.78, 0)
	add_child(quench_steam)
	quench_bubbles = FX.sparks(30, true, 0.6, Vector2(0.3, 0.9), 60.0)
	forge_embers = FX.sparks(14, false, 2.2, Vector2(0.3, 0.9), 30.0)
	forge_embers.position = Vector3(-1.35, 0.9, 0.0)
	forge_embers.emitting = true
	add_child(forge_embers)
	forge_smoke = FX.puffs(26, 3.2, Color(0.2, 0.19, 0.19), 0.12, 0.55, Vector2(0.35, 0.7), 14.0, Vector3(0, 0.15, 0), 0.32, 0.0, Vector3(0.3, 0.0, 0.12))
	forge_smoke.position = Vector3(-1.35, 0.95, -0.1)
	forge_smoke.emitting = true
	add_child(forge_smoke)
	add_child(FX.motes(Vector3(1.6, 1.4, 1.6)))
	get_child(get_child_count() - 1).position = Vector3(0.0, 1.5, 0.3)
	# window light shafts
	for w: float in [-2.0, 2.0, 4.85]:
		var shaft: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new(); qm.size = Vector2(1.1, 4.4)
		shaft.mesh = qm
		shaft.material_override = Mats.shader_mat("res://shaders/lightshaft.gdshader", {"strength": 0.15})
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var d: Vector3 = Vector3(0.28, -0.52, 0.8).normalized()
		shaft.position = Vector3(w, 2.0, -1.9) + d * 2.1
		shaft.basis = Basis.looking_at(Vector3(0, 0, 1), -d * -1.0).scaled(Vector3.ONE)
		shaft.look_at_from_position(Vector3(w, 2.0, -1.9) + d * 2.1, Vector3(w, 2.0, -1.9) + d * 4.2, Vector3.UP)
		shaft.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
		add_child(shaft)

# ---------------------------------------------------------------- runtime
func set_quench_medium(oil: bool) -> void:
	oil_mode = oil
	if oil:
		quench_mat.set_shader_parameter("deep_col", Color(0.05, 0.03, 0.012))
		quench_mat.set_shader_parameter("shallow_col", Color(0.16, 0.09, 0.03))
	else:
		quench_mat.set_shader_parameter("deep_col", Color(0.025, 0.07, 0.075))
		quench_mat.set_shader_parameter("shallow_col", Color(0.09, 0.20, 0.20))

func pump_bellows() -> void:
	_bellows_squash = 1.0

func disturb_water(a: float = 1.0) -> void:
	_disturb = a

func update(delta: float, furnace_temp: float, airflow: float, fuel: float, crucible_temp: float, melt_temp: float, pour_ratio: float, pouring: bool, grinding: bool) -> void:
	_t += delta
	var heat: float = clampf((furnace_temp - 300.0) / 1000.0, 0.0, 1.0) * (1.0 if fuel > 0.0 else 0.2)
	coal_mat.set_shader_parameter("heat", 0.25 + heat * 0.9)
	hearth_light.light_energy = 0.6 + heat * 2.4 + sin(_t * 13.0) * 0.15 + sin(_t * 7.3) * 0.1
	hearth_light.light_color = Color(1.0, 0.36 + 0.2 * heat, 0.1)
	var fi: float = clampf(0.25 + heat * 0.8 + airflow * 0.4, 0.15, 1.2) * (1.0 if fuel > 0.0 else 0.2)
	for f: MeshInstance3D in flames:
		(f.material_override as ShaderMaterial).set_shader_parameter("intensity", fi)
		f.scale = Vector3.ONE * (0.8 + fi * 0.7)
	forge_smoke.emitting = fuel > 0.0
	forge_embers.amount_ratio = clampf(0.15 + airflow, 0.0, 1.0)
	_bellows_squash = maxf(0.0, _bellows_squash - delta * 2.6)
	var sq: float = sin(_bellows_squash * PI)
	bellows_top.position.y = 0.1 - sq * 0.12 if _bellows_squash > 0.0 else 0.1
	bellows_top.position.y = lerpf(0.1, -0.02, sq)
	bellows_handle.rotation.z = -sq * 0.25
	furnace_mouth.emission_energy_multiplier = 1.6 + clampf(crucible_temp / melt_temp, 0.0, 1.0) * 2.4 + sin(_t * 9.0) * 0.2
	var mt: float = clampf((crucible_temp - 900.0) / (melt_temp - 900.0), 0.0, 1.0)
	crucible_glow.emission_energy_multiplier = mt * 3.0
	mold_glow.emission_energy_multiplier = pour_ratio * 3.5
	molten_stream.visible = pouring
	for i: int in range(lantern_nodes.size()):
		lantern_nodes[i].rotation.z = sin(_t * 0.8 + i * 2.0) * 0.025
	for i: int in range(lantern_lights.size()):
		lantern_lights[i].light_energy = 1.4 + sin(_t * 9.0 + i * 3.0) * 0.14 + sin(_t * 5.3 + i) * 0.1
	if wheel != null:
		wheel.rotate_z(-(9.0 if grinding else 3.0) * delta)
	_disturb = maxf(0.0, _disturb - delta * 0.5)
	water_mat.set_shader_parameter("disturb", _disturb)
	grind_sparks.emitting = grinding
