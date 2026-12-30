class_name TextReaderState
extends Node

signal global_unread_changed(counts: Dictionary)
signal login_unread_noticed(summary: String, counts: Dictionary, primary_board: String)
signal document_opened(scope: String, doc: Dictionary)
signal document_updated(scope: String, doc: Dictionary)
signal board_list_updated(scope: String, section: String, posts: Array[Dictionary], board_title: String)
signal pager_changed(active: bool, prompt: String, pct: int, narrow: bool)
signal room_board_changed(available: bool, label: String, target: String, kind: String)
signal help_subjects_updated(subjects: PackedStringArray)
signal reply_expired(scope: String, section: String)
signal reply_completed(scope: String, section: String, kind: String, owner: DialogQuery)
signal action_acknowledged(scope: String, section: String, text: String)
signal cleared
signal unread_sync_needed(section: String)
signal taken(scope: String, lines: PackedStringArray)

const GLOBAL_BOARDS: PackedStringArray = ["news", "justice", "faq"]
const WAR_TOPICS: PackedStringArray = ["war", "warlords", "warshared", "conquerors", "explorers"]
const GLOBAL_TITLES: Dictionary = {
	"news": "News of Arda",
	"justice": "Justice",
	"faq": "FAQ",
	"help": "Help",
	"war": "War",
	"viewed": "Viewed & Maps",
}
const SCOPE_GLOBAL: String = "global"
const SCOPE_ROOM: String = "room"
const MAX_GLOBAL_DOCS: int = 80
const MAX_ROOM_DOCS: int = 40
const REPLY_WAIT: float = 5.0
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

var dismissed: bool = false
var silent_sync: bool = false
var page_requested: bool = false
var pager_active: bool = false
var pager_prompt: String = ""
var pager_pct: int = -1
var pager_narrow: bool = false
var pager_scope: String = SCOPE_GLOBAL
var pager_section: String = ""
var pager_kind: String = "doc"
var global_list_meta: Dictionary = _default_global_list_meta()
var room_list_meta: Dictionary = _default_list_meta("unread", "Unread")
var help_subjects: PackedStringArray = []

var _login_noticed: bool = false
var _unread_numbers: Dictionary[String, PackedInt32Array] = {}
var _in_unread_block: bool = false
var _unread_dirty: bool = false
var _pending_scope: String = SCOPE_GLOBAL
var _pending_section: String = "viewed"
var _pending_title: String = ""
var _pending_post_number: int = -1
var _pending_list_mode: String = "unread"
var _pending_list_label: String = "Unread"
var _pending_force_mono: bool = false
var _pending_war_topic: String = ""
var _pending_was_next: bool = false
var _capturing_mode: String = ""
var _doc_asked_at: float = 0.0
var _list_asked_at: float = 0.0
var _from_dialog: bool = false
var _owner_query: DialogQuery = null
var _pending_ack_from_dialog: bool = false
var _ack_asked_at: float = 0.0
var _ack_scope: String = ""
var _ack_section: String = ""
var _ack_lines: PackedStringArray = []
var _pending_sync_on_prompt: String = ""
var _capture_lines: PackedStringArray = []
var _capture_raw_lines: PackedStringArray = []
var _list_stream_started: bool = false
var _active_doc_id: String = ""
var _serial: int = 0

func _init() -> void:
	name = "TextReaderState"

func forget() -> void:
	dismissed = false
	silent_sync = false
	page_requested = false
	var had_unread: bool = total_global_unread() > 0
	var was_paging: bool = pager_active
	var had_room: bool = bool(room_fixture.get("available", false))
	var had_subjects: bool = not help_subjects.is_empty()
	global_unread = {"news": 0, "justice": 0, "faq": 0}
	_unread_numbers.clear()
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
	help_subjects = PackedStringArray()
	_login_noticed = false
	_in_unread_block = false
	_unread_dirty = false
	_pending_scope = SCOPE_GLOBAL
	_pending_section = "viewed"
	_pending_title = ""
	_pending_post_number = -1
	_pending_list_mode = "unread"
	_pending_list_label = "Unread"
	_pending_force_mono = false
	_pending_was_next = false
	_capturing_mode = ""
	_doc_asked_at = 0.0
	_list_asked_at = 0.0
	_from_dialog = false
	_owner_query = null
	_pending_ack_from_dialog = false
	_ack_asked_at = 0.0
	_ack_scope = ""
	_ack_section = ""
	_ack_lines.clear()
	_pending_sync_on_prompt = ""
	_capture_lines.clear()
	_capture_raw_lines.clear()
	_list_stream_started = false
	_active_doc_id = ""
	if had_unread:
		global_unread_changed.emit(global_unread.duplicate())
	if was_paging:
		pager_changed.emit(false, "", -1, false)
	if had_room:
		room_board_changed.emit(false, "", "", "")
	if had_subjects:
		help_subjects_updated.emit(help_subjects)
	cleared.emit()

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

func awaiting_reply() -> bool:
	_drop_unanswered_doc()
	return not _capturing_mode.is_empty() or pager_active

func dismiss_request(scope: String) -> void:
	if awaiting_reply() and _pending_scope == scope:
		dismissed = true

func owner_query() -> DialogQuery:
	return _owner_query

func awaiting_dialog_ack() -> bool:
	return _awaiting_dialog_ack()

func _awaiting_dialog_ack() -> bool:
	if not _pending_ack_from_dialog:
		return false
	if float(clock.call()) - _ack_asked_at > REPLY_WAIT:
		_pending_ack_from_dialog = false
		_ack_lines.clear()
		return false
	return true

func _arm_dialog_ack(scope: String, section: String) -> void:
	_pending_ack_from_dialog = true
	_ack_asked_at = float(clock.call())
	_ack_scope = scope
	_ack_section = section
	_ack_lines.clear()

func _claim_origin(from_dialog: bool, query: DialogQuery) -> void:
	_pending_force_mono = false
	_pending_was_next = false
	_pending_sync_on_prompt = ""
	_from_dialog = from_dialog or (query != null and query.is_dialog())
	_owner_query = query
	_pending_ack_from_dialog = false
	_ack_lines.clear()
	if not _from_dialog:
		silent_sync = false

func hides_transcript() -> bool:
	return (awaiting_reply() and _from_dialog) or _awaiting_dialog_ack()

func holds(entry: Dictionary) -> bool:
	if not ((awaiting_reply() and _from_dialog) or _awaiting_dialog_ack()):
		return false
	var about: String = str(entry.get("about", ""))
	if about in ["comm", "group", "combat", "fight", "move"]:
		return false
	if DialogQueries.is_unrelated_event_line(str(entry.get("plain", ""))):
		return false
	var tags: Array = TypedRead.arr_of(entry.get("tags", []))
	return tags.is_empty() or (tags.size() == 1 and str(tags[0]) == SkillIntelState.UNCLAIMED_TAG)

func note_command(raw_command: String, from_dialog: bool = false, query: DialogQuery = null) -> void:
	var cmd: String = raw_command.strip_edges()
	var lower: String = cmd.to_lower()
	if pager_active and lower in ["", "b", "back", "r", "redisp", "redisplay"]:
		page_requested = true
		if from_dialog or (query != null and query.is_dialog()):
			_from_dialog = true
		if query != null:
			_owner_query = query
		_clear_captures()
		return
	if pager_active and (lower == "q" or lower == "quit"):
		var was_dialog: bool = _from_dialog or from_dialog or (query != null and query.is_dialog())
		var done_owner: DialogQuery = _owner_query
		if _capturing_mode == "board_list":
			_finish_list_meta_on_quit()
		_end_pager()
		_capturing_mode = ""
		_list_stream_started = false
		_from_dialog = false
		_owner_query = null
		silent_sync = false
		_clear_captures()
		if was_dialog:
			_arm_dialog_ack(_pending_scope, _pending_section)
		if done_owner != null:
			reply_completed.emit(_pending_scope, _pending_section, "pager_quit", done_owner)
		return
	if not awaiting_reply():
		dismissed = false
	var words: PackedStringArray = lower.split(" ", false)
	if words.is_empty():
		return
	var head: String = words[0]
	var rest: String = cmd.substr(cmd.find(" ") + 1).strip_edges() if cmd.find(" ") >= 0 else ""
	if head in GLOBAL_BOARDS:
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = head
		_active_doc_id = ""
		_clear_captures()
		_list_stream_started = false
		if words.size() == 1 or words[1] in ["list", "ls", "unread"]:
			_pending_list_mode = "unread"
			_pending_list_label = "Unread"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_await_list("board_list")
		elif words[1] == "tail":
			_pending_list_mode = "tail"
			_pending_list_label = "Recent (%s)" % words[2] if (words.size() >= 3 and words[2].is_valid_int()) else "Recent"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_await_list("board_list")
		elif words[1] in ["all", "whole"]:
			_pending_list_mode = "all"
			_pending_list_label = "All"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_await_list("board_list")
		elif words[1] == "search":
			var search_pos: int = cmd.to_lower().find("search")
			var search_q: String = cmd.substr(search_pos + 6).strip_edges() if search_pos >= 0 else ""
			_pending_list_mode = "search"
			_pending_list_label = "Search: %s" % search_q if not search_q.is_empty() else "Search"
			_pending_post_number = -1
			_pending_title = str(GLOBAL_TITLES.get(head, head.capitalize()))
			_await_list("board_list")
		elif words[1] in ["catchup", "reset"]:
			_pending_post_number = -1
			_capturing_mode = ""
			if _from_dialog:
				_arm_dialog_ack(SCOPE_GLOBAL, head)
				_from_dialog = false
			if words[1] == "catchup" and words.size() == 2:
				_catch_up(head)
			else:
				_pending_sync_on_prompt = head
		else:
			var post_ref: String = rest
			if words[1] in ["read", "view"] and words.size() >= 3:
				post_ref = " ".join(words.slice(2))
			elif words[1] == "next":
				post_ref = "Next unread"
				_pending_was_next = true
			_pending_post_number = int(post_ref) if post_ref.is_valid_int() else -1
			_pending_title = _resolve_post_title(SCOPE_GLOBAL, head, post_ref)
			_await_doc()
		return
	if head == "help" or head == "?":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		var topic_parts: PackedStringArray = []
		for w: String in words.slice(1):
			if w != "-v":
				topic_parts.append(w)
		var topic_clean: String = " ".join(topic_parts)
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "help"
		_pending_post_number = -1
		_active_doc_id = ""
		_list_stream_started = false
		_clear_captures()
		if topic_parts.size() >= 1 and topic_parts[0] == "subjects":
			_pending_title = "Help Subjects"
			_await_list("help_subjects")
		else:
			_pending_title = "Help: " + topic_clean if not topic_clean.is_empty() else "Help"
			_await_doc()
		return
	if head == "rules":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "help"
		_pending_title = "Rules: " + rest if not rest.is_empty() else "Rules"
		_pending_post_number = -1
		_active_doc_id = ""
		_await_doc()
		_list_stream_started = false
		_clear_captures()
		return
	if head == "map":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "viewed"
		_pending_title = "Map: " + rest if not rest.is_empty() else "Map"
		_pending_post_number = -1
		_pending_force_mono = true
		_active_doc_id = ""
		_await_doc()
		_list_stream_started = false
		_clear_captures()
		return
	if head == "weather":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "viewed"
		_pending_title = "Weather: " + rest if not rest.is_empty() else "Weather"
		_pending_post_number = -1
		_pending_force_mono = true
		_active_doc_id = ""
		_await_doc()
		_list_stream_started = false
		_clear_captures()
		return
	if head == "check":
		_claim_origin(from_dialog, query)
		_begin_room_list("mailbox", "unread", "Inbox")
		return
	if head == "tail":
		_claim_origin(from_dialog, query)
		var section: String = "mailbox" if room_fixture.get("kind") == "mailbox" else "board"
		var count: String = " (%s)" % words[1] if words.size() >= 2 and words[1].is_valid_int() else ""
		_begin_room_list(section, "tail", "Recent" + count)
		return
	if head == "search" and words.size() >= 2 and _matches_any(PackedStringArray([words[1]]), BOARD_KEYWORDS):
		_claim_origin(from_dialog, query)
		var room_query: String = rest
		if words.size() >= 3:
			var sp_idx: int = rest.find(" ")
			room_query = rest.substr(sp_idx + 1).strip_edges() if sp_idx >= 0 else rest
		_begin_room_list("board", "search", "Search: %s" % room_query if not room_query.is_empty() else "Search")
		return
	if head == "mark" or head == "unmark":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_capturing_mode = ""
		_pending_post_number = -1
		_clear_captures()
		if _from_dialog:
			_arm_dialog_ack(SCOPE_ROOM, _room_post_section())
			_from_dialog = false
		if words.size() >= 2 and words[1].is_valid_int():
			_toggle_room_mark(int(words[1]), head == "mark")
		return
	if head == "catchup":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_capturing_mode = ""
		_pending_post_number = -1
		_clear_captures()
		if _from_dialog:
			_arm_dialog_ack(SCOPE_ROOM, _room_post_section())
			_from_dialog = false
		return
	if head == "look" or head == "l" or head == "examine" or head == "ex" or head == "exa":
		if "threads" in words or "thread" in words:
			_claim_origin(from_dialog, query)
			_begin_room_list("board", "threads", "Threads")
		elif _matches_any(words, BOARD_KEYWORDS):
			_claim_origin(from_dialog, query)
			var whole: bool = "whole" in words or "all" in words
			_begin_room_list("board", "all" if whole else "unread", "All" if whole else "Unread")
		elif "books" in words or "bookshelf" in words or "shelves" in words:
			_claim_origin(from_dialog, query)
			if pager_active:
				_end_pager()
			_pending_scope = SCOPE_ROOM
			_pending_section = "book"
			_pending_title = "Library Books"
			_pending_post_number = -1
			_active_doc_id = ""
			_await_doc()
			_list_stream_started = false
			_clear_captures()
		elif _matches_any(words, SIGN_KEYWORDS):
			_claim_origin(from_dialog, query)
			if pager_active:
				_end_pager()
			_pending_scope = SCOPE_ROOM
			_pending_section = "sign"
			_pending_title = rest.capitalize()
			_pending_post_number = -1
			_active_doc_id = ""
			_await_doc()
			_list_stream_started = false
			_clear_captures()
		elif _matches_any(words, MAIL_KEYWORDS):
			_claim_origin(from_dialog, query)
			var sent: bool = "sent" in words
			_begin_room_list("mailbox", "sent" if sent else "unread", "Sent" if sent else "Inbox")
		return
	if head in ["read", "view"] and rest.is_valid_int() and _refers_to_room_post(head):
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_ROOM
		_pending_section = _room_post_section()
		_pending_post_number = int(rest)
		_pending_title = _resolve_post_title(SCOPE_ROOM, _pending_section, rest)
		_active_doc_id = ""
		_await_doc()
		_list_stream_started = false
		_clear_captures()
		return
	if head == "read":
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		if rest.is_valid_int():
			_pending_post_number = int(rest)
			_pending_title = _resolve_post_title(SCOPE_GLOBAL, _pending_section, rest)
		elif words.size() >= 2 and words[1] in ["next", "last", "forward", "origin", "thread"]:
			_pending_post_number = -1
			_pending_scope = SCOPE_ROOM
			_pending_section = _room_post_section()
			_pending_was_next = words[1] == "next"
			_pending_title = "Board: " + rest
		elif _matches_any(words, SIGN_KEYWORDS) or (bool(room_fixture.get("available", false)) and str(room_fixture.get("kind", "")) == "sign"):
			_pending_post_number = -1
			_pending_scope = SCOPE_ROOM
			_pending_section = "sign"
			_pending_title = rest.capitalize() if not rest.is_empty() else "Sign"
		else:
			_pending_post_number = -1
			_pending_scope = SCOPE_GLOBAL
			_pending_section = "viewed"
			_pending_title = rest.capitalize() if not rest.is_empty() else "Reading"
		_active_doc_id = ""
		_await_doc()
		_list_stream_started = false
		_clear_captures()
		return
	if head == "view" and words.size() > 1:
		_claim_origin(from_dialog, query)
		if pager_active:
			_end_pager()
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "war" if words[1] in WAR_TOPICS else "viewed"
		_pending_post_number = -1
		_pending_war_topic = words[1]
		_pending_title = "Joint list" if words[1] == "warshared" else rest.capitalize()
		_pending_force_mono = lower.contains("conquer") or lower.contains("wiz") or lower.contains("explor")
		_await_doc()
		_clear_captures()
		return
	if head == "locate" or (head == "cast" or head == "c") and lower.contains("locate"):
		_pending_scope = SCOPE_GLOBAL
		_pending_section = "viewed"

func _begin_room_list(section: String, mode: String, label: String) -> void:
	if pager_active:
		_end_pager()
	_pending_scope = SCOPE_ROOM
	_pending_section = section
	_pending_title = "Mailbox" if section == "mailbox" else str(room_fixture.get("label", "Room Board"))
	_pending_list_mode = mode
	_pending_list_label = label
	_pending_post_number = -1
	_active_doc_id = ""
	_await_list("board_list")
	_list_stream_started = false
	_clear_captures()

func _room_post_section() -> String:
	if room_fixture.get("available"):
		return "mailbox" if room_fixture.get("kind") == "mailbox" else "board"
	return "mailbox" if _pending_section == "mailbox" else "board"

func _refers_to_room_post(verb: String) -> bool:
	if room_fixture.get("kind") in ["notice board", "mailbox"] or _pending_scope == SCOPE_ROOM:
		return true
	return verb == "read" and _pending_section not in GLOBAL_BOARDS

func on_viewed(title: String, text: String) -> void:
	if not awaiting_reply():
		dismissed = false
	var clean_title: String = title.strip_edges()
	var raw_ansi: String = text.replace("\r", "")
	var body: String = AnsiText.plain(raw_ansi)
	var scope: String = _infer_viewed_scope(clean_title)
	var section: String = _infer_viewed_section(clean_title, scope)
	var post_num: int = _pending_post_number
	var was_next: bool = _pending_was_next
	var force_mono: bool = _pending_force_mono
	_pending_post_number = -1
	_pending_was_next = false
	_pending_force_mono = false
	var doc: Dictionary = _make_doc(scope, section, clean_title if not clean_title.is_empty() else "Viewed text",
		body, "view", false, post_num, raw_ansi, force_mono)
	_store_doc(scope, doc)
	_capturing_mode = ""
	_clear_captures()
	_list_stream_started = false
	_end_pager()
	var resolved: Array = _resolve_global_post_reply(scope, section, post_num, was_next, body)
	if not bool(resolved[2]):
		mark_post_seen(scope, section, int(resolved[0]), bool(resolved[1]))
	var done_owner: DialogQuery = _owner_query
	document_opened.emit(scope, doc)
	_from_dialog = false
	_owner_query = null
	silent_sync = false
	reply_completed.emit(scope, section, "doc", done_owner)

func add_map_disc(title: String, disc_text: String) -> Dictionary:
	dismissed = false
	var clean_title: String = title.strip_edges() if not title.strip_edges().is_empty() else "Locate Vision"
	var raw_ansi: String = disc_text.replace("\r", "")
	var clean_body: String = AnsiText.plain(raw_ansi)
	var doc: Dictionary = _make_doc(SCOPE_GLOBAL, "viewed", clean_title, clean_body, "locate", false, -1, raw_ansi, true)
	_store_doc(SCOPE_GLOBAL, doc)
	document_opened.emit(SCOPE_GLOBAL, doc)
	return doc

func next_unread(section: String) -> int:
	var numbers: PackedInt32Array = _unread_numbers.get(section, PackedInt32Array()).duplicate()
	if numbers.is_empty() or numbers.size() != int(global_unread.get(section, 0)):
		return -1
	numbers.sort()
	return numbers[0]

func _listed_unread(section: String, row: Dictionary) -> bool:
	if bool(row.get("unread", false)):
		return true
	if bool(row.get("seen", false)) or bool(row.get("archived", false)):
		return false
	return _pending_list_mode == "unread" or int(row.get("number", -1)) in _unread_numbers.get(section, PackedInt32Array())

func _catch_up(section: String) -> void:
	_unread_numbers.erase(section)
	var rows: Array[Dictionary] = []
	for row: Dictionary in posts_for(SCOPE_GLOBAL, section):
		var read: Dictionary = row.duplicate()
		if bool(read.get("unread", false)):
			read["unread"] = false
			read["marked"] = false
			read["seen"] = true
		rows.append(read)
	global_posts[section] = rows
	global_unread[section] = 0
	global_unread_changed.emit(global_unread.duplicate())
	board_list_updated.emit(SCOPE_GLOBAL, section, rows, str(GLOBAL_TITLES.get(section, section.capitalize())))

func _forget_unread_number(section: String, post_num: int) -> bool:
	var numbers: PackedInt32Array = _unread_numbers.get(section, PackedInt32Array())
	var at: int = numbers.find(post_num)
	if at < 0:
		return false
	numbers.remove_at(at)
	_unread_numbers[section] = numbers
	return true

func mark_post_seen(scope: String, section: String, post_num: int, was_next: bool = false) -> void:
	if scope == SCOPE_GLOBAL and section in GLOBAL_BOARDS:
		var list_changed: bool = false
		var unread_changed: bool = false
		var had_number: bool = post_num > 0 and post_num in _unread_numbers.get(section, PackedInt32Array())
		var already_counted: bool = _unread_numbers.get(section, PackedInt32Array()).size() > int(global_unread.get(section, 0))
		var was_unread: bool = _forget_unread_number(section, post_num)
		if post_num > 0:
			var list: Variant = global_posts.get(section, [])
			if list is Array:
				var arr: Array = list as Array
				for i: int in range(arr.size()):
					if arr[i] is Dictionary and int((arr[i] as Dictionary).get("number", -1)) == post_num:
						var row: Dictionary = (arr[i] as Dictionary).duplicate()
						if bool(row.get("unread", false)) or not bool(row.get("seen", false)):
							was_unread = was_unread or bool(row.get("unread", false))
							row["unread"] = false
							row["marked"] = false
							row["seen"] = true
							arr[i] = row
							list_changed = true
						break
		if ((was_unread and not already_counted) or was_next) and int(global_unread.get(section, 0)) > 0:
			global_unread[section] = int(global_unread[section]) - 1
			unread_changed = true
		if unread_changed:
			global_unread_changed.emit(global_unread.duplicate())
		if list_changed:
			board_list_updated.emit(SCOPE_GLOBAL, section, posts_for(SCOPE_GLOBAL, section),
				str(GLOBAL_TITLES.get(section, section.capitalize())))
		var known_count: int = _unread_numbers.get(section, PackedInt32Array()).size()
		var unread_total: int = int(global_unread.get(section, 0))
		var list_uncertain: bool = unread_total > 0 and (known_count == 0 or known_count != unread_total)
		if (post_num > 0 and not had_number and list_uncertain) or (was_next and post_num <= 0):
			unread_sync_needed.emit(section)
		return
	if scope == SCOPE_ROOM and post_num > 0:
		for i: int in range(room_posts.size()):
			if int(room_posts[i].get("number", -1)) == post_num:
				var row: Dictionary = room_posts[i].duplicate()
				if bool(row.get("unread", false)) or not bool(row.get("seen", false)):
					row["unread"] = false
					row["marked"] = false
					row["seen"] = true
					room_posts[i] = row
					board_list_updated.emit(SCOPE_ROOM, section, posts_for(SCOPE_ROOM), room_board_title)
				break

func _toggle_room_mark(post_num: int, mark_on: bool) -> void:
	if post_num <= 0:
		return
	for i: int in range(room_posts.size()):
		if int(room_posts[i].get("number", -1)) == post_num:
			var row: Dictionary = room_posts[i].duplicate()
			row["marked"] = mark_on
			row["unread"] = mark_on
			room_posts[i] = row
			board_list_updated.emit(SCOPE_ROOM, _pending_section, posts_for(SCOPE_ROOM), room_board_title)
			break

func _await_doc() -> void:
	_capturing_mode = "doc"
	_doc_asked_at = float(clock.call())

func _await_list(mode: String) -> void:
	_capturing_mode = mode
	_list_asked_at = float(clock.call())

func _drop_unanswered_doc() -> void:
	if pager_active or not _capturing_mode in ["doc", "board_list", "help_subjects"]:
		return
	var asked_at: float = _doc_asked_at if _capturing_mode == "doc" else _list_asked_at
	if float(clock.call()) - asked_at <= REPLY_WAIT:
		return
	if _trimmed_capture_pair()[0].is_empty():
		end_wait()

func end_wait() -> void:
	if pager_active or not _capturing_mode in ["doc", "board_list", "help_subjects"]:
		return
	var scope: String = _pending_scope
	var section: String = _pending_section
	_capturing_mode = ""
	_pending_post_number = -1
	_pending_was_next = false
	_pending_force_mono = false
	_from_dialog = false
	_owner_query = null
	silent_sync = false
	_clear_captures()
	reply_expired.emit(scope, section)

func _clear_captures() -> void:
	_capture_lines.clear()
	_capture_raw_lines.clear()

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
		room_posts.clear()
		room_board_title = "Room Board"
		room_list_meta = _default_list_meta("unread", "Inbox" if next["kind"] == "mailbox" else "Unread")
		for doc: Dictionary in room_docs:
			doc["post_number"] = -1
		if _pending_scope == SCOPE_ROOM:
			_end_pager()
			_pending_post_number = -1
			_pending_section = ""
			_capturing_mode = ""
			_list_stream_started = false
			_clear_captures()
		room_fixture = next
		room_board_changed.emit(bool(next["available"]), str(next["label"]), str(next["target"]), str(next["kind"]))

static func is_lone_line(chunk: String) -> bool:
	var lines: PackedStringArray = AnsiText.plain(chunk.replace("\r", "")).split("\n", false)
	var said: PackedStringArray = []
	for line: String in lines:
		if not line.strip_edges().is_empty():
			said.append(line)
	return said.size() == 1 and not ExamineCapture.is_prompt(said[0]) and not bool(parse_pager_line(said[0].strip_edges()).get("active", false))

func feed_terminal(text: String, go_ahead: bool = false) -> void:
	_drop_unanswered_doc()
	var raw_text: String = text.replace("\r", "")
	if AnsiText.plain(raw_text).is_empty() and not go_ahead:
		return
	var raw_lines: PackedStringArray = raw_text.split("\n", true)
	if not raw_lines.is_empty() and raw_lines[-1].is_empty():
		raw_lines.resize(raw_lines.size() - 1)
	var saw_pager_prompt: bool = false
	var prompt_at: int = raw_lines.size() - 1 if go_ahead and ExamineCapture.is_prompt(AnsiText.plain(raw_text)) else -1
	var asking: bool = go_ahead and _from_dialog and is_lone_line(raw_text)
	for index: int in range(raw_lines.size()):
		var raw_line: String = raw_lines[index]
		var line: String = AnsiText.plain(raw_line)
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			if _in_unread_block:
				_flush_unread_block()
			elif _capturing_mode == "doc" or pager_active:
				_capture_lines.append("")
				_capture_raw_lines.append("")
			continue
		var lower: String = trimmed.to_lower()
		if _capturing_mode != "doc" and not pager_active and _try_consume_unread_line(lower):
			continue
		var pager_info: Dictionary = parse_pager_line(trimmed)
		if bool(pager_info.get("active", false)):
			saw_pager_prompt = true
			_on_pager_prompt(pager_info)
			continue
		if index == prompt_at:
			_finish_capture_on_prompt()
			_flush_dialog_ack()
			continue
		if asking:
			continue
		if _capturing_mode in ["board_list", "doc", "help_subjects"] or pager_active:
			_capture_lines.append(line)
			_capture_raw_lines.append(raw_line)
		elif _awaiting_dialog_ack():
			_ack_lines.append(trimmed)
	if go_ahead and not (asking and _capture_lines.is_empty()):
		if _in_unread_block:
			_flush_unread_block()
		var can_finish_on_ga: bool = not pager_active or (not saw_pager_prompt and not _capture_lines.is_empty())
		if can_finish_on_ga and (_capturing_mode in ["board_list", "doc", "help_subjects"] or not _active_doc_id.is_empty()):
			_finish_capture_on_prompt()
		if not saw_pager_prompt:
			_flush_dialog_ack()
		if not _pending_sync_on_prompt.is_empty():
			var sync_board: String = _pending_sync_on_prompt
			_pending_sync_on_prompt = ""
			unread_sync_needed.emit(sync_board)

func _flush_dialog_ack() -> void:
	if not _pending_ack_from_dialog:
		return
	var ack_text: String = "\n".join(_ack_lines).strip_edges()
	var scope: String = _ack_scope
	var section: String = _ack_section
	_pending_ack_from_dialog = false
	_ack_lines.clear()
	action_acknowledged.emit(scope, section, ack_text)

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
	page_requested = false
	pager_scope = _pending_scope
	pager_section = _pending_section
	pager_kind = "help_subjects" if _capturing_mode == "help_subjects" else ("board_list" if _capturing_mode == "board_list" else "doc")
	if _capturing_mode == "board_list":
		_commit_board_list(true)
		_clear_captures()
	elif _capturing_mode == "help_subjects":
		_commit_help_subjects(true)
		_clear_captures()
	else:
		var pair: PackedStringArray = _trimmed_capture_pair()
		var chunk: String = pair[0]
		var raw_chunk: String = pair[1]
		_clear_captures()
		if not chunk.is_empty():
			if _active_doc_id.is_empty():
				var post_num: int = _pending_post_number
				var was_next: bool = _pending_was_next
				var force_mono: bool = _pending_force_mono
				_pending_post_number = -1
				_pending_was_next = false
				_pending_force_mono = false
				var resolved: Array = _resolve_global_post_reply(_pending_scope, _pending_section, post_num, was_next, chunk)
				if not bool(resolved[2]):
					var doc: Dictionary = _make_doc(_pending_scope, _pending_section,
						_pending_title if not _pending_title.is_empty() else "Paged Reading", chunk, "pager", true, int(resolved[0]), raw_chunk, force_mono)
					_active_doc_id = str(doc["id"])
					_store_doc(_pending_scope, doc)
					mark_post_seen(_pending_scope, _pending_section, int(resolved[0]), bool(resolved[1]))
					document_opened.emit(_pending_scope, doc)
					taken.emit(_pending_scope, chunk.split("\n", false))
			else:
				var updated: Dictionary = _append_to_doc(_pending_scope, _active_doc_id, chunk, true, raw_chunk)
				if not updated.is_empty():
					document_updated.emit(_pending_scope, updated)
					taken.emit(_pending_scope, chunk.split("\n", false))
	pager_active = true
	pager_prompt = str(info["prompt"])
	pager_pct = int(info["pct"])
	pager_narrow = bool(info["narrow"])
	pager_changed.emit(pager_active, pager_prompt, pager_pct, pager_narrow)

func _finish_capture_on_prompt() -> void:
	var done_owner: DialogQuery = _owner_query
	if pager_active:
		if _capturing_mode == "board_list":
			_commit_board_list(false)
			_clear_captures()
			_list_stream_started = false
			_capturing_mode = ""
			_end_pager()
			_from_dialog = false
			_owner_query = null
			silent_sync = false
			reply_completed.emit(_pending_scope, _pending_section, "board_list", done_owner)
			return
		if _capturing_mode == "help_subjects":
			_commit_help_subjects(false)
			_clear_captures()
			_list_stream_started = false
			_capturing_mode = ""
			_end_pager()
			_from_dialog = false
			_owner_query = null
			silent_sync = false
			reply_completed.emit(_pending_scope, _pending_section, "help_subjects", done_owner)
			return
		var tail_pair: PackedStringArray = _trimmed_capture_pair()
		var tail: String = tail_pair[0]
		var raw_tail: String = tail_pair[1]
		_clear_captures()
		if not tail.is_empty() and not _active_doc_id.is_empty():
			var updated: Dictionary = _append_to_doc(_pending_scope, _active_doc_id, tail, false, raw_tail)
			if not updated.is_empty():
				document_updated.emit(_pending_scope, updated)
				taken.emit(_pending_scope, tail.split("\n", false))
		_end_pager()
		_capturing_mode = ""
		_from_dialog = false
		_owner_query = null
		silent_sync = false
		reply_completed.emit(_pending_scope, _pending_section, "doc", done_owner)
		return
	if _capturing_mode == "board_list":
		_commit_board_list(false)
		_capturing_mode = ""
		_list_stream_started = false
		_clear_captures()
		_from_dialog = false
		_owner_query = null
		silent_sync = false
		reply_completed.emit(_pending_scope, _pending_section, "board_list", done_owner)
		return
	if _capturing_mode == "help_subjects":
		_commit_help_subjects(false)
		_capturing_mode = ""
		_list_stream_started = false
		_clear_captures()
		_from_dialog = false
		_owner_query = null
		silent_sync = false
		reply_completed.emit(_pending_scope, _pending_section, "help_subjects", done_owner)
		return
	if _capturing_mode == "doc":
		var pair: PackedStringArray = _trimmed_capture_pair()
		var body: String = pair[0]
		var raw_ansi: String = pair[1]
		if body.is_empty():
			return
		_clear_captures()
		_capturing_mode = ""
		var post_num: int = _pending_post_number
		var was_next: bool = _pending_was_next
		var force_mono: bool = _pending_force_mono
		_pending_post_number = -1
		_pending_was_next = false
		_pending_force_mono = false
		var resolved: Array = _resolve_global_post_reply(_pending_scope, _pending_section, post_num, was_next, body)
		if not bool(resolved[2]):
			var doc: Dictionary = _make_doc(_pending_scope, _pending_section,
				_pending_title if not _pending_title.is_empty() else "Captured Reading", body, "terminal", false, int(resolved[0]), raw_ansi, force_mono)
			_store_doc(_pending_scope, doc)
			mark_post_seen(_pending_scope, _pending_section, int(resolved[0]), bool(resolved[1]))
			document_opened.emit(_pending_scope, doc)
			taken.emit(_pending_scope, body.split("\n", false))
		_from_dialog = false
		_owner_query = null
		silent_sync = false
		reply_completed.emit(_pending_scope, _pending_section, "doc", done_owner)

func _end_pager() -> void:
	page_requested = false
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
				if _pending_scope == SCOPE_GLOBAL and _pending_section in GLOBAL_BOARDS:
					parsed["unread"] = _listed_unread(_pending_section, parsed)
				parsed_rows.append(parsed)
		else:
			info_lines.append(clean_h)
			if parsed_rows.is_empty() and clean_h.length() >= 4:
				var low_h: String = clean_h.to_lower()
				if not low_h.begins_with("there are ") and not low_h.begins_with("you see "):
					header_title = clean_h
	var was_streaming: bool = _list_stream_started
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
			empty_note = "No posts"
	var meta: Dictionary = _default_list_meta(_pending_list_mode, _pending_list_label)
	meta["paging"] = streaming
	meta["empty_note"] = empty_note
	if _pending_scope == SCOPE_GLOBAL and _pending_section in GLOBAL_BOARDS:
		global_posts[_pending_section] = merged
		global_list_meta[_pending_section] = meta
		if _pending_list_mode == "unread":
			var numbers: PackedInt32Array = _unread_numbers.get(_pending_section, PackedInt32Array()).duplicate() if was_streaming else PackedInt32Array()
			for row: Dictionary in merged:
				var number: int = int(row.get("number", -1))
				if bool(row.get("unread", false)) and not number in numbers:
					numbers.append(number)
			_unread_numbers[_pending_section] = numbers
			if not streaming and int(global_unread.get(_pending_section, 0)) != numbers.size():
				global_unread[_pending_section] = numbers.size()
				global_unread_changed.emit(global_unread.duplicate())
		board_list_updated.emit(SCOPE_GLOBAL, _pending_section, merged, header_title)
	else:
		room_posts = merged
		if not (_list_stream_started and header_title == _pending_title and not room_board_title.is_empty()):
			room_board_title = header_title
		room_list_meta = meta
		board_list_updated.emit(SCOPE_ROOM, _pending_section, merged, room_board_title)
	taken.emit(_pending_scope, _capture_lines.duplicate())

func _commit_help_subjects(_streaming: bool = false) -> void:
	var topics: Array[String] = []
	var seen: Dictionary = {}
	if _list_stream_started:
		for existing: String in help_subjects:
			topics.append(existing)
			seen[existing] = true
	else:
		_list_stream_started = true
	for raw: String in _capture_lines:
		var trimmed: String = raw.strip_edges()
		if trimmed.is_empty() or trimmed.ends_with(":") or trimmed.ends_with(".") or trimmed.ends_with("?") or trimmed.ends_with("!"):
			continue
		for tok: String in trimmed.split(" ", false):
			var clean: String = tok.strip_edges().to_lower()
			if _is_subject_token(clean) and not seen.has(clean):
				seen[clean] = true
				topics.append(clean)
	if not topics.is_empty():
		help_subjects = PackedStringArray(topics)
		help_subjects_updated.emit(help_subjects)

static func _is_subject_token(token: String) -> bool:
	if token.length() < 2 or token.length() > 28 or token.is_valid_int():
		return false
	var has_alpha: bool = false
	for i: int in range(token.length()):
		var ch: String = token[i]
		if (ch >= "a" and ch <= "z"):
			has_alpha = true
		elif not ((ch >= "0" and ch <= "9") or ch == "-" or ch == "_"):
			return false
	return has_alpha

func _trimmed_capture_pair() -> PackedStringArray:
	var start_idx: int = 0
	var end_idx: int = _capture_lines.size() - 1
	while start_idx <= end_idx and _capture_lines[start_idx].strip_edges().is_empty():
		start_idx += 1
	while end_idx >= start_idx and _capture_lines[end_idx].strip_edges().is_empty():
		end_idx -= 1
	if start_idx > end_idx:
		return PackedStringArray(["", ""])
	var plain_slice: PackedStringArray = []
	var raw_slice: PackedStringArray = []
	for i: int in range(start_idx, end_idx + 1):
		plain_slice.append(_capture_lines[i])
		raw_slice.append(_capture_raw_lines[i] if i < _capture_raw_lines.size() else _capture_lines[i])
	return PackedStringArray(["\n".join(plain_slice), "\n".join(raw_slice)])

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

func _make_doc(scope: String, section: String, title: String, body: String, source: String, paged: bool, post_number: int = -1, raw_ansi: String = "", force_mono: bool = false) -> Dictionary:
	_serial += 1
	var doc: Dictionary = {
		"id": "doc-%d" % _serial,
		"scope": scope,
		"section": section,
		"title": title,
		"body": body,
		"ansi": raw_ansi if not raw_ansi.is_empty() else body,
		"mono": force_mono or is_monospace_text(body),
		"source": source,
		"see_also": extract_see_also(body),
		"paged": paged,
		"post_number": post_number,
		"received": float(clock.call()) if clock.is_valid() else 0.0,
	}
	if section == "war":
		doc["topic"] = _pending_war_topic
		_split_armies(doc)
	return doc

static func _split_armies(doc: Dictionary) -> void:
	if str(doc.get("topic", "")) == "warlords":
		doc["armies"] = WarPage.armies(str(doc.get("body", "")))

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

func _append_to_doc(scope: String, doc_id: String, chunk: String, still_paging: bool, raw_chunk: String = "") -> Dictionary:
	var target_list: Array[Dictionary] = room_docs if scope == SCOPE_ROOM else global_docs
	for index: int in range(target_list.size()):
		if str(target_list[index].get("id", "")) == doc_id:
			var doc: Dictionary = target_list[index]
			var merged: String = str(doc.get("body", ""))
			if not merged.is_empty():
				merged += "\n"
			merged += chunk
			var merged_ansi: String = str(doc.get("ansi", doc.get("body", "")))
			var add_ansi: String = raw_chunk if not raw_chunk.is_empty() else chunk
			if not merged_ansi.is_empty():
				merged_ansi += "\n"
			merged_ansi += add_ansi
			doc["body"] = merged
			doc["ansi"] = merged_ansi
			doc["mono"] = bool(doc.get("mono", false)) or is_monospace_text(merged)
			doc["see_also"] = extract_see_also(merged)
			doc["paged"] = still_paging
			_split_armies(doc)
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
	if _capturing_mode == "doc" and _pending_section == "war":
		return "war"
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
	var leading_spaces: int = 0
	while leading_spaces < line.length() and line[leading_spaces] in [" ", "\t"]:
		leading_spaces += 1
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
		"indent": leading_spaces,
	}

static func _extract_post_number_from_body(body: String) -> int:
	var checked: int = 0
	for raw: String in body.split("\n", false):
		var trimmed: String = raw.strip_edges()
		if trimmed.is_empty():
			continue
		var tokens: PackedStringArray = trimmed.split(" ", false)
		if tokens.size() >= 2 and tokens[0].to_lower() in ["message", "post"]:
			var digits: String = tokens[1].trim_prefix("#")
			var end: int = 0
			while end < digits.length():
				var code: int = digits.unicode_at(end)
				if code < 48 or code > 57:
					break
				end += 1
			if end > 0:
				var boundary: bool = end == digits.length()
				if not boundary:
					var tail: int = digits.unicode_at(end)
					boundary = not ((tail >= 65 and tail <= 90) or (tail >= 97 and tail <= 122) or tail == 95)
				if boundary:
					return int(digits.substr(0, end))
		checked += 1
		if checked >= 2:
			break
	return -1

func _resolve_global_post_reply(scope: String, section: String, post_num: int, was_next: bool, body: String) -> Array:
	if scope == SCOPE_GLOBAL and section in GLOBAL_BOARDS and post_num <= 0:
		var parsed: int = _extract_post_number_from_body(body)
		if parsed > 0:
			return [parsed, was_next, false]
	return [post_num, was_next, false]

static func is_monospace_text(text: String) -> bool:
	if text.contains("+---") or text.contains("|   ") or text.contains("   |") or text.contains("~~~") \
		or text.contains("###") or text.contains("===") or text.contains("---") or text.contains("┌") or text.contains("│"):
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
