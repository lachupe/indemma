class_name PropAnchor
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")

static func exact(item: Dictionary) -> bool:
	return item.has("anchor")

static func resolve(line: Dictionary, room: MapRoomView = null, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Dictionary:
	if str(line["anchor"]) == "ceiling":
		var at: Array = line["at"]
		var point := Vector3(float(at[0]), 0.0, -float(at[1]))
		var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, point) if room != null else Grid.SIZE / 2.0
		return {"position": point + Vector3.UP * (ceiling - float(line["drop"]) - float(line["height"])),
			"yaw": Compass.yaw_of(float(line.get("facing", 0.0))), "hung": true, "side": -1}
	if room != null and line.has("id"):
		var saved: Dictionary = room.prop_plan.get(line["id"], {})
		if saved.has("anchor") and saved["anchor"] == PropPlan.anchor_key(line):
			return on_the_rock((saved["slot"] as Dictionary).duplicate(), line, room)
	return on_the_rock(PropPlan.anchored(line), line, room)

static func on_the_rock(slot: Dictionary, line: Dictionary, room: MapRoomView) -> Dictionary:
	if str(line["anchor"]) != "wall" or slot.is_empty():
		return slot
	var flat: Vector3 = slot["position"]
	var off: float = float(line["off"])
	if not CaveRoomField.in_rock(room, flat, 0.0):
		return slot
	var seat: Vector3 = CaveRoomField.clear_of_rock(room, flat, off)
	if seat == Vector3.INF:
		return slot
	slot["position"] = Vector3(seat.x, flat.y, seat.z)
	var out: Vector3 = CaveRoomField.of(room).into(seat.x, seat.z)
	if out != Vector3.ZERO:
		slot["yaw"] = atan2(out.x, out.z) - deg_to_rad(float(line.get("facing", 0.0)))
	return slot

static func meet_the_rock(holder: Node3D, room: MapRoomView, group: Node3D) -> void:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field == null:
		return
	match str(holder.get_meta("anchor")):
		"wall":
			CaveWallArt.onto_rock(holder)
		"floor":
			var from: Vector3 = holder.position
			var clear: Vector3 = field.room_for(Vector3(from.x, 0.0, from.z), feet_of(holder))
			var ground: Callable = Placement.under_ground(room, group)
			var rise: float = ground.call(clear) - ground.call(from)
			holder.position = Vector3(clear.x, from.y + rise, clear.z)

static func feet_of(holder: Node3D) -> PackedVector2Array:
	var extent: AABB = holder.get_meta("extent")
	var feet := PackedVector2Array()
	for share: Vector2 in [Vector2(0.5, 0.5), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var foot: Vector3 = holder.basis * (extent.position + extent.size * Vector3(share.x, 0.0, share.y))
		feet.append(Vector2(foot.x, foot.z))
	return feet
