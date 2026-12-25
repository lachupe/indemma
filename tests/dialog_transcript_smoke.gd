# tier: fast
extends "res://tests/test_support.gd"

const SENTRY: int = 21
const WATCHER: int = 22
const CONDITION: String = "The figure is in an excellent condition."
const PRIVATE_ITEM: String = "a silver test brooch"
const AMBIENT: String = "Someone whistles across the street."

var app: MapExplorer
var link: OfflineLink
var console: ConsolePanel
var popup: ExaminePopup
var sequence: int = 0
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	var map: MapCatalogue = MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "701", "name": "A Quiet Street", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["ROAD"], "mobflag": [], "description": ["A quiet street."]}, "exits": {}})
	app.catalogue = map
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	var reader: QuietRead = app.session_controller.quiet
	var important_log: ImportantLog = app.session_controller.important_log
	var state: Dictionary = {"role": "driving", "upstream": "connected", "game": "playing", "quiet": 1, "log": 1}
	reader.on_session_state(state)
	important_log.on_session_state(state)
	link.feed([ProtocolFrames.char_name("Tester"),
		ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "position": "standing"})])
	app.navigator.confirm_room("1", true)
	link.feed([ProtocolFrames.room_chars_set([
		ProtocolFrames.room_char(SENTRY, "a copper sentry", "npc", "standing", {"desc": "A copper sentry is here."}),
		ProtocolFrames.room_char(WATCHER, "a grey watcher", "npc", "standing", {"desc": "A grey watcher is here."})
	])])
	await settle()
	settle_reads_at_once(app.session_controller.quiet)
	console = app.console
	popup = app.examine_popup
	var card: ThingCard = app.thing_card
	var first_before: int = link.frames.size()
	check(card.examine_dialog(SENTRY) and popup.up(), "the figure menu opens its details dialog")
	var first: Dictionary = quiet_request_since(first_before)
	equipment("The copper sentry")
	answer(first, "The copper sentry")
	check(popup.figure == SENTRY and popup.condition_line.text == CONDITION and popup.gear.get_child_count() == 1,
		"the figure menu's reply fills the condition and gear in its dialog")
	popup.close()

	var second_before: int = link.frames.size()
	var command: String = ""
	for verb: Dictionary in card.figure_verbs(WATCHER):
		if verb["id"] == &"examine":
			command = str(verb["command"])
			check(card.take_figure(WATCHER, verb), "the figure card requests an Examine")
			break
	var second: Dictionary = quiet_request_since(second_before)
	check(second.get("text", "") == command and first.get("id", "") != second.get("id", ""),
		"both Examine entry points use the quiet sender and each gets its own request ID")
	answer(first, "The copper sentry")
	check(not popup.up() and popup.waiting() == 1, "a late reply cannot fill another figure's dialog")
	public_line(AMBIENT)
	equipment("The grey watcher")
	answer(second, "The grey watcher")
	check(popup.figure == WATCHER and popup.condition_line.text == CONDITION and popup.gear.get_child_count() == 1,
		"the figure card's reply fills its own dialog")
	for channel: String in ["main", "log"]:
		var transcript: String = "\n".join(console.lines_of(channel))
		check(not transcript.contains(CONDITION) and not transcript.contains(PRIVATE_ITEM) and not transcript.contains("> " + command),
			"dialog Examine commands and their replies stay out of " + channel)
		check(transcript.contains(AMBIENT), "unrelated MUME output stays visible in " + channel)

	var typed_before: int = link.sent.size()
	app.session_controller.run_line(command)
	check(link.sent.size() == typed_before + 1 and link.sent.back() == command, "the identical typed Examine goes as ordinary input")
	public_line(CONDITION)
	public_line("<worn on body> " + PRIVATE_ITEM)
	link.feed([ProtocolFrames.terminal_output("* HP:Fine>", "mud", true)])
	check("\n".join(console.lines_of("main")).contains("> " + command), "the typed command is echoed in the transcript")
	for channel: String in ["main", "log"]:
		check("\n".join(console.lines_of(channel)).contains(PRIVATE_ITEM), "the typed Examine's gear stays visible in " + channel)
	app.queue_free()
	await settle()
	end_test(1 if failed else 0)

func quiet_request_since(start: int) -> Dictionary:
	var requests: Array[Dictionary] = []
	for frame: Array in link.frames.slice(start):
		check(frame[0] != Protocol.MMAPPER_INPUT_COMMAND, "a dialog Examine never uses the ordinary input sender")
		if frame[0] == Protocol.MMAPPER_INPUT_QUIET:
			requests.append(frame[1] as Dictionary)
	check(requests.size() == 1, "an Examine sends one quiet request")
	return requests[0] if requests.size() == 1 else {}

func equipment(owner: String) -> void:
	link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": owner,
		"items": [{"label": "worn on body", "slot": "body", "count": 1, "name": PRIVATE_ITEM}]}]])

func answer(request: Dictionary, owner: String) -> void:
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": request.get("id", ""), "text": request.get("text", ""),
		"status": "done", "reason": "", "lines": [CONDITION, owner + " is using:", "<worn on body> " + PRIVATE_ITEM],
		"paged": false, "complete": true}]])

func public_line(line: String) -> void:
	sequence += 1
	link.feed([ProtocolFrames.terminal_output(line + "\r\n"),
		[Protocol.MMAPPER_LOG_LINE, {"seq": sequence, "about": "other", "priority": 2.0, "route": "log",
		"plain": line, "text": line + "\r\n", "tags": ["text"], "rule": null}]])
