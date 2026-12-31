class_name StairPocket
extends RefCounted

const NAME: String = "StairPocket"
const WING: float = 1.0

static func in_floor(view: Node3D, point: Vector3) -> float:
	if view == null or not view.has_meta(StairRun.IN_FLOOR):
		return NAN
	var local: Vector3 = view.global_transform.affine_inverse() * point
	var y: float = StairRun.height_at(view.get_meta(StairRun.IN_FLOOR), Vector2(local.x, local.z))
	return NAN if is_nan(y) else view.global_position.y + y

static func stand(view: MapRoomView, side: int) -> void:
	if not "up" in view.vertical_exits:
		return
	var catalogue: MapCatalogue = view.catalogue_of()
	var face: Dictionary = climbed_face(catalogue, view.id, side)
	var upper: String = TypedRead.text(face, "far")
	if face.is_empty() or not StairRun.seen(catalogue, view.id, upper) or TileStore.of(catalogue).owns(upper):
		return
	var land: Node3D = RoomGroundFrame.land_frame(view)
	if land.has_node(NAME):
		return
	var local: PackedVector3Array = WayShape.local_points(catalogue.layout, view.id, StairRun.behind(catalogue, view.id))
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	mesher.shaft_stuff = WayMouth.lining(view)
	walls(mesher, local[0], local[-1], TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 + WING)
	var pocket := MeshInstance3D.new()
	pocket.name = NAME
	pocket.mesh = mesher.shaft_mesh()
	pocket.material_override = OpeningDark.shaft(view.kit_tint * mesher.colour_of(mesher.shaft_stuff))
	SightLand.mark(pocket)
	DrawReach.none(pocket)
	land.add_child(pocket)

static func climbed_face(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		if Grid.SIDES.find(TypedRead.text(face, "dir")) == side and TypedRead.text(face, "stands") == "up":
			return face
	return {}

static func walls(m: RoomWaysBuilder.Mesher, foot: Vector3, head: Vector3, opening: float) -> void:
	var out := Vector3(head.x - foot.x, 0.0, head.z - foot.z)
	var run: float = out.length()
	out /= run
	var across := Vector3(-out.z, 0.0, out.x)
	var half: float = StairRun.half()
	var wide: float = maxf(opening, half)
	var up: Vector3 = Vector3.UP * (head.y - foot.y)
	var front: Vector3 = foot + out * RoomFaces.BLIND_BACK
	var back: Vector3 = foot + out * run
	for hand: float in [-1.0, 1.0]:
		var near: Vector3 = front + across * half * hand
		var far: Vector3 = back + across * half * hand
		var edge: Vector3 = front + across * wide * hand
		m.shaft_quad(near + up, far + up, far, near, -across * hand)
		m.shaft_quad(edge + up, near + up, near, edge, -out)
	m.shaft_quad(back - across * half + up, back + across * half + up, back + across * half, back - across * half, -out)
	m.shaft_quad(front - across * half, front + across * half, back + across * half, back - across * half, Vector3.UP, 1.0)
	m.shaft_quad(foot - across * wide, foot + across * wide, front + across * wide, front - across * wide, Vector3.UP, 1.0)
