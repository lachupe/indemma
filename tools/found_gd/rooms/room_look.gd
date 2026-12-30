class_name RoomLook
extends RefCounted


static func adopt(overlay: MapOverlay) -> MapOverlay:
	overlay.look_rule = resolve
	return overlay

static func resolve(overlay: MapOverlay, catalogue: MapCatalogue, id: String) -> Dictionary:
	if not BuildClock.on:
		return resolve_body(overlay, catalogue, id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = resolve_body(overlay, catalogue, id)
	BuildClock.leave(&"overlay.resolve", clock_at)
	return result

static func resolve_body(overlay: MapOverlay, catalogue: MapCatalogue, id: String) -> Dictionary:
	var facts: Array = map_facts(overlay, catalogue, id)
	var terrain: String = facts[0]
	var area: String = facts[1]
	var room_patch: Variant = overlay.data["rooms"].get(id)
	var region: String = str(room_patch["region"]) if room_patch is Dictionary and (room_patch as Dictionary).has("region") \
		else str(overlay.data["areas"].get(area, {}).get("region", ""))
	var terrain_patch: Variant = overlay.data["terrain"].get(terrain)
	var region_patch: Variant = overlay.data["regions"].get(region)
	var house: String = CaveRule.cellar_house(catalogue, overlay, id)
	var builders: String = CaveRule.kit_culture(catalogue, overlay, id)
	var read_builders: String = CaveRule.read_culture(catalogue, overlay, id)
	var area_patch: Variant = overlay.data["areas"].get(area)
	var street: String = MaterialRule.street_floor(terrain, area_patch, room_patch, read_builders)
	var rural: String = "|rural" if bool(facts[2]) else ""
	var complex: String = ComplexRule.culture_of(area_patch) if Vocab.has_terrain("walled", terrain) and catalogue.room_table.has(id) else ""
	var drowned: bool = CaveRule.water_hollow(catalogue, overlay, id)
	var key: String = "%s|%s|%s|%s" % [id, builders, read_builders, street] \
		if room_patch != null or not complex.is_empty() or not house.is_empty() or drowned \
		else "%s|%s|%s|%s|%s|%s%s" % [terrain, region, area, builders, read_builders, street, rural]
	return overlay.remembered_look(catalogue, key, [terrain_patch, region_patch, room_patch],
		compose.bind(overlay, catalogue, id, terrain, terrain_patch, region_patch, room_patch, builders, read_builders, street, complex, house, drowned))

static func compose(overlay: MapOverlay, catalogue: MapCatalogue, id: String, terrain: String, terrain_patch: Variant, region_patch: Variant,
		room_patch: Variant, builders: String, read_builders: String, street: String, complex: String, house: String,
		drowned: bool) -> Dictionary:
	var result: Dictionary = {}
	for patch: Dictionary in [
		terrain_patch if terrain_patch != null else {},
		region_patch if region_patch != null else {},
		room_patch if room_patch != null else {},
	]:
		overlay.merge_patch(result, patch)
	var merged_masonry: String = str(result.get("masonry", ""))
	var before_lay: Variant = result.get("materials")
	var description: String = catalogue.field(id, "description", "") if catalogue.room_table.has(id) else ""
	var stated: String = str((room_patch as Dictionary).get("masonry", "")) if room_patch is Dictionary else ""
	var found: Dictionary = {}
	if not complex.is_empty():
		found = ComplexRule.verdict(complex, terrain, catalogue.room_table.name_of(id), description, result.get("materials"),
			stated, read_builders)
		if not house.is_empty() and str(found["wears"]) == ComplexRule.NATURAL:
			found = {}
		else:
			ComplexRule.lay(result, complex, found)
	var region_states: bool = region_patch is Dictionary and (region_patch as Dictionary).has("masonry")
	var masonry: Dictionary = MasonryRule.of(merged_masonry, stated,
		(room_patch as Dictionary).get("materials") if room_patch is Dictionary else null, before_lay, description,
		CaveRule.applies_to(terrain) or region_states, found, complex, builders, read_builders,
		MasonryRule.in_rock(terrain, not complex.is_empty() or region_states,
			catalogue.room_table.name_of(id) if catalogue.room_table.has(id) else ""))
	if not house.is_empty() and str(found.get("wears", ComplexRule.OWN)) != ComplexRule.COMPLEX:
		masonry = {"masonry": "worked", "hewn": false, "cut_kit": "", "stated": "worked"}
	if stated.is_empty() and drowned:
		masonry = {"masonry": "natural", "hewn": false, "cut_kit": "", "stated": "natural"}
	if str(masonry["masonry"]).is_empty():
		result.erase("masonry")
	else:
		result["masonry"] = masonry["masonry"]
	if bool(masonry["hewn"]):
		result["hewn"] = true
	var cut_kit: String = str(masonry["cut_kit"])
	if not street.is_empty() and not WallKitRule.roofed(terrain, result):
		var own_said: Dictionary = {}
		if room_patch is Dictionary and (room_patch as Dictionary).has("ground_color"):
			own_said["ground_color_own"] = true
		if room_patch is Dictionary and (room_patch as Dictionary).has("road_style"):
			own_said["road_style_own"] = true
		result.merge(MaterialRule.street_patch(street, own_said), true)
	if builders.is_empty():
		result.erase("culture")
	else:
		result["culture"] = builders
	var said: Variant = result.get("materials")
	var kit: String = WallKitRule.kit_for(str(result.get("culture", "")),
		str((said as Dictionary).get("state", "")) if said is Dictionary else "",
		CaveRule.family_of(result, terrain, RoomFacts.up_a_tree(catalogue, overlay, id)),
		WallKitRule.roofed(terrain, result),
		MaterialRule.wall_look(said), str((said as Dictionary).get("walls", "")) if said is Dictionary else "")
	if not cut_kit.is_empty():
		kit = cut_kit
	kit = WallKitRule.rural_kit(kit, catalogue.room_table.name_of(id) if catalogue.room_table.has(id) else "", terrain)
	if kit.is_empty() and bool(result.get("hewn", false)):
		kit = WallKitRule.hewn_kit(str(result.get("culture", "")))
	if not kit.is_empty():
		result["wall_kit"] = kit
	return result

static func map_facts(overlay: MapOverlay, catalogue: MapCatalogue, id: String) -> Array:
	return overlay.remembered_map_facts(catalogue, id, read_map_facts)

static func read_map_facts(catalogue: MapCatalogue, id: String) -> Array:
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	return [terrain, catalogue.field(id, "area", ""),
		WallKitRule.rural(catalogue.room_table.name_of(id) if catalogue.room_table.has(id) else "", terrain)]

static func open_skies(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and str((entry as Dictionary).get("sky", "")) == SkyRule.OPEN:
			result[str(id)] = true
	return result

static func rock_floors(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and str((entry as Dictionary).get("masonry", "")) == ComplexRule.NATURAL:
			result[str(id)] = true
	return result

static func dry_rooms(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		var value: Variant = (entry as Dictionary).get("water_dry") if entry is Dictionary else null
		if value is Dictionary and str((value as Dictionary).get("ground", "")) in ["land", "bed", "water"]:
			result[str(id)] = str((value as Dictionary)["ground"])
	return result

static func laid_floors(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.data.get("rooms", {})
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		var materials: Variant = (entry as Dictionary).get("materials") if entry is Dictionary else null
		if materials is Dictionary and not str((materials as Dictionary).get("floor_look", "")).is_empty():
			result[str(id)] = true
	return result
