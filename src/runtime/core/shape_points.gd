class_name ShapePoints
extends RefCounted

const THIRD: float = 1.0 / 3.0

var points := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedFloat32Array()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()

static func of(shape: PrimitiveMesh) -> Array:
	var made := ShapePoints.new()
	made.lay(shape)
	return made.arrays()

static func numbers_of(shape: PrimitiveMesh) -> Array:
	if shape.get_script() != null or shape.flip_faces or shape.add_uv2:
		return []
	if shape is BoxMesh:
		var box := shape as BoxMesh
		return [box.size, box.subdivide_width, box.subdivide_height, box.subdivide_depth]
	if shape is CylinderMesh:
		var tube := shape as CylinderMesh
		return [tube.top_radius, tube.bottom_radius, tube.height, tube.radial_segments, tube.rings, tube.cap_top, tube.cap_bottom]
	if shape is SphereMesh:
		var ball := shape as SphereMesh
		return [ball.radius, ball.height, ball.radial_segments, ball.rings, ball.is_hemisphere]
	if shape is PlaneMesh:
		var plane := shape as PlaneMesh
		return [plane.size, plane.subdivide_width, plane.subdivide_depth, plane.center_offset, plane.orientation]
	if shape is PrismMesh:
		var prism := shape as PrismMesh
		return [prism.size, prism.left_to_right, prism.subdivide_width, prism.subdivide_height, prism.subdivide_depth]
	if shape is CapsuleMesh:
		var capsule := shape as CapsuleMesh
		return [capsule.radius, capsule.height, capsule.radial_segments, capsule.rings]
	if shape is TorusMesh:
		var torus := shape as TorusMesh
		return [torus.inner_radius, torus.outer_radius, torus.rings, torus.ring_segments]
	return []

func lay(shape: PrimitiveMesh) -> void:
	if shape is BoxMesh:
		_box(shape as BoxMesh)
	elif shape is CylinderMesh:
		_cylinder(shape as CylinderMesh)
	elif shape is SphereMesh:
		_sphere(shape as SphereMesh)
	elif shape is PlaneMesh:
		_plane(shape as PlaneMesh)
	elif shape is PrismMesh:
		_prism(shape as PrismMesh)
	elif shape is CapsuleMesh:
		_capsule(shape as CapsuleMesh)
	elif shape is TorusMesh:
		_torus(shape as TorusMesh)

func arrays() -> Array:
	var made: Array = []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_TANGENT] = tangents
	made[Mesh.ARRAY_TEX_UV] = uvs
	made[Mesh.ARRAY_INDEX] = indices
	return made

func _put(point: Vector3, normal: Vector3, tangent: Vector3, uv: Vector2) -> void:
	points.append(point)
	normals.append(normal)
	tangents.append(tangent.x)
	tangents.append(tangent.y)
	tangents.append(tangent.z)
	tangents.append(1.0)
	uvs.append(uv)

func _stitch(first: int, rows: int, columns: int, faces: int, tip: bool = false) -> void:
	var line: int = (columns + 1) * faces
	for j: int in range(1, rows + 1):
		for i: int in range(1, columns + 1):
			for face: int in faces:
				var here: int = first + j * line + i * faces + face
				var above: int = here - line
				if tip and j == 1:
					indices.append_array(PackedInt32Array([above, here, here - faces]))
				else:
					indices.append_array(PackedInt32Array([above - faces, above, here - faces, above, here, here - faces]))

func _box(box: BoxMesh) -> void:
	var half: Vector3 = box.size * 0.5
	var wide: int = box.subdivide_width + 1
	var high: int = box.subdivide_height + 1
	var deep: int = box.subdivide_depth + 1
	for j: int in high + 1:
		var y: float = lerpf(half.y, -half.y, float(j) / high)
		var v: float = 0.5 * j / high
		for i: int in wide + 1:
			var x: float = lerpf(-half.x, half.x, float(i) / wide)
			var u: float = THIRD * i / wide
			_put(Vector3(x, y, half.z), Vector3.BACK, Vector3.RIGHT, Vector2(u, v))
			_put(Vector3(-x, y, -half.z), Vector3.FORWARD, Vector3.LEFT, Vector2(2.0 * THIRD + u, v))
	_stitch(0, high, wide, 2)
	_sides(high, deep, half, Vector3.LEFT, Vector3.RIGHT, 1.0, 0.0)
	var first: int = points.size()
	for j: int in deep + 1:
		var z: float = lerpf(half.z, -half.z, float(j) / deep)
		var v: float = 0.5 + 0.5 * j / deep
		for i: int in wide + 1:
			var x: float = lerpf(-half.x, half.x, float(i) / wide)
			var u: float = THIRD * i / wide
			_put(Vector3(-x, half.y, z), Vector3.UP, Vector3.LEFT, Vector2(THIRD + u, v))
			_put(Vector3(x, -half.y, z), Vector3.DOWN, Vector3.RIGHT, Vector2(2.0 * THIRD + u, v))
	_stitch(first, deep, wide, 2)

func _sides(high: int, deep: int, half: Vector3, left: Vector3, right: Vector3, top: float, tip: float) -> void:
	var first: int = points.size()
	for j: int in high + 1:
		var down: float = float(j) / high
		var width: float = lerpf(top, 1.0, down) * half.x * 2.0
		var from: float = -half.x + (half.x * 2.0 - width) * tip
		var y: float = lerpf(half.y, -half.y, down)
		for i: int in deep + 1:
			var z: float = lerpf(-half.z, half.z, float(i) / deep)
			var u: float = THIRD * i / deep
			_put(Vector3(from + width, y, -z), right, Vector3.FORWARD, Vector2(THIRD + u, 0.5 * down))
			_put(Vector3(from, y, z), left, Vector3.BACK, Vector2(u, 0.5 + 0.5 * down))
	_stitch(first, high, deep, 2)

func _prism(prism: PrismMesh) -> void:
	var size: Vector3 = prism.size
	var half: Vector3 = size * 0.5
	var tip: float = prism.left_to_right
	var wide: int = prism.subdivide_width + 1
	var high: int = prism.subdivide_height + 1
	var deep: int = prism.subdivide_depth + 1
	for j: int in high + 1:
		var down: float = float(j) / high
		var y: float = lerpf(half.y, -half.y, down)
		var from: float = -half.x + (1.0 - down) * size.x * tip
		for i: int in wide + 1:
			var x: float = size.x * down * i / wide
			var u: float = THIRD * down * i / wide
			_put(Vector3(from + x, y, half.z), Vector3.BACK, Vector3.RIGHT, Vector2((1.0 - down) * THIRD * tip + u, 0.5 * down))
			_put(Vector3(from + size.x * down - x, y, -half.z), Vector3.FORWARD, Vector3.LEFT,
				Vector2(2.0 * THIRD + (1.0 - down) * THIRD * (1.0 - tip) + u, 0.5 * down))
	_stitch(0, high, wide, 2, true)
	_sides(high, deep, half, Vector3(-size.y, size.x * tip, 0.0).normalized(), Vector3(size.y, size.x * (1.0 - tip), 0.0).normalized(), 0.0, tip)
	var first: int = points.size()
	for j: int in deep + 1:
		for i: int in wide + 1:
			_put(Vector3(lerpf(-half.x, half.x, float(i) / wide), -half.y, lerpf(half.z, -half.z, float(j) / deep)),
				Vector3.DOWN, Vector3.RIGHT, Vector2(2.0 * THIRD + THIRD * i / wide, 0.5 + 0.5 * j / deep))
	_stitch(first, deep, wide, 1)

func _plane(plane: PlaneMesh) -> void:
	var wide: int = plane.subdivide_width + 1
	var deep: int = plane.subdivide_depth + 1
	for j: int in deep + 1:
		var z: float = lerpf(-0.5, 0.5, float(j) / deep) * plane.size.y
		for i: int in wide + 1:
			var x: float = lerpf(-0.5, 0.5, float(i) / wide) * plane.size.x
			var uv := Vector2(1.0 - float(i) / wide, 1.0 - float(j) / deep)
			match plane.orientation:
				PlaneMesh.FACE_X:
					_put(Vector3(0.0, z, x) + plane.center_offset, Vector3.RIGHT, Vector3.FORWARD, uv)
				PlaneMesh.FACE_Y:
					_put(Vector3(-x, 0.0, -z) + plane.center_offset, Vector3.UP, Vector3.RIGHT, uv)
				PlaneMesh.FACE_Z:
					_put(Vector3(-x, z, 0.0) + plane.center_offset, Vector3.BACK, Vector3.RIGHT, uv)
	_stitch(0, deep, wide, 1)

static func _round(count: int) -> PackedVector2Array:
	var around := PackedVector2Array()
	for i: int in count:
		around.append(Vector2(sin(TAU * i / count), cos(TAU * i / count)))
	around.append(Vector2(0.0, 1.0))
	return around

func _cylinder(tube: CylinderMesh) -> void:
	var around: PackedVector2Array = _round(tube.radial_segments)
	var rows: int = tube.rings + 1
	var slope: float = (tube.bottom_radius - tube.top_radius) / tube.height
	for j: int in rows + 1:
		var down: float = float(j) / rows
		var radius: float = lerpf(tube.top_radius, tube.bottom_radius, down)
		for i: int in around.size():
			var at: Vector2 = around[i]
			_put(Vector3(at.x * radius, tube.height * (0.5 - down), at.y * radius), Vector3(at.x, slope, at.y).normalized(),
				Vector3(at.y, 0.0, -at.x), Vector2(float(i) / tube.radial_segments, down * 0.5))
	_stitch(0, rows, tube.radial_segments, 1)
	if tube.cap_top and tube.top_radius > 0.0:
		_cap(around, tube.top_radius, tube.height * 0.5, 1.0)
	if tube.cap_bottom and tube.bottom_radius > 0.0:
		_cap(around, tube.bottom_radius, tube.height * -0.5, -1.0)

func _cap(around: PackedVector2Array, radius: float, y: float, up: float) -> void:
	var middle := Vector2(0.25 if up > 0.0 else 0.75, 0.75)
	var hub: int = points.size()
	_put(Vector3(0.0, y, 0.0), Vector3.UP * up, Vector3.RIGHT, middle)
	for at: Vector2 in around:
		_put(Vector3(at.x * radius, y, at.y * radius), Vector3.UP * up, Vector3.RIGHT, middle + Vector2(at.x, at.y * up) * 0.25)
	for i: int in range(hub + 2, hub + 1 + around.size()):
		indices.append_array(PackedInt32Array([hub, i, i - 1] if up > 0.0 else [hub, i - 1, i]))

func _sphere(ball: SphereMesh) -> void:
	var around: PackedVector2Array = _round(ball.radial_segments)
	var rows: int = ball.rings + 1
	var tall: float = ball.height / ball.radius * (1.0 if ball.is_hemisphere else 0.5)
	for j: int in rows + 1:
		var down: float = float(j) / rows
		var out: float = sin(PI * down) if j < rows else 0.0
		var y: float = cos(PI * down) if j < rows else -1.0
		for i: int in around.size():
			var at: Vector2 = around[i] * out
			var tangent := Vector3(around[i].y, 0.0, -around[i].x)
			var uv := Vector2(float(i) / ball.radial_segments, down)
			if ball.is_hemisphere and y < 0.0:
				_put(Vector3(at.x, 0.0, at.y) * ball.radius, Vector3.DOWN, tangent, uv)
			else:
				_put(Vector3(at.x, y * tall, at.y) * ball.radius, Vector3(at.x * tall, y, at.y * tall).normalized(), tangent, uv)
	_stitch(0, rows, ball.radial_segments, 1)

func _capsule(capsule: CapsuleMesh) -> void:
	var around: PackedVector2Array = _round(capsule.radial_segments)
	var rows: int = capsule.rings + 1
	var straight: float = capsule.height * 0.5 - capsule.radius
	for part: int in 3:
		var first: int = points.size()
		for j: int in rows + 1:
			var down: float = float(j) / rows
			var bend := Vector2(sin(0.5 * PI * down), cos(0.5 * PI * down))
			var out: float = PackedFloat32Array([bend.x, 1.0, bend.y])[part]
			var y: float = PackedFloat32Array([bend.y, 0.0, -bend.x])[part]
			var lift: float = PackedFloat32Array([straight, lerpf(straight, -straight, down), -straight])[part]
			for i: int in around.size():
				var normal := Vector3(-around[i].x * out, y, -around[i].y * out)
				_put(normal * capsule.radius + Vector3.UP * lift, normal, Vector3(-around[i].y, 0.0, around[i].x),
					Vector2(float(i) / capsule.radial_segments, (part + down) * THIRD))
		_stitch(first, rows, capsule.radial_segments, 1)

func _torus(torus: TorusMesh) -> void:
	var near: float = minf(torus.inner_radius, torus.outer_radius)
	var far: float = maxf(torus.inner_radius, torus.outer_radius)
	var thick: float = (far - near) * 0.5
	var around: PackedVector2Array = _round(torus.rings)
	var ring: PackedVector2Array = _round(torus.ring_segments)
	var line: int = ring.size()
	for i: int in around.size():
		var out := Vector3(-around[i].x, 0.0, -around[i].y)
		for j: int in line:
			var normal: Vector3 = out * -ring[j].y + Vector3.UP * ring[j].x
			_put(normal * thick + out * (near + thick), normal, Vector3(out.z, 0.0, -out.x),
				Vector2(float(i) / torus.rings, float(j) / torus.ring_segments))
			if i > 0 and j > 0:
				var here: int = i * line + j
				indices.append_array(PackedInt32Array([here - 1, here - line, here - line - 1, here - 1, here, here - line]))
