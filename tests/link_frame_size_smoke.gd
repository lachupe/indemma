# tier: fast
extends "res://tests/test_support.gd"

# FIX.311 (PERF L1): MumeLink receives a frame over Godot's default 65,535-byte inbound buffer whole, instead of the link
# closing with code 1009. A local WebSocket server (TCPServer on a free port, WebSocketPeer.accept_stream) sends a
# 70,000-byte frame, one of LinkLimits.MAX_MESSAGE_BYTES - 1024, and a burst of 40 x 10 KB; a real MumeLink receives them.
#
#   ./run.sh --headless --script tests/link_frame_size_smoke.gd        (no map)

var failed: bool = false
var received: Array[int] = []
var server: TCPServer
var peer: WebSocketPeer
var link: MumeLink
var sent: Array[int] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	server = TCPServer.new()
	check(server.listen(0, "127.0.0.1") == OK, "a local server listens on a free port")
	link = MumeLink.new()
	link.package_received.connect(on_package)
	link.open("ws://127.0.0.1:%d" % server.get_local_port())
	var frames: Array[int] = [70000, LinkLimits.MAX_MESSAGE_BYTES - 1024]
	for i: int in 40:
		frames.append(10000)
	var deadline: int = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline and received.size() < frames.size() and link.last_error.is_empty():
		serve(frames)
		link.process_frame_work(0.0)
		await process_frame
	check(link.last_error.is_empty(), "the link stays up (%s)" % link.last_error)
	check(link.state == "connected", "the link is connected (%s)" % link.state)
	check(received == frames, "every frame arrives whole: %d of %d, sizes %s" % [received.size(), frames.size(), str(received.slice(0, 3))])
	link.close()
	server.stop()
	link.free()
	end_test(1 if failed else 0)

## The server side: accepts the one connection, and, once the handshake is done, sends every frame in order.
func serve(frames: Array[int]) -> void:
	if peer == null:
		if server.is_connection_available():
			peer = WebSocketPeer.new()
			peer.outbound_buffer_size = LinkLimits.MAX_MESSAGE_BYTES + 4096
			peer.accept_stream(server.take_connection())
		return
	peer.poll()
	# One frame a turn, once the last has left the server's buffer: the server's outbound buffer holds one big frame.
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN and sent.size() < frames.size() and peer.get_current_outbound_buffered_amount() == 0:
		var size: int = frames[sent.size()]
		var head: String = Protocol.MMAPPER_TERMINAL_OUTPUT + ' {"text":"'
		var tail: String = '"}'
		peer.send_text(head + "x".repeat(size - head.length() - tail.length()) + tail)
		sent.append(size)

func on_package(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_TERMINAL_OUTPUT and payload is Dictionary:
		var text: String = str((payload as Dictionary).get("text", ""))
		received.append(text.length() + (Protocol.MMAPPER_TERMINAL_OUTPUT + ' {"text":"').length() + 2)
