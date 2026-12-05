class_name LinkQuality
extends Node

# The link to MUME's quality (FEAT.465; the user, 2026-12-02: "ping, packetloss std dev - what is usually printed as
# link quality ... i'd add packetloss always to the text. Connected 28ms and 3%"): the one owner of the fact
# "link.quality" (docs/contracts/facts.json). LinkStatus only shows it.
#
# While the link to MUME is connected (live, which LinkStatus sets from the one reading of the link, FIX.471), every
# INTERVAL seconds it runs the system's own ping once to MUME's host, without blocking the game (OS.execute_with_pipe,
# not blocking; the pipe is read as the frames go), and keeps the last WINDOW samples (about a minute): the average,
# the standard deviation, min, max and the loss. Never while not connected, and nothing goes to MUME's game port:
# ping is ICMP to the host.
#
# A sample is a reply (its milliseconds), lost, or blocked: ping missing, not permitted, the host unreachable or not
# found (parse()). When every sample is blocked the reading is "blocked", never 100% loss.
#
# The tests never ping: test_support sets NO_PING_ENV, and tests/link_quality_smoke.gd swaps `launch`.

## Something new was measured, or the samples were forgotten.
signal changed

## Seconds between two pings.
const INTERVAL: float = 5.0
## Samples kept: about a minute at INTERVAL.
const WINDOW: int = 12
## A ping still running after this many seconds is stopped and counted lost.
const TIMEOUT: float = 8.0
## A sample that is not a reply.
const LOST: float = -1.0
const BLOCKED: float = -2.0
## The environment variable that keeps the real ping from running (the test runs).
const NO_PING_ENV: String = "INDEMMA_NO_PING"
## The words of an output that says ping cannot reach the host at all (lowercase): not a lost reply.
const BLOCKED_WORDS: PackedStringArray = ["not permitted", "permission denied", "unreachable", "unknown host",
	"name or service not known", "could not find host", "temporary failure in name resolution", "general failure",
	"transmit failed", "not found", "no such", "cannot resolve", "operation not supported"]

## MUME's host, and how the game's own connection goes there ("TLS", "plain", or "" where unknown: an external MMapper).
var host: String = CoreTransport.DEFAULT_HOST
var secure: String = ""
## Whether the link to MUME is connected: only then a ping runs.
var live: bool = false:
	set(value):
		if value == live:
			return
		live = value
		_stop()
		samples.clear()
		_wait = 0.0
		changed.emit()
## The last WINDOW samples, oldest first: milliseconds, LOST or BLOCKED.
var samples: Array[float] = []
## Starts one ping (start_ping); a test swaps it for a counter.
var launch: Callable = start_ping

var _wait: float = 0.0
var _pid: int = -1
var _pipes: Array[FileAccess] = []
var _out: String = ""
var _ran: float = 0.0

func _init() -> void:
	name = "LinkQuality"

## The host for a transport: the built-in core's own MUME address, else MUME's (an external MMapper's is not known here).
func aim(transport: LinkTransport) -> void:
	var core := transport as CoreTransport
	var to_host: String = core.host if core != null else CoreTransport.DEFAULT_HOST
	var to_secure: String = ("TLS" if core.use_tls else "plain") if core != null else ""
	if to_host == host and to_secure == secure:
		return
	host = to_host
	secure = to_secure
	samples.clear()
	changed.emit()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"session.link_quality")
	process_frame_work(delta)
	FrameBudget.end(&"session.link_quality")

func process_frame_work(delta: float) -> void:
	tick(delta)

## The clock: a running ping is read, and while live a new one starts every INTERVAL.
func tick(delta: float) -> void:
	if _pid >= 0:
		_poll(delta)
		return
	if not live:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = INTERVAL
		launch.call()

## The system's ping, once, to `host`; a ping that cannot start is a blocked sample.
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
	_out = ""
	_ran = 0.0

## The command for one ping on this system: [program, arguments].
static func command_for(system: String, to_host: String) -> Array:
	if system == "Windows":
		return ["ping", PackedStringArray(["-n", "1", "-w", "2000", to_host])]
	if system == "macOS":
		# macOS's -W is in milliseconds; -t is the whole run's limit in seconds.
		return ["ping", PackedStringArray(["-c", "1", "-t", "2", to_host])]
	return ["ping", PackedStringArray(["-c", "1", "-W", "2", to_host])]

func _poll(delta: float) -> void:
	_ran += delta
	_drain()
	if OS.is_process_running(_pid):
		if _ran > TIMEOUT:
			OS.kill(_pid)
			_stop()
			take(LOST)
		return
	_drain()
	var output: String = _out
	_stop()
	if live:
		take(parse(output))

func _drain() -> void:
	for pipe: FileAccess in _pipes:
		if pipe == null:
			continue
		var chunk: PackedByteArray = pipe.get_buffer(4096)
		while not chunk.is_empty():
			_out += chunk.get_string_from_utf8()
			chunk = pipe.get_buffer(4096)

func _stop() -> void:
	if _pid >= 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	for pipe: FileAccess in _pipes:
		if pipe != null:
			pipe.close()
	_pipes.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_stop()

## One ping's output as a sample: the reply's milliseconds, LOST or BLOCKED. Linux, macOS and Windows, localised too
## ("time=24.5 ms", "Zeit=28ms", "temps=28 ms", "time<1ms"): the first number after "=" or "<" before "ms". No reply
## and the loss said 100%: lost; anything else (nothing at all, ping missing, not permitted, unreachable): blocked.
static func parse(output: String) -> float:
	var ms: float = reply_ms(output)
	if ms >= 0.0:
		return ms
	var lower: String = output.to_lower()
	for word: String in BLOCKED_WORDS:
		if lower.contains(word):
			return BLOCKED
	return LOST if lower.contains("100%") else BLOCKED

## The first reply time in an output: a number right after "=" or "<" (spaces allowed) and right before "ms"; -1 with
## none. ("time 0ms" in Linux's summary has no "=", and Windows's "Average = 28ms" comes after the reply line.)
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

## One sample in; the oldest beyond WINDOW goes.
func take(sample: float) -> void:
	samples.append(sample)
	while samples.size() > WINDOW:
		samples.pop_front()
	changed.emit()

## The replies' milliseconds.
func replies() -> Array[float]:
	var out: Array[float] = []
	for sample: float in samples:
		if sample >= 0.0:
			out.append(sample)
	return out

## Whether there is a sample at all.
func measured() -> bool:
	return not samples.is_empty()

## Whether every sample says ping cannot reach the host here.
func blocked() -> bool:
	if samples.is_empty():
		return false
	for sample: float in samples:
		if sample != BLOCKED:
			return false
	return true

## The share of samples without a reply, in percent.
func loss() -> float:
	return 0.0 if samples.is_empty() else 100.0 * float(samples.size() - replies().size()) / float(samples.size())

## The average reply, in milliseconds (0 with none).
func average() -> float:
	var got: Array[float] = replies()
	if got.is_empty():
		return 0.0
	var total: float = 0.0
	for ms: float in got:
		total += ms
	return total / float(got.size())

## The replies' standard deviation (the jitter), in milliseconds.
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

## The short words for the mark: "28ms and 3%"; "" before the first sample or when blocked.
func short() -> String:
	if not measured() or blocked():
		return ""
	if replies().is_empty():
		return "no reply and 100%"
	return "%dms and %d%%" % [roundi(average()), roundi(loss())]

## The colour band: &"good" under 150 ms and 2 % loss, &"warning" up to 300 ms or 10 %, &"danger" beyond.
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

## The tooltip's line: "ping 28 ms ±3 (min 25, max 32) · loss 3% · mume.org (TLS)"; "" while not live.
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
