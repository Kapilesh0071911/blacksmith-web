class_name FX
extends RefCounted
## Particle system builders. All effects are procedural (no image assets).

static func _curve_tex(pts: Array) -> CurveTexture:
	var c: Curve = Curve.new()
	for p: Vector2 in pts:
		c.add_point(p)
	var t: CurveTexture = CurveTexture.new()
	t.curve = c
	return t

static func _ramp(cols: Array, offs: Array) -> GradientTexture1D:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	g.colors = PackedColorArray(cols)
	var t: GradientTexture1D = GradientTexture1D.new()
	t.gradient = g
	return t

static func sparks(amount: int = 60, one_shot: bool = true, life: float = 0.7, speed: Vector2 = Vector2(1.2, 4.0), spread: float = 70.0) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.95 if one_shot else 0.0
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = Vector3(0, -9.0, 0)
	pm.damping_min = 0.2
	pm.damping_max = 0.8
	pm.particle_flag_align_y = true
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color_ramp = _ramp([Color(1, 0.95, 0.65, 1), Color(1, 0.5, 0.1, 1), Color(0.8, 0.12, 0.02, 0.0)], [0.0, 0.45, 1.0])
	p.process_material = pm
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.0035, 0.032, 0.0035)
	bm.material = Mats.shader_mat("res://shaders/spark.gdshader", {"boost": 4.0})
	p.draw_pass_1 = bm
	return p

static func puffs(amount: int, life: float, tint: Color, size0: float, size1: float, vel: Vector2, spread: float, gravity: Vector3, alpha: float = 0.5, lit: float = 0.0, box: Vector3 = Vector3.ZERO) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = gravity
	pm.scale_min = size0
	pm.scale_max = size0 * 1.4
	pm.scale_curve = _curve_tex([Vector2(0, 0.35), Vector2(1, size1 / maxf(size0, 0.001))])
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)], [0.0, 0.18, 1.0])
	if box != Vector3.ZERO:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = box
	p.process_material = pm
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = Mats.shader_mat("res://shaders/puff.gdshader", {"tint": tint, "alpha_mul": alpha, "lit": lit})
	p.draw_pass_1 = q
	return p

static func motes(extent: Vector3) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emitting = true
	p.local_coords = false
	p.visibility_aabb = AABB(-extent, extent * 2.0)
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extent
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.05
	pm.gravity = Vector3(0.002, 0.004, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = _ramp([Color(1, 0.9, 0.7, 0), Color(1, 0.9, 0.7, 0.9), Color(1, 0.9, 0.7, 0)], [0.0, 0.5, 1.0])
	p.process_material = pm
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1, 1, 1, 0.8)
	q.material = mat
	p.draw_pass_1 = q
	return p
