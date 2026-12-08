# tier: fast
extends "res://tests/test_support.gd"

# The bake's story in the client (height-field step 3, docs/tasks/archive/height-field/SPEC.md sections 4 and 5): that HeightStory.apply_storeys()
# puts a room the layers put off storey 0 without a reason (heights.json `storeys_dropped`) on storey 0 and leaves its x and y, a room
# off storey 0 for a reason where it is, and moves nothing that data made for another layout names; and that the room panel's Height
# section (RoomDossier) shows, on three rooms of a small map, the baked floor, where it comes from, the four sides, the storey with its
# reason and origin, the hand statement that names the room (held or not, and why) and the up or down the bake could not keep. Without a
# heights.json the panel says so. The file is made here and read into a HeightStory.
#
#   ./run.sh --headless --script tests/height_story_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String) -> Dictionary:
	return {"flags": ["EXIT"], "outgoing": [target], "door_name": "", "door_flags": [], "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, name: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": name, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": ["FIELD"], "description": ["A place."]}, "exits": exits})

func row_of(dossier: Dictionary, title: String, label: String) -> Dictionary:
	for section: Dictionary in dossier.get("sections", []):
		if str(section["title"]) == title:
			for row: Dictionary in section.get("rows", []):
				if str(row["label"]) == label:
					return row
	return {}

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "The Yard", {"up": exit_to("2"), "east": exit_to("3")})
	add_room(map, "2", [0, 0, 1], "The Loft", {"down": exit_to("1")})
	add_room(map, "3", [3, 0, -1], "A Hollow", {"west": exit_to("1")})
	var overlay := MapOverlay.new()
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())

	# No heights.json: nothing is applied, and the panel says so.
	var path: String = "user://height_story_smoke_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var story: HeightStory = HeightStory.read(path)
	check(not story.loaded, "no file is not loaded")
	check(StoryStoreys.apply_storeys(story, map.layout) == 0 and map.layout.cell_of("3").z == -1, "without a heights.json no room is moved")
	var sources := RoomDossier.Sources.new()
	sources.story = story
	sources.catalogue = map
	sources.overlay = overlay
	check("none" in str(row_of(RoomDossier.build(sources, "1"), "Height", "Source").get("value", "")), "and the Height section says no heights.json has been baked")

	# A heights.json as the bake writes it: room 1 on the grid, room 2 stacked over it, room 3 put on storey 0; a statement against
	# the exit and an up the bake could not keep.
	var baked: Dictionary = {
		"schema": 1,
		"rooms": {
			"1": {"floor": 12.5, "sides": "SFCS", "core": [0, 4, 0, 4], "inset": [2, 2, 2, 2]},
			"2": {"floor": 17.1, "storey": 1, "reason": "stacked:1", "origin": "layout", "was": 1},
			"3": {"floor": 9.0, "sides": "SSSS", "core": [8, 12, 0, 4], "inset": [2, 2, 2, 2], "storey": 0, "was": -1}},
		"storeys_dropped": [{"room": "3", "was": -1, "name": "A Hollow"}, {"room": "2", "was": 5, "name": "stale data"}],
		"statements": [{"id": "HS.1", "kind": "above", "rooms": ["3", "1"], "by_at_least": 5.0, "storey": false, "reason": "the hollow looks down on the yard",
			"author": "the user", "made": "2026-10-20", "request": "MAPEDIT.60", "held": false, "why": "statement_vs_exit"}],
		"unmet": [{"a": "1", "b": "3", "dir": "up", "need": 2.5, "got": 1.2, "why": "water"}]}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(baked))
	file.close()
	var twin: String = BakedFixture.twin(path)
	story = HeightStory.read(path)
	sources.story = story
	check(story.loaded, "the file is read")

	check(StoryStoreys.apply_storeys(story, map.layout) == 1, "one room is put on storey 0: the one whose storey is the one the bake saw")
	check(map.layout.cell_of("3") == Vector3i(3, 0, 0), "room 3 stands on storey 0 with its x and y untouched: %s" % map.layout.cell_of("3"))
	check(map.layout.cell_of("2") == Vector3i(0, 0, 1) and map.layout.cell_of("1") == Vector3i(0, 0, 0),
		"room 2, stacked for a reason, stays on storey 1, and data for another layout (was 5) moves nothing")
	check(StoryStoreys.apply_storeys(story, map.layout) == 0, "applying it again moves nothing")
	check(str(map.layout.moved("3").get("rule", "")) == "storeys", "and the layout says why room 3 was moved")

	var yard: Dictionary = RoomDossier.build(sources, "1")
	check(str(row_of(yard, "Height", "Source").get("value", "")) == "grid", "room 1 stands on the bake's grid: %s" % row_of(yard, "Height", "Source"))
	check(str(row_of(yard, "Height", "Baked floor").get("value", "")) == "12.50", "its baked floor is shown: %s" % row_of(yard, "Height", "Baked floor"))
	check(str(row_of(yard, "Height", "Sides").get("value", "")) == "north slope, east flat, south cliff, west slope",
		"and its four sides in words: %s" % row_of(yard, "Height", "Sides"))
	check("HS.1" in str(row_of(yard, "Height", "Statement").get("value", "")) and "NOT held: statement_vs_exit" in str(row_of(yard, "Height", "Statement").get("value", ""))
		and "the user" in str(row_of(yard, "Height", "Statement").get("why", "")) and "MAPEDIT.60" in str(row_of(yard, "Height", "Statement").get("why", "")),
		"the hand statement that names it: kind, other room, whether held and why, reason, author, date, request: %s" % row_of(yard, "Height", "Statement"))
	check("needs 2.5" in str(row_of(yard, "Height", "Unmet").get("value", "")) and "water" in str(row_of(yard, "Height", "Unmet").get("value", "")),
		"and the up the bake could not keep: %s" % row_of(yard, "Height", "Unmet"))
	var loft: Dictionary = RoomDossier.build(sources, "2")
	check(str(row_of(loft, "Height", "Source").get("value", "")) == "storey" and str(row_of(loft, "Height", "Storey").get("value", "")) == "1: stacked:1"
		and str(row_of(loft, "Height", "Storey").get("source", "")) == "layout", "room 2 is a storey over its neighbour, with the reason and its origin: %s" % row_of(loft, "Height", "Storey"))
	var hollow: Dictionary = RoomDossier.build(sources, "3")
	check(str(row_of(hollow, "Height", "Storey").get("value", "")).begins_with("0: no reason") and "was storey -1" in str(row_of(hollow, "Height", "Storey").get("why", "")),
		"room 3 says it was put on storey 0 for want of a reason: %s" % row_of(hollow, "Height", "Storey"))
	check(not row_of(RoomDossier.build(sources, "3"), "Height", "Unmet").is_empty(), "and the unmet up lists at its other end too")
	check("== Height ==" in RoomDossier.to_text(yard, true) and not "== Height ==" in RoomDossier.to_text(yard, false), "the Height section is a developer's section")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(twin))
	check_side_tables()
	end_test(1 if failed else 0)

## HeightStory.side(): its tables are data/vocab/sides.json's (bake/side_record.py writes it), and a side's record is read
## from the bake's nesw `sides`, `faces` and `side_facts` for the view's wnes side index.
func check_side_tables() -> void:
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vocab/sides.json"))
	check(spec is Dictionary, "data/vocab/sides.json is read")
	if not spec is Dictionary:
		return
	check(HeightStory.BAKE_ORDER == str(spec["order"]), "the bake's side order is the file's")
	var families: Dictionary = {}
	for family: String in spec["family_letter"]:
		families[str(spec["family_letter"][family])] = family
	check(HeightStory.FAMILY_OF_LETTER == families, "the family letters are the file's")
	var opposite: Dictionary = spec["opposite"]
	for side: int in range(4):
		check(opposite[HeightStory.letter_of(side)] == HeightStory.letter_of((side + 2) % 4), "side %d: the view's opposite (+2) is the file's" % side)
		check(HeightStory.BAKE_ORDER.contains(HeightStory.letter_of(side)), "side %d: a letter of the bake's order" % side)
	var story := HeightStory.new()
	check(HeightStory.CLIFF_LETTER == str(spec["cliff_letter"]) and HeightStory.CLIMB_LETTER == str(spec["climb_letter"]), "the cliff and climb letters are the file's")
	story.data = {"rooms": {"1": {"sides": "FSTC", "faces": "nB2wS0", "side_facts": {"s": ["up", 4.0, 3.5]}}, "2": {"sides": "LFCS"}}}
	var west: Dictionary = story.side("1", 0)
	var north: Dictionary = story.side("1", 1)
	var east: Dictionary = story.side("1", 2)
	var south: Dictionary = story.side("1", 3)
	check(west == {"letter": "C", "family": "sandstone", "variant": 0, "fact": null, "closed": true, "climb": false}, "west: the last letter, sandstone 0: %s" % west)
	check(north["letter"] == "F" and north["family"] == "bank" and north["variant"] == 2, "north: the first letter, a bank of variant 2")
	check(east["letter"] == "S" and east["variant"] == -1 and east["fact"] == null, "east: slope, no face")
	check(south["letter"] == "T" and south["fact"] == ["up", 4.0, 3.5], "south: steep, its side fact")
	check(story.side("none", 0) == {"letter": "", "family": "", "variant": -1, "fact": null, "closed": false, "climb": false}, "a room the bake has nothing of: an empty record")
	# the climb letter is its own kind: passable and steep, never closed (room 2 is "LFCS" in the bake's nesw)
	var climb: Dictionary = story.side("2", 1)
	var wall: Dictionary = story.side("2", 3)
	check(climb["letter"] == "L" and climb["climb"] and not climb["closed"], "the climb letter reads as a climb, not closed: %s" % climb)
	check(wall["closed"] and not wall["climb"], "and the cliff letter as closed")
	for open_side: int in [0, 2]:
		check(not story.side("2", open_side)["closed"], "flat and slope sides are not closed")
	check(HeightStory.sides_words("LFCS").begins_with("north climb"), "the climb letter has its word")
