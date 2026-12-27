class_name ImportantLog
extends Node

signal line_added(entry: Dictionary)
signal line_recoloured(entry: Dictionary)
signal judged(fields: Dictionary, verdict: Dictionary)
signal incoming(verdict: Dictionary)
signal availability_changed(on: bool)
signal watch_line(watch: String, entry: Dictionary)

const LIMIT: int = 1000
const WATCH_STUB_UNTIL: String = "FEAT.525"
const LOCAL_DEDUP_WINDOW: float = 2.0
const INFO_ROUTE: String = "info"

var version: int = 0
var received: int = 0
var fate: Callable
var gagged: int = 0
var _last_sequence: int = -1
var watched: int = 0
var noticed: Callable
var moved: Callable
var held_for_info: Callable
var held: int = 0
var ignored_packages: int = 0
var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall

var _entries: Array[Dictionary] = []

func _init() -> void:
	name = "ImportantLog"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.MMAPPER_LOG_LINE], receive)
	router.on_each([Protocol.MMAPPER_LOG_RULES, Protocol.MMAPPER_LOG_EXPLAINED, Protocol.MMAPPER_LOG_RULE_SAVED], ignore_rules_package)
	router.on_session_state(on_session_state)
	router.on_link_state(on_link_state)

func available() -> bool:
	return version >= 1

func entries() -> Array[Dictionary]:
	return _entries.duplicate()

func ignore_rules_package(_package: String, _payload: Variant) -> void:
	ignored_packages += 1

func receive(_package: String, payload: Variant) -> void:
	if payload is Array:
		for each: Variant in payload:
			if each is Dictionary:
				add_line(each, true)
	elif payload is Dictionary:
		add_line(payload, true)

func add_local_group_tell(line: String) -> void:
	var clean: String = line.strip_edges()
	if clean.is_empty():
		return
	add_line({
		"plain": clean,
		"text": clean,
		"local": true,
		"priority": 10,
		"route": "log",
		"about": "group",
		"source": "group_tell",
		"tags": ["comm", "comm.gtell"],
	}, false)

func _recent_local_group_tell(plain: String) -> Dictionary:
	var target: String = LastTeller.comparable(plain).to_lower()
	var found: Dictionary = {}
	if target.is_empty():
		return found
	var now_t: float = float(clock.call()) if clock.is_valid() else 0.0
	var start: int = maxi(_entries.size() - 6, 0)
	for i: int in range(start, _entries.size()):
		var prev: Dictionary = _entries[i]
		if not TypedRead.flag(prev, "local") or str(prev.get("source", "")) != "group_tell":
			continue
		if now_t - float(prev.get("received", 0.0)) > LOCAL_DEDUP_WINDOW:
			continue
		if LastTeller.comparable(str(prev.get("plain", ""))).to_lower() != target:
			continue
		found = prev
		if AnsiText.dominant(str(prev.get("text", ""))).is_empty():
			break
	return found

func _take_colour(own: Dictionary, text: String) -> void:
	if AnsiText.dominant(text).is_empty() or not AnsiText.dominant(str(own.get("text", ""))).is_empty():
		return
	own["text"] = text
	line_recoloured.emit(own)

func add_line(fields: Dictionary, live: bool = false) -> void:
	var verdict: Dictionary = fate.call(fields) if fate.is_valid() else {}
	if not verdict.is_empty():
		judged.emit(fields, verdict)
	if live:
		var sequence: int = TypedRead.int_of(fields, "seq", -1)
		var fresh: bool = sequence < 0 or sequence > _last_sequence
		_last_sequence = maxi(sequence, _last_sequence)
		if "comm.gtell" in fields.get("tags", []):
			var own: Dictionary = _recent_local_group_tell(str(fields.get("plain", "")))
			if not own.is_empty():
				_take_colour(own, str(fields.get("text", "")))
				return
		if fresh and not verdict.is_empty() and not TypedRead.flag(fields, "local") and "echo" not in fields.get("tags", []):
			incoming.emit(verdict)
	if not verdict.is_empty() and int(verdict["level"]) == 0:
		gagged += 1
		return
	var entry: Dictionary = fields.duplicate()
	_annotate_spell(entry)
	entry["received"] = float(clock.call())
	if not verdict.is_empty():
		entry["ranked"] = TypedRead.int_of(fields, "priority", 2)
		entry["priority"] = int(verdict["level"])
		entry["fate"] = verdict
		var style: Dictionary = verdict.get("style", {})
		if not style.is_empty():
			entry["highlight"] = style
			if int(style["level"]) >= 3 and noticed.is_valid():
				noticed.call(str(style["line"]), style)
	if str(entry.get("route", "log")) == "log" and not TypedRead.flag(entry, "local") and held_for_info.is_valid() \
			and bool(held_for_info.call(entry)):
		entry["route"] = INFO_ROUTE
		held += 1
	var leaves: bool = moved.is_valid() and not verdict.is_empty() and bool(moved.call(verdict))
	if not leaves:
		_entries.append(entry)
		while _entries.size() > LIMIT:
			_entries.pop_front()
	received += 1
	if str(entry.get("route", "")) == "watch":
		watched += 1
		watch_line.emit(str(entry.get("watch", "")), entry)
	if not leaves:
		line_added.emit(entry)

func on_session_state(payload: Dictionary) -> void:
	_set_version(SessionState.of(payload).capability("log"))

func on_link_state(state: String) -> void:
	if state != "connected":
		_last_sequence = -1
		_set_version(0)

func _set_version(next: int) -> void:
	var was: bool = available()
	version = next
	if was != available():
		availability_changed.emit(available())

static func _annotate_spell(entry: Dictionary) -> void:
	if TypedRead.flag(entry, "local"):
		return
	var tags: Variant = entry.get("tags", [])
	if tags is Array or tags is PackedStringArray:
		for raw_tag: Variant in tags:
			var tag: String = str(raw_tag)
			if tag == "comm" or tag.begins_with("comm.") or tag == "echo":
				return
	var plain: String = TypedRead.text(entry, "plain")
	if plain.is_empty():
		plain = AnsiText.strip(TypedRead.text(entry, "text"))
	var spell: String = Spells.cast_line_spell(plain)
	if spell.is_empty():
		return
	var suffix: String = " (%s)" % spell
	if plain.strip_edges().ends_with(suffix):
		return
	if entry.has("plain"):
		entry["plain"] = _append_before_newline(str(entry["plain"]), suffix)
	if entry.has("text"):
		entry["text"] = _append_before_newline(str(entry["text"]), suffix)

static func _append_before_newline(text: String, suffix: String) -> String:
	if text.ends_with("\r\n"):
		return text.left(text.length() - 2) + suffix + "\r\n"
	if text.ends_with("\n"):
		return text.left(text.length() - 1) + suffix + "\n"
	return text + suffix
