class_name Tools
extends RefCounted
## Hand tools. All procedural.

static func _mi(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	parent.add_child(m)
	return m

# Cross-peen smithing hammer. Origin = grip centre. Handle runs along -Z, face points down (-Y) at rest.
static func hammer() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hammer"
	var wood: ShaderMaterial = Mats.wood(Color(0.33, 0.20, 0.10), Color(0.52, 0.34, 0.18), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 1.0)
	var steel: ShaderMaterial = Mats.metal(Color(0.30, 0.31, 0.34), 0.03, -100.0, 0.7, 0.95, 2.0)
	var prof: Array = [Vector2(0.026, -0.14), Vector2(0.021, -0.12), Vector2(0.0165, -0.06), Vector2(0.0145, 0.05), Vector2(0.0165, 0.14), Vector2(0.021, 0.215), Vector2(0.021, 0.23), Vector2(0.0, 0.23)]
	_mi(ProcMesh.lathe(prof, 16), wood, root, Vector3.ZERO, Vector3(-90, 0, 0))
	var poly: PackedVector2Array = PackedVector2Array([Vector2(-0.026, -0.070), Vector2(0.026, -0.070), Vector2(0.030, -0.052), Vector2(0.030, 0.018), Vector2(0.022, 0.036), Vector2(0.008, 0.070), Vector2(-0.008, 0.070), Vector2(-0.022, 0.036), Vector2(-0.030, 0.018), Vector2(-0.030, -0.052)])
	for i: int in range(poly.size()):
		poly[i] = poly[i] + Vector2(0.22, 0.0)
	_mi(ProcMesh.extrude(poly, 0.044), steel, root, Vector3.ZERO, Vector3(0, 90, 0))
	return root

# Smithing tongs. Origin = jaw tip centre; reins extend along -X.
static func tongs(half_gap: float = 0.0125, rein_len: float = 0.46) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Tongs"
	var iron: ShaderMaterial = Mats.metal(Color(0.18, 0.18, 0.2), 0.12, -100.0, 0.8, 0.85, 2.0)
	for s: int in [-1, 1]:
		var z: float = 0.0075 * s
		var sg: float = float(s)
		var pts: Array = [Vector3(0.025, sg * (half_gap + 0.004), z), Vector3(-0.02, sg * (half_gap + 0.004), z), Vector3(-0.085, sg * 0.004, z), Vector3(-0.10, -sg * 0.004, z), Vector3(-0.16, -sg * (half_gap + 0.004), z), Vector3(-rein_len, -sg * (half_gap + 0.002), z)]
		var rad: Array = [0.0065, 0.0070, 0.0075, 0.0075, 0.0072, 0.0095]
		_mi(ProcMesh.tube(pts, rad, 8), iron, root)
		var pad: BoxMesh = BoxMesh.new()
		pad.size = Vector3(0.05, 0.004, 0.026)
		_mi(pad, iron, root, Vector3(-0.002, sg * half_gap * 0.98, 0.0))
	var rivet: CylinderMesh = CylinderMesh.new()
	rivet.top_radius = 0.0085; rivet.bottom_radius = 0.0085; rivet.height = 0.03
	_mi(rivet, iron, root, Vector3(-0.093, 0, 0), Vector3(90, 0, 0))
	return root

# File: blade along +X from the origin, wooden handle behind (-X).
static func file(length: float = 0.30) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "File"
	var steel: ShaderMaterial = Mats.metal(Color(0.34, 0.35, 0.38), 0.08, -100.0, 0.9, 0.9, 4.0)
	var b: BoxMesh = BoxMesh.new()
	b.size = Vector3(length, 0.006, 0.026)
	_mi(b, steel, root, Vector3(length * 0.5, 0, 0))
	var wood: ShaderMaterial = Mats.wood(Color(0.30, 0.18, 0.09), Color(0.5, 0.33, 0.17), Vector3(1, 0, 0), Vector3(0, 0, 1), false, 2.0)
	_mi(ProcMesh.lathe([Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.021, 0.04), Vector2(0.019, 0.1), Vector2(0.012, 0.135), Vector2(0.0, 0.14)], 14), wood, root, Vector3(0.0, 0, 0), Vector3(0, 0, 90))
	return root

static func horseshoe() -> Node3D:
	var root: Node3D = Node3D.new()
	var iron: ShaderMaterial = Mats.metal(Color(0.2, 0.2, 0.22), 0.5, -100.0, 0.9)
	var pts: Array = []
	var rad: Array = []
	for i: int in range(15):
		var a: float = lerpf(-0.78, 0.78, float(i) / 14.0) * PI
		pts.append(Vector3(sin(a) * 0.055, -cos(a) * 0.06 + 0.02, 0.0))
		rad.append(0.0075)
	_mi(ProcMesh.tube(pts, rad, 8), iron, root)
	return root

# Decorative finished sword hanging flat on a wall. Blade runs along +X, grip toward -X.
static func sword_prop(length: float = 0.55, wide: float = 0.022, brass: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	var steel: ShaderMaterial = Mats.metal(Color(0.62, 0.64, 0.68), 0.0, 100.0, 0.2, 0.97, 2.0)
	var poly: PackedVector2Array = PackedVector2Array([Vector2(0, -wide), Vector2(length * 0.82, -wide), Vector2(length, 0.0), Vector2(length * 0.82, wide), Vector2(0, wide)])
	_mi(ProcMesh.extrude(poly, 0.006), steel, root, Vector3(0, 0, 0))
	var gm: StandardMaterial3D = StandardMaterial3D.new()
	gm.albedo_color = Color(0.8, 0.6, 0.22) if brass else Color(0.5, 0.5, 0.55)
	gm.metallic = 0.9; gm.roughness = 0.3
	var g: BoxMesh = BoxMesh.new(); g.size = Vector3(0.016, 0.1, 0.02)
	_mi(g, gm, root, Vector3(-0.004, 0, 0))
	var wood: ShaderMaterial = Mats.wood(Color(0.2, 0.1, 0.06), Color(0.34, 0.18, 0.1), Vector3(1, 0, 0), Vector3(0, 0, 1), false, 2.0)
	_mi(ProcMesh.lathe([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.018, 0.06), Vector2(0.016, 0.12), Vector2(0.0, 0.125)], 12), wood, root, Vector3(-0.004, 0, 0), Vector3(0, 0, 90))
	var pm: SphereMesh = SphereMesh.new(); pm.radius = 0.02; pm.height = 0.04
	_mi(pm, gm, root, Vector3(-0.145, 0, 0))
	return root
