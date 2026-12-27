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

var send_command: Callable
var run_command: Callable
var title := HudStyle.label("Communications", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var pin_button := Button.new()
var server_button := Button.new()
var server_menu := PopupMenu.new()
var chips_flow := HFlowContainer.new()
var emotes_toggle := Button.new()
var speaker_chip := Button.new()
var log_view := RichTextLabel.new()
var scroll_row := HBoxContainer.new()
var count_label := HudStyle.text("0 messages", HudStyle.TINY_SIZE, &"text_dim")
var up_button := Button.new()
var down_button := Button.new()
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
var _whole: bool = true
var _folding: Array[Control] = []
var _lines_focus: Control.FocusMode = Control.FOCUS_NONE

func _init() -> void:
	name = "CommsDrawer"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"compact", true)
	WindowPlace.set_corner(self)
	HudStyle.on_theme(self, repaint)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(frame)

	HudStyle.window_button(server_button, "⚙")
	server_button.tooltip_text = "Channel switches and ignore list"
	server_button.custom_minimum_size.x = HudStyle.HIT
	server_button.pressed.connect(_open_server_menu)

	pin_button.name = "Pin"
	HudStyle.window_button(pin_button, "Pin")
	pin_button.tooltip_text = "Keep this window on screen while you play, half transparent; Escape leaves it open"
	pin_button.toggle_mode = true
	pin_button.toggled.connect(set_pinned)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	frame.add_child(HudStyle.window_head(title, close, [server_button, pin_button], close_button))

	server_menu.name = "ServerMenu"
	server_menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	for index: int in range(SWITCH_ITEMS.size()):
		server_menu.add_item(str(SWITCH_ITEMS[index][0]), index)
	server_menu.id_pressed.connect(func(id: int) -> void:
		if id >= 0 and id < SWITCH_ITEMS.size():
			_send(str(SWITCH_ITEMS[id][1])))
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
	frame.add_child(log_view)

	scroll_row.name = "ScrollControls"
	scroll_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(scroll_row)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scroll_row.add_child(count_label)

	HudStyle.window_button(up_button, "▲")
	up_button.tooltip_text = "Scroll messages up"
	up_button.custom_minimum_size.x = HudStyle.HIT
	up_button.pressed.connect(func() -> void: scroll_step(-1))
	scroll_row.add_child(up_button)

	HudStyle.window_button(down_button, "▼")
	down_button.tooltip_text = "Scroll messages down"
	down_button.custom_minimum_size.x = HudStyle.HIT
	down_button.pressed.connect(func() -> void: scroll_step(1))
	scroll_row.add_child(down_button)

	HudStyle.window_button(latest_button, "↓ Latest")
	latest_button.tooltip_text = "Jump to newest message"
	latest_button.pressed.connect(jump_to_latest)
	scroll_row.add_child(latest_button)

	var reply_rule: Control = HudStyle.rule()
	frame.add_child(reply_rule)

	var reply_row := HBoxContainer.new()
	reply_row.name = "QuickReply"
	reply_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(reply_row)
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

	_folding = [server_button, chips_flow, scroll_row, reply_rule, reply_row]
	_lines_focus = log_view.focus_mode
	repaint()
	_sync_controls()

func _ready() -> void:
	set_process(pinned)

func bind(source: CommsFeed) -> void:
	feed = source
	if feed == null:
		return
	feed.message_added.connect(func(_entry: Dictionary) -> void:
		if not visible:
			_sync_controls()
			return
		if scroll_locked:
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
	opened_changed.emit(true)

func set_pinned(on: bool) -> void:
	pin_button.set_pressed_no_signal(on)
	if pinned == on:
		return
	pinned = on
	log_view.focus_mode = Control.FOCUS_NONE if on else _lines_focus
	reply_input.focus_mode = Control.FOCUS_CLICK if on else Control.FOCUS_ALL
	set_process(on)
	if not on:
		show_whole(true)
	pin_changed.emit(on)

func is_dialog() -> bool:
	return visible and not pinned

func _process(_delta: float) -> void:
	if visible:
		show_whole(_in_use())

func _in_use() -> bool:
	if reply_input.has_focus() or server_menu.visible:
		return true
	return Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and get_global_rect().grow(DockGrip.REACH).has_point(get_global_mouse_position())

func show_whole(on: bool) -> void:
	if _whole == on:
		return
	_whole = on
	var before: float = get_combined_minimum_size().y
	for part: Control in _folding:
		part.visible = on
	var freed: float = maxf(before - get_combined_minimum_size().y, 0.0)
	HudStyle.shrinkable(log_view, BODY_HEIGHT if on else BODY_HEIGHT + freed)
	self_modulate.a = 1.0 if on else HudFade.PINNED_ALPHA
	_outline_lines()

func _outline_lines() -> void:
	if _whole:
		log_view.remove_theme_color_override("font_outline_color")
		log_view.remove_theme_constant_override("outline_size")
	else:
		HudStyle.glance(log_view)

func close() -> void:
	if not visible:
		return
	visible = false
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

func scroll_step(direction: int) -> void:
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	if bar == null:
		return
	var max_top: float = maxf(bar.min_value, bar.max_value - bar.page)
	var step: float = maxf(bar.page * 0.7, 36.0) * float(direction)
	bar.value = clampf(bar.value + step, bar.min_value, max_top)
	scroll_locked = bar.value < max_top - 4.0
	if not scroll_locked:
		_new_below = 0
	_sync_controls()

func jump_to_latest() -> void:
	scroll_locked = false
	_new_below = 0
	rebuild()
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	if bar != null:
		bar.value = maxf(bar.min_value, bar.max_value - bar.page)
	_sync_controls()

func _send(command: String) -> bool:
	return send_command.is_valid() and bool(send_command.call(command))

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
	var rows: Array[Dictionary] = feed.messages_shown(include_emotes, speaker_filter) if feed != null else []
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
		var prefix: String = "[color=%s][code]%s[/code][/color]" % [dim_hex, stamp]
		if labelled:
			prefix += " [color=%s][%s][/color]" % [tell_hex if ch == "tell" else dim_hex, str(CommsFeed.CHANNEL_LABELS.get(ch, ch))]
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
				prefix += " " + link + ":"
		var line: String = "%s %s" % [prefix, body_bb]
		if bool(entry.get("enemy", false)):
			line = "[color=%s]%s[/color]" % [enemy_hex, line]
		formatted.append(line)
	log_view.text = EmoteMarks.pictured("\n".join(formatted), log_view.get_theme_font_size("normal_font_size") + 4)
	count_label.text = "1 message" if rows.size() == 1 else "%d messages" % rows.size()
	if not scroll_locked:
		log_view.scroll_following = true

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
