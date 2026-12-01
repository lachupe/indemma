class_name GroundCanopy
extends RefCounted

# Whether a room on the ground stands under a closed roof of tree crowns (MAPEDIT.686/687, the user at Dark Clump of
# Trees 5183, 2026-11-13: "this two room this and west are covered by canopy. Orcs can rest here away from the sun."). The
# one rule: TerrainDressing reads it for the trees and crowns it plants (CanopyWood), MapLighting for the light under
# them (gloom()), tests/ground_canopy_smoke.gd holds every room of it to its canopy pieces. Mirkwood and Dol Guldur are not
# its: a region with a `canopy` is a dark wood (TerrainDressing.dark_wood()), drawn as it was.
#
# Tiers, decided by Fable, 2026-11-14 (the game's flags as given: DARK no daylight, NO_SUNDEATH no sun):
#   CLOSED  a wood (FOREST, BRUSH) whose words close the crowns over it (CANOPY_WORDS with a tree named), or that the map
#           flags both DARK and NO_SUNDEATH: close-set trees and crowns over the ways through;
#   SHADED  a wood flagged NO_SUNDEATH alone, no words: a thicker wood, crowns meeting at its sides, no gloom;
#   LONE    open ground (FIELD, HILLS, ROAD) whose words put it under trees: one to three big trees at its sides
#           reaching over it, the ground and its ways kept.
# A wood flagged DARK alone is no canopy (the dark may have another cause). Never a room up a tree, indoors, under a roof
# or rock, raised into a tree, a bridge's deck, or drawn in a frame of its own.
#
# Main thread and loader threads alike: statics over a catalogue and an overlay, no state of its own.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

const NONE: StringName = &""
const CLOSED: StringName = &"closed"
const SHADED: StringName = &"shaded"
const LONE: StringName = &"lone"
const TIERS: Array[StringName] = [CLOSED, SHADED, LONE]

const WOOD_TERRAINS: Array[String] = ["FOREST", "BRUSH"]
const OPEN_TERRAINS: Array[String] = ["FIELD", "HILLS", "ROAD"]

## The light under the crowns, MapLighting's `gloom` (DarkWood keeps the character clear at any): a closed wood's with
## the map's DARK and without, open ground's under its trees the same; a shaded wood adds none (Fable, 2026-11-14).
const GLOOM := {CLOSED: Vector2(0.30, 0.55), LONE: Vector2(0.20, 0.45)}

## The tier of a room (NONE where it is no room of the rule).
static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> StringName:
	if overlay == null or not catalogue.rooms.has(id):
		return NONE
	var terrain: String = catalogue.field(id, "terrain", "")
	if not terrain in WOOD_TERRAINS and not terrain in OPEN_TERRAINS:
		return NONE
	var layout: MapLayout = catalogue.layout
	if layout == null or layout.frame_of(id) != MapLayout.WORLD:
		return NONE
	if float(overlay.resolve(catalogue, id).get("canopy", 0.0)) > 0.0:
		return NONE
	if MapPresentation.is_indoor(catalogue, overlay, id) or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN:
		return NONE
	if RoomFacts.stands_aloft(catalogue, overlay, id) or raised_into_tree(layout, id) or is_bridge(catalogue, overlay, id):
		return NONE
	var worded: bool = says_canopy(catalogue, id)
	if terrain in OPEN_TERRAINS:
		return LONE if worded else NONE
	var sunless: bool = catalogue.field(id, "sundeath", "") == "NO_SUNDEATH"
	if worded or (sunless and catalogue.field(id, "light", "") == "DARK"):
		return CLOSED
	return SHADED if sunless else NONE

## Whether the room's words close tree crowns over it: a canopy word and a tree named in the same words.
static func says_canopy(catalogue: MapCatalogue, id: String) -> bool:
	var words: String = RoomWords.joined(catalogue, id)
	return WordLists.rx("ground_canopy.CANOPY_WORDS").search(words) != null and WordLists.rx("ground_canopy.TREE_WORDS").search(words) != null

## Whether the words make its trees gnarled, twisted or dead (a closed wood stands a few dead ones then).
static func gnarled(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("ground_canopy.GNARLED_WORDS").search(RoomWords.joined(catalogue, id)) != null

## Whether the room's name is one big tree (open ground under it stands that one tree, the tallest).
static func one_tree(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("ground_canopy.ONE_TREE_NAME").search(RoomWords.name_of(catalogue, id)) != null

## A bridge (a span prop, a waterfront's deck) is its deck over the water, nothing grows on it (MapTerrain lays no dressing).
static func is_bridge(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span":
			return true
	return not MapPresentation.waterfront_deck(catalogue, overlay, id).is_empty()

## A room raised up into a tree by MapElevation is that tree's crown already (MapTerrain marks it `canopy`).
static func raised_into_tree(layout: MapLayout, id: String) -> bool:
	return layout.ground != null and layout.ground.raise_of(id) > MapElevation.SAME and str(layout.elevation_record(id).get("kind", "")) == "tree"

## The gloom the crowns over a room give (GLOOM), 0 for a shaded wood and a room of no tier.
static func gloom(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	var tier: StringName = of(catalogue, overlay, id)
	if not GLOOM.has(tier):
		return 0.0
	var pair: Vector2 = GLOOM[tier]
	return pair.y if catalogue.field(id, "light", "") == "DARK" else pair.x
