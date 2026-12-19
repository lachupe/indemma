class_name SkillIntelWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal open_disc_requested(title: String, disc_text: String)
signal window_moved(offset: Vector2, custom: bool)

const TABS: PackedStringArray = ["track", "locate", "scout", "custom"]
const TAB_LABELS: Dictionary = {
	"track": "Track",
	"locate": "Locate",
	"scout": "Scout & Where",
	"custom": "Custom",
}
const BODY_HEIGHT: float = 170.0
const LOG_SHARE: float = 0.75

var title := HudStyle.label("Field Intel", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var reset_pos_button := Button.new()
var head_row: HBoxContainer = null
var tabs_row := HFlowContainer.new()
var body_holder := VBoxContainer.new()

var track_page := VBoxContainer.new()
var track_rows_box := VBoxContainer.new()
var track_empty := HudStyle.text("No tracks read here yet — click Track room", HudStyle.SMALL_SIZE, &"text_dim")
var track_room_button := Button.new()
var pursue_button := Button.new()

var locate_page := VBoxContainer.new()
var locate_rows_box := VBoxContainer.new()
var locate_empty := HudStyle.text("Run Locate life or Locate object to inspect targets", HudStyle.SMALL_SIZE, &"text_dim")
var locate_life_button := Button.new()
var open_disc_button := Button.new()
var copy_locate_button := Button.new()

var scout_page := VBoxContainer.new()
var scout_view := RichTextLabel.new()
var scout_up := Button.new()
var scout_down := Button.new()

var custom_page := VBoxContainer.new()
var custom_input := LineEdit.new()
var custom_clear_button := Button.new()
var custom_view := RichTextLabel.new()
var custom_up := Button.new()
var custom_down := Button.new()

var tab_buttons: Dictionary = {}
var state: SkillIntelState = null
var active_tab: String = "track"
var drag_offset: Vector2 = Vector2.ZERO
var has_custom_position: bool = false
var wanted: bool = false
var covered: bool = false
var _default_origin: Vector2 = Vector2.ZERO
var _last_bounds: Rect2 = Rect2()
var _dragging: bool = false
var _drag_pointer: Vector2 = Vector2.ZERO
var _drag_origin: Vector2 = Vector2.ZERO

func _init() -> void:
	name = "SkillIntelWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"list", true)
	HudStyle.on_theme(self, repaint)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(frame)

	HudStyle.window_button(reset_pos_button, "↺")
	reset_pos_button.tooltip_text = "Reset window position"
	reset_pos_button.custom_minimum_size.x = HudStyle.HIT
	reset_pos_button.visible = false
	reset_pos_button.pressed.connect(reset_position)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	head_row = HudStyle.window_head(title, close, [reset_pos_button], close_button)
	head_row.mouse_filter = Control.MOUSE_FILTER_STOP
	head_row.tooltip_text = "Drag to move · double-click to reset position"
	head_row.gui_input.connect(_on_head_input)
	frame.add_child(head_row)

	tabs_row.name = "SkillTabs"
	tabs_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tabs_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	frame.add_child(tabs_row)
	for tab: String in TABS:
		var btn := Button.new()
		HudStyle.window_button(btn, str(TAB_LABELS[tab]))
		btn.name = "Tab_" + tab.capitalize()
		btn.toggle_mode = true
		btn.pressed.connect(select_tab.bind(tab))
		tabs_row.add_child(btn)
		tab_buttons[tab] = btn

	body_holder.name = "TabBody"
	body_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.shrinkable(body_holder, BODY_HEIGHT)
	frame.add_child(body_holder)

	_build_track_page()
	_build_locate_page()
	_build_scout_page()
	_build_custom_page()

	repaint()
	select_tab("track")

func _build_track_page() -> void:
	track_page.name = "TrackPage"
	track_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	track_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(track_page)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(220.0, 96.0)
	track_page.add_child(scroll)

	track_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll.add_child(track_rows_box)

	track_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	track_rows_box.add_child(track_empty)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	track_page.add_child(actions)

	HudStyle.window_button(track_room_button, "Track room", &"primary")
	track_room_button.tooltip_text = "Inspect all tracks in this room"
	track_room_button.pressed.connect(func() -> void: command_requested.emit("track"))
	actions.add_child(track_room_button)

	HudStyle.window_button(pursue_button, "Pursue")
	pursue_button.disabled = true
	pursue_button.tooltip_text = "Pick a target track first to begin hunting"
	pursue_button.pressed.connect(func() -> void: command_requested.emit("pursue"))
	actions.add_child(pursue_button)

func _build_locate_page() -> void:
	locate_page.name = "LocatePage"
	locate_page.visible = false
	locate_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	locate_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(locate_page)

	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	locate_page.add_child(tools)

	HudStyle.window_button(locate_life_button, "Locate life", &"primary")
	locate_life_button.tooltip_text = "Cast locate life"
	locate_life_button.pressed.connect(func() -> void: command_requested.emit("cast 'locate life'"))
	tools.add_child(locate_life_button)

	HudStyle.window_button(open_disc_button, "Open disc in Reader")
	open_disc_button.disabled = true
	open_disc_button.tooltip_text = "Cast locate on an object to inspect its vision map"
	open_disc_button.pressed.connect(func() -> void:
		if state != null and not state.locate_disc.is_empty():
			open_disc_requested.emit("Locate Vision", state.locate_disc))
	tools.add_child(open_disc_button)

	HudStyle.window_button(copy_locate_button, "Copy all")
	copy_locate_button.disabled = true
	copy_locate_button.tooltip_text = "No locate results yet"
	copy_locate_button.pressed.connect(_copy_locate_all)
	tools.add_child(copy_locate_button)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(220.0, 96.0)
	locate_page.add_child(scroll)

	locate_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locate_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll.add_child(locate_rows_box)

	locate_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	locate_rows_box.add_child(locate_empty)

func _build_scout_page() -> void:
	scout_page.name = "ScoutPage"
	scout_page.visible = false
	scout_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scout_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(scout_page)

	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	scout_page.add_child(tools)

	for dir: String in SkillIntelState.DIRECTIONS:
		var btn := Button.new()
		HudStyle.window_button(btn, dir.left(1).to_upper())
		btn.tooltip_text = "Scout " + dir
		btn.custom_minimum_size.x = HudStyle.HIT
		btn.pressed.connect(_emit_cmd.bind("scout " + dir))
		tools.add_child(btn)

	for pair: Array in [["Where", "where", "Show nearby players in zone"], ["Who", "who", "List players online"]]:
		var btn := Button.new()
		HudStyle.window_button(btn, str(pair[0]))
		btn.tooltip_text = str(pair[2])
		var cmd: String = str(pair[1])
		btn.pressed.connect(_emit_cmd.bind(cmd))
		tools.add_child(btn)

	HudStyle.window_button(scout_up, "▲")
	scout_up.tooltip_text = "Scroll output up"
	scout_up.custom_minimum_size.x = HudStyle.HIT
	scout_up.pressed.connect(func() -> void: _scroll_view(scout_view, -1))
	tools.add_child(scout_up)

	HudStyle.window_button(scout_down, "▼")
	scout_down.tooltip_text = "Scroll output down"
	scout_down.custom_minimum_size.x = HudStyle.HIT
	scout_down.pressed.connect(func() -> void: _scroll_view(scout_view, 1))
	tools.add_child(scout_down)

	_setup_rich_view(scout_view, "ScoutOutput")
	scout_page.add_child(scout_view)

func _build_custom_page() -> void:
	custom_page.name = "CustomPage"
	custom_page.visible = false
	custom_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(custom_page)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	custom_page.add_child(tools)

	custom_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_input.placeholder_text = "Match text…"
	custom_input.text_changed.connect(func(pattern: String) -> void:
		if state != null:
			state.set_custom_pattern(pattern))
	tools.add_child(custom_input)

	HudStyle.window_button(custom_clear_button, "Clear")
	custom_clear_button.tooltip_text = "Clear captured custom lines"
	custom_clear_button.pressed.connect(func() -> void:
		if state != null:
			state.custom_feed.clear()
			_rebuild_custom())
	tools.add_child(custom_clear_button)

	HudStyle.window_button(custom_up, "▲")
	custom_up.tooltip_text = "Scroll matches up"
	custom_up.custom_minimum_size.x = HudStyle.HIT
	custom_up.pressed.connect(func() -> void: _scroll_view(custom_view, -1))
	tools.add_child(custom_up)

	HudStyle.window_button(custom_down, "▼")
	custom_down.tooltip_text = "Scroll matches down"
	custom_down.custom_minimum_size.x = HudStyle.HIT
	custom_down.pressed.connect(func() -> void: _scroll_view(custom_view, 1))
	tools.add_child(custom_down)

	_setup_rich_view(custom_view, "CustomOutput")
	custom_page.add_child(custom_view)

func _setup_rich_view(view: RichTextLabel, node_name: String) -> void:
	view.name = node_name
	view.bbcode_enabled = true
	view.selection_enabled = true
	view.scroll_active = true
	view.fit_content = false
	view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(220.0, 96.0)
	view.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	view.add_theme_font_override("normal_font", ShippedFonts.BOOK)

func bind(source: SkillIntelState) -> void:
	state = source
	if state == null:
		return
	state.track_room_updated.connect(func(_tracks: Array[Dictionary], _raw: PackedStringArray) -> void:
		_rebuild_tracks())
	state.hunting_changed.connect(func(_active: bool, _info: Dictionary) -> void:
		_sync_pursue())
	state.locate_updated.connect(func(_rows: Array[Dictionary], _disc: String) -> void:
		_rebuild_locate())
	state.scout_updated.connect(func(_dir: String, _lines: PackedStringArray, _src: String) -> void:
		_rebuild_scout())
	state.custom_line_added.connect(func(_entry: Dictionary) -> void:
		_rebuild_custom())
	state.cleared.connect(refresh_all)
	refresh_all()

func open(tab: String = "") -> void:
	if not tab.is_empty() and tab in TABS:
		show_tab(tab)
	wanted = true
	visible = not covered
	refresh_all()

func close() -> void:
	_dragging = false
	wanted = false
	visible = false
	closed.emit()

func select_tab(tab: String) -> void:
	if not tab in TABS:
		return
	if tab != active_tab and state != null and state.awaiting_reply():
		state.dismissed = true
	show_tab(tab)

func show_tab(tab: String) -> void:
	if not tab in TABS:
		return
	active_tab = tab
	for key: String in TABS:
		var btn: Button = tab_buttons.get(key)
		if btn != null:
			btn.set_pressed_no_signal(key == tab)
	track_page.visible = tab == "track"
	locate_page.visible = tab == "locate"
	scout_page.visible = tab == "scout"
	custom_page.visible = tab == "custom"

func refresh_all() -> void:
	_rebuild_tracks()
	_sync_pursue()
	_rebuild_locate()
	_rebuild_scout()
	_rebuild_custom()

static func default_rect(log_rect: Rect2, log_right: float, right_limit: float, floor_y: float, margin: float) -> Rect2:
	var left: float = log_right + margin
	var width: float = clampf(log_rect.size.x * LOG_SHARE, 0.0, maxf(right_limit - margin - left, 0.0))
	var bottom: float = minf(log_rect.end.y, floor_y)
	var height: float = minf(log_rect.size.y * LOG_SHARE, maxf(bottom - margin, 0.0))
	return Rect2(Vector2(left, bottom - height).round(), Vector2(width, height).round())

func set_covered(on: bool) -> void:
	if covered == on:
		return
	covered = on
	visible = wanted and not covered

func is_open() -> bool:
	return wanted

func apply_saved_offset(offset: Vector2, custom: bool) -> void:
	drag_offset = offset
	has_custom_position = custom
	reset_pos_button.visible = custom

func place_at_default(default_rect: Rect2, bounds: Rect2) -> void:
	_default_origin = default_rect.position
	_last_bounds = bounds
	WindowPlace.apply_class(self, default_rect.size)
	WindowPlace.fit_content(self, default_rect.size.y)
	size = default_rect.size
	if _dragging:
		return
	var target: Vector2 = default_rect.position + (drag_offset if has_custom_position else Vector2.ZERO)
	position = clamp_to_bounds(target, size, _bounds_rect())
	reset_pos_button.visible = has_custom_position

func reset_position() -> void:
	drag_offset = Vector2.ZERO
	has_custom_position = false
	reset_pos_button.visible = false
	position = clamp_to_bounds(_default_origin, size, _bounds_rect())
	window_moved.emit(Vector2.ZERO, false)

func _bounds_rect() -> Rect2:
	return _last_bounds if _last_bounds.has_area() else Rect2(Vector2.ZERO, get_viewport_rect().size)

static func clamp_to_bounds(at: Vector2, box_size: Vector2, bounds: Rect2) -> Vector2:
	var pad: float = 8.0
	var max_x: float = maxf(bounds.position.x + pad, bounds.end.x - box_size.x - pad)
	var max_y: float = maxf(bounds.position.y + pad, bounds.end.y - box_size.y - pad)
	return Vector2(clampf(at.x, bounds.position.x + pad, max_x), clampf(at.y, bounds.position.y + pad, max_y))

func _on_head_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and mb.double_click:
			reset_position()
			return
		if mb.pressed:
			_dragging = true
			_drag_pointer = mb.global_position
			_drag_origin = position
			if not has_custom_position:
				_default_origin = position
			DialogStack.raise(self)
		elif _dragging:
			_dragging = false
			window_moved.emit(drag_offset, has_custom_position)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		var next_pos: Vector2 = clamp_to_bounds(_drag_origin + (motion.global_position - _drag_pointer), size, _bounds_rect())
		position = next_pos
		drag_offset = next_pos - _default_origin
		has_custom_position = true
		reset_pos_button.visible = true

func _rebuild_tracks() -> void:
	for child: Node in track_rows_box.get_children():
		if child == track_empty:
			continue
		track_rows_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = state.room_tracks if state != null else []
	track_empty.visible = rows.is_empty()
	for row: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var summary_parts: PackedStringArray = []
		if bool(row.get("smell", false)):
			summary_parts.append("[smell]")
		summary_parts.append("%s → %s" % [str(row.get("target", "")), str(row.get("direction", ""))])
		var fresh: String = str(row.get("freshness", ""))
		if not fresh.is_empty():
			summary_parts.append("(%s)" % fresh)
		var lbl := HudStyle.text(" ".join(summary_parts), HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		line.add_child(lbl)
		var kw: String = str(row.get("keyword", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, "Track")
		btn.disabled = kw.is_empty()
		btn.tooltip_text = "No trackable keyword" if kw.is_empty() else "Track " + kw
		btn.pressed.connect(_track_keyword.bind(kw))
		line.add_child(btn)
		track_rows_box.add_child(line)

func _sync_pursue() -> void:
	var active: bool = state != null and bool(state.hunting.get("active", false))
	pursue_button.disabled = not active
	pursue_button.tooltip_text = "Follow active trail toward target" if active else "Pick a target track first to begin hunting"

func _rebuild_locate() -> void:
	for child: Node in locate_rows_box.get_children():
		if child == locate_empty:
			continue
		locate_rows_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = state.locate_rows if state != null else []
	var has_disc: bool = state != null and not state.locate_disc.is_empty()
	open_disc_button.disabled = not has_disc
	open_disc_button.tooltip_text = "Open captured locate disc in Reader" if has_disc else "Cast locate on an object to inspect its vision map"
	copy_locate_button.disabled = rows.is_empty() and not has_disc
	copy_locate_button.tooltip_text = "Copy all locate rows to clipboard" if not copy_locate_button.disabled else "No locate results yet"
	locate_empty.visible = rows.is_empty() and not has_disc
	for row: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var name_text: String = str(row.get("name", ""))
		var loc_text: String = str(row.get("location", ""))
		var kw: String = str(row.get("keyword", ""))
		var lbl := HudStyle.text("%s — %s" % [name_text, loc_text], HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		line.add_child(lbl)
		for spec: Array in [
			["Scry", "cast 'scry' " + kw, "Scry " + kw],
			["Watch", "watch " + kw, "Watch " + kw],
			["Path", "#path " + loc_text, "Highlight path hint for " + loc_text],
		]:
			var act := Button.new()
			HudStyle.window_button(act, str(spec[0]))
			act.tooltip_text = str(spec[2])
			var cmd: String = str(spec[1])
			act.pressed.connect(_emit_cmd.bind(cmd))
			line.add_child(act)
		var copy_row := Button.new()
		HudStyle.window_button(copy_row, "Copy")
		copy_row.tooltip_text = "Copy locate line"
		var raw_line: String = str(row.get("raw", ""))
		copy_row.pressed.connect(_copy_text.bind(raw_line))
		line.add_child(copy_row)
		locate_rows_box.add_child(line)

func _emit_cmd(cmd: String) -> void:
	command_requested.emit(cmd)

func _track_keyword(kw: String) -> void:
	command_requested.emit("track " + kw)
	close()

func _copy_text(words: String) -> void:
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(words)

func _rebuild_scout() -> void:
	if state == null or state.scout_lines.is_empty():
		scout_view.text = "Choose N / E / S / W / U / D or Where / Who"
		return
	var header: String = state.scout_source.capitalize()
	if not state.scout_direction.is_empty():
		header += " (%s)" % state.scout_direction
	scout_view.text = "[b]%s[/b]\n%s" % [header, AnsiText.escape("\n".join(state.scout_lines))]

func _rebuild_custom() -> void:
	if state == null:
		return
	if state.custom_feed.entries.is_empty():
		custom_view.text = "Enter a substring filter to collect matching incoming lines"
		return
	var lines := PackedStringArray()
	for item: Dictionary in state.custom_feed.entries:
		lines.append(str(item.get("bbcode", "")))
	custom_view.text = "\n".join(lines)
	custom_view.scroll_following = true

func _copy_locate_all() -> void:
	if state == null or not ConsolePanel.has_clipboard():
		return
	var lines := PackedStringArray()
	for row: Dictionary in state.locate_rows:
		lines.append(str(row.get("raw", "")))
	if not state.locate_disc.is_empty():
		lines.append(state.locate_disc)
	if not lines.is_empty():
		DisplayServer.clipboard_set("\n".join(lines))

static func _scroll_view(view: RichTextLabel, direction: int) -> void:
	var bar: VScrollBar = view.get_v_scroll_bar()
	if bar == null:
		return
	var step: float = maxf(bar.page * 0.75, 36.0) * float(direction)
	bar.value = clampf(bar.value + step, bar.min_value, maxf(bar.min_value, bar.max_value - bar.page))

func repaint() -> void:
	HudStyle.tint(title, &"title")
	HudStyle.tint(track_empty, &"text_dim")
	HudStyle.tint(locate_empty, &"text_dim")
	scout_view.add_theme_color_override("default_color", HudStyle.ink(scout_view, &"text"))
	custom_view.add_theme_color_override("default_color", HudStyle.ink(custom_view, &"text"))
