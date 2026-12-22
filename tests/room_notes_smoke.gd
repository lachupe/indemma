# tier: fast
extends "res://tests/test_support.gd"

# The room card's Drawn / Missing lines (src/runtime/features/room_notes.gd, tools/room_record.py notes), no map:
#   - RoomNotes.of() gives a shipped room its two lists and an unknown key nothing;
#   - the card shows the lines with the developer options on or in free travel, and neither in normal play;
#   - a line with nothing in it is hidden; the next room clears them.
#
#   ./run.sh --headless --script tests/room_notes_smoke.gd

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	map.bake_folder = BakeFolder.folder()
	var shipped: Variant = JsonFile.read(BakeFolder.in_map(map, RoomNotes.FILE))
	check(shipped is Dictionary and not ((shipped as Dictionary).get("rooms", {}) as Dictionary).is_empty(), "the shipped notes file loads")
	var key: String = str(((shipped as Dictionary)["rooms"] as Dictionary).keys()[0])
	check(not RoomNotes.of(map, key).is_empty() and RoomNotes.of(map, "mume:none").is_empty(), "a shipped room has notes, an unknown key none")

	var info := InfoBar.new()
	root.add_child(info)
	info.size = Vector2(480.0, 200.0)
	await process_frame
	var notes: Dictionary = {"d": ["banner east (black dragon: generic)", "ash ground+ash fall"], "m": ["smoke thick west"]}
	info.show_room("Blackened Trail near a Camp", "Words.", "115249", "")
	info.show_exits([{"direction": "east"}], notes, false)
	check(not info.notes_lines.drawn.visible and not info.notes_lines.missing.visible, "in normal play the card has neither line")
	info.set_developer(true)
	check(info.notes_lines.drawn.visible and info.notes_lines.drawn.get_parsed_text() == "Drawn: banner east (black dragon: generic) · ash ground+ash fall"
		and info.notes_lines.missing.visible and info.notes_lines.missing.get_parsed_text() == "Missing: smoke thick west",
		"with the developer options on both lines show: %s" % info.notes_lines.drawn.get_parsed_text())
	info.set_developer(false)
	var many: Dictionary = {"d": ["a", "b", "c", "d", "e", "f"], "r": ["toys sold"]}
	info.show_exits([{"direction": "east"}], many, true)
	check(info.notes_lines.drawn.get_parsed_text() == "Drawn: a · b · c · d · +2 more" and info.notes_lines.read.get_parsed_text() == "Read, not drawn: toys sold",
		"the card shows the first few of a long line, then +N more; the read line shows: %s" % info.notes_lines.drawn.get_parsed_text())
	var rows: Array = RoomNotesLines.section(many)["rows"]
	check(str((rows[0] as Dictionary)["value"]) == "a · b · c · d · e · f", "the dossier section lists every item")
	info.show_exits([{"direction": "east"}], {"d": ["cliff north"]}, true)
	check(info.notes_lines.drawn.visible and not info.notes_lines.missing.visible, "in free travel the line with something shows, the empty one is hidden")
	info.show_room("Another room", "Words.", "2", "")
	info.show_exits([])
	check(not info.notes_lines.drawn.visible and not info.notes_lines.missing.visible, "the next room starts with none")
	info.free()
	await process_frame
	if not failed:
		print("PASS: the card's Drawn and Missing lines follow the developer options and free travel")
	end_test(1 if failed else 0)
