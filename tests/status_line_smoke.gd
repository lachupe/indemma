# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
const FIRST := preload("res://src/runtime/hud/target_bar.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

## A press and release at `point` of the canvas, as the mouse gives it.
func click_at(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var at: Vector2 = root.get_final_transform() * point
	var down := InputEventMouseButton.new()
	down.position = at
	down.global_position = at
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_RIGHT if button == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## A click in the middle of a cell; `wait` lets the double-click window of the mood and the effort pass.
func click(cell: Control, wait: bool = false) -> void:
	await settle(2)
	await click_at(cell.get_global_rect().get_center())
	if wait:
		await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout

## The stat peek a press on the figures showed is over (its least time passed, the button let go): the rows are back.
func peek_over() -> void:
	app.hud.peeks.tick(StatPeek.TIMEOUT_SHOW)

func sent_since(from: int) -> Array[String]:
	return link.sent.slice(from)

func say(package: String, payload: Variant) -> void:
	link.feed([[package, payload]])
	var hud: Hud = app.hud
	hud.modes.refresh()
	hud.stats.refresh()

## The hero's wimpy line (2026-10-15): dragged on the hit-point bar it shows the number while held, and on release
## sends `change wimpy N`; the line keeps MUME's value until MUME confirms the new one.
func drag_wimpy(hud: Hud) -> void:
	var bar: VitalBar = hud.frame.hp
	await settle(2)
	check(bar.marker_draggable and is_equal_approx(bar.marker, 0.2), "the wimpy line (20 of 100) can be dragged: %f" % bar.marker)
	var rect: Rect2 = bar.get_global_rect()
	var from := Vector2(rect.position.x + 1.0 + (rect.size.x - 2.0) * 0.2, rect.get_center().y)
	var to := Vector2(rect.position.x + 1.0 + (rect.size.x - 2.0) * 0.35, rect.get_center().y)
	var mark: int = link.sent.size()
	var down := InputEventMouseButton.new()
	down.position = root.get_final_transform() * from
	down.global_position = down.position
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var move := InputEventMouseMotion.new()
	move.position = root.get_final_transform() * to
	move.global_position = move.position
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	await settle(1)
	check(bar.dragging >= 0.0 and bar.dragging_words() == "wimpy 35" and sent_since(mark).is_empty(),
		"while held the bar says the number under the pointer and nothing is sent: %s" % bar.dragging_words())
	var up: InputEventMouseButton = down.duplicate()
	up.position = move.position
	up.global_position = move.position
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)
	check(sent_since(mark) == ["change wimpy 35"] and bar.dragging < 0.0 and is_equal_approx(bar.marker, 0.2) and is_equal_approx(bar.ghost, 0.35),
		"let go, `change wimpy 35` goes once; the line stays at MUME's 20, the asked 35 drawn faintly: %s, %f, %f" % [sent_since(mark), bar.marker, bar.ghost])
	say(Protocol.MMAPPER_CHAR_WIMPY, {"wimpy": 35})
	await settle(2)
	check(is_equal_approx(bar.marker, 0.35) and bar.ghost < 0.0, "MUME's answer moves the line: %f" % bar.marker)

## The cells of both groups, in the order they stand.
func cells() -> Array[Button]:
	var hud: Hud = app.hud
	var stats: StatsBar = hud.stats
	var modes: ModeLetters = hud.modes
	var badges: ModeBadges = stats.badges
	var all: Array[Button] = []
	for letter: String in ModeLetters.LETTERS:
		all.append(modes.buttons[letter])
	for figure: String in StatsBar.FIGURES:
		all.append(stats.figure_cells[figure])
	all.append_array([badges.alertness, badges.mood, stats.effort])
	return all

## Where every cell but Hidden and the settings' word-wide ones stands, and how wide it is.
func places() -> Array[Rect2]:
	var all: Array[Rect2] = []
	for cell: Button in cells():
		if cell.name != "ModeH" and not app.hud.mode_row.is_ancestor_of(cell):
			all.append(cell.get_global_rect())
	return all

## What the cells read, in the order they stand: a figure's with its number.
func words() -> String:
	var stats: StatsBar = app.hud.stats
	var all: PackedStringArray = []
	for cell: Button in cells():
		if cell.visible:
			var figure: String = cell.name.to_lower()
			all.append(stats.figure_text(figure) if stats.figure_cells.has(figure) else cell.text)
	return " | ".join(all)

## A setting's words as its cell writes them: its name first where the settings' row has the room (Hud.layout()).
func named(name: String, word: String) -> String:
	return (name if app.hud.mode_row.labelled else "") + word

func settings(mood: String, effort: String) -> String:
	return "%s | %s" % [named(ModeBadges.MOOD_NAME, mood), named(StatsBar.EFFORT_NAME, effort)]

func colour(cell: Button) -> Color:
	return cell.get_theme_color("font_color")

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	var stats: StatsBar = hud.stats
	var modes: ModeLetters = hud.modes
	var badges: ModeBadges = stats.badges
	var console: ConsolePanel = app.console
	var screen: Vector2 = hud.screen

	# -- Out of the game: the log stands on the bottom inset already --
	# HUD v1's second round: the figures stand out of the game too, as in it (the user, 2026-10-10); the switches do not.
	check(stats.visible and not modes.visible and hud.get("status_strip") == null, "out of the game the figures stand, as in it; no switch, no strip")
	check(is_equal_approx(Hud.STATUS_HEIGHT, HudStyle.HIT) and is_equal_approx(hud.dock_bottom(), screen.y)
		and absf(console.get_rect().end.y - screen.y) < 0.5 and hud.info.get_rect().end.y <= console.position.y,
		"the log stands on the bottom edge, the room panel above it: %s of %s" % [console.get_rect(), screen])
	var dock: Rect2 = console.get_rect()
	var room: Rect2 = hud.info.get_rect()

	# -- In the game --
	link.feed([["Char.StatusVars", {"name": "Tester", "level": 10}]])
	link.feed([["Char.Vitals", {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90}]])
	await settle(5)
	check(stats.visible and modes.visible and hud.get("status_strip") == null, "both groups show once the character is in the game, with no strip across the bottom")
	check(console.get_rect() == dock and hud.info.get_rect() == room, "and the bottom window does not move: %s" % console.get_rect())
	var mode_row: ModeBadges = hud.mode_row
	check(console.is_ancestor_of(modes) and stats.get_parent() == hud.status_corner.rows and mode_row == badges and mode_row.get_parent() == hud.status_corner.rows
		and mode_row.is_ancestor_of(stats.effort) and hud.effects.get_parent() == hud.status_corner.rows and hud.get("corner") == null,
		"the switches stand in the command row, the figures and the settings in rows of their own in the lower right's one container")
	var left: Rect2 = modes.get_global_rect()
	var right: Rect2 = stats.get_global_rect()
	var settings_at: Rect2 = mode_row.get_global_rect()
	var purse_at: Rect2 = hud.status_corner.purse_money.get_global_rect()
	var progress_at: Rect2 = hud.status_corner.progress_row.get_global_rect()
	var xp_at: Rect2 = hud.status_corner.xp_bar.get_global_rect()
	var tp_at: Rect2 = hud.status_corner.tp_bar.get_global_rect()
	var system_at: Rect2 = hud.system.get_global_rect()
	var right_edge: float = hud.right_edge(screen)
	check(hud.system.visible and absf(system_at.end.x - right_edge - hud.strip_reserve()) < 0.01 and absf(system_at.end.y - (screen.y - Hud.EDGE_PAD * 0.5)) < 0.01
		and absf(purse_at.end.x - right_edge) < 0.01 and absf(settings_at.end.x - right_edge) < 0.01
		and badges.alertness.get_index() < badges.mood.get_index() and badges.mood.get_index() < stats.effort.get_index()
		and settings_at.end.y + StatusCorner.ROW_GAP <= right.position.y
		and absf(right.end.x - right_edge) < 0.01 and absf(right.end.y - (progress_at.position.y - Hud.STATUS_GUTTER)) < 0.01
		and hud.status_corner.progress_row.visible and progress_at.position.y >= right.end.y and progress_at.end.y + StatusCorner.ROW_GAP <= purse_at.position.y
		and purse_at.end.y <= system_at.position.y - StatusCorner.GROUP_GAP
		and is_equal_approx(xp_at.position.x, tp_at.position.x) and is_equal_approx(xp_at.size.x, tp_at.size.x)
		and is_equal_approx(tp_at.position.y - xp_at.end.y, StatusCorner.PROGRESS_GAP) and tp_at.end.y <= progress_at.end.y
		and is_equal_approx(xp_at.size.y, StatusCorner.PROGRESS_HEIGHT) and is_equal_approx(tp_at.size.y, StatusCorner.PROGRESS_HEIGHT),
		"right-aligned bottom up: system strip, gain and purse, XP and TP bars, figures, modes: %s, %s, %s, %s on %s"
		% [system_at, settings_at, purse_at, right, screen])
	var console_at: Rect2 = console.get_global_rect()
	check(console_at.encloses(left) and left.end.x <= console.input.get_global_rect().position.x + 0.5,
		"the switches at the command row's left, inside the console, left of the input: %s in %s" % [left, console_at])
	check(not right.intersects(settings_at) and not right.intersects(hud.effects.get_global_rect()) and not settings_at.intersects(system_at)
		and hud.effects.get_global_rect().end.y <= right.position.y,
		"and the rows stand clear of one another, the effects over the figures: %s, %s, %s, %s" % [hud.effects.get_global_rect(), right, settings_at, system_at])
	var flush: bool = true
	for cell: Button in cells():
		if cell.visible:
			var rect: Rect2 = cell.get_global_rect()
			var row: Rect2 = left if modes.is_ancestor_of(cell) else (settings_at if mode_row.is_ancestor_of(cell) else right)
			flush = flush and absf(rect.end.y - row.end.y) < 0.01 and absf(rect.size.y - row.size.y) < 0.01
			flush = flush and absf(rect.size.x - cell.get_combined_minimum_size().x) < 0.01
	check(flush and is_equal_approx(right.size.y, Hud.STATUS_HEIGHT) and is_equal_approx(settings_at.size.y, Hud.STATUS_HEIGHT),
		"every cell its row's full height and no wider than it needs")
	check(not badges.alertness.visible and not badges.dot.visible and is_zero_approx(badges.mood.custom_minimum_size.x) and is_zero_approx(stats.effort.custom_minimum_size.x),
		"no unknown alertness or dot before the mood; the mood's and the effort's cells as wide as their words")
	for rect: Rect2 in [right, settings_at, system_at]:
		check(not rect.intersects(console.get_rect()) and rect.position.x >= console.get_rect().end.x and not rect.intersects(hud.bars.get_rect()),
			"the lower right's rows clear of the log and the bars: %s by %s and %s" % [rect, console.get_rect(), hud.bars.get_rect()])
	check(stats.mouse_filter == Control.MOUSE_FILTER_IGNORE and badges.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and modes.mouse_filter == Control.MOUSE_FILTER_IGNORE and hud.status_corner.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"neither group nor the strip takes the pointer: only the cells do")

	# -- Every cell before MUME has said anything --
	check(words() == "C | R | S | W | OB — | DB — | PB — | Arm — | " + settings("aggressive", "normal"),
		"before reports: the figures are dashes and the modes have display defaults: %s" % words())
	for letter: String in ["R", "C", "W", "S"]:
		check(colour(modes.buttons[letter]) == ModeLetters.colour(null, "") and (modes.buttons[letter] as Button).tooltip_text.is_empty(),
			"%s the faintest while unknown, with no tooltip" % ModeLetters.LETTERS[letter][2])
	var states: Array[Color] = [ModeLetters.colour(null, "on"), ModeLetters.colour(null, "off"), ModeLetters.colour(null, "partial"), ModeLetters.colour(null, "")]
	var apart: bool = is_equal_approx(ModeLetters.colour(null, "on").a, 1.0) and ModeLetters.colour(null, "off").a >= 0.6 and ModeLetters.colour(null, "").a < ModeLetters.colour(null, "off").a
	for i: int in range(states.size()):
		for j: int in range(i + 1, states.size()):
			apart = apart and not states[i].is_equal_approx(states[j])
	# On against off in hue as well as in strength: off is grey, on is not.
	apart = apart and ModeLetters.colour(null, "on").s > 0.25 and ModeLetters.colour(null, "off").s < 0.15 and absf(ModeLetters.colour(null, "on").h - ModeLetters.colour(null, "partial").h) > 0.08
	check(apart, "on, off, blocked and unknown are four colours: on at full strength with a hue of its own, off a grey that still reads")
	check(not (modes.buttons["H"] as Button).visible, "no Hidden while not hidden")
	check(stats.find_child("Wimpy", true, false) == null and not hud.frame.hp.marker_draggable,
		"no wimpy on the figures' row (2026-10-15: it is the hero's line), and no line to drag while MUME has not said it")
	check(is_equal_approx((stats.figure_cells["ob"] as Button).modulate.a, StatsBar.ALPHA_OLD) and colour(badges.mood) == HudStyle.ink(null, &"danger") and colour(stats.effort) == HudStyle.ink(null, &"mood_normal"),
		"the figures faint, aggressive red and normal casting green before reports (as designed; the user, 2026-11-12, FIX.453)")
	# A figure's cell makes room for a minus once one was seen for it, and keeps it for the session (FIX.455): seen
	# once here, so that the places below are the session's widest and no later value may move them.
	say("MMapper.Char.Stat", {"ob": -1, "db": -1, "pb": -1})
	await settle(3)
	hud.layout()
	await settle(2)
	var before: Array[Rect2] = places()
	print("widths at 1280: ", before.map(func(rect: Rect2) -> float: return rect.size.x), " left group ", left.size.x, " right group ", right.size.x,
		" lower right ", hud.effects.size.x)

	# -- Each state's words --
	say("Char.Vitals", {"ride": false, "climb": null, "swim": false, "sneak": null, "mood": "normal", "spell-effort": "normal", "alertness": "normal"})
	say("MMapper.Char.Stat", {"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 20, "gold": 4, "silver": 17, "copper": 3, "affects": [], "wounds": []})
	check(words() == "C | R | S | W | OB 60 | DB 42 | PB 55 | Arm 66% | " + settings("normal", "normal"),
		"everything off and normal: %s" % words())
	await settle(2)
	check(hud.status_corner.purse_money.font_px == HudStyle.TINY_SIZE and hud.status_corner.purse_money.words() == "4g 17s 3c",
		"small MoneyView in the lower-right updates from CharSheet purse coins: %s" % hud.status_corner.purse_money.words())
	check(hud.frame.hp.marker > 0.0, "the wimpy marks the hit-point bar: %f" % hud.frame.hp.marker)
	var flush_cell: Button = stats.figure_cells["armour"]
	var flush_value: Label = stats.figure_values["armour"]
	var settings_text_end: float = right_edge - HudStyle.STATUS_PAD
	var flush_font: Font = flush_value.get_theme_font("font")
	var flush_end: float = flush_value.get_global_rect().end.x
	check(flush_cell.text == "Arm" and flush_cell.alignment == HORIZONTAL_ALIGNMENT_LEFT and flush_value.visible and flush_value.text == "66%"
		and flush_value.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and absf(flush_end - settings_text_end) < 0.51
		and flush_cell.tooltip_text.begins_with("Armour absorption")
		and flush_font != null, "Arm's name at the left, its percentage right-aligned, ending at the right edge: %f, %f" % [flush_end, settings_text_end])
	var hues: Array[Color] = []
	for figure: String in StatsBar.FIGURES:
		var hue: Color = colour(stats.figure_cells[figure])
		check(hue == StatsBar.name_hue(null, figure) and hue.s < 0.45 and hue.v < 0.85 and not hues.has(hue),
			"%s's name in a muted hue of its own: %s" % [figure.to_upper(), hue])
		hues.append(hue)
	check(colour(modes.buttons["C"]) == ModeLetters.colour(null, "off") and colour(modes.buttons["W"]) == ModeLetters.colour(null, "off") and colour(modes.buttons["S"]) == ModeLetters.colour(null, "off")
		and colour(modes.buttons["R"]) == ModeLetters.colour(null, "") and not (modes.buttons["R"] as Button).disabled
		and modes.command_of("R") == "ride",
		"off is the plain grey, and Ride with no mount known the faintest, but a click still rides (FIX.865: MUME judges whether a mount is at hand)")
	check(colour(badges.mood) == HudStyle.ink(null, &"mood_normal") and colour(stats.effort) == HudStyle.ink(null, &"mood_normal")
		and is_equal_approx((stats.figure_cells["ob"] as Button).modulate.a, StatsBar.ALPHA_FRESH), "normal modes green, fresh figures drawn fully")
	say("Char.Vitals", {"ride": true, "mount-moves": "tired", "climb": "c", "swim": true, "sneak": "s", "mood": "aggressive",
		"spell-effort": "thorough", "alertness": "paranoid"})
	say("MMapper.Char.Stat", {"ob": 215, "db": -24, "pb": 108, "armour": 100, "affects": [], "wounds": []})
	check(words() == "C | R | S | W | OB 215 | DB -24 | PB 108 | Arm 100% | paranoid | " + settings("aggressive", "thorough"),
		"on, blocked and the longest values: %s" % words())
	check(colour(modes.buttons["R"]) == ModeLetters.colour(null, "on") and colour(modes.buttons["C"]) == ModeLetters.colour(null, "on") and colour(modes.buttons["W"]) == ModeLetters.colour(null, "on")
		and colour(modes.buttons["S"]) == ModeLetters.colour(null, "partial") and colour(badges.mood) == HudStyle.ink(null, &"danger")
		and badges.alertness.visible and colour(badges.alertness) == HudStyle.ink(null, &"danger") and colour(stats.effort) == HudStyle.ink(null, &"mood_cool"),
		"aggressive and paranoid red, thorough casting cool, switches show their states")
	var roomy: bool = true
	for figure: String in StatsBar.FIGURES:
		var cell: Button = stats.figure_cells[figure]
		var value: Label = stats.figure_values[figure]
		var font: Font = cell.get_theme_font("font")
		var size: int = cell.get_theme_font_size("font_size")
		var shown_name: String = StatsBar.figure_label(figure)
		var samples: PackedStringArray = PackedStringArray(["0%", "45%", "88%", "100%"]) if figure == "armour" else PackedStringArray(["200", "100", "888", "-24", "-888", "-999"])
		for number: String in samples:
			var wide: float = font.get_string_size("%s %s" % [shown_name, number], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			roomy = roomy and wide <= cell.size.x - 2.0 * HudStyle.STATUS_PAD + 0.01
		roomy = roomy and stats.compact and cell.text == shown_name and value.visible and value.text == stats.figure_value(figure)
		roomy = roomy and cell.alignment == HORIZONTAL_ALIGNMENT_LEFT and value.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT
		roomy = roomy and size == HudStyle.BODY_SIZE and value.get_theme_font_size("font_size") == HudStyle.BODY_SIZE
	check(roomy, "OB, DB, PB and Arm read at the body size with fixed reserves so nothing jumps")
	# A number that rose is tinted muted green, one that fell muted red, fading back to the text colour.
	var ob_tint: Color = (stats.figure_values["ob"] as Label).get_theme_color("font_color")
	var db_tint: Color = (stats.figure_values["db"] as Label).get_theme_color("font_color")
	check(ob_tint != HudStyle.ink(null, &"text") and ob_tint.g > ob_tint.r and db_tint != HudStyle.ink(null, &"text") and db_tint.r > db_tint.g
		and HudStyle.ink(null, StatsBar.RISE_TINT).s < 0.5 and HudStyle.ink(null, StatsBar.FALL_TINT).s < 0.55,
		"OB rose (60 to 215) tinted green, DB fell (42 to -24) tinted red: %s, %s" % [ob_tint, db_tint])
	await create_timer(StatsBar.TINT_SECONDS + 0.2).timeout
	await settle(2)
	check((stats.figure_values["ob"] as Label).get_theme_color("font_color") == HudStyle.ink(null, &"text")
		and (stats.figure_values["db"] as Label).get_theme_color("font_color") == HudStyle.ink(null, &"text"), "and the tints fade back to the text colour")
	check(KeyHints.hint_of(modes.buttons["R"]) == "ride · mount tired" and KeyHints.hint_of(modes.buttons["S"]) == "sneak",
		"the mount's moves are in Ride's hint: %s" % KeyHints.hint_of(modes.buttons["R"]))
	await settle(3)
	check(places() == before and absf(hud.status_corner.purse_money.get_global_rect().end.x - right_edge) < 0.01,
		"the longest values move no cell and widen none, the purse money still ends at the right edge: %s" % [places()])
	link.feed([["Char.StatusVars", {"level": 10, "next-level-xp": 500}],
		["Char.Vitals", {"xp": 1500, "tp": 120}],
		["MMapper.Char.Level", {"level": 10, "xp": 1500, "neededXp": 500, "tp": 120, "neededTp": 80}]])
	await settle(2)
	check(hud.status_corner.xp_bar.mouse_filter == Control.MOUSE_FILTER_STOP
		and hud.status_corner.tp_bar.mouse_filter == Control.MOUSE_FILTER_STOP
		and hud.status_corner.xp_bar.has_meta(HudStyle.GAME_INFO)
		and hud.status_corner.tp_bar.has_meta(HudStyle.GAME_INFO)
		and "1,500 xp" in hud.status_corner.xp_bar.tooltip_text
		and "500 xp to the next level" in hud.status_corner.xp_bar.tooltip_text
		and is_equal_approx(hud.status_corner.tp_bar.progress, 0.6)
		and "120 tp" in hud.status_corner.tp_bar.tooltip_text
		and "80 tp to the next level" in hud.status_corner.tp_bar.tooltip_text,
		"XP and TP bars reflect CharVitals progress and hover tooltips: xp=%s tp=%s (%.2f)" % [
			hud.status_corner.xp_bar.tooltip_text, hud.status_corner.tp_bar.tooltip_text, hud.status_corner.tp_bar.progress])
	check(not hud.status_corner.xp_gain.visible, "first vitals and matching level reply are a baseline")
	var before_gain: int = link.sent.size()
	say("Char.Vitals", {"xp": 1745})
	check(hud.status_corner.xp_gain.visible and hud.status_corner.xp_gain.text == "+245 xp" and link.sent.size() == before_gain,
		"the live reader feeds the gain row without sending a command")
	var good_ink: Color = HudStyle.ink(hud.status_corner, &"good")
	var xp_ink: Color = HudStyle.ink(hud.status_corner, &"xp")
	link.feed([["Char.StatusVars", {"level": 10, "next-level-xp": 2000}],
		["Char.Vitals", {"xp": 2100, "tp": 190}],
		["MMapper.Char.Level", {"level": 10, "xp": 2100, "neededXp": 0, "tp": 190, "neededTp": 10}]])
	await settle(2)
	check(hud.status_corner.xp_bar.visible and hud.status_corner.tp_bar.visible
		and is_equal_approx(hud.status_corner.xp_bar.progress, 1.0) and hud.status_corner.xp_bar.full
		and hud.status_corner.xp_bar.fill == good_ink and not hud.status_corner.xp_bar.lacking_tp
		and is_equal_approx(hud.status_corner.tp_bar.progress, 0.95) and not hud.status_corner.tp_bar.full
		and hud.status_corner.tp_bar.fill == hud.status_corner.tp_bar.base_fill,
		"full XP bar stays visible and green beside partial TP bar: xp=%s tp=%s" % [
			hud.status_corner.xp_bar.progress, hud.status_corner.tp_bar.progress])
	link.feed([["Char.Vitals", {"xp": 2100, "tp": 200}],
		["MMapper.Char.Level", {"level": 10, "xp": 2100, "neededXp": 400, "tp": 200, "neededTp": 0}]])
	await settle(2)
	check(hud.status_corner.xp_bar.visible and hud.status_corner.tp_bar.visible
		and is_equal_approx(hud.status_corner.xp_bar.progress, 0.6) and not hud.status_corner.xp_bar.full
		and hud.status_corner.xp_bar.fill == xp_ink
		and is_equal_approx(hud.status_corner.tp_bar.progress, 1.0) and hud.status_corner.tp_bar.full
		and hud.status_corner.tp_bar.fill == good_ink,
		"partial XP bar stays visible in XP colour beside full green TP bar: xp=%s tp=%s" % [
			hud.status_corner.xp_bar.progress, hud.status_corner.tp_bar.progress])
	link.feed([["MMapper.Char.Level", {"level": 10, "xp": 2500, "neededXp": 0, "tp": 200, "neededTp": 0}]])
	await settle(2)
	check(is_equal_approx(hud.status_corner.xp_bar.progress, 1.0) and hud.status_corner.xp_bar.full
		and hud.status_corner.xp_bar.fill == good_ink
		and is_equal_approx(hud.status_corner.tp_bar.progress, 1.0) and hud.status_corner.tp_bar.full
		and hud.status_corner.tp_bar.fill == good_ink,
		"both full bars show full and green")
	link.feed([["Char.StatusVars", {"level": 10, "next-level-xp": null}],
		["Char.Vitals", {"xp": 2500, "tp": 190}],
		["MMapper.Char.Level", {"level": 10, "xp": 2500, "neededXp": 0, "tp": 190, "neededTp": 10}]])
	await settle(2)
	check(is_equal_approx(hud.status_corner.xp_bar.progress, 1.0) and hud.status_corner.xp_bar.full
		and hud.status_corner.xp_bar.fill == good_ink
		and is_equal_approx(hud.status_corner.tp_bar.progress, 0.95) and not hud.status_corner.tp_bar.full
		and hud.status_corner.tp_bar.fill == hud.status_corner.tp_bar.base_fill,
		"null next-level-xp with neededXp 0 keeps both bars accurate")
	await drag_wimpy(hud)
	say("Char.Vitals", {"sneak": "S", "mood": "berserk", "hidden": true})
	await settle(3)
	var hidden: Button = modes.buttons["H"]
	check(colour(modes.buttons["S"]) == ModeLetters.colour(null, "on") and badges.mood.text == named(ModeBadges.MOOD_NAME, "berserk") and colour(badges.mood) == HudStyle.ink(null, &"danger"),
		"sneaking, and berserk in the danger colour")
	check(hidden.visible and hidden.text == "H" and colour(hidden) == ModeLetters.colour(null, "on") and hidden.disabled
		and hidden.get_index() == modes.get_child_count() - 1 and hidden.get_global_rect().position.x >= (modes.buttons["S"] as Button).get_global_rect().end.x,
		"Hidden shows while hidden, last in its group, with nothing to click: %s" % hidden.get_global_rect())
	check(places() == before, "and moves nothing before it")
	say("Char.Vitals", {"ridden": true, "ride": false})
	check((modes.buttons["R"] as Button).text == "R" and colour(modes.buttons["R"]) == ModeLetters.colour(null, "partial"), "ridden is Ride in the warm colour")
	say("Char.Vitals", {"ridden": false, "ride": true, "hidden": false, "mood": "wimpy", "spell-effort": "quick"})
	await settle(3)
	check(not hidden.visible and badges.mood.text == named(ModeBadges.MOOD_NAME, "wimpy") and colour(badges.mood) == HudStyle.ink(null, &"mood_cool")
		and stats.effort.text == named(StatsBar.EFFORT_NAME, "quick") and colour(stats.effort) == HudStyle.ink(null, &"danger") and places() == before, "Hidden goes again, wimpy is cool blue, and every cell is where it was")

	link.feed([ProtocolFrames.session_state({"quiet": 0})])
	var mark: int = link.sent.size()
	var ride: Button = modes.buttons["R"]
	await click(ride)
	check(sent_since(mark) == ["lead"] and modes.waiting("R") and ride.disabled and is_equal_approx(ride.modulate.a, HudStyle.HELD_ALPHA) and ride.text == "R" and colour(ride) == ModeLetters.colour(null, "on"),
		"Ride sends lead while riding, flips nothing, and waits faded: %s" % [sent_since(mark)])
	await click(ride)
	check(sent_since(mark) == ["lead"], "a click while it waits sends nothing")
	Answers.answer(modes)
	say("Char.Vitals", {"ride": false})
	check(app.hud.notice().text == "Ride off",
		"the answer says where the toggle went: %s" % app.hud.notice().text)
	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark) == ["ride"] and ride.text == "R" and colour(ride) == ModeLetters.colour(null, "off"), "down with a mount to take, it sends ride: %s" % [sent_since(mark)])
	Answers.answer(modes)
	say("Char.Vitals", {"ride": true})
	check(not modes.waiting("R") and app.hud.notice().text == "Ride on",
		"and the answer says it took the mount: %s" % app.hud.notice().text)
	var unsaid: String = app.hud.notice().text
	mark = link.sent.size()
	await click(ride)
	Answers.answer(modes, CommandLine.UNCLEAR)
	modes.refresh()
	check(not modes.waiting("R") and not ride.disabled and is_equal_approx(ride.modulate.a, 1.0)
		and app.hud.notice().text == unsaid, "with no clear answer the wait ends, and no state is claimed")
	mark = link.sent.size()
	for letter: String in ["C", "W", "S"]:
		await click(modes.buttons[letter])
	check(sent_since(mark) == ["climb", "swim", "sneak"] and modes.waiting("C") and modes.waiting("W") and modes.waiting("S"),
		"Climb, Swim and Sneak send their own commands: %s" % [sent_since(mark)])
	Answers.answer(modes)
	say("Char.Vitals", {"climb": null})
	check(app.hud.notice().text == "Climb off" and not modes.waiting("C"),
		"Climb's answer is said, as Swim's is: %s" % app.hud.notice().text)
	say("Char.Vitals", {"swim": false})
	check(app.hud.notice().text == "Swim off" and not modes.waiting("W"),
		"Swim's answer, the same way: %s" % app.hud.notice().text)
	say("Char.Vitals", {"sneak": "S"})
	check(app.hud.notice().text == "Sneak on" and colour(modes.buttons["S"]) == ModeLetters.colour(null, "on"),
		"Sneak's answer too: %s" % app.hud.notice().text)
	say("Char.Vitals", {"sneak": null, "climb": "C", "swim": true})
	check(colour(modes.buttons["C"]) == ModeLetters.colour(null, "on") and colour(modes.buttons["W"]) == ModeLetters.colour(null, "on")
		and colour(modes.buttons["S"]) == ModeLetters.colour(null, "off"), "and the next Char.Vitals shows where each went")
	mark = link.sent.size()
	await click(modes.buttons["S"])
	Answers.answer(modes)
	say("Char.Vitals", {"sneak": "s"})
	check(sent_since(mark) == ["sneak"] and app.hud.notice().text == "Sneak blocked"
		and colour(modes.buttons["S"]) == ModeLetters.colour(null, "partial"),
		"and the prompt's small s -- on, but not possible just now -- is said as blocked: %s" % app.hud.notice().text)

	# The three figures: one `stat`, and all three wait. A press on them is the stat peek too (FEAT.479), whose panel
	# stands over the corner for its least time: each click lets it go (peek_over()) before the next click aims at a figure.
	mark = link.sent.size()
	var ob: Button = stats.figure_cells["ob"]
	var db: Button = stats.figure_cells["db"]
	var pb: Button = stats.figure_cells["pb"]
	var arm: Button = stats.figure_cells["armour"]
	await click(db)
	check(app.hud.status_corner.stat.showing, "a press on the figures shows MUME's stat in the corner (the stat peek)")
	peek_over()
	var waiting: bool = stats.waiting(StatsBar.STAT)
	waiting = waiting and db.disabled and is_equal_approx(db.modulate.a, HudStyle.HELD_ALPHA) and not ob.disabled and not pb.disabled and not arm.disabled
	check(sent_since(mark) == ["stat"] and waiting and stats.figure_text("db") == "DB -24", "a click on DB sends stat, and DB alone is dimmed: %s" % [sent_since(mark)])
	await click(ob)
	peek_over()
	await click(pb)
	peek_over()
	await click(arm)
	peek_over()
	check(sent_since(mark) == ["stat"], "a click on any of them while they wait sends nothing")
	say("MMapper.Char.Score", {"reply": "score", "hp": 44, "maxhp": 100})
	check(stats.waiting(StatsBar.STAT), "pool counts do not answer stat")
	say("MMapper.Char.Score", {"ob": 60, "db": 42, "pb": 55})
	app.char_sheet.stated_at["score"]["ob"] = app.char_sheet.now() - 15.0
	app.char_sheet.stated_at["stat"]["ob"] = app.char_sheet.now() - 20.0
	say("MMapper.Char.Score", {"hp": 43})
	check(stats.figure_age("ob") >= 15.0, "a pool count leaves bonus ages untouched")
	check(stats.waiting(StatsBar.STAT), "a concurrent marked read does not acknowledge stat")
	Answers.answer(stats)
	say("MMapper.Char.Stat", {"ob": 61, "db": 43, "pb": 56, "armour": 45, "affects": [], "wounds": []})
	check(not stats.waiting(StatsBar.STAT) and not ob.disabled and stats.figure_text("ob") == "OB 61"
		and stats.figure_text("armour") == "Arm 45%" and is_equal_approx(ob.modulate.a, StatsBar.ALPHA_FRESH),
		"the answer to stat ends the wait: %s" % stats.figure_text("ob"))
	mark = link.sent.size()
	await click(arm)
	peek_over()
	check(sent_since(mark) == ["stat"] and arm.disabled, "Arm sends stat too")
	Answers.answer(stats, CommandLine.UNCLEAR)
	stats.refresh()
	check(not stats.waiting(StatsBar.STAT) and not arm.disabled and is_equal_approx(arm.modulate.a, StatsBar.ALPHA_FRESH), "and with no clear answer the wait ends")
	check(stats.badges.model != null and stats.badges.model == modes.model,
		"the figures ask the action model the mood and the switches ask")

	# In doubt: drawn old at once.
	var sheet: CharSheet = app.char_sheet
	sheet.mark_stale("", PackedStringArray(["ob", "db"]))
	stats.refresh()
	check(is_equal_approx(ob.modulate.a, StatsBar.ALPHA_OLD) and is_equal_approx(db.modulate.a, StatsBar.ALPHA_OLD) and is_equal_approx(pb.modulate.a, StatsBar.ALPHA_FRESH)
		and stats.figure_text("ob") == "OB 61", "a figure in doubt is drawn as the oldest at once, the others as they were")
	say("MMapper.Char.Stat", {"ob": 61, "db": 43, "pb": 56, "armour": 45, "affects": [], "wounds": []})
	check(is_equal_approx(ob.modulate.a, StatsBar.ALPHA_FRESH), "until a reply states it again")
	check(StatsBar.figure_alpha(10.0, true) == StatsBar.ALPHA_OLD and StatsBar.figure_alpha(StatsBar.FRESH + 1.0) == StatsBar.ALPHA_AGING
		and StatsBar.figure_alpha(StatsBar.STALE + 1.0) == StatsBar.ALPHA_OLD, "fainter after two minutes, faint after ten, as before")

	# Mood, Alert, Cast.
	# HUD v1 round 3 (the user: "Let it be clickable and selectable"): one click opens every value; a pick sends it.
	mark = link.sent.size()
	await click(badges.mood)
	check(badges.mood_menu.visible and sent_since(mark).is_empty(), "one click on the mood opens every mood, and sends nothing by itself")
	badges.mood_menu.hide()
	badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("aggressive"))
	check(sent_since(mark) == ["change mood aggressive"] and badges.waiting("mood") and badges.mood.disabled and badges.mood.text == named(ModeBadges.MOOD_NAME, "wimpy")
		and is_equal_approx(badges.mood.modulate.a, HudStyle.HELD_ALPHA), "picking aggressive sends it, and the mood waits: %s" % [sent_since(mark)])
	Answers.answer(app.hud)
	say("Char.Vitals", {"mood": "aggressive"})
	var pill := badges.mood.get_theme_stylebox("normal") as StyleBoxFlat
	var red: Color = HudStyle.ink(null, &"danger")
	check(colour(badges.mood) == red and pill != null and pill.bg_color.is_equal_approx(Color(red, ModeBadges.HIGHLIGHT_GROUND))
		and pill.border_color.is_equal_approx(Color(red, ModeBadges.HIGHLIGHT_EDGE)),
		"aggressive is highlighted: a red word on a faint red ground with a red edge, as designed (the user, 2026-11-12, FIX.453)")
	mark = link.sent.size()
	await click(stats.effort)
	check(stats.menu.visible and sent_since(mark).is_empty(), "one click on the spellcasting opens every effort")
	stats.menu.hide()
	stats.menu.id_pressed.emit(StatsBar.EFFORT_ID + CharModes.SPELL_EFFORTS.find("normal"))
	check(sent_since(mark) == ["change spellcasting normal"] and stats.waiting("spell-effort") and stats.effort.disabled and stats.effort.text == named(StatsBar.EFFORT_NAME, "quick")
		and is_equal_approx(stats.effort.modulate.a, HudStyle.HELD_ALPHA), "picking normal sends it, and the effort waits: %s" % [sent_since(mark)])
	Answers.answer(app.hud)
	say("Char.Vitals", {"spell-effort": "normal"})
	check(badges.alertness.visible and badges.alertness.text == "paranoid" and badges.dot.visible, "paranoid alertness stays visible until MUME changes it")
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "careful"})
	check(badges.alertness.visible and badges.alertness.text == "careful", "other alertness words appear as received")
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "normal"})
	check(not badges.alertness.visible and not badges.dot.visible, "normal alertness leaves no cell or separator")
	check(words() == "C | R | S | W | OB 61 | DB 43 | PB 56 | Arm 45% | " + settings("aggressive", "normal"),
		"and each follows MUME's answer: %s" % words())

	# The menus open upward, by two clicks or a right click, and send nothing by themselves.
	mark = link.sent.size()
	await settle(2)
	await click_at(badges.mood.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	var scale: float = root.get_final_transform().get_scale().y
	check(badges.mood_menu.visible and float(badges.mood_menu.position.y + badges.mood_menu.size.y) <= badges.mood.get_global_rect().position.y * scale + 1.0,
		"a right click on the mood opens every mood, over the line: %s" % Rect2(badges.mood_menu.position, badges.mood_menu.size))
	badges.mood_menu.hide()
	await click_at(stats.effort.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	# The effort is the settings' last cell (spec §6), at the right edge: the menu starts at the cell, or stands
	# against the screen's right edge where it is wider than the cell.
	var menu_end: float = float(stats.menu.position.x + stats.menu.size.x)
	check(stats.menu.visible and float(stats.menu.position.y + stats.menu.size.y) <= stats.effort.get_global_rect().position.y * scale + 1.0
		and (absf(float(stats.menu.position.x) - stats.effort.get_global_rect().position.x * scale) < 2.0
			or (float(stats.menu.position.x) <= stats.effort.get_global_rect().position.x * scale + 1.0 and menu_end <= screen.x * scale + 1.0)),
		"and one on the effort every effort, over its own cell: %s" % Rect2(stats.menu.position, stats.menu.size))
	stats.menu.hide()
	check(sent_since(mark).is_empty(), "neither sends anything: %s" % [sent_since(mark)])

	# Only the cells take a click: the dot between two of them, in either row, does nothing.
	mark = link.sent.size()
	var gap: float = (ob.get_global_rect().end.x + db.get_global_rect().position.x) * 0.5
	await click_at(Vector2(gap, right.get_center().y))
	var climb_cell: Rect2 = (modes.buttons["C"] as Button).get_global_rect()
	var ride_cell: Rect2 = (modes.buttons["R"] as Button).get_global_rect()
	check(climb_cell.size.x >= 18.0 and climb_cell.size.y >= 24.0 and is_equal_approx(climb_cell.end.x, ride_cell.position.x),
		"prompt letters are contiguous with no dead gap: %s vs %s" % [climb_cell, ride_cell])
	await create_timer(HudStyle.DOUBLE_CLICK_SECONDS + 0.15).timeout
	check(sent_since(mark).is_empty() and not stats.menu.visible and not badges.mood_menu.visible, "a click between figure cells sends nothing and opens no menu: %s" % [sent_since(mark)])
	# The last row of pixels still hits, and so does the first of the row.
	mark = link.sent.size()
	var swim: Button = modes.buttons["W"]
	await click_at(Vector2(swim.get_global_rect().get_center().x, left.end.y - 0.4))
	Answers.answer(app.hud)
	say("Char.Vitals", {"swim": false})
	await click_at(Vector2((modes.buttons["C"] as Button).get_global_rect().get_center().x, left.position.y + 0.4))
	Answers.answer(app.hud)
	say("Char.Vitals", {"climb": null})
	check(sent_since(mark) == ["swim", "climb"], "a click on a row's last line of pixels hits its cell, and so does one on its first: %s" % [sent_since(mark)])
	# Just over the switches' row, a click is not a switch.
	mark = link.sent.size()
	await click_at(Vector2(swim.get_global_rect().get_center().x, left.position.y - 2.0))
	check(sent_since(mark).is_empty(), "a click just over the row sends no switch: %s" % [sent_since(mark)])

	# -- No names (HUD v1 round 3; the user: "No need to write 'mood', 'alert', 'cast'") --
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "paranoid"})
	await settle(2)
	check_mode_spacing(badges, 2)
	for width: float in [1800.0, 1422.0, 1280.0, 1067.0, 1024.0, 800.0]:
		hud.layout(Vector2(width, 800.0))
		var rect: Rect2 = badges.get_rect()
		var purse: Rect2 = hud.status_corner.purse_money.get_rect()
		var figures: Rect2 = stats.get_rect()
		var gain: Rect2 = hud.status_corner.xp_gain.get_global_rect()
		check((not hud.variables.visible or hud.variables.get_global_rect().end.y + StatusCorner.GROUP_GAP <= rect.position.y)
			and rect.end.y + StatusCorner.ROW_GAP <= figures.position.y
			and hud.status_corner.tp_bar.get_global_rect().end.y + StatusCorner.ROW_GAP <= gain.position.y
			and gain.end.x + StatusCorner.GROUP_GAP <= purse.position.x and gain.end.y + StatusCorner.GROUP_GAP <= hud.system.position.y,
			"at %d wide variables, settings, figures, bars, gain and buttons stay spaced" % int(width))
		check(not badges.labelled and badges.mood.text == "aggressive" and stats.effort.text == "normal" and badges.alertness.visible
			and is_equal_approx(purse.end.x, hud.right_edge(Vector2(width, 800.0))) and is_equal_approx(rect.end.x, purse.end.x)
			and is_equal_approx(figures.end.x, hud.right_edge(Vector2(width, 800.0)))
			and rect.position.x >= console.get_rect().end.x and figures.position.x >= console.get_rect().end.x,
			"at %d wide the settings and purse money are right-aligned, clear of the log: %s, %s; %s, %s" % [int(width),
				badges.mood.text, stats.effort.text, rect, figures])
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "normal"})
	hud.layout()
	await settle(3)
	check_mode_spacing(badges, 1)
	check(not badges.labelled and places() == before, "back at 1280 every cell is where it was")

	# -- The hints: eight in one row, clear of one another --
	Answers.answer(app.hud)
	say("Char.Vitals", {"ride": true, "mount-moves": "tired"})
	hud.hints.hold_seconds = 0.0
	await settle(3)
	hud.hints.settle()
	var texts: PackedStringArray = hud.hints.texts()
	var stood: Array[Rect2] = hud.hints.rects()
	var drawn: Array[Button] = cells().filter(func(cell: Button) -> bool: return cell.visible and cell.modulate.a > 0.0)
	var wanted: PackedStringArray = []
	for cell: Button in drawn:
		wanted.append(KeyHints.hint_of(cell))
	var mine: Array[Rect2] = []
	for index: int in range(texts.size()):
		if texts[index] in wanted:
			mine.append(stood[index])
	var clear: bool = not drawn.is_empty()
	for hint: String in wanted:
		clear = clear and not hint.is_empty() and texts.count(hint) >= wanted.count(hint)
	var covered: PackedStringArray = []
	for rect: Rect2 in mine:
		for cell: Button in drawn:
			if rect.intersects(cell.get_global_rect().grow(-0.5)):
				covered.append("%s over %s" % [rect, cell.name])
	clear = clear and covered.is_empty()
	for i: int in range(stood.size()):
		clear = clear and stood[i].position.x >= 0.0 and stood[i].end.x <= screen.x and stood[i].end.y <= screen.y
		for j: int in range(i + 1, stood.size()):
			if stood[i].intersects(stood[j]):
				clear = false
				covered.append("%s over %s" % [texts[i], texts[j]])
	check(clear, "at 1280 every cell's hint stands inside the screen, clear of every other and of every cell: %s %s; covering: %s" % [texts, mine, covered])
	hud.hints.hold_seconds = KeyHints.DEFAULT_HOLD
	var keyed: PackedStringArray = []
	for cell: Button in cells():
		var said: RegEx = RegEx.create_from_string("(?i)click|twice|\\bF\\d+")
		# A tooltip only names (guide 7.2 b, e; 7.3): never what a click does, never the cell's own words again.
		if said.search(cell.text) != null or said.search(cell.tooltip_text) != null \
				or (not cell.text.is_empty() and cell.tooltip_text.strip_edges().to_lower() == cell.text.strip_edges().to_lower()):
			keyed.append(cell.text)
	check(keyed.is_empty(), "no cell says what a click does, and a tooltip only names its cell: %s" % [keyed])

	# -- The action model is asked before `stat` goes --
	await asked()
	hud.variables.target_value.text = VariablesLine.TARGET_LABEL + "very long orc chieftain name ".repeat(3)
	hud.variables.door_value.text = VariablesLine.DOOR_LABEL + VariablesLine.NONE
	hud.variables.visible = true
	hud.variables.target_value.visible = true
	hud.variables.door_value.visible = true
	var var_w: float = hud.variables.wanted_width(280.0)
	hud.variables.size = Vector2(var_w, HudStyle.HIT)
	await settle(2)
	check(hud.variables.door_value.size.x >= hud.variables.button_span(hud.variables.door_value, "door: " + VariablesLine.NONE) - 1.0 and hud.variables.size.x <= 280.0 + 0.5 and hud.variables.target_value.size.x > hud.variables.door_value.size.x,
		"long target leaves door placeholder readable: tgt=%.1f door=%.1f" % [
			hud.variables.target_value.size.x, hud.variables.door_value.size.x])
	hud.variables.refresh()

	check_alertness_switch(stats)

	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "rented", "echo": true}]])
	await settle(4)
	check(stats.visible and not modes.visible and console.get_rect() == dock,
		"leaving the game hides the switches, the figures stand as in the game, and the log stays where it stood")

	if failed:
		end_test(1)
		return
	print("PASS: the status rows: right-aligned in the lower right, bottom up, clear of the log and the bars, each cell's words and fixed width, Hidden last, every click's command and wait, the figures dim in doubt, the names wherever the line has room, the hints")
	end_test(0)

## A group by itself with a model whose one rule blocks `stat`: the first press is held and the second, within
## the model's second, is sent.
func asked() -> void:
	var alone := StatsBar.new()
	root.add_child(alone)
	var sent: Array[String] = []
	var clock: Array[float] = [100.0]
	var model := ActionModel.new()
	model.clock = func() -> float: return clock[0]
	model.report_path = test_path("status_line_reports.log")
	model.load_data({"rules": [{"id": "stat.test", "action": "stat", "kind": "state", "when": {}, "status": "blocked",
		"words": "Not now", "mume": [], "source": "the test's own", "verified": true}]})
	alone.bind(null, null, null, func(command: String) -> bool:
		sent.append(command)
		Answers.enrol(command)
		return true, SessionGate.playing_when(func() -> bool: return true))
	alone.badges.bind_actions(model)
	await settle(2)
	var cell: Button = alone.figure_cells["ob"]
	check(alone.figure_text("ob") == "OB —" and KeyHints.hint_of(cell) == "stat", "a figure never said is a dash, and its hint is the command")
	cell.pressed.emit()
	check(sent.is_empty() and not alone.waiting(StatsBar.STAT), "a block the rules have checked holds the first press of a figure")
	clock[0] += 0.4
	cell.pressed.emit()
	check(sent == ["stat"] and alone.waiting(StatsBar.STAT) and cell.disabled, "and the same press again within a second is sent: %s" % [sent])
	alone.queue_free()
	await settle(2)

func check_alertness_switch(stats: StatsBar) -> void:
	var clock := SessionClock.frozen_at(100.0)
	var sheet_clock: Callable = stats.sheet.clock
	var modes_clock: Callable = stats.modes.clock
	stats.sheet.clock = clock.seconds
	stats.modes.clock = clock.seconds
	var badge: Button = stats.badges.alertness
	say("Char.Name", {"name": "Beren"})
	say("MMapper.Char.Stat", {"alert": "paranoid"})
	check(badge.visible and badge.text == "paranoid", "stat can supply alertness")
	say("Char.Name", {"name": "Luthien"})
	check(not badge.visible and not stats.badges.dot.visible, "stat alertness does not survive a character switch")
	say("MMapper.Char.Score", {"reply": "info", "alertness": "careful"})
	check(badge.visible and badge.text == "careful", "info alone can supply alertness")
	clock.advance(1.0)
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "paranoid"})
	check(badge.visible and badge.text == "paranoid", "newer vitals replace info")
	clock.advance(1.0)
	say("MMapper.Char.Score", {"reply": "info", "alertness": "normal"})
	check(not badge.visible and not stats.badges.dot.visible, "newer info clears stale paranoid vitals")
	clock.advance(1.0)
	Answers.answer(app.hud)
	say("Char.Vitals", {"alertness": "paranoid"})
	say("Char.StatusVars", {"name": "Beren"})
	check(not badge.visible and not stats.badges.dot.visible, "old vitals and info never return for another character")
	stats.sheet.clock = sheet_clock
	stats.modes.clock = modes_clock

func check_mode_spacing(badges: ModeBadges, expected_dots: int) -> void:
	var visible_cells: Array[Control] = []
	for child: Node in badges.get_children():
		var cell := child as Control
		if cell != null and cell.visible:
			visible_cells.append(cell)
	check(visible_cells.size() == expected_dots * 2 + 1, "one separator between each visible pair of combat settings")
	for index: int in range(1, visible_cells.size() - 1, 2):
		var dot: Control = visible_cells[index]
		var left_gap: float = dot.position.x - visible_cells[index - 1].get_rect().end.x
		var right_gap: float = visible_cells[index + 1].position.x - dot.get_rect().end.x
		check(dot is Label and left_gap >= HudStyle.GAP_ROW and right_gap >= HudStyle.GAP_ROW,
			"combat setting separator has space on both sides: %.1f and %.1f" % [left_gap, right_gap])
