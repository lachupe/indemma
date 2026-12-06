class_name IoQueue
extends Node

# The one writer of the game's files during play (TODO P.18; the user, 2026-10-11: "move every write during play off
# the main thread: one writer thread, batched logs, and the databases saved at most once a minute or at quiet
# moments").
#
# Why: the game froze for 0.6-16 s at a time while the main thread waited on ext4's journal (`do_get_write_access`)
# inside a file write, on an encrypted disk shared with other sessions' builds. A write to a file can wait for the
# journal however small it is, so the main thread must not make one while the game is played.
#
# What it does. Callers hand it jobs; one Thread of its own does them in the order given:
#   - append(path, text) / append_bytes(): lines added to a log. They are kept in memory and written together
#     LOG_FLUSH_MS after the first one not yet written (and at flush_and_wait()); appends to one file one after
#     another become one write.
#   - replace(path, text): the whole file, written beside it and renamed into place (AtomicFile), so a failed write
#     never truncates what was there. A replace makes the jobs for the same file still waiting before it pointless,
#     and they are dropped (the console's history, written at every line sent, is written once per batch).
#   - in_order(callable): something done on the writer between the jobs before it and those after (a log cut to
#     its last runs before the next line goes in). Written on the writer's thread, so it must touch nothing a
#     thread may not.
#   - run(callable) -> IoJob: a database's save (JsonStore, MobDatabase, ProfileKnowledge): read again, merged,
#     turned into text and written on the writer, its answer handed back through the IoJob. It is not held back
#     for the batch.
#   - log_line(text): a line of the play log (user://logs/play.log), for what the game used to print() at every
#     action (the collector's looks and replies, a room's order) -- print() writes godot.log on the main thread and
#     flushes it at every line in a debug build.
# A directory a file needs is made by the writer.
#
# Who has it. The game installs one (install(), MapExplorer._ready()) as the root's last child, where shared()
# finds it (Engine meta, as FrameBudget's shared budget: no static state). Where none is installed -- the tests,
# the tools -- every call writes at once on the caller's thread, as before, and run() starts a Thread of its own:
# the old behaviour, so a test reads what it wrote straight after. A test of the writer itself installs one.
#
# Quitting loses nothing: when the tree goes (the window closed, quit()), the writer leaves first, being the root's
# last child; it writes everything waiting, ends its thread and from then on writes at once, so the saves the other
# nodes make as they leave and are freed go straight to disk. flush_and_wait() writes everything waiting and waits
# for it (the tests; a reader that wants a file the writer may still hold: settle()).
#
# Quiet moments (quiet_moment(), for the databases' saves; save_due()): no key, button or mouse movement for
# IDLE_QUIET_MS, or what `quiet_source` says (MapExplorer: the character resting or sleeping, or the game not
# connected).

## Appends wait this long after the first one not yet written (the logs are batched).
const LOG_FLUSH_MS: int = 3000
## A database with changes saves at most this often: this long after its first change not yet written.
const DB_SAVE_INTERVAL_MS: int = 60000
## At a quiet moment a database saves sooner, but not within this long of its last save.
const QUIET_SAVE_GAP_MS: int = 10000
## No input for this long is a quiet moment.
const IDLE_QUIET_MS: int = 15000
## The play log, and the size past which it is moved to play.1.log when the game starts.
const PLAY_LOG: String = "user://logs/play.log"
const PLAY_LOG_LIMIT_BYTES: int = 4 * 1024 * 1024
## How often the writer looks at the clock while appends wait for their batch.
const POLL_MS: int = 50

const SHARED: StringName = &"io_queue"

enum Kind { APPEND, REPLACE, CALL }

## Says whether the game is at a quiet moment besides being idle (resting, sleeping, not connected). Main thread.
var quiet_source: Callable = Callable()
## Jobs done and writes made, for the tests and the long-frame reader.
var jobs_done: int = 0
var writes_made: int = 0
var calls_done: int = 0

var _mutex := Mutex.new()
var _wake := Semaphore.new()
var _thread: Thread = null
## The jobs waiting, in order: {kind, path, parts (APPEND: Array of PackedByteArray), text (REPLACE), call (CALL),
## job (CALL: an IoJob or null)}.
var _jobs: Array[Dictionary] = []
## When the waiting appends and replaces are written; -1 while nothing waits.
var _due_ms: int = -1
var _urgent: bool = false
var _stopping: bool = false
## The writer is doing a batch it took.
var _busy: bool = false
## After close(): every call writes at once.
var _closed: bool = false
var _writer_thread_id: int = -1
var _last_input_ms: int = 0

# -- Who has it ---------------------------------------------------------------------------------

## Installs the game's writer under `root` (deferred: the root may be busy setting up its children) and makes it the
## one shared() gives. Main thread. Returns the one already installed, if any.
static func install(root: Node) -> IoQueue:
	var have: IoQueue = shared()
	if have != null:
		return have
	var queue := IoQueue.new()
	queue.name = "IoQueue"
	queue._last_input_ms = Time.get_ticks_msec()
	Engine.set_meta(SHARED, queue)
	root.add_child.call_deferred(queue)
	queue.in_order(rotate_file.bind(PLAY_LOG, PLAY_LOG_LIMIT_BYTES))
	return queue

## The writer installed and still open, or null (then everything is written at once on the caller's thread).
static func shared() -> IoQueue:
	if not Engine.has_meta(SHARED):
		return null
	var queue: IoQueue = Engine.get_meta(SHARED)
	return queue if queue != null and not queue._closed else null

# -- The calls ------------------------------------------------------------------------------------

## Adds `text` to the end of `path`, in the next batch.
static func append(path: String, text: String) -> void:
	append_bytes(path, text.to_utf8_buffer())

static func append_bytes(path: String, bytes: PackedByteArray) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		write_append(path, [bytes])
		return
	queue._submit({"kind": Kind.APPEND, "path": path, "parts": [bytes]}, false)

## Writes `text` as the whole of `path`, beside it first and renamed into place, in the next batch.
static func replace(path: String, text: String) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		write_replace(path, text)
		return
	queue._submit({"kind": Kind.REPLACE, "path": path, "text": text}, false)

## Calls `call` on the writer after the jobs given before it (at once, here, where there is no writer).
static func in_order(call: Callable) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		call.call()
		return
	queue._submit({"kind": Kind.CALL, "path": "", "call": call, "job": null}, false)

## Runs `call` on the writer as soon as it comes to it, and hands back its answer through the IoJob; where there is
## no writer, on a Thread of its own (what the saves did before).
static func run(call: Callable) -> IoJob:
	var job := IoJob.new()
	var queue: IoQueue = shared()
	if queue == null:
		job._thread = Thread.new()
		job._thread.start(call)
		return job
	job._queue = queue
	queue._submit({"kind": Kind.CALL, "path": "", "call": call, "job": job}, true)
	return job

## A line of the play log, with the time; printed where there is no writer (the tests read it there).
static func log_line(text: String) -> void:
	if shared() == null:
		print(text)
		return
	append(PLAY_LOG, "%s %s\n" % [Time.get_datetime_string_from_system(false, true), text])

## Writes everything waiting and waits until it is on disk. Not from the writer's own thread (a job that waited for
## itself), where it does nothing.
static func flush_shared() -> void:
	var queue: IoQueue = shared()
	if queue != null:
		queue.flush_and_wait()

## Before reading a file the writer may still hold: writes what waits, if anything does.
static func settle() -> void:
	var queue: IoQueue = shared()
	if queue != null and queue.pending():
		queue.flush_and_wait()

# -- Quiet moments ----------------------------------------------------------------------------------

## The game is at a quiet moment: no input for IDLE_QUIET_MS, or `quiet_source` says so (resting, sleeping, not
## connected). False where there is no writer installed. Main thread.
static func quiet_moment() -> bool:
	var queue: IoQueue = shared()
	if queue == null:
		return false
	if Time.get_ticks_msec() - queue._last_input_ms >= IDLE_QUIET_MS:
		return true
	if not queue.quiet_source.is_valid():
		return false
	var quiet: bool = queue.quiet_source.call()
	return quiet

## Whether a database with changes not yet written saves now: at `due_ms` (its first change not yet written plus
## DB_SAVE_INTERVAL_MS, so at most once a minute), or sooner at a quiet moment, QUIET_SAVE_GAP_MS after its last save
## (`saved_ms`) at least. `due_ms` < 0: nothing to save.
static func save_due(due_ms: int, saved_ms: int) -> bool:
	if due_ms < 0:
		return false
	var now: int = Time.get_ticks_msec()
	if now >= due_ms:
		return true
	return now - saved_ms >= QUIET_SAVE_GAP_MS and quiet_moment()

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion \
			or event is InputEventJoypadButton:
		_last_input_ms = Time.get_ticks_msec()

## Makes the last input `ms_ago` old (the tests).
func pretend_idle(ms_ago: int) -> void:
	_last_input_ms = Time.get_ticks_msec() - ms_ago

# -- The writer -------------------------------------------------------------------------------------

func _submit(job: Dictionary, urgent: bool) -> void:
	_mutex.lock()
	if _closed:
		_mutex.unlock()
		_do(job)
		return
	var path: String = job["path"]
	var merged: bool = false
	if job["kind"] == Kind.APPEND:
		# Onto the last append to the same file, unless something that may read or replace it came after.
		for index: int in range(_jobs.size() - 1, -1, -1):
			var waiting: Dictionary = _jobs[index]
			if waiting["kind"] == Kind.CALL:
				break
			if waiting["path"] == path:
				if waiting["kind"] == Kind.APPEND:
					var waiting_parts: Array = waiting["parts"]
					var job_parts: Array = job["parts"]
					waiting_parts.append_array(job_parts)
					merged = true
				break
	elif job["kind"] == Kind.REPLACE:
		# What waits for the same file since the last call is overwritten by this one.
		for index: int in range(_jobs.size() - 1, -1, -1):
			var waiting: Dictionary = _jobs[index]
			if waiting["kind"] == Kind.CALL:
				break
			if waiting["path"] == path:
				_jobs.remove_at(index)
	if not merged:
		_jobs.append(job)
	if urgent:
		_urgent = true
	elif _due_ms < 0:
		_due_ms = Time.get_ticks_msec() + LOG_FLUSH_MS
	if _thread == null:
		_thread = Thread.new()
		_thread.start(_run)
	_mutex.unlock()
	_wake.post()

## Something waits or is being written.
func pending() -> bool:
	_mutex.lock()
	var waiting: bool = not _jobs.is_empty() or _busy
	_mutex.unlock()
	return waiting

## Writes what waits now rather than at its batch's time.
func hurry() -> void:
	_mutex.lock()
	_urgent = true
	_mutex.unlock()
	_wake.post()

## Writes everything waiting and waits until it is written.
func flush_and_wait() -> void:
	if Threads.current() == _writer_thread_id:
		return
	if not pending():
		return
	hurry()
	while pending():
		OS.delay_msec(1)

## Writes everything waiting, ends the thread, and from then on writes at once (the game leaving).
func close() -> void:
	if _closed:
		return
	QuitClock.mark("the writer closes, %s" % ("writes waiting" if pending() else "nothing waiting"))
	flush_and_wait()
	_mutex.lock()
	_stopping = true
	var thread: Thread = _thread
	_mutex.unlock()
	_wake.post()
	if thread != null:
		thread.wait_to_finish()
	_mutex.lock()
	_thread = null
	_closed = true
	var left: Array[Dictionary] = _jobs
	_jobs = []
	_mutex.unlock()
	# Anything given between the last flush and the thread's end.
	for job: Dictionary in left:
		_do(job)
	if Engine.has_meta(SHARED) and Engine.get_meta(SHARED) == self:
		Engine.remove_meta(SHARED)
	QuitClock.mark("the writer closed")

func _exit_tree() -> void:
	close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		close()

func _run() -> void:
	_writer_thread_id = Threads.current()
	while true:
		_mutex.lock()
		if _jobs.is_empty():
			var stop: bool = _stopping
			_mutex.unlock()
			if stop:
				return
			_wake.wait()
			continue
		var now: int = Time.get_ticks_msec()
		if not (_urgent or _stopping or now >= _due_ms):
			var wait: int = clampi(_due_ms - now, 1, POLL_MS)
			_mutex.unlock()
			OS.delay_msec(wait)
			continue
		var batch: Array[Dictionary] = _jobs
		_jobs = []
		_due_ms = -1
		_urgent = false
		_busy = true
		_mutex.unlock()
		for job: Dictionary in batch:
			_do(job)
		_mutex.lock()
		_busy = false
		_mutex.unlock()

func _do(job: Dictionary) -> void:
	var kind: int = job["kind"]
	var path: String = job.get("path", "")
	match kind:
		Kind.APPEND:
			var parts: Array = job["parts"]
			if write_append(path, parts):
				writes_made += 1
		Kind.REPLACE:
			var text: String = job["text"]
			if write_replace(path, text):
				writes_made += 1
		Kind.CALL:
			var fn: Callable = job["call"]
			var result: Variant = fn.call()
			calls_done += 1
			var waiter: IoJob = job["job"]
			if waiter != null:
				waiter.finish(result)
	jobs_done += 1

# -- The writes themselves (any thread) -----------------------------------------------------------------

## Adds the parts to the end of `path`, making its directory. False, with a warning, when it cannot.
static func write_append(path: String, parts: Array) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		push_warning("IoQueue: could not write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.seek_end()
	for part: Variant in parts:
		var bytes: PackedByteArray = part
		file.store_buffer(bytes)
	file.close()
	return true

static func write_replace(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var written: Error = AtomicFile.write_text(path, text)
	if written != OK:
		push_warning("IoQueue: could not write %s (%s)" % [path, error_string(written)])
		return false
	return true

## Moves `path` to its ".1" twin (the one before is dropped) once it is over `limit` bytes.
static func rotate_file(path: String, limit: int) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= limit:
		return
	file.close()
	var older: String = path.get_basename() + ".1." + path.get_extension()
	DirAccess.rename_absolute(path, older)
