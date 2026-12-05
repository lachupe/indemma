class_name ImportantLog
extends Node

# The prioritised Log's session side (TODO 9.7b; the spec's section 37, module MMapper.Log). MMapper ranks every line
# it read from MUME from 0 to 10 by its rules and sends those above 0 as MMapper.Log.Line, beside the full transcript
# on MMapper.Terminal.Output, which it keeps sending unchanged. This keeps the last LIMIT of those lines and the rules
# as MMapper last sent them (MMapper.Log.Rules), and sends the user's edits back: SetRule, DeleteRule, and Explain to
# ask what MMapper made of a line (its suggested template and the rule that ranked it). MMapper applies the rules;
# the client only edits them.
#
# available() is true once MMapper.Session.State says `log` >= 1 on this connection. While it is false (an older
# MMapper, no session yet, the link lost) no Line comes, and a consumer must show the full stream
# (MMapper.Terminal.Output) instead of this feed, so that nothing is lost; `availability_changed` says when to switch.
#
# Each Line comes as soon as MMapper ranked it (FEAT.423 step 5d dropped MMapper's batching window): one line_added per
# package, as before, when a window's lines came as one burst of packages; the view appends one entry at a time, so
# no batching is needed here.
#
# For the Log view (the HUD's): entries() is the ring, oldest first; line_added(entry) with each new one. An entry is
# the Line's fields as received ({seq, text (ANSI), plain, priority, route "log"|"screen", tags, about, rule}) plus
# `received`, the unix time it arrived. route "screen" asks for the line on screen as well.
# For the rule editor (LogRuleEditor): explain(), set_rule(), delete_rule(), rules(), and the explained / rule_saved
# signals; RuleSaved answers carry the requestId set_rule() and delete_rule() returned.
#
# Only the driving client may set or delete rules; MMapper answers an observer's with MMapper.Session.Error
# `read-only`, which this turns into a failed rule_saved for the oldest request still waiting.
#
# The user's rules are the client's to keep (ADR 0170: MMapper saves nothing): with `rules_path` set (a run that keeps
# state; RULES_FILE), the user layer MMapper last sent while this client drove -- its rules without their ids, and the
# default rules switched off -- is written there, and a fresh MMapper (the embedded core, at each start of the game) whose
# Log.Rules has an empty user layer is given them again once per connection: SetRule for each rule, DeleteRule for each
# default switched off. An MMapper that has rules of its own (an older one, with its MMapper-log-rules.json) is not
# overwritten; its rules are kept here instead.

## A Line arrived and was kept: its fields as received, plus `received` (unix seconds).
signal line_added(entry: Dictionary)
## MMapper.Log.Rules, as received: {version, file, user: [rule...], disabled: [id...], defaults (a count), inactive}.
signal rules_changed(rules: Dictionary)
## MMapper.Log.Explained, as received: {text, template, tags, names, priority, rule (an id or null)}.
signal explained(fields: Dictionary)
## MMapper.Log.RuleSaved, as received: {requestId, ok, id, samplePriority} or {requestId, ok: false, error}.
signal rule_saved(fields: Dictionary)
## available() changed.
signal availability_changed(on: bool)
signal watch_line(watch: String, entry: Dictionary)

## How many Lines are kept.
const LIMIT: int = 1000
const ROUTES: PackedStringArray = ["log", "screen"]
const WATCH_STUB_UNTIL: String = "FEAT.525"
## Where a run that keeps state keeps the user's rules: {"user": [rule without id...], "disabled": [id...]}.
const RULES_FILE: String = "user://log-rules.json"

## (package: String, payload: Variant): MumeLink.send_package.
var send_package: Callable
## () -> float: the time an entry is stamped with; the system's unix time but in a test.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall
## MMapper.Session.State's `log`: the version of the Log, 0 where MMapper has none.
var version: int = 0
## How many Lines arrived in all, and requests went out, for the checks.
var received: int = 0
var sent: int = 0
## (entry: Dictionary) -> bool: whether a Line is gagged (CommandEngine.gags_entry(): the player's `#gag` actions,
## FEAT.368), on top of MMapper's ranking. A gagged Line is neither kept nor told; the Transcript (Main) still has it.
var gag: Callable
## How many Lines gag kept out.
var gagged: int = 0
var watched: int = 0
## The file the user's rules are kept in (RULES_FILE), "" for none (a test, a capture).
var rules_path: String = ""
## How many rules and switched-off defaults were sent again on this connection, for the checks and the log.
var restored: int = 0
## (entry: Dictionary) -> Dictionary: a kept Line's Highlight style (HighlightList.highlight(), FEAT.43), {} for none;
## kept as the entry's `highlight` for the Log's view to draw. Tried after gag: a gagged Line is not highlighted.
var highlight: Callable

var _entries: Array[Dictionary] = []
var _rules: Dictionary = {}
var _next_request: int = 0
## The requestIds of SetRule and DeleteRule not answered yet, oldest first.
var _pending: PackedStringArray = []
## MMapper.Session.State's role on this connection; Log.Rules arrived on it; the kept rules were dealt with on it.
var _role: String = ""
var _have_rules: bool = false
var _settled: bool = false
## The requestIds of the rules sent again, not answered yet: the Rules between are partial, not kept.
var _restoring: PackedStringArray = []
## What was last written to rules_path, so that the same rules are not written again.
var _written: String = ""

func _init() -> void:
	name = "ImportantLog"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.MMAPPER_LOG_LINE, Protocol.MMAPPER_LOG_RULES, Protocol.MMAPPER_LOG_EXPLAINED,
		Protocol.MMAPPER_LOG_RULE_SAVED], receive)
	router.on_session_state(on_session_state)
	router.on_link_state(on_link_state)
	router.on_error(on_protocol_error)

## Whether MMapper ranks the lines on this connection. False: show the full stream instead (see the header).
func available() -> bool:
	return version >= 1

## The kept Lines, oldest first (a copy of the ring; the entries themselves are shared).
func entries() -> Array[Dictionary]:
	return _entries.duplicate()

## The rules as MMapper last sent them; empty until it has.
func rules() -> Dictionary:
	return _rules

## The user's rule `id` from rules(), or an empty Dictionary (a default's body is not sent, only their count).
func user_rule(id: String) -> Dictionary:
	for rule: Variant in _rules.get("user", []):
		if rule is Dictionary and str((rule as Dictionary).get("id", "")) == id:
			return rule
	return {}

## Asks MMapper what it made of `text` (a line's plain text); the answer comes as `explained`.
func explain(text: String) -> void:
	var plain: String = text.strip_edges()
	if plain.is_empty() or not send_package.is_valid():
		return
	sent += 1
	send_package.call(Protocol.MMAPPER_LOG_EXPLAIN, {"text": plain})

## Adds `rule` (no `id`) or replaces the user's rule with its `id`; `sample` is the line it was made from, for
## RuleSaved's samplePriority. Returns the requestId its RuleSaved will carry, or "" when nothing was sent: the rule
## fails validate(), or there is no link.
func set_rule(rule: Dictionary, sample: String = "") -> String:
	if not validate(rule).is_empty() or not send_package.is_valid():
		return ""
	var payload: Dictionary = {"requestId": next_request(), "rule": rule.duplicate(true)}
	if not sample.strip_edges().is_empty():
		payload["sample"] = sample.strip_edges()
	return _send(Protocol.MMAPPER_LOG_SET_RULE, payload)

## Deletes the user's rule `id`, or switches the default `id` (d.*) off. Returns the requestId, or "".
func delete_rule(id: String) -> String:
	if id.strip_edges().is_empty() or not send_package.is_valid():
		return ""
	return _send(Protocol.MMAPPER_LOG_DELETE_RULE, {"requestId": next_request(), "id": id.strip_edges()})

## Why `rule` would not be sent, or "" when it would: priority an integer 0-10, a non-empty `text` or `tags`, and a
## `route` of "log" or "screen" where it has one. MMapper checks the rest (`invalid-rule`).
static func validate(rule: Dictionary) -> String:
	var priority: Variant = rule.get("priority")
	if not (priority is int or (priority is float and is_equal_approx(priority, roundf(priority)))):
		return "priority is not a whole number"
	if int(priority) < 0 or int(priority) > 10:
		return "priority is not between 0 and 10"
	var text: Variant = rule.get("text", "")
	var tags: Variant = rule.get("tags", [])
	var has_text: bool = text is String and not (text as String).strip_edges().is_empty()
	var has_tags: bool = (tags is Array and not (tags as Array).is_empty()) or (tags is PackedStringArray and not (tags as PackedStringArray).is_empty())
	if not has_text and not has_tags:
		return "neither text nor tags"
	if rule.has("route") and not str(rule["route"]) in ROUTES:
		return "route is neither log nor screen"
	return ""

func next_request() -> String:
	_next_request += 1
	return "r%d" % _next_request

func _send(package: String, payload: Dictionary) -> String:
	var id: String = payload["requestId"]
	_pending.append(id)
	sent += 1
	send_package.call(package, payload)
	return id

func receive(package: String, payload: Variant) -> void:
	match package:
		Protocol.MMAPPER_LOG_LINE:
			# One Line a package; a batch as an Array is taken too.
			if payload is Array:
				for each: Variant in payload:
					if each is Dictionary:
						add_line(each)
			elif payload is Dictionary:
				add_line(payload)
		Protocol.MMAPPER_LOG_RULES:
			if payload is Dictionary:
				_rules = payload
				_have_rules = true
				rules_changed.emit(_rules)
				keep_rules()
		Protocol.MMAPPER_LOG_EXPLAINED:
			if payload is Dictionary:
				explained.emit(payload)
		Protocol.MMAPPER_LOG_RULE_SAVED:
			if payload is Dictionary:
				var at: int = _pending.find(str((payload as Dictionary).get("requestId", "")))
				if at >= 0:
					_pending.remove_at(at)
				var restoring: int = _restoring.find(str((payload as Dictionary).get("requestId", "")))
				if restoring >= 0:
					_restoring.remove_at(restoring)
				rule_saved.emit(payload)

func add_line(fields: Dictionary) -> void:
	if gag.is_valid() and bool(gag.call(fields)):
		gagged += 1
		return
	var entry: Dictionary = fields.duplicate()
	entry["received"] = float(clock.call())
	if highlight.is_valid():
		var style: Dictionary = highlight.call(fields)
		if not style.is_empty():
			entry["highlight"] = style
	_entries.append(entry)
	while _entries.size() > LIMIT:
		_entries.pop_front()
	received += 1
	if str(entry.get("route", "")) == "watch":
		watched += 1
		watch_line.emit(str(entry.get("watch", "")), entry)
	line_added.emit(entry)

func on_session_state(payload: Dictionary) -> void:
	_set_version(SessionState.of(payload).capability("log"))
	_role = str(payload.get("role", _role))
	if not _settled:
		keep_rules()

## A new connection knows nothing of the Log until its Session.State says so; requests waiting get no answer.
func on_link_state(state: String) -> void:
	if state != "connected":
		_pending.clear()
		_set_version(0)
		_role = ""
		_have_rules = false
		_settled = false
		_restoring.clear()
		restored = 0

## An observer's SetRule or DeleteRule is refused with the session's `read-only` error, which names no request.
func on_protocol_error(code: String, _message: String) -> void:
	if code != "read-only" or _pending.is_empty():
		return
	var id: String = _pending[0]
	_pending.remove_at(0)
	rule_saved.emit({"requestId": id, "ok": false, "error": "read-only"})

func _set_version(next: int) -> void:
	var was: bool = available()
	version = next
	if was != available():
		availability_changed.emit(available())

## The rules kept in `rules_path`: {"user": [...], "disabled": [...]}, empty lists where there is no file.
func kept_rules() -> Dictionary:
	var data: Variant = JsonFile.read_if_exists(rules_path) if not rules_path.is_empty() else null
	var fields: Dictionary = data if data is Dictionary else {}
	var user: Variant = fields.get("user", [])
	var disabled: Variant = fields.get("disabled", [])
	return {"user": user if user is Array else [], "disabled": disabled if disabled is Array else []}

## Once per connection, while this client drives and MMapper's rules are in: a fresh MMapper's empty user layer gets the
## kept rules again; else (and after) the user layer as MMapper sends it is kept.
func keep_rules() -> void:
	if rules_path.is_empty() or not _have_rules or _role != "driving":
		return
	var user: Array = _rules.get("user", []) if _rules.get("user") is Array else []
	var disabled: Array = _rules.get("disabled", []) if _rules.get("disabled") is Array else []
	if not _settled:
		_settled = true
		var kept: Dictionary = kept_rules()
		_written = JsonFile.text(kept, JsonFile.Style.SORTED)
		if user.is_empty() and disabled.is_empty() and not ((kept["user"] as Array).is_empty() and (kept["disabled"] as Array).is_empty()):
			restore(kept)
			return
	if not _restoring.is_empty():
		return
	var rules: Array = []
	for rule: Variant in user:
		if rule is Dictionary:
			var bare: Dictionary = (rule as Dictionary).duplicate(true)
			bare.erase("id")
			rules.append(bare)
	var text: String = JsonFile.text({"user": rules, "disabled": disabled.duplicate()}, JsonFile.Style.SORTED)
	if text != _written:
		IoQueue.replace(rules_path, text)
		_written = text

## Sends the kept rules to MMapper: each rule anew, each default switched off again.
func restore(kept: Dictionary) -> void:
	for rule: Variant in kept["user"]:
		if rule is Dictionary:
			var id: String = set_rule(rule as Dictionary)
			if not id.is_empty():
				_restoring.append(id)
				restored += 1
	for id: Variant in kept["disabled"]:
		var request: String = delete_rule(str(id))
		if not request.is_empty():
			_restoring.append(request)
			restored += 1
