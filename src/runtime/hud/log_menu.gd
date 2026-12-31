class_name LogMenu
extends PopupMenu

const EDIT_FATE: int = 1
const COPY: int = 2
const CONTEXT_ACTION: int = 3
const QUICK_GAG: int = 4
const QUICK_HIGHLIGHT: int = 5
const SET_LEVEL: int = 6
const LEVELS: int = 10

var edit_fate: Callable
var copy_line: Callable
var open_link: Callable
var quick_gag: Callable
var quick_highlight: Callable
var set_level: Callable
var level_menu := PopupMenu.new()
var entry: Dictionary = {}
var _context_kind: String = ""
var _context_payload: String = ""

func _init() -> void:
	name = "LogMenu"
	id_pressed.connect(choose)
	level_menu.name = "Levels"
	for level: int in range(LEVELS + 1):
		level_menu.add_radio_check_item("0 · hidden" if level == 0 else str(level), level)
	level_menu.id_pressed.connect(choose_level)
	add_child(level_menu)

static func _is_alpha(ch: String) -> bool:
	var c: int = ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122)

static func _is_alnum(ch: String) -> bool:
	var c: int = ch.unicode_at(0)
	return _is_alpha(ch) or (c >= 48 and c <= 57) or ch == "'" or ch == "-"

static func _has_word(text: String, word: String) -> bool:
	var start: int = 0
	while true:
		var idx: int = text.find(word, start)
		if idx < 0:
			return false
		var left_ok: bool = idx == 0 or not _is_alnum(text.substr(idx - 1, 1))
		var right_ok: bool = idx + word.length() >= text.length() or not _is_alnum(text.substr(idx + word.length(), 1))
		if left_ok and right_ok:
			return true
		start = idx + 1
	return false

static func _extract_tell_speaker(text: String) -> String:
	var star: int = text.find("*")
	if star >= 0 and star + 2 < text.length() and _is_alpha(text.substr(star + 1, 1)):
		var end_star: int = text.find("*", star + 2)
		if end_star > star + 1 and end_star - star - 1 <= 20:
			var valid: bool = true
			for k: int in range(star + 1, end_star):
				if not _is_alnum(text.substr(k, 1)):
					valid = false
					break
			if valid:
				return text.substr(star + 1, end_star - star - 1)
	var sp: int = text.find(" tells ")
	if sp > 0 and sp <= 20 and _is_alpha(text.substr(0, 1)):
		var head: String = text.left(sp)
		var valid: bool = true
		for k: int in range(head.length()):
			if not _is_alnum(head.substr(k, 1)):
				valid = false
				break
		if valid:
			return head
	return ""

static func detect_context(plain: String) -> Array:
	var text: String = plain.strip_edges()
	if text.is_empty():
		return []
	if "News of Arda" in text:
		return ["Open News of Arda", "reader", "news"]
	if text.begins_with("· viewed:") or "· viewed:" in text:
		return ["Open Viewed", "reader", ConsolePanel.viewed_target(text)]
	var low: String = text.to_lower()
	if _has_word(text, "Justice") and ("unread" in low or "post" in low or "board" in low or "new" in low):
		return ["Open Justice", "reader", "justice"]
	if _has_word(text, "FAQ"):
		return ["Open FAQ", "reader", "faq"]
	var speaker: String = _extract_tell_speaker(text)
	if not speaker.is_empty():
		return ["Tell %s…" % speaker, "tell", speaker]
	return []

func fill(on_entry: Dictionary) -> void:
	entry = on_entry
	_context_kind = ""
	_context_payload = ""
	clear()
	if entry.is_empty():
		return
	var plain: String = str(entry.get("plain", entry.get("text", ""))).strip_edges()
	add_item("Copy line", COPY)
	var ctx: Array = detect_context(plain)
	if not ctx.is_empty() and open_link.is_valid():
		_context_kind = str(ctx[1])
		_context_payload = str(ctx[2])
		add_item(str(ctx[0]), CONTEXT_ACTION)
	var local_line: bool = bool(entry.get("local", false))
	var has_rules: bool = edit_fate.is_valid() or (not local_line and (quick_gag.is_valid() or quick_highlight.is_valid() or set_level.is_valid()))
	if has_rules:
		add_separator("")
		if edit_fate.is_valid():
			add_item("Edit Line Fate…", EDIT_FATE)
		if not local_line and set_level.is_valid():
			add_submenu_node_item("Set level", level_menu, SET_LEVEL)
			for level: int in range(LEVELS + 1):
				level_menu.set_item_checked(level, level == TypedRead.int_of(entry, "priority", -1))
		if not local_line and quick_gag.is_valid():
			add_item("Quick Gag line", QUICK_GAG)
		if not local_line and quick_highlight.is_valid():
			add_item("Quick Highlight line", QUICK_HIGHLIGHT)

func open_at(on_entry: Dictionary, at: Vector2) -> void:
	fill(on_entry)
	if item_count == 0:
		return
	popup(Rect2i(Vector2i(at), Vector2i.ZERO))

func choose_level(level: int) -> void:
	if set_level.is_valid():
		set_level.call(entry, level)

func choose(id: int) -> void:
	var plain: String = str(entry.get("plain", entry.get("text", ""))).strip_edges()
	match id:
		COPY:
			if copy_line.is_valid():
				copy_line.call(plain)
			elif not plain.is_empty():
				DisplayServer.clipboard_set(plain)
		CONTEXT_ACTION:
			if open_link.is_valid() and not _context_kind.is_empty():
				open_link.call(_context_kind, _context_payload)
		EDIT_FATE:
			if edit_fate.is_valid():
				edit_fate.call(entry)
		QUICK_GAG:
			if quick_gag.is_valid():
				quick_gag.call(entry)
		QUICK_HIGHLIGHT:
			if quick_highlight.is_valid():
				quick_highlight.call(entry)
