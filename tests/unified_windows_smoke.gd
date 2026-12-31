# tier: fast
extends "res://tests/test_support.gd"

const TrophiesWindowScript = preload("res://src/runtime/hud/trophies_window.gd")
const SkillsWindowScript = preload("res://src/runtime/hud/skills_window.gd")
const CharacterSheetWindowScript = preload("res://src/runtime/hud/character_sheet_window.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)

	var windows: Array[Array] = [
		["SkillIntelWindow", SkillIntelWindow.new()],
		["GlobalReaderWindow", GlobalReaderWindow.new()],
		["RoomReaderWindow", RoomReaderWindow.new()],
		["TrophiesWindow", TrophiesWindowScript.new()],
		["SkillsWindow", SkillsWindowScript.new()],
		["CharacterSheetWindow", CharacterSheetWindowScript.new()],
		["GroupWindow", GroupWindow.new()],
		["CommsDrawer", CommsDrawer.new()],
	]

	for spec: Array in windows:
		var label: String = str(spec[0])
		var win: Control = spec[1]
		root.add_child(win)
		win.visible = true
		await settle(1)
		_check_shell_contract(label, win)

	# Specific behavioral checks on each migrated window.
	var global_reader: GlobalReaderWindow = windows[1][1] as GlobalReaderWindow
	check(global_reader.shell.tab_bar.tab_count == GlobalReaderWindow.SECTIONS.size(),
		"GlobalReaderWindow TabBar has a tab for every section: %d" % global_reader.shell.tab_bar.tab_count)
	check(not global_reader.shell.head_row.is_ancestor_of(global_reader.next_unread_button)
		and not global_reader.shell.head_row.is_ancestor_of(global_reader.catchup_button),
		"GlobalReaderWindow Next unread and Catch up are out of the title bar")
	check(global_reader.shell.controls_row.is_ancestor_of(global_reader.next_unread_button)
		and global_reader.shell.controls_row.is_ancestor_of(global_reader.catchup_button),
		"GlobalReaderWindow Next unread and Catch up sit in the controls strip")

	var room_reader: RoomReaderWindow = windows[2][1] as RoomReaderWindow
	check(not room_reader.shell.head_row.is_ancestor_of(room_reader.next_unread_button)
		and not room_reader.shell.head_row.is_ancestor_of(room_reader.write_button),
		"RoomReaderWindow Next unread and Write are out of the title bar")
	var reader_state := TextReaderState.new()
	root.add_child(reader_state)
	var ground := GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents([{"line": "A bulletin board is mounted here.", "name": "a bulletin board"}])
	reader_state.update_room_fixtures(ground)
	ground.free()
	var room_sent: Array[String] = []
	room_reader.bind(reader_state)
	room_reader.command_requested.connect(func(cmd: String) -> void: room_sent.append(cmd))
	room_reader.open()
	await settle(1)
	check(room_sent == ["look board"], "RoomReaderWindow auto-loads room fixture on open: %s" % [room_sent])
	room_reader.close()

	var foot: WindowShell = room_reader.shell
	foot.set_status("A long line of words. ".repeat(40))
	check(foot.status_label.tooltip_text == foot.status_label.text, "a status cut short says all its words in its tooltip")
	foot.set_status("Short")
	check(foot.status_label.tooltip_text.is_empty(), "a status that fits has no tooltip: %s" % foot.status_label.tooltip_text)

	var loose: Dictionary[Control, Array] = {
		global_reader: [&"help_go", &"maps_row"],
		room_reader: [&"fixture_label"],
		windows[0][1]: [&"people_page:search_input", &"journal_page:body_pane", &"field_page:scout_body"],
		windows[6][1]: [&"layout_scroll"],
	}
	for reader: Control in loose:
		for part: StringName in loose[reader]:
			check((reader.get_indexed(NodePath(part)) as Control).get_parent() == null, "%s holds its %s loose" % [reader.name, part])
		root.remove_child(reader)
		root.add_child(reader)
		await settle(1)
		for part: StringName in loose[reader]:
			check(is_instance_valid(reader.get_indexed(NodePath(part))), "%s keeps its %s when it is shown again" % [reader.name, part])
	check(room_reader.state == reader_state, "RoomReaderWindow keeps its boards when it is shown again")

	var trophies: Control = windows[3][1]
	check((trophies.get("cut_note") as Control).get_parent() == trophies.get("foot"),
		"TrophiesWindow places List cut short warning in the footer")
	check(not str(trophies.call("empty_words", 0)).contains("Refresh"),
		"TrophiesWindow empty state omits Refresh wording")

	var skills_win: Control = windows[4][1]
	skills_win.call("fit_room", Vector2(900.0, 560.0))
	check(not (skills_win.get("body_split") as BoxContainer).vertical,
		"SkillsWindow lays out list and details side-by-side at wide width")
	skills_win.call("fit_room", Vector2(540.0, 560.0))
	check((skills_win.get("body_split") as BoxContainer).vertical,
		"SkillsWindow folds details below list at narrow width")

	var sheet_win: Control = windows[5][1]
	check((sheet_win.get("foot") as Control).is_ancestor_of(sheet_win.get("freshness_line") as Control)
		and (sheet_win.get("foot") as Control).is_ancestor_of(sheet_win.get("status") as Control)
		and not (sheet_win.get("head") as Control).is_ancestor_of(sheet_win.get("freshness_line") as Control),
		"CharacterSheetWindow places stale and status notes in the footer, not the header")

	var group_win: GroupWindow = windows[6][1] as GroupWindow
	check(group_win.shell.tab_bar.tab_count == 2,
		"GroupWindow separates Members and Layout into two tabs")
	group_win.refresh_button.pressed.emit()
	await settle(1)
	check(group_win.shell.status_label.text == "No group active",
		"GroupWindow header refresh rebuilds locally without network traffic")

	var comms: CommsDrawer = windows[7][1] as CommsDrawer
	var comms_sent: Array[String] = []
	comms.send_command = func(cmd: String) -> bool:
		comms_sent.append(cmd)
		return true
	var feed := CommsFeed.new(ReactionRules.shipped())
	root.add_child(feed)
	comms.bind(feed)
	feed.on_speech({"tag": "tell", "text": "Elrond tells you 'Meet at the ford'"})
	feed.on_speech({"tag": "say", "text": "Gimli says 'Ready my axe'"})
	comms.refresh_button.pressed.emit()
	await settle(1)
	check(comms_sent.is_empty(), "CommsDrawer header refresh is local-only (zero MUME traffic)")
	comms.filter_input.text = "ford"
	comms.rebuild()
	check(comms.log_view.text.contains("Meet at the ford") and not comms.log_view.text.contains("Ready my axe")
		and comms_sent.is_empty(),
		"CommsDrawer filter input filters locally with zero MUME traffic")

	for spec: Array in windows:
		(spec[1] as Node).queue_free()
	reader_state.queue_free()
	feed.queue_free()
	await settle(2)
	end_test(1 if failed else 0)

func _check_shell_contract(label: String, win: Control) -> void:
	var found_heads: Array[Node] = []
	for node: Node in win.find_children("*", "HBoxContainer", true, false):
		if node.is_in_group(HudStyle.HEAD_GROUP):
			found_heads.append(node)
	check(found_heads.size() == 1, "%s has exactly one WindowHead: %d" % [label, found_heads.size()])
	if found_heads.size() != 1:
		return
	var head: HBoxContainer = found_heads[0] as HBoxContainer
	var close_btn: Button = head.get_meta(&"close_button") if head.has_meta(&"close_button") else null
	check(close_btn != null and close_btn.text == "×" and head.get_child(head.get_child_count() - 1) == close_btn,
		"%s has × Close at the header's right" % label)

	var header_refresh: Array[Button] = []
	var body_refresh: Array[Button] = []
	var word_close: Array[Button] = []
	for node: Node in win.find_children("*", "Button", true, false):
		var btn: Button = node as Button
		if btn == null:
			continue
		var txt: String = btn.text.strip_edges()
		if txt == "Close":
			word_close.append(btn)
		if txt == "↻":
			if head.is_ancestor_of(btn):
				header_refresh.append(btn)
			else:
				body_refresh.append(btn)
		elif txt == "Refresh":
			body_refresh.append(btn)

	check(header_refresh.size() == 1, "%s has one header ↻ Refresh button: %d" % [label, header_refresh.size()])
	if header_refresh.size() == 1:
		var rbtn: Button = header_refresh[0]
		check(rbtn.get_meta(HudStyle.ROLE, &"") != &"primary",
			"%s header Refresh never takes primary role" % label)
		check(not rbtn.tooltip_text.is_empty(),
			"%s header Refresh has a descriptive tooltip" % label)
	check(body_refresh.is_empty(), "%s has zero body or word Refresh buttons: %d" % [label, body_refresh.size()])
	check(word_close.is_empty(), "%s has zero duplicate Close buttons: %d" % [label, word_close.size()])

	var found_feet: Array[Node] = []
	for node: Node in win.find_children("*", "HBoxContainer", true, false):
		if node.is_in_group(HudStyle.FOOT_GROUP):
			found_feet.append(node)
	check(found_feet.size() >= 1, "%s has a WindowFoot footer: %d" % [label, found_feet.size()])
	for foot_node: Node in found_feet:
		var foot_box: HBoxContainer = foot_node as HBoxContainer
		check(foot_box.get_node_or_null("Gap") != null, "%s footer has a Gap spacer" % label)
		if head.get_parent() == foot_box.get_parent():
			check(head.get_index() < foot_box.get_index(), "%s header precedes footer in tree" % label)
		if foot_box.visible:
			check(head.get_global_rect().position.y <= foot_box.get_global_rect().position.y + 0.5,
				"%s header stands above footer" % label)
