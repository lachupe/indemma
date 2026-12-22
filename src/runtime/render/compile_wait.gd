class_name CompileWait
extends RefCounted

const SETTLE_LEAST_MS: int = 100
const SETTLE_MOST_MS: int = 5000

var timed_out := false
var cap_ms: int = 120000
var marker_ms: int = -1
var quiet_ms: int = -1
var rounds_done: int = 0

var _clock: WorkerClock = WorkerClock.new()
var _marker: int = -1
var _marker_low: int = -1
static var _let_go: PackedInt64Array = []
var _begun: bool = false
var _since_ms: int = 0
var _asked_since: int = 0
var _waited_since_ms: int = 0
var _marker_done_ms: int = -1
var _settle_until_ms: int = -1
var _settle: bool = false
var _settle_unasked: bool = false
var _quick: bool = false
var _rounds: int = 0
var _round_least_ms: int = 0


static func pipelines_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


func begun() -> bool:
	return _begun


func begin(since_ms: int, asked_since: int, waited_since_ms: int, settle: bool, settle_unasked: bool, quick: bool) -> void:
	_let_go_markers()
	_since_ms = since_ms
	_asked_since = asked_since
	_waited_since_ms = waited_since_ms
	_settle = settle
	_settle_unasked = settle_unasked
	_quick = quick
	_rounds = 0
	_reset()
	_marker_low = Workers.start(CompileWait._noop, null, false, "CompileWait marker (low priority)")


func begin_rounds(rounds: int, waited_since_ms: int, least_ms: int) -> void:
	_let_go_markers()
	_since_ms = waited_since_ms
	_asked_since = pipelines_asked()
	_waited_since_ms = waited_since_ms
	_settle = false
	_settle_unasked = false
	_quick = true
	_rounds = rounds
	_round_least_ms = least_ms
	rounds_done = 0
	_reset()


func clock() -> WorkerClock:
	return _clock


func _reset() -> void:
	_settle_until_ms = -1
	_marker_done_ms = -1
	marker_ms = -1
	quiet_ms = -1
	_marker = Workers.start(CompileWait._noop, null, true, "CompileWait marker")
	timed_out = false
	_begun = true


func through(now: int = Time.get_ticks_msec()) -> bool:
	_collect()
	if not _begun:
		return true
	if _marker >= 0:
		if not (WorkerThreadPool.is_task_completed(_marker) and (_marker_low < 0 or WorkerThreadPool.is_task_completed(_marker_low))):
			if _rounds == 0 or now - _waited_since_ms <= cap_ms:
				return false
			_let_go_markers()
			timed_out = true
			_begun = false
			return true
		_let_go_markers()
		_marker_done_ms = now
		marker_ms = now - _waited_since_ms
		_settle_until_ms = now + (settle_ms(now) if _settle and not _clock.readable() else 0)
		if _rounds > 0 and not _clock.readable():
			_settle_until_ms = now + _round_least_ms
		_clock.restart()
		return false
	if now < _settle_until_ms:
		return false
	if not _compiled():
		if now - _waited_since_ms <= cap_ms:
			return false
		timed_out = true
	quiet_ms = now - _marker_done_ms
	rounds_done += 1
	if rounds_done < _rounds and not timed_out:
		_marker = Workers.start(CompileWait._noop, null, true, "CompileWait marker")
		return false
	_begun = false
	return true


func settle_ms(now: int) -> int:
	var took: int = now - _since_ms
	var asked: int = pipelines_asked() - _asked_since
	if asked <= 0:
		return mini(took, SETTLE_MOST_MS) if _settle_unasked else 0
	var each: float = float(took) * minf(OS.get_processor_count(), asked) / asked
	return clampi(int(each * 3.0), SETTLE_LEAST_MS, SETTLE_MOST_MS)


func finish() -> void:
	_let_go_markers()
	_begun = false


func markers_out() -> int:
	return _let_go.size() + (1 if _marker >= 0 else 0) + (1 if _marker_low >= 0 else 0)


func _compiled() -> bool:
	return _clock.through() if _quick else _clock.compiled()


func _let_go_markers() -> void:
	if _marker >= 0:
		_let_go.append(_marker)
		_marker = -1
	if _marker_low >= 0:
		_let_go.append(_marker_low)
		_marker_low = -1
	_collect()


static func _collect() -> void:
	var out: PackedInt64Array = []
	for task: int in _let_go:
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
		else:
			out.append(task)
	_let_go = out


static func _noop() -> void:
	pass
