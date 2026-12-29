# tier: fast
extends "res://tests/test_support.gd"

# FIX.714: one gate for every command the client sends by itself (SessionGate.auto_wait()). The user, 2026-11-29: "In
# fight, even with mobs, every command in the queue matters. You should not interfere." Checked:
#   - the gate: shut while a fight is in the room, however long; after it, and after the player's last command, shut
#     until that command is answered and QUIET_SECONDS have passed (4 s shut, 6 s open); a player command in the wait
#     starts it again; at login shut until the character's vitals and the room's people are known; never below 4 s;
#   - CommandSink: send_auto() refused while the gate is shut and nothing noted; the player's send() always goes and
#     starts the quiet again;
#   - QuietRead: logging in mid-fight, the login's stat and prac are held, not sent, and go once the fight is over and
#     the room quiet; a dropped source's read (the inventory's) is not kept; a read the player pressed for goes in a fight;
#     a held read waiting in the queue when a fight starts waits again.
# Synthetic: an offline link fed by hand, a clock the test moves. No map, no MUME, no MMapper.
#
#   ./run.sh --headless --script tests/auto_gate_smoke.gd

var failed: bool = false
var link: OfflineLink
var gate: SessionGate
var vitals: CharVitals
var fight: bool = false
var answered: bool = true
var t: float = 100.0
## What went out as quiet reads: [package, payload] each.
var packages: Array = []

const PLAYING: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving", "quiet": 1, "hidden": 1}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	link = OfflineLink.new()
	root.add_child(link)
	link.set_process(false)
	vitals = CharVitals.new()
	root.add_child(vitals)
	gate = SessionGate.new()
	var sink: CommandSink = CommandSink.over(link)
	gate.sink_source = func() -> CommandSink: return sink
	gate.room_fight_source = func() -> Variant: return fight
	gate.vitals_source = func() -> CharVitals: return vitals
	gate.answered_source = func() -> bool: return answered
	gate.clock = func() -> float: return t
	gate.listen(link)
	the_gate()
	the_sink(sink)
	the_reads()
	await the_question()
	vitals.queue_free()
	link.queue_free()
	if not failed:
		print("PASS: automatic commands wait for no fight, no open question, a known room and five quiet seconds; the player's never wait")
	end_test(1 if failed else 0)

const ASKED: String = "question open"

var app: MapExplorer
var wire: OfflineLink
var dialogs: TextDialogs
var inventory: Node
var at: float = 1000.0
var question_id: int = 0

func question(open: bool) -> void:
	if open:
		question_id += 1
	wire.feed([["MMapper.Question.State", {"open": true, "id": question_id, "text": "Are you sure?", "choices": ["yes", "no"]} if open
		else {"open": false, "id": question_id}]])

func enter(extra: Dictionary = {}) -> void:
	wire.feed([["MMapper.Session.State", PLAYING.merged({"game": "menu", "quiet": 0, "trade": 1}, true)]])
	wire.feed([["MMapper.Session.State", PLAYING.merged({"quiet": 0, "trade": 1}.merged(extra, true), true)]])
	wire.feed([ProtocolFrames.char_vitals({"hp": 70, "maxhp": 100, "position": "standing"})])
	wire.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}], [Protocol.ROOM_CHARS_SET, []]])
	app.remote_echo = true

func out() -> int:
	return wire.sent.size() + wire.packages.filter(func(one: Array) -> bool:
		return one[0] in ["MMapper.Trade.Request", "MMapper.Input.Quiet"]).size()

func ready() -> void:
	dialogs.forget()
	dialogs.open_intel("who")
	app.readers.text_reader.forget()
	app.readers.skill_intel.forget()
	app.readers.char_items.forget()
	at += 10.0

func senders() -> Dictionary[String, Callable]:
	var engine: CommandEngine = app.commands.engine
	var trade: TradeState = app.trade_windows.state
	var coins: CoinLoot = app.ground_loot.coins
	return {
		"the coin look": func() -> void:
			coins.looking = false
			app.ground_loot.try_coins(),
		"the coin get": func() -> void:
			coins.looking = true
			coins.command = "get all.coins"
			app.ground_loot.try_coins(),
		"the news": func() -> void: app.readers.text_reader.unread_sync_needed.emit("news"),
		"the people window": func() -> void: dialogs.refresh_people(),
		"the carried listing": func() -> void: app.readers.char_items.ask_carried(),
		"the collector": func() -> void: app.collector.send_look({"kind": "object", "word": "orc"}, "look orc"),
		"the inventory window": func() -> void: inventory.read("inventory"),
		"an action": func() -> void: engine.run_rule("action test", "flee", {}),
		"a timer": func() -> void: engine.run_timer("timer test", "stand", {}),
		"a script": func() -> void: engine.as_rule("script test", func() -> void: app.session_controller.sink.send("bow")),
		"a shop listing": func() -> void:
			trade.request("shop.list", {}, AutoCommands.SOURCE_SHOP, "list")
			trade.send_owed(),
		"an inn offer of the client's own": func() -> void: trade.request("inn.offer", {}, AutoCommands.SOURCE_INN, "offer"),
		"the account list": func() -> void:
			var screen: Node = app.contexts.ui.account_screen()
			screen.list_sent = false
			screen.chars = {}
			screen.ask_list(),
	}

func forget_trade() -> void:
	for id: String in app.trade_windows.state.operations.keys():
		app.trade_windows.state.cancel(id)
	app.trade_windows.state.clear()
	app.trade_windows.state.supported = true

func all_send(when: String) -> void:
	var every: Dictionary[String, Callable] = senders()
	for named: String in every:
		forget_trade()
		ready()
		var before: int = out()
		every[named].call()
		await settle(3)
		check(out() > before, "%s: %s goes" % [when, named])

func none_sends(when: String) -> void:
	var every: Dictionary[String, Callable] = senders()
	for named: String in every:
		forget_trade()
		ready()
		var before: int = out()
		every[named].call()
		await settle(3)
		check(out() == before, "%s: %s sends nothing: %s %s" % [when, named, wire.sent.slice(-2), wire.packages.slice(-1)])
	forget_trade()

func presses_go(when: String) -> void:
	forget_trade()
	ready()
	var before: int = wire.sent.size()
	app.contexts.commands.send_to_mume("look")
	app.commands.engine.run_typed("north")
	app.commands.engine.run("flee")
	check(wire.sent.slice(before) == ["look", "north", "flee"], "%s: what the player types and presses goes: %s" % [when, wire.sent.slice(before)])
	var requests: int = out()
	app.trade_windows.state.request("inn.rent")
	check(out() == requests + 1, "%s: a trade button's request goes" % when)
	forget_trade()

func the_question() -> void:
	root.size = Vector2i(1600, 900)
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	wire = OfflineLink.new()
	app.link.free()
	app.link = wire
	root.add_child(app)
	await settle(5)
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature
		var script: Script = feature.get_script()
		if script != null and script.resource_path.get_file() == "inventory.gd":
			inventory = feature
	wire.set_state("connected")
	app.hud.gate.set_in_game(true)
	var session: SessionGate = app.contexts.session.gate
	session.clock = func() -> float: return at
	session.answered_source = func() -> bool: return true
	enter()
	ready()
	check(session.auto_wait().is_empty(), "in the explorer, quiet and known: open: %s" % session.auto_wait())
	await all_send("no question")

	question(true)
	at += 60.0
	check(session.auto_wait() == ASKED and session.read_wait() == ASKED and session.read_wait(true) == ASKED,
		"an open question shuts the gate however long: %s" % session.auto_wait())
	await none_sends("a question open")
	presses_go("a question open")
	dialogs.skill_intel.close()
	await settle(2)
	await key_press(KEY_ESCAPE)
	check(not dialogs.question_card.card.visible, "Escape hides the card")
	at += 60.0
	await none_sends("the card hidden by Escape")
	question(false)
	await all_send("the question closed")

	question(true)
	wire.close()
	await settle(2)
	wire.attached = true
	wire.set_state("connected")
	enter()
	await all_send("after a new connection")

	question(true)
	wire.feed([["MMapper.Session.State", PLAYING.merged({"upstream": "disconnected", "game": "unknown", "quiet": 0}, true)]])
	enter()
	await all_send("after MUME's link went and came")
	await what_waited()

func what_waited() -> void:
	var reader: TextReaderState = app.readers.text_reader
	ready()
	dialogs.open_reader()
	await settle(2)
	wire.sent.clear()
	dialogs.room_reader.pane.load_all_button.button_pressed = true
	var steps: Array = [func() -> Dictionary: return {"command": "open chest"}, func() -> Dictionary: return {"command": "get all chest"}]
	inventory.operations.start(steps, Time.get_ticks_msec())
	check(wire.sent == ["open chest"], "a press's first step goes: %s" % [wire.sent])
	question(true)
	await settle(3)
	check(not dialogs.room_reader.pane.auto_loading, "Load all stops turning pages")
	check(not inventory.operations.active, "the inventory's later steps are dropped")
	reader.silent_sync = true
	reader.pager_changed.emit(true, "", -1, false)
	check(wire.sent == ["open chest"], "nothing leaves a silent pager while asked: %s" % [wire.sent])
	reader.silent_sync = false
	question(false)

	ready()
	wire.sent.clear()
	dialogs.skill_intel.command_requested.emit("who")
	dialogs.skill_intel.command_requested.emit("where")
	check(wire.sent == ["who"], "a second window command waits for the first reply: %s" % [wire.sent])
	wire.sent.clear()
	question(true)
	app.readers.skill_intel.forget()
	await settle(3)
	check(wire.sent.is_empty(), "and is dropped when MUME asks, not sent as the answer: %s" % [wire.sent])
	question(false)

	enter({"quiet": 1})
	var quiet: QuietRead = app.contexts.session.quiet
	ready()
	await create_timer(1.0).timeout
	quiet.queue.clear()
	quiet.held.clear()
	quiet.out = {}
	check(quiet.ask("stat", Callable(), "", "", true) == QuietRead.Way.QUIET and quiet.ask("score", Callable(), "", "", true) == QuietRead.Way.QUIET
		and quiet.queue.size() == 1, "a second read of the player's waits behind the first: %s %s" % [quiet.out.get("text"), quiet.queue.size()])
	question(true)
	check(quiet.queue.is_empty(), "and is dropped when MUME asks")
	var before: int = out()
	quiet.ask("prac", Callable(), AutoCommands.SOURCE_SKILLS)
	check(out() == before and quiet.holds("prac"), "an automatic read is held")
	quiet.out = {}
	quiet.ask("score", Callable(), "", "", true)
	check(out() == before + 1, "a read pressed during the question goes")
	app.queue_free()
	await settle(3)

func key_press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await settle(1)

func come_in() -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])

func known() -> void:
	vitals.vitals = {"hp": 100}
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}], [Protocol.ROOM_CHARS_SET, []]])

func the_gate() -> void:
	check(gate.auto_wait().is_empty(), "at the account menu nothing holds an automatic command but driving and a fight")
	come_in()
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(gate.auto_wait() == SessionGate.UNKNOWN, "in the game, the first room come but not the people or the vitals: held")
	known()
	check(gate.auto_wait() == SessionGate.TOO_SOON, "known now, but the room has only just come: %s" % gate.auto_wait())
	t += 6.0
	check(gate.auto_wait().is_empty(), "six quiet seconds later it may go")
	fight = true
	check(gate.auto_wait() == SessionGate.FIGHTING, "a fight in the room shuts it")
	t += 120.0
	check(gate.auto_wait() == SessionGate.FIGHTING, "however long it lasts")
	fight = false
	check(gate.auto_wait() == SessionGate.TOO_SOON, "the fight over: shut for the quiet seconds")
	t += 4.0
	check(gate.auto_wait() == SessionGate.TOO_SOON, "4 s after the fight: still shut")
	t += 2.0
	check(gate.auto_wait().is_empty(), "6 s after: open")
	gate.player_sent("kill orc")
	answered = false
	t += 6.0
	check(gate.auto_wait() == SessionGate.UNANSWERED, "the player's command not yet answered by its prompt: shut")
	answered = true
	check(gate.auto_wait() == SessionGate.TOO_SOON, "its prompt come: the seconds count from it")
	t += 3.0
	gate.player_sent("look")
	t += 3.0
	check(gate.auto_wait() == SessionGate.TOO_SOON, "a command typed in the wait starts it again")
	t += 3.0
	check(gate.auto_wait().is_empty(), "and its seconds passed, open")
	vitals.vitals = {"hp": 100, "waiting": true}
	t += 10.0
	check(gate.auto_wait() == SessionGate.TOO_SOON, "a delayed action (waiting) holds it")
	vitals.vitals = {"hp": 100}
	t += 6.0
	check(gate.auto_wait().is_empty(), "and its end starts the quiet")
	gate.set_quiet_seconds(1.0)
	check(gate.quiet_seconds == SessionGate.MIN_QUIET_SECONDS, "the seconds never go below the floor")
	gate.set_quiet_seconds(SessionGate.QUIET_SECONDS)

func the_sink(sink: CommandSink) -> void:
	var noted: Array = []
	sink.auto_wait = gate.auto_wait
	sink.player_sent = gate.player_sent
	var auto := AutoCommands.new()
	auto.write = func(text: String, _color: String, _entry: Dictionary) -> void: noted.append(text)
	sink.auto_commands = auto
	t += 10.0
	fight = true
	var before: int = link.sent.size()
	var attempts: Array[String] = []
	var sender := func() -> bool:
		attempts.append("equipment")
		return attempts.size() > 1
	check(not sink.send_auto_by("equipment", AutoCommands.SOURCE_INVENTORY, sender) and attempts.is_empty() and noted.is_empty(),
		"the closed gate never calls a custom sender or logs its command")
	check(not sink.send_auto("inventory", AutoCommands.SOURCE_INVENTORY) and link.sent.size() == before and noted.is_empty(),
		"in a fight send_auto() sends nothing and notes nothing")
	check(sink.send("flee") and link.sent.size() == before + 1, "the player's own command goes in a fight")
	fight = false
	t += 2.0
	check(not sink.send_auto("inventory", AutoCommands.SOURCE_INVENTORY), "2 s after the player's flee: still held")
	t += 4.0
	check(sink.send_auto("inventory", AutoCommands.SOURCE_INVENTORY) and noted.size() == 1, "after the quiet it goes, with its Log line")
	check(sink.send_auto("inventory", AutoCommands.SOURCE_INVENTORY), "an automatic command does not start the quiet again")
	var logged: int = noted.size()
	check(not sink.send_auto_by("equipment", AutoCommands.SOURCE_INVENTORY, sender) and attempts.size() == 1 and noted.size() == logged,
		"a failed custom send passes through once without a Log entry")
	check(sink.send_auto_by("equipment", AutoCommands.SOURCE_INVENTORY, sender) and attempts.size() == 2 and noted.size() == logged + 1,
		"a successful custom send makes exactly one Log entry")
	auto.free()

func the_reads() -> void:
	var reads := QuietRead.new()
	root.add_child(reads)
	reads.set_process(false)
	reads.clock = func() -> float: return t
	reads.may_send = func() -> bool: return true
	reads.send_package = func(package: String, payload: Variant) -> void: packages.append([package, payload])
	reads.gate = gate
	gate.reading_source = reads.reading
	reads.listen(link)
	var stat := CharStatRequest.new()
	root.add_child(stat)
	stat.reader = reads
	stat.listen(link)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING.merged({"game": "menu"}, true)]])
	vitals.vitals = {}
	packages.clear()
	# Logging in mid-fight: the first room comes, the vitals and the room's people, the fight in it.
	fight = true
	link.feed([[Protocol.MMAPPER_SESSION_STATE, PLAYING]])
	link.feed([[Protocol.ROOM_INFO, {"id": 100, "name": "A street"}]])
	check(packages.is_empty() and not stat.due and reads.held.size() == 1, "the login's stat is held, not sent: %s" % [packages])
	known()
	var skills_went: QuietRead.Way = reads.ask("prac", Callable(), AutoCommands.SOURCE_SKILLS)
	check(skills_went == QuietRead.Way.HELD and packages.is_empty(), "and the login's prac too")
	check(reads.ask("inventory", Callable(), AutoCommands.SOURCE_INVENTORY) == QuietRead.Way.NONE and reads.held.size() == 2,
		"an inventory read in the fight is dropped, not kept")
	t += 60.0
	reads.tick()
	check(packages.is_empty(), "a minute of fighting: still nothing sent")
	check(reads.ask("score", Callable(), "") == QuietRead.Way.QUIET and packages.size() == 1, "the player's own read goes in the fight")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str((packages[0][1] as Dictionary)["id"]), "text": "score", "status": "done", "lines": []}]])
	fight = false
	reads.tick()
	t += 3.0
	reads.tick()
	check(packages.size() == 1, "3 s after the fight: still held")
	t += 3.0
	reads.tick()
	check(packages.size() == 2 and (packages[1][1] as Dictionary).get("text") == "stat", "6 s after: the stat goes: %s" % [packages])
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str((packages[1][1] as Dictionary)["id"]), "text": "stat", "status": "done", "lines": []}]])
	fight = true
	reads.tick()
	check(packages.size() == 2 and reads.held.size() == 1, "a fight starts again before the prac's turn: it waits again")
	fight = false
	t += 6.0
	reads.tick()
	reads.tick()
	check(packages.size() == 3 and (packages[2][1] as Dictionary).get("text") == "prac", "and goes after the quiet: %s" % [packages])
	check(gate.auto_wait() == SessionGate.UNANSWERED, "the prac out, its reply not come: an automatic command waits: %s" % gate.auto_wait())
	check(gate.read_wait().is_empty(), "while a read behind it still takes its turn in the queue")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str((packages[2][1] as Dictionary)["id"]), "text": "prac", "status": "done", "lines": []}]])
	check(gate.auto_wait() != SessionGate.UNANSWERED, "its reply come: no longer held for it")
	t += 6.0
	check(reads.ask("info MMXP", Callable(), AutoCommands.SOURCE_LEVEL) == QuietRead.Way.QUIET and packages.size() == 4, "a level check goes")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str((packages[3][1] as Dictionary)["id"]), "text": "info MMXP", "status": "refused",
		"reason": QuietRead.NOT_IDLE, "lines": []}]])
	check(reads.held.size() == 1 and packages.size() == 4, "MMapper refuses it as MUME is not idle: it waits again, not lost")
	t += 6.0
	reads.tick()
	check(packages.size() == 5 and (packages[4][1] as Dictionary).get("text") == "info MMXP", "and goes after the quiet")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": reads.out["id"], "text": "info MMXP", "status": "done", "lines": []}]])
	t += 6.0
	reads.quiet = 3
	for owed: Array in [["prac", AutoCommands.SOURCE_SKILLS, "refused"], ["stat", AutoCommands.SOURCE_CHARACTER_SHEET, "refused"],
			["prac", AutoCommands.SOURCE_SKILLS, "stopped"], ["stat", AutoCommands.SOURCE_CHARACTER_SHEET, "stopped"]]:
		var before: int = packages.size()
		var ends: Array[Dictionary] = []
		check(reads.ask(owed[0], ends.append, owed[1]) == QuietRead.Way.QUIET, "%s goes, no fight seen here" % owed[0])
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": reads.out.get("id", ""), "text": owed[0], "status": owed[2],
			"reason": "fight", "lines": []}]])
		check(reads.holds(owed[0]) and ends.is_empty(), "%s %s because of a fight waits again, not lost" % [owed[0], owed[2]])
		t += 3.0
		reads.tick()
		check(packages.size() == before + 1, "%s is not sent again at once" % owed[0])
		t += 3.0
		reads.tick()
		check(packages.size() == before + 2 and reads.out.get("text") == owed[0], "%s goes after the quiet" % owed[0])
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": reads.out.get("id", ""), "text": owed[0], "status": "done", "lines": []}]])
		check(ends.size() == 1 and ends[0].get("status") == "done", "%s ends once, with its answer" % owed[0])
		t += 6.0
	fight = true
	var source: String = AutoCommands.SOURCE_CHARACTER_SHEET
	var previous: int = packages.size()
	check(reads.ask("prac", Callable(), AutoCommands.SOURCE_SKILLS) == QuietRead.Way.HELD, "practice stays held in combat")
	check(not reads.gate_open("score") and not reads.gate_open("alias x flee") and not reads.gate_open("info custom"), "only approved reads")
	check(reads.can_poll_info(), "deferred practice does not starve a combat update")
	for command: String in ["stat", QuietRead.LEVEL_REQUEST, "info"]:
		check(reads.ask(command, Callable(), source) == QuietRead.Way.QUIET, "allowed in combat: " + command)
		if reads.out.is_empty():
			break
		check(packages.back()[1].get("auto") == true, "core applies its shared budget")
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": reads.out["id"], "text": command, "status": "done", "lines": []}]])
		t += 0.6
	check(packages.size() == previous + 3 and not reads.gate_open("stat"), "three automatic reads per five seconds")
	check(reads.ask("stat", Callable(), source) == QuietRead.Way.HELD, "fourth held")
	t += 3.3
	answered = false
	reads.tick()
	check(packages.size() == previous + 3, "pending player input still wins after budget resets")
	answered = true
	t += 5.1
	reads.tick()
	check(packages.size() == previous + 4 and reads.out.get("text") == "stat" and reads.holds("prac"), "eligible held read bypasses blocked practice only")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": reads.out["id"], "text": "stat", "status": "done", "lines": []}]])
	fight = false
	t += 6.0
	reads.tick()
	check(reads.out.get("text") == "prac" and packages.back()[1].get("auto") == true, "the core also knows practice is automatic")
	stat.free()
	reads.free()
