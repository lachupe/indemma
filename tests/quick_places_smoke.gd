# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const VITALS: Array = ["Char.Vitals", {"hp": 100, "maxhp": 100}]

var ROOT: String = "user://quick_places_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var quick: QuickButtons
var engine: CommandEngine
var here: String = ""
var said: Array[String] = []

signal never

func _initialize() -> void:
	call_deferred("run")

func waited(frames: int = 2) -> void:
	await settle(frames)
	if _ended_by_script_error:
		await never

func typed(line: String) -> Array[String]:
	link.sent.clear()
	said.clear()
	app.console.submit(line)
	return link.sent.duplicate()

func clicked(label: String) -> Array[String]:
	link.sent.clear()
	await click_quick(quick, label)
	return link.sent.duplicate()

func names_of(word: String) -> PackedStringArray:
	var id: String = here if word == QuickLine.HERE else word.trim_prefix("mume:")
	if id not in ["1", "2", "3"]:
		return PackedStringArray()
	return PackedStringArray(["mume:" + id, id])

func enter(room: String) -> void:
	here = room
	app.body_view.stand(room)
	app.body_view.confirm_body(true)
	await waited()

func mobs(names: Array[String]) -> void:
	var list: Array = []
	for index: int in range(names.size()):
		list.append({"id": 100 + index, "name": names[index], "type": "npc"})
	link.feed([["Room.Chars.Set", list]])
	await waited()

func lying(items: PackedStringArray) -> void:
	app.contexts.session.room_objects.from_contents = false
	app.contexts.session.room_objects.items = items
	app.contexts.session.room_objects.objects_changed.emit(items)
	await waited()

func file_text() -> String:
	return FileAccess.get_file_as_string(ConfigTree.core_path(ROOT))

func profile_of(text: String) -> InputProfile:
	var made := InputProfile.new()
	made.clear()
	made.read_text(text)
	return made

func run() -> void:
	the_lines()
	the_shipped_file()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await waited(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}], VITALS])
	await waited(3)
	quick = app.hud.quick
	engine = app.commands.engine
	engine.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	app.commands.places.names_of = names_of
	for stage: Callable in [the_room, the_mob, the_item, from_a_rule, a_shipped_one, one_of_an_include, one_before_its_include, the_limits, the_same_command_next_door, the_numbers, the_import, the_map_names_it, the_end]:
		await stage.call()
		if failed:
			break
	quick = null
	engine = null
	app.queue_free()
	await waited()
	if not failed:
		print("PASS: saved quick buttons stand in their room, beside their mob and over their item, and nowhere else")
	end_test(1 if failed else 0)

func the_lines() -> void:
	var text: String = "# My places\n#quick -room mume:7 Lever=pull lever\n\n# the guard\n#quick -mob guard -pri 7 Say it={say citizen;bow}\n#quick -item chest Open up=\n# the end\n"
	var made: InputProfile = profile_of(text)
	check_eq(made.quicks.size(), 3, "a rules file holds the three kinds of place")
	check_eq(made.written_over(text), text, "written over its own file nothing moves, comments and all")
	made.quicks["-room mume:7 Lever"].command = "push lever"
	check_eq(made.written_over(text), text.replace("pull lever", "push lever"), "a changed command is written in its own line")
	var again: InputProfile = profile_of(made.all_text())
	check_eq(again.all_text(), made.all_text(), "an export reads back the same")
	check(again.quicks["-mob guard Say it"].priority == 7 and again.quicks["-item chest Open up"].is_off(), "the priority and the off come back")
	for bad: String in ["#quick Look=look", "#quick -room Look=look", "#quick -room here Look=look", "#quick -char -room 5 Look=look", "#quick -for 5 -mob orc Look=look",
			"#quick -mob =look", "#quick -mob big.orc Look=look", "#quick -room 5 -mob orc Look=look", "#quick -room 5 -pri 12 Look=look", "#quick -room 5",
			"#quick -mob orc Hi=say hi $1", "#quick -mob orc Hi={look;tell ${2} hi}", "#quick -mob orc Hi=#in 5 say $0", "#quick -mob orc Hi=open ${map.door.$1}"]:
		check(not InputProfile.new().define(bad).is_empty(), "a rules file refuses %s" % bad)
	for good: String in ["#quick -mob orc Hi=#prompt who: tell $0 hi", "#quick -mob orc Hi=say $$1", "#quick -mob orc Hi=open $map.door", "#quick -mob orc Hi=#alias greet=say hi $1"]:
		check(InputProfile.new().define(good).is_empty(), "a rules file takes %s" % good)
	var foreign: InputProfile = profile_of("#quick -mob orc Run=#script run x\n#quick -mob orc Hit=hit orc\n")
	check(foreign.refuse_scripts("x.txt").size() == 1 and foreign.quicks.keys() == ["-mob orc Hit"], "an include or an import keeps no quick button that runs a script")

func the_shipped_file() -> void:
	var layer := InputProfile.new()
	layer.clear()
	check(layer.read_text(FileAccess.get_file_as_string("res://data/config/system/places.txt"), "places.txt").is_empty(), "the shipped places read clean")
	for key: String in layer.quicks:
		var line: QuickLine = layer.quicks[key]
		check(line.place == QuickLine.ROOM and RoomKey.kind_of(line.word) in [RoomKey.Kind.SERVER, RoomKey.Kind.LINEAGE] and not line.is_off(),
			"a shipped place names its room by a key that lasts: %s" % key)

func the_room() -> void:
	await enter("1")
	typed("#quick -room Pull it=pull lever")
	await waited()
	check(quick.labels() == ["Pull it"] and "#quick -room mume:1 Pull it=pull lever" in file_text(),
		"-room alone is the room stood in, saved by its key: %s %s" % [quick.labels(), file_text()])
	check_eq(await clicked("Pull it"), ["pull lever"], "a click sends the command")
	await enter("2")
	check(quick.labels().is_empty() and not quick.visible, "leaving the room hides it")
	typed("#quick -pri 7 -room mume:1 Ring=ring bell")
	typed("#quick -room 9 Nowhere=look")
	check(not "Nowhere" in file_text() and not said.is_empty(), "a room no map has is refused: %s" % [said])
	typed("#quick -for 5 -room 1 Late=look")
	typed("#quick -room 1 Empty=")
	typed("#quick -char -room 1 Mine=look")
	check(not "Late" in file_text() and not "Empty" in file_text() and not "Mine" in file_text(), "-for, no command and -char with no character are refused")
	await waited()
	check(quick.labels().is_empty(), "a button of another room does not show here")
	typed("#quick")
	check("-room mume:1 Ring" in "\n".join(said), "#quick lists the saved ones wherever they are: %s" % [said])
	await enter("1")
	check(quick.labels().size() == 2 and "Pull it" in quick.labels() and quick.ranked()[0].label == "Ring",
		"back in the room both stand, the higher priority ranks first: %s" % [quick.labels()])
	typed("#unquick -room Ring")
	typed("#unquick -room mume:1 Pull it")
	await waited()
	check(quick.labels().is_empty() and not "Pull it" in file_text() and not "Ring" in file_text(), "#unquick with the same options removes them from bar and file")
	typed("#unquick -room Ring")
	check("No saved" in "\n".join(said), "one that is not there is said to be not there: %s" % [said])

func the_mob() -> void:
	typed("#quick -mob Guard Pass={say citizen;bow}")
	await waited()
	check(quick.labels().is_empty(), "no guard here, no button")
	await mobs(["a guard;flee=#quit"])
	check(quick.labels() == ["Pass"], "a mob that answers to the word brings it: %s" % [quick.labels()])
	check_eq(await clicked("Pass"), ["say citizen", "bow"], "the saved command alone is sent, nothing of the mob's name")
	await mobs(["a guardian orc"])
	check(quick.labels().is_empty(), "only a whole word of the name counts, as for #target: %s" % [quick.labels()])
	await mobs(["a town guard", "a city guard"])
	check(quick.labels() == ["Pass"], "two guards, one button")
	await mobs([])
	check(quick.labels().is_empty(), "it leaves with the last of them")
	typed("#unquick -mob guard Pass")
	check(not "Pass" in file_text(), "#unquick -mob removes it")

func the_item() -> void:
	typed("#quick -item chest Open it=open chest")
	await lying(PackedStringArray(["a large wooden chest"]))
	check(quick.labels() == ["Open it"] and await clicked("Open it") == ["open chest"], "a thing on the ground brings its button: %s" % [quick.labels()])
	await lying(PackedStringArray(["a torch"]))
	check(quick.labels().is_empty(), "and takes it along")
	typed("#unquick -item chest Open it")

func from_a_rule() -> void:
	await enter("1")
	typed("#quick -room Stays=look")
	var before: String = file_text()
	check("Stays" in before, "a saved button to begin with")
	for asked: Array in [["#quick -mob $1 Bad=look", "orc x=flee"], ["#quick -mob orc Bad=say hi $1", "Gandalf"], ["#quick -mob orc Bad=look", ""],
			["#quick -char -room Bad=look", ""], ["#quick $1=look", "-room here Bad"], ["#quick $1 Bad=look", "-room here"], ["#unquick -room Stays", ""],
			["#unquick $1", "-room here Stays"]]:
		said.clear()
		engine.run_rule("test", str(asked[0]), {"1": str(asked[1])})
		check(file_text() == before and "Bad" not in quick.labels() and not said.is_empty(), "a rule's %s with %s changes no file and says so: %s" % [asked[0], asked[1], said])
	for option: String in ["-room here Trap", "-mob wolf Trap", "-char -room 1 Trap", "-for 5 Trap", "-pri 9 Trap", "-- Trap"]:
		options_in_a_value("#quick $1=look", option, before)
	options_in_a_value("#quick $1 Trap=look", "-for 5", before)
	options_in_a_value("#quick -for $1 Trap=look", "5 -room here", before)
	options_in_a_value("#quick -room $1 Trap=look", "-char", before)
	engine.set_var("heard", "-room here Stays")
	said.clear()
	typed("#unquick $heard")
	check(quick_lines(file_text()) == quick_lines(before) and not said.is_empty(), "MUME's text in a variable names no saved button to remove: %s" % [said])
	engine.set_var("heard", "9")
	typed("#quick -for $heard -pri 8 -- Timed=look")
	var timed: QuickButtons.Entry = quick.entry_of("Timed")
	check(timed != null and timed.priority == 8 and not is_inf(timed.left), "a value of a written option may be a variable: %s" % [quick.labels()])
	quick.take("Timed")
	typed("#unvar heard")
	before = file_text()
	engine.run_rule("test", "#quick -for 5 Hi $1=say hi $1", {"1": "Bob"})
	check("Hi Bob" in quick.labels() and await clicked("Hi Bob") == ["say hi Bob"] and file_text() == before, "a rule still puts a session button with its value: %s" % [quick.labels()])
	quick.take("Hi Bob")
	typed("#alias greet=#quick -mob orc Hi=say hi $1")
	before = file_text()
	said.clear()
	typed("greet Bob")
	check(file_text() == before and "$1" in "\n".join(said), "an alias's value is not saved raw: %s" % [said])
	typed("#unalias greet")
	typed("#unquick -room Stays")

func options_in_a_value(command: String, value: String, before: String) -> void:
	engine.set_var("heard", value)
	var kept: String = quick_lines(file_text())
	said.clear()
	typed(command.replace("$1", "$heard"))
	check(quick_lines(file_text()) == kept and "Trap" not in quick.labels() and not said.is_empty(), "typed, %s with %s takes no option from the value: %s" % [command, value, said])
	typed("#unvar heard")
	said.clear()
	engine.run_rule("test", command, {"1": value})
	check(quick_lines(file_text()) == quick_lines(before) and "Trap" not in quick.labels() and not said.is_empty(), "a rule's %s with %s takes none either: %s" % [command, value, said])

func quick_lines(text: String) -> String:
	return "\n".join(Array(text.split("\n")).filter(func(one: String) -> bool: return one.begins_with("#quick")))

func one_of_an_include() -> void:
	var included: String = ConfigTree.own_include_path(ROOT, "mine")
	var own: String = ConfigTree.character_path(ROOT, "tester")
	for path: String in [included, own]:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	AtomicFile.write_text(included, "#quick -room mume:3 Chest=open chest\n")
	AtomicFile.write_text(own, "#include core\n#include mine\n")
	app.commands.load_rules("tester")
	app.commands.places.read()
	await enter("3")
	check(quick.labels() == ["Chest"], "a character's include brings its button: %s" % [quick.labels()])
	typed("#unquick -room Chest")
	await waited()
	check(quick.labels().is_empty() and "#quick -room mume:3 Chest=\n" in IoQueue.read_text(own) and not "Chest" in file_text(),
		"#unquick switches it off in the character's file, which wins over the include: %s" % IoQueue.read_text(own))
	engine.character.quicks.clear()
	engine.changed.emit("quicks", engine.character)
	typed("#quick -room Chest=close chest")
	await waited()
	check(quick.labels() == ["Chest"] and await clicked("Chest") == ["close chest"] and "Chest=close chest" in IoQueue.read_text(own),
		"a new one of that place and name is written where it takes effect: %s" % [quick.labels()])
	said.clear()
	typed("#quick -core -room Chest=kick chest")
	check("stands over it" in "\n".join(said) and await clicked("Chest") == ["close chest"], "one asked for under it is said to be hidden: %s" % [said])
	typed("#unquick -core -room Chest")
	check(not "Chest" in file_text(), "-core takes away the core file's alone, and leaves no line that does nothing")
	app.commands.load_rules("")
	app.commands.places.read()
	await waited()

func one_before_its_include() -> void:
	var included: String = ConfigTree.own_include_path(ROOT, "late")
	var own: String = ConfigTree.character_path(ROOT, "latecomer")
	AtomicFile.write_text(included, "#quick -room mume:3 Chest=open chest\n")
	AtomicFile.write_text(own, "#include core\n#quick -room mume:3 Chest=look chest\n#include late\n")
	app.commands.load_rules("latecomer")
	app.commands.places.read()
	await enter("3")
	check(await clicked("Chest") == ["open chest"], "an include named after the file's own line wins over it: %s" % [quick.labels()])
	typed("#quick -room Chest=close chest")
	await waited()
	check(await clicked("Chest") == ["close chest"] and not "stands over it" in "\n".join(said), "a new one ends where it takes effect: %s" % [said])
	var text: String = IoQueue.read_text(own)
	check(text.count("#quick") == 1 and text.find("Chest=close chest") > text.find("#include late"), "after the include in the file: %s" % text)
	app.commands.load_rules("latecomer")
	app.commands.places.read()
	await waited()
	check(await clicked("Chest") == ["close chest"], "and the file read again says the same: %s" % [quick.labels()])
	typed("#unquick -room Chest")
	await waited()
	check(quick.labels().is_empty(), "#unquick switches it off over the include: %s" % IoQueue.read_text(own))
	app.commands.load_rules("")
	app.commands.places.read()
	await waited()

func a_shipped_one() -> void:
	var shipped: InputProfile = profile_of("#quick -room mume:2 Handle=pull handle\n")
	shipped.name = "system"
	engine.shipped = [shipped]
	app.commands.places.read()
	await enter("2")
	check(quick.labels() == ["Handle"], "a shipped place shows in its room: %s" % [quick.labels()])
	typed("#quick -room 2 Handle=push handle")
	await waited()
	check(quick.labels() == ["Handle"] and await clicked("Handle") == ["push handle"], "the player's own of that label stands instead of it")
	typed("#unquick -room Handle")
	await waited()
	check(quick.labels().is_empty() and "#quick -room mume:2 Handle=\n" in file_text(), "#unquick switches a shipped one off in the player's file: %s" % file_text())
	engine.core.quicks.clear()
	engine.core.define("#quick -room 2 Handle=")
	app.commands.places.read()
	await waited()
	check(quick.labels().is_empty(), "an off written by hand with the room's number counts too")
	engine.core.quicks.clear()
	engine.changed.emit("quicks", engine.core)
	engine.shipped = []
	app.commands.places.read()
	await waited()

func the_limits() -> void:
	await enter("1")
	typed("#quick -room Lever=pull lever")
	await enter("2")
	for label: String in ["Aa", "Bb", "Cc", "Dd", "Ee", "Ff"]:
		typed("#quick -pri 6 %s=look %s" % [label, label.to_lower()])
	await enter("1")
	check(quick.labels().size() == QuickButtons.MOST and "Lever" not in quick.labels(), "six of a higher priority leave it no place: %s" % [quick.labels()])
	typed("#unquick Cc")
	check("Lever" in quick.labels(), "it stands as soon as one leaves: %s" % [quick.labels()])
	typed("#quick -pri 6 Cc=look cc")
	check("Lever" not in quick.labels() and quick.labels().size() == QuickButtons.MOST, "a session button of a higher priority pushes it out as any other")
	typed("#unquick Cc")
	typed("#quick Lever=look lever")
	typed("#unquick Aa")
	typed("#unquick Lever")
	check(quick.labels().count("Lever") == 1 and await clicked("Lever") == ["pull lever"], "a session button of the same name goes alone: %s" % [quick.labels()])
	for label: String in ["Bb", "Dd", "Ee", "Ff"]:
		typed("#unquick %s" % label)
	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)
	var number: int = quick.present[0].number
	check(typed("#quick %d" % number) == ["pull lever"], "its number presses it")
	await enter("2")
	check(typed("#quick %d" % number).is_empty(), "and nothing once the room is left")
	typed("#quick Zz=look zz")
	await enter("1")
	check(quick.present[0].number == number, "back in the room it has its number again")
	typed("#unquick Zz")

func the_same_command_next_door() -> void:
	await enter("1")
	typed("#quick -room Lever=pull lever")
	await enter("2")
	typed("#quick -room Lever=pull lever")
	typed("#quick Zz=look zz")
	await enter("1")
	var number: int = quick.present[0].number
	await enter("2")
	check(quick.present[0].number == number and typed("#quick %d" % number) == ["pull lever"],
		"the next room's button of the same command keeps the number, and answers at once: %d, %d" % [number, quick.present[0].number])
	typed("#unquick Zz")
	typed("#unquick -room Lever")
	await enter("1")
	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)

func the_numbers() -> void:
	await enter("1")
	typed("#quick -room Lever=pull lever")
	for label: String in ["Aa", "Bb", "Cc", "Dd", "Ee", "Ff"]:
		typed("#quick -pri 6 %s=look %s" % [label, label.to_lower()])
	for gone: String in ["Ff", "Aa", "Cc"]:
		typed("#unquick %s" % gone)
		var numbers: Array[int] = []
		for entry: QuickButtons.Entry in quick.entries:
			if entry.number in numbers or entry.number < 1 or entry.number > QuickButtons.MOST:
				check(false, "%s has the number %d of another" % [entry.label, entry.number])
			numbers.append(entry.number)
		check("Lever" in quick.labels() and quick.buttons.size() == quick.entries.size(), "let back in beside %d others, each with its own number" % (numbers.size() - 1))
		typed("#quick -pri 6 %s=look %s" % [gone, gone.to_lower()])
		check("Lever" not in quick.labels() and quick.labels().size() == QuickButtons.MOST, "pushed out again by %s" % gone)
	for label: String in ["Aa", "Bb", "Cc", "Dd", "Ee", "Ff"]:
		typed("#unquick %s" % label)
	quick.advance(QuickButtons.TAKEOVER_REST + 0.1)
	var number: int = quick.present[0].number
	check(typed("#quick %d" % number) == ["pull lever"], "alone again its number presses it")
	typed("#unquick -room Lever")

func the_import() -> void:
	AtomicFile.write_text(ConfigTree.folder(ROOT).path_join("import.txt"), "#quick -room mume:3 Bell=ring bell\n#quick -room mume:3 Bad=#gd OS.crash()\n")
	typed("#import")
	await enter("3")
	check(quick.labels() == ["Bell"], "an import brings its places, never one that runs a script: %s" % [quick.labels()])

func the_map_names_it() -> void:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "7", "server_id": "107", "name": "Lever Hall", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {}})
	bake_made_up(map)
	app.catalogue = map
	app.body_view.stand("7")
	app.body_view.confirm_body(true)
	check(RoomKey.server("107") in app.commands.room_names(QuickLine.HERE), "the room stood in answers to its key: %s" % [app.commands.room_names(QuickLine.HERE)])
	await a_button_under_a_local_key()
	app.body_view.confirm_body(false)
	check(app.commands.room_names(QuickLine.HERE).is_empty(), "and while the game has not said where you are, to none")
	app.catalogue = null
	await enter("3")

func a_button_under_a_local_key() -> void:
	check_eq(app.commands.room_names(QuickLine.HERE), PackedStringArray(["mume:107", "local:7", "7"]), "the keys of a room and their order")
	app.commands.places.names_of = app.commands.room_names
	engine.core.define("#quick -room local:7 Old=pull old lever")
	app.commands.places.read()
	app.commands.places.sync()
	check(await clicked("Old") == ["pull old lever"], "a button saved under a local: key is found in its room: %s" % [quick.labels()])
	typed("#unquick -room Old")
	app.commands.places.sync()
	check(not "Old" in quick.labels(), "and #unquick takes it away by the room stood in: %s %s" % [quick.labels(), said])
	app.commands.places.names_of = names_of

func the_end() -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	app.session_controller.forget_features()
	app.commands.places.playing = func() -> bool: return false
	await waited()
	check(quick.labels().is_empty() and "Bell" in file_text(), "out of the game none stands, and the file keeps them")
	app.commands.places.playing = func() -> bool: return true
	await waited()
	check(quick.labels() == ["Bell"], "in the game again it is back: %s" % [quick.labels()])
