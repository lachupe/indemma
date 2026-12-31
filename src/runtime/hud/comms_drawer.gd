class_name CommsDrawer
extends PanelContainer

signal closed
signal opened_changed(open: bool)
signal channels_changed
signal pin_changed(on: bool)

const SWITCH_ITEMS: Array = [
	["Hear tales (listen tales)", "listen tales"],
	["Hear songs (listen songs)", "listen songs"],
	["Show ignored (ignore)", "ignore"],
]
const BODY_HEIGHT: float = 220.0
const LEAST_LINES: float = 80.0
const LOOK_WORDS: Dictionary[StringName, String] = {
	&"transparent": "Transparent", &"border": "Border", &"title": "Title", &"ornament": "Ornaments"}
const TIMES_WORDS: Dictionary[StringName, String] = {&"always": "Always", &"ctrl": "Ctrl held", &"never": "Never"}

var send_command: Callable
var send_query: Callable
var run_command: Callable
var title := HudStyle.label("Communications", HudStyle.WINDOW_SIZE, &"title")
var refresh_button := Button.new()
var close_button := Button.new()
var pin_button := Button.new()
var settings_button := Button.new()
var settings_bar := HFlowContainer.new()
var look_buttons: Dictionary[StringName, Button] = {}
var times_buttons: Dictionary[StringName, Button] = {}
var server_button := Button.new()
var server_menu := PopupMenu.new()
var chips_flow := HFlowContainer.new()
var filter_input := LineEdit.new()
var emotes_toggle := Button.new()
var speaker_chip := Button.new()
var log_view := RichTextLabel.new()
var scroll_row := HBoxContainer.new()
var count_label := HudStyle.text("0 messages", HudStyle.TINY_SIZE, &"text_dim")
var latest_button := Button.new()
var reply_prefix := HudStyle.text("say", HudStyle.TINY_SIZE, &"text_dim")
var reply_input := LineEdit.new()
var send_button := Button.new()

var chip_buttons: Dictionary = {}
var feed: CommsFeed = null
var include_emotes: bool = true
var speaker_filter: String = ""
var scroll_locked: bool = false
var _new_below: int = 0
var _recipient: String = ""
var _drafts: Dictionary[String, Dictionary] = {}
var _draft_at: String = "all:"
var pinned: bool = false
var look := CommsLook.new()
var frame := VBoxContainer.new()
var head: HBoxContainer
var foot := VBoxContainer.new()
var head_flap := PanelContainer.new()
var foot_flap := PanelContainer.new()
var _grounds: Array[StyleBoxFlat] = []
var _whole: bool = true
var _stamped: bool = true
var _lines_focus: Control.FocusMode = Control.FOCUS_NONE

func _init() -> void:
	name = "CommsDrawer"
	visible = false
	_grounds.append(HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN))
	WindowPlace.fit(self, &"compact", true)
	WindowPlace.set_corner(self)
	HudStyle.on_theme(self, repaint)

	frame.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(frame)

	refresh_button.name = "Refresh"
	HudStyle.window_button(refresh_button, "↻")
	refresh_button.custom_minimum_size = Vector2(HudStyle.WINDOW_HIT, HudStyle.WINDOW_HIT)
	refresh_button.tooltip_text = "Rebuild messages"
	refresh_button.pressed.connect(rebuild)

	pin_button.name = "Pin"
	HudStyle.window_button(pin_button, "Pin")
	pin_button.tooltip_text = "Keep on screen"
	pin_button.toggle_mode = true
	pin_button.toggled.connect(set_pinned)

	settings_button.name = "Settings"
	HudStyle.window_button(settings_button, "⚙")
	settings_button.tooltip_text = "Communications settings"
	settings_button.toggle_mode = true
	settings_button.custom_minimum_size.x = HudStyle.HIT
	settings_button.pressed.connect(func() -> void: _command("settings"))

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	head = HudStyle.window_head(title, close, [refresh_button, pin_button, settings_button] as Array[Control], close_button)
	frame.add_child(head)
	_build_settings_bar()

	server_menu.name = "ServerMenu"
	server_menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	for index: int in range(SWITCH_ITEMS.size()):
		server_menu.add_item(str(SWITCH_ITEMS[index][0]), index)
	server_menu.id_pressed.connect(func(id: int) -> void:
		if id >= 0 and id < SWITCH_ITEMS.size():
			var cmd: String = str(SWITCH_ITEMS[id][1])
			if cmd == "ignore" and send_query.is_valid():
				send_query.call(cmd)
			else:
				_send(cmd))
	add_child(server_menu)

	chips_flow.name = "ChannelChips"
	chips_flow.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	chips_flow.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	frame.add_child(chips_flow)
	for ch: String in ["all"] + Array(CommsFeed.SHOWN_CHANNELS):
		var btn := Button.new()
		HudStyle.window_button(btn, str(CommsFeed.CHANNEL_LABELS[ch]))
		btn.name = "Chan_" + ch.capitalize()
		btn.toggle_mode = true
		btn.pressed.connect(press_chip.bind(ch))
		chips_flow.add_child(btn)
		chip_buttons[ch] = btn

	HudStyle.window_button(emotes_toggle, "Emotes")
	emotes_toggle.toggle_mode = true
	emotes_toggle.button_pressed = true
	emotes_toggle.toggled.connect(func(on: bool) -> void:
		include_emotes = on
		rebuild())
	chips_flow.add_child(emotes_toggle)

	HudStyle.window_button(speaker_chip, "From: — ×", &"")
	HudStyle.tint(speaker_chip, &"warning")
	speaker_chip.visible = false
	speaker_chip.pressed.connect(func() -> void: set_speaker_filter(""))
	chips_flow.add_child(speaker_chip)

	filter_input.name = "FilterInput"
	filter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_input.custom_minimum_size.x = 120.0
	filter_input.clear_button_enabled = true
	filter_input.placeholder_text = "Filter messages…"
	filter_input.tooltip_text = "Filter shown messages locally"
	filter_input.text_changed.connect(func(_text: String) -> void: rebuild())
	chips_flow.add_child(filter_input)

	log_view.name = "Messages"
	log_view.bbcode_enabled = true
	log_view.selection_enabled = true
	log_view.scroll_active = true
	log_view.fit_content = false
	log_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_view.custom_minimum_size = Vector2(220.0, 120.0)
	HudStyle.shrinkable(log_view, BODY_HEIGHT)
	log_view.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	log_view.add_theme_font_size_override("bold_font_size", HudStyle.SMALL_SIZE)
	log_view.add_theme_font_size_override("mono_font_size", HudStyle.TINY_SIZE)
	log_view.add_theme_font_override("mono_font", ShippedFonts.BOOK)
	log_view.meta_clicked.connect(_on_meta_clicked)
	for touched: Control in [log_view, log_view.get_v_scroll_bar()]:
		touched.gui_input.connect(_on_lines_input)
	frame.add_child(log_view)

	scroll_row.name = "ScrollControls"
	scroll_row.add_to_group(HudStyle.FOOT_GROUP)
	scroll_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	foot.name = "Foot"
	foot.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(foot)
	foot.add_child(scroll_row)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scroll_row.add_child(count_label)

	var scroll_gap := Control.new()
	scroll_gap.name = "Gap"
	scroll_gap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_row.add_child(scroll_gap)

	HudStyle.window_button(latest_button, "↓ Latest")
	latest_button.tooltip_text = "Jump to newest message"
	latest_button.pressed.connect(jump_to_latest)
	scroll_row.add_child(latest_button)

	foot.add_child(HudStyle.rule())

	var reply_row := HBoxContainer.new()
	reply_row.name = "QuickReply"
	reply_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	foot.add_child(reply_row)
	reply_prefix.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reply_row.add_child(reply_prefix)

	reply_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reply_input.placeholder_text = "Reply…"
	reply_input.text_changed.connect(func(_text: String) -> void: _sync_reply())
	reply_input.text_submitted.connect(func(_text: String) -> void: send_reply())
	reply_row.add_child(reply_input)

	HudStyle.window_button(send_button, "Send", &"primary")
	send_button.tooltip_text = "Send message to selected channel"
	send_button.pressed.connect(send_reply)
	reply_row.add_child(send_button)

	_build_flap(head_flap, "HeadFlap")
	_build_flap(foot_flap, "FootFlap")
	for part: Control in [head, foot, settings_bar]:
		part.minimum_size_changed.connect(_share_room)
	item_rect_changed.connect(_stand_flaps)
	_lines_focus = log_view.focus_mode
	repaint()
	_sync_controls()
	wear(look)
	var inputs: HudInputs = HudInputs.on(self, &"hud.comms", _follow_player)
	inputs.fact(_in_use)
	inputs.fact(_times_wanted)

func _build_settings_bar() -> void:
	settings_bar.name = "SettingsBar"
	settings_bar.visible = false
	settings_bar.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	settings_bar.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	settings_bar.visibility_changed.connect(func() -> void:
		settings_button.set_pressed_no_signal(settings_bar.visible)
		_share_room())
	frame.add_child(settings_bar)
	settings_bar.add_child(HudStyle.text("Pinned", HudStyle.TINY_SIZE, &"text_dim"))
	for part: StringName in CommsLook.SWITCHES:
		look_buttons[part] = _setting(LOOK_WORDS[part], String(part))
	settings_bar.add_child(HudStyle.text("Times", HudStyle.TINY_SIZE, &"text_dim"))
	for when: StringName in CommsLook.TIMES:
		times_buttons[when] = _setting(TIMES_WORDS[when], "times " + String(when))
	HudStyle.window_button(server_button, "MUME channels…")
	server_button.tooltip_text = "Channel switches and ignore list"
	server_button.pressed.connect(_open_server_menu)
	settings_bar.add_child(server_button)

func _setting(words: String, command: String) -> Button:
	var button: Button = HudStyle.window_button(null, words)
	button.toggle_mode = true
	button.pressed.connect(func() -> void: _command(command))
	settings_bar.add_child(button)
	return button

func _command(args: String) -> void:
	if run_command.is_valid():
		run_command.call("#comms " + args)
	elif args == "settings":
		settings_bar.visible = not settings_bar.visible
	else:
		look.run(args.split(" "))
	_sync_look()

func _build_flap(flap: PanelContainer, words: String) -> void:
	flap.name = words
	flap.top_level = true
	flap.visible = false
	flap.mouse_filter = Control.MOUSE_FILTER_STOP
	var ground: StyleBoxFlat = HudStyle.panel(&"surface_window", HudStyle.WINDOW_MARGIN, true)
	flap.add_theme_stylebox_override("panel", ground)
	_grounds.append(ground)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	flap.add_child(column)
	flap.gui_input.connect(func(event: InputEvent) -> void: WindowFrame.moving(self, event))
	flap.minimum_size_changed.connect(_stand_flaps)
	add_child(flap)

func wear(worn: CommsLook) -> void:
	if look.changed.is_connected(_dress):
		look.changed.disconnect(_dress)
	look = worn
	look.changed.connect(_dress)
	_dress()

func _dress() -> void:
	_put(head, head_flap if pinned and not look.has(&"title") else null, 0)
	_put(foot, foot_flap if pinned else null, -1)
	var edge: int = 0 if pinned and not look.has(&"border") else 1
	for ground: StyleBoxFlat in _grounds:
		ground.set_border_width_all(edge)
	theme = _plain_theme() if pinned and not look.has(&"ornament") else null
	head.queue_redraw()
	_sync_look()
	_share_room()
	_show_ground()
	_stamp()

static func _plain_theme() -> Theme:
	var plain := Theme.new()
	plain.set_constant(UiTheme.ORNAMENT_CONSTANT, UiTheme.TOKEN_TYPE, UiTheme.ORNAMENT_OFF)
	return plain

func _put(part: Control, flap: PanelContainer, at: int) -> void:
	var holder: Node = flap.get_child(0) if flap != null else frame
	if part.get_parent() == holder:
		return
	part.get_parent().remove_child(part)
	holder.add_child(part)
	holder.move_child(part, at)

func _sync_look() -> void:
	settings_button.set_pressed_no_signal(settings_bar.visible)
	for part: StringName in look_buttons:
		look_buttons[part].set_pressed_no_signal(look.has(part))
	for when: StringName in times_buttons:
		times_buttons[when].set_pressed_no_signal(look.times == when)

func _share_room() -> void:
	var room: float = BODY_HEIGHT
	for part: Control in [head, foot]:
		if part.get_parent() != frame:
			room += part.get_combined_minimum_size().y + HudStyle.GAP_ROW
	if settings_bar.visible:
		room -= settings_bar.get_combined_minimum_size().y + HudStyle.GAP_ROW
	HudStyle.shrinkable(log_view, maxf(room, LEAST_LINES))
	WindowPlace.ask_again(self)

func bind(source: CommsFeed) -> void:
	feed = source
	if feed == null:
		return
	feed.message_added.connect(func(entry: Dictionary) -> void:
		if not visible:
			_sync_controls()
			return
		if scroll_locked:
			var rows: Array[Dictionary] = feed.messages_shown(include_emotes, speaker_filter)
			if not rows.is_empty() and is_same(rows.back(), entry):
				_new_below += 1
			_sync_controls()
		else:
			rebuild())
	feed.message_recoloured.connect(func(_entry: Dictionary) -> void:
		if visible and not scroll_locked:
			rebuild())
	feed.unread_changed.connect(func(_total: int, _by_channel: Dictionary) -> void:
		_sync_controls())
	feed.shown_changed.connect(func(_channels: PackedStringArray) -> void:
		_save_draft()
		_restore_draft()
		scroll_locked = false
		_new_below = 0
		rebuild()
		channels_changed.emit())
	feed.cleared.connect(func() -> void:
		speaker_filter = ""
		_drafts.clear()
		_recipient = ""
		reply_input.clear()
		scroll_locked = false
		_new_below = 0
		rebuild())
	_draft_at = _draft_key()
	rebuild()

func open() -> void:
	DialogStack.present(self)
	scroll_locked = false
	_new_below = 0
	if feed != null:
		feed.set_drawer_open(true)
	rebuild()
	_follow_player()
	opened_changed.emit(true)

func set_pinned(on: bool) -> void:
	pin_button.set_pressed_no_signal(on)
	if pinned == on:
		return
	pinned = on
	log_view.focus_mode = Control.FOCUS_NONE if on else _lines_focus
	reply_input.focus_mode = Control.FOCUS_CLICK if on else Control.FOCUS_ALL
	filter_input.focus_mode = Control.FOCUS_CLICK if on else Control.FOCUS_ALL
	_whole = _in_use()
	_dress()
	pin_changed.emit(on)

func is_dialog() -> bool:
	return visible and not pinned

func _follow_player() -> void:
	if not visible:
		return
	_stamp()
	show_whole(_in_use())

func _times_wanted() -> bool:
	return look.times_shown(KeyPresses.ctrl_held())

func _in_use() -> bool:
	if not pinned or not visible:
		return true
	if reply_input.has_focus() or filter_input.has_focus() or server_menu.visible or has_meta(WindowFrame.MOVING):
		return true
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false
	var at: Vector2 = get_global_mouse_position()
	for part: Control in [self, head_flap, foot_flap]:
		if part.visible and part.get_global_rect().grow(DockGrip.REACH).has_point(at):
			return true
	return false

func show_whole(on: bool) -> void:
	if _whole == on:
		return
	_whole = on
	_show_ground()

func _seen_through() -> bool:
	return pinned and not _whole and look.has(&"transparent")

func _show_ground() -> void:
	self_modulate.a = HudFade.PINNED_ALPHA if _seen_through() else 1.0
	_outline_lines()
	head_flap.visible = _whole and head.get_parent() != frame
	foot_flap.visible = _whole and foot.get_parent() != frame
	_stand_flaps()

func _stand_flaps() -> void:
	if not is_inside_tree():
		return
	var body: Rect2 = get_global_rect()
	var tall: float = get_viewport_rect().size.y
	var top: float = body.position.y
	var bottom: float = body.end.y
	for flap: PanelContainer in [foot_flap, head_flap]:
		if not flap.visible:
			continue
		var height: float = flap.get_combined_minimum_size().y
		flap.size = Vector2(body.size.x, height)
		var above: bool = top - height >= 0.0
		var below: bool = bottom + height <= tall
		if below and (flap == foot_flap or not above):
			flap.global_position = Vector2(body.position.x, bottom)
			bottom += height
		elif above:
			top -= height
			flap.global_position = Vector2(body.position.x, top)
		else:
			flap.global_position = Vector2(body.position.x, body.end.y - height if flap == foot_flap else body.position.y)

func _stamp() -> void:
	var on: bool = _times_wanted()
	if _stamped == on:
		return
	_stamped = on
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	var at_end: bool = bar.value >= bar.max_value - bar.page - 4.0
	var paragraph: int = top_paragraph()
	rebuild()
	if not at_end:
		log_view.scroll_to_paragraph(paragraph)

func top_paragraph() -> int:
	var at: float = log_view.get_v_scroll_bar().value
	for paragraph: int in range(log_view.get_paragraph_count() - 1, 0, -1):
		if log_view.get_paragraph_offset(paragraph) <= at:
			return paragraph
	return 0

func _outline_lines() -> void:
	if _seen_through():
		HudStyle.glance(log_view)
	else:
		log_view.remove_theme_color_override("font_outline_color")
		log_view.remove_theme_constant_override("outline_size")

func close() -> void:
	if not visible:
		return
	visible = false
	settings_bar.visible = false
	if feed != null:
		feed.set_drawer_open(false)
	opened_changed.emit(false)
	closed.emit()

func press_chip(channel: String) -> void:
	var args: String = channel
	if run_command.is_valid():
		run_command.call("#comms " + args)
	elif feed != null:
		feed.show_command(args)
	_sync_controls()

func reply_channel() -> String:
	return feed.reply_channel(speaker_filter) if feed != null else "all"

func set_speaker_filter(speaker: String) -> void:
	_save_draft()
	speaker_filter = speaker.strip_edges()
	_restore_draft()
	jump_to_latest()

func _draft_key() -> String:
	return reply_channel() + ":" + speaker_filter

func _save_draft() -> void:
	if not reply_input.text.is_empty():
		_drafts[_draft_at] = {"text": reply_input.text, "recipient": _recipient}

func _restore_draft() -> void:
	var key: String = _draft_key()
	_draft_at = key
	var draft: Dictionary = _drafts.get(key, {})
	_recipient = draft.get("recipient", "")
	reply_input.text = draft.get("text", "")
	reply_input.caret_column = reply_input.text.length()
	_drafts.erase(key)

func _on_lines_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null or motion.button_mask != 0:
		_read_place.call_deferred()

func _read_place() -> void:
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	var held: bool = bar.value < bar.max_value - bar.page - 4.0
	if held == scroll_locked:
		return
	scroll_locked = held
	if not held and _new_below > 0:
		_new_below = 0
		rebuild()
	else:
		_sync_controls()

func jump_to_latest() -> void:
	scroll_locked = false
	_new_below = 0
	rebuild()
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	if bar != null:
		bar.value = maxf(bar.min_value, bar.max_value - bar.page)
	_sync_controls()

func _exit_tree() -> void:
	send_command = Callable()
	send_query = Callable()
	run_command = Callable()
	feed = null

func _send(command: String) -> bool:
	return send_command.is_valid() and TypedRead.flag_of(send_command.call(command), false)

func send_reply() -> void:
	var text: String = reply_input.text.strip_edges()
	if text.is_empty():
		return
	var cmd: String = CommsFeed.reply_command(reply_channel(), _recipient, text)
	if cmd.is_empty() or not _send(cmd):
		return
	reply_input.clear()
	_sync_reply()

func rebuild() -> void:
	_sync_controls()
	var rows: Array[Dictionary] = []
	if feed != null:
		rows = feed.messages_shown(include_emotes, speaker_filter)
	var needle: String = filter_input.text.strip_edges().to_lower()
	if not needle.is_empty():
		var filtered: Array[Dictionary] = []
		for entry: Dictionary in rows:
			var plain_text: String = TypedRead.text(entry, "plain").to_lower()
			var spk_text: String = TypedRead.text(entry, "speaker").to_lower()
			if plain_text.contains(needle) or spk_text.contains(needle):
				filtered.append(entry)
		rows = filtered
	var labelled: bool = feed == null or feed.shown.size() != 1
	var formatted := PackedStringArray()
	var dim_hex: String = HudStyle.markup_colour(&"text_dim")
	var enemy_hex: String = HudStyle.markup_colour(&"danger")
	var tell_hex: String = HudStyle.markup_colour(&"accent")
	for entry: Dictionary in rows:
		var stamp: String = str(entry.get("hhmm", "00:00"))
		var ch: String = str(entry.get("channel", "room"))
		var spk: String = str(entry.get("speaker", ""))
		var body_bb: String = str(entry.get("bbcode", AnsiText.escape(str(entry.get("plain", "")))))
		var prefix: String = "[color=%s][code]%s[/code][/color] " % [dim_hex, stamp] if _stamped else ""
		if labelled:
			prefix += "[color=%s][%s][/color] " % [tell_hex if ch == "tell" else dim_hex, str(CommsFeed.CHANNEL_LABELS.get(ch, ch))]
		if not spk.is_empty():
			var name_text: String = AnsiText.escape(spk)
			var link: String = "[url=speaker:%s][b]%s[/b][/url]" % [name_text, name_text]
			var at: int = 0
			while body_bb.substr(at, 1) == "[" and body_bb.substr(at, 4) != "[lb]":
				at = body_bb.find("]", at) + 1
			var named: String = body_bb.substr(at, name_text.length())
			var rest: String = body_bb.substr(at + name_text.length())
			while rest.begins_with("[") and not rest.begins_with("[lb]"):
				rest = rest.substr(rest.find("]") + 1)
			if named.nocasecmp_to(name_text) == 0 and rest.begins_with(" "):
				body_bb = body_bb.left(at) + "[url=speaker:%s][b]%s[/b][/url]" % [name_text, named] + body_bb.substr(at + name_text.length())
			else:
				prefix += link + ": "
		var line: String = prefix + body_bb
		if bool(entry.get("enemy", false)):
			line = "[color=%s]%s[/color]" % [enemy_hex, line]
		elif ch == CommsFeed.SYSTEM:
			line = "[color=%s]%s[/color]" % [dim_hex, line]
		formatted.append(line)
	log_view.scroll_following = not scroll_locked
	log_view.text = EmoteMarks.pictured("\n".join(formatted), log_view.get_theme_font_size("normal_font_size") + 4)
	count_label.text = "1 message" if rows.size() == 1 else "%d messages" % rows.size()

func _sync_controls() -> void:
	var by_ch: Dictionary = feed.unread_by_channel if feed != null else {}
	for ch: String in chip_buttons:
		var btn: Button = chip_buttons[ch]
		var label_word: String = str(CommsFeed.CHANNEL_LABELS[ch])
		var count: int = int(feed.total_unread()) if (ch == "all" and feed != null) else int(by_ch.get(ch, 0))
		btn.text = "%s (%d)" % [label_word, count] if count > 0 else label_word
		var on: bool = feed == null or (feed.all_shown() if ch == "all" else feed.is_shown(ch))
		btn.set_pressed_no_signal(on)
	emotes_toggle.visible = feed == null or feed.is_shown("room")
	speaker_chip.visible = not speaker_filter.is_empty()
	if speaker_chip.visible:
		speaker_chip.text = "From: %s ×" % speaker_filter
	latest_button.text = "↓ Latest (%d)" % _new_below if _new_below > 0 else "↓ Latest"
	_sync_reply()

func _sync_reply() -> void:
	if reply_input.text.is_empty():
		_recipient = feed.reply_speaker(reply_channel(), speaker_filter) if feed != null else ""
	var prefix: String = CommsFeed.reply_prefix(reply_channel(), _recipient)
	reply_prefix.text = prefix if not prefix.is_empty() else "tell (no target)"
	send_button.disabled = prefix.is_empty()
	reply_input.editable = not send_button.disabled
	send_button.tooltip_text = "Choose a recipient first" if send_button.disabled else "Send via " + prefix

func _open_server_menu() -> void:
	if not is_inside_tree():
		return
	server_menu.reset_size()
	var top: Vector2 = server_button.get_global_rect().position
	var pos := Vector2i(int(top.x), int(top.y + server_button.size.y + 4.0))
	server_menu.popup(Rect2i(pos, Vector2i.ZERO))

func _on_meta_clicked(meta: Variant) -> void:
	var text: String = str(meta)
	if text.begins_with("speaker:"):
		set_speaker_filter(text.substr(8))

func repaint() -> void:
	HudStyle.tint(title, &"title")
	HudStyle.tint(count_label, &"text_dim")
	HudStyle.tint(reply_prefix, &"text_dim")
	log_view.add_theme_color_override("default_color", HudStyle.ink(log_view, &"text"))
	_outline_lines()
