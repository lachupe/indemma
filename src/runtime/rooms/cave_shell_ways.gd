class_name CaveShellWays
extends RefCounted
## A way up or down in a cave shell room (FEAT.212). Its room's layout stands it on the room's flat floor and wherever the plan put it, but the shell's
## floor rolls and its walls wander: a way up stood half in the rock and half under the floor, its arrow inside the rock (the user, 2026-11-24, at 117968
## Vast Cavern). Here it stands on the shell's own floor, and every arrow over the floor it stands on; the bake moved it in off the wall.

## Seats a way up `well` (MapRoomView.build_vertical_exit(), in `ground`'s frame), its arrow with it, on the shell's own floor. Where it stands
## in plan the bake decided and seated it off the wall (its way record: bake/cave_shell/ways.py seat_ups(), FIX.795): nothing moves it here.
## Nothing where the room has no shell.
static func seat(view: MapRoomView, ground: Node3D, well: Node3D, direction: String) -> void:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or direction != "up":   # a way down goes through the floor where the plan cut its hole (CaveShellDraw.cut_holes()); it stays
		return
	# Stood on the shell's floor where it rises over the room's own, its arrow with it.
	var shell_floor := func(point: Vector3) -> float:
		var in_room: Vector3 = ground.transform * point
		return point.y + maxf(field.floor_at(in_room.x, in_room.z), 0.0)
	Placement.place(well, Placement.spot(shell_floor), Placement.Footing.SLOPE)
