class_name LinkQuality
extends Node

signal changed
signal silence_changed(silent: bool)

const INTERVAL: float = 5.0
const WINDOW: int = 12
const SILENT_AFTER: int = 3
const TIMEOUT_MSEC: int = 2000
const PORT: int = 443
const POLL_USEC: int = 250
const LOST: float = -1.0
const BLOCKED: float = -2.0
const NO_PING_ENV: String = "INDEMMA_NO_PING"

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
var measure: Callable = handshake_ms

var _wait: float = 0.0
var _task: int = -1
var _result: Array[float] = [LOST]
var _generation: int = 0
var _answered: bool = false
var _unanswered: int = 0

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
	if _task >= 0:
		if not Workers.is_done(_task):
			return
		_settle()
		if live and _result[1] == float(_generation):
			take(_result[0])
	if not live:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = INTERVAL
		launch.call()

func start_ping() -> void:
	if OS.get_environment(NO_PING_ENV) == "1" or _task >= 0:
		return
	var to_host: String = host
	var probe: Callable = measure
	var result: Array[float] = [LOST, float(_generation)]
	_result = result
	_task = Workers.start(func() -> void: result[0] = probe.call(to_host), null, true, "link quality")

static func handshake_ms(to_host: String, port: int = PORT, clock: SessionClock = SessionClock.new()) -> float:
	var address: String = to_host if to_host.is_valid_ip_address() else IP.resolve_hostname(to_host)
	if address.is_empty():
		return BLOCKED
	var tcp := StreamPeerTCP.new()
	var started: int = clock.usec()
	if tcp.connect_to_host(address, port) != OK:
		return BLOCKED
	var sample: float = LOST
	while clock.usec() - started < TIMEOUT_MSEC * 1000:
		tcp.poll()
		var status: StreamPeerTCP.Status = tcp.get_status()
		if status == StreamPeerTCP.STATUS_CONNECTED:
			sample = float(clock.usec() - started) / 1000.0
			break
		if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
			sample = BLOCKED
			break
		if not WorkerPause.usec(POLL_USEC):
			sample = BLOCKED
			break
	tcp.disconnect_from_host()
	return sample

func _restart() -> void:
	_generation += 1
	_wait = 0.0
	samples.clear()
	_answered = false
	_unanswered = 0
	changed.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		_settle()

func _settle() -> void:
	Workers.wait(_task)
	Workers.forget(_task)
	_task = -1

func take(sample: float) -> void:
	var was_silent: bool = silent()
	samples.append(sample)
	while samples.size() > WINDOW:
		samples.pop_front()
	if sample >= 0.0:
		_answered = true
		_unanswered = 0
	else:
		_unanswered += 1
	changed.emit()
	if silent() != was_silent:
		silence_changed.emit(silent())

func silent() -> bool:
	return _answered and _unanswered >= SILENT_AFTER

func silence_words() -> String:
	return "No reply from %s for %d seconds" % [host, roundi(_unanswered * INTERVAL)]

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
	if silent():
		return "ping: %s" % silence_words()
	if not measured():
		return "ping: measuring · " + where
	if blocked():
		return "ping blocked or missing here · " + where
	if replies().is_empty():
		return "ping: no reply · loss 100% · " + where
	return "ping %d ms ±%d (min %d, max %d) · loss %d%% · %s" % [roundi(average()), roundi(deviation()),
		roundi(fastest()), roundi(slowest()), roundi(loss()), where]
