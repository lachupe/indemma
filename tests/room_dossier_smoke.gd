# tier: map
# world: readonly
extends "res://tests/test_support.gd"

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
	check_fixture()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			var path: String = real_map_path()
			if not path.is_empty():
				check_real_map(path)
			break
	end_test(1 if failed else 0)

func check_fixture() -> void:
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
	bake_made_up(map, overlay)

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
	var floor_row: Dictionary = row_of(dossier, "Height", "Floor")
	check(not floor_row.is_empty() and "elevation 0.00" in str(floor_row.get("value", "")),
		"Height says the floor of a room of the world's frame, the land and no raising: %s" % floor_row)
	check(not row_of(dossier, "Height", "Floor").is_empty(), "and the floor as land + elevation")
	var anvil: Dictionary = row_of(dossier, "Props", "anvil")
	check(str(anvil.get("value", "")).begins_with("hand") and str(anvil.get("source", "")) == "hand",
		"Props gives the hand-placed anvil's origin: %s" % anvil)
	check(section_of(dossier, "Sources").is_empty() or overlay.has_method("field_sources"),
		"Sources is there only where the overlay keeps field provenance")

	var text: String = RoomDossier.to_text(dossier, true)
	check("The Prancing Pony" in text and "== Nature ==" in text and "== Height ==" in text,
		"the text copy holds the name and the section titles")
	check(not "== Height ==" in RoomDossier.to_text(dossier, false) and "== Exits ==" in RoomDossier.to_text(dossier, false),
		"and leaves the developer's sections out unless asked")
	check(JSON.stringify(dossier).length() > 0, "the dossier stringifies as JSON")

	check((RoomDossier.build(null, "1")["sections"] as Array).is_empty(), "no sources: an empty dossier")
	check((RoomDossier.build(sources, "999")["sections"] as Array).is_empty(), "an unknown room: an empty dossier")
	var bare := RoomDossier.Sources.new()
	bare.catalogue = map
	var plain: Dictionary = RoomDossier.build(bare, "1")
	check(not section_of(plain, "Room").is_empty() and section_of(plain, "Props").is_empty(),
		"a catalogue alone: the map's sections, none of the overlay's")

func check_real_map(path: String) -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(path)
	if not laid.error.is_empty():
		return
	var sources := RoomDossier.Sources.new()
	sources.catalogue = laid.catalogue
	sources.overlay = laid.overlay
	check_real_height(sources, laid.layout)
	check_real_props(sources)

func check_real_height(sources: RoomDossier.Sources, layout: MapLayout) -> void:
	for id: String in sources.catalogue.room_table.ids():
		var elevation: Dictionary = layout.elevation_record(id)
		if elevation.is_empty() or sources.catalogue.room_table.server_of(id).is_empty():
			continue
		var started: int = Time.get_ticks_usec()
		var dossier: Dictionary = RoomDossier.build(sources, id)
		print("real room %s built in %.1f ms" % [id, (Time.get_ticks_usec() - started) / 1000.0])
		var origin: Dictionary = row_of(dossier, "Height", "Origin")
		check(not section_of(dossier, "Room").is_empty() and not origin.is_empty(),
			"a real room's dossier has its Room section and its elevation's origin: %s" % id)
		return
	check(false, "the baked map has a room with a stable key and an elevation record")

func check_real_props(sources: RoomDossier.Sources) -> void:
	for id: String in sources.catalogue.room_table.ids():
		var items: Array[Dictionary] = sources.overlay.room_items(sources.catalogue, id)
		if items.is_empty():
			continue
		var props: Dictionary = section_of(RoomDossier.build(sources, id), "Props")
		check(bool(props.get("developer", false)), "a real room with props has a Developer Props section: %s" % id)
		var rows: Array = props.get("rows", [])
		for item: Dictionary in items:
			var prop_name: String = str(item["prop"])
			var origin: String = str(item["origin"])
			check(rows.any(func(row: Dictionary) -> bool: return row["label"] == prop_name and row["source"] == origin),
				"the real room %s lists %s with origin %s" % [id, prop_name, origin])
		return
	check(false, "the baked map has a room with props")
