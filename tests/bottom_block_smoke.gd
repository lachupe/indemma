# tier: fast
extends "res://tests/test_support.gd"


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

		check(hud.variables.get_parent() == hud.status_corner.rows and not hud.variables.is_visible_in_tree(),
			"%s: the Stats selection stays hidden until play begins" % screen)

		check(Nameplate.covered.has_area() and Nameplate.covered.encloses(before),
			"%s: the nameplates know the cells' rectangle: %s over %s" % [screen, Nameplate.covered, before])

		hud.target.visible = true
		for words: String in ["an orc", "the very old and very strong armourer of the King's Armoury"]:
			for part: Label in [hud.target.target, hud.target.fight, hud.target.state, hud.target.pose, hud.target.word]:
				part.text = words
			hud.layout()
			await process_frame
			hud.layout()
			await process_frame
			var after: Rect2 = hud.cell_row.get_global_rect()
			check(after.position.distance_to(before.position) < 1.0 and after.size.is_equal_approx(before.size),
				"%s: the cells hold still with a fight line %d letters long: %s, before %s" % [screen, words.length(), after, before])
		hud.target.visible = false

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
