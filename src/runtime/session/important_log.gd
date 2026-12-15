class_name ImportantLog
extends Node

signal line_added(entry: Dictionary)
signal incoming(verdict: Dictionary)
signal availability_changed(on: bool)
signal watch_line(watch: String, entry: Dictionary)

const LIMIT: int = 1000
const WATCH_STUB_UNTIL: String = "FEAT.525"

var version: int = 0
var received: int = 0
var fate: Callable
var gagged: int = 0
var _last_sequence: int = -1
var watched: int = 0
var noticed: Callable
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

func add_line(fields: Dictionary, live: bool = false) -> void:
	var verdict: Dictionary = fate.call(fields) if fate.is_valid() else {}
	if live:
		var sequence: int = TypedRead.int_of(fields, "seq", -1)
		var fresh: bool = sequence < 0 or sequence > _last_sequence
		_last_sequence = maxi(sequence, _last_sequence)
		if fresh and not verdict.is_empty() and not TypedRead.flag(fields, "local") and "echo" not in fields.get("tags", []):
			incoming.emit(verdict)
	if not verdict.is_empty() and int(verdict["level"]) == 0:
		gagged += 1
		return
	var entry: Dictionary = fields.duplicate()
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

func on_link_state(state: String) -> void:
	if state != "connected":
		_last_sequence = -1
		_set_version(0)

func _set_version(next: int) -> void:
	var was: bool = available()
	version = next
	if was != available():
		availability_changed.emit(available())
