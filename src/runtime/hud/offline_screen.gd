class_name OfflineScreen
extends PanelContainer

# Play offline (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): the stored profiles, shown as the account
# menu's characters are (the user: "you may list it as account menu and its characters, but this should literally
# be profiles we have stored"). One row a profile: its name, the MUME character it plays, race, class, the level
# last seen, the map mode and when it was last played. A click selects, Play or a double click plays it offline
# (free travel; nothing goes to MMapper or MUME); New profile… makes one; Back returns to the start window.
#
# FEAT.436 (the dialogs review page 3: "a shorter list with name, role and discovery mode, plus selection details when
# relevant. Keep Back and Play together and show Create profile in the list header or empty state"): the rows hold the
# profile's name, its role (the MUME character it plays, or an explorer of the map) and Discovery; race, class, the level
# last seen and when it was last played stand on a line for the selection; Create profile… at the list's head; the foot
# is [Back] [Play name].
#
# The Fable review of 2026-12-03 (A7): a List window (WindowPlace.fit()), its rows the one ListRow under one list head,
# the picked one with the bronze bar, the rule under the head the window's own.
#
# It only shows and asks; StartController plays what is chosen. Enter plays the selection, Escape is Back.

signal play_profile(slug: String)
signal new_profile_pressed
signal back_pressed

## The list's columns (guide 9.2): the profile's name expands, the role and Discovery as wide as their words.
const COLUMNS: Array[Dictionary] = [{"title": "Profile", "width": 0.0}, {"title": "Role", "width": 180.0},
	{"title": "Discovery", "width": 72.0}]

var store: ProfileStore
var races: ProfileRaces
## The profile rows, by slug, and the one a click selected.
var row_panels: Dictionary[String, ListRow] = {}
var selected: String = ""

var title := HudStyle.text("Play offline", HudStyle.WINDOW_SIZE, &"title")
var subtitle := HudStyle.text("Offline, the map is travelled freely; MUME is not asked.", HudStyle.TINY_SIZE, &"text_dim")
var rows := VBoxContainer.new()
var rows_scroll: ScrollContainer
## The columns' head with its rule, hidden over an empty list (FIX.776 O1).
var header_margin := VBoxContainer.new()
var empty_label := HudStyle.text("No profiles yet · Create profile…", HudStyle.SMALL_SIZE, &"text_dim")
## The selected profile's other facts: race, class, the level last seen, when it was last played.
var details := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var play_button := Button.new()
var new_button := Button.new()
var back_button := Button.new()

func _init() -> void:
	name = "OfflineScreen"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"list")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	# A step screen: "Back" is navigation, in the foot's dismiss place, no "×" (decided by Fable, 2026-11-12).
	column.add_child(HudStyle.window_head(title, Callable()))
	# Over the list: what it is, and Create profile… at its right (FEAT.436; guide 9.6).
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", HudStyle.GAP)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tools.add_child(subtitle)
	HudStyle.window_button(new_button, "Create profile…", &"", func() -> void: new_profile_pressed.emit())
	new_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(new_button)
	column.add_child(tools)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(list)
	header_margin.name = "Header"
	header_margin.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", HudStyle.GAP)
	indent.add_theme_constant_override("margin_right", HudStyle.GAP)
	indent.add_child(HudStyle.list_head(COLUMNS))
	header_margin.add_child(indent)
	header_margin.add_child(HudStyle.rule())
	list.add_child(header_margin)
	rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	rows_scroll = HudStyle.scroll_body(rows)
	list.add_child(rows_scroll)
	list.add_child(empty_label)
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(details)
	# [Back] [Play name] together: dismiss left of the primary (FEAT.239, FEAT.436).
	play_button.name = "PlaySelected"
	HudStyle.window_button(play_button, "Play", &"primary", play_selection)
	HudStyle.window_button(back_button, "Back", &"", func() -> void: back_pressed.emit())
	column.add_child(HudStyle.window_foot([back_button, play_button] as Array[Button]))

func bind(profiles: ProfileStore, table: ProfileRaces) -> void:
	store = profiles
	races = table

## The list, the profile played last selected.
func open() -> void:
	build_rows()
	if selected.is_empty() and store != null:
		select(store.last_slug())
	visible = true

func close() -> void:
	visible = false

func build_rows() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_panels.clear()
	var listed: Array[Dictionary] = store.list() if store != null else []
	for entry: Dictionary in listed:
		var slug: String = str(entry.get("slug", ""))
		var profile: Dictionary = store.load_profile(slug)
		if profile.is_empty():
			continue
		rows.add_child(build_row(slug, profile))
	if not row_panels.has(selected):
		selected = ""
	empty_label.visible = row_panels.is_empty()
	header_margin.visible = not row_panels.is_empty()
	# As tall as the rows; WindowPlace.fit_bodies() shortens it to the room (guide 8.3).
	rows_scroll.custom_minimum_size.y = row_panels.size() * (HudStyle.LIST_ROW + HudStyle.GAP_LIST_ROW)
	show_selection()

## A profile's row (ListRow, guide 9.3): its name in `title`, its role, Discovery. A click selects, a double click plays.
func build_row(slug: String, profile: Dictionary) -> ListRow:
	var name_cell := HudStyle.text(str(profile.get("name", slug)), HudStyle.SMALL_SIZE, &"title")
	name_cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var row := ListRow.new([name_cell, role_of(profile), "On" if str(profile.get("mode", "")) == "explorer" else "Off"], COLUMNS)
	row.name = "Row_" + slug
	row.index = row_panels.size()
	# Clicks are the row's; the wheel passes on to the rows' scroll.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.tint(row.cells()[2], &"text_dim")
	row.picked.connect(func(_row: ListRow) -> void: select(slug))
	row.activated.connect(func(_row: ListRow) -> void:
		select(slug)
		play_profile.emit(slug))
	row_panels[slug] = row
	row.paint()
	return row

## A profile's role: the MUME character it plays (its own name where it has no other), as the account's list shows it.
static func role_of(profile: Dictionary) -> String:
	var character: String = str(profile.get("character", ""))
	return "plays %s" % (character if not character.is_empty() else str(profile.get("name", "")))

## The selection's line: race, class, the level last seen and when it was last played.
func details_of(profile: Dictionary) -> String:
	var observed: Dictionary = profile.get("observed", {}) if profile.get("observed") is Dictionary else {}
	var level: int = int(observed.get("level", 0)) if observed.get("level") is int or observed.get("level") is float else 0
	var last: int = int(profile.get("last_used", 0))
	var parts: PackedStringArray = []
	for part: String in [race_name(profile), class_name_of(profile)]:
		if not part.is_empty():
			parts.append(part)
	if level > 0:
		parts.append("level %d" % level)
	parts.append("last played %s" % (Time.get_date_string_from_unix_time(last) if last > 0 else "never"))
	return "%s: %s." % [str(profile.get("name", "")), ", ".join(parts)]

func race_name(profile: Dictionary) -> String:
	var id: String = str(profile.get("race", ""))
	return str(races.race(id).get("name", id)) if races != null else id

func class_name_of(profile: Dictionary) -> String:
	var id: String = str(profile.get("class", ""))
	return str(races.klass(id).get("name", id)) if races != null else id

func select(slug: String) -> void:
	selected = slug if row_panels.has(slug) else ""
	show_selection()

func show_selection() -> void:
	for slug: String in row_panels:
		row_panels[slug].set_picked(slug == selected)
	play_button.disabled = selected.is_empty()
	var profile: Dictionary = store.load_profile(selected) if not selected.is_empty() and store != null else {}
	details.text = details_of(profile) if not profile.is_empty() else ("Choose a profile; a double click plays it." if not row_panels.is_empty() else "")
	play_button.text = "Play %s" % str(store.row(selected).get("name", selected)) if not selected.is_empty() and store != null else "Play"

func play_selection() -> void:
	if not selected.is_empty():
		play_profile.emit(selected)

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			play_selection()
			get_viewport().set_input_as_handled()
		# Escape is Close dialog (TODO 9.7): back_pressed, through DialogStack.
