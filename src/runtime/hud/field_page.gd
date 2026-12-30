class_name FieldPage
extends Node

signal command_requested(command: String)
signal track_target_requested(keyword: String)
signal open_disc_requested(title: String, disc_text: String)
signal status_changed

const TABS: PackedStringArray = ["track", "locate", "scout", "custom"]
const LOCATE_HINT: String = "Cast Locate life with or without a name, Locate object with one"

var state: SkillIntelState = null
var track_state: TrackState = null
var active_tab: String = "track"

# Track controls & body
var track_filter := LineEdit.new()
var track_room_button := Button.new()
var pursue_button := Button.new()
var track_body := VBoxContainer.new()
var track_scroll: ScrollContainer = null
var track_rows_box := VBoxContainer.new()
var track_empty := HudStyle.text("No tracks read here yet — click Track room", HudStyle.SMALL_SIZE, &"text_dim")

# Locate controls & body
var locate_name := LineEdit.new()
var locate_life_button := Button.new()
var locate_object_button := Button.new()
var open_disc_button := Button.new()
var copy_locate_button := Button.new()
var locate_body := VBoxContainer.new()
var locate_scroll: ScrollContainer = null
var locate_rows_box := VBoxContainer.new()
var locate_empty := HudStyle.text(LOCATE_HINT, HudStyle.SMALL_SIZE, &"text_dim")

# Scout controls & body
var scout_buttons: Dictionary[String, Button] = {}
var scout_button_list: Array[Control] = []
var scout_body := VBoxContainer.new()
var scout_view := RichTextLabel.new()

# Custom controls & body
var custom_input := LineEdit.new()
var custom_clear_button := Button.new()
var custom_body := VBoxContainer.new()
var custom_view := RichTextLabel.new()

var _track_count: int = 0
var _locate_count: int = 0
var _blocked_reason: String = ""

func _init() -> void:
	name = "FieldPage"
	_build_track()
	_build_locate()
	_build_scout()
	_build_custom()
	repaint()

func _build_track() -> void:
	track_filter.name = "TrackFilter"
	track_filter.placeholder_text = "Filter tracks…"
	track_filter.clear_button_enabled = true
	track_filter.custom_minimum_size.y = 32.0
	track_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_filter.text_changed.connect(func(_value: String) -> void: rebuild_tracks())

	HudStyle.window_button(track_room_button, "Track room", &"primary")
	track_room_button.name = "TrackRoom"
	track_room_button.tooltip_text = "Inspect all tracks in this room"
	track_room_button.pressed.connect(func() -> void: command_requested.emit("track"))

	HudStyle.window_button(pursue_button, "Pursue")
	pursue_button.name = "Pursue"
	pursue_button.disabled = true
	pursue_button.tooltip_text = "Pick a target track first to begin hunting"
	pursue_button.pressed.connect(func() -> void: command_requested.emit("pursue"))

	track_body.name = "TrackBody"
	track_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	track_rows_box.name = "TrackRows"
	track_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	track_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	track_rows_box.add_child(track_empty)

	track_scroll = HudStyle.scroll_body(track_rows_box)
	track_scroll.custom_minimum_size = Vector2(220.0, 180.0)
	track_body.add_child(track_scroll)

func _build_locate() -> void:
	locate_name.name = "LocateName"
	locate_name.placeholder_text = "Player or object name…"
	locate_name.clear_button_enabled = true
	locate_name.custom_minimum_size.y = 32.0
	locate_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locate_name.text_changed.connect(func(_value: String) -> void: sync_locate())

	HudStyle.window_button(locate_life_button, "Locate life", &"primary")
	locate_life_button.name = "LocateLife"
	locate_life_button.tooltip_text = "Cast locate life, optionally with a name"
	locate_life_button.pressed.connect(_locate.bind(true))

	HudStyle.window_button(locate_object_button, "Locate object")
	locate_object_button.name = "LocateObject"
	locate_object_button.tooltip_text = "Cast locate on the named object"
	locate_object_button.disabled = true
	locate_object_button.pressed.connect(_locate.bind(false))

	HudStyle.window_button(open_disc_button, "Open the map")
	open_disc_button.name = "OpenDisc"
	open_disc_button.disabled = true
	open_disc_button.visible = false
	open_disc_button.tooltip_text = "Locate object gives a map"
	open_disc_button.pressed.connect(func() -> void:
		if state != null and not state.locate_disc.is_empty():
			open_disc_requested.emit("Locate Vision", state.locate_disc))

	HudStyle.window_button(copy_locate_button, "Copy all")
	copy_locate_button.name = "CopyLocate"
	copy_locate_button.disabled = true
	copy_locate_button.visible = false
	copy_locate_button.tooltip_text = "No locate results yet"
	copy_locate_button.pressed.connect(_copy_locate_all)

	locate_body.name = "LocateBody"
	locate_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locate_body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	locate_rows_box.name = "LocateRows"
	locate_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locate_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	locate_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	locate_rows_box.add_child(locate_empty)

	locate_scroll = HudStyle.scroll_body(locate_rows_box)
	locate_scroll.custom_minimum_size = Vector2(220.0, 180.0)
	locate_body.add_child(locate_scroll)

func _build_scout() -> void:
	for dir: String in SkillIntelState.DIRECTIONS:
		var btn := Button.new()
		HudStyle.window_button(btn, dir.capitalize())
		btn.name = "Scout_" + dir.capitalize()
		btn.tooltip_text = "Scout " + dir
		btn.pressed.connect(_emit_cmd.bind("scout " + dir))
		scout_buttons[dir] = btn
		scout_button_list.append(btn)

	scout_body.name = "ScoutBody"
	scout_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scout_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_setup_rich_view(scout_view, "ScoutOutput")
	scout_body.add_child(scout_view)

func _build_custom() -> void:
	custom_input.name = "CustomFilter"
	custom_input.placeholder_text = "Watch for text…"
	custom_input.clear_button_enabled = true
	custom_input.custom_minimum_size.y = 32.0
	custom_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_input.text_changed.connect(func(pattern: String) -> void:
		if state != null:
			state.set_custom_pattern(pattern)
		status_changed.emit())

	HudStyle.window_button(custom_clear_button, "Clear")
	custom_clear_button.name = "ClearCustom"
	custom_clear_button.tooltip_text = "Clear captured custom lines"
	custom_clear_button.pressed.connect(func() -> void:
		if state != null:
			state.custom_feed.clear()
			rebuild_custom())

	custom_body.name = "CustomBody"
	custom_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_setup_rich_view(custom_view, "CustomOutput")
	custom_body.add_child(custom_view)

func _setup_rich_view(view: RichTextLabel, node_name: String) -> void:
	view.name = node_name
	view.bbcode_enabled = true
	view.selection_enabled = true
	view.scroll_active = true
	view.fit_content = false
	view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(220.0, 180.0)
	view.add_theme_font_size_override("normal_font_size", HudStyle.WINDOW_BODY_SIZE)
	view.add_theme_font_override("normal_font", ShippedFonts.BOOK)

func mount(shell: WindowShell) -> void:
	match active_tab:
		"track":
			shell.set_controls(track_filter, [track_room_button, pursue_button] as Array[Control])
			shell.set_body_single(track_body)
		"locate":
			shell.set_controls(locate_name, [locate_life_button, locate_object_button, open_disc_button, copy_locate_button] as Array[Control])
			shell.set_body_single(locate_body)
		"scout":
			shell.set_controls(null, scout_button_list)
			shell.set_body_single(scout_body)
		_:
			shell.set_controls(custom_input, [custom_clear_button] as Array[Control])
			shell.set_body_single(custom_body)
	shell.set_footer_hint("")
	shell.set_footer_actions([])
	shell.set_status(status_text())

func set_tab(tab: String, shell: WindowShell = null) -> void:
	if tab not in TABS:
		return
	active_tab = tab
	if shell != null:
		mount(shell)
	status_changed.emit()

func set_blocked_reason(reason: String) -> void:
	_blocked_reason = reason
	status_changed.emit()

func rebuild_local() -> void:
	rebuild_tracks()
	sync_pursue()
	rebuild_locate()
	rebuild_scout()
	rebuild_custom()
	sync_asking()
	status_changed.emit()

func sync_asking() -> void:
	if state == null:
		return
	HudStyle.pending(track_room_button, state.asking("track"))
	for direction: String in scout_buttons:
		HudStyle.pending(scout_buttons[direction], state.asking("scout"))
	sync_locate()
	rebuild_scout()

func sync_locate() -> void:
	var asking: bool = state != null and state.asking("locate")
	HudStyle.pending(locate_life_button, asking)
	HudStyle.pending(locate_object_button, asking)
	if not asking:
		locate_object_button.disabled = locate_name.text.strip_edges().is_empty()
	locate_empty.text = PeoplePage.ASKING if asking else LOCATE_HINT

func sync_pursue() -> void:
	var active: bool = track_state.tracking if track_state != null and track_state.received_any \
		else (state != null and TypedRead.flag(state.hunting, "active"))
	pursue_button.disabled = not active
	pursue_button.tooltip_text = "Follow active trail toward target" if active else "Pick a target track first to begin hunting"

func rebuild_tracks() -> void:
	for child: Node in track_rows_box.get_children():
		if child == track_empty:
			continue
		track_rows_box.remove_child(child)
		child.queue_free()
	var filter_q: String = track_filter.text.strip_edges().to_lower()
	_track_count = 0
	if track_state != null and (track_state.received_any or (not track_state.current_room.is_empty() and track_state.room_tracks_room == track_state.current_room)):
		var here_tracks: Array[Dictionary] = track_state.room_tracks if track_state.room_tracks_room == track_state.current_room else ([] as Array[Dictionary])
		for row: Dictionary in here_tracks:
			var who: String = TypedRead.text(row, "who")
			var dir: String = TypedRead.text(row, "dir")
			var is_from: bool = TypedRead.flag(row, "from")
			var bloody: bool = TypedRead.flag(row, "bloody")
			var qual: String = TypedRead.text(row, "quality")
			var age: String = TypedRead.text(row, "age")
			var count: int = TypedRead.int_of(row, "count", 0)
			var parts: PackedStringArray = []
			if bloody:
				parts.append("[bloody]")
			if count > 0:
				parts.append("%d×" % count)
			parts.append(who + (" (enemy)" if TypedRead.flag(row, "enemy") else ""))
			if not qual.is_empty():
				parts.append(qual)
			if not dir.is_empty():
				parts.append(("← %s" if is_from else "→ %s") % dir)
			if not age.is_empty():
				parts.append("(%s)" % age)
			var summary: String = " ".join(parts)
			if not filter_q.is_empty() and not summary.to_lower().contains(filter_q):
				continue
			_track_count += 1
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
			var lbl := HudStyle.text(summary, HudStyle.SMALL_SIZE, &"danger" if bloody else &"title")
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			HudStyle.cut_with_dots(lbl)
			line.add_child(lbl)
			var kw: String = _track_keyword_for(who)
			var btn := Button.new()
			HudStyle.window_button(btn, "Track")
			btn.disabled = kw.is_empty()
			btn.tooltip_text = "No trackable keyword" if kw.is_empty() else "Track " + kw
			btn.pressed.connect(_on_track_keyword.bind(kw))
			line.add_child(btn)
			track_rows_box.add_child(line)
		track_empty.visible = _track_count == 0
		status_changed.emit()
		return

	var rows_list: Array[Dictionary] = state.room_tracks if state != null else ([] as Array[Dictionary])
	for row: Dictionary in rows_list:
		var summary_parts: PackedStringArray = []
		if TypedRead.flag(row, "smell"):
			summary_parts.append("[smell]")
		summary_parts.append("%s → %s" % [TypedRead.text(row, "target"), TypedRead.text(row, "direction")])
		var fresh: String = TypedRead.text(row, "freshness")
		if not fresh.is_empty():
			summary_parts.append("(%s)" % fresh)
		var summary: String = " ".join(summary_parts)
		if not filter_q.is_empty() and not summary.to_lower().contains(filter_q):
			continue
		_track_count += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var lbl := HudStyle.text(summary, HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudStyle.cut_with_dots(lbl)
		line.add_child(lbl)
		var kw: String = TypedRead.text(row, "keyword")
		var btn := Button.new()
		HudStyle.window_button(btn, "Track")
		btn.disabled = kw.is_empty()
		btn.tooltip_text = "No trackable keyword" if kw.is_empty() else "Track " + kw
		btn.pressed.connect(_on_track_keyword.bind(kw))
		line.add_child(btn)
		track_rows_box.add_child(line)
	track_empty.visible = _track_count == 0
	status_changed.emit()

func rebuild_locate() -> void:
	for child: Node in locate_rows_box.get_children():
		if child == locate_empty:
			continue
		locate_rows_box.remove_child(child)
		child.queue_free()
	var rows_list: Array[Dictionary] = state.locate_rows if state != null else ([] as Array[Dictionary])
	var has_disc: bool = state != null and not state.locate_disc.is_empty()
	_locate_count = rows_list.size()
	open_disc_button.disabled = not has_disc
	open_disc_button.visible = has_disc
	open_disc_button.tooltip_text = "Show the map the last Locate object gave" if has_disc else "Locate object gives a map"
	copy_locate_button.disabled = rows_list.is_empty() and not has_disc
	copy_locate_button.visible = not copy_locate_button.disabled
	copy_locate_button.tooltip_text = "Copy all locate rows to clipboard" if not copy_locate_button.disabled else "No locate results yet"
	locate_empty.visible = rows_list.is_empty() and not has_disc
	for row: Dictionary in rows_list:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var name_text: String = TypedRead.text(row, "name")
		var loc_text: String = TypedRead.text(row, "location")
		var kw: String = TypedRead.text(row, "keyword")
		var lbl := HudStyle.text("%s — %s" % [name_text, loc_text], HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudStyle.cut_with_dots(lbl)
		line.add_child(lbl)
		for spec: Array in [
			["Scry", "cast 'scry' " + kw, "Scry " + kw],
			["Watch", "watch " + kw, "Watch " + kw],
			["Path", "#path " + loc_text, "Highlight path hint for " + loc_text],
		]:
			var act := Button.new()
			HudStyle.window_button(act, str(spec[0]))
			act.tooltip_text = str(spec[2])
			act.pressed.connect(_emit_cmd.bind(str(spec[1])))
			line.add_child(act)
		var copy_row := Button.new()
		HudStyle.window_button(copy_row, "Copy")
		copy_row.tooltip_text = "Copy locate line"
		copy_row.pressed.connect(_copy_text.bind(TypedRead.text(row, "raw")))
		line.add_child(copy_row)
		locate_rows_box.add_child(line)
	status_changed.emit()

func rebuild_scout() -> void:
	if state != null and not state.scouting().is_empty():
		scout_view.text = "Scouting %s…" % state.scouting()
		return
	if state == null or state.scout_lines.is_empty():
		scout_view.text = "Choose a direction"
		return
	var header: String = "Scout"
	if not state.scout_direction.is_empty():
		header += " (%s)" % state.scout_direction
	scout_view.text = "[b]%s[/b]\n%s" % [header, AnsiText.escape("\n".join(state.scout_lines))]

func rebuild_custom() -> void:
	if state == null:
		custom_view.text = "Enter a substring filter to collect matching incoming lines"
		return
	if state.custom_feed.entries.is_empty():
		custom_view.text = "Enter a substring filter to collect matching incoming lines"
		return
	var lines := PackedStringArray()
	for item: Dictionary in state.custom_feed.entries:
		lines.append(TypedRead.text(item, "bbcode"))
	custom_view.text = "\n".join(lines)
	custom_view.scroll_following = true

func status_text() -> String:
	if not _blocked_reason.is_empty():
		return _blocked_reason
	match active_tab:
		"track":
			if state != null and state.asking("track"):
				return PeoplePage.ASKING
			return "1 track" if _track_count == 1 else "%d tracks" % _track_count
		"locate":
			if state != null and state.asking("locate"):
				return PeoplePage.ASKING
			if _locate_count > 0:
				return "1 match" if _locate_count == 1 else "%d matches" % _locate_count
			return "Map vision ready" if state != null and not state.locate_disc.is_empty() else ""
		"scout":
			if state != null and not state.scouting().is_empty():
				return "Scouting %s…" % state.scouting()
			return "Last scout: %s" % state.scout_direction if state != null and not state.scout_direction.is_empty() else ""
		_:
			var count: int = state.custom_feed.entries.size() if state != null else 0
			return "%d captured" % count if count > 0 else ""

func repaint() -> void:
	HudStyle.tint(track_empty, &"text_dim")
	HudStyle.tint(locate_empty, &"text_dim")
	scout_view.add_theme_color_override("default_color", HudStyle.ink(scout_view, &"text"))
	custom_view.add_theme_color_override("default_color", HudStyle.ink(custom_view, &"text"))

func _exit_tree() -> void:
	dispose()

func dispose() -> void:
	state = null
	track_state = null
	var owned: Array[Control] = [
		track_filter, track_room_button, pursue_button, track_body,
		locate_name, locate_life_button, locate_object_button, open_disc_button, copy_locate_button, locate_body,
		scout_body, custom_input, custom_clear_button, custom_body,
	]
	owned.append_array(scout_button_list)
	for node: Control in owned:
		if is_instance_valid(node) and node.get_parent() == null:
			node.queue_free()

static func _track_keyword_for(who: String) -> String:
	var cleaned: String = who.strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	if cleaned.is_empty():
		return ""
	var parts: PackedStringArray = cleaned.split(" ", false)
	return SubjectVerbs.track_target(parts[-1]) if not parts.is_empty() else ""

func _locate(life: bool) -> void:
	var target: String = locate_name.text.strip_edges()
	if not life and target.is_empty():
		return
	var cast: String = "cast 'locate life'" if life else "cast 'locate'"
	command_requested.emit(cast if target.is_empty() else cast + " " + target)

func _emit_cmd(cmd: String) -> void:
	command_requested.emit(cmd)

func _on_track_keyword(kw: String) -> void:
	track_target_requested.emit(kw)

func _copy_text(words: String) -> void:
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(words)

func _copy_locate_all() -> void:
	if state == null or not ConsolePanel.has_clipboard():
		return
	var lines := PackedStringArray()
	for row: Dictionary in state.locate_rows:
		lines.append(TypedRead.text(row, "raw"))
	if not state.locate_disc.is_empty():
		lines.append(state.locate_disc)
	if not lines.is_empty():
		DisplayServer.clipboard_set("\n".join(lines))
