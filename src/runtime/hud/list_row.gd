class_name ListRow
extends PanelContainer

# The one list row (docs/current/ui-style.md 9.1-9.4; the Fable review of 2026-12-03, F5): every hand-built list in a
# window (character select, offline profiles, guild, loot, the shop's own lists) is made of these under one
# HudStyle.list_head() with the same `columns`. A row is LIST_ROW high, its cells SMALL; it lights `row_hover` under the
# pointer, `row_picked` with a 2 px `accent` bar at its left when picked; a click picks it (`picked`), a double click asks
# for the window's primary on it (`activated`). tests/list_row_smoke.gd holds the rules.
#
# `columns`: Array of {title: String, width: float (0 = expands), align: HorizontalAlignment, sort_key: StringName}.
# `cells`: one String or Control per column; a String becomes a SMALL label aligned as its column.

signal picked(row: ListRow)
signal activated(row: ListRow)

## The meta every row carries, so the tests find rows by it.
const ROW_GROUP: StringName = &"hud_list_row"
## The picked bar's width at the row's left edge.
const BAR: float = 2.0

var cells_box := HBoxContainer.new()
var is_picked: bool = false
var hovered: bool = false
## The state token of the row's state cell, or &"" (set_state()).
var state: StringName = &""
## The row's place in its list, for the alternate grounds.
var index: int = 0

func _init(cells: Array = [], columns: Array[Dictionary] = []) -> void:
	name = "ListRow"
	add_to_group(ROW_GROUP)
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.y = HudStyle.LIST_ROW
	cells_box.name = "Cells"
	cells_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells_box.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	add_child(cells_box)
	for at: int in cells.size():
		var column: Dictionary = columns[at] if at < columns.size() else {}
		cells_box.add_child(make_cell(cells[at], column))
	mouse_entered.connect(func() -> void:
		hovered = true
		paint())
	mouse_exited.connect(func() -> void:
		hovered = false
		paint())
	theme_changed.connect(paint)
	paint()

## A cell for `value` laid out as `column` says.
static func make_cell(value: Variant, column: Dictionary) -> Control:
	var cell: Control
	if value is Control:
		cell = value as Control
	else:
		var label := HudStyle.text(str(value), HudStyle.SMALL_SIZE, &"text")
		label.horizontal_alignment = int(column.get("align", HORIZONTAL_ALIGNMENT_LEFT)) as HorizontalAlignment
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell = label
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE if not cell is BaseButton else cell.mouse_filter
	var width: float = float(column.get("width", 0.0))
	if width > 0.0:
		cell.custom_minimum_size.x = width
		cell.size_flags_horizontal = Control.SIZE_FILL
	else:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.clip_contents = true
	return cell

## The row's cells, in column order.
func cells() -> Array[Control]:
	var all: Array[Control] = []
	for child: Node in cells_box.get_children():
		all.append(child as Control)
	return all

## Picks the row or takes the pick away; the list keeps one picked row (ListRow does not unpick its siblings).
func set_picked(on: bool) -> void:
	is_picked = on
	paint()

## Colours the row's words by a state token (guide 9.4: `good`, `partial`, `warning`, `text_dim`; &"" plain).
func set_state(token: StringName) -> void:
	state = token
	for cell: Control in cells():
		if cell is Label:
			HudStyle.tint(cell, token if token != &"" else &"text")

func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if press.double_click:
		activated.emit(self)
	else:
		picked.emit(self)

func paint() -> void:
	var box := StyleBoxFlat.new()
	box.content_margin_left = HudStyle.GAP
	box.content_margin_right = HudStyle.GAP
	box.set_corner_radius_all(2)
	if is_picked:
		box.bg_color = HudStyle.ink(self, &"row_picked")
		box.border_color = HudStyle.ink(self, &"accent")
		box.border_width_left = int(BAR)
	elif hovered:
		box.bg_color = HudStyle.ink(self, &"row_hover")
	elif index % 2 == 1:
		box.bg_color = Color(HudStyle.ink(self, &"text"), 0.04)
	else:
		box.bg_color = HudStyle.CLEAR
	add_theme_stylebox_override("panel", box)

## A list's head (HudStyle.list_head(), guide 9.2): TINY `text_dim` cells aligned as their columns, a rule under it in
## the window, a column with a sort_key pressable (hover by the theme), the sorted one bold with "▾" or "▴".
class Head extends HBoxContainer:
	signal sort(key: StringName)

	var columns: Array[Dictionary] = []
	var sorted_by: StringName = &""
	var descending: bool = false

	func _init(given: Array[Dictionary] = []) -> void:
		name = "ListHead"
		columns = given
		add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
		build()

	func build() -> void:
		for child: Node in get_children():
			remove_child(child)
			child.queue_free()
		for column: Dictionary in columns:
			var key: StringName = StringName(column.get("sort_key", &""))
			var words: String = str(column.get("title", ""))
			if key == sorted_by and key != &"":
				words += " ▴" if not descending else " ▾"
			var cell: Control
			if key != &"":
				var button := Button.new()
				HudStyle.bare_button(button, words, HudStyle.TINY_SIZE)
				button.alignment = int(column.get("align", HORIZONTAL_ALIGNMENT_LEFT)) as HorizontalAlignment
				HudStyle.tint(button, &"text_dim")
				button.pressed.connect(func() -> void: sort.emit(key))
				cell = button
			else:
				var label := HudStyle.text(words, HudStyle.TINY_SIZE, &"text_dim")
				label.horizontal_alignment = int(column.get("align", HORIZONTAL_ALIGNMENT_LEFT)) as HorizontalAlignment
				cell = label
			var width: float = float(column.get("width", 0.0))
			if width > 0.0:
				cell.custom_minimum_size.x = width
			else:
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			add_child(cell)

	## Shows `key` as the sorted column.
	func set_sorted(key: StringName, down: bool = false) -> void:
		sorted_by = key
		descending = down
		build()
