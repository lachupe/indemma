class_name Watchdog
extends Node

const GROUP: StringName = &"indemma_watchdog"
const DEADLINE_S: float = 30.0
const LOAD_MOST_S: float = 300.0
const QUIT_MOST_S: float = 120.0
const CRASH_MOST_S: float = 60.0
const FLUSH_MOST_MS: int = 3000
const ENV: String = "INDEMMA_WATCHDOG"
const DEADLINE_ENV: String = "INDEMMA_WATCHDOG_S"
const PERIOD_MS: int = 100
const SLICE_MS: int = 10
const SUSPEND_GAP_MS: int = 5000
const STATES: Dictionary[String, String] = {"R": "running", "S": "asleep", "D": "waiting on the disk or a driver",
	"T": "stopped", "t": "stopped by a tracer", "Z": "a zombie"}

var deadline_s: float = DEADLINE_S
var marker_path: String = UncleanExit.PATH

var _lock: Mutex = Mutex.new()
var _beat_ms: int = 0
var _beat_frame: int = -1
var _budget: FrameBudget = null
var _holds: Dictionary[StringName, Array] = {}
var _end_at_ms: int = 0
var _running: bool = false
var _thread: Thread = null
var _task_dir: String = ""


static func wanted() -> bool:
	var given: String = OS.get_environment(ENV)
	if given == "0":
		return false
	if given == "1":
		return true
	if EngineDebugger.is_active():
		return false
	return DisplayServer.get_name() != "headless"


static func install(parent: Node, log_file: GameLog, marker: String = UncleanExit.PATH) -> Watchdog:
	if not wanted():
		return null
	if armed() != null:
		return armed()
	var made := Watchdog.new()
	made.name = "Watchdog"
	made.marker_path = marker
	var given: String = OS.get_environment(DEADLINE_ENV)
	if given.is_valid_float() and given.to_float() > 0.0:
		made.deadline_s = given.to_float()
	if log_file != null:
		log_file.marker_path = marker
	UncleanExit.begin(log_file.path if log_file != null else "", marker)
	made.add_to_group(GROUP)
	parent.add_child(made)
	return made


static func armed() -> Watchdog:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.get_first_node_in_group(GROUP) as Watchdog


static func busy(key: StringName, why: String, most_s: float = 0.0) -> void:
	var dog: Watchdog = armed()
	if dog != null:
		dog.hold(key, why, most_s)


static func done(key: StringName) -> void:
	var dog: Watchdog = armed()
	if dog != null:
		dog.release(key)


static func _report(words: String) -> void:
	printerr(words)
	IoQueue.flush_shared()


func finish() -> void:
	stop()
	UncleanExit.clear(marker_path)


func hold(key: StringName, why: String, most_s: float) -> void:
	_lock.lock()
	var since: int = TypedRead.int_val(_holds[key][2]) if _holds.has(key) else Time.get_ticks_msec()
	_holds[key] = [why, most_s, since]
	_lock.unlock()


func end_within(most_s: float) -> void:
	_lock.lock()
	_end_at_ms = Time.get_ticks_msec() + int(most_s * 1000.0)
	_lock.unlock()


func release(key: StringName) -> void:
	_lock.lock()
	_holds.erase(key)
	_lock.unlock()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var stat := FileAccess.open("/proc/thread-self/stat", FileAccess.READ)
	if stat != null:
		var tid: int = stat.get_line().get_slice(" ", 0).to_int()
		if tid > 0 and DirAccess.dir_exists_absolute("/proc/self/task/%d" % tid):
			_task_dir = "/proc/self/task/%d" % tid
	get_tree().process_frame.connect(_beat)
	_beat()
	start()


func start() -> void:
	if _thread != null:
		return
	_lock.lock()
	_running = true
	_lock.unlock()
	_thread = Workers.thread(_watch)


func _exit_tree() -> void:
	hold(&"quit", "the quit", QUIT_MOST_S)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		finish()


func stop() -> void:
	_lock.lock()
	_running = false
	_lock.unlock()
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


func _beat() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	_lock.lock()
	_beat_ms = Time.get_ticks_msec()
	_beat_frame = Engine.get_process_frames()
	_budget = budget
	_lock.unlock()


func _watch() -> void:
	var last: int = Time.get_ticks_msec()
	var seen_frame: int = -1
	var ran_at_beat: int = -1
	while true:
		if not _rest():
			return
		var now: int = Time.get_ticks_msec()
		_lock.lock()
		if now - last > PERIOD_MS + SUSPEND_GAP_MS:
			_beat_ms = now
			_end_at_ms += now - last if _end_at_ms > 0 else 0
		last = now
		var overdue: bool = _end_at_ms > 0 and now > _end_at_ms
		var silent_ms: int = now - _beat_ms
		var frame: int = _beat_frame
		var allowed_s: float = deadline_s
		var paused: bool = false
		var holds: PackedStringArray = []
		for key: StringName in _holds:
			var entry: Array = _holds[key]
			var most_s: float = TypedRead.num_of(entry[1])
			paused = paused or most_s <= 0.0
			allowed_s = maxf(allowed_s, most_s)
			holds.append("%s (%.0f s)" % [str(entry[0]), (now - TypedRead.int_val(entry[2])) / 1000.0])
		var budget: FrameBudget = _budget
		_lock.unlock()
		if frame != seen_frame:
			seen_frame = frame
			ran_at_beat = main_clock()[0]
		if not overdue and (paused or silent_ms <= int(allowed_s * 1000.0)):
			continue
		if not overdue and UncleanExit.state_of(marker_path) == UncleanExit.CRASHED:
			if silent_ms <= int((allowed_s + CRASH_MOST_S) * 1000.0):
				continue
			OS.kill(OS.get_process_id())
		stalled(silent_ms, frame, budget, holds, ran_at_beat, overdue)
		return


func _rest() -> bool:
	var until: int = Time.get_ticks_msec() + PERIOD_MS
	while Time.get_ticks_msec() < until:
		if not running():
			return false
		WorkerPause.usec(SLICE_MS * 1000)
	return running()


func running() -> bool:
	_lock.lock()
	var going: bool = _running
	_lock.unlock()
	return going


func stalled(silent_ms: int, frame: int, budget: FrameBudget, holds: PackedStringArray, ran_at_beat: int,
		overdue: bool = false) -> void:
	var first: String = "the quit did not end in time; the game is stopped." if overdue else "no frame for %.1f s (frame %d never ended); the game is stopped." % [silent_ms / 1000.0, frame + 1]
	var the_frame: String = budget.stall_words() if budget != null else "no frame budget is watching"
	var words: String = "Watchdog: " + first
	words += "\n  the frame: " + the_frame
	words += "\n  the main thread: " + main_words(silent_ms, ran_at_beat)
	if not holds.is_empty():
		words += "\n  busy: " + ", ".join(holds)
	UncleanExit.mark(UncleanExit.STALLED, first + " " + the_frame, marker_path)
	var until: int = Time.get_ticks_msec() + FLUSH_MOST_MS
	var reporter: Thread = Workers.thread(_report.bind(words))
	while reporter.is_alive() and Time.get_ticks_msec() < until:
		WorkerPause.usec(10000)
	if reporter.is_started() and not reporter.is_alive():
		reporter.wait_to_finish()
	OS.kill(OS.get_process_id())


func main_words(silent_ms: int, ran_at_beat: int) -> String:
	if _task_dir.is_empty():
		return "not known on this system"
	var stat := FileAccess.open(_task_dir.path_join("stat"), FileAccess.READ)
	var state: String = "?"
	if stat != null:
		var line: String = stat.get_line()
		state = line.substr(line.rfind(")") + 2, 1)
	var wchan := FileAccess.open(_task_dir.path_join("wchan"), FileAccess.READ)
	var wait: String = wchan.get_line().strip_edges() if wchan != null else ""
	var words: String = STATES.get(state, state)
	if not wait.is_empty() and wait != "0":
		words += " on " + MainThreadWaits.words(wait)
	var ran: int = main_clock()[0]
	if ran >= 0 and ran_at_beat >= 0:
		words += "; it ran %.1f s of the last %.1f s" % [(ran - ran_at_beat) / 1000000000.0, silent_ms / 1000.0]
	return words


func main_clock() -> PackedInt64Array:
	if _task_dir.is_empty():
		return [-1, 0]
	var file := FileAccess.open(_task_dir.path_join("schedstat"), FileAccess.READ)
	if file == null:
		return [-1, 0]
	var parts: PackedStringArray = file.get_line().split(" ", false)
	return [parts[0].to_int(), parts[1].to_int()] if parts.size() >= 2 else PackedInt64Array([-1, 0])
