class_name OfflineScreen
extends PanelContainer

signal play_profile(slug: String)
signal new_profile_pressed
signal back_pressed

const COLUMNS: Array[Dictionary] = [
	{"title": "Name", "width": 0.0},
	{"title": "Character", "width": 0.0},
	{"title": "Discovery", "width": 72.0},
]

var store: ProfileStore
var races: ProfileRaces
var row_panels: Dictionary[String, ListRow] = {}
var selected: String = ""
var _restore_selection: bool = false

var title := HudStyle.text("Play offline", HudStyle.WINDOW_SIZE, &"title")
var subtitle := HudStyle.text("Offline, the map is travelled freely; MUME is not asked.", HudStyle.TINY_SIZE, &"text_dim")
var rows := VBoxContainer.new()
var rows_scroll: ScrollContainer
var header_margin := VBoxContainer.new()
var empty_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var list_heading := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var kind_button := Button.new()
var showing_mume: bool = false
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
	column.add_child(HudStyle.window_head(title, Callable()))
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", HudStyle.GAP)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tools.add_child(subtitle)
	HudStyle.window_button(kind_button, "", &"", func() -> void: show_kind(not showing_mume))
	kind_button.name = "Kind"
	kind_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(kind_button)
	HudStyle.window_button(new_button, "New offline character…", &"", func() -> void: new_profile_pressed.emit())
	new_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(new_button)
	column.add_child(tools)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list)
	list_heading.name = "ListHeading"
	list.add_child(list_heading)
	header_margin.name = "Header"
	header_margin.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	header_margin.add_child(HudStyle.list_head(COLUMNS))
	header_margin.add_child(HudStyle.rule())
	list.add_child(header_margin)
	rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	rows_scroll = HudStyle.scroll_body(rows)
	list.add_child(rows_scroll)
	list.add_child(empty_label)
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(details)
	play_button.name = "PlaySelected"
	HudStyle.window_button(play_button, "Play", &"primary", play_selection)
	HudStyle.window_button(back_button, "Back", &"", func() -> void: back_pressed.emit())
	column.add_child(HudStyle.window_foot([back_button, play_button] as Array[Button]))

func bind(profiles: ProfileStore, table: ProfileRaces) -> void:
	store = profiles
	races = table

func open() -> void:
	if _restore_selection and not selected.is_empty():
		var previous := row_panels.keys()
		show_kind(showing_mume, selected)
		if previous != row_panels.keys():
			show_kind(false)
	else:
		show_kind(false)
	_restore_selection = false
	visible = true

func show_kind(mume: bool, keep_selected: String = "") -> void:
	showing_mume = mume
	selected = keep_selected
	list_heading.text = "MUME characters, played offline" if mume else "Offline characters"
	kind_button.text = "Offline characters…" if mume else "MUME characters…"
	empty_label.text = "No MUME profiles." if mume else "No offline characters yet · New offline character…"
	build_rows()
	if store != null and not row_panels.has(selected):
		select(store.last_slug(not mume))

func close(restore_selection: bool = false) -> void:
	_restore_selection = restore_selection
	visible = false

func build_rows() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	row_panels.clear()
	var listed: Array[Dictionary] = []
	if store != null:
		listed = store.list() if showing_mume else store.list_offline()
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
	show_selection()

func build_row(slug: String, profile: Dictionary) -> ListRow:
	var name_cell := HudStyle.text(ProfileStore.label_of(profile), HudStyle.SMALL_SIZE, &"title")
	name_cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var discovery: String = "On" if str(profile.get("mode", "")) == "explorer" else "Off"
	var row := ListRow.new([name_cell, character_of(profile, name_cell.text), discovery], COLUMNS)
	row.name = "Row_" + slug
	row.index = row_panels.size()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.tint(row.cells()[2], &"text_dim")
	row.picked.connect(func(_row: ListRow) -> void: select(slug))
	row.activated.connect(func(_row: ListRow) -> void:
		select(slug)
		play_profile.emit(slug))
	row_panels[slug] = row
	row.paint()
	return row

func character_of(profile: Dictionary, profile_name: String) -> String:
	var observed: Dictionary = TypedRead.dict_of(ProfileStore.get_field(profile, "observed"))
	var race: String = TypedRead.text(observed, "race")
	var klass: String = class_name_of(TypedRead.text(observed, "class")).to_lower()
	var kind: String = ("%s %s" % [race, klass]).strip_edges()
	var facts: PackedStringArray = []
	if not kind.is_empty():
		facts.append(kind)
	var level: int = TypedRead.int_of(observed, "level")
	if level > 0:
		facts.append("level %d" % level)
	var description: String = ", ".join(facts)
	var character: String = TypedRead.text(observed, "name").strip_edges()
	if character.is_empty() or character.nocasecmp_to(profile_name.strip_edges()) == 0:
		return description
	return character if description.is_empty() else "%s · %s" % [character, description]

func details_of(profile: Dictionary) -> String:
	var observed: Dictionary = TypedRead.dict_of(ProfileStore.get_field(profile, "observed"))
	var level: int = TypedRead.int_of(observed, "level")
	var last: int = int(profile.get("last_used", 0))
	var parts: PackedStringArray = []
	for part: String in [race_name(profile), class_name_of(TypedRead.text(profile, "class"))]:
		if not part.is_empty():
			parts.append(part)
	if level > 0:
		parts.append("level %d" % level)
	parts.append("last played %s" % (Time.get_date_string_from_unix_time(last) if last > 0 else "never"))
	return "%s: %s." % [ProfileStore.label_of(profile), ", ".join(parts)]

func race_name(profile: Dictionary) -> String:
	var id: String = str(profile.get("race", ""))
	return str(races.race(id).get("name", id)) if races != null else id

func class_name_of(id: String) -> String:
	return str(races.klass(id).get("name", id)) if races != null else id

func select(slug: String) -> void:
	selected = slug if row_panels.has(slug) else ""
	show_selection()

func show_selection() -> void:
	for slug: String in row_panels:
		row_panels[slug].set_picked(slug == selected)
	play_button.disabled = selected.is_empty()
	var profile: Dictionary = store.load_profile(selected) if not selected.is_empty() and store != null else {}
	details.text = details_of(profile) if not profile.is_empty() else ("Choose a character; a double click plays it." if not row_panels.is_empty() else "")
	play_button.text = "Play %s" % ProfileStore.label_of(store.row(selected)) if not selected.is_empty() and store != null else "Play"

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
