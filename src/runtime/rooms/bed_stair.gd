class_name BedStair
extends RefCounted

const NODE: String = "BedStair%d"
const SIDES: StringName = &"bed_stairs"
const LEAST_GAP: float = ReliefMaths.RAMP_REACH * 0.5
const COURSE_STEPS: int = 3
const CHEEK_BLOCK: float = 1.25

static var _meshes: Dictionary[String, ArrayMesh] = {}

class Flight:
	extends RefCounted

	var side: int = 0
	var gap: float = 0.0
	var reach: float = 0.0
	var wide: float = 0.0
	var cheek: float = 0.0
	var place := Transform3D.IDENTITY

	func space() -> AABB:
		var half: float = wide * 0.5 + cheek
		return place * AABB(Vector3(-half, 0.0, -reach), Vector3(half * 2.0, gap, reach))

static func flights(relief: PackedFloat32Array) -> Array[Flight]:
	var found: Array[Flight] = []
	for row: int in range(ReliefMaths.LIFT_AT + 10, relief.size() - 5, 6):
		if int(relief[row]) < ReliefMaths.RAMP_CODE or relief[row + 3] <= LEAST_GAP + ReliefMaths.NONE_EPSILON:
			continue
		var flight := Flight.new()
		flight.side = int(relief[row]) % ReliefMaths.ABUTMENT_CODE
		flight.gap = relief[row + 3]
		flight.reach = ReliefMaths.ramp_reach(flight.gap)
		var length: float = relief[row + 2] - relief[row + 1]
		flight.wide = length * ReliefMaths.RAMP_LEVEL
		flight.cheek = length * 0.5 * ReliefMaths.RAMP_CHEEK
		var normal: Vector3 = RectIndex.side_normal(flight.side)
		var tangent: Vector3 = Vector3.BACK if flight.side % 2 == 0 else Vector3.RIGHT
		flight.place = Transform3D(Basis(Vector3.UP.cross(normal), Vector3.UP, normal),
			normal * Grid.SIZE * 0.5 + tangent * (relief[row + 1] + relief[row + 2]) * 0.5)
		found.append(flight)
	return found

static func build(view: MapRoomView) -> void:
	if view.miniature or view.surfaced:
		return
	var sides: Array[int] = []
	for flight: Flight in flights(view.ground_facts.relief):
		if taken(flight, view.anchors):
			continue
		var stair := MeshInstance3D.new()
		stair.name = NODE % flight.side
		stair.mesh = mesh_of(view.wall_kit, flight)
		stair.transform = flight.place
		stair.material_override = KitStair.material(view)
		DrawReach.cast(stair)
		RoomGroundFrame.ground_node(view).add_child(stair)
		sides.append(flight.side)
	if not sides.is_empty():
		view.set_meta(SIDES, sides)

static func taken(flight: Flight, anchors: Dictionary) -> bool:
	var space: AABB = flight.space()
	var ground := Rect2(space.position.x, space.position.z, space.size.x, space.size.z)
	for direction: String in ["up", "down"]:
		var anchor: Dictionary = TypedRead.dict(anchors, "exit:" + direction)
		if not anchor.is_empty() and WayShape.stairwell_rect(direction, anchor).intersects(ground):
			return true
	return false

static func stands(view: MapRoomView, side: int) -> bool:
	return view != null and view.has_meta(SIDES) and side in TypedRead.arr_of(view.get_meta(SIDES))

static func steps_of(flight: Flight) -> int:
	var count: int = KitStair.steps(flight.gap, flight.reach)
	return count if count > 0 else floori(flight.reach / KitStair.number("in_rooms", "least_tread") + 0.001)

static func mesh_of(kit: String, flight: Flight) -> ArrayMesh:
	var key: String = "%s|%.3f|%.3f|%.3f" % [kit, flight.gap, flight.reach, flight.wide]
	return ModelMeshes.keep(_meshes, key, func() -> ArrayMesh: return laid(KitStair.step_of(kit), flight))

static func laid(part: Mesh, flight: Flight) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = steps_of(flight)
	var rise: float = flight.gap / count
	var tread: float = flight.reach / count
	var nose: float = KitStair.number("in_rooms", "nose")
	for step: int in count:
		KitStair.lay_block(tool, part, AABB(Vector3(-flight.wide * 0.5, step * rise, step * tread - flight.reach - nose),
			Vector3(flight.wide, rise, tread + nose)))
	for low: int in range(0, count, COURSE_STEPS):
		var from: float = maxi(low - 1, 0) * tread - flight.reach
		var high: int = mini(low + COURSE_STEPS, count)
		var blocks: int = maxi(1, roundi(-from / CHEEK_BLOCK))
		var length: float = -from / blocks
		for block: int in blocks:
			for left: float in [-flight.wide * 0.5 - flight.cheek, flight.wide * 0.5]:
				KitStair.lay_block(tool, part, AABB(Vector3(left, low * rise, from + block * length),
					Vector3(flight.cheek, (high - low) * rise, length)))
	return GpuReadback.made(tool)
