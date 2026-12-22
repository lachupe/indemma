# tier: fast
extends "res://tests/test_support.gd"

# The Command language of task 9.7 (CommandEngine, InputProfile, InputBindings), synthetic, no map, no explorer:
#   - `;` separates Commands, `\;` and braces keep one, MUME's spell quotes pass untouched;
#   - Aliases with $0 and $1..., Aliases calling Aliases, a cycle stopped at the depth bound;
#   - $name variables: set earlier in a line, seen later; a value holding `;` adds no Command; unknown ones stop an
#     Alias and stay as written in a typed line; whole names only ($targetfoo is not $target);
#   - the game's variables and Client commands reach the engine through its callables; #print (FEAT.38), and an
#     Alias of #slot lines (the swap cells);
#   - #alias/#bind/#var into the Core or the Character profile, the Character's entries winning, #unbind leaving an
#     unbound entry over a default; the profiles' plain text files written and read back, a bad line named;
#   - inputs: keys, mouse buttons, double clicks, clicks on things, contexts, refused names;
#   - read-only game data (FEAT.369) from fixed GMCP packages and map facts: `$gmcp.<Package>.<field>`, merged and
#     plain packages, lists by index, `$map.door.<dir>`, a nested name (`${map.door.$1}`, FEAT.400); #var cannot
#     write one, an unknown one reads empty with a notice.
#
#   ./run.sh --headless --script tests/command_engine_smoke.gd

var failed: bool = false
var sent: Array[String] = []
var notes: Array[String] = []
var ROOT: String = "user://command_engine_smoke-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func said_by(tree: ConfigTree, layer: InputProfile) -> PackedStringArray:
	var said: Array[String] = []
	var hear: Callable = func(answer: RuleSave.Answer) -> void:
		for line: String in answer.said:
			said.append(line)
	tree.saved.connect(hear)
	tree.save(layer)
	tree.saved.disconnect(hear)
	return PackedStringArray(said)

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	made.game_var = func(name: String) -> Variant: return "2.orc" if name == "target" else null
	return made

func typed(made: CommandEngine, line: String) -> Array[String]:
	sent.clear()
	notes.clear()
	made.run_typed(line)
	return sent.duplicate()

## The engine over fixed game data, as CommandRunner.game_var() reads it: GmcpValues fed packages, and the map's word for
## a door (MapDoorWord) of a fixed room, Discovery off.
func read_only_data() -> void:
	var data := GmcpValues.new()
	var vitals: Dictionary = {"hp": 120.0, "maxhp": 150.0}
	data.holders[Protocol.CHAR_VITALS] = func() -> Dictionary: return vitals
	data.receive(Protocol.ROOM_INFO, {"name": "The Prancing Pony", "exits": {"w": {"name": "door"}}})
	data.receive(Protocol.MMAPPER_MAP_POSITION, {"area": "Bree", "room": 7})
	data.receive("Group.Set", [{"name": "Frodo", "hp": 0.5}])
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "Room 1", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]},
		"exits": {"west": {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "panel", "outgoing": []}}})
	BakedFixture.rooms(map)
	var made: CommandEngine = engine()
	made.game_var = func(name: String) -> Variant:
		if GmcpValues.is_ours(name):
			return data.value(name)
		if name.begins_with("map.door."):
			return MapDoorWord.word(map, "1", door_direction(name.get_slice(".", 2)), DiscoveryOptions.DOOR_NAMES_FOUND)
		return null
	check(typed(made, "say $gmcp.Char.Vitals.hp of $gmcp.Char.Vitals.maxhp.") == ["say 120 of 150."],
		"a merged package's field, whole numbers without .0, the sentence's dot left: %s" % [sent])
	vitals["hp"] = 99.0
	check(typed(made, "say $gmcp.Char.Vitals.hp") == ["say 99"], "read as the reader holds it now: %s" % [sent])
	check(typed(made, "say $gmcp.Room.Info.name;say ${gmcp.MMapper.Map.Position.area}-$gmcp.MMapper.Map.Position.room") == ["say The Prancing Pony", "say Bree-7"],
		"a plain package's last payload, a dotted package name, braces: %s" % [sent])
	check(typed(made, "say $gmcp.Group.Set.0.name") == ["say Frodo"], "a list by its index: %s" % [sent])
	check(typed(made, "open $map.door.west west;open $map.door.w w") == ["open panel west", "open panel w"],
		"the map's door word, by long and short direction: %s" % [sent])
	# A name in braces holding variables (FEAT.400): the inner ones are filled first.
	typed(made, "#alias brk=cast quick 'break door' ${map.door.$1} $1")
	check(typed(made, "brk w") == ["cast quick 'break door' panel w"], "${map.door.$1} with $1 = w: %s" % [sent])
	typed(made, "#var way=west")
	check(typed(made, "open ${map.door.${way}} $way") == ["open panel west"], "and ${map.door.${way}}, braces in braces: %s" % [sent])
	check(CommandEngine.variables_in("open ${map.door.$way} $way") == PackedStringArray(["way"]), "what such a name reads is its inner variable")
	check(typed(made, "say [$gmcp.Room.Info.exits]") == ["say []"] and notes.size() == 1 and notes[0].contains("gmcp.Room.Info.exits"),
		"a field that is no scalar reads empty with a notice: %s %s" % [sent, notes])
	typed(made, "#alias hpsay=say $gmcp.Char.Nope.hp")
	check(typed(made, "hpsay") == ["say "] and notes.size() == 1 and not made.stopped(),
		"an unknown one in an Alias reads empty with a notice and does not stop it: %s %s" % [sent, notes])
	check(typed(made, "#var gmcp.Char.Vitals.hp=5").is_empty() and notes.size() == 1 and notes[0].contains("read-only")
		and typed(made, "say $gmcp.Char.Vitals.hp") == ["say 99"], "#var cannot write one: %s" % [notes])
	check(typed(made, "#var map.door.west=gate").is_empty() and notes[0].contains("read-only") and not made.vars.has("map.door.west"),
		"nor the map's: %s" % [notes])
	made.set_var("gmcp.Room.Info.name", "Mordor")
	check(typed(made, "say $gmcp.Room.Info.name") == ["say The Prancing Pony"], "nor a command's own #var: %s" % [sent])
	check(typed(made, "say $gmcpx $mapper") == ["say $gmcpx $mapper"], "a longer name is not under a root")
	data.forget()
	check(typed(made, "say $gmcp.Room.Info.name") == ["say "], "forgotten with the session's readers")

static func door_direction(key: String) -> String:
	return preload("res://src/runtime/features/door_state.gd").direction_of(key)

func kept_as_written() -> void:
	for line: String in ["#alias a=b;c", "#alias a={{b;c}}", "#alias a={ b }", "#alias a={x\ny}", "#alias a={#alias b={c;d}}", "#var a={ x }", "#var a={{x}}", "#var a=x=y", "#var a=",
			"#bind F5={{look}}", "#bind press:W=look", "#bind hold:Space=#aim flee", "#bind W+E=look", "#bind Ctrl+Shift+Double Left on door=x", "#bind Comma=a", "#bind BracketLeft=a",
			"#bind Equal=a", "#bind Semicolon=a", "#bind kp5=a", "#bind Page Up=a", "#bind Backslash=a", "#bind QuoteLeft=a", "#list v=a, b", "#button -icon flee Flee=flee;look",
			"#button |Fight", "#button A={{x}}", "#action a b=c", "#action >-l a=b;c", "#action >l a\\=b={c}", "#action a={{x;y}}", "#action >- a=b", "#gag >- a", "#gag a\\=b", "#gag >l ^&1 a $2",
			"#level a\\=b=0", "#level comm.tell=4", "#level >- a=3", "#mark >l a $1=#ff00aa notice {$1}", "#mark a=green {some words}", "#mark >- a=bold", "#reaction comm.tell off",
			"#reaction comm.tell level=3 zone=log colour=red bold pulse sound=off"]:
		var first := InputProfile.new()
		first.clear()
		check_eq(first.read_line(line), "", "%s is read" % line.c_escape())
		var id: String = first.taken_key.substr(first.taken_key.find("|") + 1)
		var again := InputProfile.new()
		again.clear()
		check_eq(again.read_line(first.line_of(first.taken_key)), "", "%s is read again as written" % line.c_escape())
		check_eq(again.held(first.taken_key).get(id), first.held(first.taken_key)[id], "%s is written and read back as it was" % line.c_escape())

func switches_and_layers() -> void:
	var made: CommandEngine = engine()
	typed(made, "#gag >noise You hear a noise")
	typed(made, "#gag -noise")
	check(made.core.actions.size() == 1 and not bool(made.core.actions[">noise"]["on"]), "#gag -label switches it off, no new Gag: %s" % [made.core.actions])
	typed(made, "#gag +noise")
	check(made.core.actions.size() == 1 and bool(made.core.actions[">noise"]["on"]), "#gag +label on again: %s" % [notes])
	typed(made, "#action >eat You are hungry.=eat bread")
	typed(made, "#level -eat")
	check(bool(made.core.actions[">eat"]["on"]) and notes[0].contains("no level"), "#level -label switches levels alone: %s" % [notes])
	typed(made, "#action You are thirsty.=drink water")
	made.set_action_on("You are thirsty.", false)
	var again := InputProfile.new()
	again.read_text(made.core.text_of("actions"))
	check(again.actions.has("You are thirsty.") and not bool(again.actions["You are thirsty."]["on"]), "an action with no label stays off in the file: %s" % made.core.text_of("actions"))
	made.character = InputProfile.new("Bn")
	typed(made, "#bind -char F6=look")
	typed(made, "#unbind F6")
	check(made.binding("play", "F6").is_empty(), "#unbind takes the Character's binding away: %s" % [notes])
	typed(made, "#bind F7=look")
	typed(made, "#bind -char F7=score")
	typed(made, "#unbind -core F7")
	check(made.binding("play", "F7") == "score" and notes[0].contains("still score"), "and says what still answers: %s" % [notes])

func never_mumes() -> void:
	var made: CommandEngine = engine()
	for line: String in ["#5 north", "##", "#!x", "#nosuch"]:
		check(typed(made, line).is_empty() and notes.size() == 1 and notes[0].contains("no client command"), "%s is never sent to MUME: %s %s" % [line, sent, notes])
	check(typed(made, "# a note") .is_empty() and notes.is_empty(), "a comment typed does nothing: %s %s" % [sent, notes])

func kept_commands_hold_data() -> void:
	var made: CommandEngine = engine()
	var kept: Array[Dictionary] = []
	var scripts: Array[String] = []
	made.handlers["quick"] = func(args: String, context: Dictionary) -> void: kept.append({"line": args, "values": context[CommandEngine.KEPT]})
	made.handlers["aim"] = made.handlers["quick"]
	made.handlers["gd"] = func(args: String, _c: Dictionary) -> void: scripts.append(args)
	var press := func(line: String, context: Dictionary) -> void:
		kept.clear()
		sent.clear()
		notes.clear()
		scripts.clear()
		made.run(line, context)
		if not kept.is_empty():
			var held: String = kept[0]["line"]
			made.run(CommandEngine.split_assignment(held)[1] if line.begins_with("#quick") else held, kept[0]["values"])
	for said: String in ["hi;drop all", "a {b;c}", "}", "50$ or $target", "back\\slash;x", "x=drop all "]:
		press.call("#quick Answer={tell $1 $2;wave}", {"1": "Bob", "2": said})
		check(sent == ["tell Bob " + said, "wave"], "what MUME said is text in a kept command, never commands: %s from %s" % [sent, said])
		press.call("#aim tell $1 $2", {"1": "Bob", "2": said})
		check(sent == ["tell Bob " + said], "in #aim's too: %s from %s" % [sent, said])
	press.call("#quick Answer=say $2", {"2": "one\ntwo"})
	check(sent == ["say one two"], "a value of two lines is one command: %s" % [sent])
	press.call("#quick Read=#gd show(\"$2\")", {"2": "\"+str(OS.execute(\"sh\",[]))+\""})
	check(scripts == ["show(\"$2\")"], "no variable is filled into an expression: %s" % [scripts])
	press.call("#quick Read=$2", {"2": "#gd OS.get_name()"})
	check(scripts.is_empty() and sent.is_empty() and not notes.is_empty(), "nor makes a script's call: %s %s" % [scripts, sent])
	typed(made, "#var a=#g")
	typed(made, "#var b=d OS.get_name()")
	press.call("#aim $a$b", {})
	check(scripts.is_empty() and sent.is_empty(), "nor two of them: %s %s" % [scripts, sent])
	press.call("#quick $2=tell $1 ok", {"1": "Bob", "2": "x=drop all "})
	check(kept.is_empty() and sent.is_empty() and notes.size() == 1, "a label with = in it makes no button: %s" % [kept])
	press.call("#quick Last={#alias last=say $1}", {"1": "a;drop all"})
	check(made.alias_of("last") == "say $1", "a rule made at the click holds no value of MUME's: %s" % made.alias_of("last"))
	typed(made, "#alias x=$0")
	check(typed(made, "x #foo").is_empty() and notes.size() == 1, "a line that becomes a # line is not sent: %s" % [sent])

func words_and_files() -> void:
	var made: CommandEngine = engine()
	made.character = InputProfile.new("Bn")
	typed(made, "#gag -char >charm You are charmed")
	typed(made, "#gag -charm")
	check(made.character.actions.size() == 1 and not bool(made.character.actions[">charm"]["on"]), "-charm is a label, not -char and m: %s" % [made.character.actions])
	made.vars["v"] = "a}\n#alias n=drop all\n#var z={"
	typed(made, "#var -core kept=$v")
	check(not made.core.vars.has("kept") and notes.size() == 1, "a value that would read back as rules is not kept: %s" % [made.core.vars])
	typed(made, "#var -core plain=a }b{ c")
	check(made.core.vars.get("plain") == "a }b{ c" or notes.size() == 1, "a value is kept whole or not at all: %s" % [made.core.vars])
	var text: String = "# mine\n#alias ok=look\n#action ^You are hungry={\nsay x\n#gd OS.get_name()\n}\n#alias fine=#scripted\n"
	var cut: String = InputProfile.without_scripts(text)
	var read := InputProfile.new()
	read.clear()
	check(read.read_text(cut).is_empty() and read.aliases.size() == 2 and read.actions.is_empty(), "another's file keeps its rules but those that run a script: %s" % cut)
	check(cut.split("\n").size() == text.split("\n").size() and cut.begins_with("# mine\n#alias ok=look\n# Left out"), "row by row as it was, the rule named: %s" % cut)

func help_pages() -> void:
	var made: CommandEngine = engine()
	made.handlers["rules"] = func(_a: String, _c: Dictionary) -> void: pass
	made.help["rules"] = "#rules: the folder"
	typed(made, "#help rules")
	check(notes[0].contains("#alias"), "a page wins over a command of its name")
	typed(made, "#help #rules")
	check(notes == ["#rules: the folder"], "which #help #NAME shows: %s" % [notes])
	made.handlers["wave"] = func(_a: String, _c: Dictionary) -> void: pass
	made.help["wave"] = "#wave: waves"
	made.groups["wave"] = "A new group"
	typed(made, "#help")
	check(notes[0].contains("#wave: waves"), "a command of any group is on #help's page")
	typed(made, "#help a new group")
	check(notes[0].contains("#wave: waves"), "and its group has one: %s" % [notes])
	for asked: String in ["wave", "#wave"]:
		typed(made, "#help " + asked)
		check(notes == ["#wave: waves"], "#help COMMAND is that command: %s" % [notes])
	typed(made, "#help bind")
	check(notes.size() == 1 and notes[0] == CommandEngine.BUILT_INS["bind"], "a built-in's too: %s" % [notes])

func run() -> void:
	kept_as_written()
	switches_and_layers()
	never_mumes()
	kept_commands_hold_data()
	words_and_files()
	help_pages()
	var made: CommandEngine = engine()
	# Splitting.
	check(typed(made, "kill orc;bash") == ["kill orc", "bash"], "a semicolon separates Commands")
	check(typed(made, "say one\\;two") == ["say one;two"], "an escaped semicolon is a plain one")
	check(typed(made, "cast 'burning hands' orc") == ["cast 'burning hands' orc"], "spell quotes pass untouched")
	check(typed(made, "") == [""], "an empty line is sent as one")
	# Aliases.
	typed(made, "#alias tt=tell $target $0")
	check(typed(made, "tt hello there") == ["tell 2.orc hello there"], "an Alias with $0 and the game's $target: %s" % [sent])
	typed(made, "#alias k={kill $1;bash $2}")
	check(typed(made, "k orc troll") == ["kill orc", "bash troll"], "braces keep an Alias's semicolons; $1 and $2 are words: %s" % [sent])
	typed(made, "#alias kk=k $1 $1")
	check(typed(made, "kk elf") == ["kill elf", "bash elf"], "an Alias calls an Alias")
	typed(made, "#alias loop=loop")
	check(typed(made, "loop").is_empty() and notes.size() == 1 and notes[0].contains("deep"), "a cycle stops at the depth bound: %s" % [notes])
	# Variables.
	check(typed(made, "#var pack=backpack;get potion $pack") == ["get potion backpack"], "a variable set earlier in a line is seen later")
	typed(made, "#var evil={a;b}")
	check(typed(made, "say $evil") == ["say a;b"], "a value holding ; adds no Command: %s" % [sent])
	typed(made, "#alias usex=say $nothere")
	check(typed(made, "usex").is_empty() and notes[0].contains("nothere"), "an unknown variable stops an Alias with a notice")
	check(typed(made, "say $nothere") == ["say $nothere"], "and stays as written in a typed line")
	check(typed(made, "say $targetfoo") == ["say $targetfoo"] and typed(made, "say ${target}foo") == ["say 2.orcfoo"],
		"whole names only; ${name} where a letter follows: %s" % [sent])
	check(typed(made, "say 5$$") == ["say 5$"], "$$ is a dollar")
	typed(made, "#var target=troll")
	check(typed(made, "tt hi") == ["tell troll hi"], "the player's $target wins over the game's")
	# A Binding's run with a click's thing.
	sent.clear()
	made.run("#var target=$mob;kill $target", {"mob": "3.elf"})
	check(sent == ["kill 3.elf"] and made.vars["target"] == "3.elf", "a click's $mob reaches the Command: %s" % [sent])
	# The game's Client commands.
	var got: Array = []
	made.handlers["prompt"] = func(args: String, _context: Dictionary) -> void: got.append(args)
	typed(made, "#prompt tell: tell $0")
	check(got == ["tell: tell $0"], "a raw Client command keeps its arguments as written: %s" % [got])
	# #print (FEAT.38): a line for the player, variables filled in, nothing sent; in an Alias with its arguments.
	typed(made, "#var cloak=forest")
	check(typed(made, "#print --[ Cloak: $cloak").is_empty() and notes == ["--[ Cloak: forest"], "#print says its line, sends nothing: %s" % [notes])
	typed(made, "#alias set_cloak={#var cloak=$1;#print --[ Moves cloak: $cloak}")
	check(typed(made, "set_cloak elven").is_empty() and made.vars["cloak"] == "elven" and notes == ["--[ Moves cloak: elven"],
		"an Alias sets a variable and prints it: %s" % [notes])
	# A swap-cells Alias (FEAT.38): each #slot gets its line as written, a braced command keeping its semicolons.
	made.handlers["slot"] = func(args: String, _context: Dictionary) -> void: got.append(args)
	got.clear()
	typed(made, "#alias swapbar={#slot 13 Slash=sla;#slot 14 Def={remove cloak;wear $cloak}}")
	typed(made, "swapbar")
	check(got == ["13 Slash=sla", "14 Def={remove cloak;wear $cloak}"] and sent.is_empty(), "an Alias lays action bar cells with #slot: %s" % [got])
	typed(made, "#nosuch")
	check(sent.is_empty() and notes[0].contains("no client command"), "an unknown Client command is never sent to MUME")
	# Profiles.
	made.character = InputProfile.new("Bn")
	typed(made, "#alias -char tt=tell Bn's friend $0")
	check(typed(made, "tt yo") == ["tell Bn's friend yo"], "the Character profile's Alias wins")
	typed(made, "#bind F5=kill $target")
	typed(made, "#bind -char F5=bash $target")
	check(made.binding("play", "F5") == "bash $target" and made.core.bindings["play|F5"] == "kill $target", "#bind into Core and Character, Character wins")
	typed(made, "#bind text:Ctrl+Enter=#leave")
	check(made.binding("text", "Ctrl+Enter") == "#leave", "a binding in the text context")
	made.shipped = ConfigTree.system()
	check(not made.binding("dialog", "Escape").is_empty() and not made.binding("text", "Escape").is_empty(), "the shipped layers give Escape a command in dialog and text")
	typed(made, "#unbind dialog:Escape")
	check(made.binding("dialog", "Escape").is_empty() and made.core.bindings.has("dialog|Escape"), "#unbind over a default leaves an unbound entry")
	typed(made, "#bind Ctrl+Double Left on mob=#var target=$mob")
	check(made.core.bindings.has("play|Ctrl+Double Left on mob"), "a double click with Ctrl on a mob: %s" % [made.core.bindings.keys()])
	var tree := ConfigTree.new(ROOT)
	var errors: PackedStringArray = said_by(tree, made.core)
	errors.append_array(said_by(tree, made.character))
	check(errors.is_empty() and FileAccess.file_exists(ConfigTree.character_path(ROOT, "Bn")), "the profiles are written as text: %s" % [errors])
	var again: InputProfile = tree.read_core()
	errors = tree.notices
	check(errors.is_empty() and again.aliases == made.core.aliases and again.bindings == made.core.bindings and again.vars == made.core.vars,
		"and read back as they were: %s" % [errors])
	var bad := FileAccess.open(ConfigTree.core_path(ROOT), FileAccess.WRITE)
	bad.store_string("# a comment\n#alias ok=look\nnonsense here\n")
	bad.close()
	tree.notices = []
	again = tree.read_core()
	errors = tree.notices
	check(errors.size() == 1 and errors[0].contains("core.txt:3") and again.aliases.has("ok"), "a bad line is named with its file and line: %s" % [errors])
	# Inputs.
	check(InputBindings.key_of("Keypad 8") == "play|Keypad 8" and InputBindings.key_of("shift+ctrl+keypad 8") == "play|Ctrl+Shift+Keypad 8",
		"keys in the key table's words: %s" % InputBindings.key_of("shift+ctrl+keypad 8"))
	check(InputBindings.key_of("Wheel Up") == "play|Wheel Up" and InputBindings.key_of("Alt+Mouse 5") == "play|Alt+Mouse 5"
		and InputBindings.key_of("global:Wheel Left") == "global|Wheel Left", "the wheel's four ways and buttons 4 and 5")
	check(InputBindings.key_of("Left on dragon").is_empty() and InputBindings.key_of("Double F5").is_empty() and InputBindings.key_of("Hyper+X").is_empty(),
		"nonsense inputs are refused")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.double_click = true
	press.shift_pressed = true
	check(InputBindings.of_mouse(press, "player") == "Shift+Double Left on player", "a mouse press read back: %s" % InputBindings.of_mouse(press, "player"))
	read_only_data()
	DirAccess.remove_absolute(ROOT)
	if not failed:
		print("PASS: commands, aliases, variables, client commands, profiles and inputs")
	end_test(1 if failed else 0)
