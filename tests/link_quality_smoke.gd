# tier: fast
extends "res://tests/test_support.gd"

# FEAT.465, FEAT.466: the link to MUME's quality (LinkQuality, the fact link.quality) and the link mark that shows it
# (LinkStatus), synthetic, no map, nothing sent off the machine: MMapper.Link.Ping is fed through an OfflineLink, and the
# ICMP probe is a fake with IcmpProbe's methods.
#
#   - MMapper.Input.Ping {} goes out only while the link to MUME is connected, at once and every INTERVAL;
#   - the probe starts on connect and stops on disconnect; an OfflineLink gets no native probe;
#   - before MMapper answers (an older MMapper never does) the number is the probe's: "Connected 26ms and 3%";
#   - MMapper's answers give the number: "Connected 28ms and 3%", the tooltip "MUME 28 ms ±2 (min 25, max 31) · network
#     26 ms · loss 3% · mume.org (TLS)";
#   - loss n/a (not_allowed, unresolved, no probe): "Connected 28ms", the tooltip says why;
#   - the colour band, rented, watching, and a separate MMapper keeping its words.
#
#   ./run.sh --headless --script tests/link_quality_smoke.gd

var failed: bool = false

## IcmpProbe's methods, fed by hand.
class FakeProbe extends RefCounted:
	var host: String = ""
	var interval_ms: int = 0
	var running: bool = false
	var said: String = "ok"
	var results: Array = []
	func start(to_host: String, every_ms: int) -> void:
		host = to_host
		interval_ms = every_ms
		running = true
	func stop() -> void:
		running = false
	func take_results() -> Array:
		var out: Array = results
		results = []
		return out
	func state() -> String:
		return said

func pings_sent(offline: OfflineLink) -> int:
	var count: int = 0
	for frame: Array in offline.packages:
		if frame[0] == Protocol.MMAPPER_INPUT_PING:
			count += 1
			check(frame[1] is Dictionary and (frame[1] as Dictionary).is_empty(), "MMapper.Input.Ping carries {}")
	return count

func run() -> void:
	check(MumeLink.MODULES.has(Protocol.SUBSCRIBE_MMAPPER_LINK), "the client subscribes to MMapper.Link (else no answer comes)")
	var offline := OfflineLink.new()
	var link := LinkStatus.new()
	root.add_child(link)
	var quality: LinkQuality = link.quality
	quality.set_process(false)
	quality.listen(offline)
	var sink: CommandSink = CommandSink.over(offline)
	quality.send_package = sink.send_package
	check(not quality.make_probe.is_valid(), "an OfflineLink gets no native probe")
	var probes: Array[FakeProbe] = []
	var said: Array[String] = ["ok"]
	quality.make_probe = func() -> Object:
		var probe := FakeProbe.new()
		probe.said = said[0]
		probes.append(probe)
		return probe
	link.use(CoreTransport.new())
	check(link.embedded() and quality.host == CoreTransport.DEFAULT_HOST and quality.secure == "TLS", "the core's host, TLS: %s %s" % [quality.host, quality.secure])

	# Not connected: nothing asked, no probe.
	link.show_state("connecting")
	quality.tick(30.0)
	check(pings_sent(offline) == 0 and probes.is_empty() and link.words.text == "MUME connecting" and link.tooltip_text.is_empty(),
		"connecting: nothing measured, '%s'" % link.words.text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"text_dim"), "connecting is dim")
	link.show_state("connected")
	quality.tick(30.0)
	check(pings_sent(offline) == 0 and probes.is_empty() and link.words.text == "MUME connecting", "the core up, MUME not yet: '%s'" % link.words.text)
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 99}]])
	check(quality.pings.is_empty(), "an answer while not live is ignored")

	# Connected: the probe starts, MMapper.Input.Ping at once and every INTERVAL.
	link.show_state("connected", "connected", "driving")
	check(probes.size() == 1 and probes[0].running and probes[0].host == "mume.org" and probes[0].interval_ms == LinkQuality.PROBE_INTERVAL_MS,
		"the probe starts on connect, to MUME's host")
	check(link.words.text == "Connected" and link.tooltip_text == "measuring · mume.org (TLS)", "before the first sample: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	quality.tick(0.1)
	check(pings_sent(offline) == 1, "the first MMapper.Input.Ping at once")
	quality.tick(2.0)
	check(pings_sent(offline) == 1, "none before INTERVAL")
	quality.tick(LinkQuality.INTERVAL)
	check(pings_sent(offline) == 2, "the next after INTERVAL")

	# Before MMapper answers: the probe's round trip is the number (an MMapper without Core.Ping).
	for i: int in range(29):
		probes[0].results.append({"rtt_ms": 26.0})
	probes[0].results.append({"lost": true})
	quality.tick(0.1)
	check(quality.network.size() == 30 and link.words.text == "Connected 26ms and 3%", "no MMapper.Link.Ping yet: the probe's number, '%s'" % link.words.text)
	check(link.tooltip_text == "network 26 ms ±0 (min 26, max 26) · loss 3% · mume.org (TLS)", "the tooltip from the probe alone: '%s'" % link.tooltip_text)

	# MMapper answers: MUME's number.
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 25}], [Protocol.MMAPPER_LINK_PING, {"rttMs": 28}],
		[Protocol.MMAPPER_LINK_PING, {"rttMs": 31}]])
	check(link.words.text == "Connected 28ms and 3%", "the user's words: '%s'" % link.words.text)
	check(link.tooltip_text == "MUME 28 ms ±2 (min 25, max 31) · network 26 ms · loss 3% · mume.org (TLS)", "the tooltip: '%s'" % link.tooltip_text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"warning"), "3 %% loss: warm")
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"lost": true}]])
	check(quality.pings.size() == 4 and link.words.text == "Connected 28ms and 3%", "a lost Core.Ping is kept, the average of the answers stays: '%s'" % link.words.text)
	for i: int in range(LinkQuality.PROBE_WINDOW):
		probes[0].results.append({"rtt_ms": 26.0})
	quality.tick(0.1)
	check(quality.network.size() == LinkQuality.PROBE_WINDOW and link.words.text == "Connected 28ms and 0%", "the probe keeps PROBE_WINDOW echoes: '%s'" % link.words.text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good"), "under 150 ms and 2 %: moss")
	for i: int in range(LinkQuality.WINDOW):
		quality.take(400.0)
	check(quality.pings.size() == LinkQuality.WINDOW and link.words.text == "Connected 400ms and 0%"
		and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"danger"), "beyond 300 ms: brick, '%s'" % link.words.text)
	link.show_state("connected", "connected", "driving", "rented")
	check(link.words.text == "Connected 400ms and 0% · rented", "rented keeps the samples, the away word after: '%s'" % link.words.text)

	# A new connection forgets; the probe stops on disconnect.
	link.show_state("connected", "connecting", "driving")
	check(not probes[0].running and quality.pings.is_empty() and quality.network.is_empty(), "the probe stops when MUME goes")
	link.show_state("disconnected")
	var asked: int = pings_sent(offline)
	quality.tick(30.0)
	check(pings_sent(offline) == asked and link.words.text == "MUME disconnected" and link.tooltip_text.is_empty()
		and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"danger"), "disconnected: nothing asked, '%s'" % link.words.text)

	# Loss n/a: the system does not allow ping.
	said[0] = "not_allowed"
	link.show_state("connected", "connected", "driving")
	check(probes.size() == 2 and probes[1].running, "a new probe on the new connection")
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 28}]])
	quality.tick(0.1)
	check(link.words.text == "Connected 28ms", "loss n/a: '%s'" % link.words.text)
	check(link.tooltip_text == "MUME 28 ms ±0 (min 28, max 28) · loss n/a: this system does not allow ping · mume.org (TLS)",
		"the tooltip says why: '%s'" % link.tooltip_text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good"), "loss n/a counts as none in the band")
	# A probe refused later than its start (the thread's socket): read on the next tick.
	link.show_state("disconnected")
	said[0] = "ok"
	link.show_state("connected", "connected", "driving")
	probes[2].said = "unresolved"
	quality.tick(0.1)
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 30}]])
	check(link.words.text == "Connected 30ms" and link.tooltip_text.contains("loss n/a: mume.org not found"), "unresolved: '%s' / '%s'" % [link.words.text, link.tooltip_text])

	# No probe at all (the extension not built) and an MMapper without Core.Ping: just "Connected".
	link.show_state("disconnected")
	quality.make_probe = Callable()
	link.show_state("connected", "connected", "observing")
	quality.tick(0.1)
	check(link.words.text == "Watching" and link.tooltip_text == "measuring · loss n/a: no ping probe in this build · mume.org (TLS)",
		"no probe, no answer: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 30}]])
	check(link.words.text == "Watching 30ms", "watching keeps its word: '%s'" % link.words.text)

	# A separate MMapper: its words; the quality in the tooltip only.
	link.use(WebSocketTransport.new())
	check(not link.embedded() and quality.host == "mume.org" and quality.secure.is_empty(), "an external MMapper: mume.org")
	link.show_state("connecting")
	check(link.words.text == "MMapper connecting", "MMapper's words: '%s'" % link.words.text)
	link.show_state("connected", "connected", "driving")
	offline.feed([[Protocol.MMAPPER_LINK_PING, {"rttMs": 28}]])
	check(link.words.text == "Connected" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good")
		and link.tooltip_text == "MUME 28 ms ±0 (min 28, max 28) · loss n/a: no ping probe in this build · mume.org",
		"text unchanged, quality in the tooltip: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	link.free()
	offline.free()

	if not failed:
		print("PASS: link quality")
	end_test(1 if failed else 0)
