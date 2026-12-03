class_name Watchdog
extends Node

# The game's watchdog (FEAT.472). On 2026-12-03 the user's game sat frozen in one frame that never ended (a loop of
# deferred calls, FIX.818) and then for almost five minutes more while its core was dumped; nothing said what ran or
# that it had died (Fable's analysis, storage/fable-1203-crash). So a thread of its own watches the frames: when none
# has finished for DEADLINE_S, it writes to the game's log (GameLog) what was running -- the frame under way as the
# frame budget sees it (FrameBudget.stall_words(): the phase, the scopes open, the owners so far, the kernel's waits) and
# the main thread's own state from the system (running or asleep, on what, how much it ran) -- marks the unclean exit
# (UncleanExit.mark(STALLED)) and ends the process (OS.kill: no core dump, no frozen window).
#
# The busy points: a stretch where the game knows a frame may last longer says so through ONE API, busy(key, why,
# most_s) and done(key): while any stands, a frame may last the longest of their `most_s` (0: no limit, the watchdog
# paused), never less than DEADLINE_S. Today's: a map's load with the shader warm-up (StartupWatch, LOAD_MOST_S; a cold
# start's first frames compiled for 134 s on an integrated GPU) and the quit (_exit_tree(): QUIT_MOST_S, the saves, the
# joins and QuitExit's wait for the pipeline cache). The game calls no blocking OS dialog (OS.alert,
# DisplayServer.dialog_show); one added must stand in busy() with most_s 0. A machine asleep, or the process stopped,
# is no freeze: a step of the watchdog's own that took SUSPEND_GAP_MS longer than asked starts the clock again.
#
# Armed only where wanted(): not headless (tests and tools, unless INDEMMA_WATCHDOG=1 asks), not under the debugger (a
# breakpoint stops the main thread), never with INDEMMA_WATCHDOG=0 (the developer's switch). INDEMMA_WATCHDOG_S gives
# another deadline (the tests' short one). install() is called once by the game's main scene (MapExplorer._ready()), which
# holds it as a child: a child leaves the tree before its parent, so the quit's hold stands before the explorer's long
# _exit_tree(). busy() and done() find it in the tree by its group (no Engine meta, no static). The clean end is finish():
# the thread stopped and the marker removed (QuitExit.now() before it ends the process, and this node's free on a quit
# that frees).

## The group the one armed watchdog stands in (busy(), done()).
const GROUP: StringName = &"indemma_watchdog"
const DEADLINE_S: float = 30.0
const LOAD_MOST_S: float = 300.0
const QUIT_MOST_S: float = 120.0
## What a crash's handler is given past the deadline before the process is ended.
const CRASH_MOST_S: float = 60.0
const ENV: String = "INDEMMA_WATCHDOG"
const DEADLINE_ENV: String = "INDEMMA_WATCHDOG_S"
const PERIOD_MS: int = 250
const SUSPEND_GAP_MS: int = 5000
## The kernel's state letters (/proc/<pid>/task/<tid>/stat) in words.
const STATES: Dictionary[String, String] = {"R": "running", "S": "asleep", "D": "waiting on the disk or a driver",
	"T": "stopped", "t": "stopped by a tracer", "Z": "a zombie"}

## How long a frame may last before the game is stopped, in seconds.
var deadline_s: float = DEADLINE_S
## Where the unclean exit is marked.
var marker_path: String = UncleanExit.PATH
## Where the report is written (null: stderr only).
var game_log: GameLog = null

var _lock: Mutex = Mutex.new()
## Guarded by _lock: the last frame seen (ticks msec, its number), the budget shared then, the holds by key
## ([why, most_s, since msec]) and whether the thread goes on.
var _beat_ms: int = 0
var _beat_frame: int = -1
var _budget: FrameBudget = null
var _holds: Dictionary[StringName, Array] = {}
var _running: bool = false
var _thread: Thread = null
## The main thread's files under /proc ("" off Linux).
var _task_dir: String = ""

## Whether the watchdog runs in this process (the header).
static func wanted() -> bool:
	var given: String = OS.get_environment(ENV)
	if given == "0":
		return false
	if given == "1":
		return true
	if EngineDebugger.is_active():
		return false
	return DisplayServer.get_name() != "headless"

## Arms the watchdog as a child of `parent` where wanted(): the unclean-exit marker written at `marker` (with
## `log_file`'s file), the thread started. The one armed, or null.
static func install(parent: Node, log_file: GameLog, marker: String = UncleanExit.PATH) -> Watchdog:
	if not wanted():
		return null
	if armed() != null:
		return armed()
	var made := Watchdog.new()
	made.name = "Watchdog"
	made.game_log = log_file
	made.marker_path = marker
	var given: String = OS.get_environment(DEADLINE_ENV)
	if given.is_valid_float() and given.to_float() > 0.0:
		made.deadline_s = given.to_float()
	if log_file != null:
		log_file.marker_path = made.marker_path
	UncleanExit.begin(log_file.path if log_file != null else "", made.marker_path)
	made.add_to_group(GROUP)
	parent.add_child(made)
	return made

## The watchdog armed and in the tree, or null. Main thread.
static func armed() -> Watchdog:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.get_first_node_in_group(GROUP) as Watchdog

## A stretch under `key` where a frame may last up to `most_s` seconds (0: as long as it takes), `why` in the report.
## Main thread. Called again with the same key it is the same stretch. Nothing where no watchdog is armed.
static func busy(key: StringName, why: String, most_s: float = 0.0) -> void:
	var dog: Watchdog = armed()
	if dog != null:
		dog.hold(key, why, most_s)

## The stretch under `key` is over.
static func done(key: StringName) -> void:
	var dog: Watchdog = armed()
	if dog != null:
		dog.release(key)

## The clean end: the thread stopped, the marker removed. Main thread.
func finish() -> void:
	stop()
	UncleanExit.clear(marker_path)

func hold(key: StringName, why: String, most_s: float) -> void:
	_lock.lock()
	var since: int = TypedRead.int_val(_holds[key][2]) if _holds.has(key) else Time.get_ticks_msec()
	_holds[key] = [why, most_s, since]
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
	_running = true
	_thread = Workers.thread(_watch)

## The quit: the frames end here, and the saves, the joins and the frees follow in one long stretch.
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

## A frame went by (the tree's process_frame).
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
		OS.delay_msec(PERIOD_MS)
		var now: int = Time.get_ticks_msec()
		_lock.lock()
		if not _running:
			_lock.unlock()
			return
		# The machine slept or the process was stopped: no frame could be drawn meanwhile, and none was late.
		if now - last > PERIOD_MS + SUSPEND_GAP_MS:
			_beat_ms = now
		last = now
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
		if not paused and silent_ms > int(allowed_s * 1000.0):
			# A crash under way (GameLog's crash hook marked it): the engine's handler writes its backtrace and ends the
			# process itself; it is given CRASH_MOST_S more before it is cut short, and the mark stays "crashed".
			if str(UncleanExit.read(marker_path).get("state", "")) == UncleanExit.CRASHED:
				if silent_ms <= int((allowed_s + CRASH_MOST_S) * 1000.0):
					continue
				OS.kill(OS.get_process_id())
			stalled(silent_ms, frame, budget, holds, ran_at_beat)
			return

## No frame for `silent_ms`: the report written, the unclean exit marked, the process ended.
func stalled(silent_ms: int, frame: int, budget: FrameBudget, holds: PackedStringArray, ran_at_beat: int) -> void:
	var words: String = "Watchdog: no frame for %.1f s (frame %d never ended); the game is stopped." % [
		silent_ms / 1000.0, frame + 1]
	words += "\n  the frame: " + (budget.stall_words() if budget != null else "no frame budget is watching")
	words += "\n  the main thread: " + main_words(silent_ms, ran_at_beat)
	if not holds.is_empty():
		words += "\n  busy: " + ", ".join(holds)
	if game_log != null:
		game_log.write_now(words)
	UncleanExit.mark(UncleanExit.STALLED, words.get_slice("\n", 0).trim_prefix("Watchdog: ") + " " +
		words.get_slice("\n", 1).strip_edges(), marker_path)
	OS.kill(OS.get_process_id())

## The main thread as the system sees it: its state, what it waits on and how much of the silence it ran.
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

## The main thread's run time and its time queued, in nanoseconds ([-1, 0] where the system does not tell).
func main_clock() -> PackedInt64Array:
	if _task_dir.is_empty():
		return [-1, 0]
	var file := FileAccess.open(_task_dir.path_join("schedstat"), FileAccess.READ)
	if file == null:
		return [-1, 0]
	var parts: PackedStringArray = file.get_line().split(" ", false)
	return [parts[0].to_int(), parts[1].to_int()] if parts.size() >= 2 else PackedInt64Array([-1, 0])
