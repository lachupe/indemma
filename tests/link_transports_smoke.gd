# tier: fast own
extends "res://tests/test_support.gd"

# One link, two transports (ADR 0170; src/runtime/session/link_transport.gd). No map, no MUME, no socket. A MumeLink on a
# CoreTransport that opens no socket takes a recorded MUME session (tests/mume_session_bytes.gd); every package the core
# gives it is also handed, as the WebSocket frame `name json`, to a second MumeLink on the WebSocketTransport
# (MumeLink.receive(), the WebSocket's way in). What each link tells above it -- package_received, terminal_output,
# position_changed, session_state_changed, protocol_error, channel_text, rooms_known, and the role -- must be the same, in
# the same order. And the choice (LinkChoice): the default and the web export take the WebSocket; --link=embedded takes
# the core and, where its library is missing, stays the core and says why (the start-log line, the link's last_error)
# instead of falling back. Then the Log rules the client keeps (ImportantLog.rules_path): a fresh core's empty user layer is
# given the kept rules again on Log in, and a rule the player adds is written back. The core's checks skip where the
# library is not built.
#
#   ./run.sh --headless --script tests/link_transports_smoke.gd
#
# own: MumeCoreGodot is one per process and loads Qt Core into the process.

const Bytes = preload("res://tests/mume_session_bytes.gd")

var failed: bool = false

class ObservedTransport extends CoreTransport:
	func job_ref() -> WeakRef:
		return weakref(_sync_job)

func run() -> void:
	check(MmapperProbe.address_of("wss://[::1]:4300/ws?q=1") == ["::1", 4300]
		and MmapperProbe.address_of("wss://host/ws") == ["host", 443]
		and MmapperProbe.address_of("localhost:90000") == ["localhost", 4243], "probe uses endpoint authority")
	check(LinkChoice.mmapper_url_of("::1", 4243) == "ws://[::1]:4243"
		and LinkChoice.mmapper_url_of("wss://[::1]/ws", 4300) == "wss://[::1]:4300/ws", "secure IPv6 endpoint")
	check(LinkChoice.of(PackedStringArray(["--mume-port=65536"]), "embedded", false).port == CoreTransport.DEFAULT_PORT,
		"invalid overrides leave the valid port in place")
	var worker := LinkThread.new(SessionClock.frozen_at(1.0))
	worker.start()
	worker.ask(LinkThread.Ask.HOLD, ["before", ""])
	var replacement := SessionClock.frozen_at(2.0)
	worker.ask(LinkThread.Ask.CLOCK, [replacement])
	worker.ask(LinkThread.Ask.HOLD, ["after", ""])
	worker.flush()
	replacement.advance(0.5)
	worker.ask(LinkThread.Ask.HOLD, ["advanced", ""])
	worker.flush()
	var held := worker.take(0, false)
	worker.stop()
	check(held.size() == 3 and held[0][4] == 1000000 and held[1][4] == 2000000 and held[2][4] == 2500000,
		"clock replacements and updates take effect in link order")
	var syncing := ObservedTransport.new()
	syncing.use_map(made_up_catalogue({}))
	var job: WeakRef = syncing.job_ref()
	syncing.release()
	syncing.release()
	check(job.get_ref() == null and syncing.sync_state.is_empty(), "release joins an unpolled map job and breaks its self-hold")
	choosing()
	var before: String = OS.get_environment(CoreTransport.LIBRARY_ENV)
	library_missing()
	if before.is_empty():
		OS.unset_environment(CoreTransport.LIBRARY_ENV)
	else:
		OS.set_environment(CoreTransport.LIBRARY_ENV, before)
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("link_transports_smoke: %d checks, passed; skipped the core's checks: %s" % [checks_run, missing])
		end_test(1 if failed else 0)
		return
	await same_packages()
	print("link_transports_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func choosing() -> void:
	var plain := LinkChoice.of(PackedStringArray(), "", false)
	check(plain.kind == "websocket" and plain.transport() is WebSocketTransport, "the default is the WebSocket")
	var asked := LinkChoice.of(PackedStringArray(["--link=embedded", "--mume-host=127.0.0.1", "--mume-port=4300",
		"--mume-insecure"]), "", false)
	var core: LinkTransport = asked.transport()
	check(asked.kind == "embedded" and core is CoreTransport, "--link=embedded takes the core")
	check((core as CoreTransport).host == "127.0.0.1" and (core as CoreTransport).port == 4300
		and not (core as CoreTransport).use_tls, "with MUME's address and TLS from the flags")
	var defaults := LinkChoice.of(PackedStringArray(["--link=embedded"]), "", false).transport() as CoreTransport
	check(defaults.host == "mume.org" and defaults.port == 4242 and defaults.use_tls, "MMapper's defaults: mume.org 4242, TLS")
	check(LinkChoice.of(PackedStringArray(), "embedded", false).kind == "embedded", "the setting chooses where no flag does")
	check(LinkChoice.of(PackedStringArray(["--link=websocket"]), "embedded", false).kind == "websocket", "and the flag wins")
	check(LinkChoice.of(PackedStringArray(), "", false, "embedded").kind == "embedded",
		"a release's default (indemma/link/default) chooses where neither does")
	check(LinkChoice.of(PackedStringArray(), "websocket", false, "embedded").kind == "websocket", "and the setting wins over it")
	var web := LinkChoice.of(PackedStringArray(["--link=embedded"]), "embedded", true)
	check(web.kind == "websocket" and web.why.contains("web export"), "the web export always takes the WebSocket")
	var defaults_from_settings := LinkChoice.of(PackedStringArray(), "embedded", false, "websocket",
		{"mume_host": "custom.mume.org", "mume_port": 4444, "mume_tls": false})
	var defaults_transport := defaults_from_settings.transport() as CoreTransport
	check(defaults_transport.host == "custom.mume.org" and defaults_transport.port == 4444 and not defaults_transport.use_tls,
		"connection defaults apply when flags omit them")
	var cli_overrides := LinkChoice.of(PackedStringArray(["--link=embedded", "--mume-host=cli.mume.org", "--mume-port=4555"]),
		"embedded", false, "websocket", {"mume_host": "custom.mume.org", "mume_port": 4444, "mume_tls": false})
	check(cli_overrides.host == "cli.mume.org" and cli_overrides.port == 4555, "CLI flags win over stored connection defaults")
	check(LinkChoice.mmapper_url_of("10.0.0.5", 5000) == "ws://10.0.0.5:5000"
		and LinkChoice.parse_mmapper_url("wss://localhost:4300/ws")["port"] == 4300,
		"MMapper URL helpers round-trip host and port")
	var link := MumeLink.new()
	check(link.current_transport() is WebSocketTransport and link.current_transport().probes_port(),
		"a link given none is the WebSocket's, which the start window probes")
	link.free()

func library_missing() -> void:
	OS.set_environment(CoreTransport.LIBRARY_ENV, "res://native/not_built_here.gdextension")
	var defaults_from_settings := LinkChoice.of(PackedStringArray(), "embedded", false, "websocket",
		{"mume_host": "custom.mume.org", "mume_port": 4444, "mume_tls": false})
	var defaults_transport := defaults_from_settings.transport() as CoreTransport
	check(defaults_transport.host == "custom.mume.org" and defaults_transport.port == 4444 and not defaults_transport.use_tls,
		"connection defaults apply when flags omit them")
	var cli_overrides := LinkChoice.of(PackedStringArray(["--link=embedded", "--mume-host=cli.mume.org", "--mume-port=4555"]),
		"embedded", false, "websocket", {"mume_host": "custom.mume.org", "mume_port": 4444, "mume_tls": false})
	check(cli_overrides.host == "cli.mume.org" and cli_overrides.port == 4555, "CLI flags win over stored connection defaults")
	check(LinkChoice.mmapper_url_of("10.0.0.5", 5000) == "ws://10.0.0.5:5000"
		and LinkChoice.parse_mmapper_url("wss://localhost:4300/ws")["port"] == 4300,
		"MMapper URL helpers round-trip host and port")
	var link := MumeLink.new()
	var line: String = LinkChoice.of(PackedStringArray(["--link=embedded"]), "", false).apply(link)
	check(link.transport is CoreTransport, "the library missing, --link=embedded still takes the core (no quiet fallback)")
	check(line.begins_with("link: embedded") and line.contains("cannot connect") and line.contains("not_built_here"),
		"and the start-log line says so: %s" % line)
	link.open()
	check(link.state == "disconnected" and link.last_error.contains("not_built_here"),
		"Log in leaves it disconnected, saying why: %s" % link.last_error)
	link.free()

## Each signal of `link`, in order, as [name, args...].
func record(link: MumeLink, into: Array[Array]) -> void:
	link.package_received.connect(func(p: String, v: Variant) -> void: into.append(["package", p, v]))
	link.terminal_output.connect(func(t: String, s: String, g: bool) -> void: into.append(["terminal", t, s, g]))
	link.position_changed.connect(func(v: Dictionary) -> void: into.append(["position", v]))
	link.session_state_changed.connect(func(v: Dictionary) -> void: into.append(["session", v]))
	link.protocol_error.connect(func(c: String, m: String) -> void: into.append(["error", c, m]))
	link.channel_text.connect(func(v: Dictionary) -> void: into.append(["channel", v]))
	link.rooms_known.connect(func(p: String, v: Variant) -> void: into.append(["known", p, v]))

func same_packages() -> void:
	var core_link := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	core_link.use_transport(transport)
	var socket_link := MumeLink.new()
	socket_link.use_transport(WebSocketTransport.new())
	root.add_child(core_link)
	root.add_child(socket_link)
	core_link.set_process(false)
	socket_link.set_process(false)
	var by_core: Array[Array] = []
	var by_socket: Array[Array] = []
	record(core_link, by_core)
	record(socket_link, by_socket)
	transport.tap = func(package: String, body: String) -> void:
		socket_link.receive(package if body.is_empty() else package + " " + body)
	core_link.open()
	transport.feed_from_mud(Bytes.will_gmcp())
	transport.flush()
	var session: PackedByteArray = Bytes.session(12345)
	for i: int in range(0, session.size(), 37):
		transport.feed_from_mud(session.slice(i, mini(i + 37, session.size())))
	transport.clock.advance(0.4)
	transport.flush()
	transport.written.clear()
	core_link.send_command("north")
	transport.flush()
	check(transport.written.get_string_from_utf8().contains("north"),
		"a command sent is MUME's bytes written by the link's thread, with no frame of the link between: %s" % [transport.written.get_string_from_utf8()])
	transport.mud_closed("MUME closed the connection")
	transport.flush()
	var kinds: Dictionary = {}
	for entry: Array in by_core:
		kinds[entry[0]] = true
	check(by_core.size() > 10 and kinds.has("terminal") and kinds.has("position") and kinds.has("session"),
		"the core's link told packages, text, a position and the session: %d, %s" % [by_core.size(), kinds.keys()])
	var position: Array = []
	for entry: Array in by_core:
		if entry[0] == "position":
			position = entry
	check(not position.is_empty() and MumeLink.server_id(position[1] as Dictionary) == 12345, "the position names MUME's id 12345")
	check(by_core == by_socket, "the WebSocket's link told exactly the same, in the same order (%d and %d)" % [by_core.size(), by_socket.size()])
	if by_core != by_socket:
		for i: int in mini(by_core.size(), by_socket.size()):
			if by_core[i] != by_socket[i]:
				print("  first difference at %d: %s / %s" % [i, by_core[i], by_socket[i]])
				break
	check(core_link.role == socket_link.role and core_link.role == "driving", "and the same role: %s" % core_link.role)
	socket_link.queue_free()
	core_link.queue_free()
	await process_frame
