class_name InputProfile
extends RefCounted

# One layer of the player's input rules: the Core profile, shared by every character, or a Character profile over it,
# whose entries win (CONTEXT.md; the user's design of 2026-10-15). Aliases, bindings and the starting values of
# variables, each kept as plain text in Godot's user folder, one Client command a line, so that a file can be written
# by hand, imported or exported as it is:
#
#     aliases.txt    #alias tt=tell $target $0
#     bindings.txt   #bind F5=kill $target        #bind text:Escape=#leave        #bind Mouse 4=      (unbound)
#     vars.txt       #var pack=backpack
#     buttons.txt    #button Flee=f        #button Wield={we;say ready}
#     actions.txt    #action >unlocks ^&3 unlocks the $1.={#var tmpdoor=$1}      #action >-fount ^There is a fountain here=drink water
#                    #gag ^You are hungry.        (a line kept out of the Log: an action of its own, ActionPattern's syntax)
#
#                    #button |rings       (a section starts: a thin rule)
#                    #button -icon flee Flee=f    (with an icon: AliasButtons.ICONS; a line without -icon reads as ever)
#
# The buttons (FEAT.46) are the alias row in the stats corner (AliasButtons): a short label and the Command a click
# runs, in the order they stand, which is the file's order (not sorted); a label "|name" starts a section and has no
# Command. A Character profile with buttons of its own shows those alone; the Core's are the fallback.
# A Character profile's files stand beside them: aliases-<name>.txt and so on, the name in small letters. A line that
# begins with "# " (or is only "#") is a comment; blank lines are skipped.
#
# The actions (FEAT.368) are kept in the file's order, which is the order they are tried in; `>-label` is one switched
# off (`#action -label`), `>label` and `>+label` one that is on. A Character profile's action of the same label (or,
# unlabelled, the same pattern) stands in place of the Core's. The Gags of before (gags.txt) are `#gag` lines here since
# FEAT.368 (RulesMigration).
#
# Any file, of a profile or an include file, may hold `#include NAME` (FEAT.394, ADR 0159): the include file NAME
# (ConfigIncludes: the player's include/NAME.txt, else the shipped data/profiles/include/NAME.txt) is laid just under the
# layer that names it, so the includer's own entries win. A layer keeps its include lines, each in the file it stood in,
# and writes them back first; an include file is read here as one mixed file (kind "file") and never written.

const KINDS: Array[String] = ["aliases", "bindings", "vars", "buttons", "actions"]
## The longest label of an alias button.
const LABEL_LETTERS: int = 16
const ROOT: String = "user://"
## Per-class starter files (the user, 2026-10-30: "gather basic settings into class settings for deployment"): a folder
## per class id (races.json) holding aliases.txt, bindings.txt, buttons.txt and vars.txt in the files' own format.
## They are copied once into a new profile's own files (seed_class); nothing reads them while playing.
const CLASS_STARTERS: String = "res://data/profiles/classes"

## "core", or "character:<Name>".
var name: String = "core"
## The character, "" for the Core profile.
var character: String = ""
var aliases: Dictionary[String, String] = {}
## InputBindings.key_of() -> command; "" is an input this layer leaves unbound.
var bindings: Dictionary[String, String] = {}
var vars: Dictionary[String, String] = {}
## `#list NAME=options` (FEAT.478): name -> the options as written; slice 2's `#cycle` reads them. Kept with the bindings.
var lists: Dictionary[String, String] = {}
## Label -> Command, in the order the buttons stand.
var buttons: Dictionary[String, String] = {}
## Label -> the icon its button shows (an AliasButtons.ICONS name); a button with none is not here.
var button_icons: Dictionary[String, String] = {}
## The actions in the order they are tried: action_key() -> {label ("" for none), pattern, commands, on, gag}.
var actions: Dictionary[String, Dictionary] = {}
## The include files this layer names, in order: NAME -> the kind of the file the line stands in ("file" for an
## include file's one file).
var includes: Dictionary[String, String] = {}
## An include file's: the layer that named it, through any include files between ("core", "character:Schu",
## "default"); "" for a profile.
var under: String = ""
## An include file's path, as read.
var path: String = ""

func _init(of_character: String = "") -> void:
	character = of_character
	name = "core" if character.is_empty() else "character:" + character

static func slug(text: String) -> String:
	var out: String = ""
	for c: String in text.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-" or c == "_" else "_"
	return out

## The file of one kind of this layer under `root`.
func path_of(kind: String, root: String = ROOT) -> String:
	return root.path_join(kind + (".txt" if character.is_empty() else "-%s.txt" % slug(character)))

## Copies the starter files of class `class_id` into the Character profile of `to_character` under `root`: for each of
## `kinds` the class has a file for, and the character has none yet (an existing file is never overwritten). A class
## with no starter folder gives nothing. The files written.
static func seed_class(class_id: String, to_character: String, root: String = ROOT, kinds: Array[String] = KINDS, starters: String = CLASS_STARTERS) -> PackedStringArray:
	var written: PackedStringArray = []
	if class_id.is_empty() or to_character.is_empty() or slug(class_id) != class_id or ScriptRun.refuses(root, "InputProfile"):
		return written
	var target := InputProfile.new(to_character)
	for kind: String in kinds:
		var from: String = starters.path_join(class_id).path_join(kind + ".txt")
		var into: String = target.path_of(kind, root)
		if not FileAccess.file_exists(from) or FileAccess.file_exists(into):
			continue
		if not DirAccess.dir_exists_absolute(root):
			DirAccess.make_dir_recursive_absolute(root)
		if AtomicFile.write_text(into, FileAccess.get_file_as_string(from)) != OK:
			continue
		written.append(into)
	return written

func is_empty() -> bool:
	return aliases.is_empty() and bindings.is_empty() and vars.is_empty() and buttons.is_empty() and actions.is_empty()

func clear() -> void:
	aliases.clear()
	bindings.clear()
	vars.clear()
	lists.clear()
	buttons.clear()
	button_icons.clear()
	actions.clear()
	includes.clear()

## Reads the three files; what could not be read or understood, one line each with file and line number. A file
## that is missing is no error. Nothing changes when a file is unreadable (the last good rules stand).
func load_from(root: String = ROOT) -> PackedStringArray:
	var errors: PackedStringArray = []
	var fresh := InputProfile.new(character)
	for kind: String in KINDS:
		var path: String = path_of(kind, root)
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			errors.append("%s: cannot be read (%s)" % [path, error_string(FileAccess.get_open_error())])
			return errors
		errors.append_array(fresh.read_text(file.get_as_text(), path, kind))
	aliases = fresh.aliases
	bindings = fresh.bindings
	vars = fresh.vars
	buttons = fresh.buttons
	button_icons = fresh.button_icons
	actions = fresh.actions
	includes = fresh.includes
	return errors

## Writes the three files (a kind with no entries leaves an empty file, so that a deletion holds). Returns the errors.
func save_to(root: String = ROOT) -> PackedStringArray:
	var errors: PackedStringArray = []
	if ScriptRun.refuses(root, "InputProfile"):
		return PackedStringArray(["%s: a script run may not write the player's rules (FIX.697)" % root])
	if not DirAccess.dir_exists_absolute(root):
		DirAccess.make_dir_recursive_absolute(root)
	for kind: String in KINDS:
		var path: String = path_of(kind, root)
		var written: Error = AtomicFile.write_text(path, text_of(kind))
		if written != OK:
			errors.append("%s: cannot be written (%s)" % [path, error_string(written)])
	return errors

## Takes in the definition lines of a text (#alias, #bind, #var, #button, #action, #gag); others are refused, one line each, "source:N: why".
## `kind`: the file's, where its `#include` lines are kept.
func read_text(text: String, source: String = "", kind: String = "file") -> PackedStringArray:
	var errors: PackedStringArray = []
	var number: int = 0
	for raw: String in text.split("\n"):
		number += 1
		var line: String = raw.strip_edges()
		if line.is_empty() or line == "#" or line.begins_with("# "):
			continue
		var why: String = include(line, kind) if line.begins_with("#include ") or line == "#include" else define(line)
		if not why.is_empty():
			errors.append("%s:%d: %s" % [source, number, why])
	return errors

## An `#include NAME` line into this layer, kept in `kind`'s file: "" when taken, else why not.
func include(line: String, kind: String = "file") -> String:
	var name: String = line.trim_prefix("#include").strip_edges()
	if not ConfigIncludes.valid(name):
		return "#include wants the name of an include file (small letters, digits, - and _): %s" % line
	if not includes.has(name):
		includes[name] = kind
	return ""

## One definition line into this layer: "" when taken, else why not.
func define(line: String) -> String:
	var parts: Array[String] = CommandEngine.split_client(line)
	if parts.is_empty():
		return "not a client command: %s" % line
	if parts[0] == "action" or parts[0] == "gag":
		var action: Dictionary = parse_action(parts[1]) if parts[0] == "action" else parse_gag(parts[1])
		if action.has("error"):
			return str(action["error"])
		actions[action_key(action)] = action
		return ""
	var icon: String = ""
	if parts[0] == "button":
		var split: Array[String] = split_icon(parts[1])
		icon = split[0]
		parts[1] = split[1]
	var assignment: Array[String] = CommandEngine.split_assignment(parts[1])
	match parts[0]:
		"alias":
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0]):
				return "#alias wants name=commands"
			aliases[assignment[0]] = assignment[1]
		"var":
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0]):
				return "#var wants name=value"
			vars[assignment[0]] = assignment[1]
		"list":
			# FEAT.478 slice 2 gives a list its use (`#cycle`); kept now so that the line is not refused.
			if assignment.size() < 2 or not CommandEngine.valid_name(assignment[0].strip_edges()):
				return "#list wants name=option, option ..."
			lists[assignment[0].strip_edges()] = assignment[1].strip_edges()
		"bind":
			if assignment.size() < 2:
				return "#bind wants input=command"
			var key: String = InputBindings.key_of(assignment[0])
			if key.is_empty():
				return "%s is not a key, a mouse button or a click" % assignment[0]
			bindings[key] = assignment[1]
		"button":
			if is_section(assignment[0]) and valid_label(assignment[0]):
				buttons[assignment[0]] = ""
			elif assignment.size() < 2 or not valid_label(assignment[0]) or assignment[1].strip_edges().is_empty():
				return "#button wants label=command (a label of at most %d letters)" % LABEL_LETTERS
			else:
				buttons[assignment[0]] = assignment[1]
				if not icon.is_empty() and icon != NO_ICON:
					button_icons[assignment[0]] = icon
		_:
			return "#%s does not belong in a rules file" % parts[0]
	return ""

## The lines of one kind, sorted, as the files keep them; its `#include` lines first, in their order.
func text_of(kind: String) -> String:
	var head: String = ""
	for named: String in includes:
		if includes[named] == kind or (kind == "aliases" and includes[named] not in KINDS):
			head += "#include %s\n" % named
	return head + _entries_text(kind)

func _entries_text(kind: String) -> String:
	var lines: PackedStringArray = []
	match kind:
		"aliases":
			for alias: String in aliases:
				lines.append("#alias %s=%s" % [alias, aliases[alias]])
		"vars":
			for variable: String in vars:
				lines.append("#var %s=%s" % [variable, vars[variable]])
		"bindings":
			for key: String in bindings:
				lines.append("#bind %s=%s" % [InputBindings.shown_key(key), bindings[key]])
			for named: String in lists:
				lines.append("#list %s=%s" % [named, lists[named]])
		"actions":
			for key: String in actions:
				lines.append(action_line(actions[key]))
			return "\n".join(lines) + ("\n" if not lines.is_empty() else "")
		"buttons":
			# In their order, braced so that a `;` stays the button's.
			for label: String in buttons:
				var icon: String = "-icon %s " % button_icons[label] if button_icons.has(label) and not is_section(label) else ""
				lines.append("#button %s" % label if is_section(label) else "#button %s%s={%s}" % [icon, label, buttons[label]])
			return "\n".join(lines) + ("\n" if not lines.is_empty() else "")
	lines.sort()
	return "\n".join(lines) + ("\n" if not lines.is_empty() else "")

## Everything as one text, for Export: the five kinds under a comment each.
func all_text() -> String:
	return "# Indemma rules: %s\n# aliases\n%s# bindings\n%s# variables\n%s# buttons\n%s# actions\n%s" % [name, text_of("aliases"), text_of("bindings"),
		text_of("vars"), text_of("buttons"), text_of("actions")]

# -- Actions (FEAT.368) ----------------------------------------------------------------------------------------------

## An action's key in `actions`: ">label" for a labelled one, "gag PATTERN" for an unlabelled Gag, the pattern itself
## otherwise (powwow names an unlabelled action by its pattern).
static func action_key(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	if not label.is_empty():
		return ">" + label
	return ("gag " if bool(action.get("gag", false)) else "") + str(action.get("pattern", ""))

## `#action`'s arguments, `[>[+|-]label] PATTERN={COMMANDS}`, as an action; {error} where they are none. The pattern
## ends at the first `=` not escaped (`\=`); the commands lose their enclosing braces.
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
	var compiled: Dictionary = ActionPattern.compile(pattern)
	if not str(compiled["error"]).is_empty():
		return {"error": "#action: %s" % compiled["error"]}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": CommandEngine.unbrace(text.substr(equals + 1).strip_edges()),
		"on": label["on"], "gag": false}

## `#gag`'s arguments, `[>[+|-]label] PATTERN`, as an action that keeps a matching line out of the Log.
static func parse_gag(args: String) -> Dictionary:
	var head: Array = label_of(args.strip_edges())
	if head.size() > 2:
		return {"error": str(head[2])}
	var pattern: String = str(head[1]).strip_edges()
	var compiled: Dictionary = ActionPattern.compile(pattern)
	if not str(compiled["error"]).is_empty():
		return {"error": "#gag: %s" % compiled["error"]}
	var label: Dictionary = head[0]
	return {"label": label["label"], "pattern": pattern, "commands": "", "on": label["on"], "gag": true}

## A leading `>label`, `>+label` or `>-label` taken off: [{label, on}, the rest], a third entry the error where the
## label is no name.
static func label_of(text: String) -> Array:
	if not text.begins_with(">"):
		return [{"label": "", "on": true}, text]
	var space: int = text.find(" ")
	var word: String = text.substr(1) if space < 0 else text.substr(1, space - 1)
	var on: bool = not word.begins_with("-")
	word = word.trim_prefix("+").trim_prefix("-")
	var rest: String = "" if space < 0 else text.substr(space + 1).strip_edges()
	if not CommandEngine.valid_name(word):
		return [{"label": word, "on": on}, rest, "%s is no label (letters, digits, _ . -)" % word]
	return [{"label": word, "on": on}, rest]

## The first `=` of `text` that no `\` escapes, -1 for none.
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

## The line a file keeps for an action.
static func action_line(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	var head: String = "" if label.is_empty() else ">%s%s " % ["" if bool(action.get("on", true)) else "-", label]
	if bool(action.get("gag", false)):
		return "#gag %s%s" % [head, action["pattern"]]
	return "#action %s%s={%s}" % [head, str(action["pattern"]).replace("=", "\\="), action["commands"]]

## A button's label: some text, no "=", braces or ";", at most LABEL_LETTERS long.
static func valid_label(text: String) -> bool:
	var label: String = text.strip_edges()
	return not label.is_empty() and label.length() <= LABEL_LETTERS and label == text \
		and not ("=" in label or "{" in label or "}" in label or ";" in label)

## The word that takes a button's icon away (`#button -icon none label=command`).
const NO_ICON: String = "none"

## A button's text with its icon option taken off the front: [icon, the rest]; ["", text] where there is none. The
## option is `-icon NAME`, before the label (`#button -char -icon flee Flee=f`), so that a line without it reads as
## it always did.
static func split_icon(text: String) -> Array[String]:
	var rest: String = text.strip_edges()
	if not rest.begins_with("-icon "):
		return ["", text]
	rest = rest.trim_prefix("-icon ").strip_edges()
	var space: int = rest.find(" ")
	if space < 0:
		return [rest, ""]
	return [rest.substr(0, space), rest.substr(space + 1).strip_edges()]

## Whether a button's label starts a section: "|rings".
static func is_section(label: String) -> bool:
	return label.begins_with("|")

## Moves a button one place (-1 left, 1 right) within this layer; false where it cannot go.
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
