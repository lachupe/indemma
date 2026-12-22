class_name Inspector
extends Node

signal flowed(entry: Dictionary)

const DEPTH_MOST: int = 4
const ENTRIES_MOST: int = 200
const BRIEF_MOST: int = 160
const PAYLOAD_MOST: int = 4000
const FOUND_MOST: int = 60
const NODES_A_FRAME: int = 2000
const SECRET_LEAST: int = 4
const QUOTED_DEEP: int = 4
const FOLDER: String = "user://inspector"
const NAME: String = "^[a-z0-9_-]{1,40}$"
const PASS_PHRASE: String = "<pass phrase>"
const ACCOUNT: String = "<account>"

var app: MapExplorer
var record := InspectorRecord.new()
var followed: PackedStringArray = []
var by_hand: bool = false
var recording: bool = false
var words: Dictionary[String, Callable] = {
	"about": func(_args: String) -> Dictionary: return about(),
	"state": func(_args: String) -> Dictionary: return {"state": plain(state(), DEPTH_MOST)},
	"look": look,
	"find": find_named,
	"errors": func(_args: String) -> Dictionary: return {"errors": Array(app.error_ring.entries()), "older_dropped": app.error_ring.dropped()},
	"frames": func(_args: String) -> Dictionary: return frames(),
	"dialogs": func(args: String) -> Dictionary: return {"dialogs": open_windows(args)},
	"story": func(args: String) -> Dictionary: return {"story": record.since(args.to_float() if args.is_valid_float() else 60.0), "recording": recording},
	"moment": keep_moment,
	"save": save,
}
var _wanted_by: Dictionary[StringName, bool] = {}
var _told_to: Dictionary[String, int] = {}
var _before: Dictionary = {}
var _open: Dictionary = {}
var _private: Dictionary[String, String] = {}
var _slow_frame: int = -1

func _init(game: MapExplorer) -> void:
	app = game
	name = "Inspector"
	set_process(false)

func _ready() -> void:
	app.session_controller.sink.on_private = func(text: String, secret: bool) -> void: _private[text] = PASS_PHRASE if secret else ACCOUNT

func ask(word: String, args: String = "") -> Dictionary:
	if not words.has(word):
		return failed("nothing called '%s'; there is: %s" % [word, ", ".join(words.keys())])
	var told: Dictionary = await words[word].call(args)
	return masked(told)

func unheard(act: Callable) -> void:
	if recording:
		settle()
	act.call()
	if recording:
		shown()

func start_recording(wanted: bool, by: StringName) -> void:
	if wanted:
		_wanted_by[by] = true
	else:
		_wanted_by.erase(by)
	var on: bool = not _wanted_by.is_empty()
	if recording == on:
		return
	recording = on
	_open = {}
	set_process(on)
	for pair: Array in [[app.link.package_judged, judged], [app.link.package_read, read_through], [app.link.package_sent, sent]]:
		var told: Signal = pair[0]
		var heard: Callable = pair[1]
		if on:
			told.connect(heard)
		else:
			told.disconnect(heard)
	_before = state().duplicate(true)
	shown()

func _process(_delta: float) -> void:
	settle()
	note_slow_frame()

func judged(package: String, body: String, why_dropped: String) -> void:
	settle()
	_open = {"package": package, "payload": body.left(PAYLOAD_MOST), "kept": why_dropped.is_empty()}
	if body.length() > PAYLOAD_MOST:
		_open["cut_from"] = body.length()
	if not why_dropped.is_empty():
		_open["why"] = why_dropped
	if by_hand:
		_open["by_hand"] = true

func read_through(_package: String) -> void:
	settle()

func sent(package: String, payload: Variant) -> void:
	settle()
	tell("client", {"package": package, "payload": JSON.stringify(payload).left(PAYLOAD_MOST)})

func settle() -> void:
	var now: Dictionary = state()
	var changed: Dictionary = {}
	if now != _before:
		InspectorRecord.compare("", _before, now, changed)
		_before = now.duplicate(true)
	var fresh: Dictionary = shown()
	if _open.is_empty() and changed.is_empty() and fresh.is_empty():
		return
	var told: Dictionary = _open
	_open = {}
	if not changed.is_empty():
		told["changed"] = changed
	if not fresh.is_empty():
		told["shown"] = fresh
	tell("core" if told.has("package") else "engine", told)

func note_slow_frame() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null or budget.last_frame.is_empty():
		return
	var frame: int = Engine.get_process_frames()
	var usec: int = budget.last_frame.get("frame_usec", 0)
	if usec > budget.long_frame_usec() and frame != _slow_frame:
		_slow_frame = frame
		tell("frame", {"ms": snappedf(usec / 1000.0, 0.1), "frame": plain(budget.last_frame, 3)})

func tell(who: String, what: Dictionary) -> void:
	flowed.emit(record.add(who, masked(what)))

func masked(told: Dictionary) -> Dictionary:
	var hidden: Dictionary[String, String] = _private.duplicate()
	if app.login_dialog != null:
		hidden[app.login_dialog.password_field.text] = PASS_PHRASE
	var text: String = JSON.stringify(told)
	var found: bool = false
	for secret: String in hidden:
		if secret.length() < SECRET_LEAST:
			continue
		var written: String = secret
		for depth: int in QUOTED_DEEP:
			var quoted: String = JSON.stringify(written)
			quoted = quoted.substr(1, quoted.length() - 2)
			if depth > 0 and quoted == written:
				break
			written = quoted
			if text.containsn(written):
				text = replaced(text, written, hidden[secret])
				found = true
	if not found:
		return told
	var clean: Variant = JSON.parse_string(text)
	return clean if clean is Dictionary else failed("the answer held a secret and could not be cleaned")

static func replaced(text: String, secret: String, instead: String) -> String:
	if instead == PASS_PHRASE:
		return text.replacen(secret, instead)
	var escaped: String = secret
	for special: String in "\\.^$|?*+()[]{}":
		escaped = escaped.replace(special, "\\" + special)
	return RegEx.create_from_string("(?i)(?:(?<!\\w)|(?<=\\\\[nrt]))%s(?!\\w)" % escaped).sub(text, instead, true)

func about() -> Dictionary:
	return {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"godot": str(Engine.get_version_info()["string"]),
		"build": "release" if OS.has_feature("template") else "source",
		"system": OS.get_name(),
		"renderer": str(RenderingServer.get_current_rendering_method()),
		"gpu": RenderingServer.get_video_adapter_name(),
		"window": str(app.get_window().size),
		"up_s": Time.get_ticks_msec() / 1000,
		"developer": app.hud.menu.registry.developer,
		"recording": recording,
		"link": {"state": app.link.state, "to": app.link.target(), "last_error": app.link.last_error},
	}

func frames() -> Dictionary:
	var budget: FrameBudget = FrameBudget.shared()
	var told: Dictionary = {"now": engine(), "memory": plain(ProcessMemory.read(), 2)}
	if budget != null:
		told["last_frame"] = plain(budget.last_frame, 3)
		told["long_from_ms"] = budget.long_frame_usec() / 1000.0
	told["slow"] = record.entries.filter(func(entry: Dictionary) -> bool: return entry["from"] == "frame").slice(-20)
	return told

func find_named(wanted: String) -> Dictionary:
	if wanted.is_empty():
		return failed("find WORD: part of a node's name or kind")
	var found: Array[String] = []
	var waiting: Array[Node] = [app]
	var seen: int = 0
	while not waiting.is_empty() and found.size() < FOUND_MOST:
		var node: Node = waiting.pop_back()
		if not is_instance_valid(node):
			continue
		seen += 1
		if str(node.name).containsn(wanted) or kind_of(node).containsn(wanted):
			found.append("%s (%s)" % [app.get_path_to(node), kind_of(node)])
		waiting.append_array(node.get_children())
		if seen % NODES_A_FRAME == 0:
			await app.get_tree().process_frame
	return {"found": found, "nodes_seen": seen, "all_seen": waiting.is_empty()}

func keep_moment(label: String) -> Dictionary:
	if RegEx.create_from_string(NAME).search(label) == null:
		return failed("moment NAME: small letters, digits, - and _")
	return {"moment": label, "entries": record.keep(label), "recording": recording}

func save(label: String) -> Dictionary:
	if RegEx.create_from_string(NAME).search(label) == null:
		return failed("save NAME: small letters, digits, - and _")
	var folder: String = FOLDER.path_join(label)
	if DirAccess.dir_exists_absolute(folder):
		return failed("%s is taken" % label)
	DirAccess.make_dir_recursive_absolute(folder)
	var kept: Array = record.moments.get(label, record.entries)
	var lines: PackedStringArray = []
	for entry: Dictionary in kept:
		lines.append(JSON.stringify(entry))
	var parts: Dictionary[String, String] = {"wire.jsonl": "\n".join(lines) + "\n"}
	for word: String in ["about", "state", "errors", "frames", "dialogs"]:
		parts[word + ".json"] = JSON.stringify(await ask(word), "\t")
	for file: String in parts:
		var out: FileAccess = FileAccess.open(folder.path_join(file), FileAccess.WRITE)
		if out == null:
			return failed("%s cannot be written (error %d)" % [file, FileAccess.get_open_error()])
		out.store_string(parts[file])
	return {"saved": ProjectSettings.globalize_path(folder), "entries": kept.size()}

func state() -> Dictionary:
	var readers: SessionReaders = app.readers
	var room: String = str(app.body_view.current)
	var known: Dictionary = app.catalogue.rooms.get(room, {}) if app.catalogue != null else {}
	var told: Dictionary = {
		"link": {"state": app.link.state, "role": app.link.role, "dropped": app.link.decoder.dropped()},
		"session": {"login_prompt": app.login_dialog.kind if app.login_dialog != null else "",
			"playing": app.session_controller.lifecycle.phase == SessionLifecycle.Phase.IN_GAME},
		"character": readers.vitals.character,
		"vitals": readers.vitals.vitals,
		"status": readers.vitals.status,
		"room": {"id": room, "name": str(known.get("name", ""))},
		"people": readers.room_chars.occupants,
		"things": readers.room_contents.objects,
		"inventory": readers.char_items.inventory,
		"equipment": readers.char_items.equipment,
		"modes": readers.char_modes.values,
		"group": readers.group.members,
		"weather": {"sky": readers.weather.sky, "fog": readers.weather.fog, "light": readers.weather.light,
			"darkness": readers.weather.darkness, "ground": readers.weather.ground},
		"clock": {"hour": int(readers.world_clock.hour), "season": readers.world_clock.season, "month": readers.world_clock.month_name,
			"source": readers.world_clock.source},
	}
	if not followed.is_empty():
		var values: Dictionary = {}
		for path: String in followed:
			var found: Dictionary = reach(path)
			values[path] = str(found["error"]) if found.has("error") else plain(found["value"], 2)
		told["followed"] = values
	return told

func reach(path: String) -> Dictionary:
	var at: Variant = app
	var holder: Variant = null
	var last: String = ""
	for part: String in path.trim_prefix("app.").split(".", false):
		if part == "app" and holder == null:
			continue
		var found: Array = inside(at, part)
		if found.is_empty():
			return {"error": "%s holds no '%s'" % [last if not last.is_empty() else "app", part]}
		holder = at
		last = part
		at = found[0]
	return {"value": at, "holder": holder, "last": last}

func shown() -> Dictionary:
	var fresh: Dictionary = {}
	for tab: String in app.console.tabs():
		var lines: ConsoleLines = app.console.store_of(tab)
		var end: int = lines.dropped + lines.size()
		var from: int = maxi(_told_to.get(tab, 0), lines.dropped)
		_told_to[tab] = end
		if end <= from:
			continue
		var words: Array[String] = []
		for at: int in range(from - lines.dropped, lines.size()):
			var line: String = app.console.strip_bbcode(lines.line_at(at)).strip_edges()
			if not line.is_empty():
				words.append(line)
		if not words.is_empty():
			fresh[tab] = words
	return fresh

func open_windows(wanted: String) -> Dictionary:
	var found: Dictionary = {}
	for node: Node in app.find_children("*", "Window", true, false) + app.hud.find_children("*", "PanelContainer", true, false):
		var visible_now: bool = (node as Window).visible if node is Window else (node as Control).is_visible_in_tree()
		var title: String = (node as Window).title if node is Window else ""
		if not visible_now or not (wanted.is_empty() or ("%s %s %s" % [node.name, title, kind_of(node)]).containsn(wanted)):
			continue
		var words: Array[String] = []
		words_in(node, words)
		if not words.is_empty():
			found[title if not title.is_empty() else "%s (%s)" % [node.name, kind_of(node)]] = words
	return found

static func words_in(node: Node, words: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	var said: String = ""
	if node is LineEdit and (node as LineEdit).secret:
		said = PASS_PHRASE
	elif node is RichTextLabel:
		said = (node as RichTextLabel).get_parsed_text()
	elif node is Label or node is Button or node is LineEdit:
		said = str(node.get("text"))
	if not said.strip_edges().is_empty():
		words.append(said.strip_edges())
	for child: Node in node.get_children():
		words_in(child, words)

static func inside(at: Variant, part: String) -> Array:
	if at is Dictionary:
		for key: Variant in at:
			if str(key) == part:
				return [at[key]]
	elif at is Array or typeof(at) >= TYPE_PACKED_BYTE_ARRAY:
		if part.is_valid_int() and int(part) >= 0 and int(part) < len(at):
			return [at[int(part)]]
	elif is_instance_valid(at):
		var object: Object = at
		if part in object:
			return [object.get(part)]
		if object is Node and (object as Node).has_node(NodePath(part)):
			return [(object as Node).get_node(NodePath(part))]
	return []

func look(path: String) -> Dictionary:
	var found: Dictionary = reach(path)
	if found.has("error"):
		return failed(str(found["error"]))
	if not is_object(found["value"]):
		return {"value": plain(found["value"], DEPTH_MOST)}
	var object: Object = found["value"]
	var values: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values[str(property["name"])] = brief(object.get(str(property["name"])))
	var told: Dictionary = {"object": kind_of(object), "values": values}
	var script: Script = object.get_script()
	if script != null:
		var methods: Dictionary = {}
		for method: Dictionary in script.get_script_method_list():
			if not str(method["name"]).begins_with("_") and not str(method["name"]).begins_with("@"):
				var arguments: Array = method["args"]
				methods[str(method["name"])] = arguments.size()
		told["methods"] = methods
	if object is Node:
		told["node"] = str((object as Node).get_path()) if (object as Node).is_inside_tree() else "not in the tree"
		told["children"] = (object as Node).get_children().slice(0, ENTRIES_MOST).map(func(child: Node) -> String: return str(child.name))
	return told

func change(path: String, said: String) -> Dictionary:
	var found: Dictionary = reach(path)
	if found.has("error"):
		return failed(str(found["error"]))
	var value: Variant = read_value(said)
	if value is String and str(value).begins_with("!"):
		return failed(str(value).substr(1))
	var before: Variant = found["value"]
	if before != null and typeof(before) != typeof(value):
		if not type_can_become(typeof(value), typeof(before)):
			return failed("%s is %s; %s is given" % [path, type_string(typeof(before)), type_string(typeof(value))])
		value = type_convert(value, typeof(before))
	var holder: Variant = found["holder"]
	if holder is Dictionary:
		for key: Variant in holder:
			if str(key) == str(found["last"]):
				holder[key] = value
				break
	elif holder is Array:
		holder[int(str(found["last"]))] = value
	else:
		var object: Object = holder if is_object(holder) else null
		if object == null or not str(found["last"]) in object:
			return failed("%s cannot be set" % path)
		object.set(str(found["last"]), value)
	return {"was": plain(before, 2), "is": plain(reach(path).get("value"), 2)}

func run_method(path: String, said: String) -> Dictionary:
	var cut: int = path.rfind(".")
	var found: Dictionary = reach(path.left(maxi(cut, 0)))
	var method: String = path.substr(cut + 1)
	if found.has("error"):
		return failed(str(found["error"]))
	var object: Object = found["value"] if is_object(found["value"]) else null
	if object == null or not object.has_method(method):
		return failed("%s has no method %s" % [path.left(maxi(cut, 0)), method])
	var read: Variant = [] if said.is_empty() else read_value(said)
	if not read is Array:
		return failed("give the arguments as a list: call %s [1, \"two\"]" % path)
	var given: Array = read
	var wanted: int = object.get_method_argument_count(method)
	if given.size() > wanted:
		return failed("%s takes at most %d arguments" % [method, wanted])
	var answer: Variant = await object.callv(method, given)
	return {"answer": plain(answer, DEPTH_MOST)}

static func read_value(words: String) -> Variant:
	if words.contains("Object(") or words.contains("Resource("):
		return "!objects cannot be given, only values"
	var reader := JSON.new()
	if reader.parse(words) == OK:
		return reader.data
	var value: Variant = str_to_var(words)
	return words if value == null else value

static func type_can_become(from: int, to: int) -> bool:
	return [from, to].all(func(one: int) -> bool: return one in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]) \
		or [from, to].all(func(one: int) -> bool: return one in [TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH]) \
		or (from == TYPE_ARRAY and to >= TYPE_PACKED_BYTE_ARRAY)

func engine() -> Dictionary:
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"frame_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"memory_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"video_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		"packages_waiting": (app.link.transport as CoreTransport).waiting() if app.link.transport is CoreTransport else 0,
		"readers_of_the_link": PackageRouter.of(app.link).handler_count(),
	}

static func failed(why: String) -> Dictionary:
	return {"ok": false, "error": why}

static func is_number(value: Variant) -> bool:
	return value is float or value is int

static func is_object(value: Variant) -> bool:
	return typeof(value) == TYPE_OBJECT and is_instance_valid(value)

static func kind_of(object: Object) -> String:
	var script: Script = object.get_script()
	if script == null:
		return object.get_class()
	return str(script.get_global_name()) if not str(script.get_global_name()).is_empty() else script.resource_path.get_file()

static func brief(value: Variant) -> Variant:
	if value is Dictionary or value is Array or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		var words: String = JSON.stringify(plain(value, 2)) if len(value) <= 8 else ""
		return words if not words.is_empty() and words.length() <= BRIEF_MOST else "%s of %d" % [type_string(typeof(value)), len(value)]
	return plain(value, 0)

static func plain(value: Variant, depth: int) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_OBJECT:
			if not is_instance_valid(value):
				return "<freed>"
			var object: Object = value
			return "<%s>" % kind_of(object)
		TYPE_DICTIONARY:
			if depth <= 0:
				return "Dictionary of %d" % len(value)
			var told: Dictionary = {}
			for key: Variant in value:
				if told.size() >= ENTRIES_MOST:
					told["(more)"] = len(value) - ENTRIES_MOST
					break
				told[str(key)] = plain(value[key], depth - 1)
			return told
	if value is Array or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		if depth <= 0:
			return "%s of %d" % [type_string(typeof(value)), len(value)]
		var rows: Array = []
		for at: int in mini(len(value), ENTRIES_MOST):
			rows.append(plain(value[at], depth - 1))
		if len(value) > ENTRIES_MOST:
			rows.append("(%d more)" % (len(value) - ENTRIES_MOST))
		return rows
	return str(value)
