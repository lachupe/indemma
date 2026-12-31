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
#   Action       `#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1` (FEAT.368, powwow's syntax: LineFates): a line
#                of MUME's that matches runs the commands, $0 the line and $1..$9 what the pattern took. `#gag PATTERN` is
#                an action that keeps the line out of the Log (fate_of_entry()); the Transcript keeps every line. An action
#                may send to MUME (ADR 0156: the player's own; keeping within MUME's rules is the player's call). It never
#                hears a line heard while a command runs (what that command produced); one that fires more than FIRE_LIMIT times in FIRE_WINDOW_S is switched off for the session.
#
# Values are substituted as data, after the line is split: a variable holding `;` adds no Command. Expansion is
# bounded by MAX_DEPTH, MAX_COMMANDS and MAX_TEXT per invocation. Rules typed with #alias/#bind/#var go to the Core
# profile, or with -char to the Character profile of whoever is played (Character entries win).

## Says something to the player: a notice line, `bad` for an error.
signal said(text: String, bad: bool)
signal changed(kind: String, layer: InputProfile)
signal line_heard(line: String)
signal action_matched(rule: String, line: String, captures: Dictionary)
signal rule_ran(source: String, commands: String)

var mmapper := MmapperCommands.new(valid_name)

const MAX_DEPTH: int = 16
const MAX_COMMANDS: int = 64
const MAX_TEXT: int = 65536
## An action firing more often than this within FIRE_WINDOW_S is switched off for the session (a loop through MUME:
## its command's reply matching it again).
const FIRE_LIMIT: int = 10
const FIRE_WINDOW_S: float = 2.0
const READ_ONLY_ROOTS: PackedStringArray = ["gmcp", "map", EventNames.ROOT]
const TELLER: String = "tell"
const TELLERS: String = "tellers"
const RAW: Array[String] = ["alias", "bind", "list", "prompt", "send", "unalias", "unbind", "gag", "ungag", "button", "unbutton", "slot",
	"action", "unaction", "level", "unlevel", "mark", "unmark", "reaction", "unreaction", "event", "unevent", "gd", "in", "at"]
const TIMERS: Array[String] = ["in", "at"]
const BRANCHES: Array[String] = ["if", "else"]
const NEVER_SENDS: Array[String] = ["notice", "banner", "status", "tells", "fight", "gauge", "audio", "quick", "unquick", "in", "at"]
enum Branch { NONE, TAKEN, OPEN }
const KEEPS_COMMANDS: Dictionary[String, bool] = {"quick": true, "aim": false}
const KEPT: String = "@kept"
const EVENT_SOURCE: String = "event "
const KEPT_TEXT: String = "@text"
const RULE_NAMES: Dictionary[String, String] = {"action": "Action", "gag": "Gag", "level": "Level", "mark": "Mark", "reaction": "Reaction",
	"event": "Event rule"}
const RULE_HINTS: Dictionary[String, String] = {
	"action": "#action [>label] PATTERN={COMMANDS} adds one.", "gag": "#gag PATTERN adds one.",
	"level": "#level PATTERN=N adds one.", "mark": "#mark PATTERN=COLOUR adds one.", "reaction": "#reaction ID zone=ZONE changes one.",
	"event": "#event [>label] NAME={COMMANDS} adds one.",
}
const BUILT_INS: Dictionary[String, String] = {
	"alias": "#alias [-char] name=commands · #alias lists them",
	"unalias": "#unalias [-char] name",
	"var": "#var name=value (this session) · #var name=($name + 1): worked out · #var -core|-char name=value (also its starting value) · #var lists them",
	"unvar": "#unvar [-core|-char] name",
	"bind": "#bind [-char] [context:]input=command · contexts: dialog, text, play, global · press:KEY, release:KEY, hold:KEY:"
		+ " when it runs (none: on press; on release, pressed alone, when a combo names the key) · W+E: hold one, tap the other, run as it is let go · #bind lists them",
	"unbind": "#unbind [-char] [context:]input",
	"list": "#list [-char] name=option, option ...: the options a key's #cycle NAME steps through (view, mood, cast,"
		+ " alert belong to their settings) · #list lists them",
	"button": "#button [-char] [-slot N] [-icon NAME] label=command: a button, moved onto the action bar once (-slot N: into slot N; -icon none: no icon) · #button |name: a section · #button lists them",
	"unbutton": "#unbutton [-char] label",
	"print": "#print [-to TAB] [COLOUR] [bold] [TEXT]: print TEXT (in an action, the matched line) to the Log or TAB (log, comms, combat, group, info); never sent",
	"action": "#action [-char] [>label] PATTERN={COMMANDS}: run COMMANDS when a line of MUME's matches"
		+ " ($1..$9 one word, &1..&9 any text, ^ at the start; $0 the line) · #action +label / -label: on, off, !label: the other way · #action lists them",
	"unaction": "#unaction [-char] label|PATTERN",
	"gag": "#gag [-char] [>label] PATTERN: lines that match are kept out of the Log (the Transcript keeps them) · #gag lists them",
	"ungag": "#ungag [-char] label|PATTERN|N (N from #gag's list)",
	"level": "#level [-char] [>label] PATTERN=N or KIND=N: the Log level 0 to 10 of the lines that match (0 keeps them out of the Log) · #level lists them",
	"unlevel": "#unlevel [-char] label|PATTERN",
	"mark": "#mark [-char] [>label] PATTERN=COLOUR [bold] [pulse|notice] [{$1}]: lines that match are drawn in COLOUR in the Log, the part {$1} only · #mark lists them",
	"unmark": "#unmark [-char] label|PATTERN",
	"reaction": "#reaction [-char] ID [level=N] [zone=ZONE] [colour=C] [bold] [pulse|notice] [sound=ID|off]: what the client"
		+ " does by itself on a kind of event, changed in the fields named · #reaction ID off|on: shown and sounded nowhere, or again"
		+ " · zones: log, comms, info, toast, change, banner, line, float, card, transcript, combat, group, system (the play log file only), none"
		+ " · #reaction lists them, #reaction GROUP one group, #unreaction ID takes yours away",
	"unreaction": "#unreaction [-char] label|KIND",
	"event": "#event [-char] [>label] NAME={COMMANDS}: run COMMANDS when NAME happens, its fields read as $event.FIELD"
		+ " · #help events: the names and fields · #event +label / -label: on, off · #event lists them",
	"unevent": "#unevent [-char] label|NAME",
	"if": "#if (CONDITION) COMMAND: run COMMAND when the condition holds, {COMMANDS} for several (#if ($n > 3 && $target != \"\") {flee;stand})",
	"else": "#else COMMAND: right after an #if (behind a ; or on the next row), what runs when its condition does not hold",
	"help": "#help [GROUP|COMMAND]: the client commands, a group a page, or one command",
	"include": "#include [-char] NAME: the include file NAME (config/include/NAME.txt)"
		+ " laid under the profile, whose own entries win · #include lists the files laid, lowest first",
	"uninclude": "#uninclude [-char] NAME",
}

var core := InputProfile.new():
	set(value):
		core = value
		_own = []
		rules_edited()
var character := InputProfile.new(""):
	set(value):
		character = value
		_own = []
		rules_edited()
var tree := ConfigTree.new(ScriptRun.players(InputProfile.ROOT))
var shipped: Array[InputProfile] = tree.system():
	set(value):
		shipped = value
		rules_edited()
var _own: Array[InputProfile] = []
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
var by_hand: bool = false
var rule: String = ""
var timed: bool = false
var rule_starts: Callable = Callable()
var listening: Callable = func() -> bool: return true
var allowance: Callable = Callable()
var cap := SendCap.new()
## Seconds, for the fire bound; a test sets it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## An action's key -> the times it fired within FIRE_WINDOW_S.
var _fired: Dictionary[String, PackedFloat64Array] = {}
## The keys of actions switched off by the fire bound this session.
var _tripped: Dictionary[String, bool] = {}
## A line of MUME's in progress (hear_output(): text after its last newline).
var _partial: String = ""
var _partial_places: Array[Dictionary] = []
var fates := LineFates.new()
var reactions := Reactions.new()
var _by_key: Dictionary[String, Dictionary] = {}
## The effective actions, built once per change of the rules (PERF.49; _actions_built(), the one builder): every line
## heard (hear()) and every Log entry (gag_of()) reads them, so a line never walks the layers nor copies an action.
## Forgotten by rules_edited(): the `changed` signal, a layer set, restack().
var _built: Array[Dictionary] = []
var _events: Dictionary[String, Array] = {}
var _later_events: Array[Dictionary] = []
var _in_event: bool = false
var withheld: String = ""
var _fresh: bool = false
## How many times the effective actions were built (a test counts them: once per change, never per line).
var actions_builds: int = 0

func _init() -> void:
	changed.connect(rules_edited.unbind(2))
	reactions.refresh = effective_actions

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

const ESCAPED: PackedStringArray = [";", "{", "}", "\\"]
const PLAIN: int = 0
const COMMENT: int = 1
const ESCAPE: int = 2

static func nesting(text: String) -> Dictionary:
	var length: int = text.length()
	var depth_at := PackedInt32Array()
	depth_at.resize(length + 1)
	var kind := PackedByteArray()
	kind.resize(length)
	var multi_row: bool = "\n" in text
	var comment_row: bool = false
	var depth: int = 0
	var at: int = 0
	var row_start: bool = true
	while at < length:
		if row_start:
			var end: int = text.find("\n", at)
			comment_row = multi_row and InputProfile.is_comment(text.substr(at, (length if end < 0 else end) - at).strip_edges())
			row_start = false
		var c: String = text[at]
		depth_at[at] = depth
		if c == "\n":
			row_start = true
			comment_row = false
		elif comment_row:
			kind[at] = COMMENT
		elif c == "\\" and at + 1 < length and text[at + 1] in ESCAPED:
			kind[at] = ESCAPE
			kind[at + 1] = ESCAPE
			depth_at[at + 1] = depth
			at += 1
		elif c == "{":
			depth += 1
		elif c == "}" and depth > 0:
			depth -= 1
		at += 1
	depth_at[length] = depth
	return {"depth": depth_at, "kind": kind}

static func matching_brace(text: String, at: int) -> int:
	if at < 0 or at >= text.length() or text[at] != "{":
		return -1
	var scan: Dictionary = nesting(text)
	var depth_at: PackedInt32Array = scan["depth"]
	var kind: PackedByteArray = scan["kind"]
	for i: int in range(at + 1, text.length()):
		if text[i] == "}" and kind[i] == PLAIN and depth_at[i] == depth_at[at] + 1:
			return i
	return -1

static func valid_name(text: String) -> bool:
	if text.is_empty():
		return false
	for c: String in text:
		if not ((c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "_" or c == "." or c == "-"):
			return false
	return not (text[0] >= "0" and text[0] <= "9")

static func split_commands(line: String, keep_escapes: bool = false) -> PackedStringArray:
	var scan: Dictionary = nesting(line)
	var depth_at: PackedInt32Array = scan["depth"]
	var kind: PackedByteArray = scan["kind"]
	var parts: PackedStringArray = []
	var current: String = ""
	var rows: bool = false
	var i: int = 0
	while i < line.length():
		var c: String = line[i]
		if kind[i] == ESCAPE:
			current += line[i + 1] if depth_at[i] == 0 and not keep_escapes else c + line[i + 1]
			i += 2
			continue
		if (c == ";" or c == "\n") and kind[i] == PLAIN and depth_at[i] == 0:
			rows = rows or c == "\n"
			parts.append(current)
			current = ""
		else:
			current += c
		i += 1
	parts.append(current)
	if rows:
		var commands: PackedStringArray = []
		for part: String in parts:
			if not InputProfile.is_comment(part.strip_edges()):
				commands.append(part)
		return commands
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

func effective_buttons() -> Array[Array]:
	var groups: Array[Dictionary] = [{}, {}, {}]
	for layer: InputProfile in layers():
		var owner: String = layer.under if not layer.under.is_empty() else layer.name
		var group: Dictionary = groups[0] if owner == character.name and not character.character.is_empty() else groups[1] if owner == core.name else groups[2]
		for label: String in layer.buttons:
			group[label] = [label, layer.buttons[label], layer.name, layer.button_icons.get(label, ""), layer.button_slots.get(label, 0)]
	var out: Array[Array] = []
	for group: Dictionary in groups:
		for label: String in group:
			out.append(group[label])
		if not out.is_empty():
			return out
	return out

func effective_bindings() -> Dictionary:
	var out: Dictionary = {}
	for layer: InputProfile in layers():
		for key: String in layer.bindings:
			out[key] = [layer.bindings[key], layer.name]
	return out

func layers() -> Array[InputProfile]:
	var all: Array[InputProfile] = []
	all.append_array(shipped)
	all.append_array(own_layers())
	return all

func own_layers() -> Array[InputProfile]:
	if _own.is_empty():
		_own = tree.laid(core, character)
	return _own

func restack() -> PackedStringArray:
	tree.notices = []
	_own = tree.laid(core, character)
	rules_edited()
	return tree.notices

func holder(keys: PackedStringArray) -> InputProfile:
	return above(null, keys)

func above(under: InputProfile, keys: PackedStringArray) -> InputProfile:
	var layered: Array[InputProfile] = layers()
	layered.reverse()
	for layer: InputProfile in layered:
		if layer == under:
			return null
		for key: String in keys:
			if layer.has_line(key):
				var file: InputProfile = core if layer.name == core.name else character if layer.name == character.name else layer
				return file if file != under else null
	return null

func owner_of(layer: InputProfile) -> InputProfile:
	if layer == null or layer == core or layer == character:
		return character if layer == character else core
	var named: bool = not character.character.is_empty()
	return character if named and (layer.under == character.name or core not in own_layers()) else core

func hold(layer: InputProfile, key: String, row: Variant) -> void:
	layer.held(key)[key.substr(key.find("|") + 1)] = row
	restack()
	var over: InputProfile = holder(PackedStringArray([key]))
	if over == layer or over == null or not layer.lines.has(key):
		return
	if over.under == layer.name or (layer == character and not key.begins_with("button|")):
		layer.move_last(key)
		restack()

func drop(layer: InputProfile, key: String) -> void:
	layer.drop_line(key)
	restack()

func _elsewhere(key: String, words: String) -> String:
	var other: InputProfile = holder(PackedStringArray([key]))
	return "" if other == null else words % other.name

func files_text() -> PackedStringArray:
	var lines: PackedStringArray = []
	for layer: InputProfile in layers():
		lines.append("%s (%s%s)" % [layer.name, layer.path, ", named by " + layer.under if not layer.under.is_empty() else ""])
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
	var saved: Array = [_commands, _text, _stopped, by_hand]
	_running += 1
	by_hand = false
	_begin()
	return saved

func _leave(saved: Array) -> void:
	_running -= 1
	by_hand = saved[3]
	if _running == 0:
		_run_later_events()
		return
	_commands = saved[0]
	_text = saved[1]
	_stopped = saved[2]

func _run_line(line: String, context: Dictionary, depth: int, strict: bool) -> void:
	var before: Branch = Branch.NONE
	for part: String in split_commands(line):
		if _stopped:
			return
		before = _run_one(part.strip_edges(), context, depth, strict, before)

func _run_one(part: String, context: Dictionary, depth: int, strict: bool, before: Branch) -> Branch:
	if part.is_empty():
		return before
	_commands += 1
	if _commands > MAX_COMMANDS:
		_fail("More than %d commands from one line: stopped." % MAX_COMMANDS)
		return Branch.NONE
	if InputProfile.is_comment(part):
		return before
	var client: Array[String] = split_client(part)
	if client.is_empty() and part.begins_with("#"):
		_fail("%s is no client command (#help lists them)." % InputBindings.first_word(part))
		return Branch.NONE
	if not client.is_empty():
		var args: String = client[1]
		if client[0] in BRANCHES:
			return _run_branch(client[0], args, context, depth, strict, before)
		if client[0] == "var" and _run_sum(args, context, strict):
			return Branch.NONE
		if KEEPS_COMMANDS.has(client[0]):
			context = context.duplicate()
			args = _kept(client[0], args, context, strict)
		elif client[0] == "unquick":
			args = _quick_head(client[0], args, context, strict)
		elif client[0] not in RAW:
			args = substitute(args, context, strict)
		if _stopped or not _allowed(client[0]):
			return Branch.NONE
		by_hand = depth == 0 and not strict
		client_command(client[0], args, context)
		by_hand = false
		return Branch.NONE
	var space: int = part.find(" ")
	var word: String = part if space < 0 else part.substr(0, space)
	if has_alias(word):
		if depth >= MAX_DEPTH:
			_fail("Alias %s: more than %d aliases deep (does it call itself?)." % [word, MAX_DEPTH])
			return Branch.NONE
		var rest: String = "" if space < 0 else part.substr(space + 1).strip_edges()
		var inner: Dictionary = context.duplicate()
		inner["0"] = substitute(rest, context, strict)
		if _stopped:
			return Branch.NONE
		var words: PackedStringArray = words_of(str(inner["0"]))
		for n: int in range(1, 10):
			inner[str(n)] = words[n - 1] if n <= words.size() else ""
		_run_line(alias_of(word), inner, depth + 1, true)
		return Branch.NONE
	if mmapper.takes(part):
		_run_mmapper(part, context, depth, strict)
		return Branch.NONE
	var text: String = substitute(part, context, strict)
	if text.strip_edges().begins_with("#"):
		_fail("A line that starts with # is not sent to MUME: %s" % text.left(60))
	if not _stopped and _allowed():
		_send(text)
	return Branch.NONE

func _run_mmapper(text: String, context: Dictionary, depth: int, strict: bool) -> void:
	var filled: String = substitute(text, context, strict)
	if _stopped:
		return
	var turned: MmapperCommands.Turned = mmapper.turned(filled)
	if not turned.answer.is_empty():
		said.emit(turned.answer, turned.bad)
	elif not turned.to_mume:
		_run_line(turned.command, context.merged(turned.values, true), depth, strict)
	else:
		var line: String = substitute(turned.command, context, true)
		if not _stopped and _allowed():
			_send(line)

func _run_branch(verb: String, args: String, context: Dictionary, depth: int, strict: bool, before: Branch) -> Branch:
	var command: String = args
	var runs: bool = before == Branch.OPEN
	var condition: String = ""
	if verb == "if":
		var parts: PackedStringArray = RuleExpression.split(args)
		if parts.is_empty():
			_fail("#if wants (CONDITION) COMMAND, the condition in brackets.")
			return Branch.NONE
		condition = parts[0]
		command = parts[1]
	elif before == Branch.NONE:
		_fail("#else has no #if just before it.")
		return Branch.NONE
	var fault: String = command_fault(command)
	if not fault.is_empty():
		_fail("#%s: %s." % [verb, fault])
		return Branch.NONE
	if verb == "if":
		var worked: Variant = work_out(condition, context)
		if _stopped:
			return Branch.NONE
		runs = RuleExpression.truth(worked)
	var inner: Array[String] = split_client(command)
	var chained: bool = not inner.is_empty() and inner[0] == "if"
	if not runs:
		return Branch.TAKEN if chained else Branch.OPEN if verb == "if" else Branch.NONE
	if chained:
		return _run_one(command, context, depth, strict, Branch.NONE)
	_run_command(command, context, depth, strict)
	return Branch.TAKEN if verb == "if" else Branch.NONE

func _run_command(command: String, context: Dictionary, depth: int, strict: bool) -> void:
	if command.begins_with("{"):
		_run_line(unbrace(command), context, depth, strict)
	else:
		_run_one(command, context, depth, strict, Branch.NONE)

static func parts_of(command: String) -> PackedStringArray:
	return split_commands(unbrace(command)) if command.begins_with("{") else PackedStringArray([command])

static func command_fault(command: String) -> String:
	if command.is_empty():
		return "a command is wanted after it"
	if command.begins_with("{"):
		var close: int = matching_brace(command, 0)
		if close < 0:
			return "the { is never closed"
		return "" if close == command.length() - 1 else "a ; is wanted between the } and what follows it"
	var at: int = command.find(" #else")
	if at < 0:
		return ""
	var depth_at: PackedInt32Array = nesting(command)["depth"]
	while at >= 0:
		if depth_at[at] == 0 and command.substr(at + 6, 1) in ["", " "]:
			return "a ; is wanted before #else"
		at = command.find(" #else", at + 1)
	return ""

func work_out(condition: String, context: Dictionary) -> Variant:
	var expression: RuleExpression = RuleExpression.read(condition)
	var answer: Variant = expression.answer(value_of.bind(context))
	if not expression.error.is_empty():
		_fail("(%s): %s." % [condition.left(60), expression.error])
	return answer

func _run_sum(args: String, context: Dictionary, strict: bool) -> bool:
	var equals: int = args.find("=")
	var parts: PackedStringArray = RuleExpression.split(args.substr(equals + 1)) if equals >= 0 else PackedStringArray()
	if parts.is_empty() or not parts[1].is_empty() or not RuleExpression.read(parts[0]).is_sum():
		return false
	var head: String = substitute(args.left(equals), context, strict)
	if _stopped or not _allowed("var"):
		return true
	var worked: Variant = work_out(parts[0], context)
	if not _stopped:
		_var(head + "=", context, PackedStringArray([RuleExpression.written(worked)]))
	return true

func _flat(commands: PackedStringArray, into_timers: bool = false, depth: int = 0) -> Array[Array]:
	var out: Array[Array] = []
	if depth > MAX_COMMANDS:
		return out
	for raw_part: String in commands:
		var part: String = raw_part.strip_edges()
		if InputProfile.is_comment(part):
			continue
		var client: Array[String] = split_client(part)
		if client.is_empty():
			out.append(["", part])
			continue
		if client[0] in TIMERS and into_timers:
			var open: int = client[1].find("(")
			var timer: PackedStringArray = RuleExpression.split(client[1].substr(open)) if open >= 0 else PackedStringArray()
			out.append([client[0], client[1] if timer.is_empty() else client[1].left(open) + timer[0]])
			if not timer.is_empty():
				out.append_array(_flat(parts_of(timer[1]), into_timers, depth + 1))
			continue
		if client[0] not in BRANCHES:
			out.append([client[0], client[1]])
			continue
		var parts: PackedStringArray = RuleExpression.split(client[1]) if client[0] == "if" else PackedStringArray(["", client[1]])
		if parts.size() == 2:
			out.append([client[0], parts[0]])
			out.append_array(_flat(parts_of(parts[1]), into_timers, depth + 1))
	return out

static func _set_by(args: String) -> String:
	var assignment: Array[String] = split_assignment(args)
	var words: PackedStringArray = words_of(assignment[0])
	return words[-1] if assignment.size() > 1 and not words.is_empty() else ""

func kept_values(command: String, context: Dictionary) -> Dictionary:
	var parts: Array[Array] = _flat(parts_of(command), true)
	var known: Dictionary = context.duplicate()
	var own: PackedStringArray = []
	for part: Array in parts:
		var named: String = _set_by(str(part[1])) if part[0] == "var" else ""
		if not named.is_empty():
			own.append(named)
			known[named] = ""
	var values: Dictionary = {}
	for n: int in range(10):
		if context.has(str(n)):
			values[str(n)] = str(context[str(n)])
	for part: Array in parts:
		if part[0] in RAW and part[0] not in TIMERS:
			for named: String in variables_in(str(part[1])):
				if context.has(named):
					values[named] = str(context[named])
			continue
		substitute(str(part[1]), known, true, values)
		if _stopped:
			return {}
	for named: String in own:
		values.erase(named)
	return values

func _kept(verb: String, args: String, context: Dictionary, strict: bool) -> String:
	var values: Dictionary = {}
	var equals: int = args.find("=") if KEEPS_COMMANDS[verb] else -1
	var head: String = args.left(maxi(equals, 0))
	var command: String = args.substr(equals + 1)
	if KEEPS_COMMANDS[verb]:
		head = _quick_head(verb, args if equals < 0 else head, context, strict)
		if _stopped:
			return ""
		if "=" in head:
			_fail("#%s: a label holds no =." % verb)
			return ""
		if equals < 0:
			return head
	values[KEPT_TEXT] = unbrace(substitute(command, context, strict, values).strip_edges())
	context[KEPT] = values
	return command if equals < 0 else "%s=%s" % [head, command]

func _quick_head(verb: String, head: String, context: Dictionary, strict: bool) -> String:
	var written: PackedStringArray = QuickLine.written_words(head)
	var label: String = substitute(written[-1], context, strict).strip_edges()
	written.remove_at(written.size() - 1)
	for n: int in written.size():
		var value: String = substitute(written[n], context, strict)
		if _stopped:
			return ""
		if value != written[n] and (words_of(value) != PackedStringArray([value]) or (written[n - 1] == QuickLine.ROOM and not QuickLine.is_room(value))):
			_fail("#%s %s: %s is %s, no %s." % [verb, written[n - 1], written[n], "empty" if value.is_empty() else value.left(60),
				"room" if written[n - 1] == QuickLine.ROOM else "single word"])
			return ""
		written[n] = value
	if label.begins_with("-"):
		written.append(QuickLine.END_OF_OPTIONS)
	written.append(label)
	return " ".join(written)

func _allowed(verb: String = "") -> bool:
	if allowance.is_valid():
		if allowance.call():
			return true
		_stopped = true
		return false
	if rule.is_empty() or BUILT_INS.has(verb) or verb in NEVER_SENDS:
		return true
	var now: float = float(clock.call())
	if cap.take(now):
		return true
	_stopped = true
	if cap.tell(now):
		said.emit("Your rules and scripts sent %d commands within a second: %s stopped, and what goes over is not sent." % [SendCap.A_SECOND, rule], true)
	return false

func _send(text: String) -> void:
	if not withheld.is_empty():
		_fail(withheld)
		return
	_text += text.length()
	if _text > MAX_TEXT:
		_fail("More than %d characters from one line: stopped." % MAX_TEXT)
		return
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
func substitute(text: String, context: Dictionary, strict: bool, read: Dictionary = {}) -> String:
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
			name = substitute(name, context, strict, read)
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
			read[name] = str(value)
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
	for piece: Array in _flat(split_commands(line)):
		var verb: String = piece[0]
		var part: String = piece[1]
		var reads: PackedStringArray = []
		if verb in RAW or verb in BRANCHES:
			continue
		if not verb.is_empty():
			reads = variables_in(part)
			if verb == "var":
				var named: String = _set_by(part)
				if not named.is_empty():
					reads = variables_in(split_assignment(part)[1])
					assigned.append(named)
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
	if context.has(name):
		return str(context[name])
	if rule.begins_with(EVENT_SOURCE) and (name == EventNames.ROOT or name.begins_with(EventNames.ROOT + ".")):
		return ""
	if read_only(name):
		var data: Variant = game_var.call(name) if game_var.is_valid() else null
		return str(data) if data != null else null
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
		"print":
			if handlers.has("print"):
				handlers["print"].call(args, context)
			else:
				said.emit(args, false)
		"help": _help(args)
		"include": _include(args, true)
		"uninclude": _include(args, false)
		"action": _action(args)
		"unaction": _unaction(args, "action")
		"ungag": _unaction(args, "gag")
		"gag", "level", "mark", "reaction", "event": _rule(name, args)
		"unlevel", "unmark", "unreaction", "unevent": _unaction(args, name.trim_prefix("un"))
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
	hold(layer, "list|" + named, ", ".join(InputBindings.list_options(parts[1])))
	said.emit("#list %s=%s (%s)." % [named, layer.lists[named], layer.name], false)
	changed.emit("bindings", layer)

func layer_of(option: String) -> InputProfile:
	return _layer_option(option)[0]

func _layer_option(args: String, default_core: bool = true) -> Array:
	var text: String = args.strip_edges()
	var option: String = text.get_slice(" ", 0)
	if option == "-char":
		if character.character.is_empty():
			_fail("No character is played: -char has no profile to go to.")
			return [null, ""]
		return [character, text.trim_prefix("-char").strip_edges()]
	if option == "-core":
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
	hold(layer, "alias|" + parts[0], parts[1])
	said.emit("Alias %s=%s (%s)." % [parts[0], parts[1], layer.name], false)
	changed.emit("aliases", layer)

func _unalias(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var name: String = str(picked[1])
	var key: String = "alias|" + name
	var layer: InputProfile = picked[0] if picked[0] != null else owner_of(holder(PackedStringArray([key])))
	if not layer.aliases.has(name):
		_fail("#unalias: no alias %s in %s%s." % [name, layer.name, _elsewhere(key, " (it stands in %s)")])
		return
	drop(layer, key)
	said.emit("Alias %s removed (%s)%s." % [name, layer.name, _elsewhere(key, ", still one in %s")], false)
	changed.emit("aliases", layer)

func _var(args: String, context: Dictionary = {}, worked: PackedStringArray = []) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var parts: Array[String] = split_assignment(picked[1])
	if not worked.is_empty():
		parts = [parts[0], worked[0]]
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
	if picked[0] != null and not InputProfile.keeps_var(parts[0], parts[1]):
		_fail("#var: the value of %s cannot be written to a file." % parts[0])
		return
	set_var(parts[0], parts[1], context)
	if picked[0] != null:
		var layer: InputProfile = picked[0]
		hold(layer, "var|" + parts[0], parts[1])
		changed.emit("vars", layer)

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
	if layer != null and layer.vars.has(name):
		drop(layer, "var|" + name)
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
		said.emit("Bindings (Settings › Client Settings): " + ("none" if lines.is_empty() else "\n".join(lines)), false)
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
		_fail("#bind: %s is a developer command; tick %s first." % [InputBindings.first_word(parts[1]), MenuRegistry.DEVELOPER_PLACE])
		return
	var held: String = binding(key.get_slice("|", 0), key.substr(key.find("|") + 1))
	hold(layer, "bind|" + key, parts[1])
	var took: String = " (it was %s)" % held if not held.is_empty() and held != parts[1] and not parts[1].is_empty() else ""
	said.emit(("%s=%s (%s)%s." % [InputBindings.shown_key(key), parts[1], layer.name, took]) if not parts[1].is_empty()
		else "%s unbound (%s)." % [InputBindings.shown_key(key), layer.name], false)
	changed.emit("bindings", layer)

## #unbind takes the layer's own entry away; where something under it would still answer, an unbound entry stands in
## its place, so that the input then does nothing.
var developer: Callable = func() -> bool: return true

func _unbind(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var key: String = InputBindings.key_of(str(picked[1]))
	if key.is_empty():
		_fail("#unbind: %s is not a key, a mouse button or a click." % picked[1])
		return
	var layer: InputProfile = picked[0] if picked[0] != null else owner_of(holder(PackedStringArray(["bind|" + key])))
	drop(layer, "bind|" + key)
	var context: String = key.get_slice("|", 0)
	var input: String = key.substr(key.find("|") + 1)
	if not binding(context, input).is_empty():
		hold(layer, "bind|" + key, "")
	var left: String = binding(context, input)
	said.emit("%s unbound (%s)%s." % [InputBindings.shown_key(key), layer.name,
		"" if left.is_empty() else ", still %s in a later file" % left], false)
	changed.emit("bindings", layer)

func reset_binding(key: String) -> void:
	var dropped: bool = false
	for layer: InputProfile in [core, character]:
		if layer.bindings.has(key):
			drop(layer, "bind|" + key)
			dropped = true
			changed.emit("bindings", layer)
	if dropped:
		said.emit(reset_words(key), false)

func reset_words(key: String, naming: Callable = func(layer: String) -> String: return layer) -> String:
	var bound: Array = effective_bindings().get(key, ["", ""])
	var now: String = str(bound[0])
	var from: String = str(bound[1])
	var input: String = InputBindings.shown_key(key)
	if from == "system" and not now.is_empty():
		return "%s is built-in again: %s." % [input, now]
	if from.is_empty() or from == "system":
		return "%s has no built-in command: it does nothing." % input
	return "%s %s, as %s says." % [input, "does: " + now if not now.is_empty() else "does nothing", naming.call(from)]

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
	var split: Array = InputProfile.split_button_options(picked[1])
	if not str(split[3]).is_empty():
		_fail(str(split[3]))
		return
	var icon: String = str(split[0])
	var slot: int = int(split[1])
	var parts: Array[String] = split_assignment(str(split[2]))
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
	if icon == InputProfile.NO_ICON or InputProfile.is_section(parts[0]):
		layer.button_icons.erase(parts[0])
	elif not icon.is_empty():
		layer.button_icons[parts[0]] = icon
	if InputProfile.is_section(parts[0]):
		layer.button_slots.erase(parts[0])
	elif slot > 0:
		layer.button_slots[parts[0]] = slot
	hold(layer, "button|" + parts[0], parts[1])
	said.emit("Button %s=%s (%s%s)." % [parts[0], parts[1], layer.name,
		", icon " + layer.button_icons[parts[0]] if layer.button_icons.has(parts[0]) else ""], false)
	changed.emit("buttons", layer)

func _unbutton(args: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var label: String = str(picked[1])
	var key: String = "button|" + label
	var layer: InputProfile = picked[0]
	if layer == null:
		layer = character if character.buttons.has(label) else owner_of(holder(PackedStringArray([key])))
	if not layer.buttons.has(label):
		_fail("#unbutton: no button %s in %s%s." % [label, layer.name, _elsewhere(key, " (it stands in %s)")])
		return
	drop(layer, key)
	said.emit("Button %s removed (%s)%s." % [label, layer.name, _elsewhere(key, ", still one in %s")], false)
	changed.emit("buttons", layer)

func _include(args: String, adding: bool) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var name: String = str(picked[1]).strip_edges()
	if name.is_empty() and adding:
		said.emit("Files read, lowest first (a later one wins):\n" + "\n".join(files_text()), false)
		return
	if not ConfigTree.valid(name):
		_fail("#%s: %s is no include file's name (small letters, digits, - and _)." % ["include" if adding else "uninclude", name])
		return
	if adding == layer.includes.has(name):
		_fail("%s %s #include %s." % [layer.name, "already has" if adding else "has no", name])
		return
	if adding:
		if name != ConfigTree.CORE and tree.include_path(name).is_empty():
			said.emit("No include file %s yet (%s): the line is kept, and read once the file is there." % [name,
				ConfigTree.own_include_path(tree.root, name)], true)
		layer.includes[name] = -1
	else:
		layer.includes.erase(name)
	restack()
	said.emit("#include %s %s %s." % [name, "added to" if adding else "taken from", layer.name], false)
	changed.emit("includes", layer)

func _help(args: String = "") -> void:
	var wanted: String = args.strip_edges().to_lower().trim_prefix("#")
	if wanted == EventNames.PAGE:
		said.emit(EventNames.help_text(), false)
		return
	var pages: Array[String] = help_groups()
	var is_page: bool = not args.strip_edges().begins_with("#") and pages.any(func(page: String) -> bool: return page.to_lower() == wanted)
	if not is_page and (BUILT_INS.has(wanted) or help.has(wanted)):
		said.emit(str(BUILT_INS.get(wanted, help.get(wanted, ""))) + ("\n" + reactions.overview() if wanted == "reaction" else ""), false)
		return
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
	for group: String in pages:
		if by_group.has(group):
			lines.append("— %s —" % group)
			lines.append_array(by_group[group])
	if lines.is_empty():
		said.emit("#help: no group or command %s (%s)." % [args.strip_edges(), ", ".join(pages)], true)
		return
	said.emit("Client commands, typed with # (#help GROUP: one page, #help COMMAND: one command; %s):\n%s" % [", ".join(pages), "\n".join(lines)], false)

func help_groups() -> Array[String]:
	var out: Array[String] = GROUPS.duplicate()
	for name: String in groups:
		if groups[name] not in out:
			out.append(groups[name])
	return out

const GROUPS: Array[String] = ["Things", "Moving", "Camera", "Windows", "Text", "Sound", "Rules", "Slots", "Group", "Scripts", "Project", "Developer"]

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

func _actions_built() -> Array[Dictionary]:
	if _fresh:
		return _built
	var laid: Array[InputProfile] = layers()
	var rows: Array[Dictionary] = ReactionRules.rows_of(laid)
	var kept: Dictionary[String, Dictionary] = {}
	for row: Dictionary in rows:
		kept["%d %s" % [row["rank"], row["key"]]] = row
	var out: Array[Dictionary] = []
	var at: Dictionary[String, int] = {}
	var ruled: Array[Dictionary] = []
	var ruled_at: Dictionary[String, int] = {}
	for rank: int in range(laid.size()):
		for key: String in laid[rank].actions:
			var shown: Dictionary = _shown_action(laid[rank], key)
			var of_line: Dictionary = shown
			if InputProfile.rule_of(shown) == "reaction":
				var place: String = "%d %s" % [rank, key]
				if not kept.has(place):
					continue
				of_line = kept[place].duplicate()
				if at.has(key):
					shown = Reactions.merged(out[at[key]], shown)
					if Reactions.MARK_FIELDS.any(func(field: String) -> bool: return of_line.has(field)):
						for field: String in Reactions.MARK_FIELDS:
							if shown.has(field):
								of_line[field] = shown[field]
				if ruled_at.has(key):
					var under: Dictionary = ruled[ruled_at[key]]
					under["key"] = "%s (%s)" % [key, under["layer"]]
				ruled_at[key] = ruled.size()
				ruled.append(of_line)
			elif ruled_at.has(key):
				ruled[ruled_at[key]] = of_line
			else:
				ruled_at[key] = ruled.size()
				ruled.append(of_line)
			if at.has(key):
				out[at[key]] = shown
			else:
				at[key] = out.size()
				out.append(shown)
	_by_key.clear()
	for action: Dictionary in out:
		_by_key[str(action["key"])] = action
	var specs: Array = []
	for action: Dictionary in ruled:
		if InputProfile.rule_of(action) != "event":
			specs.append(InputProfile.fate_spec(action))
	var events: Dictionary[String, Array] = {}
	for action: Dictionary in out:
		if InputProfile.rule_of(action) == "event" and bool(action["on"]):
			var event: String = str(action["pattern"])
			if not events.has(event):
				events[event] = []
			events[event].append(action)
	_events = events
	_built = out
	_fresh = true
	actions_builds += 1
	reactions.lay(rows)
	var problems: PackedStringArray = fates.set_rows(specs)
	if not problems.is_empty():
		push_warning("line rules: %s" % "; ".join(problems))
	return _built

func _shown_action(layer: InputProfile, key: String) -> Dictionary:
	var action: Dictionary = layer.actions[key].duplicate()
	action["layer"] = layer.name
	action["key"] = key
	return action

func _locate(word: String, rule: String, layer: InputProfile = null) -> Array:
	return _locate_keys(PackedStringArray([">" + word.trim_prefix(">"), ("" if rule == "action" else rule + " ") + word]), rule, layer)

func _locate_keys(keys: PackedStringArray, rule: String, layer: InputProfile = null) -> Array:
	for key: String in keys:
		var from: InputProfile = layer if layer != null else holder(PackedStringArray(["action|" + key]))
		if from != null and from.actions.has(key) and InputProfile.rule_of(from.actions[key]) == rule:
			return [from if layer != null else owner_of(from), key, from]
	return []

func _action(args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var text: String = str(picked[1])
	if text.is_empty():
		said.emit(_listing("action"), false)
		return
	if _switched("action", text):
		return
	var action: Dictionary = InputProfile.parse_action(text)
	if action.has("error"):
		var head: Array = InputProfile.label_of(text)
		if text.begins_with(">") and str(head[1]).is_empty():
			var found: Array = _locate(str(head[0]["label"]), "action")
			said.emit(InputProfile.action_line(found[2].actions[found[1]]) if not found.is_empty() else "No action %s." % head[0]["label"], false)
			return
		_fail(str(action["error"]) + ".")
		return
	var key: String = InputProfile.action_key(action)
	if str(action["label"]).is_empty() and str(action["commands"]).strip_edges().is_empty():
		_unaction(("-char " if layer == character else "") + str(action["pattern"]), "action")
		return
	hold(layer, "action|" + key, action)
	_tripped.erase(key)
	said.emit("Action %s (%s)." % [InputProfile.action_line(action).trim_prefix("#action "), layer.name], false)
	changed.emit("actions", layer)

func _rule(verb: String, args: String) -> void:
	var picked: Array = _layer_option(args)
	if _stopped:
		return
	var layer: InputProfile = picked[0]
	var text: String = str(picked[1])
	if text.is_empty():
		said.emit(_listing(verb), false)
		return
	if _switched(verb, text):
		return
	if verb == "reaction" and not text.contains(" "):
		var page: String = ReactionRules.page(reactions, text)
		if not page.is_empty():
			said.emit(page, false)
			return
	var rule: Dictionary = InputProfile.parse_rule(verb, text)
	if rule.has("error"):
		_fail(str(rule["error"]) + ".")
		return
	hold(layer, "action|" + InputProfile.action_key(rule), rule)
	_tripped.erase(InputProfile.action_key(rule))
	said.emit("%s %s (%s)%s." % [RULE_NAMES[verb], InputProfile.action_line(rule).trim_prefix("#" + verb + " "), layer.name,
		": such lines stay out of the Log" if verb == "gag" else ""], false)
	changed.emit("actions", layer)

func _unaction(args: String, rule: String) -> void:
	var picked: Array = _layer_option(args, false)
	if _stopped:
		return
	var word: String = str(picked[1]).strip_edges()
	if rule == "gag" and word.is_valid_int():
		var listed: Array[Dictionary] = gags()
		var number: int = int(word)
		if number < 1 or number > listed.size():
			_fail("#ungag: no Gag %d (#gag lists them)." % number)
			return
		var chosen: Dictionary = listed[number - 1]
		word = str(chosen["label"]) if not str(chosen["label"]).is_empty() else str(chosen["pattern"])
	_remove(_locate(word, rule, picked[0]), word, rule)

func _remove(found: Array, word: String, rule: String) -> void:
	var what: String = RULE_NAMES[rule]
	if found.is_empty():
		_fail("#un%s: no %s %s." % [rule, what, word])
		return
	var layer: InputProfile = found[0]
	var key: String = found[1]
	if found[2] != layer:
		_switch(found, false)
		said.emit("%s %s is in %s, which is read only: switched off in %s (#%s +%s switches it on again)." % [
			what, word, (found[2] as InputProfile).name, layer.name, rule, word], false)
		changed.emit("actions", layer)
		return
	var line := PackedStringArray(["action|" + key])
	var ruled: bool = holder(line) == layer
	drop(layer, line[0])
	var under: InputProfile = holder(line) if ruled else null
	said.emit("%s %s removed (%s)%s." % [what, word, layer.name,
		"; the one in %s applies again" % under.name if under != null else ""], false)
	changed.emit("actions", layer)

static func switch_of(command: String) -> Array[String]:
	var client: Array[String] = split_client(command.strip_edges())
	if client.size() < 2 or not RULE_NAMES.has(client[0]) or client[1].length() < 2 or not client[1].begins_with("!"):
		return []
	for other: String in [" ", "=", ";"]:
		if client[1].contains(other):
			return []
	return [client[0], client[1].substr(1)]

func switch_state(verb: String, label: String) -> String:
	_actions_built()
	for key: String in [">" + label.trim_prefix(">"), ("" if verb == "action" else verb + " ") + label]:
		var action: Dictionary = _by_key.get(key, {})
		if not action.is_empty() and InputProfile.rule_of(action) == verb:
			return "on" if bool(action["on"]) and not _tripped.has(key) else "off"
	return ""

func _switched(verb: String, text: String) -> bool:
	if text.length() < 2 or not text[0] in "+-!" or text.contains(" ") or text.contains("="):
		return false
	var label: String = text.substr(1)
	var on: bool = text[0] == "+" or (text[0] == "!" and switch_state(verb, label) != "on")
	if not set_action_on(label, on, verb):
		_fail("#%s: no %s labelled %s." % [verb, verb, label])
	return true

func set_action_on(label: String, on: bool, only_rule: String = "") -> bool:
	for rule: String in ([only_rule] if not only_rule.is_empty() else RULE_NAMES.keys()):
		var found: Array = _locate(label, rule)
		if found.is_empty():
			continue
		var layer: InputProfile = found[0]
		_switch(found, on)
		said.emit("%s %s %s (%s)." % [RULE_NAMES[rule], label, "on" if on else "off", layer.name], false)
		changed.emit("actions", layer)
		return true
	return false

func rule_now(key: String) -> Dictionary:
	_actions_built()
	return _by_key.get(key, {})

func set_key_on(key: String, on: bool) -> bool:
	var action: Dictionary = rule_now(key)
	if action.is_empty():
		return false
	var found: Array = _locate_keys(PackedStringArray([key]), InputProfile.rule_of(action))
	if found.is_empty():
		return false
	_switch(found, on)
	changed.emit("actions", found[0])
	return true

func _is_shipped_reaction(action: Dictionary) -> bool:
	return InputProfile.rule_of(action) == "reaction" and str(action.get("label", "")).is_empty() \
		and reactions.ships(str(action["pattern"]))

func _switch(found: Array, on: bool) -> void:
	var layer: InputProfile = found[0]
	var key: String = found[1]
	var from: InputProfile = found[2]
	var row: Dictionary = from.actions[key].duplicate()
	_tripped.erase(key)
	if not _is_shipped_reaction(row):
		row["on"] = on
		hold(layer, "action|" + key, row)
		return
	if from != layer:
		row = Reactions.merged(layer.actions[key], row) if layer.actions.has(key) else Reactions.bare(str(row["pattern"]), not on)
	row["on"] = true
	row["off"] = not on
	if on and not Reactions.names_field(row):
		drop(layer, "action|" + key)
		if not reactions.answer(str(row["pattern"])).off:
			return
	hold(layer, "action|" + key, row)

func home_of(action: Dictionary) -> InputProfile:
	var found: Array = _locate_keys(PackedStringArray([InputProfile.action_key(action)]), InputProfile.rule_of(action))
	return core if found.is_empty() else found[0]

func reactions_without(layer: InputProfile, key: String) -> Reactions:
	var laid: Array[InputProfile] = []
	for each: InputProfile in layers():
		if each != layer:
			laid.append(each)
			continue
		var rest := InputProfile.new(each.character)
		rest.name = each.name
		rest.actions = each.actions.duplicate()
		rest.actions.erase(key)
		laid.append(rest)
		break
	var made := Reactions.new()
	made.lay(ReactionRules.rows_of(laid))
	return made

func remove_rule_of(action: Dictionary) -> void:
	var label: String = str(action.get("label", ""))
	var rule_kind: String = InputProfile.rule_of(action)
	_remove(_locate_keys(PackedStringArray([InputProfile.action_key(action)]), rule_kind), label if not label.is_empty() else str(action["pattern"]), rule_kind)

class RuleChange extends RefCounted:
	var layer: InputProfile
	var order: Array[String] = []
	var before: Dictionary[String, InputProfile.Line] = {}
	var after: Dictionary[String, String] = {}

func change_rules(lines: Array[Array], old: Dictionary, answer: Callable) -> void:
	var fresh: Dictionary[String, Dictionary] = {}
	for line: Array in lines:
		var parsed: Dictionary = InputProfile.parse_rule(str(line[0]), str(line[1]))
		if parsed.has("error"):
			answer.call(str(parsed["error"]))
			return
		fresh[InputProfile.action_key(parsed)] = parsed
	var old_key: String = InputProfile.action_key(old)
	var found: Array = [] if old.is_empty() else _locate_keys(PackedStringArray([old_key]), InputProfile.rule_of(old))
	var change := RuleChange.new()
	change.layer = _layer_named(TypedRead.text(old, "layer")) if found.is_empty() else found[0]
	change.order.assign(change.layer.actions.keys())
	var touched: Array[String] = []
	touched.assign(fresh.keys())
	var gives_way: bool = not found.is_empty() and not fresh.has(old_key)
	if gives_way:
		touched.append(old_key)
	for key: String in touched:
		_tripped.erase(key)
		change.before[key] = change.layer.line_held("action|" + key)
	for key: String in fresh:
		hold(change.layer, "action|" + key, fresh[key])
	if gives_way:
		_give_way(change.layer, old_key, found[2])
	for key: String in touched:
		change.after[key] = change.layer.line_of("action|" + key) if change.layer.actions.has(key) else ""
	changed.emit("edited", change.layer)
	tree.save(change.layer, _change_saved.bind(change, answer))

func _layer_named(named: String) -> InputProfile:
	return character if named == character.name and named != core.name else core

func _give_way(layer: InputProfile, key: String, from: InputProfile) -> void:
	var row: Dictionary = from.actions[key].duplicate()
	drop(layer, "action|" + key)
	if holder(PackedStringArray(["action|" + key])) != null:
		row["on"] = false
		hold(layer, "action|" + key, row)

func _change_saved(saved: RuleSave.Answer, change: RuleChange, answer: Callable) -> void:
	if not saved.written:
		_take_back(change)
	if answer.is_valid():
		answer.call(saved.error)

func _take_back(change: RuleChange) -> void:
	var layer: InputProfile = change.layer
	for key: String in change.before:
		var stands: String = layer.line_of("action|" + key) if layer.actions.has(key) else ""
		if stands == change.after[key]:
			layer.put_line("action|" + key, change.before[key])
	var now: Dictionary[String, Dictionary] = layer.actions.duplicate()
	layer.actions.clear()
	for key: String in change.order:
		if now.has(key):
			layer.actions[key] = now[key]
	layer.actions.merge(now)
	restack()
	changed.emit("edited", layer)
	if tree.saving(tree.own_path(layer)):
		tree.save(layer)

func rules_of(rule: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for action: Dictionary in effective_actions():
		if InputProfile.rule_of(action) == rule:
			out.append(action)
	return out

## The Gags in effect, in order.
func gags() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for action: Dictionary in effective_actions():
		if InputProfile.rule_of(action) == "gag":
			out.append(action)
	return out

func _listing(rule: String) -> String:
	var lines: PackedStringArray = []
	var number: int = 0
	var verb: String = "#" + rule
	for action: Dictionary in effective_actions():
		if InputProfile.rule_of(action) != rule or (rule == "reaction" and Reactions.is_system(action)):
			continue
		number += 1
		var state: String = "" if bool(action["on"]) else ", off"
		if _tripped.has(str(action["key"])):
			state = ", off this session: it fired too often"
		var line: String = InputProfile.action_line(action).trim_prefix(verb + " ")
		var count: int = fates.hits(str(action["key"])) if rule != "action" else 0
		lines.append("%d. %s (%s%s%s)" % [number, line, action["layer"], state, ", %d hits" % count if count > 0 else ""])
	var after: String = "\n" + reactions.overview() if rule == "reaction" else ""
	if lines.is_empty():
		return "No %ss yet. %s" % [RULE_NAMES[rule], RULE_HINTS[rule]] + after
	return "%ss:\n" % RULE_NAMES[rule] + "\n".join(lines) + after

func forget_partial() -> void:
	_partial = ""
	_partial_places.clear()

## Terminal output of MUME's as it arrives (a chunk; `go_ahead` where it ends at a prompt): each whole line heard
## (hear()). What follows the last newline waits for the next chunk; at a go-ahead it is the prompt, which no action
## hears (powwow's #prompt is not here).
func hear_output(text: String, go_ahead: bool = false, places: Array = []) -> void:
	var whole: String = _partial + text
	var held: Array[Dictionary] = _partial_places
	if not places.is_empty():
		var before: int = LineFates.width_of(AnsiText.strip(whole)) - LineFates.width_of(AnsiText.strip(text))
		held = held + LineFates.places_within(places, -before, before + LineFates.width_of(AnsiText.strip(text)))
	var lines: PackedStringArray = whole.split("\n")
	_partial = "" if go_ahead else lines[-1]
	lines.remove_at(lines.size() - 1)
	var heard: Array[Array] = []
	var at: int = 0
	for line: String in lines:
		var plain: String = AnsiText.strip(line)
		var width: int = 0 if held.is_empty() else LineFates.width_of(plain)
		heard.append([plain, LineFates.places_within(held, at, width)])
		at += width + 1
	_partial_places = LineFates.places_within(held, at, 0 if held.is_empty() else LineFates.width_of(AnsiText.strip(_partial)))
	for one: Array in heard:
		var plain: String = one[0]
		if listening.call():
			line_heard.emit(fates.clean(plain))
		hear(plain, one[1])

## One line of MUME's: every action that is on and matches runs its commands, each run bounded as a typed line is.
## Not while a command runs (the line is what it produced), and not a Gag
## (those act on the Log: fate_of_entry()). Returns how many actions fired.
func hear(raw: String, places: Array = []) -> int:
	var line: String = fates.clean(raw)
	if line.is_empty() or _running > 0 or not listening.call():
		return 0
	_actions_built()
	var fate: Dictionary = fates.evaluate_line(raw, "", false, {}, PackedStringArray(), false, true, places)
	var fired: int = 0
	var known: Dictionary = _by_key.duplicate()
	for heard: Dictionary in fate.get("actions", []):
		var action: Dictionary = known.get(str(heard["id"]), {})
		if action.is_empty() or not _still_on(action) or not _may_fire(action):
			continue
		fired += 1
		var label: String = str(action["label"])
		var source: String = "action %s" % (label if not label.is_empty() else str(action["pattern"]))
		action_matched.emit(source, line, heard["captures"])
		run_rule(source, str(action["commands"]), heard["captures"])
	return fired

func _still_on(action: Dictionary) -> bool:
	_actions_built()
	var key: String = str(action["key"])
	var now: Dictionary = _by_key.get(key, {})
	return not now.is_empty() and bool(now["on"]) and now["pattern"] == action["pattern"] and not _tripped.has(key)

func run_rule(source: String, commands: String, context: Dictionary) -> void:
	rule_ran.emit(source, commands)
	_run_as(source, _run_line.bind(commands, context, 0, true))

func run_timer(source: String, command: String, values: Dictionary) -> void:
	var outer: bool = timed
	timed = true
	_run_as(source, _run_command.bind(command, values, 0, true))
	timed = outer

func _run_as(source: String, body: Callable) -> void:
	var saved: Array = _enter()
	as_rule(source, body)
	_leave(saved)

func as_rule(source: String, body: Callable) -> void:
	if rule.is_empty() and rule_starts.is_valid():
		rule_starts.call()
	var outer: String = rule
	rule = source
	body.call()
	rule = outer

func wants_event(event: String) -> bool:
	_actions_built()
	return _events.has(event)

func in_event() -> bool:
	return _in_event

func hear_event(event: String, payload: Variant) -> int:
	if not wants_event(event) or _in_event or not _hears_event(event):
		return 0
	var context: Dictionary = GmcpValues.flat(EventNames.ROOT, payload)
	if _running > 0:
		if _later_events.size() < MAX_COMMANDS:
			_later_events.append({"event": event, "context": context})
		return 0
	return _run_event(event, context)

func _hears_event(event: String) -> bool:
	return EventNames.outside_play(event) or bool(listening.call())

func _run_later_events() -> void:
	if _later_events.is_empty():
		return
	var due: Array[Dictionary] = _later_events
	_later_events = []
	var own: Array = [_commands, _text, _stopped]
	for heard: Dictionary in due:
		var event: String = heard["event"]
		var context: Dictionary = heard["context"]
		if wants_event(event) and _hears_event(event):
			_run_event(event, context)
	_commands = own[0]
	_text = own[1]
	_stopped = own[2]

func _run_event(event: String, context: Dictionary) -> int:
	var fired: int = 0
	var outer: String = withheld
	_in_event = true
	withheld = EventNames.NO_SENDS if EventNames.outside_play(event) else ""
	for action: Dictionary in _events[event]:
		if not _still_on(action) or not _may_fire(action):
			continue
		fired += 1
		var label: String = str(action["label"])
		run_rule(EVENT_SOURCE + (label if not label.is_empty() else event), str(action["commands"]), context)
	withheld = outer
	_in_event = false
	return fired

func forget_fired() -> void:
	_fired.clear()
	_tripped.clear()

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
		var verb: String = InputProfile.rule_of(action)
		var label: String = str(action["label"])
		said.emit("%s %s fired %d times in %d seconds: off for this session (#%s +%s to switch it on again)." % [RULE_NAMES[verb],
			label if not label.is_empty() else str(action["pattern"]), FIRE_LIMIT, int(FIRE_WINDOW_S), verb,
			label if not label.is_empty() else "LABEL"], true)
		changed.emit("tripped", character)
		return false
	kept.append(now)
	_fired[key] = kept
	return true

func rule_fates() -> LineFates:
	_actions_built()
	return fates

func fate_of_entry(entry: Dictionary) -> Dictionary:
	_actions_built()
	var own: bool = bool(entry.get("local", false)) or "echo" in entry.get("tags", [])
	var plain: String = str(entry.get("plain", AnsiText.strip(str(entry.get("text", "")))))
	var given: Dictionary = {"level": int(entry.get("priority", 2)), "route": str(entry.get("route", "log")), "rule": TypedRead.text(entry, "rule")}
	var fate: Dictionary = fates.evaluate_line(plain, str(entry.get("text", "")), own, given, PackedStringArray(), true, false)
	if not fate.is_empty():
		fate["style"] = fates.style_of(fate, str(entry.get("text", "")), plain)
	return fate
