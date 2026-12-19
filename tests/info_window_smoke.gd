# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	root.size = Vector2i(1280, 720)
	commands_from_the_table()
	await reply_held_out_of_the_log()
	window_place()
	if not failed:
		print("PASS: an information command's reply goes to its window and not the Log, by the table in data")
	end_test(1 if failed else 0)

func commands_from_the_table() -> void:
	var table := InfoCommands.new()
	check(table.load_file(InfoCommands.PATH), "the shipped table loads")
	for typed: String in ["track", "tr", "trac", "track orc"]:
		var hit: InfoCommands.Hit = table.match_line(typed)
		check(hit != null and hit.mode == "track" and hit.tab == "track", "`%s` is track" % typed)
	check(table.match_line("t") == null, "a word shorter than the table allows is no command of it")
	check(table.match_line("trade") == null, "nor a word the command does not begin")
	var life: InfoCommands.Hit = table.match_line("cast 'locate life' huor")
	check(life != null and life.mode == "locate_life" and life.rest == "huor", "a cast of locate life, the longest spell first")
	var thing: InfoCommands.Hit = table.match_line("c 'locate' sword")
	check(thing != null and thing.mode == "locate_obj" and thing.tab == "locate", "a cast of locate")
	check(table.match_line("cast 'magic blast' orc") == null, "a spell not in the table is no information command")
	check(table.match_line("say track me") == null, "only the first word is a command")

func reply_held_out_of_the_log() -> void:
	var intel := SkillIntelState.new()
	var log := ImportantLog.new()
	var console := ConsolePanel.new()
	for node: Node in [intel, log, console]:
		root.add_child(node)
	await settle(2)
	var window_shown: Array[bool] = [true]
	var opened: Array[String] = []
	intel.shown = func() -> bool: return window_shown[0]
	intel.reply_started.connect(func(tab: String) -> void: opened.append(tab))
	log.held_for_info = intel.holds
	console.set_source(log, &"line_added", "log")
	var reply: Dictionary = {"plain": "You see some tracks of a pack horse leading west", "priority": 2, "tags": ["text"], "seq": 1}
	var tell: Dictionary = {"plain": "Kili tells you 'here'", "priority": 10, "tags": ["comm", "comm.tell"], "seq": 2}
	log.add_line(reply, true)
	check(console.lines_of("log").size() == 1, "with no command asked, a track line stays in the Log")
	intel.note_command("track")
	check(opened == ["track"], "a command of the table opens its window on its tab: %s" % [opened])
	log.add_line(reply.merged({"seq": 3}, true), true)
	log.add_line(tell, true)
	var shown: PackedStringArray = console.lines_of("log")
	check(shown.size() == 2 and log.held == 1, "the reply is held for the window and the tell still reaches the Log: %s" % [shown])
	check(str(log.entries().back().get("route", "log")) == "log" and str(log.entries()[-2].get("route", "")) == ImportantLog.INFO_ROUTE,
		"the held line is routed `info`, kept among the Log's entries")
	intel.feed_terminal("o HP:Fine>", true)
	log.add_line(reply.merged({"seq": 4}, true), true)
	check(console.lines_of("log").size() == 3, "after the prompt the reply is over and a line reaches the Log again")
	window_shown[0] = false
	intel.note_command("track")
	log.add_line(reply.merged({"seq": 5, "plain": "You see some tracks of an orc leading east"}, true), true)
	check(console.lines_of("log").size() == 4, "with the window closed the reply stays in the Log")
	intel.note_command("track orc")
	check(opened.size() == 2, "hunting one quarry keeps to the track pill and opens no window")
	for node: Node in [intel, log, console]:
		node.queue_free()
	await settle(1)

func window_place() -> void:
	var log_rect := Rect2(Vector2(10.0, 400.0), Vector2(400.0, 300.0))
	var placed: Rect2 = SkillIntelWindow.default_rect(log_rect, log_rect.end.x, 1000.0, 700.0, 8.0)
	check(placed.position.x >= log_rect.end.x and not placed.intersects(log_rect), "beside the Log, never over it: %s" % placed)
	check(is_equal_approx(placed.size.x, 300.0) and is_equal_approx(placed.size.y, 225.0), "3/4 of the Log's size: %s" % placed)
	check(is_equal_approx(placed.end.y, 700.0), "its foot on the Log's line")
	var narrow: Rect2 = SkillIntelWindow.default_rect(log_rect, log_rect.end.x, 600.0, 650.0, 8.0)
	check(narrow.end.x <= 600.0 - 8.0 + 0.5 and narrow.end.y <= 650.0 + 0.5, "kept clear of the stat corner and the bars: %s" % narrow)
