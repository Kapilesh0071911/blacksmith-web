class_name Hilt
extends RefCounted
## Procedural handle fittings. Everything is built along the blade's X axis, relative to the billet centre.

static func _mi(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	parent.add_child(m)
	return m

static func metal_mat(col: Color, metallic: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = 0.28
	return m

static func grip_profile(key: String) -> Array:
	var pts: Array = []
	var n: int = 16
	pts.append(Vector2(0.0, -0.5))
	for i: int in range(n + 1):
		var y: float = -0.5 + float(i) / float(n)
		var u: float = y * 2.0   # -1..1
		var r: float = 0.0165
		match key:
			"oval":
				r = 0.0165 * (1.0 + 0.10 * (1.0 - u * u))
			"hourglass":
				r = 0.0165 * (0.80 + 0.40 * u * u)
			"octagon":
				r = 0.0175 * (1.0 - 0.08 * u)
			"swell":
				r = 0.0165 * (0.82 + 0.5 * exp(-pow((u - 0.15) / 0.5, 2.0)))
			"wrapped":
				r = 0.0170
		if i == 0 or i == n:
			r *= 0.9
		pts.append(Vector2(r, y))
	pts.append(Vector2(0.0, 0.5))
	if key == "wrapped":
		pts = [Vector2(0.0, -0.5)]
		var rings: int = 26
		for i: int in range(rings * 2 + 1):
			var y2: float = -0.5 + float(i) / float(rings * 2)
			var ridge: float = 0.0178 if i % 2 == 0 else 0.0158
			var taper: float = 0.94 if (i == 0 or i == rings * 2) else 1.0
			pts.append(Vector2(ridge * taper, y2))
		pts.append(Vector2(0.0, 0.5))
	return pts

# Returns {"root","block","grip","guard","pommel"} nodes (parented to `parent`).
static func build(parent: Node3D, grip_key: String, guard_key: String, pommel_key: String, wood_col: Color, metal_col: Color, metallic: float, total_len_m: float, tang_frac: float) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "Hilt"
	parent.add_child(root)
	var tang_x: float = -total_len_m * 0.5
	var gl: float = maxf(0.07, total_len_m * tang_frac)
	var guard_x: float = tang_x + gl
	var mm: StandardMaterial3D = metal_mat(metal_col, metallic)
	# grip + raw block
	var wood: Material
	if grip_key == "wrapped":
		wood = Mats.leather(wood_col.lerp(Color(0.2, 0.12, 0.07), 0.55))
	else:
		wood = Mats.wood(wood_col * 0.9, wood_col * 1.5, Vector3(1, 0, 0), Vector3(0, 0, 1), false, 3.0)
	var grip: MeshInstance3D = _mi(ProcMesh.lathe(grip_profile(grip_key), 8 if grip_key == "octagon" else 20), wood, root, Vector3(tang_x + (gl - 0.006) * 0.5, 0, 0), Vector3(0, 0, 90))
	grip.scale = Vector3(1.0, gl - 0.006, 0.8 if grip_key != "octagon" else 0.9)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(gl - 0.006, 0.04, 0.036)
	var block: MeshInstance3D = _mi(bm, Mats.wood(wood_col * 0.9, wood_col * 1.5, Vector3(1, 0, 0), Vector3(0, 0, 1), false, 3.0), root, Vector3(tang_x + (gl - 0.006) * 0.5, 0, 0))
	# guard
	var guard: Node3D = Node3D.new()
	guard.position = Vector3(guard_x, 0, 0)
	root.add_child(guard)
	match guard_key:
		"bar":
			var b: BoxMesh = BoxMesh.new(); b.size = Vector3(0.014, 0.024, 0.125)
			_mi(b, mm, guard)
			for sz: float in [-1.0, 1.0]:
				var sp: SphereMesh = SphereMesh.new(); sp.radius = 0.0125; sp.height = 0.025
				_mi(sp, mm, guard, Vector3(0, 0, sz * 0.0625)).scale = Vector3(0.7, 0.95, 0.9)
		"curved":
			var cb: BoxMesh = BoxMesh.new(); cb.size = Vector3(0.016, 0.026, 0.03)
			_mi(cb, mm, guard)
			for sz2: float in [-1.0, 1.0]:
				var pts: Array = []
				var rad: Array = []
				for i: int in range(10):
					var t: float = float(i) / 9.0
					pts.append(Vector3(0.05 * t * t * t + 0.012 * t, 0.0, sz2 * (0.012 + t * 0.075)))
					rad.append(lerpf(0.0105, 0.0055, t))
				_mi(ProcMesh.tube(pts, rad, 10), mm, guard)
		"disc":
			var cy: CylinderMesh = CylinderMesh.new(); cy.top_radius = 0.052; cy.bottom_radius = 0.052; cy.height = 0.008; cy.radial_segments = 36
			_mi(cy, mm, guard, Vector3.ZERO, Vector3(0, 0, 90))
			var tr: TorusMesh = TorusMesh.new(); tr.inner_radius = 0.048; tr.outer_radius = 0.056; tr.rings = 36; tr.ring_segments = 8
			_mi(tr, mm, guard, Vector3.ZERO, Vector3(0, 0, 90)).scale = Vector3(1, 0.5, 1)
		"knuckle":
			var b2: BoxMesh = BoxMesh.new(); b2.size = Vector3(0.014, 0.024, 0.11)
			_mi(b2, mm, guard)
			var pts2: Array = []
			var rad2: Array = []
			var span: float = gl - 0.02
			for i: int in range(14):
				var t2: float = float(i) / 13.0
				pts2.append(Vector3(-t2 * span, 0.0, 0.055 + 0.05 * sin(t2 * PI) - 0.035 * t2))
				rad2.append(0.0065)
			_mi(ProcMesh.tube(pts2, rad2, 8), mm, guard)
	# pommel
	var pom: Node3D = Node3D.new()
	pom.position = Vector3(tang_x - 0.006, 0, 0)
	root.add_child(pom)
	match pommel_key:
		"ball":
			var sp2: SphereMesh = SphereMesh.new(); sp2.radius = 0.024; sp2.height = 0.048
			_mi(sp2, mm, pom)
		"disc":
			var c2: CylinderMesh = CylinderMesh.new(); c2.top_radius = 0.032; c2.bottom_radius = 0.028; c2.height = 0.014; c2.radial_segments = 28
			_mi(c2, mm, pom, Vector3(-0.002, 0, 0), Vector3(0, 0, 90))
		"wheel":
			var t3: TorusMesh = TorusMesh.new(); t3.inner_radius = 0.018; t3.outer_radius = 0.034; t3.rings = 28; t3.ring_segments = 10
			_mi(t3, mm, pom, Vector3.ZERO, Vector3(0, 0, 90))
			var sp3: SphereMesh = SphereMesh.new(); sp3.radius = 0.016; sp3.height = 0.032
			_mi(sp3, mm, pom)
		"cap":
			_mi(ProcMesh.lathe([Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.023, 0.005), Vector2(0.021, 0.014), Vector2(0.0, 0.016)], 20), mm, pom, Vector3(0.008, 0, 0), Vector3(0, 0, 90))
	return {"root": root, "block": block, "grip": grip, "guard": guard, "pommel": pom, "gl": gl}
