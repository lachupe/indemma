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

func _initialize() -> void:
	call_deferred("run")

func typed(line: String) -> Array[String]:
	link.sent.clear()
	said.clear()
	app.console.submit(line)
	return link.sent.duplicate()

func clicked(label: String) -> Array[String]:
	link.sent.clear()
	var at: int = quick.labels().find(label)
	if at >= 0:
		quick.buttons[at].pressed.emit()
	return link.sent.duplicate()

func names_of(word: String) -> PackedStringArray:
	var id: String = here if word == QuickLine.HERE else word.trim_prefix("mume:")
	if id not in ["1", "2", "3"]:
		return PackedStringArray()
	return PackedStringArray(["mume:" + id, id])

func enter(room: String) -> void:
	here = room
	app.commands.places.inputs.touch()
	await settle(2)

func mobs(names: Array[String]) -> void:
	var list: Array = []
	for index: int in range(names.size()):
		list.append({"id": 100 + index, "name": names[index], "type": "npc"})
	link.feed([["Room.Chars.Set", list]])
	await settle(2)

func lying(items: PackedStringArray) -> void:
	app.contexts.session.room_objects.from_contents = false
	app.contexts.session.room_objects.items = items
	app.contexts.session.room_objects.objects_changed.emit(items)
	await settle(2)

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
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}], VITALS])
	await settle()
	quick = app.hud.quick
	engine = app.commands.engine
	engine.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	app.commands.places.names_of = names_of
	await the_room()
	await the_mob()
	await the_item()
	await a_shipped_one()
	await the_limits()
	await the_import()
	await the_end()
	app.queue_free()
	await settle(2)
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
			"#quick -mob =look", "#quick -mob big.orc Look=look", "#quick -room 5 -mob orc Look=look", "#quick -room 5 -pri 12 Look=look", "#quick -room 5"]:
		check(not InputProfile.new().define(bad).is_empty(), "a rules file refuses %s" % bad)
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
	await settle(2)
	check(quick.labels() == ["Pull it"] and "#quick -room mume:1 Pull it=pull lever" in file_text(),
		"-room alone is the room stood in, saved by its key: %s %s" % [quick.labels(), file_text()])
	check_eq(clicked("Pull it"), ["pull lever"], "a click sends the command")
	await enter("2")
	check(quick.labels().is_empty() and not quick.visible, "leaving the room hides it")
	typed("#quick -pri 7 -room mume:1 Ring=ring bell")
	typed("#quick -room 9 Nowhere=look")
	check(not "Nowhere" in file_text() and not said.is_empty(), "a room no map has is refused: %s" % [said])
	typed("#quick -for 5 -room 1 Late=look")
	typed("#quick -room 1 Empty=")
	typed("#quick -char -room 1 Mine=look")
	check(not "Late" in file_text() and not "Empty" in file_text() and not "Mine" in file_text(), "-for, no command and -char with no character are refused")
	await settle(2)
	check(quick.labels().is_empty(), "a button of another room does not show here")
	typed("#quick")
	check("-room mume:1 Ring" in "\n".join(said), "#quick lists the saved ones wherever they are: %s" % [said])
	await enter("1")
	check(quick.labels() == ["Ring", "Pull it"], "back in the room both stand, the higher priority first: %s" % [quick.labels()])
	typed("#unquick -room Ring")
	typed("#unquick -room mume:1 Pull it")
	await settle(2)
	check(quick.labels().is_empty() and not "Pull it" in file_text() and not "Ring" in file_text(), "#unquick with the same options removes them from bar and file")
	typed("#unquick -room Ring")
	check("No saved" in "\n".join(said), "one that is not there is said to be not there: %s" % [said])

func the_mob() -> void:
	typed("#quick -mob Guard Pass={say citizen;bow}")
	await settle(2)
	check(quick.labels().is_empty(), "no guard here, no button")
	await mobs(["a guard;flee=#quit"])
	check(quick.labels() == ["Pass"], "a mob that answers to the word brings it: %s" % [quick.labels()])
	check_eq(clicked("Pass"), ["say citizen", "bow"], "the saved command alone is sent, nothing of the mob's name")
	await mobs(["a guardian orc"])
	check(quick.labels().is_empty(), "only a whole word of the name counts, as for #target: %s" % [quick.labels()])
	await mobs(["a town guard", "a city guard"])
	check(quick.labels() == ["Pass"], "two guards, one button")
	await mobs([])
	check(quick.labels().is_empty(), "it leaves with the last of them")
	var before: String = file_text()
	engine.run_rule("test", "#quick -mob $1 Bad=look", {"1": "orc x=flee"})
	check_eq(file_text(), before, "a word from the game cannot write a label and a command")
	typed("#unquick -mob guard Pass")
	check(not "Pass" in file_text(), "#unquick -mob removes it")

func the_item() -> void:
	typed("#quick -item chest Open it=open chest")
	await lying(PackedStringArray(["a large wooden chest"]))
	check(quick.labels() == ["Open it"] and clicked("Open it") == ["open chest"], "a thing on the ground brings its button: %s" % [quick.labels()])
	await lying(PackedStringArray(["a torch"]))
	check(quick.labels().is_empty(), "and takes it along")
	typed("#unquick -item chest Open it")

func a_shipped_one() -> void:
	var shipped: InputProfile = profile_of("#quick -room mume:2 Handle=pull handle\n")
	shipped.name = "system"
	engine.shipped = [shipped]
	app.commands.places.read()
	await enter("2")
	check(quick.labels() == ["Handle"], "a shipped place shows in its room: %s" % [quick.labels()])
	typed("#quick -room 2 Handle=push handle")
	await settle(2)
	check(quick.labels() == ["Handle"] and clicked("Handle") == ["push handle"], "the player's own of that label stands instead of it")
	typed("#unquick -room Handle")
	await settle(2)
	check(quick.labels().is_empty() and "#quick -room mume:2 Handle=\n" in file_text(), "#unquick switches a shipped one off in the player's file: %s" % file_text())
	engine.core.quicks.clear()
	engine.core.define("#quick -room 2 Handle=")
	app.commands.places.read()
	await settle(2)
	check(quick.labels().is_empty(), "an off written by hand with the room's number counts too")
	engine.core.quicks.clear()
	engine.changed.emit("quicks", engine.core)
	engine.shipped = []
	app.commands.places.read()
	await settle(2)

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
	check(quick.labels().count("Lever") == 1 and clicked("Lever") == ["pull lever"], "a session button of the same name goes alone: %s" % [quick.labels()])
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

func the_import() -> void:
	AtomicFile.write_text(ConfigTree.folder(ROOT).path_join("import.txt"), "#quick -room mume:3 Bell=ring bell\n#quick -room mume:3 Bad=#gd OS.crash()\n")
	typed("#import")
	await enter("3")
	check(quick.labels() == ["Bell"], "an import brings its places, never one that runs a script: %s" % [quick.labels()])

func the_end() -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	app.session_controller.forget_features()
	app.commands.places.playing = func() -> bool: return false
	await settle(2)
	check(quick.labels().is_empty() and "Bell" in file_text(), "out of the game none stands, and the file keeps them")
	app.commands.places.playing = func() -> bool: return true
	await settle(2)
	check(quick.labels() == ["Bell"], "in the game again it is back: %s" % [quick.labels()])
