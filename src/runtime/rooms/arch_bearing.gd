class_name ArchBearing
extends RefCounted
## Which way a loose arch faces (a kind's `along_way`: the archways and the grown and root arches): its passage lies along
## the way it stands on. Moved out of PropSlots and MapProps, which are at their size.

## Turns a loose arch in `slot` along its way, unless a hand's facing already turned it (`item`'s `facing`, not on a span),
## it stands on a side (that side's way through already) or in a portal.
static func face_loose(slot: Dictionary, spec: Dictionary, item: Dictionary, place_kind: String, catalogue: MapCatalogue, room_id: String) -> void:
	if (item.has("facing") and place_kind != "span") or not bool(spec.get("along_way", false)):
		return
	if int(slot.get("side", -1)) < 0 and not bool(slot.get("portal", false)):
		slot["yaw"] = Compass.yaw_of(way_bearing(catalogue.exits_of(room_id), slot["position"]))

## The bearing an arch standing loose at `position` in a room faces, so that its passage lies along the way it stands on
## (a kind's `along_way`: the archways and the grown arches; the user, 2026-11-05: "the archways need to be rotated
## according the direction they should face. Not just always west or always south"). An arch's passage runs front to
## back, so 0 lays it on a north-south way and 90 on an east-west one. Off the middle (over 2 from it) it stands on the
## way to the nearest side, where that side has an exit; else on the axis with the most exits of `exits` (the room's
## catalogue exits), a tie going to the axis with a ROAD exit, then north-south.
static func way_bearing(exits: Dictionary, position: Vector3) -> float:
	var open := func(direction: String) -> bool:
		return exits.has(direction) and not ((exits[direction] as Dictionary).get("outgoing", []) as Array).is_empty()
	var east: float = position.x
	var north: float = -position.z
	if Vector2(east, north).length() > 2.0:
		var nearest: String = ("east" if east > 0.0 else "west") if absf(east) > absf(north) else ("north" if north > 0.0 else "south")
		if open.call(nearest):
			return 90.0 if nearest in ["east", "west"] else 0.0
	var across: int = int(open.call("north")) + int(open.call("south"))
	var along: int = int(open.call("east")) + int(open.call("west"))
	if along != across:
		return 90.0 if along > across else 0.0
	var road := func(direction: String) -> bool:
		return open.call(direction) and ((exits[direction] as Dictionary).get("flags", []) as Array).has("ROAD")
	if (road.call("east") or road.call("west")) and not (road.call("north") or road.call("south")):
		return 90.0
	return 0.0
