# tier: fast
extends "res://tests/test_support.gd"

# The prioritised Log hooked up in play (HUD v1 round 3, point 16; TODO 9.7b, the spec's section 37), synthetic: the
# world scene with no map and a link that says it is attached and driving, fed MMapper's packages by hand.
#   - With no `log` in MMapper.Session.State the compact view keeps the full stream (Main), so nothing is lost;
#   - with `log: 1` it shows the ranked lines (MMapper.Log.Line through ImportantLog.line_added, ConsolePanel.set_source()
#     on the "log" tab), in MUME's colours, and the full transcript stays in Main: Ctrl+L's reader shows Main, closing
#     it brings the Log back; the command line's history stays Main's;
#   - a line routed `screen` (a group tell, "That really HURT!") floats over the world as well; a tell does not twice;
#   - a right click on a Log line opens the Log's menu, whose "Edit Line Fate…" opens the dialog for that line's entry;
#   - the Log going away (the link lost) brings the full stream back.
#
#   ./run.sh --headless --script tests/log_hookup_smoke.gd

const FIRST := preload("res://src/runtime/hud/target_bar.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func line(seq: int, plain: String, priority: int, route: String, tags: Array) -> Dictionary:
	return {"seq": seq, "text": plain, "plain": plain, "priority": priority, "route": route, "tags": tags, "about": "", "rule": "d.test"}

func seen_in(place: String, words: String) -> int:
	var hud: Hud = app.hud
	var found: Array[String] = []
	match place:
		"comms":
			for channel: String in ["watched", "narrate", "group"]:
				for message: Dictionary in app.readers.comms_feed.messages_for(channel):
					found.append(str(message))
		"toast":
			for row: Dictionary in hud.highlight_notice.lines:
				for turn: int in range(int(row["count"])):
					found.append(str(row["text"]))
		"change":
			for row: Dictionary in hud.notices.lines:
				found.append(str(row["words"]))
		"banner":
			found.append(hud.group_calls().banner_text())
		"line":
			found.append(hud.group_calls().line_text())
		"float":
			for text: String in hud.messages.lines():
				found.append(text)
		_:
			for text: String in app.console.lines_of(place):
				found.append(text)
	return found.filter(func(text: String) -> bool: return text.contains(words)).size()

func only_in(wanted: Array[String], words: String) -> void:
	for place: String in ["log", "comms", "toast", "change", "banner", "line", "float", "info", "combat", "group"]:
		var count: int = seen_in(place, words)
		check(count == (1 if place in wanted else 0), "\"%s\" is once in %s only, in %s %d times" % [words, wanted, place, count])

func log_line(seq: int, plain: String, rule: String, route: String = "log") -> void:
	var fields: Dictionary = line(seq, plain, 5, route, [])
	fields["rule"] = rule
	link.feed([["MMapper.Log.Line", fields]])

func moved_lines() -> void:
	var rules: CommandEngine = app.commands.engine
	for owner_table: Reactions in [app.hud.reactions, app.hud.notices.reactions, app.hud.messages.reactions, app.readers.comms_feed.reactions,
			app.contexts.ui.sound.catalogue().reactions]:
		check(owner_table == rules.reactions, "every owner asks the engine's table")
	var seq: int = 100
	log_line(seq, "Omen shipped.", "d.t.g2")
	only_in(["log"], "Omen shipped.")
	for zone: String in ["log", "comms", "toast", "card", "change", "banner", "line", "float", "info", "combat", "group", "transcript", "system", "none"]:
		seq += 1
		rules.run_client("reaction", "t.g2 zone=" + zone)
		log_line(seq, "Omen of %d." % seq, "d.t.g2")
		var wanted: Array[String] = []
		if zone not in ["transcript", "system", "none"]:
			wanted.append("toast" if zone == "card" else zone)
		only_in(wanted, "Omen of %d." % seq)
	rules.run_client("reaction", "t.g2 zone=toast colour=red notice")
	log_line(seq + 1, "Omen marked.", "d.t.g2")
	only_in(["toast"], "Omen marked.")
	rules.run_client("reaction", "t.g2 zone=toast notice level=0")
	log_line(seq + 2, "Omen unranked.", "d.t.g2")
	only_in(["toast"], "Omen unranked.")
	rules.run_client("reaction", "t.g2 off")
	log_line(seq + 3, "Omen hushed.", "d.t.g2")
	only_in([], "Omen hushed.")
	rules.run_client("unreaction", "t.g2")
	seq += 3
	for zone: String in ["comms", "log", "toast", "banner", "float", "none", "off"]:
		seq += 1
		rules.run_client("reaction", "comm.narrate " + ("off" if zone == "off" else "zone=" + zone))
		var words: String = "Gandalf narrates 'tale %d'" % seq
		link.feed([["MMapper.Xml.Element", {"tag": "narrate", "category": "communication", "text": words}]])
		log_line(seq, words, "d.tag.comm.narrate")
		var wanted: Array[String] = []
		if zone != "off":
			wanted.append("log")
		if zone not in ["log", "none", "off"]:
			wanted.append(zone)
		only_in(wanted, "tale %d" % seq)
	rules.run_client("unreaction", "comm.narrate")
	for zone: String in ["comms", "log", "toast", "banner", "float", "none", "off"]:
		seq += 1
		rules.run_client("reaction", "comm.gtell " + ("off" if zone == "off" else "zone=" + zone))
		var told: String = "Woden tells the group 'plan %d'" % seq
		link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": told}]])
		log_line(seq, told, "d.tag.comm.gtell", "screen")
		var wanted: Array[String] = []
		if zone != "off":
			wanted.append("log")
		if zone not in ["log", "none", "off"]:
			wanted.append(zone)
		only_in(wanted, "plan %d" % seq)
	rules.run_client("unreaction", "comm.gtell")
	rules.run_client("reaction", "comm.tell off")
	link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": "Woden tells the group 'still here'"}]])
	link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": "Woden tells you 'not here'"}]])
	check(seen_in("float", "still here") == 1 and seen_in("float", "not here") == 0, "private tells switched off, a group tell still floats")
	rules.run_client("unreaction", "comm.tell")

func told_events() -> void:
	var rules: CommandEngine = app.commands.engine
	var controller: SessionController = app.session_controller
	var tell_all: Callable = func(words: String) -> void:
		link.feed([["MMapper.Xml.Element", {"tag": "hit", "category": "combat", "text": "Blow " + words}]])
		controller.group.event.emit("Group " + words, "group.joined")
		controller.mob_db.noted.emit("Creature " + words, "creature.model")
		controller.scout.notice.emit("Scouting " + words, "scout.done")
		controller.xml_stream.achievement_earned.emit({"tag": "achievement", "text": "Deed " + words})
	tell_all.call("shipped")
	check(seen_in("combat", "Blow shipped") == 1 and seen_in("group", "Group shipped") == 1 and seen_in("main", "Creature shipped") == 1
		and seen_in("main", "Scouting shipped") == 1 and seen_in("info", "Deed shipped") == 1, "each owner's words stand where they did")
	var ids: Array[String] = ["fight.line", "group.joined", "creature.model", "scout.done", "moment.achievement"]
	for id: String in ids:
		rules.run_client("reaction", id + " off")
	tell_all.call("hushed")
	for place: String in ["main", "info", "combat", "group", "change", "log"]:
		check(seen_in(place, "hushed") == 0, "switched off, none is in " + place)
	for id: String in ids:
		rules.run_client("unreaction", id)
	rules.run_client("reaction", "link.lost off")
	var before: int = seen_in("main", "Disconnected.")
	controller.on_link_state("disconnected")
	check(seen_in("main", "Disconnected.") == before + 1, "a lost link is said even switched off")
	rules.run_client("unreaction", "link.lost")

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var console: ConsolePanel = app.console
	var log: ImportantLog = app.session_controller.important_log
	# The client's own "(auto: ...)" lines (the level check's as the character comes in, FIX.213) are
	# quiet_looks_smoke's; here the Log holds MMapper's ranked lines only.
	app.session_controller.auto_commands.write = Callable()

	# -- No Log: the full stream --
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	check(not log.available() and console.channel == "main" and not console.log_wanted, "no `log` in Session.State: the compact view is the full stream")

	# -- The Log --
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "log": 1}]])
	await settle(2)
	check(log.available() and console.log_wanted and console.channel == "log", "with `log: 1` the compact view is the Log")
	link.feed([ProtocolFrames.terminal_output("A big orc is standing here.\r\n")])
	link.feed([["MMapper.Log.Line", line(1, "Kili tells the group 'heal'", 10, "screen", ["comm", "comm.gtell"])]])
	link.feed([["MMapper.Log.Line", line(2, "Gandalf narrates 'Anyone near Fornost?'", 8, "log", ["comm", "comm.narrate"])]])
	await settle(2)
	var shown: String = "\n".join(console.lines_of("log"))
	check(console.lines_of("log").size() == 2 and shown.contains("Kili tells the group") and not shown.contains("big orc"),
		"the Log holds the ranked lines only: %s" % shown)
	check("\n".join(console.lines_of("main")).contains("big orc"), "and Main keeps the full transcript")
	check(console.log_entries.size() == 2 and int(console.log_entries[1]["seq"]) == 2, "each line keeps its entry for the rule editor")
	check(not app.hud.messages.lines().has("Kili tells the group 'heal'"), "a group tell is not floated by the Log, as a private one is not: %s" % [app.hud.messages.lines()])
	check(not app.hud.messages.lines().has("Gandalf narrates 'Anyone near Fornost?'"), "a line routed to the Log only does not")
	link.feed([["MMapper.Log.Line", line(3, "Sam tells you 'hi'", 10, "screen", ["comm", "comm.tell"])]])
	await settle(1)
	check(not app.hud.messages.lines().has("Sam tells you 'hi'"), "a tell is not floated by the Log (FloatingMessages.speech() floats tells)")

	# -- Ctrl+L's reader: the full transcript --
	console.set_expanded(true)
	await settle(1)
	check(console.channel == "main", "opened up, the reader shows the full transcript")
	console.set_expanded(false)
	await settle(1)
	check(console.channel == "log", "closed again, the Log")
	check(console.history_tab() == "main", "the command line's history is Main's while the Log shows")

	# -- A right click on a Log line --
	await settle(2)
	var label: RichTextLabel = console._views["log"].label
	var entry: Dictionary = console.log_entry_at(Vector2(4.0, 2.0))
	check(not entry.is_empty() and int(entry.get("seq", 0)) == 1, "the line under the pointer is found: %s" % [entry.get("plain", "")])
	link.packages.clear()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = Vector2(4.0, 2.0)
	label.gui_input.emit(press)
	await settle(1)
	var menu: LogMenu = app.session_controller.log_menu
	check(menu.visible and menu.entry.get("seq") == 1 and menu.get_item_index(LogMenu.EDIT_FATE) >= 0
		and menu.get_item_index(LogMenu.COPY) >= 0 and menu.get_item_index(LogMenu.QUICK_GAG) >= 0
		and menu.get_item_index(LogMenu.QUICK_HIGHLIGHT) >= 0,
		"a right click opens the Log's menu on that line with Copy, Fate, Gag and Highlight")
	menu.hide()
	check(menu.get_item_index(LogMenu.SET_LEVEL) >= 0 and menu.level_menu.is_item_checked(10), "and Set level, with the line's level marked")
	var rules: CommandEngine = app.commands.engine
	menu.choose_level(3)
	var levelled: Array = rules.core.actions.values().filter(func(rule: Dictionary) -> bool: return InputProfile.rule_of(rule) == "level")
	check(levelled.size() == 1 and int(levelled[0]["level"]) == 3 and int(rules.fate_of_entry(menu.entry)["level"]) == 3,
		"Set level writes a #level line that rules the line: %s" % [levelled])
	var fate: LineFateDialog = app.session_controller.fate_dialog
	var level_key: String = InputProfile.action_key(levelled[0])
	var answers: Array[RuleSave.Answer] = []
	await await_frames_until(func() -> bool: return not rules.tree.saving(), 20.0)
	rules.tree.saved.connect(func(answer: RuleSave.Answer) -> void: answers.append(answer))
	fate.open_rule(rules.rule_now(level_key))
	fate.level_button.select(6)
	fate.save()
	await await_frames_until(func() -> bool: return not rules.tree.saving(), 20.0)
	check(not fate.visible and int(rules.rule_now(level_key).get("level", -1)) == 5 and answers.size() == 1 and answers[0].written,
		"the app's own window saves an edit in one save: %s, %d saves" % [fate.error_label.text, answers.size()])
	rules.remove_rule_of(rules.rule_now(level_key))
	menu.choose(LogMenu.EDIT_FATE)
	await settle(1)
	var dialog: LineFateDialog = app.session_controller.fate_dialog
	check(dialog.visible and dialog.sample == "Kili tells the group 'heal'", "which opens the dialog on that line: %s" % dialog.sample)
	check(not link.packages.any(func(one: Array) -> bool: return str(one[0]).begins_with("MMapper.Log.") and one[0] != "MMapper.Log.Line"),
		"and sends MMapper nothing about Log rules")
	dialog.close()

	app.session_controller.sink.send("tell group on my way")
	await settle(1)
	var after_send_log: String = "\n".join(console.lines_of("log"))
	check(after_send_log.contains("You tell the group 'on my way'"),
		"own group tell shows up in the Log even when MUME only replies Ok.: %s" % after_send_log)
	var echoed: Dictionary = line(4, "You tell the group 'on my way'", 10, "screen", ["comm", "comm.gtell"])
	echoed["text"] = "\u001b[32mYou tell the group 'on my way'\u001b[0m\r\n"
	link.feed([["MMapper.Log.Line", echoed]])
	link.feed([[Protocol.MMAPPER_XML_ELEMENT, {"tag": "tell", "category": "communication",
		"text": "\u001b[32mYou tell the group 'on my way'\u001b[0m", "children": []}]])
	link.feed([[Protocol.MMAPPER_XML_ELEMENT, {"tag": "tell", "category": "communication",
		"text": "Thorin tells the group 'works'", "children": [{"tag": "player", "text": "Thorin"}]}]])
	link.feed([ProtocolFrames.comm_group("\u001b[32;1mThorin\u001b[0;32m", "works")])
	link.feed([["MMapper.Log.Line", line(5, "Thorin tells the group 'works'", 10, "screen", ["comm", "comm.gtell"])]])
	link.feed([["MMapper.Log.Line", line(6, "The ground shakes.", 10, "screen", ["room"])]])
	await settle(1)
	var floated: PackedStringArray = app.hud.messages.lines()
	check(floated.count("Thorin tells the group 'works'") == 1, "a group tell that comes as markup, package and Log line floats once: %s" % [floated])
	check(floated.count("The ground shakes.") == 1, "another line routed to the screen floats over the world: %s" % [floated])
	check(not "\n".join(floated).contains("You tell the group"), "the player's own group tell does not float: %s" % [floated])
	var log_matches: int = 0
	for log_line: String in console.lines_of("log"):
		if log_line.contains("You tell the group 'on my way'"):
			log_matches += 1
	check(log_matches == 1, "server echo of own group tell does not duplicate in the Log: %d" % log_matches)
	var green: String = console.sorted_line("\u001b[32mYou tell the group 'on my way'\u001b[0m")
	check(green.contains("[color=") and "\n".join(console.lines_of("log")).contains(green),
		"own group tell takes in the Log the colour MUME's echo came with (FIX.2061): %s" % "\n".join(console.lines_of("log")))
	var own: Array[Dictionary] = app.readers.comms_feed.messages_for("group").filter(
		func(entry: Dictionary) -> bool: return bool(entry.get("self", false)))
	check(own.size() == 1 and own[0]["bbcode"] == AnsiText.coloured("\u001b[32mYou tell the group 'on my way'\u001b[0m"),
		"and Communications keeps that colour, in one copy: %s" % [own])
	var group_msgs: Array[Dictionary] = app.readers.comms_feed.messages_for("group")
	var tell_msgs: Array[Dictionary] = app.readers.comms_feed.messages_for("tell")
	check(group_msgs.size() == 2 and tell_msgs.is_empty(),
		"both outgoing and incoming group tells land in Communications Group tab, not Tells: group=%d tell=%d" % [group_msgs.size(), tell_msgs.size()])
	app.commands.run("#comms")
	await settle(1)
	var drawer: CommsDrawer = app.hud.comms_drawer as CommsDrawer
	app.commands.run("#comms only group")
	await settle(1)
	check(app.readers.comms_feed.shown == PackedStringArray(["group"]) and app.readers.comms_feed.shown_settings() == {"comms_channels": ["group"]},
		"#comms only group, run as a binding runs it, leaves the Group chip alone on and is what the profile keeps")
	check(drawer.log_view.text.contains("You tell the group 'on my way'") and drawer.log_view.text.contains("Thorin")
		and drawer.log_view.text.contains("tells the group 'works'"),
		"CommsDrawer Group tab renders both own and incoming group tells: %s" % drawer.log_view.text)
	var shown_green: String = AnsiText.coloured("\u001b[32mYou tell the group 'on my way'\u001b[0m")
	check(drawer.log_view.text.contains(shown_green), "the Communications window shows it in colour: %s" % drawer.log_view.text)
	drawer.close()
	app.commands.run("#comms")
	await settle(1)
	check(drawer.log_view.text.contains(shown_green), "and still does closed and opened again")
	(drawer.chip_buttons["tell"] as Button).pressed.emit()
	await settle(1)
	check(app.readers.comms_feed.shown == PackedStringArray(["tell", "group"]) and drawer.log_view.text.contains("tells the group 'works'"),
		"a chip click runs #comms tell: Tells joins Group and the group lines stay")
	(drawer.chip_buttons["all"] as Button).pressed.emit()
	check(app.readers.comms_feed.all_shown(), "the All chip shows every channel again")
	drawer.close()
	moved_lines()
	await settle(1)

	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	check(not console.log_wanted and console.channel == "main", "the Log gone, the full stream is back")
	told_events()

	if failed:
		end_test(1)
		return
	print("PASS: the Log in play: ranked lines when MMapper gives them, the full stream otherwise and in the reader, screen lines float, a right click opens the rule")
	end_test(0)
