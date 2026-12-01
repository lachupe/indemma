class_name WebSocketTransport
extends LinkTransport

# The link to a separate MMapper (or the standalone mmapper-core) over its frontend WebSocket, `ws://127.0.0.1:4243` by
# default (LinkTransport; ADR 0170). Each text frame is `Package.Name <optional json>`; MumeLink parses it. The web
# export's only transport, and run.sh's unless `--link=embedded` (run_core.sh) says otherwise.

var _socket := WebSocketPeer.new()
var _want_connection: bool = false

func _init() -> void:
	kind = "websocket"
	# Before any connect_to_url: the defaults close the link with code 1009 on a frame over 64 KiB (Protocol.MAX_FRAME_BYTES).
	_socket.inbound_buffer_size = Protocol.MAX_FRAME_BYTES
	_socket.max_queued_packets = Protocol.MAX_QUEUED_FRAMES

func open(url: String) -> void:
	var result: Error = _socket.connect_to_url(url)
	if result != OK:
		link.transport_closed("Could not open %s (error %d)" % [url, result])
		return
	_want_connection = true
	link.set_state("connecting")

func close() -> void:
	_want_connection = false
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_socket.close()

func is_open() -> bool:
	return _socket.get_ready_state() == WebSocketPeer.STATE_OPEN

func send(package: String, payload: Variant) -> void:
	if not is_open():
		return
	_socket.send_text(package if payload == null else "%s %s" % [package, JSON.stringify(payload)])

func poll() -> void:
	if not _want_connection and _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if link.state != "connected":
				link.transport_opened()
			while _socket.get_available_packet_count() > 0:
				link.receive(_socket.get_packet().get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			if link.state != "disconnected":
				var code: int = _socket.get_close_code()
				_want_connection = false
				link.transport_closed("Connection closed (code %d)" % code if code != -1 else "Connection failed")

func target(url: String) -> String:
	return "MMapper at " + url

func probes_port() -> bool:
	return true
