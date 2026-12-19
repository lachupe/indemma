# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")
const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")

var failed: bool = false

func tool_run(base: PackedStringArray, words: Array) -> FoundTool:
	var tool := FoundTool.new()
	tool.echo = false
	var arguments: PackedStringArray = base.duplicate()
	for word: Variant in words:
		arguments.append(str(word))
	var answer: Dictionary = tool.main(arguments)
	check(tool.rules != null, "the found run ran its rules: %s %s" % [answer.get("out", ""), answer.get("err", "")])
	return tool

static func places(rules: SpaceRules) -> Array:
	var result: Array = []
	for id: StringName in rules.entries:
		var members: Array = (rules.entries[id].get("members", []) as Array).map(func(room: Variant) -> String: return str(room))
		members.sort()
		result.append(",".join(members))
	result.sort()
	return result

static func holding(rules: SpaceRules, room: String) -> Array:
	for id: StringName in rules.entries:
		var members: Array = (rules.entries[id].get("members", []) as Array).map(func(each: Variant) -> String: return str(each))
		if room in members:
			return members
	return []

static func room(id: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary) -> String:
	return SeedMaps.room(id, "7" + id, name, cell, terrain, exits, [["area", "Testshire"]] + ([["sundeath", "NO_SUNDEATH"]] if terrain == "INDOORS" else []))

static func hall_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(room("1", "Village Street", Vector3i(0, 0, 0), "ROAD", {"east": "2"}))
	rooms.append(room("2", "Village Street", Vector3i(1, 0, 0), "ROAD", {"west": "1", "east": "3", "north": "30"}))
	rooms.append(room("3", "Village Street", Vector3i(2, 0, 0), "ROAD", {"west": "2", "east": "4", "north": "40"}))
	rooms.append(room("4", "Village Street", Vector3i(3, 0, 0), "ROAD", {"west": "3"}))
	rooms.append(room("30", "Hall", Vector3i(1, 1, 0), "INDOORS", {"south": "2", "north": "31"}))
	rooms.append(room("31", "Hall Kitchen", Vector3i(1, 2, 0), "INDOORS", {"south": "30", "north": "32", "east": "50"}))
	rooms.append(room("32", "Hall Bedroom", Vector3i(1, 3, 0), "INDOORS", {"south": "31"}))
	rooms.append(room("50", "Hall Yard", Vector3i(2, 2, 0), "FIELD", {"west": "31", "south": "40"}))
	rooms.append(room("40", "Hall Stable", Vector3i(2, 1, 0), "INDOORS", {"south": "3", "north": "50", "east": "41"}))
	rooms.append(room("41", "Hall Tack Room", Vector3i(3, 1, 0), "INDOORS", {"west": "40"}))
	return SeedMaps.join(rooms)

func run() -> void:
	var dir: String = test_path("found_run_apart_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var map_path: String = dir + "/map.xml"
	var layer_path: String = dir + "/spaces.json"
	var found_path: String = dir + "/found.json"
	var work: String = dir + "/work"
	SeedMaps.write(map_path, hall_map())
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(OverlaySchema.empty())) == OK, "an empty spaces layer is written")
	var base := PackedStringArray(["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path, "--layers=" + layer_path,
		"--dir=" + work])

	var first: FoundTool = tool_run(base, ["run", "--steps=1-4"])
	var place_id: String = ""
	for id: StringName in first.rules.entries:
		var members: Array = (first.rules.entries[id].get("members", []) as Array).map(func(room: Variant) -> String: return str(room))
		if members.has("30") and members.has("40"):
			place_id = first.portable_id(str(id))
	check(not place_id.is_empty(), "the rules find the hall, its yard and its stable as one place: %s" % [places(first.rules)])
	var errors: Array[String] = []
	var next: Dictionary = FoundLayer.read(work + "/found.next.json", errors)
	check(errors.is_empty() and (next.get("spaces", {}) as Dictionary).has(place_id), "the found run stores it as %s: %s" % [place_id, errors])
	check(FoundLayer.write(found_path, next) == OK, "found.json holds the stored place")
	var layer: Dictionary = OverlaySchema.empty()
	layer["spaces"] = {place_id: {"state": "rejected"}}
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(layer)) == OK, "a hand turns the stored place down by its id")

	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), catalogue.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [found_path, layer_path] as Array[String], catalogue, false), "a load reads found.json and the layer: " + overlay.error)
	var loaded: SpaceRules = SpaceRulesLoad.derive(catalogue, overlay, false, false)
	var bare := MapOverlay.new()
	OverlayMerge.load_files(bare, [layer_path] as Array[String], catalogue, false)
	var without: SpaceRules = SpaceRulesLoad.derive(catalogue, bare, false, false)
	check(places(without) != places(loaded), "without found.json the same layer derives another place: %s" % [places(without)])
	check(not holding(loaded, "30").is_empty() and not holding(loaded, "30").has("40"),
		"a load keeps the turned-down place's pieces apart: %s" % [places(loaded)])

	var again: FoundTool = tool_run(base, ["run", "--steps=1-4"])
	check(places(again.rules) == places(loaded), "the found run derives the spaces a load derives: %s against %s" % [
		places(again.rules), places(loaded)])
	end_test(1 if failed else 0)
