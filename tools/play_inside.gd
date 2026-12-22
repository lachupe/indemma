extends RefCounted

const DEPTH_MOST: int = 4
const ENTRIES_MOST: int = 200
const BRIEF_MOST: int = 160

var app: MapExplorer
var followed: PackedStringArray = []
var _told_to: Dictionary[String, int] = {}

func _init(game: MapExplorer) -> void:
	app = game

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
	for tab: String in app.console.tab_names():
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
	if node is RichTextLabel:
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
		return failed(found["error"])
	if not is_object(found["value"]):
		return {"value": plain(found["value"], DEPTH_MOST)}
	var object: Object = found["value"]
	var values: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values[str(property["name"])] = brief(object.get(str(property["name"])))
	var told: Dictionary = {"object": kind_of(object), "values": values}
	var script: Script = object.get_script()
	if script != null:
		var methods: Dictionary = {}
		for method: Dictionary in script.get_script_method_list():
			if not str(method["name"]).begins_with("_") and not str(method["name"]).begins_with("@"):
				methods[str(method["name"])] = (method["args"] as Array).size()
		told["methods"] = methods
	if object is Node:
		told["node"] = str((object as Node).get_path()) if (object as Node).is_inside_tree() else "not in the tree"
		told["children"] = (object as Node).get_children().slice(0, ENTRIES_MOST).map(func(child: Node) -> String: return str(child.name))
	return told

func change(path: String, words: String) -> Dictionary:
	var found: Dictionary = reach(path)
	if found.has("error"):
		return failed(found["error"])
	var value: Variant = read_value(words)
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
	elif is_object(holder) and str(found["last"]) in (holder as Object):
		(holder as Object).set(str(found["last"]), value)
	else:
		return failed("%s cannot be set" % path)
	return {"was": plain(before, 2), "is": plain(reach(path).get("value"), 2)}

func run_method(path: String, words: String) -> Dictionary:
	var cut: int = path.rfind(".")
	var found: Dictionary = reach(path.left(maxi(cut, 0)))
	var name: String = path.substr(cut + 1)
	if found.has("error"):
		return failed(found["error"])
	if not is_object(found["value"]) or not (found["value"] as Object).has_method(name):
		return failed("%s has no method %s" % [path.left(maxi(cut, 0)), name])
	var given: Variant = [] if words.is_empty() else read_value(words)
	if not given is Array:
		return failed("give the arguments as a list: call %s [1, \"two\"]" % path)
	var object: Object = found["value"]
	var wanted: int = object.get_method_argument_count(name)
	if (given as Array).size() > wanted:
		return failed("%s takes at most %d arguments" % [name, wanted])
	var answer: Variant = await object.callv(name, given)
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
			return "<%s>" % kind_of(value) if is_instance_valid(value) else "<freed>"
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
