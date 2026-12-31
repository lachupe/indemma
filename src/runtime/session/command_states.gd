class_name CommandStates
extends RefCounted

signal ended(press: CommandPress)

const META: StringName = &"command_states"
const UNCLEAR_KEPT: int = 64
const LINK_LOST: String = "disconnected"
const READ_ONLY: String = "read-only"

var _router: PackageRouter = null
var _prefix: String = ""
var _serial: int = 0
var _presses: Dictionary[String, CommandPress] = {}
var _requests: Dictionary[String, CommandPress] = {}

static func of(link: MumeLink) -> CommandStates:
	if link == null:
		return null
	if link.has_meta(META):
		return link.get_meta(META) as CommandStates
	var states := CommandStates.new()
	link.set_meta(META, states)
	states.listen(PackageRouter.of(link))
	return states

func listen(router: PackageRouter) -> void:
	_prefix = "c%x" % randi()
	_router = router
	_router.on(Protocol.MMAPPER_COMMAND_STATE, receive)
	_router.on_session_state(_on_session_state)
	_router.on_link_state(_on_link_state)
	_router.on_error(_on_error)

func enrol(text: String) -> String:
	_serial += 1
	var id: String = "%s-%d" % [_prefix, _serial]
	var press: CommandPress = CommandPress.under_way()
	if press != null:
		var line: CommandLine = CommandLine.of(id, text, _serial)
		press.lines.append(line)
		if lists() and not text.strip_edges().is_empty():
			_presses[id] = press
		else:
			line.state = CommandLine.UNLISTED
	return id

func withdraw(id: String) -> void:
	_presses.erase(id)
	var press: CommandPress = CommandPress.under_way()
	if press != null:
		press.lines = press.lines.filter(func(line: CommandLine) -> bool: return line.id != id)

func follow_request(request: String) -> CommandPress:
	var press := CommandPress.new()
	press.request = request
	press.went = true
	_requests[request] = press
	return press

func forget_request(request: String) -> void:
	_requests.erase(request)

func lists() -> bool:
	var session: SessionState = _router.session
	return session.capability("commandState") >= 1 and session.in_game and session.echoes

func receive(_package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	var id: String = str(fields.get("id", ""))
	_note_order(id)
	var press: CommandPress = _presses.get(id, _press_of_request(id, fields))
	if press == null:
		return
	var line: CommandLine = _line_of(press, id)
	line.take(fields)
	if line.state in CommandLine.FINAL:
		_presses.erase(id)
	_tell(press)
	_trim()

func _press_of_request(id: String, fields: Dictionary) -> CommandPress:
	var request: String = str(TypedRead.dict(fields, "operation").get("id", ""))
	var press: CommandPress = _requests.get(request)
	if press != null and _line_of(press, id) == null:
		press.lines.append(CommandLine.of(id, str(fields.get("text", ""))))
	if press != null:
		_presses[id] = press
	return press

static func _line_of(press: CommandPress, id: String) -> CommandLine:
	for line: CommandLine in press.lines:
		if line.id == id:
			return line
	return null

func _tell(press: CommandPress) -> void:
	press.changed.emit()
	var outcome: CommandPress.Outcome = press.outcome()
	if not press.request.is_empty() or outcome == press.told:
		return
	press.told = outcome
	if outcome != CommandPress.Outcome.WAITING:
		ended.emit(press)

func _note_order(id: String) -> void:
	if not id.begins_with(_prefix + "-"):
		return
	var heard: int = int(id.trim_prefix(_prefix + "-"))
	_end_asked(func(line: CommandLine) -> bool: return line.serial < heard)

func _end_asked(which: Callable) -> void:
	_end_lines(func(line: CommandLine) -> bool: return line.state == CommandLine.ASKED and line.serial > 0 and bool(which.call(line)),
		CommandLine.UNLISTED, "")

func _end_lines(which: Callable, to: String, why: String) -> void:
	var touched: Array[CommandPress] = []
	for id: String in _presses.keys():
		var press: CommandPress = _presses[id]
		var line: CommandLine = _line_of(press, id)
		if not line.open() or not bool(which.call(line)):
			continue
		line.end(to, why)
		if line.state in CommandLine.FINAL:
			_presses.erase(id)
		if press not in touched:
			touched.append(press)
	for press: CommandPress in touched:
		_tell(press)

func _on_session_state(_fields: Dictionary) -> void:
	if not lists():
		_end_asked(func(_line: CommandLine) -> bool: return true)

func _on_error(code: String, _message: String) -> void:
	if code == READ_ONLY:
		_end_asked(func(_line: CommandLine) -> bool: return true)

func _on_link_state(state: String) -> void:
	if state != LINK_LOST:
		return
	_end_lines(func(_line: CommandLine) -> bool: return true, CommandLine.UNCLEAR, LINK_LOST)
	_requests.clear()

func _trim() -> void:
	var unclear: Array[String] = []
	for id: String in _presses:
		if not _line_of(_presses[id], id).open():
			unclear.append(id)
	for index: int in range(unclear.size() - UNCLEAR_KEPT):
		_presses.erase(unclear[index])
