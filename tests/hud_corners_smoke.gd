# tier: fast
extends "res://tests/test_support.gd"


const SIZES: Array[Vector2] = [Vector2(1280, 720), Vector2(1280, 800), Vector2(1600, 900), Vector2(1920, 1080), Vector2(2560, 1440)]
const SAND := Color8(0xc2, 0xb2, 0x8c)
const SEAM: float = 0.08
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

static func over_sand(ground: Color, alpha: float) -> Color:
	return Color(ground.r * alpha + SAND.r * (1.0 - alpha), ground.g * alpha + SAND.g * (1.0 - alpha), ground.b * alpha + SAND.b * (1.0 - alpha))

static func corner_point(rect: Rect2, corner: Vector2, far: bool, inset: float = 2.0) -> Vector2:
	var at: Vector2 = corner if not far else Vector2.ONE - corner
	if corner.y == 0.5:
		return Vector2(rect.position.x + inset if at.x < 0.5 else rect.end.x - inset, rect.position.y + inset if far else rect.get_center().y)
	return Vector2(rect.position.x + inset if at.x < 0.5 else rect.end.x - inset, rect.position.y + inset if at.y < 0.5 else rect.end.y - inset)

func in_centre(grounds: HudCorners, point: Vector2) -> bool:
	return grounds.centre_cap(point) < 0.5

func words_of(hud: Hud, console: ConsolePanel, name: StringName) -> Rect2:
	match name:
		&"top_left": return hud.frame.get_global_rect().merge(hud.info.words_rect())
		&"log": return HudCorners.log_lines(console)
		&"command": return console.input_row.get_global_rect()
		&"clock":
			return hud.top_strip.get_global_rect()
	var words := Rect2()
	for block: Control in [hud.stats, hud.status_corner.progress_row, hud.mode_row, hud.status_corner.purse_money]:
		if block.visible:
			words = block.get_global_rect() if not words.has_area() else words.merge(block.get_global_rect())
	return words

static func reach_down(corner: Vector2) -> float:
	return -1.0 if corner.y == 1.0 else 1.0 - corner.y

func top_left(hud: Hud) -> Dictionary:
	for ground: Dictionary in hud.grounds.shown:
		if ground["name"] == &"top_left":
			return ground
	return {}

## PERF.249: a ground's triangles are what its shade says at every point (shade_at() under centre_cap()), they are kept while
## nothing of the ground changes, and a change of one ground shades that one alone.
func geometry_checks(grounds: HudCorners, said: String) -> void:
	var plain_usec: int = 0
	var made_usec: int = 0
	for ground: Dictionary in grounds.shown:
		var began: int = Time.get_ticks_usec()
		var made: HudCorners.Geometry = grounds.shade(ground)
		made_usec += Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		var wanted := PackedFloat32Array()
		for y: float in HudCorners.grid_lines(ground, Vector2.AXIS_Y):
			for x: float in HudCorners.grid_lines(ground, Vector2.AXIS_X):
				wanted.append(grounds.ground_alpha(ground, Vector2(x, y)))
		plain_usec += Time.get_ticks_usec() - began
		var worst: float = 0.0
		var least: int = 0
		for index: int in wanted.size():
			worst = maxf(worst, absf(made.colours[index].a - wanted[index]))
			least += 1 if wanted[index] > 0.002 and not made.indices.has(index) else 0
		check(made.colours.size() == wanted.size() and worst < 0.001 and least == 0,
			"%s: the %s ground is drawn as its shade says at all %d points: off by %.4f, %d left out" % [said, ground["name"], wanted.size(), worst, least])
	print("corner grounds %s: %d us shaded, %d us point by point" % [said, made_usec, plain_usec])
	grounds.geometries.clear()
	for ground: Dictionary in grounds.shown:
		grounds.geometries[ground["name"]] = grounds.geometry_of(ground)
	var before: int = grounds.shaded
	for ground: Dictionary in grounds.shown:
		grounds.geometry_of(ground)
	check(grounds.shaded == before, "%s: grounds that did not change are not shaded again: %d" % [said, grounds.shaded - before])
	var moved: Dictionary = grounds.shown[0].duplicate()
	moved["rect"] = (moved["rect"] as Rect2).grow_side(SIDE_BOTTOM, 10.0)
	grounds.geometry_of(moved)
	check(grounds.shaded == before + 1, "%s: a ground whose height changed is shaded again" % said)

func word_width(hud: Hud) -> void:
	hud.info.show_room("Inn", "")
	await settle(3)
	var short: Rect2 = top_left(hud).get("rect", Rect2())
	var room: Rect2 = hud.info.get_global_rect()
	check(short.has_area() and short.end.x < room.end.x, "short Room Info leaves clear space inside its 80-character column")
	check(hud.grounds.alpha_at(Vector2(room.end.x, hud.info.words_rect().get_center().y)) == 0.0,
		"the empty right edge of Room Info has no haze")
	hud.info.show_room("W".repeat(75), "")
	await settle(3)
	var wide: Rect2 = top_left(hud).get("rect", Rect2())
	check(hud.info.get_global_rect().size.x == room.size.x and wide.end.x > short.end.x,
		"longer rendered text widens the fade without changing the Room Info column")

func room_drag(hud: Hud) -> void:
	hud.minimap.visible = true
	hud.map_large = false
	for size: Vector2 in SIZES:
		root.size = Vector2i(size)
		await settle(3)
		var screen: Vector2 = hud.screen
		var said: String = "%dx%d" % [int(size.x), int(size.y)]
		check(screen == size, "%s: the HUD lays out at the window's size: %s" % [said, screen])
		var y: float = hud.info.get_rect().get_center().y
		var free: float = hud.map_corner.position.x - Hud.REGION_GAP - hud.info.position.x
		check(is_equal_approx(hud.map_corner.size.x, Minimap.default_side(screen.y)) and free > screen.x * 0.6,
			"%s: the free space beside the minimap is wider than 0.6 of the screen: %.1f" % [said, free])
		hud.resize_room(Vector2(screen.x * 0.6, y), Vector2(1, 0))
		await settle(2)
		check(is_equal_approx(hud.info.size.x, screen.x * 0.6), "%s: a drag past 0.45 of the screen widens Room Info to 0.6: %.1f" % [said, hud.info.size.x])
		hud.resize_room(Vector2(screen.x, y), Vector2(1, 0))
		await settle(2)
		check(absf(hud.info.size.x - free) < 0.5 and absf(hud.map_corner.position.x - Hud.REGION_GAP - hud.info.get_rect().end.x) < 0.5
			and is_equal_approx(hud.map_corner.size.x, Minimap.default_side(screen.y)),
			"%s: a drag to the screen's edge stops at the free space beside the minimap: %.1f of %.1f" % [said, hud.info.size.x, free])
		hud.room_width_share = 0.0
	for size: Vector2 in SIZES:
		root.size = Vector2i(size)
		await settle(3)
		var said: String = "%dx%d" % [int(size.x), int(size.y)]
		var kept: Dictionary = hud.settings()
		kept["room_width"] = 0.97
		hud.restore_settings(kept)
		await settle(3)
		hud.layout()
		var free: float = hud.map_corner.position.x - Hud.REGION_GAP - hud.info.position.x
		check(absf(hud.info.size.x - free) < 0.5 and is_equal_approx(hud.settings()["room_width"], 0.97),
			"%s: a saved width wider than the free space shows at the free space and reads back: %.1f of %.1f" % [said, hud.info.size.x, free])
		kept["room_width"] = 0.6
		hud.restore_settings(kept)
		await settle(3)
		hud.layout()
		check(is_equal_approx(hud.info.size.x, hud.screen.x * 0.6) and is_equal_approx(hud.settings()["room_width"], 0.6),
			"%s: a saved width of 0.6 of the screen shows and reads back: %.1f" % [said, hud.info.size.x])
		hud.room_width_share = 0.0
	root.size = Vector2i(SIZES[0])
	await settle(3)

func written_checks() -> void:
	for told: Array in [["", false], ["a", true], ["\n", true], ["a\nb", true], ["[b][/b]", false]]:
		var label := RichTextLabel.new()
		label.bbcode_enabled = true
		root.add_child(label)
		label.append_text(told[0])
		check(PassingText.is_written(label) == bool(told[1]) and PassingText.is_written(label) == (label.get_total_character_count() > 0),
			"a label holding %s is told as written or not as its whole count says" % JSON.stringify(told[0]))
		label.free()

func run() -> void:
	written_checks()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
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
		for wanted: StringName in [&"top_left", &"log", &"command", &"figures", &"clock"]:
			check(wanted in names, "%s: a %s ground shows: %s" % [said, wanted, names])
		geometry_checks(grounds, said)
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
			var rising: Array = []
			for step: int in range(1, 11):
				for other: int in range(11):
					var t: float = step / 10.0
					var before: float = (step - 1) / 10.0
					var o: float = other / 10.0
					var out: Vector2 = Vector2.ONE - corner
					var across_now: float = box.colour_at(corner + Vector2(out.x - corner.x, 0.0) * t + Vector2(0.0, reach_down(corner) * o)).a
					var across_then: float = box.colour_at(corner + Vector2(out.x - corner.x, 0.0) * before + Vector2(0.0, reach_down(corner) * o)).a
					var down_now: float = box.colour_at(corner + Vector2((out.x - corner.x) * o, reach_down(corner) * t)).a
					var down_then: float = box.colour_at(corner + Vector2((out.x - corner.x) * o, reach_down(corner) * before)).a
					if across_now > across_then + 0.001 or down_now > down_then + 0.001:
						rising.append(Vector2(t, o))
			check(rising.is_empty() and box.colour_at(corner).a >= box.colour.a - 0.001,
				"%s: the %s ground is darkest in its corner %s and never deepens away from it: %s" % [said, name, corner, rising.slice(0, 3)])
			var side: float = rect.position.x if corner.x < 0.5 else screen.end.x - rect.end.x
			check(absf(side) < 0.5, "%s: the %s ground runs on to the screen's edge: %s" % [said, name, rect])
			if name in [&"top_left", &"command", &"clock"]:
				var upright: float = rect.position.y if corner.y < 0.5 else screen.end.y - rect.end.y
				check(absf(upright) < 0.5, "%s: the %s ground runs on to the screen's corner: %s" % [said, name, rect])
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
		var buttons: Rect2 = hud.system.get_global_rect()
		check(hud.system.is_visible_in_tree() and grounds.alpha_at(buttons.get_center()) == 0.0 and grounds.alpha_at(Vector2(buttons.get_center().x, buttons.position.y + 1.0)) == 0.0,
			"%s: the figures' ground ends above the buttons under them: %s" % [said, buttons])
		var figures_ground: Dictionary = grounds.shown[names.find(&"figures")] if &"figures" in names else {}
		var figures_block: Rect2 = figures_ground.get("block", Rect2())
		var stats_rect: Rect2 = hud.stats.get_global_rect()
		var progress_rect: Rect2 = hud.status_corner.progress_row.get_global_rect()
		var modes_rect: Rect2 = hud.mode_row.get_global_rect()
		var purse_rect: Rect2 = hud.status_corner.purse_money.get_global_rect()
		check(figures_block.encloses(stats_rect) and figures_block.encloses(progress_rect)
			and figures_block.encloses(modes_rect) and figures_block.encloses(purse_rect)
			and not stats_rect.intersects(progress_rect) and not progress_rect.intersects(modes_rect)
			and not modes_rect.intersects(purse_rect) and purse_rect.end.y <= buttons.position.y,
			"%s: status ground encloses figures, XP/TP bars, modes and purse money with no overlap above system buttons" % said)
		var worst: float = 0.0
		for row: int in range(41):
			for column: int in range(41):
				var point := Vector2(size.x * (CentreShare.left + CentreShare.width * column / 40.0), size.y * (CentreShare.top + CentreShare.height * row / 40.0))
				if grounds.centre_cap(point) <= HudFade.CENTRE_MOST + 0.0001:
					worst = maxf(worst, grounds.alpha_at(point))
		check(worst <= HudFade.CENTRE_MOST + 0.0001, "%s: the scene's centre has at most %.2f of ground: %.3f" % [said, HudFade.CENTRE_MOST, worst])
		var lines: Rect2 = HudCorners.log_lines(console)
		var log_ground: Rect2 = grounds.shown[names.find(&"log")]["rect"] if &"log" in names else Rect2()
		var row_top: float = console.input_row.get_global_rect().position.y
		check(lines.has_area() and log_ground.size.y <= (row_top - lines.position.y) + HudCorners.LOG_TOP + 0.5
			and row_top - lines.end.y <= ROW_GAP, "%s: the log's ground is as tall as its lines + %d: %s over %s" % [said, HudCorners.LOG_TOP, log_ground, lines])
		for which: StringName in UiTheme.names():
			var text: Color = UiTheme.colour(which, &"text")
			var ground_colour: Color = UiTheme.colour(which, &"surface_corner")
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
			var surface: Color = UiTheme.colour(which, &"surface_corner")
			var dim_word: Color = UiTheme.colour(which, &"text_dim")
			for flat: Array in [["a group card's state word", dim_word, HudFade.GROUP_ALPHA], ["the fight line's words", text, HudFade.FIGHT_PILL_ALPHA]]:
				var reads_flat: float = contrast(flat[1], over_sand(surface, float(flat[2])))
				figures.append("%s %s %s: %.1f" % [said, which, flat[0], reads_flat])
				check(reads_flat >= 4.5, "%s %s: %s reads 4.5:1 on its ground: %.2f" % [said, which, flat[0], reads_flat])
			var dim: Color = UiTheme.colour(which, &"text_dim")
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
					var reads: float = contrast(dim, over_sand(UiTheme.colour(which, &"surface_corner"), alpha))
					check(reads >= 4.5, "%s %s: the dim words \"%s\" reach 4.5:1 on their ground: %.2f" % [said, which, label.text, reads])
	await word_width(hud)
	await room_drag(hud)
	var group := GroupState.new()
	hud.add_child(group)
	var play_gate := SessionGate.playing_when(func() -> bool: return true)
	hud.stats.bind(parts[0], parts[1], parts[2], func(_command: String) -> void: pass, play_gate)
	hud.effects.flags.bind(parts[1], parts[0], group, play_gate)
	hud.effects.bind((parts[0] as CharSheet).affects, hud.spell_buttons, func(_command: String) -> bool: return true, play_gate)
	group.receive(Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you", "poison": true}])
	hud.effects.refresh()
	hud.variables.bind(null, null, play_gate)
	hud.variables.refresh()
	hud.bind_sound(SoundSettings.new())
	hud.layout(Vector2(1280, 800))
	await process_frame
	hud.grounds.refresh()
	var lower_ground: Dictionary = {}
	for entry: Dictionary in hud.grounds.shown:
		if entry["name"] == &"figures":
			lower_ground = entry
	check(hud.variables.is_visible_in_tree() and not lower_ground.is_empty()
		and hud.variables.get_global_rect().end.y <= (lower_ground["block"] as Rect2).position.y + 0.5,
		"target and door pills stand above the figures' dark ground")
	var poison_cell: Button = hud.effects.trouble_cells.get("poison")
	var poison_box: StyleBoxFlat = poison_cell.get_theme_stylebox(&"normal") as StyleBoxFlat if poison_cell != null else null
	check(poison_cell != null and poison_cell.visible and poison_box != null and poison_box.bg_color.a >= 0.7
		and contrast(poison_cell.get_theme_color(&"font_color"), over_sand(poison_box.bg_color, poison_box.bg_color.a)) >= 4.5,
		"trouble pill has dark backing and passes contrast over sand")
	for map_case: Array in [[false, false, "minimap disabled"], [true, true, "large map"]]:
		hud.minimap.visible = bool(map_case[0])
		hud.map_large = bool(map_case[1])
		hud.layout(Vector2(1280, 800))
		await process_frame
		hud.grounds.refresh()
		var clock_ground: Dictionary = {}
		for entry: Dictionary in hud.grounds.shown:
			if entry["name"] == &"clock":
				clock_ground = entry
		var sound_rect: Rect2 = hud.sound_strip.get_global_rect()
		check(not clock_ground.is_empty() and hud.sound_strip.is_visible_in_tree()
			and (clock_ground["block"] as Rect2).encloses(sound_rect)
			and hud.grounds.alpha_at(sound_rect.get_center()) > 0.0,
			"%s: clock corner ground covers sound strip: %s in %s" % [map_case[2], sound_rect, clock_ground.get("block", Rect2())])
	hud.minimap.visible = true
	hud.map_large = false
	hud.layout(Vector2(1280, 800))
	await process_frame
	var time: Rect2 = hud.map_clock.get_global_rect()
	check(hud.map_clock.is_visible_in_tree() and not hud.map_corner.intersects(time)
		and absf(time.position.y - hud.map_corner.end.y - HudStyle.GAP_ROW) < 0.5,
		"the clock stands right under the minimap, clear of the map: %s, %s" % [time, hud.map_corner])
	check(hud.map_clock.mouse_filter == Control.MOUSE_FILTER_STOP, "the clock takes its own clicks")
	for map_case: Array in [[false, false, "minimap disabled"], [true, true, "large map"]]:
		hud.minimap.visible = bool(map_case[0])
		hud.map_large = bool(map_case[1])
		hud.layout(Vector2(1280, 800))
		await process_frame
		time = hud.map_clock.get_global_rect()
		check(hud.map_clock.is_visible_in_tree() and time.position.y >= hud.top_strip.get_rect().end.y
			and absf(time.end.x - (hud.right_edge(hud.screen))) < 0.5, "%s: the clock stands under the strip at the right edge: %s" % [map_case[2], time])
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

class CentreShare:
	const left: float = HudCorners.CENTRE.x - HudCorners.CENTRE_AXES.x
	const top: float = HudCorners.CENTRE.y - HudCorners.CENTRE_AXES.y
	const width: float = HudCorners.CENTRE_AXES.x * 2.0
	const height: float = HudCorners.CENTRE_AXES.y * 2.0
