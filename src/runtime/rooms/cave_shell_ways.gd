class_name CaveShellWays
extends RefCounted
## A way up or down in a cave shell room (FEAT.212). Its room's layout stands it on the room's flat floor and wherever the plan put it, but the shell's
## floor rolls and its walls wander: a way up stood half in the rock and half under the floor, its arrow inside the rock (the user, 2026-11-24, at 117968
## Vast Cavern). Here it stands on the shell's own floor, a way up moved in off the wall, and every arrow over the floor it stands on.

## How far inside the hollow a way up stands at the least, how far it may be moved in to get there, and in what steps.
const CLEAR: float = 1.4
const MOST_MOVE: float = 4.0
const STEP: float = 0.5

## Seats a way up `well` (MapRoomView.build_vertical_exit(), in `ground`'s frame), its arrow with it. Nothing where the room has no shell.
static func seat(view: MapRoomView, ground: Node3D, well: Node3D, direction: String) -> void:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or direction != "up":   # a way down goes through the floor where the plan cut its hole (CaveShellDraw.cut_holes()); it stays
		return
	# A way the bake placed was moved in off the wall there (bake/cave_shell/ways.py seat_ups(), ADR 0185): only a way it did not place is moved here.
	if not RoomLayout.baked(view.anchors.get("exit:up", {}) as Dictionary):
		var at: Vector3 = ground.transform * well.position
		var moved := Vector3.ZERO
		while field.depth_at(at.x + moved.x, at.z + moved.z) < CLEAR and moved.length() < MOST_MOVE:
			var inward: Vector3 = field.into(at.x + moved.x, at.z + moved.z)
			if inward == Vector3.ZERO:
				break
			moved += inward * STEP
		if moved != Vector3.ZERO:
			well.position += ground.transform.basis.inverse() * moved
	# Stood on the shell's floor where it rises over the room's own, its arrow with it.
	var shell_floor := func(point: Vector3) -> float:
		var in_room: Vector3 = ground.transform * point
		return point.y + maxf(field.floor_at(in_room.x, in_room.z), 0.0)
	Placement.place(well, Placement.spot(shell_floor), Placement.Footing.SLOPE)
