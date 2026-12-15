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
			return (saved["slot"] as Dictionary).duplicate()
	return PropPlan.anchored(line)
