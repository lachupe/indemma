class_name WebSocketTransport
extends LinkTransport

# The link to a separate MMapper (or the standalone mmapper-core) over its frontend WebSocket, `ws://127.0.0.1:4243` by
# default (LinkTransport; ADR 0170). Each text frame is `Package.Name <optional json>`; MumeLink parses it. The web
# export's only transport, and run.sh's unless `--link=embedded` (run_core.sh) says otherwise.

var _socket := WebSocketPeer.new()
var _want_connection: bool = false

func _init() -> void:
	kind = "websocket"
	# Before any connect_to_url: the defaults close the link with code 1009 on a frame over 64 KiB (LinkLimits). The
	# socket's buffer and packet count bound what waits; a full buffer stops reading, which holds MMapper back.
	_socket.inbound_buffer_size = LinkLimits.SOCKET_BUFFER_BYTES
	_socket.max_queued_packets = LinkLimits.SOCKET_QUEUED_FRAMES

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
			take_frames()
		WebSocketPeer.STATE_CLOSED:
			if link.state != "disconnected":
				var code: int = _socket.get_close_code()
				_want_connection = false
				link.transport_closed("Connection closed (code %d)" % code if code != -1 else "Connection failed")

## This frame's share of the waiting frames (LinkLimits: so many packages and bytes, at least one); the rest stay in
## the socket, in order, for the next frame. A binary frame, one over the message cap or one that is not UTF-8 is
## dropped and counted by the link's decoder, never read as text (the decoder's frame_text() is the one place a
## frame's bytes become text). The engine's WebSocket itself refuses a text frame of invalid UTF-8 and closes the link
## (code 1007) before this reads it; frame_text() still decides, so no frame becomes text by the engine's lossy decoder.
func take_frames() -> void:
	var taken: int = 0
	var bytes: int = 0
	while _socket.get_available_packet_count() > 0 and is_open() and link != null:
		if taken > 0 and (taken >= LinkLimits.PACKAGES_PER_FRAME or bytes >= LinkLimits.BYTES_PER_FRAME):
			return
		var packet: PackedByteArray = _socket.get_packet()
		taken += 1
		bytes += packet.size()
		if not _socket.was_string_packet():
			link.decoder.drop(ProtocolDecoder.DROP_BINARY, "%d bytes" % packet.size())
		elif packet.size() > LinkLimits.MAX_MESSAGE_BYTES:
			link.decoder.drop(ProtocolDecoder.DROP_TOO_BIG, "%d bytes" % packet.size())
		elif link.decoder.frame_text(packet):
			link.receive(link.decoder.text)

func target(url: String) -> String:
	return "MMapper at " + url

func probes_port() -> bool:
	return true
