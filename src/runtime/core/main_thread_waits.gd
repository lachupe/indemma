class_name MainThreadWaits
extends RefCounted

# What the main thread waited on in a long frame, by the kernel's name for the wait (Linux only; FrameBudget's header,
# "Attribution"). The thread's clock says a frame of seconds ran for milliseconds and was "blocked", but not on what:
# a lock or another thread (futex), the GPU (a fence: drm_syncobj..., dma_fence...), the terminal or a pipe its print
# went to (n_tty_write, pipe_write, wait_woken), the disk, a socket or the display (poll). The frames of 2026-10-10
# (11.5 s in before.other, 26 ms of it run) could not be told apart from inside the game.
#
# A thread of its own reads /proc/self/task/<main thread>/wchan every PERIOD_USEC while the frame under way has lasted
# past AFTER_USEC (nothing is read in a short frame), and adds the time to the wait it names; "0" is the main thread
# running. FrameBudget takes the frame's waits as the frame rolls (take()). The thread is started by start() on the
# main thread and ended by stop(); nothing where /proc is missing.

const PERIOD_USEC: int = 10000
## Waits are read in a frame that has lasted past this: PERF.50's budget (15 ms), so a frame held past it names what
## it waited on. The reads are this thread's, one every PERIOD_USEC (a /proc read of a few microseconds); the main
## thread pays only take()'s lock once a frame, as before (was 50 ms until 2026-12-04).
const AFTER_USEC: int = 15000
## The kernel's waits in words, by the start of their name; the first that matches.
const WORDS: Array = [
	["drm_syncobj", "the GPU"], ["dma_fence", "the GPU"], ["amdgpu", "the GPU"], ["i915", "the GPU"], ["xe_", "the GPU"],
	["nouveau", "the GPU"], ["futex", "a lock or another thread"], ["n_tty_write", "the terminal"],
	["tty_write", "the terminal"], ["wait_woken", "the terminal or a socket"], ["pipe_write", "a pipe"],
	["pipe_read", "a pipe"], ["hrtimer_nanosleep", "a sleep"], ["do_nanosleep", "a sleep"], ["ep_poll", "poll"],
	["poll_schedule", "poll (a socket or the display)"], ["do_select", "poll"], ["io_schedule", "the disk"],
	["folio_wait", "the disk"], ["filemap", "the disk"], ["jbd2", "the disk"],
	["do_get_write_access", "the disk's journal"], ["wait_on_page", "the disk"],
]

var _path: String = ""
var _thread: Thread = null
var _mutex: Mutex = Mutex.new()
## Guarded by _mutex: whether the thread goes on, when the frame under way began (ticks usec), and its waits so far.
var _running: bool = false
var _frame_started: int = 0
var _waits: Dictionary = {}

## Starts watching the calling thread, which must be the main thread. Does nothing where the system does not tell.
func start() -> void:
	if _thread != null:
		return
	var stat := FileAccess.open("/proc/thread-self/stat", FileAccess.READ)
	if stat == null:
		return
	var tid: int = stat.get_line().get_slice(" ", 0).to_int()
	stat.close()
	_path = "/proc/self/task/%d/wchan" % tid
	if tid <= 0 or not FileAccess.file_exists(_path):
		_path = ""
		return
	_mutex.lock()
	_running = true
	_frame_started = Time.get_ticks_usec()
	_waits = {}
	_mutex.unlock()
	_thread = Thread.new()
	_thread.start(_watch)

func stop() -> void:
	if _thread == null:
		return
	_mutex.lock()
	_running = false
	_mutex.unlock()
	_thread.wait_to_finish()
	_thread = null

func watching() -> bool:
	return _thread != null

## The waits of the frame that ends now, {wchan: usec}, and a new frame begun at `now`.
func take(now: int) -> Dictionary:
	_mutex.lock()
	var waits: Dictionary = _waits
	_waits = {}
	_frame_started = now
	_mutex.unlock()
	return waits

func so_far() -> Dictionary:
	_mutex.lock()
	var waits: Dictionary = _waits.duplicate()
	_mutex.unlock()
	return waits

func _watch() -> void:
	var last: int = Time.get_ticks_usec()
	while true:
		if not WorkerPause.usec(PERIOD_USEC):
			return
		var now: int = Time.get_ticks_usec()
		_mutex.lock()
		var running: bool = _running
		var long: bool = now - _frame_started >= AFTER_USEC
		var since: int = maxi(last, _frame_started)
		_mutex.unlock()
		if not running:
			return
		if long:
			var file := FileAccess.open(_path, FileAccess.READ)
			var wait: String = file.get_line().strip_edges() if file != null else ""
			if wait.is_empty():
				wait = "?"
			_mutex.lock()
			if _frame_started <= since:
				_waits[wait] = TypedRead.int_val(_waits.get(wait, 0)) + (now - since)
			_mutex.unlock()
		last = now

## The longest wait other than running ("0"), as [wchan, usec], or [] where there is none.
static func longest(waits: Dictionary) -> Array:
	var best: Array = []
	for wait: String in waits:
		var usec: int = TypedRead.int_val(waits[wait])
		if wait != "0" and (best.is_empty() or usec > TypedRead.int_val(best[1])):
			best = [wait, usec]
	return best

## A wait's name in words: "drm_syncobj_array_wait_timeout (the GPU)".
static func words(wait: String) -> String:
	for entry: Array in WORDS:
		if wait.begins_with(str(entry[0])):
			return "%s (%s)" % [wait.get_slice(".", 0), entry[1]]
	return wait.get_slice(".", 0)
