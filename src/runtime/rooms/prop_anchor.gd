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
