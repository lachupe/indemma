class_name ConsolePanel
extends PanelContainer


signal command_submitted(text: String)
signal expand_toggled(expanded: bool)
signal summoned
signal notice_written
signal shown(text: String, go_ahead: bool)
signal line_shown(text: String)
signal settings_requested
signal settings_changed
signal link_clicked(kind: String, payload: String)

const VISIBLE_LINES: int = 3
const SCROLLBACK_LINES: int = 1000
const HISTORY_LINES: int = 500
const HISTORY_FILE: String = "user://command-history.json"
const FONT_SIZE: int = 12
const TEXT_SIZE: int = 11
const EMOTE_ICON: float = 20.0
const SPLIT_SHARE: float = 2.0 / 3.0
const CHANNELS: PackedStringArray = ["main", "comms", "combat", "group", "info", "log"]
const TITLES: Dictionary[String, String] = {"main": "Main", "comms": "Comms", "combat": "Combat", "group": "Group", "info": "Info", "log": "Log"}

class TabView:
	var label: RichTextLabel
	var written: bool = false
	var from: int = 0
	var to: int = 0
	var pending: String = ""
	var paragraphs: PackedInt32Array = []
	var total: int = 0
	var edited: bool = false
	var last_replaced: bool = false

	func _init(shown_in: RichTextLabel = null) -> void:
		if shown_in != null:
			label = shown_in
			return
		label = PassingText.new()
		HeldNodes.own(self)

var transcript: RichTextLabel = PassingText.new()
var input := LineEdit.new()
var status := Label.new()
var side_status := Label.new()
var side_note: String = ""
var _side_text: String = ""
var tabs := TabBar.new()
var input_row := HBoxContainer.new()
var flags_slot := HBoxContainer.new()
var prompt_light := Label.new()
var prompt_weather: WeatherState
var prompt_mark := Label.new()
var gear := GearButton.new()
var emote_button := Button.new()
var emotes := EmotePicker.new()
var posture := PostureButton.new()
var live: RichTextLabel = PassingText.new()
var divider := ColorRect.new()
var split: bool = false
var split_opened: int = 0
var _live_first: int = 0

var text_size: int = TEXT_SIZE
var log_alpha: float = HudFade.LOG_ALPHA
var reader_alpha: float = HudFade.READER_ALPHA
var scrollback_lines: int = SCROLLBACK_LINES
var always_times: bool = false
var gutter := TimeGutter.new()
var split_share: float = SPLIT_SHARE
var echo_in_log: bool = false
var show_boards: bool = false
var clock: Callable = func() -> float: return Time.get_unix_time_from_system()
var _pending_time: float = 0.0
const PLACEHOLDER: String = "Enter to type command"
var expand_button := Button.new()
var channel: String = "main"
var expanded: bool = false
var inputs: HudInputs
var history_path: String = ""
var completion_words: Callable
var argument_words: Callable
var dismiss_foreground: Callable = Callable()
var _completing: bool = false
var _completed_text: String = ""
var _completed_caret: int = 0
var _completion_start: int = 0
var _completion_tail: String = ""
var _completion_fits: PackedStringArray = []
var _completion_at: int = -1

var _ansi := AnsiText.new()
var _sorted_ansi := AnsiText.new()
var _store: Dictionary[String, ConsoleLines] = {"main": ConsoleLines.new()}
var _main: ConsoleLines = _store["main"]
func all_lines() -> PackedStringArray: return _main.lines
var _pending: String = ""
var _ended_at_ga: bool = false
var _unread: Dictionary[String, bool] = {}
var _views: Dictionary[String, TabView] = {}
var _history: Dictionary[String, PackedStringArray] = {}
var _recall_tab: String = ""
var _recall_at: int = 0
var _typed: String = ""
var _render_queued: bool = false
var _written_in: int = -1
var _history_dirty: bool = false
var _history_save_queued: bool = false
var search: ReverseSearch = ReverseSearch.attach(input, func() -> PackedStringArray: return history_of(history_tab()), "Search sent lines")

func _init() -> void:
	add_to_group(QuitExit.LEAVERS)
	HeldNodes.own(self)
	_main.set_hidden(AutoCommands.TAG)
	auto_filter.changed.connect(_apply_auto_filter)
	for tab: String in CHANNELS:
		_views[tab] = TabView.new(transcript) if tab == channel else TabView.new()
	for tab: String in CHANNELS:
		_views[tab].label.install_effect(HighlightPulse.new())
	live.install_effect(HighlightPulse.new())
	inputs = HudInputs.on(self, &"features.console_panel", sync_bars)
	hear_scroll(null, transcript)
	visibility_changed.connect(inputs.touch)

func _ready() -> void:
	var monospace: Font = HudStyle.monospace()
	ground_style()

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	status.text = "MMapper: disconnected"
	status.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	HudStyle.tint(status, &"text_dim")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.clip_text = true
	header.add_child(status)
	side_status.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	HudStyle.tint(side_status, &"text_dim")
	side_status.visible = false
	header.add_child(side_status)
	expand_button.flat = true
	expand_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	expand_button.pressed.connect(func() -> void: set_expanded(not expanded))
	HudStyle.keep_keys_away(expand_button)
	header.add_child(expand_button)
	update_expand_button()
	header.visible = false

	reading_bar.name = "ReadingBar"
	reading_bar.add_theme_constant_override("separation", 8)
	reading_bar.visible = false
	reading_title.name = "ReadingTitle"
	reading_title.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(reading_title, &"title")
	reading_bar.add_child(reading_title)
	reading_state.name = "ReadingState"
	reading_state.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	reading_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.tint(reading_state, &"text_dim")
	reading_bar.add_child(reading_state)
	return_live.name = "ReturnToLive"
	HudStyle.window_button(return_live, "Return to live", &"primary", func() -> void: return_to_live())
	reading_bar.add_child(return_live)
	column.add_child(reading_bar)

	var body := HBoxContainer.new()
	body.name = "LogBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 2)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	left_bar.name = "LeftScroll"
	left_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_bar.custom_minimum_size.x = LEFT_BAR_WIDTH
	HudStyle.keep_keys_away(left_bar)
	left_bar.value_changed.connect(on_left_bar)
	var track := StyleBoxEmpty.new()
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(HudStyle.ink(null, &"outline"), 0.7)
	grab.set_corner_radius_all(2)
	var grab_lit: StyleBoxFlat = grab.duplicate()
	grab_lit.bg_color = HudStyle.ink(null, &"accent")
	for pair: Array in [["scroll", track], ["scroll_focus", track], ["grabber", grab], ["grabber_highlight", grab_lit], ["grabber_pressed", grab_lit]]:
		left_bar.add_theme_stylebox_override(pair[0], pair[1])
	body.add_child(left_bar)
	body.add_child(gutter)
	gutter.clock_text = clock_text
	gutter.times = paragraph_times
	var stack := VBoxContainer.new()
	stack.name = "LogStack"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 2)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stack)
	var all_labels: Array[RichTextLabel] = []
	for tab: String in CHANNELS:
		all_labels.append(_views[tab].label)
	all_labels.append(live)
	for at: int in all_labels.size():
		var label: RichTextLabel = all_labels[at]
		label.name = "Transcript" + TITLES[CHANNELS[at]] if at < CHANNELS.size() else "TranscriptLive"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hide_own_bar(label)
		label.bbcode_enabled = true
		label.scroll_active = true
		label.scroll_following = true
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.selection_enabled = true
		label.meta_underlined = false
		label.focus_mode = Control.FOCUS_NONE
		label.add_theme_font_override("normal_font", monospace)
		label.add_theme_font_override("bold_font", HudStyle.monospace(true))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		HudStyle.shadowed(label)
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label.visible = label == transcript
		label.gui_input.connect(on_label_input.bind(label))
		label.meta_clicked.connect(_on_meta_clicked)
		if label == live:
			divider.name = "SplitDivider"
			divider.color = Color(HudStyle.ink(null, &"outline"), 0.55)
			divider.custom_minimum_size.y = 1.0
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			divider.visible = false
			stack.add_child(divider)
		stack.add_child(label)
		gutter.watch(label)
	apply_text_size()

	input.placeholder_text = PLACEHOLDER
	input.add_theme_font_override("font", monospace)
	input.add_theme_font_size_override("font_size", FONT_SIZE)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_style()
	input.keep_editing_on_text_submit = true
	input.text_submitted.connect(submit)
	input.gui_input.connect(edit_shortcut)
	input_row.name = "CommandRow"
	input_row.add_theme_constant_override("separation", 4)
	prompt_mark.text = ">"
	prompt_mark.add_theme_font_override("font", monospace)
	prompt_mark.add_theme_font_size_override("font_size", FONT_SIZE)
	HudStyle.tint(prompt_mark, &"text_dim")
	prompt_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_light.name = "RoomLight"
	prompt_light.add_theme_font_override("font", monospace)
	prompt_light.add_theme_font_size_override("font_size", FONT_SIZE)
	prompt_light.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_light.hide()
	HudStyle.tint(prompt_light, &"title")
	gear.name = "SettingsGear"
	gear.tooltip_text = "Log & Transcript settings"
	HudStyle.keep_keys_away(gear)
	gear.pressed.connect(func() -> void: settings_requested.emit())
	input_row.add_child(prompt_light)
	input_row.add_child(flags_slot)
	input_row.add_child(prompt_mark)
	input_row.add_child(input)
	emote_button.name = "EmoteButton"
	emote_button.tooltip_text = "Emotes and smileys"
	HudStyle.art_button(emote_button, SocialBillboard.load_art(EmoteMarks.art_of("smile")), EMOTE_ICON)
	emote_button.pressed.connect(toggle_emotes)
	input_row.add_child(emote_button)
	HudStyle.art_button(posture, SocialBillboard.load_art(EmoteMarks.art_of("snore")), EMOTE_ICON)
	posture.opening.connect(func() -> void: input.deselect_on_focus_loss_enabled = false)
	posture.closed.connect(_back_to_input)
	input_row.add_child(posture)
	add_child(emotes)
	emotes.picked.connect(insert_pick)
	emotes.closed.connect(_back_to_input)
	input_row.add_child(gear)
	column.add_child(input_row)

	for name_of: String in CHANNELS:
		tabs.add_tab(TITLES[name_of])
		if name_of != "main":
			_store[name_of] = ConsoleLines.new()
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.clip_tabs = false
	HudStyle.keep_keys_away(tabs)
	tabs.tab_changed.connect(func(index: int) -> void: show_channel(CHANNELS[index]))
	tabs.visible = false
	column.add_child(tabs)

func ground_style() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	if expanded:
		add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, false, reader_alpha))
	else:
		add_theme_stylebox_override("panel", HudStyle.margins(8.0))

func input_style() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(HudStyle.ink(input, &"surface_dense"), 0.62)
	box.border_color = Color(HudStyle.ink(input, &"outline"), 0.6)
	HudStyle.on_theme(input, func() -> void:
		var ground := Color(HudStyle.ink(input, &"surface_dense"), 0.62)
		var edge := Color(HudStyle.ink(input, &"outline"), 0.6)
		if box.bg_color != ground:
			box.bg_color = ground
		if box.border_color != edge:
			box.border_color = edge)
	box.border_width_top = 1
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	for which: String in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(which, box)

func set_prompt_flags(flags: Control) -> void:
	if flags.get_parent() != null:
		flags.get_parent().remove_child(flags)
	for old: Node in flags_slot.get_children():
		flags_slot.remove_child(old)
	flags_slot.add_child(flags)

func bind_prompt_light(weather: WeatherState) -> void:
	if prompt_weather != null:
		prompt_weather.changed.disconnect(refresh_prompt_light)
	prompt_weather = weather
	if prompt_weather != null:
		prompt_weather.changed.connect(refresh_prompt_light)
	refresh_prompt_light()

func refresh_prompt_light() -> void:
	prompt_light.text = prompt_weather.light_symbol() if prompt_weather != null else ""
	prompt_light.visible = not prompt_light.text.is_empty()

func line_height() -> int:
	var font: Font = transcript.get_theme_font("normal_font")
	var size: int = transcript.get_theme_font_size("normal_font_size")
	return int(font.get_height(size)) + 2

func submit(text: String) -> void:
	var secret: bool = input.secret
	if secret:
		input.text = ""
	else:
		input.clear()
	command_submitted.emit(text)
	remember(text, secret)

func has_unsent_text() -> bool:
	return not input.text.strip_edges().is_empty()

func is_typing() -> bool:
	return input.is_editing()

func focus_input() -> void:
	summoned.emit()
	input.edit()

func toggle_emotes() -> void:
	if emotes.visible:
		emotes.close()
		return
	emotes.recent_path = "" if history_path.is_empty() else history_path.get_base_dir().path_join("emote-recents.json")
	input.deselect_on_focus_loss_enabled = false
	emotes.open(input_row.get_global_rect())

func insert_pick(value: String, emote: bool) -> void:
	var text: String = input.text
	var start: int = input.caret_column
	var end: int = start
	if input.has_selection():
		start = input.get_selection_from_column()
		end = input.get_selection_to_column()
	var head: String = text.left(start)
	var tail: String = text.substr(end)
	var word: String = value
	if emote and not (head + tail).strip_edges().is_empty():
		word = "*%s*" % value
	if not head.is_empty() and not head[-1] in [" ", "'", "\""]:
		word = " " + word
	input.deselect()
	input.text = head + word + tail
	_back_to_input()
	input.caret_column = start + word.length()

func _back_to_input() -> void:
	var at: int = input.caret_column
	if input.is_inside_tree():
		input.grab_focus()
		input.edit()
		input.caret_column = at
	input.deselect_on_focus_loss_enabled = true

func propose(text: String) -> void:
	search.cancel()
	input.text = text
	focus_input()
	input.caret_column = text.length()

func edit_shortcut(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or not input.is_editing():
		return
	var key: InputEventKey = event
	if not key.alt_pressed and not key.meta_pressed and not key.shift_pressed and not key.ctrl_pressed \
			and key.keycode == KEY_LEFT and release_recalled():
		input.accept_event()

func edit_command(action: String) -> void:
	match action:
		"page-up": scroll_by(-page_lines())
		"page-down": scroll_by(page_lines())
		"copy":
			if input.is_editing() and input.has_selection():
				input.menu_option(LineEdit.MENU_COPY)
			else:
				copy_selection()
		"paste":
			if input.is_editing():
				if has_clipboard():
					input.menu_option(LineEdit.MENU_PASTE)
			else:
				paste_anywhere()
		_:
			if not input.is_editing():
				return
			match action:
				"earlier":
					if not search.step(1) and (recalling() or not search.start_matching()):
						recall(-1)
				"later":
					if not search.step(-1):
						recall(1)
				"clear": input.clear()
				"word": delete_word_before_caret()
				"backspace": backspace()
			search.refresh()

func backspace() -> void:
	if input.has_selection():
		input.delete_text(input.get_selection_from_column(), input.get_selection_to_column())
	elif input.caret_column > 0:
		input.delete_text(input.caret_column - 1, input.caret_column)

func delete_word_before_caret() -> void:
	input.deselect()
	var end: int = input.caret_column
	var start: int = end
	while start > 0 and input.text[start - 1] in [" ", "\t"]:
		start -= 1
	while start > 0 and not input.text[start - 1] in [" ", "\t"]:
		start -= 1
	if start < end:
		input.delete_text(start, end)

func complete() -> bool:
	var text: String = input.text
	var caret: int = input.caret_column
	if not (_completing and text == _completed_text and caret == _completed_caret):
		var start: int = caret
		while start > 0 and not text[start - 1] in [" ", "\t"]:
			start -= 1
		var prefix: String = text.substr(start, caret - start)
		var arguments: PackedStringArray = argument_words.call(text.substr(0, start)) if argument_words.is_valid() and not input.secret else PackedStringArray()
		if input.secret or (prefix.is_empty() and arguments.is_empty()):
			_completing = false
			return false
		_completion_start = start
		_completion_tail = text.substr(caret)
		_completion_fits = beginning_with(prefix, arguments) if not arguments.is_empty() else fitting(prefix)
		_completion_fits.append(prefix)
		_completion_at = -1
		if _completion_fits.size() == 1:
			_completing = false
			return false
	_completion_at = (_completion_at + 1) % _completion_fits.size()
	var word: String = _completion_fits[_completion_at]
	input.text = text.substr(0, _completion_start) + word + _completion_tail
	input.caret_column = _completion_start + word.length()
	_completing = true
	_completed_text = input.text
	_completed_caret = input.caret_column
	return true

func beginning_with(prefix: String, words: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for word: String in words:
		if word.length() > prefix.length() and word.begins_with(prefix.to_lower()):
			found.append(word)
	return found

func fitting(prefix: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var wanted: String = prefix.to_lower()
	var words: PackedStringArray = completion_words.call() if completion_words.is_valid() else PackedStringArray()
	var lines: PackedStringArray = history_of(history_tab())
	for at: int in range(lines.size() - 1, -1, -1):
		words.append_array(lines[at].split(" ", false))
	for word: String in words:
		if word.length() > prefix.length() and word.to_lower().begins_with(wanted) and word not in found:
			found.append(word)
	return found

func remember(text: String, secret: bool = input.secret) -> void:
	_recall_tab = ""
	if text.strip_edges().is_empty() or secret:
		return
	var lines: PackedStringArray = history_of(history_tab())
	if not lines.is_empty() and lines[-1] == text:
		return
	lines.append(text)
	_history[history_tab()] = lines.slice(maxi(0, lines.size() - HISTORY_LINES))
	queue_save_history()

func recall(step: int) -> void:
	if input.secret:
		return
	var lines: PackedStringArray = history_of(history_tab())
	if not recalling():
		_recall_tab = history_tab()
		_recall_at = lines.size()
		_typed = input.text
	var at: int = clampi(_recall_at + step, 0, lines.size())
	if at == _recall_at:
		return
	_recall_at = at
	var text: String = lines[at] if at < lines.size() else _typed
	input.text = text
	input.caret_column = text.length()
	if at < lines.size():
		input.select_all()

func recalling() -> bool:
	var lines: PackedStringArray = history_of(history_tab())
	return _recall_tab == history_tab() and _recall_at < lines.size() and input.text == lines[_recall_at]

func release_recalled() -> bool:
	if not recalling() or not line_selected():
		return false
	input.deselect()
	input.caret_column = input.text.length()
	return true

func line_selected() -> bool:
	return input.has_selection() and input.get_selection_from_column() == 0 \
		and input.get_selection_to_column() == input.text.length()

func history_of(tab: String) -> PackedStringArray:
	return _history.get(tab, PackedStringArray())

func load_history(path: String) -> void:
	history_path = path
	_history.clear()
	_recall_tab = ""
	_history_dirty = false
	_history_save_queued = false
	if path.is_empty() or not IoQueue.has_file(path):
		return
	var data: Variant = IoQueue.read_json(path)
	var kept: Variant = (data as Dictionary).get("tabs") if data is Dictionary else null
	if not kept is Dictionary:
		return
	for tab: String in CHANNELS:
		var saved: Variant = (kept as Dictionary).get(tab)
		if not saved is Array:
			continue
		var lines := PackedStringArray()
		for line: Variant in saved:
			if line is String and not str(line).strip_edges().is_empty():
				lines.append(line)
		_history[tab] = lines.slice(maxi(0, lines.size() - HISTORY_LINES))

func queue_save_history() -> void:
	if history_path.is_empty():
		return
	_history_dirty = true
	if _history_save_queued:
		return
	_history_save_queued = true
	call_deferred(&"_flush_history")

func _flush_history() -> void:
	_history_save_queued = false
	if _history_dirty:
		save_history()

func save_history() -> void:
	_history_dirty = false
	_history_save_queued = false
	if history_path.is_empty():
		return
	var kept: Dictionary = {}
	for tab: String in _history:
		kept[tab] = Array(_history[tab])
	IoQueue.replace(history_path, JsonFile.text({"schema": 1, "tabs": kept}, JsonFile.Style.TAB))

func leave_at_quit() -> void:
	_exit_tree()

func _exit_tree() -> void:
	if _history_dirty:
		save_history()

func write(text: String, go_ahead: bool = false, kind: String = "mud") -> void:
	shown.emit(text, go_ahead)
	var body: String = text.replace("\r", "")
	if _ended_at_ga and not body.is_empty():
		_ended_at_ga = false
		if body.begins_with("\n"):
			body = body.substr(1)
	var parts: PackedStringArray = body.split("\n", true)
	for index: int in parts.size():
		if _pending.is_empty():
			_pending_time = now()
		var part: String = parts[index]
		if part.contains(char(8)):
			var segments: PackedStringArray = part.split(char(8), true)
			for segment_index: int in segments.size():
				if segment_index > 0:
					_pending = AnsiText.erase_bbcode_char(_pending)
				if not segments[segment_index].is_empty():
					_pending += _ansi.to_bbcode(segments[segment_index])
		else:
			_pending += _ansi.to_bbcode(part)
		if index < parts.size() - 1:
			commit_line(kind)
	if go_ahead and not _pending.is_empty() and not body.ends_with(char(8)):
		commit_line(kind)
		_ended_at_ga = true
	_main.trim(scrollback_lines)
	if channel == "main":
		queue_render()

func write_notice(text: String, color: String = "") -> void:
	line_shown.emit(text)
	_ended_at_ga = false
	if not _pending.is_empty():
		commit_line()
	var line: String = "[color=%s]%s[/color]" % [color if not color.is_empty() else HudStyle.markup_colour(&"text_dim"), AnsiText.escape(text)]
	_main.add(line, now(), "notice")
	_main.trim(scrollback_lines)
	append_to("info", line, -1.0, "notice")
	if channel == "main":
		queue_render()
	notice_written.emit()

func write_viewed(title: String, text: String) -> void:
	if show_boards:
		line_shown.emit("── %s ──\n%s" % [title, text.strip_edges(false, true)])
		_ended_at_ga = false
		if not _pending.is_empty():
			commit_line()
		var time: float = now()
		_main.add("── %s ──" % AnsiText.escape(title), time, "viewed")
		var colours := AnsiText.new()
		var body: String = text.replace("\r", "")
		while body.ends_with("\n"):
			body = body.left(-1)
		for line: String in body.split("\n", true):
			_main.add(linkify_bbcode(colours.to_bbcode(line)), time, "viewed")
		_main.trim(scrollback_lines)
		if channel == "main":
			queue_render()
	var note: String = VIEWED_PREFIX + title + VIEWED_SUFFIX
	write_log_note(note, "", {"plain": note, "text": note, "local": true, "route": "log", "source": "viewer", "tags": ["client"]})

func write_reply(text: String, color: String = "", bold: bool = false) -> void:
	write_notice(text, color)
	write_log_note(text, color, {"plain": text, "text": text, "local": true, "route": "log", "source": "client command",
		"tags": ["client"]}, bold)

func dim_line(text: String, color: String = "") -> String:
	return "[color=%s]%s[/color]" % [color if not color.is_empty() else HudStyle.markup_colour(&"text_dim"), AnsiText.escape(text)]

func echo(text: String, color: String = "") -> void:
	line_shown.emit(text)
	_ended_at_ga = false
	if not _pending.is_empty():
		commit_line()
	var line: String = dim_line(text, color)
	_main.add(line, now(), "echo")
	_main.trim(scrollback_lines)
	if channel == "main":
		queue_render()
	write_echo_log(line, text)

func write_echo_log(line: String, text: String) -> void:
	write_log(line, {"plain": text, "text": text, "local": true, "route": "log", "source": "echo", "tags": [ECHO_TAG]})

func echo_auto(text: String) -> void:
	line_shown.emit(text)
	add_auto(text)

func add_auto(text: String, color: String = "") -> void:
	if auto_filter.transcript_shown():
		_ended_at_ga = false
		if not _pending.is_empty():
			commit_line()
	_main.add(dim_line(text, color), now(), AutoCommands.TAG)
	_main.trim(scrollback_lines)
	if auto_filter.transcript_shown() and channel == "main":
		queue_render()

func write_auto_answer(command: String, reply: Dictionary, named: bool, heard: CharVitals = null) -> void:
	var level: Dictionary = heard.level_reply if heard != null else {}
	for line: String in AutoFilter.answer_lines(command, reply, named, level):
		add_auto(line)

func set_source(feed: Object, signal_name: StringName = &"line_added", tab: String = "main") -> void:
	if feed == null or not feed.has_signal(signal_name):
		return
	feed.connect(signal_name, func(text: Variant, color: Variant = "") -> void:
		if text is Dictionary:
			add_log_entry(tab, text as Dictionary)
		else:
			write_to(tab, str(text), str(color) if color is String else ""))


signal log_menu(entry: Dictionary, at: Vector2)

var log_wanted: bool = false
var log_entries: Array[Dictionary] = []

func history_tab() -> String:
	return "main" if channel == "log" else channel

func use_log(on: bool) -> void:
	log_wanted = on
	show_wanted()

func show_wanted() -> void:
	if channel != "main" and channel != "log":
		return
	var wanted: String = "log" if log_wanted and not expanded else "main"
	if channel != wanted:
		show_channel(wanted)

func add_log_entry(tab: String, entry: Dictionary) -> void:
	if not _store.has(tab):
		return
	var text: String = str(entry.get("text", entry.get("plain", "")))
	var style: Dictionary = entry.get("highlight", {})
	if tab == "log":
		write_log(highlighted_line(text, style) if not style.is_empty() else sorted_line(text), entry)
	elif style.is_empty():
		write_to(tab, text)
	else:
		write_highlighted(tab, text, style)

func write_auto(text: String, color: String, entry: Dictionary) -> void:
	add_auto(text, color)
	write_log_note(text, color, entry)

func write_log_note(text: String, color: String = "", entry: Dictionary = {}, bold: bool = false) -> void:
	write_log(sorted_line(text, color if not color.is_empty() else HudStyle.markup_colour(&"text_dim"), bold), entry)


var _log_all: Array[Dictionary] = []
var auto_filter := AutoFilter.new()
var _last_log_plain: String = ""
var _last_log_base: String = ""
var _last_log_source: String = ""
var _last_log_count: int = 0

const ECHO_TAG: String = "echo"
const DIALOG_TAG: String = "dialog"
const TAKEN: String = "taken"
const TAKEN_BEFORE: float = 30.0
const TAKEN_AFTER: float = 5.0
var _taken: Dictionary[String, int] = {}
var _taken_until: float = 0.0

func take_from_log(lines: PackedStringArray) -> void:
	_taken.clear()
	_taken_until = now() + TAKEN_AFTER
	for line: String in lines:
		var plain: String = AnsiText.folded(line).strip_edges()
		if not plain.is_empty():
			_taken[plain] = _taken.get(plain, 0) + 1
	var removed: bool = false
	for index: int in range(_log_all.size() - 1, -1, -1):
		if _taken.is_empty() or float(_log_all[index]["time"]) < now() - TAKEN_BEFORE:
			break
		var entry: Dictionary = _log_all[index]["entry"]
		if _claim(entry):
			entry[TAKEN] = true
			removed = true
	if removed:
		refilter_log()

func _claim(entry: Dictionary) -> bool:
	if bool(entry.get("local", false)) or bool(entry.get(TAKEN, false)):
		return false
	for tag: Variant in TypedRead.arr_of(entry.get("tags", [])):
		if str(tag).begins_with("comm") or str(tag).begins_with("combat"):
			return false
	var plain: String = AnsiText.folded(str(entry.get("plain", ""))).strip_edges()
	if not _taken.has(plain):
		return false
	_taken[plain] -= 1
	if _taken[plain] <= 0:
		_taken.erase(plain)
	return true

func log_hides(entry: Dictionary) -> bool:
	if str(entry.get("route", "")) == ImportantLog.INFO_ROUTE or bool(entry.get(TAKEN, false)):
		return true
	var tags: Variant = entry.get("tags", [])
	if DIALOG_TAG in tags:
		return true
	if ECHO_TAG in tags:
		return not echo_in_log
	return auto_filter.hides_from_log(entry)

func _apply_auto_filter() -> void:
	refilter_log()
	var hidden: String = "" if auto_filter.transcript_shown() else AutoCommands.TAG
	if _main.hidden_kind == hidden:
		return
	_main.set_hidden(hidden)
	_main.trim(scrollback_lines)
	_views["main"].written = false
	queue_render()

func write_log(line: String, entry: Dictionary) -> void:
	if line.is_empty() or not _store.has("log"):
		return
	var linked: String = ConsoleHints.linkify(linkify_bbcode(line), entry)
	var time: float = float(entry.get("received", now()))
	var plain: String = str(entry.get("plain", "")).strip_edges()
	if plain.is_empty():
		plain = strip_bbcode(line).strip_edges()
	if not _taken.is_empty() and now() < _taken_until and _claim(entry):
		entry[TAKEN] = true
	var src: String = str(entry.get("source", ""))
	var collapsible: bool = not plain.is_empty() and not bool(entry.get("local", false)) and not (ECHO_TAG in entry.get("tags", []))
	if collapsible and not log_hides(entry) and _store["log"].size() > 0 and plain == _last_log_plain and src == _last_log_source:
		_last_log_count += 1
		var collapsed: String = "%s [color=%s]×%d[/color]" % [_last_log_base, HudStyle.markup_colour(&"text_dim"), _last_log_count]
		_store["log"].set_last(collapsed, time)
		if not _log_all.is_empty():
			_log_all[_log_all.size() - 1]["line"] = collapsed
			_log_all[_log_all.size() - 1]["time"] = time
		var log_view: TabView = _views["log"]
		if log_view.written and log_view.to >= _store["log"].dropped + _store["log"].size():
			log_view.last_replaced = true
		if channel == "log":
			queue_render()
		return
	_log_all.append({"line": linked, "entry": entry, "time": time})
	if _log_all.size() > scrollback_lines + ConsoleLines.SPARE:
		_log_all = _log_all.slice(_log_all.size() - scrollback_lines)
	if log_hides(entry):
		return
	_last_log_plain = plain if collapsible else ""
	_last_log_base = linked
	_last_log_source = src
	_last_log_count = 1
	append_to("log", linked, time, src)
	log_entries.append(entry)
	var kept: int = _store["log"].size()
	if log_entries.size() > kept + ConsoleLines.SPARE:
		log_entries = log_entries.slice(log_entries.size() - kept)

func refilter_log() -> void:
	if not _store.has("log"):
		return
	_last_log_plain = ""
	var lines := PackedStringArray()
	var times := PackedFloat64Array()
	var kinds := PackedStringArray()
	log_entries.clear()
	for kept: Dictionary in _log_all:
		if not log_hides(kept["entry"]):
			lines.append(str(kept["line"]))
			times.append(float(kept.get("time", 0.0)))
			kinds.append(str((kept["entry"] as Dictionary).get("source", "")))
			log_entries.append(kept["entry"])
	_store["log"].replace(lines, times, kinds)
	_views["log"].written = false
	_views["log"].last_replaced = false
	if channel == "log":
		render()

func _line_index_at(tab: String, point: Vector2, on: RichTextLabel = null) -> int:
	var view: TabView = _views[tab]
	var label: RichTextLabel = on if on != null else view.label
	var y: float = point.y + float(label.get_v_scroll_bar().value)
	var paragraph: int = -1
	for at: int in range(label.get_paragraph_count()):
		if float(label.get_paragraph_offset(at)) <= y:
			paragraph = at
		else:
			break
	if paragraph < 0:
		return -1
	var store: ConsoleLines = _store[tab]
	var lines: int = store.size()
	var counts: PackedInt32Array = view.paragraphs
	var first: int = view.from - store.dropped
	if label == live and tab == channel:
		first = _live_first
		counts = PackedInt32Array()
		for index: int in range(first, lines):
			counts.append(store.line_at(index).count("\n") + 1)
	var line: int = 0
	var counted: int = 0
	for index: int in range(counts.size()):
		counted += counts[index]
		if counted > paragraph:
			line = index
			break
		line = index + 1
	line += first
	return line if line >= 0 and line < lines else -1

func log_entry_at(point: Vector2, on: RichTextLabel = null) -> Dictionary:
	var line: int = _line_index_at("log", point, on)
	if line < 0 or log_entries.is_empty():
		return {}
	var lines: int = _store["log"].size()
	var at_entry: int = line - (lines - log_entries.size())
	return log_entries[at_entry] if at_entry >= 0 and at_entry < log_entries.size() else {}

func main_entry_at(point: Vector2, on: RichTextLabel = null) -> Dictionary:
	var line: int = _line_index_at("main", point, on)
	if line < 0:
		return {}
	var raw: String = _store["main"].line_at(line)
	var plain: String = strip_bbcode(raw).strip_edges()
	if plain.is_empty():
		return {}
	return {"plain": plain, "text": plain, "source": "transcript"}

func on_label_input(event: InputEvent, label: RichTextLabel) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_RIGHT:
		return
	var entry: Dictionary = {}
	if channel == "log":
		entry = log_entry_at(press.position, label)
		if bool(entry.get("local", false)):
			var check_plain: String = str(entry.get("plain", ""))
			if not check_plain.begins_with("· viewed:"):
				return
	elif channel == "main":
		entry = main_entry_at(press.position, label)
	else:
		return
	if entry.is_empty():
		return
	log_menu.emit(entry, press.global_position)
	label.accept_event()

func _on_meta_clicked(meta: Variant) -> void:
	var key: String = str(meta)
	var sep: int = key.find(":")
	if sep <= 0:
		return
	link_clicked.emit(key.left(sep), key.substr(sep + 1))

static func strip_bbcode(bbcode: String) -> String:
	var out: String = ""
	var i: int = 0
	var n: int = bbcode.length()
	while i < n:
		var ch: String = bbcode[i]
		if ch == "[":
			var close: int = bbcode.find("]", i + 1)
			if close > i:
				var tag: String = bbcode.substr(i + 1, close - i - 1)
				if tag == "lb":
					out += "["
				elif tag == "rb":
					out += "]"
				i = close + 1
				continue
		out += ch
		i += 1
	return out

const NEWS_TITLE: String = "News of Arda"
const VIEWED_PREFIX: String = "· viewed: "
const VIEWED_SUFFIX: String = " (whole in the Transcript)"
const FAQ_TITLE: String = "FAQ"
const JUSTICE_TITLE: String = "Justice"
const SPEAKER_MARK: String = "*"
const MAX_SPEAKER_LENGTH: int = 20

static func viewed_target(line: String) -> String:
	var page_title: String = line.get_slice(VIEWED_PREFIX, 1).trim_suffix(VIEWED_SUFFIX).replace("]", "")
	return "viewed:" + page_title

static func linkify_bbcode(bbcode: String) -> String:
	var has_justice: bool = JUSTICE_TITLE in bbcode
	if not has_justice and SPEAKER_MARK not in bbcode and NEWS_TITLE not in bbcode and VIEWED_PREFIX not in bbcode and FAQ_TITLE not in bbcode:
		return bbcode
	var board_context: bool = false
	if has_justice:
		var low: String = strip_bbcode(bbcode).to_lower()
		board_context = "unread" in low or "post" in low or "board" in low or "new" in low
	var out: String = ""
	var in_url: bool = false
	var i: int = 0
	var n: int = bbcode.length()
	while i < n:
		var open_idx: int = bbcode.find("[", i)
		var seg_end: int = n if open_idx < 0 else open_idx
		if seg_end > i:
			var seg: String = bbcode.substr(i, seg_end - i)
			out += _linkify_segment(seg, board_context) if not in_url else seg
		if open_idx < 0:
			break
		var close_idx: int = bbcode.find("]", open_idx + 1)
		if close_idx < 0:
			out += bbcode.substr(open_idx)
			break
		var tag_raw: String = bbcode.substr(open_idx, close_idx - open_idx + 1)
		var tag_low: String = tag_raw.to_lower()
		if tag_low.begins_with("[url"):
			in_url = true
		elif tag_low == "[/url]":
			in_url = false
		out += tag_raw
		i = close_idx + 1
	return out

static func _is_alpha(ch: String) -> bool:
	var c: int = ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122)

static func _is_alnum(ch: String) -> bool:
	var c: int = ch.unicode_at(0)
	return _is_alpha(ch) or (c >= 48 and c <= 57) or ch == "'" or ch == "-"

static func _whole_word_at(s: String, idx: int, word_len: int) -> bool:
	var left_ok: bool = idx == 0 or not _is_alnum(s.substr(idx - 1, 1))
	var right_ok: bool = idx + word_len >= s.length() or not _is_alnum(s.substr(idx + word_len, 1))
	return left_ok and right_ok

static func _speaker_at(seg: String, start: int) -> String:
	if start + 2 >= seg.length() or not _is_alpha(seg[start + 1]):
		return ""
	for k: int in range(start + 2, mini(start + MAX_SPEAKER_LENGTH + 2, seg.length())):
		if seg[k] == SPEAKER_MARK:
			return seg.substr(start + 1, k - start - 1)
		if not _is_alnum(seg[k]):
			return ""
	return ""

static func _linkify_segment(seg: String, board_context: bool) -> String:
	var out: String = ""
	var plain_from: int = 0
	var i: int = 0
	var n: int = seg.length()
	while i < n:
		var ch: String = seg[i]
		var start: int = i
		var link: String
		if ch == NEWS_TITLE[0] and seg.substr(i, NEWS_TITLE.length()) == NEWS_TITLE:
			link = "[url=reader:news]News of Arda[/url]"
			i += NEWS_TITLE.length()
		elif ch == VIEWED_PREFIX[0] and seg.substr(i, VIEWED_PREFIX.length()) == VIEWED_PREFIX:
			var nl: int = seg.find("\n", i)
			i = n if nl < 0 else nl
			var line: String = seg.substr(start, i - start)
			link = "[url=reader:%s]%s[/url]" % [viewed_target(line), line]
		elif ch == FAQ_TITLE[0] and seg.substr(i, FAQ_TITLE.length()) == FAQ_TITLE and _whole_word_at(seg, i, FAQ_TITLE.length()):
			link = "[url=reader:faq]FAQ[/url]"
			i += FAQ_TITLE.length()
		elif board_context and ch == JUSTICE_TITLE[0] and seg.substr(i, JUSTICE_TITLE.length()) == JUSTICE_TITLE and _whole_word_at(seg, i, JUSTICE_TITLE.length()):
			link = "[url=reader:justice]Justice[/url]"
			i += JUSTICE_TITLE.length()
		elif ch == SPEAKER_MARK:
			var speaker: String = _speaker_at(seg, i)
			if speaker.is_empty():
				i += 1
				continue
			i += speaker.length() + 2
			if EmoteMarks.is_emote(speaker):
				continue
			link = "[url=tell:%s]*%s*[/url]" % [speaker, speaker]
		else:
			i += 1
			continue
		if start > plain_from:
			out += seg.substr(plain_from, start - plain_from)
		out += link
		plain_from = i
	if plain_from == 0:
		return seg
	if plain_from < n:
		out += seg.substr(plain_from)
	return out

func write_highlighted(tab: String, text: String, style: Dictionary) -> void:
	if not _store.has(tab):
		return
	var line: String = highlighted_line(text, style)
	if tab == "log":
		write_log(line, {})
	elif not line.is_empty():
		append_to(tab, line)

func write_to(tab: String, text: String, color: String = "", bold: bool = false) -> void:
	if not _store.has(tab):
		return
	var line: String = sorted_line(text, color, bold)
	if tab == "log":
		write_log(line, {})
	elif not line.is_empty():
		append_to(tab, line)

func sorted_line(text: String, color: String = "", bold: bool = false) -> String:
	var trimmed: String = AnsiText.trim(text.replace("\r", ""))
	if trimmed.is_empty():
		return ""
	_sorted_ansi.reset()
	var line: String = _sorted_ansi.to_bbcode(trimmed)
	if bold:
		line = "[b]%s[/b]" % line
	return "[color=%s]%s[/color]" % [color, line] if not color.is_empty() else line

func highlighted_line(text: String, style: Dictionary) -> String:
	if AnsiText.trim(text.replace("\r", "")).is_empty():
		return ""
	return HighlightStyle.bbcode(text, style, Time.get_ticks_msec())

func append_to(tab: String, line: String, time: float = -1.0, kind: String = "mud") -> void:
	var store: ConsoleLines = _store[tab]
	store.add(line, time if time >= 0.0 else now(), kind)
	store.trim(scrollback_lines)
	if channel == tab:
		queue_render()
	else:
		mark_unread(tab, true)

func echo_answered(reply: String) -> int:
	var number: int = _main.dropped + _main.size() - 1
	var found: int = -1
	while number >= _main.dropped and _main.kind_at(number - _main.dropped) == "echo":
		if TellEcho.answers(strip_bbcode(_main.line_at(number - _main.dropped)), reply):
			found = number
		number -= 1
	return found

func commit_line(kind: String = "mud") -> void:
	var linked: String = linkify_bbcode(_pending)
	var time: float = _pending_time if _pending_time > 0.0 else now()
	var echoed: int = echo_answered(strip_bbcode(_pending)) if kind == "mud" else -1
	if echoed >= 0:
		_main.set_at(echoed, linked, time, kind)
		var view: TabView = _views["main"]
		if echoed == _main.dropped + _main.size() - 1:
			view.last_replaced = true
		else:
			view.written = false
	else:
		_main.add(linked, time, kind)
	_pending = ""
	_pending_time = 0.0

func now() -> float:
	return float(clock.call())

func times_of(tab: String) -> PackedFloat64Array:
	return _store[tab].times if _store.has(tab) else PackedFloat64Array()

func tab_names() -> PackedStringArray:
	return PackedStringArray(_store.keys())

func store_of(tab: String) -> ConsoleLines:
	return _store.get(tab)

static func clock_text(time: float) -> String:
	return Time.get_time_string_from_unix_time(int(time) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)

func shown_pending() -> String:
	return _pending if channel == "main" else ""


func peek_times(on: bool) -> void:
	gutter.peeked = on
	gutter.update_shown()

func times_shown() -> bool:
	return gutter.wanted()

func paragraph_times(label: RichTextLabel, first: int, count: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(maxi(count, 0))
	if count <= 0:
		return out
	var store: ConsoleLines = _store.get(channel)
	if store == null:
		return out
	var number: int
	var counts: PackedInt32Array
	var single: bool
	if label == live:
		number = store.dropped + _live_first
		single = false
		counts = PackedInt32Array()
		for index: int in range(_live_first, store.size()):
			counts.append(store.line_at(index).count("\n") + 1)
	else:
		var view: TabView = _views[channel]
		if label != view.label:
			return out
		number = view.from
		counts = view.paragraphs
		single = view.total == view.paragraphs.size()
	var lines: int = counts.size()
	if single:
		for at: int in count:
			var line: int = first + at
			out[at] = store.time_of(number + line) if line < lines else (_pending_time if line == lines else 0.0)
		return out
	var paragraph: int = 0
	var line: int = 0
	while line < lines and paragraph + counts[line] <= first:
		paragraph += counts[line]
		line += 1
	while line < lines and paragraph < first + count:
		if paragraph >= first:
			out[paragraph - first] = store.time_of(number + line)
		paragraph += counts[line]
		line += 1
	if line == lines and paragraph >= first and paragraph < first + count:
		out[paragraph - first] = _pending_time
	return out

func overdue_lines() -> int:
	var view: TabView = _views[channel]
	return maxi(_store[channel].dropped - view.from, 0) if view.written else 0

func leave_behind(_delta: float) -> bool:
	if not _render_queued and _written_in != Engine.get_process_frames() and not is_selecting():
		drop_oldest()
	return overdue_lines() > 0

func is_selecting() -> bool:
	return _views[channel].label.get_selection_from() >= 0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func drop_oldest() -> void:
	var view: TabView = _views[channel]
	if overdue_lines() == 0:
		return
	if view.paragraphs[0] != 1:
		view.written = false
		render()
		return
	view.label.remove_paragraph(0, true)
	view.paragraphs.remove_at(0)
	view.total -= 1
	view.from += 1
	view.edited = true
	gutter.redraw()

func queue_render() -> void:
	_written_in = Engine.get_process_frames()
	if _render_queued:
		return
	_render_queued = true
	call_deferred(&"flush_render")

func flush_render() -> void:
	if not _render_queued:
		return
	_render_queued = false
	FrameBudget.begin(&"hud.console")
	render()
	FrameBudget.end(&"hud.console")

func render() -> void:
	_render_queued = false
	var view: TabView = _views[channel]
	if not render_new(view):
		render_all(view)
	if overdue_lines() > 0:
		inputs.animate(leave_behind)

func render_all(view: TabView) -> void:
	var lines: PackedStringArray = lines_of(channel)
	var body: String = "\n".join(lines)
	var pending: String = shown_pending()
	if not pending.is_empty():
		body += ("\n" if not body.is_empty() else "") + pending
	if view.edited:
		view.label.text = ""
	view.label.text = EmoteMarks.pictured(body, line_height())
	view.edited = false
	view.last_replaced = false
	view.written = true
	view.from = _store[channel].dropped
	view.to = view.from + lines.size()
	view.pending = pending
	view.paragraphs.clear()
	view.total = 0
	for line: String in lines:
		view.paragraphs.append(line.count("\n") + 1)
		view.total += view.paragraphs[-1]
	refresh_live()
	gutter.redraw()

func render_new(view: TabView) -> bool:
	var label: RichTextLabel = view.label
	var store: ConsoleLines = _store[channel]
	var line_count: int = store.size()
	var first: int = store.dropped
	var last: int = first + line_count
	var pending: String = shown_pending()
	var shown: int = view.to - view.from
	var drop: int = first - view.from
	var add: int = last - view.to
	var open: bool = not view.pending.is_empty()
	var keep: bool = drop < scrollback_lines and label.get_selection_from() >= 0
	if not view.written or shown <= 0 or shown != view.paragraphs.size() or drop < 0 or add < 0 \
			or drop >= shown or (not keep and (drop > ConsoleLines.SPARE or add > scrollback_lines / 2)):
		return false
	if label.get_paragraph_count() != view.total + (1 if open else 0):
		return false
	if open:
		var continued: String = store.line_at(view.to - first) if add > 0 else pending
		if not continued.begins_with(view.pending) or (continued != view.pending
				and EmoteMarks.pictured(continued, line_height()) != continued):
			return false
	if view.last_replaced:
		if open or shown - drop <= 1 or keep:
			return false
		var tail: int = view.paragraphs[view.paragraphs.size() - 1]
		for _index: int in tail:
			label.remove_paragraph(label.get_paragraph_count() - 1, true)
		view.paragraphs.resize(view.paragraphs.size() - 1)
		view.total -= tail
		view.to -= 1
		view.last_replaced = false
		view.edited = true
	var text: String = ""
	for index: int in range(view.to - first, line_count):
		var line: String = store.line_at(index)
		if open:
			text += line.substr(view.pending.length())
			open = false
		else:
			text += "\n" + line
		view.paragraphs.append(line.count("\n") + 1)
		view.total += view.paragraphs[-1]
	if not pending.is_empty():
		text += pending.substr(view.pending.length()) if open else "\n" + pending
	if not text.is_empty():
		label.append_text(EmoteMarks.pictured(text, line_height()))
		view.edited = true
	view.to = last
	view.pending = pending
	refresh_live()
	gutter.redraw()
	return true

func show_channel(tab: String) -> void:
	if not tab in CHANNELS:
		return
	var before: String = history_tab()
	channel = tab
	if history_tab() != before:
		search.cancel()
	if tabs.current_tab != CHANNELS.find(tab):
		tabs.current_tab = CHANNELS.find(tab)
	mark_unread(tab, false)
	transcript.visible = false
	hear_scroll(transcript, _views[tab].label)
	transcript = _views[tab].label
	transcript.visible = true
	set_split(not transcript.scroll_following)
	render()

func mark_unread(tab: String, unread: bool) -> void:
	if bool(_unread.get(tab, false)) == unread:
		return
	_unread[tab] = unread
	tabs.set_tab_title(CHANNELS.find(tab), TITLES[tab] + (" •" if unread else ""))

func lines_of(tab: String) -> PackedStringArray:
	return _store[tab].lines if _store.has(tab) else PackedStringArray()

func ends_at_prompt() -> bool:
	var at: int = _main.size() - 1
	while at >= 0 and _main.kind_at(at) == AutoCommands.TAG:
		at -= 1
	return at >= 0 and _main.kind_at(at) == "mud" and ExamineCapture.is_prompt(strip_bbcode(_main.line_at(at)))

func edited_of(tab: String) -> bool:
	return _views.has(tab) and _views[tab].edited

func set_expanded(on: bool) -> void:
	if expanded == on:
		return
	expanded = on
	inputs.touch()
	ground_style()
	update_expand_button()
	show_wanted()
	expand_toggled.emit(expanded)

func update_expand_button() -> void:
	expand_button.text = "↧" if expanded else "↥"
	expand_button.tooltip_text = ("Back down to the height it had" if expanded
		else "Open the transcript up to read more")

func set_link_state(text: String) -> void:
	status.text = "MMapper: " + text

func set_side_status(text: String) -> void:
	_side_text = text
	side_status.text = text if side_note.is_empty() else side_note if text.is_empty() else "%s · %s" % [text, side_note]

func set_side_note(text: String) -> void:
	side_note = text
	set_side_status(_side_text)

func set_secret(on: bool) -> void:
	if on:
		search.cancel()
	if input.secret and not on:
		input.text = ""
	input.secret = on

func set_read_only(read_only: bool, why: String = "") -> void:
	input.placeholder_text = (why if not why.is_empty() else "Observing — another client owns the session") if read_only else PLACEHOLDER

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		wheel(event as InputEventMouseButton)
		return
	if not event is InputEventKey or not event.is_pressed():
		return
	var key: InputEventKey = event
	if key.keycode == KEY_ESCAPE and not key.ctrl_pressed:
		if key.echo or (dismiss_foreground.is_valid() and dismiss_foreground.call()) or close_split():
			get_viewport().set_input_as_handled()
			return

func copy_selection() -> bool:
	if input.has_selection():
		return false
	var selected: String = transcript.get_selected_text()
	if selected.is_empty():
		return false
	if has_clipboard():
		DisplayServer.clipboard_set(selected)
	return true

func paste_anywhere() -> bool:
	if input.is_editing():
		return false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused != input and (focused is LineEdit or focused is TextEdit):
		return false
	focus_input()
	if has_clipboard():
		input.menu_option(LineEdit.MENU_PASTE)
	return true

static func has_clipboard() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)

func wheel(press: InputEventMouseButton) -> void:
	if not press.pressed or not press.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] or not is_visible_in_tree():
		return
	var lines: Control = transcript.get_parent() as Control
	var point: Vector2 = get_canvas_transform().affine_inverse() * press.position
	if lines == null or not lines.get_global_rect().has_point(point):
		return
	var over: Control = get_viewport().gui_get_hovered_control()
	if over != null and ((over != self and not is_ancestor_of(over)) or over == emotes or emotes.is_ancestor_of(over)):
		return
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	if bar.max_value - bar.min_value <= bar.page + 0.5 and not split:
		return
	var factor: float = press.factor if press.factor > 0.0 else 1.0
	scroll_by(maxi(1, int(roundf(3.0 * factor))) * (-1 if press.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
	get_viewport().set_input_as_handled()

func page_lines() -> int:
	return maxi(1, int(transcript.size.y / float(line_height())) - 1)

var left_bar := VScrollBar.new()
const LEFT_BAR_WIDTH: float = 6.0
var _syncing: bool = false

static func hide_own_bar(label: RichTextLabel) -> void:
	var bar: VScrollBar = label.get_v_scroll_bar()
	for style: StringName in [&"scroll", &"scroll_focus", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

var reading_bar := HBoxContainer.new()
var reading_title := Label.new()
var reading_state := Label.new()
var return_live := Button.new()

func lines_behind() -> int:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	return maxi(0, ceili((bar.max_value - bar.page - bar.value - 1.0) / float(line_height())))

func update_reading_bar() -> void:
	var behind: int = 0 if at_end() else lines_behind()
	reading_bar.visible = expanded or split
	if not reading_bar.visible:
		return
	reading_title.text = "Transcript · %s" % TITLES.get(channel, "Main")
	reading_state.text = ("Live" if behind == 0
		else "%d line%s behind" % [behind, "" if behind == 1 else "s"])
	return_live.visible = behind > 0 or split

func return_to_live() -> void:
	if not close_split():
		transcript.scroll_following = true
		var bar: VScrollBar = transcript.get_v_scroll_bar()
		bar.value = bar.max_value
	update_reading_bar()

func sync_left_bar() -> void:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	_syncing = true
	left_bar.max_value = bar.max_value
	left_bar.min_value = bar.min_value
	left_bar.page = bar.page
	left_bar.value = bar.value
	_syncing = false
	var needed: bool = bar.max_value - bar.min_value > bar.page + 0.5
	left_bar.modulate.a = 1.0 if needed else 0.0
	left_bar.mouse_filter = Control.MOUSE_FILTER_STOP if needed else Control.MOUSE_FILTER_IGNORE

func on_left_bar(value: float) -> void:
	if _syncing:
		return
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	bar.value = value
	follow_if_at_end()

func hear_scroll(was: RichTextLabel, now: RichTextLabel) -> void:
	if is_instance_valid(was):
		inputs.forget(was.get_v_scroll_bar().changed)
		inputs.forget(was.get_v_scroll_bar().value_changed)
	inputs.hear(now.get_v_scroll_bar().changed)
	inputs.hear(now.get_v_scroll_bar().value_changed)

func sync_bars() -> void:
	if is_instance_valid(transcript) and visible:
		sync_left_bar()
		update_reading_bar()

func scroll_by(lines: int) -> void:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	var target: float = bar.value + float(lines) * float(line_height())
	bar.value = clampf(target, bar.min_value, maxf(bar.max_value - bar.page, bar.min_value))
	follow_if_at_end()

func at_end() -> bool:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	return bar.value >= bar.max_value - bar.page - 1.0

func follow_if_at_end() -> void:
	var end: bool = at_end()
	transcript.scroll_following = end
	set_split(not end)


func set_split(on: bool) -> void:
	transcript.size_flags_stretch_ratio = split_share if on else 1.0
	live.size_flags_stretch_ratio = 1.0 - split_share
	if split == on:
		return
	split = on
	inputs.touch()
	divider.visible = on
	live.visible = on
	if on:
		split_opened = DialogStack.next()
		refresh_live()
	else:
		live.text = ""

func close_split() -> bool:
	if not split:
		return false
	transcript.scroll_following = true
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	bar.value = bar.max_value
	set_split(false)
	return true

func refresh_live() -> void:
	if not split:
		return
	var store: ConsoleLines = _store[channel]
	var count: int = store.size()
	var wanted: int = clampi(int(live.size.y / float(line_height())) + 2, VISIBLE_LINES, 80)
	_live_first = maxi(0, count - wanted)
	var shown := PackedStringArray()
	for index: int in range(_live_first, count):
		shown.append(store.line_at(index))
	var pending: String = shown_pending()
	if not pending.is_empty():
		shown.append(pending)
	live.text = EmoteMarks.pictured("\n".join(shown), line_height())
	live.scroll_following = true
	gutter.redraw()


const TEXT_SIZES: PackedInt32Array = [9, 10, 11, 12, 13, 14, 16]
const SCROLLBACKS: PackedInt32Array = [500, 1000, 2000, 5000, 10000]

func settings() -> Dictionary:
	return {"log_auto": auto_filter.settings(), "log_view": view_settings()}

func restore_settings(kept: Dictionary) -> void:
	auto_filter.restore(kept.get("log_auto", {}))
	restore_view_settings(kept.get("log_view", {}))

func view_settings() -> Dictionary:
	return {"text_size": text_size, "log_ground": log_alpha, "reader_alpha": reader_alpha, "scrollback": scrollback_lines,
		"always_times": always_times, "split_share": split_share, "echo_in_log": echo_in_log}

func restore_view_settings(settings: Variant) -> void:
	var kept: Dictionary = settings if settings is Dictionary else {}
	text_size = clampi(int(kept.get("text_size", TEXT_SIZE)), TEXT_SIZES[0], TEXT_SIZES[-1])
	log_alpha = clampf(float(kept.get("log_ground", HudFade.LOG_ALPHA)), 0.0, 1.0)
	reader_alpha = clampf(float(kept.get("reader_alpha", HudFade.READER_ALPHA)), 0.0, 1.0)
	scrollback_lines = clampi(int(kept.get("scrollback", SCROLLBACK_LINES)), SCROLLBACKS[0], SCROLLBACKS[-1])
	always_times = bool(kept.get("always_times", kept.get("timestamps", false)))
	gutter.always = always_times
	gutter.update_shown()
	split_share = clampf(float(kept.get("split_share", SPLIT_SHARE)), 0.25, 0.85)
	echo_in_log = bool(kept.get("echo_in_log", false))
	apply_text_size()
	ground_style()
	trim_all()
	refilter_log()
	rewrite_all()

func set_view_setting(key: String, value: Variant) -> void:
	var kept: Dictionary = view_settings()
	if not kept.has(key) or kept[key] == value:
		return
	kept[key] = value
	restore_view_settings(kept)
	set_split(split)
	settings_changed.emit()

func apply_text_size() -> void:
	var labels: Array[RichTextLabel] = [live]
	for tab: String in _views:
		labels.append(_views[tab].label)
	for label: RichTextLabel in labels:
		label.add_theme_font_size_override("normal_font_size", text_size)
		label.add_theme_font_size_override("bold_font_size", text_size)
		var font: Font = label.get_theme_font("normal_font")
		label.custom_minimum_size.y = (int(font.get_height(text_size)) + 2) * VISIBLE_LINES

func trim_all() -> void:
	for tab: String in _store:
		_store[tab].trim(scrollback_lines)
	if _log_all.size() > scrollback_lines:
		_log_all = _log_all.slice(_log_all.size() - scrollback_lines)

func rewrite_all() -> void:
	for tab: String in _views:
		_views[tab].written = false
	if is_inside_tree() or not _views.is_empty():
		render()
