# tier: fast
extends "res://tests/test_support.gd"

# The HUD's corner grounds (FEAT.266, HudCorners; the user, 2026-11-12: "We can make the HUD elements background darker.
# Gradually more dark and place most important things closer to the corners"), as rules over any layout, synthetic, no
# map, at 1280x800 and 1920x1080, with the log written, the room card shown and the status line bound:
#   (a) each ground deepens toward its corner: its strength never rises going away from its corner, on either axis;
#   (b) no ground edge inside the screen: each ground runs on to the screen's side edge of its corner (the room card
#       and the log join the ground at their corner side); and along every edge of every ground inside the screen, the
#       grounds together differ by no more than SEAM just inside and just outside it (a seam, or an eased-out tail);
#   (c) the scene's centre (HudCorners.CENTRE, CENTRE_AXES) is clear: the grounds together at most HudFade.CENTRE_MOST;
#   (b2) one ground per corner, the log over the command row the one pair, and no two grounds overlap: the player
#       frame and the room card stand on one ground, not two stacked (FIX.489);
#   (d) the log's ground is no taller than its written lines + 8 (and the gap to the command row);
#   (e) contrast over a bright reference, computed: every ground laid over flat sand #c2b28c in each palette, `text` at
#       least 7:1 at each 0.78-or-stronger ground's anchor and at least 4.5:1 at its block's farthest words; the log
#       (0.55, the user's choice) at least 4.5 at its farthest words (decided by Fable, 2026-11-12); `text_dim` words
#       on a ground only where they reach 4.5. Words inside the clear centre are exempt (their glance outline carries
#       them; decided by Fable, 2026-11-12) and are listed. The flat grounds (a group card, the two pills) carry their
#       words at 4.5:1 too.
#
#   ./run.sh --headless --script tests/hud_corners_smoke.gd

const SIZES: Array[Vector2] = [Vector2(1280, 800), Vector2(1920, 1080)]
const SAND := Color8(0xc2, 0xb2, 0x8c)
const SEAM: float = 0.08
## The column's separation between the log's lines and its command row, which the log's ground spans.
const ROW_GAP: float = 8.0

var failed: bool = false

static func linear(channel: float) -> float:
	return channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)

static func luminance(colour: Color) -> float:
	return 0.2126 * linear(colour.r) + 0.7152 * linear(colour.g) + 0.0722 * linear(colour.b)

static func contrast(one: Color, two: Color) -> float:
	var a: float = luminance(one)
	var b: float = luminance(two)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

## The sand under the grounds' `alpha` of `ground`, as the screen blends it.
static func over_sand(ground: Color, alpha: float) -> Color:
	return Color(ground.r * alpha + SAND.r * (1.0 - alpha), ground.g * alpha + SAND.g * (1.0 - alpha), ground.b * alpha + SAND.b * (1.0 - alpha))

## The point of `rect` nearest `corner` (each axis 0 or 1), or farthest from it, `inset` inside.
static func corner_point(rect: Rect2, corner: Vector2, far: bool, inset: float = 2.0) -> Vector2:
	var at: Vector2 = corner if not far else Vector2.ONE - corner
	return Vector2(rect.position.x + inset if at.x < 0.5 else rect.end.x - inset, rect.position.y + inset if at.y < 0.5 else rect.end.y - inset)

func in_centre(grounds: HudCorners, point: Vector2) -> bool:
	return grounds.centre_cap(point) < 0.5

## The words each ground carries, in the screen.
func words_of(hud: Hud, console: ConsolePanel, name: StringName) -> Rect2:
	match name:
		&"top_left": return hud.frame.get_global_rect().merge(hud.info.get_global_rect().grow(-10.0))
		&"log": return HudCorners.log_lines(console)
		&"command": return console.input_row.get_global_rect()
		&"clock": return hud.game_clock.get_global_rect().merge(hud.menu.get_global_rect())
	var words := Rect2()
	for block: Control in [hud.stats, hud.mode_row, hud.system]:
		if block.visible:
			words = block.get_global_rect() if not words.has_area() else words.merge(block.get_global_rect())
	return words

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
	var playing: Callable = func() -> bool: return false
	hud.stats.bind(parts[0], parts[1], parts[2], func(_command: String) -> void: pass, SessionGate.playing_when(playing))
	hud.info.show_room("Market Square", "The market square of Fornost, paved with worn sand-coloured stones.")
	for line: int in range(4):
		console.write("A line of the log, number %d, as MUME writes it.\n" % line)
	var exempt: PackedStringArray = []
	var figures: PackedStringArray = []
	for size: Vector2 in SIZES:
		root.size = Vector2i(size)
		for frame: int in range(3):
			await process_frame
		hud.layout(size)
		await process_frame
		hud.layout(size)
		await process_frame
		var grounds: HudCorners = hud.grounds
		grounds.refresh()
		var said: String = "%dx%d" % [int(size.x), int(size.y)]
		var names: Array = grounds.shown.map(func(ground: Dictionary) -> StringName: return ground["name"])
		for wanted: StringName in [&"top_left", &"log", &"command", &"lower_right", &"clock"]:
			check(wanted in names, "%s: a %s ground shows: %s" % [said, wanted, names])
		# (b2) One ground per corner (the log over the command row the one pair) and no two overlapping (FIX.489).
		var per_corner: Dictionary = {}
		for ground: Dictionary in grounds.shown:
			var key: String = str(ground["corner"])
			per_corner[key] = per_corner.get(key, 0) + (0 if ground["name"] == &"log" else 1)
			for other: Dictionary in grounds.shown:
				if other != ground:
					check(not (ground["rect"] as Rect2).intersects(other["rect"]), "%s: the %s and %s grounds do not overlap: %s and %s"
						% [said, ground["name"], other["name"], ground["rect"], other["rect"]])
		for key: String in per_corner:
			check(per_corner[key] == 1, "%s: one ground in the corner %s: %s" % [said, key, names])
		var screen := Rect2(Vector2.ZERO, size)
		for ground: Dictionary in grounds.shown:
			var name: StringName = ground["name"]
			var rect: Rect2 = ground["rect"]
			var corner: Vector2 = ground["corner"]
			var box: HudFade = ground["box"]
			# (a) Deepens toward its corner.
			var rising: Array = []
			for step: int in range(1, 11):
				for other: int in range(11):
					var t: float = step / 10.0
					var before: float = (step - 1) / 10.0
					var o: float = other / 10.0
					var across_now: float = box.colour_at(Vector2(absf(corner.x - t), absf(corner.y - o))).a
					var across_then: float = box.colour_at(Vector2(absf(corner.x - before), absf(corner.y - o))).a
					var down_now: float = box.colour_at(Vector2(absf(corner.x - o), absf(corner.y - t))).a
					var down_then: float = box.colour_at(Vector2(absf(corner.x - o), absf(corner.y - before))).a
					if across_now > across_then + 0.001 or down_now > down_then + 0.001:
						rising.append(Vector2(t, o))
			check(rising.is_empty() and box.colour_at(corner).a >= box.colour.a - 0.001,
				"%s: the %s ground is darkest in its corner %s and never deepens away from it: %s" % [said, name, corner, rising.slice(0, 3)])
			# (b) On to the side edge of its corner.
			var side: float = rect.position.x if corner.x < 0.5 else screen.end.x - rect.end.x
			check(absf(side) < 0.5, "%s: the %s ground runs on to the screen's edge: %s" % [said, name, rect])
			if name in [&"top_left", &"command", &"lower_right", &"clock"]:
				var upright: float = rect.position.y if corner.y < 0.5 else screen.end.y - rect.end.y
				check(absf(upright) < 0.5, "%s: the %s ground runs on to the screen's corner: %s" % [said, name, rect])
			# (b) No edge inside the screen: the grounds together just inside and just outside every edge.
			var jumps: Array = []
			for edge: int in range(4):
				for step: int in range(1, 40):
					var t: float = step / 40.0
					var on: Vector2
					var out: Vector2
					match edge:
						0: on = Vector2(rect.position.x, lerpf(rect.position.y, rect.end.y, t)); out = Vector2.LEFT
						1: on = Vector2(rect.end.x, lerpf(rect.position.y, rect.end.y, t)); out = Vector2.RIGHT
						2: on = Vector2(lerpf(rect.position.x, rect.end.x, t), rect.position.y); out = Vector2.UP
						_: on = Vector2(lerpf(rect.position.x, rect.end.x, t), rect.end.y); out = Vector2.DOWN
					if not screen.grow(-1.0).has_point(on):
						continue
					var inner: float = grounds.alpha_at(on - out * 0.6)
					var outer: float = grounds.alpha_at(on + out * 0.6)
					if absf(inner - outer) > SEAM:
						jumps.append("%s %.2f/%.2f" % [on, inner, outer])
			check(jumps.is_empty(), "%s: no edge of the %s ground shows inside the screen (<= %.2f): %s" % [said, name, SEAM, jumps.slice(0, 3)])
		# (c) The centre is clear.
		var worst: float = 0.0
		for row: int in range(41):
			for column: int in range(41):
				var point := Vector2(size.x * (CentreShare.left + CentreShare.width * column / 40.0), size.y * (CentreShare.top + CentreShare.height * row / 40.0))
				if grounds.centre_cap(point) <= HudFade.CENTRE_MOST + 0.0001:
					worst = maxf(worst, grounds.alpha_at(point))
		check(worst <= HudFade.CENTRE_MOST + 0.0001, "%s: the scene's centre has at most %.2f of ground: %.3f" % [said, HudFade.CENTRE_MOST, worst])
		# (d) The log's ground behind the written lines only.
		var lines: Rect2 = HudCorners.log_lines(console)
		var log_ground: Rect2 = grounds.shown[names.find(&"log")]["rect"] if &"log" in names else Rect2()
		var row_top: float = console.input_row.get_global_rect().position.y
		check(lines.has_area() and log_ground.size.y <= (row_top - lines.position.y) + HudCorners.LOG_TOP + 0.5
			and row_top - lines.end.y <= ROW_GAP, "%s: the log's ground is as tall as its lines + %d: %s over %s" % [said, HudCorners.LOG_TOP, log_ground, lines])
		# (e) Contrast over daylight sand, in each palette.
		for which: StringName in HudPalette.presets():
			var text: Color = HudPalette.preset_colour(which, &"text")
			var ground_colour: Color = HudPalette.preset_colour(which, &"surface_corner")
			for ground: Dictionary in grounds.shown:
				var name: StringName = ground["name"]
				var corner: Vector2 = ground["corner"]
				var box: HudFade = ground["box"]
				var words: Rect2 = words_of(hud, console, name)
				var anchor: Vector2 = corner_point(words, corner, false)
				var far: Vector2 = corner_point(words, corner, true)
				var at_anchor: float = contrast(text, over_sand(ground_colour, grounds.alpha_at(anchor)))
				var at_far: float = contrast(text, over_sand(ground_colour, grounds.alpha_at(far)))
				figures.append("%s %s %s: text %.1f at the anchor, %.1f at the farthest words" % [said, which, name, at_anchor, at_far])
				if box.colour.a >= HudFade.ROOM_ALPHA - 0.001:
					check(at_anchor >= 7.0, "%s %s: text reads 7:1 at the %s ground's anchor %s: %.2f" % [said, which, name, anchor, at_anchor])
				if in_centre(grounds, far):
					exempt.append("%s %s %s %s" % [said, which, name, far])
					continue
				check(at_far >= 4.5, "%s %s: text reads 4.5:1 at the %s ground's farthest words %s: %.2f" % [said, which, name, far, at_far])
			# The flat grounds: a group card's state word (dim) on GROUP_ALPHA, the Target/Door line's dim names on its pill,
			# the fight line's words on its pill.
			var surface: Color = HudPalette.preset_colour(which, &"surface_corner")
			var dim_word: Color = HudPalette.preset_colour(which, &"text_dim")
			for flat: Array in [["a group card's state word", dim_word, HudFade.GROUP_ALPHA], ["the Target line's name", dim_word,
					HudFade.TARGET_PILL_ALPHA], ["the fight line's words", text, HudFade.FIGHT_PILL_ALPHA]]:
				var reads_flat: float = contrast(flat[1], over_sand(surface, float(flat[2])))
				figures.append("%s %s %s: %.1f" % [said, which, flat[0], reads_flat])
				check(reads_flat >= 4.5, "%s %s: %s reads 4.5:1 on its ground: %.2f" % [said, which, flat[0], reads_flat])
			# text_dim only where it reaches 4.5: every dim word standing on a ground.
			var dim: Color = HudPalette.preset_colour(which, &"text_dim")
			for block: Control in [hud.frame, hud.info, console, hud.stats, hud.mode_row, hud.system]:
				for node: Node in block.find_children("*", "Label", true, false):
					var label := node as Label
					if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():
						continue
					var shown_colour: Color = label.get_theme_color("font_color")
					if not (is_equal_approx(shown_colour.r, HudStyle.ink(label, &"text_dim").r) and is_equal_approx(shown_colour.g, HudStyle.ink(label, &"text_dim").g)):
						continue
					var area: Rect2 = label.get_global_rect()
					var point := Vector2(area.position.x + minf(area.size.x, label.get_minimum_size().x) - 2.0, area.get_center().y)
					var alpha: float = grounds.alpha_at(point)
					if alpha <= 0.0 or in_centre(grounds, point):
						continue
					var reads: float = contrast(dim, over_sand(HudPalette.preset_colour(which, &"surface_corner"), alpha))
					check(reads >= 4.5, "%s %s: the dim words \"%s\" reach 4.5:1 on their ground: %.2f" % [said, which, label.text, reads])
	for line: String in figures:
		print("  ", line)
	if not exempt.is_empty():
		print("  in the clear centre, on their glance outline: ", ", ".join(exempt))
	hud.queue_free()
	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: the corner grounds deepen toward their corners, show no edge, leave the centre clear, and carry their words over daylight")
	end_test(1 if failed else 0)

## The box round the centre ellipse that (c) samples, as shares of the screen.
class CentreShare:
	const left: float = HudCorners.CENTRE.x - HudCorners.CENTRE_AXES.x
	const top: float = HudCorners.CENTRE.y - HudCorners.CENTRE_AXES.y
	const width: float = HudCorners.CENTRE_AXES.x * 2.0
	const height: float = HudCorners.CENTRE_AXES.y * 2.0
