extends PanelContainer

# The character sheet's window (TODO 10.4): about everything MUME's `stat`, `score` and `info` say
# of the character, with the live figures GMCP keeps current, in parts -- Who, Pools, Fight,
# Abilities, Progress, Purse, Person (info's height, weight, senses, alignment, welcome, war), Skills (the
# languages and how well each is known, swim, climb, sneak), Effects, Wounds, Burden. A
# small dot before each part's title says how fresh it is: green while its figures are at most two
# minutes old, yellow up to ten, red after that or once something has likely changed them (a
# piece of gear worn or removed, a new mood: CharSheet.mark_stale()), hollow while MUME has never
# said them. The live parts (Who, Pools) are green once GMCP has said anything. A figure MUME never
# stated is "—".
#
# In the inventory window's style (inventory_window.gd): a page of the one sheet, Refresh in the sheet's head,
# then laid out by task (FEAT.434): the name, level and vitals lead, then combat and survival (abilities and
# fight; wounds, effects, burden), then the character's details (person; languages and skills, progress, purse);
# only the parts out of date show their dots, and a line under the lead names them. The
# abilities are a table: the current ones and MUME's unmodified, unaffected and reference sets, each
# filled when its button has asked. Refresh and the set buttons ask the feature (character_sheet.gd)
# to send their command, quietly; the window itself only draws. Nothing here takes the keyboard
# (HudStyle.keep_keys_away), and the pointer only matters to the buttons.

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
## MUME's other sets of abilities (CharSheet.ABILITY_SETS): the column's heading, its button and the request
## MMapper reads the reply of (CHAR_ABILITIES_*_REQUEST in MMapper's CharLines.h).
const SET_HEADINGS: Dictionary = {"unmodified": "Unmod.", "unaffected": "Unaff.", "reference": "Ref."}
const SET_BUTTONS: Dictionary = {"unmodified": "Unmodified", "unaffected": "Unaffected", "reference": "Reference"}
const SET_REQUESTS: Dictionary = {
	"unmodified": "info MMAB unmodified %b",
	"unaffected": "info MMAB unaffected %G",
	"reference": "info MMAB reference %B",
}
const COLUMN_W: float = 330.0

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
## The page's head actions, which the sheet takes into its head (SheetHost.add_page(); FEAT.234).
var head_actions := HBoxContainer.new()
var status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The lead line: the character's name, level and class (FEAT.434).
var lead := HudStyle.text(NONE, HudStyle.TITLE_SIZE, &"title")
## The parts out of date, named under the lead (FEAT.434); "All figures current" when none.
var freshness_line := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## Part id -> its title, for the freshness line.
var headings: Dictionary = {}
## Part id -> its Dot.
var dots: Dictionary = {}
## Part id -> its Label of figures.
var bodies: Dictionary = {}
## The purse's three coin counts as MUME states them (src/runtime/hud/money_view.gd).
var purse_money := MoneyView.new()
## Part id -> the text of its figures (the abilities' grid as lines), for the tests.
var texts: Dictionary = {}
## Command -> its Buttons.
var buttons: Dictionary = {}
## The abilities' grid: a heading row (with a dot for each other set), then one row per ability.
var ability_grid := GridContainer.new()
## Ability set -> its column's Dot.
var set_dots: Dictionary = {}
## "ability:column" -> its Label in the grid.
var cells: Dictionary = {}

func _init() -> void:
	name = "CharacterSheetWindow"
	visible = false
	# A page of the sheet (SheetHost): the sheet's ground, tabs and "×" frame it; no ground, title or Close of its own
	# (FEAT.234, decided by Fable 2026-11-12).
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	head_actions.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(head_actions)
	# One quiet `info` asks for the whole sheet; the window asks once by itself as it opens.
	refresh_button.name = "RefreshButton"
	add_button(head_actions, refresh_button, "Refresh", REFRESH)
	# Laid out by task (FEAT.434, the dialogs review page 4): the character's name, level and vitals lead; then combat
	# and survival (the ability grid, the fight; wounds, effects, burden); then the character's details (person;
	# languages and skills, progress, purse). Freshness is said by the parts out of date: the line under the lead
	# names them, and only their dots show.
	lead.name = "Lead"
	column.add_child(lead)
	freshness_line.name = "Freshness"
	freshness_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	freshness_line.custom_minimum_size = Vector2(COLUMN_W * 2.0, 0)
	column.add_child(freshness_line)
	var top := add_row(column)
	add_part(top[0], "who", "Who")
	add_part(top[1], "pools", "Vitals")
	column.add_child(group_heading("Combat and survival"))
	var combat := add_row(column)
	add_part(combat[0], "abilities", "Abilities", [["Unmodified", SET_REQUESTS["unmodified"]],
		["Unaffected", SET_REQUESTS["unaffected"]], ["Reference", SET_REQUESTS["reference"]]])
	build_ability_grid(combat[0].get_child(combat[0].get_child_count() - 1) as VBoxContainer)
	add_part(combat[0], "fight", "Fight")
	add_part(combat[1], "wounds", "Wounds")
	add_part(combat[1], "effects", "Effects")
	add_part(combat[1], "burden", "Burden")
	column.add_child(group_heading("Character"))
	var details := add_row(column)
	add_part(details[0], "person", "Person")
	add_part(details[1], "skills", "Languages and skills", [["Change language", "change language"]])
	add_part(details[1], "progress", "Progress")
	add_part(details[1], "purse", "Purse")
	# The purse as coins (FEAT.185); its text stays in the label (hidden) for the tests and for the part's record.
	(bodies["purse"] as Label).get_parent().add_child(purse_money)
	(bodies["purse"] as Label).visible = false
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(COLUMN_W * 2.0, 0)
	status.visible = false
	column.add_child(status)

## A row of two columns, returned as [left, right].
func add_row(column: VBoxContainer) -> Array[VBoxContainer]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var sides: Array[VBoxContainer] = []
	for i: int in 2:
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 10)
		side.custom_minimum_size = Vector2(COLUMN_W, 0)
		row.add_child(side)
		sides.append(side)
	return sides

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

## One part: its dot, title and buttons ([label, command] pairs) on a line, its figures under them.
func add_part(side: VBoxContainer, id: String, heading: String, commands: Array = [], width: float = COLUMN_W) -> void:
	var part := VBoxContainer.new()
	part.name = id.capitalize()
	part.add_theme_constant_override("separation", 2)
	side.add_child(part)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	part.add_child(line)
	var dot := Dot.new()
	line.add_child(dot)
	dots[id] = dot
	headings[id] = heading
	var caption := HudStyle.text(heading, HudStyle.SMALL_SIZE, &"title")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	for pair: Array in commands:
		add_button(line, Button.new(), str(pair[0]), str(pair[1]))
	var figures := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
	figures.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	figures.custom_minimum_size = Vector2(width, 0)
	part.add_child(figures)
	bodies[id] = figures

## A group's heading over its row of parts (FEAT.434): "Combat and survival", "Character".
func group_heading(words: String) -> Label:
	var heading := HudStyle.text(words.to_upper(), HudStyle.TINY_SIZE, &"text_dim")
	heading.name = words.capitalize().replace(" ", "") + "Group"
	return heading

## The abilities as a table: the current ones, then MUME's three other sets, each a dash until its
## button has asked for it.
func build_ability_grid(part: VBoxContainer) -> void:
	(bodies["abilities"] as Label).visible = false
	ability_grid.name = "AbilityGrid"
	ability_grid.columns = 2 + CharSheet.ABILITY_SETS.size()
	ability_grid.add_theme_constant_override("h_separation", 14)
	ability_grid.add_theme_constant_override("v_separation", 0)
	part.add_child(ability_grid)
	ability_grid.add_child(HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim"))
	ability_grid.add_child(HudStyle.text("Now", HudStyle.TINY_SIZE, &"text_dim"))
	for which: String in CharSheet.ABILITY_SETS:
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 3)
		var dot := Dot.new()
		heading.add_child(dot)
		set_dots[which] = dot
		heading.add_child(HudStyle.text(SET_HEADINGS[which], HudStyle.TINY_SIZE, &"text_dim"))
		ability_grid.add_child(heading)
	for ability: String in ABILITIES:
		ability_grid.add_child(HudStyle.text(ability.capitalize(), HudStyle.SMALL_SIZE, &"text_dim"))
		for column: String in ["now"] + Array(CharSheet.ABILITY_SETS):
			var cell := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ability_grid.add_child(cell)
			cells["%s:%s" % [ability, column]] = cell

## The first button that sends `command`, for the tests.
func button_for(command: String) -> Button:
	var found: Array = buttons.get(command, [])
	return found[0] if not found.is_empty() else null

func say(text: String, colour: Color = HudStyle.DIM) -> void:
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
	var who: PackedStringArray = [
		text(who_name),
		"Race %s%s · Level %s" % [text(race), (" (%s)" % subrace) if not subrace.is_empty() else "",
			str(level) if level >= 0 else NONE],
		"Class %s (profile)" % text(str(profile.get("class", ""))),
	]
	# The title the Info sheet ranks the character by; the rest of its head is under Person.
	var about: Dictionary = sheet.who() if sheet != null else {}
	who.append("Title %s" % text(about.get("title")))
	set_part("who", who, "fresh" if not status_vars.is_empty() or not who_name.is_empty() else "never")
	lead.text = lead_words(who_name, level, str(profile.get("class", "")))

	# Pools: live.
	var pool_lines: PackedStringArray = []
	var any_pool: bool = false
	for pool: String in ["hp", "mana", "mp"]:
		var figures: String = vitals.figures(pool) if vitals != null else ""
		var word: String = vitals.word(pool) if vitals != null else ""
		any_pool = any_pool or not figures.is_empty() or not word.is_empty()
		pool_lines.append("%s %s%s" % [{"hp": "Hit points", "mana": "Mana", "mp": "Moves"}[pool],
			figures if not figures.is_empty() else NONE, (" · " + word) if not word.is_empty() else ""])
	var position: String = vitals.position() if vitals != null else ""
	pool_lines.append("Position %s" % text(position))
	set_part("pools", pool_lines, "fresh" if any_pool else "never")

	# Fight: stat's and info's figures; mood and alertness live where GMCP says them.
	var wimpy: Variant = said.call("wimpy")
	var mood: String = vitals.mood() if vitals != null else ""
	var alert: String = vitals.alertness() if vitals != null else ""
	var fight: PackedStringArray = [
		"OB %s  DB %s  PB %s  Armour %s" % [percent(said.call("ob")), percent(said.call("db")),
			percent(said.call("pb")), percent(said.call("armour"))],
		"Wimpy %s" % (NONE if wimpy == null else ("fights to the death" if float(wimpy) <= 0.0
			else "flees below %s hp" % number(wimpy))),
		"Mood %s · Alertness %s" % [mood if not mood.is_empty() else text(said.call("mood")),
			alert if not alert.is_empty() else text(said.call("alert"))],
		"Affected by %s" % listed(said.call("affects")),
		"Condition %s" % listed(said.call("condition")),
	]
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
			(cells["%s:%s" % [ability, which]] as Label).text = number(given)
			row.append(number(given))
		rows.append(" ".join(row))
	for which: String in CharSheet.ABILITY_SETS:
		(set_dots[which] as Dot).set_state(CharSheet.dot(sheet.ability_set_age(which)) if sheet != null else "never")
	set_part("abilities", rows, dot_of(sheet, "abilities"))

	# Progress: live experience where GMCP gives it, the rest from MMapper.Char.Level and info.
	var xp: float = CharVitals.number(pools.get("xp"), -1.0)
	var xp_needed: float = vitals.xp_to_level() if vitals != null else -1.0
	var tp: float = vitals.travel_points() if vitals != null else -1.0
	var tp_needed: float = vitals.tp_to_level() if vitals != null else -1.0
	var renown: Variant = said.call("renown")
	var progress: PackedStringArray = [
		"Level %s" % (str(level) if level >= 0 else NONE),
		"XP %s · %s to level" % [number(live_or(xp, said.call("xp"))),
			number(live_or(xp_needed, said.call("neededXp")))],
		"TP %s · %s to level" % [number(live_or(tp, said.call("tp"))),
			number(live_or(tp_needed, said.call("neededTp")))],
		"Renown %s%s" % [text(renown), (" (%s wp)" % number(said.call("wp"))) if said.call("wp") != null else ""],
	]
	var gone: Dictionary = sheet.progress() if sheet != null else {}
	progress.append("Played %s · Session %s" % [text(gone.get("played")), text(gone.get("session"))])
	set_part("progress", progress, dot_of(sheet, "progress"))

	set_part("purse", ["Gold %s · Silver %s · Copper %s" % [number(said.call("gold")),
		number(said.call("silver")), number(said.call("copper"))]], dot_of(sheet, "purse"))
	purse_money.set_coins(said.call("gold"), said.call("silver"), said.call("copper"))

	# Person: the head of the Info sheet, one line each (FEAT.30): sex and race, age, height and weight,
	# the senses, the alertness and who said it, the alignment, where the character is welcome, the acts of war.
	var about_person: Dictionary = sheet.who() if sheet != null else {}
	var sensed: Dictionary = sheet.senses(modes) if sheet != null else {}
	var senses: Dictionary = sensed.get("perception", {})
	var war: Variant = (sheet.progress() if sheet != null else {}).get("war")
	var welcome: PackedStringArray = sheet.welcome() if sheet != null else PackedStringArray()
	var alert_from: String = str(sensed.get("alertness_from", ""))
	set_part("person", [
		"Sex %s · Race %s" % [text(about_person.get("sex")), text(about_person.get("race"))],
		"Age %s" % text(CharSheet.age_words(about_person.get("age"))),
		"Height %s · Weight %s" % [text(about_person.get("height")), text(about_person.get("weight"))],
		"Vision %s · Hearing %s · Smell %s" % [signed(senses.get("vision")), signed(senses.get("hearing")),
			signed(senses.get("smell"))],
		"Alertness %s%s" % [text(sensed.get("alertness")), (" (from %s)" % alert_from) if not alert_from.is_empty() else ""],
		"Alignment %s" % text(sheet.alignment() if sheet != null else ""),
		"Welcome in %s" % (", ".join(welcome) if not welcome.is_empty() else NONE),
		"War %s" % text(war),
	], dot_of(sheet, "person"))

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
	set_part("skills", ["Speaking %s" % text(said.call("language")),
		"Languages %s" % (", ".join(tongues) if not tongues.is_empty() else NONE), "Swim %s" % text(said.call("swim")),
		"Climb %s" % (climb if not climb.is_empty() else NONE), "Sneak %s" % (sneak if not sneak.is_empty() else NONE)],
		dot_of(sheet, "skills"))

	set_part("effects", [listed(said.call("effects"))], dot_of(sheet, "effects"))
	set_part("wounds", [listed(said.call("wounds"))], dot_of(sheet, "wounds"))

	var pounds: Variant = said.call("pounds")
	var comment: Variant = said.call("word")
	set_part("burden", ["%s%s" % ["%s lb" % number(pounds) if pounds != null else NONE,
		(" · " + str(comment)) if comment != null and not str(comment).is_empty() else ""]], dot_of(sheet, "burden"))
	say_freshness()

## The lead line: "Idwar · Level 30 · Ranger", what is not known left out; "—" when nothing is.
static func lead_words(who_name: String, level: int, klass: String) -> String:
	var words: PackedStringArray = []
	if not who_name.is_empty():
		words.append(who_name)
	if level >= 0:
		words.append("Level %d" % level)
	if not klass.is_empty():
		words.append(klass.capitalize())
	return " · ".join(words) if not words.is_empty() else NONE

## The parts not fresh, by their titles, in the sheet's order: out of date (aging or stale) first, then never said.
func stale_parts() -> PackedStringArray:
	var named: PackedStringArray = []
	for id: String in headings:
		if dot_state(id) in ["aging", "stale"]:
			named.append(str(headings[id]))
	return named

func say_freshness() -> void:
	var old: PackedStringArray = stale_parts()
	var never: PackedStringArray = []
	for id: String in headings:
		if dot_state(id) == "never":
			never.append(str(headings[id]))
	var lines: PackedStringArray = []
	if not old.is_empty():
		lines.append("Out of date: %s · Refresh asks again" % ", ".join(old))
	if not never.is_empty():
		lines.append("Not said yet: %s" % ", ".join(never))
	freshness_line.text = "\n".join(lines) if not lines.is_empty() else "All figures current"
	HudStyle.tint(freshness_line, &"warning" if not old.is_empty() else &"text_dim")

func set_part(id: String, lines: PackedStringArray, freshness: String) -> void:
	var shown: String = "\n".join(lines)
	texts[id] = shown
	var label: Label = bodies[id]
	if label.text != shown:
		label.text = shown
	(dots[id] as Dot).set_state(freshness)
	# Only a part that is not fresh shows its dot (FEAT.434): the sheet says freshness by what is out of date.
	(dots[id] as Dot).visible = freshness != "fresh"

## The text of a part's figures, and its dot's state, for the tests.
func part_text(id: String) -> String:
	return str(texts.get(id, (bodies[id] as Label).text))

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
