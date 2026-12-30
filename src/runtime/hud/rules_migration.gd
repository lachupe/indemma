class_name RulesMigration
extends RefCounted

const MARK: String = "rules-migrated-feat365"
const MARK_EXAMINE: String = "rules-migrated-feat366"
const MARK_CYCLE: String = "rules-migrated-feat478"
const MARK_STAT: String = "rules-migrated-feat479"
const MARK_GAGS: String = "rules-migrated-feat368"
const OLD_GAGS: String = "gags.txt"
const MARK_TELL_NOTICE: String = "rules-migrated-fix698"
const MARK_PROMPT: String = "rules-migrated-feat670"
const MARK_VIEW_KEY: String = "rules-migrated-fix1312"
const VIEW_KEY: String = "Ctrl+T"
const VIEW_CYCLE: String = "#cycle view"
const MARK_MODES: String = "rules-migrated-feat778"
const TELL_PROMPT: String = "#prompt -pick=tellers tell: tell $0"
const REPLY_PROMPT: String = "#prompt -pick=tellers -value=$tell reply: tell $0"
const SHIPPED_COPIES: PackedStringArray = ["system", "templates"]
const HIGHLIGHTS: String = "highlights.txt"
const HIGHLIGHTS_STATE: String = "highlights-state.json"
const MARK_MARKS: String = "rules-migrated-feat456-marks"
const MARKS_REPORT: String = "highlights-migration-report.txt"
const MARKS_HEADING: String = "# Marks, from highlights.txt (FEAT.456): the last matching mark wins, so these stand in the opposite order"
const LOG_RULES: String = "log-rules.json"
const MARK_LEVELS: String = "rules-migrated-feat456-levels"
const MARK_SPELL_WORDS: String = "rules-migrated-fix1971"
const MARK_ROOM_MENU: String = "rules-migrated-mapedit1786"
const SPELL_WORDS_LABEL: String = "#action >spell"
const SPELL_WORDS_PATTERN: String = "^&1 utters the &2 '"
const SPELL_WORDS_PRINT: String = "(spell: "
const LEVELS_REPORT: String = "log-rules-migration-report.txt"
const LEVELS_HEADING: String = "# Log levels, from log-rules.json (FEAT.456): the last matching rule wins"
const MOST_CHOICES: int = 16
const BACKUP: String = ".bak"
const HIGHLIGHT_SEPARATOR: String = " => "
const CONDITION_SEPARATOR: String = " @ "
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
		"mob_panel": "#dev mobs",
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

static func prompt_line_of(line: String) -> String:
	var out: String = replace_word(line, "#reply", REPLY_PROMPT)
	var at: int = word_at(out, "#tellto", 0)
	while at >= 0:
		var end: int = at + "#tellto".length()
		var stop: int = end
		while stop < out.length() and out[stop] not in [";", "}", "\n"]:
			stop += 1
		var named: String = out.substr(end, stop - end).strip_edges().get_slice(" ", 0)
		var made: String = TELL_PROMPT if named.is_empty() else TELL_PROMPT.replace("-pick=tellers", "-pick=tellers -value=" + named)
		out = out.substr(0, at) + made + out.substr(stop)
		at = word_at(out, "#tellto", at + made.length())
	return out

static func word_at(text: String, word: String, from: int) -> int:
	var at: int = text.find(word, from)
	while at >= 0:
		var end: int = at + word.length()
		if (end >= text.length() or text[end] in [" ", ";", "}", "\t", "\n"]) and (at == 0 or text[at - 1] in [" ", ";", "{", "=", "\t"]):
			return at
		at = text.find(word, end)
	return -1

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
		said.append_array(ConfigMove.run(root))
	said.append_array(migrate_tell_notice(root))
	said.append_array(migrate_prompt_keys(root))
	said.append_array(migrate_view_key(root))
	said.append_array(migrate_modes(root))
	said.append_array(migrate_spell_words(root))
	said.append_array(migrate_highlights(root))
	said.append_array(migrate_log_rules(root))
	said.append_array(migrate_room_menu(root))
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
				put(path + ".bak", text)
			put(path, made)
			said.append("%s: %s (the file before: %s.bak)" % [name, pass_info[2], name])
		put(mark, "Rules rewritten once: %s.\n" % pass_info[2])
	return said

static func migrate_modes(root: String) -> PackedStringArray:
	return config_pass(root, MARK_MODES, mode_lines, "#mode log rewritten to #mode transcript, #mode world to #mode log, an own #list view dropped")

static func mode_lines(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: String in lines:
		if view_list_line(line):
			continue
		out.append(replace_word(replace_word(line, "#mode log", "#mode transcript"), "#mode world", "#mode log"))
	return out

static func view_list_line(line: String) -> bool:
	var text: String = line.strip_edges()
	return text.begins_with("#list ") and text.trim_prefix("#list ").get_slice("=", 0).strip_edges().to_lower() == "view"

static func migrate_room_menu(root: String) -> PackedStringArray:
	return config_pass(root, MARK_ROOM_MENU, room_menu_lines, "#menu rewritten to #roommenu")

static func room_menu_lines(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: String in lines:
		out.append(replace_word(line, "#menu", "#roommenu"))
	return out

static func migrate_prompt_keys(root: String) -> PackedStringArray:
	return config_pass(root, MARK_PROMPT, prompt_lines, "#tellto and #reply rewritten to #prompt -pick=tellers")

static func prompt_lines(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: String in lines:
		out.append(prompt_line_of(line))
	return out

static func migrate_spell_words(root: String) -> PackedStringArray:
	return config_pass(root, MARK_SPELL_WORDS, without_spell_words,
		"the spell words rules dropped: the Log names a cast's spell itself")

static func without_spell_words(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: String in lines:
		if not spell_words_line(line):
			out.append(line)
	return out

static func spell_words_line(line: String) -> bool:
	var parts: PackedStringArray = line.strip_edges().split("=#print", true, 1)
	if parts.size() != 2 or not parts[0].begins_with(SPELL_WORDS_LABEL):
		return false
	var said: String = parts[1].strip_edges()
	var rule: String = parts[0].trim_prefix(SPELL_WORDS_LABEL)
	var label: String = rule.get_slice(" ", 0)
	var pattern: String = rule.substr(label.length() + 1)
	if not label.is_valid_int() or not said.begins_with(SPELL_WORDS_PRINT) or not said.ends_with(")"):
		return false
	if not pattern.begins_with(SPELL_WORDS_PATTERN) or not pattern.ends_with("'"):
		return false
	return not Spells.by_words(pattern.trim_prefix(SPELL_WORDS_PATTERN).trim_suffix("'")).is_empty()

static func migrate_view_key(root: String) -> PackedStringArray:
	return config_pass(root, MARK_VIEW_KEY, without_view_key,
		"Ctrl+T on #cycle view dropped: Ctrl+L steps the view")

static func without_view_key(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: String in lines:
		if not view_key_line(line):
			out.append(line)
	return out

static func view_key_line(line: String) -> bool:
	var text: String = line.strip_edges()
	if not text.begins_with("#bind "):
		return false
	var parts: PackedStringArray = text.trim_prefix("#bind ").split("=", true, 1)
	if parts.size() != 2 or parts[1].strip_edges() != VIEW_CYCLE:
		return false
	var chord: String = parts[0].strip_edges()
	return chord.get_slice(":", chord.get_slice_count(":") - 1).strip_edges().to_lower() == VIEW_KEY.to_lower()

static func config_pass(root: String, mark_name: String, rewrite: Callable, what: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(mark_name)
	var config: String = ConfigTree.folder(root)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	for name: String in ConfigTree.files_under(config):
		if name.get_slice("/", 0) in SHIPPED_COPIES or name in ClientDocs.NAMES:
			continue
		var path: String = config.path_join(name)
		var text: String = FileAccess.get_file_as_string(path)
		var made: String = "\n".join(rewrite.call(text.split("\n")) as PackedStringArray)
		if made == text:
			continue
		if not FileAccess.file_exists(path + BACKUP):
			put(path + BACKUP, text)
		put(path, made)
		said.append("%s: %s (the file before: %s%s)" % [name, what, name.get_file(), BACKUP])
	put(mark, "Rules rewritten once: %s.\n" % what)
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
			put(path, "\n".join(lines))
			said.append("%s: a tell glows in the Log and floats above the action bar, without a second notice beside your frame" % HIGHLIGHTS)
	put(mark, "Rules rewritten once: the starter tell Highlight's notice became a pulse.\n")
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
			put(into, before + "# The Gags of gags.txt (FEAT.368)\n" + "\n".join(lines) + "\n")
			said.append("%s: the Gag list's rules are #gag lines in %s now (the list before: %s.bak)" % [OLD_GAGS, into.get_file(), OLD_GAGS])
		DirAccess.rename_absolute(old, old + ".bak")
	put(mark, "Rules rewritten once: gags.txt became #gag actions.\n")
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
		var patterns: PackedStringArray = patterns_of_gag_rule(body)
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


static func patterns_of_gag_rule(rule: String) -> PackedStringArray:
	var body: String = rule.strip_edges()
	if body.is_empty() or body.begins_with("re:") or body.contains(CONDITION_SEPARATOR):
		return PackedStringArray()
	var made: PackedStringArray = ["^"]
	var slot: int = 0
	var at: int = 0
	while at < body.length():
		var c: String = body[at]
		var add: PackedStringArray = []
		if c == "\\" and at + 1 < body.length():
			add.append(literal_piece(body[at + 1]))
			at += 2
		elif c == "*" or (c == "%" and at + 1 < body.length() and body[at + 1] in ["w", "d"]):
			slot += 1
			if slot > 9:
				return PackedStringArray()
			add.append(("&%d" if c == "*" else "$%d") % slot)
			at += 1 if c == "*" else 2
		elif c == "{":
			var close: int = body.find("}", at)
			if close < 0:
				return PackedStringArray()
			for option: String in body.substr(at + 1, close - at - 1).split("|"):
				var written: String = ""
				for character: String in option:
					written += literal_piece(character)
				add.append(written)
			at = close + 1
		else:
			add.append(literal_piece(c))
			at += 1
		var grown: PackedStringArray = []
		for start: String in made:
			for piece: String in add:
				grown.append(start + piece)
		if grown.size() > MOST_CHOICES:
			return PackedStringArray()
		made = grown
	return made

static func literal_piece(c: String) -> String:
	return "\\" + c if c in ["\\", "$", "&"] else c

static func placeholder_slot(rule: String, placeholder: int) -> int:
	var seen: int = 0
	var slot: int = 0
	var at: int = 0
	while at < rule.length():
		var c: String = rule[at]
		if c == "\\":
			at += 2
			continue
		if c == "*" or (c == "%" and at + 1 < rule.length() and rule[at + 1] in ["w", "d"]):
			seen += 1
			slot += 1
			at += 1 if c == "*" else 2
		elif c == "{":
			seen += 1
			var close: int = rule.find("}", at)
			if seen == placeholder:
				return -1
			at = close + 1 if close > at else rule.length()
			continue
		else:
			at += 1
			continue
		if seen == placeholder:
			return slot
	return -1

static func mark_lines_of(text: String, off: Array) -> Dictionary:
	var groups: Array[PackedStringArray] = []
	var report: PackedStringArray = []
	var group: String = ""
	var used: Dictionary[String, int] = {}
	for raw: String in text.split("\n"):
		var body: String = raw.strip_edges()
		if body.is_empty() or body.begins_with("#"):
			continue
		if body.begins_with("[") and body.ends_with("]"):
			group = body.substr(1, body.length() - 2).strip_edges()
			continue
		var cut: int = body.rfind(HIGHLIGHT_SEPARATOR)
		if cut <= 0:
			report.append("not migrated, no style after \" => \": %s" % body)
			continue
		var rule: String = body.substr(0, cut).strip_edges()
		var style: String = body.substr(cut + HIGHLIGHT_SEPARATOR.length()).strip_edges()
		if rule.contains(CONDITION_SEPARATOR):
			report.append("not migrated, it used a colour condition (the part's colour in MUME's own text): %s" % body)
			continue
		if rule.begins_with("re:"):
			report.append("not migrated, it was a regular expression: %s" % body)
			continue
		var patterns: PackedStringArray = patterns_of_gag_rule(rule)
		if patterns.is_empty():
			report.append("not migrated, no pattern could be made of it: %s" % body)
			continue
		var part: String = ""
		var words: String = style
		var colon: int = style.rfind(":")
		if colon >= 0:
			part = style.substr(0, colon).strip_edges()
			words = style.substr(colon + 1)
		var colour: String = ""
		var bold: bool = false
		var attention: int = 1
		var valid: bool = true
		for word: String in words.to_lower().split(" ", false):
			if LineFates.PALETTE.has(word) and colour.is_empty():
				colour = word
			elif word == "bold":
				bold = true
			elif LineFates.ATTENTION.has(word):
				attention = maxi(attention, int(LineFates.ATTENTION[word]))
			else:
				valid = false
		if not valid or (colour.is_empty() and not bold):
			report.append("not migrated, the style is not one: %s" % body)
			continue
		var slot: int = 0
		var part_text: String = ""
		if part.length() == 2 and part[0] == "$" and part[1] >= "1" and part[1] <= "9":
			slot = placeholder_slot(rule, int(part[1]))
			if slot < 0:
				report.append("migrated without its part, the part was a {a|b} choice: %s" % body)
		elif not part.is_empty():
			part_text = part
		var label: String = ""
		if group in off:
			var name: String = InputProfile.slug(group)
			if CommandEngine.valid_name(name):
				used[name] = int(used.get(name, 0)) + 1
				label = "-" + (name if used[name] == 1 else "%s.%d" % [name, used[name]])
		var written: PackedStringArray = []
		for pattern: String in patterns:
			var one: Dictionary = {"label": label.trim_prefix("-"), "pattern": pattern, "commands": "", "on": not label.begins_with("-"),
				"gag": false, "rule": "mark", "colour": colour, "bold": bold, "attention": attention,
				"part_slot": maxi(slot, 0), "part_text": part_text}
			written.append(InputProfile.action_line(one))
		groups.append(written)
	groups.reverse()
	var lines: PackedStringArray = []
	for written: PackedStringArray in groups:
		lines.append_array(written)
	return {"lines": lines, "report": report}

static func migrate_highlights(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK_MARKS)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	var old: String = root.path_join(HIGHLIGHTS)
	if FileAccess.file_exists(old):
		var off: Array = []
		var state_path: String = root.path_join(HIGHLIGHTS_STATE)
		var state: Variant = JsonFile.read(state_path) if FileAccess.file_exists(state_path) else null
		if state is Dictionary:
			off = (state as Dictionary).get("off", [])
		var made: Dictionary = mark_lines_of(FileAccess.get_file_as_string(old), off)
		var lines: PackedStringArray = made["lines"]
		var report: PackedStringArray = made["report"]
		if not lines.is_empty():
			var into: String = ConfigTree.core_path(root)
			var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
			if not before.is_empty() and not FileAccess.file_exists(into + ".bak"):
				put(into + ".bak", before)
			if not before.is_empty() and not before.ends_with("\n"):
				before += "\n"
			DirAccess.make_dir_recursive_absolute(into.get_base_dir())
			put(into, before + "\n" + MARKS_HEADING + "\n" + "\n".join(lines) + "\n")
			said.append("%s: its %d Highlights are #mark lines in %s now, the last matching one winning (the list before: %s.bak)" % [
				HIGHLIGHTS, lines.size(), into.get_file(), HIGHLIGHTS])
		if not report.is_empty():
			put(root.path_join(MARKS_REPORT), "Highlights that could not become #mark lines (the list before: %s.bak):\n%s\n" % [
				HIGHLIGHTS, "\n".join(report)])
			said.append("%s: %d Highlights were not migrated, they are listed in %s" % [HIGHLIGHTS, report.size(), MARKS_REPORT])
		DirAccess.rename_absolute(old, old + ".bak")
		if FileAccess.file_exists(state_path):
			DirAccess.rename_absolute(state_path, state_path + ".bak")
	put(mark, "Rules rewritten once: highlights.txt became #mark lines.\n")
	return said

static func put(path: String, text: String) -> void:
	AtomicFile.write_text(path, text)

static func pattern_of_template(template: String) -> String:
	var out: String = "^"
	var slot: int = 0
	var at: int = 0
	while at < template.length():
		var c: String = template[at]
		var named: String = template.substr(at, 3)
		if c == "\\" and at + 1 < template.length():
			out += literal_piece(template[at + 1])
			at += 2
		elif named in ["<N>", "<O>", "<Q>", "<#>"] or c == "*":
			slot += 1
			if slot > 9:
				return ""
			out += ("$%d" if named == "<#>" else "&%d") % slot
			at += 1 if c == "*" else 3
		else:
			out += literal_piece(c)
			at += 1
	return out

static func level_lines_of(kept: Dictionary) -> Dictionary:
	var lines: PackedStringArray = []
	var report: PackedStringArray = []
	for rule: Variant in kept.get("user", []):
		if not rule is Dictionary:
			continue
		var fields: Dictionary = rule
		var shown: String = JSON.stringify(fields)
		var priority: int = TypedRead.int_of(fields, "priority", -1)
		var tags: Array = fields.get("tags", []) if fields.get("tags") is Array else []
		var why: String = ""
		if priority < 0 or priority > 10:
			why = "no level from 0 to 10"
		elif not str(fields.get("regex", "")).is_empty():
			why = "it was a regular expression"
		elif not (fields.get("when", {}) as Dictionary).is_empty() or not (fields.get("notTags", []) as Array).is_empty():
			why = "it had a condition (in a fight, in a group, the race, the hit points, tags that must be absent)"
		elif str(fields.get("route", "log")) != "log":
			why = "it showed the line on the screen as well, which a level cannot say"
		elif not str(fields.get("text", "")).strip_edges().is_empty() and not tags.is_empty():
			why = "it asked for both words and tags"
		if why.is_empty():
			var text: String = str(fields.get("text", "")).strip_edges()
			if not text.is_empty():
				var pattern: String = pattern_of_template(text)
				if pattern.is_empty():
					why = "it had more than nine placeholders"
				else:
					lines.append(InputProfile.action_line({"label": "", "pattern": pattern, "commands": "", "on": true, "gag": false,
						"rule": "gag" if priority == 0 else "level", "level": priority}))
			elif tags.size() == 1 and LineFates.is_kind_id(str(tags[0])):
				lines.append(InputProfile.action_line({"label": "", "pattern": str(tags[0]), "commands": "", "on": true, "gag": false,
					"rule": "level", "level": priority}))
			else:
				why = "it named tags that are no kind of line the engine knows"
		if not why.is_empty():
			report.append("not migrated, %s: %s" % [why, shown])
	for id: Variant in kept.get("disabled", []):
		report.append("not migrated, a shipped rule you switched off (%s): #level KIND=N sets a kind of line again" % str(id))
	return {"lines": lines, "report": report}

static func migrate_log_rules(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK_LEVELS)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root):
		return said
	var old: String = root.path_join(LOG_RULES)
	if FileAccess.file_exists(old):
		var data: Variant = JsonFile.read(old)
		var made: Dictionary = level_lines_of(data if data is Dictionary else {})
		var lines: PackedStringArray = made["lines"]
		var report: PackedStringArray = made["report"]
		if not lines.is_empty():
			var into: String = ConfigTree.core_path(root)
			var before: String = FileAccess.get_file_as_string(into) if FileAccess.file_exists(into) else ""
			if not before.is_empty() and not FileAccess.file_exists(into + ".bak"):
				put(into + ".bak", before)
			if not before.is_empty() and not before.ends_with("\n"):
				before += "\n"
			DirAccess.make_dir_recursive_absolute(into.get_base_dir())
			put(into, before + "\n" + LEVELS_HEADING + "\n" + "\n".join(lines) + "\n")
			said.append("%s: its %d Log rules are #level lines in %s now (the file before: %s.bak)" % [LOG_RULES, lines.size(), into.get_file(), LOG_RULES])
		if not report.is_empty():
			put(root.path_join(LEVELS_REPORT), "Log rules that could not become #level lines (the file before: %s.bak):\n%s\n" % [LOG_RULES, "\n".join(report)])
			said.append("%s: %d Log rules were not migrated, they are listed in %s" % [LOG_RULES, report.size(), LEVELS_REPORT])
		DirAccess.rename_absolute(old, old + ".bak")
	put(mark, "Rules rewritten once: log-rules.json became #level lines.\n")
	return said
