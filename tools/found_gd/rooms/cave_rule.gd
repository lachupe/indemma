class_name CaveRule
extends RefCounted


static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func hollow(terrain: String, sky: String, up_a_tree: bool) -> bool:
	return applies_to(terrain) and (up_a_tree or sky != SkyRule.ROOFED)

static func hollow_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var terrain: String = catalogue.field(id, "terrain", "")
	return applies_to(terrain) and hollow(terrain, SkyRule.on(catalogue, overlay, layout).look_sky(id), RoomFacts.up_a_tree(catalogue, overlay, id))

static func default_family(terrain: String, sky: String = "", up_a_tree: bool = false) -> String:
	return "natural" if hollow(terrain, sky, up_a_tree) else "worked"

static func masonry_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary) -> String:
	return str(patch.get("masonry", "natural" if hollow_room(catalogue, overlay, id) else "worked"))
