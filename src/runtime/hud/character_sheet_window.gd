extends PanelContainer

# The character sheet's window (TODO 10.4): about everything MUME's `stat`, `score` and `info` say
# of the character, with the live figures GMCP keeps current, in parts -- Who, Pools, Fight,
# Abilities, Progress, Purse, Person (info's height, weight, senses, alignment, welcome, war), Skills (the
# languages and how well each is known, swim, climb, sneak), Effects, Wounds, Burden. Each part's
# freshness is a dot (CharSheet.dot()): fresh while its figures are at most two minutes old, aging up to ten,
# stale after that or once something has likely changed them (a piece of gear worn or removed, a new mood:
# CharSheet.mark_stale()), never while MUME has never said them. A figure MUME never stated is "—".
#
# Drawn as data, not prose (the UI guide 10.1-10.7; the Fable review of 2026-12-03, S1-S7; the user: "improve player
# char dialog. Focus on presenting the data it already gives in a visually good way"):
#   - the lead block: the portrait, the name, "Level 30 Ranger · Man (Eriadoran)", the title; hit points, mana and
#     moves as Meters with their figures and state word, the position; the purse in the corner (MoneyView);
#   - two columns, 16 apart, that fold into one where the sheet is narrow: Fight (OB, DB, PB and Armour as tiles,
#     then key/value rows: wimpy, mood, alertness, what affects the character, effects, wounds, burden) and
#     Abilities (the table; the heads of MUME's other sets are the buttons that ask for them); Progress
#     (experience and travel points as Meters, renown, time played), Languages and skills, Person last.
# Only a part that is not fresh shows its dot, before its heading or its key, and one line beside Refresh names
# the parts out of date; a fresh sheet says nothing of freshness (guide 10.5). A press that asks MUME shows
# pending until the reply comes (guide 6.1). The window itself only draws: Refresh and the set buttons ask the
# feature (character_sheet.gd) to send their command, quietly. Nothing here takes the keyboard
# (HudStyle.keep_keys_away), and the pointer only matters to the buttons.
#
# part_text() keeps each part's figures as text lines, the record the tests read.

signal closed
## A button asked for `text` to be sent to MUME.
signal command_requested(text: String)

const NONE: String = "—"
## The figures each part's dot is taken from (CharSheet.age_of()); the live parts have none.
const DOT_KEYS: Dictionary = {
	"fight": ["ob", "db", "pb", "armour", "wimpy", "affects", "condition"],
	"abilities": ["abilities"],
	"progress": ["xp", "neededXp", "tp", "neededTp"],
	"purse": ["gold", "silver", "copper"],
	"person": ["sex", "race", "age", "height", "weight", "perception", "alignment", "welcome", "war"],
	"skills": ["language", "languages", "swim", "climb"],
	"effects": ["effects"],
	"wounds": ["wounds"],
	"burden": ["pounds", "word"],
}
const ABILITIES: PackedStringArray = ["str", "int", "wis", "dex", "con", "wil", "per"]
## The Refresh button's command: the whole Info sheet.
const REFRESH: String = "info"
## MUME's other sets of abilities (CharSheet.ABILITY_SETS): the column's head, which is its button, and the request
## MMapper reads the reply of (CHAR_ABILITIES_*_REQUEST in MMapper's CharLines.h).
const SET_BUTTONS: Dictionary = {"unmodified": "Unmodified", "unaffected": "Unaffected", "reference": "Reference"}
const SET_REQUESTS: Dictionary = {
	"unmodified": "info MMAB unmodified %b",
	"unaffected": "info MMAB unaffected %G",
	"reference": "info MMAB reference %B",
}
## The least width of one of the two columns; narrower than two of them, the sheet folds into one column.
const COLUMN_LEAST: float = 300.0
## The portrait's side in the lead block (the unit frame's picture, smaller).
const PORTRAIT_SIDE: float = 64.0
## The width of an ability set's head button.
const SET_BUTTON_W: float = 64.0
## The pools' Meter tokens and their names.
const POOLS: Dictionary = {"hp": ["Hit points", &"hp"], "mana": ["Mana", &"mana"], "mp": ["Moves", &"moves"]}
## The fight's headline figures: the stat key, the tile's name and the hue of the name (the status line's own).
const TILES: Array = [["ob", "OB", &"figure_ob"], ["db", "DB", &"figure_db"], ["pb", "PB", &"figure_pb"],
	["armour", "Armour", &"text_dim"]]
## The survival tiles beside them: the stat key (unused for a word) and the tile's name.
const SURVIVAL_TILES: Array = [["burden", "Burden"], ["mood", "Mood"], ["wimpy", "Wimpy"]]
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
		HudStyle.on_theme(self, queue_redraw)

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
## The lead: the character's name (FEAT.434), then its level, class and race, then its title.
var lead := HudStyle.text(NONE, HudStyle.TITLE_SIZE, &"title")
var lead_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var title_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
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
## The pools' and the progress' Meters, by pool ("hp", "mana", "mp", "xp", "tp").
var meters: Dictionary = {}
## The fight's tiles' figures, by stat key.
var tile_figures: Dictionary = {}
## The purse's three coin counts as MUME states them (src/runtime/hud/money_view.gd).
var purse_money := MoneyView.new()
## Part id -> the text of its figures (the abilities' grid as lines), for the tests.
var texts: Dictionary = {}
## Command -> its Buttons.
var buttons: Dictionary = {}
## The abilities' grid: a heading row (each other set's head is the button that asks for it), then one row per ability.
var ability_grid := GridContainer.new()
## Ability set -> its column's Dot.
var set_dots: Dictionary = {}
## "ability:column" -> its Label in the grid.
var cells: Dictionary = {}
## The two columns under the lead, side by side or folded into one (fit_width()).
var columns := BoxContainer.new()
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
	build_combat(column)
	columns.reparent(column)
	column.move_child(columns, column.get_child_count() - 1)
	var left := add_column()
	var right := add_column()
	build_vitals(left)
	build_abilities(left)
	build_progress(right)
	add_section(right, "skills", "Languages and skills", [["Change language", "change language"]])
	add_rows(right, "skills", ["Speaking", "Languages", "Swim", "Climb", "Sneak"])
	add_section(right, "person", "Person")
	add_rows(right, "person", ["Sex", "Age", "Height", "Weight", "Vision", "Hearing", "Smell", "Alignment",
		"Welcome in", "War"])
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(COLUMN_LEAST, 0)
	status.visible = false
	column.add_child(status)

## The lead block (guide 10.7): the portrait; the name, level and class, title; the pools as Meters and the position;
## the purse in the corner.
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
	for line: Label in [lead_line, title_line]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		identity.add_child(line)
	block.add_child(identity)
	bodies["who"] = identity
	var purse := HBoxContainer.new()
	purse.name = "Purse"
	purse.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	purse.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_dot(purse, "purse", "Purse")
	purse.add_child(purse_money)
	block.add_child(purse)
	bodies["purse"] = purse
	return block

## One of the two columns under the lead.
func add_column() -> VBoxContainer:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", HudStyle.GAP)
	side.custom_minimum_size.x = COLUMN_LEAST
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	return side

## A part's heading (guide 2.4, 4.4): its dot where it is not fresh, the title TINY in capitals, the part's buttons
## ([label, command] pairs) at the right end, a rule under it.
func add_section(side: VBoxContainer, id: String, heading: String, commands: Array = []) -> void:
	var line := HBoxContainer.new()
	line.name = id.capitalize() + "Heading"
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

## Combat and survival (FEAT.434 4.4): across the sheet's width, OB, DB, PB and Armour as tiles with the burden, the
## mood and the wimpy beside them, then the rows of what affects the character, its effects and wounds.
func build_combat(column: VBoxContainer) -> void:
	var side := VBoxContainer.new()
	side.name = "Combat"
	side.add_theme_constant_override("separation", HudStyle.GAP)
	column.add_child(side)
	add_section(side, "fight", "Combat and survival")
	headings["fight"] = "Fight"
	var tiles := HFlowContainer.new()
	tiles.name = "Tiles"
	tiles.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	tiles.add_theme_constant_override("v_separation", HudStyle.GAP)
	for tile: Array in TILES:
		tile_figures[str(tile[0])] = add_tile(tiles, str(tile[1]), tile[2], false)
	var held: Dictionary = {}
	for tile: Array in SURVIVAL_TILES:
		var figure: Label = add_tile(tiles, str(tile[1]), &"text_dim", true)
		if tile[0] == "burden":
			values["burden"] = {"Burden": figure}
			bodies["burden"] = figure
			dots["burden"] = Dot.new()
			headings["burden"] = "Burden"
			add_dot_beside(figure.get_parent().get_node(^"Name") as Control, "burden")
		else:
			held[str(tile[1])] = figure
	values["fight"] = held
	side.add_child(tiles)
	var grid := add_rows(side, "fight", ["Alertness", "Affected by", "Condition"])
	bodies["fight"] = grid
	for part: Array in [["effects", "Effects"], ["wounds", "Wounds"]]:
		var id: String = part[0]
		var key := HudStyle.text(str(part[1]), HudStyle.SMALL_SIZE, &"text_dim")
		key.name = "Key"
		var value := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		value.name = "Value"
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size.x = 120.0
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key)
		grid.add_child(value)
		dots[id] = Dot.new()
		headings[id] = str(part[1])
		add_dot_beside(key, id)
		values[id] = {str(part[1]): value}
		bodies[id] = value

## One tile of the combat band, its figure's Label back; a word tile (the burden, the mood, the wimpy) shows its figure
## at the body size, not the headline's.
func add_tile(tiles: Container, name_of: String, token: StringName, words: bool) -> Label:
	var box: Control = HudStyle.tile(name_of, NONE)
	box.name = "Tile%s" % name_of
	HudStyle.follow(box.get_node(^"Name") as Label, [&"font_color"], func(c: Control) -> Color: return HudStyle.ink(c, token))
	var figure := box.get_node(^"Figure") as Label
	if words:
		figure.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	tiles.add_child(box)
	return figure

## Vitals: the pools as Meters and the position, then the needs (hunger and thirst as MMapper told them).
func build_vitals(side: VBoxContainer) -> void:
	add_section(side, "pools", "Vitals")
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
	position_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	position_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pools.add_child(position_word)
	values["pools"] = {"Position": position_word}
	side.add_child(pools)
	bodies["pools"] = pools
	add_rows(side, "needs", ["Hunger", "Thirst"])

## The abilities as a table: Now (bold), then MUME's three other sets, each a dash until its head -- the button that
## asks for it -- has (guide 10.3; S4). A set's figure that differs from Now is `good` above it, `warning` below.
func build_abilities(side: VBoxContainer) -> void:
	add_section(side, "abilities", "Abilities")
	ability_grid.name = "AbilityGrid"
	ability_grid.columns = 2 + CharSheet.ABILITY_SETS.size()
	ability_grid.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	ability_grid.add_theme_constant_override("v_separation", 0)
	side.add_child(ability_grid)
	bodies["abilities"] = ability_grid
	ability_grid.add_child(HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim"))
	var now := HudStyle.text("Now", HudStyle.TINY_SIZE, &"text_dim")
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ability_grid.add_child(now)
	for which: String in CharSheet.ABILITY_SETS:
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		heading.alignment = BoxContainer.ALIGNMENT_END
		var dot := Dot.new()
		heading.add_child(dot)
		set_dots[which] = dot
		var button := Button.new()
		button.custom_minimum_size.x = SET_BUTTON_W
		add_button(heading, button, str(SET_BUTTONS[which]), str(SET_REQUESTS[which]))
		ability_grid.add_child(heading)
	for ability: String in ABILITIES:
		ability_grid.add_child(HudStyle.text(ability.capitalize(), HudStyle.SMALL_SIZE, &"text_dim"))
		for column: String in ["now"] + Array(CharSheet.ABILITY_SETS):
			var cell := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			if column == "now":
				HudStyle.embolden(cell)
			ability_grid.add_child(cell)
			cells["%s:%s" % [ability, column]] = cell

## Progress: experience and travel points to the next level as Meters (`xp`, `accent`), then renown and time played.
func build_progress(side: VBoxContainer) -> void:
	add_section(side, "progress", "Progress")
	var grid := GridContainer.new()
	grid.name = "ProgressMeters"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	for pair: Array in [["xp", "Experience", &"xp"], ["tp", "Travel points", &"accent"]]:
		grid.add_child(HudStyle.text(str(pair[1]), HudStyle.SMALL_SIZE, &"text_dim"))
		var meter := Meter.new(pair[2])
		meter.name = "Meter%s" % str(pair[0]).capitalize()
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(meter)
		meters[str(pair[0])] = meter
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
	columns.vertical = wide < 2.0 * COLUMN_LEAST + HudStyle.GAP_COLUMN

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

func say(text: String, colour: Color = HudStyle.ink(null, &"text_dim")) -> void:
	status.text = text
	status.visible = not text.is_empty()
	status.add_theme_color_override("font_color", colour)

## Fills every part from what is known: `sheet` (MMapper.Char.Stat/.Score/.Burden/.Level), the
## live `vitals` (Char.Vitals, Char.StatusVars, CharVitals' reading of MMapper.Char.Level) and the
## `profile` (the class). Either may be null, which leaves its figures unknown.
func show_sheet(sheet: CharSheet, vitals: CharVitals, profile: Dictionary, modes: CharModes = null) -> void:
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
	var who: PackedStringArray = [
		text(who_name),
		"Race %s%s · Level %s" % [text(race), (" (%s)" % subrace) if not subrace.is_empty() else "",
			str(level) if level >= 0 else NONE],
		"Class %s (profile)" % text(klass),
	]
	# The title the Info sheet ranks the character by; the rest of its head is under Person.
	var about: Dictionary = sheet.who() if sheet != null else {}
	who.append("Title %s" % text(about.get("title")))
	set_part("who", who, "fresh" if not status_vars.is_empty() or not who_name.is_empty() else "never")
	var profile_name: String = str(profile.get("name", "")).strip_edges()
	lead.text = who_name if not who_name.is_empty() else (profile_name if not profile_name.is_empty() else NONE)
	lead_line.text = lead_words(level, klass, race, subrace)
	lead_line.visible = not lead_line.text.is_empty()
	title_line.text = str(about.get("title", "")) if about.get("title") != null else ""
	title_line.visible = not title_line.text.is_empty()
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

	# Fight: stat's and info's figures; mood and alertness live where GMCP says them.
	var wimpy: Variant = said.call("wimpy")
	var mood: String = vitals.mood() if vitals != null else ""
	var alert: String = vitals.alertness() if vitals != null else ""
	var wimpy_words: String = NONE if wimpy == null else ("fights to the death" if float(wimpy) <= 0.0
		else "flees below %s hp" % number(wimpy))
	var mood_words: String = mood if not mood.is_empty() else text(said.call("mood"))
	var alert_words: String = alert if not alert.is_empty() else text(said.call("alert"))
	var fight: PackedStringArray = [
		"OB %s  DB %s  PB %s  Armour %s" % [percent(said.call("ob")), percent(said.call("db")),
			percent(said.call("pb")), percent(said.call("armour"))],
		"Wimpy %s" % wimpy_words,
		"Mood %s · Alertness %s" % [mood_words, alert_words],
		"Affected by %s" % listed(said.call("affects")),
		"Condition %s" % listed(said.call("condition")),
	]
	for tile: Array in TILES:
		(tile_figures[str(tile[0])] as Label).text = percent(said.call(str(tile[0])))
	put("fight", "Wimpy", NONE if wimpy == null else ("to death" if float(wimpy) <= 0.0 else "%s hp" % number(wimpy)))
	put("fight", "Mood", mood_words)
	put("fight", "Alertness", alert_words)
	put("fight", "Affected by", listed(said.call("affects")))
	put("fight", "Condition", listed(said.call("condition")))
	set_part("fight", fight, dot_of(sheet, "fight"))

	# Abilities: info's, and beside them MUME's other sets where a button asked for them.
	var abilities: Variant = said.call("abilities")
	var rows: PackedStringArray = []
	for ability: String in ABILITIES:
		var figure: Variant = (abilities as Dictionary).get(ability) if abilities is Dictionary else null
		var row: PackedStringArray = [ability.capitalize(), number(figure)]
		(cells["%s:now" % ability] as Label).text = number(figure)
		for which: String in CharSheet.ABILITY_SETS:
			var given: Variant = (sheet.ability_set(which) if sheet != null else {}).get(ability)
			var cell: Label = cells["%s:%s" % [ability, which]]
			cell.text = number(given)
			HudStyle.tint(cell, compared(given, figure))
			row.append(number(given))
		rows.append(" ".join(row))
	for which: String in CharSheet.ABILITY_SETS:
		(set_dots[which] as Dot).set_state(CharSheet.dot(sheet.ability_set_age(which)) if sheet != null else "never")
		# A set never asked for has no dot: its dashes say so.
		(set_dots[which] as Dot).visible = (set_dots[which] as Dot).state in ["aging", "stale"]
	set_part("abilities", rows, dot_of(sheet, "abilities"))

	# Progress: live experience where GMCP gives it, the rest from MMapper.Char.Level and info.
	var xp: float = CharVitals.number(pools.get("xp"), -1.0)
	var xp_needed: float = vitals.xp_to_level() if vitals != null else -1.0
	var tp: float = vitals.travel_points() if vitals != null else -1.0
	var tp_needed: float = vitals.tp_to_level() if vitals != null else -1.0
	var renown: Variant = said.call("renown")
	var xp_now: Variant = live_or(xp, said.call("xp"))
	var xp_to: Variant = live_or(xp_needed, said.call("neededXp"))
	var tp_now: Variant = live_or(tp, said.call("tp"))
	var tp_to: Variant = live_or(tp_needed, said.call("neededTp"))
	var progress: PackedStringArray = [
		"Level %s" % (str(level) if level >= 0 else NONE),
		"XP %s · %s to level" % [number(xp_now), number(xp_to)],
		"TP %s · %s to level" % [number(tp_now), number(tp_to)],
		"Renown %s%s" % [text(renown), (" (%s wp)" % number(said.call("wp"))) if said.call("wp") != null else ""],
	]
	var xp_share: float = vitals.xp_progress() if vitals != null else -1.0
	show_progress("xp", xp_now, xp_to, xp_share, level)
	var tp_share: float = -1.0
	if tp_now is float or tp_now is int:
		if tp_to is float or tp_to is int:
			tp_share = float(tp_now) / maxf(float(tp_now) + float(tp_to), 1.0)
	show_progress("tp", tp_now, tp_to, tp_share, level)
	var gone: Dictionary = sheet.progress() if sheet != null else {}
	progress.append("Played %s · Session %s" % [text(gone.get("played")), text(gone.get("session"))])
	put("progress", "Renown", progress[3].trim_prefix("Renown "))
	put("progress", "Played", text(gone.get("played")))
	put("progress", "Session", text(gone.get("session")))
	set_part("progress", progress, dot_of(sheet, "progress"))

	set_part("purse", ["Gold %s · Silver %s · Copper %s" % [number(said.call("gold")),
		number(said.call("silver")), number(said.call("copper"))]], dot_of(sheet, "purse"))
	purse_money.set_coins(said.call("gold"), said.call("silver"), said.call("copper"))

	# Person: the head of the Info sheet (FEAT.30): sex and race, age, height and weight, the senses, the alertness
	# and who said it, the alignment, where the character is welcome, the acts of war. The rows leave out what the
	# lead and the fight already show (the race, the alertness).
	var about_person: Dictionary = sheet.who() if sheet != null else {}
	var sensed: Dictionary = sheet.senses(modes) if sheet != null else {}
	var senses: Dictionary = sensed.get("perception", {})
	var war: Variant = (sheet.progress() if sheet != null else {}).get("war")
	var welcome: PackedStringArray = sheet.welcome() if sheet != null else PackedStringArray()
	var alert_from: String = str(sensed.get("alertness_from", ""))
	var alignment: String = text(sheet.alignment() if sheet != null else "")
	var welcome_words: String = ", ".join(welcome) if not welcome.is_empty() else NONE
	set_part("person", [
		"Sex %s · Race %s" % [text(about_person.get("sex")), text(about_person.get("race"))],
		"Age %s" % text(CharSheet.age_words(about_person.get("age"))),
		"Height %s · Weight %s" % [text(about_person.get("height")), text(about_person.get("weight"))],
		"Vision %s · Hearing %s · Smell %s" % [signed(senses.get("vision")), signed(senses.get("hearing")),
			signed(senses.get("smell"))],
		"Alertness %s%s" % [text(sensed.get("alertness")), (" (from %s)" % alert_from) if not alert_from.is_empty() else ""],
		"Alignment %s" % alignment,
		"Welcome in %s" % welcome_words,
		"War %s" % text(war),
	], dot_of(sheet, "person"))
	put("person", "Sex", text(about_person.get("sex")))
	put("person", "Age", text(CharSheet.age_words(about_person.get("age"))))
	put("person", "Height", text(about_person.get("height")))
	put("person", "Weight", text(about_person.get("weight")))
	put("person", "Vision", signed(senses.get("vision")))
	put("person", "Hearing", signed(senses.get("hearing")))
	put("person", "Smell", signed(senses.get("smell")))
	put("person", "Alignment", alignment)
	put("person", "Welcome in", welcome_words)
	put("person", "War", text(war))
	if alert_words == NONE and sensed.get("alertness") != null:
		put("fight", "Alertness", text(sensed.get("alertness")))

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

	set_part("effects", [listed(said.call("effects"))], dot_of(sheet, "effects"))
	put("effects", "Effects", listed(said.call("effects")))
	set_part("wounds", [listed(said.call("wounds"))], dot_of(sheet, "wounds"))
	put("wounds", "Wounds", listed(said.call("wounds")))

	var pounds: Variant = said.call("pounds")
	var comment: Variant = said.call("word")
	var burden: String = "%s%s" % ["%s lb" % number(pounds) if pounds != null else NONE,
		(" · " + str(comment)) if comment != null and not str(comment).is_empty() else ""]
	set_part("burden", [burden], dot_of(sheet, "burden"))
	put("burden", "Burden", "%s lb" % number(pounds) if pounds != null else NONE)
	var needs: CharNeeds = sheet.needs if sheet != null else null
	for pair: Array in [["Hunger", "hungry", "Hungry"], ["Thirst", "thirsty", "Thirsty"]]:
		var told: int = needs.state(str(pair[1])) if needs != null else -1
		put("needs", str(pair[0]), NONE if told < 0 else str(pair[2]) if told == 1 else "Fine")
	say_freshness()

## A progress Meter: `now` and what is still `to` the next level as figures ("1,234,567 · 45,000 to level 31"), the
## bar at `share` of the level done (empty where that is not known).
func show_progress(pool: String, now: Variant, to: Variant, share: float, level: int) -> void:
	var meter: Meter = meters[pool]
	meter.set_value(maxf(share, 0.0) * 100.0, 100.0)
	var words: String = number(now)
	if to is float or to is int:
		words += " · %s to %s" % [number(to), ("level %d" % (level + 1)) if level >= 0 else "level"]
	meter.figures.text = words

## The colour of another set's figure beside Now: `good` above it, `warning` below, `text` the same or unknown.
static func compared(given: Variant, now: Variant) -> StringName:
	if not (given is float or given is int) or not (now is float or now is int) or float(given) == float(now):
		return &"text"
	return &"good" if float(given) > float(now) else &"warning"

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
