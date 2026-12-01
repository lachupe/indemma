# tier: fast
extends "res://tests/test_support.gd"

# The names over figures in the world, wrapped instead of cut (the user, 2026-10-10: "Mob names are almost never
# written fully, reduce font, allow word wrap"), synthetic, no map:
#   - RoomChars.plate_title() keeps the whole name where RoomChars.title() cut it at sixteen letters;
#   - a figure's plate (EntityView.name_plate()) is smaller than a plain one, outlined, centred, and wraps onto up to
#     three lines growing upwards, each no wider than its wrap width, every word kept where three lines hold them;
#   - past three lines the last is cut at a word with an ellipsis;
#   - a plain plate (the blows' words, the flee marks) keeps its text on one line, as given;
#   - the opponent marker wraps the name to its width the same way and grows for it.
#
#   ./run.sh --headless --script tests/nameplate_wrap_smoke.gd

var failed: bool = false

func widest(lines: PackedStringArray, font: Font, font_size: int) -> float:
	var most: float = 0.0
	for line: String in lines:
		most = maxf(most, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return most

func run() -> void:
	var spider: Dictionary = {"name": "the large, black, hairy spider with long legs"}
	check(RoomChars.title(spider).ends_with("…"), "the HUD's one-line title is still cut: %s" % RoomChars.title(spider))
	check(RoomChars.plate_title(spider) == "Large, black, hairy spider with long legs",
		"the plate's title keeps the whole name: %s" % RoomChars.plate_title(spider))
	check(RoomChars.plate_title({"name": "an orc"}) == "Orc", "a short name as before")

	var plate: Nameplate = EntityView.name_plate()
	root.add_child(plate)
	var font: Font = plate.label_font()
	check(plate.pixels < Nameplate.TARGET_PIXELS and plate.most_lines == 3, "a figure's plate is smaller and wraps: %.0f px" % plate.pixels)
	check(plate.label.outline_size > 0 and plate.label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
		and plate.label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM,
		"outlined for bright and dark ground, centred, growing upwards")
	plate.set_title("Orc")
	check(plate.label.text == "Orc" and plate.lines() == 1, "a short name is one line")
	plate.set_title(RoomChars.plate_title(spider))
	var lines: PackedStringArray = plate.label.text.split("\n")
	check(plate.lines() >= 2 and plate.lines() <= 3, "a long name wraps onto two or three lines: %s" % str(lines))
	check(" ".join(lines) == "Large, black, hairy spider with long legs", "every word kept: %s" % " | ".join(lines))
	check(widest(lines, font, Nameplate.FONT_SIZE) <= Nameplate.WRAP_WIDTH + 0.5, "no line wider than the wrap: %.0f" % widest(lines, font, Nameplate.FONT_SIZE))
	plate.set_title("Mighty and ancient dragon of the misty mountains who guards the treasure of the dwarves of old")
	lines = plate.label.text.split("\n")
	check(lines.size() == 3 and lines[2].ends_with("…") and widest(lines, font, Nameplate.FONT_SIZE) <= Nameplate.WRAP_WIDTH + 0.5,
		"past three lines the last is cut at a word: %s" % " | ".join(lines))
	check(plate.title.begins_with("Mighty and ancient dragon"), "the title as given is kept")
	plate.queue_free()

	var plain := Nameplate.new()
	root.add_child(plain)
	plain.set_title("Extremely hard and shatters it into a hundred pieces!")
	check(plain.lines() == 1 and plain.label.text == "Extremely hard and shatters it into a hundred pieces!"
		and plain.pixels == Nameplate.TARGET_PIXELS, "a plain plate keeps its words on one line, as given")
	plain.queue_free()

	var marker := TargetMarker.new()
	root.add_child(marker)
	marker.set_title("Orc")
	check(marker.title_lines.size() == 1 and is_equal_approx(marker.size.y, TargetMarker.HEIGHT), "the marker: a short name, one line")
	marker.set_title("Mighty and ancient dragon of the misty mountains who guards the hoard")
	var marker_font: Font = marker.get_theme_default_font()
	check(marker.title_lines.size() >= 2 and marker.title_lines.size() <= TargetMarker.NAME_LINES and marker.size.y > TargetMarker.HEIGHT
		and widest(marker.title_lines, marker_font, HudStyle.BODY_SIZE) <= TargetMarker.WIDTH,
		"a long name wraps inside the marker, which grows for it: %s, %.0f high" % [" | ".join(marker.title_lines), marker.size.y])
	marker.queue_free()

	await process_frame
	if not failed:
		print("PASS: the names over figures wrap onto up to three lines, smaller, never cut at sixteen letters")
	end_test(1 if failed else 0)
