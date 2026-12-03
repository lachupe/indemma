# tier: fast
extends "res://tests/test_support.gd"

# Who built a room has one owner (docs/contracts/facts.json `place.people`, ADR 0231): bake/folk.py, the release's people step, before
# every Godot step. The game and the Godot bake steps read its record through PlacePeople alone (O1 slice 2). On made-up rooms:
#
# - every people of data/folk_sizes.json has a kit culture (PlacePeople.KIT_CULTURES): a culture word of the readings' vocabulary or none;
# - resolve()'s `culture` and wall kit follow the record alone: not a region's culture, not an area's, not a room reading's, not a
#   layer's `culture` (the game's own deciders, MapOverlay.place_culture/area_culture and WallKitRule.culture_of, are deleted);
# - read_culture() is the record's people where a word of the room or its site named them, none where only its place did;
#   said_culture() only where the room's own words did (a hand, its reading): its masonry, tint, earth streets (O1 slice 3);
# - the shipped record reads, with the level of every room it names.
#
#   ./run.sh --headless --script tests/place_people_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var folks: Dictionary = TypedRead.dict(FolkSize.table(), "folks")
	check(not folks.is_empty(), "data/folk_sizes.json names its peoples")
	for folk: String in folks:
		check(PlacePeople.KIT_CULTURES.has(folk), "The people %s has a kit culture (PlacePeople.KIT_CULTURES)" % folk)
		var kit: String = PlacePeople.kit_of(folk)
		check(kit.is_empty() or kit in OverlaySchema.MATERIAL_CULTURES, "%s's kit culture \"%s\" is a culture of the readings" % [folk, kit])
	check(PlacePeople.kit_of("dunedain") == "numenorean" and PlacePeople.kit_of("orc") == "orcish" and PlacePeople.kit_of("").is_empty(),
		"The Dunedain build as the Numenoreans, the orcs as orcs; nobody is no culture")

	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["regions"]["havens"] = {"culture": "elven"}
	overlay.data["areas"]["Havens"] = {"region": "havens", "culture": "elven"}
	for id: String in ["1", "2", "3", "4"]:
		LayoutOrder.add_room(map, id, Vector3i(int(id) * 2, 0, 0), "CITY", {}, {"area": "Havens"})
	# A reading and a layer that say other builders than the record: the record wins.
	overlay.set_room_entry("1", {"culture": "elven", "materials": {"culture": "elven"}})
	overlay.set_room_entry("3", {"materials": {"culture": "orcish"}})
	PlacePeople.use_record({"rooms": {"1": ["dwarven", "room reading"], "2": ["elven", "region"], "3": ["mannish", "spread"]}})
	var one: Dictionary = overlay.resolve(map, "1")
	check(str(one.get("culture", "")) == "dwarven" and str(one.get("wall_kit", "")) == "dwarven",
		"A room's culture and kit are the record's, not its reading's or its layer's: %s, %s" % [one.get("culture", ""), one.get("wall_kit", "")])
	check(str(overlay.resolve(map, "2").get("wall_kit", "")) == "elven", "The record's people of the region wear its kit")
	check(str(overlay.resolve(map, "3").get("culture", "")) == "mannish", "A reading of orcs the record does not take is not the builders")
	var four: Dictionary = overlay.resolve(map, "4")
	check(not four.has("culture") and str(four.get("wall_kit", "")).is_empty(),
		"A room the record names no people for has none, though its area and region say elven: %s" % [four])
	check(PlacePeople.read_culture(map, "1") == "dwarven" and PlacePeople.read_culture(map, "3") == "mannish"
		and PlacePeople.read_culture(map, "2").is_empty() and PlacePeople.read_culture(map, "4").is_empty(),
		"read_culture(): the room's or its site's words, never its place's")
	check(PlacePeople.said_culture(map, "1") == "dwarven" and PlacePeople.said_culture(map, "3").is_empty()
		and PlacePeople.said_culture(map, "2").is_empty() and PlacePeople.said_culture(map, "4").is_empty(),
		"said_culture(): the room's own words (a hand, its reading) only, never a spread's, a site's or its place's")
	check(str(one.get("masonry", "")) == "worked" and str(overlay.resolve(map, "3").get("masonry", "")) != "natural",
		"Its builders' masonry follows the record's said people, not the reading's own culture word (orcs' natural rock for 3)")
	check(PlacePeople.by(map, "2") == "region" and PlacePeople.of(map, "4").is_empty(), "by() is the chain's level, of() the people")
	check(MapRoof.is_elven(map, overlay, "2") and not MapRoof.is_elven(map, overlay, "1") and not MapRoof.is_elven(map, overlay, "4"),
		"The elven roofs follow the record, not the region")

	PlacePeople.reset()
	check(PlacePeople.path() == PlacePeople.PATH, "Without --people the game reads the shipped record")
	var shipped: Dictionary = PlacePeople.record()
	check(not TypedRead.dict(shipped, "people").is_empty() and TypedRead.dict(shipped, "people").size() == TypedRead.dict(shipped, "by").size(),
		"The shipped record names people and the level that named each")
	end_test(0)
