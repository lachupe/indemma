class_name SideWater
extends RefCounted

const WET: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

static func wet(catalogue: MapCatalogue, rooms: Array) -> bool:
	return rooms.any(func(id: Variant) -> bool: return catalogue.field(str(id), "terrain", "") in WET)

const WORDS_ROCK: Array[String] = ["cliff", "crag"]

static func words_over_bar(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, id: String, side: int, neighbours: Array) -> bool:
	if MapPresentation.river_bank(laid, id, side, neighbours) != "bar":
		return false
	if MapPresentation.side_kind(overlay.resolve(catalogue, id), side) in WORDS_ROCK:
		return true
	return neighbours.any(func(n: Variant) -> bool: return MapPresentation.side_kind(overlay.resolve(catalogue, str(n)), (side + 2) % 4) in WORDS_ROCK)

static func shore_kind(catalogue: MapCatalogue, laid: MapLayout, id: String, side: int, terrain: String) -> String:
	if terrain in Vocab.terrain("water") or laid == null or laid.frame_of(id) != MapLayout.WORLD or not laid.beside(id, side).is_empty():
		return "none"
	if not LandAsk.sea_at(laid, id, side, laid.cell_of(id) + MapPresentation.OFFSETS[side]):
		return "none"
	return "rock" if terrain in Vocab.terrain("rock_look") or MapPresentation.rocky_bank(catalogue, id) else "hedge"
