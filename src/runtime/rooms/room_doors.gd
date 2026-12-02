class_name RoomDoors
extends RefCounted
## The frames and openings cut in a built room's sides and the helpers their drawers share (moved out of MapRoomView,
## the architecture plan's phase 3). It draws no leaf: a side way's leaf and cover are WayObject's (FIX.794), a way end's lid and a
## model's own leaves WayLid's. Each function takes the room it builds in as `view`.

## The doors and the leaves of a built room, moved out of MapRoomView (the architecture plan's phase 3, map_room_view
## split 2): the frames and openings cut in a side, the doorway built in it, every kind of leaf hung in it (a kit's
## door, a clump of growth, a slab, a piece of furniture, a cloth or a web), how a leaf turns and swings, and the
## constants and helpers that only they use. Each function takes the room it builds in as `view` and reads what
## MapRoomView holds while its sides are built; MapRoomView keeps the state (`doors`, `door_entries`, `doors_away`).

## A building's room of a miniature (MapLayout.realise()) whose way out on a side leads, with no door, into rooms
## of the frame round the miniature -- the farmhouse's hall (929) into the fields at its north and west -- is closed
## on that stretch as a side with no way out, the way through it an opening in the wall (`boundary` is changed in
## place: its kind becomes MapPresentation.closed_kind()). By the map alone such a side is open floor, as between
## two rooms of one place; before R3 the room across was of another frame and the side was the miniature's edge
## (MapPresentation.edge_of_space()), a clean wall with the way in its middle, and that is what it is again.
## "Every side of a building's room that has no way out is closed" (docs/current/testing-and-tools.md, "Visual checks", I1). A side a hand set
## keeps what it was given; a room under the sky (a village's street into the fields) stays open.
static func close_to_frame(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int, neighbours: Array, boundary: Dictionary) -> void:
	var layout: MapLayout = catalogue.layout
	if str(boundary["kind"]) != "none" or neighbours.is_empty() or not layout.realised(view.id) or not view.indoor:
		return
	var own: StringName = layout.space_of(view.id)
	for other: Variant in neighbours:
		if layout.space_of(str(other)) == own:
			return
	if MapPresentation.stated_boundary(catalogue, overlay, view.id, side):
		return
	boundary["kind"] = MapPresentation.closed_kind(catalogue, overlay, view.id)

## A stretch of a side with nobody across it that faces the part of a miniature's footprint no room of it covers
## (`cell`, the cell across, is one a miniature's footprint takes: SpaceNesting.footprints()) is open: the land runs on
## over that part (WorldTerrain) and a hedge or a bank stood along nothing there, the edge of a map that goes on
## ("the anchor's side facing it is open, not a hedge along nothing", docs/current/testing-and-tools.md, "Visual checks", I1). A side with a way
## out or a door keeps it, and so does a building's room; a side a hand set keeps what it was given (`boundary` is
## changed in place).
##
## So does a town's room (MapPresentation.built_room(): a CITY street under the sky too): a side of a town with no way
## out is never open, and opening it here left the street standing open onto bare paving or land wherever a house's
## miniature stood beside it with no room of it across (TODO FIX.57: 25 such sides in 11 towns on adra.xml, every
## open no-exit side of a town that the built window left).
static func open_to_footprint(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int, cell: Vector3i, boundary: Dictionary) -> void:
	if view.indoor or str(boundary["kind"]) == "none" or bool(boundary["opening"]) or bool(boundary["door"]):
		return
	if MapPresentation.built_room(catalogue, overlay, view.id, catalogue.layout):
		return
	var layout: MapLayout = catalogue.layout
	var claim: Variant = SpaceNesting.footprints(layout, layout.frame_of(view.id)).get(cell)
	# Not a room of the miniature itself, whose own sides close it (close_to_frame()).
	if claim == null or not layout.miniature_space(StringName(str(claim))) or layout.space_of(view.id) == StringName(str(claim)):
		return
	if MapPresentation.stated_boundary(catalogue, overlay, view.id, side):
		return
	# With Discovery mode on, a miniature not drawn yet has no walls of its own there to close the side: it keeps its
	# own closed side, a city street's wall, not a gap onto the land past the rooms (FIX.38, Guild Street in Fornost
	# against the footprint of a house not found yet).
	if not catalogue.discovery.building_drawn(catalogue, layout.frame_of(view.id), cell):
		return
	boundary["kind"] = "none"

## Where along a side a door on open ground stands (build_boundary()): the middle, or four and a half
## units to either side where a way up or down stands in the middle there -- two slots besides the
## middle, so a door and a stair are not built into each other.
static func door_slot(view: MapRoomView, side: int) -> float:
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(0, 0, 1) if side % 2 == 0 else Vector3(1, 0, 0)
	for slot: float in [0.0, 4.5, -4.5]:
		var point: Vector3 = normal * (Grid.SIZE * 0.5 - 1.0) + along * slot
		if not RoomExits.in_stairwell(view, point, 1.4):
			return slot
	return 0.0

## The edge's door on a side of the room being built (EdgeWays.door_on(), through the build's RoomBuild), kept on the view as the build
## reads it: a WayObject draws its leaf again when the door is shut after being open, long after the build, and reads the same record
## (its kit, name, model and cloth). {} for none, or for a side never read during the build.
static func door_of(view: MapRoomView, side: int) -> Dictionary:
	var kept: Dictionary = view.get_meta(RECORDS, {})
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or build.overlay == null:
		return kept.get(side, {})
	var record: Dictionary = EdgeWays.door_on(build.catalogue, build.overlay, view.id, side)
	kept[side] = record
	view.set_meta(RECORDS, kept)
	return record

## The view's meta that keeps the door records read during its build (door_of()).
const RECORDS: StringName = &"door_records"

## The height of the ground under `at`, a point in the side's frame `turn` inside `holder`, given in the side's frame:
## what a boulder, a mound, a log, a clump or a fence post stands on, so that none floats over the land's relief or sinks under it.
## The one ground (Placement.view_ground(): the land itself where it holds the room, else the room's drawn floor).
## The holder is a side's shell or wall group, or a piece of a long side (build_segments()), carried to the room.
static func ground_at(view: MapRoomView, holder: Node3D, turn: Transform3D, at: Vector3) -> float:
	var to_view := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			to_view = (node as Node3D).transform * to_view
		node = node.get_parent()
	var whole: Transform3D = to_view * turn
	var foot: Vector3 = whole * Vector3(at.x, 0.0, at.z)
	var rise: float = (whole.basis * Vector3.UP).y
	if absf(rise) < 0.001:
		return 0.0
	return (float(Placement.view_ground(view).call(foot)) - foot.y) / rise

## The colour of a gate's and a fence's timber, authored in sRGB.
const GATE_TIMBER := Color(0.36, 0.27, 0.17)
## Half the gap a gate fills, between the inner faces of its posts.
const GATE_HALF: float = 1.3
## How far apart a fence's posts stand, at most; a palisade's stakes.
const FENCE_BAY: float = 2.3
