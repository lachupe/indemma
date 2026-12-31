class_name DialogQueries
extends Node

signal query_dispatched(query: DialogQuery)
signal query_deferred(query: DialogQuery, reason: String)
signal query_completed(query: DialogQuery, ok: bool)
signal query_expired(query: DialogQuery)
signal query_refused(query: DialogQuery, reason: String)
signal queue_changed
signal session_reset

enum Outcome {
	FRESH,
	DISPATCHED,
	ATTACHED,
	DEFERRED,
	COOLDOWN,
	REFUSED,
}

const MANUAL_COOLDOWN_S: float = 2.0
const DEFAULT_TIMEOUT_S: float = 8.0
const CANCELLED: String = "cancelled"
const SESSION_OVER: String = "session released"

## Default freshness windows in seconds per dataset kind.
const FRESHNESS_S: Dictionary[String, float] = {
	"who": 30.0,
	"where": 10.0,
	"whois": 60.0,
	"quests": 60.0,
	"achievements": 120.0,
	"global_board": 30.0,
	"room_board": 15.0,
	"help_subjects": 600.0,
	"local_map": 15.0,
	"local_weather": 60.0,
	"world_map": 300.0,
	"world_weather": 300.0,
	"trophies": 120.0,
	"skills": 120.0,
}

const CONSEQUENTIAL_HEADS: PackedStringArray = [
	"pursue", "locate", "cast", "c", "scout", "scry",
	"tell", "gtell", "say", "shout", "yell", "narrate", "whisper", "pray", "reply",
	"catchup", "mark", "unmark", "write", "post", "remove",
	"buy", "sell", "repair", "mend", "value", "rent",
]

const BOARD_WRITE_VERBS: PackedStringArray = ["catchup", "reset", "write", "post", "remove", "mark", "unmark"]

const UNRELATED_EVENT_MARKERS: PackedStringArray = [
	" tells you '",
	" narrates '",
	" shouts '",
	" yells '",
	" whispers to you '",
	" says '",
	" attacks you",
	" slashes you",
	" hits you",
	" pierces you",
	" smites you",
	" crushes you",
	" claws you",
	" bites you",
	" has arrived from ",
]

const UNRELATED_EVENT_PREFIXES: PackedStringArray = [
	"you tell ",
	"you say ",
	"you narrate ",
	"you shout ",
	"you whisper ",
	"you flee ",
]

var default_clock := SessionClock.new()
var clock: Callable = default_clock.seconds
var gate: SessionGate = null
## (query: DialogQuery) -> bool: dispatches a terminal-captured dialog query.
var terminal_dispatcher: Callable = Callable()
## () -> bool: true while SkillIntelState or TextReaderState is awaiting a terminal reply.
var terminal_busy_source: Callable = Callable()
## () -> bool: true while TextReaderState has an active pager.
var pager_active_source: Callable = Callable()
## () -> bool: true while character is actively hunting/tracking a trail.
var tracking_source: Callable = Callable()

var _session_id: int = 1
var _character: String = ""
var _next_id: int = 0
var _fresh_at: Dictionary[String, float] = {}
var _last_dispatch_at: Dictionary[String, float] = {}
var _by_key: Dictionary[String, DialogQuery] = {}
var _deferred: Array[DialogQuery] = []
var _active_terminal: DialogQuery = null
var _now_offset: float = 0.0

func _init() -> void:
	name = "DialogQueries"

func _exit_tree() -> void:
	reset_session()
	clock = Callable()
	gate = null
	terminal_dispatcher = Callable()
	terminal_busy_source = Callable()
	pager_active_source = Callable()
	tracking_source = Callable()

func watch_character(vitals: CharVitals) -> void:
	if vitals != null:
		vitals.character_switched.connect(_on_character_switched.bind(weakref(vitals)))

func _on_character_switched(vitals_ref: WeakRef) -> void:
	var v: CharVitals = vitals_ref.get_ref() as CharVitals
	if v != null:
		invalidate_character(v.character)

func now() -> float:
	var base: float = TypedRead.num_of(clock.call(), 0.0) if clock.is_valid() else default_clock.seconds()
	return base + _now_offset

func session_id() -> int:
	return _session_id

func character_name() -> String:
	return _character

func active_terminal() -> DialogQuery:
	return _active_terminal

func deferred_queries() -> Array[DialogQuery]:
	return _deferred.duplicate()

func pending_for_key(key: String) -> DialogQuery:
	return _by_key.get(key, null)

func has_pending() -> bool:
	return _active_terminal != null or not _deferred.is_empty()

func queued_for_window(window_id: String) -> DialogQuery:
	for query: DialogQuery in _deferred:
		if query.window_id == window_id and query.state == DialogQuery.State.DEFERRED:
			return query
	return null

func queued_tab_for(window_id: String) -> String:
	var query: DialogQuery = queued_for_window(window_id)
	return query.page_id if query != null else ""

static func freshness_for(kind: String) -> float:
	return TypedRead.num(FRESHNESS_S, kind.strip_edges().to_lower(), 0.0)

static func is_consequential(command: String, tracking_active: bool = false) -> bool:
	var clean: String = command.strip_edges().to_lower()
	if clean.is_empty():
		return false
	if clean.begins_with("#"):
		return true
	var words: PackedStringArray = clean.split(" ", false)
	if words.is_empty():
		return false
	var head: String = words[0]
	if head == "track":
		return tracking_active or words.size() > 1
	if head in CONSEQUENTIAL_HEADS:
		return true
	if head in TextReaderState.GLOBAL_BOARDS and words.size() >= 2 and words[1] in BOARD_WRITE_VERBS:
		return true
	if head == "change" and words.size() >= 3 and words[1] == "language":
		return true
	if head in ["practice", "prac"] and words.size() >= 2:
		return true
	return false

static func is_unrelated_event_line(plain_line: String) -> bool:
	var trimmed: String = plain_line.strip_edges()
	if trimmed.is_empty():
		return false
	if LastTeller.is_group_tell(trimmed):
		return true
	var lower: String = trimmed.to_lower()
	for prefix: String in UNRELATED_EVENT_PREFIXES:
		if lower.begins_with(prefix):
			return true
	for marker: String in UNRELATED_EVENT_MARKERS:
		if lower.contains(marker):
			return true
	for dir: String in SkillIntelState.DIRECTIONS:
		if lower.ends_with(" leaves " + dir + "."):
			return true
	return false

static func split_mixed_terminal_chunk(text: String, go_ahead: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if text.is_empty():
		return out
	var lines: PackedStringArray = text.split("\n", true)
	var prompt_idx: int = lines.size() - 1 if go_ahead and ExamineCapture.is_prompt(AnsiText.plain(text)) else -1
	var count: int = lines.size()
	for idx: int in range(count):
		var segment: String = lines[idx]
		var is_last: bool = idx == count - 1
		if not is_last:
			segment += "\n"
		if segment.is_empty():
			continue
		var plain: String = AnsiText.plain(segment)
		var kind: String = AutoCommands.TAG
		if idx == prompt_idx:
			kind = "mud"
		elif is_unrelated_event_line(plain):
			kind = "mud"
		var segment_ga: bool = go_ahead and is_last
		if idx != prompt_idx and not out.is_empty() and TypedRead.text(out[-1], "kind") == kind and not TypedRead.flag(out[-1], "go_ahead"):
			out[-1]["text"] = TypedRead.text(out[-1], "text") + segment
			out[-1]["go_ahead"] = segment_ga
		else:
			out.append({"text": segment, "kind": kind, "go_ahead": segment_ga, "prompt": idx == prompt_idx})
	return out

static func classify_command(command: String, fallback_scope: String = "") -> Dictionary:
	var clean: String = command.strip_edges()
	var lower: String = clean.to_lower()
	var words: PackedStringArray = lower.split(" ", false)
	if words.is_empty():
		return {"kind": "pager", "args": "", "context": fallback_scope, "reader": "text_reader", "page_id": ""}
	var head: String = words[0]
	var rest: String = clean.substr(clean.find(" ") + 1).strip_edges() if clean.find(" ") >= 0 else ""
	if head == "who":
		return {"kind": "who", "args": rest, "context": "", "reader": "skill_intel", "page_id": "who"}
	if head == "where":
		return {"kind": "where", "args": rest, "context": "", "reader": "skill_intel", "page_id": "where"}
	if head == "whois":
		return {"kind": "whois", "args": rest.to_lower(), "context": "", "reader": "skill_intel", "page_id": "whois"}
	if head == "quests":
		return {"kind": "quests", "args": rest, "context": "", "reader": "skill_intel", "page_id": "quests"}
	if head == "achievements":
		return {"kind": "achievements", "args": rest, "context": "", "reader": "skill_intel", "page_id": "achievements"}
	if head == "track":
		return {"kind": "track", "args": rest, "context": "", "reader": "skill_intel", "page_id": "track"}
	if head == "scout":
		return {"kind": "scout", "args": rest, "context": "", "reader": "skill_intel", "page_id": "scout"}
	if head in ["locate", "cast", "c"]:
		return {"kind": "locate", "args": rest, "context": "", "reader": "skill_intel", "page_id": "locate"}
	if head in TextReaderState.GLOBAL_BOARDS:
		if words.size() == 1 or words[1] in ["list", "ls", "unread", "tail", "all", "whole", "search"]:
			return {"kind": "global_board", "args": rest, "context": head, "reader": "text_reader", "page_id": head}
		if words[1] in BOARD_WRITE_VERBS:
			return {"kind": "board_action", "args": rest, "context": head, "reader": "text_reader", "page_id": head}
		return {"kind": "doc", "args": rest, "context": head, "reader": "text_reader", "page_id": head}
	if head == "help" or head == "?":
		if words.size() >= 2 and words[1] == "subjects":
			return {"kind": "help_subjects", "args": "", "context": "help", "reader": "text_reader", "page_id": "help"}
		return {"kind": "doc", "args": rest, "context": "help", "reader": "text_reader", "page_id": "help"}
	if head == "map":
		var is_world: bool = "global" in words or "world" in words
		return {"kind": "world_map" if is_world else "local_map", "args": rest, "context": "viewed",
			"reader": "text_reader", "page_id": "viewed"}
	if head == "weather":
		var is_world: bool = "global" in words or "world" in words
		return {"kind": "world_weather" if is_world else "local_weather", "args": rest, "context": "viewed",
			"reader": "text_reader", "page_id": "viewed"}
	if head in ["check", "tail", "search"] or (head in ["look", "l", "examine", "ex", "exa"] and fallback_scope == "room"):
		return {"kind": "room_board", "args": clean, "context": "room", "reader": "text_reader", "page_id": "room"}
	if head in ["mark", "unmark", "catchup"]:
		return {"kind": "board_action", "args": clean, "context": fallback_scope, "reader": "text_reader", "page_id": fallback_scope}
	if head in ["b", "back", "r", "redisp", "redisplay", "q", "quit"]:
		return {"kind": "pager", "args": head, "context": fallback_scope, "reader": "text_reader", "page_id": ""}
	return {"kind": "doc", "args": clean, "context": fallback_scope, "reader": "text_reader", "page_id": fallback_scope}

func key_for(kind: String, args: String = "", context: String = "") -> String:
	return DialogQuery.make_key(_session_id, _character, kind, args, context)

func is_fresh(kind: String, args: String = "", context: String = "") -> bool:
	var ttl: float = freshness_for(kind)
	if ttl <= 0.0:
		return false
	var key: String = key_for(kind, args, context)
	if not _fresh_at.has(key):
		return false
	return now() - float(_fresh_at[key]) < ttl

func mark_fresh(key: String, at: float = -1.0) -> void:
	if key.is_empty():
		return
	_fresh_at[key] = now() if at < 0.0 else at

func mark_fresh_kind(kind: String, args: String = "", context: String = "", at: float = -1.0) -> void:
	mark_fresh(key_for(kind, args, context), at)

func invalidate(key: String) -> void:
	_fresh_at.erase(key)

func invalidate_all() -> void:
	_fresh_at.clear()

func invalidate_kind(kind: String, context: String = "") -> void:
	var needle: String = "|%s|" % kind.strip_edges().to_lower()
	var ctx_tail: String = "|" + context.strip_edges().to_lower()
	for key: String in _fresh_at.keys():
		if not key.contains(needle):
			continue
		if context.is_empty() or key.ends_with(ctx_tail):
			_fresh_at.erase(key)

func invalidate_room() -> void:
	for kind: String in ["where", "room_board", "local_map", "local_weather"]:
		invalidate_kind(kind)

func invalidate_character(next_character: String) -> void:
	var clean: String = next_character.strip_edges()
	if clean == _character:
		return
	_character = clean
	_fresh_at.clear()
	_last_dispatch_at.clear()
	_cancel_deferred_all()

func reset_session() -> void:
	_session_id += 1
	_fresh_at.clear()
	_last_dispatch_at.clear()
	_cancel_deferred_all(SESSION_OVER)
	_by_key.clear()
	if _active_terminal != null:
		_active_terminal.state = DialogQuery.State.CANCELLED
		_active_terminal = null
	_now_offset = 0.0
	queue_changed.emit()
	session_reset.emit()

func build_query(kind: String, command: String, opts: Dictionary = {}) -> DialogQuery:
	_next_id += 1
	var q := DialogQuery.new()
	q.id = _next_id
	q.kind = kind.strip_edges().to_lower()
	q.command = command
	q.args = str(opts.get("args", ""))
	q.context = str(opts.get("context", ""))
	q.session_id = _session_id
	q.character = _character
	q.key = DialogQuery.make_key(_session_id, _character, q.kind, q.args, q.context)
	q.origin = TypedRead.int_of(opts, "origin", DialogQuery.Origin.DIALOG_EXPLICIT) as DialogQuery.Origin
	q.transport = TypedRead.int_of(opts, "transport", DialogQuery.Transport.TERMINAL) as DialogQuery.Transport
	q.priority = TypedRead.int_of(opts, "priority", DialogQuery.Priority.SPECULATIVE if q.is_automatic() else DialogQuery.Priority.EXPLICIT) as DialogQuery.Priority
	q.reader = TypedRead.text(opts, "reader", "")
	q.scope = TypedRead.text(opts, "scope", "")
	q.subject = TypedRead.text(opts, "subject", "")
	q.window_id = TypedRead.text(opts, "window_id", "")
	q.page_id = TypedRead.text(opts, "page_id", "")
	q.manual = TypedRead.flag(opts, "manual", false)
	q.echo_line = TypedRead.flag(opts, "echo_line", true)
	q.source = TypedRead.text(opts, "source", "")
	q.created_at = now()
	q.timeout_s = TypedRead.num(opts, "timeout_s", DEFAULT_TIMEOUT_S)
	q.on_complete = opts.get("on_complete", Callable()) as Callable
	q.on_defer = opts.get("on_defer", Callable()) as Callable
	q.on_fail = opts.get("on_fail", Callable()) as Callable
	return q

func request(query: DialogQuery) -> Dictionary:
	if query == null:
		return {"outcome": Outcome.REFUSED, "query": null, "reason": "Missing query."}
	if query.key.is_empty():
		query.session_id = _session_id
		query.character = _character
		query.key = DialogQuery.make_key(_session_id, _character, query.kind, query.args, query.context)

	var tracking_on: bool = tracking_source.is_valid() and TypedRead.flag_of(tracking_source.call(), false)
	if query.is_automatic() and is_consequential(query.command, tracking_on):
		return _refuse(query, "Automatic consequential command blocked.")

	# Deduplication: at most one outstanding request per key.
	var existing: DialogQuery = _by_key.get(query.key, null)
	if existing != null and existing.is_active():
		if existing.state == DialogQuery.State.DISMISSED and existing.is_terminal_captured() \
				and terminal_busy_source.is_valid() and not TypedRead.flag_of(terminal_busy_source.call(), false):
			_by_key.erase(existing.key)
			if _active_terminal == existing:
				_active_terminal = null
		else:
			if int(query.priority) > int(existing.priority):
				existing.priority = query.priority
			if existing.state == DialogQuery.State.DISMISSED:
				existing.state = DialogQuery.State.PENDING
			if existing.state == DialogQuery.State.DEFERRED:
				existing.wait_in_queue()
			return {"outcome": Outcome.ATTACHED, "query": existing, "reason": ""}

	# Freshness check (bypassed by manual refresh or explicit non-cached queries).
	var ttl: float = freshness_for(query.kind)
	if not query.manual and ttl > 0.0 and is_fresh(query.kind, query.args, query.context):
		query.state = DialogQuery.State.COMPLETED
		return {"outcome": Outcome.FRESH, "query": query, "reason": ""}

	# 2-second minimum interval between identical manual refresh dispatches.
	if query.manual and _last_dispatch_at.has(query.key):
		var since: float = now() - float(_last_dispatch_at[query.key])
		if since < MANUAL_COOLDOWN_S:
			return _refuse(query, "Please wait a moment before refreshing again.", Outcome.COOLDOWN)

	# Safety / gate check.
	var safety: Dictionary = check_safety(query)
	if not TypedRead.flag(safety, "ok"):
		if TypedRead.flag(safety, "deferrable"):
			return _enqueue_deferred(query, TypedRead.text(safety, "reason"))
		return _refuse(query, TypedRead.text(safety, "reason"))

	# Serialization for terminal-captured queries across SkillIntelState & TextReaderState.
	if query.is_terminal_captured() and query.priority != DialogQuery.Priority.PAGER and _terminal_busy():
		return _enqueue_deferred(query, "Waiting for the current reply.")

	return _dispatch(query)

func check_safety(query: DialogQuery) -> Dictionary:
	if gate == null:
		return {"ok": true, "deferrable": false, "reason": ""}
	if not gate.playing():
		return {"ok": false, "deferrable": false, "reason": "Not sent. Enter the game first."}
	if query.is_automatic():
		var auto_why: String = gate.why_not(SessionGate.ASK)
		if not auto_why.is_empty():
			return _classify_gate_reason(auto_why, true)
	else:
		var send_why: String = gate.why_not(SessionGate.SEND)
		if not send_why.is_empty():
			return _classify_gate_reason(send_why, false)
	if query.is_terminal_captured() and query.priority != DialogQuery.Priority.PAGER \
			and pager_active_source.is_valid() and TypedRead.flag_of(pager_active_source.call(), false):
		return {"ok": false, "deferrable": query.is_automatic(), "reason": "Wait for the next page or stop the MUME pager."}
	return {"ok": true, "deferrable": false, "reason": ""}

static func _classify_gate_reason(why: String, automatic: bool) -> Dictionary:
	if why == SessionGate.FIGHTING:
		return {"ok": false, "deferrable": automatic, "reason": "Waiting until combat ends"}
	if why == SessionGate.TRADE_RUNNING:
		return {"ok": false, "deferrable": automatic, "reason": "Waiting for trade to finish"}
	if why in [SessionGate.UNANSWERED, SessionGate.TOO_SOON, SessionGate.UNKNOWN]:
		return {"ok": false, "deferrable": automatic, "reason": "Waiting for a safe moment"}
	return {"ok": false, "deferrable": false, "reason": why}

func _terminal_busy() -> bool:
	if _active_terminal != null and _active_terminal.is_in_flight():
		return true
	return terminal_busy_source.is_valid() and TypedRead.flag_of(terminal_busy_source.call(), false)

func _enqueue_deferred(query: DialogQuery, reason: String) -> Dictionary:
	# Replace an older unsent selection for the same window.
	if not query.window_id.is_empty():
		for i: int in range(_deferred.size() - 1, -1, -1):
			var prev: DialogQuery = _deferred[i]
			if prev.window_id == query.window_id and prev.priority <= query.priority:
				_deferred.remove_at(i)
				_by_key.erase(prev.key)
				prev.drop_from_queue(DialogQuery.State.CANCELLED, CANCELLED)
	query.state = DialogQuery.State.DEFERRED
	query.defer_reason = reason
	query.wait_in_queue()
	query.created_at = now()
	_deferred.append(query)
	_by_key[query.key] = query
	queue_changed.emit()
	query_deferred.emit(query, reason)
	if query.on_defer.is_valid():
		query.on_defer.call(query, reason)
	return {"outcome": Outcome.DEFERRED, "query": query, "reason": reason}

func _dispatch(query: DialogQuery) -> Dictionary:
	var sent: bool = true
	if query.is_terminal_captured():
		if not terminal_dispatcher.is_valid():
			return _refuse(query, "Dialog query sender is unavailable.")
		sent = query.send_by(terminal_dispatcher)
	if not sent:
		return _refuse(query, "Not sent.")
	var t: float = now()
	query.state = DialogQuery.State.PENDING
	query.dispatched_at = t
	query.last_activity_at = t
	query.waited_s = 0.0
	query.defer_reason = ""
	_last_dispatch_at[query.key] = t
	if query.is_terminal_captured() and query.priority != DialogQuery.Priority.PAGER:
		var reader_armed: bool = not terminal_busy_source.is_valid() or TypedRead.flag_of(terminal_busy_source.call(), false)
		if reader_armed:
			_by_key[query.key] = query
			_active_terminal = query
		else:
			query.state = DialogQuery.State.COMPLETED
			query.completed_at = t
			queue_changed.emit()
			query_dispatched.emit(query)
			query_completed.emit(query, true)
			if query.on_complete.is_valid():
				query.on_complete.call(query, true)
			return {"outcome": Outcome.DISPATCHED, "query": query, "reason": ""}
	elif query.priority != DialogQuery.Priority.PAGER:
		_by_key[query.key] = query
	queue_changed.emit()
	query_dispatched.emit(query)
	return {"outcome": Outcome.DISPATCHED, "query": query, "reason": ""}

func _refuse(query: DialogQuery, reason: String, outcome: Outcome = Outcome.REFUSED) -> Dictionary:
	query.drop_from_queue(DialogQuery.State.IDLE, reason)
	query.error_reason = reason
	query_refused.emit(query, reason)
	if query.on_fail.is_valid():
		query.on_fail.call(query, reason)
	return {"outcome": outcome, "query": query, "reason": reason}

func complete_active(success: bool = true, reason: String = "") -> void:
	if _active_terminal == null:
		pump_deferred()
		return
	var query: DialogQuery = _active_terminal
	_active_terminal = null
	_finish_query(query, success, reason)
	pump_deferred()

func complete_for_reader(reader_name: String, owner: DialogQuery = null, success: bool = true, reason: String = "") -> void:
	if _active_terminal == null:
		pump_deferred()
		return
	if owner != null:
		if owner != _active_terminal:
			return
	elif not reader_name.is_empty() and not _active_terminal.reader.is_empty() and _active_terminal.reader != reader_name:
		return
	complete_active(success, reason)

const READER_KINDS: Dictionary = {
	"skill_intel": ["who", "where", "whois", "quests", "achievements", "track", "scout", "locate"],
	"text_reader": ["global_board", "room_board", "help_subjects", "local_map", "world_map", "local_weather", "world_weather", "board_action", "pager", "doc"],
}

func clear_reader(reader_name: String) -> void:
	var kinds: Array = READER_KINDS.get(reader_name, [])
	if reader_name.is_empty():
		_fresh_at.clear()
		_last_dispatch_at.clear()
	elif not kinds.is_empty():
		for kind: String in kinds:
			invalidate_kind(kind)
			for key: String in _last_dispatch_at.keys():
				var parts: PackedStringArray = key.split("|")
				if parts.size() >= 3 and parts[2] == kind:
					_last_dispatch_at.erase(key)
	if _active_terminal != null and (reader_name.is_empty() or _active_terminal.reader == reader_name):
		var stale: DialogQuery = _active_terminal
		_active_terminal = null
		_by_key.erase(stale.key)
		_fresh_at.erase(stale.key)
		_last_dispatch_at.erase(stale.key)
		stale.state = DialogQuery.State.CANCELLED
		queue_changed.emit()
		pump_deferred()

func complete_by_key(key: String, success: bool = true, reason: String = "") -> void:
	var query: DialogQuery = _by_key.get(key, null)
	if query == null:
		return
	if _active_terminal == query:
		_active_terminal = null
	_finish_query(query, success, reason)
	pump_deferred()

func _finish_query(query: DialogQuery, success: bool, reason: String) -> void:
	_by_key.erase(query.key)
	if success:
		query.state = DialogQuery.State.COMPLETED
		query.completed_at = now()
		if freshness_for(query.kind) > 0.0:
			mark_fresh(query.key, query.completed_at)
	else:
		query.state = DialogQuery.State.EXPIRED if reason == "timeout" else DialogQuery.State.IDLE
		query.error_reason = reason
	queue_changed.emit()
	query_completed.emit(query, success)
	if query.on_complete.is_valid():
		query.on_complete.call(query, success)

func on_pager_changed(active: bool) -> void:
	if _active_terminal == null:
		return
	if active:
		_active_terminal.state = DialogQuery.State.PAGING
	elif _active_terminal.state == DialogQuery.State.PAGING:
		_active_terminal.state = DialogQuery.State.PENDING
		_active_terminal.touch(now())

func note_activity() -> void:
	if _active_terminal != null and _active_terminal.is_in_flight():
		_active_terminal.touch(now())

func cancel_deferred_window(window_id: String) -> void:
	if window_id.is_empty():
		return
	var changed: bool = false
	for i: int in range(_deferred.size() - 1, -1, -1):
		var query: DialogQuery = _deferred[i]
		if query.window_id == window_id:
			_deferred.remove_at(i)
			_by_key.erase(query.key)
			query.drop_from_queue(DialogQuery.State.CANCELLED, CANCELLED)
			changed = true
	if changed:
		queue_changed.emit()

func cancel_window(window_id: String) -> void:
	if window_id.is_empty():
		return
	var changed: bool = false
	for i: int in range(_deferred.size() - 1, -1, -1):
		var query: DialogQuery = _deferred[i]
		if query.window_id == window_id:
			_deferred.remove_at(i)
			_by_key.erase(query.key)
			query.drop_from_queue(DialogQuery.State.CANCELLED, CANCELLED)
			changed = true
	if _active_terminal != null and _active_terminal.window_id == window_id and _active_terminal.is_in_flight():
		_active_terminal.state = DialogQuery.State.DISMISSED
		changed = true
	if changed:
		queue_changed.emit()

func cancel_page(window_id: String, page_id: String) -> void:
	var changed: bool = false
	for i: int in range(_deferred.size() - 1, -1, -1):
		var query: DialogQuery = _deferred[i]
		if query.window_id == window_id and query.page_id == page_id:
			_deferred.remove_at(i)
			_by_key.erase(query.key)
			query.drop_from_queue(DialogQuery.State.CANCELLED, CANCELLED)
			changed = true
	if changed:
		queue_changed.emit()

func _cancel_deferred_all(why: String = CANCELLED) -> void:
	if _deferred.is_empty():
		return
	for query: DialogQuery in _deferred:
		_by_key.erase(query.key)
		query.drop_from_queue(DialogQuery.State.CANCELLED, why)
	_deferred.clear()
	queue_changed.emit()

func drop_deferred(reason: String) -> void:
	var dropped: Array[DialogQuery] = _deferred.duplicate()
	_cancel_deferred_all(reason)
	for query: DialogQuery in dropped:
		query.state = DialogQuery.State.EXPIRED
		query.error_reason = reason
		query_expired.emit(query)
		if query.on_fail.is_valid():
			query.on_fail.call(query, reason)

func tick(delta: float = 0.0) -> void:
	if delta > 0.0 and not clock.is_valid():
		_now_offset += delta
	var t: float = now()
	if _active_terminal != null:
		if delta > 0.0 and (_active_terminal.state == DialogQuery.State.PENDING or _active_terminal.state == DialogQuery.State.DISMISSED):
			_active_terminal.waited_s += delta
		if _active_terminal.is_expired(t):
			var expired: DialogQuery = _active_terminal
			_active_terminal = null
			_by_key.erase(expired.key)
			expired.state = DialogQuery.State.EXPIRED
			expired.error_reason = "MUME did not answer in time."
			queue_changed.emit()
			query_expired.emit(expired)
			if expired.on_fail.is_valid():
				expired.on_fail.call(expired, expired.error_reason)
	for i: int in range(_deferred.size() - 1, -1, -1):
		var waiting: DialogQuery = _deferred[i]
		if waiting.defer_reason == "Waiting until combat ends":
			continue
		if delta > 0.0:
			waiting.waited_s += delta
		if waiting.is_defer_expired(t):
			_deferred.remove_at(i)
			_by_key.erase(waiting.key)
			waiting.error_reason = "MUME has not answered the last question yet."
			waiting.drop_from_queue(DialogQuery.State.EXPIRED, waiting.error_reason)
			queue_changed.emit()
			query_expired.emit(waiting)
			if waiting.on_fail.is_valid():
				waiting.on_fail.call(waiting, waiting.error_reason)
	pump_deferred()

func pump_deferred() -> void:
	if _deferred.is_empty() or (gate != null and gate.question_open()):
		return
	var best_idx: int = -1
	var best_priority: int = -1
	for i: int in range(_deferred.size()):
		var candidate: DialogQuery = _deferred[i]
		if candidate.is_terminal_captured() and _terminal_busy():
			continue
		var safety: Dictionary = check_safety(candidate)
		if not TypedRead.flag(safety, "ok"):
			if not TypedRead.flag(safety, "deferrable"):
				_deferred.remove_at(i)
				_by_key.erase(candidate.key)
				_refuse(candidate, str(safety["reason"]))
				queue_changed.emit()
				return
			continue
		if int(candidate.priority) > best_priority:
			best_priority = int(candidate.priority)
			best_idx = i
	if best_idx < 0:
		return
	var next: DialogQuery = _deferred[best_idx]
	_deferred.remove_at(best_idx)
	_by_key.erase(next.key)
	_dispatch(next)
