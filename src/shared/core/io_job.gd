class_name IoJob
extends RefCounted

# One piece of work handed to the writer (IoQueue.run()): a database's save, which reads its file again, merges,
# turns the whole into text and writes it. It answers as the Thread the saves used before did (is_started(),
# is_alive(), wait_to_finish()), so a store keeps one field for the save under way whichever ran it: the writer's
# thread when IoQueue is installed (the game), a Thread of its own otherwise (a test, a tool), as before.
#
# Any thread may ask; the writer sets the answer once, under the job's own lock.

var _lock := Mutex.new()
var _done: bool = false
var _result: Variant = null
## Set when the job runs on a Thread of its own (no writer installed).
var _thread: Thread = null
## The writer that runs it, asked to hurry when someone waits for the job.
var _queue: IoQueue = null

func is_started() -> bool:
	return true

func is_alive() -> bool:
	if _thread != null:
		return _thread.is_alive()
	_lock.lock()
	var alive: bool = not _done
	_lock.unlock()
	return alive

## Waits for the job and gives its callable's answer.
func wait_to_finish() -> Variant:
	if _thread != null:
		_result = _thread.wait_to_finish()
		_thread = null
		_done = true
		return _result
	if is_alive() and _queue != null:
		_queue.hurry()
	while is_alive():
		OS.delay_msec(1)
	_lock.lock()
	var result: Variant = _result
	_lock.unlock()
	return result

## The writer's side: the answer, once.
func finish(result: Variant) -> void:
	_lock.lock()
	_result = result
	_done = true
	_lock.unlock()
