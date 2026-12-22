class_name SpaceFacts
extends RefCounted


static func records(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> Dictionary:
	var found: Dictionary = {}
	for space: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(space)
		var facts: Dictionary = {}
		if Settlements.palisaded_space(catalogue, overlay, layout, space):
			facts["p"] = true
			facts["c"] = Settlements.settlement_culture(catalogue, overlay, space)
			facts["g"] = Settlements.ring_gate(catalogue, space)
		var members: Array[String] = SpaceRead.members_of(layout, space)
		if Settlements.is_smial(catalogue, overlay, members):
			facts["sm"] = true
		if Settlements.is_home(catalogue, overlay, members):
			facts["hm"] = true
		if SpaceSchema.legend_house(record):
			facts["lh"] = legend_house(catalogue, overlay, record)
		if not facts.is_empty():
			found[str(space)] = facts
	return found

static func legend_house(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> Dictionary:
	var entrance: String = SpaceSchema.front_into(record)
	var front: String = SpaceSchema.front_room(record)
	var inside: Dictionary = overlay.resolve(catalogue, entrance) if catalogue.room_table.has(entrance) else {}
	var terrain: String = catalogue.layout.terrain_of(entrance) if catalogue.room_table.has(entrance) else "INDOORS"
	var family: String = str(inside.get("masonry", CaveRule.default_family(terrain, str(inside.get("look_sky", inside.get("sky", ""))),
		RoomFacts.up_a_tree(catalogue, overlay, entrance)))) if catalogue.room_table.has(entrance) else WallKits.DEFAULT_FAMILY
	var culture: String = PlacePeople.kit_culture(catalogue, front) if catalogue.room_table.has(front) else ""
	if culture.is_empty():
		culture = town_culture(catalogue, front)
	var own_kit: String = str(inside.get("wall_kit", ""))
	var kit: String = WallKits.under_roof(own_kit if not own_kit.is_empty() else WallKitRule.kit_for(culture, "", family, true))
	if kit.is_empty() and family == "worked":
		kit = WallKitRule.built_of(culture, true)[0]
	var anchor: String = front if not front.is_empty() else entrance
	return {"culture": culture, "kit": kit,
		"roof": MapBuildings.roof_facts(catalogue, overlay, [entrance], [Vector3i.ZERO], [entrance, anchor])}

static func town_culture(catalogue: MapCatalogue, id: String) -> String:
	if id.is_empty() or not catalogue.room_table.has(id):
		return ""
	var frame: StringName = catalogue.layout.frame_of(id)
	if frame == &"":
		return ""
	for member: Variant in catalogue.layout.space(frame).get("members", []):
		var found: String = PlacePeople.kit_culture(catalogue, str(member)) if catalogue.room_table.has(str(member)) else ""
		if not found.is_empty():
			return found
	return ""
