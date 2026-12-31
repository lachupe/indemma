class_name StairRun
extends RefCounted

const PASSAGE: String = "side passage"
const AT_LINE: float = 0.5
const LEAST_BEHIND: float = 1.0
const BESIDE: float = 0.1
const IN_FLOOR: String = "stair_run"

static func half() -> float:
	return WayShape.width() * 0.5 + BESIDE

static func behind(catalogue: MapCatalogue, lower: String) -> PackedVector3Array:
	var up: Array[String] = ["up"]
	var anchor: Dictionary = TypedRead.dict(RoomAnchors.placed_ways(catalogue, lower, up), "up")
	return run_of(catalogue.layout, lower, TypedRead.dict(anchor, "ground_way"))

static func run_of(layout: MapLayout, lower: String, way: Dictionary) -> PackedVector3Array:
	var none := PackedVector3Array()
	if not way.get("profile") is PackedVector3Array or TypedRead.text(way, "chosen_by") == PASSAGE or TypedRead.flag(way, "land"):
		return none
	var points: PackedVector3Array = (way["profile"] as PackedVector3Array).duplicate()
	if points.size() < 2:
		return none
	if points[0].y > points[-1].y:
		points.reverse()
	if points[-1].y - points[0].y <= ElevationRead.SAME:
		return none
	var upper: String = TypedRead.text(way, "hi") if TypedRead.text(way, "lo") == lower else TypedRead.text(way, "lo")
	for side: int in Grid.SIDES.size():
		if upper in layout.beside(lower, side) and absf(past_line(layout, lower, side, points[0])) <= AT_LINE \
				and past_line(layout, lower, side, points[-1]) >= LEAST_BEHIND:
			return points
	return none

static func past_line(layout: MapLayout, id: String, side: int, at: Vector3) -> float:
	var rect: Rect2 = layout.rect_of(id)
	match side:
		0: return rect.position.x * Grid.SIZE - at.x
		1: return -rect.end.y * Grid.SIZE - at.z
		2: return at.x - rect.end.x * Grid.SIZE
	return at.z + rect.position.y * Grid.SIZE

static func seen(catalogue: MapCatalogue, lower: String, upper: String) -> bool:
	return catalogue.drawn(lower) and catalogue.drawn(upper) and not behind(catalogue, lower).is_empty()

static func dug(catalogue: MapCatalogue, lower: String, upper: String) -> bool:
	var up: Array[String] = ["up"]
	var end: Dictionary = TypedRead.dict(WayRecords.ends(catalogue, lower, up), "up")
	var shell: TileStore = TileStore.of(catalogue)
	return TypedRead.text(end, "branch") == PASSAGE and shell != null and shell.owns(lower) and shell.owns(upper)

static func in_floor(run: PackedVector3Array, stands: Transform3D, point: Vector3) -> float:
	var local: Vector3 = stands.affine_inverse() * point
	var y: float = height_at(run, Vector2(local.x, local.z))
	return NAN if is_nan(y) else stands.origin.y + y

static func height_at(run: PackedVector3Array, at: Vector2) -> float:
	var nearest: float = half()
	var height: float = NAN
	for k: int in range(run.size() - 1):
		var from := Vector2(run[k].x, run[k].z)
		var step: Vector2 = Vector2(run[k + 1].x, run[k + 1].z) - from
		if step.is_zero_approx():
			continue
		var along: float = (at - from).dot(step) / step.length_squared()
		var off: float = absf((at - from).cross(step.normalized()))
		if along >= 0.0 and along <= 1.0 and off <= nearest:
			nearest = off
			height = minf(lerpf(run[k].y, run[k + 1].y, along), 0.0)
	return height

static func floor_hole(catalogue: MapCatalogue, upper: String, way: Dictionary, knowledge: WayKnowledge) -> Rect2:
	var lower: String = TypedRead.text(way, "lo") if TypedRead.text(way, "hi") == upper else TypedRead.text(way, "hi")
	if not catalogue.room_table.has(lower):
		return Rect2()
	var points: PackedVector3Array = run_of(catalogue.layout, lower, way)
	if points.is_empty() or not knowledge.sees_room(catalogue, lower):
		return Rect2()
	var rect: Rect2 = catalogue.layout.rect_of(upper)
	var middle: Vector2 = rect.get_center() * Grid.SIZE
	var foot := Vector2(points[0].x - middle.x, points[0].z + middle.y)
	var head := Vector2(points[-1].x - middle.x, points[-1].z + middle.y)
	var across: Vector2 = (head - foot).normalized().orthogonal().abs() * half()
	var hole: Rect2 = Rect2(foot, Vector2.ZERO).expand(head)
	hole = Rect2(hole.position - across, hole.size + across * 2.0)
	return Rect2(hole.position / rect.size, hole.size / rect.size)
