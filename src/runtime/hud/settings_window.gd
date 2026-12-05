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
# (MenuRegistry), so a setting stays registered by the feature that owns it. Every row is one settings row (row(), the
# UX review of 2026-12-03, ST2): its words left (SMALL), its control right-aligned in one column (a tick, a drop-down
# for a submenu of choices with its other entries as buttons under it, a button for an item), its key at the far right
# (TINY dim), its note under its words (TINY dim). A labelled separator starts a group: its heading in small capitals
# with a rule under it (HudStyle.group_heading()). Columns of groups (WindowColumns), each ROW_MOST wide at most,
# side by side where the page would scroll and the region has the width (FIX.918). The Graphics and Log
# and Transcript pages draw their rows with the same row() and group_heading(), so a setting looks one way in every
# tab. Every change applies at once unless its note says when it does.
#
# The categories (FEAT.432, the dialogs review pages 2 and 6): a rail of the seven at a reserved width left of the page,
# a rule between them, where the region is at least RAIL_WINDOW wide, else one compact selector above it; the shown
# category is "on" (an `accent` edge and `title` words, and a 2 px `accent` bar at its left, as a picked row has: ST4).
# The title and × stay, and each page scrolls on its own and keeps its place when another is shown (its own
# ScrollContainer in the TabContainer, whose tab bar is hidden).
#
# Its size (ST1, the guide's 8.2): the Workspace class's width (WindowPlace.class_width()), within the region given
# (`region`: the HUD's settings_region(), right of the room info panel, which no window covers), and as tall as its
# tallest page up to the class's share of the region, so it keeps one size and place whichever category shows and a
# page of six ticks no longer stands in a screen-sized frame. Escape (Close dialog: DialogStack) or its × closes it.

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
## The settings rows' column (ST2): at most this wide; the control column's width, and the key column's.
const ROW_MOST: float = 560.0
## The least width a row leaves its words (FIX.918: a column of groups side by side is no narrower than its rows' words
## at this, the control column and the key).
const WORDS_LEAST: float = 130.0
const CONTROL_WIDTH: float = 240.0
const KEY_WIDTH: float = 64.0
## The category rail's reserved width, and the least region width it stands in (else the selector) (FEAT.432): at
## 1280 wide the region beside the room panel is about 750, and the rail stands there (the 2026-12-03 picture verdict:
## the selector hid every category behind a click, where the old window showed them all as tabs).
const RAIL_WIDTH: float = 144.0
const RAIL_WINDOW: float = 640.0
## The window's size class (guide 8.2).
const SIZE_CLASS: StringName = &"workspace"
const REFRESH_SECONDS: float = 0.5
## A page made of settings rows (the Graphics and the Log and Transcript pages join it in their embed()): it takes the
## rows' column width as the registry's tabs do (fit_rows()); the Keys page fills its tab.
const ROWS_PAGE: StringName = &"settings_rows_page"

## One settings row (ST2): `words` left, the control right-aligned in `cell`, the key at the far right, the note under
## the words; `extra` holds a submenu's other entries, under the line in the control column (`under`: never in the
## words' column, the picture verdict of 2026-12-03 found "Reset palette" alone there, FIX.857). Made by row().
class Row extends VBoxContainer:
	var line := HBoxContainer.new()
	var words: Label
	var cell := HBoxContainer.new()
	var key: Label
	var note: Label
	var extra := HFlowContainer.new()
	var under := HBoxContainer.new()

	## Shows the submenu's other entries under the line, or hides them with their line.
	func show_extra(on: bool) -> void:
		extra.visible = on
		under.visible = on

	## The words greyed with the control (a row that cannot be chosen now: guide 5.1, Disabled).
	func set_enabled(on: bool) -> void:
		HudStyle.tint(words, &"text" if on else &"text_dim")

var registry: MenuRegistry
## (entry: MenuRegistry.Entry) -> String: an entry's words with its key (EdgeMenu.text_of()); unset, its label.
var words_of: Callable
## () -> Rect2: the area the window stands in on screen; unset, the whole viewport.
var region: Callable

var title := HudStyle.label("Settings", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var tabs := TabContainer.new()
## The categories (FEAT.432): the rail's buttons by tab, and the narrow window's selector.
var rail := VBoxContainer.new()
var rail_rule: Control = HudStyle.rule(true)
var rail_buttons: Dictionary[String, Button] = {}
var selector := OptionButton.new()
var body := HBoxContainer.new()
## The embedded pages by tab.
var pages: Dictionary[String, Control] = {}
## Each drawn row's control by its entry's id (a choice's drop-down under each of its choices' ids), for refresh()
## and for whoever presses them (a test).
var controls: Dictionary[StringName, Control] = {}
## Each drawn row by its entry's id (a submenu's row under its choices' and its other entries' ids too).
var rows: Dictionary[StringName, Row] = {}
## The lines under rows (FEAT.432: an entry's note, or its off_reason while greyed) by the entry's id.
var row_notes: Dictionary[StringName, Label] = {}
## Per tab, the box its groups (or its page) stand in.
var _boxes: Dictionary[String, Container] = {}
var _column: VBoxContainer
## The heading's words of the group being filled ("" before the first).
var _group_words: String = ""
var _filling: bool = false
var _since: float = 0.0
## Placings again this frame while the rows settle (place()); reset each frame.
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
	tabs.tabs_visible = false
	selector.name = "CategorySelector"
	selector.visible = false
	HudStyle.keep_keys_away(selector)
	frame.add_child(selector)
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	frame.add_child(body)
	rail.name = "CategoryRail"
	rail.custom_minimum_size.x = RAIL_WIDTH
	rail.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	body.add_child(rail)
	rail_rule.name = "RailRule"
	body.add_child(rail_rule)
	var group := ButtonGroup.new()
	for tab: String in TABS:
		var button := HudStyle.window_button(null, tab, &"", func() -> void: show_category(tab))
		button.name = tab
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mark_on(button)
		rail.add_child(button)
		rail_buttons[tab] = button
		selector.add_item(tab)
	selector.item_selected.connect(func(index: int) -> void: show_category(TABS[index]))
	body.add_child(tabs)
	for tab: String in TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		# One column; it never scrolls sideways (FEAT.367: the Interface tab scrolled sideways at 1280 x 800).
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# Its groups in columns where the window is wide and short (FIX.918: WindowColumns, spread in place()).
		var box := WindowColumns.new()
		box.name = "Groups"
		box.gap_rows = float(HudStyle.GAP_COLUMN)
		scroll.add_child(box)
		tabs.add_child(scroll)
		_boxes[tab] = box
	tabs.tab_changed.connect(func(_index: int) -> void:
		mark_category()
		if visible:
			show_tab_content())
	mark_category()

## The rail's "on" mark (ST4, guide 5.1 and 9.3): a 2 px `accent` bar at the left of the shown category's button, over
## the theme's on look (its `accent` edge and `title` words).
static func mark_on(button: Button) -> void:
	button.draw.connect(func() -> void:
		if button.button_pressed:
			button.draw_rect(Rect2(0.0, 0.0, 2.0, button.size.y), HudStyle.ink(button, &"accent")))
	button.toggled.connect(func(_on: bool) -> void: button.queue_redraw())

## One settings row (ST2): `words` left at SMALL, `control` right-aligned in the one control column (a drop-down fills
## it), `key` at the far right in TINY dim (its column kept on every row, keys or none), `note` under the words
## in TINY dim, hidden while empty. With no words the control stands in their place (an item's button). A tick's words
## switch it too. Every settings row is made here: the registry's, the Graphics page's and the Log and Transcript page's.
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
	# The key column is always kept, keys or none, so that the control column stands at one x on every page (the
	# 2026-12-03 verdict: the controls jumped 72 px sideways between pages with keys and pages without).
	made.key.visible = true
	made.line.add_child(made.key)
	# Its words keep WORDS_LEAST beside the control and key columns, however narrow its column (FIX.918).
	made.custom_minimum_size.x = WORDS_LEAST + CONTROL_WIDTH + KEY_WIDTH + 2.0 * HudStyle.GAP
	made.extra.name = "More"
	made.extra.add_theme_constant_override("h_separation", HudStyle.GAP)
	made.extra.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	# Under the line, in the control column: as wide as it, the key column's room kept at the right.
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

## The settings row `control` stands in, or null.
static func row_of(control: Node) -> Row:
	var up: Node = control
	while up != null and not up is Row:
		up = up.get_parent()
	return up as Row

## `page` stands as the whole of tab `tab`, in place of rows drawn from the registry.
func add_page(tab: String, page: Control) -> void:
	var groups: Container = _boxes.get(tab)
	if groups == null:
		return
	pages[tab] = page
	# A page stands alone in a box that fills the tab, height too (FIX.458's note: the keys list stopped half way
	# down); it scrolls only where its own least height does not fit.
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

## Opens the window on `tab` ("" keeps the last one), with every value as it stands, where it may stand.
func open(tab: String = "") -> void:
	if not tab.is_empty() and tab in TABS:
		tabs.current_tab = TABS.find(tab)
	visible = true
	# Every category drawn, so that the window is as tall as its tallest page whichever shows (ST1).
	for other: String in TABS:
		if other != current() and not pages.has(other):
			build(other)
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
		for button: Button in rail_buttons.values():
			button.queue_redraw()
	selector.select(TABS.find(tab))

## The rail where the region given is wide enough, else the selector (FEAT.432). The region, not the window: the rail
## itself holds the window wider than a narrow region.
func fit_categories(width: float) -> void:
	var wide: bool = width >= RAIL_WINDOW
	rail.visible = wide
	rail_rule.visible = wide
	selector.visible = not wide

## The tab in front.
func current() -> String:
	return TABS[tabs.current_tab] if tabs.current_tab >= 0 and tabs.current_tab < TABS.size() else ""

## In the region from its top left: the Workspace class's width within the region, as tall as the tallest page up to
## the class's share of the region (ST1). The pages scroll where they do not fit.
func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else Rect2()
	if area.size.x < 120.0 or area.size.y < 80.0:
		area = get_viewport_rect()
	fit_categories(area.size.x)
	HudStyle.window_type(self)
	var width: float = minf(WindowPlace.class_width(SIZE_CLASS, area.size), area.size.x)
	fit_rows(width)
	var most: float = area.size.y * float(WindowPlace.CLASSES[SIZE_CLASS]["tall"])
	# Every page's groups in as many columns as keep the tallest page within the room, the region's width allowing
	# (FIX.918, the one rule: WindowColumns.spread()); one count for all, so the window keeps one size (ST1).
	var pages_now: Array[WindowColumns] = []
	for tab: String in TABS:
		if _boxes.get(tab) is WindowColumns:
			pages_now.append(_boxes[tab] as WindowColumns)
	# What the window takes beside a page: its margins, the rail and the gaps (fit_rows()'s own sum).
	var around: float = 2.0 * HudStyle.WINDOW_MARGIN + HudStyle.GAP_GROUP + (RAIL_WIDTH + 1.0 + 2.0 * HudStyle.GAP_GROUP if rail.visible else 0.0)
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
	# Rows just typed or wrapped to a new width measure again once laid out: placed again until the size holds.
	if not size.is_equal_approx(was) and _settling < 3:
		_settling += 1
		place.call_deferred()

## The groups' column: ROW_MOST wide at most, narrower where the page is (ST2).
func fit_rows(width: float) -> void:
	var page: float = width - 2.0 * HudStyle.WINDOW_MARGIN - HudStyle.GAP_GROUP
	if rail.visible:
		page -= RAIL_WIDTH + 1.0 + 2.0 * HudStyle.GAP_GROUP
	var column: float = roundf(clampf(page, 0.0, ROW_MOST))
	for tab: String in TABS:
		if pages.has(tab) and pages[tab].is_in_group(ROWS_PAGE):
			pages[tab].size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			pages[tab].custom_minimum_size.x = column
		elif _boxes.get(tab) is WindowColumns:
			# One column: the rows' one width (every page's control column at one x); side by side, as narrow as the
			# rows allow (WORDS_LEAST words beside the control column).
			(_boxes[tab] as WindowColumns).column_least = column
			(_boxes[tab] as WindowColumns).many_least = 0.0

## The height the window wants: its head and navigation, and its tallest page.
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
	tab_shown.emit(tab)
	# Placed again once the page shown has its rows laid out (their notes wrap to the width given).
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
	# A first group that nothing went into before the first heading is dropped.
	if box.get_child_count() > 1 and (box.get_child(0) as VBoxContainer).get_child_count() == 0:
		box.get_child(0).queue_free()
		box.remove_child(box.get_child(0))
	_filling = false
	refresh()

## `made` stands in the group being filled as `entry`'s row; its note shows the entry's note, or its off_reason while
## greyed (FEAT.432, the dialogs review page 6).
func add_row(entry: MenuRegistry.Entry, made: Row) -> void:
	made.name = String(entry.id).replace(".", "_") + "_row"
	_column.add_child(made)
	rows[entry.id] = made
	if entry.note.is_empty() and entry.off_reason.is_empty():
		return
	made.note.name = String(entry.id).replace(".", "_") + "_note"
	row_notes[entry.id] = made.note

## A new group in `box`, headed `words` (none for the rows before the first heading).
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

## The key words_of() shows after an entry's label ("Large map   [M]": "M"), or "".
func key_of(entry: MenuRegistry.Entry) -> String:
	var rest: String = words(entry).trim_prefix(entry.label).strip_edges()
	return rest.trim_prefix("[").trim_suffix("]") if rest.begins_with("[") and rest.ends_with("]") else ""

## A tick for `entry`; its words on it only where it stands without a row of its own (`worded`: beside a drop-down).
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

## A submenu: one row, its choices one drop-down in the control column (a lone check before it), its other entries as
## buttons and ticks under the row.
func group_row(group: MenuRegistry.Entry) -> void:
	var choices: Array[MenuRegistry.Entry] = []
	var others: Array[MenuRegistry.Entry] = []
	for entry: MenuRegistry.Entry in registry.entries(group.child_path()):
		if entry.kind == MenuRegistry.Kind.RADIO:
			choices.append(entry)
		elif entry.kind in [MenuRegistry.Kind.ITEM, MenuRegistry.Kind.CHECK]:
			others.append(entry)
	# Under a heading that its name begins with ("Labels in third person: Place names"), the rest of the name alone.
	var shown: String = group.label
	if not _group_words.is_empty() and shown.begins_with(_group_words + ": "):
		shown = shown.trim_prefix(_group_words + ": ")
	var picker: OptionButton = null
	if not choices.is_empty():
		picker = OptionButton.new()
		picker.name = group.label.replace(" ", "")
		picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		# As wide as its longest choice, never cut (the verdict: "Charcoal, parchment and m"); the column's width
		# holds the usual ones, so the column keeps its x.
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
	# A lone switch beside the choices ("Show", Small / Normal / Large) stands before them, in the control column.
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

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.settings_window")
	process_frame_work(delta)
	FrameBudget.end(&"hud.settings_window")

func process_frame_work(delta: float) -> void:
	_settling = 0
	if not visible:
		return
	# A key (M, V) or another place may change a value while the window is open.
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
