extends "res://src/runtime/hud/trade_window.gd"

# The trophies window (docs/current/session-and-protocol.md, "The inn dialog and the trophies window"): MUME's `trop` -- kills,
# knowledge and the name of each creature the character has killed -- as MMapper reads it
# (MMapper.Char.Trophies), in one table sorted by kills, knowledge or name (a click on a column's
# title; a second click turns the order round) and narrowed by a search typed here, which asks
# nobody. Refresh asks for `char.trophies`. Players (MUME's `#` names) are marked. The list is long,
# so it is the pager's main case: MMapper pages through it, and a list it could not finish says so.
#
# The search and the count stay whatever is shown; with no row to show the table gives way to a short line saying why
# (FEAT.435, the review page 5): nothing listed yet, no trophies, or nothing found for the search.
#
# Not built yet: the mob panel's (F7) button for the mob it shows, and the knowledge per mob there.

const COLUMNS: PackedStringArray = ["Kills", "Knowledge", "Name"]
const KEYS: PackedStringArray = ["kills", "knowledge_pct", "name"]

var search := search_field("Find a trophy…")
var refresh_button := small_button("Refresh")
var list := table(3)
var summary := HudStyle.label("", HudStyle.TINY_SIZE, HudStyle.DIM)
## The short line in place of the table while it has no row to show.
var empty_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The column sorted by (an index of KEYS) and whether the order is turned round.
var sort_column: int = 0
var descending: bool = true

func _init() -> void:
	super()
	name = "TrophiesWindow"
	custom_minimum_size = Vector2(480, 0)
	title.text = "Trophies"
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	column.add_child(tools)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_text: String) -> void: rebuild())
	tools.add_child(search)
	refresh_button.name = "RefreshButton"
	refresh_button.pressed.connect(func() -> void: ask("char.trophies"))
	tools.add_child(refresh_button)
	list.custom_minimum_size = Vector2(460, 360)
	for i: int in range(3):
		list.set_column_title(i, COLUMNS[i])
		list.set_column_expand(i, i == 2)
		list.set_column_custom_minimum_width(i, [60, 80, 260][i])
	list.column_title_clicked.connect(func(index: int, _button: int) -> void: sort_by(index))
	column.add_child(list)
	empty_line.name = "EmptyLine"
	empty_line.visible = false
	column.add_child(empty_line)
	column.add_child(summary)
	add_footer()

func bind(trade_state: TradeState) -> void:
	super(trade_state)
	state.trophies_changed.connect(func() -> void:
		if visible:
			rebuild())

func open() -> void:
	reset_footer()
	visible = true
	rebuild()
	say_support()

## Sorts by column `index`; the same column again turns the order round. Names go A to Z first,
## figures highest first.
func sort_by(index: int) -> void:
	if index == sort_column:
		descending = not descending
	else:
		sort_column = index
		descending = KEYS[index] != "name"
	rebuild()

## The rows as shown: narrowed by the search, sorted.
func shown_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var wanted: String = search.text.strip_edges().to_lower()
	for row: Dictionary in (state.trophies.get("rows", []) if state != null else []):
		if wanted.is_empty() or str(row["name"]).to_lower().contains(wanted):
			rows.append(row)
	var key: String = KEYS[sort_column]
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
	list.clear()
	var root: TreeItem = list.create_item()
	var rows: Array[Dictionary] = shown_rows()
	for row: Dictionary in rows:
		var item: TreeItem = list.create_item(root)
		var pct: int = int(row["knowledge_pct"])
		item.set_text(0, str(row["kills"]))
		item.set_text(1, "%d%%" % pct if pct >= 0 else "—")
		item.set_text(2, str(row["name"]) + ("  (player)" if bool(row["player"]) else ""))
		item.set_text_alignment(0, HORIZONTAL_ALIGNMENT_RIGHT)
		item.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
		for i: int in range(3):
			item.set_custom_color(i, HudStyle.DIM if bool(row["player"]) and i == 2 else HudStyle.TEXT)
	for i: int in range(3):
		list.set_column_title(i, COLUMNS[i] + ((" ▾" if descending else " ▴") if i == sort_column else ""))
	var all: Array = state.trophies.get("rows", []) if state != null else []
	list.visible = not rows.is_empty()
	empty_line.visible = rows.is_empty()
	empty_line.text = empty_words(all.size())
	summary.visible = not (state == null or state.trophies.is_empty())
	if not summary.visible:
		summary.text = ""
	else:
		summary.text = "%d trophies%s%s" % [all.size(), (", %d shown" % rows.size()) if rows.size() != all.size() else "",
			"; the list was cut short, Refresh to try again" if not bool(state.trophies.get("complete", true)) else ""]
	update_buttons()

## Why no row shows, in a short line: nothing listed yet, no trophies, or none matching the search.
func empty_words(listed: int) -> String:
	if state == null or state.trophies.is_empty():
		return "No trophies listed yet: Refresh asks MUME."
	if listed == 0:
		return "No trophies yet."
	return "No trophy matches \"%s\"." % search.text.strip_edges()

## The names in the order shown, for the tests.
func shown_names() -> PackedStringArray:
	var names: PackedStringArray = []
	var root: TreeItem = list.get_root()
	if root != null:
		for item: TreeItem in root.get_children():
			names.append(item.get_text(2))
	return names

func update_buttons() -> void:
	enable(refresh_button, "char.trophies")
