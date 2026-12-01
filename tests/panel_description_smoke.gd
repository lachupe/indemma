# tier: fast
extends "res://tests/test_support.gd"

# FIX (MAPEDIT.45 item 4): the room panel's description lagged one room behind the name and number when the flow
# showed it (View > Room description): show_room() set the words but cut them into the label only on a toggle or a
# resize. Walks three rooms with the description on and checks the panel's text is each room's own, as the
# playground feeds it (name, catalogue.field(id, "description"), id).
#
# FIX.625: the description stands whole on a wide card, MUME's lines joined into paragraphs and wrapped.
#
# FEAT.154 (the laptop's step.panel, 2026-10-29): RoomList.fit_words(), which cuts a list row to the card's width,
# dropped one letter a shaping. Counted here: a 640-letter cut is measured at most 12 times, and it is the cut a
# letter at a time made.
#
#   ./run.sh --headless --script tests/panel_description_smoke.gd

var failed: bool = false

func run() -> void:
	var map := MapCatalogue.new()
	var ids: Array[String] = ["8264", "116255", "116257"]
	for id: String in ids:
		map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
			"map_position_enu": [int(id) % 50, 0, 0], "fields": {"terrain": ["FIELD"],
			"description": ["Words only room %s has." % id]}, "exits": {}})
	var info := InfoBar.new()
	root.add_child(info)
	info.size = Vector2(480.0, 300.0)
	await process_frame
	await process_frame
	info.set_description_shown(true)
	for id: String in ids:
		info.show_room(str(map.rooms[id]["name"]), map.field(id, "description"), id, "")
		check(info.title.text == "Room " + id, "name of " + id)
		check(info.description.text.replace("\n", " ").strip_edges() == map.field(id, "description"),
			"panel description of %s is its own, not the previous room's: '%s'" % [id, info.description.text])
		await process_frame
	await check_whole_description(info)
	check_cut_counted()
	end_test(1 if failed else 0)

## FIX.625: at the card's default (wide) width a long description stood as two lines and an ellipsis. Now all its
## words stand, MUME's line breaks joined into paragraphs (InfoBar.reflow()) and wrapped to the card.
func check_whole_description(info: InfoBar) -> void:
	check(InfoBar.reflow("one line\nthe next\n\n  indented starts\nmore") == "one line the next\nindented starts more",
		"reflow() joins MUME's lines and keeps blank-line and indented paragraph starts: '%s'" % InfoBar.reflow("one line\nthe next\n\n  indented starts\nmore"))
	var lines: PackedStringArray = []
	for i: int in range(9):
		lines.append("The road runs east and west through rolling farmland here, line %d of the words." % i)
	info.size = Vector2(info.prose_card_width() + 40.0, 300.0)
	info.show_room("Long Road", "\n".join(lines), "1", "")
	for i: int in range(3): await process_frame
	check(info.description.text == " ".join(lines) and not "…" in info.description.text,
		"a long description stands whole on a wide card, one paragraph: '%s'" % info.description.text)
	check(info.description.autowrap_mode != TextServer.AUTOWRAP_OFF and info.description.get_line_count() > 2,
		"the wide card wraps the description (%d lines)" % info.description.get_line_count())

## The old cut, a letter at a time: the reference the halving must agree with.
static func cut_by_letters(words: String, room: float, width: Callable) -> String:
	if words.is_empty() or float(width.call(words)) <= room:
		return words
	var length: int = words.length()
	while length > 0 and float(width.call(words.left(length).strip_edges() + "…")) > room:
		length -= 1
	return words.left(length).strip_edges() + "…" if length > 0 else ""

func check_cut_counted() -> void:
	var words: String = ("The road runs north and south through the town, and the houses lean over it. ").repeat(8).strip_edges()
	var face: Font = ThemeDB.fallback_font
	var measured: Array[int] = [0]
	var width := func(text: String) -> float:
		measured[0] += 1
		return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
	for room: float in [0.0, 6.0, 120.0, 480.0, 1300.0, 100000.0]:
		measured[0] = 0
		var cut: String = RoomList.fit_with(words, room, width)
		check(measured[0] <= 12, "the cut to %d px measured %d times (at most 12)" % [room, measured[0]])
		var plain := func(text: String) -> float: return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
		check(cut == cut_by_letters(words, room, plain), "the cut to %d px is the letter-at-a-time cut: '%s'" % [room, cut])
		check(cut == RoomList.fit_words(words, room, face, 15), "fit_words() cuts to %d px as fit_with()" % room)

func _initialize() -> void:
	call_deferred("run")
