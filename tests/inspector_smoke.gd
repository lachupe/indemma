# tier: fast
extends "res://tests/test_support.gd"

const SECRET: String = "correct\"horse\\battery"

var failed: bool = false
var app: MapExplorer
var link: TellingLink
var number: int = 0
var visitor: StreamPeerTCP = null
var heard: Array[Dictionary] = []
var telnet := TelnetLines.new()
var asked: int = 0

func _initialize() -> void:
	call_deferred("run")

func free_port() -> int:
	var probe := TCPServer.new()
	probe.listen(0, "127.0.0.1")
	var found: int = probe.get_local_port()
	probe.stop()
	return found

func read_visitor() -> void:
	if visitor == null:
		return
	visitor.poll()
	if visitor.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var waiting: int = visitor.get_available_bytes()
	if waiting > 0:
		var got: Array = visitor.get_data(waiting)
		var bytes: PackedByteArray = got[1]
		telnet.feed(bytes)
	for message: PackedStringArray in telnet.messages:
		var fields: Variant = JSON.parse_string(message[1])
		if fields is Dictionary:
			var told: Dictionary = fields
			heard.append({"flow": told} if message[0] == GameHands.FLOW else {"wire": told} if message[0] == GameHands.WIRE else told)
	telnet.messages.clear()

func wait_until(met: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not met.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
		read_visitor()
	return true

func ask(word: String, rest: String = "") -> Dictionary:
	asked += 1
	visitor.put_data(TelnetLines.message(GameHands.ASK, {"id": asked, "word": word, "rest": rest}))
	var found: Array[Dictionary] = []
	await wait_until(func() -> bool:
		for message: Dictionary in heard:
			if int(str(message.get("id", 0)).to_float()) == asked:
				found.append(message)
				return true
		return false, 10.0)
	return found[0] if not found.is_empty() else {}

func let_in() -> bool:
	heard.clear()
	telnet = TelnetLines.new()
	telnet.gmcp = true
	visitor = StreamPeerTCP.new()
	visitor.connect_to_host("127.0.0.1", number)
	if not await wait_until(func() -> bool: return visitor.get_status() == StreamPeerTCP.STATUS_CONNECTED, 3.0):
		return false
	visitor.put_data(PackedByteArray([TelnetLines.IAC, TelnetLines.DO, TelnetLines.GMCP]))
	return bool((await ask("flow", "on")).get("ok", false))

func refused(word: String, rest: String) -> bool:
	return not bool((await ask(word, rest)).get("ok", true))

func flows(words: String) -> bool:
	return heard.any(func(message: Dictionary) -> bool: return message.has("flow") and JSON.stringify(message).contains(words))

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = TellingLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var registry: MenuRegistry = app.hud.menu.registry
	registry.set_developer(false)
	await settle()
	number = free_port()
	check(not app.inspector.recording and app.inspector.record.entries.is_empty(), "nobody connected: nothing is recorded")
	slow_frames_are_thinned("nobody attached")
	tree_words_are_read()
	app.client_port.use(true, number)
	check(await let_in(), "a client asks beside the text: %s" % [heard])
	if not app.client_port.connected():
		finish()
		return
	check(app.inspector.recording, "while it hears the flow, the record runs")
	slow_frames_are_thinned("a client attached")
	check(await wait_until(func() -> bool: return flows("all_ms"), 5.0), "and the client that follows them is told")

	link.attached = true
	link.set_state("connected")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}],
		["Char.Name", {"name": "Tester"}], [Protocol.CHAR_VITALS, {"hp": 41, "maxhp": 100}]])
	check(await wait_until(func() -> bool: return flows("Char.Vitals") and flows("vitals.hp"), 5.0), "a package and the state it changed are told")
	link.feed([[Protocol.ROOM_CHARS_SET, {"not": "a list"}]])
	check(await wait_until(func() -> bool: return flows("bad-shape"), 5.0), "a dropped package is told with its reason")

	for word: String in ["about", "state", "errors", "frames", "dialogs", "story", "engine", "windows"]:
		var told: Dictionary = await ask(word)
		check(bool(told.get("ok", false)), "%s answers: %s" % [word, JSON.stringify(told).left(200)])
	await resting_state_is_left_alone()
	await long_story_is_cut()
	check(str((await ask("look", "readers.vitals")).get("object", "")) == "CharVitals", "look reads an object")
	var found: Dictionary = await ask("find", "ConsolePanel")
	check(JSON.stringify(found.get("found", [])).contains("ConsolePanel"), "find finds a node by its kind: %s" % [found])

	check(bool((await ask("send", "look")).get("ok", false)) and link.sent.has("look"), "a line is sent for the visitor: %s" % [link.sent])
	check(JSON.stringify(Array(app.console.all_lines())).contains("the other client: send look"), "the player sees what the visitor sends")
	link.feed([["MMapper.Session.State", {"role": "observing", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	link.driving = false
	await settle()
	check(await refused("send", "score") and not link.sent.has("score"), "while the client only observes, nothing is sent")
	link.driving = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	await settle()
	check(bool((await ask("feed", "Char.Vitals {\"hp\":17}")).get("ok", false)) and int(app.readers.vitals.vitals.get("hp", 0)) == 17, "a package is fed")
	check(bool((await ask("hold")).get("ok", false)) and app.link.held, "the link is held")

	check(await refused("set", "game_hands.own_client true") and await refused("own", "") and await refused("own", "guess") and not app.game_hands.own_client, "a visit cannot be made the game's own client")
	check(await refused("call", "game_hands.set [\"own_client\", true]") and await refused("call", "commands.set_indexed [\"scripts:allowed\", true]"), "nor round it")
	app.commands.scripts.allowed = false
	check(await refused("set", "commands.scripts.allowed true") and await refused("call", "commands.scripts.switch [true]"), "Player scripts are the player's")
	await ask("typed", "#script on")
	check(not app.commands.scripts.allowed, "typed by a visitor neither")
	check(bool((await ask("key", "Keypad 8")).get("ok", false)) and bool((await ask("key", "Ctrl+Page Up")).get("ok", false)), "a key is read by the names the bindings use")
	check(await refused("key", "Nokey") and await refused("key", "Hyper+K") and await refused("key", ""), "a key nobody knows is refused")
	await changed_with_scripts()
	check(await refused("call", "no_such.thing") and bool((await ask("about")).get("ok", false)), "after a refusal it still answers")

	app.console.set_secret(true)
	app.console.input.text = SECRET
	await ask("follow", "console.input.text")
	check(str((await ask("look", "console.input.text")).get("value", "")) == Inspector.PASS_PHRASE, "a phrase being typed is not read")
	check(await refused("set", "console.input.secret false") and await refused("call", "console.input.get_text"), "nor round it")
	app.console.input.text = SECRET.left(9)
	await settle(3)
	app.console.input.text = ""
	app.console.set_secret(false)
	check(not JSON.stringify(heard).contains("correct"), "nor told while it is typed or cleared")
	await ask("unfollow", "console.input.text")

	app.login_dialog.password_field.text = SECRET
	app.session_controller.sink.on_private.call("Zanzibar", false)
	heard.clear()
	await ask("look", "login_dialog.password_field.text")
	await ask("dialogs")
	await ask("look", "inspector")
	app.console.write_notice("Characters in account Zanzibar, %s" % SECRET)
	await wait_until(func() -> bool: return flows("Characters in account"), 3.0)
	var all_heard: String = JSON.stringify(heard)
	check(not all_heard.contains("horse") and not all_heard.contains("correct"), "the pass phrase is in no answer")
	check(not all_heard.contains("Zanzibar"), "the account name is in no answer")
	check(not JSON.stringify(app.inspector.masked({"text": "Characters:\nZanzibar\tzanzibar"})).containsn("zanzibar"), "nor after a line break")
	check(JSON.stringify(app.inspector.masked({"text": "Zanzibars"})).contains("Zanzibars"), "a longer word stays")
	check(Inspector.replaced("Zanzibar, my zanzibar.", "Zanzibar", "X") == "X, my X.", "every whole word is masked, in any case")
	check(Inspector.replaced("\u001b[1;33mZanzibar\u001b[0m", "Zanzibar", "X") == "\u001b[1;33mX\u001b[0m", "nor does a colour before it hide it")
	app.session_controller.sink.on_private.call(SECRET, true)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": false, "trade": 1}]])
	await settle()
	heard.clear()
	await ask("send", "swordfish-99")
	check(link.sent.has("swordfish-99") and not JSON.stringify(heard).contains("swordfish"), "a line sent while MUME hides it is told as a phrase")
	check(not JSON.stringify(Array(app.console.all_lines())).contains("swordfish"), "nor shown in the terminal")
	for acting: String in GameHands.ACTING:
		check(app.game_hands.shown_as(acting, "plover-77 [\"plover-77\"]") == acting, "%s is shown by its word alone while MUME hides the line" % acting)
	await ask("call", "link.send_command [\"plover-77\"]")
	check(not JSON.stringify(Array(app.console.all_lines())).contains("plover-77"), "a call with a phrase is not shown in the terminal")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	await settle()
	check(app.game_hands.shown_as("call", "link.send_command") == "call link.send_command", "at an open prompt a call is shown as typed")
	app.console.write_notice("Characters in account Quillon")
	await settle()
	check(JSON.stringify(app.inspector.record.entries).contains("Quillon"), "a name not known yet stands in the record")
	await bytes_pass()
	await line_is_traced()
	app.inspector.keep_private("zanzibar-rest", true)
	check(not JSON.stringify(app.inspector.masked({"text": "zanzibar-rest"})).contains("rest"), "a phrase that holds the account's name is masked whole")
	link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "Quillon", "characters": []}]])
	await settle()
	check(not JSON.stringify(app.inspector.masked({"text": "account Quillon"})).contains("Quillon"), "the name MUME gives for the account is masked")
	check(app.inspector.cut("x".repeat(20) + "Zanzibar", 25) == "x".repeat(20), "a cut leaves no part of a name")

	check(not bool((await ask("save", "../out")).get("ok", true)), "save takes a bare name only")
	check(int((await ask("moment", "smoke")).get("entries", 0)) > 0, "a moment is kept")
	var saved: Dictionary = await ask("save", "smoke-%d" % OS.get_process_id())
	var folder: String = str(saved.get("saved", ""))
	check(FileAccess.file_exists(folder.path_join("wire.jsonl")), "the record is saved: %s" % [saved])
	for file: String in DirAccess.get_files_at(folder):
		var kept: String = FileAccess.get_file_as_string(folder.path_join(file))
		for line: String in kept.split("\n"):
			var row: Variant = JSON.parse_string(line) if line.contains("\"bytes\"") and file == "wire.jsonl" else null
			if row is Dictionary and row.has("bytes"):
				kept += WireBytes.spelled(Marshalls.base64_to_raw(str(row["bytes"])))
		check(file != "wire.jsonl" or places_hold(folder.path_join(file)), "a piece masked twice keeps its place and size")
		check(file != "wire.jsonl" or kept.contains("Seen before its name was known: <account>"), "%s: a name learnt later is masked in the bytes too" % file)
		for secret: String in ["horse", "Zanzibar,", "Quillon", "swordfish"]:
			check(not kept.contains(secret), "%s does not hold %s" % [file, secret])
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

	visitor.put_data(TelnetLines.message(GameHands.ASK, {"id": 900, "word": "stop"}))
	check(await wait_until(func() -> bool: return not app.client_port.connected(), 5.0), "the visitor leaves")
	check(not app.link.held, "and nothing stays held")
	check(await let_in() and bool((await ask("about")).get("ok", false)), "a second visit is answered")
	var costs: Dictionary = (await ask("frames")).get("recording_costs", {})
	print("inspector_smoke: recording costs %s" % [costs])

	app.game_hands.own_token = "mine"
	check(bool((await ask("own", "mine")).get("ok", false)) and app.game_hands.own_client, "the play server that started the game owns it")
	app.game_hands.own_token = ""
	app.client_port.use(false, number)
	await settle()
	check(not app.game_hands.own_client, "for that visit alone")
	registry.set_developer(true)
	check(app.inspector.recording, "the developer options keep the record without a client")
	registry.set_developer(false)
	registry.set_developer(true)
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": false, "trade": 1}]])
	await settle()
	link.package_sent.emit(Protocol.MMAPPER_INPUT_COMMAND, {"text": "plover-77"})
	check(app.inspector.phrases_kept() == 1, "a line the link sent while MUME hides it is kept as a phrase")
	await keeps_no_phrase("phrase-%d" % OS.get_process_id(), "plover-77")
	registry.set_developer(false)
	await commands_typed()
	await popup_buttons()
	await hands_controls()
	check(app.inspector.record.entries.is_empty() and app.inspector.phrases_kept() == 0, "options off: neither record nor phrase is kept")
	check(not app.inspector.recording, "options off: the record is gone")
	finish()

func keeps_no_phrase(label: String, phrase: String) -> void:
	var saved: Dictionary = await app.inspector.save(label)
	var folder: String = str(saved.get("saved", ""))
	check(not folder.is_empty(), "the record is saved: %s" % [saved])
	for file: String in DirAccess.get_files_at(folder):
		check(not FileAccess.get_file_as_string(folder.path_join(file)).contains(phrase), "%s does not hold the phrase sent over the link" % file)
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func changed_with_scripts() -> void:
	var was: float = app.hud.hints.hold_seconds
	check(await refused("set", "hud.hints.hold_seconds 7.5") and is_equal_approx(app.hud.hints.hold_seconds, was), "without Player scripts nothing inside is changed")
	app.main_menu.open_settings(SettingsWindow.DATA)
	await settle(3)
	await ask("press", "Player scripts")
	check(not app.commands.scripts.allowed, "nor does a press switch them on")
	asked += 1
	visitor.put_data(TelnetLines.message(GameHands.ASK, {"id": asked, "word": "press", "rest": "Player scripts"}))
	await wait_until(func() -> bool: return app.game_hands.for_client > 0, 3.0)
	visitor.disconnect_from_host()
	await wait_until(func() -> bool: return not app.client_port.connected() and not app.game_hands.visited(), 3.0)
	await settle(3)
	check(not app.commands.scripts.allowed, "nor one that is under way when the client leaves")
	app.commands.run("#drive press Player scripts")
	await settle(5)
	check(not app.commands.scripts.allowed, "nor a key, alias or timer that works the client")
	app.main_menu.close_settings()
	check(await let_in(), "the client comes back")
	asked += 1
	visitor.put_data(TelnetLines.message(GameHands.ASK, {"id": asked, "word": "wait", "rest": "30"}))
	await wait_until(func() -> bool: return app.game_hands.for_client > 0, 3.0)
	visitor.disconnect_from_host()
	check(await wait_until(func() -> bool: return app.game_hands.for_client == 0, 3.0), "what it had under way ends when it leaves")
	check(await let_in(), "and it comes back again")
	app.commands.scripts.allowed = true
	check(bool((await ask("set", "hud.hints.hold_seconds 7.5")).get("ok", false)) and is_equal_approx(app.hud.hints.hold_seconds, 7.5), "with them on it is")
	check(await refused("call", "commands.scripts.switch [false]") and await refused("call", "client_port.close"), "but neither the scripts nor the way in")
	app.commands.scripts.allowed = false
	app.hud.hints.hold_seconds = was

class TellingLink extends OfflineLink:
	var tells: bool = false

	func no_wire() -> String:
		return "" if tells else super()

func wired(way: String) -> PackedByteArray:
	var bytes: PackedByteArray = []
	for message: Dictionary in heard:
		if message.has("wire") and message["wire"]["from"] == way:
			bytes.append_array(Marshalls.base64_to_raw(str(message["wire"]["bytes"])))
	return bytes

func bytes_pass() -> void:
	check(await refused("flow", "mume") and await refused("flow", "sideways"), "without the built-in core there are no bytes of MUME's to tell")
	check(not str((await ask("flow", "all")).get("no_wire", "")).is_empty(), "and the whole flow says so")
	heard.clear()
	var odd: PackedByteArray = [0xE9, 0xFF, 0xFF, 0, 27, 0x5B, 0x6D, 13, 10, 0xFF, 0xF9]
	link.wire_passed.emit(MumeLink.FROM_MUME, 0, odd)
	link.wire_passed.emit(MumeLink.FROM_MUME, odd.size(), "Zanzi".to_utf8_buffer())
	await settle(2)
	check(wired(MumeLink.FROM_MUME) == PackedByteArray() or not wired(MumeLink.FROM_MUME).get_string_from_ascii().contains("Zanz"), "half a name waits for its rest")
	link.wire_passed.emit(MumeLink.FROM_MUME, odd.size() + 5, "bar, zanZIBAR, Zanzibars x".to_utf8_buffer())
	check(await wait_until(func() -> bool: return wired(MumeLink.FROM_MUME) == odd + "<account>, <account>, Zanzibars x".to_utf8_buffer(), 3.0),
		"MUME's bytes are told exact but for the account's name: %s" % WireBytes.spelled(wired(MumeLink.FROM_MUME)))
	var pieces: Array[Dictionary] = heard.filter(func(message: Dictionary) -> bool: return message.has("wire"))
	check(pieces.size() == 2 and int(pieces[0]["wire"]["at"]) == 0 and not pieces[0]["wire"].has("masked")
		and int(pieces[1]["wire"]["at"]) == odd.size() and int(pieces[1]["wire"]["size"]) == 31 and pieces[1]["wire"]["masked"], "a masked piece keeps its place and size: %s" % [pieces])
	link.wire_passed.emit(MumeLink.FROM_MUME, 100, "ends with a Z".to_utf8_buffer())
	check(await wait_until(func() -> bool: return wired(MumeLink.FROM_MUME).slice(-12) == "ends with a ".to_utf8_buffer(), 3.0), "the start of a name waits as long as MUME may go on")
	link.wire_passed.emit(MumeLink.FROM_MUME, 113, "oo.".to_utf8_buffer())
	check(await wait_until(func() -> bool: return wired(MumeLink.FROM_MUME).slice(-16) == "ends with a Zoo.".to_utf8_buffer(), 3.0), "and is told exact when it was none")
	var login: PackedByteArray = TelnetLines.message("Char.Login", {"name": "someone", "password": "never typed here"})
	link.wire_passed.emit(MumeLink.TO_MUME, 0, "look\r\n".to_utf8_buffer() + login + "say correct\"horse\\battery\r\n".to_utf8_buffer())
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": false, "trade": 1}]])
	link.wire_passed.emit(MumeLink.TO_MUME, 200, PackedByteArray([0xFF, 0xF1]) + "abc\r\n".to_utf8_buffer())
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	await wait_until(func() -> bool: return wired(MumeLink.TO_MUME).size() > 60, 3.0)
	var sent: String = WireBytes.spelled(wired(MumeLink.TO_MUME))
	check(sent == "look\\r\\n[SB GMCP Char.Login <pass phrase>]say <pass phrase>\\r\\n[IAC 241]<pass phrase>\\r\\n", "no pass phrase is in what went to MUME: %s" % sent)
	var story: String = JSON.stringify(await ask("story"))
	check(story.contains("[SB GMCP Char.Login") and not story.contains("never typed") and not story.contains("\"bytes\""), "the story spells the bytes out")
	check(bool((await ask("flow", "on")).get("ok", false)) and not app.inspector.wired.is_connected(app.game_hands.pass_wire), "the bytes stop when they are not asked for")
	cuts_hide_nothing()
	held_text_comes_out()
	link.tells = true
	check(JSON.stringify(await ask("wire")).contains("Char.Login <pass phrase>") and bool((await ask("flow", "mume")).get("ok", false)), "asked for, the bytes are spelled out and told")
	link.tells = false
	link.wire_passed.emit(MumeLink.FROM_MUME, 300, "Zanzibar. Seen before its name was known: Quillon, qui".to_utf8_buffer())
	link.wire_passed.emit(MumeLink.FROM_MUME, 354, "LL".to_utf8_buffer())
	link.wire_passed.emit(MumeLink.FROM_MUME, 356, "ON.".to_utf8_buffer())
	await settle()

func line_is_traced() -> void:
	var first: String = "\u001b[31m<<< BAS"
	var rest: String = "HED >>>\u001b[0m, says Merriwag\r\n"
	var whole: PackedByteArray = (first + rest).to_utf8_buffer()
	var lamp: String = "The lamplighter lights the lamp.\r\n"
	link.wire_read.emit(900, 1, 1, 1000.0)
	link.wire_read.emit(0, first.length(), first.length(), 1000.25)
	link.wire_passed.emit(MumeLink.FROM_MUME, 0, first.to_utf8_buffer())
	link.wire_read.emit(first.length(), rest.length(), 21, 1000.2514)
	link.wire_passed.emit(MumeLink.FROM_MUME, first.length(), rest.to_utf8_buffer())
	for rule: String in ["#action BASHED={#notice Get up!}", "#mark BASHED=red", "#gag lamplighter", "#reaction comm.tell zone=toast"]:
		app.commands.run_typed(rule)
	await settle()
	link.origin = {"cause": "line", "from": 0, "to": whole.size(), "since": 0, "t": 1000.252}
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": "<<< BASHED >>>, says Merriwag", "text": first + rest, "priority": 3, "route": "log", "seq": 90001, "tags": []}],
		[Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": first + rest, "source": "mud", "go_ahead": false}]])
	link.origin = {"cause": "line", "from": whole.size(), "to": whole.size() + lamp.length(), "since": 0, "t": 1000.5}
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": lamp.strip_edges(), "text": lamp, "priority": 2, "route": "log", "seq": 90002, "rule": null, "tags": ["text"]}]])
	link.origin = {"cause": "line", "from": whole.size() + lamp.length(), "to": whole.size() + lamp.length() + 9, "since": 0, "t": 1000.6}
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": "Gandalf tells you (moved) hello.", "text": "Gandalf tells you (moved) hello.\r\n", "about": "you", "priority": 10,
		"route": "log", "seq": 90003, "rule": "d.tag.comm.tell", "tags": ["comm", "comm.tell"]}]])
	link.origin = {"cause": "timer", "from": -1, "to": -1, "since": -1, "t": 1001.0}
	link.feed([[Protocol.CHAR_VITALS, {"hp": 77}]])
	link.origin = {}
	await settle()
	var told: Dictionary = await ask("trace", "BASHED >>>")
	var reads: Array = told.get("reads", [])
	check(reads.size() == 2 and str(reads[0]["part"]) == "\\e[31m<<< BAS" and str(reads[1]["part"]).begins_with("HED >>>\\e[0m") and int(reads[1]["on_the_socket"]) == 21,
		"both reads of a line are told with their part: %s" % [told])
	check(not reads.is_empty() and is_equal_approx(float(str(reads[1]["came"])), 1000.2514), "and when each came")
	check(str(told.get("line", {}).get("ending", "")) == "\\r\\n" and str(told["line"]["original"]).begins_with("\\e[31m<<< BASHED"), "the original stands joined, with its line ending: %s" % [told.get("line")])
	var way: String = "\n".join(PackedStringArray(told.get("way", []) as Array))
	check(way.contains("joined after byte %d" % first.length()), "the joint is named: %s" % way)
	check(way.contains("matched the action BASHED"), "the action that heard it")
	check(way.contains("Get up!") and way.contains("a notice beside the player frame"), "what it showed, and where")
	check(way.contains("judged: level 3, to log"), "the Log's verdict")
	check(way.contains("on screen, tab main, line "), "the terminal's line")
	check(way.contains("on screen, tab log, line "), "the Log's line")
	check(way.contains("mark by #mark BASHED=red"), "the rule that marked it: %s" % way)
	var gagged: String = "\n".join(PackedStringArray((await ask("trace", "lamplighter lights")).get("way", []) as Array))
	check(gagged.contains("the Log leaves it out (level by #gag lamplighter)") and not gagged.contains("tab log") and not gagged.contains("<null>"), "a gagged line names its rule: %s" % gagged)
	var moved: String = "\n".join(PackedStringArray((await ask("trace", "(moved)")).get("way", []) as Array))
	check(moved.contains("to toast") and moved.contains("zone by #reaction comm.tell zone=toast"), "a line moved elsewhere names its rule: %s" % moved)
	var folder: String = "user://trace-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var none: Dictionary[String, Dictionary] = {}
	var secrets: Array[PackedStringArray] = []
	check(Inspector.write_moment(folder, app.inspector.record.entries.duplicate(), none, secrets), "the moment is written")
	var saved_way: String = "\n".join(PackedStringArray(LineTrace.of(LineTrace.entries_in(folder.path_join("wire.jsonl")), "BASHED >>>").get("way", []) as Array))
	check(saved_way == way, "a saved moment gives the same answer: %s\nlive: %s" % [saved_way, way])
	DirAccess.remove_absolute(folder.path_join("wire.jsonl"))
	DirAccess.remove_absolute(folder)
	var by_byte: Dictionary = await ask("trace", "byte 3")
	check(by_byte.get("made", []) == told.get("made", [1]), "from a byte forward the same things are found: %s" % [by_byte])
	var place: Dictionary = await ask("trace", "\"hp\":77")
	check(str(place.get("cause", "")).contains("timer") and not place.has("reads"), "what no byte caused says so: %s" % [place])
	check(await refused("trace", "no such words") and await refused("trace", ""), "what is nowhere in the record is said to be")
	app.inspector.keep_private("Merriwag", false)
	var hidden: String = JSON.stringify(await ask("trace", "BASHED >>>"))
	check(not hidden.contains("Merriwag") and hidden.contains("HED >>>"), "a name learnt later is masked in the trace, the rest stays: %s" % hidden.left(600))
	for rule: String in ["#unaction BASHED", "#unmark BASHED", "#ungag lamplighter", "#unreaction comm.tell"]:
		app.commands.run_typed(rule)
	name_cut_over_two_reads()

func name_cut_over_two_reads() -> void:
	var entries: Array[Dictionary] = []
	var pieces: PackedStringArray = ["You are Merr", "", "iwag here.\r\n"]
	var at: int = 0
	for piece: String in pieces:
		entries.append({"n": entries.size() + 1, "t": 1.0, "from": Inspector.READ, "at": at, "size": piece.length(), "raw": 5, "came": 1.0})
		if not piece.is_empty():
			entries.append({"n": entries.size() + 1, "t": 1.0, "from": MumeLink.FROM_MUME, "at": at, "bytes": Marshalls.raw_to_base64(piece.to_utf8_buffer())})
		at += piece.length()
	entries.append({"n": entries.size() + 1, "t": 1.0, "from": "core", "package": "X", "payload": "", "shown": {"main": ["here."]}, "made": {"cause": "line", "from": 0, "to": at, "since": 0}})
	entries.append({"n": entries.size() + 1, "t": 1.0, "from": "core", "package": "X", "payload": "{\"text\":\"#90 and byte 900\"}"})
	check(LineTrace.of(entries, "#90").has("error") and LineTrace.of(entries, "byte 900").has("error"), "an entry or a byte the record no longer holds is not answered with other words")
	check(LineTrace.of(entries, "90 and").has("found"), "while words are")
	var told: Dictionary = LineTrace.of(entries, "here.", [PackedStringArray(["Merriwag", Inspector.ACCOUNT])])
	var line: Dictionary = told["line"]
	check(str(line["original"]) == "You are <account> here.\\r\\n" and str(line["ending"]) == "\\r\\n" and not line.has("missing"), "a name cut over two reads is masked, what follows it stays: %s" % line)
	var reads: Array = told["reads"]
	check(reads.size() == 3 and str(reads[1]["part"]).is_empty(), "a read that unpacked to nothing belongs to the line and starts no new connection: %s" % [reads])

func cuts_hide_nothing() -> void:
	var secrets: Array[PackedStringArray] = [PackedStringArray(["natter-box", Inspector.PASS_PHRASE]), PackedStringArray(["Anna", Inspector.ACCOUNT])]
	var texts: PackedStringArray = ["account Anna", "account \u001b[32mAnna, natter-box", "Annatter-box Anna", "say \\nAnna, natter-box", "say \\\\nAnna, natter-box",
		"say \\u001b[32mAnna, natter-box", "say \\u001B[1;32mAnna, natter-box", "say \\\\u001b[32mAnna, natter-box", "say \\\\ Anna, natter-box \\\\",
		"say \\u001b[38;2;255;100;100;48;2;10;10;10mAnna, natter-box", "say \u001b[38;2;255;100;100;48;2;10;10;10mAnna, natter-box", "say \\u001B[38;2;255;100;100;48;2;10;10;10mAnna, natter-box"]
	for text: String in texts:
		var bytes: PackedByteArray = text.to_utf8_buffer()
		for size: int in range(1, bytes.size() + 1):
			var told: PackedByteArray = []
			var rest: PackedByteArray = []
			for at: int in range(0, bytes.size(), size):
				rest.append_array(bytes.slice(at, at + size))
				var held: int = WireBytes.begun(rest, secrets)
				told.append_array(WireBytes.cleaned(rest.slice(0, rest.size() - held), secrets))
				rest = rest.slice(rest.size() - held)
			told.append_array(WireBytes.cleaned(rest, secrets))
			check(not text.ends_with("\\\\") or WireBytes.spelled(told).ends_with("\\\\"), "cut every %d bytes the held end comes out: %s" % [size, WireBytes.spelled(told)])
			check(not told.get_string_from_utf8().contains("Anna,") and not told.get_string_from_utf8().ends_with("Anna") and not told.get_string_from_utf8().contains("natter-box"),
				"cut every %d bytes nothing shows: %s" % [size, WireBytes.spelled(told)])

func held_text_comes_out() -> void:
	var secrets: Array[PackedStringArray] = [PackedStringArray(["Anna", Inspector.ACCOUNT])]
	check(WireBytes.begun("a\\".to_utf8_buffer(), secrets) == 1 and WireBytes.begun("a\\\\".to_utf8_buffer(), secrets) == 1, "a trailing backslash is held")
	check(WireBytes.begun("a\\u001B[3".to_utf8_buffer(), secrets) == 8 and WireBytes.begun("a\\u00".to_utf8_buffer(), secrets) == 4, "an open escape is held from its backslash")
	check(WireBytes.begun("a\\\\x".to_utf8_buffer(), secrets) == 0 and WireBytes.begun("a\\u001b[32mx".to_utf8_buffer(), secrets) == 0 and WireBytes.begun("a\\u00zz".to_utf8_buffer(), secrets) == 0,
		"an escape that ended or proved to be none holds nothing")
	var open_code: String = "\\u001b[38;2;255;100;100;48;2;10;10;1"
	check(WireBytes.begun(("say " + open_code).to_utf8_buffer(), secrets) == open_code.length() and WireBytes.begun(("say \u001b[38;2;255;100;100;48;2;10;10;1").to_utf8_buffer(), secrets) == open_code.length() - 5, "an open long colour code is held whole")
	var chained: int = WireBytes.begun(("x " + "ann".repeat(500) + "an").to_utf8_buffer(), secrets)
	check(chained >= 2 and chained < 400, "overlapping name starts hold a bounded run: %d" % chained)
	var emptied: Dictionary = WireBytes.masked_entry({"bytes": Marshalls.raw_to_base64("Anna".to_utf8_buffer()), "from": MumeLink.FROM_MUME}, PackedByteArray())
	check(str(emptied["bytes"]).is_empty() and bool(emptied["masked"]) and int(emptied["size"]) == 4, "a piece that masking emptied is written as an empty string")

func places_hold(path: String) -> bool:
	var end: int = 300
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var row: Dictionary = JSON.parse_string(line)
		if not row.has("bytes") or row["from"] != MumeLink.FROM_MUME or int(row["at"]) < 300:
			continue
		if int(row["at"]) != end:
			return false
		end += int(row.get("size", Marshalls.base64_to_raw(str(row["bytes"])).size()))
	return end == 359

func commands_typed() -> void:
	app.commands.run_typed("#drive buttons")
	await settle(3)
	check("\n".join(app.console.all_lines()).contains("buttons: "), "the same commands are typed in the game")
	app.commands.run_typed("#drive hold")
	await settle(2)
	check(app.link.held, "the link is held by a typed line")
	app.game_hands.attend(GameHands.HOLD_MOST_S + 1.0)
	check(not app.link.held, "and goes on by itself")
	app.commands.run_typed("#drive set hud.hints.hold_seconds 9")
	await settle(3)
	check("\n".join(app.console.all_lines()).contains("needs Player scripts"), "a refusal is told")

func popup_buttons() -> void:
	var dialog := AcceptDialog.new()
	dialog.ok_button_text = "Press me here"
	var confirmed: Array[int] = [0]
	dialog.confirmed.connect(func() -> void: confirmed[0] += 1)
	app.hud.add_child(dialog)
	var scale_before: float = root.content_scale_factor
	root.content_scale_factor = 1.25
	dialog.popup_centered(Vector2i(300, 120))
	await settle(3)
	var told: Dictionary = await app.game_hands.perform("press", "Press me here")
	await settle(3)
	check(confirmed[0] == 1, "press reaches a button of a popup window: %s" % [told])
	dialog.popup_centered(Vector2i(300, 120))
	await settle(3)
	var listed: Dictionary = await app.game_hands.perform("buttons", "Press me here")
	var rows: Array = listed.get("buttons", [])
	if not rows.is_empty():
		var at: Array = (rows[0] as Dictionary)["at"]
		var button: Button = dialog.get_ok_button()
		var expected: Vector2 = root.get_final_transform() * (Vector2(dialog.position) + button.get_global_rect().get_center())
		check(expected.distance_to(Vector2(at[0], at[1])) < 2.0, "a popup's button is told in picture pixels: %s, %s" % [at, expected])
		await app.game_hands.perform("click", "%d %d" % [at[0], at[1]])
		await settle(3)
	check(confirmed[0] == 2, "a click at the told place presses it: %s" % [listed])
	dialog.title = "Probe popup"
	var registry: WindowRegistry = app.hud.menu.windows
	registry.add("probe_panel", "Probe panel", Callable(), Callable(), func() -> bool: return true)
	registry.add("probe_popup", "Probe popup", Callable(), Callable(), func() -> bool: return dialog.visible)
	dialog.popup_centered(Vector2i(300, 120))
	await settle(3)
	var open: Array = (await app.game_hands.perform("windows", "")).get("open", [])
	check(open.has("probe_panel 'Probe panel'"), "windows names an open registered window: %s" % [open])
	check(open.filter(func(listed: String) -> bool: return listed.ends_with("'Probe popup'")).size() == 1,
		"a popup window is named once: %s" % [open])
	root.content_scale_factor = scale_before
	dialog.queue_free()
	await settle(2)

func hands_controls() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(40, 40)
	var line_edit := LineEdit.new()
	line_edit.placeholder_text = "Probe line"
	var line_events: Array[String] = []
	line_edit.text_changed.connect(func(value: String) -> void: line_events.append("changed:" + value))
	line_edit.text_submitted.connect(func(value: String) -> void: line_events.append("submitted:" + value))
	var text_edit := TextEdit.new()
	text_edit.placeholder_text = "Probe notes"
	text_edit.custom_minimum_size = Vector2(200, 60)
	var text_changes: Array[int] = [0]
	text_edit.text_changed.connect(func() -> void: text_changes[0] += 1)
	var code_edit := CodeEdit.new()
	code_edit.placeholder_text = "Probe script"
	code_edit.custom_minimum_size = Vector2(200, 60)
	var code_changes: Array[int] = [0]
	code_edit.text_changed.connect(func() -> void: code_changes[0] += 1)
	var long_btn := Button.new()
	long_btn.text = "Room info settings probe"
	long_btn.custom_minimum_size = Vector2(220, 32)
	var exact_btn := Button.new()
	exact_btn.text = "Info"
	exact_btn.custom_minimum_size = Vector2(220, 32)
	var button_hits: Array[String] = []
	long_btn.pressed.connect(func() -> void: button_hits.append("long"))
	exact_btn.pressed.connect(func() -> void: button_hits.append("exact"))
	for child: Control in [line_edit, text_edit, code_edit, long_btn, exact_btn]:
		box.add_child(child)
	app.hud.add_child(box)
	await settle(2)

	var typed_line: Dictionary = await app.game_hands.perform("type", "Probe line|hello line")
	check(not typed_line.has("error") and line_edit.text == "hello line" and line_events == ["changed:hello line", "submitted:hello line"],
		"type fills a visible LineEdit: %s %s" % [typed_line, line_events])
	var typed_text: Dictionary = await app.game_hands.perform("type", "Probe notes|first\nsecond")
	check(not typed_text.has("error") and text_edit.text == "first\nsecond" and text_changes[0] == 1,
		"type fills a visible TextEdit: %s %s" % [typed_text, text_changes])
	var typed_code: Dictionary = await app.game_hands.perform("type", "Probe script|#say hi")
	check(not typed_code.has("error") and code_edit.text == "#say hi" and code_changes[0] == 1,
		"type fills a visible CodeEdit: %s %s" % [typed_code, code_changes])
	var bad_type: Dictionary = await app.game_hands.perform("type", "no pipe here")
	check(bad_type.has("error"), "type without a separator fails cleanly: %s" % [bad_type])

	var pressed_exact: Dictionary = await app.game_hands.perform("press", "Info")
	await settle(2)
	check(str(pressed_exact.get("pressed", "")) == "Info" and button_hits == ["exact"],
		"press prefers exact button text over an earlier substring match: %s %s" % [pressed_exact, button_hits])
	var pressed_sub: Dictionary = await app.game_hands.perform("press", "settings probe")
	await settle(2)
	check(str(pressed_sub.get("pressed", "")) == "Room info settings probe" and button_hits == ["exact", "long"],
		"press falls back to substring match when no exact match exists: %s %s" % [pressed_sub, button_hits])

	var menu := PopupMenu.new()
	menu.add_item("Inspect room", 10)
	menu.add_separator("Divider")
	menu.add_item("Inspect", 20)
	menu.add_item("Locked action", 30)
	menu.set_item_disabled(3, true)
	var menu_hits: Array[Array] = []
	menu.index_pressed.connect(func(index: int) -> void: menu_hits.append(["index", index]))
	menu.id_pressed.connect(func(id: int) -> void: menu_hits.append(["id", id]))
	app.hud.add_child(menu)
	await settle(2)
	var hidden_list: Array = (await app.game_hands.perform("buttons", "Inspect")).get("buttons", [])
	check(hidden_list.is_empty(), "hidden PopupMenu items are not listed: %s" % [hidden_list])
	menu.popup(Rect2i(260, 80, 220, 140))
	await settle(2)
	var shown_list: Array = (await app.game_hands.perform("buttons", "")).get("buttons", [])
	var menu_rows: Array = shown_list.filter(func(row: Dictionary) -> bool: return bool(row.get("menu", false)))
	var menu_texts: Array = menu_rows.map(func(row: Dictionary) -> String: return str(row.get("text", "")))
	check(menu_texts == ["Inspect room", "Inspect", "Locked action"],
		"buttons lists visible non-separator PopupMenu items: %s" % [menu_rows])
	var disabled_press: Dictionary = await app.game_hands.perform("press", "Locked action")
	check(disabled_press.has("error") and str(disabled_press.get("error", "")).contains("disabled") and menu_hits.is_empty() and menu.visible,
		"press refuses a disabled PopupMenu item: %s" % [disabled_press])
	var exact_menu: Dictionary = await app.game_hands.perform("press", "Inspect")
	await settle(2)
	check(not exact_menu.has("error") and str(exact_menu.get("pressed", "")) == "Inspect" and menu_hits == [["index", 2], ["id", 20]] and not menu.visible,
		"press prefers exact PopupMenu item, emits index_pressed and id_pressed, and hides the menu: %s %s" % [exact_menu, menu_hits])
	menu_hits.clear()
	menu.popup(Rect2i(260, 80, 220, 140))
	await settle(2)
	var sub_menu: Dictionary = await app.game_hands.perform("press", "room")
	await settle(2)
	check(not sub_menu.has("error") and str(sub_menu.get("pressed", "")) == "Inspect room" and menu_hits == [["index", 0], ["id", 10]] and not menu.visible,
		"press activates a PopupMenu item by substring: %s %s" % [sub_menu, menu_hits])

	menu.queue_free()
	box.queue_free()
	await settle(2)

func answer_in(bytes: PackedByteArray) -> Dictionary:
	var start: int = bytes.find(TelnetLines.IAC)
	while start >= 0 and start + 3 < bytes.size():
		if bytes[start + 1] != TelnetLines.SB:
			start = bytes.find(TelnetLines.IAC, start + 2)
			continue
		var end: int = bytes.find(TelnetLines.IAC, start + 2)
		if end < 0:
			return {}
		var words: String = bytes.slice(start + 3, end).get_string_from_utf8()
		if words.begins_with(GameHands.ANSWER):
			var told: Variant = JSON.parse_string(words.substr(GameHands.ANSWER.length() + 1))
			return told if told is Dictionary else {}
		start = bytes.find(TelnetLines.IAC, end + 2)
	return {}

func resting_state_is_left_alone() -> void:
	var inspector: Inspector = app.inspector
	check(inspector.recording and inspector.followed.is_empty(), "the record is kept and nothing is followed")
	await settle(5)
	var looked: int = inspector.looked_at_state
	var frames: int = 0
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 600:
		await process_frame
		frames += 1
	var most: int = ceili(600.0 / Inspector.STATE_LOOKED_AT_EVERY_MSEC) + 3
	check(inspector.looked_at_state - looked <= most, "at rest the state is compared a few times a second, not every frame: %d in %d frames" % [
		inspector.looked_at_state - looked, frames])
	var before: int = inspector.record.entries.size()
	app.readers.vitals.vitals["wimpy"] = 23
	var told: bool = await wait_until(func() -> bool: return JSON.stringify(inspector.record.entries.slice(before)).contains("wimpy"), 3.0)
	check(told, "a change no package brought is still told")
	before = inspector.record.entries.size()
	app.readers.vitals.vitals["wimpy"] = 24
	link.feed([["Char.Vitals", {"hp": 18}]])
	var since: Array[Dictionary] = inspector.record.entries.slice(before)
	var first: Dictionary = since[0] if not since.is_empty() else {}
	check(JSON.stringify(first).contains("wimpy") and not JSON.stringify(first).contains("Char.Vitals"),
		"a change from before a package is told first and not as the package's: %s" % [first])
	before = inspector.record.entries.size()
	app.readers.vitals.vitals["wimpy"] = 25
	await inspector.ask("state")
	check(JSON.stringify(inspector.record.entries.slice(before)).contains("wimpy"), "an answer is given after the record has caught up")

func long_story_is_cut() -> void:
	const PHRASE: String = "seven-crooked-lanterns"
	var inspector: Inspector = app.inspector
	inspector.keep_private(PHRASE, true)
	inspector.record.clear()
	var filling: String = "x".repeat(3400)
	for number: int in 6000:
		inspector.record.add("core", {"package": "Test.Long", "payload": "%s %s entry-%d." % [filling, PHRASE, number]}, 3500)
	var idle: int = 0
	for turn: int in 100:
		var from: int = Time.get_ticks_usec()
		await process_frame
		idle = maxi(idle, Time.get_ticks_usec() - from)
	asked += 1
	visitor.put_data(TelnetLines.message(GameHands.ASK, {"id": asked, "word": "story", "rest": "3600"}))
	var bytes: PackedByteArray = []
	var told: Dictionary = {}
	var frames: int = 0
	var longest: int = 0
	var began: int = Time.get_ticks_msec()
	while told.is_empty() and Time.get_ticks_msec() - began < 60000:
		var before: int = Time.get_ticks_usec()
		await process_frame
		longest = maxi(longest, Time.get_ticks_usec() - before)
		frames += 1
		visitor.poll()
		var waiting: int = visitor.get_available_bytes()
		if waiting > 0:
			var got: Array = visitor.get_data(waiting)
			var part: PackedByteArray = got[1]
			bytes.append_array(part)
			if bytes[-1] == TelnetLines.SE and bytes[-2] == TelnetLines.IAC:
				told = answer_in(bytes)
	print("MEASURED story 3600 of a %d MB record: longest frame %.1f ms, %d frames, %d ms until the answer, %.1f MB told%s" % [inspector.record.letters / 1000000,
		longest / 1000.0, frames, Time.get_ticks_msec() - began, bytes.size() / 1000000.0, " (WARNING: over 33 ms)" if longest > 33000 else ""])
	print("MEASURED longest frame of a hundred with nothing asked: %.1f ms" % (idle / 1000.0))
	var rows: Array = told.get("story", [])
	check(bool(told.get("ok", false)) and rows.size() > 100, "a story too large to send is answered with the part that fits: %s" % JSON.stringify(told).left(200))
	check(int(str(told.get("left_out", 0)).to_float()) + rows.size() >= 6000 and told.has("fits_s") and str(told.get("note", "")).contains("s fit"),
		"it says how many seconds fit and how many entries are left out")
	check(rows.any(func(row: Dictionary) -> bool: return str(row.get("payload", "")).ends_with("entry-5999.")), "the part told is the newest")
	check(not bytes.get_string_from_ascii().contains(PHRASE) and JSON.stringify(rows.slice(-3)).contains(Inspector.PASS_PHRASE), "and the pass phrase in it stays hidden")
	check(frames >= 10, "the game goes on drawing while the story is spelled out: %d frames" % frames)
	inspector.record.clear()
	inspector.record.add("core", {"package": "Test.Short", "payload": "one"}, 10)
	var short: Dictionary = await ask("story", "60")
	check(JSON.stringify(short).contains("Test.Short") and not short.has("left_out"), "a short story is told whole: %s" % JSON.stringify(short).left(200))

func slow_entries() -> Array:
	return app.inspector.record.entries.filter(func(entry: Dictionary) -> bool: return entry["from"] == "frame")

func slow_frames_are_thinned(who: String) -> void:
	var inspector: Inspector = app.inspector
	inspector.forget_slow_frame()
	inspector.record.clear()
	var from: int = Time.get_ticks_msec()
	for made: Array in [[40000, 0], [900000, 300], [50000, 600]]:
		var usec: int = made[0]
		var after: int = made[1]
		inspector.keep_slow_frame(usec, {"frame_usec": usec}, from + after)
		inspector.tell_slow_frame(from + after)
	inspector.tell_slow_frame(from + 900)
	check(slow_entries().is_empty(), "%s: nothing is noted within the second" % who)
	inspector.tell_slow_frame(from + 1000)
	var noted: Array = slow_entries()
	var said: String = JSON.stringify(noted)
	check(noted.size() == 1 and said.contains("\"ms\":900") and said.contains("\"left_out\":2"),
		"%s: then the longest frame of the second, and how many were left out: %s" % [who, said])
	check(said.contains("\"all_ms\":[40.0,900.0,50.0]"), "%s: and how long each of them was" % who)
	inspector.record.clear()
	inspector.forget_slow_frame()
	var scopes: Dictionary = {}
	for number: int in 300:
		scopes["scope.number_%d" % number] = number
	var began: int = Time.get_ticks_usec()
	for number: int in 40:
		inspector.keep_slow_frame(30000 + number, {"frame_usec": 30000 + number, "noted": scopes}, from + number * 25)
		inspector.tell_slow_frame(from + number * 25)
	print("MEASURED slow frames, %s: forty in one second cost %.3f ms each" % [who, (Time.get_ticks_usec() - began) / 40000.0])
	inspector.forget_slow_frame()
	inspector.record.clear()

func tree_words_are_read() -> void:
	var tree := Tree.new()
	tree.columns = 2
	var empty_words: Array[String] = []
	Inspector.words_in(tree, empty_words)
	check(empty_words.is_empty(), "a Tree with no root produces no words: %s" % [empty_words])

	var root_item: TreeItem = tree.create_item()
	var shown: TreeItem = tree.create_item(root_item)
	shown.set_text(0, "great helms")
	shown.set_text(1, "4 gold")
	var hidden: TreeItem = tree.create_item(root_item)
	hidden.set_text(0, "hidden helm")
	hidden.visible = false
	var folded: TreeItem = tree.create_item(root_item)
	folded.set_text(0, "Weapons")
	folded.collapsed = true
	var folded_child: TreeItem = tree.create_item(folded)
	folded_child.set_text(0, "iron broadsword")

	var found: Array[String] = []
	Inspector.words_in(tree, found)
	check(found == ["great helms", "4 gold", "Weapons"],
		"words_in reads multi-column visible TreeItems and skips hidden items and children of collapsed items: %s" % [found])
	tree.free()

func finish() -> void:
	end_test(0)
