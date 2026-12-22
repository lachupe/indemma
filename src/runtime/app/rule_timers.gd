class_name RuleTimers
extends Node

signal said(text: String, bad: bool)

const IN: String = "in"
const AT: String = "at"
const SHORTEST_MS: float = 100.0
const SHORTEST_AGAIN_MS: float = 1000.0
const DAY_S: int = 86400
const MOST: int = 32
const SOURCE: String = "timer "
const ABOUT_IN: String = "#in LABEL (MILLISECONDS) COMMAND: run COMMAND once, that much later · #in LABEL= takes it away · #in lists them"
const ABOUT_AT: String = "#at LABEL (HH:MM:SS) COMMAND: run COMMAND once, when this computer's clock says so · #at LABEL= takes it away · #at lists them"

class Timed:
	var kind: String = IN
	var label: String = ""
	var command: String = ""
	var values: Dictionary = {}
	var due: float = 0.0

var engine: CommandEngine = null
var local_clock: Callable = local_now
var timers: Dictionary[String, Timed] = {}

func _ready() -> void:
	name = "RuleTimers"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.timers")
	tick()
	FrameBudget.end()

static func local_now() -> int:
	return Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())

func release() -> void:
	timers.clear()
	engine = null

func forget() -> void:
	if timers.is_empty():
		return
	var labels: PackedStringArray = []
	for key: String in timers:
		labels.append(timers[key].label)
	timers.clear()
	said.emit("Timers cleared: %s." % ", ".join(labels), false)

func now(kind: String) -> float:
	var at: float = engine.clock.call() if kind == IN else local_clock.call()
	return at

func left(one: Timed) -> float:
	return one.due - now(one.kind)

func tick() -> void:
	if timers.is_empty() or engine == null:
		return
	var due: Array[Timed] = []
	for key: String in timers:
		if left(timers[key]) <= 0.0:
			due.append(timers[key])
	due.sort_custom(func(first: Timed, second: Timed) -> bool: return left(first) < left(second))
	for one: Timed in due:
		var key: String = key_of(one.kind, one.label)
		if engine == null or timers.get(key) != one:
			continue
		timers.erase(key)
		if engine.listening.call():
			engine.run_timer(SOURCE + one.label, one.command, one.values)

static func key_of(kind: String, label: String) -> String:
	return kind + " " + label

func run_in(args: String, context: Dictionary) -> void:
	_run(IN, args, context)

func run_at(args: String, context: Dictionary) -> void:
	_run(AT, args, context)

func _run(kind: String, args: String, context: Dictionary) -> void:
	var text: String = args.strip_edges()
	if text.is_empty():
		said.emit(listing(kind), false)
		return
	var open: int = text.find("(")
	var label: String = engine.substitute(text if open < 0 else text.left(open), context, true).strip_edges()
	if engine.stopped():
		return
	if open < 0:
		_without_time(kind, label)
		return
	if not CommandEngine.valid_name(label):
		_refuse(kind, "a label comes first (letters, digits, _ . -). " + _about(kind))
		return
	var parts: PackedStringArray = RuleExpression.split(text.substr(open))
	if parts.is_empty():
		_refuse(kind, "the ( is never closed. " + _about(kind))
		return
	var fault: String = CommandEngine.command_fault(parts[1])
	if not fault.is_empty():
		_refuse(kind, fault)
		return
	if not engine.listening.call():
		_refuse(kind, "timers run only while you play")
		return
	var wait: float = _wait_in(parts[0], context) if kind == IN else _wait_at(parts[0], context)
	if wait < 0.0:
		return
	var key: String = key_of(kind, label)
	if not timers.has(key) and timers.size() >= MOST:
		_refuse(kind, "%d timers are set, and no more fit" % MOST)
		return
	var made := Timed.new()
	made.kind = kind
	made.label = label
	made.command = parts[1]
	made.values = engine.kept_values(made.command, context)
	if engine.stopped():
		return
	made.due = now(kind) + wait
	timers[key] = made
	if engine.by_hand:
		said.emit("Timer %s." % line_of(made), false)

func _without_time(kind: String, text: String) -> void:
	var label: String = text.trim_suffix("=").strip_edges()
	var key: String = key_of(kind, label)
	if not timers.has(key):
		if engine.by_hand or not text.ends_with("="):
			_refuse(kind, "no timer %s. %s" % [label, _about(kind)])
		return
	if not text.ends_with("="):
		said.emit("Timer %s." % line_of(timers[key]), false)
		return
	timers.erase(key)
	if engine.by_hand:
		said.emit("Timer %s taken away." % label, false)

func _wait_in(text: String, context: Dictionary) -> float:
	var worked: Variant = engine.work_out(text, context)
	if engine.stopped():
		return -1.0
	var number: Variant = RuleExpression.number_of(worked)
	if not RuleExpression.is_number(number):
		_refuse(IN, "the wait is a number of milliseconds, not \"%s\"" % RuleExpression.written(worked).left(RuleExpression.SHOWN))
		return -1.0
	var wait: float = number
	var again: bool = engine.timed
	var shortest: float = SHORTEST_AGAIN_MS if again else SHORTEST_MS
	if wait < shortest or wait > DAY_S * 1000.0:
		_refuse(IN, "the wait is from %d%s to %d milliseconds" % [int(shortest), " (set by a timer)" if again else "", DAY_S * 1000])
		return -1.0
	return wait / 1000.0

func _wait_at(text: String, context: Dictionary) -> float:
	var written: String = engine.substitute(text, context, true).strip_edges()
	if engine.stopped():
		return -1.0
	var wanted: int = second_of_day(written)
	if wanted < 0:
		_refuse(AT, "the time is written (HH:MM:SS), as (08:30:00)")
		return -1.0
	var local: int = local_clock.call()
	var wait: int = wanted - posmod(local, DAY_S)
	return float(wait if wait > 0 else wait + DAY_S)

static func second_of_day(text: String) -> int:
	var parts: PackedStringArray = text.split(":")
	if parts.size() != 3:
		return -1
	var out: int = 0
	for at: int in range(3):
		var part: String = parts[at].strip_edges()
		if part.is_empty() or part.length() > 2 or not part.is_valid_int() or part[0] in ["-", "+"]:
			return -1
		if int(part) >= (24 if at == 0 else 60):
			return -1
		out = out * 60 + int(part)
	return out

func listing(kind: String) -> String:
	var lines: PackedStringArray = []
	for key: String in timers:
		if timers[key].kind == kind:
			lines.append(line_of(timers[key]))
	return "Timers (#%s): %s" % [kind, "none" if lines.is_empty() else "\n" + "\n".join(lines)]

func line_of(one: Timed) -> String:
	if one.kind == AT:
		return "%s at %s: %s" % [one.label, Time.get_time_string_from_unix_time(posmod(roundi(one.due), DAY_S)), one.command]
	return "%s in %s s: %s" % [one.label, RuleExpression.written(snappedf(maxf(left(one), 0.0), 0.1)), one.command]

func _about(kind: String) -> String:
	return ABOUT_IN if kind == IN else ABOUT_AT

func _refuse(kind: String, why: String) -> void:
	said.emit("#%s: %s." % [kind, why.trim_suffix(".")], true)
