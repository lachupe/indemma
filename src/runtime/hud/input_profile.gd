class_name InputProfile
extends RefCounted

const KINDS: Array[String] = ["aliases", "bindings", "vars", "buttons", "quicks", "actions"]
const KIND_OF_VERB: Dictionary[String, String] = {"alias": "aliases", "bind": "bindings", "list": "bindings", "var": "vars",
	"button": "buttons", "quick": "quicks", "action": "actions"}
const KIND_TITLES: Dictionary[String, String] = {"aliases": "Aliases", "bindings": "Keys and clicks", "vars": "Variables",
	"buttons": "Buttons", "quicks": "Quick buttons of places", "actions": "Actions, gags, levels and marks"}
const RULE_VERBS: Array[String] = ["action", "gag", "level", "mark", "reaction", "event"]
const LABEL_LETTERS: int = 16
const MAX_BUTTON_SLOT: int = 24
const ROOT: String = "user://"
const ADDED_HEADING: String = "# Added in the editor"
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var name: String = "core"
var character: String = ""
var aliases: Dictionary[String, String] = {}
var bindings: Dictionary[String, String] = {}
var vars: Dictionary[String, String] = {}
var lists: Dictionary[String, String] = {}
var buttons: Dictionary[String, String] = {}
var button_icons: Dictionary[String, String] = {}
var button_slots: Dictionary[String, int] = {}
var quicks: Dictionary[String, QuickLine] = {}
var actions: Dictionary[String, Dictionary] = {}
var includes: Dictionary[String, int] = {}
var lines: Dictionary[String, int] = {}
var spans: Dictionary[String, Vector2i] = {}
var late: Dictionary[String, bool] = {}
var under: String = ""
var path: String = ""
var taken_key: String = ""
var seen: String = ""
var behind: bool = false
var moves: Array[Dictionary] = []

func _init(of_character: String = "") -> void:
	character = of_character
	name = "core" if character.is_empty() else "character:" + character
	if not character.is_empty():
		includes[ConfigTree.CORE] = 0

static func slug(text: String) -> String:
	var out: String = ""
	for c: String in text.to_lower():
		out += c if ProfileStoreScript.is_letter(c.unicode_at(0)) or (c >= "0" and c <= "9") or c == "-" or c == "_" else "_"
	return out

func is_empty() -> bool:
	return aliases.is_empty() and bindings.is_empty() and vars.is_empty() and buttons.is_empty() and quicks.is_empty() \
		and actions.is_empty()

func clear() -> void:
	aliases.clear()
	bindings.clear()
	vars.clear()
	lists.clear()
	buttons.clear()
	button_icons.clear()
	button_slots.clear()
	quicks.clear()
	actions.clear()
	includes.clear()
	lines.clear()
	spans.clear()
	late.clear()

func take(other: InputProfile) -> void:
	aliases = other.aliases
	bindings = other.bindings
	vars = other.vars
	lists = other.lists
	buttons = other.buttons
	button_icons = other.button_icons
	button_slots = other.button_slots
	quicks = other.quicks
	actions = other.actions
	includes = other.includes
	lines = other.lines
	spans = other.spans
	seen = other.seen
	behind = other.behind
	moves = other.moves
	late = other.late

static func parsed(text: String) -> InputProfile:
	var made := InputProfile.new()
	made.read_text(text)
	return made

func copied() -> InputProfile:
	var made := InputProfile.new(character)
	made.name = name
	made.path = path
	made.aliases = aliases.duplicate()
	made.bindings = bindings.duplicate()
	made.vars = vars.duplicate()
	made.lists = lists.duplicate()
	made.buttons = buttons.duplicate()
	made.button_icons = button_icons.duplicate()
	made.button_slots = button_slots.duplicate()
	made.quicks = quicks.duplicate()
	made.actions = actions.duplicate(true)
	made.includes = includes.duplicate()
	made.late = late.duplicate()
	return made

func text_now() -> String:
	return written_over(ConfigText.moved(seen, moves)) if behind else seen

static func is_comment(line: String) -> bool:
	return line.is_empty() or line == "#" or line.begins_with("# ")

static func chunks(text: String) -> Array[Dictionary]:
	var rows: PackedStringArray = text.split("\n")
	var out: Array[Dictionary] = []
	var offsets: PackedInt32Array = row_offsets(rows)
	var scan: Dictionary = CommandEngine.nesting("\n".join(rows))
	var base: int = 0
	var at: int = 0
	while at < rows.size():
		var first: String = rows[at].strip_edges()
		if is_comment(first):
			out.append({"statement": false, "text": rows[at], "line": "", "start": at + 1, "end": at + 1, "open": false})
			at += 1
			continue
		var depth_at: PackedInt32Array = scan["depth"]
		var last: int = at
		while last < rows.size() and depth_at[offsets[last] - base + rows[last].length()] > 0:
			last += 1
		var open: bool = last >= rows.size()
		if open:
			last = at
		var raw: PackedStringArray = []
		var plain: PackedStringArray = []
		for n: int in range(at, last + 1):
			raw.append(rows[n])
			plain.append(rows[n].trim_suffix("\r"))
		out.append({"statement": true, "text": "\n".join(raw), "line": "\n".join(plain).strip_edges(), "start": at + 1,
			"end": last + 1, "open": open})
		at = last + 1
		if open and at < rows.size():
			base = offsets[at]
			scan = CommandEngine.nesting("\n".join(rows.slice(at)))
	return out

static func row_offsets(rows: PackedStringArray) -> PackedInt32Array:
	var offsets := PackedInt32Array()
	var at: int = 0
	for n: int in range(rows.size()):
		offsets.append(at)
		at += rows[n].length() + 1
	return offsets

static func statements(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for chunk: Dictionary in chunks(text):
		if bool(chunk["statement"]):
			out.append(chunk)
	return out

func read_text(text: String, source: String = "") -> PackedStringArray:
	var errors: PackedStringArray = []
	for statement: Dictionary in statements(text):
		var number: int = int(statement["start"])
		var why: String = read_line(str(statement["line"]))
		if bool(statement["open"]):
			errors.append("%s:%d: a { block that is never closed" % [source, number])
		if not why.is_empty():
			errors.append("%s:%d: %s" % [source, number, why])
		elif taken_key.begins_with("include|"):
			if includes[taken_key.trim_prefix("include|")] <= 0:
				includes[taken_key.trim_prefix("include|")] = number
		else:
			lines[taken_key] = number
			spans[taken_key] = Vector2i(number, int(statement["end"]))
	return errors

func read_line(line: String) -> String:
	taken_key = ""
	return include(line) if line.begins_with("#include ") or line == "#include" else define(line)

func include(line: String) -> String:
	var named: String = line.trim_prefix("#include").strip_edges()
	if not ConfigTree.valid(named):
		return "#include wants the name of an include file (small letters, digits, - and _): %s" % line
	if not includes.has(named):
		includes[named] = -1
	taken_key = "include|" + named
	return ""

func define(line: String) -> String:
	taken_key = ""
	var parts: Array[String] = CommandEngine.split_client(line)
	if parts.is_empty():
		return "not a client command: %s" % line
	if parts[0] in RULE_VERBS:
		var action: Dictionary = parse_rule(parts[0], parts[1])
		if action.has("error"):
			return str(action["error"])
		actions[action_key(action)] = action
		taken_key = "action|" + action_key(action)
		return ""
	if parts[0] == "quick":
		return define_quick(parts[1])
	var icon: String = ""
	var slot: int = 0
	if parts[0] == "button":
		var split: Array = split_button_options(parts[1])
		if not str(split[3]).is_empty():
			return str(split[3])
		icon = str(split[0])
		slot = int(split[1])
		parts[1] = str(split[2])
	var assignment: Array[String] = CommandEngine.split_assignment(parts[1])
	match parts[0]:
		"alias":
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0]):
				return "#alias wants name=commands"
			aliases[assignment[0]] = assignment[1]
			taken_key = "alias|" + assignment[0]
		"var":
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0]):
				return "#var wants name=value"
			vars[assignment[0]] = assignment[1]
			taken_key = "var|" + assignment[0]
		"list":
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0].strip_edges()):
				return "#list wants name=option, option ..."
			lists[assignment[0].strip_edges()] = assignment[1].strip_edges()
			taken_key = "list|" + assignment[0].strip_edges()
		"bind":
			if assignment.size() < 2:
				return "#bind wants input=command"
			var key: String = InputBindings.key_of(assignment[0])
			if key.is_empty():
				return "%s is not a key, a mouse button or a click" % assignment[0]
			bindings[key] = assignment[1]
			taken_key = "bind|" + key
		"button":
			if is_section(assignment[0]) and valid_label(assignment[0]):
				buttons[assignment[0]] = ""
				button_icons.erase(assignment[0])
				button_slots.erase(assignment[0])
			elif assignment.size() < 2 or not valid_label(assignment[0]) or assignment[1].strip_edges().is_empty():
				return "#button wants label=command (a label of at most %d letters)" % LABEL_LETTERS
			else:
				buttons[assignment[0]] = assignment[1]
				if not icon.is_empty() and icon != NO_ICON:
					button_icons[assignment[0]] = icon
				if slot > 0:
					button_slots[assignment[0]] = slot
				else:
					button_slots.erase(assignment[0])
			taken_key = "button|" + assignment[0]
		_:
			return "#%s does not belong in a rules file" % parts[0]
	return ""

func define_quick(args: String) -> String:
	var quick: QuickLine = QuickLine.read(args)
	if not quick.error.is_empty():
		return quick.error
	if quick.place.is_empty() or not quick.layer.is_empty():
		return "#quick in a rules file wants -room ID, -mob WORD or -item WORD before LABEL=COMMAND"
	if quick.place == QuickLine.ROOM and quick.word == QuickLine.HERE:
		return "#quick -room in a rules file wants the room's id"
	quicks[quick.key()] = quick
	taken_key = "quick|" + quick.key()
	return ""

func keys() -> PackedStringArray:
	var out: PackedStringArray = []
	for named: String in includes:
		out.append("include|" + named)
	for alias: String in aliases:
		out.append("alias|" + alias)
	for key: String in bindings:
		out.append("bind|" + key)
	for named: String in lists:
		out.append("list|" + named)
	for variable: String in vars:
		out.append("var|" + variable)
	for label: String in buttons:
		out.append("button|" + label)
	for place: String in quicks:
		out.append("quick|" + place)
	for key: String in actions:
		out.append("action|" + key)
	return out

func held(key: String) -> Dictionary:
	match key.get_slice("|", 0):
		"include": return includes
		"alias": return aliases
		"bind": return bindings
		"list": return lists
		"var": return vars
		"button": return buttons
		"quick": return quicks
		"action": return actions
	return {}

func has_line(key: String) -> bool:
	return held(key).has(key.substr(key.find("|") + 1))

func line_of(key: String) -> String:
	var id: String = key.substr(key.find("|") + 1)
	match key.get_slice("|", 0):
		"include":
			return "#include %s" % id
		"alias":
			return "#alias %s=%s" % [id, written_body(aliases[id])]
		"bind":
			return "#bind %s=%s" % [InputBindings.shown_key(id), written_body(bindings[id])]
		"list":
			return "#list %s=%s" % [id, written_body(lists[id])]
		"var":
			return "#var %s=%s" % [id, written_body(vars[id])]
		"button":
			if is_section(id):
				return "#button %s" % id
			var opts: String = ""
			if button_slots.has(id):
				opts += "-slot %d " % button_slots[id]
			if button_icons.has(id):
				opts += "-icon %s " % button_icons[id]
			return "#button %s%s={%s}" % [opts, id, buttons[id]]
		"quick":
			return quicks[id].line()
		"action":
			return action_line(actions[id])
	return ""

static func written_body(body: String) -> String:
	return "{%s}" % body if "\n" in body or body != body.strip_edges() or CommandEngine.unbrace(body) != body else body

const SCRIPT_VERBS: Array[String] = ["#script", "#gd"]

static func calls_script(text: String) -> bool:
	var lowered: String = text.to_lower()
	for verb: String in SCRIPT_VERBS:
		var at: int = lowered.find(verb)
		while at >= 0:
			var after: String = lowered.substr(at + verb.length(), 1)
			if after.is_empty() or not (CommandEngine.valid_name("a" + after)):
				return true
			at = lowered.find(verb, at + 1)
	return false

static func keeps_var(variable: String, value: String) -> bool:
	var trial := InputProfile.new()
	trial.clear()
	return trial.read_text("#var %s=%s\n" % [variable, written_body(value)]).is_empty() and trial.keys().size() == 1 and trial.vars.get(variable) == value

static func without_scripts(text: String) -> String:
	var rows: PackedStringArray = text.split("\n")
	for statement: Dictionary in statements(text):
		if not calls_script(str(statement["line"])):
			continue
		var from: int = int(statement["start"]) - 1
		var last: int = mini(int(statement["end"]), rows.size()) - 1
		rows[from] = "# Left out, a script runs only from what you write yourself: %s" % rows[from].strip_edges()
		for at: int in range(from + 1, last + 1):
			rows[at] = commented(rows[at])
	return "\n".join(rows)

static func commented(row: String) -> String:
	return ("# " + row).strip_edges(false, true)

func refuse_scripts(source: String) -> PackedStringArray:
	var refused: PackedStringArray = []
	for key: String in keys():
		if key.begins_with("include|") or not calls_script(line_of(key)):
			continue
		var id: String = key.substr(key.find("|") + 1)
		refused.append("%s:%d: a script runs only from your own core.txt or character file: %s left out" % [source, lines.get(key, 0), line_of(key).get_slice("=", 0)])
		held(key).erase(id)
		lines.erase(key)
		spans.erase(key)
	return refused

static func rule_verbs() -> PackedStringArray:
	var out: PackedStringArray = ["include"]
	out.append_array(PackedStringArray(KIND_OF_VERB.keys()))
	for verb: String in RULE_VERBS:
		if verb not in out:
			out.append(verb)
	return out

static func kind_of_key(key: String) -> String:
	return str(KIND_OF_VERB.get(key.get_slice("|", 0), ""))

func keys_before(line: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for key: String in lines:
		if lines[key] < line and has_line(key):
			out.append(key)
	return out

func copy_line(from: InputProfile, key: String) -> void:
	var id: String = key.substr(key.find("|") + 1)
	held(key)[id] = from.held(key)[id]
	if key.begins_with("button|"):
		button_icons.erase(id)
		if from.button_icons.has(id):
			button_icons[id] = from.button_icons[id]
		button_slots.erase(id)
		if from.button_slots.has(id):
			button_slots[id] = from.button_slots[id]

func drop_line(key: String) -> void:
	var id: String = key.substr(key.find("|") + 1)
	held(key).erase(id)
	if key.begins_with("button|"):
		button_icons.erase(id)
		button_slots.erase(id)

class Line extends RefCounted:
	var row: Variant = null
	var number: int = -1
	var span := Vector2i(-1, -1)
	var late: bool = false

func line_held(key: String) -> Line:
	var line := Line.new()
	line.row = held(key).get(key.substr(key.find("|") + 1))
	line.number = lines.get(key, -1)
	line.span = spans.get(key, line.span)
	line.late = late.has(key)
	return line

func put_line(key: String, line: Line) -> void:
	drop_line(key)
	lines.erase(key)
	spans.erase(key)
	late.erase(key)
	if line.row != null:
		held(key)[key.substr(key.find("|") + 1)] = line.row
	if line.number >= 0:
		lines[key] = line.number
		spans[key] = line.span
	if line.late:
		late[key] = true

func take_outside(before: InputProfile, now: InputProfile) -> PackedStringArray:
	var asked: PackedStringArray = now.keys()
	for key: String in before.keys():
		if key not in asked:
			asked.append(key)
	var clashes: PackedStringArray = []
	for key: String in asked:
		var was: String = before.line_of(key) if before.has_line(key) else ""
		var stands: String = now.line_of(key) if now.has_line(key) else ""
		var mine: String = line_of(key) if has_line(key) else ""
		if was == stands or mine == stands:
			continue
		if mine != was:
			clashes.append(stands if not stands.is_empty() else was)
		elif stands.is_empty():
			drop_line(key)
		else:
			copy_line(now, key)
	return clashes

func other_keys(than: InputProfile) -> PackedStringArray:
	var out: PackedStringArray = []
	for key: String in keys():
		if not than.has_line(key) or than.line_of(key) != line_of(key):
			out.append(key)
	for key: String in than.keys():
		if not has_line(key):
			out.append(key)
	return out

func take_saved(text: String, state: InputProfile, read: InputProfile, taken: PackedStringArray) -> bool:
	for key: String in taken:
		if state.has_line(key):
			copy_line(state, key)
		else:
			drop_line(key)
	var laid: Dictionary[String, int] = includes.duplicate()
	note_lines(read)
	seen = text
	behind = false
	moves.clear()
	return laid != includes

func move_last(key: String) -> void:
	lines.erase(key)
	spans.erase(key)
	late[key] = true

func only(wanted: PackedStringArray) -> InputProfile:
	var made := InputProfile.new()
	made.name = name
	made.under = under
	made.path = path
	made.seen = seen
	for key: String in wanted:
		if not has_line(key):
			continue
		made.copy_line(self, key)
	return made if not made.keys().is_empty() else null

func written_over(text: String) -> String:
	var kept: String = text.trim_suffix("\n") if text.ends_with("\n") else text
	var found: Array[Dictionary] = []
	if not text.is_empty():
		found = chunks(kept)
	var row_keys: Array[String] = []
	var same: Array[bool] = []
	var last: Dictionary[String, int] = {}
	for n: int in range(found.size()):
		var key: String = ""
		var scratch := InputProfile.new()
		if bool(found[n]["statement"]) and scratch.read_line(str(found[n]["line"])).is_empty():
			key = scratch.taken_key
			last[key] = n
		row_keys.append(key)
		same.append(not key.is_empty() and has_line(key) and scratch.line_of(key) == line_of(key))
	var out: PackedStringArray = []
	var out_keys: Array[String] = []
	for n: int in range(found.size()):
		var key: String = row_keys[n]
		if not key.is_empty() and (not has_line(key) or late.has(key)):
			continue
		var live: bool = not key.is_empty() and last[key] == n
		out.append(line_of(key) if live and not same[n] else str(found[n]["text"]))
		out_keys.append(key if live else "")
	_order_buttons(out, out_keys)
	var fresh: PackedStringArray = []
	var named: PackedStringArray = []
	for key: String in keys():
		if not last.has(key) or late.has(key):
			(named if key.begins_with("include|") else fresh).append(line_of(key))
	var at: int = _include_place(out, out_keys)
	for n: int in range(named.size()):
		out.insert(at + n, named[n])
		out_keys.insert(at + n, "include|")
	if not fresh.is_empty():
		var end: int = _added_end(out)
		if end <= _last_include(out_keys):
			if not out.is_empty() and not out[out.size() - 1].strip_edges().is_empty():
				out.append("")
			out.append(ADDED_HEADING)
			end = out.size()
		for n: int in range(fresh.size()):
			out.insert(end + n, fresh[n])
	return "\n".join(out) + ("\n" if not out.is_empty() else "")

static func _added_end(out: PackedStringArray) -> int:
	var heading: int = out.rfind(ADDED_HEADING)
	if heading < 0:
		return -1
	var end: int = heading + 1
	while end < out.size() and not is_comment(out[end].strip_edges()):
		end += 1
	return end

static func _last_include(out_keys: Array[String]) -> int:
	for n: int in range(out_keys.size() - 1, -1, -1):
		if out_keys[n].begins_with("include|"):
			return n
	return -1

func _order_buttons(out: PackedStringArray, out_keys: Array[String]) -> void:
	var slots: Array[int] = []
	var texts: Dictionary[String, String] = {}
	for n: int in range(out.size()):
		if out_keys[n].begins_with("button|"):
			slots.append(n)
			texts[out_keys[n]] = out[n]
	var wanted: Array[String] = []
	for label: String in buttons:
		if texts.has("button|" + label):
			wanted.append("button|" + label)
	for n: int in range(slots.size()):
		out[slots[n]] = texts[wanted[n]]
		out_keys[slots[n]] = wanted[n]

static func _include_place(out: PackedStringArray, out_keys: Array[String]) -> int:
	var at: int = 0
	var found: bool = false
	for n: int in range(out.size()):
		if out_keys[n].begins_with("include|"):
			at = n + 1
			found = true
	if found:
		return at
	while at < out.size() and out[at].strip_edges() != "" and is_comment(out[at].strip_edges()):
		at += 1
	return at

func note_lines(read: InputProfile) -> void:
	lines = read.lines
	spans = read.spans
	late.clear()
	for named: String in includes:
		includes[named] = int(read.includes.get(named, -1))

static func only_kinds(text: String, kinds: Array[String]) -> String:
	var out: PackedStringArray = []
	for chunk: Dictionary in chunks(text):
		var scratch := InputProfile.new()
		if not bool(chunk["statement"]) or not scratch.read_line(str(chunk["line"])).is_empty():
			out.append(str(chunk["text"]))
		elif scratch.taken_key == "include|" + ConfigTree.CORE:
			continue
		elif scratch.taken_key.begins_with("include|") or kind_of_key(scratch.taken_key) in kinds:
			out.append(str(chunk["text"]))
	return "\n".join(out)

func text_of(kind: String) -> String:
	var out: PackedStringArray = []
	for key: String in keys():
		if kind_of_key(key) == kind:
			out.append(line_of(key))
	if kind not in ["buttons", "actions"]:
		out.sort()
	return "\n".join(out) + ("\n" if not out.is_empty() else "")

func all_text() -> String:
	var out: String = "# Indemma rules: %s\n" % name
	for named: String in includes:
		out += "#include %s\n" % named
	for kind: String in KINDS:
		out += "# %s\n%s" % [KIND_TITLES[kind], text_of(kind)]
	return out

static func rule_of(action: Dictionary) -> String:
	return str(action.get("rule", "gag" if bool(action.get("gag", false)) else "action"))

static func action_key(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	if not label.is_empty():
		return ">" + label
	var rule: String = rule_of(action)
	return ("" if rule == "action" else rule + " ") + str(action.get("pattern", ""))

static func parse_rule(verb: String, args: String) -> Dictionary:
	match verb:
		"action": return parse_action(args)
		"gag": return parse_gag(args)
		"level": return parse_level(args)
		"mark": return parse_mark(args)
		"event": return parse_event(args)
		_: return parse_reaction(args)

static func parse_action(args: String) -> Dictionary:
	var text: String = args.strip_edges()
	var head: Array = label_of(text)
	if head.size() > 2:
		return {"error": str(head[2])}
	text = head[1]
	var equals: int = unescaped_equals(text)
	if equals < 0:
		return {"error": "#action wants [>label] pattern={commands}"}
	var pattern: String = text.substr(0, equals).strip_edges().replace("\\=", "=")
	var why: String = LineFates.pattern_error(pattern)
	if not why.is_empty():
		return {"error": "#action: %s" % why}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": CommandEngine.unbrace(text.substr(equals + 1).strip_edges()),
		"on": label["on"], "gag": false, "rule": "action"}

static func parse_event(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var text: String = head[1]
	var equals: int = text.find("=")
	var commands: String = CommandEngine.unbrace(text.substr(equals + 1).strip_edges()) if equals >= 0 else ""
	if commands.strip_edges().is_empty():
		return {"error": "#event wants [>label] NAME={COMMANDS} (#help events lists the names)"}
	var event: String = text.substr(0, equals).strip_edges()
	if not EventNames.is_known(event):
		return {"error": "#event: %s is no event (#help events lists them)" % event}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": event, "commands": commands, "on": label["on"], "gag": false, "rule": "event"}

static func parse_gag(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var pattern: String = str(head[1]).strip_edges()
	var why: String = LineFates.pattern_error(pattern)
	if not why.is_empty():
		return {"error": "#gag: %s" % why}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": "", "on": label["on"], "gag": true, "rule": "gag"}

static func fate_spec(action: Dictionary) -> Dictionary:
	var rule: String = rule_of(action)
	var pattern: String = str(action.get("pattern", ""))
	var shipped: bool = rule == "reaction" and Reactions.is_system(action)
	var spec: Dictionary = {"id": str(action["key"]), "source": action_line(action), "layer": 0 if shipped else 1,
		"enabled": bool(action.get("on", true))}
	match rule:
		"action":
			spec["kind"] = "action"
			spec["pattern"] = pattern
		"gag":
			spec["kind"] = "level"
			spec["pattern"] = pattern
			spec["level"] = 0
		"level":
			spec["kind"] = "level"
			spec["level"] = int(action["level"])
			if LineFates.is_kind_id(pattern):
				spec["kind_id"] = pattern
			else:
				spec["pattern"] = pattern
		"mark":
			spec["kind"] = "mark"
			spec["pattern"] = pattern
			spec["colour"] = str(action.get("colour", ""))
			spec["bold"] = bool(action.get("bold", false))
			spec["attention"] = int(action.get("attention", 1))
			spec["part_slot"] = int(action.get("part_slot", 0))
			spec["part_text"] = str(action.get("part_text", ""))
		"reaction":
			spec["kind"] = "reaction"
			spec["kind_id"] = pattern
			if bool(action.get("off", false)):
				spec.merge({"level": 0, "zone": Reactions.NONE, "sound": ""})
				return spec
			for field: String in ["level", "zone", "colour", "sound"]:
				if action.has(field):
					spec[field] = action[field]
			spec["bold"] = bool(action.get("bold", false))
			spec["attention"] = int(action.get("attention", 1))
	return spec

static func parse_level(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var text: String = head[1]
	var equals: int = unescaped_equals(text)
	if equals < 0:
		return {"error": "#level wants [>label] PATTERN=LEVEL (0 to 10) or KIND=LEVEL"}
	var pattern: String = text.substr(0, equals).strip_edges().replace("\\=", "=")
	var number: String = text.substr(equals + 1).strip_edges()
	if not number.is_valid_int() or int(number) < 0 or int(number) > 10:
		return {"error": "#level: the level is a whole number from 0 to 10"}
	if not LineFates.is_kind_id(pattern):
		var why: String = LineFates.pattern_error(pattern)
		if not why.is_empty():
			return {"error": "#level: %s" % why}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": "", "on": label["on"], "gag": false, "rule": "level",
		"level": int(number)}

static func parse_mark(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var text: String = head[1]
	var equals: int = unescaped_equals(text)
	if equals < 0:
		return {"error": "#mark wants [>label] PATTERN=COLOUR [bold] [pulse|notice] [{$1}]"}
	var pattern: String = text.substr(0, equals).strip_edges().replace("\\=", "=")
	var why: String = LineFates.pattern_error(pattern)
	if not why.is_empty():
		return {"error": "#mark: %s" % why}
	var tail: String = text.substr(equals + 1).strip_edges()
	var part: String = ""
	var brace: int = tail.find("{")
	if brace >= 0:
		if not tail.ends_with("}"):
			return {"error": "#mark: the marked part is written {$1} or {some words}"}
		part = tail.substr(brace + 1, tail.length() - brace - 2).strip_edges()
		tail = tail.substr(0, brace).strip_edges()
	var colour: String = ""
	var bold: bool = false
	var attention: int = 1
	for word: String in tail.to_lower().split(" ", false):
		if LineFates.PALETTE.has(word) or (word.begins_with("#") and word.is_valid_html_color()):
			if not colour.is_empty():
				return {"error": "#mark: two colours (%s, %s)" % [colour, word]}
			colour = word
		elif word == "bold":
			bold = true
		elif LineFates.ATTENTION.has(word):
			attention = maxi(attention, int(LineFates.ATTENTION[word]))
		else:
			return {"error": "#mark: %s is not a style (%s, #rrggbb, bold, pulse, notice)" % [word, ", ".join(LineFates.PALETTE.keys())]}
	if colour.is_empty() and not bold:
		return {"error": "#mark: no colour and not bold"}
	var slot: int = 0
	var words: String = ""
	if not part.is_empty():
		if part.length() == 2 and part[0] in ["$", "&"] and part[1] >= "1" and part[1] <= "9":
			slot = int(part[1])
			if not slot in LineFates.slots_of(pattern):
				return {"error": "#mark: the pattern has no %s" % part}
		else:
			words = part
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": "", "on": label["on"], "gag": false, "rule": "mark",
		"colour": colour, "bold": bold, "attention": attention, "part_slot": slot, "part_text": words}

static func parse_reaction(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var words: PackedStringArray = str(head[1]).split(" ", false)
	var usage: String = "#reaction wants [>label] ID [level=N] [zone=ZONE] [colour=C] [bold] [pulse|notice] [sound=ID|off], or ID off, or ID on"
	if words.is_empty():
		return {"error": usage}
	var kind: String = words[0]
	if not LineFates.is_kind_id(kind):
		return {"error": "#reaction: %s is no kind id (comm.tell, combat.bash.hit ...)" % kind}
	var label: Dictionary = head[0]
	var out: Dictionary = {"label": label["label"], "pattern": kind, "commands": "", "on": label["on"], "gag": false,
		"rule": "reaction", "off": false}
	if words.size() == 1:
		return {"error": usage}
	for index: int in range(1, words.size()):
		var word: String = words[index]
		var equals: int = word.find("=")
		if equals < 0:
			var plain: String = word.to_lower()
			if plain in ["on", "off"]:
				out["off"] = plain == "off"
			elif plain == "bold":
				out["bold"] = true
			elif LineFates.ATTENTION.has(plain):
				out["attention"] = maxi(int(out.get("attention", 1)), int(LineFates.ATTENTION[plain]))
			else:
				return {"error": "#reaction: %s is not a field (level=, zone=, colour=, sound=, bold, pulse, notice, off, on)" % word}
			continue
		var field: String = word.substr(0, equals).to_lower()
		var value: String = word.substr(equals + 1)
		match field:
			"level":
				if not value.is_valid_int() or int(value) < 0 or int(value) > 10:
					return {"error": "#reaction: the level is a whole number from 0 to 10"}
				out["level"] = int(value)
			"zone":
				if not value in Reactions.ZONES:
					return {"error": "#reaction: the zone is one of " + ", ".join(Reactions.ZONES)}
				out["zone"] = value
			"colour", "color":
				value = value.to_lower()
				if not (LineFates.PALETTE.has(value) or (value.begins_with("#") and value.is_valid_html_color())):
					return {"error": "#reaction: %s is no colour" % value}
				out["colour"] = value
			"sound":
				out["sound"] = "" if value == "off" else value
			_:
				return {"error": "#reaction: %s is not a field (level=, zone=, colour=, sound=)" % field}
	return out

static func label_of(text: String) -> Array:
	if not text.begins_with(">"):
		return [{"label": "", "on": true}, text]
	var space: int = text.find(" ")
	var word: String = text.substr(1) if space < 0 else text.substr(1, space - 1)
	var on: bool = not word.begins_with("-")
	var rest: String = "" if space < 0 else text.substr(space + 1).strip_edges()
	if word == "-":
		return [{"label": "", "on": false}, rest]
	word = word.trim_prefix("+").trim_prefix("-")
	if not CommandEngine.valid_name(word):
		return [{"label": word, "on": on}, rest, "%s is no label (letters, digits, _ . -)" % word]
	return [{"label": word, "on": on}, rest]

static func unescaped_equals(text: String) -> int:
	var at: int = 0
	while at < text.length():
		if text[at] == "\\":
			at += 2
			continue
		if text[at] == "=":
			return at
		at += 1
	return -1

static func action_line(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	var on: bool = bool(action.get("on", true))
	var head: String = "" if label.is_empty() and on else ">%s%s " % ["" if on else "-", label]
	var pattern: String = str(action.get("pattern", ""))
	match rule_of(action):
		"gag":
			return "#gag %s%s" % [head, pattern]
		"level":
			return "#level %s%s=%d" % [head, pattern.replace("=", "\\="), int(action["level"])]
		"mark":
			return "#mark %s%s=%s" % [head, pattern.replace("=", "\\="), mark_words(action)]
		"reaction":
			return "#reaction %s%s %s" % [head, pattern, reaction_words(action)]
		"event":
			return "#event %s%s={%s}" % [head, pattern, action["commands"]]
	return "#action %s%s={%s}" % [head, pattern.replace("=", "\\="), action["commands"]]

static func mark_words(action: Dictionary) -> String:
	var words: PackedStringArray = []
	if not str(action.get("colour", "")).is_empty():
		words.append(str(action["colour"]))
	if bool(action.get("bold", false)):
		words.append("bold")
	var attention: int = int(action.get("attention", 1))
	if attention >= 3:
		words.append("notice")
	elif attention == 2:
		words.append("pulse")
	var out: String = " ".join(words)
	if int(action.get("part_slot", 0)) > 0:
		out += " {$%d}" % int(action["part_slot"])
	elif not str(action.get("part_text", "")).is_empty():
		out += " {%s}" % action["part_text"]
	return out

static func reaction_words(action: Dictionary) -> String:
	var words: PackedStringArray = []
	if bool(action.get("off", false)):
		words.append("off")
	if action.has("level"):
		words.append("level=%d" % int(action["level"]))
	if action.has("zone"):
		words.append("zone=%s" % action["zone"])
	if action.has("colour"):
		words.append("colour=%s" % action["colour"])
	if bool(action.get("bold", false)):
		words.append("bold")
	var attention: int = int(action.get("attention", 1))
	if attention >= 3:
		words.append("notice")
	elif attention == 2:
		words.append("pulse")
	if action.has("sound"):
		words.append("sound=%s" % ("off" if str(action["sound"]).is_empty() else action["sound"]))
	return " ".join(words) if not words.is_empty() else "on"

static func valid_label(text: String) -> bool:
	var label: String = text.strip_edges()
	return not label.is_empty() and label.length() <= LABEL_LETTERS and label == text \
		and not ("=" in label or "{" in label or "}" in label or ";" in label)

const NO_ICON: String = "none"

static func split_button_options(text: String) -> Array:
	var icon: String = ""
	var slot: int = 0
	var rest: String = text.strip_edges()
	while true:
		if rest.begins_with("-icon "):
			rest = rest.trim_prefix("-icon ").strip_edges()
			var space: int = rest.find(" ")
			if space < 0:
				return [rest, slot, "", ""]
			icon = rest.substr(0, space)
			rest = rest.substr(space + 1).strip_edges()
		elif rest.begins_with("-slot "):
			rest = rest.trim_prefix("-slot ").strip_edges()
			var space: int = rest.find(" ")
			var word: String = rest if space < 0 else rest.substr(0, space)
			if not word.is_valid_int() or word.to_int() < 1 or word.to_int() > MAX_BUTTON_SLOT:
				return [icon, 0, rest, "#button -slot wants a slot number (1 to %d)" % MAX_BUTTON_SLOT]
			slot = word.to_int()
			rest = "" if space < 0 else rest.substr(space + 1).strip_edges()
		else:
			break
	return [icon, slot, rest, ""]

static func is_section(label: String) -> bool:
	return label.begins_with("|")

func move_button(label: String, by: int) -> bool:
	var order: Array = buttons.keys()
	var at: int = order.find(label)
	var to: int = at + by
	if at < 0 or to < 0 or to >= order.size():
		return false
	order[at] = order[to]
	order[to] = label
	var moved: Dictionary[String, String] = {}
	for each: Variant in order:
		moved[str(each)] = buttons[str(each)]
	buttons = moved
	return true
