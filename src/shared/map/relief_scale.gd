class_name ReliefScale
extends RefCounted

# The mild miniature (TODO R.2 L4-B, docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"): a room of steep country drawn a little smaller than its
# cell, so that the land round it, which keeps its own scale, reads bigger ("It might be even great to make such rooms
# slight miniatures, all zoomed in a bit", the user, 2026-10-01). The trigger is data, a room's own overlay field
# `relief_scale` (0.70 to 1.0; unsaid is 1.0), which the perf session's Pandora placer writes for the surface areas it
# reads as steep; neighbours are given one scale, so that between them nothing changes size.
#
# What it does, and where:
# - apply(), a step of LayoutPipeline right after the spaces, gives such a room that scale as its contents' scale
#   (MapLayout.rects.scales, what scale_of() answers), as a hand's `scale` would: its walls' height, its props, its door,
#   the people in it (MapWindow.drawn_scale()) and how far the camera closes in follow from that, and a step between
#   it and a room at another scale is walked, the size taken at the side the two share, as a miniature's visible step
#   is (Walker.size_at_door(), Navigator.calm_pace()).
# - RectIndex.size_basis() draws the room's view that much smaller east and north, about its cell's middle (of()),
#   so what stands in it draws in toward its middle.
# - Its ground keeps the land's scale (R.3 P2): everything that meets the ground stands in the view's Ground, drawn at the
#   land's scale (MapRoomView.ground, ground_basis()) -- the floor over the whole cell, its faces on the cell's line, its
#   ways up and down, its steep marks --, and GroundHeight.in_room() reads the ground at the land's scale (the view's
#   meta "relief_scale", set by MapTerrain.build()), so what stands on it stands on it. Its ground is one whole cell at
#   the land's scale, as a room of one cell at full size has (RoomFacts.land_cell()).
# - Alone or in a group (FIX.36 (1), the user, 2026-10-03: "If it's just one room, it should be in stead squeezed on the
#   trail / land of the parent room, most of the time. Otherwise the cliff"; lone()): a group of such rooms -- two or more
#   beside each other on one storey -- takes the cliff look against the rooms below it as rooms of one cell do
#   (GroundEdges.cliff_room()); a lone one stands on no face of its own: its ground runs on into the ground of the rooms
#   beside it, the trail it is a stretch of and the land round it, as a slope (MapElevation.squeezed()), but where a ledge
#   or a way up or down climbs between the two, or a built room's level floor keeps its wall. The ground's edge therefore still meets the land at
#   the cell's edge, eased to it in steep country as L4-A made it (TerrainFacts.land_edge()), and the margin the room
#   frees round itself is that ground: no hole in the land, no land under the room.
#
# Left alone: a room of a miniature or of any space or group, a room a hand sized, moved between cells or scaled
# (its own `scale` wins), and a room a space is entered from (its footprint is placed by the room's drawn basis). The
# minimap and the large map never read it: the 2D maps keep MMapper's grid and sizes. The rectangle index, beside(),
# the ground's mask and its rasters are untouched: the room still takes its whole cell.

## The range a room's `relief_scale` is kept in; a value outside it is clamped into it, and 1.0 is no change.
const LOWEST: float = 0.70
const HIGHEST: float = 1.0
## How near 1.0 a scale is taken as none.
const NONE_EPSILON: float = 0.0005

## The scale an overlay entry asks for, clamped to LOWEST..HIGHEST, or 1.0 where it says none.
static func asked(entry: Variant) -> float:
	if not entry is Dictionary or not OverlaySchema.finite_number((entry as Dictionary).get("relief_scale")):
		return 1.0
	return clampf(float(entry["relief_scale"]), LOWEST, HIGHEST)

## Whether a room may be drawn as a mild miniature at all: a room of the world, in no space or group, of one whole cell
## at its cell's middle, that no hand scaled and no space is entered from.
static func eligible(layout: MapLayout, id: String) -> bool:
	if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.space_of(id) != MapLayout.WORLD:
		return false
	if layout.realised(id) or layout.group_of(id) != MapLayout.WORLD:
		return false
	if layout.rects.sizes.has(id) or layout.rects.centres.has(id) or layout.rects.scales.has(id):
		return false
	return SpaceNesting.fronts_from(layout, id).is_empty()

## Gives every eligible room its overlay's `relief_scale` as its contents' scale (see the header). After
## MapLayout.apply_spaces(), which empties the scales and takes the hand's. Any thread that may write the layout.
static func apply(layout: MapLayout, overlay: MapOverlay) -> void:
	if overlay == null:
		return
	var rooms: Dictionary = overlay.rooms()
	for key: Variant in rooms:
		var scale: float = asked(rooms[key])
		if scale >= HIGHEST - NONE_EPSILON:
			continue
		var id: String = str(key)
		if eligible(layout, id):
			layout.rects.scales[id] = scale

## Whether a room is a mild miniature with no other beside it (FIX.36 (1)): of() under 1, and no room across any of its
## four sides on its storey is one too (MapLayout.beside()). Two or more beside each other are a group, whose sides
## against the rooms round them take the cliff look; a lone one is squeezed onto the ground round it
## (MapElevation.squeezed()). False for any room not drawn as a mild miniature.
static func lone(layout: MapLayout, id: String) -> bool:
	if of(layout, id) >= HIGHEST - NONE_EPSILON:
		return false
	for side: int in range(4):
		for other: Variant in layout.beside(id, side):
			if of(layout, str(other)) < HIGHEST - NONE_EPSILON and layout.storey_of(str(other)) == layout.storey_of(id):
				return false
	return true

## The scale a room is drawn at as a mild miniature, about its cell's middle; 1.0 for any other room. A room whose
## contents' scale no hand gave, of one whole cell of the world: only apply() scales such a room.
static func of(layout: MapLayout, id: String) -> float:
	if not BuildClock.on:
		return _of_body(layout, id)
	var clock_at: int = BuildClock.enter()
	var result: float = _of_body(layout, id)
	BuildClock.leave(&"ReliefScale.of", clock_at)
	return result

static func _of_body(layout: MapLayout, id: String) -> float:
	if layout.rects.scales.is_empty() or not layout.rects.scales.has(id) or layout.rects.sizes.has(id) or layout.rects.centres.has(id):
		return 1.0
	if layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD or not is_nan(RoomPositions.hand_scale(layout, id)):
		return 1.0
	return layout.rects.scales[id]
