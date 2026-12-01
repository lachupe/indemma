extends RefCounted
## The wall pieces of a built room drawn out taller than a wall stretched over a face may be (RoomSides.FACE_STRETCH_MOST;
## TODO FIX.103): each mesh under a side's wall group and shell, its height in the room's own units. Used by
## tests/town_sides_smoke.gd.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
## RoomSides.FACE_STRETCH_MOST, said again so that the measure runs on code that has none.
const STRETCH_MOST: float = 1.5
## The tallest a wall's piece is at its own size (the kits' walls and half walls stand 4.15 to 4.4; an arch a quarter more).
const PIECE_MOST: float = 4.7

## "room side height" for each side of `view` standing in a face (`in_face`), or each that does not (a wall's foot
## carried down to lower ground, MapRoomView.reach_to_ground(); FIX.104), with a piece taller than PIECE_MOST stretched as far as it may be.
static func tall_sides(view: MapRoomView, in_face: bool = true) -> Array[String]:
	var found: Array[String] = []
	for side: int in range(mini(4, view.wall_groups.size())):
		# Only a side that stands in a face: a wall's foot carried down to lower ground is another rule's.
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		if str(step.get("kind", "")) == "tree" or (bool(step.get("face", false)) and not bool(step.get("plinth", false))) != in_face:
			continue
		var tallest: float = 0.0
		var seen: Dictionary = {}
		for holder: Node3D in [view.wall_groups[side], view.wall_shells[side]]:
			for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
				var piece := child as MeshInstance3D
				# The face itself and the way's own pieces are not the wall's: only what RoomSides stretches, the group's children.
				if piece.mesh == null or seen.has(piece) or not stretched(piece, holder):
					continue
				# A doorway's arch or a cave's mouth reaches down whole (MapRoomView.reach_to_ground()): no course repeats its opening.
				if not in_face and DoorArch.of(piece) != null:
					continue
				seen[piece] = true
				tallest = maxf(tallest, RoomCeiling.box_in(piece, view).size.y)
		if tallest > PIECE_MOST * STRETCH_MOST + 0.05:
			found.append("%s %s %.1f" % [view.id, Grid.SIDES[side], tallest])
	return found

## Whether a piece, or a node between it and its holder, is drawn taller than wide for its own shape: scaled up along y
## more than along x and z.
static func stretched(piece: Node, holder: Node) -> bool:
	var walk: Node = piece
	while walk != null and walk != holder:
		if walk is Node3D:
			var scale: Vector3 = (walk as Node3D).scale
			if scale.y > maxf(absf(scale.x), absf(scale.z)) * 1.2:
				return true
		walk = walk.get_parent()
	return false
