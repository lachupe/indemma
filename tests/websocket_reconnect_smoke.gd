# tier: fast
extends "res://tests/test_support.gd"

const WAIT_MSEC: int = 5000

var failed: bool = false
var server := TCPServer.new()
var link := MumeLink.new()
var peers: Array[WebSocketPeer] = []
var states: Array[String] = []

func run() -> void:
	check(server.listen(0, "127.0.0.1") == OK, "a local server listens on a free port")
	if not failed:
		PackageRouter.of(link).on_link_state(func(state: String) -> void: states.append(state))
		await reconnect()
	link.close()
	for peer: WebSocketPeer in peers:
		peer.close(-1)
	peers.clear()
	server.stop()
	link.free()
	print("websocket_reconnect_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func reconnect() -> void:
	link.open("ws://127.0.0.1:%d" % server.get_local_port())
	var first: WebSocketPeer = await upgrade()
	if not await handshake(first, "first connection"):
		return
	link.open()
	check(link.state == "connecting" and link.last_error.is_empty(), "reopen without polling the old peer's close: %s (%s)" % [link.state, link.last_error])
	var second: WebSocketPeer = await upgrade()
	if not await handshake(second, "immediate reconnect while open"):
		return
	link.open()
	var pending: WebSocketPeer = await upgrade()
	if pending == null:
		return
	check(link.state == "connecting", "the server has sent the upgrade but the client has not polled it")
	link.open()
	check(link.state == "connecting" and link.last_error.is_empty(), "a pending upgrade can be replaced immediately: %s (%s)" % [link.state, link.last_error])
	var replacement: WebSocketPeer = await upgrade()
	if not await handshake(replacement, "immediate reconnect while connecting"):
		return
	link.open()
	var cancelled: WebSocketPeer = await upgrade()
	if cancelled == null:
		return
	check(link.state == "connecting", "cancel before reading the server's upgrade response")
	link.close()
	states.clear()
	var limit: int = Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < limit and cancelled.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		cancelled.poll()
		link.process_frame_work(0.0)
		await process_frame
	check(cancelled.get_ready_state() == WebSocketPeer.STATE_CLOSED, "the cancelled attempt closes the server's peer")
	check(link.state == "disconnected" and not link.is_open() and link.last_error.is_empty(), "a cancelled upgrade stays disconnected")
	check(states.is_empty(), "no state change after cancelling the upgrade: %s" % [states])
	check(cancelled.get_available_packet_count() == 0, "a cancelled upgrade sends no handshake")

func upgrade() -> WebSocketPeer:
	var peer: WebSocketPeer = null
	var limit: int = Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < limit and link.last_error.is_empty():
		if peer != null:
			peer.poll()
			if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				return peer
		elif server.is_connection_available():
			peer = WebSocketPeer.new()
			peers.append(peer)
			check(peer.accept_stream(server.take_connection()) == OK, "the loopback server accepts the stream")
		link.process_frame_work(0.0)
		await process_frame
	check(false, "the loopback server did not upgrade: %s (%s)" % [link.state, link.last_error])
	return null

func handshake(peer: WebSocketPeer, attempt: String) -> bool:
	if peer == null:
		return false
	var limit: int = Time.get_ticks_msec() + WAIT_MSEC
	while Time.get_ticks_msec() < limit and peer.get_available_packet_count() < 2 and link.last_error.is_empty():
		link.process_frame_work(0.0)
		peer.poll()
		await process_frame
	check(link.state == "connected" and link.is_open() and link.last_error.is_empty(), "%s is usable: %s (%s)" % [attempt, link.state, link.last_error])
	var packages: Array[String] = []
	while peer.get_available_packet_count() > 0:
		packages.append(peer.get_packet().get_string_from_utf8().get_slice(" ", 0))
	check(packages == [Protocol.CORE_HELLO, Protocol.CORE_SUPPORTS_SET], "%s sends its handshake in order: %s" % [attempt, packages])
	return not failed
