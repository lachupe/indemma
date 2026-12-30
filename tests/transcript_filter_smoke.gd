# tier: fast
extends "res://tests/test_support.gd"

# What the transcript leaves out (TranscriptFilter, docs/current/session-and-protocol.md, "Transcript filter and quiet reads"; the spec's section 9.3). Synthetic: a
# link that is never opened and is handed MMapper's packages by hand, a real ConsolePanel under the root, the
# terminal's chunks written to Main as SessionController writes them. No map, no MUME, no MMapper.
#   - the filter: MMapper.Terminal.Filter {"roomDescriptions": true} goes once at attach when the session's state
#     says `hidden`, and again after a reconnect; not without `hidden`; not while the setting is ticked; a change
#     of the setting sends the new value;
#   - the cut is MMapper's alone (ARCH.8): the client keeps no copy of it, so a chunk reaches Main as it came;
#   - nothing is said of what was left out (the user, 2026-10-02: "Nothing needed, just hide"): MMapper's notices (a
#     room's description, a quiet read, the level line) write no line in Info or in Main;
#   - the one line: a quiet read that was refused or failed, in Info in the warning colour, once, and not in Main; a
#     read that was done writes nothing.
#
#   ./run.sh --headless --script tests/transcript_filter_smoke.gd

const LevelRequest = preload("res://src/runtime/session/char_level_request.gd")

var failed: bool = false
var link: OfflineLink
var reads: QuietRead
var filter: TranscriptFilter
var console: ConsolePanel
## What was sent: the filters (MMapper.Terminal.Filter's payloads) and the quiet commands' payloads.
var filters: Array = []
var quiet: Array = []

const ESC: String = "\u001b"
const OLD: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving"}
const NEW: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving", "quiet": 1, "hidden": 1}
const STAT_KNOWN: Dictionary = {"game": "playing", "upstream": "connected", "role": "driving", "quiet": 1, "hidden": 2}
const ROAD: Dictionary = {"id": 100, "name": "Old East Road",
	"desc": "The road runs east between low hedges.\nTall elms line it on either side.\n"}
const BRIDGE: Dictionary = {"id": 101, "name": "A Stone Bridge",
	"desc": "A bridge of grey stone spans the stream.\nMoss grows on its parapet.\nThe water runs fast below."}

func build() -> void:
	link = OfflineLink.new()
	reads = QuietRead.new()
	filter = TranscriptFilter.new()
	console = ConsolePanel.new()
	for node: Node in [link, reads, filter, console]:
		root.add_child(node)
	link.set_process(false)
	reads.set_process(false)
	settle_reads_at_once(reads)
	reads.send_package = func(_package: String, payload: Variant) -> void: quiet.append(payload)
	reads.listen(link)
	filter.send_package = func(package: String, payload: Variant) -> void:
		if package == Protocol.MMAPPER_TERMINAL_FILTER:
			filters.append(payload)
	# As SessionController wires it: Info only, through the panel as it is.
	filter.write = func(text: String, color: String) -> void: console.write_to("info", text, color)
	filter.level_command = LevelRequest.REQUEST
	filter.listen(link, reads)

## One chunk of terminal output, as SessionController hands it on: through the cut, to Main.
func feed(text: String, source: String = "mud", go_ahead: bool = false) -> void:
	console.write(text, go_ahead)

func prompt() -> void:
	feed("o W C HP:Fine>", "mud", true)
	# MMapper's newline after a prompt, before the next line.
	feed("\n", "mmapper")

## Main's lines as they read, without markup.
func main_lines() -> PackedStringArray:
	return plain(console.lines_of("main"))

func info_lines() -> PackedStringArray:
	return plain(console.lines_of("info"))

func plain(lines: PackedStringArray) -> PackedStringArray:
	var strip := RegEx.create_from_string("\\[/?(color|url|b)[^\\]]*\\]")
	var out := PackedStringArray()
	for line: String in lines:
		out.append(strip.sub(line, "", true).replace("[lb]", "["))
	return out

func run() -> void:
	root.size = Vector2i(1280, 720)
	build()
	await settle(3)
	the_filter()
	nothing_said()
	the_one_line()
	the_stat_key()
	for node: Node in [link, reads, filter, console]:
		node.queue_free()
	await settle(2)
	if not failed:
		print("PASS: the room's description is left out of Main by MMapper's filter alone, without a word; only a quiet read",
			" that was refused or failed is said, in Info; the stat key goes where MMapper knows it, and an MMapper that does",
			" not is said once")
	end_test(1 if failed else 0)

func the_filter() -> void:
	check(not filter.shown, "as shipped the descriptions are left out")
	link.link_state_changed.emit("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, OLD]])
	check(filters.is_empty(), "an MMapper without `hidden` is sent no filter")
	filter.set_descriptions_shown(true)
	filter.set_descriptions_shown(false)
	check(filters.is_empty(), "nor on a change of the setting")
	link.link_state_changed.emit("disconnected")
	link.link_state_changed.emit("connected")
	check(filters.is_empty(), "attached, and nothing known of MMapper yet: nothing is sent")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	check(filters == [{"roomDescriptions": true}], "the state says `hidden`: the filter is sent: %s" % [filters])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW.merged({"game": "menu"}, true)]])
	check(filters.size() == 1, "once a connection, however often the state comes")
	link.feed([[Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": true}]])
	filter.set_descriptions_shown(true)
	check(filters.size() == 2 and filters[1] == {"roomDescriptions": false}, "ticking the setting sends false: %s" % [filters])
	link.feed([[Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": false}]])
	filter.set_descriptions_shown(false)
	check(filters.size() == 3 and filters[2] == {"roomDescriptions": true}, "and unticking it true again")
	link.feed([[Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": true}]])
	# A reconnect: MMapper keeps nothing.
	link.link_state_changed.emit("disconnected")
	check(filter.hidden == 0, "the link gone: nothing is known of MMapper's filter")
	link.link_state_changed.emit("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	check(filters.size() == 4 and filters[3] == {"roomDescriptions": true}, "after a reconnect the filter is sent again")
	# Ticked: a new connection's filter is off by itself, and none is sent.
	filter.set_descriptions_shown(true)
	filters.clear()
	link.link_state_changed.emit("disconnected")
	link.link_state_changed.emit("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	check(filters.is_empty(), "with the setting ticked nothing is asked at attach")
	filter.set_descriptions_shown(false)
	check(filters == [{"roomDescriptions": true}], "and unticking it then sends the filter")
	link.link_state_changed.emit("disconnected")
	filters.clear()

## MMapper's filter standing: the client cuts nothing itself, and MMapper's notices of what it hid are not read.
func nothing_said() -> void:
	link.link_state_changed.emit("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	link.feed([[Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": true}]])
	var before: int = main_lines().size()
	link.feed([[Protocol.ROOM_INFO, ROAD]])
	feed("Old East Road\nTall elms line it on either side.\nExits: east, west.\n")
	prompt()
	check(main_lines().size() - before == 4, "the client cuts nothing itself: a chunk reaches Main as it came")
	before = main_lines().size()
	link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "room.description", "roomId": 100, "text": "The road runs east between low hedges.\nTall elms line it on either side."}]])
	link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "quiet.command", "id": "indemma-7", "command": "prac", "count": 14}]])
	link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "char.level", "text": "MMXP 56 45370716 1029284 271013 0"}]])
	link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "something.new", "text": "x"}]])
	check(info_lines().is_empty() and main_lines().size() == before, "MMapper's notices of what it hid write nothing: %s" % [info_lines()])
	check(console.tabs.get_tab_title(ConsolePanel.CHANNELS.find("info")) == "Info", "and Info is not marked")

## A quiet read that was refused or failed: one line in Info, in the warning colour; one that was done: none.
func the_one_line() -> void:
	var before: int = main_lines().size()
	reads.ask("prac")
	var id: String = str((quiet[-1] as Dictionary).get("id", ""))
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": "prac", "status": "done", "reason": "", "lines": ["Bash  Fair"], "paged": false, "complete": true}]])
	check(info_lines().is_empty(), "a read that was done writes nothing")
	reads.ask("prac")
	id = str((quiet[-1] as Dictionary).get("id", ""))
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": "prac", "status": "refused", "reason": "not idle", "lines": [], "paged": false, "complete": false}]])
	check(info_lines() == PackedStringArray(["prac: not read (MUME busy)"]), "a refused read: its line in Info: %s" % [info_lines()])
	check(console.lines_of("info")[0].begins_with("[color=%s]" % TranscriptFilter.WARNING_COLOR), "in the warning colour")
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": "prac", "status": "refused", "reason": "not idle", "lines": [], "paged": false, "complete": false}]])
	check(info_lines().size() == 1, "once a request: the same reply again adds nothing")
	check(main_lines().size() == before and quiet.size() == 2, "nothing of it in Main, and nothing sent again")
	reads.ask(LevelRequest.REQUEST)
	id = str((quiet[-1] as Dictionary).get("id", ""))
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": LevelRequest.REQUEST, "status": "failed", "reason": "timeout", "lines": [], "paged": false, "complete": false}]])
	check(info_lines().size() == 2 and info_lines()[1] == "level and experience: not read (no reply from MUME)", "a failed level read: %s" % [info_lines()])
	reads.ask("prac")
	id = str((quiet[-1] as Dictionary).get("id", ""))
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": id, "text": "prac", "status": "refused", "reason": "question open", "lines": [], "paged": false, "complete": false}]])
	check(info_lines().size() == 3 and info_lines()[2] == "prac: not read (MUME waits for your answer to its question)", "a read refused for MUME's open question: %s" % [info_lines()])

func reconnect(state: Dictionary) -> void:
	link.link_state_changed.emit("disconnected")
	filters.clear()
	link.link_state_changed.emit("connected")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, state]])

func the_stat_key() -> void:
	filter.set_descriptions_shown(false)
	filter.set_stat_shown(true)
	check(filter.show_stat, "stat is shown as shipped")
	reconnect(STAT_KNOWN)
	check(filters == [{"roomDescriptions": true, "stat": false}], "`hidden` 2: the filter carries the stat key: %s" % [filters])
	filter.set_stat_shown(false)
	check(filters.size() == 2 and filters[1] == {"roomDescriptions": true, "stat": true}, "unticking stat asks MMapper to leave it out: %s" % [filters])
	filter.set_stat_shown(true)
	check(filters.size() == 3 and filters[2] == {"roomDescriptions": true, "stat": false}, "ticking it again brings it back")
	filter.set_descriptions_shown(true)
	reconnect(STAT_KNOWN)
	check(filters.is_empty(), "both shown: nothing is asked at attach, the stream stays whole")
	filter.set_stat_shown(false)
	reconnect(STAT_KNOWN)
	check(filters == [{"roomDescriptions": false, "stat": true}], "stat off alone is asked at attach: %s" % [filters])
	var said: int = info_lines().size()
	check(not info_lines().has(TranscriptFilter.STAT_KEPT_LINE), "an MMapper that knows the key: nothing said")
	filter.set_descriptions_shown(false)
	reconnect(NEW)
	check(filters == [{"roomDescriptions": true}], "`hidden` 1: the stat key is not sent: %s" % [filters])
	check(info_lines().size() == said + 1 and info_lines()[-1] == TranscriptFilter.STAT_KEPT_LINE,
		"and the box off is said once in Info, not left to do nothing: %s" % [info_lines()])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, NEW]])
	filter.set_stat_shown(true)
	filter.set_stat_shown(false)
	check(info_lines().size() == said + 1, "once a connection")
	reconnect(NEW)
	check(info_lines().size() == said + 2, "and again after a reconnect")
	filter.set_stat_shown(true)
	reconnect(NEW)
	check(info_lines().size() == said + 2, "with the box ticked nothing is said")
	link.link_state_changed.emit("disconnected")
