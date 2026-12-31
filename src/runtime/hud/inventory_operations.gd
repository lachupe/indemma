extends RefCounted

signal command_requested(command: String)
signal completed(status: String, message: String)
var active: bool = false
var command: String = ""
var bridge_id: String = ""
var press: CommandPress = null
var _heard: bool = false
var _steps: Array = []
var _current: Dictionary = {}

var last_command: String = ""
var last_lines: Array = []

var steps_total: int = 0
var steps_done: int = 0

func track_read(text: String) -> void:
	active = true
	command = text
	bridge_id = ""
	steps_total = 1
	steps_done = 0
	last_command = ""
	last_lines.clear()

func start(steps: Array) -> bool:
	if active or steps.is_empty():
		return false
	_steps = steps.duplicate()
	steps_total = steps.size()
	steps_done = 0
	active = true
	last_command = ""
	last_lines.clear()
	_next()
	return true

func _next() -> void:
	if _steps.is_empty():
		finish("observed", "Move confirmed by MUME.")
		return
	var resolver: Callable = _steps.pop_front()
	_current = resolver.call()
	command = str(_current.get("command", ""))
	if command.is_empty():
		finish("unknown", str(_current.get("error", "The item or destination changed; refresh before trying again.")))
		return
	bridge_id = ""
	_heard = false
	_leave_press()
	command_requested.emit(command)

func observe(event: Dictionary) -> void:
	if not active:
		return
	var status: String = str(event.get("status", ""))
	if status == "pending":
		if not bridge_id.is_empty() and str(event.get("id", "")) == bridge_id:
			_heard = true
			return
		if bridge_id.is_empty() and str(event.get("command", "")).strip_edges().to_lower() == command.to_lower():
			bridge_id = str(event.get("id", ""))
			_heard = true
		else:
			finish("ambiguous", "Another command overlapped this move. Refreshing; no further steps sent.")
		return
	if bridge_id.is_empty() or str(event.get("id", "")) != bridge_id:
		return
	if status != "observed":
		var message: String = "MUME result: %s. No further steps sent." % status
		var lines: Array = event.get("text", []) if event.get("text") is Array else []
		last_command = command
		last_lines = lines.duplicate()
		var replies: Array = event.get("replies", [])
		if not lines.is_empty():
			message = str(lines.back())
		elif not replies.is_empty():
			message = str(replies.back().get("text", message))
		finish(status, message)
		return
	var verify: Callable = _current.get("verify", Callable())
	if verify.is_valid() and not bool(verify.call(event)):
		finish("unknown", "MUME's reply did not identify the expected item. Refreshing; no further steps sent.")
		return
	steps_done += 1
	_next()

func has_more() -> bool:
	return active and not _steps.is_empty()

func follow(made: CommandPress, window_open: Callable) -> void:
	press = made
	press.window_open = window_open
	if not made.waits():
		return
	bridge_id = made.lines[0].id
	press.changed.connect(settle_press)

func settle_press() -> void:
	if press.waits():
		return
	match press.outcome():
		CommandPress.Outcome.DROPPED, CommandPress.Outcome.UNCLEAR:
			finish("unknown", press.words() + " No further steps sent.")
		CommandPress.Outcome.REFUSED:
			last_command = command
			last_lines = Array(press.lines[0].answer)
			finish("refused", press.words())
		_:
			if not _heard:
				finish("unknown", "No confirmed response from MUME. Refresh before retrying; nothing was resent.")

func cancel(message: String = "Cancelled remaining steps. Commands already sent may still complete.") -> void:
	if active:
		finish("unknown", message)

func finish(status: String, message: String) -> void:
	active = false
	_leave_press()
	_steps.clear()
	_current.clear()
	command = ""
	bridge_id = ""
	completed.emit(status, message)

func _leave_press() -> void:
	if press != null and press.changed.is_connected(settle_press):
		press.changed.disconnect(settle_press)
	press = null
