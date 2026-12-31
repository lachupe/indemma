class_name LinkThread
extends RefCounted

enum Ask { OPEN, CLOSE, SEND, SYNC, FEED, MUD_CLOSED, HOLD, CALL, FENCE, KEEP_WIRE, CLOCK }
enum Told { PACKAGE, ENDING, CLOSED, SYNC, WRITTEN, WIRE, READ, SENT }

const IDLE_USEC: int = 1000

var clock: SessionClock = null

var _thread: Thread = null
var _mutex := Mutex.new()
var _wake := Semaphore.new()
var _fenced := Semaphore.new()
var _asks: Array[Array] = []
var _told: Array[Array] = []
var _head: int = 0
var _packages: int = 0
var _dropped: int = 0
var _stopping: bool = false

var _core: Node = null
var _generation: int = 0
var _active: bool = false
var _host: String = ""
var _port: int = 0
var _use_tls: bool = true
var _tls_options: TLSOptions = null
var _dialer: TcpDialer = null
var _tcp: StreamPeerTCP = null
var _tls: StreamPeerTLS = null
var _mud_open: bool = false
var _write_error: Error = OK
var _reports_faults: bool = false
var _read_at: int = -1
var _sync_path: String = ""
var _sync_number: int = 0
var _keeps_wire: bool = false
var _knows_places: bool = false
var _passed: Dictionary[String, int] = {}

func _init(session_clock: SessionClock) -> void:
	clock = session_clock

func running() -> bool:
	return _thread != null

func start() -> void:
	if _thread != null:
		return
	_stopping = false
	_thread = Thread.new()
	_thread.start(_run)

func stop() -> void:
	if _thread == null:
		return
	_mutex.lock()
	_stopping = true
	_mutex.unlock()
	_wake.post()
	_thread.wait_to_finish()
	_thread = null

func ask(what: Ask, args: Array = []) -> void:
	var entry: Array = [what]
	entry.append_array(args)
	_mutex.lock()
	_asks.append(entry)
	_mutex.unlock()
	_wake.post()

func flush() -> void:
	if _thread == null:
		return
	ask(Ask.FENCE)
	_fenced.wait()

func call_core(method: StringName, args: Array = []) -> Variant:
	var answer: Array = []
	ask(Ask.CALL, [method, args, answer])
	flush()
	return answer[0] if not answer.is_empty() else null

func take(generation: int, budget: bool) -> Array[Array]:
	var taken: Array[Array] = []
	var packages: int = 0
	var bytes: int = 0
	_mutex.lock()
	while _head < _told.size():
		var told: Array = _told[_head]
		var is_package: bool = int(told[0]) == Told.PACKAGE
		if is_package and budget and packages > 0 \
				and (packages >= LinkLimits.PACKAGES_PER_FRAME or bytes >= LinkLimits.BYTES_PER_FRAME):
			break
		_told[_head] = []
		_head += 1
		if is_package:
			_packages -= 1
		if int(told[1]) >= 0 and int(told[1]) != generation:
			continue
		if is_package:
			packages += 1
			bytes += str(told[3]).length()
		taken.append(told)
	_compact()
	_mutex.unlock()
	return taken

func waiting() -> int:
	_mutex.lock()
	var count: int = _packages
	_mutex.unlock()
	return count

func take_dropped() -> int:
	_mutex.lock()
	var count: int = _dropped
	_dropped = 0
	_mutex.unlock()
	return count

func purge() -> void:
	_mutex.lock()
	_told.clear()
	_head = 0
	_packages = 0
	_mutex.unlock()

func _compact() -> void:
	if _head >= _told.size():
		_told.clear()
		_head = 0
	elif _head > LinkLimits.PACKAGES_PER_FRAME * 4:
		_told = _told.slice(_head)
		_head = 0

func _run() -> void:
	while true:
		while _wake.try_wait():
			pass
		_mutex.lock()
		var asks: Array[Array] = _asks
		_asks = []
		var stopping: bool = _stopping
		_mutex.unlock()
		for entry: Array in asks:
			_handle(entry)
		if stopping:
			_finish()
			return
		var read: bool = false
		if _active and _core != null:
			read = _poll_stream()
			if _active:
				_pump()
		for entry: Array in asks:
			if int(entry[0]) == Ask.FENCE:
				_fenced.post()
		if not _active:
			_wake.wait()
		elif not read and asks.is_empty():
			WorkerPause.usec(IDLE_USEC)

func _handle(entry: Array) -> void:
	match int(entry[0]):
		Ask.CLOCK:
			clock = entry[1] as SessionClock
		Ask.OPEN:
			_open(int(entry[1]), str(entry[2]), int(entry[3]), bool(entry[4]), entry[5] as TLSOptions, bool(entry[6]))
		Ask.CLOSE:
			_active = false
			if _mud_open and _core != null:
				_core.call(&"disconnected")
			_drop_stream()
			_discard()
		Ask.SEND:
			if _core != null and _active:
				_core.call(&"send_from_frontend", str(entry[1]), str(entry[2]))
				if _write_to_mud() and int(entry[3]) >= 0:
					_tell([Told.SENT, _generation, int(entry[3]), clock.usec()])
		Ask.KEEP_WIRE:
			_keep_wire(bool(entry[1]))
		Ask.SYNC:
			_sync_path = str(entry[1])
			_sync_number = int(entry[2])
			_load_sync()
		Ask.FEED:
			if _core != null and _active:
				if not _mud_open:
					_mud_open = true
					_core.call(&"connected")
				_feed(entry[1] as PackedByteArray)
		Ask.MUD_CLOSED:
			if _core != null and _active:
				_ended(str(entry[1]))
		Ask.HOLD:
			_queue([Told.PACKAGE, _generation, str(entry[1]), str(entry[2]), clock.usec(), {}])
		Ask.CALL:
			var answer: Array = entry[3]
			answer.append(_core.callv(entry[1] as StringName, entry[2] as Array) if _core != null else null)

func _open(generation: int, host: String, port: int, use_tls: bool, tls_options: TLSOptions, connect: bool) -> void:
	_generation = generation
	_host = host
	_port = port
	_use_tls = use_tls
	_tls_options = tls_options
	if _core != null:
		if _core.has_method(&"begin_stream"):
			_core.call(&"begin_stream")
		else:
			_take_fault()
	var missing: String = _make_core()
	if not missing.is_empty():
		_active = false
		_tell([Told.CLOSED, _generation, missing])
		return
	_drop_stream()
	_discard()
	_passed.clear()
	_active = true
	if not connect:
		return
	_dialer = TcpDialer.new(_host, _port)
	if not _dialer.error.is_empty():
		_ended(_dialer.error)

func _make_core() -> String:
	if _core != null:
		return ""
	_core = ClassDB.instantiate(CoreTransport.NATIVE_CLASS) as Node
	if _core == null or not bool(_core.call(&"is_core")):
		if _core != null:
			_core.free()
		_core = null
		return "the embedded core could not be made (one per process)"
	_reports_faults = _core.has_method(&"take_fault")
	_keep_wire(_keeps_wire)
	_load_sync()
	return ""

func _load_sync() -> void:
	if _sync_path.is_empty() or _core == null:
		return
	var why: String = str(_core.call(&"load_sync_map", ProjectSettings.globalize_path(_sync_path)))
	_tell([Told.SYNC, -1, "loaded" if why.is_empty() else why, _sync_number])
	_sync_path = ""

func _discard() -> void:
	if _core == null:
		return
	_core.call(&"take_to_mud")
	_core.call(&"take_close_request")
	_core.call(&"take_packages")
	if _keeps_wire:
		_core.call(&"take_from_mud")

func _take_fault() -> String:
	return str(_core.call(&"take_fault")) if _reports_faults else ""

func _pump() -> void:
	_core.call(&"tick", clock.msec())
	_write_to_mud()
	if _write_error != OK:
		_ended("the write to MUME failed (error %d)" % _write_error)
		return
	var fault: String = _take_fault()
	if not fault.is_empty():
		_ended("the embedded core failed (%s)" % fault)
		return
	if bool(_core.call(&"take_close_request")):
		_ended("")
		return
	_take_packages()

func _take_packages() -> void:
	var made: Array = _core.call(&"take_packages")
	var at: int = _read_at if _read_at >= 0 else clock.usec()
	_read_at = -1
	if made.is_empty():
		return
	var wall: float = clock.wall()
	for pair: Array in made:
		var origin: Dictionary = pair[2] if pair.size() > 2 else {}
		if not origin.is_empty():
			origin["t"] = wall
		_queue([Told.PACKAGE, _generation, str(pair[0]), str(pair[1]), at, origin])

func _write_to_mud() -> bool:
	if not _mud_open:
		return false
	var out: PackedByteArray = _core.call(&"take_to_mud")
	if out.is_empty():
		return false
	var peer: StreamPeer = _peer()
	if peer == null:
		_tell([Told.WRITTEN, _generation, out])
	elif _write_error == OK:
		_write_error = peer.put_data(out)
	if _keeps_wire and _write_error == OK:
		_note_wire(MumeLink.TO_MUME, _passed.get(MumeLink.TO_MUME, 0), out)
	return peer != null and _write_error == OK

func _ended(why: String) -> void:
	if _mud_open:
		_core.call(&"disconnected")
	else:
		_core.call(&"connection_failed", why if not why.is_empty() else "closed")
	_drop_stream()
	_core.call(&"tick", clock.msec())
	why = _fault_or(why if not why.is_empty() else "MUME closed the connection")
	_tell([Told.ENDING, _generation, why])
	_take_packages()
	why = _fault_or(why)
	_active = false
	_tell([Told.CLOSED, _generation, why])

func _fault_or(why: String) -> String:
	var fault: String = _take_fault()
	return why if fault.is_empty() else "the embedded core failed (%s)" % fault

func _tell(told: Array) -> void:
	_mutex.lock()
	_told.append(told)
	_mutex.unlock()

func _queue(told: Array) -> void:
	_mutex.lock()
	_told.append(told)
	_packages += 1
	if _packages > LinkLimits.QUEUE_CAP:
		_bound()
	_mutex.unlock()

func _bound() -> void:
	var over: int = _packages - LinkLimits.QUEUE_CAP
	var kept: Array[Array] = []
	var dropped: int = 0
	for index: int in range(_head, _told.size()):
		var told: Array = _told[index]
		if dropped < over and int(told[0]) == Told.PACKAGE and not LinkLimits.essential(str(told[2])):
			dropped += 1
			continue
		kept.append(told)
	var left: int = _packages - dropped
	var index: int = 0
	while left > LinkLimits.QUEUE_CAP and index < kept.size():
		if int(kept[index][0]) == Told.PACKAGE:
			kept.remove_at(index)
			dropped += 1
			left -= 1
		else:
			index += 1
	_told = kept
	_head = 0
	_packages = left
	_dropped += dropped

func _poll_stream() -> bool:
	if _tcp == null and _dialer != null:
		_dialer.poll()
		if not _dialer.error.is_empty():
			_ended(_dialer.error)
			return false
		_tcp = _dialer.tcp
	if _tcp == null:
		return false
	_tcp.poll()
	var tcp_status: StreamPeerTCP.Status = _tcp.get_status()
	if tcp_status == StreamPeerTCP.STATUS_ERROR:
		_ended("the connection to %s:%d failed" % [_host, _port])
		return false
	if tcp_status == StreamPeerTCP.STATUS_CONNECTING:
		return false
	if tcp_status == StreamPeerTCP.STATUS_NONE:
		_ended("MUME closed the connection")
		return false
	if _use_tls and _tls == null:
		_tls = StreamPeerTLS.new()
		var started: Error = _tls.connect_to_stream(_tcp, _host, _tls_options)
		if started != OK:
			_ended("TLS to %s could not start (error %d)" % [_host, started])
			return false
	if _tls != null:
		_tls.poll()
		match _tls.get_status():
			StreamPeerTLS.STATUS_HANDSHAKING:
				return false
			StreamPeerTLS.STATUS_ERROR, StreamPeerTLS.STATUS_ERROR_HOSTNAME_MISMATCH:
				_ended("the TLS connection to %s broke" % _host if _mud_open else "the TLS handshake with %s failed" % _host)
				return false
			StreamPeerTLS.STATUS_DISCONNECTED:
				_ended("MUME closed the connection" if _mud_open else "the TLS handshake with %s failed" % _host)
				return false
	if not _mud_open:
		_mud_open = true
		_tcp.set_no_delay(true)
		_core.call(&"connected")
	if waiting() > LinkLimits.QUEUE_LOW:
		return false
	var peer: StreamPeer = _peer()
	var available: int = mini(peer.get_available_bytes(), LinkLimits.MUD_BYTES_PER_READ)
	if available <= 0:
		return false
	var got: Array = peer.get_partial_data(available)
	if int(got[0]) != OK:
		_ended("the read from MUME failed (error %d)" % int(got[0]))
		return false
	_feed(got[1] as PackedByteArray)
	return true

func _feed(bytes: PackedByteArray) -> void:
	_read_at = clock.usec()
	var came: float = clock.wall()
	_core.call(&"feed_from_mud", bytes)
	if not _keeps_wire:
		return
	var at: int = int(_core.call(&"from_mud_at")) if _knows_places else int(_passed.get(MumeLink.FROM_MUME, 0))
	var unpacked: PackedByteArray = _core.call(&"take_from_mud")
	_tell([Told.READ, _generation, at, unpacked.size(), bytes.size(), came])
	_note_wire(MumeLink.FROM_MUME, at, unpacked)

func _keep_wire(on: bool) -> void:
	if on != _keeps_wire:
		_passed.clear()
	_keeps_wire = on and ClassDB.class_has_method(CoreTransport.NATIVE_CLASS, &"take_from_mud")
	_knows_places = ClassDB.class_has_method(CoreTransport.NATIVE_CLASS, &"from_mud_at")
	if _core != null and ClassDB.class_has_method(CoreTransport.NATIVE_CLASS, &"take_from_mud"):
		_core.call(&"keep_from_mud", _keeps_wire)

func _note_wire(way: String, at: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		return
	_passed[way] = at + bytes.size()
	_tell([Told.WIRE, _generation, way, at, bytes])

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
	_write_error = OK

func _finish() -> void:
	if _core == null:
		return
	if _mud_open:
		_core.call(&"disconnected")
	_drop_stream()
	_core.free()
	_core = null
