# tier: fast
extends "res://tests/test_support.gd"

# FEAT.394's acceptance (ADR 0159): any rules file may `#include NAME`, and the include file is laid just under the layer
# that names it, so a later file wins. No golden of today's files: made-up include files in a scratch rules folder.
#   - order: default < Core's includes (nested ones under them) < Core < Character's includes < Character, for aliases,
#     bindings, variables, actions and buttons; each entry's origin is the file it came from (the keys window's column);
#   - a cycle and a missing file are notices, the rest still laid; a file named twice is laid once;
#   - a saved profile keeps its #include line; #include / #uninclude typed, and #include alone lists the files;
#   - the player's include/NAME.txt stands in for a shipped one; every shipped include file reads without an error;
#   - the one-time pass adds `#include aza` to a folder in use before, once, with a .bak, and not to a new folder.
#
#   ./run.sh --headless --script tests/config_include_smoke.gd

var ROOT: String = "user://config_include_smoke-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func write(name: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ROOT.path_join(ConfigIncludes.FOLDER))
	AtomicFile.write_text(ROOT.path_join(ConfigIncludes.FOLDER).path_join(name + ".txt"), text)

func engine_of(core_text: String, character_text: String = "") -> CommandEngine:
	var engine := CommandEngine.new()
	engine.shipped = InputBindings.new().shipped()
	engine.includes.root = ROOT
	engine.core.read_text(core_text, "aliases.txt", "aliases")
	engine.character = InputProfile.new("Bob")
	engine.character.read_text(character_text, "aliases-bob.txt", "aliases")
	return engine

func order() -> void:
	write("outer", "#include inner\n#alias aa=outer\n#alias bb=outer\n#bind F5=say outer\n#var v=outer\n#action >hi Hello=say outer\n#gag >noise You hear a noise\n")
	write("inner", "#alias aa=inner\n#alias cc=inner\n#button Inner=say inner\n")
	write("late", "#alias bb=late\n#alias dd=late\n")
	var engine: CommandEngine = engine_of("#include outer\n#alias cc=core\n", "#include late\n#alias dd=bob\n")
	var notices: PackedStringArray = engine.restack()
	check(notices.is_empty(), "nothing to say about a clean stack: %s" % [notices])
	var own: Array = engine.own_layers().map(func(layer: InputProfile) -> String: return layer.name)
	check_eq(own, ["include:inner", "include:outer", "core", "include:late", "character:Bob"],
		"the Core's includes (nested under them) under the Core, the Character's under the Character")
	var aliases: Dictionary = engine.effective_aliases()
	check_eq(aliases["aa"], ["outer", "include:outer"], "the includer wins over what it includes")
	check_eq(aliases["cc"], ["core", "core"], "the Core's own line wins over its include")
	check_eq(aliases["bb"], ["late", "include:late"], "the Character's include wins over the Core")
	check_eq(aliases["dd"], ["bob", "character:Bob"], "the Character wins over all")
	check(engine.alias_of("aa") == "outer" and engine.has_alias("cc"), "alias_of reads the same stack")
	check(engine.effective_aliases().has("oe"), "the shipped core's aliases are laid under everything")
	check_eq(engine.effective_bindings()["play|F5"], ["say outer", "include:outer"], "a binding's origin is its file")
	engine.start_vars(true)
	check(engine.vars.get("v", "") == "outer", "a variable's starting value from an include file")
	check(engine.effective_actions().any(func(a: Dictionary) -> bool: return a["layer"] == "include:outer" and a["label"] == "hi"),
		"an included action is in effect")
	check(engine.set_action_on("hi", false) and engine.core.actions.has(">hi") and not bool(engine.core.actions[">hi"]["on"]),
		"switching an included action off copies it into the profile that includes it")
	read_only_gags(engine)
	var buttons: Array = engine.effective_buttons().map(func(b: Array) -> String: return str(b[2]))
	check_eq(buttons, ["include:inner"], "a profile's buttons are its includes' and its own")
	var resolver := InputBindings.new()
	resolver.lay(engine.own_layers())
	check(resolver.source_of("play|F5") == "include:outer", "the resolver names the include file as the source")
	var files: PackedStringArray = engine.files_text()
	check(files.size() >= 6 and files[0].begins_with("default") and " < ".join(files).contains("include:inner (")
		and " < ".join(files).contains("named by core"), "the files laid, lowest first, with who named each: %s" % [files])

## FIX.801: the Gags #gag lists (an include file's, a shipped one) are the ones #ungag and the switches reach, through
## one lookup: read only where they stand, they are switched off in the profile above them, and removing that copy
## lets the read-only one apply again.
func read_only_gags(engine: CommandEngine) -> void:
	var listed: Callable = func(layer: String, on: bool) -> bool:
		return engine.gags().any(func(a: Dictionary) -> bool: return a["label"] == "noise" and a["layer"] == layer and bool(a["on"]) == on)
	check(listed.call("include:outer", true), "#gag lists the include file's Gag")
	engine.run_typed("#ungag noise")
	check(engine.core.actions.has(">noise") and not bool(engine.core.actions[">noise"]["on"]) and listed.call("core", false),
		"#ungag of an include file's Gag switches it off in the profile above it, not 'no Gag'")
	engine.run_typed("#ungag noise")
	check(not engine.core.actions.has(">noise") and listed.call("include:outer", true),
		"#ungag of that copy removes it: the include file's Gag applies again")
	check(engine.set_action_on("noise", false) and not bool(engine.core.actions[">noise"]["on"]), "the switch reaches it by the same lookup")
	engine.run_typed("#ungag noise")
	var rain: Dictionary = InputProfile.parse_gag(">rain It starts to rain")
	engine.shipped[0].actions[InputProfile.action_key(rain)] = rain
	engine.rules_edited()
	check(engine.set_action_on("rain", false) and engine.core.actions.has(">rain") and not bool(engine.core.actions[">rain"]["on"]),
		"a shipped Gag is switched off in the Core profile")
	check(str(engine.gags()[0]["label"]) == "rain", "the shipped Gag lists first")
	engine.run_typed("#ungag 1")
	check(not engine.core.actions.has(">rain") and engine.gags().any(func(a: Dictionary) -> bool: return a["label"] == "rain" and bool(a["on"])),
		"#ungag N reaches the N-th Gag #gag lists: the Core's copy goes, the shipped Gag applies again")

func faults() -> void:
	write("ring1", "#include ring2\n#alias r1=one\n")
	write("ring2", "#include ring1\n#alias r2=two\n")
	write("twice", "#alias tw=once\n")
	var engine: CommandEngine = engine_of("#include ring1\n#include nothing-here\n#include twice\n#include Bad.Name\n", "#include twice\n")
	var notices: PackedStringArray = engine.restack()
	check(Array(notices).any(func(n: String) -> bool: return n.contains("cycle") and n.contains("ring1 > ring2 > ring1")),
		"a cycle is a notice naming the chain: %s" % [notices])
	check(Array(notices).any(func(n: String) -> bool: return n.contains("nothing-here") and n.contains("no include file")),
		"a missing file is a notice: %s" % [notices])
	check(engine.has_alias("r1") and engine.has_alias("r2") and engine.has_alias("tw"), "the rest is still laid")
	check(engine.own_layers().filter(func(l: InputProfile) -> bool: return l.name == "include:twice").size() == 1,
		"a file named twice is laid once")
	var bad := InputProfile.new()
	check(bad.read_text("#include Bad.Name\n#include\n", "x.txt").size() == 2, "an include line with no good name is refused")

func saving() -> void:
	var folder: String = ROOT.path_join("save")
	var profile := InputProfile.new()
	profile.read_text("#include gear\n#alias zz=look\n", "aliases.txt", "aliases")
	profile.read_text("#include doors\n#bind F5=look\n", "bindings.txt", "bindings")
	profile.save_to(folder)
	var again := InputProfile.new()
	again.load_from(folder)
	check(again.includes.keys() == ["gear", "doors"] and again.includes["doors"] == "bindings", "a saved profile keeps its include lines")
	check(FileAccess.get_file_as_string(folder.path_join("bindings.txt")).begins_with("#include doors\n"), "first, in the file they stood in")
	var engine: CommandEngine = engine_of("")
	var said: Array[String] = []
	engine.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	engine.run_typed("#include gear")
	check(engine.core.includes.has("gear") and said.back().contains("added"), "#include NAME adds the line: %s" % [said.back()])
	engine.restack()
	engine.run_typed("#include")
	check(said.back().contains("include:gear") and said.back().contains("lowest first"), "#include alone lists the files: %s" % [said.back()])
	engine.run_typed("#uninclude gear")
	check(not engine.core.includes.has("gear"), "#uninclude takes it away")
	for connection: Dictionary in engine.said.get_connections():
		engine.said.disconnect(connection["callable"])

func shipped_files() -> void:
	var looked := ConfigIncludes.new(ROOT)
	for name: String in DirAccess.get_files_at(ConfigIncludes.SHIPPED):
		if not name.ends_with(".txt"):
			continue
		var layer := InputProfile.new()
		var errors: PackedStringArray = layer.read_text(FileAccess.get_file_as_string(ConfigIncludes.SHIPPED.path_join(name)), name)
		check(errors.is_empty() and not layer.is_empty(), "the shipped include file %s reads clean: %s" % [name, errors])
		var refused: PackedStringArray = InputBindings.new().lay([layer])
		check(refused.is_empty(), "and its bindings lay with none refused: %s" % [refused])
	check(looked.path_of("aza").begins_with("res://"), "aza is shipped")
	write("aza", "#alias mine=look\n")
	check(looked.path_of("aza").begins_with(ROOT), "the player's include/aza.txt stands in for the shipped one")
	DirAccess.remove_absolute(ROOT.path_join(ConfigIncludes.FOLDER).path_join("aza.txt"))

func migration() -> void:
	var used: String = ROOT.path_join("used")
	DirAccess.make_dir_recursive_absolute(used)
	AtomicFile.write_text(used.path_join("aliases.txt"), "#alias mgoto=#goto $1\n")
	var said: PackedStringArray = RulesMigration.migrate_includes(used)
	var text: String = FileAccess.get_file_as_string(used.path_join("aliases.txt"))
	check(said.size() == 1 and text.begins_with("#include aza\n") and text.contains("mgoto"), "a folder in use gets #include aza: %s" % text)
	check(FileAccess.get_file_as_string(used.path_join("aliases.txt.bak")) == "#alias mgoto=#goto $1\n", "the file before is kept")
	check(RulesMigration.migrate_includes(used).is_empty(), "it runs once")
	var fresh: String = ROOT.path_join("fresh")
	DirAccess.make_dir_recursive_absolute(fresh)
	check(RulesMigration.migrate_includes(fresh).is_empty() and not FileAccess.file_exists(fresh.path_join("aliases.txt")),
		"a new player's folder starts with the shipped core alone")

func run() -> void:
	order()
	faults()
	saving()
	shipped_files()
	migration()
	end_test()
