# tier: fast
extends "res://tests/test_support.gd"

const SECRET: String = "correct\"horse\\battery"
const ANSWER: String = "0123456789abcdef0123456789abcdef"

var join_file: String = "user://inspector/smoke-%d.json" % OS.get_process_id()
var failed: bool = false
var app: MapExplorer
var link: OfflineLink
var listener := TCPServer.new()
var visitor: StreamPeerTCP = null
var heard: Array[Dictionary] = []
var received: PackedByteArray = []
var asked: int = 0

func _initialize() -> void:
	call_deferred("run")

func call_the_game() -> void:
	DirAccess.make_dir_recursive_absolute(join_file.get_base_dir())
	var file: FileAccess = FileAccess.open(join_file, FileAccess.WRITE)
	file.store_string(JSON.stringify({"port": listener.get_local_port(), "token": "smoke", "answer": ANSWER}))
	file.close()

func read_visitor() -> void:
	if visitor == null:
		if not listener.is_connection_available():
			return
		visitor = listener.take_connection()
	visitor.poll()
	if visitor.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var waiting: int = visitor.get_available_bytes()
	if waiting > 0:
		var got: Array = visitor.get_data(waiting)
		var bytes: PackedByteArray = got[1]
		received.append_array(bytes)
	var end: int = received.find(10)
	while end >= 0:
		var message: Variant = JSON.parse_string(received.slice(0, end).get_string_from_utf8())
		received = received.slice(end + 1)
		if message is Dictionary:
			var fields: Dictionary = message
			heard.append(fields)
		end = received.find(10)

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
	visitor.put_data((JSON.stringify({"id": asked, "word": word, "rest": rest}) + "\n").to_utf8_buffer())
	var found: Array[Dictionary] = []
	await wait_until(func() -> bool:
		for message: Dictionary in heard:
			if int(str(message.get("id", 0)).to_float()) == asked:
				found.append(message)
				return true
		return false, 10.0)
	return found[0] if not found.is_empty() else {}

func let_in(words: String) -> bool:
	visitor = null
	heard.clear()
	received.clear()
	call_the_game()
	if not await wait_until(func() -> bool: return not heard.is_empty(), 5.0):
		return false
	visitor.put_data((words + "\n").to_utf8_buffer())
	return await wait_until(func() -> bool: return heard.size() >= 2, 3.0)

func refused(word: String, rest: String) -> bool:
	return not bool((await ask(word, rest)).get("ok", true))

func flows(words: String) -> bool:
	return heard.any(func(message: Dictionary) -> bool: return message.has("flow") and JSON.stringify(message).contains(words))

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var registry: MenuRegistry = app.hud.menu.registry
	registry.set_developer(false)
	app.inspector_attach.join_file = join_file
	await settle()
	check(listener.listen(0, "127.0.0.1") == OK, "the visitor listens")

	call_the_game()
	check(not await wait_until(func() -> bool: return visitor != null, 2.5), "options off: no answer to a call")
	check(not app.inspector.recording and app.inspector.record.entries.is_empty(), "options off: nothing is recorded")

	registry.set_developer(true)
	check(not await let_in("f".repeat(ANSWER.length())) and app.inspector_attach.server == null, "one who did not write the call is not let in")
	slow_frames_are_thinned()
	check(await let_in(ANSWER), "options on: the game takes the call: %s" % [heard])
	if app.inspector_attach.server == null:
		finish()
		return
	check(str(heard[0].get("token", "")) == "smoke", "it shows the token first")
	check(not FileAccess.file_exists(join_file), "the call is taken once")
	check(app.inspector_attach.notice.visible, "a sign says that a session is attached")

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
	check(str((await ask("look", "readers.vitals")).get("object", "")) == "CharVitals", "look reads an object")
	var found: Dictionary = await ask("find", "ConsolePanel")
	check(JSON.stringify(found.get("found", [])).contains("ConsolePanel"), "find finds a node by its kind: %s" % [found])

	check(bool((await ask("send", "look")).get("ok", false)) and link.sent.has("look"), "a line is sent for the visitor: %s" % [link.sent])
	check(JSON.stringify(Array(app.console.all_lines())).contains("attached session: send look"), "the player sees what the visitor sends")
	link.feed([["MMapper.Session.State", {"role": "observing", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	link.driving = false
	await settle()
	check(await refused("send", "score") and not link.sent.has("score"), "while the client only observes, nothing is sent")
	link.driving = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	await settle()
	check(bool((await ask("feed", "Char.Vitals {\"hp\":17}")).get("ok", false)) and int(app.readers.vitals.vitals.get("hp", 0)) == 17, "a package is fed")
	check(bool((await ask("hold")).get("ok", false)) and not app.link.is_processing(), "the link is held")

	check(await refused("set", "inspector_attach.own_client true") and not app.inspector_attach.own_client, "a visit cannot be made the game's own client")
	check(await refused("call", "inspector_attach.set [\"own_client\", true]") and await refused("call", "commands.set_indexed [\"scripts:allowed\", true]"), "nor round it")
	app.commands.scripts.allowed = false
	check(await refused("set", "commands.scripts.allowed true") and await refused("call", "commands.scripts.switch [true]"), "Player scripts are the player's")
	await ask("typed", "#script on")
	check(not app.commands.scripts.allowed, "typed by a visitor neither")
	check(bool((await ask("key", "Keypad 8")).get("ok", false)) and bool((await ask("key", "Ctrl+Page Up")).get("ok", false)), "a key is read by the names the bindings use")
	check(await refused("key", "Nokey") and await refused("key", "Hyper+K") and await refused("key", ""), "a key nobody knows is refused")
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
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	await settle()
	app.console.write_notice("Characters in account Quillon")
	await settle()
	check(JSON.stringify(app.inspector.record.entries).contains("Quillon"), "a name not known yet stands in the record")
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
		for secret: String in ["horse", "Zanzibar", "Quillon", "swordfish"]:
			check(not kept.contains(secret), "%s does not hold %s" % [file, secret])
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

	visitor.put_data((JSON.stringify({"id": 900, "word": "stop", "rest": ""}) + "\n").to_utf8_buffer())
	check(await wait_until(func() -> bool: return app.inspector_attach.server == null, 5.0), "the visitor leaves")
	check(await let_in(ANSWER) and bool((await ask("about")).get("ok", false)), "a second visit is answered")
	var costs: Dictionary = (await ask("frames")).get("recording_costs", {})
	print("inspector_smoke: recording costs %s" % [costs])

	registry.set_developer(false)
	await settle()
	check(app.link.is_processing(), "after the visit nothing is held")
	check(app.inspector.record.entries.is_empty() and app.inspector.phrases_kept() == 0, "options off: neither record nor phrase is kept")
	check(not app.inspector_attach.notice.visible and not app.inspector.recording, "options off: sign and record are gone")
	finish()

func slow_entries() -> Array:
	return app.inspector.record.entries.filter(func(entry: Dictionary) -> bool: return entry["from"] == "frame")

func slow_frames_are_thinned() -> void:
	var inspector: Inspector = app.inspector
	inspector.forget_slow_frame()
	inspector.record.clear()
	var from: int = Time.get_ticks_msec()
	for made: Array in [[40000, 0], [900000, 300], [50000, 600]]:
		var usec: int = made[0]
		var after: int = made[1]
		inspector.keep_slow_frame(usec, {"frame_usec": usec}, from + after)
	inspector.tell_slow_frame(from + 900)
	check(slow_entries().is_empty(), "with no session attached, nothing is noted within the second")
	inspector.tell_slow_frame(from + 1000)
	var noted: Array = slow_entries()
	var said: String = JSON.stringify(noted)
	check(noted.size() == 1 and said.contains("\"ms\":900") and said.contains("\"left_out\":2"),
		"then the longest frame of the second, and how many were left out: %s" % said)

func finish() -> void:
	DirAccess.remove_absolute(join_file)
	listener.stop()
	end_test(0)
