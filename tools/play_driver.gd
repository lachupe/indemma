extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Flow = preload("res://tools/play_flow.gd")
const Inside = preload("res://tools/play_inside.gd")
const TOKEN_ENV: String = "INDEMMA_PLAY_TOKEN"
const MODIFIERS: PackedStringArray = ["Ctrl", "Shift", "Alt", "Meta"]
const WALK_STEP_S: float = 8.0
const PROMPT_S: float = 25.0
const WORLD_S: float = 600.0
const PATH_DEPTH: int = 40
const SECRET_LEAST: int = 4

var app: MapExplorer
var inside: Inside
var flow := Flow.new()
var secrets: Dictionary[RegEx, String] = {}
var server := StreamPeerTCP.new()
var login_file: String = ""
var received: PackedByteArray = []
var asks: Array[Dictionary] = []
var words: Dictionary[String, Callable] = {
	"connect": connect_again,
	"login": log_in,
	"send": send_line,
	"typed": type_command,
	"wait": wait_for,
	"shot": take_picture,
	"state": func(_rest: String) -> Dictionary: return inside.state(),
	"look": func(rest: String) -> Dictionary: return inside.look(rest),
	"set": func(rest: String) -> Dictionary: return inside.change(rest.get_slice(" ", 0), after_space(rest)),
	"call": func(rest: String) -> Dictionary: return await inside.run_method(rest.get_slice(" ", 0), after_space(rest)),
	"read": func(rest: String) -> Dictionary: return {"windows": inside.open_windows(rest)},
	"reads": reads,
	"engine": func(_rest: String) -> Dictionary: return inside.engine(),
	"follow": follow,
	"unfollow": unfollow,
	"feed": feed,
	"hold": hold,
	"step": step_link,
	"go": go_on,
	"is": func(rest: String) -> Dictionary: return await holds(rest, "is", same),
	"isnt": func(rest: String) -> Dictionary: return await holds(rest, "is not", func(value: Variant, wanted: String) -> bool: return not same(value, wanted)),
	"has": func(rest: String) -> Dictionary: return await holds(rest, "has", func(value: Variant, wanted: String) -> bool: return words_of(value).containsn(wanted)),
	"above": func(rest: String) -> Dictionary: return await holds(rest, "is above", func(value: Variant, wanted: String) -> bool: return (value is float or value is int) and float(value) > wanted.to_float()),
	"log": transcript,
	"buttons": list_buttons,
	"press": press_button,
	"click": func(rest: String) -> Dictionary: return await click_words(rest, MOUSE_BUTTON_LEFT),
	"rclick": func(rest: String) -> Dictionary: return await click_words(rest, MOUSE_BUTTON_RIGHT),
	"key": press_keys,
	"type": type_into,
	"windows": func(_rest: String) -> Dictionary: return windows(),
	"find": find_rooms,
	"walk": walk_to,
}

func _initialize() -> void:
	call_deferred("run")

func argument(name: String) -> String:
	return HeadlessWorld.argument(name)

func run() -> void:
	login_file = argument("login-file")
	hide_login()
	server.connect_to_host("127.0.0.1", int(argument("play-port")))
	while server.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		server.poll()
		await process_frame
	if server.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		printerr("play_driver: no play server on port %s" % argument("play-port"))
		quit(2)
		return
	tell({"token": OS.get_environment(TOKEN_ENV)})
	app = HeadlessWorld.open_world(self, "play_driver")
	if app == null:
		quit(2)
		return
	root.add_child(app)
	await process_frame
	var problem: String = ""
	if await until(func() -> bool: return app.catalogue != null and app.session_controller.sink.entry_refusal().is_empty(), WORLD_S):
		inside = Inside.new(app)
		flow.read_state = inside.state
		flow.read_shown = inside.shown
		inside.shown()
		flow.tell = func(told: Dictionary) -> void: tell({"flow": told})
		flow.tap(app.link)
		app.session_controller.open_link()
		await until(func() -> bool: return app.link.state == "connected", PROMPT_S)
	else:
		problem = "the world was not ready after %d s, still at: %s" % [int(WORLD_S), unfinished()]
	tell({"ready": true, "problem": problem, "link": app.link.state, "seconds": Time.get_ticks_msec() / 1000})
	while true:
		await process_frame
		if not listen():
			print("play_driver: the play server is gone")
			break
		if asks.is_empty():
			continue
		var ask: Dictionary = asks.pop_front()
		if str(ask["word"]) == "stop":
			break
		await answer(ask)
	print("play_driver: stopped")
	quit(0)

func hide_login() -> void:
	var fields: Dictionary[String, String] = login_fields()
	for field: String in ["password", "account"]:
		var word: String = fields.get(field, "")
		if word.length() >= SECRET_LEAST:
			var written: String = JSON.stringify(word).trim_prefix("\"").trim_suffix("\"")
			for sign: String in "\\.^$|?*+()[]{}":
				written = written.replace(sign, "\\" + sign)
			secrets[RegEx.create_from_string(written if field == "password" else "(?i)\\b%s\\b" % written)] = "<pass phrase>" if field == "password" else "<account>"

func tell(message: Dictionary) -> void:
	var words_told: String = JSON.stringify(message)
	for secret: RegEx in secrets:
		words_told = secret.sub(words_told, secrets[secret], true)
	server.put_data((words_told + "\n").to_utf8_buffer())

func listen() -> bool:
	server.poll()
	if server.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	var waiting: int = server.get_available_bytes()
	if waiting > 0:
		received.append_array(server.get_data(waiting)[1] as PackedByteArray)
	var end: int = received.find(10)
	while end >= 0:
		var ask: Variant = JSON.parse_string(received.slice(0, end).get_string_from_utf8())
		received = received.slice(end + 1)
		if ask is Dictionary:
			asks.append(ask)
		end = received.find(10)
	return true

func answer(ask: Dictionary) -> void:
	var word: String = str(ask["word"])
	var reply: Dictionary = {}
	if words.has(word):
		reply = await words[word].call(str(ask["rest"]))
	else:
		reply = failed("unknown command `%s`; the client knows: %s" % [word, ", ".join(words.keys())])
	if not reply.has("ok"):
		reply["ok"] = true
	reply["id"] = ask["id"]
	tell(reply)

func failed(why: String) -> Dictionary:
	return {"ok": false, "error": why}

func until(met: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not met.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
	return true

func unfinished() -> String:
	var stages: PackedStringArray = []
	for stage: Dictionary in app.startup.snapshot()["stages"]:
		if str(stage["state"]) in ["waiting", "running"]:
			stages.append("%s %d/%d" % [stage["id"], int(stage.get("done", 0)), int(stage.get("total", 0))])
	return ", ".join(stages)

func wait_for(rest: String) -> Dictionary:
	await until(func() -> bool: return false, clampf(rest.to_float(), 0.0, 60.0))
	return {}

func connect_again(_rest: String) -> Dictionary:
	if app.link.state != "connected":
		app.session_controller.open_link()
	if not await until(func() -> bool: return app.link.state == "connected" and app.login_dialog.kind == LoginDialog.KIND_NAME, PROMPT_S):
		return failed("no name prompt: the link is %s %s" % [app.link.state, app.link.last_error])
	return {"link": app.link.state}

func login_fields() -> Dictionary[String, String]:
	var fields: Dictionary[String, String] = {}
	for line: String in FileAccess.get_file_as_string(login_file).split("\n"):
		if "=" in line:
			fields[line.get_slice("=", 0).strip_edges()] = line.substr(line.find("=") + 1)
	return fields

func log_in(_rest: String) -> Dictionary:
	var fields: Dictionary[String, String] = login_fields()
	if not fields.has("account") or not fields.has("password"):
		return failed("the login file holds no account= and password= lines")
	var dialog: LoginDialog = app.login_dialog
	if not await until(func() -> bool: return dialog.kind == LoginDialog.KIND_NAME, PROMPT_S):
		return failed("MUME did not ask for a name")
	app.session_controller.sink.send_login(fields["account"], false)
	if not await until(func() -> bool: return dialog.kind == LoginDialog.KIND_PASSWORD, PROMPT_S):
		return failed("MUME did not ask for the pass phrase: %s" % dialog.notice.text)
	var asked: int = dialog.serial
	app.session_controller.sink.send_login(fields["password"], true)
	if not await until(func() -> bool: return dialog.kind.is_empty() or dialog.serial != asked, PROMPT_S):
		return failed("MUME did not answer the pass phrase; it was sent once and is not sent again")
	if not dialog.kind.is_empty():
		return failed("MUME refused the login: %s" % dialog.notice.text)
	return {}

func send_line(rest: String) -> Dictionary:
	if not app.session_controller.sink.send(rest):
		return failed(app.session_controller.sink.refusal())
	return {}

func type_command(rest: String) -> Dictionary:
	app.session_controller.submit_typed(rest)
	return {}

func take_picture(rest: String) -> Dictionary:
	await process_frame
	await RenderingServer.frame_post_draw
	var saved: Error = root.get_texture().get_image().save_png(rest)
	return {"picture": rest} if saved == OK else failed("the picture was not saved (error %d)" % saved)

static func after_space(rest: String) -> String:
	return rest.substr(rest.find(" ") + 1).strip_edges() if " " in rest else ""

func follow(rest: String) -> Dictionary:
	var found: Dictionary = inside.reach(rest)
	if found.has("error"):
		return failed(str(found["error"]))
	if not inside.followed.has(rest):
		inside.followed.append(rest)
	return {"followed": Array(inside.followed)}

func unfollow(rest: String) -> Dictionary:
	if not inside.followed.has(rest):
		return failed("%s is not followed" % rest)
	inside.followed.remove_at(inside.followed.find(rest))
	return {"followed": Array(inside.followed)}

func feed(rest: String) -> Dictionary:
	if rest.is_empty():
		return failed("feed PACKAGE [JSON]")
	flow.by_hand = true
	app.link.receive_package(rest.get_slice(" ", 0), after_space(rest))
	flow.settle()
	flow.by_hand = false
	return {}

func hold(_rest: String) -> Dictionary:
	app.link.set_process(false)
	return {"held": true}

func step_link(rest: String) -> Dictionary:
	if app.link.is_processing():
		return failed("the link runs freely: `hold` it first")
	for turn: int in clampi(int(rest), 1, 1000):
		app.link.process_frame_work(0.0)
		flow.settle()
	return {"packages_waiting": inside.engine()["packages_waiting"]}

func go_on(_rest: String) -> Dictionary:
	app.link.set_process(true)
	return {"held": false}

static func words_of(value: Variant) -> String:
	return JSON.stringify(value) if value is Dictionary or value is Array else str(value)

static func same(value: Variant, wanted: String) -> bool:
	if (value is float or value is int) and wanted.is_valid_float():
		return is_equal_approx(float(value), wanted.to_float())
	return words_of(value) == wanted

func value_at(path: String) -> Dictionary:
	var at: Variant = inside.state()
	for part: String in path.split(".", false):
		var found: Array = Inside.inside(at, part)
		if found.is_empty():
			return inside.reach(path)
		at = found[0]
	return {"value": at}

func reads(rest: String) -> Dictionary:
	var seconds: float = 0.0
	if rest.get_slice(" ", 0).trim_suffix("s").is_valid_int():
		seconds = clampf(rest.get_slice(" ", 0).to_float(), 0.0, 120.0)
		rest = after_space(rest)
	var window: String = rest.get_slice(" ", 0)
	var wanted: String = after_space(rest)
	if await until(func() -> bool: return JSON.stringify(inside.open_windows(window)).containsn(wanted), seconds):
		return {}
	return failed("no open window '%s' says '%s'; open: %s" % [window, wanted, JSON.stringify(inside.open_windows(window)).left(600)])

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
		return last[0].has("value") and bool(met.call(last[0]["value"], wanted)), seconds)
	if good:
		return {"value": Inside.plain(last[0]["value"], 2)}
	if last[0].has("error"):
		return failed(str(last[0]["error"]))
	return failed("%s %s '%s' does not hold: it is %s" % [path, relation, wanted, words_of(Inside.plain(last[0]["value"], 2)).left(300)])

func transcript(rest: String) -> Dictionary:
	var lines: PackedStringArray = app.console.all_lines()
	return {"lines": Array(lines.slice(maxi(0, lines.size() - (int(rest) if rest.is_valid_int() else 40))))}

func visible_of(node: Node, found: Array[Control], wanted: Callable) -> void:
	if node is Control and wanted.call(node) and (node as Control).is_visible_in_tree():
		found.append(node)
	for child: Node in node.get_children():
		visible_of(child, found, wanted)

func buttons_with(words_wanted: String) -> Array[Control]:
	var found: Array[Control] = []
	visible_of(root, found, func(node: Node) -> bool:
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
	root.push_input(motion, true)
	await process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = point
		event.global_position = point
		root.push_input(event, true)
		await process_frame

func press_keys(rest: String) -> Dictionary:
	var names: PackedStringArray = rest.replace("+", " ").split(" ", false)
	if names.is_empty():
		return failed("key [Ctrl+][Shift+][Alt+]KEY")
	var event := InputEventKey.new()
	var code: Key = KEY_NONE
	for name: String in names:
		match name.capitalize():
			"Ctrl": event.ctrl_pressed = true
			"Shift": event.shift_pressed = true
			"Alt": event.alt_pressed = true
			"Meta": event.meta_pressed = true
			_:
				code = OS.find_keycode_from_string(name)
				if code == KEY_NONE:
					return failed("unknown key %s" % name)
	event.keycode = code
	event.physical_keycode = code
	if code == KEY_NONE:
		return failed("a chord needs a key besides %s" % ", ".join(MODIFIERS))
	for pressed: bool in [true, false]:
		var turn: InputEventKey = event.duplicate()
		turn.pressed = pressed
		Input.parse_input_event(turn)
		await process_frame
		await process_frame
	return {}

func type_into(rest: String) -> Dictionary:
	var hint: String = rest.get_slice("|", 0)
	var text: String = rest.substr(rest.find("|") + 1)
	var found: Array[Control] = []
	visible_of(root, found, func(node: Node) -> bool:
		return node is LineEdit and ("%s %s" % [(node as LineEdit).placeholder_text, (node as LineEdit).text]).containsn(hint))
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
	for window: Node in app.find_children("*", "Window", true, false):
		if (window as Window).visible:
			open.append("%s '%s'" % [window.name, (window as Window).title])
	for panel: Node in app.hud.get_children():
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
			var exits: Dictionary = app.catalogue.exits_of(id)
			for direction: String in exits:
				var outgoing: Array = exits[direction].get("outgoing", [])
				var to: String = str(outgoing[0]) if not outgoing.is_empty() else ""
				if to.is_empty() or ways.has(to) or not app.catalogue.rooms.has(to):
					continue
				var way: PackedStringArray = ways[id].duplicate()
				way.append(direction)
				ways[to] = way
				next.append(to)
				if wanted.call(to):
					found.append({"room": to, "name": str(app.catalogue.rooms[to].get("name", "")), "way": Array(way)})
					if found.size() >= most:
						return found
		edge = next
	return found

func find_rooms(rest: String) -> Dictionary:
	return {"rooms": ways_from(str(app.body_view.current), func(id: String) -> bool:
		return str(app.catalogue.rooms[id].get("name", "")).containsn(rest), 12)}

func walk_to(rest: String) -> Dictionary:
	if str(app.body_view.current) == rest:
		return {"room": rest, "steps": 0}
	var found: Array[Dictionary] = ways_from(str(app.body_view.current), func(id: String) -> bool: return id == rest, 1)
	if found.is_empty():
		return failed("no way to %s within %d steps" % [rest, PATH_DEPTH])
	var steps: int = 0
	for direction: String in found[0]["way"]:
		var before: String = str(app.body_view.current)
		if not app.session_controller.sink.send(direction):
			return failed(app.session_controller.sink.refusal())
		if not await until(func() -> bool: return str(app.body_view.current) != before, WALK_STEP_S):
			return failed("the step %s from %s did not arrive" % [direction, before])
		steps += 1
	return {"room": str(app.body_view.current), "steps": steps}
