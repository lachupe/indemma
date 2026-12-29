class_name GameHands
extends Node

const ABOUT: String = "#drive WHAT [ARGS]: works the client as hands do, for tests and tools:" \
	+ " buttons [WORDS] · press WORDS · click X Y (picture pixels) · rclick X Y · key Ctrl+K · type HINT|TEXT · windows · read [WINDOW] · shot PATH.png" \
	+ " · send LINE · typed LINE · rooms WORDS · walk ROOM · log [N] · hold [the link, 10 s at most] · step [N] · go · feed PACKAGE JSON" \
	+ " · is|isnt|has|above [5s] PATH VALUE · follow PATH · set PATH VALUE and call PATH [ARGUMENTS] (Player scripts on)"
const ASK: String = "Indemma.Do"
const ANSWER: String = "Indemma.Answer"
const FLOW: String = "Indemma.Flow"
const WIRE: String = "Indemma.Wire"
const FLOWS: Dictionary[String, Array] = {"": [FLOW], "on": [FLOW], "mume": [WIRE], "all": [FLOW, WIRE], "off": []}
const HOLD_MOST_S: float = 10.0
const WALK_STEP_S: float = 8.0
const PROMPT_S: float = 25.0
const PATH_DEPTH: int = 40
const COMMAND_S: float = 230.0
const SHORT_S: Dictionary[String, float] = {"call": 30.0, "shot": 30.0}
const SHOWN_MOST: int = 200
const CHANGING: PackedStringArray = ["set", "call"]
const ACTING: PackedStringArray = ["shot", "go", "connect", "send", "typed", "walk", "set", "call", "feed", "hold", "step", "press", "click", "rclick", "key", "type"]

var ports: Contexts
var root: Node
var session_controller: SessionController
var commands: CommandRunner
var inspector: Inspector
var port: ClientPort
var own_token: String = ""
var own_client: bool = false
var visit: int = 0
var for_client: int = 0
var asks: Array[Dictionary] = []
var words: Dictionary[String, Callable] = {}
var _visited: bool = false
var _held_s: float = 0.0
var _holding: bool = false
var _busy: bool = false

func _init(contexts: Contexts, reader: Inspector, way_in: ClientPort) -> void:
	ports = contexts
	inspector = reader
	port = way_in
	name = "GameHands"
	words = {
		"flow": tell_flow,
		"own": show_token,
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
		"lacks": lacks,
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
	port.asked.connect(hear)
	port.changed.connect(visit_changed)
	set_process(false)
	developer_set(registry.developer)

func developer_set(on: bool) -> void:
	inspector.start_recording(on, &"developer")

func visited() -> bool:
	return not own_client and (port.connected() or for_client > 0)

func visit_changed() -> void:
	if port.connected() == _visited:
		return
	_visited = port.connected()
	set_process(_visited)
	if _visited:
		return
	visit += 1
	_busy = false
	own_client = false
	asks.clear()
	tell_flow("off")
	inspector.followed.clear()
	if _holding:
		go_on("")

func _process(delta: float) -> void:
	FrameBudget.begin(&"session.hands")
	attend(delta)
	FrameBudget.end(&"session.hands")

func attend(delta: float) -> void:
	if _holding:
		_held_s += delta
		if _held_s > HOLD_MOST_S and not own_client:
			go_on("")
	if not _busy and not asks.is_empty():
		take_next()

func take_next() -> void:
	_busy = true
	var asked: Dictionary = asks.pop_front()
	var here: int = visit
	await answer(asked, here)
	if here == visit:
		_busy = false

func hear(package: String, body: String) -> void:
	if package != ASK:
		return
	var asked: Variant = Inspector.parsed(body)
	if asked is Dictionary:
		var fields: Dictionary = asked
		asks.append(fields)

func pass_on(entry: Dictionary) -> void:
	port.tell(FLOW, entry)

func pass_wire(entry: Dictionary) -> void:
	port.tell(WIRE, entry)

func tell_flow(rest: String) -> Dictionary:
	if not FLOWS.has(rest):
		return failed("flow on, mume, all or off")
	var wanted: Array = FLOWS[rest]
	if not wanted.is_empty() and not port.connected():
		return failed("the flow is told to a client that connected and takes GMCP")
	var no_wire: String = ports.session.link_now().no_wire() if WIRE in wanted else ""
	if rest == "mume" and not no_wire.is_empty():
		return failed(no_wire)
	for pair: Array in [[FLOW, inspector.flowed, pass_on], [WIRE, inspector.wired, pass_wire]]:
		var told: Signal = pair[1]
		var heard: Callable = pair[2]
		if pair[0] in wanted and not told.is_connected(heard):
			told.connect(heard)
		elif not pair[0] in wanted and told.is_connected(heard):
			told.disconnect(heard)
	inspector.start_recording(not wanted.is_empty(), &"client")
	var answer: Dictionary = {"flow": not wanted.is_empty(), "told": wanted}
	if not no_wire.is_empty():
		answer["no_wire"] = no_wire
	return answer

func show_token(rest: String) -> Dictionary:
	if own_token.is_empty() or rest != own_token:
		return failed("this game has an owner, and it is not this client")
	own_client = true
	return {}

func answer(asked: Dictionary, here: int) -> void:
	var word: String = str(asked.get("word", ""))
	var rest: String = str(asked.get("rest", ""))
	if word == "stop":
		port.leave()
		return
	if word in ACTING and not own_client:
		ports.ui.console.write_notice("· the other client: %s" % shown_as(word, rest))
	var reply: Dictionary = await perform(word, rest)
	if here != visit:
		return
	reply = reply.duplicate()
	if not reply.has("ok"):
		reply["ok"] = true
	reply["id"] = asked.get("id", 0)
	var packed: Array[PackedByteArray] = []
	if word in Inspector.SPELLED:
		await inspector.aside(func() -> void: packed.append(TelnetLines.message(ANSWER, reply)))
		if here != visit:
			return
	else:
		packed.append(TelnetLines.message(ANSWER, reply))
	if not port.tell_packed(packed[0]):
		port.tell(ANSWER, {"ok": false, "id": reply["id"], "error": "the answer is too large to send: ask for less"})

func perform(word: String, rest: String) -> Dictionary:
	if not words.has(word) and not inspector.words.has(word):
		return failed("unknown command `%s`; the client knows: %s" % [word, ", ".join(words.keys() + inspector.words.keys())])
	if word in CHANGING and not own_client and not commands.scripts.allowed:
		return failed("%s changes the running client: it needs Player scripts, which the player switches on before a client connects" % word)
	var work: Callable = words[word] if words.has(word) else inspector.words[word]
	var told: Dictionary = await within(work, rest, TypedRead.num(SHORT_S, word, COMMAND_S))
	return told if word in Inspector.SPELLED else inspector.masked(told)

func run_command(args: String) -> void:
	var line: String = args.strip_edges()
	if line.is_empty():
		commands.engine.said.emit(ABOUT, false)
		return
	var word: String = line.get_slice(" ", 0).to_lower()
	if word in ACTING and not commands.engine.by_hand and not commands.scripts.allowed:
		commands.engine.said.emit("#drive %s is typed by hand: no key, alias, action or timer may work the client while Player scripts are off." % word, true)
		return
	var told: Dictionary = await perform(word, after_space(line))
	if commands != null:
		inspector.unheard(func() -> void: commands.engine.said.emit(InspectCommand.text_of(told, "#drive"), told.has("error")))

func shown_as(word: String, rest: String) -> String:
	if word in ACTING and (not ports.session.remote_echo() or ports.ui.console.input.secret or ports.ui.login_dialog().kind == LoginDialog.KIND_PASSWORD):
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
	var theirs: int = 1 if visited() else 0
	for_client += theirs
	var told: Variant = await work.call(rest)
	for_client -= theirs
	answers.append(told)

func left(here: int) -> bool:
	return here != visit and for_client > 0

func until(met: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	var here: int = visit
	while not met.call():
		if left(here) or Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true

func wait_for(rest: String) -> Dictionary:
	await until(func() -> bool: return false, clampf(rest.to_float(), 0.0, 60.0))
	return {}

func connect_again(_rest: String) -> Dictionary:
	if ports.session.link_now().state != "connected":
		session_controller.open_link()
	if not await until(func() -> bool: return not session_controller.connect_held(), COMMAND_S - PROMPT_S):
		return failed(session_controller.link_wait_words())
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
	set_process(true)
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
	set_process(_visited)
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

func lacks(rest: String) -> Dictionary:
	var seconds: float = 0.0
	var first: String = rest.get_slice(" ", 0)
	var wait_word: String = first.trim_suffix("s")
	if first.ends_with("s") and wait_word.is_valid_int() and wait_word.to_int() >= 0:
		seconds = clampf(wait_word.to_float(), 0.0, 120.0)
		rest = after_space(rest)
	var window: String = rest.get_slice(" ", 0)
	var forbidden: String = after_space(rest)
	var phrases: PackedStringArray = []
	for part: String in forbidden.split("|", false):
		var phrase: String = part.strip_edges()
		if not phrase.is_empty():
			phrases.append(phrase)
	if window.is_empty() or phrases.is_empty():
		return failed("lacks [SECONDSs] WINDOW WORDS[|WORDS...]")
	var all_windows: bool = window == "*"
	var target: String = "" if all_windows else window
	var last_hit: Array[Dictionary] = [{}]
	var absent: bool = await until(func() -> bool:
		last_hit[0] = first_window_match(inspector.open_windows(target, all_windows), phrases)
		return last_hit[0].is_empty(), seconds)
	if absent:
		return {}
	return failed("open window '%s' still says '%s'" % [str(last_hit[0].get("window", window)), str(last_hit[0].get("phrase", forbidden))])

static func first_window_match(shown: Dictionary, phrases: PackedStringArray) -> Dictionary:
	for win: Variant in shown:
		var text: String = "%s %s" % [str(win), JSON.stringify(shown[win])]
		for phrase: String in phrases:
			if text.containsn(phrase):
				return {"window": str(win), "phrase": phrase}
	return {}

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
	for child: Node in node.get_children(true):
		if not child is Window or (child as Window).visible:
			visible_of(child, found, wanted)

func visible_menus(node: Node, found: Array[PopupMenu]) -> void:
	if node is PopupMenu and (node as PopupMenu).visible:
		found.append(node as PopupMenu)
	for child: Node in node.get_children(true):
		if not child is Window or (child as Window).visible:
			visible_menus(child, found)

func menu_items_with(words_wanted: String) -> Array[Dictionary]:
	var menus: Array[PopupMenu] = []
	visible_menus(get_tree().root, menus)
	var found: Array[Dictionary] = []
	for menu: PopupMenu in menus:
		for index: int in menu.item_count:
			if menu.is_item_separator(index):
				continue
			var text: String = menu.get_item_text(index)
			var tip: String = menu.get_item_tooltip(index)
			if words_wanted.is_empty() or ("%s %s" % [text, tip]).containsn(words_wanted):
				found.append({"menu": menu, "index": index, "text": text, "tip": tip, "disabled": menu.is_item_disabled(index)})
	return found

func pick_menu_item(found: Array[Dictionary], wanted: String) -> Dictionary:
	var trimmed: String = wanted.strip_edges()
	if not trimmed.is_empty():
		for item: Dictionary in found:
			if str(item["text"]).strip_edges().nocasecmp_to(trimmed) == 0:
				return item
	return found[0]

func press_menu_item(item: Dictionary) -> Dictionary:
	var menu: PopupMenu = item["menu"]
	var index: int = item["index"]
	var text: String = item["text"]
	if menu.is_item_disabled(index):
		return failed("the menu item '%s' is disabled" % text)
	var id: int = menu.get_item_id(index)
	var should_hide: bool = menu.hide_on_checkable_item_selection if menu.is_item_checkable(index) else menu.hide_on_item_selection
	if should_hide:
		menu.hide()
	menu.index_pressed.emit(index)
	if is_instance_valid(menu):
		menu.id_pressed.emit(id)
	await get_tree().process_frame
	var named: String = text if not text.is_empty() else str(item["tip"])
	return {"pressed": named}

func buttons_with(words_wanted: String) -> Array[Control]:
	var found: Array[Control] = []
	visible_of(get_tree().root, found, func(node: Node) -> bool:
		return node is Button and (words_wanted.is_empty() or ("%s %s" % [(node as Button).text, (node as Button).tooltip_text]).containsn(words_wanted)))
	return found

func pick_button(found: Array[Control], wanted: String) -> Button:
	var trimmed: String = wanted.strip_edges()
	var exact: Array[Button] = []
	if not trimmed.is_empty():
		for control: Control in found:
			var button: Button = control
			if button.text.strip_edges().nocasecmp_to(trimmed) == 0:
				exact.append(button)
	var pool: Array[Button] = exact
	if pool.is_empty():
		for control: Control in found:
			pool.append(control as Button)
	for button: Button in pool:
		if button.get_viewport() != get_tree().root:
			return button
	return pool[0]

func list_buttons(rest: String) -> Dictionary:
	var rows: Array[Dictionary] = []
	for control: Control in buttons_with(rest):
		var button: Button = control
		var at: Vector2 = centre_in_picture(button)
		rows.append({"text": button.text, "tip": button.tooltip_text, "disabled": button.disabled,
			"at": [roundi(at.x), roundi(at.y)]})
	for item: Dictionary in menu_items_with(rest):
		rows.append({"text": item["text"], "tip": item["tip"], "disabled": item["disabled"], "menu": true})
	return {"buttons": rows}

func press_button(rest: String) -> Dictionary:
	var menu_items: Array[Dictionary] = menu_items_with(rest)
	if not menu_items.is_empty():
		return await press_menu_item(pick_menu_item(menu_items, rest))
	var found: Array[Control] = buttons_with(rest)
	if found.is_empty():
		return failed("no visible button says '%s'" % rest)
	var button: Button = pick_button(found, rest)
	if button.disabled:
		return failed("the button '%s' is disabled" % button.text)
	var named: String = button.text if not button.text.is_empty() else button.tooltip_text
	await click_at(centre_in_picture(button), MOUSE_BUTTON_LEFT)
	return {"pressed": named}

func click_words(rest: String, button: MouseButton) -> Dictionary:
	var parts: PackedStringArray = rest.split(" ", false)
	if parts.size() != 2:
		return failed("click X Y")
	await click_at(Vector2(parts[0].to_float(), parts[1].to_float()), button)
	return {}

func centre_in_picture(control: Control) -> Vector2:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size / 2.0)
	var viewport: Viewport = control.get_viewport()
	while viewport != get_tree().root and viewport is Window:
		var window: Window = viewport
		point = window.get_final_transform() * point + Vector2(window.position)
		viewport = window.get_parent().get_viewport()
	return get_tree().root.get_final_transform() * point

func click_at(point: Vector2, button: MouseButton) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_tree().root.push_input(motion)
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = point
		event.global_position = point
		get_tree().root.push_input(event)
		await get_tree().process_frame

func press_keys(rest: String) -> Dictionary:
	var chord: InputBindings.Chord = InputBindings.parse_chord(rest)
	if chord == null:
		return failed("key [Ctrl+][Shift+][Alt+]KEY: '%s' is no key" % rest)
	for turn: InputEventKey in keyboard_turns(chord):
		Input.parse_input_event(turn)
		await get_tree().process_frame
		await get_tree().process_frame
	return {}

static func keyboard_turns(chord: InputBindings.Chord) -> Array[InputEventKey]:
	var wanted: Dictionary[Key, bool] = {KEY_CTRL: chord.ctrl, KEY_SHIFT: chord.shift, KEY_ALT: chord.alt, KEY_META: chord.meta}
	var modifiers: Array[Key] = []
	for code: Key in wanted:
		if wanted[code] and code != chord.keycode:
			modifiers.append(code)
	var turns: Array[InputEventKey] = []
	var down: Array[Key] = []
	for code: Key in modifiers:
		down.append(code)
		turns.append(modifier_turn(code, down))
	for pressed: bool in [true, false]:
		var turn: InputEventKey = chord.event()
		turn.pressed = pressed
		turns.append(turn)
	modifiers.reverse()
	for code: Key in modifiers:
		down.erase(code)
		turns.append(modifier_turn(code, down))
	return turns

static func modifier_turn(code: Key, down: Array[Key]) -> InputEventKey:
	var turn := InputEventKey.new()
	turn.keycode = code
	turn.physical_keycode = code
	turn.pressed = code in down
	turn.ctrl_pressed = KEY_CTRL in down
	turn.shift_pressed = KEY_SHIFT in down
	turn.alt_pressed = KEY_ALT in down
	turn.meta_pressed = KEY_META in down
	return turn

func type_into(rest: String) -> Dictionary:
	if not "|" in rest:
		return failed("type HINT|TEXT: no visible field matches '%s'" % rest)
	var hint: String = rest.get_slice("|", 0)
	var text: String = rest.substr(rest.find("|") + 1)
	var found: Array[Control] = []
	visible_of(get_tree().root, found, func(node: Node) -> bool:
		if node is LineEdit:
			var line: LineEdit = node
			return ("%s %s" % [line.placeholder_text, "" if line.secret else line.text]).containsn(hint)
		if node is TextEdit:
			var edit: TextEdit = node
			return ("%s %s" % [edit.placeholder_text, edit.text]).containsn(hint)
		return false)
	if found.is_empty():
		return failed("type HINT|TEXT: no visible field matches '%s'" % hint)
	var control: Control = found[0]
	for candidate: Control in found:
		if candidate.get_viewport() != get_tree().root:
			control = candidate
			break
	control.grab_focus()
	if control is LineEdit:
		var field: LineEdit = control
		field.text = text
		field.text_changed.emit(text)
		field.text_submitted.emit(text)
	else:
		var edit: TextEdit = control
		edit.text = text
		edit.text_changed.emit()
	return {}

func windows() -> Dictionary:
	var open: Array[String] = []
	for window: Node in root.find_children("*", "Window", true, false):
		if (window as Window).visible:
			open.append("%s '%s'" % [window.name, (window as Window).title])
	for panel: Node in ports.ui.hud.get_children():
		if panel is PanelContainer and (panel as Control).visible:
			open.append(str(panel.name))
	var registry: WindowRegistry = ports.ui.hud.menu.windows
	for id: String in registry.names():
		var title: String = registry.find(id).title
		if registry.is_open(id) and not open.any(func(listed: String) -> bool: return listed.ends_with("'%s'" % title)):
			open.append("%s '%s'" % [id, title])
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
				var outgoing: Array[String] = ports.map.catalogue().known_outgoing(id, direction)
				var to: String = outgoing[0] if not outgoing.is_empty() else ""
				if to.is_empty() or ways.has(to) or not ports.map.catalogue().room_table.has(to):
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
	return ports.map.catalogue().room_table.name_of(id)

func walk_to(rest: String) -> Dictionary:
	if str(ports.body_view.current) == rest:
		return {"room": rest, "steps": 0}
	var found: Array[Dictionary] = ways_from(str(ports.body_view.current), func(id: String) -> bool: return id == rest, 1)
	if found.is_empty():
		return failed("no way to %s within %d steps" % [rest, PATH_DEPTH])
	var steps: int = 0
	var here: int = visit
	for direction: String in found[0]["way"]:
		var before: String = str(ports.body_view.current)
		if left(here):
			return failed("the client left on the way")
		if not ports.commands.sink.send(direction):
			return failed(ports.commands.sink.refusal())
		if not await until(func() -> bool: return str(ports.body_view.current) != before, WALK_STEP_S):
			return failed("the step %s from %s did not arrive" % [direction, before])
		steps += 1
	return {"room": str(ports.body_view.current), "steps": steps}

func failed(why: String) -> Dictionary:
	return {"ok": false, "error": why}
