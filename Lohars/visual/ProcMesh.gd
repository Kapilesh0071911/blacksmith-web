class_name ProcMesh
extends RefCounted
## Procedural mesh helpers: lathe (turned parts), extrusion (blocky parts), tube (swept rods).

class MB:
	var v: PackedVector3Array = PackedVector3Array()
	var n: PackedVector3Array = PackedVector3Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	func add(p: Vector3, nr: Vector3, t: Vector2 = Vector2.ZERO) -> int:
		v.append(p); n.append(nr); uv.append(t)
		return v.size() - 1
	# Winding is auto-corrected from the supplied normals (Godot front faces are clockwise).
	func tri(a: int, b: int, c: int) -> void:
		var g: Vector3 = (v[c] - v[a]).cross(v[b] - v[a])
		if g.length_squared() < 1e-14:
			return
		if g.dot(n[a] + n[b] + n[c]) < 0.0:
			idx.append(a); idx.append(c); idx.append(b)
		else:
			idx.append(a); idx.append(b); idx.append(c)
	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c); tri(a, c, d)
	func build() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m: ArrayMesh = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

# profile: Vector2(radius, y) bottom to top. Duplicate consecutive points make a hard edge.
static func lathe(profile: Array, segs: int = 40, closed_bottom: bool = false) -> ArrayMesh:
	var mb: MB = MB.new()
	var m: int = profile.size()
	var seg_n: Array = []
	var cum: Array = [0.0]
	for s: int in range(m - 1):
		var t: Vector2 = (profile[s + 1] as Vector2) - (profile[s] as Vector2)
		seg_n.append(Vector2(t.y, -t.x).normalized() if t.length() > 1e-6 else Vector2.ZERO)
		cum.append(float(cum[s]) + t.length())
	var total: float = maxf(0.0001, float(cum[m - 1]))
	var rings: Array = []
	for k: int in range(m):
		var nn: Vector2 = Vector2.ZERO
		if k > 0: nn += seg_n[k - 1] as Vector2
		if k < m - 1: nn += seg_n[k] as Vector2
		nn = nn.normalized() if nn.length() > 1e-6 else Vector2(1, 0)
		var ring: Array = []
		for i: int in range(segs + 1):
			var a: float = TAU * float(i) / float(segs)
			var ca: float = cos(a); var sa: float = sin(a)
			var p: Vector2 = profile[k] as Vector2
			ring.append(mb.add(Vector3(ca * p.x, p.y, sa * p.x), Vector3(ca * nn.x, nn.y, sa * nn.x).normalized(), Vector2(float(i) / float(segs), float(cum[k]) / total)))
		rings.append(ring)
	for k: int in range(m - 1):
		if (seg_n[k] as Vector2) == Vector2.ZERO:
			continue
		for i: int in range(segs):
			mb.quad(rings[k][i], rings[k][i + 1], rings[k + 1][i + 1], rings[k + 1][i])
	if closed_bottom:
		var p0: Vector2 = profile[0] as Vector2
		var c: int = mb.add(Vector3(0, p0.y, 0), Vector3(0, -1, 0))
		for i: int in range(segs):
			var a0: int = mb.add(Vector3(cos(TAU * i / segs) * p0.x, p0.y, sin(TAU * i / segs) * p0.x), Vector3(0, -1, 0))
			var a1: int = mb.add(Vector3(cos(TAU * (i + 1) / segs) * p0.x, p0.y, sin(TAU * (i + 1) / segs) * p0.x), Vector3(0, -1, 0))
			mb.tri(c, a0, a1)
	return mb.build()

# Extrude a CCW polygon (XY plane) along Z, centred. Flat-shaded sides + triangulated caps.
static func extrude(poly: PackedVector2Array, depth: float) -> ArrayMesh:
	var mb: MB = MB.new()
	var h: float = depth * 0.5
	var n: int = poly.size()
	for i: int in range(n):
		var a: Vector2 = poly[i]; var b: Vector2 = poly[(i + 1) % n]
		var e: Vector2 = b - a
		if e.length() < 1e-6: continue
		var nn: Vector3 = Vector3(e.y, -e.x, 0).normalized()
		var i0: int = mb.add(Vector3(a.x, a.y, -h), nn, Vector2(a.x, -h))
		var i1: int = mb.add(Vector3(b.x, b.y, -h), nn, Vector2(b.x, -h))
		var i2: int = mb.add(Vector3(b.x, b.y, h), nn, Vector2(b.x, h))
		var i3: int = mb.add(Vector3(a.x, a.y, h), nn, Vector2(a.x, h))
		mb.quad(i0, i1, i2, i3)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	for k: int in range(0, tris.size(), 3):
		for side: int in range(2):
			var z: float = h if side == 1 else -h
			var nz: Vector3 = Vector3(0, 0, 1.0 if side == 1 else -1.0)
			var ids: Array = []
			for q: int in range(3):
				var p: Vector2 = poly[tris[k + q]]
				ids.append(mb.add(Vector3(p.x, p.y, z), nz, p))
			mb.tri(ids[0], ids[1], ids[2])
	return mb.build()

static func chamfer_rect(w: float, hgt: float, c: float) -> PackedVector2Array:
	var x: float = w * 0.5; var y: float = hgt * 0.5
	return PackedVector2Array([Vector2(-x + c, -y), Vector2(x - c, -y), Vector2(x, -y + c), Vector2(x, y - c), Vector2(x - c, y), Vector2(-x + c, y), Vector2(-x, y - c), Vector2(-x, -y + c)])

# Sweep a circle along a polyline. radii: one per point.
static func tube(pts: Array, radii: Array, segs: int = 10, caps: bool = true) -> ArrayMesh:
	var mb: MB = MB.new()
	var m: int = pts.size()
	var prev_up: Vector3 = Vector3.UP
	var rings: Array = []
	var frames: Array = []
	for k: int in range(m):
		var t: Vector3
		if k == 0: t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif k == m - 1: t = ((pts[m - 1] as Vector3) - (pts[m - 2] as Vector3)).normalized()
		else: t = ((pts[k + 1] as Vector3) - (pts[k - 1] as Vector3)).normalized()
		if absf(t.dot(prev_up)) > 0.95: prev_up = Vector3.FORWARD
		var side: Vector3 = t.cross(prev_up).normalized()
		var up: Vector3 = side.cross(t).normalized()
		prev_up = up
		frames.append([t, side, up])
		var ring: Array = []
		for i: int in range(segs + 1):
			var a: float = TAU * float(i) / float(segs)
			var nn: Vector3 = side * cos(a) + up * sin(a)
			ring.append(mb.add((pts[k] as Vector3) + nn * float(radii[k]), nn, Vector2(float(i) / segs, float(k) / maxf(1.0, m - 1.0))))
		rings.append(ring)
	for k: int in range(m - 1):
		for i: int in range(segs):
			mb.quad(rings[k][i], rings[k][i + 1], rings[k + 1][i + 1], rings[k + 1][i])
	if caps:
		for end: int in [0, m - 1]:
			var t2: Vector3 = (frames[end][0] as Vector3) * (-1.0 if end == 0 else 1.0)
			var c: int = mb.add(pts[end] as Vector3, t2)
			for i: int in range(segs):
				var p0: Vector3 = (pts[end] as Vector3) + ((frames[end][1] as Vector3) * cos(TAU * i / segs) + (frames[end][2] as Vector3) * sin(TAU * i / segs)) * float(radii[end])
				var p1: Vector3 = (pts[end] as Vector3) + ((frames[end][1] as Vector3) * cos(TAU * (i + 1) / segs) + (frames[end][2] as Vector3) * sin(TAU * (i + 1) / segs)) * float(radii[end])
				mb.tri(c, mb.add(p0, t2), mb.add(p1, t2))
	return mb.build()
