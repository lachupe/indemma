# tier: fast
extends "res://tests/test_support.gd"

# FIX.213, the client's own commands in the Log (src/runtime/session/auto_commands.gd), synthetic: the world scene on a one-room
# catalogue, a link that says it is attached and records what would have been sent, Room.Chars by hand and, for the
# collector's `examine ranger`, what MMapper sent in the user's capture of 2026-10-14
# (captures/live/all-2026-10-14-230826.log, 23:27:59): the description, the condition line, "The hardened ranger is
# using:" and eight worn lines, the prompt, then the four MMapper.Log.Lines of that reply.
#
# That a look the collector sends (Collector.ask(), as its own queue gives it) writes one muted line in the Log tab,
# "· examining the hardened ranger (auto: collector)", and that its reply is shown in the Log like a typed one's (FEAT.125
# undid FIX.213's hiding of it); that a line of the world's in the same moment stays; that no examine card comes up; that Main keeps the
# reply; and that the player's own typed `exa ranger` shows its reply in the Log and brings up the card as before.
# Then every other automatic sender through its own path, each line naming its source ("· inventory (auto: inventory
# window)", "· info MMXP (auto: level check)", "· list (auto: shop window)", "· list (auto: character select)", ...),
# tagged for a filter; the same line from the same source coalesced within a minute; a typed command writes none.
# Then the Log's filter (FEAT.36): all (auto) lines, then one source's, left out of the Log tab while the world's lines
# stay as they were; lines written meanwhile kept and back in their place when shown again; the commands still sent;
# Main unchanged; the choice in the settings and taken back from them; the Log's menu and its checks.
#
#   ./run.sh --headless --script tests/quiet_looks_smoke.gd

const RANGER: int = 1
const ORC: int = 2
const PROMPT: String = "*+ CW HP:Fine>"
const DESCRIPTION: PackedStringArray = [
	"This ranger looks very hardened indeed, dirty clothes and a weary expression on",
	"his face. He seems to be very alert, scanning the roadside with his sharp eyes,",
	"looking for signs of evil using his long experience of the wilderness.",
	"The hardened ranger is in an excellent condition.",
]
const WORN: PackedStringArray = [
	"<wielded>            a shortsword (flawless)",
	"<worn on forearm>    a wooden target shield (used)",
	"<worn on body>       a brown shirt (well-maintained)",
	"<worn on legs>       a pair of soft leather trousers (satisfactory)",
	"<worn on feet>       a pair of rigid leather boots (used)",
	"<worn on finger>     a ring",
	"<worn as belt>       a black leather belt",
	"<worn on belt>       a lit lantern",
]
const ROOSTER: String = "A rooster crows faintly from the north."

var failed: bool = false
var app: Node3D
var link: OfflineLink
var seq: int = 1717
## AutoCommands' clock here, in milliseconds (a member: a lambda captures a local by its value).
var at: int = 1000000
## The automatic commands' gate's clock (FIX.714): ten seconds on at every look, so the quiet it waits for has always
## passed. This smoke checks who sends what and how it is labelled; tests/auto_gate_smoke.gd checks the gate (FIX.751).
var gate_seconds: float = 0.0

func _initialize() -> void:
	call_deferred("run")

func mud(text: String, go_ahead: bool = false) -> void:
	link.feed([ProtocolFrames.terminal_output(text, "mud", go_ahead)])

func log_line(plain: String, text: String = "") -> void:
	seq += 1
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"about": "other", "plain": plain, "priority": 2.0, "route": "log", "rule": null,
		"seq": float(seq), "tags": ["text"], "text": (text if not text.is_empty() else plain) + "\r\n"}]])

## MUME's reply to an examine of the ranger, as the capture has it; the Log.Lines after the prompt, as MMapper
## batches them, unless `early` sends the first before the prompt (a window flushed after 250 ms).
func ranger_reply(early: bool = false) -> void:
	var lines: PackedStringArray = DESCRIPTION.duplicate()
	lines[3] = "The \u001b[1mhardened ranger\u001b[0m is in an excellent condition."
	lines.append("The \u001b[1mhardened ranger\u001b[0m is using:")
	lines.append_array(WORN)
	mud("\r\n".join(lines) + "\r\n\r\n")
	if early:
		log_line(DESCRIPTION[0])
	mud(PROMPT, true)
	for index: int in range(1 if early else 0, DESCRIPTION.size()):
		log_line(DESCRIPTION[index], "The \u001b[1mhardened ranger\u001b[0m is in an excellent condition." if index == 3 else "")
	await settle(3)

## The Log tab's text without its markup: a Highlight of the user's own highlights.txt (FEAT.43) may bold a word.
func log_tab() -> String:
	return RegEx.create_from_string("\\[/?[a-z]+[^\\]]*\\]").sub("\n".join(app.console.lines_of("log")), "", true)

func count_in(text: String, part: String) -> int:
	return text.split(part).size() - 1

func kept_plains() -> PackedStringArray:
	var said := PackedStringArray()
	for entry: Dictionary in app.session_controller.important_log.entries():
		said.append(str(entry.get("plain", "")))
	return said

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "701", "name": "Old East Road", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["ROAD"], "mobflag": [], "description": ["A road."]}, "exits": {}})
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
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	app.session_controller.auto_commands.clock = func() -> int: return at
	settle_reads_at_once(app.contexts.session.quiet)
	var gate: SessionGate = app.contexts.session.gate
	gate.clock = func() -> float:
		gate_seconds += 10.0
		return gate_seconds
	# No MUME prompts here: every command counts as answered, as in tests/log_off_smoke.gd.
	gate.answered_source = func() -> bool: return true
	var popup: ExaminePopup = app.examine_popup
	var collector: Collector = app.collector
	var console: ConsolePanel = app.console
	console.auto_filter.set_transcript_shown(true)
	check(not collector.active(), "the collector is off in a test run; its looks are asked by hand here")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"})])
	app.navigator.confirm_room("1", true)
	await settle(3)
	link.feed([ProtocolFrames.room_chars_set([
		{"desc": "A hardened ranger is walking around, looking for tracks.", "flags": [], "id": RANGER, "labels": [], "name": "hardened ranger",
			"position": "standing", "type": "npc"},
		{"desc": "A big orc is standing here.", "flags": [], "id": ORC, "labels": [], "name": "a big orc", "position": "standing", "type": "npc"},
	])])
	await settle(3)

	# The collector's own look, as its queue gives it.
	var target: Dictionary = {}
	for one: Dictionary in collector.mob_targets():
		if str(one["kind"]) == "mob" and int(one.get("occupant", -1)) == RANGER:
			target = one
	check(not target.is_empty(), "the collector wants the ranger (no description in the mob database): %s" % [collector.commands()])
	if target.is_empty():
		end_test(1)
		return
	check(Collector.describe(target) == "examining the hardened ranger", "its look is said by the creature's name: %s" % Collector.describe(target))
	check(not console.auto_filter.shown(), "the automatic lines are left out of the Log until the player asks")
	var quiet_log: int = console.lines_of("log").size()
	var quiet_autos: AutoCommands = app.session_controller.auto_commands
	quiet_autos.note("look", AutoCommands.SOURCE_LOOT)
	check(console.lines_of("log").size() == quiet_log and "\n".join(console.lines_of("main")).contains("· look (auto: loot dialog)"),
		"the line is in the Transcript and not in the Log")
	console.auto_filter.set_shown("", true)
	check(console.lines_of("log").size() == quiet_log + 1, "switched on, the Log brings back the lines already written")
	var log_before: int = console.lines_of("log").size()
	link.sent.clear()
	collector.ask(target)
	var command: String = str(target["command"])
	check(link.sent == [command] and command.begins_with("examine "), "the collector's examine goes to MUME: %s" % [link.sent])
	var after_send: PackedStringArray = console.lines_of("log").slice(log_before)
	check(after_send.size() == 1 and after_send[0].contains("· examining the hardened ranger (auto: collector)"),
		"one line in the Log when it is sent: %s" % [after_send])
	check(after_send.size() == 1 and after_send[0].contains(HudStyle.markup_colour(&"text_dim")), "in the muted colour: %s" % [after_send])
	var noted: Dictionary = console.log_entries[-1] if not console.log_entries.is_empty() else {}
	check(console.log_entries.size() == console.lines_of("log").size() and bool(noted.get("local", false)) and noted.get("rule") == null,
		"the line's Log entry is the client's own (local, no rule), so a right click on it opens no rule: %s" % [noted])
	check("auto" in noted.get("tags", []) and "auto:collector" in noted.get("tags", []) and noted.get("source") == "collector",
		"tagged for a filter, all automatic lines and the collector's: %s" % [noted.get("tags")])
	await ranger_reply()
	log_line(ROOSTER, "\u001b[35mA \u001b[1mrooster\u001b[0;35m crows faintly from the north.\u001b[0m")
	await settle(2)
	var logged: String = log_tab()
	# FEAT.125: no reply is kept out of the Log any more; the collector's look still says itself once.
	check(logged.contains("This ranger looks very hardened"), "the collector's reply is shown in the Log (FEAT.125)")
	check(logged.contains("crows faintly") and ROOSTER in kept_plains(), "a line of the world's in the same moment stays in the Log")
	check(count_in(logged, "(auto: collector)") == 1, "one line for the one look: %d" % count_in(logged, "(auto: collector)"))
	check(not popup.up() and popup.waiting() == 0, "the collector's look brings up no examine card")
	var main: String = "\n".join(console.lines_of("main"))
	check(main.contains("This ranger looks very hardened") and main.contains("> " + command), "Main, the full transcript, keeps the look and its reply")

	# The player's own typed `exa ranger`: its reply in the Log, and the card, as before.
	var shown_before: int = count_in(log_tab(), "This ranger looks very hardened")
	link.sent.clear()
	var autos_before: int = count_in(log_tab(), "(auto")
	app.session_controller.run_line("exa ranger")
	check(link.sent == ["exa ranger"], "a typed examine goes as typed: %s" % [link.sent])
	await ranger_reply()
	logged = log_tab()
	check(count_in(logged, "This ranger looks very hardened") == shown_before + 1 and logged.contains("in an excellent condition"),
		"the player's own examine shows its reply in the Log")
	check(count_in(logged, "(auto") == autos_before, "and writes no (auto) line")
	check(popup.up() and popup.title.text.to_lower().contains("hardened ranger"),
		"and brings up the examine card: %s" % popup.title.text)
	check(popup.condition_line.text == "The hardened ranger is in an excellent condition.", "with its condition line: %s" % popup.condition_line.text)
	popup.close()

	check(not "details dialog" in AutoCommands.SOURCES, "the details dialog is no automatic source any more")

	# Names as the Log line gives them.
	check(Collector.describe({"kind": "mob", "label": "a big orc", "word": "orc"}) == "examining the big orc", "a creature with an article: the big orc")
	check(Collector.describe({"kind": "mob", "label": "Clint", "word": "clint"}) == "examining Clint", "a named one stands alone")
	check(Collector.describe({"kind": "object", "label": "a wooden chest", "word": "chest"}) == "examining a wooden chest", "an object by its name")
	check(Collector.describe({"kind": "item", "word": "lantern"}) == "examining lantern", "the word sent where no name is known")

	await other_senders()
	await log_filter()
	end_test(1 if failed else 0)

## The Log lines written since `from`, as their plain text.
func log_since(from: int) -> PackedStringArray:
	var said := PackedStringArray()
	for line: String in app.console.lines_of("log").slice(from):
		said.append(AnsiText.strip(line.replace("[/color]", "").get_slice("]", 1) if line.begins_with("[color=") else line))
	return said

func has_line(lines: PackedStringArray, line: String) -> bool:
	for one: String in lines:
		if one == line:
			return true
	return false

## Answers the quiet read that is out, as MMapper does, and lets the next one go.
func answer_out() -> void:
	var quiet: QuietRead = app.session_controller.quiet
	if not quiet.out.is_empty():
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out["id"]), "text": str(quiet.out["text"]), "status": "done", "lines": []}]])
	await settle(3)

func answer_all_out() -> void:
	var quiet: QuietRead = app.session_controller.quiet
	for _read: int in range(8):
		if quiet.out.is_empty() and quiet.queue.is_empty():
			return
		await answer_out()

func answer_level() -> void:
	var console: ConsolePanel = app.console
	var quiet: QuietRead = app.session_controller.quiet
	var line: String = "MMXP 7 12,345 2,655 3 1"
	var from: int = console.lines_of("main").size()
	link.feed([[Protocol.MMAPPER_CHAR_LEVEL, {"level": 7, "xp": 12345, "neededXp": 2655, "tp": 3, "neededTp": 1, "text": line}]])
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out["id"]), "text": str(quiet.out["text"]), "status": "done", "lines": [line]}]])
	await settle(3)
	var written: String = "\n".join(console.lines_of("main").slice(from))
	check("level 7, 2,655 experience to go" in written, "the level check's answer is in words: %s" % [written])
	check(not "MMXP 7" in written, "and not MUME's marked line: %s" % [written])
	var named: Dictionary = {"status": "done", "lines": [line]}
	check(AutoFilter.answer_lines(QuietRead.LEVEL_REQUEST, named, false).is_empty(), "a marked line with no figures heard is not written")
	var set_read: Dictionary = {"status": "done", "lines": ["MMAB reference Str:17 Int:14 Wis:11 Dex:15 Con:18 Wil:11 Per:10"]}
	check(AutoFilter.answer_lines("info MMAB reference %B", set_read, false).is_empty(), "nor the marked line of an ability set")

## Every other sender of FIX.213's inventory through its own path: one labelled line each.
func other_senders() -> void:
	var autos: AutoCommands = app.session_controller.auto_commands
	var console: ConsolePanel = app.console
	# In the game, with MMapper's quiet reads and trade operations: the level check goes as the character comes in,
	# the skills and the character sheet's `stat` with the first room after it.
	var from: int = console.lines_of("log").size()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "quiet": 1, "trade": 1}]])
	link.feed([[Protocol.ROOM_INFO, {"num": 701, "name": "Old East Road", "exits": {}}]])
	# FIX.714: the gate holds every automatic command until the room's people are known again in the game (FIX.751).
	link.feed([ProtocolFrames.room_chars_set([])])
	await settle(3)
	var quiet_sent: Array = []
	for one: Array in link.packages:
		if one[0] == Protocol.MMAPPER_INPUT_QUIET:
			quiet_sent.append(str(one[1]["text"]))
	var said: PackedStringArray = log_since(from)
	check(quiet_sent.size() == 1 and str(quiet_sent[0]).begins_with("info MMXP"), "the level check went as a quiet read: %s" % [quiet_sent])
	check(has_line(said, "· info MMXP (auto: level check)"), "the level check says itself: %s" % [said])
	# FIX.714: the skills' `prac` and the sheet's `stat` wait their turn unsaid and say themselves as each goes, one
	# read out at a time (FIX.751).
	check(not has_line(said, "· prac (auto: skills)") and not has_line(said, "· stat (auto: character sheet)"),
		"the owed reads behind it say nothing while they wait: %s" % [said])
	await answer_level()
	await answer_out()
	said = log_since(from)
	check(has_line(said, "· prac (auto: skills)"), "the skills' `prac`, waiting its turn, says itself: %s" % [said])
	check(has_line(said, "· stat (auto: character sheet)"), "the character sheet's `stat` says itself: %s" % [said])
	await answer_out()
	# The player's own "Refresh skills" (KnownSkills.request()) is a click: no line.
	from = console.lines_of("log").size()
	app.session_controller.skills.asked = null
	app.session_controller.quiet.queue.clear()
	app.session_controller.skills.request()
	check(log_since(from).is_empty(), "the player's Refresh skills writes none: %s" % [log_since(from)])
	await answer_all_out()

	# The Inventory window's own listings: its 10 s poll, then repeats within a minute coalesced.
	var inventory: Node = null
	for feature: Node in app.features:
		if feature.has_method("request_inventory_poll"):
			inventory = feature
	check(inventory != null, "the inventory feature is there")
	if inventory == null:
		return
	inventory.window.visible = true
	# No listing for longer than the poll's 10 s, however soon after the start this runs.
	inventory.model.inventory_ms = -1000000
	from = console.lines_of("log").size()
	link.sent.clear()
	var polled: bool = inventory.request_inventory_poll()
	var asked_quietly: Dictionary = app.session_controller.quiet.out
	check(polled and link.sent.is_empty() and str(asked_quietly.get("text", "")) == "inventory",
		"the window's poll asks for the inventory as a quiet read: %s, %s" % [link.sent, asked_quietly.get("text")])
	check(log_since(from) == PackedStringArray(["· inventory (auto: inventory window)"]), "and says so, labelled: %s" % [log_since(from)])
	var entry: Dictionary = console.log_entries[-1]
	check("auto:inventory-window" in entry.get("tags", []), "tagged with its source: %s" % [entry.get("tags")])
	var held: String = app.session_controller.quiet.gate.auto_wait()
	check(held == SessionGate.UNANSWERED, "the client's own gate holds while the read is out: '%s'" % held)
	await answer_out()
	from = console.lines_of("log").size()
	for i: int in range(5):
		at += 10000
		inventory.read("inventory")
	check(log_since(from).is_empty(), "five more within the minute write no line: %s" % [log_since(from)])
	at += 15000
	inventory.read("inventory")
	check(log_since(from) == PackedStringArray(["· inventory ×6 (auto: inventory window)"]), "the next after the minute carries the count: %s" % [log_since(from)])
	from = console.lines_of("log").size()
	inventory.read("equipment")
	check(log_since(from) == PackedStringArray(["· equipment (auto: inventory window)"]), "another command of the same source is its own line: %s" % [log_since(from)])
	inventory.window.visible = false

	# A command typed on the command line writes no (auto) line, the same words included.
	from = console.lines_of("log").size()
	link.sent.clear()
	app.session_controller.run_line("inventory")
	check(link.sent == ["inventory"] and log_since(from).is_empty(), "a typed `inventory` writes none: %s" % [log_since(from)])

	# The shop window's `list` as it opens (MMapper.Trade.Request shop.list); its filter, typed, writes none.
	var trade: TradeWindows = app.trade_windows
	from = console.lines_of("log").size()
	link.packages.clear()
	trade.open_shop("shopkeeper")
	var asked: Array = []
	for one: Array in link.packages:
		if one[0] == TradeState.REQUEST:
			asked.append(str(one[1]["action"]))
	check(asked == ["shop.list"], "the shop asks for its list as it opens: %s" % [asked])
	check(log_since(from) == PackedStringArray(["· list (auto: shop window)"]), "and says so: %s" % [log_since(from)])
	finish_trade(trade)
	from = console.lines_of("log").size()
	trade.open_guild("guildmaster")
	check(has_line(log_since(from), "· prac (auto: guild window)"), "the guild window's table: %s" % [log_since(from)])
	finish_trade(trade)
	from = console.lines_of("log").size()
	trade.open_trophies()
	check(has_line(log_since(from), "· trop (auto: trophies window)"), "the trophies window's list: %s" % [log_since(from)])
	finish_trade(trade)
	# Character > Log off… at an inn: the dialog asks the innkeeper's offer as it opens.
	var log_off: LogOffController = app.start_controller.log_off
	if log_off != null:
		log_off.inn_override = true
		from = console.lines_of("log").size()
		log_off.open()
		check(has_line(log_since(from), "· offer (auto: log off dialog)"), "the log off dialog's offer: %s" % [log_since(from)])
		if log_off.dialog != null:
			log_off.dialog.visible = false
		log_off.inn_override = null
	finish_trade(trade)

	# The character select's `list` at the menu after a rent (FIX.145).
	from = console.lines_of("log").size()
	link.sent.clear()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "rented", "echo": true, "quiet": 1, "trade": 1}]])
	await settle(2)
	check(link.sent.has("list"), "the character select asks for its list at the menu: %s" % [link.sent])
	check(has_line(log_since(from), "· list (auto: character select)"), "and says so: %s" % [log_since(from)])
	var all_labels: Dictionary = {}
	for one: Dictionary in console.log_entries:
		if "auto" in one.get("tags", []):
			all_labels[str(one["source"])] = true
	check(all_labels.size() >= 10, "ten sources wrote their lines: %s" % [all_labels.keys()])

## MMapper's answer that the window's request is done, so that the next may go.
func finish_trade(trade: TradeWindows) -> void:
	if trade.state.busy():
		link.feed([["MMapper.Trade.Operation", {"id": trade.state.current, "status": "done"}]])
	trade.close_all()

## The (auto) lines' filter (FEAT.36), on the Log tab as other_senders() left it.
func log_filter() -> void:
	var console: ConsolePanel = app.console
	var autos: AutoCommands = app.session_controller.auto_commands
	var before: PackedStringArray = console.lines_of("log").duplicate()
	var world_lines := PackedStringArray()
	var auto_count: int = 0
	for line: String in before:
		if line.contains("(auto: "):
			auto_count += 1
		else:
			world_lines.append(line)
	check(auto_count >= 10 and not world_lines.is_empty(), "the Log has (auto) lines and the world's: %d, %d" % [auto_count, world_lines.size()])
	var main_before: int = console.lines_of("main").size()

	# All of them left out.
	console.auto_filter.set_shown("", false)
	var hidden_all: PackedStringArray = console.lines_of("log")
	check(count_in("\n".join(hidden_all), "(auto: ") == 0, "all (auto) lines left out: %s" % [hidden_all])
	check(hidden_all == world_lines, "the world's Log lines unchanged, in order: %d of %d" % [hidden_all.size(), world_lines.size()])
	check(console.log_entries.size() == hidden_all.size(), "an entry per line shown: %d, %d" % [console.log_entries.size(), hidden_all.size()])
	for entry: Dictionary in console.log_entries:
		check(not AutoCommands.TAG in entry.get("tags", []), "no (auto) entry among those shown: %s" % [entry])

	# Written while hidden: AutoCommands writes as before (the sending is not the filter's), no line shows, Main unchanged.
	at += AutoCommands.COALESCE_MS + 1
	var written_before: int = autos.lines_written
	autos.note("stat", AutoCommands.SOURCE_CHARACTER_SHEET)
	autos.note("inventory", AutoCommands.SOURCE_INVENTORY)
	check(autos.lines_written > written_before, "AutoCommands still writes them (it is not the filter): %d" % autos.lines_written)
	check(count_in(log_tab(), "(auto: ") == 0, "nothing of theirs in the Log tab while hidden: %s" % [log_tab()])
	log_line("A raven caws.")
	await settle(2)
	check(log_tab().contains("A raven caws."), "a world line written meanwhile is shown")
	check(console.lines_of("main").size() >= main_before, "Main unchanged by the filter")

	# Shown again: everything back, the meanwhile lines in their place.
	console.auto_filter.set_shown("", true)
	var shown: String = log_tab()
	check(count_in(shown, "(auto: ") >= auto_count + 2, "the (auto) lines back, those written meanwhile too: %d" % count_in(shown, "(auto: "))
	check(shown.find("(auto: character sheet)", shown.find("(auto: character select)")) >= 0 and shown.find("A raven caws.") > shown.rfind("(auto: character sheet)"),
		"in their places, before the raven: %s" % [shown.right(400)])
	check(console.log_entries.size() == console.lines_of("log").size(), "an entry per line again")

	# One source: the inventory window's only.
	console.auto_filter.set_shown(AutoCommands.SOURCE_INVENTORY, false)
	var one: String = log_tab()
	check(count_in(one, "(auto: inventory window)") == 0 and count_in(one, "(auto: collector)") == 1 and one.contains("(auto: shop window)"),
		"only the inventory window's left out: %s" % [one.right(400)])
	check(not console.auto_filter.shown(AutoCommands.SOURCE_INVENTORY) and console.auto_filter.shown(), "said by the filter")

	# The settings: kept, and taken back.
	var kept: Dictionary = console.auto_filter.settings()
	check(kept == {"in_log": true, "in_transcript": true, "hidden": ["inventory window"]}, "kept for the settings file: %s" % [kept])
	check(app.settings.saved().get("log_auto") == kept, "in the user settings: %s" % [app.settings.saved().get("log_auto")])
	console.auto_filter.restore({})
	check(count_in(log_tab(), "(auto: ") == 0, "no setting leaves them all out")
	console.auto_filter.restore({"all": true, "hidden": []})
	check(count_in(log_tab(), "(auto: ") == 0, "the old setting, a default and no choice, leaves them out too")
	console.auto_filter.restore(JSON.parse_string(JSON.stringify(kept)))
	check(count_in(log_tab(), "(auto: inventory window)") == 0 and console.auto_filter.shown(), "taken back from the file: %s" % [console.auto_filter.settings()])
	console.auto_filter.restore({"in_log": false, "hidden": []})
	check(count_in(log_tab(), "(auto: ") == 0, "all hidden, from the file")

	# The Log & Transcript settings (FEAT.57; the Log's menu had these checks before): its checks, and a click on one.
	var dialog: LogSettingsDialog = app.session_controller.log_settings
	dialog.refresh()
	var all_box := dialog.controls.get("auto") as CheckBox
	check(all_box != null and not all_box.button_pressed, "the settings' All check, unticked")
	var inv_box := dialog.controls.get("auto:" + AutoCommands.SOURCE_INVENTORY) as CheckBox
	# The words stand in the check's row, not on the box (the settings rows of the UI package, 2026-12-03).
	var inv_row: SettingsWindow.Row = SettingsWindow.row_of(inv_box) if inv_box != null else null
	var inv_words: String = inv_row.words.text if inv_row != null else ""
	check(inv_box != null and inv_box.disabled and inv_words == "Inventory window", "a source's check, greyed while all are out: %s" % inv_words)
	all_box.button_pressed = true
	check(console.auto_filter.shown() and count_in(log_tab(), "(auto: ") > 0, "the All check shows them again")
	(dialog.controls.get("auto:" + AutoCommands.SOURCE_COLLECTOR) as CheckBox).button_pressed = false
	check(not console.auto_filter.shown(AutoCommands.SOURCE_COLLECTOR) and count_in(log_tab(), "(auto: collector)") == 0, "a source's check leaves its lines out")
	console.auto_filter.restore({"in_log": true})
