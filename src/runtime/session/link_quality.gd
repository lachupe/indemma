class_name LinkQuality
extends Node

signal changed

const INTERVAL: float = 5.0
const WINDOW: int = 12
const GRACE: float = 2.5
const LOST: float = -1.0
const BLOCKED: float = -2.0
const NO_PING_ENV: String = "INDEMMA_NO_PING"
const BLOCKED_WORDS: PackedStringArray = ["not permitted", "permission denied", "unreachable", "unknown host",
	"name or service not known", "could not find host", "temporary failure in name resolution", "general failure",
	"transmit failed", "not found", "no such", "cannot resolve", "operation not supported"]

var host: String = CoreTransport.DEFAULT_HOST
var secure: String = ""
var live: bool = false:
	set(value):
		if value == live:
			return
		live = value
		_restart()
var samples: Array[float] = []
var launch: Callable = start_ping
var period: float = period_for(OS.get_name())

var _started: bool = false
var _pid: int = -1
var _pipes: Array[FileAccess] = []
var _line: String = ""
var _heard: String = ""
var _replied: bool = false
var _since: float = 0.0

func _init() -> void:
	name = "LinkQuality"

func aim(transport: LinkTransport) -> void:
	var core := transport as CoreTransport
	var to_host: String = core.host if core != null else CoreTransport.DEFAULT_HOST
	var to_secure: String = ("TLS" if core.use_tls else "plain") if core != null else ""
	if to_host == host and to_secure == secure:
		return
	host = to_host
	secure = to_secure
	_restart()

func _process(delta: float) -> void:
	FrameBudget.begin(&"session.link_quality")
	process_frame_work(delta)
	FrameBudget.end(&"session.link_quality")

func process_frame_work(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not live:
		return
	if not _started:
		_started = true
		_since = 0.0
		launch.call()
		return
	if _pid < 0:
		return
	_poll()
	if _pid >= 0:
		pass_time(delta)

func start_ping() -> void:
	if OS.get_environment(NO_PING_ENV) == "1":
		return
	var command: Array = command_for(OS.get_name(), host)
	var started: Dictionary = OS.execute_with_pipe(str(command[0]), command[1], false)
	if started.is_empty():
		take(BLOCKED)
		return
	_pid = int(started.get("pid", -1))
	_pipes = [started.get("stdio") as FileAccess, started.get("stderr") as FileAccess]

static func command_for(system: String, to_host: String) -> Array:
	if system == "Windows":
		return ["ping", PackedStringArray(["-t", "-w", "2000", to_host])]
	return ["ping", PackedStringArray(["-n", "-i", str(int(INTERVAL)), to_host])]

static func period_for(system: String) -> float:
	return 1.0 if system == "Windows" else INTERVAL

func hear(text: String) -> void:
	_heard += text
	_line += text
	var cut: int = _line.find("\n")
	while cut >= 0:
		var ms: float = reply_ms(_line.left(cut))
		_line = _line.substr(cut + 1)
		if ms >= 0.0:
			_replied = true
			_since = 0.0
			take(ms)
		cut = _line.find("\n")

func pass_time(delta: float) -> void:
	_since += delta
	while _since > period + GRACE:
		_since -= period
		take(LOST)

func ended() -> void:
	hear("\n")
	var output: String = _heard
	var replied: bool = _replied
	_stop()
	if live and not replied:
		take(parse(output))

func _poll() -> void:
	_drain()
	if not OS.is_process_running(_pid):
		_drain()
		ended()

func _drain() -> void:
	for pipe: FileAccess in _pipes:
		if pipe == null:
			continue
		var chunk: PackedByteArray = pipe.get_buffer(4096)
		while not chunk.is_empty():
			hear(chunk.get_string_from_utf8())
			chunk = pipe.get_buffer(4096)

func _restart() -> void:
	_stop()
	_started = false
	samples.clear()
	changed.emit()

func _stop() -> void:
	if _pid >= 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	for pipe: FileAccess in _pipes:
		if pipe != null:
			pipe.close()
	_pipes.clear()
	_line = ""
	_heard = ""
	_replied = false
	_since = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_stop()

static func parse(output: String) -> float:
	var ms: float = reply_ms(output)
	if ms >= 0.0:
		return ms
	var lower: String = output.to_lower()
	for word: String in BLOCKED_WORDS:
		if lower.contains(word):
			return BLOCKED
	return LOST if lower.contains("100%") else BLOCKED

static func reply_ms(output: String) -> float:
	var at: int = output.find("ms")
	while at >= 0:
		var end: int = at
		while end > 0 and output[end - 1] == " ":
			end -= 1
		var start: int = end
		while start > 0 and (output[start - 1].is_valid_int() or output[start - 1] in [".", ","]):
			start -= 1
		var number: String = output.substr(start, end - start).replace(",", ".")
		var before: int = start
		while before > 0 and output[before - 1] == " ":
			before -= 1
		if number.is_valid_float() and before > 0 and output[before - 1] in ["=", "<"]:
			return maxf(float(number), 0.0)
		at = output.find("ms", at + 2)
	return -1.0

func take(sample: float) -> void:
	samples.append(sample)
	while samples.size() > WINDOW:
		samples.pop_front()
	changed.emit()

func replies() -> Array[float]:
	var out: Array[float] = []
	for sample: float in samples:
		if sample >= 0.0:
			out.append(sample)
	return out

func measured() -> bool:
	return not samples.is_empty()

func blocked() -> bool:
	if samples.is_empty():
		return false
	for sample: float in samples:
		if sample != BLOCKED:
			return false
	return true

func loss() -> float:
	return 0.0 if samples.is_empty() else 100.0 * float(samples.size() - replies().size()) / float(samples.size())

func average() -> float:
	var got: Array[float] = replies()
	if got.is_empty():
		return 0.0
	var total: float = 0.0
	for ms: float in got:
		total += ms
	return total / float(got.size())

func deviation() -> float:
	var got: Array[float] = replies()
	if got.size() < 2:
		return 0.0
	var mean: float = average()
	var total: float = 0.0
	for ms: float in got:
		total += (ms - mean) * (ms - mean)
	return sqrt(total / float(got.size()))

func fastest() -> float:
	var got: Array[float] = replies()
	return got.min() if not got.is_empty() else 0.0

func slowest() -> float:
	var got: Array[float] = replies()
	return got.max() if not got.is_empty() else 0.0

func short() -> String:
	if not measured() or blocked():
		return ""
	if replies().is_empty():
		return "no reply and 100%"
	return "%dms and %d%%" % [roundi(average()), roundi(loss())]

func band() -> StringName:
	if replies().is_empty():
		return &"danger"
	var ms: float = average()
	var lost: float = loss()
	if ms < 150.0 and lost < 2.0:
		return &"good"
	if ms <= 300.0 and lost <= 10.0:
		return &"warning"
	return &"danger"

func line() -> String:
	if not live:
		return ""
	var where: String = host + (" (%s)" % secure if not secure.is_empty() else "")
	if not measured():
		return "ping: measuring · " + where
	if blocked():
		return "ping blocked or missing here · " + where
	if replies().is_empty():
		return "ping: no reply · loss 100% · " + where
	return "ping %d ms ±%d (min %d, max %d) · loss %d%% · %s" % [roundi(average()), roundi(deviation()),
		roundi(fastest()), roundi(slowest()), roundi(loss()), where]
