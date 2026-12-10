# tier: fast own
extends "res://tests/test_support.gd"

const Bytes = preload("res://tests/mume_session_bytes.gd")
const HOLD_USEC: int = 500000

class Streamer extends Node:
	var probe: Callable
	var saw: Array[bool] = []

	func _process(_delta: float) -> void:
		if probe.is_valid():
			saw.append(bool(probe.call()))
			probe = Callable()

var failed: bool = false
var budget := FrameBudget.new()
var server := TCPServer.new()
var mume: StreamPeerTCP = null
var heard := PackedByteArray()
var shown: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("heartbeat_smoke: 0 checks, passed; skipped: %s" % missing)
		end_test(0)
		return
	budget.log_path = ""
	budget.watch(self)
	var shared_before: FrameBudget = FrameBudget.shared()
	if shared_before != null:
		shared_before.unshare()
	budget.share()
	await heartbeat()
	budget.unshare()
	budget.unwatch()
	if shared_before != null:
		shared_before.share()
	print("heartbeat_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func heartbeat() -> void:
	check(server.listen(0, "127.0.0.1") == OK, "a fake MUME listens on a free port")
	var streamer := Streamer.new()
	root.add_child(streamer)
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.host = "127.0.0.1"
	transport.port = server.get_local_port()
	transport.use_tls = false
	link.use_transport(transport)
	root.add_child(link)
	PackageRouter.of(link).on_terminal(func(text: String, _source: String, _go_ahead: bool) -> void: shown.append(text))
	check(link.process_priority < 0, "the link runs first in the frame: priority %d" % link.process_priority)
	for node: Node in processing(root):
		if node != link and not node is FrameMarks:
			check(node.process_priority > link.process_priority,
				"%s runs after the link: %d against %d" % [node.get_path(), node.process_priority, link.process_priority])
	link.open()
	if not await await_until(func() -> bool:
			if mume == null and server.is_connection_available():
				mume = server.take_connection()
			return mume != null, 10.0, "the link's connection to the fake MUME"):
		return
	mume.set_no_delay(true)
	mume.put_data(Bytes.will_gmcp())
	if not await await_until(func() -> bool: return listen(Bytes.do_gmcp()), 10.0, "the core's IAC DO GMCP"):
		return
	await process_frame
	shown.clear()
	heard.clear()

	var frame: int = Engine.get_process_frames()
	check(link.send_command("north"), "a line is taken")
	mume.put_data(Bytes.session(12345))
	var began: int = Time.get_ticks_usec()
	var north_usec: int = -1
	var queued_usec: int = -1
	while Time.get_ticks_usec() - began < HOLD_USEC:
		if north_usec < 0 and listen("north".to_utf8_buffer()):
			north_usec = Time.get_ticks_usec() - began
		if queued_usec < 0 and transport.waiting() > 0:
			queued_usec = Time.get_ticks_usec() - began
		OS.delay_usec(1000)
	check(Engine.get_process_frames() == frame and shown.is_empty(), "the frame was held: nothing drained")
	check(north_usec >= 0, "the line typed before the hold is on MUME's wire before the held frame ends (%d us)" % north_usec)
	check(queued_usec >= 0, "the link's thread read MUME's bytes and queued the core's packages during the hold (%d us)" % queued_usec)
	var pony: Callable = func() -> bool:
		for text: String in shown:
			if text.contains("The Prancing Pony"):
				return true
		return false
	streamer.probe = pony
	await process_frame
	check(streamer.saw == [true], "in the next frame the transcript has the room before any other node runs: %s, %s" % [streamer.saw, shown])
	check(budget.delays.gap_worst_usec >= HOLD_USEC, "the heartbeat gap is the held frame: %d us" % budget.delays.gap_worst_usec)

	link.close()
	link.queue_free()
	streamer.queue_free()
	mume.disconnect_from_host()
	server.stop()
	await process_frame

func listen(needle: PackedByteArray) -> bool:
	mume.poll()
	var available: int = mume.get_available_bytes()
	if available > 0:
		heard.append_array(mume.get_data(available)[1] as PackedByteArray)
	return Bytes.contains_bytes(heard, needle)

func processing(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	if node.is_processing():
		out.append(node)
	for child: Node in node.get_children():
		out.append_array(processing(child))
	return out
