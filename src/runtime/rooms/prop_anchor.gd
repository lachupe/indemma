class_name PropAnchor
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

# Where an exact hand item stands (ADR 0210): its line's anchor read in the room's own frame, with no search, no random
# draw and no rule consulted. The line's form is OverlaySchema.exact_hand_error()'s; MapProps.lay_exact() draws what this
# returns.
#
# The room's frame is Grid.SIZE across whatever size the room is drawn at (the room's node is stretched over its cells,
# RectIndex.size_basis()), so a side line is Grid.SIZE / 2 from the middle and moves with the room when a map edit
# resizes it. East is +x, north is -z (PropSlots.pinned_slot()).
#
#   wall     on `side`'s line, `along` 0..1 from its west end (north and south walls) or north end (east and west
#            walls), `off` into the room, `up` over the room's floor level; `facing` turns it from straight into the room
#   floor    `at` [east, north]; `facing` a compass bearing; stood on the ground under it by MapProps.place()
#   ceiling  `at` [east, north], its top `drop` under the ceiling over that point (RoomCeiling.height_over())

## The compass bearing pointing into the room from each wall: a wall item's facing 0.
const INTO_ROOM: Dictionary = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
## Each wall's outward direction in the room's frame.
const OUTWARD: Dictionary = {"north": Vector3(0, 0, -1), "east": Vector3(1, 0, 0), "south": Vector3(0, 0, 1), "west": Vector3(-1, 0, 0)}

## Whether an item of the room's is an exact hand line (it has an `anchor`).
static func exact(item: Dictionary) -> bool:
	return item.has("anchor")

## {position: Vector3 in the room's frame (the item's base; a floor item's y is its lift over the ground, 0), yaw (radians,
## Compass.yaw_of()), hung: whether it hangs at its own height rather than standing on the ground, side: Grid.SIDES index
## of a wall item's wall or -1}. A ceiling item reads the room's ceiling (room, catalogue and overlay as
## RoomCeiling.height_over() takes them).
static func resolve(line: Dictionary, room: MapRoomView = null, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Dictionary:
	var half: float = Grid.SIZE / 2.0
	var facing: float = float(line.get("facing", 0.0))
	match str(line.get("anchor", "")):
		"wall":
			var side: String = str(line["side"])
			var outward: Vector3 = OUTWARD[side]
			var run: float = -half + clampf(float(line["along"]), 0.0, 1.0) * Grid.SIZE
			var on_line := Vector3(run, 0.0, outward.z * half) if side in ["north", "south"] else Vector3(outward.x * half, 0.0, run)
			var position: Vector3 = on_line - outward * float(line["off"]) + Vector3.UP * float(line["up"])
			return {"position": position, "yaw": Compass.yaw_of(float(INTO_ROOM[side]) + facing), "hung": true, "side": Grid.SIDES.find(side)}
		"floor":
			var at: Array = line["at"]
			return {"position": Vector3(float(at[0]), 0.0, -float(at[1])), "yaw": Compass.yaw_of(facing), "hung": false, "side": -1}
		"ceiling":
			var at: Array = line["at"]
			var point := Vector3(float(at[0]), 0.0, -float(at[1]))
			var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, point) if room != null else Grid.SIZE / 2.0
			return {"position": point + Vector3.UP * (ceiling - float(line["drop"]) - float(line["height"])), "yaw": Compass.yaw_of(facing), "hung": true, "side": -1}
	push_error("PropAnchor: a line with no known anchor: %s" % [line])
	return {}
