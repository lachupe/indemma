# tier: fast
extends "res://tests/test_support.gd"

const ROSTER_REPLY: String = "Players\n-------\n      Almar the Ranger\n      Bramúr the Beekeeper\n      Bram the Quiet\n      Kabram the Scout\n      Tolmir the Tall\n\n5 allies on.\n"

var failed: bool = false

func run() -> void:
	root.size = Vector2i(1600, 900)
	check_filtering_and_ranking()
	await check_interactive_lookup_and_ownership()
	await check_full_app_entry_points_and_layout()
	if not failed:
		print("PASS: People lookup opens focused, filters locally with zero traffic, enforces latest-selection ownership, and clears HUD regions")
	end_test(1 if failed else 0)

func check_filtering_and_ranking() -> void:
	var roster: PlayerList = PlayerList.read(ROSTER_REPLY.split("\n"), PlayerList.WHO)
	var by_accent: Array[PlayerList.Person] = PeoplePage.filter_people(roster.people, "bramur")
	check(by_accent.size() == 1 and by_accent[0].name == "Bramúr",
		"accent-insensitive filter matches Bramúr from bramur: %s" % [by_accent.size()])

	var ranked: Array[PlayerList.Person] = PeoplePage.filter_people(roster.people, "bram")
	var names: PackedStringArray = []
	for p: PlayerList.Person in ranked:
		names.append(p.name)
	check(names == PackedStringArray(["Bram", "Bramúr", "Kabram"]),
		"exact > prefix > substring ranking preserves order: %s" % [names])

func check_interactive_lookup_and_ownership() -> void:
	var intel := SkillIntelState.new()
	var window := SkillIntelWindow.new()
	var prior := LineEdit.new()
	root.add_child(prior)
	root.add_child(intel)
	root.add_child(window)
	window.bind(intel)
	await settle(1)

	prior.grab_focus()
	check(prior.has_focus(), "prior input starts focused")

	var asked: Array[String] = []
	window.whois_lookup_requested.connect(func(named: String) -> void: asked.append(named))

	# Explicit open focuses search input immediately.
	window.open("who", true)
	await settle(1)
	check(window.people_page.search_input.has_focus(), "explicit People open focuses search input immediately")

	intel.note_command("who")
	intel.feed_terminal(ROSTER_REPLY, false)
	intel.feed_terminal("o HP:Fine>", true)
	await settle(1)
	check(window.people_page.rows.get_child_count() == 5, "all 5 online players listed")

	# Typing filters locally with zero MUME commands per keystroke.
	window.people_page.search_input.text = "bra"
	window.people_page.search_input.text_changed.emit("bra")
	check(asked.is_empty() and window.people_page.filtered_names() == PackedStringArray(["Bramúr", "Bram", "Kabram"]),
		"typing filters locally with zero commands: asked=%s filtered=%s" % [asked, window.people_page.filtered_names()])

	# Pressing Enter without arrow-selecting submits the typed offline/exact string ("bra").
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	window.people_page.search_input.gui_input.emit(enter)
	check(asked == ["bra"], "Enter without arrow-picking submits typed name (supports offline lookup): %s" % [asked])

	# Arrow Down moves selection without leaving input; Enter requests highlighted row.
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	window.people_page.search_input.gui_input.emit(down)
	check(window.people_page.search_input.has_focus() and window.people_page.selected_name() == "Bramúr",
		"Down arrow selects first filtered row while keeping focus in search input")
	window.people_page.search_input.gui_input.emit(enter)
	check(asked == ["bra", "Bramúr"], "Enter after arrow selection requests highlighted row: %s" % [asked])

	# Single-clicking a row requests its Whois without clearing the filter.
	window.people_page.click_row(1)
	check(asked == ["bra", "Bramúr", "Bram"] and window.people_page.search_input.text == "bra",
		"single-clicking row requests Whois and preserves filter: %s" % [asked])

	# Late response for earlier selection (Bramúr) cannot overwrite current selection (Bram).
	var late_card := WhoisCard.read({"asked": "bramúr", "name": "Bramúr", "fullname": "Bramúr the Beekeeper", "about": "Beorning"})
	window.people_page.show_whois(PackedStringArray(["Bramúr is a Beorning."]), late_card, "bramúr")
	check(window.people_page.detail_title.text == "Bram",
		"late response for earlier selection cannot overwrite current selection: %s" % window.people_page.detail_title.text)

	var current_card := WhoisCard.read({"asked": "bram", "name": "Bram", "fullname": "Bram the Quiet", "about": "Hobbit"})
	window.people_page.show_whois(PackedStringArray(["Bram is a Hobbit."]), current_card, "bram")
	check(window.people_page.detail_title.text == "Bram the Quiet",
		"matching response updates detail pane: %s" % window.people_page.detail_title.text)

	# After matching reply completes, a subsequent typed MUME `whois <other>` is displayed (not dropped).
	intel.note_command("whois Tolmir")
	intel.feed_terminal("Tolmir is a Beorning.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(window.people_page.detail_bio.get_parsed_text().contains("Tolmir is a Beorning."),
		"typed whois after an earlier UI lookup is displayed and not dropped: %s" % window.people_page.detail_bio.get_parsed_text())

	# Escape closes lookup and restores prior usable input focus.
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	window.people_page.search_input.gui_input.emit(esc)
	await settle(1)
	check(not window.is_open() and prior.has_focus(), "Escape closes lookup and restores prior focus")

	# Passive reply open NEVER steals focus.
	prior.grab_focus()
	window.open("who", false)
	await settle(1)
	check(prior.has_focus() and not window.people_page.search_input.has_focus(),
		"passive open never steals focus from prior input")

	# Zero body Refresh buttons anywhere.
	for btn: Node in window.find_children("*", "Button", true, false):
		var b := btn as Button
		if b != null and b != window.refresh_button:
			check(b.text.to_lower() != "refresh", "no body-level Refresh button exists: %s" % b.name)

	for node: Node in [prior, intel, window]:
		node.queue_free()
	await settle(2)

func check_full_app_entry_points_and_layout() -> void:
	var app := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	link.set_state("connected")
	app.hud.gate.set_in_game(true)
	link.feed([ProtocolFrames.session_state(), ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.contexts.session.gate.chars_known = true
	app.contexts.session.gate.quiet_from = -100.0
	app.remote_echo = true

	var dialogs: TextDialogs = null
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature as TextDialogs
	check(dialogs != null, "TextDialogs feature present")

	# #whois opens People on Whois tab with focused input.
	link.sent.clear()
	app.commands.run("#whois")
	await settle(2)
	check(dialogs.is_intel_on("whois") and dialogs.skill_intel.people_page.search_input.has_focus(),
		"#whois opens People on Whois with focused lookup input")
	link.terminal_output.emit(ROSTER_REPLY + "o HP:Fine>", "mud", true)
	await settle(1)

	# #whois Bramur prefills and requests whois immediately.
	link.sent.clear()
	app.commands.run("#whois Bramur")
	await settle(2)
	check(dialogs.is_intel_on("whois") and dialogs.skill_intel.people_page.search_input.text == "Bramur"
		and link.sent.has("whois Bramur"),
		"#whois Bramur prefills search and requests card immediately: %s" % [link.sent])
	link.terminal_output.emit("Bramúr is a Beorning.\no HP:Fine>", "mud", true)
	await settle(1)

	# A -> B -> A within 60s reuses cached Whois without sticking on "Looking up...".
	link.sent.clear()
	app.commands.run("#whois Tolmir")
	await settle(1)
	link.terminal_output.emit("Tolmir is a Tall Man.\no HP:Fine>", "mud", true)
	await settle(1)
	link.sent.clear()
	app.commands.run("#whois Bramur")
	await settle(1)
	check(link.sent.is_empty() and dialogs.skill_intel.people_page.detail_bio.get_parsed_text().contains("Bramúr is a Beorning.")
		and not dialogs.skill_intel.people_page.detail_status.visible,
		"re-selecting Bramur within freshness window shows cached card immediately without sticking on Looking up: sent=%s bio=%s" % [
			link.sent, dialogs.skill_intel.people_page.detail_bio.get_parsed_text()])

	# Header ↻ manual refresh on Whois bypasses freshness and dispatches whois <current>.
	link.sent.clear()
	app.readers.dialog_queries.clock = func() -> float: return app.readers.clock.seconds() + DialogQueries.MANUAL_COOLDOWN_S + 1.0
	dialogs.skill_intel.shell.reset_refresh_debounce()
	dialogs.skill_intel.refresh_button.pressed.emit()
	app.readers.dialog_queries.clock = app.readers.clock.seconds
	await settle(1)
	check(link.sent == ["whois Bramur"],
		"header Refresh on Whois bypasses freshness with manual=true: %s" % [link.sent])
	link.terminal_output.emit("Bramúr is a Beorning.\no HP:Fine>", "mud", true)
	await settle(1)

	# Right-anchored Workspace sizing grows generously into Hud.window_area() without overlapping protected regions.
	app.hud.layout(Vector2(1600, 900))
	await settle(2)
	var intel_rect: Rect2 = dialogs.skill_intel.get_global_rect()
	var area: Rect2 = app.hud.window_area()
	var log_rect: Rect2 = app.console.get_global_rect()
	var col_rect: Rect2 = app.hud.toolbox.get_global_rect()
	var bars_rect: Rect2 = app.hud.bars.get_global_rect()
	check(intel_rect.size.x >= 720.0 and intel_rect.size.y >= 440.0,
		"People opens at generous Workspace size (side-by-side): %s" % intel_rect.size)
	check(dialogs.skill_intel.shell.is_split_side_by_side(), "People splits side-by-side at Workspace width")
	check(area.grow(1.5).encloses(intel_rect)
		and not intel_rect.intersects(log_rect)
		and not intel_rect.intersects(col_rect)
		and intel_rect.end.y <= bars_rect.position.y + 1.0,
		"People stays inside window_area and clear of Log, SideColumn and bars: %s in %s" % [intel_rect, area])

	# With CommsDrawer open, People stays clear of CommsDrawer and protected HUD regions.
	dialogs.open_comms()
	await settle(2)
	app.hud.layout(Vector2(1600, 900))
	await settle(2)
	var comms_rect: Rect2 = dialogs.comms_drawer.get_global_rect()
	var beside_rect: Rect2 = dialogs.skill_intel.get_global_rect()
	check(not beside_rect.intersects(comms_rect) and area.grow(1.5).encloses(beside_rect),
		"People beside CommsDrawer stays non-overlapping and inside window_area: %s vs %s" % [beside_rect, comms_rect])
	dialogs.close_comms()

	# Field header refresh rebuilds local state without sending any MUME commands.
	dialogs.open_intel("locate")
	await settle(1)
	link.sent.clear()
	dialogs.skill_intel.shell.reset_refresh_debounce()
	dialogs.skill_intel.refresh_button.pressed.emit()
	check(link.sent.is_empty(), "Field header refresh never auto-casts, scouts, or sends commands: %s" % [link.sent])

	app.queue_free()
	await settle(3)
