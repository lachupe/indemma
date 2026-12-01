# tier: fast
extends "res://tests/test_support.gd"

# What a space's entry says (ARCH.7, src/shared/map/space_schema.gd): the one place each question is answered, over a table of entry
# shapes; the display words a layer writes and the layout reads round-trip; and no other file spells the state word.
#
#   ./run.sh --headless --script tests/space_schema_predicates_smoke.gd

## [entry, is_rejected, names_members, hand_picks_rooms, hand_owned (id "a", stored {"x": 1}), why]
const TABLE: Array = [
	[{}, false, false, false, false, "an empty line"],
	[{"state": "rejected"}, true, false, false, false, "turned down"],
	[{"state": "accepted"}, false, false, false, false, "taken back"],
	[{"rooms": ["1"]}, false, true, true, true, "a hand's own space"],
	[{"rooms": ["1"], "state": "rejected"}, true, true, true, false, "turned down, with rooms"],
	[{"add": ["1"]}, false, true, false, false, "adds to the rules' rooms"],
	[{"remove": ["1"]}, false, true, false, false, "takes from the rules' rooms"],
	[{"rule": "tower"}, false, false, true, false, "names a rule"],
	[{"rule": "tower", "rooms": ["1"]}, false, true, true, true, "a rule and rooms"],
	[{"display": "group"}, false, false, false, false, "only a display"],
]

func run() -> void:
	for row: Array in TABLE:
		var entry: Dictionary = row[0]
		check_eq(SpaceIds.is_rejected(entry), row[1], "is_rejected: %s" % row[5])
		check_eq(SpaceIds.names_members(entry), row[2], "names_members: %s" % row[5])
		check_eq(SpaceSchema.hand_picks_rooms(entry), row[3], "hand_picks_rooms: %s" % row[5])
		check_eq(SpaceIds.hand_owned(entry, "a", {"x": 1}), row[4], "hand_owned: %s" % row[5])
	check(SpaceIds.hand_owned({"rooms": ["1"]}, "a", {"x": 1}) and not SpaceIds.hand_owned({"rooms": ["1"]}, "x", {"x": 1}),
		"hand_owned: found.json holding the id takes the space from the hand")
	check(SpaceIds.hand_owned({"rooms": ["1"]}, "a", null), "hand_owned: no found.json spaces holds nothing")
	for odd: Variant in [null, "rejected", 3, [], {"state": 4}]:
		check(not SpaceIds.is_rejected(odd) and not SpaceIds.names_members(odd) and not SpaceSchema.hand_picks_rooms(odd)
			and not SpaceIds.hand_owned(odd, "a", {}), "a value that is no entry says nothing: %s" % [odd])
	check_displays()
	check_literals()
	end_test(0)

func check_displays() -> void:
	check_eq(SpaceSchema.DISPLAYS.keys().size(), MapLayout.DISPLAYS.size(), "DISPLAYS has a file word for every layout display")
	for layout_word: String in MapLayout.DISPLAYS:
		check(SpaceSchema.DISPLAYS.has(layout_word), "the layout display %s has a file word" % layout_word)
	var written: Array[String] = []
	for layout_word: String in SpaceSchema.DISPLAYS:
		var file_word: String = SpaceSchema.written_display(layout_word)
		check_eq(file_word, SpaceSchema.DISPLAYS[layout_word], "written_display(%s)" % layout_word)
		check(OverlaySchema.valid_space_value("display", file_word), "%s is a display a layer may write" % file_word)
		if not file_word in written:
			written.append(file_word)
		var back: String = SpaceSchema.said_word(file_word)
		check_eq(SpaceSchema.written_display(back), file_word, "%s reads back and writes the same" % file_word)
	check_eq(written.size(), 4, "instance, miniature, hidden and group: the displays a layer may write")
	check_eq(SpaceSchema.said_display({"display": "instance"}), "portal", "an instance is the layout's portal")
	check_eq(SpaceSchema.said_display({"display": "miniature"}), "miniature", "a miniature is itself")
	check_eq(SpaceSchema.said_display({"portals": {"front": {"look": "door"}}, "display": "instance"}), LayoutPlacement.LEGEND_HOME,
		"a door look is a legend's home")
	check_eq(SpaceSchema.said_display({}), "", "no display says none")
	check_eq(SpaceSchema.DISPLAYS.find_key("instance"), "portal", "the first layout word of instance is portal")
	check("legendhome" == LayoutPlacement.LEGEND_HOME, "the legend home's word")

## `"rejected"` is spelled in SpaceSchema alone (the state's word; the other uses are other meanings, each named here).
func check_literals() -> void:
	var others: Dictionary = {"res://src/shared/map/overlay_schema.gd": true, "res://src/shared/map/space_rules_finds.gd": true}
	var found: Array[String] = []
	for folder: String in ["res://src", "res://bake", "res://tools"]:
		scan(folder, others, found)
	check(found.is_empty(), "the state word is SpaceIds.REJECTED, not a literal, in: %s" % ", ".join(found))

func scan(folder: String, others: Dictionary, found: Array[String]) -> void:
	for name: String in DirAccess.get_directories_at(folder):
		scan(folder + "/" + name, others, found)
	for name: String in DirAccess.get_files_at(folder):
		var path: String = folder + "/" + name
		if not name.ends_with(".gd") or path == "res://src/shared/map/space_schema.gd" or others.has(path):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			var code: String = line.split("#")[0] if not line.strip_edges().begins_with("##") else ""
			if code.contains("\"rejected\"") and (code.contains("state") or code.contains("== \"rejected\"")):
				found.append(path.get_file())
				break
