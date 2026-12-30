# tier: fast own
extends "res://tests/test_support.gd"

# The embedded MMapper core (ADR 0170; native/mumecore_godot/, src/runtime/session/core_transport.gd). No map, no MUME, no
# socket: a MumeLink on a CoreTransport that opens none (`connect_to_mume` false) is fed a recorded MUME session
# (tests/mume_session_bytes.gd), cut into 37-byte reads as a socket reads them, and what reaches the link's PackageRouter
# is checked: subscribing (Core.Hello, Core.Supports.Set) replays Session.State with role driving, IAC DO GMCP / Core.Hello
# / Core.Supports.Set / MUME.Client.XML go to MUME, Session.State says MUME is connected, Terminal.Output carries the room,
# Map.Position MUME's server id, Log.Line ranks the tell, a typed line reaches MUME; MUME closing brings Session.State
# `upstream` "disconnected" and the link "disconnected" with the reason, and opening it again subscribes afresh on the
# same core. And where the library is not there (another .gdextension named through CoreTransport.LIBRARY_ENV, the path a
# checkout without libmumecore_godot.so takes) open() says why, quietly. The checks with the library skip where it is not built
# (tools/build_native.sh --only=mumecore_godot).
#
#   ./run.sh --headless --script tests/mumecore_godot_smoke.gd
#
# own: MumeCoreGodot is one per process (its settings and timers are process globals) and loads Qt Core into the process.

const Bytes = preload("res://tests/mume_session_bytes.gd")

var failed: bool = false
var _noise := CoreNoise.new()
## Each package the router delivered: [package, payload].
var seen: Array[Array] = []
var wire: Array[Array] = []
var reads: Array[Array] = []
var origins: Array[Array] = []

## Counts the warnings and errors while the library is hidden.
class CoreNoise extends Logger:
	var said: int = 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		said += 1

func run() -> void:
	var before: String = OS.get_environment(CoreTransport.LIBRARY_ENV)
	hidden()
	if before.is_empty():
		OS.unset_environment(CoreTransport.LIBRARY_ENV)
	else:
		OS.set_environment(CoreTransport.LIBRARY_ENV, before)
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("mumecore_godot_smoke: %d checks, passed; skipped the core's checks: %s" % [checks_run, missing])
		end_test(1 if failed else 0)
		return
	await with_core()
	await question_in_game()
	print("mumecore_godot_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func hidden() -> void:
	OS.set_environment(CoreTransport.LIBRARY_ENV, "res://native/not_built_here.gdextension")
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	link.use_transport(transport)
	OS.add_logger(_noise)
	link.open()
	OS.remove_logger(_noise)
	check(not transport.has_core(), "without the library there is no core")
	check(link.last_error.contains("not_built_here.gdextension is missing"), "and it says why: %s" % link.last_error)
	check(link.state == "disconnected" and not link.is_open() and not link.send_command("look"),
		"the link stays disconnected and refuses input")
	check(_noise.said == 0, "no warning or error about it: %d" % _noise.said)
	link.free()

func with_core() -> void:
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	link.use_transport(transport)
	root.add_child(link)
	link.set_process(false)
	PackageRouter.of(link).on_every(func(package: String, payload: Variant) -> void: seen.append([package, payload]))
	link.open()
	transport.flush()
	check(transport.has_core(), "the core is made: %s" % link.last_error)
	check(link.state == "connected" and link.is_open(), "the link to the core is connected")
	check(has(Protocol.MMAPPER_SESSION_STATE, "\"role\":\"driving\""), "subscribing replays Session.State: role driving")
	check(link.is_driving(), "and the link drives")
	check(has(Protocol.MMAPPER_SESSION_STATE, "\"upstream\":\"disconnected\""), "MUME is not connected yet")
	check(has(Protocol.MMAPPER_LOG_RULES), "subscribing replays Log.Rules")
	seen.clear()

	check(link.no_wire().is_empty(), "the core gives MUME's own bytes: %s" % link.no_wire())
	link.wire_passed.connect(func(way: String, at: int, bytes: PackedByteArray) -> void: wire.append([way, at, bytes]))
	link.wire_read.connect(func(at: int, size: int, _raw: int, came: float) -> void: reads.append([at, size, came]))
	link.package_judged.connect(func(package: String, body: String, _why: String) -> void: origins.append([package, body, link.origin]))
	link.keep_wire(true)
	transport.feed_from_mud(Bytes.will_gmcp())
	transport.flush()
	var said: String = transport.written.get_string_from_ascii()
	check(Bytes.contains_bytes(transport.written, Bytes.do_gmcp()), "the core answers IAC DO GMCP")
	check(said.contains(Protocol.CORE_HELLO) and said.contains(Protocol.CORE_SUPPORTS_SET),
		"the core sends Core.Hello and Core.Supports.Set to MUME")
	check(said.contains("MUME.Client.XML"), "the core asks MUME for XML")
	check(has(Protocol.MMAPPER_SESSION_STATE, "\"upstream\":\"connected\""), "Session.State says MUME is connected")
	seen.clear()
	var greeted: PackedByteArray = transport.written.duplicate()
	transport.written.clear()

	var session: PackedByteArray = Bytes.session(12345)
	for i: int in range(0, session.size(), 37):
		transport.feed_from_mud(session.slice(i, mini(i + 37, session.size())))
	transport.clock.advance(0.4)
	transport.flush()
	check(passed(MumeLink.FROM_MUME) == Bytes.will_gmcp() + session, "MUME's bytes come through exact and in their places")
	origins_hold(passed(MumeLink.FROM_MUME))
	check(passed(MumeLink.TO_MUME) == greeted + transport.written, "and so do those to MUME")
	link.keep_wire(false)
	transport.feed_from_mud(Bytes.prompt())
	transport.flush()
	check(passed(MumeLink.FROM_MUME) == Bytes.will_gmcp() + session, "none while nobody asks")
	check(has(Protocol.MMAPPER_TERMINAL_OUTPUT, "The Prancing Pony"), "Terminal.Output carries the room's text")
	var position: Array = first(Protocol.MMAPPER_MAP_POSITION)
	check(not position.is_empty() and MumeLink.server_id(position[1] as Dictionary) == 12345,
		"Map.Position carries MUME's server id 12345: %s" % [position])
	check(has(Protocol.MMAPPER_LOG_LINE, "Gandalf tells the group"), "Log.Line ranks the group tell")
	check(has(Protocol.MMAPPER_COMM_GROUP, "Gandalf"), "Comm.Group carries the group tell")
	check(has(Protocol.CHAR_VITALS), "MUME's Char.Vitals is relayed")
	seen.clear()

	check(link.send_command("north"), "a line is taken while driving")
	transport.flush()
	check(transport.written.get_string_from_ascii().contains("north"), "and reaches the bytes to MUME")

	transport.mud_closed("MUME closed the connection")
	transport.flush()
	check(has(Protocol.MMAPPER_SESSION_STATE, "\"upstream\":\"disconnected\""), "MUME closing: Session.State says so")
	check(link.state == "disconnected" and link.last_error == "MUME closed the connection",
		"and the link is disconnected with the reason: %s / %s" % [link.state, link.last_error])
	seen.clear()
	var core: int = transport.core_id()
	link.open()
	transport.flush()
	check(transport.core_id() == core and link.state == "connected", "opening again is the same core, connected")
	check(has(Protocol.MMAPPER_SESSION_STATE, "\"role\":\"driving\""), "which subscribes afresh and drives")
	link.close()
	check(link.state == "disconnected" and not link.is_open(), "closed by the player: disconnected")
	link.queue_free()
	await process_frame

func question_in_game() -> void:
	const ASKED: String = "Are you sure you want to leave retirement? [yes/no]"
	root.size = Vector2i(1600, 900)
	var app := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(5)
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	app.link.use_transport(transport)
	app.link.open()
	await feed(transport, Bytes.will_gmcp())
	await feed(transport, Bytes.session(12345))
	var card: QuestionCard = null
	for feature: Node in app.features:
		if feature is TextDialogs:
			card = (feature as TextDialogs).question_card
	check(card != null and not card.card.visible and app.link.is_driving(), "in the game no question is up")
	if card == null:
		return
	seen.clear()
	PackageRouter.of(app.link).on(Protocol.MMAPPER_QUESTION_STATE, func(package: String, payload: Variant) -> void: seen.append([package, payload]))
	transport.written.clear()

	await feed(transport, (ASKED + "\r\n").to_utf8_buffer() + Bytes.prompt())
	check(seen.size() == 1 and has(Protocol.MMAPPER_QUESTION_STATE, "\"open\":true"), "the core reads the question once: %s" % [seen])
	check(card.card.visible and card.question_line.text == "Are you sure you want to leave retirement?", "and the card shows it")
	var labels: Array = card.choice_row.get_children().map(func(button: Node) -> String: return (button as Button).text)
	check(labels == ["yes", "no"], "with MUME's own answers: %s" % [labels])
	check("\n".join(app.console.lines_of("main")).contains("leave retirement"), "the line stays in the Transcript")
	check(transport.written.is_empty(), "nothing goes to MUME while it waits: %s" % transport.written.get_string_from_ascii())
	if labels.is_empty():
		app.queue_free()
		return
	var yes := card.choice_row.get_child(0) as Button
	yes.pressed.emit()
	yes.pressed.emit()
	await feed(transport, PackedByteArray())
	check_eq(transport.written.get_string_from_ascii(), "yes\r\n", "a press sends yes to MUME once")
	check(seen.size() == 2 and has(Protocol.MMAPPER_QUESTION_STATE, "\"open\":false") and not card.card.visible,
		"the core says the question is over and the card is gone: %s" % [seen])

	seen.clear()
	await feed(transport, "You leave retirement.\r\n".to_utf8_buffer() + Bytes.prompt())
	await feed(transport, (ASKED + " ").to_utf8_buffer() + PackedByteArray([Bytes.IAC, Bytes.GA]))
	check(card.card.visible and seen.size() == 1, "a question that is MUME's prompt itself raises the card too: %s" % [seen])
	transport.written.clear()
	check(app.link.send_command("no"), "the player types the answer instead")
	await feed(transport, PackedByteArray())
	check_eq(transport.written.get_string_from_ascii(), "no\r\n", "it goes to MUME")
	check(not card.card.visible, "and the core's word closes the card")

	var comms: CommsFeed = app.readers.comms_feed
	var before: int = comms.messages_for("system").size()
	app.start_controller.phase = "in"
	app.start_controller.on_session_state({"role": "driving", "upstream": "connected", "game": "playing"})
	transport.mud_closed("the TLS connection to mume.org broke")
	transport.flush()
	await settle(2)
	var told: Array[Dictionary] = comms.messages_for("system").slice(before)
	check(told.size() == 1 and str(told[0]["plain"]) == "Disconnected. The TLS connection to mume.org broke.",
		"a broken connection stands once under System with its own reason: %s" % [told])
	check(app.start_controller.screen.visible and app.start_controller.screen.notice.text.contains("The TLS connection to mume.org broke."),
		"and the start window gives the same reason: '%s'" % app.start_controller.screen.notice.text)
	check(app.link.state == "disconnected", "with the link closed")
	app.queue_free()
	await settle(3)

func feed(transport: CoreTransport, bytes: PackedByteArray) -> void:
	if not bytes.is_empty():
		transport.feed_from_mud(bytes)
	transport.flush()
	transport.clock.advance(0.4)
	transport.flush()
	await settle(2)

func origins_hold(bytes: PackedByteArray) -> void:
	var end: int = 0
	for read: Array in reads:
		check(int(read[0]) == end, "a read begins where the last one ended: %s, not %d" % [read, end])
		end = int(read[0]) + int(read[1])
	check(end == bytes.size() and reads.size() > 2, "every read is told, one by one")
	var lines: int = 0
	for told: Array in origins:
		var origin: Dictionary = told[2]
		check(origin.has("cause"), "%s says what it was made from" % told[0])
		if origin.get("cause") != "line" or told[0] != Protocol.MMAPPER_LOG_LINE:
			continue
		lines += 1
		var original: String = bytes.slice(int(origin["from"]), int(origin["to"])).get_string_from_utf8()
		check(original.contains("Gandalf") == str(told[1]).contains("Gandalf"), "a line's origin is its own bytes: %s made %s" % [original, told[1]])
	check(lines > 0, "the Log's lines are made from MUME's lines")

func passed(way: String) -> PackedByteArray:
	var bytes: PackedByteArray = []
	for piece: Array in wire:
		if piece[0] != way:
			continue
		check(int(piece[1]) == bytes.size(), "%s: a piece stands at %d, not %d" % [way, piece[1], bytes.size()])
		bytes.append_array(piece[2] as PackedByteArray)
	return bytes

func has(package: String, needle: String = "") -> bool:
	for entry: Array in seen:
		if entry[0] == package and (needle.is_empty() or JSON.stringify(entry[1]).contains(needle)):
			return true
	return false

func first(package: String) -> Array:
	for entry: Array in seen:
		if entry[0] == package:
			return entry
	return []
