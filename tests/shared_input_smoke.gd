# tier: fast
extends "res://tests/test_support.gd"

class RecordingTransport extends LinkTransport:
	var open_flag: bool = true
	var accepting: bool = true
	var sent: Array[Dictionary] = []

	func is_open() -> bool:
		return open_flag

	func send(package: String, payload: Variant = null) -> bool:
		if not accepting:
			return false
		sent.append({"package": package, "payload": payload})
		return true

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_roles_and_sending()
	check_echo_decode_and_gate()
	check_trackers()
	await check_shared_layout()
	end_test(1 if failed else 0)

func check_roles_and_sending() -> void:
	var driving_state: SessionState = SessionState.of({"role": "driving", "upstream": "connected", "game": "playing"})
	check(driving_state.driving() and not driving_state.shared(), "driving role is driving and not shared")
	var shared_state: SessionState = SessionState.of({"role": "shared", "upstream": "connected", "game": "playing"})
	check(shared_state.driving() and shared_state.shared(), "shared role is driving and shared")
	var observing_state: SessionState = SessionState.of({"role": "observing", "upstream": "connected", "game": "playing"})
	check(not observing_state.driving() and not observing_state.shared(), "observing role is neither driving nor shared")

	var link := MumeLink.new()
	var transport := RecordingTransport.new()
	link.use_transport(transport)
	link.set_state("connected")
	var sink: CommandSink = CommandSink.over(link)
	var gate := SessionGate.new()
	gate.sink_source = func() -> CommandSink: return sink

	var lifecycle := SessionLifecycle.new()
	lifecycle.link = link
	lifecycle.on_session_state(SessionLifecycle.Stage.CONTROL, func(_p: Dictionary) -> void: pass)
	lifecycle.note_link("connected")

	link.receive('MMapper.Session.State {"role":"observing","upstream":"connected","game":"unknown"}')
	check(not link.is_driving() and not link.is_shared(), "observing link does not drive")
	check(not sink.driving() and sink.refusal() == CommandSink.OBSERVING, "observing sink refuses with OBSERVING")
	check(gate.why_not(SessionGate.SEND) == SessionGate.NOT_DRIVING, "observing gate refuses SEND")
	check(not sink.send("look") and transport.sent.is_empty(), "observing sink does not send command")

	link.receive('MMapper.Session.State {"role":"shared","upstream":"connected","game":"unknown"}')
	check(link.is_driving() and link.is_shared(), "shared link drives and reports shared")
	check(sink.driving() and sink.refusal().is_empty(), "shared sink allows sending")
	check(gate.why_not(SessionGate.SEND).is_empty(), "shared gate allows SEND")
	check(lifecycle.phase == SessionLifecycle.Phase.DRIVING, "lifecycle enters DRIVING in shared role")
	check(sink.send("look") and transport.sent.size() == 1, "shared sink sends command")

	link.receive('MMapper.Session.State {"role":"driving","upstream":"connected","game":"playing"}')
	check(link.is_driving() and not link.is_shared(), "driving link drives and is not shared")
	check(sink.send("score") and transport.sent.size() == 2, "driving sink sends command")

	var recorded: Array[String] = []
	transport.accepting = false
	sink.remote_echo = func() -> bool: return true
	sink.echo = func(text: String) -> void: recorded.append(text)
	sink.taps.append(func(text: String) -> void: recorded.append(text))
	sink.player_sent = func(text: String) -> void: recorded.append(text)
	var privacy: Array[String] = []
	sink.on_private = func(_text: String, _secret: bool) -> void: privacy.append("masked")
	check(not sink.send("look") and not sink.send_login("example", true), "an open link can still reject a write")
	check(not sink.send_package(Protocol.MMAPPER_INPUT_QUIET, {"id": "test", "text": "stat"}), "quiet write refusal reaches the caller")
	check(recorded.is_empty() and transport.sent.size() == 2, "rejected writes cause no echoes or capture events")
	var trade := TradeState.new()
	trade.sink = sink
	check(trade.go(trade.next_op("shop.buy", {}, "", "")).is_empty() and not trade.busy() and trade.sent.is_empty(), "rejected purchase leaves no busy operation")
	transport.accepting = true
	var purchase := trade.go(trade.next_op("shop.buy", {}, "", ""))
	transport.accepting = false
	trade.cancel(purchase)
	check(trade.busy() and trade.operations[purchase].status == "sent" and trade.sent.size() == 1, "failed cancellation leaves purchase pending")
	trade.free()
	var filters := TranscriptFilter.new()
	filters.send_package = sink.send_package
	filters.send_filter()
	check(not filters.asked and filters.sent == 0, "rejected filter remains available on next session update")
	filters.free()
	transport.accepting = true
	check(sink.send("score") and recorded == ["> score", "score", "score"], "only the next accepted command is recorded")
	privacy.clear()
	link.package_sent.connect(func(_package: String, _payload: Variant) -> void: privacy.append("sent"))
	check(sink.send_login("example", true) and privacy == ["masked", "sent"], "mask login before synchronous observers see it")
	var status := LinkStatus.new()
	status.show_state("connected", "connected", "shared")
	var reading: Array = status.reading()
	check(str(reading[0]) == "Shared" and reading[1] == &"good", "LinkStatus shows Shared in good ink: %s" % [reading])
	status.free()
	link.free()

func check_echo_decode_and_gate() -> void:
	var decoder := ProtocolDecoder.new()
	check(decoder.knows(Protocol.MMAPPER_INPUT_ECHO), "ProtocolDecoder knows MMapper.Input.Echo")
	check(decoder.decode(Protocol.MMAPPER_INPUT_ECHO, '{"source":"telnet","text":"flee"}'),
		"Input.Echo with source and text decodes")
	var with_text: Dictionary = decoder.payload if decoder.payload is Dictionary else {}
	check(str(with_text.get("source", "")) == "telnet" and str(with_text.get("text", "")) == "flee",
		"Input.Echo payload keeps source and text")
	check(decoder.decode(Protocol.MMAPPER_INPUT_ECHO, '{"source":"telnet"}'),
		"Input.Echo without text (password mode) decodes cleanly")
	var without_text: Dictionary = decoder.payload if decoder.payload is Dictionary else {}
	check(str(without_text.get("source", "")) == "telnet" and not without_text.has("text"),
		"Input.Echo password payload has no text field")
	check(not decoder.decode(Protocol.MMAPPER_INPUT_ECHO, '{"source":123}') and decoder.last_drop.begins_with(ProtocolDecoder.DROP_BAD_SHAPE),
		"Input.Echo rejects non-string source")

	var link := MumeLink.new()
	var transport := RecordingTransport.new()
	link.use_transport(transport)
	link.set_state("connected")
	var sink: CommandSink = CommandSink.over(link)
	var vitals := CharVitals.new()
	vitals.listen(link)
	var gate := SessionGate.new()
	var clock_sec: Array[float] = [10.0]
	gate.clock = func() -> float: return clock_sec[0]
	gate.sink_source = func() -> CommandSink: return sink
	gate.vitals_source = func() -> CharVitals: return vitals
	gate.listen(link)

	link.receive('MMapper.Session.State {"role":"shared","upstream":"connected","game":"playing"}')
	link.receive('Room.Chars.Set []')
	link.receive('Char.Vitals {"hp":100,"maxhp":100}')
	clock_sec[0] = 20.0
	check(gate.auto_wait().is_empty(), "gate is quiet after quiet_seconds: '%s'" % gate.auto_wait())

	link.receive('MMapper.Input.Echo {"source":"telnet","text":"flee"}')
	check(gate.auto_wait() == SessionGate.TOO_SOON, "telnet Input.Echo stirs SessionGate")
	clock_sec[0] = 26.0
	check(gate.auto_wait().is_empty(), "gate clears after quiet_seconds")

	link.receive('MMapper.Input.Echo {"source":"telnet"}')
	check(gate.auto_wait() == SessionGate.TOO_SOON, "password-mode telnet Input.Echo still stirs SessionGate")
	clock_sec[0] = 32.0
	check(gate.auto_wait().is_empty(), "gate clears again after quiet_seconds")

	link.receive('MMapper.Input.Echo {"source":"mmapper","text":"look"}')
	check(gate.auto_wait().is_empty(), "mmapper Input.Echo does not stir SessionGate")

	vitals.free()
	link.free()

func check_trackers() -> void:
	var capture := ExamineCapture.new()
	check(capture.idle(), "ExamineCapture starts idle")
	capture.external_command("")
	check(capture.idle() and capture.prompts_awaited() == 0, "empty external_command leaves ExamineCapture idle")
	capture.external_command("flee")
	check(not capture.idle() and capture.prompts_awaited() == 1, "telnet external_command increments awaited prompts")

	var model := ActionModel.new()
	model.load_rules()
	var t: Array[float] = [100.0]
	model.clock = func() -> float: return t[0]
	model.press(&"assist", {"id": "7"}, 100.0)
	model.external_command("flee")
	var refused: Dictionary = model.refused_event({"text": "You cannot do that right now.", "reason": "unknown"})
	check(not bool(refused.get("answered", false)), "external telnet command clears ActionModel pending press")

	var followers := FollowersState.new()
	followers.clock = func() -> float: return t[0]
	followers.asked(FollowersState.FOLLOW, "Grayelf")
	check(followers.waiting(FollowersState.FOLLOW, "Grayelf"), "FollowersState tracks pending follow")
	followers.external_command("flee")
	check(not followers.waiting(FollowersState.FOLLOW, "Grayelf"), "telnet flee clears FollowersState pending wait")

	var orders := OrderBar.new()
	orders.pending["assist"] = {"at": 100.0, "target": -1, "command": "order followers assist"}
	orders.external_command("flee")
	check(orders.pending.is_empty(), "telnet flee clears OrderBar pending orders")
	orders.free()

func check_shared_layout() -> void:
	var hud := Hud.new()
	var console := ConsolePanel.new()
	root.add_child(hud)
	hud.attach(console, [])
	hud.gate.set_in_game(true)
	await process_frame
	hud.layout()
	check(console.visible, "console starts visible in driving mode")
	check(hud.info.visible and hud.frame.visible and hud.minimap.visible and hud.group.visible,
		"HUD panels stay visible in driving mode")

	hud.set_shared_mode(true)
	hud.layout()
	check(not console.visible, "shared mode hides console by default")
	check(hud.info.visible and hud.frame.visible and hud.minimap.visible and hud.group.visible,
		"shared mode keeps room panel, vitals, minimap and group visible")

	hud.set_console_shown(true)
	hud.process_frame_work(0.1)
	check(console.visible, "explicitly restoring console keeps it visible in shared mode")

	hud.set_shared_mode(false)
	hud.layout()
	check(console.visible and hud.console_shown(), "returning to driving restores console visibility")

	hud.set_hide_console_in_shared(false)
	hud.set_shared_mode(true)
	hud.layout()
	check(console.visible, "disabling hide_console_in_shared keeps console visible in shared mode")

	var saved: Dictionary = hud.settings()
	check(not bool(saved.get("hide_console_in_shared", true)), "Hud.settings saves hide_console_in_shared")
	hud.restore_settings({"hide_console_in_shared": true})
	check(hud.hide_console_in_shared and not console.visible, "Hud.restore_settings restores hide_console_in_shared")

	hud.queue_free()
	await process_frame
