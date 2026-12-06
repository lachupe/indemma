class_name CommandEngine
extends RefCounted

# Commands, Aliases, variables and the Client commands that manage them (CONTEXT.md: Command, Alias, Client command;
# the user's design of 2026-10-15 in docs/tasks/play-readiness/spec.md "Input"; task 9.7). Pure: what a Command
# finally does reaches the game through the callables and handlers the runner (src/runtime/app/command_runner.gd) gives it,
# so the language is tested without an explorer.
#
#   ;            separates Commands: `kill orc;bash`. A `\;` is a plain semicolon; `{...}` keeps its semicolons
#                (`#alias pre={#var a=1;get $a}`), the braces dropped where they enclose a whole definition.
#   Alias        `#alias tt=tell $target $0`: the first word of a Command, when it names an Alias, is replaced by its
#                body, with $0 the rest of the line and $1, $2 ... its words. Aliases may call Aliases, MAX_DEPTH deep.
#   $name        a variable: what a click carried ($mob, $player, $item, $door, $room), the player's own (#var), else
#                the game's ($follower, $me). ${name} where a letter follows; $$ is a dollar sign. In an Alias or a
#                Binding an unknown variable stops the Command with a notice; a typed line keeps it as written.
#   $gmcp.…      read-only game data (FEAT.369, ADR 0162): `$gmcp.<Package>.<field>`, what MUME's GMCP or MMapper sent
#   $map.…       (GmcpValues), and `$map.door.<dir>`, the local map's word for a door (MapDoorWord); bare `$map.door`
#                the word of the room's first secret door, else `exit`, and `$door` reads it until the player sets
#                one (FEAT.400, ADR 0164). Never written by
#                #var; one that is unknown reads empty with a notice. A dotted name runs while a letter follows each dot
#                (`$gmcp.Char.Vitals.hp.` ends at hp); braces for a dash: `${gmcp.Char.StatusVars.next-level-xp}`.
#   ${a.$1}      a name in braces may hold variables, filled first (FEAT.400): `${map.door.$1}` with $1 = w is
#                `$map.door.w`, so an alias or a key with a direction argument reads that door's word.
#   #command     a Client command, never sent to MUME. The built-ins below; the game adds its own (handle()).
#                `#print TEXT` is Powwow's #print for plain text (FEAT.38): a notice line, variables filled in.
#   Action       `#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1` (FEAT.368, powwow's syntax: ActionPattern): a line
#                of MUME's that matches runs the commands, $0 the line and $1..$9 what the pattern took. `#gag PATTERN` is
#                an action that keeps the line out of the Log (gags_entry()); the Transcript keeps every line. An action
#                may send to MUME (ADR 0156: the player's own; keeping within MUME's rules is the player's call). It never
#                hears the player's own commands echoed, nor a line heard while a command runs (what that command
#                produced); one that fires more than FIRE_LIMIT times in FIRE_WINDOW_S is switched off for the session.
#
# Values are substituted as data, after the line is split: a variable holding `;` adds no Command. Expansion is
# bounded by MAX_DEPTH, MAX_COMMANDS and MAX_TEXT per invocation. Rules typed with #alias/#bind/#var go to the Core
# profile, or with -char to the Character profile of whoever is played (Character entries win).

## Says something to the player: a notice line, `bad` for an error.
signal said(text: String, bad: bool)
## The rules changed ("aliases", "bindings", "vars", "buttons", "actions"): the runner lays the keys again and saves.
signal changed(kind: String, layer: InputProfile)

const MAX_DEPTH: int = 16
const MAX_COMMANDS: int = 64
const MAX_TEXT: int = 65536
## An action firing more often than this within FIRE_WINDOW_S is switched off for the session (a loop through MUME:
## its command's reply matching it again).
const FIRE_LIMIT: int = 10
const FIRE_WINDOW_S: float = 2.0
## The player's commands kept to tell their echo from MUME's lines.
const ECHO_KEPT: int = 8
## The Client commands whose arguments are kept as written: what they hold runs later, with its own arguments.
## The Gags' rules use $, braces and * of their own (FEAT.34).
## The roots of the read-only names (FEAT.369): what the game sends, and the client's local map.
const READ_ONLY_ROOTS: PackedStringArray = ["gmcp", "map"]
const RAW: Array[String] = ["alias", "bind", "list", "prompt", "send", "unalias", "unbind", "gag", "ungag", "button", "unbutton", "slot",
	"action", "unaction"]
const BUILT_INS: Dictionary[String, String] = {
	"alias": "#alias [-char] name=commands · #alias lists them",
	"unalias": "#unalias [-char] name",
	"var": "#var name=value (this session) · #var -core|-char name=value (also its starting value) · #var lists them",
	"unvar": "#unvar [-core|-char] name",
	"bind": "#bind [-char] [context:]input=command · contexts: dialog, text, play, global · press:KEY, release:KEY, hold:KEY:"
		+ " when it runs (none: on press; on release when a combo names the key) · W+E: both keys, run once all are up · #bind lists them",
	"unbind": "#unbind [-char] [context:]input",
	"list": "#list [-char] name=option, option ...: the options a key's #cycle NAME steps through (view, mood, cast,"
		+ " alert belong to their settings) · #list lists them",
	"button": "#button [-char] [-icon NAME] label=command: a button, moved onto the action bar's free cells once (-icon none: no icon) · #button |name: a section · #button lists them",
	"unbutton": "#unbutton [-char] label",
	"print": "#print TEXT: a line for the player alone, its variables filled in (#print --[ Cloak: $cloak); never sent",
	"action": "#action [-char] [>label] PATTERN={COMMANDS}: run COMMANDS when a line of MUME's matches"
		+ " ($1..$9 one word, &1..&9 any text, ^ at the start; $0 the line) · #action +label / -label: on, off · #action lists them",
	"unaction": "#unaction [-char] label|PATTERN",
	"gag": "#gag [-char] [>label] PATTERN: lines that match are kept out of the Log (the Transcript keeps them) · #gag lists them",
	"ungag": "#ungag [-char] label|PATTERN|N (N from #gag's list)",
	"help": "#help [GROUP]: the client commands, a group a page",
	"include": "#include [-char] NAME: the include file NAME (include/NAME.txt in the rules folder, else a shipped one: aza, gear, doors)"
		+ " laid under the profile, whose own entries win · #include lists the files laid, lowest first",
	"uninclude": "#uninclude [-char] NAME",
}

# The layers: setting one forgets the built actions (PERF.49: _actions_built()).
var core := InputProfile.new():
	set(value):
		core = value
		rules_edited()
var character := InputProfile.new(""):
	set(value):
		character = value
		rules_edited()
## The include files the Core and the Character profile name (FEAT.394), each laid just under its profile: restack().
var core_included: Array[InputProfile] = []:
	set(value):
		core_included = value
		rules_edited()
var character_included: Array[InputProfile] = []:
	set(value):
		character_included = value
		rules_edited()
## Finds and reads the include files; its root is the rules folder (the runner sets it).
var includes := ConfigIncludes.new(ScriptRun.players(InputProfile.ROOT))
## The shipped binding layers under Core (InputBindings.shipped()): the default file, the preset's.
var shipped: Array[InputProfile] = []:
	set(value):
		shipped = value
		rules_edited()
## The game's Client commands by group (Things, Moving, Camera, Windows, Text, Rules, Slots, Developer) and the
## short label a menu shows for each: CommandRunner.add() fills them.
var groups: Dictionary[String, String] = {}
var labels: Dictionary[String, String] = {}
## Why a binding may not be, "" when it may: Callable(key: String, command: String) -> String (InputBindings.refusal()).
var check_bind: Callable = Callable()
## The variables of this session: the starting values, then what #var and the Commands set.
var vars: Dictionary[String, String] = {}
## Sends one Command's text on (to MUME, or the explorer's own bare-word commands): Callable(text: String).
var send: Callable = Callable()
## The game's variables: Callable(name: String) -> Variant, a String for one it knows, null otherwise.
var game_var: Callable = Callable()
## The game's Client commands: name -> Callable(args: String, context: Dictionary).
var handlers: Dictionary[String, Callable] = {}
## Their one-line help, for #help.
var help: Dictionary[String, String] = {}

var _commands: int = 0
var _text: int = 0
var _stopped: bool = false
## How deep runs are nested now: a line heard meanwhile is what a running command produced, and no action hears it.
var _running: int = 0
## Seconds, for the fire bound; a test sets it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## An action's key -> the times it fired within FIRE_WINDOW_S.
var _fired: Dictionary[String, PackedFloat64Array] = {}
## The keys of actions switched off by the fire bound this session.
var _tripped: Dictionary[String, bool] = {}
## The player's last commands sent (ECHO_KEPT): a heard line that is one of them is its echo.
var _sent_recent: PackedStringArray = []
## A line of MUME's in progress (hear_output(): text after its last newline).
var _partial: String = ""
## Each action's pattern compiled, by pattern text.
var _patterns: Dictionary[String, Dictionary] = {}
## The Gags' hits this session, for #gag's list: key -> count.
var gag_hits: Dictionary[String, int] = {}
## The effective actions, built once per change of the rules (PERF.49; _actions_built(), the one builder): every line
## heard (hear()) and every Log entry (gag_of()) reads them, so a line never walks the layers nor copies an action.
## Forgotten by rules_edited(): the `changed` signal, a layer set, restack().
var _built: Array[Dictionary] = []
## Of those, the ones that are on, with their compiled pattern: [action, compiled] for hear() and for gag_of().
var _heard_by: Array[Array] = []
var _gagged_by: Array[Array] = []
var _fresh: bool = false
## How many times the effective actions were built (a test counts them: once per change, never per line).
var actions_builds: int = 0

func _init() -> void:
	changed.connect(func(_kind: String, _layer: InputProfile) -> void: rules_edited())

# -- Parsing -------------------------------------------------------------------------------------------------------

## "#alias tt=tell $0" -> ["alias", "tt=tell $0"]; [] when the line is no Client command.
static func split_client(line: String) -> Array[String]:
	var text: String = line.strip_edges()
	if not text.begins_with("#") or text.length() < 2:
		return []
	var space: int = text.find(" ")
	var word: String = (text.substr(1) if space < 0 else text.substr(1, space - 1)).to_lower()
	if word.is_empty() or not valid_name(word):
		return []
	return [word, "" if space < 0 else text.substr(space + 1).strip_edges()]

## "name=value" -> [name, value] (value without enclosing braces); [name] when there is no "=".
static func split_assignment(text: String) -> Array[String]:
	var equals: int = text.find("=")
	if equals < 0:
		return [text.strip_edges()]
	return [text.substr(0, equals).strip_edges(), unbrace(text.substr(equals + 1).strip_edges())]

static func unbrace(text: String) -> String:
	if text.begins_with("{") and text.ends_with("}") and matching_brace(text, 0) == text.length() - 1:
		return text.substr(1, text.length() - 2)
	return text

static func arguments(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var at: int = 0
	while at < text.length():
		if text[at] == " " or text[at] == "\t":
			at += 1
			continue
		if text[at] == "{":
			var close: int = matching_brace(text, at)
			if close < 0:
				out.append(text.substr(at + 1).strip_edges())
				break
			out.append(text.substr(at + 1, close - at - 1).strip_edges())
			at = close + 1
			continue
		var end: int = at
		while end < text.length() and text[end] != " " and text[end] != "\t" and text[end] != "{":
			end += 1
		out.append(text.substr(at, end - at))
		at = end
	return out

static func matching_brace(text: String, at: int) -> int:
	var depth: int = 0
	var i: int = at
	while i < text.length():
		var c: String = text[i]
		if c == "\\":
			i += 2
			continue
		if c == "{":
			depth += 1
		elif c == "}":
			depth -= 1
			if depth == 0:
				return i
		i += 1
	return -1

static func valid_name(text: String) -> bool:
	if text.is_empty():
		return false
	for c: String in text:
		if not ((c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "_" or c == "." or c == "-"):
			return false
	return not (text[0] >= "0" and text[0] <= "9")

## A line split into its Commands at the top-level semicolons: not inside braces, not escaped. The escapes of `;`
## are undone here; braces stay for the Client command that reads them.
static func split_commands(line: String) -> PackedStringArray:
	var parts: PackedStringArray = []
	var current: String = ""
	var depth: int = 0
	var i: int = 0
	while i < line.length():
		var c: String = line[i]
		if c == "\\" and i + 1 < line.length() and line[i + 1] in [";", "{", "}", "\\"]:
			current += line[i + 1] if depth == 0 else c + line[i + 1]
			i += 2
			continue
		if c == "{":
			depth += 1
		elif c == "}" and depth > 0:
			depth -= 1
		if c == ";" and depth == 0:
			parts.append(current)
			current = ""
		else:
			current += c
		i += 1
	parts.append(current)
	return parts

## The words of an Alias's argument, for $1, $2 ...
static func words_of(text: String) -> PackedStringArray:
	return text.strip_edges().split(" ", false)

# -- Rules ---------------------------------------------------------------------------------------------------------

## The Alias of that name, from the top-most layer that has one; "" for none.
func alias_of(name: String) -> String:
	var layered: Array[InputProfile] = layers()
	for at: int in range(layered.size() - 1, -1, -1):
		if layered[at].aliases.has(name):
			return layered[at].aliases[name]
	return ""

func has_alias(name: String) -> bool:
	return layers().any(func(layer: InputProfile) -> bool: return layer.aliases.has(name))

## Every Alias in effect: name -> [body, layer name].
func effective_aliases() -> Dictionary:
	var out: Dictionary = {}
	for layer: InputProfile in layers():
		for name: String in layer.aliases:
			out[name] = [layer.aliases[name], layer.name]
	return out

## Every alias button in effect, in its order: [label, command, layer name, icon] (a section "|name" with no command;
## icon "" for none).
## Per character with the Core as fallback (FEAT.46, FEAT.38's decision): a Character profile with buttons of its
## own shows those alone, else the Core profile's stand, else the shipped ones. A profile's buttons are its include
## files' (in their order) and then its own (FEAT.394).
func effective_buttons() -> Array[Array]:
	var out: Array[Array] = []
	for group: Array in [character_included + [character], core_included + [core], shipped]:
		for layer: Variant in group:
			for label: String in layer.buttons:
				out.append([label, layer.buttons[label], layer.name, (layer as InputProfile).button_icons.get(label, "")])
		if not out.is_empty():
			return out
	return out

## Every binding in effect: key -> [command, origin]; origin the layer's name ("default", "preset:NAME", "include:NAME",
## "core", the character's). An unbound entry ("") stays, so that it hides what is under it.
func effective_bindings() -> Dictionary:
	var out: Dictionary = {}
	for layer: InputProfile in layers():
		for key: String in layer.bindings:
			out[key] = [layer.bindings[key], layer.name]
	return out

## Every layer, lowest first: the shipped ones (the default folder, the preset's, with their includes), the Core's
## include files, Core, the Character's include files, Character (FEAT.394: a later file wins).
func layers() -> Array[InputProfile]:
	var all: Array[InputProfile] = []
	all.append_array(shipped)
	all.append_array(own_layers())
	return all

## The player's layers, lowest first: the Core's include files, Core, the Character's include files, Character.
func own_layers() -> Array[InputProfile]:
	var all: Array[InputProfile] = []
	all.append_array(core_included)
	all.append(core)
	all.append_array(character_included)
	all.append(character)
	return all

## The include files of the Core and the Character profile read again (ConfigIncludes, rooted at `includes.root`); a
## file the shipped layers laid already is not laid twice. Returns the notices: a cycle, a missing file, a bad line.
func restack() -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for layer: InputProfile in shipped:
		if layer.name.begins_with("include:"):
			seen[layer.name.trim_prefix("include:")] = true
	includes.notices = []
	core_included = includes.included_by(core, seen)
	character_included = includes.included_by(character, seen)
	return includes.notices

## The files laid, lowest first, as #include and #help list them: "name (path)", an include file with who named it.
func files_text() -> PackedStringArray:
	var lines: PackedStringArray = []
	for layer: InputProfile in layers():
		var where: String = layer.path if not layer.path.is_empty() else ""
		if layer == core or layer == character:
			where = layer.path_of("aliases", includes.root if not includes.root.is_empty() else InputProfile.ROOT).get_base_dir() \
				+ "/" + ("*.txt" if layer == core else "*-%s.txt" % InputProfile.slug(layer.character))
			if layer == character and layer.character.is_empty():
				continue
		elif layer.name == "default":
			where = InputBindings.DEFAULT_DIR
		elif layer.name.begins_with("preset:"):
			where = InputBindings.PRESETS_DIR.path_join(layer.name.trim_prefix("preset:") + ".txt")
		lines.append("%s (%s%s)" % [layer.name, where, ", named by " + layer.under if not layer.under.is_empty() else ""])
	return lines

## The Command bound to an input in one context, "" for none (or unbound).
func binding(context: String, input: String) -> String:
	var key: String = context + "|" + input
	var layered: Array[InputProfile] = layers()
	layered.reverse()
	for layer: InputProfile in layered:
		if layer.bindings.has(key):
			return layer.bindings[key]
	return ""

## The session's variables from the profiles' starting values; what #var set this session is kept unless `fresh`.
func start_vars(fresh: bool = false) -> void:
	var before: Dictionary[String, String] = {}
	if not fresh:
		before.assign(vars)
	vars.clear()
	for layer: InputProfile in layers():
		for name: String in layer.vars:
			vars[name] = layer.vars[name]
	for name: String in before:
		vars[name] = before[name]

# -- Running -------------------------------------------------------------------------------------------------------

## A line typed on the command line (not a pass phrase, which never comes here). An empty line is sent as one: MUME
## answers it with a prompt.
func run_typed(line: String) -> void:
	var saved: Array = _enter()
	if line.strip_edges().is_empty():
		_send(line)
	else:
		_run_line(line, {}, 0, false)
	_leave(saved)

## A Command from a Binding, a button or a Prompted binding's field: `context` carries what a click was on
## ({"mob": "2.orc", ...}) and the arguments ({"0": "all of it"}).
func run(line: String, context: Dictionary = {}) -> void:
	var saved: Array = _enter()
	_run_line(line, context, 0, true)
	_leave(saved)

func _begin() -> void:
	_commands = 0
	_text = 0
	_stopped = false

## A run begins with bounds of its own; an outer run's (a line heard while one ran) are kept and given back by _leave().
func _enter() -> Array:
	var saved: Array = [_commands, _text, _stopped]
	_running += 1
	_begin()
	return saved

## At the top the run's own state stays, for stopped() to read.
func _leave(saved: Array) -> void:
	_running -= 1
	if _running == 0:
		return
	_commands = saved[0]
	_text = saved[1]
	_stopped = saved[2]

func _run_line(line: String, context: Dictionary, depth: int, strict: bool) -> void:
	for part: String in split_commands(line):
		if _stopped:
			return
		_run_one(part.strip_edges(), context, depth, strict)

func _run_one(part: String, context: Dictionary, depth: int, strict: bool) -> void:
	if part.is_empty():
		return
	_commands += 1
	if _commands > MAX_COMMANDS:
		_fail("More than %d commands from one line: stopped." % MAX_COMMANDS)
		return
	var client: Array[String] = split_client(part)
	if not client.is_empty():
		var args: String = client[1]
		if client[0] not in RAW:
			args = substitute(args, context, strict)
			if _stopped:
				return
		client_command(client[0], args, context)
		return
	var space: int = part.find(" ")
	var word: String = part if space < 0 else part.substr(0, space)
	if has_alias(word):
		if depth >= MAX_DEPTH:
			_fail("Alias %s: more than %d aliases deep (does it call itself?)." % [word, MAX_DEPTH])
			return
		var rest: String = "" if space < 0 else part.substr(space + 1).strip_edges()
		# The rest of the line is the Alias's argument, already substituted where it was written; it is data now.
		var inner: Dictionary = context.duplicate()
		inner["0"] = substitute(rest, context, strict)
		if _stopped:
			return
		var words: PackedStringArray = words_of(str(inner["0"]))
		for n: int in range(1, 10):
			inner[str(n)] = words[n - 1] if n <= words.size() else ""
		_run_line(alias_of(word), inner, depth + 1, true)
		return
	var text: String = substitute(part, context, strict)
	if not _stopped:
		_send(text)

func _send(text: String) -> void:
	_text += text.length()
	if _text > MAX_TEXT:
		_fail("More than %d characters from one line: stopped." % MAX_TEXT)
		return
	_sent_recent.append(text.strip_edges())
	if _sent_recent.size() > ECHO_KEPT:
		_sent_recent.remove_at(0)
	if send.is_valid():
		send.call(text)

func _fail(text: String) -> void:
	_stopped = true
	said.emit(text, true)

## Whether the rest of this invocation was stopped by an error.
func stopped() -> bool:
	return _stopped

## The variables of `text` filled in: $0-$9 from `context`, then a click's things, the player's own and the game's.
## `strict`: an unknown variable stops the invocation with a notice; otherwise it stays as written.
func substitute(text: String, context: Dictionary, strict: bool) -> String:
	if not "$" in text:
		return text
	var out: String = ""
	var i: int = 0
	while i < text.length():
		var c: String = text[i]
		if c != "$" or i + 1 >= text.length():
			out += c
			i += 1
			continue
		if text[i + 1] == "$":
			out += "$"
			i += 2
			continue
		var found: Array = variable_at(text, i)
		var name: String = found[0]
		var end: int = found[1]
		if name.is_empty():
			out += c
			i += 1
			continue
		# A name inside braces may hold variables of its own (FEAT.400: `${map.door.$1}`): they are filled first.
		if "$" in name:
			name = substitute(name, context, strict)
			if _stopped:
				return ""
		var value: Variant = value_of(name, context)
		if value == null and read_only(name):
			said.emit("$%s is not known: read as empty." % name, false)
			value = ""
		if value == null:
			if strict:
				_fail("$%s is not set." % name)
				return ""
			out += text.substr(i, end - i)
		else:
			out += str(value)
		i = end
	return out

## The variable whose `$` stands at `at` in `text`: [its name, the index after it]; ["", at + 1] where none is named
## there (a lone `$`, an unclosed `${`). `$$` is no variable: the caller reads it first. Braces read to their matching
## one, so a name may hold variables (`${map.door.$1}`, `${map.door.${way}}`), which substitute() fills first.
static func variable_at(text: String, at: int) -> Array:
	if at + 1 >= text.length():
		return ["", at + 1]
	var next: String = text[at + 1]
	if next == "{":
		var close: int = matching_brace(text, at + 1)
		return ["", at + 1] if close < 0 else [text.substr(at + 2, close - at - 2), close + 1]
	if next >= "0" and next <= "9":
		return [next, at + 2]
	var end: int = _word_end(text, at + 1)
	if text.substr(at + 1, end - at - 1) in READ_ONLY_ROOTS:
		while end + 1 < text.length() and text[end] == "." and _word_end(text, end + 1) > end + 1:
			end = _word_end(text, end + 1)
	return [text.substr(at + 1, end - at - 1), end]

## Where a run of name characters (letters, digits, _) that begins at `from` ends.
static func _word_end(text: String, from: int) -> int:
	var end: int = from
	while end < text.length() and (text[end] == "_" or (text[end] >= "a" and text[end] <= "z") \
			or (text[end] >= "A" and text[end] <= "Z") or (text[end] >= "0" and text[end] <= "9")):
		end += 1
	return end

## Whether `name` is read-only game data ($gmcp.…, $map.…): never set by #var, empty with a notice where unknown.
static func read_only(name: String) -> bool:
	for root: String in READ_ONLY_ROOTS:
		if name == root or name.begins_with(root + "."):
			return true
	return false

## The named variables of `text` (not $0-$9), in order, each once.
static func variables_in(text: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var i: int = 0
	while i < text.length():
		if text[i] != "$" or i + 1 >= text.length():
			i += 1
			continue
		if text[i + 1] == "$":
			i += 2
			continue
		var at: Array = variable_at(text, i)
		var name: String = at[0]
		if "$" in name:
			# A name built from variables (`${map.door.$1}`): what it reads is its inner ones.
			for inner: String in variables_in(name):
				if inner not in found:
					found.append(inner)
		elif not name.is_empty() and not (name.length() == 1 and name >= "0" and name <= "9") and name not in found:
			found.append(name)
		i = at[1]
	return found

## The variables a Command reads as it runs (FEAT.60 decision 6, an action bar cell's click): those of its own parts
## and of the Aliases it calls, MAX_DEPTH deep; not $0-$9, not the arguments of a Client command that keeps them as
## written (#alias, #prompt ...: they are read later), not one an earlier `#var NAME=...` of the line sets.
func variables_of(line: String, depth: int = 0, set_before: PackedStringArray = []) -> PackedStringArray:
	var found: PackedStringArray = []
	var assigned: PackedStringArray = set_before.duplicate()
	for raw_part: String in split_commands(line):
		var part: String = raw_part.strip_edges()
		var reads: PackedStringArray = []
		var client: Array[String] = split_client(part)
		if not client.is_empty():
			if client[0] in RAW:
				continue
			reads = variables_in(client[1])
			if client[0] == "var":
				var assignment: Array[String] = split_assignment(client[1])
				if assignment.size() > 1:
					reads = variables_in(assignment[1])
					var target: PackedStringArray = words_of(assignment[0])
					if not target.is_empty():
						assigned.append(target[-1])
		else:
			var space: int = part.find(" ")
			var word: String = part if space < 0 else part.substr(0, space)
			if has_alias(word) and depth < MAX_DEPTH:
				reads = variables_in("" if space < 0 else part.substr(space + 1))
				reads.append_array(variables_of(alias_of(word), depth + 1, assigned))
			else:
				reads = variables_in(part)
		for name: String in reads:
			if name not in found and name not in assigned:
				found.append(name)
	return found

## A variable's value: the invocation's own ($0-$9, a click's things), the player's (#var), the game's; null when
## none knows it. $0-$9 outside an Alias or a prompt are empty.
func value_of(name: String, context: Dictionary) -> Variant:
	if read_only(name):
		var data: Variant = game_var.call(name) if game_var.is_valid() else null
		return str(data) if data != null else null
	if context.has(name):
		return str(context[name])
	if name.length() == 1 and name >= "0" and name <= "9":
		return ""
	if vars.has(name):
		return vars[name]
	# The current door before the player picks one is the map's bare word (FEAT.400): a door line never stops.
	if name == "door":
		var bare: Variant = value_of("map.door", context)
		return bare if bare != null else "exit"
	if game_var.is_valid():
		var game: Variant = game_var.call(name)
		if game != null:
			return str(game)
	return null

# -- Client commands -----------------------------------------------------------------------------------------------

func client_command(name: String, args: String, context: Dictionary) -> void:
	match name:
		"alias": _alias(args)
		"unalias": _unalias(args)
		"var": _var(args, context)
		"unvar": _unvar(args)
		"bind": _bind(args)
		"unbind": _unbind(args)
		"list": _list(args)
		"button": _button(args)
		"unbutton": _unbutton(args)
		"print": said.emit(args, false)
		"help": _help(args)
		"include": _include(args, true)
		"uninclude": _include(args, false)
		"action": _action(args)
		"unaction": _unaction(args, false)
		"gag": _gag(args)
		"ungag": _unaction(args, true)
		_:
			if handlers.has(name):
				handlers[name].call(args, context)
			else:
				_fail("#%s is no client command (#help lists them)." % name)

## Takes "-char " or "-core " off the front: [layer or null for the default, the rest].
## #list: the lists in effect, or one written into the layer (FEAT.478: `#cycle NAME` steps through it).
func _list(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var parts: Array[String] = split_assignment(picked[1])
	var named: String = parts[0].strip_edges().to_lower()
	if named.is_empty():
		var lines: PackedStringArray = []
		var all: Dictionary = {}
		for each: InputProfile in layers():
			for list_name: String in each.lists:
				all[list_name] = "%s=%s (%s)" % [list_name, each.lists[list_name], each.name]
		for list_name: String in all:
			lines.append(str(all[list_name]))
		lines.sort()
		said.emit("Lists (#cycle NAME on a key): " + ("none" if lines.is_empty() else "\n".join(lines)), false)
		return
	if not valid_name(named) or parts.size() < 2 or InputBindings.list_options(parts[1]).size() < 2:
		_fail("#list wants name=option, option ... (two options or more).")
		return
	layer.lists[named] = ", ".join(InputBindings.list_options(parts[1]))
	said.emit("#list %s=%s (%s)." % [named, layer.lists[named], layer.name], false)
	changed.emit("bindings", layer)

func _layer_option(args: String, default_core: bool = true) -> Array:
	var text: String = args.strip_edges()
	if text.begins_with("-char"):
		if character.character.is_empty():
			_fail("No character is played: -char has no profile to go to.")
			return [null, ""]
		return [character, text.trim_prefix("-char").strip_edges()]
	if text.begins_with("-core"):
		return [core, text.trim_prefix("-core").strip_edges()]
	return [core if default_core else null, text]

func _alias(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var parts: Array[String] = split_assignment(picked[1])
	if parts[0].is_empty():
		var all: Dictionary = effective_aliases()
		var lines: PackedStringArray = []
		for alias: String in all:
			lines.append("%s=%s (%s)" % [alias, all[alias][0], all[alias][1]])
		lines.sort()
		said.emit("Aliases: " + ("none" if lines.is_empty() else "\n".join(lines)), false)
		return
	if not valid_name(parts[0]):
		_fail("#alias: %s is no name (letters, digits, _ . -)." % parts[0])
		return
	if parts.size() < 2:
		said.emit("%s=%s" % [parts[0], alias_of(parts[0])] if has_alias(parts[0]) else "No alias %s." % parts[0], false)
		return
	layer.aliases[parts[0]] = parts[1]
	said.emit("Alias %s=%s (%s)." % [parts[0], parts[1], layer.name], false)
	changed.emit("aliases", layer)

func _unalias(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var name: String = str(picked[1])
	var layer: InputProfile = picked[0] if picked[0] != null else (character if character.aliases.has(name) else core)
	if not layer.aliases.has(name):
		_fail("#unalias: no alias %s in %s." % [name, layer.name])
		return
	layer.aliases.erase(name)
	said.emit("Alias %s removed (%s)." % [name, layer.name], false)
	changed.emit("aliases", layer)

func _var(args: String, context: Dictionary = {}) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var parts: Array[String] = split_assignment(picked[1])
	if parts[0].is_empty():
		var lines: PackedStringArray = []
		for name: String in vars:
			lines.append("%s=%s" % [name, vars[name]])
		lines.sort()
		said.emit("Variables: " + ("none" if lines.is_empty() else " · ".join(lines)), false)
		return
	if not valid_name(parts[0]):
		_fail("#var: %s is no name." % parts[0])
		return
	if read_only(parts[0]) and parts.size() > 1:
		_fail("#var: $%s is the game's, read-only." % parts[0])
		return
	if parts.size() < 2:
		var known: Variant = value_of(parts[0], {})
		said.emit("$%s=%s" % [parts[0], known] if known != null else "$%s is not set." % parts[0], false)
		return
	set_var(parts[0], parts[1], context)
	if picked[0] != null:
		(picked[0] as InputProfile).vars[parts[0]] = parts[1]
		changed.emit("vars", picked[0])

## Hook: the runner listens for variables the game reads back (target): Callable(name, value, context), the
## context of the invocation that set it (what a click was on).
var var_set: Callable = Callable()

func set_var(name: String, value: String, context: Dictionary = {}) -> void:
	if read_only(name):
		return
	vars[name] = value
	if var_set.is_valid():
		var_set.call(name, value, context)

func _unvar(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var name: String = str(picked[1])
	var layer: InputProfile = picked[0]
	if not vars.has(name) and (layer == null or not layer.vars.has(name)):
		_fail("#unvar: $%s is not set." % name)
		return
	vars.erase(name)
	if layer != null and layer.vars.erase(name):
		changed.emit("vars", layer)

func _bind(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var parts: Array[String] = split_assignment(picked[1])
	if parts[0].is_empty():
		var all: Dictionary = effective_bindings()
		var lines: PackedStringArray = []
		for key: String in all:
			if not str(all[key][0]).is_empty():
				lines.append("%s=%s (%s)" % [InputBindings.shown_key(key), all[key][0], all[key][1]])
		lines.sort()
		said.emit("Bindings (Settings › Keys and aliases): " + ("none" if lines.is_empty() else "\n".join(lines)), false)
		return
	var key: String = InputBindings.key_of(parts[0])
	if key.is_empty():
		_fail("#bind: %s is not a key, a mouse button or a click." % parts[0])
		return
	if parts.size() < 2:
		var shown: String = binding(key.get_slice("|", 0), key.substr(key.find("|") + 1))
		said.emit("%s=%s" % [InputBindings.shown_key(key), shown] if not shown.is_empty() else "%s is bound to nothing here." % InputBindings.shown_key(key), false)
		return
	if check_bind.is_valid():
		var why: String = str(check_bind.call(key, parts[1]))
		if not why.is_empty():
			_fail("#bind: %s." % why)
			return
	if parts[1].strip_edges().begins_with("#") and groups.get(InputBindings.first_word(parts[1]).trim_prefix("#"), "") == "Developer" \
			and developer.is_valid() and not developer.call():
		_fail("#bind: %s is a developer command; tick Settings › Data and logs › Developer menu first." % InputBindings.first_word(parts[1]))
		return
	var held: String = binding(key.get_slice("|", 0), key.substr(key.find("|") + 1))
	layer.bindings[key] = parts[1]
	var took: String = " (it was %s)" % held if not held.is_empty() and held != parts[1] and not parts[1].is_empty() else ""
	said.emit(("%s=%s (%s)%s." % [InputBindings.shown_key(key), parts[1], layer.name, took]) if not parts[1].is_empty()
		else "%s unbound (%s)." % [InputBindings.shown_key(key), layer.name], false)
	changed.emit("bindings", layer)

## #unbind takes the layer's own entry away; where something under it would still answer, an unbound entry stands in
## its place, so that the input then does nothing.
## Whether developer commands may be bound now: Callable() -> bool (the Developer menu's switch).
var developer: Callable = func() -> bool: return true

func _unbind(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var key: String = InputBindings.key_of(str(picked[1]))
	if key.is_empty():
		_fail("#unbind: %s is not a key, a mouse button or a click." % picked[1])
		return
	layer.bindings.erase(key)
	var context: String = key.get_slice("|", 0)
	var input: String = key.substr(key.find("|") + 1)
	var below: bool = not binding(context, input).is_empty()
	if below:
		layer.bindings[key] = ""
	said.emit("%s unbound (%s)." % [InputBindings.shown_key(key), layer.name], false)
	changed.emit("bindings", layer)

## The binding of `key` ("play|F5") back to what the layers under the player's say (the shipped files, a preset, an
## include file): the Core's and the Character's own entry for it taken away (the keys window's Reset to shipped).
func reset_binding(key: String) -> void:
	for layer: InputProfile in [core, character]:
		if layer.bindings.erase(key):
			said.emit("%s back to %s (%s)." % [InputBindings.shown_key(key), "shipped", layer.name], false)
			changed.emit("bindings", layer)

## A Client command run with its arguments as given, not split at `;` and not substituted: a Prompted field's text
## for a definition (`#prompt button: #button $0`, the alias row's "Add a button…").
func run_client(name: String, args: String, context: Dictionary = {}) -> void:
	var saved: Array = _enter()
	_commands = 1
	client_command(name, args, context)
	_leave(saved)

func _button(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	# An icon before the label (`-icon flee`); none given keeps the button's, "none" takes it away.
	var split: Array[String] = InputProfile.split_icon(picked[1])
	var icon: String = split[0]
	var parts: Array[String] = split_assignment(split[1])
	if parts[0].is_empty():
		var lines: PackedStringArray = []
		for button: Array in effective_buttons():
			lines.append("%s=%s (%s%s)" % [button[0], button[1], button[2], ", icon " + str(button[3]) if not str(button[3]).is_empty() else ""])
		said.emit("Buttons: " + ("none" if lines.is_empty() else "\n".join(lines)), false)
		return
	if not InputProfile.valid_label(parts[0]):
		_fail("#button: %s is no label (at most %d letters, no = ; or braces)." % [parts[0], InputProfile.LABEL_LETTERS])
		return
	if InputProfile.is_section(parts[0]):
		parts = [parts[0], ""]
	elif parts.size() < 2 or parts[1].strip_edges().is_empty():
		_fail("#button wants label=command, or |name for a section (#unbutton takes one away).")
		return
	layer.buttons[parts[0]] = parts[1]
	if icon == InputProfile.NO_ICON or InputProfile.is_section(parts[0]):
		layer.button_icons.erase(parts[0])
	elif not icon.is_empty():
		layer.button_icons[parts[0]] = icon
	said.emit("Button %s=%s (%s%s)." % [parts[0], parts[1], layer.name,
		", icon " + layer.button_icons[parts[0]] if layer.button_icons.has(parts[0]) else ""], false)
	changed.emit("buttons", layer)

func _unbutton(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var label: String = str(picked[1])
	var layer: InputProfile = picked[0] if picked[0] != null else (character if character.buttons.has(label) else core)
	if not layer.buttons.has(label):
		_fail("#unbutton: no button %s in %s." % [label, layer.name])
		return
	layer.buttons.erase(label)
	layer.button_icons.erase(label)
	said.emit("Button %s removed (%s)." % [label, layer.name], false)
	changed.emit("buttons", layer)

## #include / #uninclude: an include line added to or taken from a profile (kept in its aliases file); alone, the files.
func _include(args: String, adding: bool) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var name: String = str(picked[1]).strip_edges()
	if name.is_empty() and adding:
		said.emit("Files laid, lowest first (a later one wins):\n" + "\n".join(files_text()), false)
		return
	if not ConfigIncludes.valid(name):
		_fail("#%s: %s is no include file's name (small letters, digits, - and _)." % ["include" if adding else "uninclude", name])
		return
	if adding == layer.includes.has(name):
		_fail("%s %s #include %s." % [layer.name, "already has" if adding else "has no", name])
		return
	if adding:
		if includes.path_of(name).is_empty():
			said.emit("No include file %s yet (%s): the line is kept, and read once the file is there." % [name,
				includes.root.path_join(ConfigIncludes.FOLDER).path_join(name + ".txt")], true)
		layer.includes[name] = "aliases"
	else:
		layer.includes.erase(name)
	said.emit("#include %s %s %s." % [name, "added to" if adding else "taken from", layer.name], false)
	changed.emit("includes", layer)

func _help(args: String = "") -> void:
	var wanted: String = args.strip_edges().to_lower()
	var lines: PackedStringArray = []
	if wanted.is_empty() or wanted == "rules":
		for name: String in BUILT_INS:
			lines.append(BUILT_INS[name])
		lines.append("Files laid, lowest first (a later one wins): " + " < ".join(files_text()))
	var names: Array = help.keys()
	names.sort()
	var by_group: Dictionary[String, PackedStringArray] = {}
	for name: Variant in names:
		var group: String = groups.get(str(name), "Rules")
		if not wanted.is_empty() and group.to_lower() != wanted:
			continue
		if not by_group.has(group):
			by_group[group] = PackedStringArray()
		by_group[group].append(help[name])
	for group: String in GROUPS:
		if by_group.has(group):
			lines.append("— %s —" % group)
			lines.append_array(by_group[group])
	if lines.is_empty():
		said.emit("#help: no group %s (%s)." % [args.strip_edges(), ", ".join(GROUPS)], true)
		return
	said.emit("Client commands, typed with # (#help GROUP: one page; %s):\n%s" % [", ".join(GROUPS), "\n".join(lines)], false)

const GROUPS: Array[String] = ["Things", "Moving", "Camera", "Windows", "Text", "Sound", "Rules", "Slots", "Project", "Developer"]

## The group of a command line's first word: "" for a word that is no Client command (it goes to MUME), "Rules" for
## the language's own.
func group_of(command: String) -> String:
	var word: String = InputBindings.first_word(command)
	if not word.begins_with("#"):
		return ""
	var name: String = word.trim_prefix("#")
	if BUILT_INS.has(name):
		return "Rules"
	return groups.get(name, "")

# -- Actions and Gags (FEAT.368) -----------------------------------------------------------------------------------

## Every action in effect, in the order they are tried: the Core's, each replaced in its place by a Character action
## of the same key, then the Character's own. Each entry is the layer's dictionary with "layer" (its name) and "key".
## With include files (FEAT.394) the same holds over every layer, lowest first: a later layer's action of a key stands
## in the place of the earlier one's.
## Read only: the built list itself (PERF.49), the same until the rules change.
func effective_actions() -> Array[Dictionary]:
	return _actions_built()

## The rules changed where the engine did not see it (a profile's dictionaries written directly, as #import does): the
## effective actions are built again at the next line. A Client command, a layer set and restack() call it already.
func rules_edited() -> void:
	_fresh = false

## The one builder of the effective actions (PERF.49): built when the rules changed since, else the list kept.
func _actions_built() -> Array[Dictionary]:
	if _fresh:
		return _built
	var out: Array[Dictionary] = []
	var at: Dictionary[String, int] = {}
	for layer: InputProfile in layers():
		for key: String in layer.actions:
			if at.has(key):
				out[at[key]] = _shown_action(layer, key)
			else:
				at[key] = out.size()
				out.append(_shown_action(layer, key))
	var heard_by: Array[Array] = []
	var gagged_by: Array[Array] = []
	for action: Dictionary in out:
		if bool(action["on"]):
			(gagged_by if bool(action["gag"]) else heard_by).append([action, _compiled(str(action["pattern"]))])
	# New lists, never the old ones changed: a hear() loop running an action's #action keeps the list it began with.
	_built = out
	_heard_by = heard_by
	_gagged_by = gagged_by
	_fresh = true
	actions_builds += 1
	return _built

func _shown_action(layer: InputProfile, key: String) -> Dictionary:
	var action: Dictionary = layer.actions[key].duplicate()
	action["layer"] = layer.name
	action["key"] = key
	return action

## The one lookup of an action or a Gag by `word` (a label, a pattern, a Gag's pattern; FIX.801), the way #gag and #action
## list them (effective_actions(): every layer): [the profile a change goes into, key, the layer it is read from], or []
## for none. The player's own profiles first (Character, then Core: there they are changed in place); then the read-only
## layers, top-most first (the Character's include files, the Core's, the shipped ones), whose action a change copies into
## the profile above them. `layer` (#ungag -char / -core): that profile alone. `gag`: only Gags; otherwise only the
## actions that are no Gag. #ungag, set_action_on() (#action +/-label, the Log settings' switches) and #action >label read
## it; before, #gag listed an include file's or a shipped Gag that #ungag and the switches could not find.
func _locate(word: String, gag: bool, layer: InputProfile = null) -> Array:
	var keys: PackedStringArray = [">" + word.trim_prefix(">"), ("gag " if gag else "") + word]
	for from: InputProfile in ([layer] if layer != null else [character, core]):
		for key: String in keys:
			if from.actions.has(key) and bool(from.actions[key].get("gag", false)) == gag:
				return [from, key, from]
	if layer != null:
		return []
	var read_only: Array[InputProfile] = []
	read_only.append_array(shipped)
	read_only.append_array(core_included)
	read_only.append_array(character_included)
	for at: int in range(read_only.size() - 1, -1, -1):
		var from: InputProfile = read_only[at]
		for key: String in keys:
			if from.actions.has(key) and bool(from.actions[key].get("gag", false)) == gag:
				var into: InputProfile = character if from.under == character.name and not character.character.is_empty() else core
				return [into, key, from]
	return []

## The read-only layer (an include file, a shipped one) that also holds `key`, top-most first; null for none.
func _read_only_holder(key: String) -> InputProfile:
	var read_only: Array[InputProfile] = []
	read_only.append_array(shipped)
	read_only.append_array(core_included)
	read_only.append_array(character_included)
	for at: int in range(read_only.size() - 1, -1, -1):
		if read_only[at].actions.has(key):
			return read_only[at]
	return null

func _action(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var text: String = str(picked[1])
	if text.is_empty():
		said.emit(_listing(false), false)
		return
	# `#action +label` / `-label`: switched on or off where it stands.
	if (text.begins_with("+") or text.begins_with("-")) and not text.contains(" ") and not text.contains("="):
		var label: String = text.substr(1)
		if not set_action_on(label, text.begins_with("+")):
			_fail("#action: no action labelled %s." % label)
		return
	var action: Dictionary = InputProfile.parse_action(text)
	if action.has("error"):
		# `#action >label` alone: that action shown.
		var head: Array = InputProfile.label_of(text)
		if text.begins_with(">") and str(head[1]).is_empty():
			var found: Array = _locate(str(head[0]["label"]), false)
			said.emit(InputProfile.action_line(found[2].actions[found[1]]) if not found.is_empty() else "No action %s." % head[0]["label"], false)
			return
		_fail(str(action["error"]) + ".")
		return
	var key: String = InputProfile.action_key(action)
	# powwow: an unlabelled pattern with no commands takes that action away.
	if str(action["label"]).is_empty() and str(action["commands"]).strip_edges().is_empty():
		_unaction(("-char " if layer == character else "") + str(action["pattern"]), false)
		return
	layer.actions[key] = action
	_tripped.erase(key)
	said.emit("Action %s (%s)." % [InputProfile.action_line(action).trim_prefix("#action "), layer.name], false)
	changed.emit("actions", layer)

func _gag(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var text: String = str(picked[1])
	if text.is_empty():
		said.emit(_listing(true), false)
		return
	var action: Dictionary = InputProfile.parse_gag(text)
	if action.has("error"):
		_fail(str(action["error"]) + ".")
		return
	layer.actions[InputProfile.action_key(action)] = action
	said.emit("Gag %s (%s): such lines stay out of the Log." % [action["pattern"], layer.name], false)
	changed.emit("actions", layer)

## #unaction / #ungag: a label, a pattern, or for #ungag the N-th of #gag's list.
func _unaction(args: String, gag: bool) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var word: String = str(picked[1]).strip_edges()
	var name: String = "#ungag" if gag else "#unaction"
	if gag and word.is_valid_int():
		var listed: Array[Dictionary] = gags()
		var number: int = int(word)
		if number < 1 or number > listed.size():
			_fail("%s: no Gag %d (#gag lists them)." % [name, number])
			return
		var chosen: Dictionary = listed[number - 1]
		word = str(chosen["label"]) if not str(chosen["label"]).is_empty() else str(chosen["pattern"])
	var found: Array = _locate(word, gag, picked[0])
	if found.is_empty():
		_fail("%s: no %s %s." % [name, "Gag" if gag else "action", word])
		return
	var layer: InputProfile = found[0]
	var key: String = found[1]
	var what: String = "Gag" if gag else "Action"
	if found[2] != layer:
		# read only where it stands (an include file, a shipped one): switched off in the profile above it instead
		layer.actions[key] = (found[2] as InputProfile).actions[key].duplicate()
		layer.actions[key]["on"] = false
		_tripped.erase(key)
		said.emit("%s %s is in %s, which is read only: switched off in %s (%s +%s switches it on again)." % [
			what, word, (found[2] as InputProfile).name, layer.name, "#gag" if gag else "#action", word], false)
		changed.emit("actions", layer)
		return
	layer.actions.erase(key)
	var under: InputProfile = _read_only_holder(key)
	said.emit("%s %s removed (%s)%s." % [what, word, layer.name,
		"; the one in %s applies again" % under.name if under != null else ""], false)
	changed.emit("actions", layer)

## Switches the action or Gag named `label` (a label, a pattern) on or off where _locate() finds it (Character first);
## false where none is. One of an include file or a shipped layer (read only) is copied into the profile above it and
## switched there (FEAT.394, FIX.801).
func set_action_on(label: String, on: bool) -> bool:
	for gag: bool in [false, true]:
		var found: Array = _locate(label, gag)
		if found.is_empty():
			continue
		var layer: InputProfile = found[0]
		if found[2] != layer:       # read only where it stands: copied into the profile above it, switched there
			layer.actions[found[1]] = (found[2] as InputProfile).actions[found[1]].duplicate()
		layer.actions[found[1]]["on"] = on
		_tripped.erase(str(found[1]))
		said.emit("%s %s %s (%s)." % ["Gag" if gag else "Action", label, "on" if on else "off", layer.name], false)
		changed.emit("actions", layer)
		return true
	return false

## The Gags in effect, in order.
func gags() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for action: Dictionary in effective_actions():
		if bool(action["gag"]):
			out.append(action)
	return out

func _listing(gag: bool) -> String:
	var lines: PackedStringArray = []
	var number: int = 0
	for action: Dictionary in effective_actions():
		if bool(action["gag"]) != gag:
			continue
		number += 1
		var state: String = "" if bool(action["on"]) else ", off"
		if _tripped.has(str(action["key"])):
			state = ", off this session: it fired too often"
		var line: String = InputProfile.action_line(action).trim_prefix("#gag " if gag else "#action ")
		lines.append(("%d. %s (%s%s%s)" % [number, line, action["layer"], state,
			", %d hits" % gag_hits[str(action["key"])] if gag and gag_hits.has(str(action["key"])) else ""]))
	if lines.is_empty():
		return "No Gags yet. #gag PATTERN adds one." if gag else "No actions yet. #action [>label] PATTERN={COMMANDS} adds one."
	return ("Gags:\n" if gag else "Actions:\n") + "\n".join(lines)

func _compiled(pattern: String) -> Dictionary:
	if not _patterns.has(pattern):
		_patterns[pattern] = ActionPattern.compile(pattern)
	return _patterns[pattern]

## Terminal output of MUME's as it arrives (a chunk; `go_ahead` where it ends at a prompt): each whole line heard
## (hear()). What follows the last newline waits for the next chunk; at a go-ahead it is the prompt, which no action
## hears (powwow's #prompt is not here).
func hear_output(text: String, go_ahead: bool = false) -> void:
	var body: String = _partial + AnsiText.strip(text).replace("\r", "")
	var lines: PackedStringArray = body.split("\n")
	_partial = "" if go_ahead else lines[-1]
	lines.remove_at(lines.size() - 1)
	for line: String in lines:
		hear(line)

## One line of MUME's: every action that is on and matches runs its commands, each run bounded as a typed line is.
## Not while a command runs (the line is what it produced), not the player's own command echoed, and not a Gag
## (those act on the Log: gags_entry()). Returns how many actions fired.
func hear(raw: String) -> int:
	var line: String = LineStart.clean(raw)
	if line.is_empty() or _running > 0:
		return 0
	var echoed: int = _sent_recent.find(line)
	if echoed >= 0:
		_sent_recent.remove_at(echoed)
		return 0
	var fired: int = 0
	_actions_built()
	for pair: Array in _heard_by:
		var action: Dictionary = pair[0]
		if _tripped.has(str(action["key"])):
			continue
		var found: Dictionary = ActionPattern.captures(pair[1], line)
		if found.is_empty():
			continue
		if not _may_fire(action):
			continue
		fired += 1
		var saved: Array = _enter()
		_run_line(str(action["commands"]), found, 0, true)
		_leave(saved)
	return fired

## The fire bound: false (and the action switched off for the session, said once) where it fired FIRE_LIMIT times
## within FIRE_WINDOW_S already.
func _may_fire(action: Dictionary) -> bool:
	var key: String = str(action["key"])
	var now: float = float(clock.call())
	var times: PackedFloat64Array = _fired.get(key, PackedFloat64Array())
	var kept: PackedFloat64Array = []
	for at: float in times:
		if now - at < FIRE_WINDOW_S:
			kept.append(at)
	if kept.size() >= FIRE_LIMIT:
		_tripped[key] = true
		_fired.erase(key)
		said.emit("Action %s fired %d times in %d seconds: off for this session (#action +%s to switch it on again)." % [
			action["label"] if not str(action["label"]).is_empty() else action["pattern"], FIRE_LIMIT, int(FIRE_WINDOW_S),
			action["label"] if not str(action["label"]).is_empty() else "LABEL"], true)
		return false
	kept.append(now)
	_fired[key] = kept
	return true

## Whether a Log entry ({plain, text, tags}) is kept out of the Log by a Gag that is on (ImportantLog.gag). The
## player's own commands and the client's own lines are never gagged.
func gags_entry(entry: Dictionary) -> bool:
	if bool(entry.get("local", false)) or "echo" in entry.get("tags", []):
		return false
	var line: String = LineStart.clean(str(entry.get("plain", AnsiText.strip(str(entry.get("text", ""))))))
	return not gag_of(line).is_empty()

## The Gag that is on and matches `line` (its text as the rules read it), {} for none; counts its hit.
func gag_of(line: String) -> Dictionary:
	if line.is_empty():
		return {}
	_actions_built()
	for pair: Array in _gagged_by:
		var action: Dictionary = pair[0]
		if not ActionPattern.captures(pair[1], line).is_empty():
			var key: String = str(action["key"])
			gag_hits[key] = int(gag_hits.get(key, 0)) + 1
			return action
	return {}
