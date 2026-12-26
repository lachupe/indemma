class_name TreeWood
extends RefCounted

const THIN: float = 0.4
const OPPOSED: float = -0.5
const UNLIKE_BARK: float = 0.02
const SAMPLES: int = 4

static func is_leaf_skin(material: Material) -> bool:
	var skin := material as BaseMaterial3D
	return skin != null and skin.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

static func without_leaves(arrays: Array, held: PackedInt32Array, stem: PackedInt32Array, knots: PackedInt32Array, skin: Material) -> PackedInt32Array:
	var painted := skin as BaseMaterial3D
	if painted == null or painted.albedo_texture == null or stem.is_empty() or not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		return held
	var picture: Image = GpuReadback.image(painted.albedo_texture)
	if picture == null or picture.is_empty() or (picture.is_compressed() and picture.decompress() != OK):
		return held
	return unpainted(arrays, held, stem, knots, picture)

static func unpainted(arrays: Array, held: PackedInt32Array, stem: PackedInt32Array, knots: PackedInt32Array, picture: Image) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bark := Vector3.ZERO
	for face: int in range(stem.size() / 3):
		for tone: Vector3 in tones(spots, stem, face, picture):
			bark += tone * area(points, stem, face)
	bark /= maxf(bark.x + bark.y + bark.z, 0.000001)
	var flat: PackedByteArray = flat_parts(points, held, knots)
	var part: PackedInt32Array = parts(flat, held, knots)
	var sizes: Dictionary[int, float] = {}
	var unlike: Dictionary[int, float] = {}
	for face: int in range(flat.size()):
		if flat[face] == 0:
			continue
		var root: int = RoomTrees.root_of(part, face)
		var size: float = area(points, held, face)
		var seen: Array[Vector3] = tones(spots, held, face, picture)
		for tone: Vector3 in seen:
			unlike[root] = unlike.get(root, 0.0) + tone.distance_to(bark) * size / seen.size()
		sizes[root] = sizes.get(root, 0.0) + size
	var kept := PackedInt32Array()
	for face: int in range(flat.size()):
		var root: int = RoomTrees.root_of(part, face)
		if flat[face] == 0 or unlike[root] <= sizes[root] * UNLIKE_BARK:
			kept.append_array(held.slice(face * 3, face * 3 + 3))
	return kept

static func tones(spots: PackedVector2Array, corners: PackedInt32Array, face: int, picture: Image) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var a: Vector2 = spots[corners[face * 3]]
	var b: Vector2 = spots[corners[face * 3 + 1]]
	var c: Vector2 = spots[corners[face * 3 + 2]]
	for one: int in range(SAMPLES):
		for two: int in range(SAMPLES - one):
			var share := Vector2(one + 1.0 / 3.0, two + 1.0 / 3.0) / SAMPLES
			var at: Vector2 = a * share.x + b * share.y + c * (1.0 - share.x - share.y)
			var texel: Color = picture.get_pixel(mini(int(fposmod(at.x, 1.0) * picture.get_width()), picture.get_width() - 1),
				mini(int(fposmod(at.y, 1.0) * picture.get_height()), picture.get_height() - 1))
			found.append(Vector3(texel.r, texel.g, texel.b) / maxf(texel.r + texel.g + texel.b, 0.000001))
	return found

static func area(points: PackedVector3Array, corners: PackedInt32Array, face: int) -> float:
	var a: Vector3 = points[corners[face * 3]]
	return (points[corners[face * 3 + 1]] - a).cross(points[corners[face * 3 + 2]] - a).length() * 0.5

static func parts(flat: PackedByteArray, corners: PackedInt32Array, knots: PackedInt32Array) -> PackedInt32Array:
	var part := PackedInt32Array(range(flat.size()))
	var first: Dictionary[Vector2i, int] = {}
	for face: int in range(flat.size()):
		if flat[face] == 0:
			continue
		for edge: Vector2i in edges_of(corners, knots, face):
			var other: int = first.get_or_add(edge, face)
			part[RoomTrees.root_of(part, face)] = RoomTrees.root_of(part, other)
	return part

static func flat_parts(points: PackedVector3Array, corners: PackedInt32Array, knots: PackedInt32Array) -> PackedByteArray:
	var gone: PackedByteArray = blades(points, corners)
	var whole: Dictionary[Vector2i, int] = {}
	var uses: Dictionary[Vector2i, int] = {}
	for face: int in range(gone.size()):
		for edge: Vector2i in edges_of(corners, knots, face):
			whole[edge] = whole.get(edge, 0) + 1
			uses[edge] = uses.get(edge, 0) + 1 - gone[face]
	var peeling: bool = true
	while peeling:
		peeling = false
		for face: int in range(gone.size()):
			if gone[face] == 0 and hangs(edges_of(corners, knots, face), uses, whole):
				gone[face] = 1
				peeling = true
				for edge: Vector2i in edges_of(corners, knots, face):
					uses[edge] -= 1
	for face: int in range(gone.size()):
		if gone[face] == 1 and fills_a_gap(edges_of(corners, knots, face), uses):
			gone[face] = 0
	return gone

static func hangs(edges: Array[Vector2i], uses: Dictionary[Vector2i, int], whole: Dictionary[Vector2i, int]) -> bool:
	var torn: int = 0
	for edge: Vector2i in edges:
		if uses[edge] == 1 and whole[edge] > 1:
			torn += 1
	return torn > 1

static func fills_a_gap(edges: Array[Vector2i], uses: Dictionary[Vector2i, int]) -> bool:
	for edge: Vector2i in edges:
		if uses[edge] == 0:
			return false
	return true

static func edges_of(corners: PackedInt32Array, knots: PackedInt32Array, face: int) -> Array[Vector2i]:
	var edges: Array[Vector2i] = []
	for side: int in range(3):
		var from: int = knots[corners[face * 3 + side]]
		var to: int = knots[corners[face * 3 + (side + 1) % 3]]
		edges.append(Vector2i(mini(from, to), maxi(from, to)))
	return edges

static func blades(points: PackedVector3Array, corners: PackedInt32Array) -> PackedByteArray:
	var solid := PackedVector3Array()
	for corner: int in corners:
		solid.append(points[corner])
	var walls := TriangleMesh.new()
	walls.create_from_faces(solid)
	var normals := PackedVector3Array()
	for at: int in range(0, solid.size(), 3):
		normals.append((solid[at + 1] - solid[at]).cross(solid[at + 2] - solid[at]).normalized())
	var found := PackedByteArray()
	found.resize(normals.size())
	for face: int in range(normals.size()):
		var a: Vector3 = solid[face * 3]
		var b: Vector3 = solid[face * 3 + 1]
		var c: Vector3 = solid[face * 3 + 2]
		var rim: float = a.distance_to(b) + b.distance_to(c) + c.distance_to(a)
		if rim <= 0.0:
			continue
		var middle: Vector3 = (a + b + c) / 3.0
		var reach: Vector3 = normals[face] * THIN * (b - a).cross(c - a).length() / rim
		for way: Vector3 in [reach, -reach]:
			var hit: Dictionary = walls.intersect_segment(middle - way, middle + way)
			if hit.is_empty():
				continue
			var wall: int = hit["face_index"]
			if normals[face].dot(normals[wall]) < OPPOSED:
				found[face] = 1
	return found
