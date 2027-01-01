class_name SeatedSlab
extends RefCounted

const SWING: float = PI / 2.0
const BACK: String = "SlabBack"
const STOP: String = "SlabStop"

static func seat_of(leaf: Dictionary) -> Dictionary:
	return TypedRead.dict(leaf, "seat") if TypedRead.text(leaf, "kind") == "slab" else {}

static func hang(view: MapRoomView, node: Node3D, seat: Dictionary, zero: float, turned: bool, front: Material, back: Material) -> WayLooks.Slab:
	var out: float = TypedRead.num(seat, "out")
	var thick: float = TypedRead.num(seat, "thick")
	var faces: Array[Mesh] = meshes(seat)
	var stones: Array[Material] = [own_stone(front), own_stone(back)]
	var slab := WayLooks.Slab.new()
	slab.name = WayLooks.PIECE
	slab.mesh = faces[0]
	slab.near = out + thick
	slab.far = -out
	slab.half = TypedRead.num(seat, "hinge")
	wear(slab, stones[0])
	slab.set_meta("made", "wall")
	node.add_child(slab)
	slab.add_child(piece(BACK, faces[1], stones[1]))
	var frame := Transform3D(Basis(Vector3.UP, PI) if turned else Basis(), Vector3(0.0, zero, 0.0))
	var hinge := Vector3(slab.half, 0.0, -out)
	WayLid.hang_leaf(view, slab, frame, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(), Vector3(-slab.half, 0.0, 0.0)), SWING)
	var door := Door.of(slab)
	door.fixed = true
	for stone: Material in stones:
		turn_stone(door, stone)
	var stop := piece(STOP, faces[2], front)
	stop.transform = door.transform_at(0.0)
	node.add_child(stop)
	var tall: float = slab.mesh.get_aabb().size.y
	node.add_child(WayObject.collider(Vector3(2.0 * slab.half, tall, thick), frame * Vector3(0.0, tall * 0.5, -out - thick * 0.5)))
	return slab

static func own_stone(stone: Material) -> Material:
	var rock := stone as ShaderMaterial
	return Palette.own_copy(rock) if rock != null and rock.shader == RockMass.SHELL_SHADER else stone

static func turn_stone(door: Door, stone: Material) -> void:
	if stone is ShaderMaterial and (stone as ShaderMaterial).shader == RockMass.SHELL_SHADER:
		door.stones.append(stone as ShaderMaterial)

static func piece(called: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = called
	made.mesh = mesh
	wear(made, material)
	return made

static func wear(worn: MeshInstance3D, material: Material) -> void:
	worn.material_override = material
	worn.set_meta("opaque_material", material)

static func meshes(seat: Dictionary) -> Array[Mesh]:
	var thick: float = TypedRead.num(seat, "thick")
	var stop := TypedRead.dict(seat, "stop")
	var deep: float = TypedRead.num(stop, "deep")
	var rim := outline(TypedRead.arr(seat, "rim"))
	var rims: Array[PackedVector2Array] = []
	for said: Variant in TypedRead.arr(stop, "rims"):
		rims.append(outline(TypedRead.arr_of(said)))
	var front := Faces.new()
	front.sheet(rim, -thick, Vector3.FORWARD)
	front.wall(rim, 0.0, -thick, true)
	front.foot(rim, rims[0], rims[3], deep, thick)
	front.wall(rims[3], 0.0, -deep, false)
	front.wall(rims[0], 0.0, -deep, true)
	front.band(rims[0], rims[3], -deep, Vector3.BACK)
	var back := Faces.new()
	back.sheet(rims[0], 0.0, Vector3.BACK)
	back.band(rims[3], rim, 0.0, Vector3.BACK)
	var stands := Faces.new()
	var head: float = -TypedRead.num(stop, "in")
	var base: float = TypedRead.num(stop, "foot")
	stands.wall(rims[1], base, head, false)
	stands.wall(rims[2], base, head, true)
	stands.band(rims[1], rims[2], head, Vector3.FORWARD)
	return [front.mesh(), back.mesh(), stands.mesh()]

static func outline(said: Array) -> PackedVector2Array:
	var right := PackedVector2Array()
	for one: Variant in said:
		var point: Array = one
		right.append(Vector2(TypedRead.num_of(point[0]), TypedRead.num_of(point[1])))
	var out := PackedVector2Array()
	for at: int in range(right.size() - 1, 0, -1):
		out.append(Vector2(-right[at].x, right[at].y))
	for at: int in range(1, right.size()):
		out.append(right[at])
	return out

class Faces:
	extends RefCounted

	var points := PackedVector3Array()
	var normals := PackedVector3Array()

	func triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
		var swap: bool = (b - a).cross(c - a).dot(normal) > 0.0
		for point: Vector3 in [a, c if swap else b, b if swap else c]:
			points.append(point)
			normals.append(normal)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
		triangle(a, b, c, normal)
		triangle(a, c, d, normal)

	func sheet(rim: PackedVector2Array, depth: float, normal: Vector3) -> void:
		var middle: Vector3 = at_depth(middle_of(rim), depth)
		for at: int in rim.size():
			triangle(middle, at_depth(rim[at], depth), at_depth(rim[(at + 1) % rim.size()], depth), normal)

	func wall(rim: PackedVector2Array, from: float, to: float, outward: bool) -> void:
		var middle: Vector2 = middle_of(rim)
		for at: int in rim.size() - 1:
			var along: Vector2 = (rim[at + 1] - rim[at]).normalized()
			var normal := Vector2(along.y, -along.x)
			if (normal.dot(rim[at] - middle) > 0.0) != outward:
				normal = -normal
			quad(at_depth(rim[at], from), at_depth(rim[at + 1], from), at_depth(rim[at + 1], to), at_depth(rim[at], to), at_depth(normal, 0.0))

	func taper(one: PackedVector2Array, two: PackedVector2Array, from: float, to: float) -> void:
		var middle: Vector3 = at_depth(middle_of(one), (from + to) * 0.5)
		for at: int in one.size():
			var next: int = (at + 1) % one.size()
			var a := at_depth(one[at], from)
			var b := at_depth(one[next], from)
			var c := at_depth(two[next], to)
			var d := at_depth(two[at], to)
			var normal: Vector3 = (b - a).cross(c - a).normalized()
			quad(a, b, c, d, normal if normal.dot((a + c) * 0.5 - middle) > 0.0 else -normal)

	func band(inner: PackedVector2Array, outer: PackedVector2Array, depth: float, normal: Vector3) -> void:
		for at: int in inner.size() - 1:
			quad(at_depth(inner[at], depth), at_depth(inner[at + 1], depth), at_depth(outer[at + 1], depth), at_depth(outer[at], depth), normal)

	func foot(rim: PackedVector2Array, inner: PackedVector2Array, outer: PackedVector2Array, deep: float, thick: float) -> void:
		var half: float = rim[-1].x
		var ring := PackedVector2Array([Vector2(-half, -thick), Vector2(half, -thick), Vector2(half, 0.0), Vector2(outer[-1].x, 0.0),
			Vector2(outer[-1].x, -deep), Vector2(inner[-1].x, -deep), Vector2(inner[-1].x, 0.0), Vector2(inner[0].x, 0.0),
			Vector2(inner[0].x, -deep), Vector2(outer[0].x, -deep), Vector2(outer[0].x, 0.0), Vector2(-half, 0.0)])
		var corners: PackedInt32Array = Geometry2D.triangulate_polygon(ring)
		for at: int in range(0, corners.size(), 3):
			triangle(on_floor(ring[corners[at]]), on_floor(ring[corners[at + 1]]), on_floor(ring[corners[at + 2]]), Vector3.DOWN)

	func mesh() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		var uvs := PackedVector2Array()
		uvs.resize(points.size())
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var colours := PackedColorArray()
		colours.resize(points.size())
		colours.fill(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = colours
		var made := ArrayMesh.new()
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made

	static func at_depth(point: Vector2, depth: float) -> Vector3:
		return Vector3(point.x, point.y, depth)

	static func on_floor(point: Vector2) -> Vector3:
		return Vector3(point.x, 0.0, point.y)

	static func middle_of(rim: PackedVector2Array) -> Vector2:
		var middle := Vector2.ZERO
		for point: Vector2 in rim:
			middle += point / rim.size()
		return middle
