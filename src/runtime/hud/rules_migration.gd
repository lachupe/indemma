class_name RulesMigration
extends RefCounted

const MARK: String = "rules-migrated-feat365"
const MARK_EXAMINE: String = "rules-migrated-feat366"
const MARK_CYCLE: String = "rules-migrated-feat478"
const MARK_STAT: String = "rules-migrated-feat479"
const MARK_GAGS: String = "rules-migrated-feat368"
const OLD_GAGS: String = "gags.txt"
const MARK_INCLUDES: String = "rules-migrated-feat394"
const MOVED_TO: String = "aza"
const MARK_TELL_NOTICE: String = "rules-migrated-fix698"
const HIGHLIGHTS: String = "highlights.txt"
const TELL_NOTICE: String = "* tells you * => green bold notice"
const TELL_PULSE: String = "* tells you * => green bold pulse"
const OLD_GAGS_STATE: String = "gags-state.json"
const KINDS_PREFIX: Array[String] = ["aliases", "bindings", "buttons", "vars"]

static func command_of(id: String) -> String:
	var fixed: Dictionary[String, String] = {
		"flee": "flee", "escape": "escape", "flee.hold": "flee", "attack": "kill $target", "bash": "bash",
		"bash.target": "bash $target", "target.next": "#target next", "target.previous": "#target prev",
		"target.ally": "#target ally", "target.friend": "#target friend", "target.kind.next": "#target kind",
		"label.target": "#target label", "look": "look", "score": "score", "mood.next": "#change mood next", "mood.prev": "#change mood prev", "door.open": "open exit",
		"door.close": "close exit", "command_line": "#window line", "back": "#back", "view.next": "#view next",
		"view.previous": "#view prev", "high_view": "#view high", "third_person": "#view third",
		"first_person": "#view first", "view.turn_left": "#turn left", "view.turn_right": "#turn right",
		"large_map": "#window map", "large_transcript": "#cycle view", "inventory": "#window inventory",
		"character_sheet": "#window sheet", "skills": "#window skills", "room_grid": "#window grid",
		"overlay_editor": "#dev editor", "mob_panel": "#dev mobs",
		"collector": "#dev collector", "assist": "#assist", "rescue": "#rescue", "save": "#rescue worst",
		"order.hit": "order $follower hit $target", "order.kill": "order $follower kill $target",
		"order.bash": "order $follower bash $target", "order.rescue": "order $follower rescue $me",
	}
	if fixed.has(id):
		return fixed[id]
	var dot: int = id.find(".")
	var head: String = id.substr(0, dot) if dot >= 0 else id
	var tail: String = id.substr(dot + 1) if dot >= 0 else ""
	match head:
		"move":
			return tail
		"ghost":
			return "#ghost " + tail
		"escape":
			return "escape " + tail
		"slot":
			return "#slot " + tail
		"order":
			return "order $follower " + tail
		"target":
			if tail.begins_with("label."):
				return "#target " + tail.trim_prefix("label.")
		"door":
			var verb: String = tail.get_slice(".", 0)
			var way: String = tail.get_slice(".", 1) if "." in tail else ""
			if verb in ["open", "close"] and way != "current":
				return "%s exit %s" % [verb, way]
	return ""

static func line_of(line: String) -> String:
	var out: String = line
	var at: int = out.find("#do ")
	while at >= 0:
		var end: int = at + 4
		while end < out.length() and out[end] not in [" ", ";", "}", "\t"]:
			end += 1
		var id: String = out.substr(at + 4, end - at - 4)
		var made: String = command_of(id)
		if made.is_empty():
			made = "#print %s was a key of the old key table; it has no command now (FEAT.365)" % id
		out = out.substr(0, at) + made + out.substr(end)
		at = out.find("#do ", at + made.length())
	for pair: Array in [["#close", "#dismiss"], ["#keys", "#window keys"]]:
		out = replace_word(out, pair[0], pair[1])
	return out

static func examine_line_of(line: String) -> String:
	return replace_word(line, "#examine_dialog", "#examine")

static func cycle_line_of(line: String) -> String:
	var out: String = replace_word(line, "#window transcript", "#cycle view")
	if out.contains("#hints"):
		out = replace_word(out, "#hints", "#peek reveal")
		var bind: int = out.find("hold:")
		if bind >= 0 and out.find("#peek reveal") > bind:
			out = out.substr(0, bind) + out.substr(bind + 5)
	return out

static func stat_line_of(line: String) -> String:
	if not line.strip_edges().begins_with("#bind"):
		return line
	return replace_word(line, "#stat", "#peek stat")

static func replace_word(text: String, word: String, by: String) -> String:
	var out: String = text
	var at: int = out.find(word)
	while at >= 0:
		var end: int = at + word.length()
		var whole: bool = end >= out.length() or out[end] in [" ", ";", "}", "\t", "\n"]
		if whole and (at == 0 or out[at - 1] in [" ", ";", "{", "=", "\t"]):
			out = out.substr(0, at) + by + out.substr(end)
			at = out.find(word, at + by.length())
		else:
			at = out.find(word, end)
	return out

static func run(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	if ScriptRun.refuses(root, "RulesMigration") or DirAccess.open(root) == null:
		return said
	if not FileAccess.file_exists(root.path_join(ConfigMove.MARK)):
		said.append_array(flat_passes(root))
		said.append_array(migrate_gags(root))
		said.append_array(migrate_includes(root))
		said.append_array(ConfigMove.run(root))
	said.append_array(migrate_tell_notice(root))
	return said

static func flat_passes(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	for pass_info: Array in [[MARK, line_of, "the old key table's #do, #close and #keys rewritten"],
			[MARK_EXAMINE, examine_line_of, "#examine_dialog rewritten to #examine"],
			[MARK_CYCLE, cycle_line_of, "#window transcript rewritten to #cycle view, #hints to #peek reveal"],
			[MARK_STAT, stat_line_of, "a key's #stat rewritten to #peek stat"]]:
		var mark: String = root.path_join(str(pass_info[0]))
		if FileAccess.file_exists(mark):
			continue
		var rewrite: Callable = pass_info[1]
		for name: String in DirAccess.get_files_at(root):
			if not name.ends_with(".txt") or not KINDS_PREFIX.any(func(kind: String) -> bool: return name.begins_with(kind)):
				continue
			var path: String = root.path_join(name)
			var text: String = FileAccess.get_file_as_string(path)
			var lines: PackedStringArray = text.split("\n")
			for n: int in range(lines.size()):
				lines[n] = str(rewrite.call(lines[n]))
			var made: String = "\n".join(lines)
			if made == text:
				continue
			if not FileAccess.file_exists(path + ".bak"):
				AtomicFile.write_text(path + ".bak", text)
			AtomicFile.write_text(path, made)
			said.append("%s: %s (the file before: %s.bak)" % [name, pass_info[2], name])
		AtomicFile.write_text(mark, "Rules rewritten once: %s.\n" % pass_info[2])
	return said

static func migrate_tell_notice(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK_TELL_NOTICE)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	var path: String = root.path_join(HIGHLIGHTS)
	if FileAccess.file_exists(path):
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		var at: int = lines.find(TELL_NOTICE)
		if at >= 0:
			lines[at] = TELL_PULSE
			AtomicFile.write_text(path, "\n".join(lines))
			said.append("%s: a tell glows in the Log and floats above the action bar, without a second notice beside your frame" % HIGHLIGHTS)
	AtomicFile.write_text(mark, "Rules rewritten once: the starter tell Highlight's notice became a pulse.\n")
	return said

static func migrate_includes(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK_INCLUDES)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	var in_use: bool = FileAccess.file_exists(root.path_join("profiles/index.json"))
	for name: String in DirAccess.get_files_at(root):
		if name.ends_with(".txt") and InputProfile.KINDS.any(func(kind: String) -> bool: return name.begins_with(kind)):
			in_use = true
	if in_use:
		var into: String = root.path_join("aliases.txt")
		var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
		if not ("#include %s" % MOVED_TO) in before.split("\n"):
			if not before.is_empty() and not FileAccess.file_exists(into + ".bak"):
				AtomicFile.write_text(into + ".bak", before)
			AtomicFile.write_text(into, "#include %s\n%s" % [MOVED_TO, before])
			said.append("%s: #include %s added: the shipped defaults that were the user's own habits live in the include file %s"
				% [into.get_file(), MOVED_TO, MOVED_TO] + (" now (the file before: %s.bak)" % into.get_file() if not before.is_empty() else " now"))
	AtomicFile.write_text(mark, "Rules rewritten once: #include %s for a folder in use before FEAT.394.\n" % MOVED_TO)
	return said

static func migrate_gags(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK_GAGS)
	var old: String = root.path_join(OLD_GAGS)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	if FileAccess.file_exists(old):
		var off: Array = []
		var state: Variant = JsonFile.read(root.path_join(OLD_GAGS_STATE)) if FileAccess.file_exists(root.path_join(OLD_GAGS_STATE)) else null
		if state is Dictionary:
			off = (state as Dictionary).get("off", [])
		var lines: PackedStringArray = gag_lines(FileAccess.get_file_as_string(old), off)
		if not lines.is_empty():
			var into: String = root.path_join("actions.txt")
			var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
			if not before.is_empty() and not before.ends_with("\n"):
				before += "\n"
			AtomicFile.write_text(into, before + "# The Gags of gags.txt (FEAT.368)\n" + "\n".join(lines) + "\n")
			said.append("%s: the Gag list's rules are #gag lines in %s now (the list before: %s.bak)" % [OLD_GAGS, into.get_file(), OLD_GAGS])
		DirAccess.rename_absolute(old, old + ".bak")
	AtomicFile.write_text(mark, "Rules rewritten once: gags.txt became #gag actions.\n")
	return said

static func gag_lines(text: String, off: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	var group: String = ""
	var used: Dictionary[String, int] = {}
	for raw: String in text.split("\n"):
		var body: String = raw.strip_edges()
		if body.is_empty() or body.begins_with("#"):
			continue
		if body.begins_with("[") and body.ends_with("]"):
			group = body.substr(1, body.length() - 2).strip_edges()
			continue
		var patterns: PackedStringArray = ActionPattern.from_gag_rule(body)
		if patterns.is_empty():
			out.append("# not migrated (FEAT.368: powwow's patterns have no regex or colour condition): %s" % body)
			continue
		for pattern: String in patterns:
			var label: String = ""
			var name: String = InputProfile.slug(group)
			if not group.is_empty() and CommandEngine.valid_name(name):
				used[name] = int(used.get(name, 0)) + 1
				label = name if used[name] == 1 else "%s.%d" % [name, used[name]]
			out.append(InputProfile.action_line({"label": label, "pattern": pattern, "commands": "", "gag": true,
				"on": not (group in off)}))
	return out
