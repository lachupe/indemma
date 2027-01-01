class_name SettingsWindow
extends PanelContainer


signal tab_shown(tab: String)
signal copy_reset_asked

const PATH: String = MenuRegistry.SETTINGS
const DEVELOPER: String = MenuRegistry.DEVELOPER_PAGE
const INTERFACE: String = "Interface & HUD"
const GRAPHICS: String = "Graphics"
const CAMERA: String = "Camera & View"
const SOUND: String = "Sound & Alerts"
const GAMEPLAY: String = "Gameplay & Discovery"
const INPUT: String = "Mouse & Controls"
const CLIENT: String = "Client Settings"
const CONNECTION: String = "Connection & Proxy"
const DATA: String = "Profiles & Data"
const TABS: PackedStringArray = [INTERFACE, GRAPHICS, CAMERA, SOUND, GAMEPLAY, INPUT, CLIENT, CONNECTION, DATA, DEVELOPER]
const RAIL_GROUPS: Dictionary[String, String] = {
	INTERFACE: "Look",
	SOUND: "Feel",
	INPUT: "Input",
	CLIENT: "Client",
	CONNECTION: "Account",
}
const RAIL_NOTES: Dictionary[String, String] = {CLIENT: "Bindings, Aliases, Actions, Log/Gags, Vars, Slots"}
const ROW_MOST: float = 1400.0
const CONTROL_WIDTH: float = 260.0
const PREVIEW_WIDTH: float = 176.0
const RAIL_WIDTH: float = 160.0
const RAIL_WINDOW: float = 640.0
const CLIENT_RAIL_WINDOW: float = 960.0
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

var registry: MenuRegistry:
	set(given):
		if registry != null:
			registry.developer_changed.disconnect(rebuild_developer)
		registry = given
		if registry != null:
			registry.developer_changed.connect(rebuild_developer, CONNECT_DEFERRED)
var words_of: Callable
var region: Callable

var title := HudStyle.label("Settings", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var tabs := TabContainer.new()
var rail_frame := PanelContainer.new()
var rail_scroll := ScrollContainer.new()
var rail := VBoxContainer.new()
var rail_rule: Control = HudStyle.rule(true)
var rail_buttons: Dictionary[String, Button] = {}
var selector := OptionButton.new()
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
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	HudStyle.keep_keys_away(tabs)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	tabs.tabs_visible = false
	selector.name = "CategorySelector"
	selector.visible = false
	HudStyle.keep_keys_away(selector)
	frame.add_child(selector)
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	frame.add_child(body)
	rail_frame.name = "CategoryRailFrame"
	rail_frame.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 6.0, false))
	body.add_child(rail_frame)
	rail_scroll.name = "CategoryRailScroll"
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rail_scroll.custom_minimum_size.x = RAIL_WIDTH - 12.0
	rail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_frame.add_child(rail_scroll)
	rail.name = "CategoryRail"
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	rail_scroll.add_child(rail)
	rail_rule.name = "RailRule"
	body.add_child(rail_rule)
	var group := ButtonGroup.new()
	for tab: String in TABS:
		if RAIL_GROUPS.has(tab):
			if rail.get_child_count() > 0:
				var rail_gap := Control.new()
				rail_gap.custom_minimum_size.y = 4.0
				rail.add_child(rail_gap)
			HudStyle.group_heading(rail, RAIL_GROUPS[tab]).name = "Group" + RAIL_GROUPS[tab].replace(" ", "").replace("&", "")
		elif tab == DEVELOPER:
			var apart := MarginContainer.new()
			apart.name = "DeveloperApart"
			apart.add_theme_constant_override("margin_top", 6)
			apart.add_theme_constant_override("margin_bottom", 4)
			apart.add_child(HudStyle.rule())
			rail.add_child(apart)
		var button := HudStyle.window_button(null, tab, &"", func() -> void: show_category(tab))
		button.name = tab
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mark_on(button)
		rail.add_child(button)
		rail_buttons[tab] = button
		if RAIL_NOTES.has(tab):
			var under: Label = HudStyle.text(RAIL_NOTES[tab], HudStyle.TINY_SIZE, &"text_dim")
			under.name = "Note" + tab.replace(" ", "")
			under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			under.custom_minimum_size.x = RAIL_WIDTH - 12.0
			rail.add_child(under)
		selector.add_item(tab)
	selector.item_selected.connect(func(index: int) -> void: show_category(TABS[index]))
	body.add_child(tabs)
	for tab: String in TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var box := VBoxContainer.new()
		box.name = "Groups"
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
		scroll.add_child(box)
		tabs.add_child(scroll)
		_boxes[tab] = box
	tabs.current_tab = TABS.find(INTERFACE)
	tabs.tab_changed.connect(func(_index: int) -> void:
		mark_category()
		if visible:
			show_tab_content())
	mark_category()

static func mark_on(button: Button) -> void:
	button.draw.connect(func() -> void:
		if button.button_pressed:
			button.draw_rect(Rect2(0.0, 0.0, 2.0, button.size.y), HudStyle.ink(button, &"accent")))
	button.toggled.connect(func(_on: bool) -> void: button.queue_redraw())

static func row(words_shown: String, control: Control, note_shown: String = "", key_shown: String = "") -> Row:
	var made := Row.new()
	made.name = "Row" + (String(control.name) if control != null else "")
	made.add_theme_constant_override("separation", 0)
	made.line.add_theme_constant_override("separation", HudStyle.GAP)
	made.add_child(made.line)
	var words_col := VBoxContainer.new()
	words_col.name = "WordsCol"
	words_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words_col.add_theme_constant_override("separation", 2)
	made.line.add_child(words_col)
	made.words = HudStyle.text(words_shown, HudStyle.SMALL_SIZE, &"text")
	made.words.name = "Words"
	made.words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words_col.add_child(made.words)
	made.note = HudStyle.text(note_shown, HudStyle.TINY_SIZE, &"text_dim")
	made.note.name = "Note"
	made.note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.note.visible = not note_shown.is_empty()
	words_col.add_child(made.note)
	made.cell.name = "Control"
	made.cell.alignment = BoxContainer.ALIGNMENT_END
	made.cell.custom_minimum_size.x = CONTROL_WIDTH
	made.cell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	made.cell.add_theme_constant_override("separation", HudStyle.GAP)
	made.line.add_child(made.cell)
	made.key = HudStyle.text(key_shown, HudStyle.TINY_SIZE, &"text_dim")
	made.key.name = "Key"
	made.key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.key.visible = not key_shown.is_empty()
	made.cell.add_child(made.key)
	if control != null:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if words_shown.is_empty():
			words_col.visible = false
			made.words.visible = false
			control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var holder := HBoxContainer.new()
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			holder.add_theme_constant_override("separation", HudStyle.GAP)
			holder.add_child(control)
			made.key.reparent(holder, false)
			made.line.add_child(holder)
			made.line.move_child(holder, 0)
		else:
			if control is OptionButton:
				control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bare := control as CheckBox
			if bare != null and bare.text.is_empty():
				bare.theme_type_variation = UiTheme.BARE_CHECK_VARIATION
			made.cell.add_child(control)
		var tick := control as BaseButton
		if tick != null and tick.toggle_mode and not words_shown.is_empty():
			made.words.mouse_filter = Control.MOUSE_FILTER_STOP
			made.words.gui_input.connect(func(event: InputEvent) -> void:
				var click := event as InputEventMouseButton
				if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not tick.disabled:
					tick.button_pressed = not tick.button_pressed)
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
	made.add_child(made.under)
	made.show_extra(false)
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
	var scroll: ScrollContainer = groups.get_parent() as ScrollContainer
	if tab == CLIENT and scroll != null and scroll.get_parent() == tabs:
		var at: int = scroll.get_index()
		tabs.remove_child(scroll)
		scroll.queue_free()
		var holder := MarginContainer.new()
		holder.name = tab
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if page.get_parent() != null:
			page.get_parent().remove_child(page)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_child(page)
		tabs.add_child(holder)
		tabs.move_child(holder, at)
		_boxes[tab] = holder
		page.visible = true
		return
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if page.is_in_group(ROWS_PAGE) else ScrollContainer.SCROLL_MODE_AUTO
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
	tabs.current_tab = TABS.find(landing_tab(tab))
	mark_category()
	DialogStack.present(self)
	for other: String in TABS:
		if other != current() and not pages.has(other):
			build(other)
	show_tab_content()
	place()

func landing_tab(asked: String) -> String:
	if asked in TABS:
		return asked
	if current() == DEVELOPER and (registry == null or not registry.developer):
		return INTERFACE
	return current()

func close() -> void:
	visible = false

func show_category(tab: String) -> void:
	if tab in TABS:
		tabs.current_tab = TABS.find(tab)

func mark_category() -> void:
	var tab: String = current()
	for key: String in rail_buttons:
		var button: Button = rail_buttons[key]
		button.set_pressed_no_signal(key == tab)
		button.queue_redraw()
	selector.select(TABS.find(tab))

func fit_categories(width: float) -> void:
	var threshold: float = CLIENT_RAIL_WINDOW if current() == CLIENT else RAIL_WINDOW
	var wide: bool = width >= threshold
	rail_frame.visible = wide
	rail.visible = wide
	rail_rule.visible = wide
	selector.visible = not wide

func current() -> String:
	return TABS[tabs.current_tab] if tabs.current_tab >= 0 and tabs.current_tab < TABS.size() else ""

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else get_viewport_rect()
	fit_categories(area.size.x)
	HudStyle.window_type(self)
	var most_width: float = float(WindowPlace.CLASSES[SIZE_CLASS]["most"])
	var width: float = minf(area.size.x, most_width)
	var most: float = area.size.y
	position = area.position.ceil()
	var was: Vector2 = size
	size = Vector2(minf(width, area.end.x - position.x), minf(wanted_height(), most - (position.y - area.position.y))).max(Vector2.ZERO).floor()
	WindowFrame.settle(self, place)
	if not size.is_equal_approx(was) and _settling < 3:
		_settling += 1
		place.call_deferred()

func wanted_height() -> float:
	var tallest: float = 0.0
	for tab: String in TABS:
		if _boxes.has(tab):
			tallest = maxf(tallest, _boxes[tab].get_combined_minimum_size().y)
	var around: float = get_combined_minimum_size().y - body.get_combined_minimum_size().y
	return around + maxf(body.get_combined_minimum_size().y, tallest)

func show_tab_content() -> void:
	var tab: String = current()
	if not pages.has(tab):
		build(tab)
	var area_w: float = (region.call() as Rect2).size.x if region.is_valid() else (size.x if size.x > 0.0 else (get_viewport_rect().size.x if is_inside_tree() else RAIL_WINDOW))
	fit_categories(area_w)
	tab_shown.emit(tab)
	place.call_deferred()

func rebuild_developer(_on: bool) -> void:
	if not visible:
		return
	build(DEVELOPER)
	place.call_deferred()

func forget_rows(box: Container) -> void:
	for id: StringName in controls.keys():
		if not is_instance_valid(controls[id]) or box.is_ancestor_of(controls[id]):
			controls.erase(id)
	for id: StringName in rows.keys():
		if not is_instance_valid(rows[id]) or box.is_ancestor_of(rows[id]):
			rows.erase(id)
	for id: StringName in row_notes.keys():
		if not is_instance_valid(row_notes[id]) or box.is_ancestor_of(row_notes[id]):
			row_notes.erase(id)

func build(tab: String) -> void:
	var box: Container = _boxes.get(tab)
	if box == null or registry == null:
		return
	_filling = true
	forget_rows(box)
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()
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
	if not choices.is_empty() and choices.all(func(entry: MenuRegistry.Entry) -> bool: return entry.preview.is_valid()):
		previews_row(group, shown, choices, others)
		return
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

func previews_row(group: MenuRegistry.Entry, shown: String, choices: Array[MenuRegistry.Entry],
		others: Array[MenuRegistry.Entry]) -> void:
	var made: Row = row(shown, null, "", key_of(group))
	var previews := HFlowContainer.new()
	previews.name = "Previews"
	previews.add_theme_constant_override("h_separation", HudStyle.GAP)
	previews.add_theme_constant_override("v_separation", HudStyle.GAP)
	for entry: MenuRegistry.Entry in choices:
		var preview: BaseButton = entry.preview.call(PREVIEW_WIDTH)
		var id: StringName = entry.id
		preview.pressed.connect(func() -> void:
			if not _filling:
				run(id))
		previews.add_child(preview)
		controls[id] = preview
		rows[id] = made
	made.add_child(previews)
	made.move_child(previews, made.line.get_index() + 1)
	for entry: MenuRegistry.Entry in others:
		made.cell.add_child(check_box(entry, true) if entry.kind == MenuRegistry.Kind.CHECK else button_of(entry))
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
	var chosen: Dictionary[OptionButton, int] = {}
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
			if not chosen.has(picker):
				chosen[picker] = -1
			if entry.is_ticked():
				for index: int in picker.item_count:
					if picker.get_item_text(index) == entry.label:
						chosen[picker] = index
		elif control is BaseButton and entry.kind == MenuRegistry.Kind.RADIO:
			(control as BaseButton).set_pressed_no_signal(entry.is_ticked())
			(control as BaseButton).disabled = not entry.is_enabled()
			control.queue_redraw()
		elif control is Button:
			(control as Button).disabled = not entry.is_enabled()
		var shown: Row = rows.get(id)
		if shown != null and is_instance_valid(shown) and shown.cell.is_ancestor_of(control):
			shown.set_enabled(entry.is_enabled())
	for picker: OptionButton in chosen:
		if picker.selected != chosen[picker]:
			picker.select(chosen[picker])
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
