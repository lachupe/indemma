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
# It only shows and asks; StartController plays what is chosen. Enter plays the selection, Escape is Back.

signal play_profile(slug: String)
signal new_profile_pressed
signal back_pressed

const WIDTH: float = 520.0
const COLUMNS: Array = [["Profile", 170.0], ["Role", 180.0], ["Discovery", 90.0]]
const ROW_HEIGHT: float = 28.0
const ROWS_SHOWN: int = 12

var store: ProfileStore
var races: ProfileRaces
## The profile rows, by slug, and the one a click selected.
var row_panels: Dictionary[String, PanelContainer] = {}
var selected: String = ""

var title := HudStyle.label("Play offline", HudStyle.WINDOW_SIZE, HudStyle.TITLE)
var subtitle := HudStyle.label("Your stored profiles. Offline, the map is travelled freely; MUME is not asked.", HudStyle.TINY_SIZE, HudStyle.DIM)
var rows := VBoxContainer.new()
var rows_scroll := ScrollContainer.new()
## The columns' header, hidden over an empty list (FIX.776 O1).
var header_margin := MarginContainer.new()
var empty_label := HudStyle.label("No profiles yet: Create profile… makes one.", HudStyle.SMALL_SIZE, HudStyle.DIM)
## The selected profile's other facts: race, class, the level last seen, when it was last played.
var details := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var play_button := Button.new()
var new_button := Button.new()
var back_button := Button.new()

func _init() -> void:
	name = "OfflineScreen"
	visible = false
	custom_minimum_size.x = WIDTH
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	# A step screen: "Back" is navigation, in the foot's dismiss place, no "×" (decided by Fable, 2026-11-12).
	column.add_child(HudStyle.window_head(title, Callable()))
	# The list's head: what it is, and Create profile… at its right (FEAT.436).
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(subtitle)
	HudStyle.window_button(new_button, "Create profile…", &"", func() -> void: new_profile_pressed.emit())
	new_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(new_button)
	column.add_child(head)
	column.add_child(HSeparator.new())
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	for entry: Array in COLUMNS:
		var cell := HudStyle.label(str(entry[0]), HudStyle.TINY_SIZE, HudStyle.DIM)
		cell.custom_minimum_size.x = float(entry[1])
		header.add_child(cell)
	header_margin.name = "Header"
	header_margin.add_theme_constant_override("margin_left", 6)
	header_margin.add_child(header)
	column.add_child(header_margin)
	rows.add_theme_constant_override("separation", 2)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_scroll.add_child(rows)
	column.add_child(rows_scroll)
	column.add_child(empty_label)
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(details)
	column.add_child(HSeparator.new())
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
	rows_scroll.custom_minimum_size.y = minf(row_panels.size(), ROWS_SHOWN) * (ROW_HEIGHT + 2.0)
	show_selection()

func build_row(slug: String, profile: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.name = "Row_" + slug
	row.custom_minimum_size.y = ROW_HEIGHT
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(event: InputEvent) -> void: on_row_input(slug, row, event))
	row_panels[slug] = row
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	row.add_child(line)
	var cells: Array = [
		[str(profile.get("name", slug)), HudStyle.BODY_SIZE, HudStyle.TITLE],
		[role_of(profile), HudStyle.SMALL_SIZE, HudStyle.TEXT],
		["On" if str(profile.get("mode", "")) == "explorer" else "Off", HudStyle.SMALL_SIZE, HudStyle.DIM],
	]
	for index: int in range(cells.size()):
		var cell: Array = cells[index]
		var label := HudStyle.label(str(cell[0]), int(cell[1]), cell[2])
		label.custom_minimum_size.x = float((COLUMNS[index] as Array)[1])
		label.clip_text = true
		line.add_child(label)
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

func on_row_input(slug: String, row: Control, event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	select(slug)
	if click.double_click:
		play_profile.emit(slug)
	row.accept_event()

func select(slug: String) -> void:
	selected = slug if row_panels.has(slug) else ""
	show_selection()

func show_selection() -> void:
	for slug: String in row_panels:
		var chosen: bool = slug == selected
		var ground := HudStyle.soft_panel(Color(0.42, 0.38, 0.22, 0.55) if chosen else Color(0.2, 0.22, 0.24, 0.3), 6, 6.0, 3.0)
		if chosen:
			ground.border_color = HudStyle.TITLE
			ground.set_border_width_all(1)
		row_panels[slug].add_theme_stylebox_override("panel", ground)
	play_button.disabled = selected.is_empty()
	var profile: Dictionary = store.load_profile(selected) if not selected.is_empty() and store != null else {}
	details.text = details_of(profile) if not profile.is_empty() else ("Click a profile to see more; a double click plays it." if not row_panels.is_empty() else "")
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
