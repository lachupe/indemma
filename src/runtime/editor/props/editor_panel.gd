class_name OverlayEditorPanel
extends PanelContainer

# The overlay editor's controls, standing down the left-hand side while editing, as tall as the
# window leaves (Hud.add_left_panel()). A header that stays put holds the file with its undo, redo
# and save; under it a column scrolls: the room, the thing selected in it and where it stands, and
# what can be added; and, folded away, the file's other steps and the keys.
#
# Everything here calls the editor. Nothing here changes the overlay itself, so a button in
# this panel and a key in the 3D view make the same step on the same undo stack (OverlayEditor.run_panel()).

const WIDTH: float = 500.0
## Type sizes: the panel is a tool that is read and worked in, not a glance over the world, so its
## type is larger than the HUD's (HudStyle).
const CONTROL_SIZE: int = 15
const SMALL_SIZE: int = 13
const TITLE_SIZE: int = 18
## The width a wrapped line takes: the panel's, less its margins and the scroll bar.
const LINE_WIDTH: float = WIDTH - 48.0

var editor: OverlayEditor
var header := Label.new()
var file_label := Label.new()
var room_label := Label.new()
var room_state := Label.new()
## The local space the room is in, and those entered from it, read only (docs/current/map-layout.md, "Frames and local spaces").
var space_label := Label.new()
var contents := ItemList.new()
var item_label := Label.new()
var origin_label := Label.new()
var east := SpinBox.new()
var north := SpinBox.new()
var facing := SpinBox.new()
var scale_box := SpinBox.new()
var placement_row := GridContainer.new()
## For a way up or down: what kind of way it is, as its words say or as a hand set it.
var way_row := HBoxContainer.new()
var way_choice := OptionButton.new()
var pin_button: Button
var release_button: Button
var remove_button: Button
var replace_button: Button
var reset_button: Button
var pin_all_button: Button
var go_button: Button
var places_toggle := CheckBox.new()
var undo_button: Button
var redo_button: Button
var save_button: Button
var close_button: Button
var filter := LineEdit.new()
var kinds := ItemList.new()
## How many kinds the search shows of all (FEAT.438 slice 3).
var kinds_count := Label.new()
var add_button: Button
var add_hint := Label.new()
var warning := Label.new()
## The selected room's changes that no longer name what they were made to, and what to do.
var stale_label := Label.new()
var stale_row := HBoxContainer.new()
var check_button: Button
## The overlay file changed on disk while there are unsaved changes here (MapExplorer.watch_overlay()):
## what to do about it, in the File section.
var disk_label := Label.new()
var disk_row := HBoxContainer.new()
var file_section: VBoxContainer
## The sections for the room's things (the panel has no other mode since FEAT.364).
var things := VBoxContainer.new()
var _refreshing: bool = false
## What the contents list shows, row by row: an item's id.
var _rows: Array[String] = []

func _ready() -> void:
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 10.0, true))
	theme = tool_theme()
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 8)
	add_child(frame)

	# The header stays put while the column under it scrolls.
	var top := HBoxContainer.new()
	frame.add_child(top)
	header.text = "Editor"
	header.add_theme_font_size_override("font_size", TITLE_SIZE)
	header.add_theme_color_override("font_color", HudStyle.ink(null, &"title"))
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header)
	undo_button = add_tool(top, "↶ Undo", "Undo the last change: Ctrl+Z", func() -> void: editor.run_panel("undo"))
	redo_button = add_tool(top, "↷ Redo", "Redo it: Ctrl+Y", func() -> void: editor.run_panel("redo"))
	save_button = add_tool(top, "Save", "Save the overlay file: Ctrl+S", func() -> void: editor.run_panel("save"))
	close_button = add_tool(top, "✕", "Leave the editor (F6)", func() -> void: editor.set_enabled(false))
	file_label.add_theme_font_size_override("font_size", SMALL_SIZE)
	file_label.clip_text = true
	file_label.custom_minimum_size.x = LINE_WIDTH
	frame.add_child(file_label)
	frame.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	scroll.add_child(column)
	for label: Label in [room_label, room_state, space_label, item_label, origin_label, add_hint, warning, stale_label]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = LINE_WIDTH
	for label: Label in [room_state, space_label, origin_label, add_hint]:
		label.add_theme_font_size_override("font_size", SMALL_SIZE)
		label.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim"))
	things.add_theme_constant_override("separation", 6)
	column.add_child(things)

	var room := foldable(things, "This room", true)
	room_label.add_theme_color_override("font_color", HudStyle.ink(null, &"text"))
	room.add_child(room_label)
	room.add_child(room_state)
	room.add_child(space_label)
	var room_row := HBoxContainer.new()
	room.add_child(room_row)
	go_button = add_button_to(room_row, "Go there", func() -> void: go_to_room())
	pin_all_button = add_button_to(room_row, "Pin all", func() -> void: editor.pin_all(editor.selected_room()))
	reset_button = add_button_to(room_row, "Reset room", func() -> void: editor.reset_room(editor.selected_room()))
	reset_button.tooltip_text = "Returns the whole room's entry in this file to the layers below: every prop move, removal, addition and other change here, not only the selected prop"
	stale_label.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
	room.add_child(stale_label)
	room.add_child(stale_row)
	add_button_to(stale_row, "Drop them", func() -> void: editor.drop_stale(editor.selected_room()))
	add_button_to(stale_row, "Keep them on what they name now", func() -> void: editor.adopt_stale(editor.selected_room()))
	places_toggle.text = "Show the room's places"
	places_toggle.button_pressed = true
	places_toggle.focus_mode = Control.FOCUS_NONE
	places_toggle.toggled.connect(func(on: bool) -> void:
		editor.show_places = on
		editor.refresh())
	room.add_child(places_toggle)
	contents.custom_minimum_size.y = 210
	contents.focus_mode = Control.FOCUS_NONE
	contents.item_selected.connect(func(index: int) -> void:
		if index >= 0 and index < _rows.size():
			editor.select(editor.selected_room(), _rows[index]))
	room.add_child(contents)

	var selected := foldable(things, "Selected", true)
	selected.add_child(item_label)
	selected.add_child(origin_label)
	placement_row.columns = 4
	placement_row.add_theme_constant_override("h_separation", 8)
	selected.add_child(placement_row)
	for pair: Array in [["East", east, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF, 0.05],
			["North", north, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF, 0.05],
			["Facing", facing, 0.0, 359.9, 1.0], ["Scale", scale_box, 0.25, 4.0, 0.05]]:
		var caption := Label.new()
		caption.text = pair[0]
		placement_row.add_child(caption)
		var box: SpinBox = pair[1]
		box.min_value = pair[2]
		box.max_value = pair[3]
		box.step = pair[4]
		box.custom_minimum_size.x = 110
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.select_all_on_focus = true
		placement_row.add_child(box)
	facing.allow_greater = true
	facing.allow_lesser = true
	for box: SpinBox in [east, north, facing]:
		box.value_changed.connect(func(_value: float) -> void:
			if not _refreshing:
				editor.set_placement(east.value, north.value, facing.value))
	scale_box.value_changed.connect(func(value: float) -> void:
		if not _refreshing:
			editor.set_scale(value))
	var way_caption := Label.new()
	way_caption.text = "Way"
	way_row.add_child(way_caption)
	way_choice.focus_mode = Control.FOCUS_NONE
	way_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	way_choice.fit_to_longest_item = false
	way_choice.clip_text = true
	way_choice.item_selected.connect(func(index: int) -> void:
		if _refreshing:
			return
		var item: String = editor.selected_item()
		if item.begins_with("exit:"):
			editor.set_way(editor.selected_room(), item.trim_prefix("exit:"), str(way_choice.get_item_metadata(index))))
	way_row.add_child(way_choice)
	selected.add_child(way_row)
	var item_row := HBoxContainer.new()
	selected.add_child(item_row)
	pin_button = add_button_to(item_row, "Pin here", func() -> void: editor.pin_selected())
	release_button = add_button_to(item_row, "Let go", func() -> void: editor.unpin_selected())
	release_button.tooltip_text = "Put back: drops the hand position and facing, so the rules place it again. A changed scale is kept"
	remove_button = add_button_to(item_row, "Remove", func() -> void: editor.remove_selected())
	var turn_row := HBoxContainer.new()
	selected.add_child(turn_row)
	add_button_to(turn_row, "↺ 15°", func() -> void: editor.turn_selected(-OverlayEditor.TURN))
	add_button_to(turn_row, "↻ 15°", func() -> void: editor.turn_selected(OverlayEditor.TURN))
	replace_button = add_button_to(turn_row, "Replace with ↓", func() -> void:
		var name: String = chosen_kind()
		if not name.is_empty():
			editor.replace_selected(name))
	replace_button.tooltip_text = "Replace the selected prop with the kind chosen under Add a prop"

	var adding := foldable(things, "Add a prop", true)
	filter.placeholder_text = "Search kinds, or type kind:look@side"
	filter.clear_button_enabled = true
	filter.text_changed.connect(func(_text: String) -> void: fill_kinds())
	filter.text_submitted.connect(func(_text: String) -> void: add_chosen())
	adding.add_child(filter)
	kinds_count.name = "KindsCount"
	kinds_count.add_theme_font_size_override("font_size", SMALL_SIZE)
	HudStyle.tint(kinds_count, &"text_dim")
	adding.add_child(kinds_count)
	kinds.custom_minimum_size.y = 180
	kinds.focus_mode = Control.FOCUS_NONE
	kinds.item_activated.connect(func(_index: int) -> void: add_chosen())
	adding.add_child(kinds)
	adding.add_child(add_hint)
	add_button = add_button_to(adding, "Add to the room", func() -> void: add_chosen())
	warning.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
	things.add_child(warning)

	var file := foldable(column, "File", false)
	file_section = file
	var file_row := HBoxContainer.new()
	file.add_child(file_row)
	add_button_to(file_row, "Save as…", func() -> void: editor.save_as())
	check_button = add_button_to(file_row, "Check every change", func() -> void: check_file())
	check_button.tooltip_text = "Check that every change in the file still names what it was made to"
	# The file changed on disk under unsaved changes: take it up, dropping them, or keep them and write
	# over it at the next save.
	disk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disk_label.custom_minimum_size.x = LINE_WIDTH
	disk_label.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
	disk_label.text = "The file changed on disk since it was loaded or saved here, and there are unsaved changes here."
	file.add_child(disk_label)
	file.add_child(disk_row)
	add_button_to(disk_row, "Reload from disk", func() -> void: editor.ctx.reload_overlay_from_disk()).tooltip_text = "Take the file up as it is on disk, dropping the unsaved changes here"
	add_button_to(disk_row, "Keep mine", func() -> void: editor.ctx.keep_unsaved_overlay()).tooltip_text = "Keep the changes here; the next save writes over the file on disk"
	var keys := foldable(column, "Keys", false)
	var help := Label.new()
	help.text = ("Click: select · drag: move (Ctrl snaps)\nWheel while dragging, or [ ]: turn 15° · Shift+[ ]: turn 90°\nDel: remove\n"
		+ "Ctrl+Z / Ctrl+Y: undo / redo, as undo and redo typed · Ctrl+S: save\n"
		+ "Right click: add here, set a spot here, reset the room\nF6: leave the editor")
	help.add_theme_font_size_override("font_size", SMALL_SIZE)
	help.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.x = LINE_WIDTH
	keys.add_child(help)
	fill_kinds()
	editor.changed.connect(refresh)
	refresh()

## The panel's own look: one type size for every control that does not set its own, and buttons that
## read as buttons on the dark ground, the one chosen of a group lit in the title's colour.
static func tool_theme() -> Theme:
	var look := Theme.new()
	look.default_font_size = CONTROL_SIZE
	var states: Dictionary[String, Array] = {
		"normal": [Color(0.14, 0.18, 0.21, 0.95), HudStyle.ink(null, &"outline")],
		"hover": [Color(0.20, 0.25, 0.29, 0.95), Color(0.38, 0.46, 0.52, 0.9)],
		"pressed": [Color(0.27, 0.24, 0.15, 0.95), Color(HudStyle.ink(null, &"title"), 0.7)],
		"hover_pressed": [Color(0.32, 0.28, 0.18, 0.95), Color(HudStyle.ink(null, &"title"), 0.85)],
		"disabled": [Color(0.10, 0.12, 0.14, 0.6), Color(0.2, 0.24, 0.27, 0.5)]}
	for type: String in ["Button", "OptionButton"]:
		for state: String in states:
			var box := HudStyle.panel(states[state][0], 6.0, true)
			box.border_color = states[state][1]
			box.content_margin_top = 4.0
			box.content_margin_bottom = 4.0
			look.set_stylebox(state, type, box)
		look.set_stylebox("focus", type, StyleBoxEmpty.new())
		look.set_color("font_color", type, HudStyle.ink(null, &"text"))
		look.set_color("font_hover_color", type, Color.WHITE)
		look.set_color("font_pressed_color", type, HudStyle.ink(null, &"title"))
		look.set_color("font_hover_pressed_color", type, HudStyle.ink(null, &"title"))
		look.set_color("font_disabled_color", type, Color(0.5, 0.54, 0.57))
	# A check box would take the buttons' frame as a kind of button: it keeps no frame.
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var bare := StyleBoxEmpty.new()
		bare.set_content_margin_all(4.0)
		look.set_stylebox(state, "CheckBox", bare)
	for state: String in ["font_color", "font_pressed_color", "font_hover_pressed_color"]:
		look.set_color(state, "CheckBox", HudStyle.ink(null, &"text"))
	look.set_color("font_hover_color", "CheckBox", Color.WHITE)
	return look

## A section under a title that folds it away and opens it again: its controls go in the box returned.
static func foldable(parent: Node, title: String, open: bool) -> VBoxContainer:
	var toggle := Button.new()
	toggle.flat = true
	toggle.toggle_mode = true
	toggle.button_pressed = open
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.add_theme_font_size_override("font_size", CONTROL_SIZE + 1)
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		toggle.add_theme_color_override(state, HudStyle.ink(null, &"title"))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.visible = open
	toggle.text = ("▾  " if open else "▸  ") + title
	toggle.toggled.connect(func(on: bool) -> void:
		body.visible = on
		toggle.text = ("▾  " if on else "▸  ") + title)
	parent.add_child(toggle)
	parent.add_child(body)
	return body

## A button filling its share of a row.
func add_button_to(parent: Node, title: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = title
	control.focus_mode = Control.FOCUS_NONE
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.pressed.connect(action)
	parent.add_child(control)
	return control

## A button of the header, as wide as its words, saying what it does and its key on hover.
func add_tool(parent: Node, title: String, hint: String, action: Callable) -> Button:
	var control := add_button_to(parent, title, action)
	control.size_flags_horizontal = Control.SIZE_SHRINK_END
	control.tooltip_text = hint
	return control

func focus_filter() -> void:
	filter.grab_focus()
	filter.select_all()

func go_to_room() -> void:
	var room: String = editor.selected_room()
	if not room.is_empty() and editor.ctx.request_room(room, true):
		editor.ctx.focus_room()

## The kinds that match the filter, by name, with where each belongs in a room.
func fill_kinds() -> void:
	kinds.clear()
	var query: String = filter.text.strip_edges().to_lower()
	var typed: String = filter.text.strip_edges()
	# A whole name typed in, with a look or a side, is offered as it is.
	if (typed.contains(":") or typed.contains("@")) and OverlaySchema.valid_prop(typed):
		kinds.add_item(typed + " · as typed")
		kinds.set_item_metadata(kinds.item_count - 1, typed)
	var all: Dictionary = RoomProps.kinds()
	var names: Array = all.keys()
	names.sort()
	for kind: String in names:
		var where: String = str(all[kind].get("place", "edge"))
		if not kind_matches(query, kind, where):
			continue
		kinds.add_item("%s · %s" % [kind.replace("_", " "), where])
		kinds.set_item_metadata(kinds.item_count - 1, kind)
	var found: int = kinds.item_count
	kinds_count.text = ("%d kinds" % names.size()) if query.is_empty() else "%d of %d kinds" % [found, names.size()]
	if kinds.item_count == 0:
		kinds.add_item("No kind matches \"%s\". Try fewer letters." % filter.text.strip_edges())
		kinds.set_item_disabled(0, true)
		kinds.set_item_metadata(0, "")

## Whether a kind answers the search as the names are shown: spaces and underscores are the same, so "stone bench"
## finds stone_bench; a typed look or side (`bench:worn@east`) is left off; the placement class matches too.
static func kind_matches(query: String, kind: String, where: String) -> bool:
	var wanted: String = query.strip_edges().to_lower().get_slice(":", 0).get_slice("@", 0).replace("_", " ").strip_edges()
	if wanted.is_empty():
		return true
	var shown: String = kind.to_lower().replace("_", " ")
	return wanted in shown or wanted in where.to_lower().replace("_", " ")

func chosen_kind() -> String:
	var chosen: PackedInt32Array = kinds.get_selected_items()
	if not chosen.is_empty():
		return str(kinds.get_item_metadata(chosen[0]))
	return str(kinds.get_item_metadata(0)) if kinds.item_count == 1 else ""

func add_chosen() -> void:
	var name: String = chosen_kind()
	if not name.is_empty():
		editor.add_prop(name)

func refresh() -> void:
	if not is_node_ready() or editor == null or editor.ctx == null:
		return
	_refreshing = true
	var ctx: Contexts.EditorContext = editor.ctx
	var path: String = str(ctx.overlay_path())
	if path.is_empty():
		file_label.text = "No overlay file yet" + (" · unsaved changes" if editor.dirty else "")
	else:
		file_label.text = path.get_file() + (" · unsaved changes" if editor.dirty else " · saved")
	file_label.tooltip_text = path
	file_label.add_theme_color_override("font_color", HudStyle.ink(null, &"warning") if editor.dirty else HudStyle.ink(null, &"text_dim"))
	undo_button.disabled = not editor.history.has_undo()
	redo_button.disabled = not editor.history.has_redo()
	show_disk_change(not ctx.disk_changed().is_empty())
	warning.text = ""
	var room: String = editor.target_room()
	var ready: bool = editor.ready_to_edit() and ctx.catalogue().rooms.has(room)
	contents.clear()
	_rows.clear()
	if not ready:
		room_label.text = "No room selected"
		room_state.text = ""
		space_label.text = ""
		item_label.text = ""
		origin_label.text = ""
		show_stale([])
		hide_empty()
		_refreshing = false
		return
	var server: String = str(ctx.catalogue().rooms[room]["server_id"])
	room_label.text = "%s · %s" % [str(ctx.catalogue().rooms[room]["name"]).left(60), RoomKey.server(server) if not server.is_empty() else "local " + room]
	var built: bool = ctx.window().views.has(room)
	room_state.text = ("" if built else "Not built in detail from here. Go there to see and move its props.\n") \
		+ ("Its overlay entry has changes of the file's own." if ctx.overlay().edits_room(room) else "Nothing about it in the file being edited.")
	space_label.text = space_line(ctx.layout(), room, ctx.catalogue(), ctx.overlay())
	go_button.disabled = room == ctx.current()
	pin_all_button.disabled = not built
	reset_button.disabled = not ctx.overlay().edits_room(room)
	show_stale(ctx.overlay().stale_edits(ctx.catalogue(), room))
	# The room's props, each with why it is there, then its places.
	for item: Dictionary in editor.items(room):
		var mark: String = "✍ " if bool(item.get("by_hand", false)) else ""
		var placed: bool = editor.holder_for(room, item["id"]) != null
		contents.add_item("%s%s · %s%s" % [mark, str(item["prop"]).replace("_", " "), origin_word(str(item["origin"])),
			"" if placed or not built else " · no room found"])
		_rows.append(str(item["id"]))
	for id: String in editor.places(room):
		var anchor: Dictionary = editor.places(room)[id]
		contents.add_item("%s%s · place" % ["✍ " if bool(anchor.get("by_hand", false)) else "", editor.label_of(id)])
		_rows.append(id)
	var item: String = editor.selected_item()
	var row: int = _rows.find(item)
	if row >= 0:
		contents.select(row)
		contents.ensure_current_is_visible()
	show_item(room, item)
	add_hint.text = "Adds at the point you right-clicked: east %.2f, north %.2f." % [editor.add_target["at"][0], editor.add_target["at"][1]] \
		if str(editor.add_target.get("room", "")) == room else "Adds where the rules find room; drag it afterwards."
	hide_empty()
	_refreshing = false

## Shows, or hides, what to do about the file changed on disk under unsaved changes, opening the File
## section to it.
func show_disk_change(on: bool) -> void:
	disk_label.visible = on
	disk_row.visible = on
	if on and file_section != null and not file_section.visible:
		var toggle: Button = file_section.get_parent().get_child(file_section.get_index() - 1) as Button
		if toggle != null:
			toggle.button_pressed = true

## A label with nothing to say takes no line of its own.
func hide_empty() -> void:
	for label: Label in [room_state, space_label, stale_label, origin_label, warning]:
		label.visible = not label.text.is_empty()

## What the room has to do with local spaces, in a line or two: the space it is in, and each space
## entered from it, with how it is drawn and why it exists. Empty for a room of the world that no
## space is entered from. Read only here: spaces are changed in the Spaces section, or with the s
## commands on the command line. With the map and the overlay, a space entered by a
## way up or down names the model its stairwell shows, which follows the room's way
## (LocalSpaceRoot.stairwell_model_of()).
static func space_line(layout: MapLayout, room: String, map: MapCatalogue = null, visuals: MapOverlay = null) -> String:
	if layout == null:
		return ""
	var lines: PackedStringArray = []
	# The space that holds it: a miniature's rooms are drawn in the frame round it (MapLayout.realise()).
	var frame: StringName = layout.space_of(room)
	if frame != MapLayout.WORLD:
		var record: Dictionary = layout.space(frame)
		var why: String = "by hand" if record["origin"] == "hand" else "found by a rule"
		if not str(record["rule"]).is_empty():
			why += ", its rooms by the %s rule" % record["rule"]
		lines.append("In the local space %s (%s), %s: %s. Level %d of it." % [record["name"], frame, why,
			drawn_as(record), RectIndex.authored_cell(layout, room).z - int(record["front_level"])])
		# Every way into it, its Portals (MapLayout.portals_of(), docs/tasks/archive/space-model/DESIGN.md 2.6), the front first.
		var ways: Array = layout.portals_of(frame)
		if ways.size() > 1:
			lines.append("Its %d ways in: %s." % [ways.size(), "; ".join(ways.map(func(way: Dictionary) -> String: return entrance_words(layout, way)))])
	# A group draws its rooms nowhere else (R4): they are rooms of the frame round it.
	var group: StringName = layout.group_of(room)
	if group != MapLayout.WORLD:
		lines.append("In the group %s (%s): a room of %s, selected and moved with the group's %d rooms." % [layout.space(group).get("name", group), group,
			"the world" if frame == MapLayout.WORLD else "that space", SpaceNesting.members_of(layout, group).size()])
	for space: StringName in SpaceNesting.fronts_from(layout, room):
		var record: Dictionary = layout.space(space)
		var way: String = SpaceEntries.front_stair(record)
		lines.append("%s is entered from here, %s: %s." % [record["name"],
			"by the way %s" % way if not way.is_empty() else "to the %s" % RectIndex.side_name(SpaceEntries.front_side(record)),
			drawn_as(record, LocalSpaceRoot.stairwell_model_of(map, visuals, record) if map != null else "")])
	# The other ways in a space has from here, beside its front (MapLayout.portals_from()).
	for way: Dictionary in layout.portals_from(room):
		if not bool(way["front"]):
			lines.append("%s is entered from here too: %s." % [layout.space(way["space"]).get("name", way["space"]), entrance_words(layout, way)])
	return "\n".join(lines)

## One way into a space, a Portal (MapLayout.portals_of()), in words: where it leaves from, and how it is drawn.
static func entrance_words(layout: MapLayout, way: Dictionary) -> String:
	var how: String
	if bool(way["front"]):
		how = "the main entrance, %s" % str(layout.space(way["space"]).get("display", ""))
	elif str(way["look"]) == "model":
		how = "a %s model%s (%s)" % [str(way["icon"]) if not str(way["icon"]).is_empty() else "portal", ", inside the room" if bool(way["inside"]) else "", way["by"]]
	else:
		how = "a plain way (%s)" % way["by"]
	return "%s %s %s into %s: %s" % [layout.room_name(str(way["room"])), way["room"], way["dir"], way["to"], how]

## How a space is drawn from the frame it stands in, in words. `model` is the model at the stairwell
## of a space entered by a way up or down; its icon where it is not given.
static func drawn_as(record: Dictionary, model: String = "") -> String:
	var shown: String = model if not model.is_empty() else str(record.get("icon", ""))
	match str(record.get("display", "")):
		"miniature":
			var way: String = SpaceEntries.front_stair(record)
			if not way.is_empty():
				return "standing %s it at %.2f, shown here as the %s at its stairwell" % ["over" if way == "up" else "under",
					float(record["scale"]), shown]
			return "drawn as a miniature at %.2f" % float(record["scale"])
		"portal":
			if not SpaceEntries.front_stair(record).is_empty():
				return "drawn as the %s at its stairwell" % shown
			return "drawn as the model of a %s%s" % [record["icon"], ", inside the room it is entered from" if bool(record.get("inside", false)) else ""]
		"legendhome":
			return "a legend's home: nothing but a door in each side it is entered by"
	return "hidden, with no way in"

## Says which of the room's changes no longer name what they were made to. Such a change is not
## applied -- it would land on the wrong prop -- and waits here to be dropped or kept.
func show_stale(stale: Array[Dictionary]) -> void:
	stale_row.visible = not stale.is_empty()
	if stale.is_empty():
		stale_label.text = ""
		return
	var lines: PackedStringArray = []
	var changed_any: bool = false
	for edit: Dictionary in stale:
		var what: String = editor.label_of(str(edit["id"]))
		if edit["state"] == "changed":
			changed_any = true
			lines.append("%s: the rules now give this id to a different %s" % [edit["id"], what])
		else:
			lines.append("%s: nothing in the room has this id any more" % edit["id"])
	stale_label.text = "%d of this room's changes no longer match, and are not applied:\n%s" % [stale.size(), "\n".join(lines)]
	(stale_row.get_child(1) as Button).disabled = not changed_any

## Runs the whole file's check and says what it found, in the explorer's notice.
func check_file() -> void:
	var ctx: Contexts.EditorContext = editor.ctx
	if not editor.ready_to_edit():
		return
	var report: Dictionary = ctx.overlay().check_edits(ctx.catalogue())
	if int(report["missing"]) + int(report["changed"]) == 0:
		ctx.set_notice("Every change checked still matches what it was made to (%d rooms)." % int(report["checked"]))
	else:
		ctx.set_notice("%d changes in %d rooms no longer match: %d name something else now, %d name nothing. First: %s." % [
			int(report["missing"]) + int(report["changed"]), (report["rooms"] as Array).size(), int(report["changed"]),
			int(report["missing"]), ", ".join(PackedStringArray((report["rooms"] as Array).slice(0, 5)))])

func show_item(room: String, item: String) -> void:
	var is_place: bool = RoomLayout.is_place(item)
	var data: Dictionary = editor.places(room).get(item, {}) if is_place else editor.item_of(room, item)
	var holder: Node3D = editor.holder_for(room, item)
	for control: Control in [pin_button, release_button, remove_button, replace_button]:
		control.disabled = data.is_empty()
	placement_row.visible = not data.is_empty()
	show_way(item, data)
	if data.is_empty():
		item_label.text = "Nothing in the room selected"
		origin_label.text = "Click a prop, or one of the room's places, to select it."
		return
	var movable: bool = is_place or (holder != null and bool(holder.get_meta("movable", true)))
	item_label.text = sentence(editor.label_of(item)) + ("" if is_place else " · " + str(data["prop"]))
	if is_place:
		origin_label.text = "One of the room's places. " + ("Moved by hand." if bool(data.get("by_hand", false)) else "Where it has always been.")
		if data.has("way"):
			origin_label.text = "%s, %s: %s.\n%s" % [sentence(str(RoomWays.TITLES.get(str(data["way"]), data["way"]))),
				way_origin_word(str(data.get("way_origin", ""))), str(data.get("way_evidence", "")),
				"Moved by hand." if bool(data.get("by_hand", false)) else "Stands where its kind stands in this room."]
	else:
		var evidence: String = str(data.get("evidence", ""))
		origin_label.text = sentence(origin_word(str(data["origin"]))) + (": " + evidence if not evidence.is_empty() else ".") \
			+ ("\nPlaced by hand." if bool(data.get("by_hand", false)) else "\nPlaced by the rules." if movable else "\nStands where the room puts it.")
	var point := Vector3.ZERO
	var bearing: float = 0.0
	if is_place:
		point = RoomLayout.point(data)
		bearing = float(data.get("facing", 0.0))
	elif holder != null:
		point = holder.position
		bearing = Compass.bearing_of(holder.rotation.y)
	elif data.has("at"):
		point = RoomLayout.point(data)
		bearing = float(data.get("facing", 0.0))
	east.value = point.x
	north.value = -point.z
	facing.value = bearing
	scale_box.value = float(data.get("scale", 1.0))
	for box: SpinBox in [east, north, facing]:
		box.editable = movable
	scale_box.editable = not is_place
	pin_button.disabled = is_place or not movable or bool(data.get("by_hand", false))
	release_button.disabled = not bool(data.get("by_hand", false))
	remove_button.disabled = is_place
	replace_button.disabled = is_place

## The kinds a way can be set to, with the words' own first, and which of them it is now.
func show_way(item: String, data: Dictionary) -> void:
	way_row.visible = item.begins_with("exit:") and data.has("way")
	if not way_row.visible:
		return
	way_choice.clear()
	var said: String = str(data.get("way_said", data["way"]))
	way_choice.add_item("As the words say (%s)" % str(RoomWays.TITLES.get(said, said)))
	way_choice.set_item_metadata(0, "")
	for kind: String in RoomWays.KINDS:
		way_choice.add_item(sentence(str(RoomWays.TITLES.get(kind, kind))))
		way_choice.set_item_metadata(way_choice.item_count - 1, kind)
		if str(data.get("way_origin", "")) == "hand" and kind == str(data["way"]):
			way_choice.select(way_choice.item_count - 1)
	if str(data.get("way_origin", "")) != "hand":
		way_choice.select(0)

## Why a way is the kind it is, in the panel's words.
static func way_origin_word(origin: String) -> String:
	match origin:
		"words": return "from the room's words"
		"door": return "from its door"
		"flag": return "from its CLIMB flag"
		"terrain": return "by the terrain"
		"hand": return "set by hand"
	return origin

## Words begun as a sentence: only the first letter raised, where capitalize() raises every word's.
static func sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1) if not words.is_empty() else words

static func origin_word(origin: String) -> String:
	match origin:
		"words": return "from the room's words"
		"reading": return "from a reading"
		"hand": return "added by hand"
		"seeded": return "seeded at random"
		MapOverlay.LISTED: return "listed, origin not recorded"
	return origin
