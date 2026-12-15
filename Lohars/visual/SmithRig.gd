class_name SmithRig
extends Node3D
## First-person arms (2-bone IK), hammer and tongs.

const UP_LEN: float = 0.44
const FORE_LEN: float = 0.42
var cam: Camera3D
var hammer: Node3D
var hammer_pivot: Node3D
var tongs: Node3D
var file_tool: Node3D
var hand_r_target: Vector3 = Vector3(0.3, 0.9, 0.5)
var hand_l_target: Vector3 = Vector3(-0.3, 0.9, 0.5)
var right_visible: bool = true
var hand_r_node: Node3D
var hand_l_node: Node3D
var _limbs: Dictionary = {}
var _skin: StandardMaterial3D
var pose_r: String = "relax"
var pose_l: String = "relax"
var ref_r: Basis = Basis.IDENTITY
var ref_l: Basis = Basis.IDENTITY
var _cloth: ShaderMaterial
var _leather: ShaderMaterial

func build(p_cam: Camera3D) -> void:
	cam = p_cam
	_skin = _skin_mat()
	_cloth = Mats.cloth(Color(0.55, 0.5, 0.4))
	_leather = Mats.leather(Color(0.2, 0.12, 0.07))
	hammer_pivot = Node3D.new()
	add_child(hammer_pivot)
	hammer = Tools.hammer()
	hammer.position = Vector3(0, 0, 0)
	hammer_pivot.add_child(hammer)
	tongs = Tools.tongs()
	file_tool = Tools.file()
	add_child(file_tool)
	file_tool.visible = false
	for side: String in ["r", "l"]:
		var up: MeshInstance3D = _limb_mesh(_cloth, 0.040, 0.036)
		var fo: MeshInstance3D = _limb_mesh(_skin, 0.033, 0.0235)
		var br: MeshInstance3D = _limb_mesh(_leather, 0.0275, 0.0265)
		_limbs[side] = [up, fo, br]
	hand_r_node = _hand()
	hand_l_node = _hand()

func _limb_mesh(mat: Material, r0: float, r1: float) -> MeshInstance3D:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = r1; c.bottom_radius = r0; c.height = 1.0; c.radial_segments = 14; c.rings = 1
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = c; m.material_override = mat
	add_child(m)
	return m

# ---------------------------------------------------------------- human hand
# Hand space: +Y toward the fingertips, +Z out of the palm, +X toward the thumb (right hand).
# The left hand is the same mesh mirrored with scale.x = -1.
const HAND_SCALE: float = 1.0
const FINGER_DEF: Array = [
	# x, y(knuckle), [prox, mid, dist] lengths, radius
	[0.0265, 0.094, [0.043, 0.026, 0.021], 0.0092],
	[0.0090, 0.098, [0.048, 0.029, 0.022], 0.0095],
	[-0.0090, 0.094, [0.044, 0.027, 0.021], 0.0090],
	[-0.0250, 0.086, [0.034, 0.020, 0.019], 0.0080]
]

func _skin_mat() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.28, 0.19, 0.15)
	m.roughness = 0.9
	m.metallic = 0.0
	m.metallic_specular = 0.12
	return m

func _blob(parent: Node3D, mat: Material, pos: Vector3, size: Vector3) -> MeshInstance3D:
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.5; sp.height = 1.0; sp.radial_segments = 14; sp.rings = 8
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = sp; mi.material_override = mat
	mi.position = pos; mi.scale = size
	parent.add_child(mi)
	return mi

func _capsule(parent: Node3D, mat: Material, length: float, r: float) -> void:
	var c: CapsuleMesh = CapsuleMesh.new()
	c.radius = r; c.height = length + r * 1.2; c.radial_segments = 12; c.rings = 4
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = c; mi.material_override = mat
	mi.position = Vector3(0, length * 0.5, 0)
	parent.add_child(mi)

func _hand() -> Node3D:
	var root: Node3D = Node3D.new()
	add_child(root)
	var holder: Node3D = Node3D.new()   # mirrored for the left hand
	root.add_child(holder)
	var body: Node3D = Node3D.new()
	body.scale = Vector3.ONE * HAND_SCALE
	holder.add_child(body)
	var skin: StandardMaterial3D = _skin_mat()
	var nail: StandardMaterial3D = StandardMaterial3D.new()
	nail.albedo_color = Color(0.80, 0.62, 0.55); nail.roughness = 0.35
	# palm, back of hand, thumb pad, little-finger pad, wrist
	_blob(body, skin, Vector3(0.0, 0.050, 0.0), Vector3(0.084, 0.102, 0.034))
	_blob(body, skin, Vector3(0.026, 0.026, 0.014), Vector3(0.040, 0.062, 0.028))
	_blob(body, skin, Vector3(-0.030, 0.050, 0.004), Vector3(0.028, 0.070, 0.026))
	_blob(body, skin, Vector3(0.0, -0.014, 0.0), Vector3(0.062, 0.070, 0.042))
	var fingers: Array = []
	for fd: Array in FINGER_DEF:
		var lens: Array = fd[2]
		var r: float = float(fd[3])
		var j1: Node3D = Node3D.new()
		j1.position = Vector3(float(fd[0]), float(fd[1]), 0.0)
		body.add_child(j1)
		_blob(j1, skin, Vector3.ZERO, Vector3(r * 2.1, r * 2.0, r * 2.0))
		_capsule(j1, skin, float(lens[0]), r)
		var j2: Node3D = Node3D.new()
		j2.position = Vector3(0, float(lens[0]), 0)
		j1.add_child(j2)
		_capsule(j2, skin, float(lens[1]), r * 0.94)
		var j3: Node3D = Node3D.new()
		j3.position = Vector3(0, float(lens[1]), 0)
		j2.add_child(j3)
		_capsule(j3, skin, float(lens[2]), r * 0.88)
		_blob(j3, nail, Vector3(0, float(lens[2]) * 0.80, -r * 0.75), Vector3(r * 1.3, float(lens[2]) * 0.62, r * 0.35))
		fingers.append([j1, j2, j3])
	# thumb
	var t0: Node3D = Node3D.new()
	t0.position = Vector3(0.030, 0.016, 0.010)
	body.add_child(t0)
	var t1: Node3D = Node3D.new()
	t0.add_child(t1)
	_capsule(t0, skin, 0.040, 0.0112)
	t1.position = Vector3(0, 0.040, 0)
	var t2: Node3D = Node3D.new()
	t1.add_child(t2)
	_capsule(t1, skin, 0.033, 0.0102)
	t2.position = Vector3(0, 0.033, 0)
	_capsule(t2, skin, 0.027, 0.0095)
	_blob(t2, nail, Vector3(0, 0.022, -0.007), Vector3(0.014, 0.017, 0.005))
	root.set_meta("holder", holder)
	root.set_meta("fingers", fingers)
	root.set_meta("thumb", [t0, t1, t2])
	return root

# curl: 0 = flat, 1 = closed fist. thumb: 0 = out, 1 = across.
func _pose_hand(h: Node3D, curl: float, thumb: float, spread: float = 0.0) -> void:
	var fingers: Array = h.get_meta("fingers")
	var k: int = 0
	for f: Array in fingers:
		var c: float = clampf(curl + (0.04 * float(k) if curl > 0.5 else 0.0), 0.0, 1.0)
		(f[0] as Node3D).rotation = Vector3(c * 1.45, 0.0, (float(k) - 1.5) * -0.07 * spread)
		(f[1] as Node3D).rotation = Vector3(c * 1.65, 0.0, 0.0)
		(f[2] as Node3D).rotation = Vector3(c * 1.0, 0.0, 0.0)
		k += 1
	var t: Array = h.get_meta("thumb")
	(t[0] as Node3D).rotation = Vector3(0.15 + thumb * 0.5, -0.25 - thumb * 0.7, -0.75 + thumb * 0.5)
	(t[1] as Node3D).rotation = Vector3(thumb * 0.55, 0.0, 0.0)
	(t[2] as Node3D).rotation = Vector3(thumb * 0.7, 0.0, 0.0)

func _place(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var l: float = maxf(d.length(), 0.001)
	var y: Vector3 = d / l
	var x: Vector3 = y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var z: Vector3 = x.cross(y).normalized()
	m.global_transform = Transform3D(Basis(x, y * l, z), (a + b) * 0.5)

func _solve(shoulder: Vector3, hand: Vector3, pole: Vector3) -> Vector3:
	var to: Vector3 = hand - shoulder
	var dist: float = clampf(to.length(), 0.08, UP_LEN + FORE_LEN - 0.01)
	var dir: Vector3 = to.normalized()
	var a: float = (UP_LEN * UP_LEN - FORE_LEN * FORE_LEN + dist * dist) / (2.0 * dist)
	var h: float = sqrt(maxf(UP_LEN * UP_LEN - a * a, 0.0))
	var side: Vector3 = pole - dir * pole.dot(dir)
	if side.length() < 0.001:
		side = Vector3.DOWN
	side = side.normalized()
	return shoulder + dir * a + side * h

# Pose table. y = direction the fingers point, n = direction the palm faces (in the reference frame),
# g = the point of the hand that closes on the tool (hand space), curl / thumb = finger poses.
func _spec(pose: String) -> Dictionary:
	match pose:
		"hammer":
			return {"y": Vector3(-0.5, -0.85, 0.0), "n": Vector3(0.85, -0.5, 0.0), "g": Vector3(0, 0.062, 0.030), "curl": 0.95, "thumb": 0.85, "tool": true}
		"tongs":
			return {"y": Vector3(0.1, -0.55, -0.83), "n": Vector3(0.0, -0.83, 0.55), "g": Vector3(0, 0.062, 0.030), "curl": 0.85, "thumb": 0.8, "tool": false}
		"file":
			return {"y": Vector3(-0.75, -0.55, -0.35), "n": Vector3(0.1, -0.8, 0.6), "g": Vector3(0, 0.062, 0.030), "curl": 0.8, "thumb": 0.7, "tool": false}
		"hold":
			return {"y": Vector3(0.0, -0.45, -0.9), "n": Vector3(0.0, -0.9, 0.45), "g": Vector3(0, 0.062, 0.030), "curl": 0.8, "thumb": 0.7, "tool": false}
		"press":
			return {"y": Vector3(0.0, -0.3, -0.95), "n": Vector3(0.0, -1.0, 0.0), "g": Vector3(0, 0.05, 0.0), "curl": 0.2, "thumb": 0.1, "tool": false}
	return {"y": Vector3(0.0, -0.25, -0.97), "n": Vector3(0.0, -1.0, 0.1), "g": Vector3(0, 0.05, 0.0), "curl": 0.3, "thumb": 0.25, "tool": false}

func update_rig(_delta: float) -> void:
	var yaw: float = cam.global_rotation.y
	var yb: Basis = Basis(Vector3.UP, yaw)
	var base: Vector3 = cam.global_position
	var sh_r: Vector3 = base + yb * Vector3(0.21, -0.30, 0.18)
	var sh_l: Vector3 = base + yb * Vector3(-0.21, -0.30, 0.18)
	_arm("r", sh_r, hand_r_target, yb * Vector3(0.7, -0.9, 0.4), right_visible, pose_r, ref_r if pose_r == "hammer" else yb)
	_arm("l", sh_l, hand_l_target, yb * Vector3(-0.7, -0.9, 0.4), true, pose_l, ref_l if pose_l == "hammer" else yb)

func _arm(side: String, sh: Vector3, grip: Vector3, pole: Vector3, vis: bool, pose: String, ref: Basis) -> void:
	var sp: Dictionary = _spec(pose)
	var yv: Vector3 = (ref * (sp["y"] as Vector3)).normalized()
	var nv: Vector3 = ref * (sp["n"] as Vector3)
	var zv: Vector3 = (nv - yv * nv.dot(yv)).normalized()
	var xv: Vector3 = yv.cross(zv).normalized()
	var hb: Basis = Basis(xv, yv, zv)
	var gl: Vector3 = (sp["g"] as Vector3) * HAND_SCALE
	var origin: Vector3 = grip - hb * gl
	var wrist: Vector3 = origin + hb * Vector3(0.0, -0.045 * HAND_SCALE, 0.0)
	var el: Vector3 = _solve(sh, wrist, pole)
	var l: Array = _limbs[side]
	for m: MeshInstance3D in l:
		m.visible = vis
	var hn: Node3D = hand_r_node if side == "r" else hand_l_node
	hn.visible = vis
	hn.global_transform = Transform3D(hb, origin)
	var holder: Node3D = hn.get_meta("holder")
	holder.scale = Vector3(1, 1, 1) if side == "r" else Vector3(-1, 1, 1)
	_pose_hand(hn, float(sp["curl"]), float(sp["thumb"]))
	(l[0] as MeshInstance3D).visible = false
	_place(l[1], el, wrist)
	# rolled cloth sleeve near the elbow, leather wrist cuff
	_place(l[0], el - (wrist - el).normalized() * 0.02, el.lerp(wrist, 0.38))
	(l[0] as MeshInstance3D).visible = vis
	_place(l[2], el.lerp(wrist, 0.80), wrist - (wrist - el).normalized() * 0.012)
