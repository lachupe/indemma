# tier: fast
extends "res://tests/test_support.gd"

const RANGER: int = 1
const ROOSTER: String = "A rooster crows faintly from the north."
const OWN_ANSWER: String = "You are a made-up tester of level nine."
const LOOK_ANSWER: String = "This ranger looks very hardened indeed."
const SCORE_ANSWER: String = "You have scored a made-up hundred points."

var failed: bool = false
var app: Node3D
var link: OfflineLink
var gate_seconds: float = 0.0

func _initialize() -> void:
	call_deferred("run")

func main_text() -> String:
	return "\n".join(app.console.lines_of("main"))

func quiet_reads() -> PackedStringArray:
	var sent := PackedStringArray()
	for one: Array in link.packages:
		if one[0] == Protocol.MMAPPER_INPUT_QUIET:
			sent.append(str(one[1]["text"]))
	return sent

func answer(lines: PackedStringArray, status: String = "done") -> void:
	var quiet: QuietRead = app.session_controller.quiet
	if not quiet.out.is_empty():
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out["id"]), "text": str(quiet.out["text"]),
			"status": status, "reason": "" if status == "done" else "pager", "lines": Array(lines)}]])
	await settle(3)

func drain() -> void:
	for read: int in range(8):
		await answer([])

func ranger_target() -> Dictionary:
	app.collector.rebuild()
	for one: Dictionary in app.collector.queue:
		if str(one["kind"]) == "mob" and int(one.get("occupant", -1)) == RANGER:
			return one
	return {}

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "701", "name": "Old East Road", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["ROAD"], "mobflag": [], "description": ["A road."]}, "exits": {}})
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, app.overlay, "1")
	settle_reads_at_once(app.contexts.session.quiet)
	var gate: SessionGate = app.contexts.session.gate
	gate.clock = func() -> float:
		gate_seconds += 10.0
		return gate_seconds
	gate.answered_source = func() -> bool: return true
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	app.navigator.confirm_room("1", true)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "quiet": 1}]])
	link.feed([[Protocol.ROOM_INFO, {"num": 701, "name": "Old East Road", "exits": {}}]])
	link.feed([ProtocolFrames.room_chars_set([
		{"desc": "A hardened ranger is walking around.", "flags": [], "id": RANGER, "labels": [], "name": "hardened ranger",
			"position": "standing", "type": "npc"},
	])])
	await settle(3)
	await drain()

	await hidden_by_default()
	await switched_on_and_off()
	await read_with_an_answer_or_a_failure()
	await through_the_settings()
	trimmed_store()
	if not failed:
		print("PASS: automatic commands and their answers stay out of the Transcript until asked for")
	end_test(1 if failed else 0)

func hidden_by_default() -> void:
	var console: ConsolePanel = app.console
	var collector: Collector = app.collector
	var target: Dictionary = ranger_target()
	check(not target.is_empty(), "the collector wants the ranger: %s" % [collector.commands()])
	if target.is_empty():
		return
	var command: String = str(target["command"])
	link.packages.clear()
	link.sent.clear()
	collector.ask(target)
	check(quiet_reads() == PackedStringArray([command]) and link.sent.is_empty(),
		"the collector's look goes as a quiet read: %s, %s" % [quiet_reads(), link.sent])
	link.feed([ProtocolFrames.terminal_output(ROOSTER + "\r\n", "mud", false)])
	await answer([LOOK_ANSWER], "refused")
	check(not ranger_target().is_empty(), "a look MMapper refused is wanted again")
	if not ranger_target().is_empty():
		collector.ask(ranger_target())
	await answer([LOOK_ANSWER])
	check(int(collector.filed["mob"]) == 1, "the quiet answer is filed: %s" % [collector.filed])

	app.session_controller.run_line("info")
	link.feed([ProtocolFrames.terminal_output(OWN_ANSWER + "\r\n", "mud", false)])
	await settle(3)

	app.session_controller.quiet.ask("score", Callable(), AutoCommands.SOURCE_SKILLS)
	await answer([SCORE_ANSWER])
	check(app.session_controller.sink.send_auto("look", AutoCommands.SOURCE_LOOT, "", true), "an ordinary automatic send goes")
	await settle(3)

	var shown: String = main_text()
	check(not shown.contains("(auto: "), "by default no automatic command is in the Transcript: %s" % shown)
	check(not shown.contains("> " + command) and not shown.contains("> look"), "nor its echo: %s" % shown)
	check(not shown.contains(LOOK_ANSWER) and not shown.contains(SCORE_ANSWER), "nor its answer: %s" % shown)
	check(shown.contains("> info") and shown.contains(OWN_ANSWER), "the player's own command and answer show: %s" % shown)
	check(shown.contains("crows faintly"), "a line of the world's in between shows: %s" % shown)

func switched_on_and_off() -> void:
	var console: ConsolePanel = app.console
	console.auto_filter.restore({"in_transcript": true})
	await settle(3)
	var shown: String = main_text()
	check(shown.contains("(auto: collector)") and shown.contains(LOOK_ANSWER), "switched on, the look and its answer come back: %s" % shown)
	check(shown.contains("score") and shown.contains(SCORE_ANSWER) and shown.contains("> look"), "and the others: %s" % shown)
	check(shown.find("(auto: collector)") < shown.find("crows faintly") and shown.find("crows faintly") < shown.find(LOOK_ANSWER)
		and shown.find(LOOK_ANSWER) < shown.find("> info") and shown.find(OWN_ANSWER) < shown.find(SCORE_ANSWER),
		"each in its place: %s" % shown)
	app.session_controller.quiet.ask("time", Callable(), AutoCommands.SOURCE_SKILLS)
	await answer(["It is a made-up hour."])
	check(main_text().contains("It is a made-up hour."), "an answer that comes while shown is written: %s" % main_text())
	console.auto_filter.restore({})
	await settle(3)
	shown = main_text()
	check(not shown.contains("(auto: ") and not shown.contains(LOOK_ANSWER) and not shown.contains("made-up hour"),
		"switched off again: %s" % shown)
	check(shown.contains(OWN_ANSWER) and shown.contains("crows faintly"), "the rest stays: %s" % shown)
	console.auto_filter.restore({"in_log": true, "hidden": []})
	check(not main_text().contains("(auto: "), "settings saved before the option leave them hidden")

func sheet_read() -> bool:
	return app.session_controller.quiet.ask("info", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, "info", false, null,
		func() -> void: pass) == QuietRead.Way.QUIET

func reply_to_sheet(status: String, reason: String, fields: Dictionary) -> void:
	var quiet: QuietRead = app.session_controller.quiet
	var reply: Dictionary = {"id": str(quiet.out.get("id", "")), "text": "info", "status": status, "reason": reason,
		"lines": [], "complete": status == "done"}
	if not fields.is_empty():
		reply["sheet"] = fields
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, reply]])
	await settle(3)

func written_since(before: String) -> String:
	return main_text().substr(before.length())

func read_with_an_answer_or_a_failure() -> void:
	var console: ConsolePanel = app.console
	var quiet: QuietRead = app.session_controller.quiet
	console.auto_filter.restore({"in_transcript": true})
	await settle(3)
	await drain()
	quiet.quiet = 2

	var before: String = main_text()
	check(sheet_read(), "the sheet's marked read goes")
	await reply_to_sheet("done", "", {"citizen": "Bree", "warFame": "unknown", "playedHours": 12, "ob": 80, "db": 20,
		"pb": 30, "armour": 15, "wimpy": 40, "hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 70, "maxmp": 95})
	var written: String = written_since(before)
	check(written.contains("info") and written.contains("hit points 90/100, mana 40/50, moves 70/95"),
		"a sheet read shows the figures it read: %s" % written)
	check(written.contains("OB 80, DB 20, PB 30, armour 15, wimpy 40") and written.contains("citizen Bree")
		and written.contains("war fame unknown") and written.contains("played 12 hours"), "all of them, named: %s" % written)

	before = main_text()
	check(sheet_read(), "it goes again")
	await reply_to_sheet("failed", "timeout", {})
	written = written_since(before)
	check(written.contains("info") and written.contains("not read: no reply from MUME"), "a failed read is said: %s" % written)

	before = main_text()
	check(sheet_read(), "and again")
	quiet.out["at"] = float(quiet.out["at"]) - QuietRead.ANSWER_SECONDS - 1.0
	quiet.tick()
	await settle(3)
	written = written_since(before)
	check(written.contains("not read: MMapper did not answer"), "so is one never answered: %s" % written)

	before = main_text()
	quiet.ask(QuietRead.LEVEL_REQUEST, Callable(), AutoCommands.SOURCE_LEVEL, "info MMXP")
	link.feed([[Protocol.MMAPPER_CHAR_LEVEL, {"level": 9, "xp": 1000, "neededXp": 200, "tp": 3, "neededTp": 4,
		"text": "MMXP 9 1000 200 3 4"}]])
	await answer(["MMXP 9 1000 200 3 4"])
	written = written_since(before)
	check(written.count("info MMXP") == 1 and written.contains("level 9, 200 experience to go") and not written.contains("MMXP 9"),
		"one readable command and its answer: %s" % written)

	var shown: String = main_text()
	var token := RegEx.create_from_string("info [IB][0-9a-f]|%[lxXtT]|sheet-|indemma-")
	check(token.search(shown) == null, "no token or format in the Transcript: %s" % shown)
	quiet.quiet = 1
	console.auto_filter.restore({})
	await settle(3)

func through_the_settings() -> void:
	var dialog: LogSettingsDialog = app.session_controller.log_settings
	dialog.refresh()
	var box := dialog.controls.get("transcript_auto") as CheckBox
	check(box != null and not box.button_pressed, "the settings' check for the Transcript, unticked")
	if box == null:
		return
	box.button_pressed = true
	await settle(3)
	check(main_text().contains("(auto: collector)"), "ticked, the lines show at once")
	var saved: Dictionary = app.settings.saved().get("log_auto", {})
	check(saved.get("in_transcript") == true, "and it is kept: %s" % [saved])

func trimmed_store() -> void:
	var store: Variant = ConsoleLines.new()
	if not store.has_method("set_hidden"):
		check(false, "the store keeps hidden lines aside")
		return
	store.set_hidden("auto")
	for index: int in range(20):
		store.add("world %d" % index, float(index), "mud")
		store.add("own %d" % index, float(index), "auto")
		store.trim(5)
	store.set_hidden("")
	var expected := PackedStringArray()
	for index: int in range(15, 20):
		expected.append_array(PackedStringArray(["world %d" % index, "own %d" % index]))
	var got: PackedStringArray = store.lines
	check(got == expected or got == expected.slice(1), "hidden lines go as their neighbours are trimmed: %s" % [got])
	store.trim(4)
	store.set_hidden("auto")
	check(store.lines == PackedStringArray(["world 18", "world 19"]), "and leave again when hidden: %s" % [store.lines])
	for index: int in range(100):
		store.add("quiet %d" % index, 0.0, "auto")
		store.trim(5)
	store.set_hidden("")
	check(store.size() <= 10, "what is kept aside is bounded: %d" % store.size())
