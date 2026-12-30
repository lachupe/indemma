class_name IoQueue
extends Node

const LOG_FLUSH_MS: int = 3000
const DB_SAVE_INTERVAL_MS: int = 60000
const QUIET_SAVE_GAP_MS: int = 10000
const IDLE_QUIET_MS: int = 15000
const PLAY_LOG: String = "user://logs/play.log"
const PLAY_LOG_LIMIT_BYTES: int = 4 * 1024 * 1024
const POLL_MS: int = 50

const SHARED: StringName = &"io_queue"

enum Kind { APPEND, REPLACE, CALL }

var quiet_source: Callable = Callable()
var jobs_done: int = 0
var writes_made: int = 0
var calls_done: int = 0

var _mutex := Mutex.new()
var _wake := Semaphore.new()
var _thread: Thread = null
var _jobs: Array[Dictionary] = []
var _batch: Array[Dictionary] = []
var _batch_from: int = 0
var _due_ms: int = -1
var _urgent: bool = false
var _stopping: bool = false
var _busy: bool = false
var _closed: bool = false
var _writer_thread_id: int = -1
var _last_input_ms: int = 0

static func install(root: Node) -> IoQueue:
	var have: IoQueue = shared()
	if have != null:
		return have
	var queue := IoQueue.new()
	queue.name = "IoQueue"
	queue._last_input_ms = Time.get_ticks_msec()
	Engine.set_meta(SHARED, queue)
	Later.deferred(root.add_child, [queue])
	queue.in_order(rotate_file.bind(PLAY_LOG, PLAY_LOG_LIMIT_BYTES), PLAY_LOG)
	return queue

static func shared() -> IoQueue:
	var value: Variant = Engine.get_meta(SHARED, false)
	if value is IoQueue:
		var queue: IoQueue = value
		return queue
	return null

static func append(path: String, text: String) -> void:
	append_bytes(path, text.to_utf8_buffer())

static func append_bytes(path: String, bytes: PackedByteArray) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		write_append(path, [bytes])
		return
	queue._submit({"kind": Kind.APPEND, "path": path, "parts": [bytes]}, false)

static func replace(path: String, text: String) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		write_replace(path, text)
		return
	queue._submit({"kind": Kind.REPLACE, "path": path, "text": text}, false)

static func in_order(call: Callable, path: String = "") -> void:
	var queue: IoQueue = shared()
	if queue == null:
		call.call()
		return
	queue._submit({"kind": Kind.CALL, "path": path, "call": call, "job": null}, false)

static func run(call: Callable, path: String = "") -> IoJob:
	var job := IoJob.new()
	var queue: IoQueue = shared()
	if queue == null:
		job._thread = Thread.new()
		job._thread.start(call)
		return job
	job._queue = queue
	queue._submit({"kind": Kind.CALL, "path": path, "call": call, "job": job}, true)
	return job

static func ask(call: Callable, path: String, then: Callable) -> void:
	var queue: IoQueue = shared()
	if queue == null:
		then.call(call.call())
		return
	in_order(_answer_later.bind(call, then), path)
	queue.hurry()

static func _answer_later(call: Callable, then: Callable) -> void:
	then.call_deferred(call.call())

static func hurry_shared() -> void:
	var queue: IoQueue = shared()
	if queue != null:
		queue.hurry()

static func log_line(text: String) -> void:
	if shared() == null:
		print(text)
		return
	append(PLAY_LOG, "%s %s\n" % [Time.get_datetime_string_from_system(false, true), text])

static func flush_shared() -> void:
	var queue: IoQueue = shared()
	if queue != null:
		queue.flush_and_wait()

static func settle(path: String) -> void:
	var queue: IoQueue = shared()
	if queue != null:
		queue.settle_path(path)

static func has_file(path: String) -> bool:
	var queue: IoQueue = shared()
	if queue != null:
		var state: int = queue.memory_state(path)
		if state == 1:
			return true
		if state == 2:
			queue.settle_path(path)
	return FileAccess.file_exists(path)

static func read_text(path: String) -> String:
	var queue: IoQueue = shared()
	if queue != null:
		var mem: Variant = queue.pending_replace(path)
		if mem is String:
			return str(mem)
		queue.settle_path(path)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

static func read_json(path: String) -> Variant:
	var raw: String = read_text(path)
	if raw.is_empty():
		return null
	var json := JSON.new()
	return json.data if json.parse(raw) == OK else null

func input_age_ms() -> int:
	return Time.get_ticks_msec() - _last_input_ms

static func idle_ms() -> int:
	var queue: IoQueue = shared()
	return queue.input_age_ms() if queue != null else 0

static func quiet_moment() -> bool:
	var queue: IoQueue = shared()
	if queue == null:
		return false
	if queue.input_age_ms() >= IDLE_QUIET_MS:
		return true
	if not queue.quiet_source.is_valid():
		return false
	var quiet: bool = queue.quiet_source.call()
	return quiet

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

func pretend_idle(ms_ago: int) -> void:
	_last_input_ms = Time.get_ticks_msec() - ms_ago

static func _path_matches(job_path: String, target: String) -> bool:
	if job_path.is_empty():
		return false
	if job_path == target:
		return true
	var prefix: String = target.trim_suffix("/")
	return not prefix.is_empty() and job_path.begins_with(prefix + "/")

func memory_state(path: String) -> int:
	_mutex.lock()
	var state: int = _scan_memory_state(_jobs, 0, path)
	if state == 0 and _busy:
		state = _scan_memory_state(_batch, _batch_from, path)
	_mutex.unlock()
	return state

static func _scan_memory_state(list: Array[Dictionary], from_index: int, path: String) -> int:
	for index: int in range(list.size() - 1, from_index - 1, -1):
		var waiting: Dictionary = list[index]
		var job_path: String = str(waiting.get("path", ""))
		if not _path_matches(job_path, path):
			continue
		var kind: int = waiting["kind"]
		return 1 if kind == Kind.REPLACE or kind == Kind.APPEND else 2
	return 0

func pending_replace(path: String) -> Variant:
	_mutex.lock()
	var found: Variant = _scan_pending_replace(_jobs, 0, path)
	if found == null and _busy:
		found = _scan_pending_replace(_batch, _batch_from, path)
	_mutex.unlock()
	return found

static func _scan_pending_replace(list: Array[Dictionary], from_index: int, path: String) -> Variant:
	for index: int in range(list.size() - 1, from_index - 1, -1):
		var waiting: Dictionary = list[index]
		var job_path: String = str(waiting.get("path", ""))
		if not _path_matches(job_path, path):
			continue
		if waiting["kind"] == Kind.REPLACE and job_path == path:
			return waiting["text"]
		return false
	return null

func _submit(job: Dictionary, urgent: bool) -> void:
	_mutex.lock()
	if _closed:
		_mutex.unlock()
		_do(job)
		return
	var path: String = job["path"]
	var merged: bool = false
	if job["kind"] == Kind.APPEND:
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

func pending() -> bool:
	_mutex.lock()
	var waiting: bool = not _jobs.is_empty() or _busy
	_mutex.unlock()
	return waiting

func pending_for(path: String) -> bool:
	if path.is_empty():
		return pending()
	_mutex.lock()
	var waiting: bool = false
	if _busy:
		for index: int in range(_batch_from, _batch.size()):
			if _path_matches(str(_batch[index].get("path", "")), path):
				waiting = true
				break
	if not waiting:
		for job: Dictionary in _jobs:
			if _path_matches(str(job.get("path", "")), path):
				waiting = true
				break
	_mutex.unlock()
	return waiting

func hurry() -> void:
	_mutex.lock()
	_urgent = true
	_mutex.unlock()
	_wake.post()

func settle_path(path: String) -> void:
	if Threads.current() == _writer_thread_id:
		return
	if not pending_for(path):
		return
	hurry()
	while pending_for(path):
		OS.delay_msec(1)

func flush_and_wait() -> void:
	settle_path("")

func close() -> void:
	_mutex.lock()
	if _stopping:
		_mutex.unlock()
		return
	_stopping = true
	var thread: Thread = _thread
	_closed = thread == null
	var waiting: bool = not _jobs.is_empty() or _busy
	_mutex.unlock()
	QuitClock.mark("the writer closes, %s" % ("writes waiting" if waiting else "nothing waiting"))
	if thread != null:
		_wake.post()
		thread.wait_to_finish()
		_mutex.lock()
		_thread = null
		_mutex.unlock()
	if shared() == self:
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
			if _stopping:
				_closed = true
				_mutex.unlock()
				return
			_mutex.unlock()
			_wake.wait()
			continue
		var now: int = Time.get_ticks_msec()
		if not (_urgent or _stopping or now >= _due_ms):
			var wait: int = clampi(_due_ms - now, 1, POLL_MS)
			_mutex.unlock()
			OS.delay_msec(wait)
			continue
		_batch = _jobs
		_batch_from = 0
		_jobs = []
		_due_ms = -1
		_urgent = false
		_busy = true
		_mutex.unlock()
		for index: int in range(_batch.size()):
			_do(_batch[index])
			_mutex.lock()
			_batch_from = index + 1
			_mutex.unlock()
		_mutex.lock()
		_batch = []
		_batch_from = 0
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

static func write_replace(path: String, text: String, warn: bool = true) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var written: Error = AtomicFile.write_text(path, text)
	if written != OK and warn:
		push_warning("IoQueue: could not write %s (%s)" % [path, error_string(written)])
	return written == OK

static func rotate_file(path: String, limit: int) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= limit:
		return
	file.close()
	var older: String = path.get_basename() + ".1." + path.get_extension()
	DirAccess.rename_absolute(path, older)
