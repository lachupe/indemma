class_name WayDraft
extends RefCounted

enum State { NEW, SENT, LOST, MADE }

var _shape: Callable
var _state := State.NEW
var _sent_msec: int = 0
var _parts: Array = []

func _init(shape: Callable) -> void:
	_shape = shape

func send() -> Callable:
	_state = State.SENT
	_sent_msec = Time.get_ticks_msec()
	return _shape

func unsent() -> bool:
	return _state == State.NEW

func waits() -> bool:
	return _state == State.SENT

func out_msec() -> int:
	return Time.get_ticks_msec() - _sent_msec if waits() else 0

func take(made: Variant) -> void:
	if _state == State.MADE:
		return
	if made is Array:
		_parts = made
		_state = State.MADE
	else:
		_state = State.LOST

func parts() -> Array:
	if _state != State.MADE:
		take(_shape.call())
	return _parts
