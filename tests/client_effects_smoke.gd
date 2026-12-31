# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const ORC: int = 22
const WOLF: int = 24
const SAM: int = 26
const TEXTS: Array[String] = ["a;drop all", "{drop all}", "}", "{", "\"drop\" 'all'", "$target $1 $x", "$$", "\\;drop all",
	"#gd OS.get_name()", "one\ndrop all", "one\rdrop all"]
const NO_LINE_BREAKS: Array[String] = ["an action's capture"]

class MenuProbe extends RoomMenu:
	var asked: Array[Vector2] = []

	func show_room_context(point: Vector2) -> void:
		asked.append(point)

var ROOT: String = "user://client_effects_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink
var map: MapCatalogue
var commands: CommandRunner
var engine: CommandEngine
var said: Array[String] = []
var copied: Array[String] = []
var picked: Array[String] = []
var handed: Array[Dictionary] = []
var zoom: float = 0.0
var seconds: float = 100.0
var dialog := PanelContainer.new()
var menu: MenuProbe = null

func _initialize() -> void:
	call_deferred("run")

func add_room(id: String, cell: Vector3i, name: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": exits})

func run() -> void:
	await play()
	if broken():
		return
	every_command_has_a_row()
	await effects()
	if broken():
		return
	raw_send_in_a_button()
	injected()
	line_breaks()
	options_from_mume()
	if broken():
		return
	menu = null
	app.queue_free()
	await process_frame
	if not failed:
		print("PASS: every client command does what it says in a playing session, and MUME's text is data")
	end_test(1 if failed else 0)

func broken() -> bool:
	return _script_errors.count > 0 or not is_instance_valid(app)

func play() -> void:
	root.size = Vector2i(1280, 800)
	map = MapCatalogue.new()
	add_room("1", Vector3i(0, 0, 0), "Old East Road", {"east": {"flags": ["EXIT"], "outgoing": ["2"]}})
	add_room("2", Vector3i(1, 0, 0), "A Quiet Lane", {"west": {"flags": ["EXIT"], "outgoing": ["1"]}})
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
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
	app.overlay = overlay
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
	engine.clock = func() -> float: return seconds
	engine.said.connect(func(text: String, bad: bool) -> void: said.append(("! " if bad else "") + text))
	commands.paths.clipboard = func(text: String) -> void: copied.append(text)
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
		check(here.has(command), "#%s has a row in rows() that shows its effect" % command)
	for command: String in here:
		check(command in names, "#%s, which has a row, is a command" % command)

func effects() -> void:
	var here: Dictionary[String, Array] = rows()
	for command: String in here:
		check(not here[command].is_empty(), "#%s has a line to run" % command)
		for row: Dictionary in here[command]:
			await effect(row)
			if broken():
				return

func effect(row: Dictionary) -> void:
	var line: String = row["line"]
	if row.has("before"):
		(row["before"] as Callable).call()
	Answers.answer(app.hud.target)
	link.sent.clear()
	said.clear()
	seconds += 1.0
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
	all.merge(place_rows())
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
		"print": [{"line": "#print a $cloak cloak", "holds": func() -> bool: return "\n".join(app.console.lines_of("log")).contains("a grey cloak")},
			{"line": "#print -to comms cyan bold hi all", "holds": func() -> bool:
				var text: String = "\n".join(app.console.lines_of("comms"))
				return text.contains("hi all") and text.contains(LineFates.PALETTE["cyan"]) and text.contains("[b]")},
			{"line": "#print -to nope hi", "bad": true}],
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

func stand_among_them() -> void:
	app.thing_card.close()
	app.body_view.confirm_body(true)
	app.navigator.show_observed()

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
	return held != null and app.camera_controller.pointer_wanted(null)

func answered() -> bool:
	var asked: bool = commands.prompt.visible and commands.prompt.caption.text == "tell:" and link.sent.is_empty()
	commands.prompt.submit("hi there")
	return asked and link.sent == ["tell Bob hi there"]

func folder_shown() -> bool:
	var full: String = ProjectSettings.globalize_path(ConfigTree.folder(ROOT))
	return copied == [full] and DirAccess.dir_exists_absolute(full) and said.any(func(line: String) -> bool: return line.contains(full))

func refused_without_a_map() -> bool:
	app.catalogue = map
	return handed.is_empty() and last_info().contains("no map is loaded")

func one_ticket_handed() -> bool:
	return handed.size() == 1 and str(handed[0].get("description")) == "the bridge is wrong" and last_info().contains("queued")

func play_rows() -> Dictionary[String, Array]:
	var explorer := app as MapExplorer
	return {
		"place": [{"line": "#place", "before": func() -> void:
			explorer.zones.places = PlaceBook.new()
			check(explorer.zones.places.register({"slug": "road", "name": "Road", "rooms": ["mume:701"], "text": ["Cobbles and a lamp post."]}), "the test road has lore")
			explorer.show_mume_room({"id": 701, "name": "Old East Road"}),
			"holds": func() -> bool: return explorer.zones.place_card.zone == "road" and explorer.zones.place_card.dismiss()},
			{"line": "#place road", "bad": true}],
		"window": [{"line": "#window line", "holds": func() -> bool: return app.console.is_typing()},
			{"line": "#window map", "holds": func() -> bool: return app.hud.map_large}, {"line": "#window nope", "bad": true}],
		"back": [{"line": "#back", "holds": func() -> bool: return not app.hud.map_large}],
		"leave": [{"line": "#leave", "before": type_in.bind("half a line"),
			"holds": func() -> bool: return not app.console.is_typing() and app.console.input.text == "half a line"}],
		"edit": [{"line": "#edit clear", "before": type_in.bind("half a line"), "holds": func() -> bool: return app.console.input.text.is_empty()}],
		"complete": [{"line": "#complete", "before": half_a_word, "holds": func() -> bool: return app.console.input.text == "wave zanzibar"}],
		"comms": [{"line": "#comms only tell",
			"holds": func() -> bool: return Array(app.session_controller.readers.comms_feed.shown) == ["tell"]},
			{"line": "#comms nope", "bad": true}],
		"mode": [{"line": "#mode transcript", "holds": func() -> bool: return app.hud.view_mode == "transcript"},
			{"line": "#mode log", "holds": func() -> bool: return app.hud.view_mode == "log"}, {"line": "#mode nope", "bad": true}],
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
		"notice": [{"line": "#notice -for 10 red bold Watch out", "holds": func() -> bool:
				return not app.hud.highlight_notice.lines.is_empty() and str(app.hud.highlight_notice.lines[-1]["text"]) == "Watch out" and float(app.hud.highlight_notice.lines[-1]["lifetime"]) == 10.0 and bool(app.hud.highlight_notice.lines[-1]["bold"])},
			{"line": "#notice -clear", "holds": func() -> bool: return app.hud.highlight_notice.lines.is_empty()},
			{"line": "#notice -for nope hi", "bad": true}],
		"banner": [{"line": "#banner -for 0 orange Flee now", "holds": func() -> bool:
				return app.hud.group_calls().banner_text() == "Flee now" and is_inf(app.hud.group_calls().banner_until)},
			{"line": "#banner -clear", "holds": func() -> bool: return app.hud.group_calls().banner_text().is_empty()},
			{"line": "#banner -for -1 hi", "bad": true}],
		"status": [{"line": "#status green Ready", "holds": func() -> bool:
				return app.contexts.ui.status.text == "Ready" and app.contexts.ui.status.text_colour == LineFates.PALETTE["green"]},
			{"line": "#status -clear", "holds": func() -> bool: return app.contexts.ui.status.text.is_empty()}],
		"tells": [{"line": "#tells -for 0 cyan bold Incoming north", "holds": func() -> bool:
				var lines: PackedStringArray = app.hud.messages.lines()
				var marks: PackedStringArray = app.hud.messages.markup()
				if lines.is_empty() or lines[-1] != "Incoming north" or not marks[-1].contains("[b]"):
					return false
				var last_line: RichTextLabel = app.hud.messages.get_child(app.hud.messages.get_child_count() - 1) as RichTextLabel
				var ink: Color = last_line.get_theme_color("default_color")
				app.hud.messages.process_frame_work(FloatingMessages.HOLD_SECONDS + FloatingMessages.FADE_SECONDS + 1.0)
				return app.hud.messages.lines().has("Incoming north") and ink.is_equal_approx(Color.from_string(LineFates.PALETTE["cyan"], ink))},
			{"line": "#tells -clear", "holds": func() -> bool: return app.hud.messages.lines().is_empty()},
			{"line": "#tells -for nope hi", "bad": true}],
		"fight": [{"line": "#fight -for 0 yellow bold Hold east", "holds": func() -> bool:
				var label: Label = app.hud.group_calls().line
				var ink: Color = label.get_theme_color("font_color")
				return app.hud.group_calls().line_text() == "Hold east" and is_inf(app.hud.group_calls().line_until) and label.has_theme_font_override("font") and ink.is_equal_approx(Color.from_string(LineFates.PALETTE["yellow"], ink))},
			{"line": "#fight -clear", "holds": func() -> bool: return app.hud.group_calls().line_text().is_empty()},
			{"line": "#fight -for -1 hi", "bad": true}],
		"gauge": [{"line": "#gauge -for 10 green bold blind=2", "holds": func() -> bool:
				var entry: Dictionary = app.hud.gauges.entry_of("blind")
				app.hud.layout()
				var stacked: bool = app.hud.gauges.visible and app.hud.gauges.size.x <= app.hud.status_corner.size.x and (not app.hud.variables.visible or app.hud.gauges.position.y < app.hud.variables.position.y)
				return app.hud.gauges.value_of("blind") == "2" and str(entry.get("colour", "")) == LineFates.PALETTE["green"] and bool(entry.get("bold", false)) and not is_inf(float(entry.get("until", INF))) and stacked},
			{"line": "#gauge", "holds": func() -> bool: return said.any(func(text: String) -> bool: return text.contains("blind=2"))},
			{"line": "#gauge long=abcdefghijklmnopqrstuvwxyz0123456789abcdefghijkl", "holds": func() -> bool:
				app.hud.layout()
				var pill: Button = app.hud.gauges.pills.get("long") as Button
				return pill != null and pill.clip_text and pill.custom_minimum_size.x <= app.hud.gauges.size.x},
			{"line": "#gauge blind=", "holds": func() -> bool: return app.hud.gauges.value_of("blind").is_empty()},
			{"line": "#gauge hp=100", "holds": func() -> bool: return app.hud.gauges.value_of("hp") == "100"},
			{"line": "#gauge -clear", "holds": func() -> bool:
				if not app.hud.gauges.entries.is_empty():
					return false
				app.hud.gauges.set_gauge("tmp", "1")
				app.session_controller.forget_features()
				return app.hud.gauges.entries.is_empty()},
			{"line": "#gauge nope", "bad": true}],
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
		"card": [{"line": "#card orc", "before": stand_among_them,
			"holds": func() -> bool: return app.thing_card.up() and app.thing_card.key == ORC}, {"line": "#card unicorn", "bad": true}],
		"label": [{"line": "#label orc", "before": func() -> void: app.combat.targets.label_words = PackedStringArray(["quernbil"]),
			"sends": ["label orc quernbil"], "holds": func() -> bool: return app.combat.targets.label_word == "quernbil"},
			{"line": "#label unicorn", "bad": true}],
		"assist": [{"line": "#assist", "before": func() -> void: app.combat.targets.select(SAM), "sends": ["assist sam"]}],
		"rescue": [{"line": "#rescue sam", "sends": ["rescue sam"]}],
		"pk": [{"line": "#pk on", "holds": func() -> bool: return app.session_controller.readers.pk_switch.active()},
			{"line": "#pk status", "holds": func() -> bool: return said.size() == 1 and said[0].contains("PK mode on")},
			{"line": "#pk off", "holds": func() -> bool: return not app.session_controller.readers.pk_switch.active()},
			{"line": "#pk nope", "bad": true}],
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
		"inspect": [{"line": "#inspect look readers.vitals", "holds": func() -> bool: return said.size() == 1 and said[0].contains("object: CharVitals")},
			{"line": "#inspect set console.visible false", "bad": true, "holds": func() -> bool: return app.console.visible}],
		"drive": [{"line": "#drive send say hands", "sends": ["say hands"]},
			{"line": "#drive", "holds": func() -> bool: return said == [GameHands.ABOUT]}],
		"loadmap": [{"line": "#loadmap %s" % ROOT, "bad": true, "holds": func() -> bool: return picked.is_empty()},
			{"line": "#loadmap res://data/map", "holds": func() -> bool: return picked == ["res://data/map"]}],
		"coinloot": [{"line": "#coinloot on", "holds": func() -> bool: return app.ground_loot.coins.enabled},
			{"line": "#coinloot off", "holds": func() -> bool: return not app.ground_loot.coins.enabled}],
		"collect": [{"line": "#collect on", "before": func() -> void: consent(false),
			"holds": func() -> bool: return not app.collector.active() and not capture_of().enabled and not app.session_controller.changed_rooms.allowed},
			{"line": "#collect on", "before": func() -> void:
				consent(true)
				app.collector.set_kind("mobs", true)
				app.collector.set_mode(Collector.DISABLED, false),
			"holds": func() -> bool: return app.collector.active() and app.session_controller.changed_rooms.allowed},
			{"line": "#collect off", "holds": func() -> bool: return not app.collector.active()}],
	}

func consent(given: bool) -> void:
	var share: FindsShare = app.find_children("*", "FindsShare", true, false)[0]
	share.shares = DataProgramDialog.all_of(given)
	share.consent_changed.emit()

func capture_of() -> LiveCapture:
	return app.find_children("*", "LiveCapture", true, false)[0]

func place_rows() -> Dictionary[String, Array]:
	return {
		"aim": [{"line": "#aim look", "before": hold_a_key, "holds": func() -> bool: return let_go() and link.sent == ["look"]},
			{"line": "#aim look", "bad": true}],
		"peek": [{"line": "#peek probe", "before": hold_for_a_peek,
			"holds": func() -> bool: return "probe" in app.hud.peeks.showing() and let_go()},
			{"line": "#peek nope", "bad": true}],
		"dismiss": [{"line": "#dismiss", "before": open_dialog, "holds": func() -> bool: return not dialog.visible}],
		"cycle": [{"line": "#cycle view", "holds": func() -> bool: return app.hud.view_mode == "transcript"},
			{"line": "#cycle view", "holds": func() -> bool: return app.hud.view_mode == "log"}, {"line": "#cycle nope", "bad": true}],
		"roommenu": [{"line": "#roommenu", "before": watch_the_menu, "holds": menu_asked}],
		"scouting": [{"line": "#scouting Bree", "before": func() -> void:
				app.session_controller.scout.directory = ROOT.path_join("scout")
				app.collector.restore({"mode": Collector.CAREFUL, "last": Collector.CAREFUL, "kinds": {"items": true, "mobs": false, "objects": false}})
				app.collector.set_allowed(DataProgramDialog.all_of(false)),
			"holds": func() -> bool: return app.collector.mode == Collector.DISABLED and app.session_controller.scout.active() and app.session_controller.scout.zone == "Bree"},
			{"line": "#scouting stop", "holds": func() -> bool: return not app.session_controller.scout.active()}],
		"audio": [{"line": "#audio volume music 40", "holds": func() -> bool: return is_equal_approx(app.contexts.ui.sound.settings.level(SoundSettings.MUSIC), 0.4)},
			{"line": "#audio nope", "bad": true}],
		"slot": [{"line": "#slot 14 Wave=wave", "holds": func() -> bool: return press_cell("Wave") == ["wave"]},
			{"line": "#slot 99 Look=look", "bad": true}],
		"unslot": [{"line": "#unslot 14", "holds": func() -> bool: return "Wave" not in app.hud.extra_buttons.cell_names()}],
		"quick": [{"line": "#quick -pri 9 Smile=smile", "holds": func() -> bool: return press_quick("Smile") == ["smile"]},
			{"line": "#quick Odd", "bad": true}],
		"unquick": [{"line": "#unquick Smile", "holds": func() -> bool: return "Smile" not in app.hud.quick.labels()}],
		"script": [{"line": "#script greet Bob", "before": write_a_script, "bad": true},
			{"line": "#script greet Bob", "before": func() -> void: commands.scripts.allowed = true, "sends": ["say hello Bob"]}],
		"gd": [{"line": "#gd 2 + 2", "holds": func() -> bool: return said == ["4"]},
			{"line": "#gd send(\"look\")", "before": func() -> void: commands.scripts.allowed = false, "bad": true}],
		"in": [{"line": "#in soon (1000) say hi", "holds": func() -> bool: return after_a_while(2.0) == ["say hi"]}],
		"at": [{"line": "#at boat (08:00:10) say boat", "before": clock_shows.bind(8 * 3600),
			"holds": func() -> bool: return at_the_hour(8 * 3600 + 11) == ["say boat"]}],
		"event": [{"line": "#event >hurt Char.Vitals={say hp $event.hp}", "holds": func() -> bool: return hurt(70) == ["say hp 70"]}],
		"unevent": [{"line": "#unevent hurt", "holds": func() -> bool: return hurt(60).is_empty() and not engine.wants_event("Char.Vitals")}],
		"goto": [{"line": "#goto 2", "holds": func() -> bool: return app.body_view.current == "2"},
			{"line": "#goto 1", "holds": func() -> bool: return app.body_view.current == "1"}],
		"travel": [{"line": "#travel 2", "before": func() -> void: app.body_view.confirm_body(true), "sends": ["east"],
			"holds": func() -> bool: return app.navigator.stop_route(Navigator.ESCAPE)}],
		"whois": [{"line": "#whois Sam", "sends": ["whois Sam"], "holds": whois_looked_up}],
	}

func whois_looked_up() -> bool:
	var people: SkillIntelWindow = app.hud.skill_intel
	if people == null or not people.visible or people.active_tab != "whois" or people.people_page.search_input.text != "Sam":
		return false
	people.close()
	return true

func let_go() -> bool:
	var held: HeldKeys.Hold = commands.holding
	commands.holding = null
	if held == null:
		return false
	held.finish(false)
	return true

func hold_for_a_peek() -> void:
	var peek := Peeks.Peek.new()
	peek.name = "probe"
	app.hud.peeks.add(peek)
	hold_a_key()

func open_dialog() -> void:
	app.hud.add_overlay(dialog)
	DialogStack.join(dialog, dialog.hide)
	DialogStack.raise(dialog)

func watch_the_menu() -> void:
	menu = MenuProbe.new(app.contexts, app.room_context)
	commands.room_menu = menu

func menu_asked() -> bool:
	commands.room_menu = app.room_menu
	return menu.asked == [app.get_viewport().get_mouse_position()]

func press_cell(label: String) -> Array[String]:
	link.sent.clear()
	var place: int = app.hud.extra_buttons.place_named(label)
	check(place >= 0, "%s stands in a cell: %s" % [label, app.hud.extra_buttons.cell_names()])
	if place >= 0:
		app.hud.extra_buttons.buttons[place].pressed.emit()
	return link.sent.duplicate()

func press_quick(label: String) -> Array[String]:
	link.sent.clear()
	app.hud.quick.press(label)
	return link.sent.duplicate()

func write_a_script() -> void:
	var folder: String = ConfigTree.folder(ROOT).path_join(ClientScripts.FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	AtomicFile.write_text(folder.path_join("greet.gd"), "func run(args):\n\tsend(\"say hello \" + args[0])\n")

func after_a_while(more: float) -> Array[String]:
	seconds += more
	commands.timers.tick()
	return link.sent.duplicate()

func clock_shows(second: int) -> void:
	commands.timers.local_clock = func() -> int: return second

func at_the_hour(second: int) -> Array[String]:
	clock_shows(second)
	var out: Array[String] = after_a_while(0.0)
	commands.timers.local_clock = RuleTimers.local_now
	return out

func hurt(hp: int) -> Array[String]:
	link.sent.clear()
	link.feed([[Protocol.CHAR_VITALS, {"hp": hp}]])
	return link.sent.duplicate()

func last_info() -> String:
	var lines: PackedStringArray = app.console.lines_of("info")
	return lines[-1] if not lines.is_empty() else ""

func raw_send_in_a_button() -> void:
	commands.run("#quick -pri 9 Raw={#send tell $1;wave $1}", {"1": "Bob"})
	link.sent.clear()
	app.hud.quick.press("Raw")
	check(link.sent == ["tell $1", "wave Bob"], "#send in a button's commands sends its text as written, the line beside it is filled: %s" % [link.sent])

func injected() -> void:
	commands.run_typed("#action >hear ^Bob says &1=tell Kili $1")
	commands.run_typed("#alias tk=tell Kili $0")
	commands.run_typed("#target clear")
	var ways: Dictionary[String, Callable] = {"an action's capture": by_action, "$gmcp": by_package, "$target": by_target,
		"$tell": by_teller, "a click's variable": by_click, "an alias's argument": by_alias, "a prompt's field": by_prompt,
		"a button's kept value": by_button, "$event": by_event, "a timer's kept value": by_timer,
		"a cell an action exchanged": by_cell}
	for way: String in ways:
		for text: String in TEXTS:
			if way in NO_LINE_BREAKS and text != flat(text):
				continue
			seconds += 10.0
			link.sent.clear()
			ways[way].call(text)
			var expected: String = LastTeller.teller(text) if way == "$tell" else flat(text)
			check(link.sent == ["tell Kili " + expected], "%s holding %s is data, one command: %s" % [way, text.c_escape(), link.sent])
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
	commands.forget_tellers()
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

func by_event(text: String) -> void:
	if not engine.wants_event("room"):
		commands.run_typed("#event >probe room={tell Kili $event.name}")
	engine.hear_event("room", {"name": text})

func by_timer(text: String) -> void:
	engine.run_rule("action probe", "#in probe (1000) tell Kili $1", {"1": text})
	after_a_while(2.0)

func by_cell(text: String) -> void:
	engine.run_rule("action probe", "#slot 14 Kept=tell Kili $1", {"1": text})
	press_cell("Kept")

static func flat(text: String) -> String:
	return text.replace("\n", " ").replace("\r", " ")

func line_breaks() -> void:
	for text: String in ["sam\ndrop all", "sam\rdrop all"]:
		for row: Array in [["#examine $mob", {"mob": text}, "examine sam drop all"], ["#rescue $mob", {"mob": text}, "rescue sam drop all"],
				["#way toggle", {"dir": "north", "door": text}, "open sam drop all north"]]:
			seconds += 10.0
			Answers.answer(app.hud.target)
			link.sent.clear()
			var line: String = row[0]
			var values: Dictionary = row[1]
			commands.run(line, values)
			check(link.sent == [row[2]], "%s with %s in it is one line: %s" % [line, text.c_escape(), link.sent])

func options_from_mume() -> void:
	for option: String in ["-room here Trap", "-mob wolf Trap", "-char -room 1 Trap", "-for 5 Trap", "-pri 9 Trap"]:
		seconds += 10.0
		var kept: int = engine.core.quicks.size() + engine.character.quicks.size()
		engine.run_rule("action probe", "#quick $1=look", {"1": option})
		check(engine.core.quicks.size() + engine.character.quicks.size() == kept, "'%s' from MUME's text saves no button" % option)
		check("Trap" not in app.hud.quick.labels(), "nor is it read as an option: %s" % [app.hud.quick.labels()])
