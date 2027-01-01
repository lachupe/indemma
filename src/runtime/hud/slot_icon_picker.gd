class_name SlotIconPicker
extends PopupPanel

signal icon_picked(icon_id: String)

const COLUMNS: int = 6
const TILE_SIDE: float = 36.0
const ICON_SIDE: int = 22
const LIST_HEIGHT: float = 220.0
const PANEL_WIDTH: float = 276.0
const MODE_ALL: int = 0
const MODE_GLYPHS: int = 1
const MODE_ART: int = 2

var search := LineEdit.new()
var mode_buttons: Array[Button] = []
var grid := GridContainer.new()
var none_button := Button.new()
var _mode: int = MODE_ALL
var _chosen: String = ""
var _entries: Array[Dictionary] = []

func _init() -> void:
	name = "SlotIconPicker"
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.custom_minimum_size.x = PANEL_WIDTH
	HudStyle.window_ground(frame, HudStyle.GAP)
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(top)
	search.name = "IconSearch"
	search.placeholder_text = "Filter icons…"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	search.text_changed.connect(func(_text: String) -> void: _rebuild())
	top.add_child(search)
	HudStyle.window_button(none_button, "None", &"", func() -> void: _choose(""))
	none_button.name = "IconNone"
	top.add_child(none_button)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(chips)
	var group := ButtonGroup.new()
	for pair: Array in [[MODE_ALL, "All"], [MODE_GLYPHS, "Glyphs"], [MODE_ART, "Skills & Spells"]]:
		var idx: int = int(pair[0])
		var chip := HudStyle.window_button(null, str(pair[1]), &"", func() -> void:
			_mode = idx
			_rebuild())
		chip.toggle_mode = true
		chip.button_group = group
		chip.set_pressed_no_signal(idx == MODE_ALL)
		HudStyle.keep_keys_away(chip)
		chips.add_child(chip)
		mode_buttons.append(chip)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(PANEL_WIDTH - 16.0, LIST_HEIGHT)
	column.add_child(scroll)
	grid.name = "IconGrid"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	scroll.add_child(grid)
	HudStyle.window_type(frame)

func populate(row: ActionButtons) -> void:
	_entries.clear()
	for glyph: Array in AliasButtons.ICONS:
		var id: String = str(glyph[0])
		var tex: Texture2D = AliasButtons.icon_texture(id)
		if tex != null:
			_entries.append({"id": id, "label": str(glyph[1]), "kind": MODE_GLYPHS, "texture": tex})
	if row != null:
		var pictured: Array = row.table.keys()
		pictured.sort()
		for skill: Variant in pictured:
			var skill_name: String = str(skill)
			var art_id: String = ActionButtons.ART_PREFIX + skill_name
			var pic: Texture2D = row.picture_of(art_id)
			if pic != null:
				_entries.append({"id": art_id, "label": skill_name.capitalize(), "kind": MODE_ART, "texture": pic})

func open_at(anchor: Control, row: ActionButtons, current_id: String) -> void:
	_chosen = current_id
	_mode = MODE_ALL
	for idx: int in range(mode_buttons.size()):
		mode_buttons[idx].set_pressed_no_signal(idx == MODE_ALL)
	search.text = ""
	populate(row)
	_rebuild()
	reset_size()
	var wanted := Vector2(get_contents_minimum_size()).max(Vector2(PANEL_WIDTH, LIST_HEIGHT + 80.0))
	var host_rect: Rect2 = anchor.get_viewport().get_visible_rect() if anchor != null and anchor.is_inside_tree() else Rect2(Vector2.ZERO, wanted)
	var point: Vector2 = anchor.get_global_rect().position if anchor != null and anchor.is_inside_tree() else Vector2.ZERO
	var at: Vector2 = WindowPlace.flipped(Vector2(point.x, point.y + (anchor.size.y if anchor != null else 0.0) + 4.0), wanted, host_rect)
	if not is_embedded() and anchor != null and anchor.is_inside_tree():
		at = anchor.get_viewport().get_screen_transform() * at
	popup(Rect2i(Vector2i(at), Vector2i(wanted)))
	if search.is_inside_tree():
		search.grab_focus()

func _rebuild() -> void:
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var needle: String = search.text.strip_edges().to_lower()
	for entry: Dictionary in _entries:
		if _mode != MODE_ALL and TypedRead.int_of(entry, "kind") != _mode:
			continue
		var label: String = TypedRead.text(entry, "label")
		var id: String = TypedRead.text(entry, "id")
		if not needle.is_empty() and not label.to_lower().contains(needle) and not id.to_lower().contains(needle):
			continue
		var tile := Button.new()
		tile.name = "Icon_" + id.replace(":", "_").replace(" ", "_")
		tile.custom_minimum_size = Vector2(TILE_SIDE, TILE_SIDE)
		var tex: Variant = entry.get("texture")
		tile.icon = tex as Texture2D if tex is Texture2D else null
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_theme_constant_override("icon_max_width", ICON_SIDE)
		tile.tooltip_text = label
		tile.toggle_mode = true
		tile.set_pressed_no_signal(id == _chosen)
		HudStyle.keep_keys_away(tile)
		tile.pressed.connect(_choose.bind(id))
		grid.add_child(tile)
	HudStyle.window_type(grid)

func _choose(id: String) -> void:
	_chosen = id
	hide()
	icon_picked.emit(id)

static func label_of(icon_id: String) -> String:
	if icon_id.is_empty():
		return SlotsPage.NO_ICON_WORDS
	if icon_id.begins_with(ActionButtons.ART_PREFIX):
		return icon_id.trim_prefix(ActionButtons.ART_PREFIX).capitalize()
	for glyph: Array in AliasButtons.ICONS:
		if str(glyph[0]) == icon_id:
			return str(glyph[1])
	return icon_id
