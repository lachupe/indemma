# tier: fast
extends "res://tests/test_support.gd"

const SECRET: String = "correct horse battery"

var failed: bool = false
var app: MapExplorer
var link: OfflineLink
var caller: StreamPeerTCP = null
var heard: PackedByteArray = []
var number: int = 0
var parting: String = ""

func _initialize() -> void:
	call_deferred("run")

func free_port() -> int:
	var probe := TCPServer.new()
	probe.listen(0, "127.0.0.1")
	var found: int = probe.get_local_port()
	probe.stop()
	return found

func call_in() -> StreamPeerTCP:
	var one := StreamPeerTCP.new()
	one.connect_to_host("127.0.0.1", number)
	await wait_until(func() -> bool:
		one.poll()
		return one.get_status() != StreamPeerTCP.STATUS_CONNECTING, 3.0)
	return one

func join() -> bool:
	heard.clear()
	caller = await call_in()
	return await reads("Connected to the running game")

func collect() -> void:
	if caller == null:
		return
	caller.poll()
	if caller.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var waiting: int = caller.get_available_bytes()
	if waiting > 0:
		var got: Array = caller.get_data(waiting)
		var bytes: PackedByteArray = got[1]
		heard.append_array(bytes)

func wait_until(met: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not met.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
		collect()
	return true

func words() -> String:
	return "".join(Array(heard).map(func(byte: int) -> String: return String.chr(byte) if byte > 0 else ""))

func reads(text: String, seconds: float = 3.0) -> bool:
	return await wait_until(func() -> bool: return words().contains(text), seconds)

func types(line: String) -> void:
	caller.put_data((line + "\r\n").to_utf8_buffer())
	await wait_until(func() -> bool: return false, 0.2)

func closed(one: StreamPeerTCP) -> bool:
	return await wait_until(func() -> bool:
		one.poll()
		if one.get_status() == StreamPeerTCP.STATUS_CONNECTED and one.get_available_bytes() > 0:
			parting = one.get_string(one.get_available_bytes())
		return one.get_status() != StreamPeerTCP.STATUS_CONNECTED, 3.0)

func play(echo: bool) -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": echo, "trade": 1}]])
	await settle()

func run() -> void:
	codec()
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	number = free_port()
	check(not app.client_port.on and not app.client_port.server.is_listening(), "off as shipped: nothing listens")
	app.client_port.use(false, number)
	check((await call_in()).get_status() != StreamPeerTCP.STATUS_CONNECTED, "off: nobody gets in")

	app.main_menu.open_settings(SettingsWindow.CONNECTION)
	await settle()
	var page: ConnectionPage = app.main_menu.connection_page
	page.clients_port.value = number
	page.clients_on.button_pressed = true
	check(app.client_port.on and app.client_port.port == number, "the setting opens it, on its own port")
	check(page.clients_row.note.text.begins_with("Waiting for a client on 127.0.0.1"), "and says so: %s" % page.clients_row.note.text)
	page.mmapper_on.button_pressed = true
	check(app.commands.engine.mmapper.on, "MMapper commands have their setting")
	page.mmapper_on.button_pressed = false
	app.main_menu.close_settings()
	check(await join(), "on: a client is let in: %s" % words())
	check(not words().contains("has connected"), "and is not told of itself")
	link.attached = true
	link.set_state("connected")
	link.feed([["Char.Name", {"name": "Tester"}]])
	await play(true)
	await conversation()
	await secrets()
	await scripts()
	await guests()
	await taken()
	finish()

func conversation() -> void:
	link.feed([["MMapper.Terminal.Output", {"text": "\u001b[32mA quiet path\u001b[0m\nIt winds on.\n", "source": "mud"}]])
	check(await reads("\u001b[32mA quiet path\u001b[0m\r\nIt winds on.\r\n"), "MUME's text comes with its colours: %s" % words().right(200))
	await types("look")
	check(link.sent.has("look"), "a typed line goes to MUME: %s" % [link.sent])
	check(not words().contains("> look"), "its own line is not told back")
	app.session_controller.submit_typed("score")
	check(await reads("> score"), "a line typed in the game is seen")
	await types("#print a word of the client")
	check(await reads("a word of the client"), "a client command answers there: %s" % words().right(200))
	await types("#alias both={smile;wave $1}")
	await types("both hand")
	check(link.sent.has("smile") and link.sent.has("wave hand"), "an alias runs: %s" % [link.sent])
	app.client_port.hear("caf\u00e9 \u2026", false)
	check(await wait_until(func() -> bool: return heard.has(0xE9), 2.0), "without UTF-8 it is told in Latin-1")

func secrets() -> void:
	await play(false)
	check(await wait_until(func() -> bool: return words().contains(String.chr(255) + String.chr(251) + String.chr(1)), 2.0), "MUME hides what is typed: the client is told to hide it")
	await types(SECRET)
	check(link.sent.has(SECRET), "the pass phrase goes to MUME")
	check(not words().contains(SECRET) and not "\n".join(app.console.all_lines()).contains(SECRET), "and is shown nowhere")
	await play(true)
	check(await wait_until(func() -> bool: return words().contains(String.chr(255) + String.chr(252) + String.chr(1)), 2.0), "and shows it again after")

func scripts() -> void:
	app.commands.scripts.allowed = false
	await types("#script on")
	check(not app.commands.scripts.allowed, "a connected client cannot switch Player scripts on")
	app.session_controller.submit_typed("#script on")
	check(not app.commands.scripts.allowed, "nobody can while it is connected: a press of its own would look like the player")

func guests() -> void:
	var second: StreamPeerTCP = await call_in()
	check(await closed(second) and app.client_port.connected(), "a second client is turned away, the first stays")
	check(parting.contains("already"), "and is told why: %s" % parting)
	caller.disconnect_from_host()
	check(await wait_until(func() -> bool: return not app.client_port.connected(), 3.0), "the client leaves")
	link.sent.clear()
	for opening: String in ["POST / HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\nquit\r\n", "\u0016\u0003\u0001\r\nquit\r\n"]:
		var web: StreamPeerTCP = await call_in()
		web.put_data(opening.to_ascii_buffer())
		check(await closed(web), "a web page is closed out")
	check(link.sent.is_empty(), "before a line of it runs: %s" % [link.sent])
	check(await join(), "and a client gets in after it")
	caller.put_data("x".repeat(ClientPort.LINE_MOST + 10).to_ascii_buffer())
	check(await closed(caller), "an endless line is closed out")
	check(await join(), "again a client")
	app.client_port.outgoing.resize(ClientPort.WAITING_MOST * 3)
	await settle(3)
	check(not app.client_port.connected(), "one that does not read is closed")

func taken() -> void:
	var other := TCPServer.new()
	other.listen(0, "127.0.0.1")
	app.client_port.use(true, other.get_local_port())
	check(not app.client_port.problem.is_empty() and not app.client_port.server.is_listening(), "a port that is taken is said: %s" % app.client_port.state_words())
	other.stop()
	app.client_port.use(true, number)
	check(app.client_port.problem.is_empty() and app.client_port.server.is_listening(), "another port opens")
	check(app.client_port.server.get_local_port() == number, "on the number of the setting")
	app.client_port.use(false, number)
	check((await call_in()).get_status() != StreamPeerTCP.STATUS_CONNECTED, "off again: closed")

func codec() -> void:
	var odd: String = "a" + char(1) + char(11) + char(27) + "\\v\\" + char(11) + "\"\n\u00e9"
	var written: String = TelnetLines.message("X", {"a": odd}).slice(3, -2).get_string_from_utf8().substr(2)
	check(range(1, 32).all(func(code: int) -> bool: return not written.contains(char(code))), "a message holds no bare control character: %s" % written)
	check(JSON.parse_string(written) == {"a": odd}, "and reads back as it was: %s" % written)
	check(written.contains("\\u000b") and written.contains("\\u0001"), "each is written as JSON writes it")
	var port := ClientPort.new()
	check(not port.accept_read([FAILED, PackedByteArray()]) and not port.accept_read([OK, PackedByteArray()]), "empty and failed reads close the client")
	port.free()
	var long_line := TelnetLines.new()
	long_line.feed("x".repeat(ClientPort.LINE_MOST).to_ascii_buffer())
	check(long_line.feed("x\n".to_ascii_buffer()).is_empty() and long_line.invalid, "a terminator cannot evade the line limit")
	for sequence: Array in [[192, 128], [237, 160, 128], [244, 144, 128, 128], [226]]:
		var bad := TelnetLines.new()
		bad.utf8 = true
		bad.feed(PackedByteArray(sequence) + PackedByteArray([10]))
		check(bad.invalid, "invalid UTF-8 is rejected after negotiation")
	var telnet := TelnetLines.new()
	check(Array(telnet.feed("one\r\ntwo\nth".to_ascii_buffer())) == ["one", "two"], "lines end as clients end them")
	check(Array(telnet.feed(PackedByteArray([255, 253]))) == [] and Array(telnet.feed(PackedByteArray([1]) + "ree\r".to_ascii_buffer() + PackedByteArray([0]))) == ["three"], "a command cut in two is no text")
	telnet.feed(PackedByteArray([255, 253, 3]))
	check(telnet.replies == PackedByteArray([255, 252, 3]), "what was not offered is declined")
	telnet.replies.clear()
	telnet.feed(PackedByteArray([255, 251, 24]))
	check(telnet.replies == PackedByteArray([255, 254, 24]), "an offer is declined")
	check(Array(telnet.feed(PackedByteArray([0xE9, 13, 10]))) == ["\u00e9"] and Array(telnet.feed("\u00e9\n".to_utf8_buffer())) == ["\u00e9"], "Latin-1 and UTF-8 are both read")
	telnet.feed(PackedByteArray([255, 250, 42, 2]) + "UTF-8".to_ascii_buffer() + PackedByteArray([255, 240]))
	check(telnet.utf8 and telnet.written("\u2026\n") == "\u2026\r\n".to_utf8_buffer(), "UTF-8 where the client takes it")

func finish() -> void:
	app.queue_free()
	await settle(3)
	end_test(1 if failed else 0)
