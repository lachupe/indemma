class_name LineRuleList
extends Node

# A list of Line rules in one client-wide file of Godot's user folder, read here, matched by an engine and kept up to
# date (FEAT.34 built it as the Gag list; since FEAT.368 the Gags are the player's `#gag` actions, ActionPattern, and
# this is what the Highlight list stands on: HighlightList names the file and what a rule does).
#
# The file: one rule per line (GagRule has the syntax), `# comments`, `[group]` headers; the rules before the first
# header are in no group (""). Blank lines are nothing. A line that does not compile is kept in the file and skipped,
# and said once a load (`problems`).
#
# The engine: NativeGagIndex (native/gags/, the C++ GDExtension) where it loads, GagIndex (GDScript) otherwise -- the
# web export, another OS, INDEMMA_NATIVE_GAGS=0. Rules with a colour condition are not given to it: they are few, and
# need the line's colours, so they are tried here, in the same id order (match_text()).
#
# Kept in the state file beside the list, not in it (the file is the user's to edit): the groups switched off and
# each rule's hit count, by the rule's text. Written a few seconds after a change, and when the list leaves the tree.
#
# Reload: the file is looked at once a second (its modified time and size) and read again when either changed; and
# reload() (the Log & Transcript settings' Reload rules, `#reload`).

## The rules or the groups changed (a load, a group switched, a rule added or removed).
signal changed
const NATIVE_LIBRARY: String = "res://native/gag_index.gdextension"
## Another .gdextension to load instead of NATIVE_LIBRARY (the test hook BandBodies has too: NativeLoader).
const LIBRARY_ENV: String = "INDEMMA_NATIVE_GAG_LIBRARY"
const NATIVE_ENV: String = "INDEMMA_NATIVE_GAGS"
const POLL_S: float = 1.0
const SAVE_DELAY_S: float = 5.0
## The folder the file is in; a test sets another before ready.
var folder: String = ScriptRun.players("user://")
## The file's and the state's names: the list's own (HighlightList's highlights.txt).
var file_name: String = ""
var state_name: String = ""
## GDScript's engine even where the C++ one loads (use_gdscript()).
var force_gdscript: bool = false
## Whether the file is watched for changes (a test may switch it off and call poll() itself).
var watching: bool = true
## "native" or "gdscript": the engine in use.
var engine_kind: String = ""
## Why the native engine is not used, "" where it is.
var native_missing: String = ""
## Problems of the last load, one line each ("line 7: an empty rule").
var problems: PackedStringArray = []
## How many lines were looked at and matched, for the checks.
var looked: int = 0
var matched_count: int = 0

## The rules, in file order: {id, text (as written, condition included), group, line (1-based), regex, colour (GagRule),
## error}.
var _rules: Array[Dictionary] = []
## The group names in file order ("" first where rules stand before the first header).
var _groups: PackedStringArray = []
var _off: Dictionary[String, bool] = {}
var _hits: Dictionary[String, int] = {}
var _engine: Object
## ids of the colour-conditioned rules in the engine's place, in order.
var _colour_ids: PackedInt64Array = []
var _by_id: Dictionary[int, Dictionary] = {}
var _stamp: String = ""
## LineStart.PROMPT, compiled once.
var _prompt: RegEx = RegEx.create_from_string(LineStart.PROMPT)
var _poll_left: float = POLL_S
## The debounced save of the hit counts and the groups switched off (ARCH.10: the one SavedStore discipline).
var saver: SavedStore = SavedStore.new(self, save_at_exit, int(SAVE_DELAY_S * 1000.0))

func _init() -> void:
	name = "LineRuleList"

func _ready() -> void:
	load_state()
	reload()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"gags.line_rule_list")
	process_frame_work(delta)
	FrameBudget.end(&"gags.line_rule_list")

func process_frame_work(delta: float) -> void:
	if watching:
		_poll_left -= delta
		if _poll_left <= 0.0:
			_poll_left = POLL_S
			poll()
	if saver.due(false):
		save_state()

func _exit_tree() -> void:
	save_at_exit()

func _notification(what: int) -> void:
	saver.notify(what)

## What is left to write, written (the close request, the free, QuitExit). Whether it wrote.
func save_at_exit() -> bool:
	if not saver.waiting():
		return false
	save_state()
	return true

func path() -> String:
	return folder.path_join(file_name)

func state_path() -> String:
	return folder.path_join(state_name)

## The rules, in file order (the entries are shared; do not change them).
func rules() -> Array[Dictionary]:
	return _rules

func groups() -> PackedStringArray:
	return _groups

func group_on(group: String) -> bool:
	return not _off.has(group)

func hits(rule: Dictionary) -> int:
	return int(_hits.get(str(rule.get("text", "")), 0))

## The rules of `group` (file order).
func rules_of(group: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for rule: Dictionary in _rules:
		if str(rule["group"]) == group:
			found.append(rule)
	return found

# -- The engine -------------------------------------------------------------------------------------------------------

## A new engine: the C++ one where it loads, else GDScript's. `kind` "gdscript" forces the twin (a test).
func make_engine(kind: String = "") -> Object:
	native_missing = ""
	var want_native: bool = kind != "gdscript" and not OS.get_environment(NATIVE_ENV).to_lower() in ["0", "off", "false"]
	if want_native:
		native_missing = load_native()
		if native_missing.is_empty():
			engine_kind = "native"
			return ClassDB.instantiate(&"NativeGagIndex")
	elif kind == "gdscript":
		native_missing = "asked for GDScript's"
	else:
		native_missing = "%s says off" % NATIVE_ENV
	engine_kind = "gdscript"
	return GagIndex.new()

## Loads the library where it is not loaded yet; "" where NativeGagIndex is there, or why it is not.
static func load_native() -> String:
	return NativeLoader.load_library(NATIVE_LIBRARY, &"NativeGagIndex", LIBRARY_ENV)

# -- Loading ----------------------------------------------------------------------------------------------------------

## Reads the file again (writing the commented header first where there is none) and builds the engine anew.
func reload() -> void:
	if not FileAccess.file_exists(path()):
		DirAccess.make_dir_recursive_absolute(folder)
		write_file(new_file_text())
	var text: String = FileAccess.get_file_as_string(path())
	_stamp = stamp()
	parse(text)
	rebuild()

## What a new file says: the list's own (the Highlight list's starter rules).
func new_file_text() -> String:
	return ""

## A rule line compiled: {regex, colour, error} and whatever else the list keeps of a rule (a Highlight's style).
func compile_line(body: String) -> Dictionary:
	var compiled: GagRule = GagRule.compile(body)
	return {"regex": compiled.regex, "colour": compiled.colour, "error": compiled.error}

## The file's modified time and size, to tell a change.
func stamp() -> String:
	if not FileAccess.file_exists(path()):
		return ""
	var file := FileAccess.open(path(), FileAccess.READ)
	var size: int = file.get_length() if file != null else -1
	return "%d:%d" % [FileAccess.get_modified_time(path()), size]

## Reads the file again where it changed on disk since it was last read or written; true where it did.
func poll() -> bool:
	if stamp() == _stamp:
		return false
	reload()
	return true

func parse(text: String) -> void:
	_rules.clear()
	_groups = PackedStringArray()
	problems = PackedStringArray()
	var group: String = ""
	var number: int = 0
	for line: String in text.split("\n"):
		number += 1
		var body: String = line.strip_edges()
		if body.is_empty() or body.begins_with("#"):
			continue
		if body.begins_with("[") and body.ends_with("]"):
			group = body.substr(1, body.length() - 2).strip_edges()
			if not group in _groups:
				_groups.append(group)
			continue
		if not group in _groups:
			_groups.append(group)
		var rule: Dictionary = {"id": _rules.size(), "text": body, "group": group, "line": number}
		rule.merge(compile_line(body))
		if not str(rule["error"]).is_empty():
			problems.append("line %d: %s" % [number, rule["error"]])
		_rules.append(rule)

## The engine anew from the rules of the groups that are on.
func rebuild() -> void:
	_engine = make_engine("gdscript" if force_gdscript else "")
	_colour_ids = PackedInt64Array()
	_by_id.clear()
	for rule: Dictionary in _rules:
		_by_id[int(rule["id"])] = rule
		if not str(rule["error"]).is_empty() or not group_on(str(rule["group"])):
			continue
		if (rule["colour"] as Array).is_empty():
			if not bool(_engine.call(&"add_rule", int(rule["id"]), str(rule["regex"]))):
				rule["error"] = "the engine refused the regex"
		else:
			_colour_ids.append(int(rule["id"]))
	changed.emit()

## Uses GDScript's engine from now on (a test comparing the two; INDEMMA_NATIVE_GAGS=0 does it for a run).
func use_gdscript() -> void:
	force_gdscript = true
	rebuild()

# -- Matching ---------------------------------------------------------------------------------------------------------

## The first rule matching a line, or {}: `plain` its text, `ansi` the same with MUME's colours (for colour conditions; ""
## where there are none). Counts nothing.
func match_text(plain: String, ansi: String = "") -> Dictionary:
	looked += 1
	if _engine == null:
		return {}
	var line: String = LineStart.clean(plain, _prompt)
	if line.is_empty():
		return {}
	Prof.begin("native.gag_match")   # a Tracy zone when profiling (src/shared/core/prof.gd)
	var best: int = int(_engine.call(&"match_line", line))
	Prof.end("native.gag_match")
	for id: int in _colour_ids:
		if best >= 0 and id >= best:
			break
		if colour_matches(_by_id[id], line, ansi):
			best = id
			break
	return _by_id.get(best, {}) if best >= 0 else {}

func hit(rule: Dictionary) -> void:
	matched_count += 1
	var key: String = str(rule["text"])
	_hits[key] = int(_hits.get(key, 0)) + 1
	saver.touch()

## Whether a colour-conditioned rule matches `line` with each conditioned part shown in its attributes in `ansi`.
static func colour_matches(rule: Dictionary, line: String, ansi: String) -> bool:
	var regex := RegEx.create_from_string(str(rule["regex"]))
	var found: RegExMatch = regex.search(line) if regex.is_valid() else null
	if found == null or ansi.is_empty():
		return false
	var shown: Array = attributes_of(ansi)
	var shown_plain: String = shown[0]
	var offset: int = shown_plain.find(line)
	if offset < 0:
		return false
	var styles: Array = shown[1]
	for wanted: Dictionary in rule["colour"]:
		var group: String = wanted["group"]
		var start: int = found.get_start(group)
		var end: int = found.get_end(group)
		if start < 0 or end <= start:
			return false
		for at: int in range(offset + start, offset + end):
			for attribute: String in wanted["attributes"]:
				if not has_attribute(styles[at], attribute):
					return false
	return true

## The plain text of an ANSI line (carriage returns out) and each character's style, [bold, foreground (-1 none)].
static func attributes_of(ansi: String) -> Array:
	var state := AnsiText.new()
	var plain: String = ""
	var styles: Array = []
	var text: String = AnsiText.scrub(ansi, true)
	var index: int = 0
	while index < text.length():
		if text[index] == AnsiText.ESCAPE:
			index = state.consume_escape(text, index)
			continue
		if text[index] != "\r":
			plain += text[index]
			styles.append([state.bold, state.foreground])
		index += 1
	return [plain, styles]

static func has_attribute(style: Array, attribute: String) -> bool:
	if attribute == "bold":
		return bool(style[0])
	return int(style[1]) == GagRule.ATTRIBUTES.find(attribute) - 1

# -- Changes ----------------------------------------------------------------------------------------------------------

## Switches a group on or off (kept in the state file); the engine follows at once.
func set_group_on(group: String, on: bool) -> void:
	if on == group_on(group):
		return
	if on:
		_off.erase(group)
	else:
		_off[group] = true
	save_state()
	rebuild()

## Adds a rule line to the file in `group` ("" for none: after the last rule before the first header), and reads the
## file again. "" when saved, else why not (the rule does not compile).
func add_rule(text: String, group: String = "") -> String:
	var body: String = text.strip_edges()
	var why: String = str(compile_line(body)["error"])
	if not why.is_empty():
		return why
	var lines: PackedStringArray = file_text().split("\n")
	if not lines.is_empty() and lines[-1].is_empty():
		lines.remove_at(lines.size() - 1)
	var at: int = insertion_point(lines, group)
	if at < 0:
		lines.append("")
		lines.append("[%s]" % group)
		lines.append(body)
	else:
		lines.insert(at, body)
	write_file("\n".join(lines) + "\n")
	reload()
	return ""

## Where a rule of `group` goes in the file's lines: after the group's last rule (or its header), -1 for a group not in
## the file. The rules in no group go before the first header.
static func insertion_point(lines: PackedStringArray, group: String) -> int:
	var current: String = ""
	var last: int = -1
	var seen: bool = group.is_empty()
	for index: int in lines.size():
		var body: String = lines[index].strip_edges()
		if body.begins_with("[") and body.ends_with("]"):
			if group.is_empty():
				break
			current = body.substr(1, body.length() - 2).strip_edges()
			if current == group:
				seen = true
				last = index
			continue
		if current == group and not body.is_empty() and not body.begins_with("#"):
			last = index
	if not seen:
		return -1
	if last < 0:
		# No rule in no group yet: after the comments at the top.
		var index: int = 0
		while index < lines.size() and lines[index].strip_edges().begins_with("#"):
			index += 1
		return index
	return last + 1

## Removes the first rule whose text is `text` (as written, condition included) from the file; false where none is.
func remove_rule(text: String) -> bool:
	var body: String = text.strip_edges()
	var lines: PackedStringArray = file_text().split("\n")
	for index: int in lines.size():
		var line: String = lines[index].strip_edges()
		if line == body and not line.begins_with("#") and not (line.begins_with("[") and line.ends_with("]")):
			lines.remove_at(index)
			var kept: String = "\n".join(lines)
			write_file(kept if kept.ends_with("\n") or kept.is_empty() else kept + "\n")
			reload()
			return true
	return false

func file_text() -> String:
	return FileAccess.get_file_as_string(path()) if FileAccess.file_exists(path()) else new_file_text()

func write_file(text: String) -> void:
	if ScriptRun.refuses(path(), "line rules"):
		return
	var written: Error = AtomicFile.write_text(path(), text)
	if written != OK:
		push_warning("line rules: %s could not be written (%s)" % [path(), error_string(written)])
		return
	_stamp = stamp()

# -- State ------------------------------------------------------------------------------------------------------------

func load_state() -> void:
	_off.clear()
	_hits.clear()
	if not FileAccess.file_exists(state_path()):
		return
	var data: Variant = JsonFile.read(state_path())
	if not data is Dictionary:
		return
	for group: Variant in (data as Dictionary).get("off", []):
		_off[str(group)] = true
	var counts: Variant = (data as Dictionary).get("hits", {})
	if counts is Dictionary:
		for key: Variant in counts:
			_hits[str(key)] = int(counts[key])

func save_state() -> void:
	if ScriptRun.refuses(state_path(), "line rules"):
		return
	saver.began()
	var hits_of: Dictionary = {}
	for key: String in _hits:
		hits_of[key] = _hits[key]
	DirAccess.make_dir_recursive_absolute(folder)
	IoQueue.replace(state_path(), JsonFile.text({"schema": 1, "off": _off.keys(), "hits": hits_of}, JsonFile.Style.TAB))
