# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var _log_sequence: int = 0

func run() -> void:
	await check_dialogs_and_layouts()
	await check_text_dialogs_auto_open()
	await check_window_link()
	end_test(1 if failed else 0)

func check_dialogs_and_layouts() -> void:
	for screen: Vector2i in [Vector2i(1600, 900), Vector2i(1280, 800)]:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		var console := ConsolePanel.new()
		var group := GroupFrames.new()
		hud.attach(console, [group] as Array[Control])

		var text_reader := TextReaderState.new()
		var comms_feed := CommsFeed.new(ReactionRules.shipped())
		var intel_state := SkillIntelState.new()
		for n: Node in [text_reader, comms_feed, intel_state]:
			hud.add_child(n)

		var sent: Array[String] = []
		var global_reader := GlobalReaderWindow.new()
		var room_reader := RoomReaderWindow.new()
		var comms_drawer := CommsDrawer.new()
		var skill_intel := SkillIntelWindow.new()
		var track_pill := TrackPill.new()
		var unread_banner := UnreadBanner.new()

		global_reader.bind(text_reader)
		room_reader.bind(text_reader)
		comms_drawer.bind(comms_feed)
		skill_intel.bind(intel_state)

		for w: Control in [global_reader, room_reader, comms_drawer]:
			hud.add_popup(w)
		hud.comms_drawer = comms_drawer
		hud.skill_intel = skill_intel
		hud.track_pill = track_pill
		hud.unread_banner = unread_banner
		for overlay: Control in [track_pill, unread_banner]:
			hud.mount(overlay, Hud.Mount.OVERLAY)
		hud.mount(skill_intel, Hud.Mount.BACKGROUND)
		intel_state.shown = func() -> bool: return skill_intel.visible

		global_reader.command_requested.connect(func(cmd: String) -> void:
			sent.append(cmd)
			text_reader.note_command(cmd))
		room_reader.command_requested.connect(func(cmd: String) -> void:
			sent.append(cmd)
			text_reader.note_command(cmd))
		comms_drawer.send_command = func(cmd: String) -> bool:
			sent.append(cmd)
			return true
		skill_intel.command_requested.connect(func(cmd: String) -> void: sent.append(cmd))
		skill_intel.open_disc_requested.connect(func(title: String, disc: String) -> void:
			text_reader.add_map_disc(title, disc)
			global_reader.open_section("viewed"))
		unread_banner.open_requested.connect(func(sec: String) -> void:
			global_reader.open_section(sec))
		text_reader.login_unread_noticed.connect(func(summary: String, _counts: Dictionary, primary: String) -> void:
			unread_banner.show_unread(summary, primary)
			hud.queue_layout())
		text_reader.global_unread_changed.connect(func(_counts: Dictionary) -> void:
			hud.toolbox.set_badge("News", text_reader.total_global_unread()))
		comms_feed.unread_changed.connect(func(total: int, _by: Dictionary) -> void:
			hud.toolbox.set_badge("Comms", total))
		intel_state.reply_started.connect(func(tab: String) -> void:
			skill_intel.open(tab)
			hud.queue_layout())
		intel_state.hunting_changed.connect(func(active: bool, info: Dictionary) -> void:
			track_pill.show_hunting(active, info)
			hud.queue_layout())

		await settle(2)

		check(hud.toolbox.get_node_or_null("News") != null and hud.toolbox.get_node_or_null("Comms") != null,
			"the toolbox holds News and Comms glyphs at %s" % screen)

		text_reader.feed_terminal("Unread messages:\n  News of Arda (2)\n  Justice (1)\n", true)
		await settle(2)
		check(unread_banner.visible and not global_reader.visible and unread_banner.message_label.size.x > 100.0,
			"login unread banner appears with readable label without auto-opening GlobalReader at %s" % screen)
		unread_banner.open_button.pressed.emit()
		await settle(2)
		check(not unread_banner.visible and global_reader.visible and global_reader.active_section == "news"
			and global_reader.pane.doc_title.size.y >= 14.0,
			"clicking Open button on unread banner opens GlobalReader on News with visible article title")
		check(not sent.is_empty() and sent[-1] == "news",
			"opening GlobalReader on News with unread posts automatically requests unread news: %s" % [sent])
		var reader_rect: Rect2 = global_reader.get_global_rect()
		var expected_margin: float = GlobalReaderWindow.VERTICAL_MARGIN
		var free_area: Rect2 = hud.window_area()
		var expected_top: float = maxf(free_area.position.y, expected_margin)
		var expected_bottom: float = minf(free_area.end.y, hud.screen.y - expected_margin)
		check(absf(reader_rect.position.y - expected_top) <= 1.0
			and absf(reader_rect.end.y - expected_bottom) <= 1.0
			and free_area.grow(1.0).encloses(reader_rect),
			"GlobalReader spans full vertical height of the free region at %s (hud %s, free %s): %s" % [screen, hud.screen, free_area, reader_rect])
		check(not reader_rect.intersects(hud.frame.get_global_rect())
			and not reader_rect.intersects(hud.console.get_global_rect())
			and not reader_rect.intersects(hud.menu_back.get_global_rect()),
			"GlobalReader avoids avatar, console and top bar at %s" % screen)
		root.size = Vector2i(1280, 960)
		await settle(2)
		var resized_rect: Rect2 = global_reader.get_global_rect()
		var resized_free: Rect2 = hud.window_area()
		var resized_top: float = maxf(resized_free.position.y, expected_margin)
		var resized_bottom: float = minf(resized_free.end.y, hud.screen.y - expected_margin)
		check(absf(hud.screen.y - 960.0) <= 1.0
			and absf(resized_rect.position.y - resized_top) <= 1.0
			and absf(resized_rect.end.y - resized_bottom) <= 1.0
			and resized_free.grow(1.0).encloses(resized_rect),
			"GlobalReader tracks viewport resize inside the free region (hud %s, free %s): %s" % [hud.screen, resized_free, resized_rect])
		root.size = screen
		await settle(2)
		text_reader.feed_terminal("News of Arda\n21002* : Unread post (Estel)\no HP:Fine>", true)
		await settle(1)
		global_reader.select_section("faq")
		check(sent[-1] == "faq tail 20",
			"switching to empty board with 0 unread automatically requests recent posts: %s" % sent[-1])
		text_reader.feed_terminal("FAQ\n10+ : How to play (Varda)\no HP:Fine>", true)
		await settle(1)
		var count_before_return: int = sent.size()
		global_reader.select_section("news")
		check(sent.size() == count_before_return,
			"returning to a board that already has posts does not send a duplicate request")

		global_reader.mode_recent_button.pressed.emit()
		check(sent[-1] == "news tail 20", "Recent button requests news tail 20: %s" % sent[-1])
		global_reader.mode_all_button.pressed.emit()
		check(sent[-1] == "news whole", "All button requests news whole: %s" % sent[-1])
		text_reader.feed_terminal("News of Arda\n21000- : Early post (Varda)\n21001+ : Second post (Manwe)\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
		await settle(1)
		check(global_reader.pane.pager_bar.visible and global_reader.pane.pager_label.text.contains("Loading News list"),
			"paged board listing activates pager bar with list progress: %s" % global_reader.pane.pager_label.text)
		global_reader.pane.load_all_button.button_pressed = true
		check(sent[-1] == "", "Load all starts stepping pages immediately")
		text_reader.feed_terminal("21002* : Third post (Estel)\n*** Return: continue, b: back, r: redisplay, q: quit (80%) ***\n", true)
		await settle(2)
		check(sent[-1] == "", "Load all auto-advances subsequent list page cleanly via deferred step")
		text_reader.feed_terminal("21003+ : Fourth post (Gandalf)\no HP:Fine>", true)
		await settle(2)
		check(not global_reader.pane.pager_bar.visible and not global_reader.pane.auto_loading
			and text_reader.posts_for("global", "news").size() == 4,
			"completing paged list loads all 4 posts and stops auto-load")

		global_reader.next_unread_button.pressed.emit()
		check(sent[-1] == "news 21002", "Next unread asks for the oldest unread post by its number: %s" % sent[-1])
		text_reader.feed_terminal("Third post body.\no HP:Fine>", true)
		await settle(1)

		global_reader.board_query.text = "#21001"
		global_reader.board_go.pressed.emit()
		check(sent[-1] == "news 21001", "number query emits direct MUME news <N> command: %s" % sent[-1])
		text_reader.feed_terminal("\u001b[32mBody of #21001\u001b[0m\nFirst map test line.\no HP:Fine>", true)
		await settle(1)
		check(global_reader.index_box.get_child_count() == 4,
			"opening listed post #21001 does not duplicate it in left index: %d" % global_reader.index_box.get_child_count())
		check((global_reader.index_box.get_child(0) as Button).text.contains("21003"),
			"Newest sort places highest post #21003 at top: %s" % (global_reader.index_box.get_child(0) as Button).text)
		check(global_reader.pane.prev_post_button.visible and not global_reader.pane.prev_post_button.disabled
			and not global_reader.pane.next_post_button.disabled,
			"selecting #21001 enables prev/next post navigation")
		global_reader.pane.next_post_button.pressed.emit()
		check(sent[-1] == "news 21000", "next post arrow under Newest sort steps down to #21000: %s" % sent[-1])
		global_reader.sort_button.button_pressed = false
		await settle(1)
		check((global_reader.index_box.get_child(0) as Button).text.contains("21000"),
			"toggling sort off switches list to Oldest first")
		global_reader.board_query.text = "#21001"
		global_reader.board_go.pressed.emit()
		global_reader.pane.next_post_button.pressed.emit()
		check(sent[-1] == "news 21002", "next post arrow under Oldest sort opens #21002 with MUME syntax: %s" % sent[-1])
		global_reader.sort_button.button_pressed = true

		check(global_reader.pane.body_label.text.contains("[color="),
			"ReaderPane renders ANSI escape sequences as rich BBCode color")
		var before_sz: int = global_reader.pane.body_label.get_theme_font_size("normal_font_size")
		global_reader.pane.text_size_button.pressed.emit()
		var mid_sz: int = global_reader.pane.body_label.get_theme_font_size("normal_font_size")
		global_reader.pane.text_size_button.pressed.emit()
		global_reader.pane.text_size_button.pressed.emit()
		var wrapped_sz: int = global_reader.pane.body_label.get_theme_font_size("normal_font_size")
		check(mid_sz > before_sz and wrapped_sz == before_sz,
			"Aa button cycles reading font sizes cleanly (%d -> %d -> %d)" % [before_sz, mid_sz, wrapped_sz])
		global_reader.pane.find_button.button_pressed = true
		global_reader.pane.set_find_query("map")
		check(global_reader.pane.find_status.text == "1 / 1" and global_reader.pane.body_label.text.contains("[bgcolor="),
			"Find highlights matching word and updates hit counter: %s" % global_reader.pane.find_status.text)
		global_reader.pane.find_close.pressed.emit()
		check(not global_reader.pane.find_bar.visible and global_reader.pane.find_query.is_empty(),
			"closing Find bar clears query and hides bar")

		var article: String = "Needle at the start. " + "A very long paragraph. ".repeat(200) + "Needle at the end."
		global_reader.pane.show_document({"id": "wrapped", "body": article})
		global_reader.pane.toggle_find_bar(true)
		global_reader.pane.set_find_query("needle")
		await settle(4)
		global_reader.pane.step_find_match(1)
		var bar: VScrollBar = global_reader.pane.body_scroll.get_v_scroll_bar()
		check(bar.value > 0 and bar.value + bar.page >= bar.max_value - 1.0,
			"Find scrolls to the last wrapped line even when both hits share a paragraph")
		global_reader.pane.step_find_match(-1)
		check(bar.value == 0, "Previous match returns to the start of the paragraph")
		text_reader.feed_terminal("Post 21002 body.\no HP:Fine>", true)
		await settle(1)
		global_reader.open_section("help")
		check(global_reader.pane.current_doc.is_empty() and global_reader.selected_post == -1,
			"opening Help through a shortcut drops the News post and navigation")
		check(sent[-1] == "help",
			"switching to empty Help automatically loads default help entry: %s" % sent[-1])
		text_reader.feed_terminal("Welcome to MUME Help.\no HP:Fine>", true)
		await settle(1)
		global_reader.select_section("help")
		await settle(1)
		global_reader.help_subjects_button.pressed.emit()
		check(sent[-1] == "help subjects", "Help Subjects button emits help subjects")
		text_reader.feed_terminal("Topics:\n  TRACK   SCOUT\no HP:Fine>", true)
		await settle(1)
		check(not text_reader.help_subjects.is_empty(), "Help subjects populate Help tab")
		global_reader.help_viewer_button.button_pressed = true
		global_reader.help_input.text = "track"
		global_reader.help_go.pressed.emit()
		check(sent[-1] == "help -v track", "Help -v toggle requests external viewer help")

		global_reader.refresh_button.pressed.emit()
		check(sent[-1] == "help -v track", "Help refresh respects the viewer setting")
		global_reader.select_section("maps", {}, false)
		await settle(1)
		check(global_reader.maps_row.visible and global_reader.maps_row.get_child_count() == 3,
			"Maps section reveals Local, World, Darkness buttons")
		(global_reader.maps_row.get_child(0) as Button).pressed.emit()
		check(sent[-1] == "map", "Maps Local button emits map")
		global_reader.select_section("weather", {}, false)
		await settle(1)
		check(global_reader.weather_row.visible and global_reader.weather_row.get_child_count() == 3,
			"Weather section reveals Local, World, Fog buttons")
		global_reader.select_section("war", {}, false)
		await settle(1)
		var names: PackedStringArray = []
		for index: int in global_reader.war_tabs.tab_count:
			names.append(global_reader.war_tabs.get_tab_title(index))
		check(global_reader.war_tabs.visible and global_reader.war_tabs.current_tab == 0
			and names == PackedStringArray(["Warlords", "Joint list", "Conquerors", "Explorers", "War"]),
			"War section shows its tabs, Warlords first and selected: %s" % [names])
		for pair: Array in [[1, "view warshared"], [2, "view conquerors"], [3, "view explorers"], [4, "view war"], [0, "view warlords"]]:
			text_reader.end_wait()
			global_reader.war_tabs.tab_clicked.emit(int(pair[0]))
			check(sent[-1] == pair[1], "war tab %s asks %s: %s" % [pair[0], pair[1], sent[-1]])
		global_reader.select_section("viewed", {}, false)
		await settle(1)
		check(not global_reader.war_tabs.is_visible_in_tree(), "Viewed holds no second copy of the war tabs")

		global_reader.select_section("news")
		global_reader.board_query.text = "ranger"
		global_reader.board_go.pressed.emit()
		check(sent[-1] == "news search ranger", "text query emits news search command: %s" % sent[-1])
		global_reader.close()

		room_reader.open()
		await settle(2)
		check(room_reader.refresh_button.disabled and not room_reader.refresh_button.tooltip_text.is_empty(),
			"RoomReader Refresh disabled with explanation when room has no board")
		var ground := GroundItems.new()
		ground.fixed = FixedObjects.new()
		ground.take_contents([{"line": "A large bulletin board is mounted here.", "name": "a bulletin board"}])
		text_reader.update_room_fixtures(ground)
		ground.free()
		await settle(2)
		check(not room_reader.refresh_button.disabled and room_reader.shell.controls_row.visible,
			"RoomReader Refresh and historic board controls enable once board is present")
		room_reader.next_unread_button.pressed.emit()
		check(sent[-1] == "read next", "RoomReader Next unread emits read next")
		room_reader.refresh_button.pressed.emit()
		check(sent.size() >= 1 and sent[-1] == "look board", "RoomReader Refresh sends look board: %s" % [sent])
		room_reader.mode_recent_button.pressed.emit()
		check(sent[-1] == "tail 20", "RoomReader Recent sends tail 20")
		room_reader.mode_threads_button.pressed.emit()
		check(sent[-1] == "look threads", "RoomReader Threads sends look threads")
		text_reader.feed_terminal("Board\n24+ : Thread root (Nob)\n  25+ : Reply note (Strider)\no HP:Fine>", true)
		await settle(1)
		check((room_reader.index_box.get_child(1) as Button).text.contains("↳") and not room_reader.sort_button.visible,
			"threaded room listing indents replies and preserves server thread order")
		room_reader.mode_all_button.pressed.emit()
		check(sent[-1] == "look whole board", "RoomReader All sends look whole board")
		room_reader.board_query.text = "pony"
		room_reader.board_go.pressed.emit()
		check(sent[-1] == "search board pony", "RoomReader text query sends search board")
		room_reader.viewer_toggle.button_pressed = true
		room_reader.board_query.text = "#12"
		room_reader.board_go.pressed.emit()
		check(sent[-1] == "view 12", "RoomReader View toggle switches post reads to view <N>")
		check(room_reader.selected_post != 12, "post actions wait for the article shown")
		text_reader.on_viewed("Local post", "A letter.")
		room_reader.reply_button.pressed.emit()
		room_reader.mark_button.pressed.emit()
		check(sent[-1] == "mark 12", "RoomReader Mark button emits mark <N>")
		for verb: String in ["read", "view"]:
			text_reader.note_command("news 25")
			text_reader.feed_terminal("Global article.\no HP:Fine>", true)
			text_reader.note_command(verb + " 24")
			if verb == "view":
				text_reader.on_viewed("Local post", "Room article.")
			else:
				text_reader.feed_terminal("Room article.\no HP:Fine>", true)
			check(room_reader.selected_post == 24 and room_reader.pane.current_doc.get("body") == "Room article.",
				"%s by number belongs to this board after reading global news" % verb)
		var mail := GroundItems.new()
		mail.fixed = FixedObjects.new()
		mail.take_contents([{"line": "A brass mailbox stands here.", "name": "a mailbox"}])
		text_reader.update_room_fixtures(mail)
		mail.free()
		check(text_reader.posts_for("room").is_empty() and not room_reader.catchup_post_button.visible
			and room_reader.selected_post == -1 and room_reader.board_query.text.is_empty(),
			"moving to a mailbox drops board commands, numbers and query")
		(room_reader.index_box.get_child(0) as Button).pressed.emit()
		check(room_reader.selected_post == -1 and not room_reader.catchup_post_button.visible,
			"reading saved text cannot address the new mailbox by an old board number")
		room_reader.close()

		comms_feed.on_speech({"tag": "tell", "category": "communication", "text": "*Elrond* tells you 'Ready!'",
			"children": [{"tag": "player", "text": "*Elrond*"}]})
		await settle(1)
		var comms_badge: Node = hud.toolbox.find_child("Comms", true, false).find_child("Badge", true, false)
		check(int(comms_badge.get("count")) == 1, "Comms badge increments on unread tell")
		comms_drawer.open()
		await settle(2)
		hud.layout(Vector2(screen))
		await settle(1)
		check(int(comms_badge.get("count")) == 0 and comms_drawer.visible, "opening CommsDrawer clears unread badge")
		var drawer_rect: Rect2 = comms_drawer.get_global_rect()
		check(drawer_rect.end.y <= hud.status_corner.rest_top() + 0.5
			and Rect2(Vector2.ZERO, Vector2(screen)).encloses(drawer_rect),
			"CommsDrawer sits above StatusCorner and inside screen at %s: %s" % [screen, drawer_rect])
		comms_feed.show_command("only tell")
		comms_drawer.reply_input.text = "Almost there"
		comms_drawer.send_reply()
		check(sent[-1] == "tell Elrond Almost there", "CommsDrawer quick reply sends tell: %s" % sent[-1])
		comms_drawer.reply_input.insert_text_at_caret("Private reply")
		comms_feed.on_speech({"tag": "tell", "text": "Beren tells you 'Wait!'"})
		check(comms_drawer.reply_prefix.text == "tell Elrond", "an incoming tell cannot redirect a draft")
		comms_feed.show_command("only room")
		check(comms_drawer.reply_input.text.is_empty(), "a private draft does not follow a switch to public speech")
		comms_feed.show_command("only tell")
		comms_drawer.send_reply()
		check(sent[-1] == "tell Elrond Private reply" and comms_drawer.reply_prefix.text == "tell Beren",
			"send uses the displayed recipient and the next draft follows the latest tell")
		comms_feed.show_command("only watched")
		comms_feed.on_watch_line("Elrond", {"text": "Elrond has arrived."})
		comms_drawer.reply_input.text = "Hello"
		comms_drawer.send_reply()
		check(comms_drawer.reply_prefix.text == "tell Elrond" and sent[-1] == "tell Elrond Hello",
			"Watched labels the actual outbound tell")
		comms_drawer.reply_input.text = "Unsent"
		comms_feed.forget()
		comms_feed.on_speech({"tag": "say", "text": "Beren says 'Hello'"})
		comms_feed.show_command("only tell")
		check(comms_drawer.reply_input.text.is_empty() and comms_drawer.send_button.disabled,
			"session reset drops drafts and room speech cannot become the default tell target")
		comms_drawer.close()

		intel_state.note_command("track")
		intel_state.feed_terminal("You smell some tracks of an orc leading east (fresh).\n", true)
		await settle(2)
		hud.layout(Vector2(screen))
		await settle(1)
		check(skill_intel.visible and skill_intel.active_tab == "track",
			"bare track opens SkillIntelWindow on Track tab")
		var log_rect: Rect2 = console.get_global_rect()
		var intel_rect: Rect2 = skill_intel.get_global_rect()
		var corner: Rect2 = hud.corner_region(WindowPlace.CORNER_LEAST)
		check(not intel_rect.intersects(log_rect) and intel_rect.end.x <= hud.window_right() + 0.5
			and is_equal_approx(intel_rect.end.x, corner.end.x) and is_equal_approx(intel_rect.end.y, corner.end.y),
			"the information window opens in the lower-right corner beside the toolbox at %s: %s in %s"
			% [screen, intel_rect, corner])
		check(skill_intel.get_parent() == hud.log_layer and hud.log_layer.layer < hud.popup_layer.layer
			and not skill_intel.is_in_group(DialogStack.GROUP),
			"the information window is a background window under every pop-up and no dialog of Escape's")
		var before_drag: Vector2 = skill_intel.position
		var press_ev := InputEventMouseButton.new()
		press_ev.button_index = MOUSE_BUTTON_LEFT
		press_ev.pressed = true
		press_ev.global_position = Vector2(100.0, 100.0)
		skill_intel.gui_input.emit(press_ev)
		var drag_ev := InputEventMouseMotion.new()
		drag_ev.global_position = Vector2(160.0, 60.0)
		skill_intel.gui_input.emit(drag_ev)
		var rel_ev := InputEventMouseButton.new()
		rel_ev.button_index = MOUSE_BUTTON_LEFT
		rel_ev.pressed = false
		rel_ev.global_position = Vector2(160.0, 60.0)
		skill_intel.gui_input.emit(rel_ev)
		await settle(1)
		check(WindowFrame.kept(skill_intel) and skill_intel.position != before_drag
			and Rect2(Vector2.ZERO, Vector2(screen)).encloses(skill_intel.get_global_rect()),
			"SkillIntelWindow drag moves and clamps inside %s" % screen)
		skill_intel.reset_position()
		await settle(2)
		check(not WindowFrame.kept(skill_intel) and skill_intel.position.is_equal_approx(before_drag),
			"reset_position restores default placement")

		skill_intel.close()
		intel_state.note_command("track orc")
		intel_state.feed_terminal("You sense a trail leading east.\n", true)
		await settle(2)
		hud.layout(Vector2(screen))
		await settle(1)
		check(track_pill.visible and not skill_intel.visible and track_pill.status_label.text.contains("east"),
			"targeted hunting opens slim TrackPill instead of full window: %s" % track_pill.status_label.text)

		intel_state.note_command("cast 'locate' sword")
		intel_state.feed_terminal("+---+\n| S |\n+---+\n", true)
		await settle(1)
		skill_intel.open_disc_button.pressed.emit()
		await settle(2)
		check(global_reader.visible and global_reader.active_section == "viewed"
			and global_reader.pane.mono_on
			and global_reader.pane.body_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO,
			"Open disc in Reader opens GlobalReader Viewed tab in Mono with horizontal scroll")

		hud.queue_free()
		await settle(3)

func check_text_dialogs_auto_open() -> void:
	root.size = Vector2i(1600, 900)
	var hud := Hud.new()
	root.add_child(hud)
	var contexts := Contexts.new()
	var readers: SessionReaders = SessionReaders.build(ReactionRules.shipped())
	var vitals: CharVitals = readers.vitals
	contexts.ui.hud = hud
	contexts.session.readers = readers
	contexts.session.gate = SessionGate.over_vitals(func() -> CharVitals: return vitals)
	var dialogs := TextDialogs.new()
	dialogs.bind_contexts(contexts)
	hud.add_child(dialogs)
	await settle(2)

	var reader := dialogs.ensure_global_reader()
	reader.visible_row_limit += GlobalReaderWindow.ROW_PAGE
	readers.text_reader.on_viewed("Ancient Map", "+---+\n| X |\n+---+")
	await settle(1)
	check(dialogs.is_news_open() and dialogs.global_reader.active_section == "viewed",
		"TextDialogs auto-opens viewed text when calm")
	check(reader.visible_row_limit == GlobalReaderWindow.ROW_PAGE and reader.pane.current_doc.get("title") == "Ancient Map",
		"an incoming document starts a new section at its own row limit")
	reader.visible_row_limit += GlobalReaderWindow.ROW_PAGE
	readers.text_reader.on_viewed("Travel map", "Town")
	check(reader.visible_row_limit == 2 * GlobalReaderWindow.ROW_PAGE and reader.pane.current_doc.get("title") == "Travel map",
		"another document in the same section keeps the expanded index")
	dialogs.global_reader.close()

	vitals.receive(Protocol.CHAR_VITALS, {"opponent": "an Orc"})
	readers.text_reader.on_viewed("Scroll", "Fight secret text")
	await settle(1)
	check(not dialogs.is_news_open(), "TextDialogs skips auto-opening during active combat")

	vitals.receive(Protocol.CHAR_VITALS, {"opponent": ""})
	dialogs.global_reader.board_query.text = "private query"
	dialogs.global_reader.pane.toggle_find_bar(true)
	dialogs.global_reader.pane.set_find_query("secret")
	readers.text_reader.note_command("read 12")
	readers.text_reader.feed_terminal("A private note.\no HP:Fine>", true)
	readers.forget(SessionReaders.LEFT_GAME)
	dialogs.forget()
	dialogs.open_news_section("")
	dialogs.open_reader()
	check(dialogs.global_reader.pane.current_doc.is_empty() and dialogs.global_reader.board_query.text.is_empty()
		and dialogs.global_reader.pane.find_query.is_empty() and dialogs.room_reader.pane.current_doc.is_empty()
		and dialogs.room_reader.selected_post == -1, "reopening after a session change exposes no old document, query or post")
	dialogs.ctx = null
	hud.queue_free()
	contexts = null
	readers = null
	vitals = null
	await settle(3)

func check_window_link() -> void:
	var app := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	link.set_state("connected")
	app.hud.gate.in_game = true
	link.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.remote_echo = true
	var dialogs: TextDialogs
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature
	var reader := dialogs.ensure_global_reader()
	var state := app.readers.text_reader
	link.sent.clear()
	dialogs.open_news_section("help")
	check(link.sent == ["help"] and state.awaiting_reply(), "opening empty Help automatically requests default help entry")
	link.terminal_output.emit("Default help.\no HP:Fine>", "mud", true)
	link.sent.clear()
	reader.help_input.text = "light"
	reader.help_go.pressed.emit()
	check(link.sent == ["help light"] and state.awaiting_reply(), "Help reaches the link and arms capture")
	link.terminal_output.emit("First wo", "mud", false)
	link.terminal_output.emit("Local mapper notice\n", "mmapper", true)
	reader.close()
	link.terminal_output.emit("rd\nSecond line\no HP:Fine>", "mud", true)
	var docs := state.docs_for("global", "help")
	check(not reader.visible and docs.size() == 2 and docs[0]["body"] == "First word\nSecond line",
		"split lines survive local notices and a late answer is saved without reopening Help")

	dialogs.open_news_section("help")
	reader.help_go.pressed.emit()
	reader.select_section("news")
	link.terminal_output.emit("Delayed help\no HP:Fine>", "mud", true)
	check(reader.active_section == "news" and not state.awaiting_reply(), "late Help cannot switch tabs")
	reader.mode_all_button.pressed.emit()
	var page: String = "*** Return: continue, b: back, r: redisplay, q: quit (50%) ***"
	link.terminal_output.emit("21000- : First post (Varda)\n" + page.left(13), "mud", false)
	link.terminal_output.emit(page.substr(13), "mud", true)
	check(state.pager_active and reader.pane.pager_bar.visible, "split pager prompt reaches the News pane")
	link.sent.clear()
	reader.pane.continue_button.pressed.emit()
	reader.pane.continue_button.pressed.emit()
	reader.pane.stop_button.pressed.emit()
	check(link.sent == [""] and state.page_requested, "double Continue and Stop cannot spill into play")
	link.terminal_output.emit("", "mud", true)
	check(state.page_requested, "a trailing go-ahead alone cannot release an in-flight pager request")
	link.terminal_output.emit("21001- : Second post (Varda)\n" + page, "mud", true)
	reader.pane.load_all_button.button_pressed = true
	check(link.sent == ["", ""], "Load all advances once after the next pager prompt")
	link.terminal_output.emit("21002- : Third post (Varda)\n" + page, "mud", true)
	dialogs.open_comms()
	await settle(2)
	check(not reader.pane.auto_loading and link.sent.size() == 2, "a covering dialog stops deferred paging")
	dialogs.comms_drawer.close()
	reader.pane.stop_button.pressed.emit()
	check(link.sent == ["", "", "q"] and not state.pager_active, "one Stop releases the pager")
	reader.close()

	var ground := GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents([{"line": "A large bulletin board is mounted here.", "name": "a bulletin board"}])
	state.update_room_fixtures(ground)
	ground.free()
	dialogs.open_reader()
	link.terminal_output.emit("Board\n24+ : Note (Nob)\no HP:Fine>", "mud", true)
	var room := dialogs.room_reader
	room.board_query.text = "#24"
	room.board_go.pressed.emit()
	room.board_query.text = "#25"
	room.board_go.pressed.emit()
	check(link.sent.back() == "read 24" and room.selected_post == -1, "pending article cannot redirect board actions")
	link.terminal_output.emit("First letter.\no HP:Fine>", "mud", true)
	check(room.selected_post == 24 and room.pane.current_doc.get("body") == "First letter.", "board actions follow the received post")
	app.console.remember("kill troll", false)
	app.console.focus_input()
	ReverseSearch.press(app.console.input)
	check(app.console.search.running(), "a search runs in the command line under the board's window")
	room.reply_button.pressed.emit()
	check(not app.console.search.running() and app.console.input.text == "reply 24 ", "Reply ends it and puts its own line there: '%s'" % app.console.input.text)
	app.console.input.clear()
	room.viewer_toggle.button_pressed = true
	room.board_query.text = "#26"
	room.board_go.pressed.emit()
	room.close()
	link.feed([[Protocol.MMAPPER_VIEW_TEXT, {"title": "Local post", "text": "Second letter."}]])
	check(link.sent.back() == "view 26" and not room.visible and state.room_docs.size() == 2,
		"an external viewer response is stored without reopening a dismissed board")
	var news_lines: PackedStringArray = ["Message 2802 : Recent changes", "The eastern section has been shifted."]
	app.session_controller.run_line("news read 2802")
	log_line(link, "Elrond narrates 'hello'", ["comm"])
	log_line(link, news_lines[0], ["text"])
	link.terminal_output.emit("\n".join(news_lines) + "\no HP:Fine>", "mud", true)
	log_line(link, news_lines[1], ["text"])
	await settle(2)
	var logged: String = "\n".join(app.console.lines_of("log"))
	check(dialogs.is_news_open() and not logged.contains("Recent changes") and not logged.contains("eastern section")
		and logged.contains("hello"), "a typed news reading stands in the News window and leaves the Log whole, whichever side of the text its lines come: %s" % logged)
	check("\n".join(app.console.lines_of("main")).contains("eastern section"), "and stays in the transcript")
	dialogs.global_reader.close()
	await check_toolbox(app, dialogs, link)
	await check_questions_in_turn(app, dialogs, link)
	dialogs.open_intel("track")
	dialogs.skill_intel.track_room_button.pressed.emit()
	dialogs.skill_intel.close()
	link.terminal_output.emit("You smell some tracks of an or", "mud", false)
	link.terminal_output.emit("c leading east (fresh).\n", "mud", true)
	check(link.sent.back() == "track" and app.readers.skill_intel.room_tracks.size() == 1
		and not dialogs.is_intel_open(), "late Track updates the model and leaves the window closed")

	app.readers.comms_feed.on_speech({"tag": "tell", "text": "Elrond tells you 'Wait!'"})
	dialogs.open_comms()
	var drawer := dialogs.comms_drawer
	app.readers.comms_feed.show_command("only tell")
	drawer.reply_input.text = "private"
	link.sent.clear()
	link.driving = false
	drawer.send_reply()
	link.driving = true
	app.remote_echo = false
	drawer.send_reply()
	check(link.sent.is_empty() and drawer.reply_input.text == "private", "spectating and password mode preserve the draft")
	app.remote_echo = true
	drawer.send_reply()
	check(link.sent == ["tell Elrond private"] and drawer.reply_input.text.is_empty(), "a permitted retry sends once")
	drawer.close()
	dialogs.open_news_section("help")
	reader.help_go.pressed.emit()
	link.terminal_output.emit("private partial", "mud", false)
	link.close()
	await settle(2)
	check(not state.awaiting_reply() and state.global_docs.is_empty() and not reader.visible,
		"disconnect detaches the pending reader and clears its documents")
	link.attached = true
	link.set_state("connected")
	link.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.remote_echo = true
	dialogs.open_news_section("help")
	link.terminal_output.emit("Default help.\no HP:Fine>", "mud", true)
	reader.help_input.text = "sun"
	reader.help_go.pressed.emit()
	link.terminal_output.emit("New session.\no HP:Fine>", "mud", true)
	docs = state.docs_for("global", "help")
	check(link.sent.count("help sun") == 1 and docs.size() == 2 and docs[0]["body"] == "New session.",
		"reconnect sends once, with no text carried over")
	reader.close()
	await check_toolbox_placement(app, dialogs, link)
	check_hidden_answer_prompt(app, dialogs, link)
	await check_unread_notice(app, dialogs)
	app.queue_free()
	await settle(3)

func check_hidden_answer_prompt(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var shown: Callable = func() -> int: return "\n".join(app.console.lines_of("main")).count("o HP:Fine>")
	var ask: Callable = func(name: String) -> void: dialogs.skill_intel.command_requested.emit("whois " + name)
	link.terminal_output.emit("A bird sings.\no HP:Fine>", "mud", true)
	var before: int = shown.call()
	ask.call("Kwarin")
	link.terminal_output.emit("Kwarin is a Dwarf.\no HP:Fine>", "mud", true)
	ask.call("Bramur")
	link.terminal_output.emit("Bramur is an Elf.\no HP:Fine>", "mud", true)
	check(shown.call() == before, "a hidden answer takes its prompt with it: %s" % shown.call())
	link.terminal_output.emit("A pony has arrived.\n", "mud", false)
	ask.call("Tolmir")
	link.terminal_output.emit("Tolmir is a Man.\no HP:Fine>", "mud", true)
	check(shown.call() == before + 1, "the prompt after an event stays: %s" % shown.call())

func _viewed_button(window: GlobalReaderWindow, label: String) -> Button:
	var lookup: Dictionary = {
		"Map": [window.maps_row, "Local"],
		"World map": [window.maps_row, "World"],
		"Darkness": [window.maps_row, "Darkness"],
		"Weather": [window.weather_row, "Local"],
		"World weather": [window.weather_row, "World"],
		"Fog": [window.weather_row, "Fog"],
	}
	if lookup.has(label):
		var pair: Array = lookup[label]
		var target_row: Control = pair[0]
		var wanted: String = str(pair[1])
		for child: Node in target_row.get_children():
			if child is Button and (child as Button).text == wanted:
				return child as Button
	return null

func check_toolbox(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var toolbox: SideColumn = app.hud.toolbox
	app.hud.system.refresh()
	var journal: ImportantLog = app.readers.important_log
	var group_replies: Array[Array] = [
		[&"toolbox.people", "who", "Players\n-------\n      Alder the Wanderer\n\n1 ally on."],
		[&"toolbox.journal", "quests", "Quests:\n\n  Return the key."],
		[&"toolbox.field", "track", "You see some tracks of a pack horse leading west"],
	]
	for spec: Array in group_replies:
		var tool: Button = toolbox.button_of(spec[0])
		var command: String = str(spec[1])
		var reply: String = str(spec[2])
		link.sent.clear()
		var prompts: int = "\n".join(app.console.lines_of("main")).count("o HP:Fine>")
		tool.pressed.emit()
		check(not tool.disabled and link.sent == [command] and dialogs.is_intel_on(command), "%s asks once and opens its tab" % command)
		if command != "track":
			link.terminal_output.emit("o HP:Fine>", "mud", true)
			check(app.readers.skill_intel.awaiting_reply(), "%s waits through a prompt before its reply" % command)
		var held: int = journal.held
		var line: String = reply.get_slice("\n", 0)
		link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": line, "text": line, "priority": 2, "route": "log", "tags": ["text"]}]])
		check(journal.held == held + 1 and not line in app.console.lines_of("log"), "%s goes to its tab and stays out of the Log" % command)
		link.terminal_output.emit(reply + "\no HP:Fine>", "mud", true)
		if command == "quests":
			check(dialogs.skill_intel.journal_page.view.get_parsed_text() == reply, "%s keeps blank lines and indentation" % command)
		elif command == "who":
			check(dialogs.skill_intel.people_page.rows.get_child_count() == 1, "%s lists the returned player" % command)
		check(not "\n".join(app.console.lines_of("main")).contains(line), "%s stays out of Transcript by default" % command)
		check("\n".join(app.console.lines_of("main")).count("o HP:Fine>") == prompts, "%s adds no prompt to the Transcript" % command)
		tool.pressed.emit()
		check(not dialogs.is_intel_open() and link.sent == [command], "the second %s press closes without asking again" % command)

	var people_btn: Button = toolbox.button_of(&"toolbox.people")
	var window: SkillIntelWindow = dialogs.skill_intel
	link.sent.clear()
	people_btn.pressed.emit()
	link.terminal_output.emit("Players\n-------\n      Alder the Wanderer\n\n1 ally on.\no HP:Fine>", "mud", true)
	window.press_tab("where")
	var where_reply: String = "Player               Distance    Direction  Room\nAlder                Very near   North      East Road"
	var where_held: int = journal.held
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": where_reply.get_slice("\n", 0), "text": where_reply.get_slice("\n", 0), "priority": 2, "route": "log", "tags": ["text"]}]])
	check(journal.held == where_held + 1, "Where tab reply stays out of the Log")
	link.terminal_output.emit(where_reply + "\no HP:Fine>", "mud", true)
	check(window.people_page.rows.get_child_count() == 1 and dialogs.is_intel_group_on(0), "Where lists the returned player inside People")
	people_btn.pressed.emit()
	check(not dialogs.is_intel_open(), "pressing People while on Where closes the window")

	link.sent.clear()
	var journal_btn: Button = toolbox.button_of(&"toolbox.journal")
	journal_btn.pressed.emit()
	link.terminal_output.emit("Quests:\n\n  Return the key.\no HP:Fine>", "mud", true)
	window.press_tab("achievements")
	var ach_reply: String = "Achievements:\n\n  Walker"
	link.terminal_output.emit(ach_reply + "\no HP:Fine>", "mud", true)
	check(window.journal_page.view.get_parsed_text() == ach_reply and dialogs.is_intel_group_on(1), "Achievements keeps blank lines inside Journal")
	journal_btn.pressed.emit()
	check(not dialogs.is_intel_open(), "pressing Journal while on Achievements closes the window")

	await check_viewed_tools(app, dialogs, link)
	check_war_section(app, dialogs, link)

	link.sent.clear()
	app.commands.run_typed("who")
	link.terminal_output.emit("Players\n-------\n      TypedHero the Brave\n\n1 ally on.\no HP:Fine>", "mud", true)
	check("\n".join(app.console.lines_of("main")).contains("TypedHero"), "typed who stays in Transcript even when dialog replies are hidden")

	link.feed([[Protocol.COMM_CHANNEL_TEXT, {"channel": "tells", "talker": "Alder", "text": "Alder tells you 'hello'"}]])
	link.sent.clear()
	var prompt: PromptField = app.commands.prompt
	dialogs.press_whois()
	check(dialogs.is_intel_on("whois") and not prompt.visible and window.people_page.search_input.has_focus(),
		"Whois opens People directly with focused lookup input and no PromptField detour")
	people_btn.pressed.emit()
	check(not dialogs.is_intel_open() and not prompt.visible, "pressing People while on Whois closes the window")
	dialogs.press_whois()
	await settle(1)
	window.people_page.search_input.text = "Alder"
	window.people_page.submit_search()
	check(link.sent.back() == "whois Alder", "submitting a name in People lookup asks at once: %s" % [link.sent])
	link.terminal_output.emit("Alder the Wanderer is an Elf.\no HP:Fine>", "mud", true)
	check(window.people_page.detail_bio.get_parsed_text().contains("Wanderer"), "Whois sends just the chosen name and displays its reply")
	people_btn.pressed.emit()

	link.sent.clear()
	var field_btn: Button = toolbox.button_of(&"toolbox.field")
	field_btn.pressed.emit()
	link.terminal_output.emit("You see some tracks of a pack horse leading west\no HP:Fine>", "mud", true)
	window.press_tab("locate")
	check(dialogs.is_intel_on("locate") and window.locate_object_button.disabled and link.sent.size() == 1, "Locate waits for a name")
	window.locate_name.text = "  ring  "
	window.locate_name.text_changed.emit(window.locate_name.text)
	check(not window.locate_object_button.disabled and link.sent.size() == 1, "typing alone never casts")
	window.locate_object_button.pressed.emit()
	link.terminal_output.emit("  | * |\no HP:Fine>", "mud", true)
	check(link.sent == ["track", "cast 'locate' ring"] and not window.open_disc_button.disabled, "a named object asks for its disc")
	window.locate_name.text = "Alder"
	window.locate_life_button.pressed.emit()
	link.terminal_output.emit("Alder - East Road\no HP:Fine>", "mud", true)
	check(link.sent == ["track", "cast 'locate' ring", "cast 'locate life' Alder"], "Locate life also accepts a name")
	var kept := Rect2(Vector2(510, 100), Vector2(380, 420))
	WindowFrame.keep(window, kept)
	field_btn.pressed.emit()
	check(not dialogs.is_intel_open() and link.sent.size() == 3, "pressing Field closes without another cast")

	link.sent.clear()
	field_btn.pressed.emit()
	link.terminal_output.emit("You see some tracks of a pack horse leading west\no HP:Fine>", "mud", true)
	window.press_tab("scout")
	var places: Dictionary = WindowFrame.from_settings(app.hud.settings()["windows"])
	check(WindowFrame.kept(window) and places.get(WindowFrame.key_of(window)) == kept, "toolbox tabs share a saved window position")
	window.reset_position()
	check(dialogs.is_intel_on("scout") and link.sent == ["track"], "Scout waits for a direction")
	window.scout_buttons["north"].pressed.emit()
	link.terminal_output.emit("Two riders.\no HP:Fine>", "mud", true)
	check(link.sent == ["track", "scout north"] and window.scout_view.text.contains("Two riders."), "a direction scouts once and shows the reply")
	field_btn.pressed.emit()
	check(not dialogs.is_intel_open() and link.sent == ["track", "scout north"], "pressing Field closes without scouting")

	for key: String in ["comms", "news"]:
		var opener: Button = toolbox.button_of(StringName("game." + key))
		opener.pressed.emit()
		check(app.hud.menu.windows.is_open(key), "%s opens its window" % key)
		if app.readers.text_reader.awaiting_reply():
			link.terminal_output.emit("No new messages.\no HP:Fine>", "mud", true)
		var sent: int = link.sent.size()
		opener.pressed.emit()
		check(not app.hud.menu.windows.is_open(key) and link.sent.size() == sent, "%s closes without sending" % key)

func check_questions_in_turn(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var people: Button = app.hud.toolbox.button_of(&"toolbox.people")
	var who_reply: String = "Players\n-------\n      Alder the Wanderer\n\n1 ally on.\no HP:Fine>"
	var where_reply: String = "Player               Distance    Direction  Room\nAlder                Very near   North      East Road\no HP:Fine>"
	app.readers.skill_intel.forget()
	link.sent.clear()
	people.pressed.emit()
	var window: SkillIntelWindow = dialogs.skill_intel
	check(window.title.text == "People" and window.shell.status_label.text == PeoplePage.ASKING and not window.refresh_button.disabled,
		"Who names its window and says that it asks: %s, %s" % [window.title.text, window.shell.status_label.text])
	window.press_tab("where")
	await settle(2)
	check(dialogs.is_intel_on("where") and link.sent == ["who"], "Where waits for the answer to Who: %s" % [link.sent])
	check((window.shell.status_label.text == PeoplePage.ASKING or window.shell.status_label.text.begins_with("Waiting")),
		"and its page says so while it waits: %s" % window.shell.status_label.text)
	link.terminal_output.emit("o HP:Fine>", "mud", true)
	await settle(2)
	check(link.sent == ["who"], "a bare prompt answers nothing: %s" % [link.sent])
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who", "where"], "and is asked once Who is answered: %s" % [link.sent])
	link.terminal_output.emit(where_reply, "mud", true)
	check(window.people_page.rows.get_child_count() == 1 and dialogs.is_intel_on("where"), "its answer stands in its own tab")
	window.press_tab("who")
	await settle(2)
	check(link.sent == ["who", "where"] and dialogs.is_intel_on("who"), "a tab that holds an answer asks nothing")
	window.press_tab("quests")
	check(link.sent == ["who", "where", "quests"] and window.journal_page.view.get_parsed_text() == PeoplePage.ASKING,
		"an empty tab asks when it is pressed: %s" % [link.sent])
	people.pressed.emit()
	people.pressed.emit()
	link.terminal_output.emit("Quests:\n\n  Return the key.\no HP:Fine>", "mud", true)
	await settle(2)
	check(not dialogs.is_intel_open() and link.sent == ["who", "where", "quests"], "a question taken back while it waits is never sent: %s" % [link.sent])
	await check_waiting_edges(app, dialogs, link, who_reply)
	await check_people_refresh(app, dialogs, link, who_reply)

func check_people_refresh(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink, who_reply: String) -> void:
	var intel: SkillIntelState = app.readers.skill_intel
	var gate: SessionGate = app.contexts.session.gate
	var chars_known: bool = gate.chars_known
	var quiet_from: float = gate.quiet_from
	var time: Array[float] = [1000.0]
	intel.forget()
	dialogs.forget()
	intel.wait_clock = func() -> float: return time[0]
	app.readers.dialog_queries.clock = intel.wait_clock
	link.sent.clear()
	app.hud.toolbox.button_of(&"toolbox.people").pressed.emit()
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	gate.chars_known = true
	gate.quiet_from = -100.0
	dialogs.refresh_people()
	check(link.sent == ["who"], "a fresh list is not asked again: %s" % [link.sent])
	time[0] += TextDialogs.PEOPLE_SECONDS + 1.0
	gate.quiet_from = -100.0
	dialogs.refresh_people()
	check(link.sent == ["who", "who"], "an open list is asked again after its time: %s (wait=%s)" % [link.sent, gate.auto_wait()])
	link.terminal_output.emit(who_reply.replace("Alder", "Bryn"), "mud", true)
	await settle(2)
	check(dialogs.skill_intel.people_page.rows.get_child(0).name == &"Bryn", "and shows the new answer")
	check(not "\n".join(app.console.lines_of("main")).contains("Bryn"), "which stays out of the Transcript")
	time[0] += TextDialogs.PEOPLE_SECONDS + 1.0
	var was_in_game: bool = gate.in_game
	gate.in_game = true
	gate.stir()
	dialogs.refresh_people()
	check(link.sent == ["who", "who"] and not gate.auto_wait().is_empty(), "the client's own ask waits for quiet: %s" % [link.sent])
	dialogs.skill_intel.press_tab("who")
	check(link.sent == ["who", "who", "who"], "the player's press on the tab asks for an old list at once: %s" % [link.sent])
	link.terminal_output.emit(who_reply.replace("Alder", "Bryn"), "mud", true)
	await settle(2)
	dialogs.skill_intel.press_tab("who")
	check(link.sent == ["who", "who", "who"], "a press on a fresh list asks nothing: %s" % [link.sent])
	gate.in_game = was_in_game
	dialogs.skill_intel.close()
	time[0] += TextDialogs.PEOPLE_SECONDS + 1.0
	gate.quiet_from = -100.0
	dialogs.refresh_people()
	check(link.sent == ["who", "who", "who"], "a closed window asks nothing: %s" % [link.sent])
	gate.chars_known = chars_known
	gate.quiet_from = quiet_from
	intel.wait_clock = intel.default_clock.seconds
	app.readers.dialog_queries.clock = app.readers.clock.seconds
	intel.forget()
	dialogs.forget()
	link.sent.clear()

func check_waiting_edges(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink, who_reply: String) -> void:
	var toolbox: SideColumn = app.hud.toolbox
	var people: Button = toolbox.button_of(&"toolbox.people")
	var window: SkillIntelWindow = dialogs.skill_intel
	var begin: Callable = func() -> void:
		app.readers.skill_intel.forget()
		dialogs.forget()
		link.sent.clear()
		people.pressed.emit()

	begin.call()
	dialogs.press_whois()
	window.people_page.search_input.text = "Ann"
	window.people_page.submit_search()
	await settle(2)
	check(link.sent == ["who"] and window.people_page.detail_status.text.contains("Ann"),
		"a submitted name waits for Who, and Whois says so: %s, %s" % [link.sent, window.people_page.detail_status.text])
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who", "whois Ann"], "then it is asked: %s" % [link.sent])
	link.terminal_output.emit("Ann the Baker is a Hobbit.\no HP:Fine>", "mud", true)

	for tab: String in ["scout", "locate", "whois"]:
		begin.call()
		window.press_tab("where")
		window.press_tab(tab)
		link.terminal_output.emit(who_reply, "mud", true)
		await settle(2)
		check(link.sent == ["who"] and dialogs.is_intel_on(tab), "%s takes the waiting Where back and stays: %s" % [tab, link.sent])

	begin.call()
	link.terminal_output.emit("o HP:Fine>", "mud", true)
	window.press_tab("where")
	await settle(2)
	check(link.sent == ["who"], "a tab pressed after a bare prompt still waits for Who: %s" % [link.sent])
	window.press_tab("who")
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who"] and window.people_page.rows.get_child_count() == 1, "back on Who, nothing is asked twice: %s" % [link.sent])

	begin.call()
	window.press_tab("scout")
	window.scout_buttons["north"].pressed.emit()
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who"], "a scout refused while Who is awaited is never sent late: %s" % [link.sent])
	window.scout_buttons["north"].pressed.emit()
	window.scout_buttons["east"].pressed.emit()
	check(link.sent == ["who", "scout north"], "no second scout goes meanwhile: %s" % [link.sent])
	link.terminal_output.emit("Two riders.\no HP:Fine>", "mud", true)
	window.scout_buttons["east"].pressed.emit()
	check(link.sent == ["who", "scout north", "scout east"], "and it goes again after the reply: %s" % [link.sent])
	link.terminal_output.emit("Nobody.\no HP:Fine>", "mud", true)

	begin.call()
	dialogs.open_news_section("viewed")
	_viewed_button(dialogs.global_reader, "Weather").pressed.emit()
	await settle(2)
	check(link.sent == ["who"] and dialogs.global_reader.pane.doc_title.text == PeoplePage.ASKING, "Weather waits and says so: %s" % dialogs.global_reader.pane.doc_title.text)
	window.close()
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who", "weather local"], "closing the lookup window leaves Weather local waiting: %s" % [link.sent])
	link.terminal_output.emit("The sky is cloudy.\no HP:Fine>", "mud", true)
	dialogs.global_reader.close()

	begin.call()
	dialogs.open_news_section("viewed")
	_viewed_button(dialogs.global_reader, "Weather").pressed.emit()
	await settle(2)
	dialogs.global_reader.close()
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who"], "closing the news window cancels queued weather local: %s" % [link.sent])

	begin.call()
	window.press_tab("where")
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	link.terminal_output.emit("Player Distance\nAlder Near\no HP:Fine>", "mud", true)
	dialogs.open_news_section("viewed")
	var fake_clock: Array[float] = [200.0]
	app.readers.text_reader.clock = func() -> float: return fake_clock[0]
	_viewed_button(dialogs.global_reader, "Weather").pressed.emit()
	check(dialogs.global_reader.pane.doc_title.text == PeoplePage.ASKING, "Weather quick action shows Asking MUME")
	fake_clock[0] = 200.0 + TextReaderState.REPLY_WAIT + 1.0
	check(not app.readers.text_reader.awaiting_reply() and dialogs.global_reader.pane.doc_title.text != PeoplePage.ASKING,
		"reply_expired clears Asking MUME in GlobalReaderWindow")
	app.readers.text_reader.clock = app.readers.text_reader.default_clock.wall
	dialogs.global_reader.close()

	begin.call()
	people.pressed.emit()
	people.pressed.emit()
	link.terminal_output.emit("o HP:Fine>", "mud", true)
	link.terminal_output.emit(who_reply, "mud", true)
	check(link.sent == ["who"] and window.people_page.rows.get_child_count() == 1,
		"Who closed and opened again still shows its answer: %s" % [link.sent])

	begin.call()
	window.press_tab("where")
	dialogs.inputs.look(DialogQueries.DEFAULT_TIMEOUT_S + 1.0)
	check(not app.readers.skill_intel.asking("where"), "a question given up says so no longer")
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who"], "and is never sent: %s" % [link.sent])
	dialogs.forget()

	app.readers.skill_intel.forget()
	app.readers.text_reader.forget()
	link.sent.clear()
	dialogs.open_news_section("viewed")
	_viewed_button(dialogs.global_reader, "Weather").pressed.emit()
	check(link.sent == ["weather local"] and dialogs.global_reader.pane.doc_title.text == PeoplePage.ASKING,
		"Weather asks and shows Asking: %s" % dialogs.global_reader.pane.doc_title.text)
	dialogs.global_reader.close()
	dialogs.open_news_section("")
	check(dialogs.global_reader.pane.doc_title.text != PeoplePage.ASKING,
		"opening News after closing unanswered Weather clears Asking")
	dialogs.global_reader.close()
	app.readers.text_reader.forget()

	var fake_weather_time: Array[float] = [100.0]
	app.readers.text_reader.clock = func() -> float: return fake_weather_time[0]
	link.sent.clear()
	dialogs.open_news_section("viewed")
	_viewed_button(dialogs.global_reader, "Weather").pressed.emit()
	check(dialogs.global_reader.pane.doc_title.text == PeoplePage.ASKING, "Weather shows Asking before REPLY_WAIT")
	fake_weather_time[0] += TextReaderState.REPLY_WAIT + 0.1
	dialogs.inputs.look(0.1)
	check(dialogs.global_reader.pane.doc_title.text != PeoplePage.ASKING,
		"Weather clears Asking once REPLY_WAIT elapses with no answer")
	app.readers.text_reader.clock = app.readers.text_reader.default_clock.wall
	dialogs.global_reader.close()
	app.readers.text_reader.forget()

	begin.call()
	link.terminal_output.emit("o HP:Fine>", "mud", true)
	window.close()
	dialogs.press_intel("where", "where")
	await settle(2)
	check(link.sent == ["who"], "Where after a bare prompt and closing still waits for Who: %s" % [link.sent])
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who", "where"], "then Where is sent once Who answers: %s" % [link.sent])
	link.terminal_output.emit("Player               Distance    Direction  Room\nAlder                Very near   North      East Road\no HP:Fine>", "mud", true)
	dialogs.forget()

	begin.call()
	app.commands.run(TextDialogs.WHOIS_PROMPT)
	window.people_page.search_input.text = "Ann"
	window.people_page.submit_search()
	await settle(2)
	check(link.sent == ["who"], "a key bound to WHOIS_PROMPT waits for Who: %s" % [link.sent])
	link.terminal_output.emit(who_reply, "mud", true)
	await settle(2)
	check(link.sent == ["who", "whois Ann"], "then WHOIS_PROMPT asks after Who answers: %s" % [link.sent])
	link.terminal_output.emit("Ann the Baker is a Hobbit.\no HP:Fine>", "mud", true)
	dialogs.forget()

func check_unread_notice(app: MapExplorer, dialogs: TextDialogs) -> void:
	var notice: UnreadBanner = dialogs.unread_banner
	notice.show_unread("News of Arda (2)", "news")
	app.hud.queue_layout()
	await settle(3)
	check(notice.visible and notice.position.y >= app.hud.window_top(), "the unread notice stands below the group frames: %s" % notice.position)
	dialogs.open_news_section("viewed")
	check(notice.visible, "opening Maps leaves the unread notice")
	dialogs.open_news_section("news")
	check(not notice.visible, "opening News takes the unread notice away")
	dialogs.global_reader.close()

func check_viewed_tools(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var news_btn: Button = app.hud.toolbox.button_of(&"game.news")
	link.sent.clear()
	news_btn.pressed.emit()
	var window: GlobalReaderWindow = dialogs.global_reader
	if app.readers.text_reader.awaiting_reply():
		link.terminal_output.emit("No new messages.\no HP:Fine>", "mud", true)
	window.select_section("viewed", {}, false)
	check(window.visible and window.active_section == "viewed", "News window opens Viewed")
	var asks: Dictionary[String, String] = {
		"Map": "map",
		"World map": "map global",
		"Darkness": "map global darkness",
		"Weather": "weather local",
		"World weather": "weather global",
		"Fog": "weather fog",
	}
	var titles: Dictionary[String, bool] = {}
	var journal: ImportantLog = app.readers.important_log
	for label: String in asks:
		link.sent.clear()
		_viewed_button(window, label).pressed.emit()
		var art: String = "   ^ ^ %s\n\n\n      ~~~\n  <>" % label
		var line: String = art.get_slice("\n", 0)
		var held: int = journal.held
		link.terminal_output.emit("o HP:Fine>", "mud", true)
		link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": line, "text": line, "priority": 2, "route": "log", "tags": ["text"]}]])
		link.terminal_output.emit("\u001b[32m" + art + "\u001b[0m\no HP:Fine>", "mud", true)
		var doc: Dictionary = window.pane.current_doc
		titles[str(doc.get("title", ""))] = true
		check(link.sent == [asks[label]] and doc.get("body") == art and str(doc.get("ansi", "")).contains("\u001b[32m") and window.pane.mono_on,
			"%s asks %s and shows the whole reply in colour: %s %s" % [label, asks[label], link.sent, doc.get("body")])
		check(journal.held == held + 1 and not "\n".join(app.console.lines_of("log")).contains("^ ^ " + label), "%s stays out of the Log" % label)
		check(not "\n".join(app.console.lines_of("main")).contains("^ ^ " + label), "%s stays out of Transcript by default" % label)
	check(titles.size() == asks.size(), "each map/weather has its own title: %s" % [titles.keys()])

	link.sent.clear()
	app.readers.dialog_queries.clock = func() -> float: return app.readers.clock.seconds() + DialogQueries.MANUAL_COOLDOWN_S + 1.0
	_viewed_button(window, "World map").pressed.emit()
	app.readers.dialog_queries.clock = app.readers.clock.seconds
	link.terminal_output.emit("Page 1\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", "mud", true)
	window.pane.auto_loading = true
	check(app.readers.text_reader.pager_active, "paged world map sets pager_active")
	window.close()
	check(link.sent.has("q") and not app.readers.text_reader.pager_active, "closing GlobalReaderWindow during auto_loading sends q: %s" % [link.sent])
	window.pane.show_empty("Cleared")
	check(not window.pane.mono_on, "show_empty resets monospace mode")

	app.readers.text_reader.forget()
	app.readers.text_reader.global_unread["news"] = 2
	app.readers.text_reader.unread_sync_needed.emit("news")
	link.sent.clear()
	var gate: SessionGate = app.contexts.session.gate
	var prev_chars_known: bool = gate.chars_known
	var prev_quiet_from: float = gate.quiet_from
	gate.chars_known = true
	gate.quiet_from = -100.0
	dialogs.inputs.look(0.1)
	gate.chars_known = prev_chars_known
	gate.quiet_from = prev_quiet_from
	check(link.sent == ["news"] and not dialogs.is_news_open(), "silent unread sync sends news without opening window: %s (wait=%s)" % [link.sent, gate.auto_wait()])
	link.terminal_output.emit("News of Arda\n901 : Live item (Elrond)\no HP:Fine>", "mud", true)
	check(int(app.readers.text_reader.global_unread["news"]) == 1 and not dialogs.is_news_open(),
		"silent unread sync updates count without auto-opening GlobalReaderWindow: %d" % int(app.readers.text_reader.global_unread["news"]))

func _war_reply(link: OfflineLink, text: String) -> void:
	link.terminal_output.emit(text + "\no HP:Fine>", "mud", true)

func check_war_section(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var war: Button = app.hud.toolbox.button_of(&"game.war")
	var news: Button = app.hud.toolbox.button_of(&"game.news")
	var windows: WindowRegistry = app.hud.menu.windows
	var reader: TextReaderState = app.readers.text_reader
	if dialogs.global_reader != null:
		dialogs.global_reader.close()
	reader.forget()
	link.sent.clear()
	war.pressed.emit()
	var window: GlobalReaderWindow = dialogs.global_reader
	check(windows.is_open("war") and not windows.is_open("news") and window.active_section == "war"
		and window.war_topic == "warlords" and link.sent == ["view warlords"],
		"War opens the Warlords tab and asks for the lists: %s %s" % [window.war_topic, link.sent])
	check(window.title.text == "War" and not window.index_col.visible, "the window is named War and lists no saved pages: %s" % window.title.text)
	var lists: String = "*** Warlords Hall of Fame ***\n\n    Armies of the West\n\n 1  Alder the Silvan Ranger\n 2  Birch the Noldorin Hero\n\n    Forces of the Dark Lord\n\n 1  Rowan the Black Númenórean Beastmaster"
	_war_reply(link, lists)
	var armies: Dictionary = window.pane.current_doc.get("armies", {})
	check(armies.get("west") == [PackedStringArray(["1", "Alder the Silvan Ranger"]), PackedStringArray(["2", "Birch the Noldorin Hero"])]
		and armies.get("dark") == [PackedStringArray(["1", "Rowan the Black Númenórean Beastmaster"])],
		"the page is split at its two army headings: %s" % [armies])
	var shown: String = window.pane.body_label.text
	check(shown.contains("[table=4]") and shown.find(WarPage.WEST_HEADING) < shown.find(WarPage.DARK_HEADING),
		"the two armies stand side by side, West first: %s" % shown)
	link.sent.clear()
	window.war_tabs.tab_clicked.emit(2)
	check(link.sent == ["view conquerors"], "a tab with no page asks for it: %s" % [link.sent])
	window.war_tabs.tab_clicked.emit(0)
	_war_reply(link, "1. Birch the Smith")
	check(window.war_topic == "warlords" and window.pane.current_doc.has("armies"),
		"a reply to a tab the player left does not take the window: %s" % window.war_topic)
	link.sent.clear()
	window.war_tabs.tab_clicked.emit(2)
	check(link.sent.is_empty() and window.pane.current_doc.get("body") == "1. Birch the Smith",
		"that reply waits on its own tab: %s %s" % [link.sent, window.pane.current_doc.get("body")])
	window.war_tabs.tab_clicked.emit(1)
	check(link.sent == ["view warshared"], "Joint list asks MUME for the shared list: %s" % [link.sent])
	_war_reply(link, "A shared list, as sent.")
	check(window.war_topic == "warshared" and window.pane.current_doc.get("body") == "A shared list, as sent.",
		"the joint list is shown as sent: %s" % window.pane.current_doc.get("body"))
	window.war_tabs.tab_clicked.emit(0)
	app.readers.dialog_queries.clock = func() -> float: return app.readers.clock.seconds() + 2.0 * (DialogQueries.MANUAL_COOLDOWN_S + 1.0)
	link.sent.clear()
	window.refresh_section()
	check(link.sent == ["view warlords"], "Refresh asks again for the tab shown: %s" % [link.sent])
	_war_reply(link, "1. Alder the Wanderer")
	check(window.pane.current_doc.get("armies") == {} and window.pane.body_label.text.contains("1. Alder the Wanderer"),
		"a page without the headings is shown as sent: %s" % window.pane.body_label.text)
	app.readers.dialog_queries.clock = func() -> float: return app.readers.clock.seconds() + 4.0 * (DialogQueries.MANUAL_COOLDOWN_S + 1.0)
	link.sent.clear()
	window.refresh_section()
	check(link.sent == ["view warlords"], "a second refresh asks again for Warlords: %s" % [link.sent])
	window.war_tabs.tab_clicked.emit(2)
	_war_reply(link, "1. Alder the Refreshed")
	check(window.war_topic == "conquerors" and window.pane.current_doc.get("body") == "1. Birch the Smith",
		"leaving a refreshed War tab keeps the new tab when the reply arrives: %s" % window.war_topic)
	window.war_tabs.tab_clicked.emit(0)
	check(window.pane.current_doc.get("body") == "1. Alder the Refreshed",
		"the refreshed War reply waits on its own tab: %s" % window.pane.current_doc.get("body"))
	link.sent.clear()
	window.war_tabs.tab_clicked.emit(3)
	check(link.sent == ["view explorers"], "first empty War tab asks for Explorers: %s" % [link.sent])
	window.war_tabs.tab_clicked.emit(4)
	check(link.sent == ["view explorers"], "second empty War tab waits instead of sending into a busy reply: %s" % [link.sent])
	_war_reply(link, "1. Rowan the Early")
	check(window.war_topic == "war" and link.sent == ["view explorers", "view war"],
		"when the first empty tab replies, the second empty tab asks by itself: %s %s" % [window.war_topic, link.sent])
	_war_reply(link, "War status steady.")
	check(window.war_topic == "war" and window.pane.current_doc.get("body") == "War status steady.",
		"the queued second empty tab displays its reply: %s" % window.pane.current_doc.get("body"))
	link.sent.clear()
	window.war_tabs.tab_clicked.emit(0)
	window.refresh_section()
	window.war_tabs.tab_clicked.emit(1)
	reader.note_command("view warlords")
	reader.on_viewed("Warlords", "1. Alder after refusal")
	check(window.active_section == "war" and window.war_topic == "warlords" and window.pane.current_doc.get("body") == "1. Alder after refusal",
		"a typed War view after a refused refresh is shown, not swallowed: %s %s" % [window.war_topic, window.pane.current_doc.get("body")])
	app.readers.dialog_queries.clock = func() -> float: return app.readers.clock.seconds() + 6.0 * (DialogQueries.MANUAL_COOLDOWN_S + 1.0)
	link.sent.clear()
	window.refresh_section()
	check(link.sent == ["view warlords"] and reader.awaiting_reply(), "Warlords refresh is in flight before leaving: %s" % [link.sent])
	window.war_tabs.tab_clicked.emit(1)
	reader.end_wait()
	reader.note_command("view warlords")
	reader.on_viewed("Warlords", "1. Alder after expiry")
	check(window.active_section == "war" and window.war_topic == "warlords" and window.pane.current_doc.get("body") == "1. Alder after expiry",
		"an expired left War request does not swallow a later typed view: %s %s" % [window.war_topic, window.pane.current_doc.get("body")])
	reader.note_command("view explorers")
	reader.on_viewed("Explorers", "1. Rowan the Guide")
	check(window.active_section == "war" and window.war_topic == "explorers" and window.pane.current_doc.get("body") == "1. Rowan the Guide",
		"a war page from the viewer stands on its tab: %s %s" % [window.active_section, window.war_topic])
	check(reader.docs_for(TextReaderState.SCOPE_GLOBAL, "viewed").is_empty(), "war pages are not filed under Viewed")
	reader.on_viewed("A tale", "Once.")
	check(window.active_section == "viewed", "a later text nobody asked of War stands in Viewed: %s" % window.active_section)
	dialogs.open_reader_link(ConsolePanel.viewed_target("· viewed: Conquerors (whole in the Transcript)"))
	check(window.active_section == "war" and window.war_topic == "conquerors", "the viewed link of a war page opens War: %s %s" % [window.active_section, window.war_topic])
	dialogs.open_reader_link(ConsolePanel.viewed_target("· viewed: A tale (whole in the Transcript)"))
	check(window.active_section == "viewed", "the viewed link of another text opens Viewed: %s" % window.active_section)
	window.close()
	war.pressed.emit()
	check(window.war_topic == "warlords", "the War button opens Warlords: %s" % window.war_topic)
	link.sent.clear()
	news.pressed.emit()
	check(windows.is_open("news") and not windows.is_open("war") and window.title.text == GlobalReaderWindow.NEWS_WINDOW_TITLE,
		"News pressed on War turns to the News board")
	if reader.awaiting_reply():
		_war_reply(link, "No new messages.")
	war.pressed.emit()
	link.sent.clear()
	war.pressed.emit()
	check(not dialogs.is_news_open() and link.sent.is_empty(), "War pressed again closes without sending: %s" % [link.sent])

func check_toolbox_placement(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	link.feed([ProtocolFrames.session_state(), ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.contexts.session.gate.chars_known = true
	app.contexts.session.gate.quiet_from = -100.0
	var replies: Array[Array] = [
		[&"toolbox.people", "who", "Players\n-------\n      Birch the Smith"],
		[&"toolbox.journal", "quests", "Quests:\n\n  Find the bridge."],
	]
	var old_scale_size: Vector2i = root.content_scale_size
	var many_players: PackedStringArray = ["Players", "-------"]
	for idx: int in range(18):
		many_players.append("      Player%02d the Tall" % idx)
	var tall_who: String = "\n".join(many_players) + "\no HP:Fine>"
	var tellers: PackedStringArray = ["Alden", "Beren", "Cirdan", "Dori", "Elrond", "Finrod"]
	for screen: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = screen
		root.content_scale_size = screen
		await settle(2)
		app.hud.layout(Vector2(screen))
		await settle(2)
		var column: Rect2 = app.hud.toolbox.get_global_rect()
		check(app.hud.toolbox.is_visible_in_tree() and column.position.y >= 0.0, "the toolbox is on screen at %s: %s" % [screen, column])
		var areas: Dictionary[String, Rect2] = {"minimap": app.hud.shown_map()}
		for other: Control in [app.hud.map_clock, app.hud.stats, app.hud.info]:
			if other.is_visible_in_tree():
				areas[str(other.name)] = other.get_global_rect()
		for area: String in areas:
			check(not column.intersects(areas[area]), "the toolbox stays clear of %s at %s: %s and %s" % [area, screen, column, areas[area]])
		print("toolbox at %s: %s, clear of %s" % [screen, column, areas])
		for spec: Array in replies:
			var tool: Button = app.hud.toolbox.button_of(spec[0])
			var command: String = str(spec[1])
			var reply: String = str(spec[2])
			app.readers.dialog_queries.invalidate_all()
			tool.pressed.emit()
			var line: String = reply.get_slice("\n", 2).strip_edges()
			var held: int = app.readers.important_log.held
			link.feed([[Protocol.MMAPPER_LOG_LINE, {"plain": line, "text": line, "priority": 2, "route": "log", "tags": ["text"]}],
				ProtocolFrames.terminal_output(reply + "\no HP:Fine>", "mud", true)])
			await settle(5)
			var panel: Rect2 = dialogs.skill_intel.get_global_rect()
			var bars: Rect2 = app.hud.bars.get_global_rect()
			check(dialogs.is_intel_on(command) and app.hud.bars.visible and panel.position.y >= 0.0 and panel.end.y <= bars.position.y,
				"%s at %s stays above the actions after the tabs wrap: %s above %s" % [command, screen, panel, bars])
			check(app.console.channel == "log" and app.readers.important_log.held == held + 1 and not "\n".join(app.console.lines_of("log")).contains(line)
				and not "\n".join(app.console.lines_of("main")).contains(line), "%s hides its dialog reply in Log and Transcript by default at %s" % [command, screen])
			app.console.auto_filter.set_transcript_shown(true)
			await settle(1)
			check("\n".join(app.console.lines_of("main")).contains(line), "%s shows in Transcript when Automatic commands in Transcript is on at %s" % [command, screen])
			app.console.auto_filter.set_transcript_shown(false)
			tool.pressed.emit()
		var corner: Rect2 = app.hud.corner_region(WindowPlace.CORNER_LEAST)
		var comms_btn: Button = app.hud.toolbox.button_of(&"game.comms")
		var people_btn: Button = app.hud.toolbox.button_of(&"toolbox.people")
		var prompt: PromptField = app.commands.prompt
		var screen_rect := Rect2(Vector2.ZERO, Vector2(screen))
		comms_btn.pressed.emit()
		app.readers.dialog_queries.invalidate_all()
		people_btn.pressed.emit()
		link.feed([ProtocolFrames.terminal_output(tall_who, "mud", true)])
		await settle(4)
		app.hud.layout(Vector2(screen))
		await settle(1)
		var comms_rect: Rect2 = dialogs.comms_drawer.get_global_rect()
		var intel_rect: Rect2 = dialogs.skill_intel.get_global_rect()
		var bars_rect: Rect2 = app.hud.bars.get_global_rect()
		var log_rect: Rect2 = app.console.get_global_rect()
		check(not intel_rect.intersects(comms_rect), "SkillIntelWindow does not overlap CommsDrawer at %s: %s vs %s" % [screen, intel_rect, comms_rect])
		check(not intel_rect.intersects(log_rect) and not intel_rect.intersects(column) and intel_rect.end.y <= bars_rect.position.y + 0.5,
			"SkillIntelWindow stays clear of Log, toolbox and bars beside Comms at %s: %s" % [screen, intel_rect])
		check(not comms_rect.intersects(log_rect) and not comms_rect.intersects(column) and comms_rect.end.y <= bars_rect.position.y + 0.5,
			"CommsDrawer stays clear of Log, toolbox and bars at %s: %s" % [screen, comms_rect])
		comms_btn.pressed.emit()
		await settle(4)
		app.hud.layout(Vector2(screen))
		await settle(1)
		var alone_rect: Rect2 = dialogs.skill_intel.get_global_rect()
		check(is_equal_approx(alone_rect.end.x, corner.end.x) and is_equal_approx(alone_rect.end.y, corner.end.y),
			"closing Comms returns SkillIntelWindow to the lower-right corner at %s: %s vs %s" % [screen, alone_rect, corner])
		for teller: String in tellers:
			app.commands.note_candidate(teller, LastTeller.Tier.TELL)
		app.commands.pick_name("whois", TextDialogs.WHOIS_COMMAND, func(_n: String) -> void: pass)
		await settle(3)
		app.hud.layout(Vector2(screen))
		await settle(1)
		var pick_prompt_closed: Rect2 = prompt.get_global_rect()
		check(prompt.pick_list.visible and prompt.pick_list_box.get_child_count() == 6,
			"Whois prompt shows 6 teller rows at %s: visible=%s count=%d" % [screen, prompt.pick_list.visible, prompt.pick_list_box.get_child_count()])
		check(not pick_prompt_closed.intersects(dialogs.skill_intel.get_global_rect()) and screen_rect.encloses(pick_prompt_closed),
			"tall Whois pick list clears tall Who window at %s (comms closed): %s vs %s" % [screen, pick_prompt_closed, dialogs.skill_intel.get_global_rect()])
		comms_btn.pressed.emit()
		await settle(3)
		app.hud.layout(Vector2(screen))
		await settle(1)
		var pick_prompt_open: Rect2 = prompt.get_global_rect()
		check(not pick_prompt_open.intersects(dialogs.skill_intel.get_global_rect())
			and not dialogs.skill_intel.get_global_rect().intersects(dialogs.comms_drawer.get_global_rect())
			and screen_rect.encloses(pick_prompt_open),
			"tall Whois pick list clears tall Who window at %s (comms open): %s vs %s" % [screen, pick_prompt_open, dialogs.skill_intel.get_global_rect()])
		var tall_h: float = prompt.size.y
		prompt.pick.text = "zzzzz"
		prompt.pick.text_changed.emit("zzzzz")
		await settle(2)
		app.hud.layout(Vector2(screen))
		await settle(1)
		check(not prompt.pick_list.visible and prompt.size.y < tall_h - 40.0,
			"hiding pick list shrinks PromptField back down at %s: %s -> %s" % [screen, tall_h, prompt.size.y])
		prompt.cancel()
		comms_btn.pressed.emit()
		dialogs.skill_intel.close()
		app.commands.run("#prompt -value=hi say: say $0")
		await settle(2)
		app.hud.layout(Vector2(screen))
		await settle(1)
		check(is_equal_approx(prompt.offset_bottom, PromptField.DEFAULT_BOTTOM_OFFSET)
			and is_equal_approx((prompt.offset_left + prompt.offset_right) * 0.5, 0.0)
			and prompt.size.y < tall_h - 40.0,
			"reopening a single-line prompt resets offsets and height at %s: offsets=(%s,%s,%s,%s) size=%s" % [
				screen, prompt.offset_left, prompt.offset_top, prompt.offset_right, prompt.offset_bottom, prompt.size])
		prompt.cancel()
		dialogs.press_whois()
		await settle(3)
		app.hud.layout(Vector2(screen))
		await settle(1)
		check(dialogs.is_intel_on("whois") and not prompt.visible and dialogs.skill_intel.people_page.search_input.has_focus()
			and screen_rect.encloses(dialogs.skill_intel.get_global_rect()),
			"Whois opens integrated People lookup directly on screen at %s (comms closed): %s" % [screen, dialogs.skill_intel.get_global_rect()])
		comms_btn.pressed.emit()
		await settle(3)
		app.hud.layout(Vector2(screen))
		await settle(1)
		check(not dialogs.skill_intel.get_global_rect().intersects(dialogs.comms_drawer.get_global_rect())
			and screen_rect.encloses(dialogs.skill_intel.get_global_rect()),
			"Whois lookup clears CommsDrawer at %s (comms open): %s vs %s" % [screen, dialogs.skill_intel.get_global_rect(), dialogs.comms_drawer.get_global_rect()])
		comms_btn.pressed.emit()
		dialogs.skill_intel.close()
		app.commands.forget_tellers()
		app.readers.skill_intel.forget()
		await settle(2)
	root.content_scale_size = old_scale_size

func log_line(link: OfflineLink, text: String, tags: Array) -> void:
	_log_sequence += 1
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"seq": _log_sequence, "about": "other", "priority": 2.0, "route": "log",
		"plain": text, "text": text, "tags": tags, "rule": null}]])
