# tier: fast
extends "res://tests/test_support.gd"

# FEAT.125's marks (the user, 2026-10-27: "A small muted glyph (like a magnifier or a dot) after the name on the
# nameplate and in the room panel"), synthetic, no map:
#   - MobDatabase.described(): false for a creature nobody has examined, true once an examine is filed;
#   - RoomOccupants.unexamined(): true for such a creature, false for a described one, a player, or with no database;
#   - a figure's plate shows the muted dot after its name's last line (set_marked()), and hides it again;
#   - the room panel's row ends in the same dot where its entry says `unexamined`, and in nothing otherwise.
#
#   ./run.sh --headless --script tests/examine_marks_smoke.gd

var failed: bool = false

func run() -> void:
	var db := MobDatabase.new()
	db.persist = false
	db.path = "user://examine-marks-test-%d.json" % OS.get_process_id()
	check(not db.described("hungry warg"), "a creature nobody has examined has no description")
	db.record_examined("hungry warg", "examine warg", "warg", "One of the great race of wargs, this very large wolf is both intelligent and evil.\nA hungry warg is in an excellent condition.")
	check(db.described("hungry warg"), "an examine filed gives it one")

	var occupants := RoomOccupants.new()
	check(not occupants.unexamined({"name": "a fallow deer"}), "with no database nothing is marked")
	occupants.database = db
	check(occupants.unexamined({"name": "a fallow deer"}), "a creature with no description is marked")
	check(not occupants.unexamined({"name": "a hungry warg"}), "a described one is not")
	check(not occupants.unexamined({"name": "*Gaer*"}), "a player never is")
	occupants.free()

	var plate: Nameplate = EntityView.name_plate()
	root.add_child(plate)
	plate.set_title("Fallow deer")
	check(not plate.mark.visible, "no mark until asked")
	plate.set_marked(true)
	var width: float = plate.label_font().get_string_size("Fallow deer", HORIZONTAL_ALIGNMENT_LEFT, -1, Nameplate.FONT_SIZE).x
	check(plate.mark.visible and plate.mark.text == Nameplate.MARK_GLYPH and plate.mark.offset.x > 0.5 * width,
		"the dot stands after the name: offset %.0f, half the name %.0f" % [plate.mark.offset.x, 0.5 * width])
	check(plate.mark.modulate.r < plate.label.modulate.r, "muted against the name")
	check(plate.mark.get_parent() == plate.label and plate.mark.vertical_alignment == plate.label.vertical_alignment,
		"on the name's last line: hung on the label, aligned as it is")
	plate.set_title("Large, black, hairy spider with long legs")
	var last: String = plate.label.text.get_slice("\n", plate.label.text.count("\n"))
	var last_width: float = plate.label_font().get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, Nameplate.FONT_SIZE).x
	check(plate.lines() >= 2 and absf(plate.mark.offset.x - (0.5 * last_width + Nameplate.MARK_GAP + 0.5 * plate.label_font().get_string_size(
		Nameplate.MARK_GLYPH, HORIZONTAL_ALIGNMENT_LEFT, -1, Nameplate.FONT_SIZE).x)) < 0.5, "a wrapped name: after its last line")
	plate.set_marked(false)
	check(not plate.mark.visible, "and hidden again")
	plate.queue_free()

	var row: Dictionary = InfoBar.person_row({"id": 3, "name": "a fallow deer", "unexamined": true})
	check(str(row["tail"]) == " " + Nameplate.MARK_GLYPH, "the room panel's row ends in the dot: '%s'" % row["tail"])
	row = InfoBar.person_row({"id": 4, "name": "a hungry warg"})
	check(str(row["tail"]).is_empty(), "and a described one's in nothing")

	await process_frame
	if not failed:
		print("PASS: creatures nobody has examined carry a muted dot on their plate and their room row")
	end_test(1 if failed else 0)
