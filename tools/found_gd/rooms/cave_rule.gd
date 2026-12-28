class_name CaveRule
extends RefCounted

static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func hollow(terrain: String, sky: String, up_a_tree: bool, building: bool) -> bool:
	return applies_to(terrain) and not building and (up_a_tree or sky != SkyRule.ROOFED)

static func said_a_building(patch: Dictionary) -> bool:
	return bool(patch.get("building", false))

static func said_built_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var entry: Variant = overlay.data["rooms"].get(id)
	if entry is Dictionary and str((entry as Dictionary).get("masonry", "")) == "worked":
		return true
	var said: String = catalogue.room_table.name_of(id) + ". " + catalogue.field(id, "description", "").replace("\n", " ")
	return WordLists.rx("cave_rule.BUILT_WATER").search(said) != null

static func water_hollow(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var terrain: String = catalogue.field(id, "terrain", "")
	if terrain not in Vocab.terrain("water_and_under"):
		return false
	return SkyRule.on(catalogue, overlay, layout).look_sky(id) == SkyRule.UNDERGROUND and not said_built_water(catalogue, overlay, id)

static func hollow_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var terrain: String = catalogue.field(id, "terrain", "")
	if terrain in Vocab.terrain("water_and_under"):
		return water_hollow(catalogue, overlay, id, layout)
	if not applies_to(terrain) or not cellar_house(catalogue, overlay, id).is_empty():
		return false
	return hollow(terrain, SkyRule.on(catalogue, overlay, layout).look_sky(id), RoomFacts.up_a_tree(catalogue, overlay, id),
		said_a_building(overlay.resolve(catalogue, id)))

static func said_a_cave(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var description: String = catalogue.field(id, "description", "").replace("\n", " ")
	if WordLists.rx("masonry_rule.INDOOR_CAVE").search(catalogue.room_table.name_of(id)) != null:
		return true
	if WordLists.rx("complex_rule.CAVE_NAMES").search(description) != null or WordLists.rx("complex_rule.NATURAL_WORDS").search(description) != null:
		return true
	if WordLists.rx("cellar.DUG_WORDS").search(description) != null:
		return true
	var entry: Variant = overlay.data["rooms"].get(id)
	if not entry is Dictionary:
		return false
	var materials: Variant = (entry as Dictionary).get("materials")
	if str((entry as Dictionary).get("masonry", "")) == ComplexRule.NATURAL:
		return true
	return MaterialRule.walls_said_uncut(materials, description) and str((materials as Dictionary).get("walls", "")) in ComplexRule.UNCUT_WALLS

static func house_above(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var terrain: String = catalogue.field(id, "terrain", "")
	var name: String = catalogue.room_table.name_of(id)
	if applies_to(terrain) or WordLists.rx("masonry_rule.INDOOR_CAVE").search(name) != null or WordLists.rx("cellar.NO_HOUSE").search(name) != null:
		return false
	if terrain != "INDOORS" and (WordLists.rx("cellar.HOUSE_NAMES").search(name) == null or WordLists.rx("cellar.OUTSIDE_NAMES").search(name) != null):
		return false
	if WordLists.rx("cellar.ROCK_HOUSE").search(catalogue.field(id, "description", "").replace("\n", " ")) != null:
		return false
	return SkyRule.on(catalogue, overlay).sky(id) != SkyRule.UNDERGROUND

static func cellar_house(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if not catalogue.room_table.has(id) or not applies_to(catalogue.field(id, "terrain", "")):
		return ""
	for target: String in catalogue.room_table.leads(id, "up"):
		if not house_above(catalogue, overlay, target):
			continue
		if said_a_cave(catalogue, overlay, id) or RoomFacts.up_a_tree(catalogue, overlay, id):
			return ""
		return target
	return ""

static func default_family(terrain: String, sky: String, up_a_tree: bool, building: bool) -> String:
	return "natural" if hollow(terrain, sky, up_a_tree, building) else "worked"

static func family_of(patch: Dictionary, terrain: String, up_a_tree: bool) -> String:
	var sky: String = str(patch.get("look_sky", patch.get("sky", "")))
	return str(patch.get("masonry", default_family(terrain, sky, up_a_tree, said_a_building(patch))))

static func masonry_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary) -> String:
	return str(patch.get("masonry", "natural" if hollow_room(catalogue, overlay, id) else "worked"))

static func kit_culture(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var own: String = PlacePeople.kit_culture(catalogue, id)
	if not own.is_empty():
		return own
	var house: String = cellar_house(catalogue, overlay, id)
	return "" if house.is_empty() else PlacePeople.kit_culture(catalogue, house)

static func read_culture(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var own: String = PlacePeople.read_culture(catalogue, id)
	if not own.is_empty():
		return own
	var house: String = cellar_house(catalogue, overlay, id)
	return "" if house.is_empty() else PlacePeople.read_culture(catalogue, house)
