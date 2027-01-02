class_name RuleEditorShell
extends VBoxContainer

const _TradeWindow = preload("res://src/runtime/hud/trade_window.gd")

signal filter_changed(text: String)
signal scope_changed(scope_id: String)
signal sort_changed(sort_id: String)
signal overridden_changed(on: bool)
signal copy_path_asked
signal new_asked
signal row_picked(index: int)
signal row_toggled(index: int, on: bool)
signal layer_changed(index: int)
signal save_asked
signal revert_asked
signal delete_asked
signal reset_asked
signal duplicate_asked
signal move_layer_asked

const CUSTOM_SCOPE: String = "custom"
const SIDE_BY_SIDE: float = 640.0
const LAST_SECTION: String = "Last section"
const SORT_WORDS: PackedStringArray = ["By name", "By file", "In file order"]
const MENU_SORT_BASE: int = 10
const MENU_OVERRIDDEN: int = 30
const MENU_COPY_PATH: int = 40
const ON_WIDTH: int = 40
const NAMES_AT_MOST: float = 2.0 / 3.0

var scope_ids: Array[String] = []
var current_scope: String = RuleRows.ALL
var current_sort: String = RuleRows.BY_NAME
var show_overridden: bool = false
var dirty: bool = false
var _ratios: Array[int] = [2, 4, 1, 0]
var _on_col: int = -1
var _pending_pick: int = -1
var _pending_new: bool = false
var _selected_index: int = -1
var _suppress_select: bool = false

var top_bar := HBoxContainer.new()
var extra_bar := HBoxContainer.new()
var filter := LineEdit.new()
var scope_picker := OptionButton.new()
var view_button := Button.new()
var view_menu := PopupMenu.new()
var new_button := Button.new()
var banner_slot := VBoxContainer.new()
var split := BoxContainer.new()
var master := VBoxContainer.new()
var list: Tree = _TradeWindow.table(4)
var count_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var split_rule: Control = HudStyle.rule(true)
var detail := VBoxContainer.new()
var detail_head := HBoxContainer.new()
var detail_title := HudStyle.text("", HudStyle.BODY_SIZE, &"title")
var origin_badge := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var duplicate_button := Button.new()
var move_layer_button := Button.new()
var dirty_bar := HBoxContainer.new()
var dirty_label := HudStyle.text("Unsaved changes", HudStyle.SMALL_SIZE, &"partial")
var dirty_save := Button.new()
var dirty_discard := Button.new()
var dirty_stay := Button.new()
var detail_scroll := ScrollContainer.new()
var detail_body := VBoxContainer.new()
var status_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var foot := HBoxContainer.new()
var delete_button := Button.new()
var reset_button := Button.new()
var layer_picker := OptionButton.new()
var section_picker := OptionButton.new()
var revert_button := Button.new()
var save_button := Button.new()

func _init() -> void:
	name = "RuleEditorShell"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP_ROW)

	top_bar.name = "Toolbar"
	top_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(top_bar)
	filter.name = "Filter"
	filter.placeholder_text = "Filter…"
	filter.clear_button_enabled = true
	filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	filter.text_changed.connect(func(t: String) -> void: filter_changed.emit(t))
	top_bar.add_child(filter)
	scope_picker.name = "Scope"
	scope_picker.tooltip_text = "Show all files, custom rules only, or one file"
	scope_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(scope_picker)
	scope_picker.item_selected.connect(_on_scope_selected)
	top_bar.add_child(scope_picker)
	extra_bar.name = "ToolbarExtra"
	extra_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	top_bar.add_child(extra_bar)
	HudStyle.window_button(view_button, "⋯", &"", _open_view_menu)
	view_button.name = "ViewOptions"
	view_button.tooltip_text = "Sort order, overridden rules, and file path"
	top_bar.add_child(view_button)
	HudStyle.window_button(new_button, "+ New", &"", _on_new_pressed)
	new_button.name = "New"
	top_bar.add_child(new_button)
	view_menu.name = "ViewMenu"
	view_menu.id_pressed.connect(_on_view_menu_id)
	add_child(view_menu)
	_rebuild_view_menu()

	banner_slot.name = "BannerSlot"
	banner_slot.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	banner_slot.visible = false
	add_child(banner_slot)

	split.name = "MasterDetail"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(split)

	master.name = "Master"
	master.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master.size_flags_vertical = Control.SIZE_EXPAND_FILL
	master.size_flags_stretch_ratio = 0.88
	master.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	split.add_child(master)
	list.name = "Rules"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size = Vector2(180.0, HudStyle.LIST_ROW * 4)
	list.item_selected.connect(_on_item_selected)
	list.item_edited.connect(_on_item_edited)
	list.resized.connect(fit_columns)
	HudStyle.on_theme(list, fit_columns)
	for part: Node in list.get_children(true):
		if part is VScrollBar:
			(part as VScrollBar).visibility_changed.connect(fit_columns)
	master.add_child(list)
	count_label.name = "Count"
	master.add_child(count_label)

	split_rule.name = "SplitRule"
	split.add_child(split_rule)

	detail.name = "Detail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.12
	detail.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	split.add_child(detail)

	detail_head.name = "DetailHead"
	detail_head.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(detail_head)
	detail_title.name = "DetailTitle"
	detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_title.clip_text = true
	detail_head.add_child(detail_title)
	origin_badge.name = "OriginBadge"
	origin_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_head.add_child(origin_badge)
	HudStyle.window_button(duplicate_button, "Duplicate", &"", func() -> void: duplicate_asked.emit())
	duplicate_button.name = "Duplicate"
	duplicate_button.visible = false
	detail_head.add_child(duplicate_button)
	HudStyle.window_button(move_layer_button, "Move to Core", &"", func() -> void: move_layer_asked.emit())
	move_layer_button.name = "MoveLayer"
	move_layer_button.visible = false
	detail_head.add_child(move_layer_button)

	dirty_bar.name = "DirtyGuard"
	dirty_bar.visible = false
	dirty_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	dirty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dirty_bar.add_child(dirty_label)
	HudStyle.window_button(dirty_save, "Save", &"primary", _confirm_dirty_save)
	HudStyle.window_button(dirty_discard, "Discard", &"danger", _confirm_dirty_discard)
	HudStyle.window_button(dirty_stay, "Stay", &"", _cancel_dirty_guard)
	dirty_bar.add_child(dirty_save)
	dirty_bar.add_child(dirty_discard)
	dirty_bar.add_child(dirty_stay)
	detail.add_child(dirty_bar)

	detail_scroll.name = "DetailScroll"
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.custom_minimum_size = Vector2(0.0, 120.0)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_body.name = "DetailBody"
	detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	detail_scroll.add_child(detail_body)
	detail.add_child(detail_scroll)

	status_label.name = "Status"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(status_label)

	detail.add_child(HudStyle.rule())
	foot.name = "DetailFoot"
	foot.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	detail.add_child(foot)
	HudStyle.window_button(delete_button, "Delete", &"danger", func() -> void: delete_asked.emit())
	delete_button.name = "Delete"
	foot.add_child(delete_button)
	HudStyle.window_button(reset_button, "Reset", &"", func() -> void: reset_asked.emit())
	reset_button.name = "Reset"
	reset_button.visible = false
	foot.add_child(reset_button)
	var foot_gap := Control.new()
	foot_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_gap)
	layer_picker.name = "SaveLayer"
	layer_picker.add_item("Core")
	layer_picker.add_item("Character")
	layer_picker.tooltip_text = "Profile file to save into"
	layer_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(layer_picker)
	layer_picker.item_selected.connect(func(index: int) -> void: layer_changed.emit(index))
	foot.add_child(layer_picker)
	section_picker.name = "Section"
	section_picker.clip_text = true
	section_picker.custom_minimum_size.x = 104.0
	section_picker.tooltip_text = "File section for a new rule"
	section_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(section_picker)
	section_picker.visible = false
	foot.add_child(section_picker)
	HudStyle.window_button(revert_button, "Revert", &"", func() -> void: revert_asked.emit())
	revert_button.name = "Revert"
	revert_button.visible = false
	foot.add_child(revert_button)
	HudStyle.window_button(save_button, "Save", &"primary", func() -> void: save_asked.emit())
	save_button.name = "Save"
	foot.add_child(save_button)

	resized.connect(func() -> void: fit_width(size.x))

func fit_width(width: float) -> void:
	var stacked: bool = width < SIDE_BY_SIDE
	if split.vertical != stacked:
		split.vertical = stacked
	split_rule.visible = not stacked
	master.size_flags_stretch_ratio = 0.40 if stacked else 0.95
	detail.size_flags_stretch_ratio = 0.60 if stacked else 1.05

func configure_columns(titles: Array[String], ratios: Array[int], on_column: int = -1) -> void:
	_ratios = ratios
	_on_col = on_column
	list.columns = titles.size()
	for at: int in range(titles.size()):
		list.set_column_title(at, titles[at])
		list.set_column_title_alignment(at, HORIZONTAL_ALIGNMENT_LEFT)
		list.set_column_clip_content(at, at != on_column)
	fit_columns()

func fill_scopes(engine: CommandEngine, character_label: Callable) -> void:
	var ids: Array[String] = [RuleRows.ALL, CUSTOM_SCOPE]
	var words: PackedStringArray = ["All files", "Custom only"]
	if engine != null:
		for layer: InputProfile in RuleRows.files(engine):
			var id: String = RuleRows.CHARACTER if layer.name.begins_with("character:") else layer.name
			if id not in ids:
				ids.append(id)
				words.append(str(character_label.call(layer.name)))
	if current_scope not in ids:
		current_scope = RuleRows.ALL
	scope_ids = ids
	scope_picker.clear()
	for at: int in range(ids.size()):
		scope_picker.add_item(words[at])
	scope_picker.select(ids.find(current_scope))
	_rebuild_view_menu()

func fill_layers(engine: CommandEngine, played_name: String) -> void:
	var played: bool = engine != null and not engine.character.character.is_empty()
	layer_picker.set_item_disabled(1, not played)
	layer_picker.set_item_text(1, played_name if played else "Character")
	if not played and current_scope == RuleRows.CHARACTER:
		current_scope = RuleRows.ALL

func fill_sections(layer: InputProfile, show_for_new: bool) -> void:
	var before: String = section_picker.get_item_text(section_picker.selected) if section_picker.selected >= 0 else ""
	section_picker.clear()
	section_picker.add_item(LAST_SECTION)
	if layer != null:
		for heading: String in ConfigText.headings(layer.text_now()):
			if heading != ConfigText.heading_of(InputProfile.ADDED_HEADING):
				section_picker.add_item(heading)
	section_picker.select(0)
	for at: int in range(section_picker.item_count):
		if section_picker.get_item_text(at) == before:
			section_picker.select(at)
	section_picker.visible = show_for_new and section_picker.item_count > 1

func set_dirty(on: bool) -> void:
	dirty = on
	revert_button.visible = on
	if not on:
		dirty_bar.visible = false
		_pending_pick = -1
		_pending_new = false

func set_origin(text: String, token: StringName = &"text_dim") -> void:
	origin_badge.text = text
	origin_badge.visible = not text.is_empty()
	HudStyle.tint(origin_badge, token)

func set_rule_actions(can_duplicate: bool, can_move: bool, move_label: String = "") -> void:
	duplicate_button.visible = can_duplicate
	duplicate_button.disabled = not can_duplicate
	move_layer_button.visible = can_move
	move_layer_button.disabled = not can_move or dirty
	move_layer_button.tooltip_text = "Save or revert changes before moving" if can_move and dirty else ""
	if not move_label.is_empty():
		move_layer_button.text = move_label

func set_status(text: String, token: StringName = &"text_dim") -> void:
	status_label.text = text
	status_label.visible = not text.is_empty()
	HudStyle.tint(status_label, token)

func effective_sort() -> String:
	return current_sort if current_scope in [RuleRows.ALL, CUSTOM_SCOPE] else RuleRows.IN_ORDER

func set_scope(scope_id: String) -> void:
	current_scope = scope_id
	var at: int = scope_ids.find(scope_id)
	if at >= 0:
		scope_picker.select(at)
	_rebuild_view_menu()
	scope_changed.emit(scope_id)

func set_sort_mode(sort_id: String) -> void:
	current_sort = sort_id
	_rebuild_view_menu()
	sort_changed.emit(sort_id)

func set_show_overridden(on: bool) -> void:
	show_overridden = on
	_rebuild_view_menu()
	overridden_changed.emit(on)

func select_index(index: int) -> void:
	_selected_index = index
	var item: TreeItem = list.get_root()
	while item != null:
		if item.get_metadata(0) != null and int(item.get_metadata(0)) == index:
			if not item.is_selected(0):
				_suppress_select = true
				item.select(0)
				_suppress_select = false
			list.scroll_to_item(item, true)
			return
		item = item.get_next_in_tree()

func clear_selection() -> void:
	_selected_index = -1
	_suppress_select = true
	list.deselect_all()
	_suppress_select = false

func head_item(top: TreeItem, words: String) -> TreeItem:
	var head: TreeItem = list.create_item(top)
	head.set_text(0, words)
	head.set_expand_right(0, true)
	head.set_custom_color(0, HudStyle.ink(list, &"accent"))
	for at: int in range(list.columns):
		head.set_selectable(at, false)
	return head

func warning_item(parent: TreeItem, words: String) -> TreeItem:
	var line: TreeItem = list.create_item(parent)
	line.set_text(0, words)
	line.set_expand_right(0, true)
	line.set_tooltip_text(0, words)
	line.set_custom_color(0, HudStyle.ink(list, &"warning"))
	for at: int in range(list.columns):
		line.set_selectable(at, false)
	return line

func strike_cell(item: TreeItem, rect: Rect2, column: int) -> void:
	var wide: float = list.get_theme_font(&"font").get_string_size(item.get_text(column), HORIZONTAL_ALIGNMENT_LEFT, -1,
		list.get_theme_font_size(&"font_size")).x
	var y: float = roundf(rect.get_center().y)
	list.draw_line(Vector2(rect.position.x, y), Vector2(rect.position.x + minf(wide, rect.size.x), y), HudStyle.ink(list, &"text_dim"), 1.0)

func fit_columns() -> void:
	if list.get_root() == null or _ratios.is_empty():
		return
	var cols: int = mini(list.columns, _ratios.size())
	var total_ratio: int = 0
	for at: int in range(cols):
		var ratio: int = _ratios[at]
		list.set_column_expand(at, ratio > 0)
		list.set_column_expand_ratio(at, maxi(ratio, 1))
		list.set_column_custom_minimum_width(at, 0 if ratio > 0 else ON_WIDTH)
		total_ratio += ratio
	if total_ratio <= 0 or cols < 3:
		return
	var room: float = list.size.x - list.get_theme_stylebox(&"panel").get_minimum_size().x - (ON_WIDTH if _on_col >= 0 else 0)
	for part: Node in list.get_children(true):
		if part is VScrollBar and (part as VScrollBar).visible:
			room -= (part as VScrollBar).get_combined_minimum_size().x
	var name_col: int = 1 if _on_col == 0 else 0
	var from_col: int = cols - 1 if _on_col != cols - 1 else cols - 2
	var names: int = _cells_need(name_col)
	if names <= room * _ratios[name_col] / total_ratio:
		return
	var from_w: int = _cells_need(from_col)
	list.set_column_expand(name_col, false)
	list.set_column_expand(from_col, false)
	list.set_column_custom_minimum_width(name_col, mini(names, floori(maxf(room - from_w, 60.0) * NAMES_AT_MOST)))
	list.set_column_custom_minimum_width(from_col, from_w)

func _cells_need(column: int) -> int:
	var font: Font = list.get_theme_font(&"font")
	var font_size: int = list.get_theme_font_size(&"font_size")
	var margins: int = list.get_theme_constant(&"inner_item_margin_left") + list.get_theme_constant(&"inner_item_margin_right") \
		+ list.get_theme_constant(&"h_separation")
	var widest: float = 0.0
	var item: TreeItem = list.get_root().get_next_in_tree()
	while item != null:
		if item.get_metadata(0) != null:
			var indent: int = 0
			var above: TreeItem = item if column == 0 else null
			while above != null and above != list.get_root():
				indent += list.get_theme_constant(&"item_margin")
				above = above.get_parent()
			widest = maxf(widest, indent + font.get_string_size(item.get_text(column), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		item = item.get_next_in_tree()
	return ceili(widest) + margins

func _on_scope_selected(index: int) -> void:
	if index >= 0 and index < scope_ids.size():
		set_scope(scope_ids[index])

func _rebuild_view_menu() -> void:
	view_menu.clear()
	var can_sort: bool = current_scope in [RuleRows.ALL, CUSTOM_SCOPE]
	for at: int in range(RuleRows.SORTS.size()):
		view_menu.add_radio_check_item("Sort: " + SORT_WORDS[at], MENU_SORT_BASE + at)
		var idx: int = view_menu.get_item_index(MENU_SORT_BASE + at)
		view_menu.set_item_checked(idx, effective_sort() == RuleRows.SORTS[at])
		view_menu.set_item_disabled(idx, not can_sort)
	view_menu.add_separator()
	view_menu.add_check_item("Show overridden", MENU_OVERRIDDEN)
	var ov_idx: int = view_menu.get_item_index(MENU_OVERRIDDEN)
	view_menu.set_item_checked(ov_idx, show_overridden)
	view_menu.set_item_disabled(ov_idx, not can_sort)
	view_menu.add_separator()
	view_menu.add_item("Copy file path", MENU_COPY_PATH)

func _open_view_menu() -> void:
	_rebuild_view_menu()
	WindowPlace.menu_at(view_menu, view_button.get_global_rect().position)

func _on_view_menu_id(id: int) -> void:
	if id >= MENU_SORT_BASE and id < MENU_SORT_BASE + RuleRows.SORTS.size():
		set_sort_mode(RuleRows.SORTS[id - MENU_SORT_BASE])
	elif id == MENU_OVERRIDDEN:
		set_show_overridden(not show_overridden)
	elif id == MENU_COPY_PATH:
		copy_path_asked.emit()

func _on_new_pressed() -> void:
	if dirty:
		_pending_new = true
		_pending_pick = -1
		dirty_bar.visible = true
		return
	new_asked.emit()

func _on_item_selected() -> void:
	if _suppress_select:
		return
	var item: TreeItem = list.get_selected()
	if item == null or item.get_metadata(0) == null:
		return
	var idx: int = int(item.get_metadata(0))
	if dirty and idx != _selected_index:
		_pending_pick = idx
		_pending_new = false
		dirty_bar.visible = true
		if _selected_index >= 0:
			select_index(_selected_index)
		else:
			clear_selection()
		return
	_selected_index = idx
	row_picked.emit(idx)

func _on_item_edited() -> void:
	var item: TreeItem = list.get_edited()
	if item == null or _on_col < 0 or list.get_edited_column() != _on_col or item.get_metadata(0) == null:
		return
	row_toggled.emit(int(item.get_metadata(0)), item.is_checked(_on_col))

func _confirm_dirty_save() -> void:
	var next_pick: int = _pending_pick
	var next_new: bool = _pending_new
	dirty_bar.visible = false
	save_asked.emit()
	if not dirty:
		if next_new:
			new_asked.emit()
		elif next_pick >= 0:
			row_picked.emit(next_pick)

func _confirm_dirty_discard() -> void:
	var next_pick: int = _pending_pick
	var next_new: bool = _pending_new
	set_dirty(false)
	if next_new:
		new_asked.emit()
	elif next_pick >= 0:
		row_picked.emit(next_pick)

func _cancel_dirty_guard() -> void:
	dirty_bar.visible = false
	_pending_pick = -1
	_pending_new = false

func _shortcut_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.ctrl_pressed and not key.alt_pressed and not key.shift_pressed:
		var code: Key = key.keycode
		if code == KEY_S and not save_button.disabled:
			get_viewport().set_input_as_handled()
			save_asked.emit()
