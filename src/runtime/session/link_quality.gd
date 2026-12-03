class_name LinkQuality
extends Node

# The link to MUME's quality (FEAT.465, FEAT.466; the user, 2026-12-02: "ping, packetloss std dev - what is usually
# printed as link quality ... i'd add packetloss always to the text. Connected 28ms and 3%"; 2026-12-03: "Are there no
# available statically linkable ping libraries? C++?" ... "Ok, do it this way then"): the one owner of the fact
# "link.quality" (docs/contracts/facts.json). LinkStatus only shows it.
#
# Two sources, both only while the link to MUME is connected (live, which LinkStatus sets from the one reading of the
# link, FIX.471):
#
#   - MUME's own answer: every INTERVAL seconds it sends MMapper.Input.Ping {}; MMapper sends GMCP Core.Ping to MUME and
#     answers MMapper.Link.Ping {"rttMs": n} or {"lost": true} (the protocol spec; MMapper keeps MUME's answer from the
#     player's own client). The last WINDOW answers give the number shown, its jitter, min and max.
#   - The network: IcmpProbe (native/mumecore_godot, its own thread; an ICMP echo every PROBE_INTERVAL_MS to MUME's host)
#     gives the loss over the last PROBE_WINDOW echoes, and its round trip. Where the system does not allow ICMP
#     ("not_allowed"), the host is not found ("unresolved") or the extension is not built, loss is n/a.
#
# Until MMapper answers (an older MMapper without Core.Ping never does) the number shown is the probe's round trip, so
# the mark still reads "Connected 28ms and 3%"; with loss n/a "Connected 28ms".
#
# Nothing here runs a program or blocks a frame. The probe is made only for a real link: listen() with a MumeLink that
# is not the OfflineLink stand-in sets make_probe; tests and tools never send an echo unless they hand in a probe.

## Something new was measured, or the samples were forgotten.
signal changed

## Seconds between two MMapper.Input.Ping.
const INTERVAL: float = 5.0
## MUME's answers kept: about a minute at INTERVAL.
const WINDOW: int = 12
## Milliseconds between two ICMP echoes, and the echoes kept: a minute.
const PROBE_INTERVAL_MS: int = 1000
const PROBE_WINDOW: int = 60
## A sample without a reply.
const LOST: float = -1.0
## The native probe's class (native/mumecore_godot/src/icmp_probe.h).
const PROBE_CLASS: StringName = &"IcmpProbe"
## The probe's states, and "missing" where there is no probe.
const PROBE_OK: String = "ok"
const PROBE_NOT_ALLOWED: String = "not_allowed"
const PROBE_UNRESOLVED: String = "unresolved"
const PROBE_MISSING: String = "missing"

## MUME's host, and how the game's own connection goes there ("TLS", "plain", or "" where unknown: an external MMapper).
var host: String = CoreTransport.DEFAULT_HOST
var secure: String = ""
## Whether the link to MUME is connected: only then anything is measured.
var live: bool = false:
	set(value):
		if value == live:
			return
		live = value
		_restart()
## MUME's answers to Core.Ping, oldest first: milliseconds or LOST.
var pings: Array[float] = []
## The ICMP echoes, oldest first: milliseconds or LOST.
var network: Array[float] = []
## Makes the probe: an object with start(host, interval_ms), stop(), take_results() and state() (IcmpProbe, or a test's).
## Empty: no probe.
var make_probe: Callable = Callable()
## The probe while live.
var probe: Object = null
## (package: String, payload: Variant) -> bool: the one sender's (CommandSink.send_package), which the session sets.
var send_package: Callable = Callable()

var _link: MumeLink = null
var _wait: float = 0.0
var _probe_state: String = PROBE_MISSING

func _init() -> void:
	name = "LinkQuality"

## Reads MMapper.Link.Ping from `link` (MMapper.Input.Ping goes through send_package); a real link (not the OfflineLink
## stand-in) gets the native probe.
func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	if link == null:
		return
	PackageRouter.of(link).on(Protocol.MMAPPER_LINK_PING, receive)
	make_probe = Callable() if link is OfflineLink else native_probe

## The native probe, or null where the extension is not loaded.
static func native_probe() -> Object:
	return ClassDB.instantiate(PROBE_CLASS) as Object if ClassDB.class_exists(PROBE_CLASS) else null

## The host for a transport: the built-in core's own MUME address, else MUME's (an external MMapper's is not known here).
func aim(transport: LinkTransport) -> void:
	var core := transport as CoreTransport
	var to_host: String = core.host if core != null else CoreTransport.DEFAULT_HOST
	var to_secure: String = ("TLS" if core.use_tls else "plain") if core != null else ""
	if to_host == host and to_secure == secure:
		return
	host = to_host
	secure = to_secure
	_restart()

## Everything forgotten; while live the probe starts again and Core.Ping is asked at once.
func _restart() -> void:
	_stop_probe()
	pings.clear()
	network.clear()
	_wait = 0.0
	if live and make_probe.is_valid():
		probe = make_probe.call()
		if probe != null:
			probe.call(&"start", host, PROBE_INTERVAL_MS)
	_probe_state = str(probe.call(&"state")) if probe != null else PROBE_MISSING
	changed.emit()

func _stop_probe() -> void:
	if probe != null:
		probe.call(&"stop")
	probe = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_stop_probe()

func _process(delta: float) -> void:
	tick(delta)

## The clock: the probe's results are read, and while live Core.Ping is asked every INTERVAL.
func tick(delta: float) -> void:
	if not live:
		return
	read_probe()
	_wait -= delta
	if _wait <= 0.0:
		_wait = INTERVAL
		if send_package.is_valid():
			send_package.call(Protocol.MMAPPER_INPUT_PING, {})

## The probe's new echoes and its state.
func read_probe() -> void:
	if probe == null:
		return
	var moved: bool = false
	for result: Variant in probe.call(&"take_results"):
		var sample: Dictionary = result if result is Dictionary else {}
		_keep(network, LOST if bool(sample.get("lost", false)) else maxf(float(sample.get("rtt_ms", 0.0)), 0.0), PROBE_WINDOW)
		moved = true
	var state: String = str(probe.call(&"state"))
	if state != _probe_state:
		_probe_state = state
		moved = true
	if moved:
		changed.emit()

## MMapper.Link.Ping: MUME's answer to Core.Ping, {"rttMs": n} or {"lost": true}.
func receive(_package: String, payload: Variant) -> void:
	if not live:
		return
	var fields: Dictionary = payload if payload is Dictionary else {}
	if bool(fields.get("lost", false)):
		take(LOST)
	elif fields.has("rttMs"):
		take(maxf(float(fields["rttMs"]), 0.0))

## One of MUME's answers in; the oldest beyond WINDOW goes.
func take(sample: float) -> void:
	_keep(pings, sample, WINDOW)
	changed.emit()

static func _keep(samples: Array[float], sample: float, window: int) -> void:
	samples.append(sample)
	while samples.size() > window:
		samples.pop_front()

## The probe's state: "ok", "not_allowed", "unresolved", or "missing" with no probe.
func probe_state() -> String:
	return _probe_state

## Whether the loss is known: the probe runs and has echoed.
func loss_known() -> bool:
	return _probe_state == PROBE_OK and not network.is_empty()

## The share of echoes without a reply, in percent.
func loss() -> float:
	return 0.0 if network.is_empty() else 100.0 * float(network.size() - replies(network).size()) / float(network.size())

## Whether anything was measured.
func measured() -> bool:
	return not pings.is_empty() or not network.is_empty()

## The samples the number shown comes from: MUME's answers once MMapper gave one, else the network's.
func shown() -> Array[float]:
	return pings if not pings.is_empty() else network

## The replies' milliseconds of `samples`.
static func replies(samples: Array[float]) -> Array[float]:
	var out: Array[float] = []
	for sample: float in samples:
		if sample >= 0.0:
			out.append(sample)
	return out

static func average(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total: float = 0.0
	for ms: float in values:
		total += ms
	return total / float(values.size())

## The standard deviation (the jitter).
static func deviation(values: Array[float]) -> float:
	if values.size() < 2:
		return 0.0
	var mean: float = average(values)
	var total: float = 0.0
	for ms: float in values:
		total += (ms - mean) * (ms - mean)
	return sqrt(total / float(values.size()))

## "28 ms ±3 (min 25, max 32)".
static func spread(values: Array[float]) -> String:
	return "%d ms ±%d (min %d, max %d)" % [roundi(average(values)), roundi(deviation(values)), roundi(values.min()),
		roundi(values.max())]

## The short words for the mark: "28ms and 3%", "28ms" with loss n/a; "" before the first sample.
func short() -> String:
	var source: Array[float] = shown()
	if source.is_empty():
		return ""
	var got: Array[float] = replies(source)
	var said: String = "no reply" if got.is_empty() else "%dms" % roundi(average(got))
	return said + (" and %d%%" % roundi(loss()) if loss_known() else "")

## The colour band: &"good" under 150 ms and 2 % loss, &"warning" up to 300 ms or 10 %, &"danger" beyond (loss n/a
## counts as none).
func band() -> StringName:
	var got: Array[float] = replies(shown())
	if got.is_empty():
		return &"danger"
	var ms: float = average(got)
	var lost: float = loss() if loss_known() else 0.0
	if ms < 150.0 and lost < 2.0:
		return &"good"
	if ms <= 300.0 and lost <= 10.0:
		return &"warning"
	return &"danger"

## Why loss is n/a, "" where it is not.
func loss_missing() -> String:
	match _probe_state:
		PROBE_NOT_ALLOWED:
			return "loss n/a: this system does not allow ping"
		PROBE_UNRESOLVED:
			return "loss n/a: %s not found" % host
		PROBE_MISSING:
			return "loss n/a: no ping probe in this build"
	return ""

## The tooltip's line: "MUME 28 ms ±3 (min 25, max 32) · network 26 ms · loss 3% · mume.org (TLS)"; "" while not live.
func line() -> String:
	if not live:
		return ""
	var parts: PackedStringArray = []
	if not pings.is_empty():
		var mume: Array[float] = replies(pings)
		parts.append("MUME " + spread(mume) if not mume.is_empty() else "MUME: no answer")
	var net: Array[float] = replies(network)
	if not net.is_empty():
		parts.append("network " + (spread(net) if pings.is_empty() else "%d ms" % roundi(average(net))))
	if not measured():
		parts.append("measuring")
	var why: String = loss_missing()
	if not why.is_empty():
		parts.append(why)
	elif not network.is_empty():
		parts.append("loss %d%%" % roundi(loss()))
	parts.append(host + (" (%s)" % secure if not secure.is_empty() else ""))
	return " · ".join(parts)
