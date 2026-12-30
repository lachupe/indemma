# tier: fast
extends "res://tests/test_support.gd"

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func picture_check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func run() -> void:
	mark_checks()
	var panel := ConsolePanel.new()
	root.add_child(panel)
	await process_frame
	insert_checks(panel)
	await picker_checks(panel)
	await selection_checks(panel)
	await transcript_checks(panel)
	panel.queue_free()
	if failures == 0:
		print("emote picker smoke OK")
	else:
		print("emote picker smoke FAIL: %d checks" % failures)
	end_test(1 if failures > 0 else 0)

func mark_checks() -> void:
	var shown: String = EmoteMarks.pictured("Bob says 'hi *smile* :)'", 16)
	picture_check(shown.count("[img=16x16]") == 2, "an emote and a smiley in speech are pictured: " + shown)
	picture_check("*smile*" in shown and ":)" in shown, "the sent text stays in the line: " + shown)
	for plain: String in ["*an Elf* arrives.", "*Bob* stands here.", "see http://a:)b", "Exits: north."]:
		picture_check(EmoteMarks.pictured(plain, 16) == plain, "left alone: " + plain)
	picture_check(not "url=tell:smile" in ConsolePanel.linkify_bbcode("says '*smile*'"), "an emote is no player to tell")
	picture_check("url=tell:Bob" in ConsolePanel.linkify_bbcode("*Bob* is here."), "a starred name still is")

func put(panel: ConsolePanel, text: String, caret: int, value: String, emote: bool) -> String:
	panel.input.deselect()
	panel.input.text = text
	panel.input.caret_column = caret
	panel.insert_pick(value, emote)
	return panel.input.text

func insert_checks(panel: ConsolePanel) -> void:
	picture_check(put(panel, "", 0, "smile", true) == "smile", "an emote on an empty line is the command")
	picture_check(put(panel, "say hello", 9, "smile", true) == "say hello *smile*", "in speech it is starred")
	picture_check(put(panel, "say hello there", 9, "nod", true) == "say hello *nod* there", "at the caret: " + panel.input.text)
	picture_check(panel.input.caret_column == "say hello *nod*".length(), "the caret follows the pick")
	picture_check(put(panel, "tell bob ", 9, ":)", false) == "tell bob :)", "a smiley at the end")
	panel.input.text = "say abc"
	panel.input.select(4, 7)
	panel.insert_pick(":D", false)
	picture_check(panel.input.text == "say :D", "a pick replaces the selection: " + panel.input.text)

func press(panel: ConsolePanel, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	panel.emotes.search.gui_input.emit(event)

func picker_checks(panel: ConsolePanel) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var room: Vector2 = panel.emote_button.size - panel.emote_button.get_theme_stylebox(state).get_minimum_size()
		picture_check(minf(room.x, room.y) >= ConsolePanel.EMOTE_ICON, "the smiley on its button is drawn large enough to read (%s): %s" % [state, room])
	panel.input.text = "say hi"
	panel.input.caret_column = 6
	panel.emote_button.pressed.emit()
	await process_frame
	picture_check(panel.emotes.visible, "the button opens the picker")
	picture_check(panel.emotes.values.has("smile") and panel.emotes.values.has(":)"), "emotes and smileys are listed")
	var picker: EmotePicker = panel.emotes
	var tall: float = picker.size.y
	picture_check(picker.hint.text.is_empty(), "no name is shown before one is hovered or chosen: " + picker.hint.text)
	await snap("MAPEDIT.1771-picker-nothing-pointed-at")
	picker.buttons[3].mouse_entered.emit()
	picture_check(picker.hint.text == picker.buttons[3].tooltip_text, "a hovered smiley is named: " + picker.hint.text)
	picker.buttons[3].mouse_exited.emit()
	picture_check(picker.hint.text.is_empty(), "and no longer once the mouse left it: " + picker.hint.text)
	press(panel, KEY_RIGHT)
	picture_check(picker.hint.text == picker.buttons[picker.selected].tooltip_text, "the keyboard's choice is named: " + picker.hint.text)
	await process_frame
	picture_check(is_equal_approx(picker.size.y, tall), "the picker keeps its height: %s, %s" % [picker.size.y, tall])
	panel.emotes.search.text = "smi"
	panel.emotes.search.text_changed.emit("smi")
	picture_check(panel.emotes.values[panel.emotes.selected] == "smile", "typing selects the match")
	press(panel, KEY_SPACE)
	picture_check(not panel.emotes.visible, "Space picks and closes")
	picture_check(panel.input.text == "say hi *smile*", "Space inserts at the caret: " + panel.input.text)
	panel.emote_button.pressed.emit()
	await process_frame
	picture_check(panel.emotes.values[0] == "smile", "the last pick is listed first")
	panel.emotes.search.text = "zzzz"
	panel.emotes.search.text_changed.emit("zzzz")
	press(panel, KEY_SPACE)
	picture_check(panel.emotes.selected == -1 and panel.input.text == "say hi *smile*", "nothing matches, nothing inserted")
	panel.emotes.close()

func selection_checks(panel: ConsolePanel) -> void:
	panel.input.text = "say abc"
	panel.input.edit()
	panel.input.select(4, 7)
	panel.emote_button.pressed.emit()
	await process_frame
	panel.emotes.search.text = "smile"
	panel.emotes.search.text_changed.emit("smile")
	press(panel, KEY_SPACE)
	picture_check(panel.input.text == "say *smile*", "a pick from the picker replaces the selection: " + panel.input.text)

func transcript_checks(panel: ConsolePanel) -> void:
	panel.write("Bob says 'hi *smile*'\n")
	panel.flush_render()
	await process_frame
	picture_check(panel.transcript.get_parsed_text().contains("*smile*"), "copying the transcript keeps the sent text")
	picture_check(panel.transcript.get_parsed_text().count("*smile*") == 1
		and not panel.transcript.get_parsed_text().contains("hi *smile*'"), "the appended line carries the icon: "
		+ panel.transcript.get_parsed_text())
	panel.write("more *no")
	panel.flush_render()
	panel.write("d*\n")
	panel.flush_render()
	picture_check(panel.transcript.text.count("[img=") >= 2, "a mark split across chunks is drawn: " + panel.transcript.text)
	panel.write("two *bow*\n")
	panel.flush_render()
	picture_check("*bow*" in panel.transcript.get_parsed_text() and not "two *bow*" in panel.transcript.get_parsed_text(),
		"a later line, appended, carries its icon: " + panel.transcript.get_parsed_text())
	var drawer := CommsDrawer.new()
	var comms := CommsFeed.new(ReactionRules.shipped())
	root.add_child(comms)
	root.add_child(drawer)
	drawer.bind(comms)
	comms.on_channel_text({"channel": "say", "text": "Bob says 'hi *smile*'", "speaker": "Bob"})
	drawer.rebuild()
	picture_check("[img=" in drawer.log_view.text, "the comms drawer draws the icons: " + drawer.log_view.text)
	drawer.queue_free()
	comms.queue_free()
	picture_check("*smile*" in ConsolePanel.strip_bbcode("\n".join(panel.lines_of("main"))), "the stored line is as received")
