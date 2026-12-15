class_name RoomDetailsWindow
extends PanelContainer

# The room details window (FEAT.26; the user, 2026-10-13: "much deeper much more thorough information, which would
# allow me to also understand the depths of Indemma rendering"): opened by the Details icon at the end of the room's
# name (InfoBar), it stands beside the room card, as tall as it at first, and shows a dossier of the room
# (RoomDossier): sections of rows, each a label, a value, and where it is known where the value came from (`source`)
# and why (`why`).
#
# FEAT.27 (the user, 2026-10-13): twice the width it had, and the short fields stand in columns instead of one long
# label/value list; the exits and their ways read as one group per direction; the note stands beside the description
# and the saved contents; a value that is only MMapper's own, or a standing rule's, says nothing under itself, while
# a hand edit or an overlay layer still names itself; every field carries a tooltip that says what it means, its
# units where it has any, how Indemma uses it and which override decides what is shown. The developer's part is
# behind the same Game > Developer switch as before, and a useful addition (the room's cell in our frame, after
# MMapper's) stands beside the field it belongs to, in the accent colour. Copy and JSON keep every row, source and
# why; the prose is selectable.
#
#   A Dusty Trail                        Pin room  Copy ▾  ×      (Copy ▾: as text, as JSON for developers)
#   ROOM                            WHERE
#   Name  A Dusty Trail            MMapper cell  12, 34, 5  → 9, 34, 5
#   Area  the Grey Havens          Drawn as      world
#   EXITS
#   North → A Dusty Trail (97017) · trail
#         MMapper · exit flags ["ROAD","EXIT"]
#   NOTE
#   ...                                       ── for developers ──
#   DESCRIPTION                              PLACEMENT
#   ...                                       Frame  world

## The window was dismissed by ×, Escape or its Details icon.
signal closed
signal lightbox_changed

## Where the window stands from the card's right edge, and its least size.
const GAP: float = 6.0
const LEAST := Vector2(360.0, 160.0)
## Twice the width it had before FEAT.27 (440 px), before the screen clamps it.
const DEFAULT_WIDTH: float = 880.0
## The type: the room card's monospace, a size under the prose for why and where from.
const TEXT_SIZE: int = HudStyle.SMALL_SIZE
const NOTE_SIZE: int = HudStyle.TINY_SIZE
const HEADING_SIZE: int = HudStyle.SMALL_SIZE
## The columns the short fields stand in (FEAT.27), and the gaps between them and within a row.
const COLUMNS: int = 3
const COLUMN_GAP: float = 18.0
const LABEL_GAP: float = 8.0
## The sections whose rows are short fields, read down the columns in this order; everything else -- the exits, the
## prose, the overlay's own rows and the developer's long ones -- stands on the window's full width.
const SHORT_SECTIONS: PackedStringArray = ["Room", "Nature", "Features & services", "Where", "Who is here", "Discovery"]
## FEAT.437 (the dialogs review, page 7: "Room details lead with the name, a readable description and the exits, people
## and services below, Pin easy to find, Copy formats grouped, Drawn/Missing and the developer data kept within reach"):
## the sections that stand in columns right under the exits, before the rest of the short fields.
const PEOPLE_SECTIONS: PackedStringArray = ["Who is here", "Features & services"]
## The sections kept within reach but folded until opened (fold()): what the room draws and misses.
const FOLDED_SECTIONS: PackedStringArray = ["Drawn here"]
## The Copy menu's items, by id.
const COPY_TEXT: int = 0
const COPY_JSON: int = 1
## The developer's part's fold, open to begin with.
const DEVELOPER_FOLD: String = "for developers"
const DEV_SHORT_SECTIONS: PackedStringArray = ["Where", "Placement", "Height", "Props", "Live"]
## FIX.454 (decided by Fable 2026-11-12, user asleep): with the Developer menu off the window shows no file name, id,
## package name or internal word: these general sections stand in the developer's part, these rows are left out, a row
## says nothing of where its value came from, and an exit names its room without the map's number. The map id the card
## shows stays.
const DEVELOPER_SECTIONS: PackedStringArray = ["Where"]
const DEVELOPER_ROWS: PackedStringArray = ["Room/MUME id", "Room/Stable key"]

## One field's line (the user's 2026-10-14 screenshot: labels wrapped one letter a line, values floating half-way
## down): the label on one line at its full width, never wrapped, and the value starting on the label's line beside it,
## top-aligned, wrapping under itself; where the column leaves the value less than VALUE_LEAST beside the label (and
## less than the value's own one-line width), the value goes on the line under the label, on the column's whole
## width. Children: the label, the value, and optionally an extra (the developer's addition) under the value.
## A group of rows sharing one tooltip: its children carry none of their own, so Godot finds this one above them,
## and shows it as a wrapped help card (HudStyle.help_card()) instead of one long line across the screen.
class HelpBox extends VBoxContainer:
	func _init(help: String = "") -> void:
		tooltip_text = help
		mouse_filter = Control.MOUSE_FILTER_PASS
		add_theme_constant_override("separation", 0)

	func _make_custom_tooltip(for_text: String) -> Object:
		return HudStyle.help_card(for_text)

class FieldRow extends Container:
	## Narrowest a value may be beside its label before it goes under it.
	const VALUE_LEAST: float = 96.0
	## Whether the value stands under the label at the last layout.
	var stacked: bool = false

	func label() -> Label:
		return get_child(0) as Label

	## The label's whole text width: it never stands narrower.
	func label_width() -> float:
		var named: Label = label()
		var font: Font = named.get_theme_font("font")
		return ceilf(font.get_string_size(named.text, HORIZONTAL_ALIGNMENT_LEFT, -1, named.get_theme_font_size("font_size")).x)

	func value_one_line(value: Label) -> float:
		var font: Font = value.get_theme_font("font")
		return ceilf(font.get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x)

	## Whether the value goes under the label at `width`.
	func stacks_at(width: float) -> bool:
		if get_child_count() < 2:
			return false
		var room: float = width - label_width() - RoomDetailsWindow.LABEL_GAP
		return room < minf(VALUE_LEAST, value_one_line(get_child(1) as Label))

	func _get_minimum_size() -> Vector2:
		if get_child_count() == 0:
			return Vector2.ZERO
		var label_height: float = label().get_combined_minimum_size().y
		var rest: float = 0.0
		for index: int in range(1, get_child_count()):
			rest += (get_child(index) as Control).get_combined_minimum_size().y
		var height: float = label_height + rest if stacked else maxf(label_height, rest)
		return Vector2(label_width(), height)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or get_child_count() == 0:
			return
		var named: Label = label()
		var label_size := Vector2(minf(label_width(), size.x), named.get_combined_minimum_size().y)
		fit_child_in_rect(named, Rect2(Vector2.ZERO, label_size))
		var now_stacked: bool = stacks_at(size.x)
		var left: float = 0.0 if now_stacked else label_size.x + RoomDetailsWindow.LABEL_GAP
		var top: float = label_size.y if now_stacked else 0.0
		var width: float = maxf(size.x - left, 1.0)
		for index: int in range(1, get_child_count()):
			var part: Control = get_child(index) as Control
			# Its height at this width: a wrapping label's minimum follows the width it was given.
			part.size = Vector2(width, part.size.y)
			var height: float = part.get_combined_minimum_size().y
			fit_child_in_rect(part, Rect2(Vector2(left, top), Vector2(width, height)))
			top += height
		stacked = now_stacked
		# Only a changed height asks the column again, so the layout settles.
		var wanted: Vector2 = _get_minimum_size()
		if wanted != _last_minimum:
			_last_minimum = wanted
			update_minimum_size()

	var _last_minimum := Vector2(-1.0, -1.0)

const TAB_OVERVIEW: StringName = &"overview"
const TAB_INSPECTOR: StringName = &"inspector"

var title := HudStyle.label("Room details", HudStyle.WINDOW_SIZE, &"title")
var pin_button := Button.new()
var copy_button := MenuButton.new()
var copy_plain := Button.new()
var close_button := Button.new()
var tab_row := HBoxContainer.new()
var overview_tab := Button.new()
var inspector_tab := Button.new()
var active_tab: StringName = TAB_OVERVIEW
var scroll := ScrollContainer.new()
## The dossier as the window draws it: the columns, the groups and the prose, one column down the scroll.
var groups := VBoxContainer.new()
## Under the sections: whatever the card puts there (its switches).
var footer := VBoxContainer.new()
## The right edge, the bottom edge and the corner.
var grips: Array[DockGrip] = []
## Whether the developer sections are shown.
var developer: bool = false
## Whether the window keeps its room while the card moves on.
var pinned: bool = false
## Which folded parts are open, by their title ("Drawn here", and DEVELOPER_FOLD, open to begin with), kept while the
## window lives.
var open_folds: Dictionary[String, bool] = {DEVELOPER_FOLD: true}
## The dossier shown (RoomDossier's shape), and the size the user dragged it to (zero for none yet).
var dossier: Dictionary = {}
var chosen_size := Vector2.ZERO
var art_lightbox: PanelContainer = null
var _lightbox_host: Control = null
var _lightbox_title: Label = null
var _lightbox_sub: Label = null
var _lightbox_tex: TextureRect = null
var _lightbox_close: Button = null

func _init() -> void:
	name = "RoomDetailsWindow"
	visible = false
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Opaque so other windows' words cannot show through the overlapping dossier.
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# The window frame (FEAT.234): Pin, Copy and JSON as bare head actions at SMALL size in a HIT-high target
	# (FIX.452, decided by Fable 2026-11-12), then the "×".
	var actions: Array[Control] = []
	for pair: Array in [[pin_button, "Pin room", "Keep this room while you move on"], [copy_plain, "Copy", "Copy all of it as text"],
			[copy_button, "Copy ▾", "Copy all of it"]]:
		var button: Button = pair[0]
		HudStyle.bare_button(button, pair[1], HudStyle.SMALL_SIZE)
		HudStyle.hit_floor(button)
		button.tooltip_text = pair[2]
		button.focus_mode = Control.FOCUS_NONE
		actions.append(button)
	close_button.tooltip_text = "Close"
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, dismiss, actions, close_button))
	pin_button.name = "Pin"
	pin_button.toggle_mode = true
	pin_button.toggled.connect(set_pinned)
	copy_button.name = "Copy"
	copy_plain.name = "CopyText"
	copy_plain.pressed.connect(func() -> void:
		copy(false)
		copy_plain.text = "Copied")
	var formats: PopupMenu = copy_button.get_popup()
	formats.add_item("Copy as text", COPY_TEXT)
	formats.add_item("Copy as JSON", COPY_JSON)
	formats.id_pressed.connect(func(id: int) -> void: copy(id == COPY_JSON))
	tab_row.name = "DetailTabs"
	tab_row.add_theme_constant_override("separation", 6)
	tab_row.visible = false
	for pair: Array in [[overview_tab, "Overview", TAB_OVERVIEW], [inspector_tab, "Inspector", TAB_INSPECTOR]]:
		var tab: Button = pair[0]
		tab.name = str(pair[1]) + "Tab"
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		HudStyle.framed_button(tab, str(pair[1]), HudStyle.SMALL_SIZE)
		var target: StringName = pair[2]
		tab.pressed.connect(func() -> void: select_tab(target))
		tab_row.add_child(tab)
	column.add_child(tab_row)
	show_formats()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	groups.name = "Groups"
	groups.add_theme_constant_override("separation", 10)
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.keep_keys_away(groups)
	scroll.add_child(groups)
	footer.add_theme_constant_override("separation", 0)
	column.add_child(footer)
	for direction: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var grip := DockGrip.new()
		grip.configure(direction)
		grip.top_level = true
		grip.resized_to.connect(func(point: Vector2) -> void: drag_to(point, direction))
		add_child(grip)
		grips.append(grip)
	resized.connect(place_grips)
	item_rect_changed.connect(place_grips)
	visibility_changed.connect(place_grips)

## The shared dismissal path. True means this window took the action; callers consume Escape only then.
func dismiss() -> bool:
	if close_art_lightbox():
		return true
	if not is_visible_in_tree():
		return false
	hide()
	closed.emit()
	return true

func set_lightbox_host(host: Control) -> void:
	_lightbox_host = host
	if art_lightbox != null and is_instance_valid(art_lightbox) and host != null and art_lightbox.get_parent() != host:
		if art_lightbox.get_parent() != null:
			art_lightbox.get_parent().remove_child(art_lightbox)
		host.add_child(art_lightbox)

func lightbox_visible() -> bool:
	return art_lightbox != null and is_instance_valid(art_lightbox) and art_lightbox.visible

static func texture_from(art: Dictionary) -> Texture2D:
	var given: Variant = art.get("texture")
	return given if given is Texture2D else null

func open_art_lightbox(art: Dictionary) -> void:
	var tex: Texture2D = texture_from(art)
	if tex == null:
		return
	_ensure_lightbox()
	_lightbox_title.text = str(art.get("title", "Room artwork"))
	var sub: String = str(art.get("subtitle", ""))
	var credit: String = str(art.get("credit", ""))
	_lightbox_sub.text = sub if credit.is_empty() else ("%s · %s" % [sub, credit] if not sub.is_empty() else credit)
	_lightbox_sub.visible = not _lightbox_sub.text.is_empty()
	_lightbox_tex.texture = tex
	var host: Control = _lightbox_host if _lightbox_host != null else self
	var screen: Vector2 = host.get_viewport_rect().size if host.is_inside_tree() else Vector2(1600.0, 900.0)
	var box_w: float = minf(800.0, screen.x - 64.0)
	var box_h: float = minf(600.0, screen.y - 64.0)
	art_lightbox.size = Vector2(box_w, box_h)
	art_lightbox.global_position = (screen - art_lightbox.size) * 0.5
	art_lightbox.visible = true
	DialogStack.front(art_lightbox)
	lightbox_changed.emit()

func close_art_lightbox() -> bool:
	if art_lightbox == null or not is_instance_valid(art_lightbox) or not art_lightbox.visible:
		return false
	art_lightbox.hide()
	lightbox_changed.emit()
	return true

func _ensure_lightbox() -> void:
	if art_lightbox != null and is_instance_valid(art_lightbox):
		return
	art_lightbox = PanelContainer.new()
	art_lightbox.name = "RoomArtLightbox"
	art_lightbox.visible = false
	art_lightbox.top_level = true
	art_lightbox.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(art_lightbox, HudStyle.WINDOW_MARGIN)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	art_lightbox.add_child(box)
	_lightbox_title = HudStyle.help_label("", HudStyle.BODY_SIZE, &"title")
	_lightbox_sub = HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
	_lightbox_tex = TextureRect.new()
	_lightbox_close = HudStyle.close_button()
	_lightbox_close.name = "Close"
	_lightbox_close.tooltip_text = "Close artwork"
	box.add_child(HudStyle.window_head(_lightbox_title, close_art_lightbox, [], _lightbox_close))
	_lightbox_tex.name = "LightboxImage"
	_lightbox_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lightbox_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lightbox_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lightbox_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_lightbox_tex)
	_lightbox_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_lightbox_sub)
	var host: Control = _lightbox_host if _lightbox_host != null else self
	host.add_child(art_lightbox)
	DialogStack.join(art_lightbox, close_art_lightbox)

## Fallback for standalone cards; the HUD's early input routing also handles Escape while fields have focus.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and dismiss():
		get_viewport().set_input_as_handled()

## Shows `shown`, a RoomDossier dossier; a pinned window keeps the one it has unless `force`.
func show_dossier(shown: Dictionary, force: bool = false) -> void:
	if pinned and not force and not dossier.is_empty():
		return
	dossier = shown
	write()

func set_developer(on: bool) -> void:
	if on == developer:
		return
	developer = on
	if not developer:
		active_tab = TAB_OVERVIEW
	show_formats()
	write()

func select_tab(tab: StringName) -> void:
	var wanted: StringName = tab if developer else TAB_OVERVIEW
	if wanted == active_tab:
		_refresh_tabs()
		return
	active_tab = wanted
	_refresh_tabs()
	write()

func _refresh_tabs() -> void:
	tab_row.visible = developer
	overview_tab.set_pressed_no_signal(active_tab == TAB_OVERVIEW)
	inspector_tab.set_pressed_no_signal(active_tab == TAB_INSPECTOR)
	HudStyle.tint(overview_tab, &"title" if active_tab == TAB_OVERVIEW else &"text_dim")
	HudStyle.tint(inspector_tab, &"title" if active_tab == TAB_INSPECTOR else &"text_dim")

func show_formats() -> void:
	copy_button.visible = developer
	copy_plain.visible = not developer
	copy_plain.text = "Copy"
	_refresh_tabs()

## Whether Copy offers JSON now.
func offers_json() -> bool:
	return copy_button.visible
## `value` without the map's number after a room's name: "→ A Dusty Trail (97017) · road" -> "→ A Dusty Trail · road".
static func without_numbers(value: String) -> String:
	var at: int = value.find(" (")
	while at >= 0:
		var shut: int = value.find(")", at)
		if shut > at + 2 and value.substr(at + 2, shut - at - 2).is_valid_int():
			value = value.left(at) + value.substr(shut + 1)
			at = value.find(" (", at)
		else:
			at = value.find(" (", at + 2)
	return value

## The sections a player reads with the Developer menu off (FIX.454): no developer section, no DEVELOPER_SECTIONS or
## DEVELOPER_ROWS, no source or why, and no map number after an exit's room.
static func player_sections(sections: Array) -> Array:
	var kept: Array = []
	for section: Variant in sections:
		if not section is Dictionary or bool((section as Dictionary).get("developer", false)) \
				or str((section as Dictionary).get("title", "")) in DEVELOPER_SECTIONS:
			continue
		var named: String = str((section as Dictionary).get("title", ""))
		var rows: Array = []
		for row: Variant in (section as Dictionary).get("rows", []):
			if row is Dictionary and not (named + "/" + str((row as Dictionary).get("label", ""))) in DEVELOPER_ROWS:
				var value: String = str((row as Dictionary).get("value", ""))
				rows.append({"label": (row as Dictionary).get("label", ""), "routine": true,
					"value": without_numbers(value) if named == "Exits" else value.capitalize() if named + "/" + str((row as Dictionary).get("label", "")) == "Room/Region" else value})
		kept.append({"title": named, "developer": false, "rows": rows})
	return kept

func set_pinned(on: bool) -> void:
	pinned = on
	pin_button.set_pressed_no_signal(on)
	pin_button.text = "Unpin" if on else "Pin room"
	HudStyle.tint(pin_button, &"title" if on else &"text")
	write_title()

func write_title() -> void:
	var named: String = str(dossier.get("name", ""))
	title.text = ("Room details" if named.is_empty() else named) + ("  (pinned)" if pinned else "")

func write() -> void:
	write_title()
	_refresh_tabs()
	for child: Node in groups.get_children():
		groups.remove_child(child)
		child.queue_free()
	var inspect_view: bool = developer and active_tab == TAB_INSPECTOR
	var sections: Array = dossier.get("sections", []) if inspect_view else player_sections(dossier.get("sections", []))
	if sections.is_empty():
		var empty := HudStyle.label("Nothing known of this room.", TEXT_SIZE, &"text_dim")
		empty.mouse_filter = Control.MOUSE_FILTER_PASS
		groups.add_child(empty)
		return
	if not inspect_view:
		var art: Variant = dossier.get("art")
		if art is Dictionary and texture_from(art as Dictionary) != null:
			groups.add_child(_hero_banner(art as Dictionary))
	var ways: Dictionary = _ways_by_direction(sections)
	var extras: Dictionary = _inline_additions(sections) if inspect_view else {}
	if inspect_view:
		_write_inspector(sections, ways, extras)
		return
	var short: Array[Dictionary] = []
	var wide: Array[Dictionary] = []
	for section: Variant in sections:
		if not section is Dictionary:
			continue
		var one: Dictionary = section
		var named: String = str(one.get("title", ""))
		if bool(one.get("developer", false)) or named == "Ways" or named in DEVELOPER_SECTIONS:
			continue
		if named in SHORT_SECTIONS:
			short.append(one)
		else:
			wide.append(one)
	for title_now: String in ["Description", "Exits"]:
		for section: Dictionary in wide:
			if str(section.get("title", "")) == title_now:
				groups.add_child(_exits_group(section, ways) if title_now == "Exits" else _prose_group(section, true))
	var people: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for section: Dictionary in short:
		if str(section.get("title", "")) in PEOPLE_SECTIONS:
			people.append(section)
		else:
			rest.append(section)
	for part: Array[Dictionary] in [people, rest]:
		var columns: Control = _columns(part, extras)
		if columns != null:
			groups.add_child(columns)
	for section: Dictionary in wide:
		var named: String = str(section.get("title", ""))
		if named == "Description" or named == "Exits":
			continue
		if named in FOLDED_SECTIONS:
			groups.add_child(fold(named, _prose_group(section), fold_words(section)))
		else:
			groups.add_child(_prose_group(section, named == "Note"))

func _hero_banner(art: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "PlaceArtHero"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 0.0, true))
	card.clip_contents = true
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)
	var frame := Control.new()
	frame.name = "HeroFrame"
	frame.custom_minimum_size.y = 176.0
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	frame.tooltip_text = "Open full artwork"
	frame.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			open_art_lightbox(art)
			frame.accept_event())
	col.add_child(frame)
	var tex := TextureRect.new()
	tex.name = "HeroImage"
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.texture = texture_from(art)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tex)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, false, 0.85))
	col.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var head := HudStyle.text(str(art.get("title", "")), HudStyle.SMALL_SIZE, &"title")
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(head)
	var sub_text: String = str(art.get("subtitle", ""))
	if not sub_text.is_empty():
		var sub := HudStyle.text(sub_text, HudStyle.TINY_SIZE, &"text_dim")
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(sub)
	var expand := Button.new()
	expand.name = "ExpandArt"
	HudStyle.framed_button(expand, "Expand", HudStyle.TINY_SIZE)
	expand.focus_mode = Control.FOCUS_NONE
	expand.tooltip_text = "Open full artwork"
	expand.pressed.connect(func() -> void: open_art_lightbox(art))
	row.add_child(expand)
	return card

func _write_inspector(sections: Array, ways: Dictionary, extras: Dictionary) -> void:
	var dev_part := VBoxContainer.new()
	dev_part.add_theme_constant_override("separation", 10)
	dev_part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups.add_child(fold(DEVELOPER_FOLD, dev_part, "", true))
	_fill_developer(dev_part, sections, extras)
	var raw_short: Array[Dictionary] = []
	for section: Variant in sections:
		if not section is Dictionary:
			continue
		var one: Dictionary = section
		var named: String = str(one.get("title", ""))
		if bool(one.get("developer", false)) or named == "Ways" or named in DEVELOPER_SECTIONS:
			continue
		if named == "Exits":
			groups.add_child(_exits_group(one, ways))
		elif named in SHORT_SECTIONS:
			raw_short.append(one)
	var columns: Control = _columns(raw_short, extras)
	if columns != null:
		groups.add_child(columns)

## The developer's part, behind its fold (FEAT.437): its short sections in columns, then its long ones.
func _fill_developer(into: VBoxContainer, sections: Array, extras: Dictionary) -> void:
	var dev_short: Array[Dictionary] = []
	var dev_wide: Array[Dictionary] = []
	for section: Variant in sections:
		if not section is Dictionary:
			continue
		var one: Dictionary = section
		if not (bool(one.get("developer", false)) or str(one.get("title", "")) in DEVELOPER_SECTIONS) or str(one.get("title", "")) == "Ways":
			continue
		if str(one.get("title", "")) in DEV_SHORT_SECTIONS:
			dev_short.append(one)
		else:
			dev_wide.append(one)
	var dev_columns: Control = _columns(dev_short, extras, ["Our cell"])
	if dev_columns != null:
		into.add_child(dev_columns)
	for section: Dictionary in dev_wide:
		into.add_child(_section(section))

## A part kept within reach but folded (FEAT.437): a head button "▸ TITLE  words" that opens and shuts `content`, which
## stays as the player left it while the window lives (open_folds). `rule` draws the head as the developer's divider.
func fold(named: String, content: Control, words: String = "", rule: bool = false) -> Control:
	var box := VBoxContainer.new()
	box.name = "Fold " + named
	box.add_theme_constant_override("separation", 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := Button.new()
	head.name = "FoldHead"
	head.toggle_mode = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	HudStyle.bare_button(head, "", NOTE_SIZE if rule else HEADING_SIZE)
	head.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	HudStyle.tint(head, &"accent" if rule else &"title")
	var label: String = ("── %s ──" % named) if rule else named.to_upper()
	var open: bool = bool(open_folds.get(named, false))
	head.text = fold_head(label, words, open)
	head.set_pressed_no_signal(open)
	content.visible = open
	head.toggled.connect(func(on: bool) -> void:
		open_folds[named] = on
		content.visible = on
		head.text = fold_head(label, words, on))
	box.add_child(head)
	box.add_child(content)
	return box

static func fold_head(label: String, words: String, open: bool) -> String:
	return ("▾ " if open else "▸ ") + label + ("" if words.is_empty() else "   " + words)

## What a folded section's head says: its rows' counts ("Drawn 3 · Missing 1").
static func fold_words(section: Dictionary) -> String:
	var said: PackedStringArray = []
	for row: Variant in section.get("rows", []):
		if row is Dictionary:
			var value: String = str((row as Dictionary).get("value", ""))
			if not value.is_empty():
				said.append("%s %d" % [str((row as Dictionary).get("label", "")), value.split(" · ").size()])
	return " · ".join(said)

## The short-field sections in columns, each section whole in one column (FEAT.27): the sections are read down each
## column in their order, and each goes into the emptiest column, so the columns come out even. `extras` gives words
## that stand after a field's value; `inline` names the rows that read beside another field and not here.
func _columns(sections: Array, extras: Dictionary = {}, inline: PackedStringArray = []) -> Control:
	if sections.is_empty():
		return null
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(COLUMN_GAP))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var columns: Array[VBoxContainer] = []
	var counts: Array[int] = []
	for index: int in range(mini(COLUMNS, sections.size())):
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		columns.append(column)
		counts.append(0)
	for section: Variant in sections:
		var one: Dictionary = section
		var at: int = counts.find(counts.min())
		columns[at].add_child(_section(one, extras, inline))
		counts[at] += (one.get("rows", []) as Array).size() + 1
	return row

## One section: its heading, then its rows. In the general part a row whose value is routine (add()) says nothing
## under itself: one section label is enough there, and its provenance stays the developer's, the explanations' and
## the copies'. In the developer's part every row says where its value came from and why; the additions that read
## beside a general field (the inline ones) and the ways under an exit wear the accent.
func _section(section: Dictionary, extras: Dictionary = {}, inline: PackedStringArray = []) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var named: String = str(section.get("title", ""))
	if not named.is_empty():
		box.add_child(_heading(named))
	var for_developer: bool = bool(section.get("developer", false))
	for row: Variant in section.get("rows", []):
		if not row is Dictionary:
			continue
		var one: Dictionary = row
		var label: String = str(one.get("label", ""))
		if label in inline:
			continue
		var note: String = ""
		if for_developer or not bool(one.get("routine", false)):
			var said: PackedStringArray = []
			if not str(one.get("source", "")).is_empty():
				said.append(str(one["source"]))
			if not str(one.get("why", "")).is_empty():
				said.append(str(one["why"]))
			note = " · ".join(said)
		box.add_child(_field(label, str(one.get("value", "")), named, note, HudStyle.ink(null, &"text"), HudStyle.ink(null, &"text_dim"),
			str(extras.get(named + "/" + label, ""))))
	return box

## A heading over a group of rows: the section's name, and its section-level tooltip where it has one.
func _heading(named: String) -> Control:
	var line := HudStyle.label(named.to_upper(), HEADING_SIZE, &"title")
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := HelpBox.new(RoomDossier.help_for(named, ""))
	box.add_child(line)
	return box

## One field: its label, dim, and its value beside it, with `extra` after the value where there is one; `note` under
## them, small, where the row says where its value came from. `value_colour` and `note_colour` paint the value and
## the note: the developer's rows and additions wear the accent. Both the label and the value carry the field's
## tooltip (FEAT.27).
func _field(label: String, value: String, title: String, note: String, value_colour: Color = HudStyle.ink(null, &"text"),
		note_colour: Color = HudStyle.ink(null, &"text_dim"), extra: String = "") -> Control:
	var help: String = RoomDossier.help_for(title, label)
	var box := HelpBox.new(help)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := FieldRow.new()
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var named := HudStyle.label(label, TEXT_SIZE, &"text_dim")
	named.name = "Label"
	named.mouse_filter = Control.MOUSE_FILTER_PASS
	named.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	named.autowrap_mode = TextServer.AUTOWRAP_OFF
	named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(named)
	var words := HudStyle.label(value, TEXT_SIZE, value_colour)
	words.name = "Value"
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(words)
	if not extra.is_empty():
		var more := HudStyle.label(extra, TEXT_SIZE, &"accent")
		more.name = "Extra"
		more.mouse_filter = Control.MOUSE_FILTER_PASS
		more.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_child(more)
	box.add_child(head)
	if not note.is_empty():
		var under := HudStyle.label(note, NOTE_SIZE, note_colour)
		under.mouse_filter = Control.MOUSE_FILTER_PASS
		under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(under)
	return box

func _prose_group(section: Dictionary, proportional: bool = false) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var named: String = str(section.get("title", ""))
	if not named.is_empty():
		box.add_child(_heading(named))
	for row: Variant in section.get("rows", []):
		if not row is Dictionary:
			continue
		var one: Dictionary = row
		var words := RichTextLabel.new()
		words.bbcode_enabled = false
		words.fit_content = true
		words.scroll_active = false
		words.selection_enabled = true
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.mouse_filter = Control.MOUSE_FILTER_PASS
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not proportional:
			words.add_theme_font_override("normal_font", HudStyle.monospace())
		words.add_theme_font_size_override("normal_font_size", HudStyle.BODY_SIZE if proportional else TEXT_SIZE)
		HudStyle.follow(words, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"text"))
		words.text = str(one.get("value", ""))
		var help := HelpBox.new(RoomDossier.help_for(named, str(one.get("label", ""))))
		help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		help.add_child(words)
		box.add_child(help)
	return box

## The exits on the window's width (FEAT.27): a direction's row, and under it the ways that direction has -- how the
## way is drawn, a road, a door's look, an arrow for a jump -- in the developer's colour, so that an exit and its
## ways read as one group per direction. A way that names no direction stands under the last of them.
func _exits_group(section: Dictionary, ways: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var named: String = str(section.get("title", ""))
	box.add_child(_heading(named))
	for row: Variant in section.get("rows", []):
		if not row is Dictionary:
			continue
		var one: Dictionary = row
		var group := _field(str(one.get("label", "")), str(one.get("value", "")), named, _rows_note(one))
		var under := _ways_of(ways, str(one.get("label", "")).to_lower())
		if under != null:
			(group as VBoxContainer).add_child(under)
		box.add_child(group)
	var loose: Control = _ways_of(ways, "")
	if loose != null:
		box.add_child(loose)
	return box

## The words that say where an exit's value came from and why.
func _rows_note(row: Dictionary) -> String:
	var said: PackedStringArray = []
	if not str(row.get("source", "")).is_empty():
		said.append(str(row["source"]))
	if not str(row.get("why", "")).is_empty():
		said.append(str(row["why"]))
	return " · ".join(said)

## The ways that name `direction`, as they read under an exit's row: each label and value in the accent, with the
## override that decided it under them.
func _ways_of(ways: Dictionary, direction: String) -> Control:
	var found: Array = ways.get(direction, [])
	if found.is_empty():
		return null
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for way: Variant in found:
		if not way is Dictionary:
			continue
		var one: Dictionary = way
		box.add_child(_field(str(one.get("label", "")), str(one.get("value", "")), "Ways", _rows_note(one),
			HudStyle.ink(null, &"accent"), HudStyle.ink(null, &"text_dim")))
	return box

## The Ways section's rows by the direction each names ("Way up" -> "up", "Road north" -> "north"); "" for the rows
## that name none. The Ways section is drawn with the exits, not on its own (FEAT.27).
func _ways_by_direction(sections: Array) -> Dictionary:
	var found: Dictionary = {}
	for section: Variant in sections:
		if not section is Dictionary or str((section as Dictionary).get("title", "")) != "Ways":
			continue
		for row: Variant in (section as Dictionary).get("rows", []):
			if not row is Dictionary:
				continue
			var key: String = _direction_of(str((row as Dictionary).get("label", "")))
			if not found.has(key):
				found[key] = []
			(found[key] as Array).append(row)
	return found

## The direction a ways row names ("Way up" -> "up", "Road north" -> "north"); "" for none.
static func _direction_of(label: String) -> String:
	for word: String in ["north", "east", "south", "west", "up", "down"]:
		if label.to_lower().ends_with(" " + word):
			return word
	return ""

## The developer's additions that read better beside the field they belong to (FEAT.27): the section and label they
## belong to, to the words that stand after the value. "Where/MMapper cell" gets the room's cell in our own frame,
## which the Placement section says on its own otherwise.
func _inline_additions(sections: Array) -> Dictionary:
	var found: Dictionary = {}
	for section: Variant in sections:
		if not section is Dictionary or str((section as Dictionary).get("title", "")) != "Placement":
			continue
		for row: Variant in (section as Dictionary).get("rows", []):
			if row is Dictionary and str((row as Dictionary).get("label", "")) == "Our cell":
				found["Where/MMapper cell"] = "→ " + str((row as Dictionary).get("value", ""))
	return found

## The window's words as plain text: what Copy gives, and the tests read.
func text() -> String:
	return RoomDossier.to_text(dossier, developer)

## Copy all, as text or as the dossier's JSON (only the sections shown).
func copy(as_json: bool) -> String:
	var words: String
	if as_json:
		var kept: Dictionary = dossier.duplicate()
		var sections: Array = []
		for section: Variant in dossier.get("sections", []):
			if developer or not bool(section.get("developer", false)):
				sections.append(section)
		kept["sections"] = sections
		words = JSON.stringify(kept, "  ")
	else:
		words = text()
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(words)
	return words

## Opens beside `card` (its global rectangle): at its right, as tall as it at first, or at the size it was dragged to;
## kept on the screen and never over the card (WindowPlace.beside_rect(), FIX.467).
func open_beside(card: Rect2) -> void:
	visible = true
	place_beside(card)

func place_beside(card: Rect2) -> void:
	var screen: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1600, 900)
	var wanted: Vector2 = chosen_size if chosen_size != Vector2.ZERO else Vector2(DEFAULT_WIDTH, maxf(card.size.y, screen.y * 0.6))
	var placed: Rect2 = WindowPlace.beside_rect(card, screen, wanted.min(screen - Vector2(GAP * 2.0, GAP * 2.0)), GAP, LEAST)
	global_position = placed.position
	size = placed.size
	place_grips()

## A grip dragged to `point` (on the canvas): the window's right and/or bottom edge follows it.
func drag_to(point: Vector2, axes: Vector2) -> void:
	var wanted: Vector2 = size
	if axes.x != 0:
		wanted.x = point.x - global_position.x
	if axes.y != 0:
		wanted.y = point.y - global_position.y
	var screen: Vector2 = get_viewport_rect().size
	wanted = wanted.max(LEAST).min(screen - global_position)
	chosen_size = wanted
	size = wanted
	place_grips()

func place_grips() -> void:
	var rect := Rect2(global_position, size)
	for grip: DockGrip in grips:
		grip.visible = visible
		if grip.axes.y == 0:
			grip.position = Vector2(rect.end.x - DockGrip.REACH, rect.position.y + DockGrip.REACH)
			grip.size = Vector2(DockGrip.REACH * 2.0, maxf(rect.size.y - DockGrip.REACH * 2.0, 0.0))
		elif grip.axes.x == 0:
			grip.cover(rect.position.x, rect.end.y, rect.size.x)
		else:
			grip.position = rect.end - Vector2(8.0, 8.0)
			grip.size = Vector2(16.0, 16.0)
