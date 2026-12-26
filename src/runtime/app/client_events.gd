class_name ClientEvents
extends RefCounted

signal raised(name: String, payload: Variant)

const TARGET_PACKAGES: Array[String] = [Protocol.CHAR_VITALS, Protocol.ROOM_CHARS_SET, Protocol.ROOM_CHARS_ADD,
	Protocol.ROOM_CHARS_UPDATE, Protocol.ROOM_CHARS_REMOVE]
const RULE_CHANGES: Array[String] = ["actions", "includes"]

var engine: CommandEngine
var playing: Callable
var targets: TargetState
var _in_game: bool = false
var _room: String = ""
var _router: PackageRouter
var _picked: bool = false
var _target_known: bool = false
var _target_id: int = -1
var _target_word: String = ""

func listen(router: PackageRouter, lifecycle: SessionLifecycle, log_lines: ImportantLog) -> void:
	_router = router
	lifecycle.transitioned.connect(on_phase)
	router.on_every(on_package)
	router.on_session_state(on_session_state)
	router.on_position(on_position)
	log_lines.incoming.connect(on_line)
	targets.picked.connect(on_target)
	engine.changed.connect(on_rules_changed)

func on_phase(_from: int, to: int) -> void:
	match to:
		SessionLifecycle.Phase.CONNECTED:
			raised.emit(EventNames.CONNECTED, {})
		SessionLifecycle.Phase.DISCONNECTED:
			_leave(EventNames.DISCONNECTED)
		SessionLifecycle.Phase.LEFT_GAME:
			_leave(EventNames.LEFT)

func _leave(name: String) -> void:
	_in_game = false
	_room = ""
	_target_known = false
	raised.emit(name, {})

func on_package(package: String, payload: Variant) -> void:
	_note_playing()
	if _picked or package in TARGET_PACKAGES:
		var by_pick: bool = _picked
		_picked = false
		_raise_target(by_pick)
	raised.emit(package, payload)

func on_session_state(_payload: Dictionary) -> void:
	_note_playing()

func _note_playing() -> void:
	if _in_game or not playing.call():
		return
	_in_game = true
	raised.emit(EventNames.PLAYING, {})

func on_position(payload: Dictionary) -> void:
	var token: String = MumeLink.room_token(payload)
	if token.is_empty() or token == _room:
		return
	var before: String = _room
	_room = token
	if not before.is_empty():
		raised.emit(EventNames.ROOM, {"id": MumeLink.server_token(payload), "name": TypedRead.text(payload, "name")})

func on_target(_old: int, _id: int) -> void:
	if engine.in_event():
		_note_target()
	elif _router.routing():
		_picked = true
	else:
		_raise_target(true)

func on_rules_changed(what: String, _layer: InputProfile) -> void:
	if what in RULE_CHANGES and not (_target_known and engine.wants_event(EventNames.TARGET)):
		_note_target()

func _note_target() -> void:
	_target_known = engine.wants_event(EventNames.TARGET)
	if _target_known:
		_target_id = targets.target_id()
		_target_word = targets.target_word()

func _raise_target(by_pick: bool) -> void:
	var known: bool = _target_known
	var id: int = _target_id
	var word: String = _target_word
	_note_target()
	if not _target_known:
		return
	var moved: bool = (id != _target_id or word != _target_word) if known else by_pick
	if moved:
		raised.emit(EventNames.TARGET, {"word": _target_word, "name": targets.title_of(_target_id)})

func on_line(verdict: Dictionary) -> void:
	for key: String in ["kind_id", "class_id"]:
		var kind: String = TypedRead.text(verdict, key)
		if not kind.is_empty() and engine.wants_event(kind):
			raise_line(kind, verdict)

func raise_line(kind: String, verdict: Dictionary) -> void:
	var line: String = TypedRead.text(verdict, "cleaned")
	var parts: Dictionary = GroupCalls.split_line(line)
	var who: String = TypedRead.text(parts, "who")
	var named: String = LastTeller.teller(who)
	raised.emit(kind, {"line": line, "kind": kind, "level": TypedRead.int_of(verdict, "level"),
		"who": who if named.is_empty() else named, "said": TypedRead.text(parts, "said")})
