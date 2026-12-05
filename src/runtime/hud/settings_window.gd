class_name SettingsWindow
extends PanelContainer


signal tab_shown(tab: String)

const PATH: String = "Settings"
const GRAPHICS: String = "Graphics"
const INTERFACE: String = "Interface"
const DISCOVERY: String = "Discovery"
const KEYS: String = "Keys and aliases"
const LOG: String = "Log and Transcript"
const COMFORT: String = "Comfort"
const DATA: String = "Data and logs"
const TABS: PackedStringArray = [GRAPHICS, INTERFACE, DISCOVERY, KEYS, LOG, COMFORT, DATA]
const ROW_MOST: float = 560.0
const WORDS_LEAST: float = 130.0
const CONTROL_WIDTH: float = 240.0
const KEY_WIDTH: float = 64.0
const SIZE_CLASS: StringName = &"workspace"
const REFRESH_SECONDS: float = 0.5
const ROWS_PAGE: StringName = &"settings_rows_page"

class Row extends VBoxContainer:
	var line := HBoxContainer.new()
	var words: Label
	var cell := HBoxContainer.new()
	var key: Label
	var note: Label
	var extra := HFlowContainer.new()
	var under := HBoxContainer.new()

	func show_extra(on: bool) -> void:
		extra.visible = on
		under.visible = on

	func set_enabled(on: bool) -> void:
		HudStyle.tint(words, &"text" if on else &"text_dim")

var registry: MenuRegistry
var words_of: Callable
var region: Callable

var title := HudStyle.label("Settings", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var tabs := TabContainer.new()
var body := HBoxContainer.new()
var pages: Dictionary[String, Control] = {}
var controls: Dictionary[StringName, Control] = {}
var rows: Dictionary[StringName, Row] = {}
var row_notes: Dictionary[StringName, Label] = {}
var _boxes: Dictionary[String, Container] = {}
var _column: VBoxContainer
var _group_words: String = ""
var _filling: bool = false
var _since: float = 0.0
var _settling: int = 0

func _init() -> void:
	name = "SettingsWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(frame)
	close_button.name = "Close"
	frame.add_child(HudStyle.window_head(title, close, [], close_button))
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(tabs)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	tabs.tabs_visible = true
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	frame.add_child(body)
	body.add_child(tabs)
	for tab: String in TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var box := WindowColumns.new()
		box.name = "Groups"
		box.gap_rows = float(HudStyle.GAP_COLUMN)
		scroll.add_child(box)
		tabs.add_child(scroll)
		_boxes[tab] = box
	tabs.tab_changed.connect(func(_index: int) -> void:
		if visible:
			show_tab_content())

static func row(words_shown: String, control: Control, note_shown: String = "", key_shown: String = "") -> Row:
	var made := Row.new()
	made.name = "Row" + (String(control.name) if control != null else "")
	made.add_theme_constant_override("separation", 0)
	made.line.add_theme_constant_override("separation", HudStyle.GAP)
	made.add_child(made.line)
	made.words = HudStyle.text(words_shown, HudStyle.SMALL_SIZE, &"text")
	made.words.name = "Words"
	made.words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.line.add_child(made.words)
	made.cell.name = "Control"
	made.cell.alignment = BoxContainer.ALIGNMENT_END
	made.cell.custom_minimum_size.x = CONTROL_WIDTH
	made.cell.add_theme_constant_override("separation", HudStyle.GAP)
	made.line.add_child(made.cell)
	if control != null:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if words_shown.is_empty():
			made.words.visible = false
			control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var holder := HBoxContainer.new()
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			holder.add_child(control)
			made.line.add_child(holder)
			made.line.move_child(holder, 0)
		else:
			if control is OptionButton:
				control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			made.cell.add_child(control)
		var tick := control as BaseButton
		if tick != null and tick.toggle_mode and not words_shown.is_empty():
			made.words.mouse_filter = Control.MOUSE_FILTER_STOP
			made.words.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not tick.disabled:
					tick.button_pressed = not tick.button_pressed)
	made.key = HudStyle.text(key_shown, HudStyle.TINY_SIZE, &"text_dim")
	made.key.name = "Key"
	made.key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.key.custom_minimum_size.x = KEY_WIDTH
	made.key.visible = true
	made.line.add_child(made.key)
	made.custom_minimum_size.x = WORDS_LEAST + CONTROL_WIDTH + KEY_WIDTH + 2.0 * HudStyle.GAP
	made.extra.name = "More"
	made.extra.add_theme_constant_override("h_separation", HudStyle.GAP)
	made.extra.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	made.under.name = "Under"
	made.under.add_theme_constant_override("separation", HudStyle.GAP)
	var words_room := Control.new()
	words_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.under.add_child(words_room)
	made.extra.custom_minimum_size.x = CONTROL_WIDTH
	made.under.add_child(made.extra)
	var key_room := Control.new()
	key_room.custom_minimum_size.x = KEY_WIDTH
	made.under.add_child(key_room)
	made.add_child(made.under)
	made.show_extra(false)
	made.note = HudStyle.text(note_shown, HudStyle.TINY_SIZE, &"text_dim")
	made.note.name = "Note"
	made.note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.note.visible = not note_shown.is_empty()
	made.add_child(made.note)
	return made

static func row_of(control: Node) -> Row:
	var up: Node = control
	while up != null and not up is Row:
		up = up.get_parent()
	return up as Row

func add_page(tab: String, page: Control) -> void:
	var groups: Container = _boxes.get(tab)
	if groups == null:
		return
	pages[tab] = page
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = groups.get_parent()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.remove_child(groups)
	groups.queue_free()
	scroll.add_child(box)
	_boxes[tab] = box
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if page.get_parent() != null:
		page.get_parent().remove_child(page)
	box.add_child(page)
	page.visible = true

func open(tab: String = "") -> void:
	if not tab.is_empty() and tab in TABS:
		tabs.current_tab = TABS.find(tab)
	visible = true
	for other: String in TABS:
		if other != current() and not pages.has(other):
			build(other)
	place()
	show_tab_content()

func toggle(tab: String) -> void:
	if visible and current() == tab:
		close()
	else:
		open(tab)

func close() -> void:
	visible = false

func show_category(tab: String) -> void:
	if tab in TABS:
		tabs.current_tab = TABS.find(tab)

func current() -> String:
	return TABS[tabs.current_tab] if tabs.current_tab >= 0 and tabs.current_tab < TABS.size() else ""

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else Rect2()
	if area.size.x < 120.0 or area.size.y < 80.0:
		area = get_viewport_rect()
	HudStyle.window_type(self)
	var width: float = minf(WindowPlace.class_width(SIZE_CLASS, area.size), area.size.x)
	fit_rows(width)
	var most: float = area.size.y * float(WindowPlace.CLASSES[SIZE_CLASS]["tall"])
	var pages_now: Array[WindowColumns] = []
	for tab: String in TABS:
		if _boxes.get(tab) is WindowColumns:
			pages_now.append(_boxes[tab] as WindowColumns)
	var around: float = 2.0 * HudStyle.WINDOW_MARGIN
	var wide := func() -> float:
		var widest: float = width
		for page: WindowColumns in pages_now:
			if page.columns > 1:
				widest = maxf(widest, around + page.get_combined_minimum_size().x)
		return widest
	WindowColumns.spread(pages_now, Vector2(area.size.x, most), func() -> Vector2:
		return Vector2(float(wide.call()), wanted_height()))
	width = minf(float(wide.call()), area.size.x)
	position = area.position.round()
	var was: Vector2 = size
	size = Vector2(width, minf(wanted_height(), most)).round()
	if not size.is_equal_approx(was) and _settling < 3:
		_settling += 1
		place.call_deferred()

func fit_rows(width: float) -> void:
	var page: float = width - 2.0 * HudStyle.WINDOW_MARGIN
	var column: float = roundf(clampf(page, 0.0, ROW_MOST))
	for tab: String in TABS:
		if pages.has(tab) and pages[tab].is_in_group(ROWS_PAGE):
			pages[tab].size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			pages[tab].custom_minimum_size.x = column
		elif _boxes.get(tab) is WindowColumns:
			(_boxes[tab] as WindowColumns).column_least = column
			(_boxes[tab] as WindowColumns).many_least = 0.0

func wanted_height() -> float:
	var tallest: float = 0.0
	for tab: String in TABS:
		if _boxes.has(tab):
			tallest = maxf(tallest, _boxes[tab].get_combined_minimum_size().y)
	var around: float = get_combined_minimum_size().y - body.get_combined_minimum_size().y
	var tab_row: float = tabs.get_tab_bar().get_combined_minimum_size().y
	return around + maxf(body.get_combined_minimum_size().y, tab_row + tallest)

func show_tab_content() -> void:
	var tab: String = current()
	if not pages.has(tab):
		build(tab)
	tab_shown.emit(tab)
	place.call_deferred()


func build(tab: String) -> void:
	var box: Container = _boxes.get(tab)
	if box == null or registry == null:
		return
	_filling = true
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()
	for id: StringName in controls.keys():
		if not is_instance_valid(controls[id]) or controls[id].is_queued_for_deletion():
			controls.erase(id)
	for id: StringName in rows.keys():
		if not is_instance_valid(rows[id]) or rows[id].is_queued_for_deletion():
			rows.erase(id)
	_column = null
	start_group(box, "")
	for entry: MenuRegistry.Entry in registry.entries(PATH + "/" + tab):
		match entry.kind:
			MenuRegistry.Kind.SEPARATOR:
				if entry.label.is_empty():
					_column.add_child(spacer())
				else:
					start_group(box, entry.label)
			MenuRegistry.Kind.CHECK, MenuRegistry.Kind.RADIO:
				add_row(entry, row(entry.label, check_box(entry, false), "", key_of(entry)))
			MenuRegistry.Kind.SUBMENU:
				group_row(entry)
			MenuRegistry.Kind.ITEM:
				add_row(entry, row("", button_of(entry), "", key_of(entry)))
	if box.get_child_count() > 1 and (box.get_child(0) as VBoxContainer).get_child_count() == 0:
		box.get_child(0).queue_free()
		box.remove_child(box.get_child(0))
	_filling = false
	refresh()

func add_row(entry: MenuRegistry.Entry, made: Row) -> void:
	made.name = String(entry.id).replace(".", "_") + "_row"
	_column.add_child(made)
	rows[entry.id] = made
	if entry.note.is_empty() and entry.off_reason.is_empty():
		return
	made.note.name = String(entry.id).replace(".", "_") + "_note"
	row_notes[entry.id] = made.note

func start_group(box: Container, words_shown: String) -> void:
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	box.add_child(_column)
	_group_words = words_shown
	if not words_shown.is_empty():
		HudStyle.group_heading(_column, words_shown)

func spacer() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = float(HudStyle.GAP)
	return gap

func words(entry: MenuRegistry.Entry) -> String:
	return str(words_of.call(entry)) if words_of.is_valid() else entry.label

func key_of(entry: MenuRegistry.Entry) -> String:
	var rest: String = words(entry).trim_prefix(entry.label).strip_edges()
	return rest.trim_prefix("[").trim_suffix("]") if rest.begins_with("[") and rest.ends_with("]") else ""

func check_box(entry: MenuRegistry.Entry, worded: bool) -> CheckBox:
	var box := CheckBox.new()
	box.name = String(entry.id).replace(".", "_")
	box.text = words(entry) if worded else ""
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	var id: StringName = entry.id
	box.toggled.connect(func(_on: bool) -> void:
		if not _filling:
			run(id))
	controls[id] = box
	return box

func button_of(entry: MenuRegistry.Entry) -> Button:
	var made: Button = HudStyle.window_button(null, entry.label, &"", Callable(), HudStyle.SMALL_SIZE)
	made.name = String(entry.id).replace(".", "_")
	var id: StringName = entry.id
	made.pressed.connect(func() -> void: run(id))
	controls[id] = made
	return made

func group_row(group: MenuRegistry.Entry) -> void:
	var choices: Array[MenuRegistry.Entry] = []
	var others: Array[MenuRegistry.Entry] = []
	for entry: MenuRegistry.Entry in registry.entries(group.child_path()):
		if entry.kind == MenuRegistry.Kind.RADIO:
			choices.append(entry)
		elif entry.kind in [MenuRegistry.Kind.ITEM, MenuRegistry.Kind.CHECK]:
			others.append(entry)
	var shown: String = group.label
	if not _group_words.is_empty() and shown.begins_with(_group_words + ": "):
		shown = shown.trim_prefix(_group_words + ": ")
	var picker: OptionButton = null
	if not choices.is_empty():
		picker = OptionButton.new()
		picker.name = group.label.replace(" ", "")
		picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		picker.fit_to_longest_item = true
		HudStyle.keep_keys_away(picker)
		var ids: Array[StringName] = []
		for entry: MenuRegistry.Entry in choices:
			picker.add_item(entry.label, ids.size())
			ids.append(entry.id)
			controls[entry.id] = picker
		picker.item_selected.connect(func(index: int) -> void:
			if not _filling and index >= 0 and index < ids.size():
				run(ids[index]))
	var made: Row = row(shown, picker, "", key_of(group))
	if picker == null:
		made.set_enabled(false)
	if picker != null and others.size() == 1 and others[0].kind == MenuRegistry.Kind.CHECK:
		var lone: CheckBox = check_box(others[0], true)
		made.cell.add_child(lone)
		made.cell.move_child(lone, 0)
		rows[others[0].id] = made
		others.clear()
	for entry: MenuRegistry.Entry in others:
		made.extra.add_child(check_box(entry, true) if entry.kind == MenuRegistry.Kind.CHECK else button_of(entry))
		rows[entry.id] = made
	made.show_extra(not others.is_empty())
	for entry: MenuRegistry.Entry in choices:
		rows[entry.id] = made
	add_row(group, made)

func run(id: StringName) -> void:
	if registry != null:
		registry.run(id)
	refresh()

func refresh() -> void:
	if registry == null:
		return
	_filling = true
	for id: StringName in controls:
		var control: Control = controls[id]
		var entry: MenuRegistry.Entry = registry.find(id)
		if entry == null or not is_instance_valid(control):
			continue
		var box := control as CheckBox
		var picker := control as OptionButton
		if box != null:
			box.set_pressed_no_signal(entry.is_ticked())
			box.disabled = not entry.is_enabled()
		elif picker != null:
			picker.disabled = not entry.is_enabled()
			if entry.is_ticked():
				for index: int in picker.item_count:
					if picker.get_item_text(index) == entry.label:
						picker.select(index)
		elif control is Button:
			(control as Button).disabled = not entry.is_enabled()
		var shown: Row = rows.get(id)
		if shown != null and is_instance_valid(shown) and shown.cell.is_ancestor_of(control):
			shown.set_enabled(entry.is_enabled())
	for id: StringName in row_notes:
		var line: Label = row_notes[id]
		var noted: MenuRegistry.Entry = registry.find(id)
		if noted == null or not is_instance_valid(line):
			continue
		line.text = noted.off_reason if not noted.is_enabled() and not noted.off_reason.is_empty() else noted.note
		line.visible = not line.text.is_empty()
	_filling = false

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.settings_window")
	process_frame_work(delta)
	FrameBudget.end(&"hud.settings_window")

func process_frame_work(delta: float) -> void:
	_settling = 0
	if not visible:
		return
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
