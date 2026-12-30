class_name CommandPress
extends RefCounted

signal changed

enum Outcome { WAITING, FREE, DONE, REFUSED, DROPPED, UNCLEAR }

const NOT_SENT: Dictionary[String, String] = {
	"never left": "MUME was busy",
	"taken back": "taken back",
	"cancelled": "cancelled",
	"answered the pager": "MUME was showing a page",
	"list full": "too many commands are waiting",
	"disconnected": "the connection is closed",
	"left the game": "you left the game",
	"echo changed": "a password is being typed",
	"session released": "the session was given up",
}

static var _under_way: CommandPress = null

var source: String = ""
var request: String = ""
var lines: Array[CommandLine] = []
var went: bool = false
var window_open: Callable = Callable()
var outer: CommandPress = null
var told: Outcome = Outcome.WAITING
var _queued: CommandLine = null

static func during(sender: Callable, from: String = "") -> CommandPress:
	var press := CommandPress.new()
	press.source = from
	press.outer = _under_way
	_under_way = press
	var said: Variant = sender.call()
	_under_way = press.outer
	press.went = said == null or bool(said)
	if press.outer != null:
		press.outer.join(press)
	return press

func join(inner: CommandPress) -> void:
	lines.append_array(inner.lines)
	inner.changed.connect(changed.emit)

func stand_in_queue(command: String) -> void:
	_queued = CommandLine.of("", command)
	_queued.state = CommandLine.WAITING
	lines.append(_queued)

func leave_queue(sender: Callable) -> bool:
	lines.erase(_queued)
	var before: CommandPress = _under_way
	_under_way = self
	var said: bool = bool(sender.call())
	_under_way = before
	if not said:
		lines.append(_queued)
		_queued.end(CommandLine.DROPPED, "")
	changed.emit()
	return said

func drop_queued(why: String) -> void:
	_queued.end(CommandLine.DROPPED, why)
	changed.emit()

static func of_read(command: String) -> CommandPress:
	var press := CommandPress.new()
	press.went = true
	var line: CommandLine = CommandLine.of("", command)
	line.state = CommandLine.SENT
	press.lines.append(line)
	return press

func reply(fields: Dictionary) -> void:
	var line: CommandLine = lines[0]
	line.reason = str(fields.get("reason", ""))
	for said: Variant in TypedRead.arr(fields, "lines"):
		line.answer.append(str(said))
	match str(fields.get("status", "")):
		"done":
			line.state = CommandLine.DONE
			line.ground = "words"
		"refused":
			line.state = CommandLine.DROPPED
		_:
			line.state = CommandLine.UNCLEAR
	changed.emit()

static func under_way() -> CommandPress:
	return _under_way

func outcome() -> Outcome:
	var found: Outcome = Outcome.FREE
	for line: CommandLine in lines:
		if line.open():
			return Outcome.WAITING
		found = maxi(found, _outcome_of(line)) as Outcome
	return found

static func _outcome_of(line: CommandLine) -> Outcome:
	match line.state:
		CommandLine.DONE:
			return Outcome.FREE if line.ground == CommandLine.BY_ORDER else Outcome.DONE
		CommandLine.REFUSED:
			return Outcome.REFUSED
		CommandLine.DROPPED:
			return Outcome.DROPPED
		CommandLine.UNCLEAR:
			return Outcome.UNCLEAR
	return Outcome.FREE

func waits() -> bool:
	return outcome() == Outcome.WAITING

func failed() -> bool:
	return outcome() in [Outcome.REFUSED, Outcome.DROPPED, Outcome.UNCLEAR]

func has_window() -> bool:
	return not window_open.is_null() or (outer != null and outer.has_window())

func shown_beside() -> bool:
	if window_open.is_valid() and bool(window_open.call()):
		return true
	return outer != null and outer.shown_beside()

func text() -> String:
	return lines[0].text if not lines.is_empty() else ""

func costs() -> bool:
	return lines.any(func(line: CommandLine) -> bool: return line.costs)

func count_of(state: String) -> int:
	return lines.filter(func(line: CommandLine) -> bool: return line.state == state).size()

func answer() -> String:
	for index: int in range(lines.size() - 1, -1, -1):
		if _outcome_of(lines[index]) == outcome():
			var said: PackedStringArray = lines[index].answer
			return said[-1].strip_edges() if not said.is_empty() else ""
	return ""

func reason() -> String:
	for line: CommandLine in lines:
		if not line.open() and _outcome_of(line) == outcome():
			return line.reason
	return ""

func words() -> String:
	match outcome():
		Outcome.DONE:
			var said: String = answer()
			return said if not said.is_empty() else "Done."
		Outcome.REFUSED:
			var said: String = answer()
			return said if not said.is_empty() else "MUME refused: %s." % reason()
		Outcome.DROPPED:
			return not_sent_words(reason())
		Outcome.UNCLEAR:
			return "No clear answer. MUME may have done it."
	return ""

static func not_sent_words(why: String) -> String:
	return "Not sent: %s." % NOT_SENT.get(why, why) if not why.is_empty() else "Not sent."
