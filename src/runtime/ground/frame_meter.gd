class_name FrameMeter
extends RefCounted

const LIMIT_USEC: int = 25000
var frame: int = -1
var spent: int = 0
var most: int = 0
var over: int = 0
var total: int = 0
var _depth: int = 0
var _started: int = 0

func begin() -> void:
	if _depth == 0:
		_started = Time.get_ticks_usec()
	_depth += 1

func end() -> void:
	_depth -= 1
	if _depth == 0:
		add(Time.get_ticks_usec() - _started)

func add(usec: int) -> void:
	var now: int = Engine.get_process_frames()
	if now != frame:
		frame = now
		spent = 0
	var was_over: bool = spent > LIMIT_USEC
	spent += usec
	total += usec
	most = maxi(most, spent)
	if spent > LIMIT_USEC and not was_over:
		over += 1

func reset() -> void:
	frame = -1
	spent = 0
	most = 0
	over = 0
	total = 0
