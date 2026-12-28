extends "res://src/runtime/hud/trade_window.gd"

# The trophies window (docs/current/session-and-protocol.md, "The inn dialog and the trophies window"): MUME's `trop` --
# the name, kills and knowledge of each creature the character has killed -- as MMapper reads it (MMapper.Char.Trophies),
# a size class List (WindowPlace.fit()) of ListRows under one HudStyle.list_head() (docs/current/ui-style.md 9; the Fable
# review of 2026-12-03, T1-T4): the name first, the kills, the knowledge as a Meter. A click on a column's head sorts by
# it (again turns the order round); the search and the Players chip narrow it and ask nobody. Refresh, in the head,
# asks for `char.trophies` and waits (HudStyle.pending()) while it is asked. Players (MUME's `#` names) are marked "●".
# The list is long, so it is the pager's main case: MMapper pages through it, and a list it could not finish says so
# beside Refresh ("List cut short", `warning`).
#
# The search and the count (under the list, TINY dim) stay whatever is shown; with no row to show the list gives way to
# a short line saying why (guide 8.8): nothing listed yet, no trophies, or nothing found for the search.
#
# Not built yet: the mob panel's (F7) button for the mob it shows, and the knowledge per mob there.

## The list's columns (guide 9.2; the Fable review of 2026-12-03, T1): the name first and expanding, then the kills,
## right-aligned, then the knowledge as a meter with its percent.
const COLUMNS: Array[Dictionary] = [
	{"title": "Name", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"name"},
	{"title": "Kills", "width": 48.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "sort_key": &"kills"},
	{"title": "Knowledge", "width": 112.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"knowledge_pct"},
]
## The mark before a player's name (T3; guide 11.1 allows "●").
const PLAYER_MARK: String = "●"

var search := search_field("Find a trophy…")
## Players only (T3): a filter chip beside the search, local like it.
var players_chip := small_button("Players")
## Refresh in the head, where every list window has it (T4, P3).
var refresh_button := small_button("Refresh")
## "Cut short" beside Refresh, in `warning`, while MUME's list did not come whole (T2).
var cut_note := HudStyle.text("List cut short", HudStyle.TINY_SIZE, &"warning")
var list_head: ListRow.Head = HudStyle.list_head(COLUMNS) as ListRow.Head
var rows_box := VBoxContainer.new()
## The list's scrolling body (HudStyle.scroll_body()): WindowPlace gives it the rows' height, up to the class's share.
var list: ScrollContainer = null
## The count under the list, TINY dim (guide 9.6): "212 trophies, 9 shown".
var summary := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The short line in place of the list while it has no row to show.
var empty_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The column sorted by (a sort_key of COLUMNS) and whether the order is turned round.
var sorted_by: StringName = &"kills"
var descending: bool = true

func _init() -> void:
	super()
	HeldNodes.own(self)
	name = "TrophiesWindow"
	WindowPlace.fit(self, &"list")
	title.text = "Trophies"
	cut_note.name = "CutNote"
	cut_note.visible = false
	refresh_button.name = "RefreshButton"
	refresh_button.pressed.connect(func() -> void: ask("char.trophies"))
	for part: Control in [cut_note, refresh_button]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(part)
		head_row.move_child(part, close_button.get_index())
	var tools := HBoxContainer.new()
	tools.name = "Tools"
	tools.add_theme_constant_override("separation", HudStyle.GAP)
	column.add_child(tools)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_text: String) -> void: rebuild())
	tools.add_child(search)
	players_chip.name = "PlayersChip"
	players_chip.toggle_mode = true
	players_chip.toggled.connect(func(_on: bool) -> void: rebuild())
	tools.add_child(players_chip)
	list_head.sort.connect(sort_by)
	list_head.set_sorted(sorted_by, descending)
	column.add_child(list_head)
	rows_box.name = "Rows"
	rows_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	list = HudStyle.scroll_body(rows_box)
	column.add_child(list)
	empty_line.name = "EmptyLine"
	empty_line.visible = false
	column.add_child(empty_line)
	summary.name = "Count"
	column.add_child(summary)
	add_footer()

func bind(trade_state: TradeState) -> void:
	super(trade_state)
	state.trophies_changed.connect(func() -> void:
		if visible:
			rebuild())

func open() -> void:
	reset_footer()
	if visible:
		on_shown()
	visible = true

## Shown by any path: the list or its empty-state line, Refresh in the head (TradeWindow.on_shown()).
func on_shown() -> void:
	rebuild()
	say_support()

## Sorts by the column `key` (a sort_key of COLUMNS); the same column again turns the order round. Names go A to Z
## first, figures highest first.
func sort_by(key: StringName) -> void:
	if key == sorted_by:
		descending = not descending
	else:
		sorted_by = key
		descending = key != &"name"
	list_head.set_sorted(sorted_by, descending)
	rebuild()

## The rows as shown: narrowed by the search and the Players chip, sorted.
func shown_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var wanted: String = search.text.strip_edges().to_lower()
	for row: Dictionary in (state.trophies.get("rows", []) if state != null else []):
		if players_chip.button_pressed and not bool(row["player"]):
			continue
		if wanted.is_empty() or str(row["name"]).to_lower().contains(wanted):
			rows.append(row)
	var key: String = String(sorted_by)
	var down: bool = descending
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a[key] == b[key]:
			return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
		if key == "name":
			var before: bool = str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
			return not before if down else before
		return int(a[key]) > int(b[key]) if down else int(a[key]) < int(b[key]))
	return rows

func rebuild() -> void:
	for child: Node in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = shown_rows()
	for at: int in rows.size():
		rows_box.add_child(make_row(rows[at], at))
	var all: Array = state.trophies.get("rows", []) if state != null else []
	list_head.visible = not rows.is_empty()
	show_answer_state()
	summary.visible = not (state == null or state.trophies.is_empty())
	summary.text = ("%d trophies%s" % [all.size(), (", %d shown" % rows.size()) if rows.size() != all.size() else ""]) \
		if summary.visible else ""
	cut_note.visible = summary.visible and not bool(state.trophies.get("complete", true))
	update_buttons()

func show_answer_state() -> void:
	var all: Array = state.trophies.get("rows", []) if state != null else []
	ActionReceipt.show_empty(list, empty_line, shown_rows().is_empty(), empty_words(all.size()))

## One trophy's row: the name (a player's after the mark), the kills, the knowledge as a meter.
func make_row(row: Dictionary, at: int) -> ListRow:
	var player: bool = bool(row["player"])
	var named := HBoxContainer.new()
	named.name = "Name"
	named.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	if player:
		var mark := HudStyle.text(PLAYER_MARK, HudStyle.TINY_SIZE, &"text_dim")
		mark.name = "PlayerMark"
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		named.add_child(mark)
	var words := HudStyle.text(str(row["name"]), HudStyle.SMALL_SIZE, &"title")
	words.name = "Words"
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.add_child(words)
	var meter := Meter.new(&"accent")
	var pct: int = int(row["knowledge_pct"])
	if pct >= 0:
		meter.set_percent(pct)
	else:
		meter.set_value(0.0, 0.0)
		meter.figures.text = "—"
	var line := ListRow.new([named, str(row["kills"]), meter], COLUMNS)
	line.index = at
	line.set_meta(&"trophy", str(row["name"]))
	line.picked.connect(func(picked: ListRow) -> void:
		for other: Node in rows_box.get_children():
			if other is ListRow:
				(other as ListRow).set_picked(other == picked))
	return line

## Why no row shows, in a short line naming the way out (guide 8.8): nothing listed yet, no trophies, or none matching.
func empty_words(listed: int) -> String:
	if state == null or state.trophies.is_empty():
		# The way out is named only while it can be taken: offline or while asking, Refresh in the head is off and the
		# line saying "Refresh" beside it read as a second, dim Refresh (FIX.857 point 13).
		var can_ask: bool = state != null and state.offers("char.trophies") and not pending("char.trophies")
		return list_words("char.trophies", "No trophies listed yet · Refresh" if can_ask else "No trophies listed yet",
			"No trophies listed yet", "MUME gave no list of trophies", "The trophies did not come")
	if listed == 0:
		return "No trophies yet"
	if players_chip.button_pressed and search.text.strip_edges().is_empty():
		return "No player among the trophies"
	return "No trophy matches \"%s\"" % search.text.strip_edges()

## The names in the order shown, for the tests (a player's after the mark: "● Balin").
func shown_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for line: Node in rows_box.get_children():
		if line is ListRow:
			names.append(("%s " % PLAYER_MARK if line.find_child("PlayerMark", true, false) != null else "") + str(line.get_meta(&"trophy")))
	return names

func update_buttons() -> void:
	HudStyle.pending(refresh_button, false)
	enable(refresh_button, "char.trophies")
	if status.is_pending():
		HudStyle.pending(refresh_button, true)
