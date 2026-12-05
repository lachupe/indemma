class_name GroundCanopy
extends RefCounted


const MapElevation = preload("res://bake/ground/map_elevation.gd")

const NONE: StringName = &""
const CLOSED: StringName = &"closed"
const SHADED: StringName = &"shaded"
const LONE: StringName = &"lone"
const TIERS: Array[StringName] = [CLOSED, SHADED, LONE]

const WOOD_TERRAINS: Array[String] = ["FOREST", "BRUSH"]
const OPEN_TERRAINS: Array[String] = ["FIELD", "HILLS", "ROAD"]

const GLOOM := {CLOSED: Vector2(0.30, 0.55), LONE: Vector2(0.20, 0.45)}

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

static func says_canopy(catalogue: MapCatalogue, id: String) -> bool:
	var words: String = RoomWords.joined(catalogue, id)
	return WordLists.rx("ground_canopy.CANOPY_WORDS").search(words) != null and WordLists.rx("ground_canopy.TREE_WORDS").search(words) != null

static func gnarled(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("ground_canopy.GNARLED_WORDS").search(RoomWords.joined(catalogue, id)) != null

static func one_tree(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("ground_canopy.ONE_TREE_NAME").search(RoomWords.name_of(catalogue, id)) != null

static func is_bridge(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span":
			return true
	return not MapPresentation.waterfront_deck(catalogue, overlay, id).is_empty()

static func raised_into_tree(layout: MapLayout, id: String) -> bool:
	return layout.ground != null and layout.ground.raise_of(id) > MapElevation.SAME and str(layout.elevation_record(id).get("kind", "")) == "tree"

static func gloom(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	var tier: StringName = of(catalogue, overlay, id)
	if not GLOOM.has(tier):
		return 0.0
	var pair: Vector2 = GLOOM[tier]
	return pair.y if catalogue.field(id, "light", "") == "DARK" else pair.x
