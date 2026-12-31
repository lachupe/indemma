class_name RoomDoors
extends RefCounted
const LapSpy_room_doors = preload("res://tools/lap_spy.gd")
## The frames and openings cut in a built room's sides and the helpers their drawers share (moved out of MapRoomView,
## the architecture plan's phase 3). It draws no leaf: a side way's leaf and cover are WayObject's (FIX.794), a way end's lid and a
## model's own leaves WayLid's. Each function takes the room it builds in as `view`.

## The doors and the leaves of a built room, moved out of MapRoomView (the architecture plan's phase 3, map_room_view
## split 2): the frames and openings cut in a side, the doorway built in it, every kind of leaf hung in it (a kit's
## door, a clump of growth, a slab, a piece of furniture, a cloth or a web), how a leaf turns and swings, and the
## constants and helpers that only they use. Each function takes the room it builds in as `view` and reads what
## MapRoomView holds while its sides are built; MapRoomView keeps the state (`doors`, `door_entries`, `doors_away`).



## The edge's door on a side of the room being built (BakedEdges.door_on(), through the build's RoomBuild): what the room's own build
## (RoomSides) decides by, a side's family and whether its leaf is a piece of the wall. {} where the view has no build. Not a drawer's
## read: a WayObject's looks read only the way's row (FIX.794 slice 2f).
static func door_of(view: MapRoomView, side: int) -> Dictionary:
	LapSpy_room_doors.lap("room_doors:19")
	var build: RoomBuild = view.room_build
	LapSpy_room_doors.lap("room_doors:20")
	if build == null or build.catalogue == null or build.overlay == null:
		LapSpy_room_doors.lap("room_doors:21")
		return {}
	LapSpy_room_doors.lap("room_doors:22")
	return BakedEdges.door_on(build.catalogue, view.id, side)

## The height of the ground under `at`, a point in the side's frame `turn` inside `holder`, given in the side's frame:
## what a boulder, a mound, a log, a clump or a fence post stands on, so that none floats over the land's relief or sinks under it.
## The one ground (Placement.view_ground(): the land itself where it holds the room, else the room's drawn floor).
## The holder is a side's shell or wall group, or a piece of a long side (build_segments()), carried to the room.
static func ground_at(view: MapRoomView, holder: Node3D, turn: Transform3D, at: Vector3) -> float:
	LapSpy_room_doors.lap("room_doors:29")
	var to_view := Transform3D.IDENTITY
	LapSpy_room_doors.lap("room_doors:30")
	var node: Node = holder
	LapSpy_room_doors.lap("room_doors:31")
	while node != null and node != view:
		LapSpy_room_doors.lap("room_doors:32")
		if node is Node3D:
			LapSpy_room_doors.lap("room_doors:33")
			to_view = (node as Node3D).transform * to_view
		LapSpy_room_doors.lap("room_doors:34")
		node = node.get_parent()
	LapSpy_room_doors.lap("room_doors:35")
	var whole: Transform3D = to_view * turn
	LapSpy_room_doors.lap("room_doors:36")
	var foot: Vector3 = whole * Vector3(at.x, 0.0, at.z)
	LapSpy_room_doors.lap("room_doors:37")
	var rise: float = (whole.basis * Vector3.UP).y
	LapSpy_room_doors.lap("room_doors:38")
	if absf(rise) < 0.001:
		LapSpy_room_doors.lap("room_doors:39")
		return 0.0
	LapSpy_room_doors.lap("room_doors:40")
	return (float(Placement.view_ground(view).call(foot)) - foot.y) / rise

## The colour of a gate's and a fence's timber, authored in sRGB.
const GATE_TIMBER := Color(0.36, 0.27, 0.17)
## Half the gap a gate fills, between the inner faces of its posts.
const GATE_HALF: float = 1.3
## How far apart a fence's posts stand, at most; a palisade's stakes.
const FENCE_BAY: float = 2.3
