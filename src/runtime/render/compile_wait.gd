class_name CompileWait
extends RefCounted

const SETTLE_LEAST_MS: int = 100
const SETTLE_MOST_MS: int = 5000

var cap_ms: int = 120000
var marker_ms: int = -1
var quiet_ms: int = -1

var _clock: WorkerClock = WorkerClock.new()
var _marker: int = -1
var _marker_low: int = -1
var _begun: bool = false
var _since_ms: int = 0
var _asked_since: int = 0
var _waited_since_ms: int = 0
var _marker_done_ms: int = -1
var _settle_until_ms: int = -1
var _settle: bool = false
var _settle_unasked: bool = false
var _quick: bool = false


static func pipelines_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


func begun() -> bool:
	return _begun


func begin(since_ms: int, asked_since: int, waited_since_ms: int, settle: bool, settle_unasked: bool, quick: bool) -> void:
	finish()
	_since_ms = since_ms
	_asked_since = asked_since
	_waited_since_ms = waited_since_ms
	_settle = settle
	_settle_unasked = settle_unasked
	_quick = quick
	_settle_until_ms = -1
	_marker_done_ms = -1
	marker_ms = -1
	quiet_ms = -1
	_marker = Workers.start(_noop, null, true, "CompileWait marker")
	_marker_low = Workers.start(_noop, null, false, "CompileWait marker (low priority)")
	_begun = true


func through(now: int = Time.get_ticks_msec()) -> bool:
	if not _begun:
		return true
	if _marker >= 0:
		if not (WorkerThreadPool.is_task_completed(_marker) and WorkerThreadPool.is_task_completed(_marker_low)):
			return false
		_finish_markers()
		_marker_done_ms = now
		marker_ms = now - _waited_since_ms
		_settle_until_ms = now + (settle_ms(now) if _settle and not _clock.readable() else 0)
		_clock.restart()
		return false
	if now < _settle_until_ms:
		return false
	if not (_compiled() or now - _waited_since_ms > cap_ms):
		return false
	quiet_ms = now - _marker_done_ms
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
	_finish_markers()
	_begun = false


func _compiled() -> bool:
	return _clock.through() if _quick else _clock.compiled()


func _finish_markers() -> void:
	if _marker >= 0:
		WorkerThreadPool.wait_for_task_completion(_marker)
		WorkerThreadPool.wait_for_task_completion(_marker_low)
		_marker = -1
		_marker_low = -1


func _noop() -> void:
	pass
