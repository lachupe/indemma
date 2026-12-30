# tier: fast
extends "res://tests/test_support.gd"

# Log off (TODO 11.10 / 11.8, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene with no map and a
# link that says it is attached and driving and records lines, packages and being closed.
#
#   - Character > Log off… is there, and only while a character is in the game;
#   - at an inn: the innkeeper's offer is asked (MMapper's inn.offer) and shown in MUME's words, the day's price and
#     how long the money lasts (the live capture of 2026-10-03's offer); Rent asks inn.rent; nothing is typed;
#   - elsewhere: Drop the link closes the link; Quit is confirmed twice, with the warning that it drops all
#     equipment, and only then is `quit` sent; Cancel at any step sends nothing;
#   - an innkeeper that does not answer: the other ways are offered.
#
#   ./run.sh --headless --script tests/log_off_smoke.gd

var failed: bool = false
var app: Node3D
var link: OfflineLink
var log_off: LogOffController
var dialog: LogOffDialog
## Seconds added to the session gate clock (quiet()): asking the innkeeper is an automatic command, which waits for a
## known room and five quiet seconds (FIX.714, SessionGate.auto_wait()).
var skipped: Array[float] = [0.0]

func _initialize() -> void:
	call_deferred("run")

func in_game() -> void:
	link.attached = true
	link.set_state("connected")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "trade": 1}]])
	link.feed([["Char.Name", {"name": "Idwar"}]])
	# The room and its people known and the vitals come: the gate opens once the room has been quiet (FIX.714).
	link.feed([[Protocol.CHAR_VITALS, {"hp": 100, "maxhp": 100}], [Protocol.ROOM_INFO, {"id": 100, "name": "A street"}],
		[Protocol.ROOM_CHARS_SET, []]])
	app.contexts.session.gate.clock = func() -> float: return float(Time.get_ticks_msec()) / 1000.0 + skipped[0]
	# No MUME prompts here: every command counts as answered, as in tests/finds_share_smoke.gd.
	app.contexts.session.gate.answered_source = func() -> bool: return true
	await settle()

## Lets the session be quiet long enough for an automatic command (FIX.714), as in play before the player logs off.
func quiet() -> void:
	skipped[0] += 10.0

## The lines sent but the client's own quiet reads (the level request's `info MMXP ...` at the first room).
func typed() -> Array:
	return link.sent.filter(func(line: String) -> bool: return not line.begins_with("info MMXP"))

func requests(action: String) -> Array:
	var found: Array = []
	for entry: Array in link.packages:
		if entry[1] is Dictionary and str((entry[1] as Dictionary).get("action", "")) == action:
			found.append(entry[1])
	return found

func trade_says(id: String, action: String, status: String, reason: String = "", text: Array = [], more: Dictionary = {}) -> void:
	var op: Dictionary = {"id": id, "action": action, "status": status, "step": 1, "steps": 1, "reason": reason, "text": text}
	op.merge(more, true)
	link.feed([["MMapper.Trade.Operation", op]])
	await settle()

func offer_shown() -> void:
	quiet()
	log_off.open()
	await settle()
	if dialog.step == "asking":
		var id: String = str((requests("inn.offer").back() as Dictionary)["id"])
		link.feed([["MMapper.Inn.Offer", {"keeper": "The innkeeper", "perDayCopper": 27, "perDayText": "27 copper pennies"}]])
		await trade_says(id, "inn.offer", "done")
	check(dialog.visible and dialog.step == "offer", "the offer stands before the rent: '%s' '%s'" % [dialog.step, dialog.text.text])

func rent_asked() -> String:
	await offer_shown()
	var before: int = requests("inn.rent").size()
	dialog.rent_button.pressed.emit()
	await settle()
	var asked: Array = requests("inn.rent")
	check(asked.size() == before + 1 and dialog.step == "renting", "one rent is asked: '%s' '%s'" % [dialog.step, dialog.text.text])
	return str((asked.back() as Dictionary)["id"]) if asked.size() > before else ""

func check_rent_ended(ending: String, words: String, in_game_words: String = "If your character is still in the game") -> void:
	check(dialog.visible and dialog.step == "elsewhere" and dialog.text.text == words and in_game_words in dialog.detail.text
		and not "No inn here" in dialog.detail.text and dialog.drop_button.visible and dialog.cancel_button.visible,
		"a rent %s leaves Renting and says so: '%s' '%s' '%s'" % [ending, dialog.step, dialog.text.text, dialog.detail.text])
	dialog.cancel_button.pressed.emit()
	await settle()

func rent_given_up(unclear: String) -> String:
	var trade: TradeState = log_off.trade_state()
	var id: String = await rent_asked()
	trade.operation(id)["heard_at"] = trade.now() - TradeState.COSTLY_ANSWER_S - 1.0
	trade.expire()
	await settle()
	check(dialog.step == "elsewhere" and dialog.text.text == unclear, "a rent never answered is given up: '%s' '%s'" % [dialog.step, dialog.text.text])
	return id

func rent_endings() -> void:
	var trade: TradeState = log_off.trade_state()
	var unclear: String = "No clear answer. You may have rented. Check whether you are still in the game."
	var in_game: String = "Your character is still in the game"
	await trade_says(await rent_asked(), "inn.rent", "refused", "busy", [], {"step": 0, "unanswered": false})
	await check_rent_ended("refused by MMapper", "The rent was refused: busy.")
	await trade_says(await rent_asked(), "inn.rent", "refused", "not in the game", [], {"step": 0, "unanswered": false})
	await check_rent_ended("refused away from the game", "The rent was refused: not in the game.")
	await trade_says(await rent_asked(), "inn.rent", "failed", "timeout", [], {"unanswered": false})
	await check_rent_ended("never sent", "The rent failed: not sent to MUME.", in_game)
	await trade_says(await rent_asked(), "inn.rent", "refused", "refused", ["You can't rent here."], {"unanswered": false})
	await check_rent_ended("refused by MUME", "The rent was refused: You can't rent here.", in_game)
	await trade_says(await rent_asked(), "inn.rent", "stopped", "no clear answer", ["A dwarf has arrived."], {"unanswered": true})
	await check_rent_ended("without a clear answer", unclear)
	await trade_says(await rent_asked(), "inn.rent", "cancelled", "cancelled", [], {"unanswered": true})
	await check_rent_ended("cancelled", unclear)
	await trade_says(await rent_asked(), "inn.rent", "stopped", "player input", ["You are hungry."], {"unanswered": true})
	await check_rent_ended("stopped", unclear)
	await trade_says(await rent_asked(), "inn.rent", "failed", "not rented", ["A dwarf has arrived."])
	await check_rent_ended("failed by an older core", unclear)

	await rent_given_up(unclear)
	await check_rent_ended("never answered", unclear)
	var late: String = await rent_given_up(unclear)
	await trade_says(late, "inn.rent", "refused", "refused", ["You can't rent here."], {"unanswered": false})
	await check_rent_ended("refused after it was given up", "The rent was refused: You can't rent here.", in_game)
	late = await rent_given_up(unclear)
	await trade_says(late, "inn.rent", "done", "", [], {"unanswered": false})
	check(not dialog.visible, "a rent that is done after it was given up closes the dialog")
	late = await rent_given_up(unclear)
	dialog.clock_ms = func() -> int: return 0
	dialog.quit_button.pressed.emit()
	await trade_says(late, "inn.rent", "refused", "refused", ["You can't rent here."], {"unanswered": false})
	check(dialog.visible and dialog.step == "quit1", "a late end does not take the quit warning away: '%s'" % dialog.step)
	dialog.cancel_button.pressed.emit()
	await settle()

	await offer_shown()
	var cancel_at_once: Callable = func(op: Dictionary) -> void:
		if str(op.get("action", "")) == "inn.rent" and str(op.get("status", "")) == "sent":
			trade.cancel(str(op["id"]))
	trade.operation_changed.connect(cancel_at_once)
	dialog.rent_button.pressed.emit()
	trade.operation_changed.disconnect(cancel_at_once)
	await settle()
	await check_rent_ended("ended while it is asked", unclear)

	await offer_shown()
	link.attached = false
	dialog.rent_button.pressed.emit()
	link.attached = true
	await settle()
	await check_rent_ended("refused here", "Renting could not be asked: Not connected to MMapper.", in_game)

	var rent_id: String = await rent_asked()
	await trade_says("another-1", "shop.list", "refused", "busy")
	await trade_says(str((requests("inn.offer").back() as Dictionary)["id"]), "inn.offer", "failed", "timeout")
	log_off.open()
	check(dialog.visible and dialog.step == "renting", "another answer, a late one to the offer and Log off again leave Renting: '%s'" % dialog.text.text)
	await trade_says(rent_id, "inn.rent", "running")
	check(dialog.visible and dialog.step == "renting", "a rent under way stays on Renting")
	await trade_says(rent_id, "inn.rent", "done")
	check(not dialog.visible, "a rent that is done closes the dialog")

	var left: String = await rent_asked()
	dialog.cancel_button.pressed.emit()
	await offer_shown()
	await trade_says(left, "inn.rent", "failed", "timeout")
	check(dialog.visible and dialog.step == "offer", "the end of a rent whose dialog was cancelled changes nothing: '%s'" % dialog.text.text)
	dialog.cancel_button.pressed.emit()
	await settle()

func offer_left_behind() -> void:
	var trade: TradeState = log_off.trade_state()
	var here: String = trade.room
	trade.entered("another room")
	quiet()
	log_off.open()
	await settle()
	check(dialog.step == "asking", "the innkeeper is asked anew: '%s'" % dialog.step)
	await trade_says(str((requests("inn.offer").back() as Dictionary)["id"]), "inn.offer", "done")
	check(dialog.visible and dialog.step == "elsewhere" and dialog.text.text == "The innkeeper's offer no longer holds here.",
		"an answer without an offer for this room does not leave the dialog asking: '%s' '%s'" % [dialog.step, dialog.text.text])
	dialog.cancel_button.pressed.emit()
	await settle()
	trade.entered(here)

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	log_off = app.start_controller.log_off
	dialog = log_off.dialog
	check(log_off != null and dialog != null, "the log off is set up")
	var registry: MenuRegistry = app.hud.menu.registry
	check(registry.has(&"character.log_off") and registry.find(&"character.log_off").path == "Game", "Log off… is in the game menu (FEAT.59)")
	check(not log_off.can_log_off(), "no Log off while no character is in the game")
	await in_game()
	check(log_off.can_log_off(), "Log off once a character is in the game")

	# -- At an inn --
	log_off.inn_override = true
	quiet()
	log_off.open()
	await settle()
	check(dialog.visible and dialog.step == "asking", "at an inn the innkeeper is asked first")
	var offers: Array = requests("inn.offer")
	check(offers.size() == 1, "MMapper is asked for inn.offer: %s" % [link.packages])
	link.feed([["MMapper.Inn.Offer", {"keeper": "The innkeeper", "lastsText": "You have enough money for five months.",
		"perDayCopper": 27, "perDayText": "27 copper pennies", "said": "It will cost you 27 copper pennies per day.",
		"text": "The innkeeper tells you 'It will cost you 27 copper pennies per day.'\nYou have enough money for five months."}]])
	await settle()
	check(dialog.step == "offer" and dialog.text.text == "It will cost you 27 copper pennies per day."
		and dialog.detail.text == "You have enough money for five months.", "the offer in MUME's words: '%s' '%s'" % [dialog.text.text, dialog.detail.text])
	check(dialog.rent_button.visible and not dialog.rent_button.disabled, "Rent is offered")
	link.feed([["MMapper.Trade.Operation", {"id": str((offers[0] as Dictionary)["id"]), "action": "inn.offer", "status": "done"}]])
	await settle()
	dialog.rent_button.pressed.emit()
	await settle()
	check(requests("inn.rent").size() == 1 and dialog.step == "renting", "Rent asks inn.rent")
	check(typed().is_empty(), "nothing is typed: %s" % [link.sent])
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "rented", "echo": true, "trade": 1}]])
	await settle()
	check(not dialog.visible, "rented: the dialog goes")
	# At the menu after a rent the character select comes up and asks MUME for the account's `list` (FIX.145,
	# 7197e459c): the client's own read, sent by the account screen, not by the log off. Taken off here, once, so
	# that the checks below still hold that the log off types nothing but `quit`.
	check(link.sent.count("list") == 1, "the character select asks for its list after the rent: %s" % [link.sent])
	link.sent.erase("list")

	# -- The innkeeper does not answer --
	await in_game()
	link.packages.clear()
	quiet()
	log_off.open()
	await settle()
	var asked: Array = requests("inn.offer")
	if not asked.is_empty():
		link.feed([["MMapper.Trade.Operation", {"id": str((asked[0] as Dictionary)["id"]), "action": "inn.offer", "status": "refused", "reason": "no-keeper"}]])
		await settle()
	check(dialog.step == "elsewhere" and "did not answer" in dialog.text.text and dialog.drop_button.visible,
		"no answer: the other ways: '%s'" % dialog.text.text)
	dialog.cancel_button.pressed.emit()
	await settle()

	await rent_endings()
	await offer_left_behind()

	# -- Elsewhere: Quit, twice --
	log_off.inn_override = false
	quiet()
	log_off.open()
	await settle()
	check(dialog.visible and dialog.step == "elsewhere" and dialog.drop_button.visible and dialog.quit_button.visible
		and not dialog.rent_button.visible and dialog.drop_button.text == "Disconnect from MUME" and dialog.quit_button.text == "Quit and drop equipment…",
		"elsewhere: Disconnect from MUME or Quit and drop equipment, named for their outcomes (FEAT.436)")
	check(dialog.text.text.contains("can still be attacked") and dialog.drop_button.get_index() < dialog.cancel_button.get_index()
		and dialog.cancel_button.has_focus(), "Disconnect says the character stays and can be attacked; Cancel is the default, right of it (FIX.772 LO1)")
	var now: Array[int] = [100000]
	dialog.clock_ms = func() -> int: return now[0]
	dialog.quit_button.pressed.emit()
	await settle()
	check(dialog.step == "quit1" and "drops all your equipment" in dialog.text.text, "Quit warns first: '%s'" % dialog.text.text)
	dialog.quit_button.pressed.emit()
	check(dialog.step == "quit1" and dialog.cancel_button.has_focus(), "a second press at once does nothing, and Cancel has the keyboard (FIX.776 LO2)")
	now[0] += 500
	check(typed().is_empty(), "and sends nothing yet")
	dialog.quit_button.pressed.emit()
	await settle()
	check(dialog.step == "quit2" and typed().is_empty() and dialog.quit_button.text == "Quit, leaving everything", "asked a second time, nothing sent yet")
	dialog.cancel_button.pressed.emit()
	await settle()
	check(not dialog.visible and typed().is_empty(), "Cancel at the second ask sends nothing")
	quiet()
	log_off.open()
	await settle()
	for press: int in 3:
		now[0] += 500
		dialog.quit_button.pressed.emit()
	await settle()
	check(typed() == ["quit"] and not dialog.visible, "confirmed twice: `quit` goes: %s" % [link.sent])

	link.sent.clear()
	now[0] += 500
	var windows: TradeWindows = app.contexts.ui.trade_windows() as TradeWindows
	windows.open_inn("The innkeeper")
	await settle()
	await snap("MAPEDIT.1773-inn-window")
	await settle()
	windows.inn.quit_button.pressed.emit()
	await settle()
	check(windows.inn.quit_button.text == "Quit now" and not windows.inn.visible and dialog.visible and dialog.step == "quit1"
		and dialog.text.text == LogOffDialog.QUIT_WARNING and typed().is_empty(),
		"the inn's Quit now asks the first confirmation and sends nothing: '%s' %s" % [dialog.step, link.sent])
	await snap("MAPEDIT.1773-after-quit-now")
	dialog.quit_button.pressed.emit()
	check(dialog.step == "quit1", "a double click does not pass the warning")
	dialog.cancel_button.pressed.emit()
	await settle()
	check(typed().is_empty(), "and cancelled, nothing is sent")

	# -- Drop the link --
	link.sent.clear()
	quiet()
	log_off.open()
	await settle()
	dialog.drop_button.pressed.emit()
	await settle()
	check(link.closed_count == 1 and typed().is_empty() and not dialog.visible, "Drop the link closes the link and sends nothing")
	end_test(0)
