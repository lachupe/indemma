# tier: fast
extends "res://tests/test_support.gd"

# The prioritised Log hooked up in play (HUD v1 round 3, point 16; TODO 9.7b, the spec's section 37), synthetic: the
# world scene with no map and a link that says it is attached and driving, fed MMapper's packages by hand.
#   - With no `log` in MMapper.Session.State the compact view keeps the full stream (Main), so nothing is lost;
#   - with `log: 1` it shows the ranked lines (MMapper.Log.Line through ImportantLog.line_added, ConsolePanel.set_source()
#     on the "log" tab), in MUME's colours, and the full transcript stays in Main: Ctrl+T's reader shows Main, closing
#     it brings the Log back; the command line's history stays Main's;
#   - a line routed `screen` (a group tell, "That really HURT!") floats over the world as well; a tell does not twice;
#   - a right click on a Log line opens the Log's menu, whose "Rank this line in MMapper…" opens LogRuleEditor for that
#     line's entry, which asks MMapper to explain it;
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
	var editor: LogRuleEditor = app.session_controller.log_rules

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
	check(app.hud.messages.lines().has("Kili tells the group 'heal'"), "a line routed to the screen floats over the world: %s" % [app.hud.messages.lines()])
	check(not app.hud.messages.lines().has("Gandalf narrates 'Anyone near Fornost?'"), "a line routed to the Log only does not")
	link.feed([["MMapper.Log.Line", line(3, "Sam tells you 'hi'", 10, "screen", ["comm", "comm.tell"])]])
	await settle(1)
	check(not app.hud.messages.lines().has("Sam tells you 'hi'"), "a tell is not floated by the Log (FloatingMessages.speech() floats tells)")

	# -- Ctrl+T's reader: the full transcript --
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
	# The right click opens the Log's menu (FEAT.34); its "Rank this line in MMapper…" opens the rule editor.
	var menu: LogMenu = app.session_controller.log_menu
	check(menu.visible and menu.entry.get("seq") == 1 and menu.get_item_index(LogMenu.RANK_LINE) >= 0
		and menu.get_item_index(LogMenu.EDIT_FATE) >= 0, "a right click opens the Log's menu on that line")
	menu.hide()
	menu.choose(LogMenu.RANK_LINE)
	await settle(1)
	check(editor.visible and editor.sample == "Kili tells the group 'heal'" and editor.priority == 10 and editor.screen_box.button_pressed,
		"a right click opens the rule editor on that line, its priority and route: %s" % editor.sample)
	check(link.packages.any(func(one: Array) -> bool: return one[0] == "MMapper.Log.Explain"), "and asks MMapper to explain it: %s" % [link.packages])
	editor.close()

	# -- The Log gone --
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(2)
	check(not console.log_wanted and console.channel == "main", "the Log gone, the full stream is back")

	if failed:
		end_test(1)
		return
	print("PASS: the Log in play: ranked lines when MMapper gives them, the full stream otherwise and in the reader, screen lines float, a right click opens the rule")
	end_test(0)
