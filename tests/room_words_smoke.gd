# tier: fast
extends "res://tests/test_support.gd"

# RoomWords (ARCH.25): the words of a room as the rules read them, one casing, one whitespace, one seam. The contract:
# a name ending "Stone" and a description beginning "Walls" do not make `stone walls` (a seam of " " did); the
# description is the catalogue's field; a RegEx made at class load is the one every caller reads.
#
#   ./run.sh --headless --script tests/room_words_smoke.gd
#
# No map is needed.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, name: String, description: String, contents: String = "") -> Dictionary:
	return {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"], "description": [description], "contents": [contents]}, "exits": {}}

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "The  Old\tStone", "Walls rise\n  on every side.", "A Lamp\n\n  a  Chest "))
	catalogue.index_room(room("2", "A Hall", "Stone walls of grey rock."))
	var words: Dictionary = RoomWords.of(catalogue, "1")
	check(words["name"] == "the old stone" and words["description"] == "walls rise on every side.",
		"each field is lower case with its whitespace collapsed: %s" % [words])
	check(words["contents"] == "a lamp . a chest", "the contents' lines (empty ones dropped) are joined by the seam: %s" % words["contents"])
	check(words["joined"] == "the old stone . walls rise on every side." and RoomWords.joined(catalogue, "1") == words["joined"],
		"joined is name, the seam, description")
	var stone_walls := RegEx.create_from_string("\\bstone walls\\b")
	check(stone_walls.search((words["name"] as String) + " " + (words["description"] as String)) != null,
		"(a seam of a plain space made `stone walls` of that name and description)")
	check(stone_walls.search(words["joined"]) == null, "the seam keeps a name's last word from joining the description's first")
	check(stone_walls.search(RoomWords.joined(catalogue, "2")) != null, "while a description that says it still does")
	check(RoomWords.of(catalogue, "1") == words and RoomWords.of(catalogue, "1") == RoomWords.of(catalogue, "1"), "a room's words are made once for the catalogue")
	check(MapPresentation.room_text(catalogue, "1") == words["joined"] and MapPresentation.room_text(catalogue, "2") == RoomWords.joined(catalogue, "2"),
		"MapPresentation.room_text() reads RoomWords: the same text as before")
	check(RoomWords.normalize("  A  B\nC ") == "a b c" and RoomWords.normalize("") == "", "one normalize: lower case, one space, the ends stripped")
	# One compile of the "beneath, beside" words, made at class load, for the map and the world layers alike.
	check(WordLists.rx("room_facts.NOT_UP_A_TREE").search("beneath the oak") != null and WordLists.rx("room_facts.NOT_UP_A_TREE").search("up an oak") == null,
		"WordLists holds the one beneath-the-tree pattern")
	check(RoomFacts.climbed_into_tree(catalogue, "1") == false and RoomProps.load_rules(), "and the prop rules load once, whole")
	print("Room words smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
