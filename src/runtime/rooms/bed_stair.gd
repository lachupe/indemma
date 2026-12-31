class_name BedStair
extends RefCounted
const LapSpy_bed_stair = preload("res://tools/lap_spy.gd")

const NODE: String = "BedStair%d"
const SIDES: StringName = &"bed_stairs"
const LEAST_GAP: float = ReliefMaths.RAMP_REACH * 0.5
const COURSE_STEPS: int = 3
const CHEEK_BLOCK: float = 1.25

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
	LapSpy_bed_stair.lap("bed_stair:25")
	var found: Array[Flight] = []
	LapSpy_bed_stair.lap("bed_stair:26")
	for row: int in range(ReliefMaths.LIFT_AT + 10, relief.size() - 5, 6):
		LapSpy_bed_stair.lap("bed_stair:27")
		if int(relief[row]) < ReliefMaths.RAMP_CODE or relief[row + 3] <= LEAST_GAP + ReliefMaths.NONE_EPSILON:
			LapSpy_bed_stair.lap("bed_stair:28")
			continue
		LapSpy_bed_stair.lap("bed_stair:29")
		var flight := Flight.new()
		LapSpy_bed_stair.lap("bed_stair:30")
		flight.side = int(relief[row]) % ReliefMaths.ABUTMENT_CODE
		LapSpy_bed_stair.lap("bed_stair:31")
		flight.gap = relief[row + 3]
		LapSpy_bed_stair.lap("bed_stair:32")
		flight.reach = ReliefMaths.ramp_reach(int(relief[row]), flight.gap)
		LapSpy_bed_stair.lap("bed_stair:33")
		var length: float = relief[row + 2] - relief[row + 1]
		LapSpy_bed_stair.lap("bed_stair:34")
		flight.wide = length * ReliefMaths.RAMP_LEVEL
		LapSpy_bed_stair.lap("bed_stair:35")
		flight.cheek = length * 0.5 * ReliefMaths.RAMP_CHEEK
		LapSpy_bed_stair.lap("bed_stair:36")
		var normal: Vector3 = RectIndex.side_normal(flight.side)
		LapSpy_bed_stair.lap("bed_stair:37")
		var tangent: Vector3 = Vector3.BACK if flight.side % 2 == 0 else Vector3.RIGHT
		LapSpy_bed_stair.lap("bed_stair:38")
		flight.place = Transform3D(Basis(Vector3.UP.cross(normal), Vector3.UP, normal),
			normal * Grid.SIZE * 0.5 + tangent * (relief[row + 1] + relief[row + 2]) * 0.5)
		LapSpy_bed_stair.lap("bed_stair:40")
		found.append(flight)
	LapSpy_bed_stair.lap("bed_stair:41")
	return found

static func build(view: MapRoomView) -> void:
	LapSpy_bed_stair.lap("bed_stair:44")
	if view.miniature or view.surfaced:
		LapSpy_bed_stair.lap("bed_stair:45")
		return
	LapSpy_bed_stair.lap("bed_stair:46")
	var sides: Array[int] = []
	LapSpy_bed_stair.lap("bed_stair:47")
	for flight: Flight in flights(view.ground_facts.relief):
		LapSpy_bed_stair.lap("bed_stair:48")
		if taken(flight, view.anchors):
			LapSpy_bed_stair.lap("bed_stair:49")
			continue
		LapSpy_bed_stair.lap("bed_stair:50")
		var stair := MeshInstance3D.new()
		LapSpy_bed_stair.lap("bed_stair:51")
		stair.name = NODE % flight.side
		LapSpy_bed_stair.lap("bed_stair:52")
		stair.mesh = mesh_of(view.stair_kit(), flight)
		LapSpy_bed_stair.lap("bed_stair:53")
		stair.transform = flight.place
		LapSpy_bed_stair.lap("bed_stair:54")
		stair.material_override = KitStair.material(view)
		LapSpy_bed_stair.lap("bed_stair:55")
		DrawReach.cast(stair)
		LapSpy_bed_stair.lap("bed_stair:56")
		RoomGroundFrame.ground_node(view).add_child(stair)
		LapSpy_bed_stair.lap("bed_stair:57")
		sides.append(flight.side)
	LapSpy_bed_stair.lap("bed_stair:58")
	if not sides.is_empty():
		LapSpy_bed_stair.lap("bed_stair:59")
		view.set_meta(SIDES, sides)

static func taken(flight: Flight, anchors: Dictionary) -> bool:
	LapSpy_bed_stair.lap("bed_stair:62")
	var space: AABB = flight.space()
	LapSpy_bed_stair.lap("bed_stair:63")
	var ground := Rect2(space.position.x, space.position.z, space.size.x, space.size.z)
	LapSpy_bed_stair.lap("bed_stair:64")
	for direction: String in ["up", "down"]:
		LapSpy_bed_stair.lap("bed_stair:65")
		var anchor: Dictionary = TypedRead.dict(anchors, "exit:" + direction)
		LapSpy_bed_stair.lap("bed_stair:66")
		if not anchor.is_empty() and WayShape.stairwell_rect(direction, anchor).intersects(ground):
			LapSpy_bed_stair.lap("bed_stair:67")
			return true
	LapSpy_bed_stair.lap("bed_stair:68")
	return false

static func stands(view: MapRoomView, side: int) -> bool:
	LapSpy_bed_stair.lap("bed_stair:71")
	return view != null and view.has_meta(SIDES) and side in TypedRead.arr_of(view.get_meta(SIDES))

static func steps_of(flight: Flight) -> int:
	LapSpy_bed_stair.lap("bed_stair:74")
	var count: int = KitStair.steps(flight.gap, flight.reach)
	LapSpy_bed_stair.lap("bed_stair:75")
	return count if count > 0 else floori(flight.reach / KitStair.number("in_rooms", "least_tread") + 0.001)

static func mesh_of(kit: String, flight: Flight) -> Mesh:
	LapSpy_bed_stair.lap("bed_stair:78")
	var key: String = "bed_stair|%s|%.3f|%.3f|%.3f" % [kit, flight.gap, flight.reach, flight.wide]
	LapSpy_bed_stair.lap("bed_stair:79")
	return ModelMeshes.of(key, func() -> Mesh: return laid(KitStair.step_of(kit), flight))

static func laid(part: Mesh, flight: Flight) -> ArrayMesh:
	LapSpy_bed_stair.lap("bed_stair:82")
	var tool := SurfaceTool.new()
	LapSpy_bed_stair.lap("bed_stair:83")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_bed_stair.lap("bed_stair:84")
	var count: int = steps_of(flight)
	LapSpy_bed_stair.lap("bed_stair:85")
	var rise: float = flight.gap / count
	LapSpy_bed_stair.lap("bed_stair:86")
	var tread: float = flight.reach / count
	LapSpy_bed_stair.lap("bed_stair:87")
	var nose: float = KitStair.number("in_rooms", "nose")
	LapSpy_bed_stair.lap("bed_stair:88")
	for step: int in count:
		LapSpy_bed_stair.lap("bed_stair:89")
		KitStair.lay_block(tool, part, AABB(Vector3(-flight.wide * 0.5, step * rise, step * tread - flight.reach - nose),
			Vector3(flight.wide, rise, tread + nose)))
	LapSpy_bed_stair.lap("bed_stair:91")
	for low: int in range(0, count, COURSE_STEPS):
		LapSpy_bed_stair.lap("bed_stair:92")
		var from: float = maxi(low - 1, 0) * tread - flight.reach
		LapSpy_bed_stair.lap("bed_stair:93")
		var high: int = mini(low + COURSE_STEPS, count)
		LapSpy_bed_stair.lap("bed_stair:94")
		var blocks: int = maxi(1, roundi(-from / CHEEK_BLOCK))
		LapSpy_bed_stair.lap("bed_stair:95")
		var length: float = -from / blocks
		LapSpy_bed_stair.lap("bed_stair:96")
		for block: int in blocks:
			LapSpy_bed_stair.lap("bed_stair:97")
			for left: float in [-flight.wide * 0.5 - flight.cheek, flight.wide * 0.5]:
				LapSpy_bed_stair.lap("bed_stair:98")
				KitStair.lay_block(tool, part, AABB(Vector3(left, low * rise, from + block * length),
					Vector3(flight.cheek, (high - low) * rise, length)))
	LapSpy_bed_stair.lap("bed_stair:100")
	return GpuReadback.made(tool)
