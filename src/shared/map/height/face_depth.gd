class_name FaceDepth
extends RefCounted

# How far the rock of a face reaches into a room (FIX.217): what the ways keep clear of. Split from MapElevation and
# TerrainFacts (ARCH.13 part 4): TerrainFacts reads MapElevation, so MapElevation names no TerrainFacts (the smoke holds
# it); this file reads both and neither reads it.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## How far into the room `id` the rock of the face at `side` reaches (FIX.217; the user at Ice Mound, 60221, 2026-10-15:
## "Whats up with the exit down?"): its way down stood in the north-west corner under the foot of the cliff up to the
## room 15 higher, and nothing of it showed. In the lower room the cliff's foot (MapElevation.CLIFF_REACH.z: its buttresses and
## batter take it that far whatever the gap), in the upper its shoulder (MapElevation.CLIFF_SHOULDER at the most), each and
## MapElevation.FACE_CLEAR; 0 where no face stands there, or one that is not drawn as rock (MapRoomView.face_look(): a ledge's face,
## one a way climbs, a tree's, one up to the cliff look's least height); with nobody across,
## land_face_depth(). Reads `on` (the catalogue's layout where null), as MapElevation.across() does: any thread.
static func face_depth(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> float:
	var layout: MapLayout = on if on != null else catalogue.layout
	# A miniature walked in place keeps its floors level and draws no face (MapRoomView.steps_across()), but for the
	# rooms of an open space, whose faces are drawn one off the other; land_face_depth() leaves those out too.
	if layout.realised(id) and not layout.in_open_space(id):
		return 0.0
	var step: Dictionary = MapElevation.across(catalogue, id, side, layout)
	if step.is_empty():
		return land_face_depth(layout, id, side)
	if not bool(step.get("face", false)) or bool(step.get("ledge", false)) or bool(step.get("climb", false)) \
			or bool(step.get("aloft", false)) or str(step.get("kind", "")) == "tree":
		return 0.0
	var ground: float = float(step.get("ground", step.get("rise", 0.0)))
	if absf(ground) <= TerrainFacts.CLIFF_LEAST:
		return 0.0
	# The foot's buttresses and batter take it out to MapElevation.CLIFF_REACH.z whatever the gap (build_cliff() clamps it there).
	return (MapElevation.CLIFF_REACH.z if ground > 0.0 else clampf(0.6 + 0.25 * absf(ground), MapElevation.CLIFF_SHOULDER.x, MapElevation.CLIFF_SHOULDER.y)) + MapElevation.FACE_CLEAR


## face_depth() at a side with nobody across, where the room meets the land of the cell beside at a face
## (MapRoomView.steps_across()'s first branch, land_side() on `layout`): in the lower room the cliff's toe
## (TerrainFacts.CLIFF_TOE.y at the most), in the upper the floor its top cuts back (TerrainFacts.CLIFF_WANDER), each
## and MapElevation.FACE_CLEAR; 0 where no face stands there or one under the cliff look's least height. Rooms of the world only.
static func land_face_depth(layout: MapLayout, id: String, side: int) -> float:
	if layout.frame_of(id) != MapLayout.WORLD or not layout.has_land() or layout.in_open_space(id) or MapElevation.on_grid(layout, id):
		return 0.0
	var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	if not layout.rooms_at(MapLayout.WORLD, beside).is_empty() or layout.covered(MapLayout.WORLD, beside):
		return 0.0
	var own: float = layout.ground.raise_of(id)
	var footprint: float = layout.footprint_level(beside)
	var land: float = (footprint if not is_nan(footprint) else layout.ground.at_cell(beside)) - layout.ground.ground_under(id)
	var edge: float = land if not is_nan(footprint) else land * 0.5
	var faced: bool = absf(own) > MapElevation.SAME or (is_nan(footprint) and not MapElevation.water_level(layout, id) and absf(edge) > MapElevation.CLIFF)
	var ground: float = edge - own
	if not faced or absf(ground) <= TerrainFacts.CLIFF_LEAST:
		return 0.0
	return (TerrainFacts.CLIFF_TOE.y if ground > 0.0 else TerrainFacts.CLIFF_WANDER) + MapElevation.FACE_CLEAR
