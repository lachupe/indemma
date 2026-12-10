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

func run() -> void:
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
	var errors: PackedStringArray = tree.save(made.core)
	errors.append_array(tree.save(made.character))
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
