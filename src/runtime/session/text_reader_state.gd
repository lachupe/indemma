class_name TextReaderState
extends Node

signal global_unread_changed(counts: Dictionary)
signal login_unread_noticed(summary: String, counts: Dictionary, primary_board: String)
signal document_opened(scope: String, doc: Dictionary)
signal document_updated(scope: String, doc: Dictionary)
signal board_list_updated(scope: String, section: String, posts: Array[Dictionary], board_title: String)
signal pager_changed(active: bool, prompt: String, pct: int, narrow: bool)
signal room_board_changed(available: bool, label: String, target: String, kind: String)

const GLOBAL_BOARDS: PackedStringArray = ["news", "justice", "faq"]
const GLOBAL_TITLES: Dictionary = {
	"news": "News of Arda",
	"justice": "Justice",
	"faq": "FAQ",
	"help": "Help",
	"viewed": "Viewed & Maps",
}
const SCOPE_GLOBAL: String = "global"
const SCOPE_ROOM: String = "room"
const MAX_GLOBAL_DOCS: int = 80
const MAX_ROOM_DOCS: int = 40
const BOARD_KEYWORDS: PackedStringArray = ["board", "bulletin", "notice", "message"]
const SIGN_KEYWORDS: PackedStringArray = ["sign", "signpost", "plaque", "slate"]
const MAIL_KEYWORDS: PackedStringArray = ["mailbox", "letterbox", "mail"]

var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall

var global_unread: Dictionary = {"news": 0, "justice": 0, "faq": 0}
var global_posts: Dictionary = {"news": [], "justice": [], "faq": []}
var global_docs: Array[Dictionary] = []
var room_posts: Array[Dictionary] = []
var room_docs: Array[Dictionary] = []
var room_board_title: String = "Room Board"
var room_fixture: Dictionary = {"available": false, "label": "", "target": "", "kind": ""}

var pager_active: bool = false
var pager_prompt: String = ""
var pager_pct: int = -1
var pager_narrow: bool = false
var pager_scope: String = SCOPE_GLOBAL
var pager_section: String = ""
var pager_kind: String = "doc"
var global_list_meta: Dictionary = _default_global_list_meta()
var room_list_meta: Dictionary = _default_list_meta("unread", "Unread")

var _login_noticed: bool = false
var _in_unread_block: bool = false
var _unread_dirty: bool = false
var _pending_scope: String = SCOPE_GLOBAL
var _pending_section: String = "viewed"
var _pending_title: String = ""
var _pending_post_number: int = -1
var _pending_list_mode: String = "unread"
var _pending_list_label: String = "Unread"
var _capturing_mode: String = ""
var _capture_lines: PackedStringArray = []
var _list_stream_started: bool = false
var _active_doc_id: String = ""
var _serial: int = 0

func _init() -> void:
	name = "TextReaderState"

func forget() -> void:
	var had_unread: bool = total_global_unread() > 0
	var was_paging: bool = pager_active
	var had_room: bool = bool(room_fixture.get("available", false))
	global_unread = {"news": 0, "justice": 0, "faq": 0}
	global_posts = {"news": [], "justice": [], "faq": []}
	global_docs.clear()
	room_posts.clear()
	room_docs.clear()
	room_board_title = "Room Board"
	room_fixture = {"available": false, "label": "", "target": "", "kind": ""}
	pager_active = false
	pager_prompt = ""
	pager_pct = -1
	pager_narrow = false
	pager_scope = SCOPE_GLOBAL
	pager_section = ""
	pager_kind = "doc"
	global_list_meta = _default_global_list_meta()
	room_list_meta = _default_list_meta("unread", "Unread")
	_login_noticed = false
	_in_unread_block = false
	_unread_dirty = false
	_pending_scope = SCOPE_GLOBAL
	_pending_section = "viewed"
	_pending_title = ""
	_pending_post_number = -1
	_pending_list_mode = "unread"
	_pending_list_label = "Unread"
	_capturing_mode = ""
	_capture_lines.clear()
	_list_stream_started = false
	_active_doc_id = ""
	if had_unread:
		global_unread_changed.emit(global_unread.duplicate())
	if was_paging:
		pager_changed.emit(false, "", -1, false)
	if had_room:
		room_board_changed.emit(false, "", "", "")

func total_global_unread() -> int:
	return int(global_unread.get("news", 0)) + int(global_unread.get("justice", 0)) + int(global_unread.get("faq", 0))

func first_unread_board() -> String:
	for board: String in GLOBAL_BOARDS:
		if int(global_unread.get(board, 0)) > 0:
			return board
	return "news"

func format_unread_summary() -> String:
	var parts: PackedStringArray = []
	for board: String in GLOBAL_BOARDS:
		var count: int = int(global_unread.get(board, 0))
		if count > 0:
			parts.append("%s (%d)" % [str(GLOBAL_TITLES.get(board, board.capitalize())), count])
	if parts.is_empty():
		return ""
	return "Unread: " + " · ".join(parts)

func refresh_command_for_room() -> String:
	if not bool(room_fixture.get("available", false)):
		return ""
	var kind: String = str(room_fixture.get("kind", ""))
	var target: String = str(room_fixture.get("target", "board"))
	if kind == "mailbox":
		return "check"
	if kind == "sign":
		return "read " + (target if not target.is_empty() else "sign")
	return "look " + (target if not target.is_empty() else "board")

func note_command(raw_command: String) -> void:
	var cmd: String = raw_command.strip_edges()
	var lower: String = cmd.to_lower()
	if lower.is_empty() and pager_active:
		_capture_lines.clear()
		return
	if pager_active and (lower == "q" or lower == "quit"):
		if _capturing_mode == "board_list":
			_finish_list_meta_on_quit()
		_end_pager()
		_capturing_mode = ""
		_list_stream_started = false
		_capture_lines.clear()
		return
	if pager_active and (lower == "b" or lower == "back" or lower == "r" or lower == "redisp" or lower == "redisplay"):
		_capture_lines.clear()
		return
	var words: PackedStringArray = lower.split(" ", false)
	if words.is_empty():
		return
	var head: String = words[0]
	var rest: String = cmd.substr(cmd.find(" ") + 1).strip_edges() if cmd.find(" ") >= 0 else ""
	if head in GLOBAL_BOARDS:
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = head
		_active_doc_id = ""
		_capture_lines.clear()
		_list_stream_started = false
		if words.size() == 1 or words[1] in ["list", "ls", "unread"]:
			_pending_list_mode = "unread"
			_pending_list_label = "Unread"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_capturing_mode = "board_list"
		elif words[1] == "tail":
			_pending_list_mode = "tail"
			_pending_list_label = "Recent (%s)" % words[2] if (words.size() >= 3 and words[2].is_valid_int()) else "Recent"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_capturing_mode = "board_list"
		elif words[1] in ["all", "whole"]:
			_pending_list_mode = "all"
			_pending_list_label = "All"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_capturing_mode = "board_list"
		elif words[1] == "search":
			var search_pos: int = cmd.to_lower().find("search")
			var search_q: String = cmd.substr(search_pos + 6).strip_edges() if search_pos >= 0 else ""
			_pending_list_mode = "search"
			_pending_list_label = "Search: %s" % search_q if not search_q.is_empty() else "Search"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_capturing_mode = "board_list"
		elif words[1] in ["catchup", "reset"]:
			_pending_post_number = -1
			_capturing_mode = ""
			if words[1] == "catchup" and words.size() == 2 and int(global_unread.get(head, 0)) > 0:
				global_unread[head] = 0
				global_unread_changed.emit(global_unread.duplicate())
		else:
			var post_ref: String = rest
			if words[1] in ["read", "view"] and words.size() >= 3:
				post_ref = " ".join(words.slice(2))
			elif words[1] == "next":
				post_ref = "Next unread"
			_pending_post_number = int(post_ref) if post_ref.is_valid_int() else -1
			_pending_title = _resolve_post_title(SCOPE_GLOBAL, head, post_ref)
			_capturing_mode = "doc"
		return
	if head == "help" or head == "?":
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "help"
		_pending_title = "Help: " + rest if not rest.is_empty() else "Help"
		_pending_post_number = -1
		_active_doc_id = ""
		_capturing_mode = "doc"
		_list_stream_started = false
		_capture_lines.clear()
		return
	if head == "check":
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_ROOM
		_pending_section = "mailbox"
		_pending_title = "Mailbox"
		_pending_list_mode = "unread"
		_pending_list_label = "Inbox"
		_pending_post_number = -1
		_active_doc_id = ""
		_capturing_mode = "board_list"
		_list_stream_started = false
		_capture_lines.clear()
		return
	if head == "tail":
		if pager_active:
			_end_pager()
		var is_mail: bool = str(room_fixture.get("kind", "")) == "mailbox"
		_pending_scope = SCOPE_ROOM
		_pending_section = "mailbox" if is_mail else "board"
		_pending_title = str(room_fixture.get("label", "Mailbox" if is_mail else "Room Board"))
		_pending_list_mode = "tail"
		_pending_list_label = "Recent (%s)" % words[1] if (words.size() >= 2 and words[1].is_valid_int()) else "Recent"
		_pending_post_number = -1
		_active_doc_id = ""
		_capturing_mode = "board_list"
		_list_stream_started = false
		_capture_lines.clear()
		return
	if head == "search" and words.size() >= 2 and (_matches_any(words, BOARD_KEYWORDS) or bool(room_fixture.get("available", false))):
		if pager_active:
			_end_pager()
		var room_query: String = rest
		if words.size() >= 3 and _matches_any(PackedStringArray([words[1]]), BOARD_KEYWORDS):
			var sp_idx: int = rest.find(" ")
			room_query = rest.substr(sp_idx + 1).strip_edges() if sp_idx >= 0 else rest
		_pending_scope = SCOPE_ROOM
		_pending_section = "board"
		_pending_title = str(room_fixture.get("label", "Room Board"))
		_pending_list_mode = "search"
		_pending_list_label = "Search: %s" % room_query if not room_query.is_empty() else "Search"
		_pending_post_number = -1
		_active_doc_id = ""
		_capturing_mode = "board_list"
		_list_stream_started = false
		_capture_lines.clear()
		return
	if head == "look" or head == "l" or head == "examine" or head == "ex" or head == "exa":
		if _matches_any(words, BOARD_KEYWORDS):
			if pager_active:
				_end_pager()
			_pending_scope = SCOPE_ROOM
			_pending_section = "board"
			_pending_title = str(room_fixture.get("label", "Room Board"))
			_pending_list_mode = "all" if ("whole" in words or "all" in words) else "unread"
			_pending_list_label = "All" if _pending_list_mode == "all" else "Unread"
			_pending_post_number = -1
			_active_doc_id = ""
			_capturing_mode = "board_list"
			_list_stream_started = false
			_capture_lines.clear()
		elif _matches_any(words, SIGN_KEYWORDS):
			if pager_active:
				_end_pager()
			_pending_scope = SCOPE_ROOM
			_pending_section = "sign"
			_pending_title = rest.capitalize()
			_pending_post_number = -1
			_active_doc_id = ""
			_capturing_mode = "doc"
			_list_stream_started = false
			_capture_lines.clear()
		elif _matches_any(words, MAIL_KEYWORDS):
			if pager_active:
				_end_pager()
			_pending_scope = SCOPE_ROOM
			_pending_section = "mailbox"
			_pending_title = "Mailbox"
			_pending_list_mode = "sent" if "sent" in words else "unread"
			_pending_list_label = "Sent" if "sent" in words else "Inbox"
			_pending_post_number = -1
			_active_doc_id = ""
			_capturing_mode = "board_list"
			_list_stream_started = false
			_capture_lines.clear()
		return
	if head == "read":
		if pager_active:
			_end_pager()
		if rest.is_valid_int():
			_pending_post_number = int(rest)
			if _pending_section in GLOBAL_BOARDS and _pending_scope == SCOPE_GLOBAL:
				_pending_title = _resolve_post_title(SCOPE_GLOBAL, _pending_section, rest)
			else:
				_pending_scope = SCOPE_ROOM
				if _pending_section != "mailbox":
					_pending_section = "board"
				_pending_title = _resolve_post_title(SCOPE_ROOM, _pending_section, rest)
		else:
			_pending_post_number = -1
			_pending_scope = SCOPE_ROOM
			_pending_section = "sign"
			_pending_title = rest.capitalize() if not rest.is_empty() else "Reading"
		_active_doc_id = ""
		_capturing_mode = "doc"
		_list_stream_started = false
		_capture_lines.clear()
		return
	if head == "view" and words.size() > 1:
		if _pending_scope != SCOPE_ROOM:
			_pending_scope = SCOPE_GLOBAL
			_pending_section = "viewed"
		_pending_post_number = int(rest) if rest.is_valid_int() else -1
		_pending_title = rest
		_capture_lines.clear()
		return
	if head == "locate" or (head == "cast" or head == "c") and lower.contains("locate"):
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "viewed"

func on_viewed(title: String, text: String) -> void:
	var clean_title: String = title.strip_edges()
	var body: String = AnsiText.strip(text).replace("\r", "")
	var scope: String = _infer_viewed_scope(clean_title)
	var section: String = _infer_viewed_section(clean_title, scope)
	var post_num: int = _pending_post_number
	_pending_post_number = -1
	var doc: Dictionary = _make_doc(scope, section, clean_title if not clean_title.is_empty() else "Viewed text", body, "view", false, post_num)
	_store_doc(scope, doc)
	_capturing_mode = ""
	_capture_lines.clear()
	_list_stream_started = false
	_end_pager()
	document_opened.emit(scope, doc)

func add_map_disc(title: String, disc_text: String) -> Dictionary:
	var clean_title: String = title.strip_edges() if not title.strip_edges().is_empty() else "Locate Vision"
	var clean_body: String = AnsiText.strip(disc_text).replace("\r", "")
	var doc: Dictionary = _make_doc(SCOPE_GLOBAL, "viewed", clean_title, clean_body, "locate", false)
	doc["mono"] = true
	_store_doc(SCOPE_GLOBAL, doc)
	document_opened.emit(SCOPE_GLOBAL, doc)
	return doc

func docs_for(scope: String, section: String = "") -> Array[Dictionary]:
	var pool: Array[Dictionary] = room_docs if scope == SCOPE_ROOM else global_docs
	if section.is_empty():
		return pool.duplicate()
	var out: Array[Dictionary] = []
	for doc: Dictionary in pool:
		if str(doc.get("section", "")) == section:
			out.append(doc)
	return out

func posts_for(scope: String, section: String = "") -> Array[Dictionary]:
	if scope == SCOPE_ROOM:
		return room_posts.duplicate()
	var list: Variant = global_posts.get(section, [])
	if list is Array:
		var out: Array[Dictionary] = []
		for item: Variant in (list as Array):
			if item is Dictionary:
				out.append(item)
		return out
	return []

func list_meta_for(scope: String, section: String = "") -> Dictionary:
	if scope == SCOPE_ROOM:
		return room_list_meta.duplicate()
	var entry: Variant = global_list_meta.get(section, null)
	if entry is Dictionary:
		return (entry as Dictionary).duplicate()
	return _default_list_meta("unread", "Unread")

func update_room_fixtures(objects: GroundItems) -> void:
	var next: Dictionary = {"available": false, "label": "", "target": "", "kind": ""}
	if objects != null:
		for obj: Dictionary in objects.objects:
			if objects.fixed != null and not objects.fixed.is_fixed(obj):
				continue
			var label: String = GroundItems.shown_name(obj)
			var kind_entry: Dictionary = objects.fixed.kind_named(label) if objects.fixed != null else {}
			var kind_name: String = str(kind_entry.get("kind", ""))
			if kind_name in ["notice board", "mailbox", "sign"]:
				var target: String = _keyword_for_fixture(label, kind_name)
				next = {"available": true, "label": label, "target": target, "kind": kind_name}
				break
		if not bool(next["available"]) and objects.fixed != null:
			for label: String in objects.items:
				var kind_entry: Dictionary = objects.fixed.kind_named(label)
				var kind_name: String = str(kind_entry.get("kind", ""))
				if kind_name in ["notice board", "mailbox", "sign"]:
					var target: String = _keyword_for_fixture(label, kind_name)
					next = {"available": true, "label": label, "target": target, "kind": kind_name}
					break
	if next != room_fixture:
		room_fixture = next
		room_board_changed.emit(bool(next["available"]), str(next["label"]), str(next["target"]), str(next["kind"]))

func feed_terminal(text: String, go_ahead: bool = false) -> void:
	var clean: String = AnsiText.strip(text).replace("\r", "")
	if clean.is_empty() and not go_ahead:
		return
	var raw_lines: PackedStringArray = clean.split("\n", true)
	var saw_pager_prompt: bool = false
	for raw_line: String in raw_lines:
		var line: String = raw_line
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			if _in_unread_block:
				_flush_unread_block()
			elif _capturing_mode == "doc" or pager_active:
				_capture_lines.append("")
			continue
		var lower: String = trimmed.to_lower()
		if _try_consume_unread_line(lower):
			continue
		var pager_info: Dictionary = parse_pager_line(trimmed)
		if bool(pager_info.get("active", false)):
			saw_pager_prompt = true
			_on_pager_prompt(pager_info)
			continue
		if _looks_like_prompt(trimmed):
			_finish_capture_on_prompt()
			continue
		if _capturing_mode == "board_list" or _capturing_mode == "doc" or pager_active:
			_capture_lines.append(line)
	if go_ahead:
		if _in_unread_block:
			_flush_unread_block()
		var can_finish_on_ga: bool = not pager_active or (not saw_pager_prompt and not _capture_lines.is_empty())
		if can_finish_on_ga and (_capturing_mode == "board_list" or _capturing_mode == "doc" or not _active_doc_id.is_empty()):
			_finish_capture_on_prompt()

func _try_consume_unread_line(lower: String) -> bool:
	if lower.contains("unread messages:") or lower.contains("you have unread messages"):
		_in_unread_block = true
		_parse_unread_counts_in_line(lower)
		return true
	if _in_unread_block:
		if _parse_unread_counts_in_line(lower):
			return true
		_flush_unread_block()
		return false
	if lower.contains("unread") and (lower.contains("news") or lower.contains("justice") or lower.contains("faq")):
		if _parse_unread_counts_in_line(lower):
			_flush_unread_block()
			return true
	return false

func _parse_unread_counts_in_line(lower: String) -> bool:
	var matched: bool = false
	for board: String in GLOBAL_BOARDS:
		var key: String = "news of arda" if board == "news" else board
		var idx: int = lower.find(key)
		if idx < 0 and board == "news":
			idx = lower.find("news")
		if idx < 0:
			continue
		var num: int = _first_int_near(lower, idx)
		if num >= 0:
			if int(global_unread.get(board, 0)) != num:
				global_unread[board] = num
				_unread_dirty = true
			matched = true
	return matched

func _flush_unread_block() -> void:
	_in_unread_block = false
	if _unread_dirty:
		_unread_dirty = false
		global_unread_changed.emit(global_unread.duplicate())
	if total_global_unread() > 0 and not _login_noticed:
		_login_noticed = true
		login_unread_noticed.emit(format_unread_summary(), global_unread.duplicate(), first_unread_board())

func _on_pager_prompt(info: Dictionary) -> void:
	pager_scope = _pending_scope
	pager_section = _pending_section
	pager_kind = "board_list" if _capturing_mode == "board_list" else "doc"
	if _capturing_mode == "board_list":
		_commit_board_list(true)
		_capture_lines.clear()
	else:
		var chunk: String = _trimmed_capture_body()
		_capture_lines.clear()
		if not chunk.is_empty():
			if _active_doc_id.is_empty():
				var post_num: int = _pending_post_number
				_pending_post_number = -1
				var doc: Dictionary = _make_doc(_pending_scope, _pending_section,
					_pending_title if not _pending_title.is_empty() else "Paged Reading", chunk, "pager", true, post_num)
				_active_doc_id = str(doc["id"])
				_store_doc(_pending_scope, doc)
				document_opened.emit(_pending_scope, doc)
			else:
				var updated: Dictionary = _append_to_doc(_pending_scope, _active_doc_id, chunk, true)
				if not updated.is_empty():
					document_updated.emit(_pending_scope, updated)
	pager_active = true
	pager_prompt = str(info["prompt"])
	pager_pct = int(info["pct"])
	pager_narrow = bool(info["narrow"])
	pager_changed.emit(pager_active, pager_prompt, pager_pct, pager_narrow)

func _finish_capture_on_prompt() -> void:
	if pager_active:
		if _capturing_mode == "board_list":
			_commit_board_list(false)
			_capture_lines.clear()
			_list_stream_started = false
			_capturing_mode = ""
			_end_pager()
			return
		var tail: String = _trimmed_capture_body()
		_capture_lines.clear()
		if not tail.is_empty() and not _active_doc_id.is_empty():
			var updated: Dictionary = _append_to_doc(_pending_scope, _active_doc_id, tail, false)
			if not updated.is_empty():
				document_updated.emit(_pending_scope, updated)
		_end_pager()
		_capturing_mode = ""
		return
	if _capturing_mode == "board_list":
		_commit_board_list(false)
		_capturing_mode = ""
		_list_stream_started = false
		_capture_lines.clear()
		return
	if _capturing_mode == "doc":
		var body: String = _trimmed_capture_body()
		_capture_lines.clear()
		_capturing_mode = ""
		var post_num: int = _pending_post_number
		_pending_post_number = -1
		if body.is_empty():
			return
		var doc: Dictionary = _make_doc(_pending_scope, _pending_section,
			_pending_title if not _pending_title.is_empty() else "Captured Reading", body, "terminal", false, post_num)
		_store_doc(_pending_scope, doc)
		document_opened.emit(_pending_scope, doc)

func _end_pager() -> void:
	var was: bool = pager_active
	pager_active = false
	pager_prompt = ""
	pager_pct = -1
	pager_narrow = false
	pager_kind = "doc"
	_active_doc_id = ""
	if was:
		pager_changed.emit(false, "", -1, false)

func _finish_list_meta_on_quit() -> void:
	if _pending_scope == SCOPE_GLOBAL and _pending_section in GLOBAL_BOARDS:
		var meta: Dictionary = list_meta_for(SCOPE_GLOBAL, _pending_section)
		meta["paging"] = false
		global_list_meta[_pending_section] = meta
		board_list_updated.emit(SCOPE_GLOBAL, _pending_section, posts_for(SCOPE_GLOBAL, _pending_section), str(GLOBAL_TITLES.get(_pending_section, _pending_section.capitalize())))
	elif _pending_scope == SCOPE_ROOM:
		room_list_meta["paging"] = false
		board_list_updated.emit(SCOPE_ROOM, _pending_section, posts_for(SCOPE_ROOM), room_board_title)

func _commit_board_list(streaming: bool = false) -> void:
	var parsed_rows: Array[Dictionary] = []
	var seen_chunk: Dictionary = {}
	var header_title: String = _pending_title
	var info_lines: PackedStringArray = []
	for raw: String in _capture_lines:
		var clean_h: String = raw.strip_edges()
		if clean_h.is_empty():
			continue
		var parsed: Dictionary = parse_board_post_line(raw)
		if not parsed.is_empty():
			var num: int = int(parsed.get("number", -1))
			if not seen_chunk.has(num):
				seen_chunk[num] = true
				parsed_rows.append(parsed)
		else:
			info_lines.append(clean_h)
			if parsed_rows.is_empty() and clean_h.length() >= 4:
				var low_h: String = clean_h.to_lower()
				if not low_h.begins_with("there are ") and not low_h.begins_with("you see "):
					header_title = clean_h
	var merged: Array[Dictionary] = []
	if _list_stream_started:
		var seen_num: Dictionary = {}
		for row: Dictionary in posts_for(_pending_scope, _pending_section):
			seen_num[int(row.get("number", -1))] = true
			merged.append(row)
		for row: Dictionary in parsed_rows:
			var num: int = int(row.get("number", -1))
			if not seen_num.has(num):
				seen_num[num] = true
				merged.append(row)
	else:
		merged = parsed_rows
		_list_stream_started = true
	if streaming and merged.is_empty():
		return
	var empty_note: String = ""
	if not streaming and merged.is_empty():
		for note_line: String in info_lines:
			var low_n: String = note_line.to_lower()
			if low_n.contains("no ") or low_n.contains("none") or low_n.contains("nothing") or low_n.contains("empty"):
				empty_note = note_line
		if empty_note.is_empty() and not info_lines.is_empty():
			empty_note = info_lines[-1]
		if empty_note.is_empty():
			return
	var meta: Dictionary = _default_list_meta(_pending_list_mode, _pending_list_label)
	meta["paging"] = streaming
	meta["empty_note"] = empty_note
	if _pending_scope == SCOPE_GLOBAL and _pending_section in GLOBAL_BOARDS:
		global_posts[_pending_section] = merged
		global_list_meta[_pending_section] = meta
		if _pending_list_mode == "unread":
			var unread_count: int = 0
			for row: Dictionary in merged:
				if bool(row.get("unread", false)):
					unread_count += 1
			if unread_count > 0:
				if int(global_unread.get(_pending_section, 0)) != unread_count:
					global_unread[_pending_section] = unread_count
					global_unread_changed.emit(global_unread.duplicate())
			elif not streaming and merged.is_empty() and int(global_unread.get(_pending_section, 0)) != 0:
				global_unread[_pending_section] = 0
				global_unread_changed.emit(global_unread.duplicate())
		board_list_updated.emit(SCOPE_GLOBAL, _pending_section, merged, header_title)
	else:
		room_posts = merged
		if not (_list_stream_started and header_title == _pending_title and not room_board_title.is_empty()):
			room_board_title = header_title
		room_list_meta = meta
		board_list_updated.emit(SCOPE_ROOM, _pending_section, merged, room_board_title)

func _trimmed_capture_body() -> String:
	var lines: Array[String] = []
	for raw: String in _capture_lines:
		lines.append(raw)
	while not lines.is_empty() and lines[0].strip_edges().is_empty():
		lines.pop_front()
	while not lines.is_empty() and lines[-1].strip_edges().is_empty():
		lines.pop_back()
	return "\n".join(PackedStringArray(lines))

func _resolve_post_title(scope: String, section: String, post_ref: String) -> String:
	var clean_ref: String = post_ref.strip_edges()
	if clean_ref.is_valid_int():
		var target_num: int = int(clean_ref)
		for row: Dictionary in posts_for(scope, section):
			if int(row.get("number", -1)) == target_num:
				var subject: String = str(row.get("title", "")).strip_edges()
				if not subject.is_empty():
					return "#%d %s" % [target_num, subject]
	var board_name: String = room_board_title if scope == SCOPE_ROOM else str(GLOBAL_TITLES.get(section, section.capitalize()))
	return "%s #%s" % [board_name, clean_ref]

func _make_doc(scope: String, section: String, title: String, body: String, source: String, paged: bool, post_number: int = -1) -> Dictionary:
	_serial += 1
	return {
		"id": "doc-%d" % _serial,
		"scope": scope,
		"section": section,
		"title": title,
		"body": body,
		"mono": is_monospace_text(body),
		"source": source,
		"see_also": extract_see_also(body),
		"paged": paged,
		"post_number": post_number,
		"received": float(clock.call()) if clock.is_valid() else 0.0,
	}

static func _default_list_meta(mode: String, label: String) -> Dictionary:
	return {"mode": mode, "label": label, "paging": false, "empty_note": ""}

static func _default_global_list_meta() -> Dictionary:
	return {
		"news": _default_list_meta("unread", "Unread"),
		"justice": _default_list_meta("unread", "Unread"),
		"faq": _default_list_meta("unread", "Unread"),
	}

func _store_doc(scope: String, doc: Dictionary) -> void:
	var target_list: Array[Dictionary] = room_docs if scope == SCOPE_ROOM else global_docs
	target_list.push_front(doc)
	var cap: int = MAX_ROOM_DOCS if scope == SCOPE_ROOM else MAX_GLOBAL_DOCS
	while target_list.size() > cap:
		target_list.pop_back()

func _append_to_doc(scope: String, doc_id: String, chunk: String, still_paging: bool) -> Dictionary:
	var target_list: Array[Dictionary] = room_docs if scope == SCOPE_ROOM else global_docs
	for index: int in range(target_list.size()):
		if str(target_list[index].get("id", "")) == doc_id:
			var doc: Dictionary = target_list[index]
			var merged: String = str(doc.get("body", ""))
			if not merged.is_empty():
				merged += "\n"
			merged += chunk
			doc["body"] = merged
			doc["mono"] = bool(doc.get("mono", false)) or is_monospace_text(merged)
			doc["see_also"] = extract_see_also(merged)
			doc["paged"] = still_paging
			target_list[index] = doc
			return doc
	return {}

func _infer_viewed_scope(clean_title: String) -> String:
	if _pending_scope == SCOPE_ROOM and not _is_global_title(clean_title):
		return SCOPE_ROOM
	var lower: String = clean_title.to_lower()
	if lower.contains("mailbox") or lower.contains("letter") or lower.contains("signpost"):
		return SCOPE_ROOM
	return SCOPE_GLOBAL

func _infer_viewed_section(clean_title: String, scope: String) -> String:
	var lower: String = clean_title.to_lower()
	if scope == SCOPE_ROOM:
		if lower.contains("mail") or lower.contains("letter"):
			return "mailbox"
		if lower.contains("sign"):
			return "sign"
		return "board"
	for board: String in GLOBAL_BOARDS:
		if lower.contains(board):
			return board
	if lower.begins_with("help") or _pending_section == "help":
		return "help"
	return "viewed"

static func _is_global_title(clean_title: String) -> bool:
	var lower: String = clean_title.to_lower()
	if lower.begins_with("help"):
		return true
	for board: String in GLOBAL_BOARDS:
		if lower.contains(board):
			return true
	return false

static func _matches_any(words: PackedStringArray, keywords: PackedStringArray) -> bool:
	for word: String in words:
		for kw: String in keywords:
			if word.contains(kw):
				return true
	return false

static func _keyword_for_fixture(label: String, kind_name: String) -> String:
	var lower: String = label.to_lower()
	if kind_name == "mailbox":
		return "mailbox" if lower.contains("mailbox") else "letterbox"
	if kind_name == "sign":
		for kw: String in SIGN_KEYWORDS:
			if lower.contains(kw):
				return kw
		return "sign"
	return "board"

static func _looks_like_prompt(trimmed: String) -> bool:
	if trimmed.length() < 2 or trimmed.length() > 80:
		return false
	if not trimmed.ends_with(">"):
		return false
	return trimmed.find("HP:") >= 0 or trimmed.find("Mana:") >= 0 or trimmed.find("Move:") >= 0 \
		or trimmed.begins_with("o ") or trimmed.begins_with("* ") or trimmed.begins_with(")") or trimmed.begins_with("!")

static func _first_int_near(lower: String, from_idx: int) -> int:
	var tail: String = lower.substr(from_idx)
	var before: String = lower.left(from_idx)
	var forward: int = _extract_first_int(tail)
	if forward >= 0:
		return forward
	return _extract_last_int(before)

static func _extract_first_int(text: String) -> int:
	var digits: String = ""
	for i: int in range(text.length()):
		var ch: String = text[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		elif not digits.is_empty():
			return int(digits)
	return int(digits) if not digits.is_empty() else -1

static func _extract_last_int(text: String) -> int:
	var last: int = -1
	var digits: String = ""
	for i: int in range(text.length()):
		var ch: String = text[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		elif not digits.is_empty():
			last = int(digits)
			digits = ""
	if not digits.is_empty():
		last = int(digits)
	return last

static func parse_pager_line(line: String) -> Dictionary:
	var trimmed: String = line.strip_edges()
	if trimmed.is_empty():
		return {"active": false, "prompt": "", "pct": -1, "narrow": false}
	var is_banner: bool = trimmed.begins_with("*** ") and trimmed.ends_with(" ***") \
		and (trimmed.contains(":cont") or trimmed.contains(": continue") or trimmed.to_lower().contains("return"))
	var is_bracket: bool = trimmed.to_lower().begins_with("[press return to continue")
	if not is_banner and not is_bracket:
		return {"active": false, "prompt": "", "pct": -1, "narrow": false}
	var narrow: bool = trimmed.contains("Ret:cont")
	var pct: int = -1
	var pct_idx: int = trimmed.find("%")
	if pct_idx > 0:
		pct = _extract_last_int(trimmed.left(pct_idx))
	return {"active": true, "prompt": trimmed, "pct": pct, "narrow": narrow}

static func parse_board_post_line(line: String) -> Dictionary:
	var trimmed: String = line.strip_edges()
	if trimmed.is_empty():
		return {}
	var flags: String = ""
	var scan: String = trimmed
	if scan.begins_with("["):
		var close_br: int = scan.find("]")
		if close_br > 1:
			var inside: String = scan.substr(1, close_br - 1).strip_edges()
			while not inside.is_empty() and inside.right(1) in ["*", "+", "-", "#"]:
				var fch: String = inside.right(1)
				if not flags.contains(fch):
					flags = fch + flags
				inside = inside.left(-1).strip_edges()
			if inside.is_valid_int():
				scan = inside + flags + " : " + scan.substr(close_br + 1).strip_edges()
				flags = ""
	var digits: String = ""
	var idx: int = 0
	while idx < scan.length() and scan[idx] >= "0" and scan[idx] <= "9":
		digits += scan[idx]
		idx += 1
	if digits.is_empty() or digits.length() > 8 or int(digits) <= 0:
		return {}
	var after: String = scan.substr(idx)
	var body: String = ""
	var colon_idx: int = after.find(":")
	if colon_idx >= 0:
		var prefix: String = after.left(colon_idx)
		var flag_only: bool = true
		for pi: int in range(prefix.length()):
			var ch: String = prefix[pi]
			if ch in [" ", "\t"]:
				continue
			if ch in ["*", "+", "-", "#"]:
				if not flags.contains(ch):
					flags += ch
			else:
				flag_only = false
				break
		if flag_only:
			body = after.substr(colon_idx + 1).strip_edges()
	if body.is_empty():
		var lead: String = after.strip_edges()
		while not lead.is_empty() and lead[0] in ["*", "+", "#"]:
			var ch: String = lead[0]
			if not flags.contains(ch):
				flags += ch
			lead = lead.substr(1).strip_edges()
		if not (lead.begins_with(")") or lead.begins_with("-")):
			return {}
		body = lead.substr(1).strip_edges()
	var author: String = ""
	var date_text: String = ""
	var open_par: int = body.rfind("(")
	var close_par: int = body.rfind(")")
	var title_part: String = body
	if open_par >= 0 and close_par > open_par:
		author = body.substr(open_par + 1, close_par - open_par - 1).strip_edges()
		date_text = body.substr(close_par + 1).strip_edges()
		title_part = body.left(open_par).strip_edges()
	if title_part.is_empty():
		return {}
	var is_unread: bool = flags.contains("*")
	return {
		"number": int(digits),
		"title": title_part,
		"author": author,
		"date": date_text,
		"unread": is_unread,
		"marked": is_unread,
		"seen": flags.contains("+"),
		"archived": flags.contains("-"),
		"kept": flags.contains("#"),
		"flags": flags,
	}

static func is_monospace_text(text: String) -> bool:
	if text.contains("+---") or text.contains("|   ") or text.contains("   |") or text.contains("┌") or text.contains("│"):
		return true
	var padded_cols: int = 0
	for raw: String in text.split("\n", false):
		var trimmed: String = raw.strip_edges()
		if trimmed.contains("   "):
			padded_cols += 1
			if padded_cols >= 3:
				return true
	return false

static func extract_see_also(text: String) -> PackedStringArray:
	var topics: PackedStringArray = []
	var seen: Dictionary = {}
	var lines: PackedStringArray = text.replace("\r", "").split("\n", true)
	var collecting: bool = false
	var collected_chunks: PackedStringArray = []
	for line: String in lines:
		var trimmed: String = line.strip_edges()
		var lower: String = trimmed.to_lower()
		if lower.begins_with("see also:"):
			collecting = true
			collected_chunks.append(trimmed.substr(9))
		elif collecting:
			if trimmed.is_empty() or (not line.begins_with(" ") and not line.begins_with("\t")):
				collecting = false
			else:
				collected_chunks.append(trimmed)
	var merged: String = ", ".join(collected_chunks)
	for token: String in merged.split(",", false):
		var clean: String = token.strip_edges().trim_suffix(".").trim_prefix("\"").trim_suffix("\"").trim_prefix("'").trim_suffix("'")
		if not clean.is_empty() and not seen.has(clean.to_lower()):
			seen[clean.to_lower()] = true
			topics.append(clean)
	return topics
