class_name InspectorAttach
extends Node

const JOIN_FILE: String = "user://inspector/join.json"
const LOOK_EVERY_S: float = 1.0
const HOLD_MOST_S: float = 10.0
const MODIFIERS: PackedStringArray = ["Ctrl", "Shift", "Alt", "Meta"]
const WALK_STEP_S: float = 8.0
const PROMPT_S: float = 25.0
const DIAL_MS: int = 5000
const PATH_DEPTH: int = 40
const ANSWER_LEAST: int = 16
const COMMAND_S: float = 230.0
const SHORT_S: Dictionary[String, float] = {"call": 30.0, "shot": 30.0}
const SHOWN_MOST: int = 200
const SENT_MOST: int = 1 << 26
const LINE_MOST: int = 1 << 20
const TYPING: PackedStringArray = ["send", "typed", "type", "key"]
const ACTING: PackedStringArray = ["shot", "go", "connect", "send", "typed", "walk", "set", "call", "feed", "hold", "step", "press", "click", "rclick", "key", "type"]

var join_file: String = JOIN_FILE
var ports: Contexts
var root: Node
var session_controller: SessionController
var commands: CommandRunner
var inspector: Inspector
var own_client: bool = false
var server: StreamPeerTCP = null
var received: PackedByteArray = []
var outgoing: PackedByteArray = []
var visit: int = 0
var asks: Array[Dictionary] = []
var notice: Label = null
var words: Dictionary[String, Callable] = {}
var _looked_s: float = 0.0
var _held_s: float = 0.0
var _holding: bool = false
var _busy: bool = false

func _init(contexts: Contexts, reader: Inspector) -> void:
	ports = contexts
	inspector = reader
	name = "InspectorAttach"
	words = {
		"connect": connect_again,
		"send": send_line,
		"typed": type_command,
		"wait": wait_for,
		"shot": take_picture,
		"set": func(rest: String) -> Dictionary: return inspector.change(rest.get_slice(" ", 0), after_space(rest)),
		"call": func(rest: String) -> Dictionary: return await inspector.run_method(rest.get_slice(" ", 0), after_space(rest)),
		"state": func(_rest: String) -> Dictionary: return inspector.state(),
		"read": func(rest: String) -> Dictionary: return {"windows": inspector.open_windows(rest)},
		"reads": reads,
		"engine": func(_rest: String) -> Dictionary: return inspector.engine(),
		"follow": follow,
		"unfollow": unfollow,
		"feed": feed,
		"hold": hold,
		"step": step_link,
		"go": go_on,
		"is": func(rest: String) -> Dictionary: return await holds(rest, "is", same),
		"isnt": func(rest: String) -> Dictionary: return await holds(rest, "is not", func(value: Variant, wanted: String) -> bool: return not same(value, wanted)),
		"has": func(rest: String) -> Dictionary: return await holds(rest, "has", func(value: Variant, wanted: String) -> bool: return words_of(value).containsn(wanted)),
		"above": func(rest: String) -> Dictionary: return await holds(rest, "is above", more),
		"log": transcript,
		"buttons": list_buttons,
		"press": press_button,
		"click": func(rest: String) -> Dictionary: return await click_words(rest, MOUSE_BUTTON_LEFT),
		"rclick": func(rest: String) -> Dictionary: return await click_words(rest, MOUSE_BUTTON_RIGHT),
		"key": press_keys,
		"type": type_into,
		"windows": func(_rest: String) -> Dictionary: return windows(),
		"rooms": find_rooms,
		"walk": walk_to,
	}

func _ready() -> void:
	var registry: MenuRegistry = ports.ui.hud.menu.registry
	registry.developer_changed.connect(developer_set)
	commands.scripts.visited = func() -> bool: return server != null and not own_client
	notice = Label.new()
	notice.name = "AttachedNotice"
	notice.text = "A session is attached and may act"
	notice.visible = false
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ports.ui.hud.add_overlay(notice)
	developer_set(registry.developer)

func allowed() -> bool:
	return own_client or ports.ui.hud.menu.registry.developer

func developer_set(on: bool) -> void:
	set_process(on or own_client)
	if not on and not own_client:
		leave()
	inspector.start_recording(on or own_client, &"attach")

func _process(delta: float) -> void:
	if server == null:
		_looked_s += delta
		if _looked_s >= LOOK_EVERY_S and not own_client:
			_looked_s = 0.0
			look_for_a_call()
		return
	if not listen() or not flush():
		leave()
		return
	if _holding:
		_held_s += delta
		if _held_s > HOLD_MOST_S and not own_client:
			go_on("")
	if not _busy and not asks.is_empty():
		_busy = true
		var ask: Dictionary = asks.pop_front()
		var here: int = visit
		await answer(ask, here)
		if here == visit:
			_busy = false

func look_for_a_call() -> void:
	if not FileAccess.file_exists(join_file):
		return
	var asked: Variant = JsonFile.read_quiet(join_file)
	DirAccess.remove_absolute(join_file)
	if asked is Dictionary:
		var fields: Dictionary = asked
		var expected: String = str(fields.get("answer", ""))
		if expected.length() >= ANSWER_LEAST:
			dial(int(str(fields.get("port", "0"))), str(fields.get("token", "")), expected)

func dial(port: int, token: String, expected: String = "") -> bool:
	var caller := StreamPeerTCP.new()
	if caller.connect_to_host("127.0.0.1", port) != OK:
		return false
	var deadline: int = Time.get_ticks_msec() + DIAL_MS
	caller.poll()
	while caller.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		caller.poll()
	var known: bool = caller.get_status() == StreamPeerTCP.STATUS_CONNECTED
	if known:
		caller.put_data((JSON.stringify({"token": token}) + "\n").to_utf8_buffer())
		known = expected.is_empty() or await answered(caller, expected, deadline)
	if not known or server != null or not allowed():
		caller.disconnect_from_host()
		return false
	server = caller
	inspector.flowed.connect(pass_on)
	notice.visible = not own_client
	if not own_client:
		say({"ready": true, "problem": "", "about": inspector.masked(inspector.about())})
	return true

func answered(caller: StreamPeerTCP, expected: String, deadline: int) -> bool:
	var wanted: PackedByteArray = (expected + "\n").to_utf8_buffer()
	while caller.get_status() == StreamPeerTCP.STATUS_CONNECTED and Time.get_ticks_msec() < deadline:
		if caller.get_available_bytes() >= wanted.size():
			var got: Array = caller.get_data(wanted.size())
			var bytes: PackedByteArray = got[1]
			return bytes == wanted
		await get_tree().process_frame
		caller.poll()
	return false

func leave() -> void:
	if server == null:
		return
	flush()
	server.disconnect_from_host()
	server = null
	visit += 1
	_busy = false
	received.clear()
	outgoing.clear()
	asks.clear()
	inspector.flowed.disconnect(pass_on)
	inspector.followed.clear()
	if _holding:
		go_on("")
	notice.visible = false

func pass_on(entry: Dictionary) -> void:
	say({"flow": entry})

func say(message: Dictionary) -> void:
	if server != null:
		outgoing.append_array((JSON.stringify(message) + "\n").to_utf8_buffer())

func flush() -> bool:
	if not outgoing.is_empty():
		var told: Array = server.put_partial_data(outgoing)
		var went: int = told[1]
		if went > 0:
			outgoing = outgoing.slice(went)
	return outgoing.size() <= SENT_MOST

func listen() -> bool:
	server.poll()
	if server.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	var waiting: int = server.get_available_bytes()
	if waiting > 0:
		var got: Array = server.get_data(waiting)
		var bytes: PackedByteArray = got[1]
		received.append_array(bytes)
	var end: int = received.find(10)
	while end >= 0:
		var ask: Variant = Inspector.parsed(received.slice(0, end).get_string_from_utf8())
		received = received.slice(end + 1)
		if ask is Dictionary:
			var fields: Dictionary = ask
			asks.append(fields)
		end = received.find(10)
	return received.size() <= LINE_MOST

func answer(ask: Dictionary, here: int) -> void:
	var word: String = str(ask.get("word", ""))
	var rest: String = str(ask.get("rest", ""))
	var reply: Dictionary = {}
	if word == "stop":
		leave()
		return
	if word in ACTING and not own_client:
		ports.ui.console.write_notice("· attached session: %s" % shown_as(word, rest))
	if words.has(word) or inspector.words.has(word):
		var work: Callable = words[word] if words.has(word) else inspector.words[word]
		reply = inspector.masked(await within(work, rest, TypedRead.num(SHORT_S, word, COMMAND_S)))
	else:
		reply = failed("unknown command `%s`; the client knows: %s" % [word, ", ".join(words.keys() + inspector.words.keys())])
	if here != visit:
		return
	if not reply.has("ok"):
		reply["ok"] = true
	reply["id"] = ask.get("id", 0)
	say(reply)

func shown_as(word: String, rest: String) -> String:
	if word in TYPING and (not ports.session.remote_echo() or ports.ui.console.input.secret or ports.ui.login_dialog().kind == LoginDialog.KIND_PASSWORD):
		return word
	var line: String = str(inspector.masked({"did": " ".join([word, rest])}).get("did", word))
	return line if line.length() <= SHOWN_MOST else "%s… (%d letters)" % [line.left(SHOWN_MOST), line.length()]

func within(work: Callable, rest: String, seconds: float) -> Dictionary:
	var answers: Array = []
	fill(work, rest, answers)
	if not await until(func() -> bool: return not answers.is_empty(), seconds):
		return failed("no answer within %d s; it may still be running" % int(seconds))
	if not answers[0] is Dictionary:
		return failed("the command failed inside the game: see `errors`")
	return answers[0]

func fill(work: Callable, rest: String, answers: Array) -> void:
	var told: Variant = await work.call(rest)
	answers.append(told)

func until(met: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not met.call():
		if server == null or Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true

func wait_for(rest: String) -> Dictionary:
	await until(func() -> bool: return false, clampf(rest.to_float(), 0.0, 60.0))
	return {}

func connect_again(_rest: String) -> Dictionary:
	if ports.session.link_now().state != "connected":
		session_controller.open_link()
	if not await until(func() -> bool: return ports.session.link_now().state == "connected" and ports.ui.login_dialog().kind == LoginDialog.KIND_NAME, PROMPT_S):
		return failed("no name prompt: the link is %s %s" % [ports.session.link_now().state, ports.session.link_now().last_error])
	return {"link": ports.session.link_now().state}

func send_line(rest: String) -> Dictionary:
	if not ports.commands.sink.send(rest):
		return failed(ports.commands.sink.refusal())
	return {}

func type_command(rest: String) -> Dictionary:
	session_controller.submit_typed(rest)
	return {}

func take_picture(rest: String) -> Dictionary:
	if not own_client and (rest.get_extension() != "png" or FileAccess.file_exists(rest)):
		return failed("shot PATH: a new .png file")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = GpuReadback.screen(get_tree().root.get_texture())
	if picture == null:
		return failed("this client draws no picture")
	var saved: Error = picture.save_png(rest)
	return {"picture": rest} if saved == OK else failed("the picture was not saved (error %d)" % saved)

static func after_space(rest: String) -> String:
	return rest.substr(rest.find(" ") + 1).strip_edges() if " " in rest else ""

func follow(rest: String) -> Dictionary:
	var found: Dictionary = inspector.reach(rest)
	if found.has("error"):
		return failed(str(found["error"]))
	if not inspector.followed.has(rest):
		inspector.followed.append(rest)
	return {"followed": Array(inspector.followed)}

func unfollow(rest: String) -> Dictionary:
	if not inspector.followed.has(rest):
		return failed("%s is not followed" % rest)
	inspector.followed.remove_at(inspector.followed.find(rest))
	return {"followed": Array(inspector.followed)}

func feed(rest: String) -> Dictionary:
	if rest.is_empty():
		return failed("feed PACKAGE [JSON]")
	inspector.by_hand = true
	ports.session.link_now().receive_package(rest.get_slice(" ", 0), after_space(rest))
	inspector.settle()
	inspector.by_hand = false
	return {}

func hold(_rest: String) -> Dictionary:
	ports.session.link_now().set_process(false)
	_holding = true
	_held_s = 0.0
	return {"held": true}

func step_link(rest: String) -> Dictionary:
	if ports.session.link_now().is_processing():
		return failed("the link runs freely: `hold` it first")
	for turn: int in clampi(int(rest), 1, 1000):
		ports.session.link_now().process_frame_work(0.0)
		inspector.settle()
	return {"packages_waiting": inspector.engine()["packages_waiting"]}

func go_on(_rest: String) -> Dictionary:
	ports.session.link_now().set_process(true)
	_holding = false
	return {"held": false}

static func words_of(value: Variant) -> String:
	return JSON.stringify(value) if value is Dictionary or value is Array else str(value)

static func same(value: Variant, wanted: String) -> bool:
	if Inspector.is_number(value) and wanted.is_valid_float():
		return is_equal_approx(str(value).to_float(), wanted.to_float())
	return words_of(value) == wanted

static func more(value: Variant, than: String) -> bool:
	return Inspector.is_number(value) and str(value).to_float() > than.to_float()

func value_at(path: String) -> Dictionary:
	var at: Variant = inspector.state()
	for part: String in path.split(".", false):
		var found: Array = Inspector.inside(at, part)
		if found.is_empty():
			return inspector.reach(path)
		at = found[0]
	return {"value": at}

func reads(rest: String) -> Dictionary:
	var seconds: float = 0.0
	if rest.get_slice(" ", 0).trim_suffix("s").is_valid_int():
		seconds = clampf(rest.get_slice(" ", 0).to_float(), 0.0, 120.0)
		rest = after_space(rest)
	var window: String = rest.get_slice(" ", 0)
	var wanted: String = after_space(rest)
	if await until(func() -> bool: return JSON.stringify(inspector.open_windows(window)).containsn(wanted), seconds):
		return {}
	return failed("no open window '%s' says '%s'; open: %s" % [window, wanted, JSON.stringify(inspector.open_windows(window)).left(600)])

func holds(rest: String, relation: String, met: Callable) -> Dictionary:
	var first: String = rest.get_slice(" ", 0)
	var seconds: float = 0.0
	if first.ends_with("s") and first.trim_suffix("s").is_valid_int():
		seconds = clampf(first.trim_suffix("s").to_float(), 0.0, 120.0)
		rest = after_space(rest)
	var path: String = rest.get_slice(" ", 0)
	var wanted: String = after_space(rest)
	if path.is_empty():
		return failed("%s [SECONDSs] PATH VALUE" % relation)
	var last: Array[Dictionary] = [{}]
	var good: bool = await until(func() -> bool:
		last[0] = value_at(path)
		var met_now: bool = last[0].has("value") and met.call(last[0]["value"], wanted)
		return met_now, seconds)
	if good:
		return {"value": Inspector.plain(last[0]["value"], 2)}
	if last[0].has("error"):
		return failed(str(last[0]["error"]))
	return failed("%s %s '%s' does not hold: it is %s" % [path, relation, wanted, words_of(Inspector.plain(last[0]["value"], 2)).left(300)])

func transcript(rest: String) -> Dictionary:
	var lines: PackedStringArray = ports.ui.console.all_lines()
	return {"lines": Array(lines.slice(maxi(0, lines.size() - (int(rest) if rest.is_valid_int() else 40))))}

func visible_of(node: Node, found: Array[Control], wanted: Callable) -> void:
	if node is Control and wanted.call(node) and (node as Control).is_visible_in_tree():
		found.append(node)
	for child: Node in node.get_children():
		visible_of(child, found, wanted)

func buttons_with(words_wanted: String) -> Array[Control]:
	var found: Array[Control] = []
	visible_of(get_tree().root, found, func(node: Node) -> bool:
		return node is Button and (words_wanted.is_empty() or ("%s %s" % [(node as Button).text, (node as Button).tooltip_text]).containsn(words_wanted)))
	return found

func list_buttons(rest: String) -> Dictionary:
	var rows: Array[Dictionary] = []
	for control: Control in buttons_with(rest):
		var button: Button = control
		var box: Rect2 = button.get_global_rect()
		rows.append({"text": button.text, "tip": button.tooltip_text, "disabled": button.disabled,
			"at": [int(box.get_center().x), int(box.get_center().y)]})
	return {"buttons": rows}

func press_button(rest: String) -> Dictionary:
	var found: Array[Control] = buttons_with(rest)
	if found.is_empty():
		return failed("no visible button says '%s'" % rest)
	var button: Button = found[0]
	if button.disabled:
		return failed("the button '%s' is disabled" % button.text)
	var named: String = button.text if not button.text.is_empty() else button.tooltip_text
	await click_at(button.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	return {"pressed": named}

func click_words(rest: String, button: MouseButton) -> Dictionary:
	var parts: PackedStringArray = rest.split(" ", false)
	if parts.size() != 2:
		return failed("click X Y")
	await click_at(Vector2(parts[0].to_float(), parts[1].to_float()), button)
	return {}

func click_at(point: Vector2, button: MouseButton) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_tree().root.push_input(motion, true)
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = point
		event.global_position = point
		get_tree().root.push_input(event, true)
		await get_tree().process_frame

func press_keys(rest: String) -> Dictionary:
	var names: PackedStringArray = rest.replace("+", " ").split(" ", false)
	if names.is_empty():
		return failed("key [Ctrl+][Shift+][Alt+]KEY")
	var event := InputEventKey.new()
	var code: Key = KEY_NONE
	for part: String in names:
		match part.capitalize():
			"Ctrl": event.ctrl_pressed = true
			"Shift": event.shift_pressed = true
			"Alt": event.alt_pressed = true
			"Meta": event.meta_pressed = true
			_:
				code = OS.find_keycode_from_string(part)
				if code == KEY_NONE:
					return failed("unknown key %s" % part)
	event.keycode = code
	event.physical_keycode = code
	if code == KEY_NONE:
		return failed("a chord needs a key besides %s" % ", ".join(MODIFIERS))
	for pressed: bool in [true, false]:
		var turn: InputEventKey = event.duplicate()
		turn.pressed = pressed
		Input.parse_input_event(turn)
		await get_tree().process_frame
		await get_tree().process_frame
	return {}

func type_into(rest: String) -> Dictionary:
	var hint: String = rest.get_slice("|", 0)
	var text: String = rest.substr(rest.find("|") + 1)
	var found: Array[Control] = []
	visible_of(get_tree().root, found, func(node: Node) -> bool:
		return node is LineEdit and ("%s %s" % [(node as LineEdit).placeholder_text, "" if (node as LineEdit).secret else (node as LineEdit).text]).containsn(hint))
	if found.is_empty() or not "|" in rest:
		return failed("type HINT|TEXT: no visible field matches '%s'" % hint)
	var field: LineEdit = found[0]
	field.grab_focus()
	field.text = text
	field.text_changed.emit(text)
	field.text_submitted.emit(text)
	return {}

func windows() -> Dictionary:
	var open: Array[String] = []
	for window: Node in root.find_children("*", "Window", true, false):
		if (window as Window).visible:
			open.append("%s '%s'" % [window.name, (window as Window).title])
	for panel: Node in ports.ui.hud.get_children():
		if panel is PanelContainer and (panel as Control).visible:
			open.append(str(panel.name))
	return {"open": open}

func ways_from(start: String, wanted: Callable, most: int) -> Array[Dictionary]:
	var ways: Dictionary[String, PackedStringArray] = {start: PackedStringArray()}
	var edge: Array[String] = [start]
	var found: Array[Dictionary] = []
	for depth: int in PATH_DEPTH:
		var next: Array[String] = []
		for id: String in edge:
			var exits: Dictionary = ports.map.catalogue().exits_of(id)
			for direction: String in exits:
				var exit: Dictionary = exits[direction]
				var outgoing: Array = exit.get("outgoing", [])
				var to: String = str(outgoing[0]) if not outgoing.is_empty() else ""
				if to.is_empty() or ways.has(to) or not ports.map.catalogue().rooms.has(to):
					continue
				var way: PackedStringArray = ways[id].duplicate()
				way.append(direction)
				ways[to] = way
				next.append(to)
				if wanted.call(to):
					found.append({"room": to, "name": room_name(to), "way": Array(way)})
					if found.size() >= most:
						return found
		edge = next
	return found

func find_rooms(rest: String) -> Dictionary:
	return {"rooms": ways_from(str(ports.body_view.current), func(id: String) -> bool:
		return room_name(id).containsn(rest), 12)}

func room_name(id: String) -> String:
	var room: Dictionary = ports.map.catalogue().rooms.get(id, {})
	return str(room.get("name", ""))

func walk_to(rest: String) -> Dictionary:
	if str(ports.body_view.current) == rest:
		return {"room": rest, "steps": 0}
	var found: Array[Dictionary] = ways_from(str(ports.body_view.current), func(id: String) -> bool: return id == rest, 1)
	if found.is_empty():
		return failed("no way to %s within %d steps" % [rest, PATH_DEPTH])
	var steps: int = 0
	for direction: String in found[0]["way"]:
		var before: String = str(ports.body_view.current)
		if server == null:
			return failed("the session was detached on the way")
		if not ports.commands.sink.send(direction):
			return failed(ports.commands.sink.refusal())
		if not await until(func() -> bool: return str(ports.body_view.current) != before, WALK_STEP_S):
			return failed("the step %s from %s did not arrive" % [direction, before])
		steps += 1
	return {"room": str(ports.body_view.current), "steps": steps}

func failed(why: String) -> Dictionary:
	return {"ok": false, "error": why}
