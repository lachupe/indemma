class_name CoreTransport
extends LinkTransport

# MMapper's core inside the game (ADR 0170; native/README.md, "The MMapper core"): a MumeCoreGodot node (the GDExtension
# native/mumecore_godot.gdextension) under the link, and this transport's own connection to MUME, a StreamPeerTCP with
# StreamPeerTLS over it. Each package the core returns is the frame MMapper's WebSocket would send (`name`, `json`), and
# goes to MumeLink.receive_package(): the same parse, dispatch and router as the WebSocket's.
#
# The link is "connected" while MUME's stream is wanted: open() makes the core (once a process), subscribes (the link's
# handshake, which replays the session so far) and connects to MUME (`host`:`port`, TLS unless `use_tls` is false;
# MMapper's defaults, mume.org 4242 with TLS required). MUME closing, or the stream failing before it opened, is told to
# the core (disconnected() / connection_failed()), its last packages (Session.State `upstream` "disconnected") are
# delivered, and the link goes "disconnected" with the reason: the start window's Log in, or Game > MMapper link, opens
# it again on the same core, which connects afresh (MMapper's CORE-BACKEND.md, "Reconnecting").
#
# One thread: everything happens in poll() on the main thread (each frame: the stream's status and bytes in, the core's
# clock (`clock`, a SessionClock), its bytes out, its close request, its packages). Nothing blocks.
#
# The edge's limits are LinkLimits' (ADR 0223, FIX.824): at most MUD_BYTES_PER_FRAME read from MUME a frame, and none
# while more than QUEUE_LOW packages wait (MUME's TCP holds the rest); the core's packages wait in `_waiting` and go to
# the link at most a frame's budget at a time, in order; above QUEUE_CAP the oldest that is not essential is dropped and
# counted. Closing delivers what waits.
#
# Where the library does not load (not built, another OS, the web export) open() says why as the link's last_error and
# the link stays "disconnected"; nothing is printed and nothing falls back on its own (LinkChoice chooses at start).
#
# The position sync (FEAT.414, ADR 0176): use_map() writes the game's map for the core (SyncMap, on a worker) and
# loads it into the core once written and the core is made (load_sync_map()); MMapper.Map.Position then carries `sync`.
# `sync_state` says where that stands: "" (no map given), "writing", "loaded", or why not.
#
# A core fault (FIX.823, ADR 0223): no exception leaves the native core; one that would have becomes a fault, which
# MumeCoreGodot keeps (take_fault()) while it refuses MUME's bytes. pump() reads it each frame and closes MUME's stream
# with it as the link's last_error ("the embedded core failed (feed_from_mud: ...)"); the game goes on, and opening the
# link again connects afresh on the same core. What the core merely ignored (an unknown telnet option, a corrupt MCCP
# stream: it says why in its own log) closes nothing.
#
# The test seam: `connect_to_mume` false opens no socket; feed_from_mud() is what a socket read would pass, mud_closed()
# what MUME closing it would do, what the core writes to MUME collects in `written`, and `tap` sees each package the link
# is given, as the WebSocket would have carried it.

const LIBRARY: String = "res://native/mumecore_godot.gdextension"
const NATIVE_CLASS: StringName = &"MumeCoreGodot"
## Another .gdextension to load instead of LIBRARY (the test hook NativeLoader gives every native library).
const LIBRARY_ENV: String = "INDEMMA_CORE_LIBRARY"
const DEFAULT_HOST: String = "mume.org"
const DEFAULT_PORT: int = 4242

var host: String = DEFAULT_HOST
var port: int = DEFAULT_PORT
var use_tls: bool = true
## The TLS options for MUME's certificate; null is TLSOptions.client() (the system's roots). A check against a fake MUME
## passes TLSOptions.client_unsafe() for its self-signed certificate.
var tls_options: TLSOptions = null
## False: open() makes and subscribes the core but opens no socket (the test seam above).
var connect_to_mume: bool = true
## What the core wrote to MUME while no socket was open (the test seam).
var written := PackedByteArray()
## (package: String, body: String): each package as it goes to the link (the test seam); unset in the game.
var tap: Callable

## The core's clock (tick()): the session's one clock, which a test freezes and moves (SessionClock.set_to(), advance()).
var clock := SessionClock.new()
## The MumeCoreGodot node (a Node of the native class; called by name, since the class is not there without the library).
var core: Node = null
var _active: bool = false
var _dialer: TcpDialer = null
var _tcp: StreamPeerTCP = null
var _tls: StreamPeerTLS = null
## Whether the core was told connected() for the current stream.
var _mud_open: bool = false
## Whether the library reports core faults (take_fault(); an older libmumecore_godot.so has none).
var _reports_faults: bool = false
## The position sync's map: "" none given, "writing", "loaded", else why it is not loaded.
var sync_state: String = ""
## The map's file being written (SyncMap.Job), or written and not yet loaded into the core (`_sync_path`).
var _sync_job: SyncMap.Job = null
var _sync_path: String = ""
## The core's packages not yet given to the link, [name, body] in order, from `_head` on (LinkLimits' frame budget).
var _waiting: Array[Array] = []
var _head: int = 0

func _init() -> void:
	kind = "embedded"

## "" where the library is loaded (now or before), else why not.
static func library_missing() -> String:
	return NativeLoader.load_library(LIBRARY, NATIVE_CLASS, LIBRARY_ENV)

func unavailable() -> String:
	if OS.has_feature("web"):
		return "the web export cannot load a native library"
	var missing: String = library_missing()
	return "" if missing.is_empty() else "the embedded core is not there: " + missing

func peer_name() -> String:
	return "MUME"

func target(_url: String) -> String:
	return "the embedded MMapper core, MUME at %s:%d (%s)" % [host, port, "TLS" if use_tls else "plain telnet"]

func open(_url: String) -> void:
	if not _make_core():
		link.transport_closed(link.last_error)
		return
	_drop_stream()
	_discard()
	_active = true
	link.transport_opened()
	pump()
	if not connect_to_mume or not _active:
		return
	_dialer = TcpDialer.new(host, port)
	if not _dialer.error.is_empty():
		_ended(_dialer.error)

## Closes MUME's stream; the core stays, and what it says about the close is not delivered (a closed link delivers
## nothing more, as a closed WebSocket does).
func close() -> void:
	_active = false
	if _mud_open and core != null:
		core.call(&"disconnected")
	_drop_stream()
	_discard()

func is_open() -> bool:
	return core != null and _active

## Whether MUME's stream is open (the core was told connected()).
func mud_open() -> bool:
	return _mud_open

## The game's map, for the core's position sync: written on a worker, loaded into the core when both are there.
func use_map(map: MapCatalogue) -> void:
	if _sync_job != null:
		_sync_job.finish()
	_sync_job = SyncMap.Job.new(map) if map != null else null
	_sync_path = ""
	sync_state = "writing" if map != null else ""

## The map's file into the core, once written and the core is made; true while it is still being written.
func take_sync_map() -> bool:
	if _sync_job != null:
		if not _sync_job.done():
			return true
		if not _sync_job.error.is_empty():
			sync_state = _sync_job.error
			_sync_job = null
			return false
		_sync_path = _sync_job.path
		_sync_job = null
	if _sync_path.is_empty() or core == null:
		return false
	var why: String = str(core.call(&"load_sync_map", ProjectSettings.globalize_path(_sync_path)))
	sync_state = "loaded" if why.is_empty() else why
	_sync_path = ""
	return false

func send(package: String, payload: Variant) -> void:
	if core == null:
		return
	core.call(&"send_from_frontend", package, "" if payload == null else JSON.stringify(payload))

func poll() -> void:
	if _sync_job != null or not _sync_path.is_empty():
		take_sync_map()
	if core == null or not _active:
		return
	_poll_stream()
	if _active:
		pump()

## What a socket read would pass: the core is told connected() first (the test seam).
func feed_from_mud(bytes: PackedByteArray) -> void:
	if core == null:
		return
	if not _mud_open:
		_mud_open = true
		core.call(&"connected")
	core.call(&"feed_from_mud", bytes)

## What MUME closing the stream would do (the test seam): `why` as the link's last_error.
func mud_closed(why: String) -> void:
	if core != null and _active:
		_ended(why)

## The core's side of a frame: its clock, its bytes to MUME, its close request and its packages.
func pump() -> void:
	if core == null:
		return
	core.call(&"tick", clock.msec())
	var out: PackedByteArray = core.call(&"take_to_mud")
	if not out.is_empty() and _mud_open:
		var peer: StreamPeer = _peer()
		if peer == null:
			written.append_array(out)
		else:
			var sent: Error = peer.put_data(out)
			if sent != OK:
				_ended("the write to MUME failed (error %d)" % sent)
				return
	if _reports_faults:
		var fault: String = str(core.call(&"take_fault"))
		if not fault.is_empty():
			_ended("the embedded core failed (%s)" % fault)
			return
	if bool(core.call(&"take_close_request")):
		_ended("")
		return
	_deliver(true)

func _make_core() -> bool:
	if core != null:
		return true
	var missing: String = unavailable()
	if not missing.is_empty():
		link.last_error = missing
		return false
	core = ClassDB.instantiate(NATIVE_CLASS) as Node
	if core == null or not bool(core.call(&"is_core")):
		link.last_error = "the embedded core could not be made (one per process)"
		if core != null:
			core.free()
		core = null
		return false
	core.name = "MumeCoreGodot"
	_reports_faults = core.has_method(&"take_fault")
	link.add_child(core)
	take_sync_map()
	return true

## The test seam: `package` with the JSON text `body` waits as if the core had made it.
func hold(package: String, body: String) -> void:
	_waiting.append([package, body])

## How many of the core's packages wait for a frame.
func waiting() -> int:
	return _waiting.size() - _head

## The core's packages to the link, while it is open (a reader may close it on one: the rest are not for it): those
## the core made since the last call join the queue, then a frame's budget of it goes (`budget`), or all of it.
func _deliver(budget: bool) -> void:
	for pair: Array in core.call(&"take_packages"):
		_waiting.append([str(pair[0]), str(pair[1])])
	_bound_queue()
	var taken: int = 0
	var bytes: int = 0
	while _head < _waiting.size():
		if not _active:
			return
		if budget and taken > 0 and (taken >= LinkLimits.PACKAGES_PER_FRAME or bytes >= LinkLimits.BYTES_PER_FRAME):
			break
		var pair: Array = _waiting[_head]
		_waiting[_head] = []
		_head += 1
		taken += 1
		bytes += str(pair[1]).length()
		if tap.is_valid():
			tap.call(pair[0], pair[1])
		link.receive_package(pair[0], pair[1])
	if _head >= _waiting.size():
		_waiting.clear()
		_head = 0
	elif _head > LinkLimits.PACKAGES_PER_FRAME * 4:
		_waiting = _waiting.slice(_head)
		_head = 0

## Above LinkLimits.QUEUE_CAP, the oldest waiting packages that are not essential are dropped and counted (then the
## oldest of any, which only a flood of state packages reaches).
func _bound_queue() -> void:
	var over: int = waiting() - LinkLimits.QUEUE_CAP
	if over <= 0:
		return
	var kept: Array[Array] = []
	var dropped: int = 0
	for index: int in range(_head, _waiting.size()):
		var pair: Array = _waiting[index]
		if dropped < over and not LinkLimits.essential(pair[0]):
			dropped += 1
			continue
		kept.append(pair)
	if kept.size() > LinkLimits.QUEUE_CAP:
		dropped += kept.size() - LinkLimits.QUEUE_CAP
		kept = kept.slice(kept.size() - LinkLimits.QUEUE_CAP)
	_waiting = kept
	_head = 0
	if link != null:
		link.decoder.drop(ProtocolDecoder.DROP_FLOOD, "%d packages over the queue's %d" % [dropped, LinkLimits.QUEUE_CAP], dropped)

## Whatever the core holds from before this open: dropped.
func _discard() -> void:
	if core != null:
		core.call(&"take_to_mud")
		core.call(&"take_close_request")
		core.call(&"take_packages")
		if _reports_faults:
			core.call(&"take_fault")
	_waiting.clear()
	_head = 0

## MUME's stream ended (`why`, "" where the core closed it): the core is told, its last packages go out, and the link
## goes "disconnected" unless a reader closed it on them.
func _ended(why: String) -> void:
	if core != null:
		if _mud_open:
			core.call(&"disconnected")
		else:
			core.call(&"connection_failed", why if not why.is_empty() else "closed")
	_drop_stream()
	link.last_error = why if not why.is_empty() else "MUME closed the connection"
	core.call(&"tick", clock.msec())
	_deliver(false)
	if _active:
		_active = false
		link.transport_closed(link.last_error)

## The stream's status into the core (connected / disconnected / failed) and its bytes into feed_from_mud().
func _poll_stream() -> void:
	if _tcp == null and _dialer != null:
		_dialer.poll()
		if not _dialer.error.is_empty():
			_ended(_dialer.error)
			return
		_tcp = _dialer.tcp
	if _tcp == null:
		return
	_tcp.poll()
	var tcp_status: StreamPeerTCP.Status = _tcp.get_status()
	if tcp_status == StreamPeerTCP.STATUS_ERROR:
		_ended("the connection to %s:%d failed" % [host, port])
		return
	if tcp_status == StreamPeerTCP.STATUS_CONNECTING:
		return
	if tcp_status == StreamPeerTCP.STATUS_NONE:
		_ended("MUME closed the connection")
		return
	if use_tls and _tls == null:
		_tls = StreamPeerTLS.new()
		var started: Error = _tls.connect_to_stream(_tcp, host, tls_options)
		if started != OK:
			_ended("TLS to %s could not start (error %d)" % [host, started])
			return
	if _tls != null:
		_tls.poll()
		match _tls.get_status():
			StreamPeerTLS.STATUS_HANDSHAKING:
				return
			StreamPeerTLS.STATUS_ERROR, StreamPeerTLS.STATUS_ERROR_HOSTNAME_MISMATCH:
				_ended("the TLS connection to %s broke" % host if _mud_open else "the TLS handshake with %s failed" % host)
				return
			StreamPeerTLS.STATUS_DISCONNECTED:
				_ended("MUME closed the connection" if _mud_open else "the TLS handshake with %s failed" % host)
				return
	if not _mud_open:
		_mud_open = true
		core.call(&"connected")
	if waiting() > LinkLimits.QUEUE_LOW:
		return   # the readers are behind: MUME's bytes wait in the socket
	var peer: StreamPeer = _peer()
	var available: int = mini(peer.get_available_bytes(), LinkLimits.MUD_BYTES_PER_FRAME)
	if available > 0:
		var got: Array = peer.get_partial_data(available)
		if int(got[0]) != OK:
			_ended("the read from MUME failed (error %d)" % int(got[0]))
			return
		core.call(&"feed_from_mud", got[1] as PackedByteArray)

func _peer() -> StreamPeer:
	if _tls != null:
		return _tls
	return _tcp

func _drop_stream() -> void:
	if _tls != null:
		_tls.disconnect_from_stream()
	if _dialer != null:
		_dialer.cancel()
	_dialer = null
	_tls = null
	_tcp = null
	_mud_open = false
