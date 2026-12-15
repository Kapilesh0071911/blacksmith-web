class_name WorkshopExtras
extends RefCounted
## Extra stations (filing bench, display stand) and the dressing that makes the smithy feel lived in.

static func _mi(ws: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	(parent if parent != null else ws).add_child(m)
	return m

static func _box(ws: Node3D, size: Vector3, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	return _mi(ws, b, mat, pos, rot_deg, parent)

static func build(ws: Workshop) -> void:
	_shape_bench(ws)
	_display_stand(ws)
	_floor_dressing(ws)
	_props(ws)

# ------------------------------------------------------------------ filing bench
static func _shape_bench(ws: Workshop) -> void:
	var x: float = 1.2
	var wood: ShaderMaterial = Mats.wood(Color(0.24, 0.15, 0.08), Color(0.42, 0.27, 0.14), Vector3(1, 0, 0), Vector3(0, 0, 1), false, 1.0, 0.16)
	var leg: ShaderMaterial = Mats.wood(Color(0.2, 0.12, 0.07), Color(0.34, 0.21, 0.1), Vector3(0, 1, 0), Vector3(1, 0, 0), false)
	var iron: ShaderMaterial = Mats.metal(Color(0.16, 0.16, 0.18), 0.2, -100.0, 0.8)
	_box(ws, Vector3(1.35, 0.07, 0.7), wood, Vector3(x, 0.8, 0.0))
	for sx: float in [-0.6, 0.6]:
		for sz: float in [-0.27, 0.27]:
			_box(ws, Vector3(0.08, 0.77, 0.08), leg, Vector3(x + sx, 0.385, sz))
	_box(ws, Vector3(1.25, 0.1, 0.03), leg, Vector3(x, 0.5, 0.28))
	_box(ws, Vector3(1.25, 0.1, 0.03), leg, Vector3(x, 0.5, -0.28))
	# big leg vise bolted to the left end
	_box(ws, Vector3(0.1, 0.16, 0.2), iron, Vector3(x - 0.62, 0.9, 0.0))
	_box(ws, Vector3(0.03, 0.2, 0.2), iron, Vector3(x - 0.5, 0.93, 0.0))
	_mi(ws, ProcMesh.tube([Vector3(x - 0.5, 0.9, 0.0), Vector3(x - 0.34, 0.9, 0.0)], [0.014, 0.014], 8), iron, Vector3.ZERO)
	_mi(ws, ProcMesh.tube([Vector3(x - 0.34, 0.9, -0.09), Vector3(x - 0.34, 0.9, 0.09)], [0.012, 0.012], 8), iron, Vector3.ZERO)
	# hold-down clamps and a scribing square
	_box(ws, Vector3(0.05, 0.03, 0.05), iron, Vector3(x - 0.3, 0.852, 0.07))
	_box(ws, Vector3(0.05, 0.03, 0.05), iron, Vector3(x - 0.3, 0.852, -0.07))
	# rack of files hanging above
	_box(ws, Vector3(0.9, 0.04, 0.03), wood, Vector3(x, 1.5, -1.92))
	for i: int in range(6):
		var f: Node3D = Tools.file(0.26)
		f.position = Vector3(x - 0.4 + i * 0.16, 1.5 - 0.02, -1.88)
		f.rotation_degrees = Vector3(0, 0, -90 + (i % 3) * 3)
		ws.add_child(f)
	# jar of filings + brush
	var jar: Array = [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.06), Vector2(0.045, 0.12), Vector2(0.0, 0.12)]
	_mi(ws, ProcMesh.lathe(jar, 16), Mats.room(3, Color(0.2, 0.2, 0.22), Color(0.3, 0.3, 0.32), Color(0.1, 0.1, 0.1), 1.0, false, {"soot": 0.0}), Vector3(x + 0.55, 0.835, -0.2))
	# filing dust
	var dust: GPUParticles3D = FX.puffs(24, 0.9, Color(0.5, 0.5, 0.52), 0.015, 0.04, Vector2(0.05, 0.2), 60.0, Vector3(0, -0.1, 0), 0.4)
	dust.position = Vector3(x, 0.86, 0.0)
	dust.emitting = false
	ws.add_child(dust)
	ws.file_dust = dust

# ------------------------------------------------------------------ display stand
static func _display_stand(ws: Workshop) -> void:
	var x: float = 6.1
	var wood: ShaderMaterial = Mats.wood(Color(0.17, 0.1, 0.06), Color(0.3, 0.19, 0.1), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 1.0)
	var cloth: ShaderMaterial = Mats.cloth(Color(0.2, 0.03, 0.04))
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.65, 0.25); gold.metallic = 0.95; gold.roughness = 0.3
	var prof: Array = [Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.4, 0.05), Vector2(0.34, 0.1), Vector2(0.24, 0.16), Vector2(0.2, 0.3), Vector2(0.24, 0.5), Vector2(0.2, 0.62), Vector2(0.3, 0.72), Vector2(0.44, 0.78), Vector2(0.44, 0.84), Vector2(0.0, 0.84)]
	_mi(ws, ProcMesh.lathe(prof, 40), wood, Vector3(x, 0.0, 0.0))
	ws.turntable = Node3D.new()
	ws.turntable.position = Vector3(x, 0.84, 0.0)
	ws.add_child(ws.turntable)
	var disc: CylinderMesh = CylinderMesh.new(); disc.top_radius = 0.42; disc.bottom_radius = 0.42; disc.height = 0.03; disc.radial_segments = 48
	_mi(ws, disc, cloth, Vector3(0, 0.015, 0), Vector3.ZERO, ws.turntable)
	var rim: TorusMesh = TorusMesh.new(); rim.inner_radius = 0.41; rim.outer_radius = 0.43; rim.rings = 48; rim.ring_segments = 6
	_mi(ws, rim, gold, Vector3(0, 0.03, 0), Vector3.ZERO, ws.turntable)
	# cradle pegs on the turntable
	# backdrop banner + sconces
	var banner: MeshInstance3D = _box(ws, Vector3(1.5, 2.1, 0.03), cloth, Vector3(x, 1.75, -1.9))
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(ws, Vector3(1.62, 0.06, 0.05), gold, Vector3(x, 2.84, -1.88))
	_box(ws, Vector3(1.5, 0.05, 0.035), gold, Vector3(x, 0.74, -1.89))
	for sx: float in [-0.95, 0.95]:
		var sc: Node3D = Node3D.new(); sc.position = Vector3(x + sx, 1.9, -1.86); ws.add_child(sc)
		_box(ws, Vector3(0.05, 0.18, 0.05), Mats.metal(Color(0.15, 0.15, 0.17), 0.1, -100.0, 0.8), Vector3(0, -0.1, 0), Vector3.ZERO, sc)
		var q: QuadMesh = QuadMesh.new(); q.size = Vector2(0.08, 0.14); q.center_offset = Vector3(0, 0.07, 0)
		var fm: MeshInstance3D = _mi(ws, q, Mats.shader_mat("res://shaders/flame.gdshader", {"seed": 5.0 + sx, "intensity": 0.8}), Vector3(0, 0.0, 0.05), Vector3.ZERO, sc)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ws.flames.append(fm)
		var l: OmniLight3D = OmniLight3D.new(); l.light_color = Color(1.0, 0.7, 0.35); l.light_energy = 1.2; l.omni_range = 3.0; l.position = Vector3(0, 0.15, 0.2)
		sc.add_child(l); ws.lantern_lights.append(l)
	ws.display_spot = SpotLight3D.new()
	ws.display_spot.light_color = Color(1.0, 0.94, 0.84)
	ws.display_spot.light_energy = 0.0
	ws.display_spot.spot_range = 5.0; ws.display_spot.spot_angle = 26.0; ws.display_spot.spot_attenuation = 0.6
	ws.display_spot.shadow_enabled = true
	ws.display_spot.position = Vector3(x + 0.2, 3.1, 1.1)
	ws.add_child(ws.display_spot)
	ws.display_spot.look_at(Vector3(x, 0.9, 0.0), Vector3.UP)

# ------------------------------------------------------------------ floor clutter
static func _floor_dressing(ws: Workshop) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	# soot and ash patches
	var patches: Array = [[-1.35, 0.55, 1.5, 0.8, 0.8], [0.0, 0.1, 1.3, 1.0, 0.6], [-1.9, 0.9, 1.0, 0.5, 0.5], [2.45, 0.7, 1.0, 0.8, 0.45], [3.55, 0.7, 0.9, 0.4, 0.5], [-2.65, 0.6, 1.2, 0.6, 0.6]]
	for pa: Array in patches:
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(float(pa[2]), float(pa[2]) * 0.8)
		var m: ShaderMaterial = Mats.shader_mat("res://shaders/soot.gdshader", {"opacity": float(pa[4]), "seed": rng.randf() * 10.0})
		var mi: MeshInstance3D = _mi(ws, q, m, Vector3(float(pa[0]), 0.005, float(pa[1])), Vector3(-90, rng.randf() * 360.0, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# puddles by the quench barrel
	for pu: Array in [[2.0, 0.55, 0.28], [2.75, 0.5, 0.2]]:
		var cy: CylinderMesh = CylinderMesh.new(); cy.top_radius = float(pu[2]); cy.bottom_radius = float(pu[2]); cy.height = 0.003; cy.radial_segments = 24
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = Color(0.05, 0.045, 0.04); pmat.roughness = 0.04; pmat.metallic = 0.0; pmat.metallic_specular = 1.0
		var pm: MeshInstance3D = _mi(ws, cy, pmat, Vector3(float(pu[0]), 0.006, float(pu[1])))
		pm.scale = Vector3(1.4, 1.0, 0.8)
	# hammer-scale flakes around the anvil and hearth
	var fl: MultiMesh = MultiMesh.new()
	fl.transform_format = MultiMesh.TRANSFORM_3D
	var fb: BoxMesh = BoxMesh.new(); fb.size = Vector3(1, 0.4, 1)
	fl.mesh = fb; fl.instance_count = 260
	for i: int in range(260):
		var cx: float = rng.randf_range(-0.9, 0.9) if i % 3 != 0 else rng.randf_range(-2.2, -0.5)
		var cz: float = rng.randf_range(-0.5, 0.8)
		var sz: float = rng.randf_range(0.006, 0.026)
		var b: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sz, sz, sz * rng.randf_range(0.6, 1.4)))
		fl.set_instance_transform(i, Transform3D(b, Vector3(cx, 0.008, cz)))
	var fm: MultiMeshInstance3D = MultiMeshInstance3D.new(); fm.multimesh = fl
	var fmat: StandardMaterial3D = StandardMaterial3D.new(); fmat.albedo_color = Color(0.05, 0.05, 0.06); fmat.metallic = 0.6; fmat.roughness = 0.5
	fm.material_override = fmat
	ws.add_child(fm)
	# loose straw along the walls
	var st: MultiMesh = MultiMesh.new()
	st.transform_format = MultiMesh.TRANSFORM_3D
	var sb: BoxMesh = BoxMesh.new(); sb.size = Vector3(0.22, 0.004, 0.004)
	st.mesh = sb; st.instance_count = 200
	for i: int in range(200):
		var sx: float = rng.randf_range(-5.0, 7.0)
		var sz2: float = rng.randf_range(-1.9, -0.9) if i % 2 == 0 else rng.randf_range(-1.9, 2.4)
		st.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(sx, 0.007 + rng.randf() * 0.01, sz2)))
	var sm: MultiMeshInstance3D = MultiMeshInstance3D.new(); sm.multimesh = st
	var smat: StandardMaterial3D = StandardMaterial3D.new(); smat.albedo_color = Color(0.55, 0.45, 0.2); smat.roughness = 0.9
	sm.material_override = smat
	ws.add_child(sm)

# ------------------------------------------------------------------ props
static func _props(ws: Workshop) -> void:
	var wood: ShaderMaterial = Mats.wood(Color(0.2, 0.12, 0.07), Color(0.36, 0.22, 0.11), Vector3(1, 0, 0), Vector3(0, 1, 0), false, 1.0)
	var iron: ShaderMaterial = Mats.metal(Color(0.15, 0.15, 0.17), 0.3, -100.0, 0.8)
	# horseshoe board
	_box(ws, Vector3(1.3, 0.5, 0.04), wood, Vector3(3.4, 2.2, -1.96))
	for i: int in range(6):
		var h: Node3D = Tools.horseshoe()
		h.position = Vector3(2.9 + i * 0.2, 2.2 + (0.08 if i % 2 == 0 else -0.08), -1.9)
		h.rotation_degrees = Vector3(0, 0, 180 if i % 3 == 0 else 0)
		ws.add_child(h)
	# finished swords on pegs
	_box(ws, Vector3(1.0, 0.04, 0.05), wood, Vector3(3.4, 1.55, -1.95))
	_box(ws, Vector3(1.0, 0.04, 0.05), wood, Vector3(3.4, 1.15, -1.95))
	for i: int in range(3):
		var sw: Node3D = Tools.sword_prop(0.52 - i * 0.08, 0.02 + i * 0.002, i != 1)
		sw.position = Vector3(3.15, 1.55 - 0.02 - i * 0.14, -1.91)
		sw.rotation_degrees = Vector3(0, 0, 0)
		if i == 2:
			sw.position = Vector3(3.2, 1.19, -1.91)
		sw.position.y = 1.52 - i * 0.12 if i < 2 else 1.2
		ws.add_child(sw)
	# oil barrel + lid
	var bp: Array = [Vector2(0.0, 0.0), Vector2(0.23, 0.0), Vector2(0.26, 0.05), Vector2(0.285, 0.3), Vector2(0.26, 0.58), Vector2(0.255, 0.6), Vector2(0.0, 0.6)]
	_mi(ws, ProcMesh.lathe(bp, 28), Mats.wood(Color(0.14, 0.09, 0.05), Color(0.26, 0.17, 0.09), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 1.0, 0.09), Vector3(2.95, 0.0, -1.05))
	for yy: float in [0.12, 0.48]:
		var t: TorusMesh = TorusMesh.new(); t.inner_radius = 0.27; t.outer_radius = 0.285; t.rings = 28; t.ring_segments = 6
		_mi(ws, t, Mats.metal(Color(0.14, 0.14, 0.15), 0.4, -100.0, 0.9), Vector3(2.95, yy, -1.05)).scale = Vector3(1, 1.9, 1)
	# charcoal basket
	var basket: Array = [Vector2(0.0, 0.0), Vector2(0.22, 0.0), Vector2(0.27, 0.15), Vector2(0.3, 0.32), Vector2(0.285, 0.34), Vector2(0.255, 0.32), Vector2(0.22, 0.14), Vector2(0.0, 0.03)]
	_mi(ws, ProcMesh.lathe(basket, 24), Mats.room(2, Color(0.35, 0.24, 0.1), Color(0.5, 0.36, 0.16), Color(0.15, 0.1, 0.05), 6.0, false, {"grain_axis": Vector3(0, 1, 0), "across_axis": Vector3(1, 0, 0), "bump_h": 0.004, "soot": 0.2}), Vector3(-0.35, 0.0, -1.3))
	var cm: MultiMesh = MultiMesh.new(); cm.transform_format = MultiMesh.TRANSFORM_3D
	var sph: SphereMesh = SphereMesh.new(); sph.radius = 0.5; sph.height = 1.0; sph.radial_segments = 6; sph.rings = 3
	cm.mesh = sph; cm.instance_count = 60
	var rng: RandomNumberGenerator = RandomNumberGenerator.new(); rng.seed = 5
	for i: int in range(60):
		var a: float = rng.randf() * TAU; var r: float = sqrt(rng.randf()) * 0.24
		var b: Basis = Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 3, rng.randf() * 3)).scaled(Vector3(rng.randf_range(0.05, 0.09), rng.randf_range(0.04, 0.07), rng.randf_range(0.05, 0.09)))
		cm.set_instance_transform(i, Transform3D(b, Vector3(-0.35 + cos(a) * r, 0.3 + rng.randf() * 0.04, -1.3 + sin(a) * r)))
	var cmi: MultiMeshInstance3D = MultiMeshInstance3D.new(); cmi.multimesh = cm
	var cmat: StandardMaterial3D = StandardMaterial3D.new(); cmat.albedo_color = Color(0.025, 0.025, 0.028); cmat.roughness = 0.5; cmat.metallic = 0.2
	cmi.material_override = cmat
	ws.add_child(cmi)
	# firewood stack
	var lg: MultiMesh = MultiMesh.new(); lg.transform_format = MultiMesh.TRANSFORM_3D
	var cyl: CylinderMesh = CylinderMesh.new(); cyl.top_radius = 0.5; cyl.bottom_radius = 0.5; cyl.height = 1.0; cyl.radial_segments = 8
	lg.mesh = cyl; lg.instance_count = 30
	var k: int = 0
	for row: int in range(4):
		for col: int in range(7 - row):
			if k >= 30:
				break
			var r2: float = rng.randf_range(0.055, 0.075)
			var bb: Basis = Basis(Vector3(0, 0, 1), PI * 0.5).scaled(Vector3(r2 * 2.0, 0.55, r2 * 2.0))
			lg.set_instance_transform(k, Transform3D(bb, Vector3(-4.6, 0.07 + row * 0.13, -1.7 + (col - (6 - row) * 0.5) * 0.14 + 0.45)))
			k += 1
	lg.visible_instance_count = k
	var lgi: MultiMeshInstance3D = MultiMeshInstance3D.new(); lgi.multimesh = lg
	lgi.material_override = Mats.wood(Color(0.2, 0.13, 0.08), Color(0.36, 0.25, 0.14), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 6.0)
	ws.add_child(lgi)
	# poker / shovel leaning at the hearth
	_mi(ws, ProcMesh.tube([Vector3(-0.72, 0.0, 0.3), Vector3(-0.62, 0.62, 0.0)], [0.011, 0.011], 8), iron, Vector3.ZERO)
	_box(ws, Vector3(0.14, 0.015, 0.16), iron, Vector3(-0.78, 0.03, 0.34), Vector3(-80, 10, 0))
	# hanging leather apron
	_box(ws, Vector3(0.5, 0.8, 0.015), Mats.leather(Color(0.28, 0.17, 0.09)), Vector3(-0.8, 1.5, -1.93))
	_box(ws, Vector3(0.2, 0.18, 0.012), Mats.leather(Color(0.24, 0.14, 0.08)), Vector3(-0.8, 1.7, -1.915))
