class_name JournalPage
extends Node

signal status_changed

const TABS: PackedStringArray = ["quests", "achievements"]
const EMPTY_TEXT: Dictionary[String, String] = {
	"quests": "No quests recorded yet.",
	"achievements": "No achievements recorded yet.",
}

var search_input := LineEdit.new()
var body_pane := VBoxContainer.new()
var view := RichTextLabel.new()
var copy_button := Button.new()

var active_tab: String = "quests"

var _lines: Dictionary[String, PackedStringArray] = {
	"quests": PackedStringArray(),
	"achievements": PackedStringArray(),
}
var _queries: Dictionary[String, String] = {
	"quests": "",
	"achievements": "",
}
var _scrolls: Dictionary[String, float] = {
	"quests": 0.0,
	"achievements": 0.0,
}
var _asking: Dictionary[String, bool] = {}
var _match_count: int = 0
var _blocked_reason: String = ""

func _init() -> void:
	name = "JournalPage"

	search_input.name = "JournalSearch"
	search_input.placeholder_text = "Find in this journal…"
	search_input.clear_button_enabled = true
	search_input.custom_minimum_size.y = 32.0
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.text_changed.connect(_on_search_changed)

	body_pane.name = "JournalBody"
	body_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL

	view.name = "JournalOutput"
	view.bbcode_enabled = true
	view.selection_enabled = true
	view.scroll_active = true
	view.fit_content = false
	view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(220.0, 224.0)
	view.add_theme_font_size_override("normal_font_size", HudStyle.WINDOW_BODY_SIZE)
	view.add_theme_font_override("normal_font", ShippedFonts.BOOK)
	body_pane.add_child(view)

	HudStyle.window_button(copy_button, "Copy")
	copy_button.name = "CopyJournal"
	copy_button.tooltip_text = "Copy journal text to clipboard"
	copy_button.disabled = true
	copy_button.pressed.connect(_on_copy_pressed)

	repaint()
	_rebuild()

func mount(shell: WindowShell) -> void:
	shell.set_controls(search_input, [])
	shell.set_body_single(body_pane)
	shell.set_footer_hint("")
	shell.set_footer_actions([copy_button])
	shell.set_status(status_text())

func set_tab(tab: String) -> void:
	if tab not in TABS:
		return
	_save_tab_state()
	active_tab = tab
	var saved_query: String = TypedRead.text(_queries, tab)
	if search_input.text != saved_query:
		search_input.text = saved_query
		search_input.caret_column = saved_query.length()
	_rebuild()
	var bar: VScrollBar = view.get_v_scroll_bar()
	if bar != null:
		bar.value = TypedRead.num(_scrolls, tab, 0.0)
	status_changed.emit()

func set_lines(tab: String, lines: PackedStringArray) -> void:
	if tab not in TABS:
		return
	_lines[tab] = lines.duplicate()
	if tab == active_tab:
		_rebuild()
		status_changed.emit()

func set_asking(tab: String, on: bool) -> void:
	_asking[tab] = on
	if tab == active_tab:
		_rebuild()
		status_changed.emit()

func set_blocked_reason(reason: String) -> void:
	_blocked_reason = reason
	status_changed.emit()

func clear_all() -> void:
	for tab: String in TABS:
		_lines[tab] = PackedStringArray()
		_queries[tab] = ""
		_scrolls[tab] = 0.0
	_asking.clear()
	_blocked_reason = ""
	search_input.text = ""
	_rebuild()
	status_changed.emit()

func raw_text(tab: String = "") -> String:
	var key: String = active_tab if tab.is_empty() else tab
	var lines: PackedStringArray = _lines.get(key, PackedStringArray())
	return "\n".join(lines)

func match_count() -> int:
	return _match_count

func status_text() -> String:
	if not _blocked_reason.is_empty():
		return _blocked_reason
	if TypedRead.flag(_asking, active_tab):
		return PeoplePage.ASKING
	var query: String = search_input.text.strip_edges()
	var lines: PackedStringArray = _lines.get(active_tab, PackedStringArray())
	if lines.is_empty():
		return ""
	if not query.is_empty():
		if _match_count == 0:
			return "No matches"
		return "1 match" if _match_count == 1 else "%d matches" % _match_count
	return "%d lines" % lines.size()

func repaint() -> void:
	view.add_theme_color_override("default_color", HudStyle.ink(view, &"text"))
	_rebuild()

func _exit_tree() -> void:
	dispose()

func dispose() -> void:
	for node: Control in [search_input, body_pane, copy_button]:
		if is_instance_valid(node) and node.get_parent() == null:
			node.queue_free()

func _save_tab_state() -> void:
	_queries[active_tab] = search_input.text
	var bar: VScrollBar = view.get_v_scroll_bar()
	if bar != null:
		_scrolls[active_tab] = bar.value

func _rebuild() -> void:
	var lines: PackedStringArray = _lines.get(active_tab, PackedStringArray())
	var asking_now: bool = TypedRead.flag(_asking, active_tab)
	copy_button.disabled = lines.is_empty()
	_match_count = 0
	if lines.is_empty():
		var fallback: String = PeoplePage.ASKING if asking_now else TypedRead.text(EMPTY_TEXT, active_tab)
		view.text = AnsiText.escape(fallback)
		return
	var joined: String = "\n".join(lines)
	var query: String = search_input.text.strip_edges()
	if query.is_empty():
		view.text = AnsiText.escape(joined)
		return
	view.text = _highlight_matches(joined, query)

func _highlight_matches(plain: String, query: String) -> String:
	var lower_plain: String = plain.to_lower()
	var lower_query: String = query.to_lower()
	var step: int = lower_query.length()
	if step <= 0:
		return AnsiText.escape(plain)
	var bg_hex: String = HudStyle.ink(view, &"row_picked").to_html(false)
	var out: String = ""
	var cursor: int = 0
	while cursor < plain.length():
		var found: int = lower_plain.find(lower_query, cursor)
		if found < 0:
			out += AnsiText.escape(plain.substr(cursor))
			break
		if found > cursor:
			out += AnsiText.escape(plain.substr(cursor, found - cursor))
		out += "[bgcolor=#%s]%s[/bgcolor]" % [bg_hex, AnsiText.escape(plain.substr(found, step))]
		_match_count += 1
		cursor = found + step
	return out

func _on_search_changed(value: String) -> void:
	_queries[active_tab] = value
	_rebuild()
	status_changed.emit()

func _on_copy_pressed() -> void:
	var words: String = raw_text()
	if not words.is_empty() and ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(words)
