# tier: fast
extends "res://tests/test_support.gd"


const LINUX_OK: String = """PING mume.org (193.134.218.98) 56(84) bytes of data.
64 bytes from 193.134.218.98: icmp_seq=1 ttl=47 time=24.5 ms

--- mume.org ping statistics ---
1 packets transmitted, 1 received, 0% packet loss, time 0ms
rtt min/avg/max/mdev = 24.549/24.549/24.549/0.000 ms
"""
const LINUX_LOST: String = """PING mume.org (193.134.218.98) 56(84) bytes of data.

--- mume.org ping statistics ---
1 packets transmitted, 0 received, 100% packet loss, time 0ms
"""
const LINUX_NOT_PERMITTED: String = "ping: socket: Operation not permitted\n"
const LINUX_UNREACHABLE: String = "ping: connect: Network is unreachable\n"
const WINDOWS_OK: String = """
Pinging mume.org [193.134.218.98] with 32 bytes of data:
Reply from 193.134.218.98: bytes=32 time=31ms TTL=47

Ping statistics for 193.134.218.98:
    Packets: Sent = 1, Received = 1, Lost = 0 (0% loss),
Approximate round trip times in milli-seconds:
    Minimum = 31ms, Maximum = 31ms, Average = 31ms
"""
const WINDOWS_GERMAN: String = """Antwort von 193.134.218.98: Bytes=32 Zeit=28ms TTL=47
    Pakete: Gesendet = 1, Empfangen = 1, Verloren = 0
    Minimum = 28ms, Maximum = 28ms, Mittelwert = 28ms
"""
const WINDOWS_FRENCH: String = "Réponse de 193.134.218.98 : octets=32 temps=27 ms TTL=47\n"
const WINDOWS_FAST: String = "Reply from 10.0.0.1: bytes=32 time<1ms TTL=64\n"
const WINDOWS_LOST: String = """Request timed out.

Ping statistics for 193.134.218.98:
    Packets: Sent = 1, Received = 0, Lost = 1 (100% loss),
"""
const WINDOWS_GERMAN_LOST: String = "Zeitüberschreitung der Anforderung.\n    Pakete: Gesendet = 1, Empfangen = 0, Verloren = 1\n    (100% Verlust),\n"
const WINDOWS_NO_HOST: String = "Ping request could not find host mume.org. Please check the name and try again.\n"
const WINDOWS_UNREACHABLE: String = "Reply from 192.168.1.1: Destination host unreachable.\n    Packets: Sent = 1, Received = 1, Lost = 0 (0% loss),\n"

var failed: bool = false

func run() -> void:
	for case: Array in [[LINUX_OK, 24.5], [WINDOWS_OK, 31.0], [WINDOWS_GERMAN, 28.0], [WINDOWS_FRENCH, 27.0], [WINDOWS_FAST, 1.0],
			["64 bytes from x: icmp_seq=0 ttl=47 time=25.012 ms\n", 25.012]]:
		check(is_equal_approx(LinkQuality.parse(str(case[0])), float(case[1])), "a reply reads %s ms: %s" % [case[1], LinkQuality.parse(str(case[0]))])
	for output: String in [LINUX_LOST, WINDOWS_LOST, WINDOWS_GERMAN_LOST]:
		check(LinkQuality.parse(output) == LinkQuality.LOST, "no reply, 100%% loss is lost: %s" % output.left(30))
	for output: String in [LINUX_NOT_PERMITTED, LINUX_UNREACHABLE, WINDOWS_NO_HOST, WINDOWS_UNREACHABLE, "", "bash: ping: command not found"]:
		check(LinkQuality.parse(output) == LinkQuality.BLOCKED, "blocked or missing, not lost: '%s'" % output.left(30))
	check(LinkQuality.command_for("Windows", "mume.org")[1] == PackedStringArray(["-t", "-w", "2000", "mume.org"])
		and LinkQuality.command_for("Linux", "mume.org")[1] == PackedStringArray(["-n", "-i", "5", "mume.org"])
		and LinkQuality.command_for("macOS", "mume.org")[1] == PackedStringArray(["-n", "-i", "5", "mume.org"]),
		"one ping that keeps pinging, every INTERVAL where the system lets it choose")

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
	check(pings[0] == 0 and link.words.text == "MUME connecting" and link.tooltip_text.is_empty(), "connecting: no ping, '%s'" % link.words.text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"text_dim"), "connecting is dim")
	link.show_state("connected")
	quality.tick(30.0)
	check(pings[0] == 0 and link.words.text == "MUME connecting", "the core up, MUME not yet: no ping, '%s'" % link.words.text)
	link.show_state("connected", "connected", "driving")
	check(link.words.text == "Connected" and link.tooltip_text.begins_with("ping: measuring"), "before the first sample: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	quality.tick(0.1)
	check(pings[0] == 1, "the ping starts at once")
	for i: int in range(5):
		quality.tick(LinkQuality.INTERVAL)
	check(pings[0] == 1, "and is never started again while the link stays up: no process per sample")
	quality.period = LinkQuality.INTERVAL
	quality.hear("PING mume.org (193.134.218.98) 56(84) bytes of data.\n64 bytes from 193.134.218.98: icmp_seq=1 ttl=47 time=24.5 ms\n64 bytes from 193.134.218.98: icmp_seq=2 ttl=47 ti")
	check(str(quality.samples) == str([24.5]), "each reply line is a sample as it comes: %s" % str(quality.samples))
	quality.hear("me=26.5 ms\n")
	check(str(quality.samples) == str([24.5, 26.5]), "a line cut between two reads is read whole: %s" % str(quality.samples))
	quality.pass_time(LinkQuality.INTERVAL)
	check(quality.samples.size() == 2, "a reply not yet due is not lost")
	quality.pass_time(LinkQuality.GRACE + 0.1)
	check(str(quality.samples) == str([24.5, 26.5, LinkQuality.LOST]), "a reply that does not come in its time is lost, in any language: %s" % str(quality.samples))
	quality.hear("Zeit=28ms\n")
	quality.pass_time(LinkQuality.INTERVAL + LinkQuality.GRACE - 0.1)
	check(str(quality.samples) == str([24.5, 26.5, LinkQuality.LOST, 28.0]), "a reply restarts the clock: %s" % str(quality.samples))
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving")
	quality.tick(0.1)
	check(pings[0] == 2 and quality.samples.is_empty(), "a new connection starts one new ping and forgets the samples")
	quality.hear(LINUX_NOT_PERMITTED)
	quality.ended()
	check(str(quality.samples) == str([LinkQuality.BLOCKED]), "a ping that ends without a reply says why: %s" % str(quality.samples))
	quality.tick(LinkQuality.INTERVAL)
	check(pings[0] == 2, "and is not started again until the link comes up again")
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving")

	for ms: float in [25.0, 28.0, 31.0]:
		quality.take(ms)
	check(link.words.text == "Connected 28ms and 0%", "both always: '%s'" % link.words.text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good"), "under 150 ms and 2 %: moss")
	check(link.tooltip_text == "ping 28 ms ±2 (min 25, max 31) · loss 0% · mume.org (TLS)", "the tooltip: '%s'" % link.tooltip_text)
	for i: int in range(8):
		quality.take(28.0)
	quality.take(LinkQuality.parse(LINUX_LOST))
	check(quality.samples.size() == LinkQuality.WINDOW and link.words.text == "Connected 28ms and 8%", "one lost in twelve: '%s'" % link.words.text)
	check(link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"warning"), "8 %% loss: warm")
	quality.take(LinkQuality.parse(WINDOWS_OK))
	check(quality.samples.size() == LinkQuality.WINDOW, "the oldest goes beyond WINDOW")
	for i: int in range(LinkQuality.WINDOW):
		quality.take(400.0)
	check(link.words.text == "Connected 400ms and 0%" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"danger"),
		"beyond 300 ms: brick, '%s'" % link.words.text)
	link.show_state("connected", "connected", "driving", "rented")
	check(link.words.text == "Connected 400ms and 0% · rented", "rented keeps the samples, the away word after: '%s'" % link.words.text)
	link.show_state("connected", "connecting", "driving")
	link.show_state("connected", "connected", "driving", "rented")
	check(link.words.text == "Connected · rented", "a new connection forgets the samples; the away word stays: '%s'" % link.words.text)
	for i: int in range(3):
		quality.take(LinkQuality.parse(LINUX_NOT_PERMITTED))
	check(link.words.text == "Connected · ping blocked · rented" and link.tooltip_text.begins_with("ping blocked"),
		"blocked, never 100%% loss: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	link.show_state("disconnected")
	link.show_state("connected", "connected", "observing")
	quality.take(30.0)
	check(link.words.text == "Watching 30ms and 0%", "watching keeps its word: '%s'" % link.words.text)
	link.show_state("disconnected")
	var before: int = pings[0]
	quality.tick(30.0)
	check(pings[0] == before and link.words.text == "MUME disconnected" and link.tooltip_text.is_empty()
		and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"danger"), "disconnected: no ping, '%s'" % link.words.text)

	link.use(WebSocketTransport.new())
	check(not link.embedded() and quality.host == "mume.org" and quality.secure.is_empty(), "an external MMapper: mume.org")
	link.show_state("connecting")
	check(link.words.text == "MMapper connecting", "MMapper's words: '%s'" % link.words.text)
	link.show_state("connected", "connected", "driving")
	quality.tick(0.1)
	check(pings[0] == before + 1, "pinged once connected")
	quality.take(LinkQuality.parse(WINDOWS_GERMAN))
	check(link.words.text == "Connected" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good")
		and link.tooltip_text == "ping 28 ms ±0 (min 28, max 28) · loss 0% · mume.org", "text unchanged, quality in the tooltip: '%s' / '%s'" % [link.words.text, link.tooltip_text])
	link.free()

	if not failed:
		print("PASS: link quality")
	end_test(1 if failed else 0)
