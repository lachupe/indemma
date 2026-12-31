class_name CoreTransport
extends LinkTransport

const LIBRARY: String = "res://native/mumecore_godot.gdextension"
const NATIVE_CLASS: StringName = &"MumeCoreGodot"
const LIBRARY_ENV: String = "INDEMMA_CORE_LIBRARY"
const DEFAULT_HOST: String = "mume.org"
const DEFAULT_PORT: int = 4242

var host: String = DEFAULT_HOST
var port: int = DEFAULT_PORT
var use_tls: bool = true
var tls_options: TLSOptions = null
var connect_to_mume: bool = true
var written := PackedByteArray()
var tap: Callable
var clock := SessionClock.new()
var sync_state: String = ""

var _link_thread: LinkThread = null
var _active: bool = false
var _keeps_wire: bool = false
var _generation: int = 0
var _sync_job: SyncMap.Job = null
var _sync_path: String = ""
var _sync_map: MapCatalogue = null
var _sync_asked: String = ""
var _sync_number: int = 0
var _sync_rewritten: bool = false

func _init() -> void:
	kind = "embedded"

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
	var missing: String = unavailable()
	if not missing.is_empty():
		link.last_error = missing
		link.transport_closed(missing)
		return
	if _link_thread == null:
		_link_thread = LinkThread.new(clock)
		_link_thread.start()
		_link_thread.ask(LinkThread.Ask.KEEP_WIRE, [_keeps_wire])
	_link_thread.ask(LinkThread.Ask.CLOCK, [clock])
	_link_thread.purge()
	_generation += 1
	_active = true
	_link_thread.ask(LinkThread.Ask.OPEN, [_generation, host, port, use_tls, tls_options, connect_to_mume])
	_poll_sync()
	link.transport_opened()

func close() -> void:
	_active = false
	if _link_thread != null:
		_link_thread.ask(LinkThread.Ask.CLOSE)
		_link_thread.purge()

func release() -> void:
	close()
	use_map(null)
	if _link_thread != null:
		_link_thread.stop()
		_link_thread = null

func is_open() -> bool:
	return _active

func use_map(map: MapCatalogue) -> void:
	_sync_map = map
	_sync_rewritten = false
	_write_sync()

func _write_sync() -> void:
	if _sync_job != null:
		_sync_job.finish()
	_sync_job = SyncMap.Job.new(_sync_map) if _sync_map != null else null
	_sync_path = ""
	_sync_asked = ""
	_sync_number += 1
	sync_state = "writing" if _sync_map != null else ""

func load_sync(path: String) -> void:
	_sync_path = path

func _sync_answered(state: String, number: int) -> void:
	if number != _sync_number or _sync_asked.is_empty():
		return
	var path: String = _sync_asked
	_sync_asked = ""
	sync_state = state
	if state == "loaded":
		SyncMap.loaded(path, int(clock.wall()))
	elif not _sync_rewritten:
		_sync_rewritten = true
		DirAccess.remove_absolute(path)
		_write_sync()

func send(package: String, payload: Variant) -> bool:
	if _link_thread == null or not _active:
		return false
	_link_thread.ask(LinkThread.Ask.SEND, [package, "" if payload == null else JSON.stringify(payload), DelayMeter.note_leaving()])
	return true

func keep_wire(on: bool) -> void:
	_keeps_wire = on
	if _link_thread != null:
		_link_thread.ask(LinkThread.Ask.KEEP_WIRE, [on])

func no_wire() -> String:
	var missing: String = unavailable()
	if not missing.is_empty():
		return missing
	return "" if ClassDB.class_has_method(NATIVE_CLASS, &"take_from_mud") else "the built core is older than the game: it does not give MUME's bytes"

func poll() -> void:
	_poll_sync()
	if _link_thread != null:
		_deliver(true)

func feed_from_mud(bytes: PackedByteArray) -> void:
	if _link_thread != null:
		_link_thread.ask(LinkThread.Ask.FEED, [bytes])

func mud_closed(why: String) -> void:
	if _link_thread != null and _active:
		_link_thread.ask(LinkThread.Ask.MUD_CLOSED, [why])

func hold(package: String, body: String) -> void:
	if _link_thread != null:
		_link_thread.ask(LinkThread.Ask.HOLD, [package, body])

func settle() -> void:
	if _link_thread != null:
		_link_thread.flush()

func flush() -> void:
	if _link_thread == null:
		return
	_link_thread.flush()
	_poll_sync()
	_deliver(false)

func waiting() -> int:
	return _link_thread.waiting() if _link_thread != null else 0

func call_core(method: StringName, args: Array = []) -> Variant:
	return _link_thread.call_core(method, args) if _link_thread != null else null

func has_core() -> bool:
	return call_core(&"is_core") == true

func core_id() -> int:
	var id: Variant = call_core(&"get_instance_id")
	return int(id) if id != null else 0

func _poll_sync() -> void:
	if _sync_job != null:
		if not _sync_job.done():
			return
		if not _sync_job.error.is_empty():
			sync_state = _sync_job.error
			_sync_job = null
			return
		load_sync(_sync_job.path)
		_sync_job = null
	if _sync_path.is_empty() or _link_thread == null:
		return
	_link_thread.ask(LinkThread.Ask.SYNC, [_sync_path, _sync_number])
	_sync_asked = _sync_path
	_sync_path = ""

func _deliver(budget: bool) -> void:
	var dropped: int = _link_thread.take_dropped()
	if dropped > 0 and link != null:
		link.decoder.drop(ProtocolDecoder.DROP_FLOOD, "%d packages over the queue's %d" % [dropped, LinkLimits.QUEUE_CAP], dropped)
	FrameBudget.begin(&"session.take")
	var taken: Array[Array] = _link_thread.take(_generation, budget)
	FrameBudget.end(&"session.take")
	for told: Array in taken:
		match int(told[0]):
			LinkThread.Told.PACKAGE:
				if not _active or link == null:
					continue
				if tap.is_valid():
					tap.call(told[2], told[3])
				link.origin = told[5]
				link.read_at = int(told[4])
				link.receive_package(str(told[2]), str(told[3]))
				link.origin = {}
				link.read_at = -1
			LinkThread.Told.ENDING:
				if _active and link != null:
					link.last_error = str(told[2])
			LinkThread.Told.CLOSED:
				if link != null:
					link.last_error = str(told[2])
				if _active:
					_active = false
					link.transport_closed(str(told[2]))
			LinkThread.Told.SYNC:
				_sync_answered(str(told[2]), int(told[3]))
			LinkThread.Told.READ:
				if _active and link != null:
					link.wire_read.emit(int(told[2]), int(told[3]), int(told[4]), float(told[5]))
			LinkThread.Told.WIRE:
				if _active and link != null:
					link.wire_passed.emit(str(told[2]), int(told[3]), told[4] as PackedByteArray)
			LinkThread.Told.SENT:
				DelayMeter.note_left(int(told[2]), int(told[3]))
			LinkThread.Told.WRITTEN:
				written.append_array(told[2] as PackedByteArray)
	if budget and _active and _link_thread.waiting() > 0:
		DelayMeter.note_backlog()
