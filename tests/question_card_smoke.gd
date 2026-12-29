# tier: fast
extends "res://tests/test_support.gd"

# MUME's question as a card (MAPEDIT.1651, the spec's section 39): MMapper.Question.State raises it over the other
# windows with a button for each choice; a press sends the choice once; Escape and the closed state send nothing.

var failed: bool = false

func run() -> void:
	root.size = Vector2i(1600, 900)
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
	link.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.remote_echo = true
	var dialogs: TextDialogs
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature
	await check_question_card(app, dialogs, link)
	app.queue_free()
	await settle(3)
	end_test(1 if failed else 0)

func check_question_card(app: MapExplorer, dialogs: TextDialogs, link: OfflineLink) -> void:
	var state := app.readers.text_reader
	var ground := GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents([{"line": "A large bulletin board is mounted here.", "name": "a bulletin board"}])
	state.update_room_fixtures(ground)
	ground.free()
	var card: QuestionCard = dialogs.question_card
	var open: Dictionary = {"open": true, "id": 3, "text": "Are you sure you want to leave retirement?", "choices": ["yes", "no"]}
	var buttons: Callable = func() -> Array[Node]: return card.choice_row.get_children()
	dialogs.open_reader()
	await settle(2)
	dialogs.room_reader.board_query.text = "#27"
	dialogs.room_reader.board_go.pressed.emit()
	check(state.awaiting_reply(), "a reading is awaited")
	link.sent.clear()
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open]])
	await settle(2)
	check(card.card.visible and card.question_line.text == open["text"] and buttons.call().size() == 2,
		"the question stands as a card with a button for each choice")
	check(card.layer > app.hud.popup_layer.layer and dialogs.is_reader_open() and DialogStack.top(app.get_tree()) == card.card,
		"the card stands over the Room Reader")
	check(not state.awaiting_reply() and link.sent.is_empty(), "an open question ends the reading's wait and answers nothing")
	await key_press(KEY_ESCAPE)
	check(not card.card.visible and link.sent.is_empty() and dialogs.is_reader_open(), "Escape hides the card alone and sends nothing")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open]])
	check(not card.card.visible, "the same question said again stays hidden")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, {"open": false, "id": 3}]])
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open]])
	var yes := buttons.call()[0] as Button
	link.driving = false
	yes.pressed.emit()
	check(card.card.visible and link.sent.is_empty(), "a press that cannot be sent leaves the card")
	link.driving = true
	yes.pressed.emit()
	yes.pressed.emit()
	check(link.sent == ["yes"] and not card.card.visible, "a press sends the choice once, as written: %s" % [link.sent])
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open.merged({"id": 4, "choices": ["Y", "n"]}, true)]])
	link.sent.clear()
	yes.pressed.emit()
	check(link.sent.is_empty() and card.card.visible and (buttons.call()[0] as Button).text == "Y",
		"another id replaces the card, and a late press for the old one does nothing")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, {"open": false, "id": 4}]])
	check(not card.card.visible and link.sent.is_empty(), "the closed state closes the card")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, {"open": true, "id": 5, "text": "What is your name?", "choices": []}]])
	check(not card.card.visible, "a question without listed choices has no card")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open.merged({"id": 6}, true)]])
	link.close()
	await settle(2)
	check(not card.card.visible, "a lost connection closes the card")
	link.attached = true
	link.set_state("connected")
	link.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	app.remote_echo = true
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, open.merged({"id": 3}, true)]])
	check(card.card.visible, "after a new connection the numbers may start again")
	link.feed([[Protocol.MMAPPER_QUESTION_STATE, {"open": false, "id": 3}]])

	ground = GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents([{"line": "A large bulletin board is mounted here.", "name": "a bulletin board"}])
	state.update_room_fixtures(ground)
	ground.free()
	dialogs.open_reader()
	await settle(2)
	dialogs.room_reader.board_query.text = "#28"
	dialogs.room_reader.board_go.pressed.emit()
	var docs: int = state.room_docs.size()
	check(state.awaiting_reply() and state.hides_transcript(), "a reading asked by the window hides its reply")
	link.terminal_output.emit("Are you sure you want to leave retirement? [yes/no]\n", "mud", true)
	check("\n".join(app.console.lines_of("main")).contains("leave retirement") and state.room_docs.size() == docs
		and state.awaiting_reply(), "a lone line that is no prompt stays on the screen and is no reading")
	link.terminal_output.emit("The letter itself.\no HP:Fine>", "mud", true)
	check(state.room_docs.size() == docs + 1 and str(state.room_docs[0]["body"]) == "The letter itself.",
		"and the reading that follows is taken whole")
	dialogs.room_reader.close()
	await settle(2)

func key_press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await settle(1)
