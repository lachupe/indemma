class_name CaveShellWays
extends RefCounted
## A way up or down in a cave shell room (FEAT.212). Its room's layout stands it on the room's flat floor and wherever the plan put it, but the shell's
## floor rolls and its walls wander: a way up stood half in the rock and half under the floor, its arrow inside the rock (the user, 2026-11-24, at 117968
## Vast Cavern). Here it stands on the shell's own floor, and every arrow over the floor it stands on; the bake moved it in off the wall.

## The anchor of the way `direction` of `view` with the floor it stands on (WayShape.FLOOR_RISE): a way up in a room with a shell, where the shell's
## floor rises over the room's own at the way's spot (its anchor's, in `ground`'s frame). The ONE place a way's floor in a shell is read (facts.json
## way.height); its reach is shortened by it (WayShape.reach_of()), so that it still ends at the storey above: 105740's climb, stood 0.62 up on the
## shell's floor at its rules' spot, reached 5.12, half a unit into the room over it (FIX.795 round 4). A way down goes through the floor where the
## plan cut its hole (CaveShellDraw.cut_holes()), and the anchor is returned as it is; so it is without a shell, and for a way over the ground
## (GroundWays), whose pieces WayBuilder.build_ground() stands on the drawn ground itself (Placement): lifted again, 109529's rock-cut steps stood
## 0.67 over it (ways_ends_smoke).
static func on_floor(view: MapRoomView, ground: Node3D, anchor: Dictionary, direction: String) -> Dictionary:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or direction != "up" or anchor.is_empty() or anchor.has("ground_way"):
		return anchor
	var in_room: Vector3 = ground.transform * RoomLayout.point(anchor)
	var rise: float = snappedf(maxf(field.floor_at(in_room.x, in_room.z), 0.0), 0.01)
	if is_equal_approx(rise, float(anchor.get(WayShape.FLOOR_RISE, 0.0))):
		return anchor
	var on: Dictionary = anchor.duplicate()
	on[WayShape.FLOOR_RISE] = rise
	return on

## Seats a way up `well` (MapRoomView.build_vertical_exit()), its arrow with it, on the floor its anchor stands it on (on_floor()). Where it stands in plan
## the bake decided and seated it off the wall (its way record: bake/cave_shell/ways.py seat_ups(), FIX.795): nothing moves it here.
static func seat(well: Node3D, anchor: Dictionary) -> void:
	var rise: float = float(anchor.get(WayShape.FLOOR_RISE, 0.0))
	if rise == 0.0:
		return
	var at: Placement.Spot = Placement.spot(Callable())
	at.level = well.position.y + rise
	Placement.place(well, at, Placement.Footing.HANG)
