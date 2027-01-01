class_name SeatedSlab
extends RefCounted

## A moving slab before the worked wall it shuts (the row's leaf.seat, bake/cave_shell/worked_slabs.py facts()): one solid with its opening's own
## head, its front in the stone of the room it stands in and its back in that of the room across. It turns about one hinge, into the room it stands
## in, whichever room it is opened from.

const SWING: float = PI / 2.0
const BACK: String = "SlabBack"

static func seat_of(leaf: Dictionary) -> Dictionary:
	return TypedRead.dict(leaf, "seat") if TypedRead.text(leaf, "kind") == "slab" else {}

## Hangs the slab of `seat` in `node`, a frame on the middle of the opening, +Z out of the room of the side it is drawn from, with the room's own zero
## at `zero` in it: `turned` where that is the room across.
static func hang(view: MapRoomView, node: Node3D, seat: Dictionary, zero: float, turned: bool, front: Material, back: Material) -> WayLooks.Slab:
	var out: float = TypedRead.num(seat, "out")
	var thick: float = TypedRead.num(seat, "thick")
	var faces: Array[Mesh] = meshes(seat)
	var slab := WayLooks.Slab.new()
	slab.name = WayLooks.PIECE
	slab.mesh = faces[0]
	slab.near = out + thick
	slab.far = -out
	slab.half = TypedRead.num(seat, "hinge")
	wear(slab, front)
	slab.set_meta("made", "wall")
	node.add_child(slab)
	var behind := MeshInstance3D.new()
	behind.name = BACK
	behind.mesh = faces[1]
	wear(behind, back)
	slab.add_child(behind)
	var frame := Transform3D(Basis(Vector3.UP, PI) if turned else Basis(), Vector3(0.0, zero, 0.0))
	var hinge := Vector3(slab.half, 0.0, -out)
	WayLid.hang_leaf(view, slab, frame, Vector3.DOWN, hinge, Vector3.ONE, Transform3D(Basis(), Vector3(-slab.half, 0.0, 0.0)), SWING)
	Door.of(slab).fixed = true
	var tall: float = slab.mesh.get_aabb().size.y
	node.add_child(WayObject.collider(Vector3(2.0 * slab.half, tall, thick), frame * Vector3(0.0, tall * 0.5, -out - thick * 0.5)))
	return slab

static func wear(piece: MeshInstance3D, material: Material) -> void:
	piece.material_override = material
	piece.set_meta("opaque_material", material)

## [the slab's front and edges, its back], its back on z = 0 and its thickness towards -Z, standing on y = 0.
static func meshes(seat: Dictionary) -> Array[Mesh]:
	var thick: float = TypedRead.num(seat, "thick")
	var rim := outline(seat)
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var facing := PackedVector3Array()
	var middle := Vector2.ZERO
	for point: Vector2 in rim:
		middle += point / rim.size()
	for at: int in rim.size():
		var one: Vector2 = rim[at]
		var two: Vector2 = rim[(at + 1) % rim.size()]
		triangle(front, facing, Vector3(middle.x, middle.y, -thick), Vector3(one.x, one.y, -thick), Vector3(two.x, two.y, -thick), Vector3.FORWARD)
		var along := (two - one).normalized()
		var out := Vector3(along.y, -along.x, 0.0)
		if out.dot(Vector3(one.x - middle.x, one.y - middle.y, 0.0)) < 0.0:
			out = -out
		triangle(front, facing, Vector3(one.x, one.y, 0.0), Vector3(two.x, two.y, 0.0), Vector3(two.x, two.y, -thick), out)
		triangle(front, facing, Vector3(one.x, one.y, 0.0), Vector3(two.x, two.y, -thick), Vector3(one.x, one.y, -thick), out)
	var behind := PackedVector3Array()
	for at: int in rim.size():
		var one: Vector2 = rim[at]
		var two: Vector2 = rim[(at + 1) % rim.size()]
		triangle(back, behind, Vector3(middle.x, middle.y, 0.0), Vector3(one.x, one.y, 0.0), Vector3(two.x, two.y, 0.0), Vector3.BACK)
	return [solid(front, facing), solid(back, behind)]

## The slab's whole outline, round from one foot to the other.
static func outline(seat: Dictionary) -> PackedVector2Array:
	var right := PackedVector2Array()
	for said: Variant in TypedRead.arr(seat, "rim"):
		var point: Array = said
		right.append(Vector2(TypedRead.num_of(point[0]), TypedRead.num_of(point[1])))
	var out := PackedVector2Array()
	for at: int in range(right.size() - 1, 0, -1):
		out.append(Vector2(-right[at].x, right[at].y))
	for at: int in range(1, right.size()):
		out.append(right[at])
	return out

static func triangle(points: PackedVector3Array, normals: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var swap: bool = (b - a).cross(c - a).dot(normal) > 0.0
	for point: Vector3 in [a, c if swap else b, b if swap else c]:
		points.append(point)
		normals.append(normal)

static func solid(points: PackedVector3Array, normals: PackedVector3Array) -> ArrayMesh:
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
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
