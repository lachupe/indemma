class_name SettingsWindow
extends PanelContainer

# The one Settings window (FEAT.59; the user, 2026-10-17: "hide menu in settings or special menus"), opened from the
# corner game menu (Settings…) and on its Log and Transcript tab by the prompt line's gear. Seven tabs:
#
#   Graphics            the Graphics dialog's rows (GraphicsDialog, embedded)
#   Interface           HUD palette, HUD panels, Quick actions, Group frames, Room description, Key hints; the views
#   Discovery           Discovery mode and the options that depend on it, greyed while it is off (FEAT.9)
#   Keys and aliases    the keys and aliases editor
#   Log and Transcript  the Log & Transcript settings (LogSettingsDialog, FEAT.57, embedded)
#   Comfort             Lightning flashes, Ground mist, Spiders as ladybirds
#   Data and logs       Capture, session logs, Picture with map requests, Mobs where they belong, Developer
#
# A tab with a page (add_page()) shows the page; the others are drawn from the registry's "Settings/<tab>" entries
# (MenuRegistry), so a setting stays registered by the feature that owns it: a check is a check box, a submenu of
# choices one drop-down with its other entries as buttons beside it, an item a button, a labelled separator starts a
# new column headed by its label. Each row shows its key where it has one, as the menus did. Every change applies at
# once.
#
# The categories (FEAT.432, the dialogs review pages 2 and 6): a rail of the seven at a reserved width left of the page
# where the window is at least RAIL_WINDOW wide, else one compact selector above it; the title and × stay, and each
# page scrolls on its own and keeps its place when another is shown (its own ScrollContainer in the TabContainer,
# whose tab bar is hidden).
#
# It fills all the free area (`region`: the HUD's settings_region(): right of the room info panel, which no window
# covers, down over the lower panels to the screen's bottom), followed on every layout; restrained text, no tooltips; Escape (Close dialog:
# DialogStack) or its × closes it.

## A tab was shown (opened on it, or chosen): its page, if any, is read afresh by whoever owns it.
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
const COLUMN_WIDTH: float = 260.0
## The category rail's reserved width, and the least window width it stands in (else the selector) (FEAT.432).
const RAIL_WIDTH: float = 180.0
const RAIL_WINDOW: float = 820.0
## Below a short page's rows before the window ends (place()).
const SHORT_PAGE_SPARE: float = 16.0
const REFRESH_SECONDS: float = 0.5

var registry: MenuRegistry
## (entry: MenuRegistry.Entry) -> String: an entry's words with its key (EdgeMenu.text_of()); unset, its label.
var words_of: Callable
## () -> Rect2: the area the window fills on screen; unset, the whole viewport.
var region: Callable

var title := HudStyle.label("Settings", HudStyle.WINDOW_SIZE, HudStyle.TITLE)
var close_button := Button.new()
var tabs := TabContainer.new()
## The categories (FEAT.432): the rail's buttons by tab, and the narrow window's selector.
var rail := VBoxContainer.new()
var rail_buttons: Dictionary[String, Button] = {}
var selector := OptionButton.new()
## The embedded pages by tab.
var pages: Dictionary[String, Control] = {}
## Each drawn row's control by its entry's id (a choice's drop-down under each of its choices' ids), for refresh()
## and for whoever presses them (a test).
var controls: Dictionary[StringName, Control] = {}
## The lines under rows (FEAT.432: an entry's note, or its off_reason while greyed) by the entry's id.
var row_notes: Dictionary[StringName, Label] = {}
## Per tab, the column box its rows stand in.
var _boxes: Dictionary[String, Container] = {}
var _column: VBoxContainer
var _filling: bool = false
var _since: float = 0.0

func _init() -> void:
	name = "SettingsWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 8)
	add_child(frame)
	close_button.name = "Close"
	frame.add_child(HudStyle.window_head(title, close, [], close_button))
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(tabs)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	tabs.tabs_visible = false
	selector.name = "CategorySelector"
	selector.visible = false
	HudStyle.keep_keys_away(selector)
	frame.add_child(selector)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	frame.add_child(body)
	rail.name = "CategoryRail"
	rail.custom_minimum_size.x = RAIL_WIDTH
	rail.add_theme_constant_override("separation", 2)
	body.add_child(rail)
	var group := ButtonGroup.new()
	for tab: String in TABS:
		var button := HudStyle.window_button(null, tab, &"", func() -> void: show_category(tab))
		button.name = tab
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rail.add_child(button)
		rail_buttons[tab] = button
		selector.add_item(tab)
	selector.item_selected.connect(func(index: int) -> void: show_category(TABS[index]))
	body.add_child(tabs)
	for tab: String in TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		# The columns flow: one that does not fit beside the others goes under them, never off to the side (FEAT.367: the
		# Interface tab scrolled sideways at 1280 x 800).
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var box := HFlowContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("h_separation", 28)
		box.add_theme_constant_override("v_separation", 16)
		scroll.add_child(box)
		tabs.add_child(scroll)
		_boxes[tab] = box
	tabs.tab_changed.connect(func(_index: int) -> void:
		mark_category()
		if visible:
			show_tab_content())
	mark_category()

## `page` stands as the whole of tab `tab`, in place of rows drawn from the registry.
func add_page(tab: String, page: Control) -> void:
	var flow: Container = _boxes.get(tab)
	if flow == null:
		return
	pages[tab] = page
	# A page stands alone in a box that fills the tab, height too (FIX.458's note: the keys list stopped half way
	# down); it scrolls only where its own least height does not fit.
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = flow.get_parent()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.remove_child(flow)
	flow.queue_free()
	scroll.add_child(box)
	_boxes[tab] = box
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if page.get_parent() != null:
		page.get_parent().remove_child(page)
	box.add_child(page)
	page.visible = true

## Opens the window on `tab` ("" keeps the last one), with every value as it stands, where it may stand.
func open(tab: String = "") -> void:
	if not tab.is_empty() and tab in TABS:
		tabs.current_tab = TABS.find(tab)
	visible = true
	place()
	show_tab_content()

## The gear's and the menu's way: open on `tab`, or close if it is already open there.
func toggle(tab: String) -> void:
	if visible and current() == tab:
		close()
	else:
		open(tab)

func close() -> void:
	visible = false

## Shows category `tab` (the rail or the selector).
func show_category(tab: String) -> void:
	if tab in TABS:
		tabs.current_tab = TABS.find(tab)

## The rail and the selector mark the tab in front.
func mark_category() -> void:
	var tab: String = current()
	if rail_buttons.has(tab):
		rail_buttons[tab].set_pressed_no_signal(true)
	selector.select(TABS.find(tab))

## The rail where the region given is wide enough, else the selector (FEAT.432). The region, not the window: the rail
## itself holds the window wider than a narrow region.
func fit_categories(width: float) -> void:
	var wide: bool = width >= RAIL_WINDOW
	rail.visible = wide
	selector.visible = not wide

## The tab in front.
func current() -> String:
	return TABS[tabs.current_tab] if tabs.current_tab >= 0 and tabs.current_tab < TABS.size() else ""

## Exactly `region`; the columns scroll where they do not fit.
func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else Rect2()
	if area.size.x < 120.0 or area.size.y < 80.0:
		area = get_viewport_rect()
	fit_categories(area.size.x)
	position = area.position
	size = area.size
	# A short page drawn from the registry (Comfort's three rows) leaves the rest of the screen to the game: the window
	# keeps its top, width and navigation and ends under its rows (FEAT.432, the dialogs review page 6). The pages
	# (Graphics, Keys and aliases, Log and Transcript) fill the region.
	var tab: String = current()
	if not pages.has(tab) and _boxes.has(tab):
		var wanted: float = get_combined_minimum_size().y + _boxes[tab].get_combined_minimum_size().y + SHORT_PAGE_SPARE
		if wanted < area.size.y:
			size = Vector2(area.size.x, wanted)

func show_tab_content() -> void:
	var tab: String = current()
	if not pages.has(tab):
		build(tab)
	tab_shown.emit(tab)
	# The window's height follows the page shown (place(): a short page ends under its rows).
	place.call_deferred()

# -- Rows drawn from the registry --------------------------------------------------------------------

## Tab `tab`'s rows anew from the registry.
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
	_column = null
	start_column(box, "")
	for entry: MenuRegistry.Entry in registry.entries(PATH + "/" + tab):
		match entry.kind:
			MenuRegistry.Kind.SEPARATOR:
				if entry.label.is_empty():
					_column.add_child(spacer())
				else:
					start_column(box, entry.label)
			MenuRegistry.Kind.CHECK, MenuRegistry.Kind.RADIO:
				_column.add_child(check_row(entry))
				add_row_note(entry)
			MenuRegistry.Kind.SUBMENU:
				_column.add_child(group_row(entry))
				add_row_note(entry)
			MenuRegistry.Kind.ITEM:
				_column.add_child(button_of(entry))
				add_row_note(entry)
	# A first column that nothing went into before the first heading is dropped.
	if box.get_child_count() > 1 and (box.get_child(0) as VBoxContainer).get_child_count() == 0:
		box.get_child(0).queue_free()
		box.remove_child(box.get_child(0))
	_filling = false
	refresh()

## The line under an entry's row where it has a note or a reason to be greyed (FEAT.432, the dialogs review page 6).
func add_row_note(entry: MenuRegistry.Entry) -> void:
	if entry.note.is_empty() and entry.off_reason.is_empty():
		return
	var line := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
	line.name = String(entry.id).replace(".", "_") + "_note"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = COLUMN_WIDTH
	_column.add_child(line)
	row_notes[entry.id] = line

func start_column(box: Container, heading: String) -> void:
	_column = VBoxContainer.new()
	_column.custom_minimum_size.x = COLUMN_WIDTH
	_column.add_theme_constant_override("separation", 4)
	box.add_child(_column)
	if not heading.is_empty():
		_column.add_child(HudStyle.label(heading, HudStyle.BODY_SIZE, HudStyle.TITLE))

func spacer() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = 6.0
	return gap

func words(entry: MenuRegistry.Entry) -> String:
	return str(words_of.call(entry)) if words_of.is_valid() else entry.label

func check_row(entry: MenuRegistry.Entry) -> CheckBox:
	var box := CheckBox.new()
	box.name = String(entry.id).replace(".", "_")
	box.text = words(entry)
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	var id: StringName = entry.id
	box.toggled.connect(func(_on: bool) -> void:
		if not _filling:
			run(id))
	controls[id] = box
	return box

func button_of(entry: MenuRegistry.Entry) -> Button:
	var made := Button.new()
	made.name = String(entry.id).replace(".", "_")
	made.text = words(entry)
	made.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	HudStyle.keep_keys_away(made)
	var id: StringName = entry.id
	made.pressed.connect(func() -> void: run(id))
	controls[id] = made
	return made

## A submenu: its choices as one drop-down beside its name, and its other entries as buttons under it (a lone check
## beside the drop-down).
func group_row(group: MenuRegistry.Entry) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	var choices: Array[MenuRegistry.Entry] = []
	var others: Array[MenuRegistry.Entry] = []
	for entry: MenuRegistry.Entry in registry.entries(group.child_path()):
		if entry.kind == MenuRegistry.Kind.RADIO:
			choices.append(entry)
		elif entry.kind in [MenuRegistry.Kind.ITEM, MenuRegistry.Kind.CHECK]:
			others.append(entry)
	var row := HBoxContainer.new()
	# Under a heading that its name begins with ("Labels in third person: Place names"), the rest of the name alone.
	var heading: Label = _column.get_child(0) as Label if _column != null and _column.get_child_count() > 0 else null
	var words: String = group.label
	if heading != null and words.begins_with(heading.text + ": "):
		words = words.trim_prefix(heading.text + ": ")
	var label: Label = HudStyle.label(words, HudStyle.SMALL_SIZE, HudStyle.TEXT if not choices.is_empty() else HudStyle.DIM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	# A lone switch beside the choices ("Show", Small / Normal / Large) stands on the same line, before them.
	if not choices.is_empty() and others.size() == 1 and others[0].kind == MenuRegistry.Kind.CHECK:
		row.add_child(check_row(others[0]))
		others.clear()
	if not choices.is_empty():
		var picker := OptionButton.new()
		picker.name = group.label.replace(" ", "")
		picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		picker.custom_minimum_size.x = 150.0
		picker.fit_to_longest_item = false
		HudStyle.keep_keys_away(picker)
		var ids: Array[StringName] = []
		for entry: MenuRegistry.Entry in choices:
			picker.add_item(entry.label, ids.size())
			ids.append(entry.id)
			controls[entry.id] = picker
		picker.item_selected.connect(func(index: int) -> void:
			if not _filling and index >= 0 and index < ids.size():
				run(ids[index]))
		row.add_child(picker)
	column.add_child(row)
	if not others.is_empty():
		var buttons := HFlowContainer.new()
		buttons.add_theme_constant_override("h_separation", 6)
		buttons.add_theme_constant_override("v_separation", 4)
		for entry: MenuRegistry.Entry in others:
			buttons.add_child(check_row(entry) if entry.kind == MenuRegistry.Kind.CHECK else button_of(entry))
		column.add_child(buttons)
	return column

## Does what choosing the entry does, then shows every value as it now stands.
func run(id: StringName) -> void:
	if registry != null:
		registry.run(id)
	refresh()

## The ticks, the choices and the greyed rows as they stand now.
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
			# A choice greyed (its entry's condition: Discovery's minimap while the mode is off) greys the drop-down.
			picker.disabled = not entry.is_enabled()
			if entry.is_ticked():
				for index: int in picker.item_count:
					if picker.get_item_text(index) == entry.label:
						picker.select(index)
		elif control is Button:
			(control as Button).disabled = not entry.is_enabled()
	for id: StringName in row_notes:
		var line: Label = row_notes[id]
		var noted: MenuRegistry.Entry = registry.find(id)
		if noted == null or not is_instance_valid(line):
			continue
		line.text = noted.off_reason if not noted.is_enabled() and not noted.off_reason.is_empty() else noted.note
		line.visible = not line.text.is_empty()
	_filling = false

func _process(delta: float) -> void:
	if not visible:
		return
	# A key (M, V) or another place may change a value while the window is open.
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
