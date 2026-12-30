# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	root.size = Vector2i(1280, 720)
	commands_from_the_table()
	await reply_held_out_of_the_log()
	people_read_from_replies()
	await people_listed()
	await whois_as_a_card()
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

const WHO_REPLY: String = "Players\n-------\n      Iûlnaer the Slenderman\n      Bhurgór, The Black Knight\n      Huern\n [Va] Rolun Rolloff (Linkless)\n  <W> Duîntar the Philosopher Paladin\n      Kwarin the Broadbeam (Idle)\n\n6 allies and visible Ainur on.\n"
const WHERE_REPLY: String = "Player               Distance    Direction  Room\n───────────────────────────────────────────────────────────────\nBimbarin             Very near              Felak Uzbad Khuzdul\nKwarín               Very near   North      Felak Khazâd-Baruk\n"

func people_read_from_replies() -> void:
	var who: PlayerList = PlayerList.read(WHO_REPLY.split("\n"), PlayerList.WHO)
	check(who.names() == PackedStringArray(["Iûlnaer", "Bhurgór", "Huern", "Rolun", "Duîntar", "Kwarin"]), "who names each player once: %s" % [who.names()])
	check(who.people[1].about == "The Black Knight" and who.people[2].about == "" and who.people[0].about == "the Slenderman", "the title stands apart from the name")
	check(who.people[3].mark == "Va" and who.people[3].state == "Linkless" and who.people[4].mark == "W" and who.people[5].state == "Idle", "marks and states are read")
	check(who.note == "6 allies and visible Ainur on.", "the count is kept: %s" % who.note)
	var full: PlayerList = PlayerList.read(PackedStringArray(["<WCE> Urgúlok, Elf-bane", "      Tio - The Unexplained Elf", "118 players engaged in the war, with 17 recently active.", "2 allies on."]), PlayerList.WHO)
	check(full.names() == PackedStringArray(["Urgúlok", "Tio"]) and full.people[0].mark == "WCE" and full.people[1].about == "The Unexplained Elf", "a full mark column hides nobody: %s" % [full.names()])
	check(full.note.contains("118 players") and full.note.contains("2 allies"), "both counts are kept: %s" % full.note)
	var where: PlayerList = PlayerList.read((WHERE_REPLY + "Some very far noise can be heard from the west.").split("\n"), PlayerList.WHERE)
	check(where.names() == PackedStringArray(["Bimbarin", "Kwarín"]), "where names each player, and a line between is nobody: %s" % [where.names()])
	check(where.people[0].about == "Felak Uzbad Khuzdul" and where.people[0].state == "Very near", "a player in the same room has no direction")
	check(where.people[1].about == "Felak Khazâd-Baruk" and where.people[1].state == "Very near, north", "room, distance and direction are read by column")
	var refused: PlayerList = PlayerList.read(PackedStringArray(["You cannot see a thing!"]), PlayerList.WHERE)
	check(refused.people.is_empty() and refused.note == "You cannot see a thing!", "a reply without players is said as it came")

func people_listed() -> void:
	var intel := SkillIntelState.new()
	var window := SkillIntelWindow.new()
	root.add_child(intel)
	root.add_child(window)
	window.set_own_name(func() -> String: return "Huern")
	window.bind(intel)
	intel.reply_started.connect(func(tab: String) -> void: window.open(tab))
	var asked: Array[String] = []
	var told: Array[String] = []
	window.whois_lookup_requested.connect(func(named: String) -> void: asked.append("whois " + named))
	window.tell_requested.connect(func(named: String) -> void: told.append(named))
	DialogStack.join(window, window.close)
	var fake_time: Array[float] = [100.0]
	intel.wait_clock = func() -> float: return fake_time[0]
	intel.note_command("who")
	intel.feed_terminal("", true)
	check(intel.awaiting_reply(), "an empty go-ahead before Who leaves the request open")
	intel.dismissed = true
	check(intel.awaiting_reply(), "closing the window after a bare prompt keeps waiting for Who")
	fake_time[0] += SkillIntelState.REPLY_WAIT + 0.1
	check(not intel.awaiting_reply(), "an unanswered dismissed request releases after REPLY_WAIT")
	intel.wait_clock = intel.default_clock.seconds
	intel.note_command("who")
	intel.feed_terminal(WHO_REPLY, false)
	intel.feed_terminal("o HP:Fine>", true)
	await settle(1)
	var rows: VBoxContainer = window.people_page.rows
	check(window.active_tab == "who" and rows.get_child_count() == 6, "who opens its tab with a row a player: %d" % rows.get_child_count())
	window.people_page.click_row(5)
	check(asked == ["whois Kwarin"], "clicking a row requests its whois card immediately: %s" % [asked])
	window.people_page.tell_button.pressed.emit()
	check(told == ["Kwarin"], "Tell in detail pane targets the selected player: %s" % [told])
	window.people_page.click_row(2)
	check(not window.people_page.tell_button.visible, "the player's own card hides Tell")
	intel.note_command("whois Huern")
	intel.feed_terminal("Huern is a Man.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	var first_row: Node = rows.get_child(0)
	intel.note_command("who")
	check(window.people_page.status_text() != PeoplePage.ASKING, "asked again, the list stands while the answer comes")
	intel.feed_terminal(WHO_REPLY, false)
	intel.feed_terminal("o HP:Fine>", true)
	check(rows.get_child(0) == first_row, "an answer that says the same leaves the rows standing")
	intel.note_command("where")
	intel.feed_terminal(WHERE_REPLY, false)
	intel.feed_terminal("o HP:Fine>", true)
	check(window.active_tab == "where" and window.people_page.rows.get_child_count() == 2, "where has its own tab")
	intel.note_command("whois Kwarin")
	intel.feed_terminal("Kwarin the Broadbeam is a Dwarf.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(window.active_tab == "where" and window.people_page.detail_bio.get_parsed_text().contains("is a Dwarf"),
		"a whois is answered in the master-detail pane beside the list")
	var bio: RichTextLabel = window.people_page.detail_bio
	window.press_tab("who")
	check(bio.get_parsed_text() == PeoplePage.IDLE_DETAIL, "another tab leaves the whois behind")
	window.press_tab("where")
	check(bio.get_parsed_text() == PeoplePage.IDLE_DETAIL, "and it does not come back with the list")
	intel.note_command("whois Kwarin")
	intel.feed_terminal("Kwarin the Broadbeam is a Dwarf.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(bio.get_parsed_text().contains("is a Dwarf"), "asked again, it stands beside the list again")
	window.close()
	window.open("where")
	check(bio.get_parsed_text() == PeoplePage.IDLE_DETAIL, "a reopened window shows the list alone")
	window.press_tab("whois")
	check(bio.get_parsed_text().contains("is a Dwarf"), "the Whois tab keeps the answer")
	intel.note_command("quests")
	intel.feed_terminal("Quests of Arda:\n  [ ] Find the ring\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(window.active_tab == "quests" and window.journal_page.view.get_parsed_text().contains("Find the ring") and window.journal_page.view.get_parsed_text().contains("\n"),
		"quests has its own tab and stands as MUME wrote it")
	intel.note_command("achievements")
	intel.feed_terminal("Achievements:\n", false)
	intel.feed_terminal("\n  Walker\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(window.active_tab == "achievements" and window.journal_page.view.get_parsed_text() == "Achievements:\n\n  Walker", "achievements has its own tab")
	var grouped: PackedStringArray = []
	for group: String in SkillIntelWindow.TAB_GROUPS:
		grouped.append_array(group.split(" "))
	grouped.sort()
	var every: PackedStringArray = PackedStringArray(SkillIntelWindow.TABS)
	every.sort()
	check(grouped == every, "every tab belongs to one group")
	for tab: String in SkillIntelWindow.TABS:
		window.show_tab(tab)
		var standing: PackedStringArray = []
		for idx: int in range(window.shell.tab_bar.tab_count):
			standing.append(window.shell.tab_bar.get_tab_title(idx))
		var own: PackedStringArray = []
		for key: String in SkillIntelWindow.group_of(tab):
			own.append(SkillIntelWindow.TAB_LABELS[key])
		check(standing == own, "%s shows the tabs of its own group only: %s" % [tab, standing])
	check(DialogStack.close_top(root.get_tree()) and not window.is_open(), "Close dialog closes the window")
	intel.forget()
	check(rows.get_child_count() == 0 and not window.people_page.status_text().contains("6"), "a new session starts with no players and no count")
	for node: Node in [intel, window]:
		node.queue_free()
	await settle(1)

func _detail_text(page: PeoplePage) -> String:
	var parts: PackedStringArray = []
	for node: Node in page.detail_box.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl != null and lbl.is_visible_in_tree() and not lbl.text.is_empty():
			parts.append(lbl.text)
	if page.detail_bio.is_visible_in_tree() and not page.detail_bio.get_parsed_text().is_empty():
		parts.append(page.detail_bio.get_parsed_text())
	return "\n".join(parts)

const WHOIS_LONG: Dictionary[String, Variant] = {"asked": "tolmir", "name": "Tolmir", "fullname": "Tolmir IX", "title": "IX", "sex": "male", "about": "Beorning",
	"level": 43, "seen": "He last logged in 14 months ago.", "age": {"years": 812, "months": 1, "days": 40}, "height": "nineteen feet one",
	"weight": "twenty-two stone", "fellowship": "Tolmir walks the road alone; no fellowship eases their burden.",
	"resets": [{"what": "full reroll", "when": "now"}], "text": ["  He knits [socks]", "", "for crows."], "complete": true}

func whois_as_a_card() -> void:
	var intel := SkillIntelState.new()
	var window := SkillIntelWindow.new()
	var link := MumeLink.new()
	root.add_child(intel)
	root.add_child(window)
	intel.listen(link)
	window.bind(intel)
	intel.reply_started.connect(func(tab: String) -> void: window.open(tab))
	window.open("who")
	var page: PeoplePage = window.people_page
	intel.note_command("whois tolmir")
	link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify(WHOIS_LONG))
	intel.feed_terminal("Tolmir is a male Beorning.\nHe is nineteen feet one and weighs twenty-two stone.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	await settle(1)
	var drawn: String = _detail_text(page)
	for words: String in ["Tolmir IX", "Level 43, male Beorning", "812 years, 1 month, 40 days", "nineteen feet one", "twenty-two stone",
			"no fellowship eases", "Full Reroll", "He last logged in", "  He knits [socks]\n\nfor crows."]:
		check(drawn.contains(words), "the card says `%s`: %s" % [words, drawn])
	check(not drawn.contains("weighs"), "the plain lines give way to the card: %s" % drawn)
	intel.note_command("whois nobody")
	intel.feed_terminal("There is no [player] by that name.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(page.detail_bio.get_parsed_text() == "There is no [player] by that name.",
		"a reply without fields is shown as it came, not under the last card: %s" % page.detail_bio.get_parsed_text())
	intel.note_command("whois selwe")
	intel.feed_terminal("Selwe is an Ent.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(page.detail_bio.get_parsed_text() == "Selwe is an Ent.", "the plain lines stand until the fields come")
	link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify({"asked": "selwe", "name": "Selwe", "fullname": "Selwe", "about": "Ent", "retired": true, "text": [], "complete": false}))
	var selwe_drawn: String = _detail_text(page)
	check(selwe_drawn.contains("Ent, retired") and selwe_drawn.contains("cut short"), "fields after the lines make the card: %s" % selwe_drawn)
	link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify({"about": "Ent"}))
	check(intel.whois_card.name == "Selwe", "a reply without a name changes nothing")
	intel.note_command("whois selwe")
	intel.feed_terminal("Selwe has turned to stone.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(page.detail_bio.get_parsed_text() == "Selwe has turned to stone.", "asked again and answered without fields, the old card goes: %s" % page.detail_bio.get_parsed_text())
	for card_first: bool in [true, false]:
		intel.note_command("whois Tolmir")
		intel.note_command("whois nobody")
		if card_first:
			link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify(WHOIS_LONG))
		intel.feed_terminal("Tolmir is a male Beorning.\n", false)
		intel.feed_terminal("o HP:Fine>", true)
		if not card_first:
			link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify(WHOIS_LONG))
		check(_detail_text(page).contains("Tolmir IX") and intel.asking_whois(), "the first of two whois is answered and the second still waits")
		intel.feed_terminal("There is no [player] by that name.\n", false)
		intel.feed_terminal("o HP:Fine>", true)
		check(page.detail_bio.get_parsed_text() == "There is no [player] by that name." and not intel.awaiting_reply(),
			"the second answer stands alone, not under the first one's card: %s" % page.detail_bio.get_parsed_text())
		link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify(WHOIS_LONG))
		check(intel.whois_card == null, "a card of the earlier question does not come back over the later answer")
	intel.forget()
	check(page.detail_bio.get_parsed_text() == PeoplePage.IDLE_DETAIL, "a new session starts without the card")
	for node: Node in [intel, window]:
		node.queue_free()
	await settle(1)

func window_place() -> void:
	var corner := Rect2(Vector2(880.0, 420.0), Vector2(320.0, 220.0))
	var placed: Rect2 = SkillIntelWindow.default_rect(corner, 380.0, 40.0, 8.0)
	check(placed.is_equal_approx(corner), "without Communications it uses the lower-right corner: %s" % placed)
	var beside: Rect2 = SkillIntelWindow.default_rect(corner, 380.0, 40.0, 8.0, corner)
	check(not beside.intersects(corner) and is_equal_approx(beside.end.x, corner.position.x - 8.0)
		and is_equal_approx(beside.end.y, corner.end.y), "with Communications open it sits to its left: %s" % beside)
	var moved := Rect2(Vector2(400.0, 80.0), Vector2(320.0, 220.0))
	var unmoved: Rect2 = SkillIntelWindow.default_rect(corner, 380.0, 40.0, 8.0, moved)
	check(unmoved.is_equal_approx(corner), "when Communications moved away it stays in the corner: %s" % unmoved)
	var above: Rect2 = SkillIntelWindow.default_rect(corner, 620.0, 40.0, 8.0, corner)
	check(not above.intersects(corner) and is_equal_approx(above.end.y, corner.position.y - 8.0)
		and is_equal_approx(above.position.x, corner.position.x), "when narrow it sits above Communications: %s" % above)
	var cramped: Rect2 = SkillIntelWindow.default_rect(corner, 620.0, 300.0, 8.0, corner)
	check(cramped.position.x >= 620.0 and cramped.position.x >= 0.0,
		"when neither left nor above fits it stays right of the Log: %s" % cramped)
	var dragged_left := Rect2(Vector2(0.0, 420.0), Vector2(900.0, 220.0))
	var stayed_on: Rect2 = SkillIntelWindow.default_rect(corner, 12.0, 300.0, 8.0, dragged_left)
	check(stayed_on.position.x >= 12.0,
		"when Communications is dragged far left it stays on screen right of min_left: %s" % stayed_on)
