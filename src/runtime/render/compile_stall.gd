class_name CompileStall
extends RefCounted

const MOST_MS: int = 300000
const UNREAD_MOST_MS: int = 1800000
const LOOK_MOST_MS: int = 1000

var still_ms: int = 0
var _mark: Vector2i = Vector2i.ZERO
var _looked_ms: int = -1


func restart() -> void:
	still_ms = 0
	_looked_ms = -1


func hung(now: int, mark: Vector2i, clock: WorkerClock, drawing: bool = true) -> bool:
	if not drawing:
		restart()
		return false
	var first: bool = _looked_ms < 0
	var passed: int = 0 if first else clampi(now - _looked_ms, 0, LOOK_MOST_MS)
	_looked_ms = now
	var working: bool = clock.working()
	if first or working or mark != _mark:
		_mark = mark
		still_ms = 0
		return false
	still_ms += passed
	return still_ms > most_ms(clock.readable())


static func most_ms(readable: bool) -> int:
	return MOST_MS if readable else UNREAD_MOST_MS


static func window_draws() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	return DisplayServer.window_can_draw() and RenderingServer.render_loop_enabled
