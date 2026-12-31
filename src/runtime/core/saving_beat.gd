class_name SavingBeat
extends RefCounted

const BEAT_MS: int = 1000
const PAUSE_USEC: int = 5000

var path: String = ""

var _most_ms: int = 0
var _lock: Mutex = Mutex.new()
var _running: bool = true
var _thread: Thread = null


func _init(dir: String = SavingMark.DIR, most_s: float = Watchdog.QUIT_MOST_S) -> void:
	_most_ms = int(most_s * 1000.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	path = dir.path_join("%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	SavingMark.write(path, Time.get_unix_time_from_system())
	_thread = Workers.thread(_renew)


func finish() -> void:
	_lock.lock()
	_running = false
	_lock.unlock()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if not path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		path = ""


func _going() -> bool:
	_lock.lock()
	var going: bool = _running
	_lock.unlock()
	return going


func _renew() -> void:
	var began: int = Time.get_ticks_msec()
	var at: int = began
	while _going() and Time.get_ticks_msec() - began < _most_ms:
		WorkerPause.usec(PAUSE_USEC)
		if Time.get_ticks_msec() - at < BEAT_MS:
			continue
		at = Time.get_ticks_msec()
		SavingMark.write(path, Time.get_unix_time_from_system())
