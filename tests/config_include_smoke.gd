# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://config_include_smoke-%d" % OS.get_process_id()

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

func put(root: String, inside: String, text: String) -> void:
	var path: String = root.path_join(inside)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	AtomicFile.write_text(path, text)

func write(name: String, text: String) -> void:
	put(ROOT, "config/include/%s.txt" % name, text)

func read(root: String, inside: String) -> String:
	return FileAccess.get_file_as_string(root.path_join(inside))

func profile_of(text: String, character: String = "") -> InputProfile:
	var made := InputProfile.new(character)
	made.clear()
	made.read_text(text, "test.txt")
	return made

func engine_of(core_text: String, character_text: String = "", root: String = ROOT) -> CommandEngine:
	var engine := CommandEngine.new()
	engine.tree.root = root
	engine.core = profile_of(core_text)
	if not character_text.is_empty():
		engine.character = profile_of(character_text, "Bob")
	return engine

func engine_at(root: String, character: String = "") -> CommandEngine:
	var engine := CommandEngine.new()
	engine.tree.root = root
	engine.core = engine.tree.read_core()
	engine.character = engine.tree.read_character(character)
	engine.restack()
	return engine

func levels() -> void:
	var system: CommandEngine = engine_of("")
	check(system.effective_aliases().has("oe") and system.effective_aliases()["oe"][1] == "system",
		"system is read with no line naming it")
	var core: CommandEngine = engine_of("#alias oe=core way\n#alias only=core\n")
	check_eq(core.effective_aliases()["oe"], ["core way", "core"], "core wins over system")
	var both: CommandEngine = engine_of("#alias oe=core way\n#alias only=core\n#bind F5=say core\n#var v=core\n",
		"#include core\n#alias oe=bob way\n#bind F5=say bob\n#var v=bob\n")
	check_eq(both.effective_aliases()["oe"], ["bob way", "character:Bob"], "the character wins over core")
	check_eq(both.effective_aliases()["only"], ["core", "core"], "what the character does not say is core's")
	check_eq(both.effective_bindings()["play|F5"], ["say bob", "character:Bob"], "a binding by the same order")
	both.start_vars(true)
	check(both.vars.get("v", "") == "bob", "a variable by the same order")
	var names: Array = both.layers().map(func(layer: InputProfile) -> String: return layer.name)
	check(names.find("system") < names.find("core") and names.find("core") < names.find("character:Bob"),
		"the files are read system, core, character: %s" % [names])
	var alone: CommandEngine = engine_of("#alias only=core\n", "#alias mine=bob\n")
	check(not alone.has_alias("only") and alone.has_alias("mine") and alone.has_alias("oe"),
		"the character's file is the root: without #include core, core is not read")
	var fresh := InputProfile.new("Newcomer")
	check(fresh.includes.has(ConfigTree.CORE), "a character's file that is not there yet names core")
	var resolver := InputBindings.new()
	resolver.lay(both.own_layers())
	check(resolver.source_of("play|F5") == "character:Bob", "the key resolver lays the same order")

func where_it_stands() -> void:
	write("piece", "#alias aa=piece\n#alias bb=piece\n#alias cc=piece\n#bind F6=say piece\n#action >hi Hello=say piece\n#gag >noise You hear a noise\n#button Piece=say piece\n")
	var engine: CommandEngine = engine_of("#alias aa=before\n#alias bb=before\n#bind F6=say before\n#include piece\n#alias bb=after\n")
	check(engine.restack().is_empty(), "a clean stack has nothing to say")
	var aliases: Dictionary = engine.effective_aliases()
	check_eq(aliases["aa"], ["piece", "include:piece"], "an include wins over the lines before it")
	check_eq(aliases["bb"], ["after", "core"], "the lines after an include win over it")
	check_eq(aliases["cc"], ["piece", "include:piece"], "what only the include says is its own")
	check(engine.alias_of("aa") == "piece" and engine.alias_of("bb") == "after", "alias_of reads the same order")
	check_eq(engine.effective_bindings()["play|F6"], ["say piece", "include:piece"], "a binding before the include loses to it")
	var early: CommandEngine = engine_of("#alias dd=core\n", "#alias dd=early\n#include core\n#alias ee=late\n")
	check_eq(early.effective_aliases()["dd"], ["core", "core"], "core named after a character's line wins over that line")
	write("outer", "#alias nn=outer-before\n#include inner\n#alias mm=outer\n")
	write("inner", "#alias nn=inner\n#alias mm=inner\n")
	var nested: CommandEngine = engine_of("#include outer\n")
	check(nested.alias_of("nn") == "inner" and nested.alias_of("mm") == "outer", "an include's own includes by the same rule")
	check(engine.effective_actions().any(func(a: Dictionary) -> bool: return a["layer"] == "include:piece" and a["label"] == "hi"),
		"an included action is in effect")
	check(engine.set_action_on("hi", false) and engine.core.actions.has(">hi") and not bool(engine.core.actions[">hi"]["on"]),
		"switching an included action off copies it into the file that includes it")
	read_only_gags(engine)
	check_eq(engine.effective_buttons().map(func(b: Array) -> String: return str(b[2])), ["include:piece"],
		"a file's buttons are its includes' and its own")
	var files: PackedStringArray = engine.files_text()
	check(files[0].begins_with("system") and " < ".join(files).contains("include:piece (") and " < ".join(files).contains("named by core"),
		"the files read, lowest first, with who named each: %s" % [files])

func read_only_gags(engine: CommandEngine) -> void:
	var listed: Callable = func(layer: String, on: bool) -> bool:
		return engine.gags().any(func(a: Dictionary) -> bool: return a["label"] == "noise" and a["layer"] == layer and bool(a["on"]) == on)
	check(listed.call("include:piece", true), "#gag lists the include file's Gag")
	engine.run_typed("#ungag noise")
	check(engine.core.actions.has(">noise") and not bool(engine.core.actions[">noise"]["on"]) and listed.call("core", false),
		"#ungag of an include file's Gag switches it off in the file above it")
	engine.run_typed("#ungag noise")
	check(not engine.core.actions.has(">noise") and listed.call("include:piece", true),
		"#ungag of that copy removes it: the include file's Gag applies again")

func switched(engine: CommandEngine, verb: String, label: String, what: String) -> void:
	for wanted: String in ["off", "on"]:
		check(engine.set_action_on(label, wanted == "on", verb) and engine.switch_state(verb, label) == wanted, "%s: the switch turns it %s" % [what, wanted])
	var rows: Array = engine.effective_actions().filter(func(a: Dictionary) -> bool: return a["label"] == label)
	check(rows.size() == 1 and engine.set_key_on(str(rows[0]["key"]), false) and engine.switch_state(verb, label) == "off",
		"%s: and so does the settings editor" % what)

func in_effect(engine: CommandEngine, key: String) -> String:
	var id: String = key.substr(key.find("|") + 1)
	var out: String = ""
	if key.begins_with("button|"):
		for row: Array in engine.effective_buttons():
			if str(row[0]) == id:
				out = str(row[1])
		return out
	for layer: InputProfile in engine.layers():
		if layer.has_line(key):
			out = str(layer.held(key)[id])
	return out

func every_kind_goes_there(verb: String, named: String, key: String, words: PackedStringArray) -> void:
	var line: String = "#%s %s=%%s\n" % [verb, named]
	write("victor", line % words[1])
	var core: CommandEngine = engine_of(line % words[0] + "#include victor\n")
	check_eq(in_effect(core, key), words[1], "#%s: the include wins over the line before it" % verb)
	core.run_typed((line % words[2]).strip_edges())
	check(in_effect(core, key) == words[2] and core.core.has_line(key), "#%s: a changed line wins over the include" % verb)
	if verb != "list":
		core.run_typed("#un%s %s" % [verb, named])
		check_eq(in_effect(core, key), "" if verb == "bind" else words[1], "#un%s takes core's line away" % verb)
		check(core.core.has_line(key) == (verb == "bind"), "#un%s: only an unbound key leaves a line" % verb)
	var bob_text: String = line % words[3] + "#include core\n"
	var bob: CommandEngine = engine_of(line % words[0], bob_text)
	bob.run_typed("#%s -char %s=%s" % [verb, named, words[2]])
	check(in_effect(bob, key) == words[2] and str(bob.core.held(key).values()[0]) == words[0],
		"#%s -char wins over a core included after it, and core keeps its own" % verb)
	var shared: CommandEngine = engine_of(line % words[0], bob_text)
	shared.run_typed((line % words[2]).strip_edges())
	check(str(shared.core.held(key).values()[0]) == words[2] and str(shared.character.held(key).values()[0]) == words[3],
		"#%s with no option changes core's line" % verb)
	check_eq(in_effect(shared, key), words[3] if verb == "button" else words[2], "#%s: the copy laid over the character is the new line" % verb)
	if verb in ["alias", "bind"]:
		shared.run_typed("#un%s %s" % [verb, named])
		check_eq(in_effect(shared, key), "" if verb == "bind" else words[3], "#un%s takes away the line that answers" % verb)
		check_eq(str(shared.character.held(key).values()[0]), words[3], "#un%s leaves the character's line under it" % verb)

func kinds_saved() -> void:
	var root: String = ROOT.path_join("kinds")
	var lines: String = "#alias k=say %s\n#bind F9=say %s\n#button Btn=say %s\n"
	put(root, "config/core.txt", lines % ["core", "core", "core"] + "#include victor\n")
	put(root, "config/include/victor.txt", lines % ["victor", "victor", "victor"])
	var engine: CommandEngine = engine_at(root)
	var writer: ConfigTree = engine.tree
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void: writer.save(layer))
	for line: String in ["#alias k=say mine", "#bind F9=say mine", "#button -icon flee Btn=say mine"]:
		engine.run_typed(line)
	var again: CommandEngine = engine_at(root)
	for key: String in ["alias|k", "bind|play|F9", "button|Btn"]:
		check(in_effect(engine, key) == "say mine" and in_effect(again, key) == "say mine",
			"%s is saved where it takes effect: %s" % [key, read(root, "config/core.txt")])
	check_eq(str(again.effective_buttons()[0][3]), "flee", "the button's icon goes with it")
	again.run_typed("#unbutton Btn")
	check(again.core.button_icons.is_empty() and str(again.effective_buttons()[0][3]).is_empty(), "and is gone with it")
	var notes: Array[String] = []
	again.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	again.run_typed("#unalias k")
	again.run_typed("#unalias k")
	check(again.alias_of("k") == "say victor" and notes.size() == 2 and notes[0].contains("still one in include:victor")
		and notes[1].contains("it stands in include:victor"), "a read only include's line stays, and is named: %s" % [notes])
	again.reset_binding("play|F9")
	check_eq(again.binding("play", "F9"), "say victor", "a key set back answers as the include says")

func read_once() -> void:
	var root: String = ROOT.path_join("once")
	put(root, "config/core.txt", "#include kept\n#include absent\n")
	put(root, "config/include/kept.txt", "#alias kk=old\nno rule at all\n")
	var engine: CommandEngine = engine_at(root)
	var said: PackedStringArray = engine.restack()
	put(root, "config/include/kept.txt", "#alias kk=new\n")
	put(root, "config/include/absent.txt", "#alias late=here\n")
	check_eq(engine.restack(), said, "a restack says the same of the files it holds")
	engine.run_typed("#alias other=look")
	check(engine.alias_of("kk") == "old" and not engine.has_alias("late"), "a changed rule reads no include file again")
	check_eq(engine.tree.missing_paths(), PackedStringArray([ConfigTree.own_include_path(root, "absent")]), "the file not found is known")
	engine.run_typed("#uninclude kept")
	check(not engine.has_alias("kk"), "a file no longer named is laid no more")
	engine.run_typed("#include kept")
	check(engine.alias_of("kk") == "new" and not engine.has_alias("late"), "a new #include reads its file, and no other")
	engine.core = engine.tree.read_core()
	check(engine.restack().is_empty() and engine.alias_of("late") == "here" and engine.tree.missing_paths().is_empty(), "a reload reads them all")

func where_a_change_goes() -> void:
	every_kind_goes_there("alias", "k", "alias|k", ["say core", "say victor", "say mine", "say bob"])
	every_kind_goes_there("bind", "F9", "bind|play|F9", ["say core", "say victor", "say mine", "say bob"])
	every_kind_goes_there("list", "ways", "list|ways", ["one, two", "three, four", "five, six", "seven, eight"])
	every_kind_goes_there("button", "Btn", "button|Btn", ["say core", "say victor", "say mine", "say bob"])
	kinds_saved()
	write("winner", "#action >hi Hello=say winner\n#gag >noise You hear a noise\n#level >low You see dust=3\n#mark >red You see blood=red\n")
	var core_first: String = "#action >hi Hello=say core\n#gag >noise A core noise\n#level >low Core dust=2\n#mark >red Core blood=green\n#include winner\n"
	for pair: Array in [["action", "hi"], ["gag", "noise"], ["level", "low"], ["mark", "red"]]:
		var verb: String = pair[0]
		var label: String = pair[1]
		switched(engine_of(core_first), verb, label, "core's own %s stands before the include" % verb)
		var bob: CommandEngine = engine_of(core_first.replace("#include winner\n", ""), "#include core\n#include winner\n")
		switched(bob, verb, label, "a character's include wins over core's %s" % verb)
		check(bob.character.actions.size() == 1 and bool(bob.core.actions[">" + label]["on"]), "and core's own is left alone")
		var late: CommandEngine = engine_of(core_first.replace("#include winner\n", ""), core_first.replace("winner", "core"))
		switched(late, verb, label, "core named after the character's %s" % verb)
	var root: String = ROOT.path_join("change")
	put(root, "config/core.txt", core_first)
	put(root, "config/include/winner.txt", "#action >hi Hello=say winner\n#gag >noise You hear a noise\n")
	var engine: CommandEngine = engine_at(root)
	var writer: ConfigTree = engine.tree
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void: writer.save(layer))
	engine.run_typed("#action !hi")
	var again: CommandEngine = engine_at(root)
	check(engine.switch_state("action", "hi") == "off" and again.switch_state("action", "hi") == "off",
		"the switched line is saved where it takes effect: %s" % read(root, "config/core.txt"))
	check(read(root, "config/core.txt").count("#action ") == 1 and read(root, "config/core.txt").contains("#action >-hi ") and read(root, "config/include/winner.txt").contains("say winner"),
		"in place of the file's own line, the include file left as it is")
	engine.run_typed("#ungag noise")
	check(engine.switch_state("gag", "noise") == "off" and engine_at(root).switch_state("gag", "noise") == "off", "#ungag of a label an include wins switches it off")
	engine.run_typed("#action >hi Hello=say mine")
	var rows: Array = engine_at(root).effective_actions().filter(func(a: Dictionary) -> bool: return a["label"] == "hi")
	check(rows.size() == 1 and rows[0]["commands"] == "say mine", "an action written anew takes effect over the include: %s" % [rows])

func faults() -> void:
	write("ring1", "#include ring2\n#alias r1=one\n")
	write("ring2", "#include ring1\n#alias r2=two\n")
	write("twice", "#alias tw=once\n")
	var engine: CommandEngine = engine_of("#include ring1\n#include nothing-here\n#include twice\n#include core\n", "#include core\n#include twice\n")
	var notices: PackedStringArray = engine.restack()
	check(Array(notices).any(func(n: String) -> bool: return n.contains("cycle") and n.contains("ring1 > ring2 > ring1")),
		"a cycle is a notice naming the chain: %s" % [notices])
	check(Array(notices).any(func(n: String) -> bool: return n.contains("core") and n.contains("cycle")), "core naming itself is a cycle")
	check(Array(notices).any(func(n: String) -> bool: return n.contains("nothing-here") and n.contains("no include file")),
		"a missing file is a notice: %s" % [notices])
	check(engine.has_alias("r1") and engine.has_alias("r2") and engine.has_alias("tw"), "the rest is still read")
	check(engine.own_layers().filter(func(l: InputProfile) -> bool: return l.name == "include:twice").size() == 1,
		"a file named twice is read once")
	check(profile_of("").read_text("#include Bad.Name\n#include\n", "x.txt").size() == 2, "an include line with no good name is refused")

func writing_back() -> void:
	var root: String = ROOT.path_join("write")
	var before: String = "# My core\n#include piece\n\n# --- talk\n#alias gt=tell group $0\n#bind f5=look\n" \
		+ "\n# --- fight\n#alias kk=kill $target\n#alias gone=flee\n#button One=one\n#button Two=two\n# the end\n"
	put(root, "config/core.txt", before)
	put(root, "config/include/piece.txt", "#alias pp=piece\n")
	var engine: CommandEngine = engine_at(root)
	var writer: ConfigTree = engine.tree
	engine.changed.connect(func(_kind: String, layer: InputProfile) -> void: writer.save(layer))
	engine.run_typed("#alias gt=tell group loud $0")
	engine.run_typed("#unalias gone")
	engine.run_typed("#alias fresh=look")
	var text: String = read(root, "config/core.txt")
	var rows: PackedStringArray = text.split("\n")
	check(rows[4] == "#alias gt=tell group loud $0", "a changed line is changed where it stands: %s" % [rows])
	check(not text.contains("#alias gone=") and rows.find("#alias kk=kill $target") == 8, "a removed line goes, the rest keeps its place")
	for kept: String in ["# My core", "# --- talk", "# --- fight", "# the end", "#bind f5=look", "#include piece"]:
		check(rows.has(kept), "the file keeps '%s' as it was written" % kept)
	check(rows.find("# --- talk") < rows.find("# --- fight") and rows.find("# --- fight") < rows.find("# the end"), "the order of the file is kept")
	check(rows.find("#alias fresh=look") == rows.find(InputProfile.ADDED_HEADING) + 1 and rows.find(InputProfile.ADDED_HEADING) > rows.find("# the end"),
		"a new line goes to a last section, Added in the editor: %s" % [rows])
	engine.run_typed("#alias second=score")
	text = read(root, "config/core.txt")
	check(text.count(InputProfile.ADDED_HEADING) == 1 and text.find("#alias second=score") > text.find("#alias fresh=look"),
		"the next new line joins that section")
	engine.core.move_button("Two", -1)
	engine.tree.save(engine.core)
	text = read(root, "config/core.txt")
	check(text.find("#button Two") < text.find("#button One") and text.find("#button Two") > text.find("# --- fight")
		and text.find("#button One") < text.find("# the end"), "buttons moved keep their section and stand in the new order")
	engine.run_typed("#include twice")
	rows = read(root, "config/core.txt").split("\n")
	check(rows.find("#include twice") == rows.find("#include piece") + 1, "a new #include line stands with the includes, under the file's own lines")
	var again: CommandEngine = engine_at(root)
	check(again.alias_of("gt") == "tell group loud $0" and again.has_alias("fresh") and not again.has_alias("gone")
		and again.has_alias("pp") and again.core.buttons.keys() == ["Two", "One"], "the file reads back as it was left")
	var untouched: String = read(root, "config/core.txt")
	again.tree.save(again.core)
	check(read(root, "config/core.txt") == untouched, "writing with nothing changed leaves the file as it is")
	var bob := InputProfile.new("Bob")
	bob.aliases["mine"] = "look"
	engine.tree.save(bob)
	check(read(root, "config/characters/bob.txt").begins_with("#include core\n"), "a character's first file starts with #include core")
	var piece: InputProfile = engine.own_layers().filter(func(l: InputProfile) -> bool: return l.name == "include:piece")[0]
	check(not said_by(engine.tree, piece).is_empty() and read(root, "config/include/piece.txt") == "#alias pp=piece\n",
		"an include file is never written by an edit")

func mirror() -> void:
	var root: String = ROOT.path_join("mirror")
	DirAccess.make_dir_recursive_absolute(root)
	put(root, "config/core.txt", "#alias mine=look\n")
	put(root, "config/system/stale.txt", "#alias stale=look\n")
	var written: PackedStringArray = ConfigTree.mirror(root)
	var shipped: PackedStringArray = ConfigTree.files_under(ConfigTree.SYSTEM)
	check(not shipped.is_empty() and Array(shipped).all(func(name: String) -> bool:
		return read(root, "config/system/" + name) == ConfigTree.MIRROR_HEADER + FileAccess.get_file_as_string(ConfigTree.SYSTEM.path_join(name))),
		"every shipped system file is there to read, under a line saying an edit is lost")
	check(Array(ConfigTree.files_under(ConfigTree.TEMPLATES)).all(func(name: String) -> bool:
		return read(root, "config/templates/" + name).begins_with(ConfigTree.MIRROR_HEADER)) and FileAccess.file_exists(root.path_join("config/templates/core.txt")),
		"and every template")
	check(ConfigTree.MIRROR_HEADER.contains("lost"), "the header says an edit is lost")
	check(not FileAccess.file_exists(root.path_join("config/system/stale.txt")), "a file the release no longer ships leaves the mirror")
	check(not written.is_empty() and ConfigTree.mirror(root).is_empty(), "the mirror is written when the release changed, not at every start")
	var system_file: String = "config/system/" + shipped[0]
	put(root, system_file, read(root, system_file) + "#alias mirrored=never\n")
	put(root, "config/templates/core.txt", read(root, "config/templates/core.txt") + "#alias mirrored2=never\n")
	var engine: CommandEngine = engine_at(root, "Bob")
	check(not engine.has_alias("mirrored") and not engine.has_alias("mirrored2") and engine.has_alias("mine"),
		"the mirror is never read back: an edit there changes nothing")
	check(ConfigTree.mirror(root).size() == 2 and not read(root, system_file).contains("mirrored"), "and is lost at the next write")
	check(read(root, "config/core.txt") == "#alias mine=look\n", "the player's own file is never written by it")

func move() -> void:
	var root: String = ROOT.path_join("move")
	var flat: Dictionary[String, String] = {
		"aliases.txt": "#include aza\n#include mine\n# my talk\n#alias mgoto=#goto $1\n",
		"bindings.txt": "#bind F5=look\n",
		"actions.txt": "#gag ^You are hungry.\n",
		"vars-bob.txt": "#var pack=sack\n",
		"buttons-bob.txt": "#button Flee=flee\n",
		"include/mine.txt": "#alias own=look\n",
		"highlights.txt": "* tells you * => green bold pulse\n",
	}
	for name: String in flat:
		put(root, name, flat[name])
	var said: PackedStringArray = RulesMigration.run(root)
	check(not said.is_empty(), "the move says what it did: %s" % [said])
	for name: String in flat:
		if name == "highlights.txt":
			check(not FileAccess.file_exists(root.path_join(name)) and FileAccess.file_exists(root.path_join(name + ".bak"))
				and read(root, "config/core.txt").contains("#mark ^&1 tells you &2=green bold pulse"), "the Highlights became #mark lines in core.txt, the file kept as .bak")
			continue
		check(not FileAccess.file_exists(root.path_join(name)) and read(root, name + ".bak") == flat[name],
			"%s is kept as %s.bak, as it was" % [name, name])
	var core: String = read(root, "config/core.txt")
	check(core.contains("# my talk") and core.contains("#alias mgoto=#goto $1") and core.contains("#bind F5=look") and core.contains("#gag ^You are hungry."),
		"core.txt holds every line of the Core's files, comments too: %s" % core)
	var bob: String = read(root, "config/characters/bob.txt")
	check(bob.contains("#include core") and bob.contains("#var pack=sack") and bob.contains("#button Flee=flee"),
		"a character's files are its one file, naming core: %s" % bob)
	check(read(root, "config/include/mine.txt") == flat["include/mine.txt"], "the player's include files move with them")
	var engine: CommandEngine = engine_at(root, "Bob")
	check(engine.tree.notices.is_empty() and engine.restack().is_empty(), "the moved tree reads clean: %s" % [engine.tree.notices])
	check(engine.alias_of("mgoto") == "#goto $1" and engine.has_alias("own") and engine.effective_bindings()["play|F5"][0] == "look"
		and engine.character.vars.get("pack", "") == "sack" and not engine.gags().is_empty(), "nothing is lost")
	check(not engine.core.includes.has("aza") and not engine.has_alias("qd"), "a retired default is never imported on migration")
	put(root, "aliases.txt", "#alias ghost=boo\n")
	put(root, "include/ghost.txt", "#alias ghost2=boo\n")
	check(RulesMigration.run(root).is_empty() and read(root, "aliases.txt") == "#alias ghost=boo\n", "the move runs once")
	var after: CommandEngine = engine_at(root, "Bob")
	after.core.includes["ghost"] = -1
	after.restack()
	check(not after.has_alias("ghost") and not after.has_alias("ghost2"), "no file of the old places is read afterwards")
	var fresh: String = ROOT.path_join("fresh")
	DirAccess.make_dir_recursive_absolute(fresh)
	RulesMigration.run(fresh)
	check(not FileAccess.file_exists(fresh.path_join("config/core.txt")) and not DirAccess.dir_exists_absolute(fresh.path_join("config/include")),
		"a new player's folder gets no file from the move")

func spell_words() -> void:
	var root: String = ROOT.path_join("spell-words")
	var kept: String = "#action >spell90 ^&1 utters the &2 'xyzzy'=#print   (spell: mine)\n#action >mine ^&1 utters the &2 'fido'=say ouch\n#action >key1 copper key=#print   key: a door\n"
	var before: String = "#action >spell02 ^&1 utters the &2 'fido'=#print   (spell: bless)\n" + kept
	put(root, "config/include/mine.txt", before)
	var said: PackedStringArray = RulesMigration.migrate_spell_words(root)
	check(said.size() == 1 and read(root, "config/include/mine.txt") == kept,
		"the Log's own spell words leave the player's rules, the rest stays: %s %s" % [said, read(root, "config/include/mine.txt")])
	check(read(root, "config/include/mine.txt.bak") == before, "the file before is kept")
	put(root, "config/include/mine.txt", before)
	check(RulesMigration.migrate_spell_words(root).is_empty() and read(root, "config/include/mine.txt") == before, "it runs once")

func room_menu_word() -> void:
	var root: String = ROOT.path_join("room-menu")
	var before: String = "#bind F4=#menu\n#alias rm=#menu\n#alias menus=say #menus\n"
	put(root, "config/include/mine.txt", before)
	var said: PackedStringArray = RulesMigration.run(root)
	check(said.size() >= 1 and read(root, "config/include/mine.txt") == "#bind F4=#roommenu\n#alias rm=#roommenu\n#alias menus=say #menus\n",
		"a saved key and alias keep the room menu under its new name: %s %s" % [said, read(root, "config/include/mine.txt")])
	check(read(root, "config/include/mine.txt.bak") == before, "the file before #roommenu is kept")
	check(RulesMigration.migrate_room_menu(root).is_empty(), "the room menu pass runs once")

func new_character() -> void:
	var root: String = ROOT.path_join("new")
	DirAccess.make_dir_recursive_absolute(root)
	var template: String = FileAccess.get_file_as_string(ConfigTree.TEMPLATES.path_join("core.txt"))
	for class_id: String in ConfigTree.files_under(ConfigTree.TEMPLATES.path_join(ConfigTree.CHARACTERS)):
		class_id = class_id.trim_suffix(".txt")
		var written: PackedStringArray = ConfigTree.start_character(root, "New " + class_id, class_id)
		var own: String = read(root, "config/characters/new_%s.txt" % class_id)
		check(own.begins_with("#include core\n") and own == "#include core\n" + FileAccess.get_file_as_string(ConfigTree.template_path(class_id)),
			"a new %s's file is #include core and the %s template" % [class_id, class_id])
		check(read(root, "config/core.txt") == template, "and the player without a core gets the core template")
		var engine: CommandEngine = engine_at(root, "New " + class_id)
		check(engine.tree.notices.is_empty() and engine.restack().is_empty() and not engine.character.is_empty(),
			"the %s's files read clean: %s" % [class_id, engine.tree.notices])
		for layer: InputProfile in engine.own_layers():
			var class_keys: bool = layer == engine.character and layer.bindings.keys().all(
				func(key: String) -> bool: return key == "play|Alt+F11")
			check(layer.actions.is_empty() and layer.vars.is_empty()
				and (layer.bindings.is_empty() or class_keys),
				"new characters inherit the system controls without automation or personal variables")
		for alias: String in ["a", "cma", "qd", "bb", "tt"]:
			check(not engine.has_alias(alias), "a fresh character leaves %s to MUME" % alias)
		check(not engine.character.buttons.is_empty(), "the class offers action bar examples")
		check(InputBindings.new().lay(engine.own_layers()).is_empty(), "and their keys lay with none refused")
		check(not written.is_empty() and ConfigTree.start_character(root, "New " + class_id, class_id).is_empty(), "a file that is there is never written over")
	put(root, "config/core.txt", "#alias kept=mine\n")
	ConfigTree.start_character(root, "Later", "warrior", ["buttons"])
	var later: String = read(root, "config/characters/later.txt")
	check(read(root, "config/core.txt") == "#alias kept=mine\n", "a player's own core is never written over")
	check(later.contains("#button ") and not later.contains("#alias ") and not later.contains("#bind "), "only the kinds chosen are taken: %s" % later)
	put(root, "config/characters/elder.txt", "#include core\n#alias elder=yes\n#bind F7=say elder\n")
	ConfigTree.start_character(root, "Heir", "warrior", ["bindings"], "Elder")
	var heir: String = read(root, "config/characters/heir.txt")
	check(heir.count("#include core") == 1 and heir.contains("#bind F7=say elder") and not heir.contains("elder=yes"),
		"another character's file is the start where one is named: %s" % heir)
	check(ConfigTree.start_character(root, "Odd", "no-such-class").size() == 1 and read(root, "config/characters/odd.txt") == "#include core\n",
		"a class with no template starts with core alone")

func shipped_files() -> void:
	for layer: InputProfile in ConfigTree.read_system():
		check(not layer.is_empty(), "the shipped %s holds lines" % layer.name)
	var folder: String = ConfigTree.SYSTEM.path_join(ConfigTree.INCLUDES)
	for name: String in ConfigTree.files_under(folder):
		if not name.ends_with(".txt"):
			continue
		var layer := InputProfile.new()
		var errors: PackedStringArray = layer.read_text(FileAccess.get_file_as_string(folder.path_join(name)), name)
		check(errors.is_empty() and not layer.is_empty(), "the shipped include file %s reads clean: %s" % [name, errors])
		check(InputBindings.new().lay([layer]).is_empty(), "and its bindings lay with none refused")
		var looked := ConfigTree.new(ROOT)
		check(looked.include_path(name.trim_suffix(".txt")).begins_with("res://"), "%s is found by its name" % name)
		write(name.trim_suffix(".txt"), "#alias mine=look\n")
		check(looked.include_path(name.trim_suffix(".txt")).begins_with(ROOT), "the player's own file of that name stands in for it")
		DirAccess.remove_absolute(ConfigTree.own_include_path(ROOT, name.trim_suffix(".txt")))

func template_shape() -> void:
	var told: Array[Dictionary] = ConfigText.sections("# --- Keys\n# Copy this:\n# #bind L=look\n# or that.\n")
	check(told.size() == 1 and str(told[0]["words"]) == "Copy this:\n#bind L=look\nor that.", "a section's example is told on its own line: %s" % [told])
	var core_text: String = FileAccess.get_file_as_string(ConfigTree.TEMPLATES.path_join("core.txt"))
	var backticked := RegEx.create_from_string("`([^`]+)`")
	var shipped: Array[Array] = []
	for name: String in ConfigTree.files_under(ConfigTree.TEMPLATES):
		shipped.append([ConfigTree.TEMPLATES, name])
	for name: String in ConfigTree.files_under(ConfigTree.SYSTEM.path_join(ConfigTree.INCLUDES)):
		shipped.append([ConfigTree.SYSTEM.path_join(ConfigTree.INCLUDES), name])
	for file: Array in shipped:
		var name: String = file[1]
		var template: bool = file[0] == ConfigTree.TEMPLATES
		var text: String = FileAccess.get_file_as_string(str(file[0]).path_join(name))
		var layer := InputProfile.new()
		var errors: PackedStringArray = layer.read_text(text, name)
		check(errors.is_empty() and not layer.is_empty(), "the shipped file %s reads with no diagnostic: %s" % [name, errors])
		var engine: CommandEngine = engine_of("#include %s\n" % name.trim_suffix(".txt")) if not template \
			else (engine_of(text) if name == "core.txt" else engine_of(core_text, "#include core\n" + text))
		var rows: PackedStringArray = text.split("\n")
		var chords: Dictionary[String, int] = {}
		var sectioned: bool = text.contains("\n# --- ")
		var in_section: bool = not sectioned
		check(sectioned or not template, "the template %s is laid out in sections" % name)
		check(rows[0].begins_with("# "), "%s opens with a comment saying whom it is for" % name)
		for at: int in rows.size():
			var row: String = rows[at].strip_edges()
			if row.begins_with("# --- "):
				in_section = true
				check(at + 1 < rows.size() and rows[at + 1].begins_with("# ") and not rows[at + 1].begins_with("# --- "),
					"%s:%d: a section opens with a comment saying what it is for" % [name, at + 1])
			if InputProfile.is_comment(row):
				for found: RegExMatch in backticked.search_all(row):
					var word: String = found.get_string(1).get_slice(" ", 0)
					check(word.begins_with("#") or word.begins_with("$") or engine.has_alias(word),
						"%s:%d: the comment names `%s`, which is an alias" % [name, at + 1, word])
				continue
			check(in_section, "%s:%d: every line stands in a section" % [name, at + 1])
			if row.begins_with("#bind "):
				var key: String = InputBindings.key_of(CommandEngine.split_assignment(row.trim_prefix("#bind "))[0])
				check(not chords.has(key), "%s:%d: %s is bound once in the file (also at line %d)" % [name, at + 1, key, chords.get(key, 0)])
				chords[key] = at + 1
	for class_id: String in ProfileScreen.CLASS_ORDER:
		var root: String = ROOT.path_join("class")
		var into: String = "config/characters/of_%s.txt" % class_id
		ConfigTree.start_character(root, "Of " + class_id, class_id)
		var template: String = ConfigTree.template_path(class_id)
		check(read(root, into) == "#include core\n" + (FileAccess.get_file_as_string(template) if FileAccess.file_exists(template) else ""),
			"a new %s starts with core and its class's template, or core alone where the class has none" % class_id)

class EngineErrors extends Logger:
	var lines: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if not rationale.begins_with("FAIL: ") and not code.begins_with("FAIL: "):
			lines.append("%s %s" % [code, rationale])

func first_start() -> void:
	var root: String = ROOT.path_join("first")
	check(not DirAccess.dir_exists_absolute(ConfigTree.folder(root)), "the first start has no config folder at all")
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	var listed: PackedStringArray = ConfigTree.files_under(ConfigTree.folder(root).path_join("system"))
	listed.append_array(ConfigTree.files_under(ConfigTree.folder(root).path_join("templates"), ConfigTree.CHARACTERS))
	var written: PackedStringArray = ConfigTree.mirror(root)
	var engine: CommandEngine = engine_at(root, "Bob")
	OS.remove_logger(errors)
	check(listed.is_empty() and not written.is_empty() and engine.core != null, "a folder that is not there yet lists as empty and the start goes on")
	check(errors.lines.is_empty(), "a first start on an empty user folder prints no engine error: %s" % "; ".join(errors.lines))

func run() -> void:
	first_start()
	levels()
	where_it_stands()
	where_a_change_goes()
	read_once()
	faults()
	writing_back()
	mirror()
	move()
	spell_words()
	room_menu_word()
	new_character()
	template_shape()
	shipped_files()
	end_test()
