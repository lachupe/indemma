# tier: fast
extends "res://tests/test_support.gd"

# FIX.455: the bottom block holds still and its figures read as pairs (decided by Fable, 2026-11-12, user asleep),
# synthetic, no map:
#   - the twelve cells keep their place whether the fight line over them is empty, short or wider than the band: the
#     line wraps upward within the room symmetric about the screen's middle (or the cells' width);
#   - the selected-variable line keeps its height with nothing to say, and shows no empty "Target: —" or "Door: —";
#   - the HUD hands the nameplates the fight row's rectangle (Nameplate.covered), so no name shows through the cells;
#   - OB, DB and PB: the "·" between two pairs stands wider than the room a name leaves before its two-digit number.
#
#   ./run.sh --headless --script tests/bottom_block_smoke.gd

var failed: bool = false

func run() -> void:
	for screen: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		for frame: int in range(3):
			await process_frame
		hud.layout()
		await process_frame
		var before: Rect2 = hud.cell_row.get_global_rect()
		check(before.has_area(), "%s: the cells are laid out: %s" % [screen, before])

		# -- The variables line: blank with nothing to say, at its height.
		var line: VariablesLine = hud.variables
		check(line.visible and not line.target_value.is_visible_in_tree() and not line.door_value.is_visible_in_tree()
			and not line.target_name.is_visible_in_tree() and line.get_combined_minimum_size().y >= VariablesLine.HEIGHT,
			"%s: no empty Target or Door pair, the line keeps its height" % screen)

		# -- The nameplates' cover.
		check(Nameplate.covered.has_area() and Nameplate.covered.encloses(before),
			"%s: the nameplates know the cells' rectangle: %s over %s" % [screen, Nameplate.covered, before])

		# -- A target: the fight line, short then far wider than the band.
		hud.target.visible = true
		# Its parts as a fight shows them, each a few words; together far wider than the band, so the line wraps.
		for words: String in ["an orc", "the very old and very strong armourer of the King's Armoury"]:
			for part: Label in [hud.target.target, hud.target.fight, hud.target.state, hud.target.pose, hud.target.word]:
				part.text = words
			hud.layout()
			await process_frame
			hud.layout()
			await process_frame
			var after: Rect2 = hud.cell_row.get_global_rect()
			# Within a pixel: a wrapped line's row may grow about its centre by a fraction (Control's grow both ways).
			check(after.position.distance_to(before.position) < 1.0 and after.size.is_equal_approx(before.size),
				"%s: the cells hold still with a fight line %d letters long: %s, before %s" % [screen, words.length(), after, before])
		hud.target.visible = false

		# -- OB · DB · PB read as pairs.
		var stats: StatsBar = hud.stats
		if stats.compact:
			var cell: Button = stats.figure_cells["ob"]
			var font: Font = cell.get_theme_font("font")
			var pair: float = font.get_string_size("OB 23", HORIZONTAL_ALIGNMENT_LEFT, -1, cell.get_theme_font_size("font_size")).x
			var inside: float = cell.custom_minimum_size.x - HudStyle.STATUS_PAD * 2.0 - pair
			var dot: Label = null
			for child: Node in stats.get_children():
				if child is Label:
					dot = child
					break
			check(dot != null and dot.custom_minimum_size.x > inside,
				"%s: the dot between pairs (%.1f) is wider than the room inside a pair (%.1f)" % [screen, dot.custom_minimum_size.x if dot != null else 0.0, inside])
		hud.free()
		Nameplate.covered = Rect2()

	if not failed:
		print("PASS: the bottom block holds still and the figures read as pairs")
	end_test(1 if failed else 0)
