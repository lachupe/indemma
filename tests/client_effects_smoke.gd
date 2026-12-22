# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const ORC: int = 22
const WOLF: int = 24
const SAM: int = 26
const ELSEWHERE: Dictionary[String, Array] = {
	"aim": ["key_presses_smoke", "#aim"], "dismiss": ["input_layer_smoke", "#dismiss"], "peek": ["peeks_smoke", "#peek"],
	"cycle": ["key_cycles_smoke", "#cycle"], "goto": ["goto_smoke", "#goto"], "travel": ["free_travel_smoke", "#travel"],
	"scouting": ["zone_scout_smoke", "scouting"], "slot": ["action_bar_smoke", "#slot"], "unslot": ["action_bar_smoke", "#unslot"],
	"quick": ["quick_buttons_smoke", "#quick"], "unquick": ["quick_buttons_smoke", "#unquick"],
	"audio": ["audio_command_smoke", "#audio"], "script": ["client_scripts_smoke", "#script"], "gd": ["client_scripts_smoke", "#gd"],
	"in": ["client_timers_smoke", "#in"], "at": ["client_timers_smoke", "#at"],
	"event": ["client_events_smoke", "#event"], "unevent": ["client_events_smoke", "#unevent"],
	"menu": ["thing_card_smoke", "show_room_context"],
}
const TEXTS: Array[String] = ["a;drop all", "{drop all}", "}", "{", "\"drop\" 'all'", "$target $1 $x", "$$", "\\;drop all",
	"#gd OS.get_name()", "one\ndrop all"]

var ROOT: String = "user://client_effects_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var map: MapCatalogue
var commands: CommandRunner
var engine: CommandEngine
var said: Array[String] = []
var opened: Array[String] = []
var picked: Array[String] = []
var handed: Array[Dictionary] = []
var zoom: float = 0.0
var seconds: float = 100.0

func _initialize() -> void:
	call_deferred("run")

func add_room(id: String, cell: Vector3i, name: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": exits})

func run() -> void:
	await play()
	every_command_has_a_row()
	await effects()
	raw_send_in_a_button()
	injected()
	app.queue_free()
	await process_frame
	if not failed:
		print("PASS: every client command does what it says in a playing session, and MUME's text is data")
	end_test(1 if failed else 0)

func play() -> void:
	root.size = Vector2i(1280, 800)
	map = MapCatalogue.new()
	add_room("1", Vector3i(0, 0, 0), "Old East Road", {"east": {"flags": ["EXIT"], "outgoing": ["2"]}})
	add_room("2", Vector3i(1, 0, 0), "A Quiet Lane", {"west": {"flags": ["EXIT"], "outgoing": ["1"]}})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	current_scene = app
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.mob_db.local_path = ROOT.path_join("mobs.json")
	app.catalogue = map
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	app.main_menu.load_key_layers()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90,
		"position": "standing", "mood": "normal"}]])
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed([[Protocol.GROUP_SET, [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 100, "hp-string": "fine"},
	]]])
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "desc": "A black wolf is standing here.", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "desc": "Sam is standing here.", "position": "standing"},
	]]])
	await settle(3)
	commands = app.commands
	engine = commands.engine
	engine.said.connect(func(text: String, bad: bool) -> void: said.append(("! " if bad else "") + text))
	commands.open_path = func(path: String) -> void: opened.append(path)
	app.session_controller.mapedit_requests.send = func(request: Dictionary) -> Dictionary:
		handed.append(request)
		return {"ok": true, "message": "queued"}
	check(app.map_picker.dir_selected.has_connections(), "the map picker's choice of a folder is played by someone")
	for connection: Dictionary in app.map_picker.dir_selected.get_connections():
		app.map_picker.dir_selected.disconnect(connection["callable"])
	app.map_picker.dir_selected.connect(func(folder: String) -> void: picked.append(folder))
	check(app.session_controller.ports.session.gate.playing(), "the session is a playing one")

func registered() -> Array[String]:
	var names: Array[String] = []
	names.assign(engine.handlers.keys() + CommandEngine.BUILT_INS.keys())
	return names

func every_command_has_a_row() -> void:
	var here: Dictionary[String, Array] = rows()
	var names: Array[String] = registered()
	for command: String in names:
		check(here.has(command) != ELSEWHERE.has(command), "#%s has a row in rows(), or the test of its effect in ELSEWHERE, and not both" % command)
	for command: String in here.keys() + ELSEWHERE.keys():
		check(command in names, "#%s, which has a row, is a command" % command)
	for command: String in ELSEWHERE:
		var file: String = "res://tests/%s.gd" % ELSEWHERE[command][0]
		check(FileAccess.get_file_as_string(file).contains(str(ELSEWHERE[command][1])), "%s tests #%s" % [file, command])

func effects() -> void:
	var here: Dictionary[String, Array] = rows()
	for command: String in here:
		check(not here[command].is_empty(), "#%s has a line to run" % command)
		for row: Dictionary in here[command]:
			await effect(row)

func effect(row: Dictionary) -> void:
	var line: String = row["line"]
	if row.has("before"):
		(row["before"] as Callable).call()
	app.hud.target.pending.clear()
	link.sent.clear()
	said.clear()
	var errors: int = _script_errors.count
	commands.run_typed(line)
	var sent: Array[String] = link.sent.duplicate()
	var wanted: Array[String] = []
	wanted.assign(row.get("sends", []))
	check(sent == wanted, "%s sends %s: %s" % [line, wanted, sent])
	var bad: bool = said.any(func(text: String) -> bool: return text.begins_with("! "))
	check(bad == bool(row.get("bad", false)), "%s is %s: %s" % [line, "refused" if row.get("bad", false) else "taken", said])
	if row.has("holds"):
		var holds: Callable = row["holds"]
		var good: bool = holds.call()
		if not good:
			await settle(2)
			good = holds.call()
		check(good, "%s does what it says (said %s)" % [line, said])
	await settle(1)
	check(_script_errors.count == errors, "%s runs with no script error" % line)

func in_rules(key: String) -> bool:
	return engine.core.actions.has(key)

func rows() -> Dictionary[String, Array]:
	var all: Dictionary[String, Array] = {}
	all.merge(rule_rows())
	all.merge(play_rows())
	all.merge(thing_rows())
	all.merge(tool_rows())
	return all

func rule_rows() -> Dictionary[String, Array]:
	return {
		"if": [{"line": "#if (2 > 1) {say yes;say more};#else say no", "sends": ["say yes", "say more"]}],
		"else": [{"line": "#if (1 > 2) say yes;#else say no", "sends": ["say no"]}, {"line": "#else say no", "bad": true}],
		"alias": [{"line": "#alias hh=say hi", "holds": func() -> bool: return engine.alias_of("hh") == "say hi"},
			{"line": "hh", "sends": ["say hi"]}],
		"unalias": [{"line": "#unalias hh", "holds": func() -> bool: return engine.alias_of("hh").is_empty()}, {"line": "hh", "sends": ["hh"]}],
		"var": [{"line": "#var cloak=grey", "holds": func() -> bool: return engine.vars.get("cloak") == "grey"},
			{"line": "wear $cloak", "sends": ["wear grey"]}],
		"print": [{"line": "#print a $cloak cloak", "holds": func() -> bool: return said == ["a grey cloak"]}],
		"unvar": [{"line": "#unvar cloak", "holds": func() -> bool: return not engine.vars.has("cloak")}],
		"bind": [{"line": "#bind F9=look", "holds": func() -> bool: return engine.core.bindings.values().has("look")}],
		"unbind": [{"line": "#unbind F9", "holds": func() -> bool: return not engine.core.bindings.values().has("look")}],
		"list": [{"line": "#list moods=wimpy, brave", "holds": func() -> bool: return engine.core.lists.get("moods") == "wimpy, brave"}],
		"button": [{"line": "#button Hug=hug", "holds": func() -> bool: return engine.core.buttons.get("Hug") == "hug"}],
		"unbutton": [{"line": "#unbutton Hug", "holds": func() -> bool: return not engine.core.buttons.has("Hug")}],
		"action": [{"line": "#action >poke ^&1 pokes you.=smile $1", "holds": func() -> bool: return heard("Bob pokes you.") == ["smile Bob"]}],
		"unaction": [{"line": "#unaction poke", "holds": func() -> bool: return heard("Bob pokes you.").is_empty()}],
		"gag": [{"line": "#gag >fog ^Fog rolls", "holds": func() -> bool: return in_rules(">fog")}],
		"ungag": [{"line": "#ungag fog", "holds": func() -> bool: return not in_rules(">fog")}],
		"level": [{"line": "#level >quiet ^Rain falls=0", "holds": func() -> bool: return in_rules(">quiet")}],
		"unlevel": [{"line": "#unlevel quiet", "holds": func() -> bool: return not in_rules(">quiet")}],
		"mark": [{"line": "#mark >rain ^Rain falls=red", "holds": func() -> bool: return in_rules(">rain")}],
		"unmark": [{"line": "#unmark rain", "holds": func() -> bool: return not in_rules(">rain")}],
		"reaction": [{"line": "#reaction comm.tell level=2", "holds": func() -> bool: return in_rules("reaction comm.tell")}],
		"unreaction": [{"line": "#unreaction comm.tell", "holds": func() -> bool: return not in_rules("reaction comm.tell")}],
		"include": [{"line": "#include zz", "bad": true, "holds": func() -> bool: return engine.core.includes.has("zz")}],
		"uninclude": [{"line": "#uninclude zz", "holds": func() -> bool: return not engine.core.includes.has("zz")}],
		"help": [{"line": "#help #rescue", "holds": func() -> bool: return said.size() == 1 and said[0].begins_with("#rescue")}],
		"import": [{"line": "#import imp.txt", "before": func() -> void: write_rules("imp.txt", "#alias imp=bow\n"),
			"holds": func() -> bool: return engine.alias_of("imp") == "bow"},
			{"line": "#import none.txt", "bad": true}],
		"export": [{"line": "#export out.txt", "holds": func() -> bool: return read_rules("out.txt").contains("imp=bow")}],
		"reload": [{"line": "#reload", "before": func() -> void: write_rules("core.txt", read_rules("core.txt") + "\n#alias zz=look\n"),
			"holds": func() -> bool: return engine.alias_of("zz") == "look"}],
	}

func write_rules(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ConfigTree.folder(ROOT))
	AtomicFile.write_text(ConfigTree.folder(ROOT).path_join(file), text)

func read_rules(file: String) -> String:
	return FileAccess.get_file_as_string(ConfigTree.folder(ROOT).path_join(file))

func type_in(text: String) -> void:
	app.console.focus_input()
	app.console.input.text = text
	app.console.input.caret_column = text.length()

func half_a_word() -> void:
	app.console.remember("wave zanzibar", false)
	type_in("wave zanz")

func heard(line: String) -> Array[String]:
	link.sent.clear()
	engine.hear(line)
	return link.sent.duplicate()

func hold_a_key() -> void:
	commands.holding = Peeks.unheld()

func pointer_is_held() -> bool:
	var held: HeldKeys.Hold = commands.holding
	commands.holding = null
	return held != null and app.camera_controller._free_hold == held

func answered() -> bool:
	var asked: bool = commands.prompt.visible and commands.prompt.caption.text == "tell:" and link.sent.is_empty()
	commands.prompt.submit("hi there")
	return asked and link.sent == ["tell Bob hi there"]

func folder_shown() -> bool:
	return opened == [ConfigTree.folder(ROOT)] and DirAccess.dir_exists_absolute(ConfigTree.folder(ROOT))

func refused_without_a_map() -> bool:
	app.catalogue = map
	return handed.is_empty() and last_info().contains("no map is loaded")

func one_ticket_handed() -> bool:
	return handed.size() == 1 and str(handed[0].get("description")) == "the bridge is wrong" and last_info().contains("queued")

func play_rows() -> Dictionary[String, Array]:
	return {
		"window": [{"line": "#window line", "holds": func() -> bool: return app.console.is_typing()},
			{"line": "#window map", "holds": func() -> bool: return app.hud.map_large}, {"line": "#window nope", "bad": true}],
		"back": [{"line": "#back", "holds": func() -> bool: return not app.hud.map_large}],
		"leave": [{"line": "#leave", "before": type_in.bind("half a line"),
			"holds": func() -> bool: return not app.console.is_typing() and app.console.input.text == "half a line"}],
		"edit": [{"line": "#edit clear", "before": type_in.bind("half a line"), "holds": func() -> bool: return app.console.input.text.is_empty()}],
		"complete": [{"line": "#complete", "before": half_a_word, "holds": func() -> bool: return app.console.input.text == "wave zanzibar"}],
		"comms": [{"line": "#comms only tell",
			"holds": func() -> bool: return Array(app.input_controller.text_dialogs().comms_drawer.feed.shown) == ["tell"]},
			{"line": "#comms nope", "bad": true}],
		"mode": [{"line": "#mode log", "holds": func() -> bool: return app.hud.view_mode == "log"},
			{"line": "#mode world", "holds": func() -> bool: return app.hud.view_mode == "world"}, {"line": "#mode nope", "bad": true}],
		"walk": [{"line": "#walk north", "sends": ["north"]}, {"line": "#walk nope", "bad": true}],
		"ghost": [{"line": "#ghost east", "holds": func() -> bool: return app.body_view.peeking and app.body_view.current == "2"},
			{"line": "#ghost home", "holds": func() -> bool: return not app.body_view.peeking and app.body_view.current == "1"}],
		"pointer": [{"line": "#pointer", "bad": true},
			{"line": "#pointer", "before": hold_a_key, "holds": pointer_is_held}],
		"camera": [{"line": "#camera zoom-in", "before": func() -> void: zoom = app.rig.camera.size,
			"holds": func() -> bool: return app.rig.camera.size < zoom}, {"line": "#camera orbit", "bad": true}],
		"view": [{"line": "#view third", "holds": func() -> bool: return app.camera_controller.mode() == CameraController.THIRD_PERSON},
			{"line": "#view nope", "bad": true}],
		"turn": [{"line": "#turn left", "holds": func() -> bool: return app.camera_controller.third_keys.turning()}, {"line": "#turn nope", "bad": true},
			{"line": "#view high", "holds": func() -> bool: return app.camera_controller.mode() != CameraController.THIRD_PERSON}],
		"calls": [{"line": "#calls", "holds": func() -> bool: return app.hud.group_calls().is_open()},
			{"line": "#calls", "holds": func() -> bool: return not app.hud.group_calls().is_open()}],
		"show": [{"line": "#show banner Flee now", "holds": func() -> bool: return app.hud.group_calls().banner_text() == "Flee now"},
			{"line": "#show comms hi all", "holds": func() -> bool: return "\n".join(app.console.lines_of("comms")).contains("hi all")},
			{"line": "#show nope hi", "bad": true}],
		"send": [{"line": "#send say $mob; look", "sends": ["say $mob", "look"]}],
		"prompt": [{"line": "#prompt tell: tell Bob $0", "holds": answered}],
	}

func thing_rows() -> Dictionary[String, Array]:
	return {
		"select": [{"line": "#select wolf", "holds": func() -> bool: return app.combat.targets.shown == WOLF and app.combat.targets.selected == -1},
			{"line": "#select unicorn", "bad": true}],
		"target": [{"line": "#target orc", "holds": func() -> bool: return app.combat.targets.selected == ORC and engine.vars.get("target") == "orc"},
			{"line": "hit $target", "sends": ["hit orc"]},
			{"line": "#target unicorn", "bad": true},
			{"line": "#action >follow ^&1 pokes you.=kill $target", "holds": func() -> bool:
				app.combat.targets.select(SAM)
				var sent: Array[String] = heard("Bob pokes you.")
				commands.run_typed("#unaction follow")
				return sent == ["kill sam"]},
			{"line": "#target clear", "holds": func() -> bool: return app.combat.targets.selected == -1 and not engine.vars.has("target")}],
		"card": [{"line": "#card orc", "before": func() -> void: app.thing_card.close(),
			"holds": func() -> bool: return app.thing_card.up() and app.thing_card.key == ORC}, {"line": "#card unicorn", "bad": true}],
		"assist": [{"line": "#assist", "before": func() -> void: app.combat.targets.select(SAM), "sends": ["assist sam"]}],
		"rescue": [{"line": "#rescue sam", "sends": ["rescue sam"]}],
		"change": [{"line": "#change mood brave", "sends": ["change mood brave"]}, {"line": "#change nope 1", "bad": true}],
		"stat": [{"line": "#stat", "sends": ["stat"]}],
		"take": [{"line": "#take sword", "sends": ["get sword"]}],
		"examine": [{"line": "#examine sword", "sends": ["examine sword"]}],
		"way": [{"line": "#way toggle n", "sends": ["open exit north"], "holds": func() -> bool: return engine.vars.get("door") == "exit north"},
			{"line": "#way nope", "bad": true}],
	}

func tool_rows() -> Dictionary[String, Array]:
	return {
		"dev": [{"line": "#dev mobs", "bad": true, "before": func() -> void: app.hud.bindings.developer = false,
			"holds": func() -> bool: return not app.mob_panel.visible},
			{"line": "#dev mobs", "before": func() -> void: app.hud.bindings.developer = true, "holds": func() -> bool: return app.mob_panel.visible},
			{"line": "#dev mobs", "holds": func() -> bool: return not app.mob_panel.visible}],
		"socials": [{"line": "#socials off", "holds": func() -> bool: return app.socials.mode == "off"}],
		"savemobs": [{"line": "#savemobs", "holds": func() -> bool: return FileAccess.file_exists(app.mob_db.own_file())}],
		"rules": [{"line": "#rules", "holds": folder_shown}],
		"createticket": [{"line": "#createticket the bridge is wrong", "before": func() -> void: app.catalogue = null, "holds": refused_without_a_map},
			{"line": "#createticket", "holds": func() -> bool: return handed.is_empty() and last_info().contains("needs a description")},
			{"line": "#createticket the bridge is wrong", "holds": one_ticket_handed}],
		"loadmap": [{"line": "#loadmap %s" % ROOT, "bad": true, "holds": func() -> bool: return picked.is_empty()},
			{"line": "#loadmap res://data/map", "holds": func() -> bool: return picked == ["res://data/map"]}],
		"collect": [{"line": "#collect on", "before": func() -> void: app.collector.set_mode(Collector.DISABLED, false),
			"holds": func() -> bool: return app.collector.active()},
			{"line": "#collect off", "holds": func() -> bool: return not app.collector.active()}],
	}

func last_info() -> String:
	var lines: PackedStringArray = app.console.lines_of("info")
	return lines[-1] if not lines.is_empty() else ""

func raw_send_in_a_button() -> void:
	commands.run("#quick -pri 9 Raw={#send tell $1;wave $1}", {"1": "Bob"})
	link.sent.clear()
	app.hud.quick.press("Raw")
	check(link.sent == ["tell $1", "wave Bob"], "#send in a button's commands sends its text as written, the line beside it is filled: %s" % [link.sent])

func injected() -> void:
	engine.clock = func() -> float: return seconds
	commands.run_typed("#action >hear ^Bob says &1=tell Kili $1")
	commands.run_typed("#alias tk=tell Kili $0")
	commands.run_typed("#target clear")
	var ways: Dictionary[String, Callable] = {"an action's capture": by_action, "$gmcp": by_package, "$target": by_target,
		"$tell": by_teller, "a click's variable": by_click, "an alias's argument": by_alias, "a prompt's field": by_prompt,
		"a button's kept value": by_button}
	for way: String in ways:
		for text: String in TEXTS:
			if way == "an action's capture" and text.contains("\n"):
				continue
			seconds += 10.0
			link.sent.clear()
			ways[way].call(text)
			check(link.sent == ["tell Kili " + text.replace("\n", " ")], "%s holding %s is data, one command: %s" % [way, text.c_escape(), link.sent])
	link.sent.clear()
	said.clear()
	commands.run("$mob", {"mob": "#gd OS.get_name()"})
	check(link.sent.is_empty() and said.size() == 1 and said[0].begins_with("! "), "a line MUME's text makes a # command is neither run nor sent: %s %s" % [link.sent, said])
	app.session_controller.readers.gmcp.last.erase("Room.Probe")

func by_action(text: String) -> void:
	engine.hear_output("Bob says %s\n" % text)

func by_package(text: String) -> void:
	app.session_controller.readers.gmcp.last["Room.Probe"] = {"name": text}
	commands.run("tell Kili $gmcp.Room.Probe.name")

func by_target(text: String) -> void:
	engine.set_var("target", text)
	commands.run("tell Kili $target")

func by_teller(text: String) -> void:
	commands.told_by(text)
	commands.run("tell Kili $tell")

func by_click(text: String) -> void:
	commands.run("tell Kili $mob", {"mob": text})

func by_alias(text: String) -> void:
	commands.run("tk $mob", {"mob": text})

func by_prompt(text: String) -> void:
	commands.prompt.ask("tell:", "tell Kili $0", text)
	commands.prompt.submit(text)

func by_button(text: String) -> void:
	commands.run("#quick -pri 9 Kept=tell Kili $mob", {"mob": text})
	app.hud.quick.press("Kept")
