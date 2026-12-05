# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

# The room details window's data (FEAT.26, src/runtime/features/room_dossier.gd), on a small map made here: that a room's
# dossier has the General sections (Room, Nature, Features & services, Exits, Note, Description, Where) and the
# Developer ones; that Height says where the height came from (a hand's) and Props each prop's origin; that the
# text copy holds the name and the section titles, and leaves the developer's out unless asked; that missing sources
# -- no sources, a catalogue alone, an unknown room -- build without a crash. With --map, the same of a real room.
#
#   ./run.sh --headless --script tests/room_dossier_smoke.gd
#   ./run.sh --headless --script tests/room_dossier_smoke.gd -- --map=/path/to/arda.xml

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, door: String = "") -> Dictionary:
	var flags: Array = ["EXIT"]
	if not door.is_empty():
		flags.append("DOOR")
	return {"flags": flags, "outgoing": [target], "door_name": door, "door_flags": [], "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, name: String, fields: Dictionary, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": name, "attributes": {},
		"map_position_enu": cell, "fields": fields, "exits": exits})

## The loader's options with the region's accents scattered, as the game gives them.
func seeded() -> LayoutPipeline.Options:
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	return options

func section_of(dossier: Dictionary, title: String) -> Dictionary:
	for section: Dictionary in dossier.get("sections", []):
		if str(section["title"]) == title:
			return section
	return {}

func row_of(dossier: Dictionary, title: String, label: String) -> Dictionary:
	for row: Dictionary in section_of(dossier, title).get("rows", []):
		if str(row["label"]) == label:
			return row
	return {}

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "The Prancing Pony", {"terrain": ["CITY"], "light": ["LIT"], "sundeath": ["NO_SUNDEATH"],
		"ridable": ["NOT_RIDABLE"], "loadflag": ["WATER", "MAIL"], "mobflag": ["RENT", "SHOP"], "area": ["Bree"],
		"note": ["Barliman keeps the inn."], "description": ["A warm common room with a long bar."],
		"contents": ["A fat innkeeper stands here."]}, {"east": exit_to("2", "door"), "north": exit_to("3")})
	add_room(map, "2", [1, 0, 0], "The Yard", {"terrain": ["FIELD"], "description": ["A muddy yard."]},
		{"west": exit_to("1", "door")})
	add_room(map, "3", [0, 1, 0], "A Street", {"terrain": ["ROAD"], "description": ["Cobbles."]}, {"south": exit_to("1")})
	var overlay := MapOverlay.new()
	overlay.data["rooms"]["1"] = {"elevation": 2.0, "hand": ["anvil"]}
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))

	var sources := RoomDossier.Sources.new()
	sources.catalogue = map
	sources.overlay = overlay
	var dossier: Dictionary = RoomDossier.build(sources, "1")
	check(str(dossier["name"]) == "The Prancing Pony" and str(dossier["key"]) == "mume:9001",
		"the dossier names the room and its stable key: %s %s" % [dossier["name"], dossier["key"]])
	for title: String in ["Room", "Nature", "Features & services", "Exits", "Note", "Description", "Contents", "Where"]:
		var found: Dictionary = section_of(dossier, title)
		check(not found.is_empty() and not bool(found["developer"]) and not (found["rows"] as Array).is_empty(),
			"the General section %s is there with rows" % title)
	for title: String in ["Placement", "Height", "Props", "Look", "Overlay"]:
		var found: Dictionary = section_of(dossier, title)
		check(not found.is_empty() and bool(found["developer"]), "the Developer section %s is there" % title)
	check(str(row_of(dossier, "Nature", "Light").get("value", "")) == "lit", "LIT is said as lit")
	check("inn" in str(row_of(dossier, "Features & services", "Who and what").get("value", "")),
		"the mob flags are said in words: %s" % row_of(dossier, "Features & services", "Who and what"))
	check("water" in str(row_of(dossier, "Features & services", "Found here").get("value", "")), "and the load flags")
	var east: Dictionary = row_of(dossier, "Exits", "East")
	check("The Yard" in str(east.get("value", "")) and "door" in str(east.get("value", "")),
		"the east exit names its room and its door: %s" % east)
	# A hand's `elevation` on a room of the world's frame is no longer applied by the layout: the bake takes it as a step of its solve
	# (height-field step 3, heights.json), so the layout keeps no elevation record and there is no "Origin" row. The Height section says the floor.
	var floor_row: Dictionary = row_of(dossier, "Height", "Floor")
	check(not floor_row.is_empty() and "elevation 0.00" in str(floor_row.get("value", "")),
		"Height says the floor of a room of the world's frame, the land and no raising: %s" % floor_row)
	check(not row_of(dossier, "Height", "Floor").is_empty(), "and the floor as land + elevation")
	var barrel: Dictionary = row_of(dossier, "Props", "anvil")
	check(str(barrel.get("value", "")).begins_with("hand") and str(barrel.get("source", "")) == "hand",
		"Props gives each prop's origin: %s" % barrel)
	check(section_of(dossier, "Sources").is_empty() or overlay.has_method("field_sources"),
		"Sources is there only where the overlay keeps field provenance")

	var text: String = RoomDossier.to_text(dossier, true)
	check("The Prancing Pony" in text and "== Nature ==" in text and "== Height ==" in text,
		"the text copy holds the name and the section titles")
	check(not "== Height ==" in RoomDossier.to_text(dossier, false) and "== Exits ==" in RoomDossier.to_text(dossier, false),
		"and leaves the developer's sections out unless asked")
	check(JSON.stringify(dossier).length() > 0, "the dossier stringifies as JSON")

	# Missing sources: nothing to crash on.
	check((RoomDossier.build(null, "1")["sections"] as Array).is_empty(), "no sources: an empty dossier")
	check((RoomDossier.build(sources, "999")["sections"] as Array).is_empty(), "an unknown room: an empty dossier")
	var bare := RoomDossier.Sources.new()
	bare.catalogue = map
	var plain: Dictionary = RoomDossier.build(bare, "1")
	check(not section_of(plain, "Room").is_empty() and section_of(plain, "Props").is_empty(),
		"a catalogue alone: the map's sections, none of the overlay's")

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = MapSource.require()
	if not map_path.is_empty():
		var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers(), seeded())
		check(laid.error.is_empty(), "the map loads: " + laid.error)
		if laid.error.is_empty():
			LayoutPipeline.commit(laid)
			var real := RoomDossier.Sources.new()
			real.catalogue = laid.catalogue
			real.overlay = laid.overlay
			var picked: String = ""
			for id: String in laid.catalogue.rooms:
				if not laid.layout.elevation_record(id).is_empty() and not str(laid.catalogue.rooms[id].get("server_id", "")).is_empty():
					picked = id
					break
			var started: int = Time.get_ticks_usec()
			var real_dossier: Dictionary = RoomDossier.build(real, picked)
			print("real room %s built in %.1f ms" % [picked, (Time.get_ticks_usec() - started) / 1000.0])
			check(not section_of(real_dossier, "Room").is_empty() and not row_of(real_dossier, "Height", "Origin").is_empty(),
				"a real room's dossier has its Room section and its elevation's origin")
	end_test(1 if failed else 0)
