# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's second round (the user's first look in the game, 2026-10-10; TODO "HUD v1, landed 2026-10-10"), synthetic,
# no map, every region laid out at several window sizes, the 16:9 ones and the user's 1410 × 1160 (1280 × 1053 logical
# under the project's canvas_items/expand stretch) among them:
#   - "All windows and bars should be attached to the window edges": the room in the top left corner, the minimap in
#     the top right one, the log on the left and bottom edges, the lower right's rows EDGE_PAD from the right edge;
#   - nothing is cut by a window edge (the user's screenshot: the room, the log, the minimap and the system strip cut
#     at the edges), and the regions do not cover one another;
#   - the room as wide as the 80 monospace characters of prose its card fits by default (FEAT.27), never wider than
#     the viewport's share, and no region cut by a window edge;
#   - "Do show skills, log window, stat window, buttons etc. ... default is as in the game": out of the game too the
#     twelve cells, the figures, the modes, the system strip and the log stand; View › HUD panels hides them all and
#     shows them again;
#   - the grounds: the corner blocks stand on the HUD's corner grounds (HudCorners; their rules in
#     tests/hud_corners_smoke.gd), the log's dense when opened up.
#
#   - round 3 (2026-10-10): the equipment buttons and the link's line stand inside the window and cover nothing; the log
#     opened up (Ctrl+T) is wider than at rest ("open a bit bigger window, at least in horizontal space as well"), still
#     on the left and bottom edges, and covers neither the action block, the lower right, the minimap nor the frames.
#
#   ./run.sh --headless --script tests/hud_edges_smoke.gd

var failed: bool = false

const SIZES: Array[Vector2] = [Vector2(1280, 800), Vector2(1280, 1053), Vector2(1440, 880), Vector2(1280, 720),
	Vector2(1920, 1080), Vector2(2560, 1080)]

## Whether `rect` lies inside the window `size`, to half a pixel.
static func inside(rect: Rect2, size: Vector2) -> bool:
	return rect.position.x >= -0.5 and rect.position.y >= -0.5 and rect.end.x <= size.x + 0.5 and rect.end.y <= size.y + 0.5

func run() -> void:
	root.size = Vector2i(1280, 800)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await process_frame
	var parts: Array[Node] = [CharSheet.new(), CharVitals.new(), CharModes.new()]
	for part: Node in parts:
		hud.add_child(part)
	# Out of the game: no character, nothing sent.
	var playing: Callable = func() -> bool: return false
	hud.stats.bind(parts[0], parts[1], parts[2], func(_command: String) -> void: pass, SessionGate.playing_when(playing))
	for frame: int in range(4):
		await process_frame

	# -- Shown out of the game, as in it --
	hud.layout()
	await process_frame
	await process_frame
	check(hud.skill_buttons.visible and hud.spell_buttons.visible and hud.stats.visible and hud.mode_row.visible and hud.system.visible
		and console.visible and hud.bars.visible,
		"out of the game the cells, the figures, the modes, the system strip and the log stand, as in the game")
	hud.set_panels_shown(false)
	for frame: int in range(3):
		await process_frame
	check(not hud.skill_buttons.visible and not hud.spell_buttons.visible and not hud.stats.visible and not hud.mode_row.visible
		and not hud.system.visible and not console.visible, "View › HUD panels unticked hides them all")
	hud.set_panels_shown(true)
	for frame: int in range(3):
		await process_frame
	check(hud.skill_buttons.visible and hud.stats.visible and hud.system.visible and console.visible, "and ticked shows them again")

	# -- The edges, at every size --
	for size: Vector2 in SIZES:
		root.size = Vector2i(size)
		for frame: int in range(3):
			await process_frame
		hud.layout(size)
		await process_frame
		hud.layout(size)
		var said: String = "%dx%d" % [int(size.x), int(size.y)]
		var info: Rect2 = hud.info.get_rect()
		var log_rect: Rect2 = console.get_rect()
		var map_rect: Rect2 = hud.map_corner
		check(info.position.x == 0 and absf(info.position.y - hud.frame.get_rect().end.y - Hud.EDGE_PAD) < 0.5
			and absf(info.size.x - hud.room_card_width()) < 0.5,
			"%s: the room below the avatar, %.0f wide, the 80 characters of prose it fits (FEAT.27)" % [said, info.size.x])
		check(absf(map_rect.end.x - size.x) < 0.5 and map_rect.position.y >= hud.game_clock.get_rect().end.y, "%s: the minimap in the top right corner: %s" % [said, map_rect])
		check(absf(log_rect.position.x) < 0.5 and absf(log_rect.end.y - size.y) < 0.5, "%s: the log on the left and bottom edges: %s" % [said, log_rect])
		var right: float = size.x - Hud.EDGE_PAD
		check(absf(hud.system.get_rect().end.x - right) < 0.5 and absf(hud.stats.get_rect().end.x - right) < 0.5,
			"%s: the system strip and the figures EDGE_PAD from the right edge" % said)
		var regions: Dictionary[String, Rect2] = {"room": info, "frame": hud.frame.get_rect(), "log": log_rect, "minimap": map_rect,
			"bars": hud.bars.get_rect(), "figures": hud.stats.get_rect(), "modes": hud.mode_row.get_rect(), "system": hud.system.get_rect(),
			"clock": hud.game_clock.get_rect(), "equip": hud.equip.get_rect(),
			"link": hud.link.get_rect()}
		var cut: PackedStringArray = []
		for name: String in regions:
			if not inside(regions[name], size):
				cut.append("%s %s" % [name, regions[name]])
		check(cut.is_empty(), "%s: no region crosses a window edge: %s" % [said, ", ".join(cut)])
		var overlaps: PackedStringArray = []
		# The left column stacks avatar, room and log without overlap.
		for pair: Array in [["room", "frame"], ["room", "log"], ["log", "bars"], ["bars", "figures"], ["bars", "system"], ["bars", "modes"],
				["frame", "minimap"], ["room", "minimap"], ["bars", "equip"], ["equip", "system"], ["equip", "modes"], ["link", "minimap"]]:
			if (regions[pair[0]] as Rect2).grow(-0.5).intersects(regions[pair[1]] as Rect2):
				overlaps.append("%s over %s" % pair)
		var group: Rect2 = Rect2(hud.group.position, hud.group.size)
		if hud.group.visible and group.has_area() and group.grow(-0.5).intersects(map_rect):
			overlaps.append("group over minimap")
		check(overlaps.is_empty(), "%s: nothing covers another: %s" % [said, ", ".join(overlaps)])
		check(not info.intersects(regions["frame"]) and not hud.info.cover.has_area(),
			"%s: the avatar and room occupy separate rectangles" % said)
		check(hud.system.get_combined_minimum_size().x <= hud.system.size.x + 0.5, "%s: the system strip has its whole width" % said)
		# The log opened up (Ctrl+T): wider, on its edges, clear of the rest.
		console.set_expanded(true)
		hud.layout(size)
		await process_frame
		hud.layout(size)
		var reader: Rect2 = console.get_rect()
		var clear_of: PackedStringArray = []
		for name: String in ["bars", "figures", "modes", "system", "equip", "minimap", "frame"]:
			var other: Rect2 = hud.bars.get_rect() if name == "bars" else hud.frame.get_rect() if name == "frame" else regions[name]
			if reader.grow(-0.5).intersects(other):
				clear_of.append("%s %s" % [name, other])
		var group_now: Rect2 = Rect2(hud.group.position, hud.group.size)
		if hud.group.visible and group_now.has_area() and reader.grow(-0.5).intersects(group_now):
			clear_of.append("group %s" % group_now)
		check(reader.size.x > log_rect.size.x + 20.0 and reader.size.y > log_rect.size.y and absf(reader.position.x) < 0.5
			and absf(reader.end.y - size.y) < 0.5 and inside(reader, size) and clear_of.is_empty(),
			"%s: opened up the log is wider (%.0f, at rest %.0f) and taller, on its edges, covering nothing: %s %s" % [said, reader.size.x,
				log_rect.size.x, ", ".join(clear_of), [reader, hud.frame.visible, hud.dock_limits()]])
		console.set_expanded(false)
		hud.layout(size)

	# -- The grounds --
	hud.grounds.refresh()
	var names: Array = hud.grounds.shown.map(func(ground: Dictionary) -> StringName: return ground["name"])
	check(&"top_left" in names and &"command" in names and &"lower_right" in names and &"clock" in names,
		"the corner blocks stand on the HUD's corner grounds: %s" % [names])
	console.set_expanded(true)
	check(not console.get_theme_stylebox("panel") is HudFade and (console.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a >= 0.8,
		"opened up to read, a dense one")
	console.set_expanded(false)
	check(not hud.minimap.large, "the minimap in its corner draws no ground (Minimap._draw(): only while large)")

	hud.queue_free()
	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: the regions on the window's edges at every size, none cut or covered; shown out of the game; the grounds")
	end_test(1 if failed else 0)
