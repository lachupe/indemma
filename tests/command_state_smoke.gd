# tier: fast
extends "res://tests/test_support.gd"

const O := CommandPress.Outcome
const InventoryOperations = preload("res://src/runtime/hud/inventory_operations.gd")

var failed: bool = false
var link: OfflineLink
var sink: CommandSink

func run() -> void:
	check_states()
	check_never_listed()
	check_link_drop()
	await check_buttons()
	await check_marks()
	await check_receipts()
	await check_toggle_twice()
	await check_other_rescue()
	await check_light_presses()
	await check_operations()
	check_trade()
	check_trade_doubts()
	check_ended_once()
	check_window_of_the_outer_press()
	check_reads()
	await check_queue()
	await check_field()
	check_skills()
	if link != null:
		link.free()
	end_test(1 if failed else 0)

func open_link(session: Dictionary = {}) -> void:
	if link != null:
		link.free()
	link = OfflineLink.new()
	link.set_state("connected")
	sink = CommandSink.over(link)
	CommandStates.of(link)
	link.feed([ProtocolFrames.session_state(session)])

func press(text: String) -> CommandPress:
	return CommandPress.during(sink.send.bind(text), "test")

func id_of(command: CommandPress, index: int = 0) -> String:
	return command.lines[index].id

func tell(command: CommandPress, state: String, fields: Dictionary = {}) -> void:
	link.feed([ProtocolFrames.command_state(id_of(command), state, fields)])

func check_states() -> void:
	open_link()
	var command: CommandPress = press("buy 3")
	var sent: Dictionary = link.frames.back()[1]
	check(sent["text"] == "buy 3" and sent["id"] == id_of(command) and sent["sender"] == "button" and sent["source"] == "test",
		"a press names its line: %s" % sent)
	check(command.waits(), "a press waits from the moment it is made")
	for state: String in ["waiting", "sent"]:
		tell(command, state)
		check(command.waits(), "%s waits" % state)
	tell(command, "unclear", {"reason": "no answer", "costs": true})
	check(command.outcome() == O.UNCLEAR and command.costs() and not command.words().contains("failed"), "unclear is not failed: %s" % command.words())
	tell(command, "done", {"ground": "words", "answer": ["You now have a helmet."]})
	check(command.outcome() == O.DONE and command.words() == "You now have a helmet.", "a late answer corrects unclear: %s" % command.words())
	tell(command, "refused", {"answer": ["No."]})
	check(command.outcome() == O.DONE, "nothing changes a line after done")
	command = press("climb")
	tell(command, "done", {"ground": "order"})
	check(command.outcome() == O.FREE and command.words().is_empty(), "answered by order is free, not a success")
	command = press("open gate")
	tell(command, "refused", {"answer": ["It seems to be locked."]})
	check(command.outcome() == O.REFUSED and command.words() == "It seems to be locked.", "refused says MUME's words")
	command = press("sneak")
	tell(command, "dropped", {"reason": "echo changed"})
	check(command.words() == "Not sent: a password is being typed.", "dropped says why in plain words: %s" % command.words())
	var first: CommandPress = press("rescue Sam")
	var second: CommandPress = press("rescue Pip")
	tell(second, "done", {"ground": "words"})
	check(not first.waits() or first.lines[0].state == CommandLine.ASKED, "another line's answer is not this one's")
	link.feed([ProtocolFrames.command_state("t-9", "done", {"text": "rescue Sam", "ground": "words"})])
	check(second.outcome() == O.DONE, "a line of nobody here changes nothing")

func check_never_listed() -> void:
	for session: Dictionary in [{"game": "menu"}, {"echo": false}, {"commandState": 0}] as Array[Dictionary]:
		open_link(session)
		check(press("list").outcome() == O.FREE, "no wait where the core lists nothing: %s" % session)
	open_link()
	check(press("").outcome() == O.FREE, "an empty line is never listed")
	var early: CommandPress = press("climb")
	link.feed([ProtocolFrames.session_state({"echo": false})])
	check(early.outcome() == O.FREE, "typing hidden before the core named the line: free")
	open_link()
	early = press("climb")
	var known: CommandPress = press("swim")
	tell(known, "sent")
	check(early.outcome() == O.FREE and known.waits(), "a later line named first: the earlier one was never listed")
	link.feed([ProtocolFrames.session_state({"game": "menu"})])
	check(known.waits(), "a listed line ends by the core's word")
	var taken: CommandPress = press("ride")
	check(taken.outcome() == O.FREE, "at the menu nothing waits")

func check_link_drop() -> void:
	open_link()
	var command: CommandPress = press("rescue Sam")
	tell(command, "sent")
	var heard: Array[CommandPress] = []
	CommandStates.of(link).ended.connect(func(one: CommandPress) -> void: heard.append(one))
	link.close()
	check(command.outcome() == O.UNCLEAR and heard == [command], "a link that drops ends the wait as unclear, once: %d" % heard.size())
	link.driving = false
	var refused: CommandPress = press("rescue Sam")
	check(not refused.went and refused.outcome() == O.FREE and refused.lines.is_empty(), "a line that did not go waits for nothing")
	link.free()
	link = null

func made_button(words: String = "Go") -> Button:
	var button := Button.new()
	button.text = words
	button.name = words
	root.add_child(button)
	return button

func mark_of(control: Control) -> CommandMark:
	return CommandButton.joined(control).mark

func foot_shown(control: Control) -> bool:
	var line: ColorRect = control.get_node_or_null(^"PendingLine") as ColorRect
	return line != null and line.visible

func press_of(control: Control) -> CommandPress:
	return CommandButton.joined(control).press

func check_buttons() -> void:
	open_link()
	var button: Button = made_button()
	var other: Button = made_button("Other")
	check(CommandButton.send(button, sink.send.bind("change mood brave")), "the press goes")
	check(button.disabled and foot_shown(button) and CommandButton.awaits(button), "a locked button waits: dimmed, with a foot line")
	check(not other.disabled and not CommandButton.awaits(other), "only the pressed button is locked")
	var before: int = link.sent.size()
	check(not CommandButton.send(button, sink.send.bind("change mood brave")) and link.sent.size() == before, "a waiting button sends nothing")
	check(sink.send("north") and sink.send("flee") and link.sent.size() == before + 2, "steps, flee and typed lines go while a button waits")
	for row: Array in [["done", {"ground": "words"}, O.DONE], ["refused", {"answer": ["No."]}, O.REFUSED],
			["dropped", {"reason": "never left"}, O.DROPPED], ["unclear", {"reason": "no answer"}, O.UNCLEAR]]:
		tell(press_of(button), str(row[0]), row[1] as Dictionary)
		check(not button.disabled and not foot_shown(button) and mark_of(button).visible and mark_of(button).outcome == int(row[2]),
			"%s frees the button and shows its mark" % row[0])
		CommandButton.send(button, sink.send.bind("change mood brave"))
		check(button.disabled and not mark_of(button).visible, "the next press takes the mark off")
	tell(press_of(button), "done", {"ground": "order"})
	check(not button.disabled and not mark_of(button).visible, "answered by order: free, no mark")
	CommandButton.send(button, sink.send.bind("ride"))
	tell(press_of(button), "unclear", {"reason": "no answer"})
	tell(press_of(button), "done", {"ground": "words"})
	check(mark_of(button).outcome == O.DONE, "a late answer changes the mark")
	CommandButton.send(button, sink.send.bind("ride"))
	link.close()
	check(not button.disabled and mark_of(button).outcome == O.UNCLEAR, "a link that drops frees the button")
	var bar_press: CommandPress = press_of(button)
	check(not CommandButton.words_above(bar_press).is_empty(), "a bar's unclear end is said above the bars")
	bar_press.window_open = func() -> bool: return true
	check(CommandButton.words_above(bar_press).is_empty(), "an open window says its own")
	bar_press.window_open = func() -> bool: return false
	check(not CommandButton.words_above(bar_press).is_empty(), "a closed window's end is said above the bars")
	button.free()
	other.free()

func check_marks() -> void:
	var mark := CommandMark.new()
	root.add_child(mark)
	for outcome: O in [O.DONE, O.REFUSED, O.DROPPED, O.UNCLEAR] as Array[O]:
		mark.show_outcome(outcome)
		check(mark.visible and not mark.strokes().is_empty(), "outcome %d has a mark" % outcome)
		for stroke: PackedVector2Array in mark.strokes():
			for point: Vector2 in stroke:
				check(point.distance_to(Vector2(CommandMark.VIEW, CommandMark.VIEW) * 0.5) < CommandMark.RADIUS,
					"outcome %d is drawn inside its disc: %s" % [outcome, point])
	for outcome: O in [O.FREE, O.WAITING] as Array[O]:
		mark.show_outcome(outcome)
		check(not mark.visible, "outcome %d has none" % outcome)
	var tokens: Dictionary = {}
	for token: StringName in CommandMark.TOKENS.values():
		tokens[token] = true
	check(tokens.size() == 4 and CommandMark.TOKENS[O.REFUSED] == &"danger", "each mark has its own colour token")
	mark.free()
	for wide: float in [40.0, 160.0] as Array[float]:
		var button: Button = made_button()
		var corner: CommandMark = mark_of(button)
		button.size = Vector2(wide, 34.0)
		check(corner.get_rect().has_point(Vector2(button.size.x, 0.0)) and corner.size.is_equal_approx(Vector2(CommandMark.SIDE, CommandMark.SIDE))
			and corner.z_index > button.z_index, "the mark sits on the button's corner, over its neighbours: %s of %s" % [corner.get_rect(), button.size])
		button.free()

func check_receipts() -> void:
	open_link()
	var receipt := ActionReceipt.new()
	var go: Button = made_button()
	root.add_child(receipt)
	receipt.guard([go] as Array[Control])
	var command: CommandPress = press("give bread sam")
	receipt.follow(command, "Giving bread to Sam…", "Gave bread to Sam.")
	check(receipt.is_pending() and go.disabled and foot_shown(go) and not receipt.mark.visible, "a receipt waits with its press")
	tell(command, "unclear", {"reason": "no answer"})
	check(receipt.state == ActionReceipt.UNCLEAR and not go.disabled and not foot_shown(go) and receipt.mark.outcome == O.UNCLEAR, "unclear stays, with its mark")
	tell(command, "done", {"ground": "words"})
	check(receipt.state == ActionReceipt.DONE and receipt.text == "Gave bread to Sam." and receipt.mark.outcome == O.DONE, "and becomes done")
	receipt.dropped("Not sent: the connection is closed.")
	check(receipt.mark.outcome == O.DROPPED and receipt.theme_type_variation == &"HudDim", "dropped is grey")
	receipt.free()
	go.free()

func check_toggle_twice() -> void:
	open_link()
	var letters := ModeLetters.new()
	root.add_child(letters)
	letters.send = sink.send
	letters.press("S")
	letters.press("S")
	check(link.sent.count("sneak") == 1, "a mode letter pressed twice while MUME is slow goes once: %s" % [link.sent])
	link.feed([ProtocolFrames.char_vitals({"sneak": true})])
	check(letters.waiting("S"), "the letter waits for its own answer")
	tell(press_of(letters.buttons["S"] as Button), "unclear", {"reason": "no answer"})
	check(not letters.waiting("S") and mark_of(letters.buttons["S"] as Button).visible, "an unanswered toggle says so on the letter")
	letters.free()

func check_other_rescue() -> void:
	open_link()
	var bar := TargetBar.new()
	root.add_child(bar)
	bar.gate = SessionGate.playing_when(func() -> bool: return true)
	bar.send = sink.send
	bar.request_rescue("sam")
	check(bar.waiting("rescue") and not bar.waiting("assist"), "Rescue waits, Assist does not")
	link.feed([ProtocolFrames.combat_event("rescue", "Pip heroically rescues Bob!", {"actor": "Pip", "target": "Bob"})])
	link.feed([ProtocolFrames.command_state("t-1", "done", {"text": "rescue bob", "ground": "words"})])
	check(bar.waiting("rescue"), "someone else's rescue does not free the button")
	tell(press_of(bar.rescue_button()), "refused", {"answer": ["You can't do that."]})
	check(not bar.waiting("rescue"), "its own answer does")
	bar.free()

func check_light_presses() -> void:
	open_link()
	var hit: Button = made_button("Hit")
	for time: int in range(2):
		check(CommandButton.send(hit, sink.send.bind("hit orc"), CommandButton.Look.LIGHT), "Hit always goes")
	check(link.sent.count("hit orc") == 2 and not hit.disabled and foot_shown(hit), "a light press shows the foot line and locks nothing")
	tell(press_of(hit), "done", {"ground": "words"})
	check(not foot_shown(hit) and not mark_of(hit).visible, "a light press that worked has no mark")
	CommandButton.send(hit, sink.send.bind("hit orc"), CommandButton.Look.LIGHT)
	tell(press_of(hit), "refused", {"answer": ["They aren't here."]})
	check(mark_of(hit).outcome == O.REFUSED, "a light press that failed has one")
	hit.free()

func check_operations() -> void:
	open_link()
	var operations := InventoryOperations.new()
	var heard: Array[String] = []
	operations.completed.connect(func(status: String, _message: String) -> void: heard.append(status))
	operations.command_requested.connect(func(command: String) -> void:
		operations.follow(CommandPress.during(sink.send.bind(command), "inventory"), func() -> bool: return true))
	operations.start([func() -> Dictionary: return {"command": "get bread"}])
	check(operations.active, "a move waits for its own line")
	link.feed([ProtocolFrames.command_state(operations.bridge_id, "unclear", {"reason": "no answer"})])
	check(heard == ["unknown"], "and ends by the core's word: %s" % [heard])

func check_trade() -> void:
	open_link()
	var trade := TradeState.new()
	root.add_child(trade)
	trade.sink = sink
	trade.listen(link)
	link.feed([ProtocolFrames.session_state()])
	var id: String = trade.request("shop.buy", {"number": 3})
	var line: Dictionary = {"text": "buy 3", "costs": true, "operation": {"id": id, "action": "shop.buy", "step": 1, "steps": 1}}
	link.feed([ProtocolFrames.command_state(id + "#1", "sent", line)])
	check(trade.busy() and TradeState.lines_open(trade.operation(id)), "a purchase is followed by its request")
	link.feed([ProtocolFrames.command_state(id + "#1", "unclear", line.merged({"reason": "no answer"}))])
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, {"id": id, "action": "shop.buy", "status": "stopped", "step": 1, "steps": 1,
		"reason": "no clear answer", "unanswered": true}]])
	check(not trade.busy() and trade.buy_unclear({"number": 3}) and not trade.buy_unclear({"number": 4}), "unclear: this piece reads Buy again")
	link.feed([ProtocolFrames.command_state(id + "#1", "done", line.merged({"ground": "words", "answer": ["You now have a helmet."]}))])
	check(str(trade.operation(id)["status"]) == "done" and not trade.buy_unclear({}), "a late answer settles the purchase")
	trade.free()

func open_trade() -> TradeState:
	open_link()
	var trade := TradeState.new()
	root.add_child(trade)
	trade.sink = sink
	trade.listen(link)
	link.feed([ProtocolFrames.session_state()])
	return trade

func tell_step(id: String, action: String, step: int, state: String, fields: Dictionary = {}) -> void:
	link.feed([ProtocolFrames.command_state("%s#%d" % [id, step], state,
		{"text": action, "costs": true, "operation": {"id": id, "action": action, "step": step}}.merged(fields))])

func end_trade(id: String, action: String, status: String, fields: Dictionary = {}) -> void:
	link.feed([[Protocol.MMAPPER_TRADE_OPERATION, {"id": id, "action": action, "status": status, "step": 1, "steps": 1}.merged(fields, true)]])

func check_trade_doubts() -> void:
	var trade: TradeState = open_trade()
	for late: String in ["done", "refused"]:
		var mend: String = trade.request("shop.mend", {"item": "helm"})
		tell_step(mend, "shop.mend", 1, "unclear", {"reason": "unknown answer", "answer": ["I can't mend that."]})
		end_trade(mend, "shop.mend", "done")
		var op: Dictionary = trade.operation(mend)
		check(TradeState.may_have_gone_through(op) and TradeState.unclear_words(op).begins_with("No clear answer."), "unknown words of the keeper are no green mend")
		tell_step(mend, "shop.mend", 1, late, {"ground": "words", "answer": ["The words."]})
		check(str(op["status"]) == late and not TradeState.may_have_gone_through(op), "until the line itself is %s: %s" % [late, op["status"]])
	var plain: String = trade.request("shop.mend", {"item": "helm"})
	tell_step(plain, "shop.mend", 1, "done", {"ground": "words"})
	end_trade(plain, "shop.mend", "done")
	check(not TradeState.may_have_gone_through(trade.operation(plain)), "a mend the keeper priced is done")

	var retire: String = trade.request("inn.retire")
	tell_step(retire, "inn.retire", 1, "refused", {"reason": "asks to repeat"})
	tell_step(retire, "inn.retire", 2, "unclear", {"reason": "no answer"})
	end_trade(retire, "inn.retire", "stopped", {"step": 2, "steps": 2, "reason": "no clear answer", "unanswered": true})
	tell_step(retire, "inn.retire", 2, "done", {"ground": "state"})
	check(str(trade.operation(retire)["status"]) == "done" and not TradeState.mume_refused(trade.operation(retire)),
		"the first retire only asks to repeat, it refuses nothing: %s" % trade.operation(retire)["status"])

	var buy: String = trade.request("shop.buy", {"number": 3})
	tell_step(buy, "shop.buy", 1, "unclear", {"reason": "no answer"})
	end_trade(buy, "shop.buy", "stopped", {"reason": "no clear answer", "unanswered": true})
	var again: String = trade.request("shop.buy", {"number": 3})
	tell_step(again, "shop.buy", 1, "dropped", {"reason": "cancelled"})
	end_trade(again, "shop.buy", "cancelled", {"unanswered": false})
	check(trade.buy_unclear({"number": 3}), "a second purchase that never left settles nothing about the first")

	var mended: String = trade.request("shop.mend", {"item": "helm"})
	tell_step(mended, "shop.mend", 1, "unclear", {"reason": "unknown answer", "answer": ["One."]})
	end_trade(mended, "shop.mend", "done")
	var said: Array[int] = [0]
	var count := func(_op: Dictionary) -> void: said[0] += 1
	trade.operation_changed.connect(count)
	tell_step(mended, "shop.mend", 1, "unclear", {"reason": "unknown answer", "answer": ["One.", "Two."]})
	var repeated: int = said[0]
	tell_step(mended, "shop.mend", 1, "done", {"ground": "words"})
	check(repeated == 0 and said[0] == 1, "more words of an unclear mend are not said again, its correction is: %d, %d" % [repeated, said[0]])
	trade.operation_changed.disconnect(count)

	var refused: String = trade.request("inn.retire")
	tell_step(refused, "inn.retire", 1, "refused", {"reason": "asks to repeat"})
	tell_step(refused, "inn.retire", 2, "refused", {"answer": ["You cannot retire here."]})
	end_trade(refused, "inn.retire", "stopped", {"step": 2, "steps": 2, "reason": "refused", "text": ["You cannot retire here."], "unanswered": false})
	var turned: Dictionary = trade.operation(refused)
	check(TradeState.partial_words(turned).is_empty() and TradeState.mume_refused(turned) and TradeState.why(turned) == "You cannot retire here.",
		"a retire refused at its second step is refused, with MUME's words, nothing went: %s" % TradeState.partial_words(turned))
	trade.free()

func check_ended_once() -> void:
	open_link()
	var heard: Array[int] = []
	CommandStates.of(link).ended.connect(func(press: CommandPress) -> void: heard.append(press.outcome()))
	var button: Button = made_button()
	CommandButton.send(button, sink.send.bind("bash"))
	var told: Array[int] = []
	CommandButton.joined(button).ended.connect(func(press: CommandPress) -> void: told.append(press.outcome()))
	var command: CommandPress = press_of(button)
	tell(command, "unclear", {"reason": "unknown answer", "answer": ["One."]})
	tell(command, "unclear", {"reason": "unknown answer", "answer": ["One.", "Two."]})
	check(heard == [O.UNCLEAR] and told == [O.UNCLEAR], "more words of an unclear answer are not said again: %s, %s" % [heard, told])
	tell(command, "done", {"ground": "words"})
	check(heard == [O.UNCLEAR, O.DONE] and told == [O.UNCLEAR, O.DONE], "its correction is: %s, %s" % [heard, told])
	button.free()

func check_window_of_the_outer_press() -> void:
	open_link()
	var open: Array[bool] = [true]
	var inner: Array[CommandPress] = []
	var outer: CommandPress = CommandPress.during(func() -> void: inner.append(press("get sword")))
	outer.window_open = func() -> bool: return open[0]
	tell(inner[0], "refused", {"answer": ["You can't."]})
	check(inner[0].shown_beside() and CommandButton.words_above(inner[0]).is_empty(), "what the window says is not said above the bars too")
	open[0] = false
	check(CommandButton.words_above(inner[0]) == "You can't.", "with the window closed it is: %s" % CommandButton.words_above(inner[0]))

func check_reads() -> void:
	var read: CommandPress = CommandPress.of_read("stat")
	check(read.waits() and read.text() == "stat", "a quiet read waits for its own reply")
	read.reply({"status": "refused", "reason": "a fight is on"})
	check(read.outcome() == O.DROPPED and read.words() == "Not sent: a fight is on.", "a read that never went says its true reason: %s" % read.words())
	read = CommandPress.of_read("info")
	read.reply({"status": "timeout"})
	check(read.outcome() == O.UNCLEAR and not read.words().contains("failed"), "a read without an answer is unclear: %s" % read.words())
	read = CommandPress.of_read("info")
	read.reply({"status": "done", "lines": ["OB: 60"]})
	check(read.outcome() == O.DONE, "a read that came is done")

func question(queries: DialogQueries, command: String) -> DialogQuery:
	var meta: Dictionary = DialogQueries.classify_command(command)
	return queries.build_query(str(meta["kind"]), command, {"args": str(meta["args"]), "window_id": "test", "page_id": str(meta["page_id"])})

func check_queue() -> void:
	open_link()
	var busy: Array[bool] = [true]
	var clock: Array[float] = [100.0]
	var queries := DialogQueries.new()
	root.add_child(queries)
	queries.clock = func() -> float: return clock[0]
	queries.terminal_busy_source = func() -> bool: return busy[0]
	queries.terminal_dispatcher = func(query: DialogQuery) -> bool: return sink.send_dialog_query(query, false)
	var button: Button = made_button()
	CommandButton.send(button, raise_question.bind(queries, "who"))
	check(CommandButton.awaits(button) and link.sent.is_empty(), "a question held behind another waits with its button")
	busy[0] = false
	queries.pump_deferred()
	check(link.sent == ["who"] and CommandButton.awaits(button) and press_of(button).lines.size() == 1, "sent at last, the button follows the line that went")
	tell(press_of(button), "done", {"ground": "words"})
	check(not CommandButton.awaits(button) and press_of(button).outcome() == O.DONE, "and is free with its answer")
	busy[0] = true
	CommandButton.send(button, raise_question.bind(queries, "quests"))
	clock[0] += DialogQueries.DEFAULT_TIMEOUT_S + 1.0
	queries.tick()
	check(not CommandButton.awaits(button) and press_of(button).words() == "Not sent: MUME has not answered the last question yet.",
		"one that never left says so: %s" % press_of(button).words())
	CommandButton.send(button, raise_question.bind(queries, "achievements"))
	queries.cancel_window("test")
	check(press_of(button).words() == "Not sent: cancelled.", "nor one taken back: %s" % press_of(button).words())
	CommandButton.send(button, raise_question.bind(queries, "where"))
	queries.reset_session()
	check(press_of(button).outcome() == O.DROPPED, "nor one the session's end took")
	queries.request(question(queries, "who"))
	check(queries.deferred_queries().size() == 1 and queries.deferred_queries()[0].queued_press == null, "a question nobody pressed for holds no button")
	button.free()
	queries.free()
	await settle(1)

func check_field() -> void:
	open_link()
	var window := SkillIntelWindow.new()
	root.add_child(window)
	window.command_requested.connect(func(command: String) -> void: sink.send(command))
	window.bind(null)
	window.visible = true
	window.show_tab("scout")
	var north: Button = window.scout_buttons["north"]
	north.pressed.emit()
	check(link.sent == ["scout north"] and CommandButton.awaits(north) and north.disabled and not window.scout_buttons["east"].disabled,
		"Scout north waits alone")
	tell(press_of(north), "refused", {"answer": ["You are too tired."]})
	check(not north.disabled and mark_of(north).visible and window.shell.status_label.text == "You are too tired.", "refused: the mark, and MUME's words in the foot")
	window.show_tab("locate")
	check(window.shell.status_label.text != "You are too tired.", "another tab forgets them")
	check(window.locate_object_button.disabled, "Locate object wants a name")
	window.locate_name.text = "ring"
	window.field_page.sync_locate()
	window.locate_object_button.pressed.emit()
	window.field_page.sync_locate()
	check(link.sent.back() == "cast 'locate' ring" and window.locate_object_button.disabled and not window.locate_life_button.disabled, "Locate object waits alone")
	window.locate_name.text = ""
	window.field_page.sync_locate()
	tell(press_of(window.locate_object_button), "done", {"ground": "words"})
	check(window.locate_object_button.disabled and not CommandButton.awaits(window.locate_object_button), "answered, it wants a name again")
	window.show_tab("track")
	window.track_room_button.pressed.emit()
	check(CommandButton.awaits(window.track_room_button), "Track room waits")
	link.set_state("disconnected")
	check(not CommandButton.awaits(window.track_room_button) and not window.track_room_button.disabled, "a dropped link frees it")
	window.free()
	await settle(1)

func check_skills() -> void:
	var known := KnownSkills.new()
	known.asked = CommandPress.of_read(KnownSkills.REQUEST)
	check(known.outstanding(), "a read of the skills is waited for")
	known.on_read({"status": "refused", "reason": "busy"})
	check(not known.outstanding() and known.asked.outcome() == O.DROPPED, "its own reply ends it")
	known.asked = CommandPress.of_read(KnownSkills.REQUEST)
	known.take_table({"rows": []})
	check(known.asked.outcome() == O.DONE, "and so does its table")
	known.free()

func raise_question(queries: DialogQueries, command: String) -> void:
	queries.request(question(queries, command))
