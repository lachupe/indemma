extends "res://src/runtime/hud/trade_window.gd"

# The guild window (docs/current/session-and-protocol.md, "The guild window"): the teacher's table MUME's `prac`
# gives beside a guildmaster, as MMapper reads it (MMapper.Guild.Teacher) -- the sessions left, and one row per skill or
# spell, all in MUME's own words. A size class List (WindowPlace.fit(), docs/current/ui-style.md 8.2); the rows are
# ListRows under one HudStyle.list_head() (guide 9.1-9.3; the Fable review of 2026-12-03, G1-G4):
#
#   Skill or spell | Knowledge (MUME's word where the general table gave one) | the teacher's percentage as a Meter |
#   Sessions "used / most", right-aligned.
#
# A teacher's skills and his spells are two groups, each under its heading, the skills first; a click on a column's
# head sorts each group by it (again turns the order round). The sessions the teacher still gives are a tile in the
# window's head (G3); several teachers in one room are a TabBar under it (G4). Picking a row shows its facts under the
# list (the difficulty and the teacher's advice, sentences rather than columns: G2), and the foot holds the one action
# (G1): the count and "Practise N · Name", the primary; a double click on a row practises it once. A row whose advice
# says the teacher has no more to give, or whose sessions are all used, is done: dim, and Practise waits.
#
# Practise asks for `guild.practise` with `times` 1 to 100; MMapper sends each `prac <name>` and stops on a refusal,
# when the sessions run out or when used reaches most. Practise N past one asks first (FIX.772 G1). Each practice it
# reads (MMapper.Guild.Practised) updates its row and the sessions left in place, with no second `prac`.
#
# Not built: Train on/off, which wants the general table's `*` markers (MMapper.Char.Skills) and a
# `train` action the protocol does not have yet.

## The list's columns (guide 9.2): the name expands, the others as wide as their widest value.
const COLUMNS: Array[Dictionary] = [
	{"title": "Skill or spell", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"name"},
	{"title": "Knowledge", "width": 72.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"word"},
	{"title": "Teacher's %", "width": 104.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"pct"},
	{"title": "Sessions", "width": 56.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "sort_key": &"sessions"},
]
const SkillCell = preload("res://src/runtime/hud/skill_cell.gd")

signal slot_requested(entry_name: String, at: Vector2)

## The most practices one request asks for (the protocol's `times`, 1-100).
const MOST_TIMES: int = 100

var keeper: String = ""
var icons := HudIcons.new()
var slot_of: Callable
## The teacher whose table is shown.
var teacher: String = ""
var chosen: String = ""
## The teachers who answered, one tab each (G4), in the order of `teacher_names`.
var tabs := TabBar.new()
var teacher_names: Array[String] = []
## The sessions the teacher still gives, a tile in the head (G3).
var sessions_tile: Control = HudStyle.tile("sessions", "—")
var list_head: ListRow.Head = HudStyle.list_head(COLUMNS) as ListRow.Head
var rows_box := VBoxContainer.new()
var body: ScrollContainer = null
## The picked row's facts under the list (G2, G3), or the hint to pick one.
var details := VBoxContainer.new()
var hint := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The note in place of the rows while there are none; made by rebuild() when it is shown.
var empty_note: Label = null
## The column the groups are sorted by (&"" the teacher's order) and whether it is turned round.
var sorted_by: StringName = &""
var descending: bool = false
## Practise [N] asks before spending more than one session (FIX.772 G1): the N it asks about, 0 when not asking.
var asking_times: int = 0
## How many practices Practise [N] asks for: typed in, so it takes the keyboard as a search field does.
var count_field := SpinBox.new()
## The one action (G1): "Practise N · Name", the primary, rightmost in the foot.
var many_button := small_button("Practise", HudStyle.SMALL_SIZE, &"primary")
## Row name (lower case) -> {row (ListRow), word, meter, figures}.
var row_controls: Dictionary = {}

func _init() -> void:
	super()
	name = "GuildWindow"
	WindowPlace.fit(self, &"list")
	sessions_tile.name = "SessionsLeft"
	head_row.add_child(sessions_tile)
	head_row.move_child(sessions_tile, title.get_index() + 1)
	tabs.name = "Tabs"
	tabs.visible = false
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.tab_changed.connect(func(index: int) -> void:
		if index >= 0 and index < teacher_names.size() and teacher_names[index] != teacher:
			teacher = teacher_names[index]
			chosen = ""
			rebuild())
	column.add_child(tabs)
	(list_head as ListRow.Head).sort.connect(sort_by)
	column.add_child(list_head)
	rows_box.name = "Rows"
	rows_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	body = HudStyle.scroll_body(rows_box)
	column.add_child(body)
	details.name = "Details"
	details.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(details)
	hint.name = "Hint"
	# Parented here, never later: a member Control left out of the tree until first used leaks when it never is.
	hint.visible = false
	details.add_child(hint)
	count_field.name = "PractiseCount"
	count_field.min_value = 1
	count_field.max_value = MOST_TIMES
	count_field.step = 1
	count_field.rounded = true
	count_field.get_line_edit().add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	count_field.value_changed.connect(func(_value: float) -> void:
		asking_times = 0
		name_many())
	many_button.name = "PractiseMany"
	many_button.pressed.connect(press_many)
	add_footer([many_button] as Array[Button])
	foot.add_child(count_field)
	foot.move_child(count_field, many_button.get_index())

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
	empty_note = null
	if rows.is_empty():
		empty_note = HudStyle.text(empty_words(), HudStyle.SMALL_SIZE, &"text_dim")
		empty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_note.name = "EmptyNote"
		rows_box.add_child(empty_note)
	list_head.visible = not rows.is_empty()
	var groups: Array[String] = kinds_of(rows)
	for kind_of: String in groups:
		if groups.size() > 1:
			var heading := HudStyle.text((kind_of if not kind_of.is_empty() else "others").to_upper(), HudStyle.TINY_SIZE, &"text_dim")
			heading.name = "Group" + kind_of.capitalize().replace(" ", "")
			rows_box.add_child(heading)
		var index: int = 0
		for row: Dictionary in sorted_rows(rows, kind_of):
			add_row(row, index)
			index += 1
	show_picked()
	update_buttons()

func empty_words() -> String:
	if not table_of_teacher().is_empty():
		return "Nothing to teach."
	return list_words("guild.list", "No practice table asked yet", "Asking the teacher…",
		"No teacher answered here", "No teacher's table came")

func show_answer_state() -> void:
	if empty_note != null:
		empty_note.text = empty_words()

## The rows of one kind in the order shown: the teacher's, or sorted by `sorted_by` (names A to Z first, figures
## highest first).
func sorted_rows(rows: Array, kind_of: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Variant in rows:
		if row is Dictionary and str((row as Dictionary).get("kind", "")) == kind_of:
			found.append(row)
	if sorted_by == &"":
		return found
	var key: StringName = sorted_by
	var down: bool = descending
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: Variant = sort_value(a, key)
		var y: Variant = sort_value(b, key)
		if x == y:
			return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
		if x is String:
			var before: bool = str(x).naturalnocasecmp_to(str(y)) < 0
			return not before if down else before
		return float(x) > float(y) if down else float(x) < float(y))
	return found

func sort_value(row: Dictionary, key: StringName) -> Variant:
	match key:
		&"pct":
			return float(row.get("knowledge_pct", -1))
		&"sessions":
			return float(row.get("used", -1))
		&"word":
			var band: Array = KnownSkills.band(knowledge_word(str(row["name"])))
			return float(band[0]) if not band.is_empty() else -1.0
	return str(row.get("name", ""))

## A click on a column's head: sorts by it; the same head again turns the order round.
func sort_by(key: StringName) -> void:
	if key == sorted_by:
		descending = not descending
	else:
		sorted_by = key
		descending = key != &"name"
	(list_head as ListRow.Head).set_sorted(sorted_by, descending)
	rebuild()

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

func rebuild_tabs() -> void:
	teacher_names.clear()
	if state != null:
		for name_of: Variant in state.teachers.keys():
			teacher_names.append(str(name_of))
	# Building the tabs again is not the player's pick.
	tabs.set_block_signals(true)
	tabs.clear_tabs()
	for name_of: String in teacher_names:
		tabs.add_tab(name_of if not name_of.is_empty() else "Teacher")
	tabs.visible = teacher_names.size() > 1
	if teacher_names.has(teacher):
		tabs.current_tab = teacher_names.find(teacher)
	tabs.set_block_signals(false)

func add_row(row: Dictionary, index: int) -> void:
	var name_of: String = str(row["name"])
	var meter := Meter.new(&"accent")
	var named := SkillCell.new(name_of, "", icons.texture(name_of.to_lower()), int(slot_of.call(name_of)) if slot_of.is_valid() else 0)
	named.slot_requested.connect(slot_requested.emit)
	var line := ListRow.new([named, "", meter, ""], COLUMNS)
	line.name = "Row" + name_of.capitalize().replace(" ", "")
	line.index = index
	line.picked.connect(func(_row: ListRow) -> void: choose(name_of))
	line.activated.connect(func(_row: ListRow) -> void:
		choose(name_of)
		press_many())
	rows_box.add_child(line)
	var cells: Array[Control] = line.cells()
	row_controls[name_of.to_lower()] = {"row": line, "word": cells[1], "meter": meter, "figures": cells[3]}
	update_row(row)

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
	(controls["figures"] as Label).text = sessions_words(row)
	var pct: int = int(row.get("knowledge_pct", -1))
	var meter: Meter = controls["meter"]
	if pct >= 0:
		meter.set_percent(pct)
	else:
		meter.set_value(0.0, 0.0)
		meter.figures.text = "—"
	(controls["word"] as Label).text = knowledge_word(str(row["name"]))
	var finished: bool = TradeState.row_done(row)
	var line: ListRow = controls["row"]
	line.set_meta("done", finished)
	line.set_state(&"text_dim" if finished else &"")

## "used / most", a dash for what is not known.
static func sessions_words(row: Dictionary) -> String:
	var used: int = int(row.get("used", -1))
	var most: int = int(row.get("most", -1))
	return "%s / %s" % [str(used) if used >= 0 else "—", str(most) if most >= 0 else "—"]

func show_sessions(left: int) -> void:
	(sessions_tile.get_node(^"Figure") as Label).text = str(left) if left >= 0 else "—"
	(sessions_tile.get_node(^"Name") as Label).text = "session" if left == 1 else "sessions"

## The sessions left, as the head's tile shows them, for the tests: "11".
func sessions_left_words() -> String:
	return (sessions_tile.get_node(^"Figure") as Label).text

func choose(name_of: String) -> void:
	chosen = name_of
	for key: String in row_controls:
		(row_controls[key]["row"] as ListRow).set_picked(key == name_of.to_lower())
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

## Practise [N]'s words follow the number field and the picked row; while it asks, they say what a second press spends.
func name_many() -> void:
	var times: int = int(count_field.value)
	if asking_times > 0:
		many_button.text = "Spend %d sessions? Press again" % asking_times
	elif chosen.is_empty():
		many_button.text = "Practise"
	else:
		many_button.text = "Practise %d · %s" % [times, chosen]

## Practise [N]: once at a press; more than once only at a second press, the first one asking.
func press_many() -> void:
	if chosen.is_empty() or row_finished(chosen):
		return
	var times: int = int(count_field.value)
	if times > 1 and asking_times != times:
		asking_times = times
		name_many()
		return
	asking_times = 0
	name_many()
	practise(chosen, times)

## The picked row's facts under the list (G2, G3): its knowledge, sessions, difficulty and the teacher's advice; the hint
## to pick one while none is.
func show_picked() -> void:
	for child: Node in details.get_children():
		if child != hint:
			details.remove_child(child)
			child.queue_free()
	var row: Dictionary = chosen_row()
	hint.visible = row.is_empty() and not row_controls.is_empty()
	hint.text = "Pick a skill or spell to practise." if hint.visible else ""
	if row.is_empty():
		return
	var pct: int = int(row.get("knowledge_pct", -1))
	var word: String = knowledge_word(str(row["name"]))
	var left: int = practices_left(row)
	var finished: bool = TradeState.row_done(row)
	var pairs: Array = [["Knowledge", ("%s · " % word if not word.is_empty() else "") + (("%d %%" % pct) if pct >= 0 else "—")],
		["Sessions", sessions_words(row) + (" · done" if finished else (" · %d more now" % left) if left >= 0 else ""),
			&"text_dim" if finished else &"text"]]
	for pair: Array in [["Difficulty", "difficulty"], ["Advice", "advice"]]:
		var said: String = str(row.get(pair[1], "")).strip_edges()
		if not said.is_empty():
			pairs.append([pair[0], said])
	var facts: GridContainer = HudStyle.fact_rows(pairs)
	facts.name = "Facts"
	details.add_child(facts)

## The picked row's facts as "Key: value" lines, for the tests.
func picked_facts() -> Dictionary:
	var found: Dictionary = {}
	var facts: Node = details.get_node_or_null(^"Facts")
	if facts == null:
		return found
	var cells: Array[Node] = facts.get_children()
	for at: int in range(0, cells.size() - 1, 2):
		found[(cells[at] as Label).text] = (cells[at + 1] as Label).text
	return found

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
	words.add_theme_color_override("font_color", HudStyle.ink(null, &"text"))
	words.visible = true
	update_buttons()

func row_finished(name_of: String) -> bool:
	var controls: Dictionary = row_controls.get(name_of.to_lower(), {})
	return controls.is_empty() or bool((controls["row"] as ListRow).get_meta("done", false))

func update_buttons() -> void:
	var ok: bool = not chosen.is_empty() and not row_finished(chosen)
	enable(many_button, "guild.practise", ok)
	count_field.visible = many_button.visible
	count_field.editable = not many_button.disabled
