extends RefCounted

## One serialized operation. Resolvers run immediately before dispatch, against fresh state.
## Only bridge outcomes advance it; neither a timer nor terminal prose proves success.
signal command_requested(command: String)
signal completed(status: String, message: String)
const TIMEOUT_MS: int = 17000
var active: bool = false
var command: String = ""
var bridge_id: String = ""
var deadline: int = 0
var _steps: Array = []
var _current: Dictionary = {}
## The command whose outcome was not `observed`, and the game's lines the bridge sent with it (its `text`): what an
## unknown outcome shows, and what the inventory keeps for teaching MMapper.
var last_command: String = ""
var last_lines: Array = []
## The steps of the operation and how many MUME confirmed: a stop after some is a partial result (FEAT.433).
var steps_total: int = 0
var steps_done: int = 0

func track_read(text: String, now: int) -> void:
	active = true
	command = text
	bridge_id = ""
	steps_total = 1
	steps_done = 0
	last_command = ""
	last_lines.clear()
	deadline = now + TIMEOUT_MS

func start(steps: Array, now: int) -> bool:
	if active or steps.is_empty():
		return false
	_steps = steps.duplicate()
	steps_total = steps.size()
	steps_done = 0
	active = true
	last_command = ""
	last_lines.clear()
	_next(now)
	return true

func _next(now: int) -> void:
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
	deadline = now + TIMEOUT_MS
	command_requested.emit(command)

func observe(event: Dictionary, now: int) -> void:
	if not active:
		return
	var status: String = str(event.get("status", ""))
	if status == "pending":
		if bridge_id.is_empty() and str(event.get("command", "")).strip_edges().to_lower() == command.to_lower():
			bridge_id = str(event.get("id", ""))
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
	_next(now)

func has_more() -> bool:
	return active and not _steps.is_empty()

func tick(now: int) -> void:
	if active and now >= deadline:
		finish("unknown", "No confirmed response from MUME. Refresh before retrying; nothing was resent.")

func cancel(message: String = "Cancelled remaining steps. Commands already sent may still complete.") -> void:
	if active:
		finish("unknown", message)

func finish(status: String, message: String) -> void:
	active = false
	_steps.clear()
	_current.clear()
	command = ""
	bridge_id = ""
	completed.emit(status, message)
