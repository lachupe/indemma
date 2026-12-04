# tier: fast own
extends "res://tests/test_support.gd"

# The embedded core's guards (FIX.823, ADR 0223; the user, 2026-12-03: "Network has to run flawlessly. No unknown kind of
# message should be able to shake and break the engine, the game and the renderer"). No map, no MUME, no socket: a
# MumeLink on a CoreTransport that opens none is fed, through feed_from_mud, what used to end the game: an unasked telnet
# IAC SB CHARSET TTABLE-IS (an abort() in the core) and a corrupt MCCP2 stream (a C++ exception out of the core). Each is
# ignored and counted (MumeCoreGodot.ignored_inputs()), the link stays connected with no core fault, and the next session
# bytes still reach Terminal.Output; for MCCP the core also tells MUME IAC DONT COMPRESS2. Then a core fault
# (simulate_fault(), an exception thrown inside the binding's guard) closes the link with the reason as last_error, one
# error is pushed and the game goes on; opening the link again connects afresh and reads MUME again. The checks skip
# where the library is not built (tools/build_native.sh --only=mumecore_godot).
#
#   ./run.sh --headless --script tests/core_guard_smoke.gd
#
# own: MumeCoreGodot is one per process (its settings and timers are process globals) and loads Qt Core into the process.

const Bytes = preload("res://tests/mume_session_bytes.gd")

const CHARSET: int = 42
const TTABLE_IS: int = 4
const COMPRESS2: int = 86
const DONT: int = 254

var failed: bool = false
## Each package the router delivered: [package, payload].
var seen: Array[Array] = []
var _errors := Errors.new()

## Counts the errors pushed while it is added.
class Errors extends Logger:
	var said: Array[String] = []
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		said.append(rationale if not rationale.is_empty() else code)

func run() -> void:
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("core_guard_smoke: 0 checks, passed; skipped: %s" % missing)
		end_test(0)
		return
	await guards()
	print("core_guard_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func guards() -> void:
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)   # the test moves the core's clock
	link.use_transport(transport)
	root.add_child(link)
	link.set_process(false)   # the test pumps by hand
	PackageRouter.of(link).on_every(func(package: String, payload: Variant) -> void: seen.append([package, payload]))
	link.open()
	check(transport.core != null and link.state == "connected", "the core is made and connected: %s" % link.last_error)
	var core: Node = transport.core
	check(core.has_method(&"take_fault") and core.has_method(&"ignored_inputs"), "the library reports faults")

	# MUME offers GMCP, CHARSET and MCCP; the core takes all three.
	var offers := Bytes.will_gmcp()
	offers.append_array(PackedByteArray([Bytes.IAC, Bytes.WILL, CHARSET, Bytes.IAC, Bytes.WILL, COMPRESS2]))
	transport.feed_from_mud(offers)
	transport.pump()
	check(Bytes.contains_bytes(transport.written, PackedByteArray([Bytes.IAC, Bytes.DO, COMPRESS2])),
		"the core answers IAC DO COMPRESS2")
	transport.written.clear()
	seen.clear()

	# 1. An unasked TTABLE-IS (it was abort()).
	var ignored: int = int(core.call(&"ignored_inputs"))
	var ttable := PackedByteArray([Bytes.IAC, Bytes.SB, CHARSET, TTABLE_IS, 1, 59])
	ttable.append_array("UTF-8;8;1;".to_utf8_buffer())
	ttable.append_array(PackedByteArray([Bytes.IAC, Bytes.SE]))
	transport.feed_from_mud(ttable)
	read_session(transport, link, 12345)
	check(int(core.call(&"ignored_inputs")) > ignored, "TTABLE-IS is ignored and counted")
	check(link.state == "connected" and link.last_error.is_empty(),
		"the link stays connected, no fault: %s / %s" % [link.state, link.last_error])
	check(has(Protocol.MMAPPER_TERMINAL_OUTPUT, "The Prancing Pony"), "and MUME's next bytes still reach the terminal")
	seen.clear()

	# 2. A corrupt MCCP2 stream (it threw out of the core): compression ends, MUME is told, plain text reads on.
	ignored = int(core.call(&"ignored_inputs"))
	var corrupt := PackedByteArray([Bytes.IAC, Bytes.SB, COMPRESS2, Bytes.IAC, Bytes.SE])
	corrupt.append_array(PackedByteArray([1, 2, 3, 120, 32, 0, 0, 0, 1, 255, 254, 253]))
	corrupt.append_array("not deflate at all".to_utf8_buffer())
	transport.feed_from_mud(corrupt)
	transport.pump()
	check(int(core.call(&"ignored_inputs")) > ignored, "a corrupt MCCP2 stream is ignored and counted")
	check(Bytes.contains_bytes(transport.written, PackedByteArray([Bytes.IAC, DONT, COMPRESS2])),
		"the core tells MUME IAC DONT COMPRESS2")
	read_session(transport, link, 12346)
	check(link.state == "connected" and link.last_error.is_empty(),
		"the link stays connected, no fault: %s / %s" % [link.state, link.last_error])
	check(has(Protocol.MMAPPER_TERMINAL_OUTPUT, "The Prancing Pony"), "and MUME's plain text after it reaches the terminal")
	seen.clear()

	# 3. A core fault: an exception inside the binding's guard closes the link with the reason; the game goes on.
	OS.add_logger(_errors)
	core.call(&"simulate_fault", "a test fault")
	transport.feed_from_mud(Bytes.prompt())   # refused while the fault stands
	transport.pump()
	OS.remove_logger(_errors)
	check(link.state == "disconnected" and link.last_error.contains("the embedded core failed (simulate_fault: a test fault)"),
		"a core fault closes the link with the reason: %s / %s" % [link.state, link.last_error])
	check(_errors.said.size() == 1 and _errors.said[0].contains("core fault"), "one error says so: %s" % [_errors.said])
	check(str(core.call(&"take_fault")).is_empty(), "the fault was taken")

	# 4. Opening again connects afresh on the same core, which reads MUME again.
	seen.clear()
	link.open()
	check(transport.core == core and link.state == "connected", "opening again is the same core, connected")
	transport.feed_from_mud(Bytes.will_gmcp())
	read_session(transport, link, 12347)
	check(has(Protocol.MMAPPER_TERMINAL_OUTPUT, "The Prancing Pony"), "and MUME's bytes reach the terminal again")

	# TtLanguage: its calls answer as before (each is guarded the same way; no input makes the reader throw).
	if ClassDB.class_exists(&"TtLanguage"):
		var said: Dictionary = ClassDB.class_call_static(&"TtLanguage", &"read", "#action {%1 hits} {flee}")
		check((said.get("rules", []) as Array).size() == 1, "TtLanguage.read still reads a rule: %s" % [said])
	link.close()
	link.queue_free()
	await process_frame

## The recorded session cut as a socket reads it, then the core's clock past the Log's window and one frame of the link.
func read_session(transport: CoreTransport, link: MumeLink, room_id: int) -> void:
	var session: PackedByteArray = Bytes.session(room_id)
	for i: int in range(0, session.size(), 37):
		transport.feed_from_mud(session.slice(i, mini(i + 37, session.size())))
	transport.clock.advance(0.4)
	link.process_frame_work(0.0)

func has(package: String, needle: String = "") -> bool:
	for entry: Array in seen:
		if entry[0] == package and (needle.is_empty() or JSON.stringify(entry[1]).contains(needle)):
			return true
	return false
