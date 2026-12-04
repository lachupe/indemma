class_name RulesMigration
extends RefCounted

# The one pass over the player's rules files that FEAT.365 needs (docs/tasks/client-language/spec.md, "Where things
# live"): the key table and `#do ACTION` are gone, so a `#do ID` in aliases, bindings, buttons or vars is rewritten to
# the command that action became, `#close` to `#dismiss` and `#keys` to `#window keys`. Each file changed keeps a
# `.bak` of what it was; a marker file says the pass ran, so it runs once. An id that has no command now (the smart
# panel's, the door row's, the calls') becomes a `#print` saying so, so that the key still says something.
# FEAT.366 adds a second pass with its own marker: `#examine_dialog` became `#examine` (one command for a figure and a
# thing). A pass that ran leaves its marker, so a profile migrated before still gets the passes it has not had.
# FEAT.368 adds a third: the Gag list of before (gags.txt, FEAT.34) becomes `#gag` actions in the Core's actions.txt
# (migrate_gags()): one system, the old file kept as gags.txt.bak.
# FEAT.394 adds a fourth (migrate_includes()): the shipped defaults that were the user's own habits moved into the
# include file `aza`, so a rules folder that was in use before gets `#include aza` in the Core's aliases.txt, once; a
# new player's folder starts with the shipped core alone.
# FEAT.478 adds a fifth (cycle_line_of()): its slice 2 deleted `#window transcript` (Ctrl+T's old toggle) and `#hints`
# (the key hints' hold), so a player's own lines that name them are rewritten to `#cycle view` and `#peek reveal`, once.
# FEAT.479 adds a sixth (stat_line_of()): a key bound to `#stat` (Ctrl+P, which sent `stat` and only blinked the figures)
# peeks MUME's stat while held, `#peek stat`, once (the user, 2026-12-04: "Ctrl+P does not work. First of all, i wanted
# it also to be numpad enter, but ok, keep both").

## The marker the pass leaves in the rules' folder.
const MARK: String = "rules-migrated-feat365"
## The marker of FEAT.366's pass (`#examine_dialog` to `#examine`).
const MARK_EXAMINE: String = "rules-migrated-feat366"
## The marker of FEAT.478's pass (`#window transcript` to `#cycle view`, `#hints` to `#peek reveal`).
const MARK_CYCLE: String = "rules-migrated-feat478"
## The marker of FEAT.479's pass (a key's `#stat` to `#peek stat`).
const MARK_STAT: String = "rules-migrated-feat479"
## The marker of FEAT.368's pass (gags.txt to `#gag` actions).
const MARK_GAGS: String = "rules-migrated-feat368"
const OLD_GAGS: String = "gags.txt"
## The marker of FEAT.394's pass (`#include aza` for a folder in use before the shipped defaults were split).
const MARK_INCLUDES: String = "rules-migrated-feat394"
## The include file the old shipped defaults went to.
const MOVED_TO: String = "aza"
## FIX.698: the starter's tell Highlight said a notice beside the player's frame as well as FloatingMessages' float above
## the action bar; the exact starter line becomes a pulse, once.
const MARK_TELL_NOTICE: String = "rules-migrated-fix698"
const HIGHLIGHTS: String = "highlights.txt"
const TELL_NOTICE: String = "* tells you * => green bold notice"
const TELL_PULSE: String = "* tells you * => green bold pulse"
const OLD_GAGS_STATE: String = "gags-state.json"
const KINDS_PREFIX: Array[String] = ["aliases", "bindings", "buttons", "vars"]

## What each key-table action became (the table of docs/tasks/client-language/feat-365-plan.md).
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

## One line rewritten.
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

## One line rewritten by FEAT.366's pass: `#examine_dialog` is `#examine`.
static func examine_line_of(line: String) -> String:
	return replace_word(line, "#examine_dialog", "#examine")

## One line rewritten by FEAT.478's pass: the deleted `#window transcript` is `#cycle view`, and `#hints` is
## `#peek reveal`, which runs on the key's press and ends on its release, so a `hold:` before it goes.
static func cycle_line_of(line: String) -> String:
	var out: String = replace_word(line, "#window transcript", "#cycle view")
	if out.contains("#hints"):
		out = replace_word(out, "#hints", "#peek reveal")
		var bind: int = out.find("hold:")
		if bind >= 0 and out.find("#peek reveal") > bind:
			out = out.substr(0, bind) + out.substr(bind + 5)
	return out

## One line rewritten by FEAT.479's pass: a binding's `#stat` is `#peek stat` (held, MUME's stat in the lower right).
## Only bindings: an alias or a button that sends `#stat` reads the figures again, as before.
static func stat_line_of(line: String) -> String:
	if not line.strip_edges().begins_with("#bind"):
		return line
	return replace_word(line, "#stat", "#peek stat")

## `word` replaced where it stands as a whole command word (not "#closed", not "#keystone").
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

## Runs the passes under `root` that have not run yet, each once (its marker). Returns one line per file changed.
static func run(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	if ScriptRun.refuses(root, "RulesMigration"):
		return said
	var folder := DirAccess.open(root)
	if folder == null:
		return said
	for pass_info: Array in [[MARK, line_of, "the old key table's #do, #close and #keys rewritten"],
			[MARK_EXAMINE, examine_line_of, "#examine_dialog rewritten to #examine"],
			[MARK_CYCLE, cycle_line_of, "#window transcript rewritten to #cycle view, #hints to #peek reveal"],
			[MARK_STAT, stat_line_of, "a key's #stat rewritten to #peek stat"]]:
		var mark: String = root.path_join(str(pass_info[0]))
		if FileAccess.file_exists(mark):
			continue
		var rewrite: Callable = pass_info[1]
		for name: String in folder.get_files():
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
			# The first pass's .bak is what the file was before any of them: later passes leave it.
			if not FileAccess.file_exists(path + ".bak"):
				AtomicFile.write_text(path + ".bak", text)
			AtomicFile.write_text(path, made)
			said.append("%s: %s (the file before: %s.bak)" % [name, pass_info[2], name])
		AtomicFile.write_text(mark, "Rules rewritten once: %s.\n" % pass_info[2])
	said.append_array(migrate_gags(root))
	said.append_array(migrate_includes(root))
	said.append_array(migrate_tell_notice(root))
	return said

## The starter's tell Highlight as a pulse with no notice, where the line stands as the starter wrote it (a player's
## own change is left alone), once (MARK_TELL_NOTICE): a tell floats above the action bar already (FIX.698).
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

## `#include aza` at the head of the Core's aliases.txt, once (MARK_INCLUDES), where the folder holds rules files or
## profiles from before: what the shipped files gave such a player and now lives in aza stays theirs. The file before
## is kept as aliases.txt.bak (unless an earlier pass kept one).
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
		var core := InputProfile.new()
		var into: String = core.path_of("aliases", root)
		var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
		if not ("#include %s" % MOVED_TO) in before.split("\n"):
			if not before.is_empty() and not FileAccess.file_exists(into + ".bak"):
				AtomicFile.write_text(into + ".bak", before)
			AtomicFile.write_text(into, "#include %s\n%s" % [MOVED_TO, before])
			said.append("%s: #include %s added: the shipped defaults that were the user's own habits live in the include file %s"
				% [into.get_file(), MOVED_TO, MOVED_TO] + (" now (the file before: %s.bak)" % into.get_file() if not before.is_empty() else " now"))
	AtomicFile.write_text(mark, "Rules rewritten once: #include %s for a folder in use before FEAT.394.\n" % MOVED_TO)
	return said

## The Gag list's rules (gags.txt) as `#gag` lines, added to the end of the Core's actions.txt, once (MARK_GAGS). A rule
## of a [group] is labelled by its group (group, group.2 ...) and written off where the group was switched off
## (gags-state.json); one in no group has no label. A rule powwow's syntax cannot say (a `re:` regex, a colour
## condition, too many choices) stays as a comment line saying so. gags.txt is renamed gags.txt.bak.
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
			var into: String = InputProfile.new().path_of("actions", root)
			var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
			if not before.is_empty() and not before.ends_with("\n"):
				before += "\n"
			AtomicFile.write_text(into, before + "# The Gags of gags.txt (FEAT.368)\n" + "\n".join(lines) + "\n")
			said.append("%s: the Gag list's rules are #gag lines in %s now (the list before: %s.bak)" % [OLD_GAGS, into.get_file(), OLD_GAGS])
		DirAccess.rename_absolute(old, old + ".bak")
	AtomicFile.write_text(mark, "Rules rewritten once: gags.txt became #gag actions.\n")
	return said

## The `#gag` lines of a gags.txt text: see migrate_gags(). `off` the groups switched off.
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
