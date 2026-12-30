# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var server := TCPServer.new()
	var port: int = 0
	for candidate: int in range(47321, 47400):
		if server.listen(candidate, "127.0.0.1") == OK:
			port = candidate
			break
	check(port > 0, "a local listener for the handshake")
	var round_trip: float = LinkQuality.handshake_ms("127.0.0.1", port)
	check(round_trip >= 0.0 and round_trip < float(LinkQuality.TIMEOUT_MSEC), "a handshake that is answered is its round trip, in ms: %s" % round_trip)
	server.stop()
	check(LinkQuality.handshake_ms("127.0.0.1", port) == LinkQuality.BLOCKED, "a port that refuses is blocked, not lost")
	check(LinkQuality.handshake_ms("no-such-host.invalid") == LinkQuality.BLOCKED, "a host that is not found is blocked")

	var link := LinkStatus.new()
	root.add_child(link)
	var quality: LinkQuality = link.quality
	quality.set_process(false)
	var pings: Array[int] = [0]
	quality.launch = func() -> void: pings[0] += 1
	link.use(CoreTransport.new())
	check(link.embedded() and quality.host == CoreTransport.DEFAULT_HOST and quality.secure == "TLS", "the core's host, TLS: %s %s" % [quality.host, quality.secure])
	link.show_state("connecting")
	quality.tick(30.0)
	check(pings[0] == 0 and link.words() == "MUME connecting" and not link.tooltip_text.contains("ping"), "connecting: no ping, '%s'" % link.words())
	check(link.colour() == HudStyle.ink(link, &"text_dim"), "connecting is dim")
	link.show_state("connected")
	quality.tick(30.0)
	check(pings[0] == 0 and link.words() == "MUME connecting", "the core up, MUME not yet: no ping, '%s'" % link.words())
	link.show_state("connected", "connected", "driving")
	check(link.words() == "Connected" and link.tooltip_text.contains("ping: measuring"), "before the first sample: '%s' / '%s'" % [link.words(), link.tooltip_text])
	quality.tick(0.1)
	check(pings[0] == 1, "the first measurement at once")
	quality.tick(2.0)
	check(pings[0] == 1, "none before INTERVAL")
	quality.tick(LinkQuality.INTERVAL)
	check(pings[0] == 2, "the next after INTERVAL")
	quality.launch = quality.start_ping
	quality.measure = func(_to_host: String) -> float: return 31.0
	var no_ping: String = OS.get_environment(LinkQuality.NO_PING_ENV)
	OS.set_environment(LinkQuality.NO_PING_ENV, "0")
	quality.tick(LinkQuality.INTERVAL)
	check(await await_until(func() -> bool:
		quality.tick(0.0)
		return quality.samples.size() == 1, 5.0, "the measurement"), "measured on a worker, taken on a later frame")
	check(str(quality.samples) == str([31.0]), "the worker's round trip is the sample: %s" % str(quality.samples))
	quality.tick(LinkQuality.INTERVAL)
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving")
	await await_until(func() -> bool:
		quality.tick(0.0)
		return quality.samples.size() == 1, 2.0, "a fresh sample")
	check(quality.samples.size() <= 1, "a measurement begun before a new connection is not counted in it: %s" % str(quality.samples))
	OS.set_environment(LinkQuality.NO_PING_ENV, no_ping)
	quality.launch = func() -> void: pings[0] += 1
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving")

	for ms: float in [25.0, 28.0, 31.0]:
		quality.take(ms)
	check(link.words() == "Connected 28ms and 0%", "both always: '%s'" % link.words())
	check(link.colour() == HudStyle.ink(link, &"good"), "under 150 ms and 2 %: moss")
	check(link.tooltip_text.contains("ping 28 ms ±2 (min 25, max 31) · loss 0% · mume.org (TLS)") \
		and link.tooltip_text.begins_with(link.words() + "\n") and link.tooltip_text.ends_with(link.click_words()), "the tooltip: '%s'" % link.tooltip_text)
	for i: int in range(8):
		quality.take(28.0)
	quality.take(LinkQuality.LOST)
	check(quality.samples.size() == LinkQuality.WINDOW and link.words() == "Connected 28ms and 8%", "one lost in twelve: '%s'" % link.words())
	check(link.colour() == HudStyle.ink(link, &"warning"), "8 %% loss: warm")
	quality.take(31.0)
	check(quality.samples.size() == LinkQuality.WINDOW, "the oldest goes beyond WINDOW")
	for i: int in range(LinkQuality.WINDOW):
		quality.take(400.0)
	check(link.words() == "Connected 400ms and 0%" and link.colour() == HudStyle.ink(link, &"danger"),
		"beyond 300 ms: brick, '%s'" % link.words())
	link.show_state("connected", "connected", "driving", "rented")
	check(link.words() == "Connected 400ms and 0% · rented", "rented keeps the samples, the away word after: '%s'" % link.words())
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving", "rented")
	check(link.words() == "Connected · rented", "a new connection forgets the samples; the away word stays: '%s'" % link.words())
	for i: int in range(3):
		quality.take(LinkQuality.BLOCKED)
	check(link.words() == "Connected · ping blocked · rented" and link.tooltip_text.contains("ping blocked"),
		"blocked, never 100%% loss: '%s' / '%s'" % [link.words(), link.tooltip_text])
	check(not quality.silent(), "a network that never let a ping through is no lost connection")

	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving")
	var told: Array[bool] = []
	quality.silence_changed.connect(func(on: bool) -> void: told.append(on))
	quality.take(28.0)
	for sample: float in [LinkQuality.LOST, LinkQuality.BLOCKED]:
		quality.take(sample)
	check(told.is_empty() and not link.broken(), "two pings lost: the link still stands")
	quality.take(LinkQuality.BLOCKED)
	check(told == [true] and link.broken() and link.words() == "MUME does not answer" and link.colour() == HudStyle.ink(link, &"danger")
		and link.tooltip_text.contains("the last 3 pings"), "three in a row after an answer: a broken link in red, '%s'" % link.tooltip_text)
	for i: int in range(LinkQuality.WINDOW):
		quality.take(LinkQuality.BLOCKED)
	check(told == [true] and link.broken(), "said once, and it stays while nothing answers")
	quality.take(28.0)
	check(told == [true, false] and not link.broken(), "an answer mends it")
	link.show_state("connected", "disconnected", "driving")
	check(link.broken(), "MMapper there and MUME not: a broken link")
	link.show_state("disconnected")
	link.show_state("connected", "connected", "observing")
	quality.take(30.0)
	check(link.words() == "Watching 30ms and 0%", "watching keeps its word: '%s'" % link.words())
	link.show_state("disconnected")
	var before: int = pings[0]
	quality.tick(30.0)
	check(pings[0] == before and link.words() == "MUME disconnected" and not link.tooltip_text.contains("ping")
		and link.colour() == HudStyle.ink(link, &"danger"), "disconnected: no ping, '%s'" % link.words())

	link.use(WebSocketTransport.new())
	check(not link.embedded() and quality.host == "mume.org" and quality.secure.is_empty(), "an external MMapper: mume.org")
	link.show_state("connecting")
	check(link.words() == "MMapper connecting", "MMapper's words: '%s'" % link.words())
	link.show_state("connected", "connected", "driving")
	quality.tick(0.1)
	check(pings[0] == before + 1, "pinged once connected")
	var field := PingField.new()
	root.add_child(field)
	field.bind(quality)
	check(field.rows == PackedStringArray(["— ms", "— %"]), "the ping field shows dashes before a sample: %s" % field.rows)
	quality.take(28.0)
	check(field.rows == PackedStringArray(["28 ms", "0%"]) and field.inks[0] == &"good" and field.tooltip_text.begins_with("28 ms · loss 0%\n") and field.tooltip_text.split("\n").size() == 3,
		"built-in or MMapper alike, the ping field shows ping and loss: %s / '%s'" % [field.rows, field.tooltip_text])
	check(link.words() == "Connected" and link.colour() == HudStyle.ink(link, &"good")
		and link.tooltip_text.contains("ping 28 ms ±0 (min 28, max 28) · loss 0% · mume.org"), "text unchanged, quality in the tooltip: '%s' / '%s'" % [link.words(), link.tooltip_text])
	field.free()
	link.free()

	if not failed:
		print("PASS: link quality")
	end_test(1 if failed else 0)
