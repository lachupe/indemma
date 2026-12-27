class_name CompileWait
extends RefCounted

const SETTLE_LEAST_MS: int = 100
const SETTLE_MOST_MS: int = 5000

enum Proof { ONE_ROUND, TWO_ROUNDS, STILL }

var timed_out := false
var marker_ms: int = -1
var quiet_ms: int = -1
var rounds_done: int = 0
var proof: Proof = Proof.STILL
var stall: CompileStall = CompileStall.new()
var asked: Callable = CompileWait.pipelines_asked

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
var _low_too: bool = false
var _rounds: int = 0
var _round_least_ms: int = 0


func _init(threads: WorkerClock = null) -> void:
	if threads != null:
		_clock = threads


static func pipelines_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


func begun() -> bool:
	return _begun


func begin(since_ms: int, asked_since: int, waited_since_ms: int, settle: bool, settle_unasked: bool, asked_proof: Proof) -> void:
	_let_go_markers()
	_since_ms = since_ms
	_asked_since = asked_since
	_waited_since_ms = waited_since_ms
	_settle = settle
	_settle_unasked = settle_unasked
	proof = Proof.STILL if asked_proof == Proof.TWO_ROUNDS and not _clock.readable() else asked_proof
	_rounds = 2 if proof == Proof.TWO_ROUNDS else 0
	_low_too = true
	_reset()


func begin_rounds(rounds: int, waited_since_ms: int, least_ms: int) -> void:
	_let_go_markers()
	_since_ms = waited_since_ms
	_asked_since = pipelines_asked()
	_waited_since_ms = waited_since_ms
	_settle = false
	_settle_unasked = false
	proof = Proof.ONE_ROUND
	_rounds = rounds
	_round_least_ms = least_ms
	_low_too = false
	_reset()


func clock() -> WorkerClock:
	return _clock


func _reset() -> void:
	_settle_until_ms = -1
	_marker_done_ms = -1
	marker_ms = -1
	quiet_ms = -1
	rounds_done = 0
	_post_markers()
	timed_out = false
	stall.restart()
	_begun = true


func _post_markers() -> void:
	_marker = Workers.start(CompileWait._noop, null, true, "CompileWait marker")
	if _low_too:
		_marker_low = Workers.start(CompileWait._noop, null, false, "CompileWait marker (low priority)")


func through(now: int = Time.get_ticks_msec(), drawing: bool = true) -> bool:
	Workers.collect_let_go()
	if not _begun:
		return true
	if _marker >= 0:
		if not (WorkerThreadPool.is_task_completed(_marker) and (_marker_low < 0 or WorkerThreadPool.is_task_completed(_marker_low))):
			return _gave_up(now, drawing)
		_let_go_markers()
		_marker_done_ms = now
		marker_ms = maxi(marker_ms, 0) + now - _waited_since_ms
		_settle_until_ms = now + (settle_ms(now) if _settle and not _clock.readable() else 0)
		if _rounds > 0 and not _clock.readable():
			_settle_until_ms = now + _round_least_ms
		_clock.restart()
		return false
	if now < _settle_until_ms:
		return false
	if not _compiled():
		return _gave_up(now, drawing)
	quiet_ms = maxi(quiet_ms, 0) + now - _marker_done_ms
	rounds_done += 1
	if rounds_done < _rounds:
		_waited_since_ms = now
		_post_markers()
		return false
	_begun = false
	return true


func _gave_up(now: int, drawing: bool) -> bool:
	var pipelines: int = asked.call()
	if not stall.hung(now, Vector2i(pipelines, rounds_done * 2 + int(_marker < 0)), _clock, drawing):
		return false
	_let_go_markers()
	timed_out = true
	_begun = false
	return true


func settle_ms(now: int) -> int:
	var took: int = now - _since_ms
	var more: int = pipelines_asked() - _asked_since
	if more <= 0:
		return mini(took, SETTLE_MOST_MS) if _settle_unasked else 0
	var each: float = float(took) * minf(OS.get_processor_count(), more) / more
	return clampi(int(each * 3.0), SETTLE_LEAST_MS, SETTLE_MOST_MS)


func finish() -> void:
	_let_go_markers()
	_begun = false


func markers_out() -> int:
	return Workers.let_go_out() + (1 if _marker >= 0 else 0) + (1 if _marker_low >= 0 else 0)


func marker_ran() -> bool:
	return _marker < 0 or WorkerThreadPool.is_task_completed(_marker)


func _compiled() -> bool:
	return _clock.compiled() if proof == Proof.STILL else _clock.through()


func _let_go_markers() -> void:
	if _marker >= 0:
		Workers.let_go(_marker)
		_marker = -1
	if _marker_low >= 0:
		Workers.let_go(_marker_low)
		_marker_low = -1
	Workers.collect_let_go()


static func _noop() -> void:
	pass
