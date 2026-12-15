class_name BladeMesh3D
extends MeshInstance3D
## Procedural blade/billet mesh built from the simulation arrays.
## Cross-section: spine -> bevel shoulder -> cutting edge, mirrored top/bottom.

@export var meters_per_mm: float = 0.0021
const SUB: int = 2          # extra subdivisions per simulation segment
var sim: BilletSim3D
var fold_bend_amount: float = 0.0
var show_blueprint_guide: bool = true
var blueprint_line_mesh: MeshInstance3D
var impact_ring_mesh: MeshInstance3D
var _sig: float = -1.0
var _mat: ShaderMaterial
var guide_y: float = -0.0118

func setup(p_sim: BilletSim3D) -> void:
	sim = p_sim
	mesh = ArrayMesh.new()
	fold_bend_amount = 0.0
	_sig = -1.0
	if _mat == null:
		_mat = Mats.shader_mat("res://shaders/blade.gdshader")
	material_override = _mat
	if blueprint_line_mesh == null:
		blueprint_line_mesh = MeshInstance3D.new()
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.32, 0.98, 0.60, 0.9)
		mat.no_depth_test = false
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		blueprint_line_mesh.material_override = mat
		blueprint_line_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blueprint_line_mesh)
	if impact_ring_mesh == null:
		impact_ring_mesh = MeshInstance3D.new()
		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.albedo_color = Color(1.0, 0.88, 0.30, 0.95)
		rmat.no_depth_test = true
		rmat.render_priority = 5
		impact_ring_mesh.material_override = rmat
		impact_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(impact_ring_mesh)
		_build_impact_ring()
	_rebuild_blueprint_guide()

func _build_impact_ring() -> void:
	var im: ImmediateMesh = ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var radius: float = 18.0 * meters_per_mm
	for i: int in range(49):
		var a: float = (float(i) / 48.0) * TAU
		im.surface_add_vertex(Vector3(cos(a) * radius, guide_y + 0.0006, sin(a) * radius))
	im.surface_end()
	impact_ring_mesh.mesh = im

func set_impact_cursor(local_x: float, local_z: float, mode: int, active: bool) -> void:
	if impact_ring_mesh == null:
		return
	impact_ring_mesh.visible = active
	impact_ring_mesh.position = Vector3(local_x, 0.0, local_z)
	var rmat: StandardMaterial3D = impact_ring_mesh.material_override as StandardMaterial3D
	if rmat != null:
		if mode == 0:
			rmat.albedo_color = Color(1.0, 0.82, 0.25)
		elif mode == 1:
			rmat.albedo_color = Color(0.35, 0.92, 1.0)
		else:
			rmat.albedo_color = Color(0.45, 1.0, 0.55)

func _rebuild_blueprint_guide() -> void:
	if sim == null or blueprint_line_mesh == null:
		return
	var tgt_len: float = sim.target_length()
	var cur: float = sim.get_total_length()
	_guide_len = cur
	var im: ImmediateMesh = ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var steps: int = 64
	# the pattern sits at a fixed place: the tang end is where the blade's tang end is
	var x0: float = -0.5 * cur
	for k: int in range(steps + 1):
		var s: float = float(k) / float(steps)
		im.surface_add_vertex(Vector3((x0 + s * tgt_len) * meters_per_mm, guide_y, -sim.target_half_width_at(s) * meters_per_mm))
	for k: int in range(steps, -1, -1):
		var s: float = float(k) / float(steps)
		im.surface_add_vertex(Vector3((x0 + s * tgt_len) * meters_per_mm, guide_y, sim.target_half_width_at(s) * meters_per_mm))
	im.surface_add_vertex(Vector3(x0 * meters_per_mm, guide_y, -sim.target_half_width_at(0.0) * meters_per_mm))
	im.surface_end()
	blueprint_line_mesh.mesh = im

var target_marker: MeshInstance3D

func set_target_marker(x_local_mm: float, active: bool, t: float) -> void:
	if target_marker == null:
		target_marker = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.0; cone.bottom_radius = 0.016; cone.height = 0.04
		cone.radial_segments = 12
		target_marker.mesh = cone
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.82, 0.2)
		m.no_depth_test = true
		m.render_priority = 6
		target_marker.material_override = m
		target_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(target_marker)
	target_marker.visible = active
	if active:
		# cone points down at the spot; scale-free bob
		target_marker.rotation = Vector3(PI, 0, 0)
		target_marker.position = Vector3(x_local_mm * meters_per_mm, 0.075 + sin(t * 5.0) * 0.008, 0.0)

var _guide_len: float = -1.0

func _process(_delta: float) -> void:
	if sim == null:
		return
	if blueprint_line_mesh != null:
		blueprint_line_mesh.visible = (show_blueprint_guide and (sim.station == "anvil" or sim.station == "shape") and fold_bend_amount < 0.01)
		if absf(sim.get_total_length() - _guide_len) > 0.4:
			_rebuild_blueprint_guide()
	var sg: float = fold_bend_amount * 100.0 + sim.warp_mm * 3.1 + float(sim.get_total_length())
	for i: int in range(BilletSim3D.N):
		sg += sim.thickness[i] * (1.0 + i * 0.013) + sim.edge_thickness[i] * (2.0 + i * 0.007) + sim.width_left[i] * (3.0 + i * 0.011) + sim.width_right[i] * (5.0 + i * 0.003) + sim.polish_level[i] * (7.0 + i * 0.5) + sim.compact[i] * (11.0 + i * 0.2)
	if absf(sg - _sig) > 0.0001:
		_sig = sg
		_rebuild_3d_mesh()
	_mat.set_shader_parameter("surface_temp", sim.temp_surface)
	_mat.set_shader_parameter("core_temp", sim.temp_core)
	_mat.set_shader_parameter("fold_layers", float(pow(2, sim.layers - 1)))
	_mat.set_shader_parameter("flux_glaze", clampf(sim.flux_timer / 15.0, 0.0, 1.0))
	_mat.set_shader_parameter("rainbow_masterwork", 0.0)
	_mat.set_shader_parameter("looseness", clampf((1.0 - sim.get_average_compact()) * 1.2, 0.0, 1.0))
	_mat.set_shader_parameter("quenched", 1.0 if sim.quenched else 0.0)
	_mat.set_shader_parameter("hrc_tint", clampf((sim.hrc_hardness - 20.0) / 46.0, 0.0, 1.0))

func _eval_point(x_mm: float, total_len: float, y_local: float, z_local: float) -> Vector3:
	var s: float = x_mm / maxf(1.0, total_len)
	var bend_z: float = sim.warp_mm * pow(s, 2.0) * meters_per_mm * 0.65
	var raw_x: float = (x_mm - total_len * 0.5) * meters_per_mm
	var raw_y: float = y_local
	if fold_bend_amount > 0.001 and s > 0.5:
		var arm: float = raw_x
		var theta: float = fold_bend_amount * PI
		raw_x = cos(theta) * arm
		raw_y += sin(theta) * (arm + 0.02) + fold_bend_amount * 0.012
	return Vector3(raw_x, raw_y, z_local + bend_z)

func _rebuild_3d_mesh() -> void:
	var arr_mesh: ArrayMesh = mesh as ArrayMesh
	if arr_mesh == null:
		return
	arr_mesh.clear_surfaces()
	var lens: PackedFloat32Array = sim.get_segment_lengths()
	var total_len: float = sim.get_total_length()
	var n: int = BilletSim3D.N
	# stations along the length (interpolated between segment values)
	var ns: int = n * SUB + 1
	var rings: Array = []    # each: Array[Vector3] of 6
	var pols: PackedFloat32Array = PackedFloat32Array()
	var us: PackedFloat32Array = PackedFloat32Array()
	var x_mm: float = 0.0
	var seg_x0: PackedFloat32Array = PackedFloat32Array()
	for i: int in range(n):
		seg_x0.append(x_mm)
		x_mm += lens[i]
	for k: int in range(ns):
		var f: float = float(k) / float(SUB)
		var i0: int = clampi(int(floor(f - 0.5 + 0.0001)), 0, n - 1)
		var i1: int = clampi(i0 + 1, 0, n - 1)
		var t: float = clampf(f - 0.5 - float(i0), 0.0, 1.0) if f > 0.5 else 0.0
		if f >= float(n) - 0.5:
			i0 = n - 1; i1 = n - 1; t = 0.0
		var xx: float = 0.0
		if k >= ns - 1:
			xx = total_len
		elif k > 0:
			var si: int = clampi(int(floor(f)), 0, n - 1)
			xx = seg_x0[si] + lens[si] * (f - float(si))
		var yS: float = lerpf(sim.thickness[i0], sim.thickness[i1], t) * 0.5 * meters_per_mm
		var yE: float = lerpf(sim.edge_thickness[i0], sim.edge_thickness[i1], t) * 0.5 * meters_per_mm
		var wl: float = lerpf(sim.width_left[i0], sim.width_left[i1], t) * meters_per_mm
		var wr: float = lerpf(sim.width_right[i0], sim.width_right[i1], t) * meters_per_mm
		var zS: float = -wl
		var zM: float = (wr - wl) * 0.35
		var zE: float = wr
		var yM: float = lerpf(yS, yE, 0.18)
		rings.append([
			_eval_point(xx, total_len, yS, zS), _eval_point(xx, total_len, yM, zM), _eval_point(xx, total_len, yE, zE),
			_eval_point(xx, total_len, -yE, zE), _eval_point(xx, total_len, -yM, zM), _eval_point(xx, total_len, -yS, zS)])
		pols.append(lerpf(sim.polish_level[i0], sim.polish_level[i1], t))
		us.append(xx / maxf(1.0, total_len))
	var vs: Array[float] = [0.0, 0.45, 1.0, 1.0, 0.45, 0.0]
	var bev: Array[float] = [0.0, 1.0, 1.0, 1.0, 1.0, 0.0]
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	# 6 strips: strip s joins ring point s and (s+1)%6 ; smooth along length only
	for s: int in range(6):
		var s2: int = (s + 1) % 6
		var base: int = verts.size()
		for k: int in range(ns):
			var a: Vector3 = rings[k][s]
			var b: Vector3 = rings[k][s2]
			var kp: int = maxi(k - 1, 0)
			var kn: int = mini(k + 1, ns - 1)
			var along: Vector3 = ((rings[kn][s] + rings[kn][s2]) - (rings[kp][s] + rings[kp][s2])) * 0.5
			var across: Vector3 = b - a
			var nrm: Vector3 = along.cross(across)
			if nrm.length() < 1e-9:
				nrm = Vector3.UP
			nrm = nrm.normalized()
			var cpol: float = pols[k]
			var bf: float = 1.0 if (s == 1 or s == 3) else 0.0
			for e: int in range(2):
				verts.append(a if e == 0 else b)
				norms.append(nrm)
				cols.append(Color(cpol, bf, 0.0, 1.0))
				uvs.append(Vector2(us[k], vs[s] if e == 0 else vs[s2]))
		for k: int in range(ns - 1):
			var i0v: int = base + k * 2
			var i1v: int = base + (k + 1) * 2
			# winding: set so that front faces outwards (normal = along x across)
			idx.append_array([i0v, i1v, i0v + 1, i0v + 1, i1v, i1v + 1])
	# fix winding by checking against normals
	for t: int in range(0, idx.size(), 3):
		var p0: Vector3 = verts[idx[t]]; var p1: Vector3 = verts[idx[t + 1]]; var p2: Vector3 = verts[idx[t + 2]]
		var fn: Vector3 = (p1 - p0).cross(p2 - p0)
		if fn.dot(norms[idx[t]]) > 0.0:
			var tmp: int = idx[t + 1]; idx[t + 1] = idx[t + 2]; idx[t + 2] = tmp
	# end caps
	for cap: int in range(2):
		var k: int = 0 if cap == 0 else ns - 1
		var nrm: Vector3 = Vector3(-1, 0, 0) if cap == 0 else Vector3(1, 0, 0)
		var b0: int = verts.size()
		for p: int in range(6):
			verts.append(rings[k][p]); norms.append(nrm); cols.append(Color(pols[k], 0.0, 0.0, 1.0)); uvs.append(Vector2(us[k], 0.5))
		for tri: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]:
			var q0: Vector3 = verts[b0 + tri[0]]; var q1: Vector3 = verts[b0 + tri[1]]; var q2: Vector3 = verts[b0 + tri[2]]
			if (q1 - q0).cross(q2 - q0).dot(nrm) > 0.0:
				idx.append_array([b0 + tri[0], b0 + tri[2], b0 + tri[1]])
			else:
				idx.append_array([b0 + tri[0], b0 + tri[1], b0 + tri[2]])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	arr_mesh.custom_aabb = AABB(Vector3(-0.6, -0.3, -0.3), Vector3(1.2, 0.8, 0.6))
