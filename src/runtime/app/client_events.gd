class_name ClientEvents
extends RefCounted

signal raised(name: String, payload: Variant)

var engine: CommandEngine
var playing: Callable
var targets: TargetState
var _in_game: bool = false
var _room: String = ""

func listen(router: PackageRouter, lifecycle: SessionLifecycle, log_lines: ImportantLog) -> void:
	lifecycle.transitioned.connect(on_phase)
	router.on_every(on_package)
	router.on_session_state(on_session_state)
	router.on_position(on_position)
	log_lines.incoming.connect(on_line)
	targets.picked.connect(on_target)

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
	raised.emit(name, {})

func on_package(package: String, payload: Variant) -> void:
	_note_playing()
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
	if engine.wants_event(EventNames.TARGET):
		raised.emit(EventNames.TARGET, {"word": targets.target_word(), "name": targets.title_of(targets.target_id())})

func on_line(verdict: Dictionary) -> void:
	var kind: String = TypedRead.text(verdict, "kind_id")
	if kind.is_empty() or not engine.wants_event(kind):
		return
	var line: String = TypedRead.text(verdict, "cleaned")
	var parts: Dictionary = GroupCalls.split_line(line)
	var who: String = TypedRead.text(parts, "who")
	var named: String = LastTeller.teller(who)
	raised.emit(kind, {"line": line, "kind": kind, "level": TypedRead.int_of(verdict, "level"),
		"who": who if named.is_empty() else named, "said": TypedRead.text(parts, "said")})
