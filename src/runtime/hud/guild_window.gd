extends "res://src/runtime/hud/trade_window.gd"

# The guild window (docs/current/session-and-protocol.md, "The guild window"): the teacher's table MUME's `prac`
# gives beside a guildmaster, as MMapper reads it (MMapper.Guild.Teacher) -- the sessions left, and
# one compact line per skill or spell (FIX.32, the user, 2026-10-03: the window was too roomy, not all skills fit):
# its name, MUME's knowledge word for it where the general table gave one (MMapper.Char.Skills: "Bad", "Average")
# with the teacher's percentage after it, the sessions used of the most this teacher gives, the difficulty, the
# teacher's advice, dim and cut to the line, and Practise, all in MUME's own words. A teacher's skills and his
# spells are two groups, each under its word, the skills first. The rows take the height they need, as much as the
# screen leaves (fit_rows()): a whole table fits without scrolling at 1366x768 and up.
#
# Under the rows, first what is left (FEAT.435, the review page 5): the sessions the teacher still gives and the chosen
# row's used of most with what is left of it; then Practise once and Practise [N], N a number field set to what is left
# of the chosen row (the primary, rightmost). With less room than HudStyle.NARROW_WIDTH (fit_room()) the difficulty and
# advice columns fold away, the name and knowledge stay, and the chosen row's difficulty and advice stand on a details
# line under the rows.
#
# Practise asks for `guild.practise` with `times` 1 to 100; MMapper sends each `prac <name>`
# and stops on a refusal, when the sessions run out or when used reaches most. Each practice it
# reads (MMapper.Guild.Practised) updates its row and the sessions left in place, with no second
# `prac`. A row whose advice says the teacher has no more to give, or whose sessions are all used,
# is done and has no button. Several teachers in one room answer one table each and become tabs.
#
# Not built: Train on/off, which wants the general table's `*` markers (MMapper.Char.Skills) and a
# `train` action the protocol does not have yet.

## The widths of a line's columns, in pixels: the name, the knowledge (its word and the percentage), the sessions,
## the difficulty and the advice, which takes what is left and is cut.
const NAME_WIDTH: float = 150.0
const WORD_WIDTH: float = 64.0
const PCT_WIDTH: float = 38.0
const SESSIONS_WIDTH: float = 44.0
const DIFFICULTY_WIDTH: float = 66.0
const ADVICE_WIDTH: float = 170.0
## What the window takes beside its rows -- the title, the heading, the buttons with the sessions, the footer and the
## panel's margins -- and what is left free above and below it, for fit_rows() to give the rows the rest of the
## screen's height. A constant, measured: the footer's wrapping lines report a tall least height before they are laid out.
const CHROME: float = 194.0
## The details line's height, taken from the rows when it shows (narrow).
const DETAILS_HEIGHT: float = 32.0
## The most practices one request asks for (the protocol's `times`, 1-100).
const MOST_TIMES: int = 100
const SCREEN_MARGIN: float = 24.0
## The least the rows are given, for a table of one line or none.
const LEAST_ROWS: float = 40.0

var keeper: String = ""
## The teacher whose table is shown.
var teacher: String = ""
var chosen: String = ""
var tabs := HBoxContainer.new()
var sessions := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.TEXT)
## The chosen row's figures: used of most and what is left of it.
var picked := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The chosen row's difficulty and advice, while the narrow layout folds their columns away.
var details := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var narrowed: bool = false
## The headings over the columns that fold away when narrow.
var folding_heads: Array[Label] = []
var rows_box := VBoxContainer.new()
var scroll := ScrollContainer.new()
## The note in place of the rows while there are none; made by rebuild() when it is shown.
var empty_note: Label = null
## Practise [N] asks before spending more than one session (FIX.772 G1): the N it asks about, 0 when not asking.
var asking_times: int = 0
## How many practices Practise [N] asks for: typed in, so it takes the keyboard as a search field does.
var count_field := SpinBox.new()
var many_button := small_button("Practise 1", HudStyle.SMALL_SIZE, &"primary")
## Row name (lower case) -> {pick, word, knowledge, figures, difficulty, advice, button, done}.
var row_controls: Dictionary = {}

func _init() -> void:
	super()
	name = "GuildWindow"
	tabs.add_theme_constant_override("separation", 4)
	tabs.visible = false
	column.add_theme_constant_override("separation", 4)
	column.add_child(tabs)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	for heading: Array in [["Skill or spell", NAME_WIDTH], ["Knowledge", WORD_WIDTH + PCT_WIDTH + 6.0],
			["Sessions", SESSIONS_WIDTH], ["Difficulty", DIFFICULTY_WIDTH], ["Advice", ADVICE_WIDTH]]:
		var label := HudStyle.label(str(heading[0]), HudStyle.TINY_SIZE, HudStyle.DIM)
		label.custom_minimum_size = Vector2(float(heading[1]), 0)
		head.add_child(label)
		if str(heading[0]) in ["Difficulty", "Advice"]:
			folding_heads.append(label)
	column.add_child(head)
	scroll.custom_minimum_size = Vector2(0, LEAST_ROWS)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_box.add_theme_constant_override("separation", 1)
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows_box)
	column.add_child(scroll)
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.visible = false
	column.add_child(details)
	# What is left first (the teacher's sessions, the chosen row's), then the buttons, the primary rightmost.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	column.add_child(actions)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sessions.name = "SessionsLeft"
	picked.name = "Picked"
	picked.clip_text = true
	picked.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(sessions)
	left.add_child(picked)
	actions.add_child(left)
	count_field.name = "PractiseCount"
	count_field.min_value = 1
	count_field.max_value = MOST_TIMES
	count_field.step = 1
	count_field.rounded = true
	count_field.custom_minimum_size = Vector2(56, 0)
	count_field.get_line_edit().add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	count_field.value_changed.connect(func(_value: float) -> void:
		asking_times = 0
		name_many())
	actions.add_child(count_field)
	many_button.name = "PractiseMany"
	many_button.pressed.connect(press_many)
	actions.add_child(many_button)
	add_footer()

func bind(trade_state: TradeState) -> void:
	super(trade_state)
	state.teacher_changed.connect(func() -> void:
		if visible:
			if teacher.is_empty() or not state.teachers.has(teacher):
				teacher = matching_teacher()
			rebuild())
	state.practised.connect(on_practised)
	# The general table's knowledge words may come after the teacher's.
	state.skills_changed.connect(func() -> void:
		if visible:
			for row: Dictionary in table_of_teacher().get("rows", []):
				update_row(row)
			show_picked())

func open_for(who: String) -> void:
	keeper = who
	chosen = ""
	reset_footer()
	teacher = matching_teacher()
	visible = true
	rebuild()
	say_support()

## The teacher of the keeper clicked, among those who answered; else the last who did.
func matching_teacher() -> String:
	if state == null or state.teachers.is_empty():
		return ""
	var wanted: String = keeper.to_lower()
	for name_of: String in state.teachers:
		var lower: String = name_of.to_lower()
		if not wanted.is_empty() and not lower.is_empty() and (wanted.contains(lower) or lower.contains(wanted)):
			return name_of
	return state.last_teacher

func table_of_teacher() -> Dictionary:
	return state.teachers.get(teacher, {}) if state != null else {}

func rebuild() -> void:
	var table: Dictionary = table_of_teacher()
	var kind: String = str(table.get("kind", ""))
	var who: String = teacher if not teacher.is_empty() else keeper
	title.text = ("%s teaches %s" % [who, kind]) if not kind.is_empty() else (who if not who.is_empty() else "Guild")
	rebuild_tabs()
	show_sessions(int(table.get("sessions_left", -1)))
	for child: Node in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	row_controls.clear()
	var rows: Array = table.get("rows", [])
	if rows.is_empty():
		empty_note = HudStyle.label("The teacher's table has not come yet." if state == null or state.teachers.is_empty()
			else "Nothing to teach.", HudStyle.SMALL_SIZE, HudStyle.DIM)
		rows_box.add_child(empty_note)
	var groups: Array[String] = kinds_of(rows)
	for kind_of: String in groups:
		if groups.size() > 1:
			var heading := HudStyle.label(kind_of.capitalize() if not kind_of.is_empty() else "Others", HudStyle.TINY_SIZE, HudStyle.TITLE)
			heading.name = "Group" + kind_of.capitalize().replace(" ", "")
			rows_box.add_child(heading)
		for row: Dictionary in rows:
			if str(row.get("kind", "")) == kind_of:
				add_row(row)
	show_picked()
	update_buttons()
	fit_rows()

## The kinds of row a table holds, in the order shown: skills, then spells, then any other.
static func kinds_of(rows: Array) -> Array[String]:
	var found: Array[String] = []
	for row: Variant in rows:
		var kind_of: String = str((row as Dictionary).get("kind", "")) if row is Dictionary else ""
		if kind_of not in found:
			found.append(kind_of)
	var order: Array[String] = ["skills", "spells"]
	found.sort_custom(func(a: String, b: String) -> bool:
		var left: int = order.find(a) if a in order else order.size()
		var right: int = order.find(b) if b in order else order.size()
		return left < right if left != right else a < b)
	return found

## Gives the rows the height they need, as much as `screen` (the window's height, by default) leaves beside the
## window's other parts (CHROME): a whole table of about thirty lines without a scroll at 1366x768, more on a larger
## screen, a scroll only past that.
func fit_rows(screen: float = -1.0) -> void:
	var wanted: float = rows_box.get_combined_minimum_size().y
	if screen <= 0.0:
		screen = get_viewport_rect().size.y if is_inside_tree() else 768.0
	var chrome: float = CHROME + (DETAILS_HEIGHT if details.visible else 0.0)
	scroll.custom_minimum_size.y = clampf(wanted, LEAST_ROWS, maxf(screen - chrome - SCREEN_MARGIN, LEAST_ROWS))
	reset_size()

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()): with less than
## HudStyle.NARROW_WIDTH the difficulty and advice columns fold away and the chosen row's stand on the details line;
## the name and the knowledge always show (FEAT.435).
func fit_room(room: Vector2) -> void:
	var narrow_now: bool = room.x < HudStyle.NARROW_WIDTH
	if narrow_now == narrowed:
		return
	narrowed = narrow_now
	for label: Label in folding_heads:
		label.visible = not narrowed
	for key: String in row_controls:
		fold_row(row_controls[key])
	show_picked()
	fit_rows()

## A line's difficulty and advice columns, shown wide and folded away narrow.
func fold_row(controls: Dictionary) -> void:
	(controls["difficulty"] as Label).visible = not narrowed
	(controls["advice"] as Label).visible = not narrowed

func rebuild_tabs() -> void:
	for child: Node in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	var names: Array = state.teachers.keys() if state != null else []
	tabs.visible = names.size() > 1
	for name_of: Variant in names:
		var button := small_button(str(name_of) if not str(name_of).is_empty() else "Teacher", HudStyle.TINY_SIZE)
		button.toggle_mode = true
		button.button_pressed = str(name_of) == teacher
		button.pressed.connect(func() -> void:
			teacher = str(name_of)
			chosen = ""
			rebuild())
		tabs.add_child(button)

func add_row(row: Dictionary) -> void:
	var name_of: String = str(row["name"])
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var pick := Button.new()
	HudStyle.bare_button(pick, name_of, HudStyle.SMALL_SIZE)
	pick.toggle_mode = true
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	pick.clip_text = true
	pick.pressed.connect(func() -> void: choose(name_of))
	line.add_child(pick)
	var word := column_label(WORD_WIDTH, HudStyle.TEXT)
	line.add_child(word)
	var knowledge := column_label(PCT_WIDTH, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	line.add_child(knowledge)
	var figures := column_label(SESSIONS_WIDTH, HudStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	line.add_child(figures)
	var difficulty := column_label(DIFFICULTY_WIDTH, HudStyle.DIM)
	difficulty.text = str(row.get("difficulty", ""))
	line.add_child(difficulty)
	var advice := column_label(ADVICE_WIDTH, HudStyle.DIM)
	advice.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	advice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(advice)
	var button := Button.new()
	HudStyle.soft_button(button, "Practise", HudStyle.TINY_SIZE)
	button.pressed.connect(func() -> void: practise(name_of, 1))
	line.add_child(button)
	var done := HudStyle.label("(done)", HudStyle.TINY_SIZE, HudStyle.DIM)
	line.add_child(done)
	rows_box.add_child(line)
	row_controls[name_of.to_lower()] = {"pick": pick, "word": word, "knowledge": knowledge, "figures": figures,
		"difficulty": difficulty, "advice": advice, "button": button, "done": done}
	fold_row(row_controls[name_of.to_lower()])
	update_row(row)

## One column of a line: a label of the small size, as wide as its column, cut where its words are longer.
static func column_label(width: float, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := HudStyle.label("", HudStyle.SMALL_SIZE, colour)
	label.custom_minimum_size = Vector2(width, 0)
	label.horizontal_alignment = align
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

## MUME's knowledge word for a skill or spell, from the general `prac` table (MMapper.Char.Skills: "Bad",
## "Average"), or "" where it has not come or does not name it.
func knowledge_word(name_of: String) -> String:
	if state == null:
		return ""
	var rows: Variant = state.skills.get("rows", [])
	if not rows is Array:
		return ""
	for row: Variant in rows:
		if row is Dictionary and str((row as Dictionary).get("name", "")).to_lower() == name_of.to_lower():
			return str((row as Dictionary).get("knowledge", "")).strip_edges()
	return ""

## Draws one row from its figures, in place.
func update_row(row: Dictionary) -> void:
	var controls: Dictionary = row_controls.get(str(row["name"]).to_lower(), {})
	if controls.is_empty():
		return
	var used: int = int(row.get("used", -1))
	var most: int = int(row.get("most", -1))
	(controls["figures"] as Label).text = "%s/%s" % [str(used) if used >= 0 else "—", str(most) if most >= 0 else "—"]
	var pct: int = int(row.get("knowledge_pct", -1))
	(controls["knowledge"] as Label).text = "%d%%" % pct if pct >= 0 else "—"
	(controls["word"] as Label).text = knowledge_word(str(row["name"]))
	(controls["advice"] as Label).text = str(row.get("advice", ""))
	var finished: bool = TradeState.row_done(row)
	(controls["done"] as Label).visible = finished
	(controls["button"] as Button).set_meta("done", finished)

func show_sessions(left: int) -> void:
	sessions.text = "Sessions left: %s" % (str(left) if left >= 0 else "—")

func choose(name_of: String) -> void:
	chosen = name_of
	for key: String in row_controls:
		(row_controls[key]["pick"] as Button).button_pressed = key == name_of.to_lower()
	# One session to begin with (FIX.772 G1: the count was all that was left, so one click spent them all).
	count_field.set_value_no_signal(1)
	asking_times = 0
	name_many()
	show_picked()
	update_buttons()

## The teacher's row of the chosen skill or spell, or {}.
func chosen_row() -> Dictionary:
	if chosen.is_empty():
		return {}
	for row: Dictionary in table_of_teacher().get("rows", []):
		if str(row["name"]).to_lower() == chosen.to_lower():
			return row
	return {}

## How many more practices `row` can take now: what is left of its most, no more than the sessions left; -1 when not known.
func practices_left(row: Dictionary) -> int:
	if row.is_empty():
		return -1
	var used: int = int(row.get("used", -1))
	var most: int = int(row.get("most", -1))
	var of_row: int = most - used if used >= 0 and most >= 0 else -1
	var of_teacher: int = int(table_of_teacher().get("sessions_left", -1))
	if of_row < 0:
		return of_teacher
	return mini(of_row, of_teacher) if of_teacher >= 0 else of_row

## Practise [N]'s words follow the number field; while it asks, they say what a second press spends.
func name_many() -> void:
	var times: int = int(count_field.value)
	if asking_times > 0:
		many_button.text = "Spend %d sessions? Press again" % asking_times
	else:
		many_button.text = "Practise once" if times == 1 else "Practise %d" % times

## Practise [N]: once at a press; more than once only at a second press, the first one asking.
func press_many() -> void:
	var times: int = int(count_field.value)
	if times > 1 and asking_times != times:
		asking_times = times
		name_many()
		return
	asking_times = 0
	name_many()
	practise(chosen, times)

## The chosen row's figures under the sessions left, and its difficulty and advice on the details line when narrow.
func show_picked() -> void:
	var row: Dictionary = chosen_row()
	if row.is_empty():
		picked.text = "Pick a skill or spell to practise." if not row_controls.is_empty() else ""
		details.visible = false
		return
	var used: int = int(row.get("used", -1))
	var most: int = int(row.get("most", -1))
	var left: int = practices_left(row)
	picked.text = "%s: %s of %s sessions%s" % [str(row["name"]), str(used) if used >= 0 else "—", str(most) if most >= 0 else "—",
		(", %d more now" % left) if left >= 0 and not TradeState.row_done(row) else (", done" if TradeState.row_done(row) else "")]
	var parts: PackedStringArray = []
	for part: String in [str(row.get("difficulty", "")), str(row.get("advice", ""))]:
		if not part.strip_edges().is_empty():
			parts.append(part.strip_edges())
	details.text = "%s: %s." % [str(row["name"]), ". ".join(parts)] if not parts.is_empty() else ""
	details.visible = narrowed and not details.text.is_empty()

func practise(name_of: String, times: Variant) -> String:
	if name_of.is_empty():
		return ""
	return ask("guild.practise", {"name": name_of, "times": times})

## A practice MMapper read: its row and the sessions left change in place; a refusal (not standing)
## goes to the status line.
func on_practised(result: Dictionary) -> void:
	if not visible:
		return
	if result.has("refused"):
		keeper_said("", str(result["refused"]), true)
		return
	if str(result.get("teacher", teacher)) != teacher:
		return
	for row: Dictionary in table_of_teacher().get("rows", []):
		if str(row["name"]).to_lower() == str(result.get("name", "")).to_lower():
			update_row(row)
	show_sessions(int(table_of_teacher().get("sessions_left", -1)))
	show_picked()
	var pct: int = TradeState.whole(result.get("knowledge_pct", -1))
	words.text = "%s: %s of %s sessions taken%s." % [str(result.get("name", "")), str(result.get("used", "—")),
		str(result.get("most", "—")), (", knowledge %d%%" % pct) if pct >= 0 else ""]
	words.add_theme_color_override("font_color", HudStyle.TEXT)
	words.visible = true
	update_buttons()

func row_finished(name_of: String) -> bool:
	var controls: Dictionary = row_controls.get(name_of.to_lower(), {})
	return controls.is_empty() or bool((controls["button"] as Button).get_meta("done", false))

func update_buttons() -> void:
	for key: String in row_controls:
		var button: Button = row_controls[key]["button"]
		enable(button, "guild.practise")
		if bool(button.get_meta("done", false)):
			button.visible = false
	var ok: bool = not chosen.is_empty() and not row_finished(chosen)
	enable(many_button, "guild.practise", ok)
	count_field.visible = many_button.visible
	count_field.editable = not many_button.disabled
