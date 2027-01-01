extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const LEAST_RISE: float = 0.3
const WALKER: float = 2.0
const WALL_TONE: float = 0.95
const LID_TONE: float = 0.85
const TOP_TONE: float = 0.06
const INWARD: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]


static func rise_over(view: MapRoomView, catalogue: MapCatalogue, up: Dictionary, scale: float) -> float:
	if catalogue == null or catalogue.layout == null or not hidden_above(view, catalogue):
		return 0.0
	return (WayShape.top_of(up, "up") + WALKER) / scale


static func into_dark(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	if catalogue == null or not catalogue.room_table.has(view.id):
		return false
	var over: Array[String] = catalogue.known_targets(view.id, "up")
	return not over.is_empty() and over.all(func(id: String) -> bool: return BakedRooms.look_sky(catalogue, id) in [BakedRooms.ROOFED, BakedRooms.UNDERGROUND])


static func hidden_above(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	if view.sky != BakedRooms.UNDERGROUND or not catalogue.room_table.has(view.id):
		return false
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(view.id)
	if StoreyRead.below_shown(layout, frame) or TypedRead.dict(layout.space(frame), "entry").has("hillside"):
		return false
	var over: Array[String] = catalogue.known_targets(view.id, "up")
	if over.is_empty():
		return false
	for other: String in over + RectIndex.above(layout, view.id):
		if BakedRooms.look_sky(catalogue, other) != BakedRooms.UNDERGROUND:
			return false
	return true


static func add(surface: SurfaceTool, plan: Dictionary, feet: Array[Array], colour: Color, uv: Vector2, grained: bool = false) -> void:
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var highest: float = -INF
	for foot: Array in feet:
		for point: Vector3 in foot:
			highest = maxf(highest, point.y)
	var cap: float = TypedRead.num(plan, "cap", INF)
	var top: float = highest + RoomCeiling.SHAFT_RISE if cap == INF else maxf(cap, highest + LEAST_RISE)
	top = maxf(top, TypedRead.num(plan, "shaft_top", 0.0))
	var lit: Color = colour * WALL_TONE
	var fades: bool = TypedRead.flag(plan, "shaft_dark")
	var far: Color = Color(colour * TOP_TONE, colour.a) if fades else lit
	var lid: Color = far if fades else colour * LID_TONE
	var still: Vector2 = Vector2(0.0, lit.clamp().r - far.clamp().r) if grained else Vector2.ZERO
	var fixed: Array[float] = [hole.position.x, hole.position.y, hole.end.x, hole.end.y]
	for side: int in range(4):
		var foot: Array = feet[side]
		for k: int in range(foot.size() - 1):
			var a: Vector3 = foot[k]
			var b: Vector3 = foot[k + 1]
			var low_a: Vector3 = a + Vector3.DOWN * RoomCeiling.SHAFT_FOOT
			var low_b: Vector3 = b + Vector3.DOWN * RoomCeiling.SHAFT_FOOT
			var high_a := Vector3(a.x, top, a.z)
			var high_b := Vector3(b.x, top, b.z)
			fading(surface, [low_a, low_b, high_b, high_a], INWARD[side], lit, far, uv, still)
			if absf(fixed[side]) >= half - 0.01:
				RoomCeiling.quad(surface, low_a, low_b, high_b, high_a, -INWARD[side], lit, uv)
	RoomCeiling.quad(surface, Vector3(fixed[0], top, fixed[1]), Vector3(fixed[2], top, fixed[1]), Vector3(fixed[2], top, fixed[3]),
		Vector3(fixed[0], top, fixed[3]), Vector3.DOWN, lid, uv)
	RoomCeiling.add_hole_trim(surface, hole, feet, colour)


static func fading(surface: SurfaceTool, corners: Array[Vector3], toward: Vector3, low: Color, high: Color, uv: Vector2, still: Vector2) -> void:
	var tones: Array[Color] = [low, low, high, high]
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if RoomCeiling.turned_away(corners[0], corners[1], corners[2], toward):
		order = [0, 2, 1, 0, 3, 2]
	for at: int in order:
		surface.set_normal(toward)
		surface.set_color(tones[at])
		surface.set_uv(uv + still if at > 1 else uv)
		surface.add_vertex(corners[at])
