class_name WayDraft
extends RefCounted

var _shape: Callable
var _sent: bool = false
var _done: bool = false
var _parts: Array = []

func _init(shape: Callable) -> void:
	_shape = shape

func send() -> Callable:
	_sent = true
	return _shape

func unsent() -> bool:
	return not _sent and not _done

func waits() -> bool:
	return _sent and not _done

func take(made: Array) -> void:
	if not _done:
		_parts = made
		_done = true

func parts() -> Array:
	if not _done:
		take(_shape.call())
	return _parts
