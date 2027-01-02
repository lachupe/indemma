# tier: fast
extends "res://tests/test_support.gd"

# FEAT.366's acceptance (docs/tasks/client-language/spec.md, "Selection and target", "Variables"), on the world scene
# with two rooms, a link that records what goes out and Room.Chars fed by hand:
#   - `#select` leaves `$target` unchanged, `#target` leaves the selection (what the card shows) unchanged, and the
#     shipped Tab binding changes only the target;
#   - a bound command naming `$door` before one is picked is still sent (it reads `$map.door`, FEAT.400); `$door` is the
#     player's own variable, a click on a door sets it, every click (the shipped `Left on door`, FIX.695);
#   - `#examine` takes a figure to the details dialog and a thing as typed; `#examine_dialog` is gone and the rules
#     migration rewrites it once, whatever the first pass did.
#
#   ./run.sh --headless --script tests/selection_target_smoke.gd

const ORC: int = 22
const WOLF: int = 24
var ROOT: String = "user://selection_target_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String, exits: Dictionary = {}) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": exits})

func migration() -> void:
	var folder: String = ROOT.path_join("migrate")
	DirAccess.make_dir_recursive_absolute(folder)
	AtomicFile.write_text(folder.path_join("bindings.txt"), "#bind Right on mob=#examine_dialog $mob\n#bind F5=#do large_map\n")
	AtomicFile.write_text(folder.path_join(RulesMigration.MARK), "done before FEAT.366\n")
	var said: PackedStringArray = RulesMigration.run(folder)
	var bound: String = FileAccess.get_file_as_string(ConfigTree.core_path(folder))
	var examined: bool = said.size() >= 1 and said[0].contains("#examine_dialog rewritten to #examine")
	check(examined and bound.contains("Right on mob=#examine $mob") and not bound.contains("examine_dialog") and bound.contains("#do large_map"),
		"a profile migrated before gets only the new pass: %s" % bound)
	AtomicFile.write_text(folder.path_join("bindings.txt"), "#bind Right on mob=#examine_dialog $mob\n")
	check(RulesMigration.run(folder).is_empty() and FileAccess.file_exists(folder.path_join(RulesMigration.MARK_EXAMINE)), "and it runs once")
	# FEAT.478's pass: the deleted `#window transcript` and `#hints` in a player's own lines.
	var cycled: String = ROOT.path_join("migrate478")
	DirAccess.make_dir_recursive_absolute(cycled)
	for mark: String in [RulesMigration.MARK, RulesMigration.MARK_EXAMINE]:
		AtomicFile.write_text(cycled.path_join(mark), "done before FEAT.478\n")
	AtomicFile.write_text(cycled.path_join("bindings.txt"), "#bind F7=#window transcript\n#bind hold:Alt=#hints\n#bind F8=#window map\n")
	RulesMigration.run(cycled)
	var rebound: String = FileAccess.get_file_as_string(ConfigTree.core_path(cycled))
	check(rebound.contains("F7=#cycle view") and rebound.contains("#bind Alt=#peek reveal") and rebound.contains("F8=#window map")
		and not rebound.contains("#hints") and not rebound.contains("#window transcript"),
		"the deleted #window transcript and #hints become #cycle view and #peek reveal: %s" % rebound)

func run() -> void:
	root.size = Vector2i(1280, 800)
	migration()
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "Old East Road", {"east": {"flags": ["EXIT"], "outgoing": ["2"]}})
	add_room(map, "2", Vector3i(1, 0, 0), "A Quiet Lane", {"west": {"flags": ["EXIT"], "outgoing": ["1"]}})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	app.main_menu.load_key_layers()
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"}]])
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "desc": "A black wolf is standing here.", "position": "standing"},
	]]])
	await settle(3)
	var targets: TargetState = app.combat.targets
	var commands: CommandRunner = app.commands

	# Selection apart from the target.
	commands.run("#target orc")
	check(targets.selected == ORC and commands.engine.vars.get("target", "") == "orc", "#target orc: the target, and $target follows: %s" % [commands.engine.vars])
	commands.run("#select wolf")
	check(targets.shown == WOLF and targets.selected == ORC and commands.engine.vars.get("target", "") == "orc", "#select leaves $target and the target alone")
	await asked("Y", "wolf")
	check(targets.selected == WOLF and commands.engine.vars.get("target", "") == "wolf", "Y and a name: the game's target, not only the word: %d" % targets.selected)
	await asked("Y", "")
	check(targets.selected == WOLF, "Enter on the word as it stands keeps the target")
	await asked("Y", "troll")
	check(targets.selected == WOLF and commands.engine.vars.get("target", "") == "troll", "nobody here answers: $target is the word, the figure picked stays")
	fight("a black wolf", "fighting")
	await settle(3)
	link.sent.clear()
	commands.run_bound("hit $target")
	check(link.sent == ["hit troll"], "in a fight too the typed word stands: %s" % [link.sent])
	commands.run("#target orc")
	commands.run_bound("hit $target")
	check(link.sent.back() == "hit orc", "until the target changes: %s" % [link.sent])
	fight(null, "standing")
	await settle(3)
	commands.run("#target orc")
	commands.run("#target clear")
	check(targets.selected == -1 and targets.shown == WOLF and not commands.engine.vars.has("target"), "#target clear leaves the selection: %d" % targets.shown)
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	var was: int = targets.shown
	commands.run("#target next")
	check(targets.selected >= 0 and targets.shown == was and commands.engine.vars.get("target", "") != "", "Tab (#target next) changes only the target")
	check(app.hud.bindings.command_for(InputBindings.GLOBAL, tab) == "#target next", "Tab is bound to #target next (global: read ahead of the windows)")
	check(commands.mouse_binding("Left on mob")[1] == "#select $mob" and commands.mouse_binding("Double Left on mob")[1] == "#label $mob"
		and commands.mouse_binding("Right on mob")[1] == "#target $mob" and commands.mouse_binding("Double Left on item")[1] == "#take $item",
		"the shipped mouse bindings")

	# $door the player's.
	link.sent.clear()
	commands.engine.vars.erase("door")
	commands.run_bound("open $door")
	check(link.sent.size() == 1 and str(link.sent[0]).begins_with("open "), "a bound command before a $door is picked is sent all the same: %s" % [link.sent])
	link.sent.clear()
	# The shipped Left on door (FIX.695): every click sets $door, door A, then B, then A again.
	var click: String = str(commands.mouse_binding("Left on door")[1])
	check(click == "#var door=$door $dir", "a shipped binding on a click on a door: '%s'" % click)
	for door: Array in [["gate", "north"], ["hatch", "down"], ["gate", "north"]]:
		commands.run(click, {"door": door[0], "dir": door[1]})
		check(commands.engine.vars.get("door", "") == "%s %s" % door, "a click on the %s sets $door: %s" % [door[0], commands.engine.vars.get("door", "")])
	commands.run_bound("open $door")
	check(link.sent == ["open gate north"], "and a bound command uses it: %s" % [link.sent])
	await asked("X", "portcullis west")
	check(commands.engine.vars.get("door", "") == "portcullis west" and app.hud.doors.explicit_word() == "portcullis west"
		and targets.selection_word() == "portcullis west", "X and a door: $door, the door row and the selection all have it: %s" % app.hud.doors.explicit_word())
	check(commands.engine.substitute("open $door", {}, false) == "open portcullis west", "and the open key sends it")
	check(commands.game_var("door") == null and commands.game_var("target") == null, "the game no longer fills $door and $target")

	# One #examine.
	link.sent.clear()
	commands.run("#examine orc")
	check(app.examine_popup.waiting() == 1 or app.examine_popup.up(), "#examine on a figure opens its details dialog")
	app.examine_popup.close()
	link.sent.clear()
	commands.run("#examine sword")
	check(link.sent == ["examine sword"], "#examine on a thing is examined as typed: %s" % [link.sent])
	check(not commands.engine.groups.has("examine_dialog"), "#examine_dialog is gone")

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: selection apart from the target; $target, $door the player's; one #examine")
	end_test(1 if failed else 0)

func fight(opponent: Variant, position: String) -> void:
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "opponent": opponent, "opponent-hits": null if opponent == null else "healthy", "position": position}]])

func asked(key: String, word: String) -> void:
	app.commands.run(app.hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord(key).event()))
	if not word.is_empty():
		app.commands.prompt.field.text = word
	app.commands.prompt.submit(app.commands.prompt.field.text)
	await settle()
