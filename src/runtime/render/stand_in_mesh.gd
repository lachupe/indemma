class_name StandInMesh
extends RefCounted

class Shape extends ArrayMesh:
	var facts: Dictionary = {}

const SHADER: Shader = preload("res://src/runtime/world/shaders/stand_in.gdshader")

static func material() -> Material:
	return MaterialLibrary.shaded(SHADER)

static func tri(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var outward: Vector3 = (a + b + c) / 3.0 - inside
	if (b - a).cross(c - a).dot(outward) > 0.0:
		tris.append_array([a, c, b])
	else:
		tris.append_array([a, b, c])

static func quad(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3) -> void:
	tri(tris, a, b, c, inside)
	tri(tris, a, c, d, inside)

static func box(tris: PackedVector3Array, rng: RandomNumberGenerator, at: Vector3, half: Vector3, yaw: float = 0.0,
		jitter: float = 0.0, lean: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean)
	var c: Array[Vector3] = []
	for i: int in range(8):
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var j := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * jitter
		c.append(at + basis * (s * half + j * half))
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(tris, c[f[0]], c[f[1]], c[f[2]], c[f[3]], at)

static func rod(tris: PackedVector3Array, a: Vector3, b: Vector3, ra: float, rb: float, sides: int = 6) -> void:
	var axis: Vector3 = (b - a).normalized()
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	var up: Vector3 = axis.cross(side)
	var middle: Vector3 = (a + b) * 0.5
	for i: int in range(sides):
		var u0: float = TAU * float(i) / float(sides)
		var u1: float = TAU * float(i + 1) / float(sides)
		var d0: Vector3 = side * cos(u0) + up * sin(u0)
		var d1: Vector3 = side * cos(u1) + up * sin(u1)
		quad(tris, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, middle)
		tri(tris, a, a + d0 * ra, a + d1 * ra, middle)
		if rb > 0.0:
			tri(tris, b, b + d0 * rb, b + d1 * rb, middle)

static func blob(tris: PackedVector3Array, rng: RandomNumberGenerator, radii: Vector3, bumps: float, depth: int,
		floor_y: float, at: Vector3 = Vector3.ZERO, chip: bool = false) -> void:
	var points: PackedVector3Array = []
	var faces: PackedInt32Array = []
	icosphere(points, faces, depth)
	var phase := Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
	var freq: float = rng.randf_range(2.0, 4.0)
	var cuts: Array[Vector4] = []
	if chip:
		for k: int in range(rng.randi_range(5, 8)):
			var n := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
			cuts.append(Vector4(n.x, n.y, n.z, rng.randf_range(0.6, 0.85)))
	for i: int in range(points.size()):
		var p: Vector3 = points[i]
		var bump: float = sin(p.x * freq + phase.x) * 0.5 + sin(p.y * freq * 1.7 + phase.y) * 0.3 + sin(p.z * freq * 1.3 + phase.z) * 0.2
		p *= 1.0 + bumps * bump
		for cut: Vector4 in cuts:
			var n := Vector3(cut.x, cut.y, cut.z)
			var over: float = p.dot(n) - cut.w
			if over > 0.0:
				p -= n * over
		p.y = maxf(p.y, floor_y)
		points[i] = at + p * radii
	for f: int in range(0, faces.size(), 3):
		tri(tris, points[faces[f]], points[faces[f + 1]], points[faces[f + 2]], at)

static func icosphere(points: PackedVector3Array, faces: PackedInt32Array, depth: int) -> void:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	for p: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		points.append(p.normalized())
	faces.append_array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for d: int in range(depth):
		var halves: Dictionary[int, int] = {}
		var next: PackedInt32Array = []
		for f: int in range(0, faces.size(), 3):
			var a: int = faces[f]
			var b: int = faces[f + 1]
			var c: int = faces[f + 2]
			var ab: int = midpoint(points, halves, a, b)
			var bc: int = midpoint(points, halves, b, c)
			var ca: int = midpoint(points, halves, c, a)
			next.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		faces.clear()
		faces.append_array(next)

static func midpoint(points: PackedVector3Array, halves: Dictionary[int, int], a: int, b: int) -> int:
	var key: int = mini(a, b) * 100000 + maxi(a, b)
	if halves.has(key):
		return halves[key]
	points.append(((points[a] + points[b]) * 0.5).normalized())
	halves[key] = points.size() - 1
	return points.size() - 1
