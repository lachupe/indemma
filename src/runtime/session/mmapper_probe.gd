class_name MmapperProbe
extends Node

# Whether MMapper is there, for the start window (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): a bare TCP connect to
# the port of MMapper's frontend endpoint, closed as soon as it is answered. No WebSocket handshake is made, so
# MMapper makes no frontend of it, takes no session and opens no connection to MUME: only "Log in" does that
# (the user's decision of 2026-10-04, "Connect only on Log in"). The client never starts MMapper itself.

## A probe ended: `ready` when something listens on MMapper's port.
signal probed(ready: bool)

## How long a probe waits for the port to answer, in seconds.
const TIMEOUT_S: float = 1.5

## "unknown" before the first probe, then "probing", "ready" or "absent".
var state: String = "unknown"
## The host and port last probed.
var host: String = "127.0.0.1"
var port: int = 4243
## Off in a test run (one that keeps no state of its own): it never touches the port of an MMapper that may be the
## player's own; it only says it is looking.
var enabled: bool = true

var _dialer: TcpDialer = null
var _started_ms: int = 0

func _init() -> void:
	name = "MmapperProbe"
	set_process(false)

## The host and port of a `ws://host:port` address; MumeLink.DEFAULT_URL's where it names none.
static func address_of(url: String) -> Array:
	var rest: String = url.strip_edges()
	for scheme: String in ["ws://", "wss://"]:
		if rest.begins_with(scheme):
			rest = rest.substr(scheme.length())
	rest = rest.get_slice("/", 0)
	var where: String = rest.get_slice(":", 0) if not rest.is_empty() else "127.0.0.1"
	var number: int = int(rest.get_slice(":", 1)) if rest.contains(":") else 4243
	return [where if not where.is_empty() else "127.0.0.1", number if number > 0 else 4243]

## Looks for MMapper at `url`. probed() follows, later or at once where the connect cannot even start.
func probe(url: String) -> void:
	var address: Array = address_of(url)
	host = str(address[0])
	port = int(address[1])
	stop()
	state = "probing"
	if not enabled:
		return
	_dialer = TcpDialer.new(host, port)
	if not _dialer.error.is_empty():
		finish(false)
		return
	_started_ms = Time.get_ticks_msec()
	set_process(true)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.mmapper_probe")
	process_frame_work(_delta)
	FrameBudget.end(&"session.mmapper_probe")

func process_frame_work(_delta: float) -> void:
	if _dialer == null:
		set_process(false)
		return
	_dialer.poll()
	if not _dialer.error.is_empty():
		finish(false)
		return
	var status: StreamPeerTCP.Status = StreamPeerTCP.STATUS_CONNECTING
	if _dialer.tcp != null:
		_dialer.tcp.poll()
		status = _dialer.tcp.get_status()
	match status:
		StreamPeerTCP.STATUS_CONNECTED:
			finish(true)
		StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
			finish(false)
		_:
			if Time.get_ticks_msec() - _started_ms > int(TIMEOUT_S * 1000.0):
				finish(false)

## Ends the probe with its answer: the socket is closed before anything is said on it.
func finish(ready: bool) -> void:
	stop()
	state = "ready" if ready else "absent"
	probed.emit(ready)

func stop() -> void:
	set_process(false)
	if _dialer != null:
		_dialer.cancel()
		_dialer = null
