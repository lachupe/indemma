# tier: fast own
extends "res://tests/test_support.gd"

# ADR 0223, FIX.824 and FIX.825: no message from outside breaks the engine, the game or the renderer. The link's one
# decoder (ProtocolDecoder at MumeLink.receive_package) lets only known names with their shape through and counts the
# rest; both transports hand the readers at most a frame's budget (LinkLimits) and keep the order.
#   - Decoder: unknown names, wrong types, bad JSON, a huge body, deep nesting: none reaches a reader, each is counted,
#     the router and GmcpValues keep nothing for them, a known name MMapper's table has (and nobody reads) goes through,
#     a null in a field the readers read is taken out, except where MUME clears it with null (CLEARED); bytes that are not UTF-8 never become text (FIX.838).
#   - WebSocket: a local server floods 1,000 frames with unknown names, a binary frame and an over-size one among them:
#     each frame of the game hands at most PACKAGES_PER_FRAME on; every known one arrives, in order.
#   - Core (where its library is built): 1,000 Char.Vitals from MUME in one go come out a budget a frame, in order; an
#     unknown GMCP name MMapper relays is dropped; a queue over QUEUE_CAP drops the oldest events and keeps the state.
# Throughout, no engine or script error, and at most one log line per kind of drop.
#
#   ./run.sh --headless --script tests/protocol_decoder_smoke.gd        (no map)
#
# own: MumeCoreGodot is one per process.

const Bytes = preload("res://tests/mume_session_bytes.gd")

## Counts the engine's errors (not warnings) and the decoder's lines.
class Errors extends Logger:
	var errors: PackedStringArray = []
	var drop_lines: int = 0
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			if (rationale + code).contains("MumeLink: dropped"):
				drop_lines += 1
			return
		if (rationale + code).begins_with("FAIL: "):
			return
		errors.append(rationale if not rationale.is_empty() else code)

var failed: bool = false
var errors := Errors.new()

func _initialize() -> void: call_deferred("run")

func run() -> void:
	OS.add_logger(errors)
	decoder_checks()
	await websocket_flood()
	if CoreTransport.library_missing().is_empty():
		core_flood()
	else:
		print("protocol_decoder_smoke: the core's checks skipped: %s" % CoreTransport.library_missing())
	OS.remove_logger(errors)
	check(errors.errors.is_empty(), "no engine or script error: %s" % str(errors.errors.slice(0, 3)))
	end_test(1 if failed else 0)

func decoder_checks() -> void:
	var edge := ProtocolDecoder.new()
	var wide: String = "é".repeat(LinkLimits.MAX_MESSAGE_BYTES >> 1)
	check(not edge.decode(Protocol.MMAPPER_TERMINAL_OUTPUT, '{"text":"%s"}' % wide)
		and edge.drops.get(ProtocolDecoder.DROP_TOO_BIG, 0) == 1, "limit counts encoded bytes")
	check(edge.decode(Protocol.CORE_HELLO, "") and edge.decode(Protocol.ROOM_KNOWN_LIST, "[]"),
		"bodyless greeting and empty room list remain valid")
	var link := MumeLink.new()
	var heard: Array[String] = []
	var router: PackageRouter = PackageRouter.of(link)
	router.on_every(func(package: String, _payload: Variant) -> void: heard.append(package))
	var values := GmcpValues.new()
	values.listen(link)
	var needs: Array = []
	router.on(Protocol.MMAPPER_CHAR_NEEDS, func(_package: String, payload: Variant) -> void: needs.append(payload))
	var states: Array = []
	router.on(Protocol.MMAPPER_SESSION_STATE, func(_package: String, payload: Variant) -> void: states.append(payload))
	var updates: Array = []
	router.on(Protocol.ROOM_CHARS_UPDATE, func(_package: String, payload: Variant) -> void: updates.append(payload))
	var lines_before: int = errors.drop_lines

	for i: int in 1000:
		link.receive("Bogus.Package%d {\"x\":%d}" % [i, i])
	link.receive(" leading space and text")
	link.receive("x".repeat(5000))
	check(heard.is_empty(), "no unknown name reaches a reader: %s" % str(heard.slice(0, 3)))
	check(link.decoder.drops.get(ProtocolDecoder.DROP_UNKNOWN, 0) == 1002, "each is counted: %s" % link.decoder.drops)
	check(link.decoder.unknown_names.size() <= LinkLimits.UNKNOWN_NAMES_KEPT + 1,
		"the names counted are bounded: %d" % link.decoder.unknown_names.size())
	check(router.route_count() <= 1 and values.last.is_empty(), "the router and GmcpValues keep nothing for them: %d, %d"
		% [router.route_count(), values.last.size()])

	var bad: Array[String] = [
		Protocol.MMAPPER_CHAR_NEEDS + ' {"hungry":"yes"}',
		Protocol.MMAPPER_CHAR_NEEDS + ' [1,2]',
		Protocol.MMAPPER_CHAR_NEEDS + ' "text"',
		Protocol.MMAPPER_SESSION_STATE + " null",
		Protocol.MMAPPER_TERMINAL_OUTPUT,
		Protocol.MMAPPER_LOG_LINE + " []",
		Protocol.MMAPPER_CHAR_BURDEN + ' {"pounds":[]}',
		Protocol.ROOM_KNOWN_LIST + " true",
		Protocol.ROOM_CHARS_REMOVE + ' "x"',
		Protocol.GROUP_SET + ' [1, 2]',
		Protocol.MMAPPER_MAP_POSITION + ' {"serverId": {"a": 1}}',
		Protocol.MMAPPER_TERMINAL_OUTPUT + ' {"text": 5}',
		Protocol.MMAPPER_SESSION_STATE + ' {"role": ["driving"]}',
		# FIX.839: the fields the readers cast, at any depth, and the sizes their per-person work can bear.
		Protocol.ROOM_CHARS_ADD + ' {"id": [5]}',
		Protocol.ROOM_CHARS_SET + ' [{"id": 5, "labels": [{}]}]',
		Protocol.ROOM_CHARS_SET + ' [{"id": 5, "name": "%s"}]' % "n".repeat(LinkLimits.SHORT_TEXT + 1),
		Protocol.ROOM_CHARS_SET + " " + JSON.stringify(range(LinkLimits.PEOPLE_MOST + 1).map(func(i: int) -> Dictionary: return {"id": i + 1})),
		Protocol.MMAPPER_CHAR_SCORE + ' {"reply":{}}',
		Protocol.MMAPPER_CHAR_SCORE + ' {"reply":false}',
		Protocol.GROUP_UPDATE + ' {"id": 3, "sanctuary": "yes"}',
		Protocol.GROUP_ADD + ' {"id": 3, "label": {}}',
		Protocol.MMAPPER_CHAR_INVENTORY + ' {"items": [{"count": {}}]}',
		Protocol.MMAPPER_CHAR_CONTAINER + ' {"contentsKnown":"false"}',
		Protocol.MMAPPER_CHAR_CONTAINER + ' {"contentsKnown":1}',
		Protocol.MMAPPER_ROOM_CONTAINER + ' {"contentsKnown":{}}',
		Protocol.MMAPPER_ROOM_CONTENTS + ' {"complete":1}',
		Protocol.MMAPPER_ROOM_CONTENTS + ' {"objects":[{"target":1}]}',
		Protocol.MMAPPER_COMBAT_EVENT + ' {"detail":false}',
		Protocol.MMAPPER_INPUT_REPLY + ' {"processed":1}',
		Protocol.MMAPPER_INPUT_REPLY + ' {"complete":"false"}',
		Protocol.MMAPPER_TIME_STATE + ' {"moon": {"waxing": "yes"}}',
		Protocol.MMAPPER_CHAR_SCORE + ' {"reply": ["info"]}',
	]
	for frame: String in bad:
		link.receive(frame)
	check(heard.is_empty() and needs.is_empty() and states.is_empty(), "no body of the wrong shape reaches a reader: %s" % str(heard))
	check(link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) == bad.size(), "each is counted: %s" % link.decoder.drops)

	link.receive(Protocol.MMAPPER_CHAR_NEEDS + ' {"hungry": tru')
	link.receive(Protocol.MMAPPER_CHAR_NEEDS + ' {"hungry": true}}')
	check(link.decoder.drops.get(ProtocolDecoder.DROP_BAD_JSON, 0) == 2, "bad JSON is counted: %s" % link.decoder.drops)
	link.receive_package(Protocol.MMAPPER_TERMINAL_OUTPUT, '{"text":"%s"}' % "y".repeat(LinkLimits.MAX_MESSAGE_BYTES))
	check(link.decoder.drops.get(ProtocolDecoder.DROP_TOO_BIG, 0) == 1, "a body over the cap is counted: %s" % link.decoder.drops)
	var deep: int = LinkLimits.MAX_DEPTH + 5
	link.receive(Protocol.MMAPPER_XML_ELEMENT + " " + "[".repeat(deep) + "]".repeat(deep))
	link.receive(Protocol.MMAPPER_XML_ELEMENT + ' {"tag":"x","children":' + '[{"children":'.repeat(deep) + "[]" + "}]".repeat(deep) + "}")
	link.receive(Protocol.MMAPPER_XML_ELEMENT + " " + "[".repeat(5000) + "]".repeat(5000))
	check(link.decoder.drops.get(ProtocolDecoder.DROP_TOO_DEEP, 0) + link.decoder.drops.get(ProtocolDecoder.DROP_BAD_JSON, 0) == 5,
		"bodies nested deeper than %d are counted: %s" % [LinkLimits.MAX_DEPTH, link.decoder.drops])
	check(heard.is_empty(), "and none reached a reader: %s" % str(heard))
	check(errors.drop_lines - lines_before <= 5, "one log line per kind: %d" % (errors.drop_lines - lines_before))

	link.receive(Protocol.MMAPPER_CHAR_NEEDS + ' {"hungry": true}')
	link.receive(Protocol.MMAPPER_SESSION_STATE + ' {"role": null, "upstream": "connected"}')
	link.receive("Event.Moved {\"dir\": \"north\"}")
	link.receive(Protocol.CORE_HELLO)
	check(heard == [Protocol.MMAPPER_CHAR_NEEDS, Protocol.MMAPPER_SESSION_STATE, "Event.Moved", Protocol.CORE_HELLO],
		"valid packages go through in order, a name MMapper's table knows among them: %s" % str(heard))
	check(states.size() == 1 and not (states[0] as Dictionary).has("role") and link.role == "observing",
		"a null where the readers read a field is taken out: %s" % str(states))
	link.receive(Protocol.MMAPPER_CHAR_CONTAINER + ' {"closed": null, "items": [{"count": null, "name": "a key"}]}')
	check(heard.back() == Protocol.MMAPPER_CHAR_CONTAINER and link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) == bad.size(),
		"a null is taken out at any depth, the package goes through: %s" % str(heard))
	link.receive(Protocol.ROOM_CHARS_UPDATE + ' {"id": 51, "fighting": null, "position": null}')
	check(updates.size() == 1 and (updates[0] as Dictionary).has("fighting") and (updates[0] as Dictionary)["fighting"] == null
		and not (updates[0] as Dictionary).has("position"),
		"a null MUME clears with reaches the reader; a null elsewhere is taken out: %s" % str(updates))
	link.receive(Protocol.GROUP_ADD + ' {"id": 42, "name": "Gandalf", "label": 1, "type": "ally", "hp": 80, "maxhp": 100}')
	link.receive(Protocol.ROOM_CHARS_SET + ' [{"id": 52, "name": "a black wolf", "labels": [1, "pet"]}]')
	check(heard.slice(-2) == [Protocol.GROUP_ADD, Protocol.ROOM_CHARS_SET]
		and link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) == bad.size(),
		"numeric labels in Group.Add and Room.Chars.Set go through: %s" % str(heard.slice(-2)))
	var spoken: Array = []
	router.on_each([Protocol.MMAPPER_COMM_GROUP, Protocol.COMM_CHANNEL_TEXT], func(_package: String, payload: Variant) -> void: spoken.append(payload))
	link.receive(Protocol.MMAPPER_COMM_GROUP + ' {"speaker": "\\u001b[32;1mKili\\u001b[0;32m", "text": "[1] works\\u001b[0m", "line": "\\u001b[32;1mKili\\u001b[0;32m tells the group \'[1] works\'\\u001b[0m"}')
	link.receive(Protocol.COMM_CHANNEL_TEXT + ' {"channel": "tells", "talker": "\\u001b[32;1mKili\\u001b[0;32m", "text": "\\u001b[32mhi\\u001b[0m", "destination": 7}')
	check(spoken == [{"speaker": "Kili", "text": "[1] works", "line": "Kili tells the group '[1] works'"},
			{"channel": "tells", "talker": "Kili", "text": "\u001b[32mhi\u001b[0m", "destination": 7.0}],
		"no name carries colour codes, nor does a group tell; a channel's text keeps its colour for the feed, brackets stay and an odd type goes through: %s" % str(spoken))
	check(link.decoder.knows(Protocol.MMAPPER_LOG_LINE) and not link.decoder.knows(Protocol.SUBSCRIBE_CHAR),
		"Protocol's package names are known, its subscriptions are not names")
	utf8_checks(link.decoder)
	link.free()

## FIX.838: a frame's bytes become text in the decoder alone, without the engine's decoder and its error per frame.
func utf8_checks(decoder: ProtocolDecoder) -> void:
	var good: Array[String] = ["Char.Vitals {}", 'Comm.Channel.Text {"text":"Ýrë Ölórin ♥ 𝄞 \u00e9"}', ""]
	for frame: String in good:
		check(decoder.frame_text(frame.to_utf8_buffer()) and decoder.text == frame, "valid UTF-8 goes through: %s" % frame)
	var before: int = decoder.drops.get(ProtocolDecoder.DROP_BAD_UTF8, 0)
	var bad: Array[PackedByteArray] = [
		PackedByteArray([0x41, 0xFF, 0x42]),  # never a UTF-8 byte
		PackedByteArray([0x41, 0xC3]),  # cut short
		PackedByteArray([0xC0, 0xAF]),  # overlong
		PackedByteArray([0xED, 0xA0, 0x80]),  # a surrogate
		PackedByteArray([0xF4, 0x90, 0x80, 0x80]),  # past U+10FFFF
		PackedByteArray([0x80, 0x41]),  # a continuation alone
		PackedByteArray([0x41, 0x00, 0x42]),  # a NUL
	]
	for bytes: PackedByteArray in bad:
		check(not decoder.frame_text(bytes) and decoder.text.is_empty(), "not UTF-8, dropped: %s" % bytes)
	check(decoder.drops.get(ProtocolDecoder.DROP_BAD_UTF8, 0) - before == bad.size(), "each is counted: %s" % decoder.drops)

# -- The WebSocket ----------------------------------------------------------------------------------------------------

var server: TCPServer
var peer: WebSocketPeer
var frames_sent: int = 0

func websocket_flood() -> void:
	server = TCPServer.new()
	check(server.listen(0, "127.0.0.1") == OK, "a local server listens on a free port")
	var link := MumeLink.new()
	root.add_child(link)
	link.set_process(false)
	var heard: Array[int] = []
	PackageRouter.of(link).on(Protocol.CHAR_VITALS,
		func(_package: String, payload: Variant) -> void: heard.append(int((payload as Dictionary).get("hp", -1))))
	link.open("ws://127.0.0.1:%d" % server.get_local_port())
	var most: int = 0
	var deadline: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < deadline and heard.size() < 1000 and link.last_error.is_empty():
		serve()
		var before: int = heard.size()
		link.process_frame_work(0.0)
		most = maxi(most, heard.size() - before)
		await process_frame
	check(link.last_error.is_empty(), "the link stays up (%s)" % link.last_error)
	var in_order: bool = heard.size() == 1000
	for i: int in heard.size():
		in_order = in_order and heard[i] == i
	check(in_order, "every known frame arrives, in order: %d" % heard.size())
	check(most <= LinkLimits.PACKAGES_PER_FRAME, "a frame hands at most %d on: %d" % [LinkLimits.PACKAGES_PER_FRAME, most])
	check(most > 1, "and more than one when many wait: %d" % most)
	check(link.decoder.drops.get(ProtocolDecoder.DROP_UNKNOWN, 0) == 200, "the unknown names are counted: %s" % link.decoder.drops)
	check(link.decoder.drops.get(ProtocolDecoder.DROP_BINARY, 0) == 1, "the binary frame is counted: %s" % link.decoder.drops)
	check(link.decoder.drops.get(ProtocolDecoder.DROP_TOO_BIG, 0) == 1, "the over-size frame is counted: %s" % link.decoder.drops)
	link.close()
	server.stop()
	link.free()

## The server: once open, every frame at once (a flood), then a binary frame and one over the message cap. (No text frame
## of bad UTF-8: the engine's WebSocket refuses one itself and closes the link, code 1007, before any script reads it.)
func serve() -> void:
	if peer == null:
		if server.is_connection_available():
			peer = WebSocketPeer.new()
			peer.outbound_buffer_size = LinkLimits.MAX_MESSAGE_BYTES + (1 << 20)
			peer.accept_stream(server.take_connection())
		return
	peer.poll()
	if peer.get_ready_state() != WebSocketPeer.STATE_OPEN or frames_sent > 0:
		return
	for i: int in 1000:
		peer.send_text('%s {"hp": %d}' % [Protocol.CHAR_VITALS, i])
		if i % 5 == 0:
			peer.send_text("Flood.Unknown%d {}" % i)
	peer.send(PackedByteArray([0, 1, 2, 255]), WebSocketPeer.WRITE_MODE_BINARY)
	peer.send_text(Protocol.MMAPPER_TERMINAL_OUTPUT + ' {"text":"' + "z".repeat(LinkLimits.MAX_MESSAGE_BYTES + 10) + '"}')
	frames_sent = 1201

# -- The embedded core ------------------------------------------------------------------------------------------------

func core_flood() -> void:
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	link.use_transport(transport)
	root.add_child(link)
	link.set_process(false)
	var heard: Array[int] = []
	var every: Array[String] = []
	var router: PackageRouter = PackageRouter.of(link)
	router.on(Protocol.CHAR_VITALS, func(_package: String, payload: Variant) -> void:
		heard.append(int((payload as Dictionary).get("hp", -1))))
	router.on_every(func(package: String, _payload: Variant) -> void: every.append(package))
	link.open()
	transport.flush()
	check(transport.has_core(), "the core is made: %s" % link.last_error)
	transport.feed_from_mud(Bytes.will_gmcp())
	transport.flush()
	var stream := PackedByteArray()
	for i: int in 1000:
		stream.append_array(Bytes.gmcp('Char.Vitals {"hp": %d}' % i))
	stream.append_array(Bytes.gmcp('Char.Bogus {"x": 1}'))
	transport.feed_from_mud(stream)
	transport.settle()
	var most: int = 0
	for _frame: int in 20:
		var before: int = heard.size()
		transport.poll()
		most = maxi(most, heard.size() - before)
	var in_order: bool = heard.size() == 1000
	for i: int in heard.size():
		in_order = in_order and heard[i] == i
	check(in_order, "every Char.Vitals arrives, in order: %d" % heard.size())
	check(most <= LinkLimits.PACKAGES_PER_FRAME and most > 1, "a frame hands at most %d on: %d" % [LinkLimits.PACKAGES_PER_FRAME, most])
	check(not every.has("Char.Bogus"), "an unknown name MMapper relays reaches no reader")
	check(link.decoder.unknown_names.has("Char.Bogus"), "and is counted by name: %s" % link.decoder.unknown_names)

	# A queue over its cap: the oldest events go, the state stays, in order.
	heard.clear()
	every.clear()
	for i: int in LinkLimits.QUEUE_CAP + 500:
		transport.hold(Protocol.MMAPPER_TERMINAL_OUTPUT, '{"text":"%d"}' % i)
		if i % 10 == 0:
			transport.hold(Protocol.CHAR_VITALS, '{"hp": %d}' % i)
	var queued: int = LinkLimits.QUEUE_CAP + 500 + ceili((LinkLimits.QUEUE_CAP + 500) / 10.0)
	transport.settle()
	check(transport.waiting() <= LinkLimits.QUEUE_CAP, "the queue is bounded: %d" % transport.waiting())
	transport.poll()
	check(link.decoder.drops.get(ProtocolDecoder.DROP_FLOOD, 0) == queued - LinkLimits.QUEUE_CAP,
		"the dropped are counted: %s of %d" % [link.decoder.drops, queued])
	for _frame: int in 40:
		transport.poll()
	check(heard.size() == ceili((LinkLimits.QUEUE_CAP + 500) / 10.0), "every Char.Vitals was kept: %d" % heard.size())
	var sorted: Array[int] = heard.duplicate()
	sorted.sort()
	check(sorted == heard, "in order")
	link.close()
	link.free()
