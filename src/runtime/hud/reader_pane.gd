class_name ReaderPane
extends VBoxContainer

signal command_requested(command: String)
signal topic_clicked(topic: String)
signal step_post_requested(delta: int)

const BODY_FULL_HEIGHT: float = 340.0
const MAX_AUTO_PAGES: int = 60
const TEXT_SIZES: PackedInt32Array = [HudStyle.WINDOW_BODY_SIZE, HudStyle.TITLE_SIZE, HudStyle.WINDOW_TITLE_SIZE]

var doc_title := HudStyle.label("Select an entry", HudStyle.TITLE_SIZE, &"title")
var doc_meta := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var prev_post_button := Button.new()
var next_post_button := Button.new()
var extra_tools := HFlowContainer.new()
var mono_button := Button.new()
var text_size_button := Button.new()
var find_button := Button.new()
var copy_button := Button.new()
var find_bar := PanelContainer.new()
var find_input := LineEdit.new()
var find_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var find_prev := Button.new()
var find_next := Button.new()
var find_close := Button.new()
var body_scroll := ScrollContainer.new()
var body_label := RichTextLabel.new()
var see_also_box := PanelContainer.new()
var see_also_flow := HFlowContainer.new()
var pager_bar := PanelContainer.new()
var pager_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var continue_button := Button.new()
var load_all_button := Button.new()
var back_button := Button.new()
var stop_button := Button.new()

var current_doc: Dictionary = {}
var mono_on: bool = false
var auto_loading: bool = false
var find_query: String = ""
var _text_size_idx: int = 0
var _match_offsets: PackedInt32Array = []
var _match_idx: int = -1
var _auto_pages_sent: int = 0
var _nav_position_hint: String = ""

func _init() -> void:
	name = "ReaderPane"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.on_theme(self, repaint)

	var head := HBoxContainer.new()
	head.name = "ArticleHead"
	head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(head)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	head.add_child(titles)

	doc_title.add_theme_font_override("font", ShippedFonts.TITLE)
	doc_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(doc_title)
	doc_meta.visible = false
	titles.add_child(doc_meta)

	HudStyle.window_button(prev_post_button, "◀")
	prev_post_button.visible = false
	prev_post_button.disabled = true
	prev_post_button.custom_minimum_size.x = HudStyle.HIT
	prev_post_button.tooltip_text = "At first post in list"
	prev_post_button.pressed.connect(func() -> void: step_post_requested.emit(-1))
	head.add_child(prev_post_button)

	HudStyle.window_button(next_post_button, "▶")
	next_post_button.visible = false
	next_post_button.disabled = true
	next_post_button.custom_minimum_size.x = HudStyle.HIT
	next_post_button.tooltip_text = "At last post in list"
	next_post_button.pressed.connect(func() -> void: step_post_requested.emit(1))
	head.add_child(next_post_button)

	var tools_row := HBoxContainer.new()
	tools_row.name = "ArticleTools"
	tools_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(tools_row)

	var tools_spacer := Control.new()
	tools_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools_row.add_child(tools_spacer)

	HudStyle.window_button(mono_button, "Mono")
	mono_button.toggle_mode = true
	mono_button.tooltip_text = "Letters of one width, for maps and tables"
	mono_button.toggled.connect(set_mono)
	tools_row.add_child(mono_button)

	HudStyle.window_button(text_size_button, "Aa")
	text_size_button.tooltip_text = "Cycle reading text size"
	text_size_button.pressed.connect(cycle_text_size)
	tools_row.add_child(text_size_button)

	HudStyle.window_button(find_button, "Find")
	find_button.toggle_mode = true
	find_button.tooltip_text = "Search inside the open article"
	find_button.toggled.connect(toggle_find_bar)
	tools_row.add_child(find_button)

	HudStyle.window_button(copy_button, "Copy")
	copy_button.tooltip_text = "Copy article text to clipboard"
	copy_button.pressed.connect(copy_current)
	tools_row.add_child(copy_button)

	extra_tools.name = "ExtraTools"
	extra_tools.visible = false
	extra_tools.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	extra_tools.add_theme_constant_override("v_separation", HudStyle.GAP_LIST_ROW)
	add_child(extra_tools)

	find_bar.name = "FindBar"
	find_bar.visible = false
	find_bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 4.0, true))
	add_child(find_bar)

	var find_row := HBoxContainer.new()
	find_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	find_bar.add_child(find_row)

	find_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find_input.placeholder_text = "Find in article…"
	find_input.tooltip_text = "Type words to highlight in article"
	find_input.text_changed.connect(func(txt: String) -> void: set_find_query(txt))
	find_input.text_submitted.connect(func(_txt: String) -> void: step_find_match(1))
	find_row.add_child(find_input)

	find_row.add_child(find_status)

	HudStyle.window_button(find_prev, "▲")
	find_prev.custom_minimum_size.x = HudStyle.HIT
	find_prev.disabled = true
	find_prev.tooltip_text = "No matches to step"
	find_prev.pressed.connect(func() -> void: step_find_match(-1))
	find_row.add_child(find_prev)

	HudStyle.window_button(find_next, "▼")
	find_next.custom_minimum_size.x = HudStyle.HIT
	find_next.disabled = true
	find_next.tooltip_text = "No matches to step"
	find_next.pressed.connect(func() -> void: step_find_match(1))
	find_row.add_child(find_next)

	HudStyle.window_button(find_close, "×")
	find_close.custom_minimum_size.x = HudStyle.HIT
	find_close.tooltip_text = "Close article search"
	find_close.pressed.connect(func() -> void: toggle_find_bar(false))
	find_row.add_child(find_close)

	add_child(HudStyle.rule())

	body_scroll.name = "BodyScroll"
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.custom_minimum_size = Vector2(220.0, 140.0)
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	HudStyle.shrinkable(body_scroll, BODY_FULL_HEIGHT)
	add_child(body_scroll)

	body_label.name = "Body"
	body_label.bbcode_enabled = true
	body_label.selection_enabled = true
	body_label.scroll_active = false
	body_label.fit_content = true
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.add_theme_font_size_override("normal_font_size", HudStyle.WINDOW_BODY_SIZE)
	body_label.add_theme_font_size_override("bold_font_size", HudStyle.WINDOW_BODY_SIZE)
	body_label.meta_clicked.connect(_on_meta_clicked)
	body_label.add_theme_constant_override("table_h_separation", HudStyle.GAP)
	body_scroll.add_child(body_label)

	see_also_box.name = "SeeAlso"
	see_also_box.visible = false
	see_also_box.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 4.0, true))
	add_child(see_also_box)

	var see_row := HBoxContainer.new()
	see_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	see_also_box.add_child(see_row)
	var see_lbl := HudStyle.text("See also:", HudStyle.TINY_SIZE, &"text_dim")
	see_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	see_row.add_child(see_lbl)
	see_also_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	see_also_flow.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	see_also_flow.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	see_row.add_child(see_also_flow)

	pager_bar.name = "PagerBar"
	pager_bar.visible = false
	pager_bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 6.0, true))
	add_child(pager_bar)

	var pager_row := HBoxContainer.new()
	pager_row.add_theme_constant_override("separation", HudStyle.GAP)
	pager_bar.add_child(pager_row)
	pager_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pager_label.clip_text = true
	pager_row.add_child(pager_label)

	HudStyle.window_button(continue_button, "Continue", &"primary")
	continue_button.tooltip_text = "Send Return for the next page"
	continue_button.pressed.connect(func() -> void:
		stop_auto_load()
		command_requested.emit(""))
	pager_row.add_child(continue_button)

	HudStyle.window_button(load_all_button, "Load all")
	load_all_button.toggle_mode = true
	load_all_button.tooltip_text = "Keep advancing pages automatically"
	load_all_button.toggled.connect(_on_load_all_toggled)
	pager_row.add_child(load_all_button)

	HudStyle.window_button(back_button, "Back")
	back_button.tooltip_text = "Step back one page in MUME pager"
	back_button.pressed.connect(func() -> void:
		stop_auto_load()
		command_requested.emit("b"))
	pager_row.add_child(back_button)

	HudStyle.window_button(stop_button, "Stop (q)", &"danger")
	stop_button.tooltip_text = "Quit the MUME pager"
	stop_button.pressed.connect(func() -> void:
		stop_auto_load()
		command_requested.emit("q"))
	pager_row.add_child(stop_button)

	repaint()

static func has_box_drawing(text: String) -> bool:
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code >= 0x2500 and code <= 0x257F:
			return true
	return false

func show_document(doc: Dictionary) -> void:
	var doc_id: String = str(doc.get("id", ""))
	var is_new_doc: bool = doc_id != str(current_doc.get("id", ""))
	current_doc = doc.duplicate(true)
	doc_title.text = str(doc.get("title", "Document"))
	_sync_doc_meta()
	set_mono(_armies().is_empty() and (bool(doc.get("mono", false)) or has_box_drawing(str(doc.get("body", "")))))
	_render_body()
	_rebuild_see_also(doc.get("see_also", PackedStringArray()))
	copy_button.disabled = str(doc.get("body", "")).is_empty()
	copy_button.tooltip_text = "Nothing to copy" if copy_button.disabled else "Copy article text to clipboard"
	if is_new_doc:
		body_scroll.scroll_vertical = 0
		body_scroll.scroll_horizontal = 0

func forget() -> void:
	set_pager(false, "", -1, false)
	show_empty("Select an entry")
	_rebuild_see_also(PackedStringArray())

func show_empty(message: String) -> void:
	current_doc = {}
	toggle_find_bar(false)
	doc_title.text = message
	_nav_position_hint = ""
	doc_meta.visible = false
	doc_meta.text = ""
	set_mono(false)
	_render_body()
	body_label.custom_minimum_size.x = 0.0
	see_also_box.visible = false
	copy_button.disabled = true
	copy_button.tooltip_text = "No article loaded"

func set_post_nav(show_nav: bool, can_prev: bool, can_next: bool, position_hint: String = "") -> void:
	prev_post_button.visible = show_nav
	next_post_button.visible = show_nav
	prev_post_button.disabled = not can_prev
	next_post_button.disabled = not can_next
	prev_post_button.tooltip_text = "Previous post in list" if can_prev else "At first post in list"
	next_post_button.tooltip_text = "Next post in list" if can_next else "At last post in list"
	_nav_position_hint = position_hint
	_sync_doc_meta()

func stop_auto_load() -> void:
	auto_loading = false
	_auto_pages_sent = 0
	load_all_button.set_pressed_no_signal(false)
	load_all_button.text = "Load all"
	load_all_button.tooltip_text = "Keep advancing pages automatically"

func set_mono(on: bool) -> void:
	mono_on = on
	if mono_button.button_pressed != on:
		mono_button.set_pressed_no_signal(on)
	var face: Font = ShippedFonts.BOOK if on else ShippedFonts.UI
	var bold_face: Font = ShippedFonts.BOLD if on else ShippedFonts.UI_BOLD
	body_label.add_theme_font_override("normal_font", face)
	body_label.add_theme_font_override("bold_font", bold_face)
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if on else ScrollContainer.SCROLL_MODE_DISABLED
	body_label.autowrap_mode = TextServer.AUTOWRAP_OFF if on else TextServer.AUTOWRAP_WORD_SMART
	_sync_body_width()

func cycle_text_size() -> void:
	_text_size_idx = (_text_size_idx + 1) % TEXT_SIZES.size()
	var sz: int = TEXT_SIZES[_text_size_idx]
	body_label.add_theme_font_size_override("normal_font_size", sz)
	body_label.add_theme_font_size_override("bold_font_size", sz)
	_sync_body_width()

func toggle_find_bar(on: bool) -> void:
	find_bar.visible = on
	find_button.set_pressed_no_signal(on)
	if on:
		find_input.grab_focus()
		find_input.select_all()
	else:
		find_query = ""
		find_input.text = ""
		_render_body()

func set_find_query(query: String) -> void:
	find_query = query
	_match_idx = 0
	_render_body()
	_scroll_to_match.call_deferred()

func step_find_match(delta: int) -> void:
	if _match_offsets.is_empty():
		return
	_match_idx = (_match_idx + delta + _match_offsets.size()) % _match_offsets.size()
	find_status.text = "%d / %d" % [_match_idx + 1, _match_offsets.size()]
	_scroll_to_match()

func _sync_body_width() -> void:
	if not mono_on:
		body_label.custom_minimum_size.x = 0.0
		return
	var plain_body: String = str(current_doc.get("body", ""))
	if plain_body.is_empty():
		body_label.custom_minimum_size.x = 0.0
		return
	var sz: int = TEXT_SIZES[_text_size_idx]
	var max_w: float = 0.0
	for raw_line: String in plain_body.split("\n", false):
		var expanded: String = raw_line.replace("\t", "        ")
		var line_w: float = maxf(ShippedFonts.BOOK.get_string_size(expanded, HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz).x,
			ShippedFonts.BOLD.get_string_size(expanded, HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz).x)
		if line_w > max_w:
			max_w = line_w
	body_label.custom_minimum_size.x = max_w + 24.0 if max_w > 0.0 else 0.0

func _armies() -> Dictionary:
	return TypedRead.dict(current_doc, "armies")

static func _armies_markup(armies: Dictionary) -> String:
	var west: Array[PackedStringArray] = armies["west"]
	var dark: Array[PackedStringArray] = armies["dark"]
	var head: String = armies["head"]
	var gutter: String = "[cell padding=%d,0,0,0]" % HudStyle.GAP_COLUMN
	var cells: PackedStringArray = ["[cell][/cell][cell=1][b]%s[/b][/cell]" % WarPage.WEST_HEADING,
		"%s[/cell][cell=1][b]%s[/b][/cell]" % [gutter, WarPage.DARK_HEADING]]
	for row: int in maxi(west.size(), dark.size()):
		for side: Array[PackedStringArray] in [west, dark]:
			var entry: PackedStringArray = side[row] if row < side.size() else PackedStringArray(["", ""])
			var rank_cell: String = gutter if side == dark else "[cell]"
			cells.append("%s%s[/cell][cell=1]%s[/cell]" % [rank_cell, AnsiText.escape(entry[0]), AnsiText.escape(entry[1])])
	var table: String = "[table=4]%s[/table]" % "".join(cells)
	return table if head.is_empty() else "%s\n\n%s" % [AnsiText.escape(head), table]

func _render_body() -> void:
	var plain_body: String = str(current_doc.get("body", ""))
	var raw_ansi: String = str(current_doc.get("ansi", plain_body))
	var clean_q: String = find_query.strip_edges()
	if clean_q.is_empty() or plain_body.is_empty():
		_match_offsets.clear()
		_match_idx = -1
		find_status.text = ""
		_sync_find_buttons()
		if not _armies().is_empty():
			body_label.text = _armies_markup(_armies())
			return
		body_label.text = AnsiText.coloured(raw_ansi) if not raw_ansi.is_empty() else AnsiText.escape(plain_body)
		return
	var q_lower: String = clean_q.to_lower()
	var q_len: int = clean_q.length()
	var bg: String = HudStyle.markup_colour(&"accent")
	var fg: String = HudStyle.markup_colour(&"surface_window")
	_match_offsets.clear()
	var out_lines: PackedStringArray = []
	var line_start: int = 0
	for line_text: String in plain_body.split("\n", true):
		var low_line: String = line_text.to_lower()
		var pos: int = 0
		var built: String = ""
		while true:
			var found: int = low_line.find(q_lower, pos)
			if found < 0:
				built += AnsiText.escape(line_text.substr(pos))
				break
			built += AnsiText.escape(line_text.substr(pos, found - pos))
			var hit: String = AnsiText.escape(line_text.substr(found, q_len))
			built += "[bgcolor=%s][color=%s]%s[/color][/bgcolor]" % [bg, fg, hit]
			_match_offsets.append(line_start + found)
			pos = found + q_len
		out_lines.append(built)
		line_start += line_text.length() + 1
	body_label.text = "\n".join(out_lines)
	if _match_offsets.is_empty():
		_match_idx = -1
		find_status.text = "No matches"
	else:
		_match_idx = clampi(_match_idx, 0, _match_offsets.size() - 1)
		find_status.text = "%d / %d" % [_match_idx + 1, _match_offsets.size()]
	_sync_find_buttons()

func _sync_find_buttons() -> void:
	var has_hits: bool = not _match_offsets.is_empty()
	find_prev.disabled = not has_hits
	find_next.disabled = not has_hits
	find_prev.tooltip_text = "Previous search match" if has_hits else "No matches to step"
	find_next.tooltip_text = "Next search match" if has_hits else "No matches to step"

func _scroll_to_match() -> void:
	if _match_offsets.is_empty() or _match_idx < 0:
		return
	var line: int = body_label.get_character_line(_match_offsets[_match_idx])
	if line >= 0:
		body_scroll.scroll_vertical = floori(body_label.get_line_offset(line))

func set_pager(active: bool, prompt: String, pct: int, narrow: bool, context_text: String = "") -> void:
	if not active:
		stop_auto_load()
		pager_bar.visible = false
		return
	pager_bar.visible = true
	var details: PackedStringArray = [context_text if not context_text.is_empty() else "MUME pager"]
	if pct >= 0:
		details.append("%d%%" % pct)
	if narrow:
		details.append("narrow prompt")
	elif not prompt.is_empty():
		details.append("ready")
	if auto_loading:
		if _auto_pages_sent >= MAX_AUTO_PAGES:
			stop_auto_load()
			details.append("paused at %d pages" % MAX_AUTO_PAGES)
		else:
			details.append("loading…")
			call_deferred("_step_auto_page")
	pager_label.text = " · ".join(details)
	load_all_button.set_pressed_no_signal(auto_loading)
	load_all_button.text = "Pause" if auto_loading else "Load all"
	load_all_button.tooltip_text = "Pause automatic paging" if auto_loading else "Keep advancing pages automatically"

func _on_load_all_toggled(on: bool) -> void:
	if not on:
		stop_auto_load()
		return
	auto_loading = true
	_auto_pages_sent = 0
	load_all_button.text = "Pause"
	load_all_button.tooltip_text = "Pause automatic paging"
	if pager_bar.visible:
		_step_auto_page()

func _step_auto_page() -> void:
	if not auto_loading or not pager_bar.visible:
		return
	if _auto_pages_sent >= MAX_AUTO_PAGES:
		stop_auto_load()
		return
	_auto_pages_sent += 1
	command_requested.emit("")

func _sync_doc_meta() -> void:
	if current_doc.is_empty():
		doc_meta.visible = false
		return
	var meta_parts: PackedStringArray = []
	var section: String = str(current_doc.get("section", ""))
	if not section.is_empty():
		meta_parts.append(section.capitalize())
	if bool(current_doc.get("paged", false)):
		meta_parts.append("more pages waiting")
	if not _nav_position_hint.is_empty():
		meta_parts.append(_nav_position_hint)
	doc_meta.text = " · ".join(meta_parts)
	doc_meta.visible = not doc_meta.text.is_empty()

func copy_current() -> void:
	var raw: String = str(current_doc.get("body", ""))
	if raw.is_empty():
		return
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(raw)

func _rebuild_see_also(topics_val: Variant) -> void:
	for child: Node in see_also_flow.get_children():
		see_also_flow.remove_child(child)
		child.queue_free()
	var list: PackedStringArray = PackedStringArray()
	if topics_val is PackedStringArray:
		list = topics_val
	elif topics_val is Array:
		for t: Variant in (topics_val as Array):
			list.append(str(t))
	see_also_box.visible = not list.is_empty()
	for topic: String in list:
		var chip := Button.new()
		HudStyle.bare_button(chip, topic, HudStyle.TINY_SIZE)
		HudStyle.tint(chip, &"accent")
		chip.tooltip_text = "Look up help on %s" % topic
		chip.pressed.connect(_emit_topic.bind(topic))
		see_also_flow.add_child(chip)

func _emit_topic(topic: String) -> void:
	topic_clicked.emit(topic)

func _on_meta_clicked(meta: Variant) -> void:
	var word: String = str(meta)
	if word.begins_with("help:"):
		topic_clicked.emit(word.substr(5))

func repaint() -> void:
	HudStyle.tint(doc_title, &"title")
	HudStyle.tint(doc_meta, &"text_dim")
	HudStyle.tint(find_status, &"text_dim")
	body_label.add_theme_color_override("default_color", HudStyle.ink(body_label, &"text"))
	HudStyle.tint(pager_label, &"warning")
	if not find_query.strip_edges().is_empty():
		_render_body()

static func sort_posts(raw: Array[Dictionary], newest_first: bool) -> Array[Dictionary]:
	if not newest_first or raw.size() < 2:
		return raw
	if int(raw[0].get("number", 0)) < int(raw[-1].get("number", 0)):
		var rev: Array[Dictionary] = []
		for i: int in range(raw.size() - 1, -1, -1):
			rev.append(raw[i])
		return rev
	return raw

static func index_of_post(posts: Array[Dictionary], target_num: int) -> int:
	if target_num <= 0:
		return -1
	for i: int in range(posts.size()):
		if int(posts[i].get("number", -1)) == target_num:
			return i
	return -1

static func post_tooltip(row: Dictionary, unread: bool, kept: bool, archived: bool, seen: bool) -> String:
	var parts: PackedStringArray = []
	var author: String = str(row.get("author", "")).strip_edges()
	if not author.is_empty():
		parts.append(author)
	var date_text: String = str(row.get("date", "")).strip_edges()
	if not date_text.is_empty():
		parts.append(date_text)
	if unread:
		parts.append("unread")
	if kept:
		parts.append("kept")
	if archived:
		parts.append("archived")
	elif seen:
		parts.append("seen")
	return " · ".join(parts)

static func build_post_button(row: Dictionary, selected_post: int) -> Button:
	var num: int = int(row.get("number", 0))
	var unread: bool = bool(row.get("unread", false))
	var archived: bool = bool(row.get("archived", false))
	var kept: bool = bool(row.get("kept", false))
	var seen: bool = bool(row.get("seen", false))
	var marker: String = "* " if unread else ("# " if kept else ("− " if archived else ""))
	var indent_prefix: String = "  ↳ " if int(row.get("indent", 0)) > 0 else ""
	var is_sel: bool = num == selected_post
	var btn := Button.new()
	HudStyle.window_button(btn, "%s%s#%d %s" % [indent_prefix, marker, num, str(row.get("title", ""))], &"primary" if is_sel else &"")
	if (archived or (seen and not unread)) and not is_sel:
		HudStyle.tint(btn, &"text_dim")
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.tooltip_text = post_tooltip(row, unread, kept, archived, seen)
	return btn

static func step_post_target(posts: Array[Dictionary], selected_post: int, delta: int) -> int:
	var idx: int = index_of_post(posts, selected_post)
	if idx >= 0:
		var next_idx: int = idx + delta
		if next_idx >= 0 and next_idx < posts.size():
			return int(posts[next_idx].get("number", 0))
		return -1
	if selected_post > 0:
		var next_num: int = maxi(1, selected_post + delta)
		if next_num != selected_post:
			return next_num
	return -1

static func sync_pane_nav(target_pane: ReaderPane, posts: Array[Dictionary], selected_post: int) -> void:
	if selected_post <= 0:
		target_pane.set_post_nav(false, false, false, "")
		return
	var idx: int = index_of_post(posts, selected_post)
	if idx >= 0:
		target_pane.set_post_nav(true, idx > 0, idx < posts.size() - 1, "Post %d of %d" % [idx + 1, posts.size()])
	else:
		target_pane.set_post_nav(true, selected_post > 1, true, "#%d" % selected_post)

static func scroll_if_ancestor(scroll: ScrollContainer, control: Control) -> void:
	if is_instance_valid(scroll) and is_instance_valid(control) and scroll.is_ancestor_of(control):
		scroll.ensure_control_visible(control)
