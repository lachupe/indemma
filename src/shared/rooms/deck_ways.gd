class_name DeckWays
extends RefCounted

const DECK: String = "bridge"
const WET: String = "water_and_under"
const MODEL_LOOKS: Dictionary = {"br1219_stone_arch": "stone", "br1219_plank_rotten": "plank_ruined",
	"br1219_narrow_weathered_stone": "stone_bare", "br1219_fallen_trunk": "log", "ks2_dwarven_causeway_span": "stone",
	"br1219_ruined_stone": "stone_ruined", "br1219_elven_ornate": "marble", "lorien_stone_bridge": "marble", "br1219_web": "web", "opening_last_bridge": "stone",
	"opening_durins_bridge": "stone_bare"}

static func ways_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, known: Array[Dictionary]) -> PackedVector3Array:
	var ways := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var deck: String = level_deck(catalogue, overlay, id)
	if deck.is_empty():
		return ways
	var pinned: int = Grid.SIDES.find(PropNames.side_of(deck))
	var back: Basis = RectIndex.shape_back_of(catalogue.layout, id)
	for side: int in range(4):
		if pinned >= 0 and side % 2 == pinned % 2:
			continue
		if not TypedRead.arr(known[side], "targets").any(func(other: Variant) -> bool: return dry(catalogue, id, str(other))):
			continue
		var toward: Vector3 = known[side]["toward"]
		ways[side] = Vector3(toward.x, Grid.SIZE * 0.5 / (back.x.x if side % 2 == 0 else back.z.z), toward.z)
	return ways

static func level_deck(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if overlay == null or not BakedRooms.record(catalogue, id, "waterfront_deck").is_empty():
		return ""
	var deck: String = deck_of(catalogue, overlay, id)
	return deck if PropNames.kind_of(deck) == DECK and level_road(catalogue, id) else ""

static func deck_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	for item: Dictionary in DeckShape.one_deck(overlay.room_items(catalogue, id, false), {}):
		if DeckShape.is_deck(item):
			return str(item["prop"])
	return ""

static func level_road(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.layout.ground.deck_arch(id) > 0.0:
		return false
	var model: String = BridgeCatalogue.model(OverlayKeys.stable_key(catalogue, id))
	return model.is_empty() or model in BridgeCatalogue.JUNCTION_PIECES or MODEL_LOOKS.has(model)

static func dry(catalogue: MapCatalogue, id: String, other: String) -> bool:
	return other != id and not BakedRooms.water_terrain(catalogue, other) in Vocab.terrain(WET) and not catalogue.layout.undrawn(other)
