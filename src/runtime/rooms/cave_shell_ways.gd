class_name CaveShellWays
extends RefCounted

static func on_floor(view: MapRoomView, ground: Node3D, anchor: Dictionary, direction: String) -> Dictionary:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or direction != "up" or anchor.is_empty() or anchor.has("ground_way"):
		return anchor
	var in_room: Vector3 = ground.transform * WayShape.point(anchor)
	var rise: float = snappedf(maxf(field.floor_at(in_room.x, in_room.z), 0.0), 0.01)
	if is_equal_approx(rise, float(anchor.get(WayShape.FLOOR_RISE, 0.0))):
		return anchor
	var on: Dictionary = anchor.duplicate()
	on[WayShape.FLOOR_RISE] = rise
	return on

static func seat(well: Node3D, anchor: Dictionary) -> void:
	var rise: float = float(anchor.get(WayShape.FLOOR_RISE, 0.0))
	if rise == 0.0:
		return
	var at: Placement.Spot = Placement.spot(Callable())
	at.level = well.position.y + rise
	Placement.place(well, at, Placement.Footing.HANG)
