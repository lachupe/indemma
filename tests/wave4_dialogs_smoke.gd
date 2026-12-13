# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	await check_dialogs_and_layouts()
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
		var comms_feed := CommsFeed.new()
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

		for w: Control in [global_reader, room_reader]:
			hud.add_popup(w)
		hud.comms_drawer = comms_drawer
		hud.skill_intel = skill_intel
		hud.track_pill = track_pill
		hud.unread_banner = unread_banner
		for overlay: Control in [comms_drawer, skill_intel, track_pill, unread_banner]:
			hud.mount(overlay, Hud.Mount.OVERLAY)

		global_reader.command_requested.connect(func(cmd: String) -> void:
			sent.append(cmd)
			text_reader.note_command(cmd))
		room_reader.command_requested.connect(func(cmd: String) -> void:
			sent.append(cmd)
			text_reader.note_command(cmd))
		comms_drawer.command_requested.connect(func(cmd: String) -> void: sent.append(cmd))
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
			hud.system.set_badge("News", text_reader.total_global_unread()))
		comms_feed.unread_changed.connect(func(total: int, _by: Dictionary) -> void:
			hud.system.set_badge("Comms", total))
		intel_state.track_room_updated.connect(func(_tracks: Array[Dictionary], _raw: PackedStringArray) -> void:
			skill_intel.open("track")
			hud.queue_layout())
		intel_state.hunting_changed.connect(func(active: bool, info: Dictionary) -> void:
			track_pill.show_hunting(active, info)
			hud.queue_layout())

		await settle(2)

		check(hud.system.get_node_or_null("News") != null and hud.system.get_node_or_null("Comms") != null,
			"SystemButtons includes News and Comms glyphs at %s" % screen)

		text_reader.feed_terminal("Unread messages:\n  News of Arda (2)\n  Justice (1)\n", true)
		await settle(2)
		check(unread_banner.visible and not global_reader.visible and unread_banner.message_label.size.x > 100.0,
			"login unread banner appears with readable label without auto-opening GlobalReader at %s" % screen)
		unread_banner.open_button.pressed.emit()
		await settle(2)
		check(not unread_banner.visible and global_reader.visible and global_reader.active_section == "news"
			and global_reader.pane.doc_title.size.y >= 14.0,
			"clicking Open button on unread banner opens GlobalReader on News with visible article title")
		check(not global_reader.get_global_rect().intersects(hud.frame.get_global_rect())
			and not global_reader.get_global_rect().intersects(hud.console.get_global_rect()),
			"GlobalReader avoids avatar and console at %s" % screen)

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

		global_reader.board_query.text = "#21001"
		global_reader.board_go.pressed.emit()
		check(sent[-1] == "news 21001", "number query emits direct MUME news <N> command: %s" % sent[-1])
		text_reader.feed_terminal("Body of #21001\no HP:Fine>", true)
		await settle(1)
		check(global_reader.index_box.get_child_count() == 4,
			"opening listed post #21001 does not duplicate it in left index: %d" % global_reader.index_box.get_child_count())
		check(global_reader.pane.prev_post_button.visible and not global_reader.pane.prev_post_button.disabled
			and not global_reader.pane.next_post_button.disabled,
			"selecting #21001 enables prev/next post navigation")
		global_reader.pane.next_post_button.pressed.emit()
		check(sent[-1] == "news 21002", "next post arrow opens #21002 with MUME syntax (not news read): %s" % sent[-1])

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
		check(not room_reader.refresh_button.disabled and room_reader.board_row.visible,
			"RoomReader Refresh and historic board controls enable once board is present")
		room_reader.refresh_button.pressed.emit()
		check(sent.size() >= 1 and sent[-1] == "look board", "RoomReader Refresh sends look board: %s" % [sent])
		room_reader.mode_recent_button.pressed.emit()
		check(sent[-1] == "tail 20", "RoomReader Recent sends tail 20")
		room_reader.mode_all_button.pressed.emit()
		check(sent[-1] == "look whole board", "RoomReader All sends look whole board")
		room_reader.board_query.text = "pony"
		room_reader.board_go.pressed.emit()
		check(sent[-1] == "search board pony", "RoomReader text query sends search board")
		room_reader.board_query.text = "#12"
		room_reader.board_go.pressed.emit()
		check(sent[-1] == "read 12", "RoomReader number query sends read <N>")
		room_reader.close()

		comms_feed.on_speech({"tag": "tell", "category": "communication", "text": "*Elrond* tells you 'Ready!'",
			"children": [{"tag": "player", "text": "*Elrond*"}]})
		await settle(1)
		var news_badge: Node = hud.system.get_node("Comms").get_node("Badge")
		check(int(news_badge.get("count")) == 1, "Comms badge increments on unread tell")
		comms_drawer.open()
		await settle(2)
		hud.layout(Vector2(screen))
		await settle(1)
		check(int(news_badge.get("count")) == 0 and comms_drawer.visible, "opening CommsDrawer clears unread badge")
		var drawer_rect: Rect2 = comms_drawer.get_global_rect()
		check(drawer_rect.end.y <= hud.status_corner.rest_top() + 0.5
			and Rect2(Vector2.ZERO, Vector2(screen)).encloses(drawer_rect),
			"CommsDrawer sits above StatusCorner and inside screen at %s: %s" % [screen, drawer_rect])
		comms_drawer.select_channel("tell")
		comms_drawer.reply_input.text = "Almost there"
		comms_drawer.send_reply()
		check(sent[-1] == "tell Elrond Almost there", "CommsDrawer quick reply sends tell: %s" % sent[-1])
		comms_drawer.close()

		intel_state.note_command("track")
		intel_state.feed_terminal("You smell some tracks of an orc leading east (fresh).\n", true)
		await settle(2)
		hud.layout(Vector2(screen))
		await settle(1)
		check(skill_intel.visible and skill_intel.active_tab == "track",
			"bare track opens SkillIntelWindow on Track tab")
		var before_drag: Vector2 = skill_intel.position
		var press_ev := InputEventMouseButton.new()
		press_ev.button_index = MOUSE_BUTTON_LEFT
		press_ev.pressed = true
		press_ev.global_position = Vector2(100.0, 100.0)
		skill_intel.head_row.gui_input.emit(press_ev)
		var drag_ev := InputEventMouseMotion.new()
		drag_ev.global_position = Vector2(160.0, 60.0)
		skill_intel.head_row.gui_input.emit(drag_ev)
		var rel_ev := InputEventMouseButton.new()
		rel_ev.button_index = MOUSE_BUTTON_LEFT
		rel_ev.pressed = false
		rel_ev.global_position = Vector2(160.0, 60.0)
		skill_intel.head_row.gui_input.emit(rel_ev)
		await settle(1)
		check(skill_intel.has_custom_position and skill_intel.position != before_drag
			and Rect2(Vector2.ZERO, Vector2(screen)).encloses(skill_intel.get_global_rect()),
			"SkillIntelWindow header drag moves and clamps inside %s" % screen)
		skill_intel.reset_position()
		check(not skill_intel.has_custom_position and skill_intel.position.is_equal_approx(before_drag),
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
		check(global_reader.visible and global_reader.active_section == "viewed" and global_reader.pane.mono_on,
			"Open disc in Reader opens GlobalReader Viewed tab in Mono font")

		hud.queue_free()
		await settle(3)
