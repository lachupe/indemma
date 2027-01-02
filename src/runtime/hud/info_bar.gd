class_name InfoBar
extends PanelContainer


signal description_toggled(shown: bool)
signal autoresize_toggled(on: bool)
signal room_props_toggled(on: bool)
signal row_clicked(kind: StringName, key: Variant)
signal row_pressed(kind: StringName, key: Variant, press: InputEventMouseButton)
signal place_verb_pressed(role: String)
signal details_requested
signal place_card_requested
signal mode_toggled(modern: bool)
signal words_changed
signal exit_clicked(direction: String, door_name: String, is_door: bool, is_open: bool, button_index: int)

const NOTICE_SECONDS: float = 4.0
const DEATHTRAP_SECONDS: float = 3.0
const ID_GAP: float = 8.0
const COPY_GAP: float = 4.0
const LINE_GAP: int = 1
const PERSON: StringName = &"person"
const THING: StringName = &"thing"
const HOSTILE: String = "hostile"
const KEEPER: String = "keeper"
const COMPANY: String = "company"
const NEUTRAL: String = "neutral"
const SIDE_TOKENS: Dictionary[String, StringName] = {HOSTILE: &"warning", KEEPER: &"title", COMPANY: &"good", NEUTRAL: &"text"}
static func state_colour_of() -> Color:
	return HudStyle.ink(null, &"text_dim")

static func thing_state_colour() -> Color:
	return Color(HudStyle.ink(null, &"text_dim"), 0.8)
const NOT_OBSERVED: String = "Nothing observed here: your body is elsewhere."
const TOO_DARK: String = "Too dark to see who is here."
const SYMBOLS: Dictionary[String, String] = {"City": "⌂", "lit": "☼", "dark": "◐", "sunlit": "☀", "no sun": "☾"}
const PROSE_SIZE: int = HudStyle.TINY_SIZE
const NAME_SIZE: int = HudStyle.TITLE_SIZE
const EXITS_SIZE: int = HudStyle.BODY_SIZE
const DOORS_SIZE: int = HudStyle.TINY_SIZE
const PROSE_CHARS: int = 80

var title := HudStyle.help_label("", NAME_SIZE, &"title")
var flags := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var name_line := Control.new()
var column := VBoxContainer.new()
var cover := Rect2()
var room_id_label := HudStyle.label("", HudStyle.TINY_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.7))
var copy_id := Button.new()
var details_button := Button.new()
var settings_button := GearButton.new()
var settings_popup := PopupPanel.new()
var modern_box := CheckBox.new()
var show_id_box := CheckBox.new()
var show_notices_box := CheckBox.new()
var room_props_box := CheckBox.new()
var show_room_id: bool = true
var show_notices: bool = true
const DETAILS_ICON: float = 16.0
var icon_pad := Vector2.ZERO
const DETAILS_ICON_PATH: String = "res://assets/ui/icons/room_details.svg"
const COPY_ICON: float = 16.0
const COPY_ICON_PATH: String = "res://assets/ui/icons/copy.svg"
const ART_THUMB_SIZE := Vector2(44.0, 28.0)
var art_thumb := Button.new()
var art_thumb_tex := TextureRect.new()
var art_preview := PanelContainer.new()
var art_preview_tex := TextureRect.new()
var art_preview_title := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var art_preview_sub := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var _place_art: Dictionary = {}
var place_art := PlaceArt.new()
var place_mark := PlaceMark.new()
const PLACE_MARK_PATHS: Dictionary = {
	"Instance": "res://assets/ui/icons/instance.svg",
	"Miniature": "res://assets/ui/icons/miniature.svg",
	"Legend home": "res://assets/ui/icons/legend_home.svg",
}
const PLACE_MARK_TIPS: Dictionary = {"Instance": "In an instance", "Miniature": "In a miniature", "Legend home": "In a legend's home"}
var controls := HBoxContainer.new()
var place_verbs := HBoxContainer.new()
var _place_roles: Array[String] = []
var description := RichTextLabel.new()
var people_list := RoomList.new()
var things_list := RoomList.new()
var undrawn_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var peek_badge := HudStyle.text("Holding KP 5 · Classical", HudStyle.TINY_SIZE, &"warning")
var exits := RichTextLabel.new()
var modern_exits := HFlowContainer.new()
var doors := RichTextLabel.new()
var notes_lines := RoomNotesLines.new()
var exit_flags := RichTextLabel.new()
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var details := RoomDetailsWindow.new()
var details_host := Control.new()
var dossier_source: Callable = Callable()
var toggle := CheckBox.new()
var autoresize_box := CheckBox.new()
var place_column := VBoxContainer.new()
var place_labels: Array[Label] = []
var developer: bool = false
var autoresize: bool = true
var modern_mode: bool = false
var classical_peek: bool = false
var selection: Callable = Callable()
var target: Callable = Callable()
var thing_selection: Callable = Callable()
var thing_target: Callable = Callable()
var _people: Array[Dictionary] = []
var _things: Array[Dictionary] = []
var _observed: bool = true
var _seen: bool = true
var _rows_modern: bool = false
var _unfolded: Dictionary[int, bool] = {}
var _unfolded_things: Dictionary[int, bool] = {}
var _deadly_way: String = ""
var _deadly_left: float = 0.0
var _last_exits: Array[Dictionary] = []
var _exit_meta_entries: Dictionary[String, Dictionary] = {}

var _notice_left: float = 0.0
var _details_due: bool = false
var _prose_wide: bool = true
var _prose_settling: bool = false
var _description_words: String = ""
var _map_id: String = ""
var _server_id: String = ""
var _flag_words: PackedStringArray = []
var _ink_parts: Array[Control] = []
var _words := Rect2()
var _words_stale: bool = true

func _init() -> void:
	HeldNodes.own(self)
	name = "InfoBar"
	add_theme_stylebox_override("panel", HudStyle.margins(10.0))
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mono: Font = HudStyle.monospace()
	var bold_mono: Font = HudStyle.monospace(true)
	column.add_theme_constant_override("separation", LINE_GAP)
	add_child(column)
	for label: Label in [title, flags]:
		label.add_theme_font_override("font", bold_mono if label == title else mono)
		HudStyle.shadowed(label)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	flags.mouse_filter = Control.MOUSE_FILTER_PASS
	name_line.clip_contents = true
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(title)
	name_line.add_child(flags)
	HudStyle.bare_button(details_button, "", HudStyle.TINY_SIZE)
	details_button.name = "RoomDetails"
	details_button.tooltip_text = "Room details"
	details_button.icon = load(DETAILS_ICON_PATH) if ResourceLoader.exists(DETAILS_ICON_PATH) else null
	if details_button.icon == null:
		details_button.text = "…"
	details_button.expand_icon = true
	details_button.add_theme_color_override("icon_normal_color", HudStyle.fade(0.6))
	details_button.add_theme_color_override("icon_hover_color", HudStyle.fade(1.0))
	details_button.add_theme_color_override("icon_pressed_color", HudStyle.fade(1.0))
	details_button.focus_mode = Control.FOCUS_NONE
	icon_pad = HudStyle.pad_to_hit(details_button, Vector2(DETAILS_ICON, DETAILS_ICON))
	details_button.pressed.connect(func() -> void: details_requested.emit())
	name_line.add_child(details_button)
	settings_button.name = "RoomSettings"
	settings_button.tooltip_text = "Room info settings"
	settings_button.pressed.connect(open_settings_popover)
	name_line.add_child(settings_button)
	room_id_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.follow(room_id_label, [&"font_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.7))
	room_id_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	HudStyle.shadowed(room_id_label)
	name_line.add_child(room_id_label)
	HudStyle.bare_button(copy_id, "", HudStyle.TINY_SIZE)
	copy_id.icon = load(COPY_ICON_PATH) if ResourceLoader.exists(COPY_ICON_PATH) else null
	if copy_id.icon == null:
		copy_id.text = "Copy"
	copy_id.expand_icon = true
	copy_id.add_theme_color_override("icon_normal_color", HudStyle.fade(0.6))
	copy_id.add_theme_color_override("icon_hover_color", HudStyle.fade(1.0))
	copy_id.add_theme_color_override("icon_pressed_color", HudStyle.fade(1.0))
	copy_id.tooltip_text = "Copy the map room number"
	copy_id.name = "CopyRoomId"
	if copy_id.icon != null:
		HudStyle.pad_to_hit(copy_id, Vector2(COPY_ICON, COPY_ICON))
	copy_id.pressed.connect(copy_room_id)
	name_line.add_child(copy_id)
	place_mark.name = "PlaceMark"
	place_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place_mark.modulate = HudStyle.fade(0.6)
	place_mark.mouse_filter = Control.MOUSE_FILTER_PASS
	place_mark.visible = false
	name_line.add_child(place_mark)
	HudStyle.framed_button(art_thumb, "", HudStyle.TINY_SIZE)
	art_thumb.name = "PlaceArtThumb"
	art_thumb.focus_mode = Control.FOCUS_NONE
	art_thumb.custom_minimum_size = ART_THUMB_SIZE
	art_thumb.visible = false
	art_thumb_tex.name = "PlaceArtThumbTex"
	art_thumb_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_thumb_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_thumb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_thumb_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_thumb_tex.offset_left = 1.0
	art_thumb_tex.offset_top = 1.0
	art_thumb_tex.offset_right = -1.0
	art_thumb_tex.offset_bottom = -1.0
	art_thumb.add_child(art_thumb_tex)
	art_thumb.mouse_entered.connect(show_art_preview)
	art_thumb.mouse_exited.connect(hide_art_preview)
	art_thumb.pressed.connect(func() -> void:
		hide_art_preview()
		open_art())
	_build_art_preview()
	name_line.resized.connect(_place_name_line)
	column.add_child(name_line)
	description.bbcode_enabled = false
	description.fit_content = true
	description.scroll_active = false
	description.selection_enabled = false
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_override("normal_font", mono)
	description.add_theme_font_size_override("normal_font_size", PROSE_SIZE)
	HudStyle.follow(description, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"text_dim"))
	HudStyle.shadowed(description)
	HudStyle.keep_keys_away(description)
	description.visible = false
	column.add_child(description)
	people_list.name = "People"
	things_list.name = "Things"
	for list: RoomList in [people_list, things_list]:
		list.prose_font = mono
		list.font_size = PROSE_SIZE
		list.wrap = false
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.visible = false
		list.row_clicked.connect(func(kind: StringName, key: Variant) -> void: row_clicked.emit(kind, key))
		list.row_pressed.connect(func(kind: StringName, key: Variant, press: InputEventMouseButton) -> void: row_pressed.emit(kind, key, press))
		list.unfold_pressed.connect(unfold.bind(list))
		column.add_child(list)
		if list == people_list:
			undrawn_label.name = "Undrawn"
			undrawn_label.visible = false
			undrawn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			HudStyle.shadowed(undrawn_label)
			column.add_child(undrawn_label)
	peek_badge.name = "PeekClassicalBadge"
	peek_badge.visible = false
	HudStyle.shadowed(peek_badge)
	column.add_child(peek_badge)
	for line: RichTextLabel in [exits, doors, notes_lines.drawn, notes_lines.missing, notes_lines.read]:
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.selection_enabled = false
		line.meta_underlined = false
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		line.add_theme_font_override("normal_font", mono)
		line.add_theme_font_size_override("normal_font_size", EXITS_SIZE if line == exits else DOORS_SIZE)
		if line == exits:
			HudStyle.follow(line, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"title"))
			line.meta_clicked.connect(_on_exit_meta_clicked)
		else:
			HudStyle.follow(line, [&"default_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.85))
			if line == doors:
				line.meta_clicked.connect(_on_exit_meta_clicked)
		HudStyle.shadowed(line)
		HudStyle.keep_keys_away(line)
		column.add_child(line)
	modern_exits.name = "ModernExits"
	modern_exits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modern_exits.add_theme_constant_override("h_separation", 4)
	modern_exits.add_theme_constant_override("v_separation", 4)
	modern_exits.visible = false
	column.add_child(modern_exits)
	column.move_child(modern_exits, exits.get_index() + 1)
	doors.visible = false
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.max_lines_visible = 1
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice.visible = false
	HudStyle.shadowed(notice)
	column.add_child(notice)
	controls.name = "RoomControls"
	controls.add_theme_constant_override("separation", int(ID_GAP))
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.visible = false
	place_verbs.name = "PlaceVerbs"
	place_verbs.add_theme_constant_override("separation", 2)
	place_verbs.visible = false
	controls.add_child(place_verbs)
	room_id_label.visible = false
	copy_id.visible = false
	column.add_child(controls)
	_build_details()
	set_description_shown(false)
	watch_words()

func watch_words() -> void:
	_ink_parts = [title, flags, room_id_label, copy_id, place_mark, details_button, settings_button,
		peek_badge, description, people_list, undrawn_label, things_list, exits, modern_exits, doors, notes_lines.drawn,
		notes_lines.missing, notes_lines.read, exit_flags, notice, controls]
	item_rect_changed.connect(words_touched)
	visibility_changed.connect(words_touched)
	controls.minimum_size_changed.connect(words_touched)
	for part: Control in _ink_parts:
		part.draw.connect(words_touched)
		part.visibility_changed.connect(words_touched)
		var above := part as CanvasItem
		while above != null and above != self:
			if not above.item_rect_changed.is_connected(words_touched):
				above.item_rect_changed.connect(words_touched)
			above = above.get_parent() as CanvasItem

func words_touched() -> void:
	if not _words_stale:
		_words_stale = true
		words_changed.emit()

func _build_details() -> void:
	exit_flags.bbcode_enabled = true
	exit_flags.fit_content = true
	exit_flags.scroll_active = false
	exit_flags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exit_flags.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	HudStyle.follow(exit_flags, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"text_dim"))
	exit_flags.visible = false
	place_column.add_theme_constant_override("separation", 0)
	place_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in range(6):
		var line := HudStyle.label("", HudStyle.TINY_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.85))
		HudStyle.follow(line, [&"font_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.85))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place_column.add_child(line)
		place_labels.append(line)
	place_column.visible = false
	toggle.text = "Show room description"
	toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	toggle.toggled.connect(func(on: bool) -> void:
		set_description_shown(on)
		description_toggled.emit(on))
	HudStyle.keep_keys_away(toggle)
	autoresize_box.text = "Auto-resize panel height"
	autoresize_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	autoresize_box.button_pressed = autoresize
	autoresize_box.toggled.connect(func(on: bool) -> void:
		set_autoresize(on)
		autoresize_toggled.emit(on))
	HudStyle.keep_keys_away(autoresize_box)
	show_id_box.text = "Show room number & copy icon"
	show_id_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	show_id_box.button_pressed = show_room_id
	show_id_box.toggled.connect(set_room_id_shown)
	HudStyle.keep_keys_away(show_id_box)
	show_notices_box.text = "Show arrival & departure notices"
	show_notices_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	show_notices_box.button_pressed = show_notices
	show_notices_box.toggled.connect(set_notices_shown)
	HudStyle.keep_keys_away(show_notices_box)
	room_props_box.text = "Room props info"
	room_props_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	room_props_box.button_pressed = notes_lines.wanted
	room_props_box.toggled.connect(func(on: bool) -> void:
		set_room_props_shown(on)
		room_props_toggled.emit(on))
	HudStyle.keep_keys_away(room_props_box)
	modern_box.text = "Modern room view"
	modern_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	modern_box.button_pressed = modern_mode
	modern_box.toggled.connect(func(on: bool) -> void:
		set_modern_mode(on)
		mode_toggled.emit(on))
	HudStyle.keep_keys_away(modern_box)
	_build_settings_popover()
	details_host.name = "RoomDetailsHost"
	details_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	details_host.add_child(details)
	details.set_lightbox_host(details_host)
	details_host.visible = false
	details.visibility_changed.connect(_show_details_host)
	details.lightbox_changed.connect(_show_details_host)
	details_requested.connect(toggle_details)
	set_notify_transform(true)

func _build_art_preview() -> void:
	art_preview.name = "PlaceArtPreview"
	art_preview.top_level = true
	art_preview.visible = false
	art_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.window_ground(art_preview, 8.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	art_preview.add_child(col)
	art_preview_tex.name = "ArtPreviewImage"
	art_preview_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_preview_tex.custom_minimum_size = Vector2(280.0, 186.0)
	art_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	col.add_child(art_preview_tex)
	art_preview_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(art_preview_title)
	art_preview_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(art_preview_sub)
	art_thumb.add_child(art_preview)

func show_place_art(entry: Dictionary, book: PlaceBook = null) -> void:
	var previous: String = TypedRead.text(_place_art, "image")
	_place_art = entry.duplicate()
	if _place_art.is_empty() or previous != TypedRead.text(_place_art, "image"):
		_apply_art_texture(null)
	if _place_art.is_empty():
		return
	var requested := _place_art
	var ready_image := func(tex: Texture2D) -> void:
		if is_same(_place_art, requested):
			_apply_art_texture(tex)
	if book != null:
		book.load_image(TypedRead.text(requested, "slug"), ready_image)
	else:
		place_art.load_texture(requested, ready_image)

func _apply_art_texture(tex: Texture2D) -> void:
	if tex != null:
		_place_art["texture"] = tex
	art_thumb_tex.texture = tex
	art_preview_tex.texture = tex
	art_preview_title.text = str(_place_art.get("title", ""))
	art_preview_sub.text = str(_place_art.get("subtitle", ""))
	art_preview_sub.visible = not art_preview_sub.text.is_empty()
	art_thumb.visible = tex != null
	if tex == null:
		hide_art_preview()

func show_art_preview() -> void:
	if not art_thumb.visible or art_preview_tex.texture == null:
		return
	art_preview.reset_size()
	var extent: Vector2 = art_preview.get_combined_minimum_size()
	var screen: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1600.0, 900.0)
	var anchor: Rect2 = art_thumb.get_global_rect()
	var x: float = clampf(anchor.end.x + 8.0, 8.0, maxf(8.0, screen.x - extent.x - 8.0))
	if x + extent.x > screen.x - 8.0 or anchor.end.x + 8.0 + extent.x > screen.x - 8.0:
		x = maxf(8.0, anchor.position.x - extent.x - 8.0)
	var y: float = clampf(anchor.position.y, 8.0, maxf(8.0, screen.y - extent.y - 8.0))
	art_preview.position = Vector2(x, y)
	art_preview.size = extent
	art_preview.visible = true

func hide_art_preview() -> void:
	art_preview.visible = false

func open_art() -> void:
	if TypedRead.text(_place_art, "source") == "place":
		place_card_requested.emit()
	elif RoomDetailsWindow.texture_from(_place_art) != null:
		details.open_art_lightbox(_place_art)
	else:
		open_details()

func set_description_shown(on: bool) -> void:
	description.visible = on and not _description_words.is_empty()
	_refresh_description()
	toggle.set_pressed_no_signal(on)
	_shown_description = on

var _shown_description: bool = false

func description_shown() -> bool:
	return _shown_description

func _build_settings_popover() -> void:
	settings_popup.name = "RoomSettingsPopover"
	settings_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var pop_panel := PanelContainer.new()
	HudStyle.window_ground(pop_panel, 10.0)
	settings_popup.add_child(pop_panel)
	var pop_col := VBoxContainer.new()
	pop_col.add_theme_constant_override("separation", 6)
	pop_panel.add_child(pop_col)
	var head := HudStyle.text("ROOM INFO", HudStyle.TINY_SIZE, &"title")
	pop_col.add_child(head)
	pop_col.add_child(HudStyle.rule())
	for box: CheckBox in [toggle, autoresize_box, show_id_box, show_notices_box, room_props_box, modern_box]:
		pop_col.add_child(box)
	add_child(settings_popup)

func open_settings_popover() -> void:
	var rect: Rect2 = settings_button.get_global_rect()
	settings_popup.reset_size()
	var size_now: Vector2i = Vector2i(settings_popup.get_contents_minimum_size().ceil())
	var pos := Vector2i(int(rect.position.x), int(rect.end.y + 4.0))
	settings_popup.popup(Rect2i(pos, size_now))

func set_room_id_shown(on: bool) -> void:
	show_room_id = on
	show_id_box.set_pressed_no_signal(on)
	room_id_label.visible = on and not _map_id.is_empty()
	copy_id.visible = on and not _map_id.is_empty()
	_place_name_line()

func set_notices_shown(on: bool) -> void:
	show_notices = on
	show_notices_box.set_pressed_no_signal(on)
	if not on:
		notice.visible = false
		_notice_left = 0.0

func is_modern_active() -> bool:
	return modern_mode and not classical_peek

func set_modern_mode(on: bool) -> void:
	if on == modern_mode:
		return
	modern_mode = on
	modern_box.set_pressed_no_signal(on)
	_apply_room_view_mode()

func set_classical_peek(active: bool) -> void:
	if active == classical_peek:
		return
	classical_peek = active
	_apply_room_view_mode()

func _apply_room_view_mode() -> void:
	var modern: bool = is_modern_active()
	peek_badge.visible = modern_mode and classical_peek
	exits.visible = not modern
	modern_exits.visible = modern
	if modern:
		_rebuild_modern_exits()
	if modern != _rows_modern:
		_rows_modern = modern
		people_list.set_marked(modern)
		things_list.set_marked(modern)
		_rebuild_rows()
	_place_name_line()
	update_minimum_size()

func _rebuild_modern_exits() -> void:
	for child: Node in modern_exits.get_children():
		modern_exits.remove_child(child)
		child.queue_free()
	if _last_exits.is_empty():
		var none := HudStyle.text("No mapped exits", HudStyle.TINY_SIZE, &"text_dim")
		modern_exits.add_child(none)
		return
	for entry: Dictionary in _last_exits:
		var dir: String = str(entry.get("direction", "")).to_lower()
		var short_dir: String = str(SHORT.get(dir, dir)).to_upper()
		var is_door: bool = bool(entry.get("door", false))
		var opened: bool = bool(entry.get("open", false))
		var d_name: String = str(entry.get("door_name", "")).strip_edges()
		var flags_arr: PackedStringArray = entry.get("flags", PackedStringArray())
		var label_text: String = short_dir
		if is_door:
			var door_tag: String = d_name if not d_name.is_empty() else "door"
			label_text = "%s (%s)" % [short_dir, door_tag] if opened else "%s [%s]" % [short_dir, door_tag]
		var tone: StringName = &"danger" if "deathtrap" in flags_arr else (&"warning" if _has_warning_flag(flags_arr) else (&"accent" if is_door and not opened else &"text"))
		var pill := Button.new()
		pill.name = "ExitPill_" + dir
		HudStyle.exit_pill(pill, label_text, tone)
		pill.focus_mode = Control.FOCUS_NONE
		pill.tooltip_text = "%s · %s" % [dir.capitalize(), ("open " + d_name).strip_edges() if opened else (d_name if is_door and not d_name.is_empty() else ("closed door" if is_door else "exit"))]
		pill.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				exit_clicked.emit(dir, d_name, is_door, opened, mb.button_index)
				pill.accept_event())
		modern_exits.add_child(pill)

func _on_exit_meta_clicked(meta: Variant) -> void:
	var key: String = str(meta)
	var parts: PackedStringArray = key.split(":", false, 1)
	if parts.size() < 2:
		return
	var dir: String = parts[1].to_lower()
	var entry: Dictionary = _exit_meta_entries.get(dir, {"direction": dir, "door": parts[0] == "door", "open": false, "door_name": ""})
	exit_clicked.emit(dir, str(entry.get("door_name", "")), bool(entry.get("door", false)), bool(entry.get("open", false)), MOUSE_BUTTON_LEFT)

func set_room_props_shown(on: bool) -> void:
	room_props_box.set_pressed_no_signal(on)
	notes_lines.set_wanted(on)
	update_minimum_size()

func deadly(direction: String) -> bool:
	for entry: Dictionary in _last_exits:
		if TypedRead.text(entry, "direction").to_lower() == direction:
			return "deathtrap" in TypedRead.strings(entry, "flags")
	return false

func confirm_way(direction: String) -> bool:
	if not deadly(direction):
		return true
	if _deadly_left > 0.0 and _deadly_way == direction:
		_deadly_left = 0.0
		return true
	_deadly_way = direction
	_deadly_left = DEATHTRAP_SECONDS
	show_notice("%s is a death trap. Click again to go." % direction.capitalize(), DEATHTRAP_SECONDS, true)
	return false

func set_autoresize(on: bool) -> void:
	autoresize = on
	autoresize_box.set_pressed_no_signal(on)
	update_minimum_size()

func toggle_details() -> void:
	if details.visible:
		details.dismiss()
	else:
		open_details()

func open_details() -> void:
	DialogStack.present(details)
	write_details(true)
	if is_inside_tree():
		details.open_beside(get_global_rect())

func _with_art_texture(custom_dossier: Dictionary) -> Dictionary:
	var copy_dossier: Dictionary = custom_dossier.duplicate()
	var art_var: Variant = copy_dossier.get("art")
	if art_var is Dictionary:
		var art_dict: Dictionary = TypedRead.dict_of(art_var).duplicate()
		if RoomDetailsWindow.texture_from(art_dict) == null:
			var image_path: String = TypedRead.text(art_dict, "image")
			var tex: Texture2D = place_art.load_texture(art_dict, func(loaded: Texture2D) -> void:
				if loaded == null:
					return
				var current_art: Variant = details.dossier.get("art")
				if current_art is Dictionary:
					var cur_dict: Dictionary = current_art
					if TypedRead.text(cur_dict, "image") == image_path:
						cur_dict["texture"] = loaded
						if details.visible:
							details.write())
			if tex != null:
				art_dict["texture"] = tex
		copy_dossier["art"] = art_dict
	return copy_dossier

func open_details_for(custom_dossier: Dictionary) -> void:
	var copy_dossier: Dictionary = _with_art_texture(custom_dossier)
	DialogStack.present(details)
	details.set_developer(developer)
	details.show_dossier(copy_dossier, true)
	if is_inside_tree():
		details.open_beside(get_global_rect())

func _show_details_host() -> void:
	details_host.visible = (details.visible or details.lightbox_visible()) and is_visible_in_tree()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_show_details_host()
	if what == NOTIFICATION_RESIZED:
		_prose_settling = true
		_update_prose_wrap()
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_TRANSFORM_CHANGED:
		if details.visible and is_inside_tree():
			details.place_beside(get_global_rect())

func write_details(force: bool = false) -> void:
	if not force:
		_details_due = details.visible
		return
	_details_due = false
	var shown: Dictionary = {}
	if dossier_source.is_valid():
		var given: Variant = dossier_source.call()
		if given is Dictionary and not (given as Dictionary).is_empty():
			shown = given
	if shown.is_empty():
		shown = basic_dossier()
	else:
		shown = _with_art_texture(shown)
	details.set_developer(developer)
	details.show_dossier(shown, force and not details.pinned)

func basic_dossier() -> Dictionary:
	var general: Array = [{"label": "Name", "value": title.text}]
	if not _flag_words.is_empty():
		general.append({"label": "Kind", "value": " · ".join(_flag_words)})
	if not _description_words.is_empty():
		general.append({"label": "Description", "value": _description_words})
	var exits_rows: Array = [{"label": "Exits", "value": exits.get_parsed_text().trim_prefix("Exits: ")}]
	if doors.visible:
		exits_rows.append({"label": "Doors", "value": doors.get_parsed_text()})
	var developer_rows: Array = []
	if not _map_id.is_empty():
		developer_rows.append({"label": "Number", "value": "#" + _map_id + ("" if _server_id.is_empty() else " · mume " + _server_id)})
	for line: Label in place_labels:
		if not line.text.is_empty():
			var at: int = line.text.find("  ")
			developer_rows.append({"label": line.text.left(at) if at > 0 else "", "value": line.text.substr(at + 2) if at > 0 else line.text})
	if not exit_flags.text.is_empty():
		developer_rows.append({"label": "Exit flags", "value": exit_flags.get_parsed_text().trim_prefix("Flags: ")})
	return {"name": title.text, "key": _map_id, "sections": [{"title": "Room", "developer": false, "rows": general},
		{"title": "Exits", "developer": false, "rows": exits_rows},
		{"title": "Where", "developer": true, "rows": developer_rows}]}

func show_place_verbs(roles: Array[String]) -> void:
	var wanted: Array[String] = []
	for role: String in roles:
		if SubjectVerbs.ROLE_WINDOWS.has(role) and role not in wanted:
			wanted.append(role)
	if wanted == _place_roles:
		return
	_place_roles = wanted
	for child: Node in place_verbs.get_children():
		place_verbs.remove_child(child)
		child.queue_free()
	for role: String in wanted:
		var button := Button.new()
		HudStyle.bare_button(button, str(SubjectVerbs.ROLE_WINDOWS[role][1]), HudStyle.TINY_SIZE)
		HudStyle.tint(button, &"title")
		button.name = "Place" + str(SubjectVerbs.ROLE_WINDOWS[role][1])
		button.pressed.connect(func() -> void: place_verb_pressed.emit(role))
		place_verbs.add_child(button)
	place_verbs.visible = not wanted.is_empty()
	controls.visible = not wanted.is_empty()

func place_verbs_read() -> PackedStringArray:
	var words: PackedStringArray = []
	for child: Node in place_verbs.get_children():
		if child is Button and not child.is_queued_for_deletion():
			words.append((child as Button).text)
	return words

func set_developer(on: bool) -> void:
	developer = on
	place_column.visible = on
	exit_flags.visible = on and not exit_flags.text.is_empty()
	details.set_developer(on)
	write_details()

func show_room(room_name: String, text: String, map_id: String = "", server_id: String = "") -> void:
	if room_name != title.text or map_id != _map_id:
		_unfolded.clear()
		_unfolded_things.clear()
		_deadly_left = 0.0
		people_list.scroll_to(0.0)
		things_list.scroll_to(0.0)
		description.get_v_scroll_bar().value = 0.0
	title.text = room_name
	_map_id = map_id
	_server_id = server_id
	_description_words = text.strip_edges()
	title.tooltip_text = _description_words if not _description_words.is_empty() else room_name
	description.visible = _shown_description and not _description_words.is_empty()
	_refresh_description()
	room_id_label.text = "" if map_id.is_empty() else "#" + map_id
	room_id_label.visible = show_room_id and not map_id.is_empty()
	copy_id.visible = show_room_id and not map_id.is_empty()
	_place_name_line()
	write_details()

func room_id_copied() -> String:
	return _map_id

func copy_room_id() -> bool:
	var number: String = room_id_copied()
	if number.is_empty():
		return false
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(number)
	show_notice("Copied room number " + number)
	return true

func _place_name_line() -> void:
	RoomNameLine.place(self)

class PlaceMark extends TextureRect:
	var about := Callable()

	func _get_tooltip(_at: Vector2) -> String:
		if not about.is_valid() or tooltip_text.is_empty():
			return tooltip_text
		var told: PackedStringArray = about.call()
		if told.is_empty():
			return tooltip_text
		var head: String = tooltip_text if told[0].is_empty() else "%s: %s" % [tooltip_text, told[0]]
		return "\n".join(PackedStringArray([head]) + told.slice(1))

	func _make_custom_tooltip(for_text: String) -> Object:
		return HudStyle.help_card(for_text)

func show_place(kind: String, mmapper: Vector3i, ours: Vector3i, inside: String = "", space: String = "", about: Callable = Callable()) -> void:
	place_labels[0].text = "Type  " + kind
	var mark_path: String = str(PLACE_MARK_PATHS.get(kind, ""))
	place_mark.texture = load(mark_path) if not mark_path.is_empty() and ResourceLoader.exists(mark_path) else null
	if place_mark.visible != (place_mark.texture != null):
		place_mark.visible = place_mark.texture != null
		_place_name_line()
	place_mark.tooltip_text = str(PLACE_MARK_TIPS.get(kind, ""))
	place_mark.about = about
	for axis: int in range(3):
		var text: String = "%s  %d" % ["XYZ"[axis], mmapper[axis]]
		if ours[axis] != mmapper[axis]:
			text += " → %d" % ours[axis]
		place_labels[axis + 1].text = text
	var shown: String = inside if inside.length() <= PLACE_NAME_CHARS else inside.left(PLACE_NAME_CHARS - 1) + "…"
	place_labels[4].text = "In  " + shown if not inside.is_empty() else ""
	place_labels[4].visible = not inside.is_empty()
	place_labels[5].text = "Space  " + space if not space.is_empty() else ""
	place_labels[5].visible = not space.is_empty()
	place_column.visible = developer

const PLACE_NAME_CHARS: int = 28
const DESCRIPTION_LEAST: float = 60.0

func place_text() -> String:
	if not place_column.visible:
		return ""
	var parts: PackedStringArray = []
	for line: Label in place_labels:
		parts.append(line.text)
	return " | ".join(parts)

func show_flags(words: PackedStringArray) -> void:
	_flag_words = words
	var marks: PackedStringArray = []
	for word: String in words:
		if SYMBOLS.has(word):
			marks.append(SYMBOLS[word])
	flags.text = " ".join(marks)
	flags.tooltip_text = " · ".join(words)
	_place_name_line()

func flag_words() -> PackedStringArray:
	return _flag_words

func set_cover(rect: Rect2) -> void:
	if rect == cover:
		return
	cover = rect
	wrap_cover()

func wrap_cover() -> void:
	var inside: float = maxf(cover.position.x - column.position.x, 40.0)
	for child: Node in column.get_children():
		var line := child as Control
		if line == null:
			continue
		var narrow: bool = cover.has_area() and line.visible and line.position.y + column.position.y < cover.end.y
		var width: float = inside if narrow else 0.0
		if not is_equal_approx(line.custom_minimum_size.x, width) or (line.size_flags_horizontal == Control.SIZE_SHRINK_BEGIN) != narrow:
			line.custom_minimum_size.x = width
			line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if narrow else Control.SIZE_FILL
			if line is RoomList:
				line.size_flags_horizontal = (Control.SIZE_SHRINK_BEGIN if narrow else Control.SIZE_EXPAND_FILL)

func prose_card_width() -> float:
	var font: Font = HudStyle.monospace()
	var words: float = font.get_string_size("0".repeat(PROSE_CHARS), HORIZONTAL_ALIGNMENT_LEFT, -1.0, PROSE_SIZE).x
	var panel: StyleBox = get_theme_stylebox("panel")
	var margins: float = panel.get_content_margin(SIDE_LEFT) + panel.get_content_margin(SIDE_RIGHT) if panel != null else 20.0
	return ceilf(words + RoomList.PAD * 2.0 + (RoomList.BAR + 2.0) + margins)

func _update_prose_wrap() -> void:
	var wide: bool = size.x + 0.5 >= prose_card_width()
	if wide != _prose_wide:
		_prose_wide = wide
		for list: RoomList in [people_list, things_list]:
			list.set_wrap(not wide)
		_show_lists()

func _refresh_description() -> void:
	description.text = reflow(_description_words)

static func reflow(text: String) -> String:
	var paragraphs: PackedStringArray = []
	var current: String = ""
	for line: String in text.replace("\r", "").split("\n"):
		var words: String = line.strip_edges()
		if (words.is_empty() or line.begins_with(" ") or line.begins_with("\t")) and not current.is_empty():
			paragraphs.append(current)
			current = ""
		if not words.is_empty():
			current = words if current.is_empty() else current + " " + words
	if not current.is_empty():
		paragraphs.append(current)
	return "\n".join(paragraphs)

func fit_description(tallest: float) -> void:
	if not description.visible:
		return
	var whole: float = float(description.get_content_height())
	var others: float = get_combined_minimum_size().y - description.get_combined_minimum_size().y + list_heights()
	var room: float = floorf(maxf(tallest - others, minf(whole, DESCRIPTION_LEAST)))
	var folded: bool = whole > room + 1.0
	description.fit_content = not folded
	description.scroll_active = folded
	description.mouse_filter = Control.MOUSE_FILTER_STOP if folded else Control.MOUSE_FILTER_IGNORE
	description.custom_minimum_size.y = room if folded else 0.0

func wanted_height() -> float:
	var hidden: float = 0.0
	if description.visible and description.scroll_active:
		hidden = maxf(float(description.get_content_height()) - description.custom_minimum_size.y, 0.0)
	return get_combined_minimum_size().y + list_heights() + hidden

func list_heights() -> float:
	var rows: float = 0.0
	for list: RoomList in [people_list, things_list]:
		if list.visible:
			rows += list.natural_height() + float(LINE_GAP)
	return rows

func words_rect() -> Rect2:
	if _words_stale:
		_words_stale = false
		_words = measured_words()
	return _words

func measured_words() -> Rect2:
	if not is_visible_in_tree():
		return Rect2()
	var panel: Rect2 = get_global_rect()
	var words := Rect2()
	for part: Control in _ink_parts:
		if not part.is_visible_in_tree():
			continue
		var ink: Rect2 = part.get_global_rect()
		if part is RoomList:
			ink.size.x = (part as RoomList).drawn_width()
		elif part is RichTextLabel:
			var rich := part as RichTextLabel
			ink.size = ink.size.min(Vector2(rich.get_content_width(), rich.get_content_height()))
		elif part is Label:
			var label := part as Label
			var width: float = label.get_theme_font("font").get_string_size(label.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
			ink.size.x = minf(ink.size.x, width)
		elif part == controls:
			ink.size.x = controls.get_combined_minimum_size().x
		ink = ink.intersection(panel)
		if ink.has_area():
			words = ink if not words.has_area() else words.merge(ink)
	return words


func show_present(people: PackedStringArray, items: PackedStringArray, observed: bool = true) -> void:
	var mobs: Array[Dictionary] = []
	for name: String in people:
		mobs.append({"name": name})
	var objects: Array[Dictionary] = []
	for name: String in items:
		objects.append({"name": name})
	show_present_entries(mobs, objects, observed)

func show_present_entries(people: Array[Dictionary], objects: Array[Dictionary], observed: bool = true, seen: bool = true) -> void:
	_people = people
	_things = objects
	_observed = observed
	_seen = seen
	_rebuild_rows()
	write_details()

func unfold(members: Array, list: RoomList) -> void:
	for key: int in members:
		(_unfolded if list == people_list else _unfolded_things)[key] = true
	_rebuild_rows()

func hovered_person() -> int:
	return TypedRead.int_val(people_list.key_at(people_list.hovered), -1) if is_modern_active() and people_list.is_visible_in_tree() else -1

func _apart(unfolded: Dictionary[int, bool], keys: Array) -> Dictionary:
	var apart: Dictionary = unfolded.duplicate()
	for key: Variant in keys:
		if key != null:
			apart[key] = true
	return apart

func _rebuild_rows() -> void:
	var folk: Array[Dictionary] = []
	var things: Array[Dictionary] = []
	var said: String = ""
	if not _observed:
		said = NOT_OBSERVED
	elif _rows_modern:
		folk = RoomRows.people(_people, _apart(_unfolded, [people_list.picked, people_list.target]))
		if not _seen and folk.is_empty():
			said = TOO_DARK
		else:
			things = RoomRows.things(_things, _apart(_unfolded_things, [things_list.picked, things_list.target]))
	else:
		folk = _classic_people(_people)
		if not _seen and folk.is_empty():
			said = TOO_DARK
		else:
			things = thing_rows(_things)
	var turned: Array[int] = _turned_on_you(folk) if _rows_modern else ([] as Array[int])
	people_list.set_rows(folk, said)
	things_list.set_rows(things)
	for key: int in turned:
		people_list.pulse(key)
	_show_lists()

func _turned_on_you(fresh: Array[Dictionary]) -> Array[int]:
	var calm: Dictionary[int, bool] = {}
	for row: Dictionary in people_list.rows:
		if not TypedRead.flag(row, "attacker"):
			for key: int in TypedRead.arr(row, "members"):
				calm[key] = true
	var turned: Array[int] = []
	for row: Dictionary in fresh:
		if TypedRead.flag(row, "attacker") and calm.has(row["key"]):
			turned.append(TypedRead.int_of(row, "key"))
	return turned

func _classic_people(people: Array[Dictionary]) -> Array[Dictionary]:
	var folk: Array[Dictionary] = []
	for mob: Dictionary in people:
		if not person_name(mob).is_empty() and not ridden_by_another(mob):
			folk.append(person_row(mob))
	var first: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for row: Dictionary in folk:
		(first if bool(row.get("attacker", false)) else rest).append(row)
	folk = first
	folk.append_array(rest)
	return folk

func show_undrawn(count: int) -> void:
	undrawn_label.text = "+%d more" % count if count > 0 else ""
	undrawn_label.visible = count > 0

func note_hit(actor: String) -> bool:
	var wanted: String = actor.strip_edges().to_lower().trim_prefix("the ").trim_prefix("a ").trim_prefix("an ")
	var first: Variant = null
	for row: Dictionary in people_list.rows:
		if not bool(row.get("attacker", false)):
			continue
		if first == null:
			first = row.get("key")
		var named: String = str(row.get("name", "")).to_lower()
		if not wanted.is_empty() and (named == wanted or named.ends_with(wanted) or wanted.ends_with(named)):
			return people_list.pulse(row.get("key"))
	return first != null and people_list.pulse(first)

func _show_lists() -> void:
	things_list.visible = not things_list.rows.is_empty()
	people_list.visible = not people_list.rows.is_empty() or not people_list.message.is_empty()
	for list: RoomList in [people_list, things_list]:
		list.size_flags_stretch_ratio = maxf(list.natural_height(), list.line_height())
	update_minimum_size()

func present_text() -> String:
	var parts: PackedStringArray = []
	for list: RoomList in [people_list, things_list]:
		if not list.text().is_empty():
			parts.append(list.text())
	return "\n".join(parts)

func present_shown() -> bool:
	return people_list.visible or things_list.visible

func rows_shown() -> Dictionary:
	return {"people": [people_list.rows_in_sight() if people_list.visible else 0, people_list.rows.size()],
		"things": [things_list.rows_in_sight() if things_list.visible else 0, things_list.rows.size()]}

static func person_entry(chars: RoomChars, id: int, target: String, sides: FightSides = null, group: GroupState = null, opponent: int = -2,
		role: String = "") -> Dictionary:
	var mob: Dictionary = chars.occupants[id]
	var entry: Dictionary = mob.duplicate()
	entry["id"] = id
	entry["target"] = target
	entry["role"] = role
	entry["fought"] = id == opponent
	if sides != null:
		entry["company"] = FightSides.in_company(chars, group, id)
		entry["other_side"] = sides.whose(chars, group, id) == FightSides.Whose.ENEMYS
	var foe: Variant = mob.get("fighting")
	if (foe is int or foe is float) and chars.occupants.has(int(foe)):
		entry["fighting_name"] = RoomChars.bare_name(chars.occupants[int(foe)])
		entry["fighting_said"] = TypedRead.text(chars.occupants[int(foe)], "name")
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	if pairs.has(id) and chars.occupants.has(pairs[id]):
		entry["mount_name"] = RoomChars.bare_name(chars.occupants[pairs[id]])
	for rider: int in pairs:
		if pairs[rider] == id:
			entry["rider_name"] = "you" if rider == RoomChars.PLAYER else RoomChars.bare_name(chars.occupants.get(rider, {}))
	return entry

static func person_row(mob: Dictionary) -> Dictionary:
	var id: Variant = mob.get("id")
	var state: Array = person_state(mob)
	var named: String = person_name(mob)
	var word: String = str(mob.get("target", ""))
	var attacker: bool = RoomChars.fights_you(mob)
	return {"kind": PERSON, "key": int(id) if id is int or id is float else -1, "name": named,
		"colour": HudStyle.ink(null, &"danger" if attacker else SIDE_TOKENS[person_side(mob)]),
		"tail": " " + Nameplate.MARK_GLYPH if bool(mob.get("unexamined", false)) else "", "state": state[0],
		"state_colour": state[1], "word": word if word != named.to_lower() else "", "sentence": person_sentence(mob),
		"attacker": attacker}

static func person_sentence(mob: Dictionary) -> String:
	return RoomRows.live_sentence(mob)

static func person_name(mob: Dictionary) -> String:
	var bare: String = RoomChars.bare_name(mob)
	if not bare.is_empty():
		return bare
	var given: Variant = mob.get("desc")
	return AnsiText.strip(str(given)).strip_edges() if given is String else ""

static func person_side(mob: Dictionary) -> String:
	if RoomChars.fights_you(mob) or TypedRead.flag(mob, "fought", false):
		return HOSTILE
	var company: bool = TypedRead.flag(mob, "company", false)
	var nameless_kind: bool = RoomChars.is_player(mob) and RoomChars.kind(mob).is_empty()
	if not company and (nameless_kind or RoomChars.kind(mob) == RoomChars.TYPE_ENEMY or TypedRead.flag(mob, "other_side", false)):
		return HOSTILE
	if not str(mob.get("role", "")).is_empty():
		return KEEPER
	return COMPANY if company else NEUTRAL

static func person_state(mob: Dictionary) -> Array:
	if RoomChars.fights_you(mob):
		return ["fighting you", HudStyle.ink(null, &"danger")]
	var position: String = str(mob.get("position", "")).strip_edges().to_lower()
	if RoomChars.in_combat(mob) or position == "fighting":
		var foe: Variant = mob.get("fighting")
		var named: String = RoomChars.bare_name({"name": foe}) if foe is String else str(mob.get("fighting_name", ""))
		return ["fighting" if named.is_empty() else "fighting " + named, state_colour_of()]
	if not position.is_empty() and position != "standing" and position != "riding":
		return [position, state_colour_of()]
	var mount: String = str(mob.get("mount_name", ""))
	if not mount.is_empty() or position == "riding":
		return ["riding" if mount.is_empty() else "riding " + mount, state_colour_of()]
	if not str(mob.get("role", "")).is_empty():
		return [str(mob["role"]), state_colour_of()]
	if GroupState.names_you(str(mob.get("rider_name", ""))):
		return ["your mount", state_colour_of()]
	return ["", state_colour_of()]

static func ridden_by_another(mob: Dictionary) -> bool:
	var rider: String = str(mob.get("rider_name", ""))
	if rider.is_empty() or GroupState.names_you(rider):
		return false
	return not RoomChars.fights_you(mob) and not RoomChars.in_combat(mob)

static func thing_rows(objects: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var merged: Dictionary[String, int] = {}
	var totals: Dictionary[String, int] = {}
	for place: int in range(objects.size()):
		var object: Dictionary = objects[place]
		var named: String = thing_name(object)
		if named.is_empty():
			continue
		var index: Variant = object.get("index")
		var line: Variant = object.get("line")
		var row: Dictionary = {"kind": THING, "key": int(index) if index is int or index is float else place, "name": named,
			"colour": HudStyle.ink(null, &"text_dim"), "tail": "", "state": "", "state_colour": thing_state_colour(), "word": "",
			"sentence": AnsiText.strip(str(line)).strip_edges() if line is String else ""}
		if object.get("container") == true:
			row["state"] = GroundItems.state_words(object.get("state", {})).trim_prefix(" (").trim_suffix(")")
			var target: String = str(object["target"]) if object.get("target") is String else ""
			row["word"] = target if target != named else ""
			rows.append(row)
			continue
		var count: Variant = object.get("count", 1)
		var many: int = maxi(int(count), 1) if count is int or count is float else 1
		if merged.has(named):
			totals[named] += many
		else:
			merged[named] = rows.size()
			totals[named] = many
			rows.append(row)
		if totals[named] > 1:
			rows[merged[named]]["tail"] = " ×%d" % totals[named]
	return rows

static func thing_name(object: Dictionary) -> String:
	var given: Variant = object.get("name")
	if given is String and not (given as String).strip_edges().is_empty():
		return RoomChars.bare_name({"name": AnsiText.strip(given)})
	if object.get("container") == true and object.get("keyword") is String and not str(object["keyword"]).is_empty():
		return str(object["keyword"])
	var line: Variant = object.get("line")
	return AnsiText.strip(str(line)).strip_edges().trim_suffix(".") if line is String else ""

func show_exits(entries: Array[Dictionary], notes: Dictionary = {}) -> void:
	_last_exits = entries.duplicate(true)
	_exit_meta_entries.clear()
	for entry: Dictionary in entries:
		_exit_meta_entries[str(entry.get("direction", "")).to_lower()] = entry
	var line: String = exit_line(entries)
	exits.text = "Exits: " + (line if not line.is_empty() else ("none" if not entries.is_empty() else "none mapped"))
	doors.text = door_line(entries)
	doors.visible = not doors.text.is_empty()
	exit_flags.text = flag_line(entries)
	exit_flags.visible = developer and not exit_flags.text.is_empty()
	notes_lines.show(notes)
	if is_modern_active():
		_rebuild_modern_exits()
	_apply_room_view_mode()
	update_minimum_size()

const SHORT: Dictionary = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}
const FLAG_ORDER: PackedStringArray = ["deathtrap", "oneway", "fall", "damage", "noflee", "guarded", "noride",
	"climb", "random", "special", "flow", "hidden", "needkey", "noblock", "nobreak", "nopick", "nobash",
	"delayed", "action", "rooms", "unmapped"]
const WARNING_FLAGS: PackedStringArray = ["oneway", "fall", "damage", "noflee", "guarded"]

static func exit_line(entries: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		var dir: String = str(entry["direction"]).to_lower()
		var word: String = AnsiText.escape(dir)
		var flags: PackedStringArray = entry.get("flags", PackedStringArray())
		var colour: Color = HudStyle.ink(null, &"text")
		var opened: bool = bool(entry.get("open", false))
		if bool(entry.get("door", false)):
			word = ("(%s)" if opened else "[lb]%s[rb]") % word
		if "deathtrap" in flags:
			colour = HudStyle.ink(null, &"danger")
		var coloured: String = word if colour == HudStyle.ink(null, &"text") else "[color=#%s]%s[/color]" % [colour.to_html(false), word]
		parts.append("[url=exit:%s]%s[/url]" % [AnsiText.escape(dir), coloured])
	return ", ".join(parts)

static func door_line(entries: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		if not bool(entry.get("door", false)) or not "hidden" in (entry.get("flags", PackedStringArray()) as PackedStringArray):
			continue
		var dir: String = str(entry["direction"]).to_lower()
		var name: String = str(entry.get("door_name", "")).strip_edges()
		var display: String = "%s: %s" % [SHORT.get(dir, dir), AnsiText.escape(name if not name.is_empty() else "door")]
		parts.append("[url=door:%s]%s[/url]" % [AnsiText.escape(dir), display])
	return ", ".join(parts)

static func _has_warning_flag(flags_arr: PackedStringArray) -> bool:
	for f: String in flags_arr:
		if f in WARNING_FLAGS:
			return true
	return false

static func flag_line(entries: Array[Dictionary]) -> String:
	var ways: Dictionary[String, PackedStringArray] = {}
	var seen: PackedStringArray = []
	for entry: Dictionary in entries:
		for flag: String in entry.get("flags", PackedStringArray()):
			if not ways.has(flag):
				ways[flag] = PackedStringArray()
				seen.append(flag)
			ways[flag].append(str(SHORT.get(str(entry["direction"]), str(entry["direction"]))))
	if seen.is_empty():
		return ""
	var ordered: Array[String] = []
	ordered.assign(seen)
	ordered.sort_custom(func(a: String, b: String) -> bool:
		return flag_rank(a, seen) < flag_rank(b, seen))
	var parts: PackedStringArray = []
	for flag: String in ordered:
		var colour: Color = HudStyle.ink(null, &"danger") if flag == "deathtrap" else HudStyle.ink(null, &"warning") if flag in WARNING_FLAGS else HudStyle.ink(null, &"text_dim")
		parts.append("[color=#%s]%s:%s[/color]" % [colour.to_html(false), AnsiText.escape(flag), ",".join(ways[flag])])
	return "Flags: " + " · ".join(parts)

static func flag_rank(flag: String, seen: PackedStringArray) -> int:
	var key: String = "rooms" if flag.ends_with(" rooms") else flag
	var at: int = FLAG_ORDER.find(key)
	return (at if at >= 0 else FLAG_ORDER.size()) * 100 + seen.find(flag)

func exits_text() -> String:
	var shown: PackedStringArray = [exits.get_parsed_text()]
	for line: RichTextLabel in [doors, notes_lines.drawn, notes_lines.missing, notes_lines.read, exit_flags]:
		if line.visible:
			shown.append(line.get_parsed_text())
	return "\n".join(shown)

func show_notice(text: String, seconds: float = NOTICE_SECONDS, always: bool = false) -> void:
	if not show_notices and not always and not text.is_empty():
		return
	notice.text = text
	notice.visible = not text.is_empty()
	notice.modulate.a = 1.0
	_notice_left = seconds

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.info_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.info_bar")

func process_frame_work(delta: float) -> void:
	if _details_due:
		write_details(true)
	if _prose_settling:
		_prose_settling = false
		_update_prose_wrap()
	if cover.has_area():
		wrap_cover()
	if selection.is_valid():
		var picked: int = int(selection.call())
		var aimed: int = TypedRead.int_val(target.call(), -1) if target.is_valid() else -1
		var was_picked: Variant = people_list.picked
		var was_target: Variant = people_list.target
		people_list.set_picked(picked if picked >= 0 else null)
		people_list.set_target(aimed if aimed >= 0 else null)
		if _rows_modern and (was_picked != people_list.picked or was_target != people_list.target):
			_rebuild_rows()
	if thing_selection.is_valid() or thing_target.is_valid():
		var thing_picked: int = TypedRead.int_val(thing_selection.call(), -1) if thing_selection.is_valid() else -1
		var thing_aimed: int = TypedRead.int_val(thing_target.call(), -1) if thing_target.is_valid() else -1
		var before_picked: Variant = things_list.picked
		var before_target: Variant = things_list.target
		if thing_selection.is_valid():
			things_list.set_picked(thing_picked if thing_picked >= 0 else null)
		if thing_target.is_valid():
			things_list.set_target(thing_aimed if thing_aimed >= 0 else null)
		if _rows_modern and (before_picked != things_list.picked or before_target != things_list.target):
			_rebuild_rows()
	_deadly_left = maxf(_deadly_left - delta, 0.0)
	if _notice_left <= 0.0:
		return
	_notice_left -= delta
	notice.modulate.a = clampf(_notice_left / 0.6, 0.0, 1.0)
	if _notice_left <= 0.0:
		notice.visible = false
