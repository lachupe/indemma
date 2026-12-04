extends PanelContainer

# The character sheet's window (TODO 10.4; FEAT.503): what MUME's `stat`, `score` and `info` say of the character,
# with the live figures GMCP keeps current. Each part's freshness is a dot (CharSheet.dot()): fresh while its figures
# are at most two minutes old, aging up to ten, stale after that or once something has likely changed them (a piece of
# gear worn or removed, a new mood: CharSheet.mark_stale()), never while MUME has never said them. A figure MUME never
# stated is "—".
#
# Laid out as the user asked (FEAT.503, 2026-12-04: "The stats are important. Current stats. No need to make a table of
# all the additionals. and no need to add 3 buttons. May be add something like a un-collapsing below stats to show all
# the rest at once." ... "Stats shoud be shown in the same format as mume provides. Old players are very used. Just
# make it stand out a bit, make it a bit bigger." ... "keep the focus you had - above the char, name age." ... "Players
# often check the info for: tps, citiyenshitps, weight!" ... "alignment is very important"):
#   - the head: the portrait, the name, "Level 30 Ranger · Man (Eriadoran)", the title and the age; hit points, mana
#     and moves as Meters with their figures and state word, the position; the purse in the corner (MoneyView);
#   - the stats, larger and in the terminal's fixed-width face, as MUME prints them (stat_lines()): `Str:19 Int:18 ...`
#     (info), `OB: 93%, DB: 53%, PB: 93%, Armour: 77%. Wimpy: 315. Mood: wimpy.` and `Needed: 813,903 xp, 0 tp. Gold:
#     262. Alert: normal.` (stat), the alignment's sentence under them in the title's ink; beside them what players
#     check most, at a glance: travel points, where the character is welcome (citizenships), what it carries (MUME's
#     pounds and its word for the load) and the practice sessions left, which one click asks MUME for quietly
#     (`prac` through KnownSkills.request(), the one sender of it);
#   - one fold-out under them ("More") holds the rest at once: progress, effects and wounds, the person, languages and
#     skills.
# Only a part that is not fresh shows its dot, before its heading or its key, and one line beside Refresh names the
# parts out of date; a fresh sheet says nothing of freshness (guide 10.5). A press that asks MUME shows pending until
# the reply comes (guide 6.1). The window itself only draws: Refresh, Practice and Change language ask the feature
# (character_sheet.gd) to send their command. Nothing here takes the keyboard (HudStyle.keep_keys_away), and the
# pointer only matters to the buttons.
#
# part_text() keeps each part's figures as text lines, the record the tests read.

signal closed
## A button asked for `text` to be sent to MUME.
signal command_requested(text: String)

const NONE: String = "—"
## The figures each part's dot is taken from (CharSheet.age_of()); the live parts and the practice have none.
const DOT_KEYS: Dictionary = {
	"stats": ["ob", "db", "pb", "armour", "wimpy", "abilities"],
	"alignment": ["alignment"],
	"travel": ["tp", "neededTp"],
	"welcome": ["welcome"],
	"burden": ["pounds", "word"],
	"progress": ["xp", "neededXp", "renown"],
	"purse": ["gold", "silver", "copper"],
	"person": ["sex", "race", "age", "height", "weight", "perception"],
	"skills": ["language", "languages", "swim", "climb"],
	"effects": ["affects", "effects", "condition"],
	"wounds": ["wounds"],
}
## MUME's abilities in the order its sheet prints them, with its own names (`Str:19 Int:18 ...`).
const ABILITIES: PackedStringArray = ["str", "int", "wis", "dex", "con", "wil", "per"]
## The Refresh button's command: the whole Info sheet.
const REFRESH: String = "info"
## The practice row's command: MUME's table of skills, which says the sessions left (KnownSkills.REQUEST).
const PRACTICE: String = KnownSkills.REQUEST
## The least width of one of the two columns; narrower than two of them, the sheet folds into one column.
const COLUMN_LEAST: float = 300.0
## The portrait's side in the lead block (the unit frame's picture, smaller).
const PORTRAIT_SIDE: float = 64.0
## The stats' type: a step over the sheet's reading text, in the terminal's face (the user: "a bit bigger").
const STATS_SIZE: int = HudStyle.TITLE_SIZE
## The pools' Meter tokens and their names.
const POOLS: Dictionary = {"hp": ["Hit points", &"hp"], "mana": ["Mana", &"mana"], "mp": ["Moves", &"moves"]}
## The keys of the glance beside the stats, in their order.
const GLANCE: PackedStringArray = ["Travel points", "Welcome in", "Carried", "Practice"]
const PortraitScript = preload("res://src/runtime/hud/avatar_portrait.gd")

## A freshness dot in the palette's three steps (FIX.453; decided by Fable, 2026-11-12, user asleep): fresh a filled
## `good` dot, aging a `partial` ring half filled, stale a filled `danger` dot, never a hollow `text_dim` ring. The
## shape tells them apart as well as the colour.
class Dot extends Control:
	const TOKENS: Dictionary[String, StringName] = {"fresh": &"good", "aging": &"partial", "stale": &"danger"}
	var state: String = "never"

	func _init() -> void:
		custom_minimum_size = Vector2(10, 10)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func set_state(to: String) -> void:
		if to != state:
			state = to
			queue_redraw()

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		if not TOKENS.has(state):
			draw_arc(centre, 3.5, 0.0, TAU, 20, HudStyle.ink(self, &"text_dim"), 1.2, true)
			return
		var colour: Color = HudStyle.ink(self, TOKENS[state])
		if state == "aging":
			# The ring, its lower half filled.
			draw_arc(centre, 3.5, 0.0, TAU, 20, colour, 1.2, true)
			var half: PackedVector2Array = []
			for step: int in range(11):
				half.append(centre + Vector2.from_angle(PI - PI * step / 10.0) * 4.0)
			draw_colored_polygon(half, colour)
			return
		draw_circle(centre, 4.0, colour, true, -1.0, true)

var refresh_button := Button.new()
## The page's head actions, which the sheet takes into its head (SheetHost.add_page(); FEAT.234): the freshness line,
## then Refresh.
var head_actions := HBoxContainer.new()
var status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The lead: the character's name (FEAT.434), then its level, class and race, then its title, then its age.
var lead := HudStyle.text(NONE, HudStyle.TITLE_SIZE, &"title")
var lead_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var title_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var age_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var portrait: Control = PortraitScript.new()
## The parts out of date, named beside Refresh; empty, and hidden, while none is (guide 10.5).
var freshness_line := HudStyle.text("", HudStyle.TINY_SIZE, &"warning")
## Part id -> its title, for the freshness line.
var headings: Dictionary = {}
## Part id -> its Dot.
var dots: Dictionary = {}
## Part id -> the control that shows its figures (the lead's identity, the pools' meters, a grid of rows).
var bodies: Dictionary = {}
## Part id -> {key: its value Label} of its key/value rows.
var values: Dictionary = {}
## The pools' and the progress' Meters, by pool ("hp", "mana", "mp", "xp").
var meters: Dictionary = {}
## The purse's three coin counts as MUME states them (src/runtime/hud/money_view.gd).
var purse_money := MoneyView.new()
## Part id -> the text of its figures, for the tests.
var texts: Dictionary = {}
## Command -> its Buttons.
var buttons: Dictionary = {}
## The stats as MUME prints them, one Label a line (stat_lines()), and the alignment's sentence under them.
var stat_labels: Array[Label] = []
var alignment_label := HudStyle.text(NONE, HudStyle.BODY_SIZE, &"title")
## The practice row's value: the sessions left, and the one click that asks MUME for them.
var practice_button := Button.new()
## The stats beside the glance, side by side or folded into one (fit_width()).
var columns := BoxContainer.new()
## The one fold-out (the user: "something like a un-collapsing below stats to show all the rest at once"): its toggle,
## and the parts it holds, in two columns of their own that fold like the others.
var more_button := Button.new()
var more := VBoxContainer.new()
var more_columns := BoxContainer.new()
## What the portrait was last given, so that it is not looked up again every second.
var _portrait_key: String = "?"

func _init() -> void:
	name = "CharacterSheetWindow"
	visible = false
	# A page of the sheet (SheetHost): the sheet's ground, tabs and "×" frame it; no ground, title or Close of its own
	# (FEAT.234, decided by Fable 2026-11-12).
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(page)
	head_actions.alignment = BoxContainer.ALIGNMENT_END
	head_actions.add_theme_constant_override("separation", HudStyle.GAP)
	page.add_child(head_actions)
	freshness_line.name = "Freshness"
	freshness_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Trimmed to the room the head has, the whole line its tooltip: a long list of parts out of date never widens the sheet.
	freshness_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	freshness_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	freshness_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	freshness_line.mouse_filter = Control.MOUSE_FILTER_STOP
	freshness_line.visible = false
	head_actions.add_child(freshness_line)
	# One quiet `info` asks for the whole sheet; the window asks once by itself as it opens.
	refresh_button.name = "RefreshButton"
	add_button(head_actions, refresh_button, "Refresh", REFRESH)
	# Everything under the head scrolls where the sheet's region is shorter than it (guide 8.3).
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	var body: ScrollContainer = HudStyle.scroll_body(column)
	# The sheet's width is its size class's (fit_width()), never its data's (the 2026-12-03 verdict: 930 empty, 1190
	# filled, and the purse cut by the scroll bar): the body does not pass its content's width up, and the content is
	# laid out in the width there is, the long values wrapping.
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(body)
	column.add_child(build_lead())
	columns.name = "Columns"
	columns.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	column.add_child(columns)
	build_stats(add_column(columns, 3.0))
	build_glance(add_column(columns, 2.0))
	column.add_child(build_more())
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(COLUMN_LEAST, 0)
	status.visible = false
	column.add_child(status)

## The lead block (guide 10.7): the portrait; the name, level and class, title and age; the pools as Meters and the
## position; the purse in the corner.
func build_lead() -> Control:
	var block := HBoxContainer.new()
	block.name = "LeadBlock"
	block.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	portrait.custom_minimum_size = Vector2(PORTRAIT_SIDE, PORTRAIT_SIDE)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	block.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.name = "Who"
	identity.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	identity.custom_minimum_size.x = 180.0
	var name_line := HBoxContainer.new()
	name_line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_dot(name_line, "who", "Who")
	lead.name = "Lead"
	HudStyle.embolden(lead)
	name_line.add_child(lead)
	identity.add_child(name_line)
	age_line.name = "Age"
	for line: Label in [lead_line, title_line, age_line]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		identity.add_child(line)
	block.add_child(identity)
	bodies["who"] = identity
	var pools := GridContainer.new()
	pools.name = "Pools"
	pools.columns = 2
	pools.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	pools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	pools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pools.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for pool: String in POOLS:
		var key := HudStyle.text(str(POOLS[pool][0]), HudStyle.SMALL_SIZE, &"text_dim")
		pools.add_child(key)
		var meter := Meter.new(POOLS[pool][1])
		meter.name = "Meter%s" % pool.capitalize()
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.bar.custom_minimum_size.x = 96.0
		pools.add_child(meter)
		meters[pool] = meter
	pools.add_child(HudStyle.text("Position", HudStyle.SMALL_SIZE, &"text_dim"))
	var position_word := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
	pools.add_child(position_word)
	values["pools"] = {"Position": position_word}
	block.add_child(pools)
	bodies["pools"] = pools
	headings["pools"] = "Vitals"
	dots["pools"] = Dot.new()
	add_dot_beside(pools.get_child(0) as Control, "pools")
	var purse := HBoxContainer.new()
	purse.name = "Purse"
	purse.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	purse.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_dot(purse, "purse", "Purse")
	purse.add_child(purse_money)
	block.add_child(purse)
	bodies["purse"] = purse
	return block

## A column of `box`, `ratio` its share of the width beside the other.
func add_column(box: BoxContainer, ratio: float = 1.0) -> VBoxContainer:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", HudStyle.GAP)
	side.custom_minimum_size.x = COLUMN_LEAST
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = ratio
	box.add_child(side)
	return side

## The stats as MUME prints them (stat_lines()), each line a Label in the terminal's face at STATS_SIZE, wrapping where
## the column is narrower than MUME's line; the alignment's sentence under them, bold in the title's ink.
func build_stats(side: VBoxContainer) -> void:
	add_section(side, "stats", "Stats")
	var lines := VBoxContainer.new()
	lines.name = "StatLines"
	lines.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	for index: int in range(3):
		var line := HudStyle.text(NONE, STATS_SIZE, &"text")
		line.name = "StatLine%d" % index
		line.add_theme_font_override("font", HudStyle.monospace())
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = COLUMN_LEAST - 20.0
		lines.add_child(line)
		stat_labels.append(line)
	side.add_child(lines)
	bodies["stats"] = lines
	var alignment_line := HBoxContainer.new()
	alignment_line.name = "AlignmentLine"
	alignment_line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_dot(alignment_line, "alignment", "Alignment")
	alignment_label.name = "Alignment"
	alignment_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alignment_label.custom_minimum_size.x = COLUMN_LEAST - 20.0
	alignment_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alignment_label.tooltip_text = "Alignment, in MUME's words"
	alignment_label.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.embolden(alignment_label)
	alignment_line.add_child(alignment_label)
	side.add_child(alignment_line)
	bodies["alignment"] = alignment_label

## What players check most, beside the stats: travel points, citizenships, the load, the practice sessions; each row a
## part of its own (its dot in the gutter). The practice row's value is the button that asks MUME (one click).
func build_glance(side: VBoxContainer) -> void:
	add_section(side, "", "At a glance")
	var grid := add_rows(side, "glance", GLANCE)
	grid.name = "GlanceRows"
	var parts: Dictionary = {"Travel points": "travel", "Welcome in": "welcome", "Carried": "burden",
		"Practice": "practice"}
	for row: int in range(GLANCE.size()):
		var key := grid.get_child(row * 2) as Control
		var id: String = parts[GLANCE[row]]
		dots[id] = Dot.new()
		headings[id] = GLANCE[row]
		add_dot_beside(key, id)
		bodies[id] = grid.get_child(row * 2 + 1)
	# The practice row: its value is the one click that asks for it, in place of the label.
	var shown: Label = (values["glance"] as Dictionary)["Practice"]
	var at: int = shown.get_index()
	grid.remove_child(shown)
	shown.free()
	var holder := HBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	practice_button.name = "PracticeButton"
	practice_button.tooltip_text = "Asks MUME `prac` quietly: the practice sessions left"
	practice_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_button(holder, practice_button, "Ask MUME", PRACTICE)
	grid.add_child(holder)
	grid.move_child(holder, at)
	(values["glance"] as Dictionary).erase("Practice")
	bodies["practice"] = holder

## The one fold-out under the stats: its toggle across the page, and under it, hidden until pressed, the rest of the
## sheet in two columns: progress, effects and wounds left; the person, languages and skills right.
func build_more() -> Control:
	var box := VBoxContainer.new()
	box.name = "MoreBlock"
	box.add_theme_constant_override("separation", HudStyle.GAP)
	box.add_child(HudStyle.rule())
	more_button.name = "MoreButton"
	more_button.toggle_mode = true
	more_button.flat = true
	more_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	more_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	more_button.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(more_button)
	HudStyle.tint(more_button, &"accent")
	more_button.toggled.connect(show_more)
	box.add_child(more_button)
	more.name = "More"
	more.add_theme_constant_override("separation", HudStyle.GAP)
	more_columns.name = "MoreColumns"
	more_columns.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	more.add_child(more_columns)
	box.add_child(more)
	var left := add_column(more_columns)
	var right := add_column(more_columns)
	build_progress(left)
	add_section(left, "effects", "Effects and wounds")
	add_rows(left, "effects", ["Affected by", "Condition"])
	var wounds := add_rows(left, "wounds", ["Wounds"])
	dots["wounds"] = Dot.new()
	headings["wounds"] = "Wounds"
	add_dot_beside(wounds.get_child(0) as Control, "wounds")
	add_section(right, "person", "Person")
	add_rows(right, "person", ["Sex", "Age", "Height", "Weight", "Vision", "Hearing", "Smell", "Alertness"])
	add_section(right, "skills", "Languages and skills", [["Change language", "change language"]])
	add_rows(right, "skills", ["Speaking", "Languages", "Swim", "Climb", "Sneak"])
	show_more(false)
	return box

## Opens or closes the fold-out.
func show_more(open: bool) -> void:
	more.visible = open
	if more_button.button_pressed != open:
		more_button.set_pressed_no_signal(open)
	more_button.text = ("▾ Less" if open else "▸ More: progress, effects and wounds, person, languages and skills")

## A part's heading (guide 2.4, 4.4): its dot where it is not fresh, the title TINY in capitals, the part's buttons
## ([label, command] pairs) at the right end, a rule under it.
func add_section(side: VBoxContainer, id: String, heading: String, commands: Array = []) -> void:
	var line := HBoxContainer.new()
	line.name = (id if not id.is_empty() else heading.replace(" ", "")).capitalize().replace(" ", "") + "Heading"
	line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	if not id.is_empty():
		add_dot(line, id, heading)
	var caption := HudStyle.text(heading.to_upper(), HudStyle.TINY_SIZE, &"text_dim")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(caption)
	for pair: Array in commands:
		add_button(line, Button.new(), str(pair[0]), str(pair[1]))
	side.add_child(line)
	side.add_child(HudStyle.rule())

## A part's dot, at the start of `line`.
func add_dot(line: Container, id: String, heading: String) -> void:
	var dot := Dot.new()
	line.add_child(dot)
	dots[id] = dot
	headings[id] = heading

## A part's dot in the gutter left of `key` (a key of a row), for a part that is one row of another's grid.
func add_dot_beside(key: Control, id: String) -> void:
	var dot: Dot = dots[id]
	dot.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	dot.offset_left = -12.0
	dot.offset_right = -2.0
	dot.offset_top = -5.0
	dot.offset_bottom = 5.0
	key.add_child(dot)

## Key/value rows (HudStyle.fact_rows()) for `keys`, each value a dash until show_sheet(); the values are kept by
## key under `id` and wrap where they are long.
func add_rows(side: VBoxContainer, id: String, keys: Array) -> GridContainer:
	var pairs: Array = []
	for key: Variant in keys:
		pairs.append([str(key), NONE])
	var grid: GridContainer = HudStyle.fact_rows(pairs)
	grid.name = id.capitalize() + "Rows"
	var held: Dictionary = values.get(id, {})
	for row: int in range(keys.size()):
		var value := grid.get_child(row * 2 + 1) as Label
		value.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size.x = 120.0
		held[str(keys[row])] = value
	values[id] = held
	side.add_child(grid)
	if not bodies.has(id):
		bodies[id] = grid
	return grid

## Progress: experience to the next level as a Meter (`xp`), then the level, renown, time played and the acts of war.
func build_progress(side: VBoxContainer) -> void:
	add_section(side, "progress", "Progress")
	var grid := GridContainer.new()
	grid.name = "ProgressMeters"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	grid.add_child(HudStyle.text("Experience", HudStyle.SMALL_SIZE, &"text_dim"))
	var meter := Meter.new(&"xp")
	meter.name = "MeterXp"
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(meter)
	meters["xp"] = meter
	side.add_child(grid)
	bodies["progress"] = grid
	add_rows(side, "progress", ["Renown", "Played", "Session"])

func add_button(line: HBoxContainer, button: Button, label: String, command: String) -> void:
	if button.name.is_empty() or button.name.begins_with("@"):
		button.name = label.replace(" ", "") + "Button"
	button.text = label
	button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(button)
	button.pressed.connect(func() -> void: command_requested.emit(command))
	line.add_child(button)
	if not buttons.has(command):
		buttons[command] = []
	(buttons[command] as Array).append(button)

## The width the sheet gives its pages (SheetHost.fit_width()): the Workspace class's width for it (WindowPlace), never
## wider than the room there is; under two columns' least width the columns fold into one (guide 8.5's fold).
func fit_width(width: float) -> void:
	var wide: float = minf(WindowPlace.class_width(&"workspace", Vector2(width, 0.0)), width)
	custom_minimum_size.x = wide
	var folded: bool = wide < 2.0 * COLUMN_LEAST + HudStyle.GAP_COLUMN
	columns.vertical = folded
	more_columns.vertical = folded

## Marks the buttons that sent `command` as waiting for MUME (guide 6.1), until answered() or HudStyle.PENDING_SECONDS.
func waiting(command: String) -> void:
	for button: Button in buttons.get(command, []):
		HudStyle.pending(button, true)

## A reply came: no button waits any longer.
func answered() -> void:
	for found: Array in buttons.values():
		for button: Button in found:
			HudStyle.pending(button, false)

## The first button that sends `command`, for the tests.
func button_for(command: String) -> Button:
	var found: Array = buttons.get(command, [])
	return found[0] if not found.is_empty() else null

func say(text: String, colour: Color = HudStyle.DIM) -> void:
	status.text = text
	status.visible = not text.is_empty()
	status.add_theme_color_override("font_color", colour)

## Fills every part from what is known: `sheet` (MMapper.Char.Stat/.Score/.Burden/.Level), the live `vitals`
## (Char.Vitals, Char.StatusVars, CharVitals' reading of MMapper.Char.Level), the `profile` (the class), the `modes`
## (sneak, climb, alertness) and `skills` (the practice sessions left). Any may be null, which leaves its figures unknown.
func show_sheet(sheet: CharSheet, vitals: CharVitals, profile: Dictionary, modes: CharModes = null,
		skills: KnownSkills = null) -> void:
	var said := func(key: String) -> Variant: return sheet.value(key) if sheet != null else null
	var status_vars: Dictionary = vitals.status if vitals != null else {}
	var pools: Dictionary = vitals.vitals if vitals != null else {}

	# Who: live, and the class from the profile, as MUME never states it.
	var who_name: String = str(status_vars.get("name", vitals.character if vitals != null else ""))
	var level: int = vitals.level() if vitals != null else -1
	if level < 0 and said.call("level") != null:
		level = int(said.call("level"))
	var race: String = str(status_vars.get("race", ""))
	var subrace: String = str(status_vars.get("subrace", ""))
	var klass: String = str(profile.get("class", ""))
	var about: Dictionary = sheet.who() if sheet != null else {}
	var age: String = CharSheet.age_words(about.get("age"))
	var who: PackedStringArray = [
		text(who_name),
		"Race %s%s · Level %s" % [text(race), (" (%s)" % subrace) if not subrace.is_empty() else "",
			str(level) if level >= 0 else NONE],
		"Class %s (profile)" % text(klass),
		"Age %s" % text(age),
	]
	# The title the Info sheet ranks the character by.
	who.append("Title %s" % text(about.get("title")))
	set_part("who", who, "fresh" if not status_vars.is_empty() or not who_name.is_empty() else "never")
	lead.text = who_name if not who_name.is_empty() else NONE
	lead_line.text = lead_words(level, klass, race, subrace)
	lead_line.visible = not lead_line.text.is_empty()
	title_line.text = str(about.get("title", "")) if about.get("title") != null else ""
	title_line.visible = not title_line.text.is_empty()
	age_line.text = ("%s old" % age) if not age.is_empty() else ""
	age_line.visible = not age_line.text.is_empty()
	show_portrait(profile, race)

	# Pools: live, as Meters.
	var pool_lines: PackedStringArray = []
	var any_pool: bool = false
	for pool: String in POOLS:
		var figures: String = vitals.figures(pool) if vitals != null else ""
		var word: String = vitals.word(pool) if vitals != null else ""
		any_pool = any_pool or not figures.is_empty() or not word.is_empty()
		pool_lines.append("%s %s%s" % [POOLS[pool][0], figures if not figures.is_empty() else NONE,
			(" · " + word) if not word.is_empty() else ""])
		var meter: Meter = meters[pool]
		if not figures.is_empty():
			meter.set_value(CharVitals.number(pools.get(pool), 0.0), CharVitals.number(pools.get("max" + pool), 0.0), word)
		else:
			# Only MUME's word, or nothing: the bar at the word's share where there is one, no figures.
			var share: float = vitals.fraction(pool) if vitals != null else -1.0
			meter.set_value(maxf(share, 0.0) * 100.0, 100.0, word)
			meter.figures.text = NONE
	var position: String = vitals.position() if vitals != null else ""
	pool_lines.append("Position %s" % text(position))
	put("pools", "Position", text(position))
	set_part("pools", pool_lines, "fresh" if any_pool else "never")

	# The stats, as MUME prints them; mood and alertness live where GMCP says them.
	var mood: String = vitals.mood() if vitals != null else ""
	var alert: String = vitals.alertness() if vitals != null else ""
	var mood_word: Variant = mood if not mood.is_empty() else said.call("mood")
	var alert_word: Variant = alert if not alert.is_empty() else said.call("alert")
	var xp_needed: float = vitals.xp_to_level() if vitals != null else -1.0
	var tp_needed: float = vitals.tp_to_level() if vitals != null else -1.0
	var xp_to: Variant = live_or(xp_needed, said.call("neededXp"))
	var tp_to: Variant = live_or(tp_needed, said.call("neededTp"))
	var stats: Dictionary = {}
	for key: String in ["abilities", "ob", "db", "pb", "armour", "wimpy", "gold", "condition"]:
		stats[key] = said.call(key)
	stats["mood"] = mood_word
	stats["alert"] = alert_word
	stats["neededXp"] = xp_to
	stats["neededTp"] = tp_to
	stats["highest"] = said.call("ob") != null and xp_to == null and tp_to == null
	var lines: PackedStringArray = stat_lines(stats)
	for index: int in range(stat_labels.size()):
		stat_labels[index].text = lines[index]
	set_part("stats", lines, dot_of(sheet, "stats"))
	var alignment: String = text(sheet.alignment() if sheet != null else "")
	alignment_label.text = alignment
	HudStyle.tint(alignment_label, &"text_dim" if alignment == NONE else &"title")
	set_part("alignment", [alignment], dot_of(sheet, "alignment"))

	# At a glance: travel points, citizenships, the load, the practice sessions.
	var tp: float = vitals.travel_points() if vitals != null else -1.0
	var tp_now: Variant = live_or(tp, said.call("tp"))
	var travel: String = number(tp_now)
	if tp_to is float or tp_to is int:
		travel += " · %s to level" % number(tp_to)
	put("glance", "Travel points", travel)
	set_part("travel", ["Travel points %s" % travel], dot_of(sheet, "travel"))
	var welcome: PackedStringArray = sheet.welcome() if sheet != null else PackedStringArray()
	var welcome_words: String = ", ".join(welcome) if not welcome.is_empty() else NONE
	put("glance", "Welcome in", welcome_words)
	set_part("welcome", ["Welcome in %s" % welcome_words], dot_of(sheet, "welcome"))
	var pounds: Variant = said.call("pounds")
	var comment: Variant = said.call("word")
	var burden: String = "%s%s" % ["%s lb" % number(pounds) if pounds != null else NONE,
		(" · " + str(comment)) if comment != null and not str(comment).is_empty() else ""]
	put("glance", "Carried", burden)
	set_part("burden", [burden], dot_of(sheet, "burden"))
	var left: int = skills.sessions_left if skills != null else -1
	var practice: String = practice_words(left)
	practice_button.text = practice if left >= 0 else "Ask MUME"
	set_part("practice", ["Practice %s" % practice], "fresh" if left >= 0 else "never")

	# Progress: live experience where GMCP gives it, the rest from MMapper.Char.Level and info.
	var xp: float = CharVitals.number(pools.get("xp"), -1.0)
	var renown: Variant = said.call("renown")
	var xp_now: Variant = live_or(xp, said.call("xp"))
	var renown_words: String = "%s%s" % [text(renown),
		(" (%s wp)" % number(said.call("wp"))) if said.call("wp") != null else ""]
	var gone: Dictionary = sheet.progress() if sheet != null else {}
	var progress: PackedStringArray = [
		"Level %s" % (str(level) if level >= 0 else NONE),
		"XP %s · %s to level" % [number(xp_now), number(xp_to)],
		"Renown %s" % renown_words,
		"Played %s · Session %s" % [text(gone.get("played")), text(gone.get("session"))],
	]
	show_progress("xp", xp_now, xp_to, vitals.xp_progress() if vitals != null else -1.0, level)
	put("progress", "Renown", renown_words)
	put("progress", "Played", text(gone.get("played")))
	put("progress", "Session", text(gone.get("session")))
	set_part("progress", progress, dot_of(sheet, "progress"))

	set_part("purse", ["Gold %s · Silver %s · Copper %s" % [number(said.call("gold")),
		number(said.call("silver")), number(said.call("copper"))]], dot_of(sheet, "purse"))
	purse_money.set_coins(said.call("gold"), said.call("silver"), said.call("copper"))

	# Effects and wounds: stat's affects and info's effects are one list (the newest), then the condition, the wounds.
	var affected: Variant = newest_of(sheet, ["affects", "effects"])
	put("effects", "Affected by", listed(affected))
	put("effects", "Condition", listed(said.call("condition")))
	set_part("effects", ["Affected by %s" % listed(affected), "Condition %s" % listed(said.call("condition"))],
		dot_of(sheet, "effects"))
	put("wounds", "Wounds", listed(said.call("wounds")))
	set_part("wounds", [listed(said.call("wounds"))], dot_of(sheet, "wounds"))

	# Person: the head of the Info sheet (FEAT.30) but what the stats and the glance show: sex and race, age, height
	# and the body's weight, the senses, the alertness and who said it.
	var sensed: Dictionary = sheet.senses(modes) if sheet != null else {}
	var senses: Dictionary = sensed.get("perception", {})
	var alert_from: String = str(sensed.get("alertness_from", ""))
	set_part("person", [
		"Sex %s · Race %s" % [text(about.get("sex")), text(about.get("race"))],
		"Age %s" % text(age),
		"Height %s · Weight %s" % [text(about.get("height")), text(about.get("weight"))],
		"Vision %s · Hearing %s · Smell %s" % [signed(senses.get("vision")), signed(senses.get("hearing")),
			signed(senses.get("smell"))],
		"Alertness %s%s" % [text(sensed.get("alertness")), (" (from %s)" % alert_from) if not alert_from.is_empty() else ""],
		"War %s" % text(gone.get("war")),
	], dot_of(sheet, "person"))
	put("person", "Sex", text(about.get("sex")))
	put("person", "Age", text(age))
	put("person", "Height", text(about.get("height")))
	put("person", "Weight", text(about.get("weight")))
	put("person", "Vision", signed(senses.get("vision")))
	put("person", "Hearing", signed(senses.get("hearing")))
	put("person", "Smell", signed(senses.get("smell")))
	put("person", "Alertness", text(sensed.get("alertness")))

	# Sneak from MUME's own GMCP Char.Vitals (CharModes): on, blocked (on, but not possible just now) or off.
	var sneak: String = modes.sneak_state() if modes != null else ""
	# Climb is plain on or off, from GMCP (the user, 2026-09-30: "mark it as just climb").
	var climb: String = modes.climb_state() if modes != null else ""
	# The languages as `change language` listed them (its button asks), the one spoken first marked; else info's
	# "You are speaking ...".
	var known: Array[Dictionary] = []
	if sheet != null:
		known = sheet.languages()
	var tongues: PackedStringArray = []
	for language: Dictionary in known:
		tongues.append("%s%s %d" % ["▸" if bool(language["speaking"]) else "", language["name"], int(language["knowledge"])])
	var skill_values: Array = [["Speaking", text(said.call("language"))],
		["Languages", ", ".join(tongues) if not tongues.is_empty() else NONE], ["Swim", text(said.call("swim"))],
		["Climb", climb if not climb.is_empty() else NONE], ["Sneak", sneak if not sneak.is_empty() else NONE]]
	var skill_lines: PackedStringArray = []
	for pair: Array in skill_values:
		put("skills", str(pair[0]), str(pair[1]))
		skill_lines.append("%s %s" % pair)
	set_part("skills", skill_lines, dot_of(sheet, "skills"))
	say_freshness()

## The stats as MUME prints them, three lines in its own words and order: info's abilities (`Str:19 Int:18 Wis:16 Dex:13
## Con:14 Wil:14 Per:12`), then stat's two lines (`OB: 93%, DB: 53%, PB: 93%, Armour: 77%. Wimpy: 315. Mood: wimpy.` and
## `Needed: 813,903 xp, 0 tp. Gold: 262. Alert: normal.`, at the highest level without its Needed, with `Condition:
## hungry thirsty.` where MUME said one). `stats` holds the figures by MMapper's names, null where unknown ("—").
static func stat_lines(stats: Dictionary) -> PackedStringArray:
	var abilities: Variant = stats.get("abilities")
	var scores: PackedStringArray = []
	for ability: String in ABILITIES:
		var figure: Variant = (abilities as Dictionary).get(ability) if abilities is Dictionary else null
		scores.append("%s:%s" % [ability.capitalize(), whole(figure)])
	var wimpy: Variant = stats.get("wimpy")
	var fight: String = "OB: %s, DB: %s, PB: %s, Armour: %s. Wimpy: %s. Mood: %s." % [percent(stats.get("ob")),
		percent(stats.get("db")), percent(stats.get("pb")), percent(stats.get("armour")), whole(wimpy),
		text(stats.get("mood"))]
	var rest: PackedStringArray = []
	if not bool(stats.get("highest", false)):
		rest.append("Needed: %s xp, %s tp." % [number(stats.get("neededXp")), number(stats.get("neededTp"))])
	rest.append("Gold: %s." % number(stats.get("gold")))
	rest.append("Alert: %s." % text(stats.get("alert")))
	var condition: Variant = stats.get("condition")
	if condition is Array and not (condition as Array).is_empty():
		rest.append("Condition: %s." % " ".join(PackedStringArray(condition)))
	return [" ".join(scores), fight, " ".join(rest)]

## The practice row's words: "12 sessions left" as `prac` said, or "—" while it has not.
static func practice_words(left: int) -> String:
	if left < 0:
		return NONE
	return "%d session%s left" % [left, "" if left == 1 else "s"]

## Opens the fold-out, for the capture and the tests.
func open_more() -> void:
	show_more(true)

## Of the lists `keys` (stat's `affects`, info's `effects`), the one a reply stated last, or null while none has.
static func newest_of(sheet: CharSheet, keys: Array) -> Variant:
	if sheet == null:
		return null
	var best: Variant = null
	var best_age: float = INF
	for key: String in keys:
		var age_s: float = sheet.key_age(key)
		if age_s >= 0.0 and age_s <= best_age:
			best = sheet.value(key)
			best_age = age_s
	return best

## A progress Meter: `now` and what is still `to` the next level as figures ("1,234,567 · 45,000 to level 31"), the
## bar at `share` of the level done (empty where that is not known).
func show_progress(pool: String, now: Variant, to: Variant, share: float, level: int) -> void:
	var meter: Meter = meters[pool]
	meter.set_value(maxf(share, 0.0) * 100.0, 100.0)
	var words: String = number(now)
	if to is float or to is int:
		words += " · %s to %s" % [number(to), ("level %d" % (level + 1)) if level >= 0 else "level"]
	meter.figures.text = words

## Sets the value of `key` in part `id`'s rows; "none" (an empty list MUME gave) is dim (guide 10.6).
func put(id: String, key: String, words: String) -> void:
	var value: Label = (values.get(id, {}) as Dictionary).get(key)
	if value == null:
		return
	if value.text != words:
		value.text = words
	HudStyle.tint(value, &"text_dim" if words == "none" or words == NONE else &"text")

## The portrait: the profile's picture, else the race's silhouette; looked up again only when they change.
func show_portrait(profile: Dictionary, race: String) -> void:
	var chosen: Dictionary = profile.duplicate()
	if str(chosen.get("race", "")).is_empty():
		chosen["race"] = race
	var key: String = "%s|%s|%s|%s" % [chosen.get("race", ""), chosen.get("avatar_id", ""), chosen.get("sex", ""),
		chosen.get("class", "")]
	if key == _portrait_key:
		return
	_portrait_key = key
	portrait.call(&"set_profile", chosen)

## The lead's second line: "Level 30 Ranger · Man (Eriadoran)", what is not known left out; "" when nothing is.
static func lead_words(level: int, klass: String, race: String = "", subrace: String = "") -> String:
	var rank: PackedStringArray = []
	if level >= 0:
		rank.append("Level %d" % level)
	if not klass.is_empty():
		rank.append(klass.capitalize())
	var words: PackedStringArray = []
	if not rank.is_empty():
		words.append(" ".join(rank))
	if not race.is_empty():
		words.append(race + ((" (%s)" % subrace) if not subrace.is_empty() else ""))
	return " · ".join(words)

## The parts not fresh, by their titles, in the sheet's order: out of date (aging or stale) first, then never said.
func stale_parts() -> PackedStringArray:
	var named: PackedStringArray = []
	for id: String in headings:
		if dot_state(id) in ["aging", "stale"]:
			named.append(str(headings[id]))
	return named

## One line beside Refresh naming the parts out of date; nothing while none is (guide 10.5). A part MUME never
## stated shows its dashes and its hollow dot, and is not named.
func say_freshness() -> void:
	var old: PackedStringArray = stale_parts()
	freshness_line.text = ("Out of date: %s" % ", ".join(old)) if not old.is_empty() else ""
	freshness_line.tooltip_text = freshness_line.text
	freshness_line.visible = not old.is_empty()

func set_part(id: String, lines: PackedStringArray, freshness: String) -> void:
	texts[id] = "\n".join(lines)
	(dots[id] as Dot).set_state(freshness)
	# Only a part that is not fresh shows its dot (FEAT.434): the sheet says freshness by what is out of date.
	(dots[id] as Dot).visible = freshness != "fresh"

## The text of a part's figures, and its dot's state, for the tests.
func part_text(id: String) -> String:
	return str(texts.get(id, ""))

func dot_state(id: String) -> String:
	return (dots[id] as Dot).state

static func dot_of(sheet: CharSheet, id: String) -> String:
	if sheet == null:
		return "never"
	return CharSheet.dot(sheet.age_of(PackedStringArray(DOT_KEYS[id])))

## A live figure where it is known (not negative), else what a reply said.
static func live_or(live: float, stated: Variant) -> Variant:
	return live if live >= 0.0 else stated

static func text(value: Variant) -> String:
	if value == null or str(value).is_empty():
		return NONE
	return str(value)

static func number(value: Variant) -> String:
	if value is float or value is int:
		return CharVitals.grouped(float(value))
	return NONE

## A signed figure ("+40", "-31"), or "—".
static func signed(value: Variant) -> String:
	if not (value is float or value is int):
		return NONE
	return ("+%d" if int(value) > 0 else "%d") % int(value)

static func percent(value: Variant) -> String:
	if value is float or value is int:
		return "%d%%" % roundi(float(value))
	return NONE

## A list MUME gave: its items, "none" when it was empty, "—" when it never came.
static func listed(value: Variant) -> String:
	if not value is Array:
		return NONE
	var items: PackedStringArray = []
	for item: Variant in value:
		items.append(str(item))
	return ", ".join(items) if not items.is_empty() else "none"

## A whole figure as MUME prints it in its stats ("315", "-45"), or "—".
static func whole(value: Variant) -> String:
	if value is float or value is int:
		return "%d" % roundi(float(value))
	return NONE
