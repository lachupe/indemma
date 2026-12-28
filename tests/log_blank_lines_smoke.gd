# tier: fast own
extends "res://tests/test_support.gd"

const Bytes = preload("res://tests/mume_session_bytes.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func from_core(bytes: PackedByteArray) -> Array[Array]:
	var seen: Array[Array] = []
	var core := MumeLink.new()
	var transport := CoreTransport.new()
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	core.use_transport(transport)
	root.add_child(core)
	core.set_process(false)
	PackageRouter.of(core).on_every(func(package: String, payload: Variant) -> void:
		if package in [Protocol.MMAPPER_LOG_LINE, Protocol.MMAPPER_TERMINAL_OUTPUT, Protocol.MMAPPER_XML_ELEMENT]:
			seen.append([package, payload]))
	core.open()
	transport.flush()
	transport.feed_from_mud(Bytes.will_gmcp())
	transport.flush()
	seen.clear()
	transport.feed_from_mud(bytes)
	transport.clock.advance(0.5)
	transport.flush()
	core.close()
	core.queue_free()
	await process_frame
	return seen

func played() -> PackedByteArray:
	var out := Bytes.prompt()
	for block: String in ["<tell>\u001b[32mOrin tells you 'hi'\u001b[0m</tell>",
			"<tell>\u001b[32mKili tells you 'meet me at the bridge\r\nbefore the sun is down'\u001b[0m</tell>", "<narrate>Orin narrates 'anyone near the ford?'</narrate>", "You are hungry.",
			"The notice reads:\r\nFirst paragraph.\r\n\r\nSecond paragraph."]:
		out.append_array(("\r\n" + block + "\r\n").to_utf8_buffer())
		out.append_array(Bytes.prompt())
	return out

func logged(words: String) -> String:
	for line: String in app.console.lines_of("log"):
		if line.contains(words) and not line.contains("Mark "):
			return ConsolePanel.strip_bbcode(line)
	return ""

func run() -> void:
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("log_blank_lines_smoke: skipped: %s" % missing)
		end_test(0)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.session_controller.auto_commands.write = Callable()
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "log": 1}]])
	await settle(2)
	app.commands.engine.run_client("mark", "^$1 tells you=green bold notice {$1}")
	app.commands.engine.run_client("mark", "^$1 narrates=yellow")
	app.commands.engine.run_client("mark", "^You are hungry.=red")
	for package: Array in await from_core(played()):
		link.feed([package])
	await settle(2)
	for marked: Array in [["tells you 'hi'", "green"], ["at the bridge before the sun", "green"], ["narrates 'anyone", "yellow"], ["You are hungry.", "red"]]:
		var words: String = marked[0]
		var shown: String = logged(words)
		check(not shown.is_empty() and not shown.contains("\n"), "\"%s\" stands in the Log with no empty line: %s" % [words, JSON.stringify(shown)])
		var colour: String = LineFates.PALETTE[marked[1]]
		check(Array(app.console.lines_of("log")).any(func(line: String) -> bool: return line.contains(colour) and ConsolePanel.strip_bbcode(line).contains(words)),
			"\"%s\" is highlighted, so the check is of a marked line" % words)
	var main: PackedStringArray = []
	for line: String in app.console.lines_of("main"):
		main.append(ConsolePanel.strip_bbcode(line).strip_edges())
	var told: int = main.find("Orin tells you 'hi'")
	check(told > 0 and told + 1 < main.size() and not main[told - 1].is_empty() and not main[told + 1].is_empty(),
		"the full transcript has no empty line around the tell: %s" % [main])
	for line: String in app.console.lines_of("log"):
		check(not ConsolePanel.strip_bbcode(line).strip_edges().is_empty(), "the Log has no empty line")
	var row: int = main.find("Kili tells you 'meet me at the bridge")
	check(row > 0 and row + 2 < main.size() and not main[row - 1].is_empty() and main[row + 1] == "before the sun is down'" and not main[row + 2].is_empty(),
		"the full transcript adds no empty line in or around the wrapped tell: %s" % [main])
	var comms: PackedStringArray = []
	for line: String in app.console.lines_of("comms"):
		comms.append(ConsolePanel.strip_bbcode(line))
	for message: Dictionary in app.readers.comms_feed.messages_for("tell"):
		comms.append(str(message.get("plain", "")))
	var heard: Array = Array(comms).filter(func(line: String) -> bool: return line.contains("at the bridge"))
	check(heard.size() == 2 and heard.all(func(line: String) -> bool: return not line.ends_with("\n") and not line.contains("\n\n")),
		"Communications holds the wrapped tell with no empty line: %s" % [comms])
	var first: int = main.find("First paragraph.")
	check(first >= 0 and first + 2 < main.size() and main[first + 1].is_empty() and main[first + 2] == "Second paragraph.",
		"the empty line inside MUME's page stays: %s" % [main])
	wrapped_in_communications()
	print("log_blank_lines_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func wrapped_in_communications() -> void:
	var green: String = "\u001b[32m"
	var reset: String = "\u001b[0m"
	var two: String = "%sBalin tells you 'wait by the \r\n  old ford'%s" % [green, reset]
	var three: String = "%sDwalin tells%s\r\n%syou 'the road%s\r\n%sis closed'%s\r\n" % [green, reset, green, reset, green, reset]
	var blank: String = "%sGloin tells you 'first part\r\n%s \r\n\r\n%ssecond part'%s" % [green, reset, green, reset]
	var wanted: PackedStringArray = ["Balin tells you 'wait by the old ford'", "Dwalin tells you 'the road is closed'",
		"Gloin tells you 'first part second part'"]
	for said: Array in [["Balin", two], ["Dwalin", three], ["Gloin", blank]]:
		app.session_controller.on_speech_heard({"tag": "tell", "text": said[1], "children": [{"tag": "character", "text": said[0]}]})
	app.session_controller.on_channel_text({"channel": "tells", "talker": "Balin", "text": "Balin tells you 'wait\r\nby the old ford'"})
	app.session_controller.on_channel_text({"channel": "tales", "talker": "Ori", "text": "%sOri narrates 'orcs near\r\nthe pass'%s" % [green, reset]})
	app.session_controller.on_group_tell(Protocol.MMAPPER_COMM_GROUP, {"speaker": "Nori", "text": "rest here\r\n\r\nfor now"})
	var feed: CommsFeed = app.readers.comms_feed
	var told: Array[Dictionary] = feed.messages_for("tell").filter(func(entry: Dictionary) -> bool: return str(entry["speaker"]) in ["Balin", "Dwalin", "Gloin"])
	var plain: Array = told.map(func(entry: Dictionary) -> String: return str(entry["plain"]))
	check(plain == Array(wanted), "each wrapped tell is one line and one entry, with its speaker: %s" % JSON.stringify(plain))
	check(told.all(func(entry: Dictionary) -> bool: return not str(entry["bbcode"]).contains("\n") and str(entry["bbcode"]).contains("[color=")),
		"the drawer's text is one coloured line: %s" % JSON.stringify(told.map(func(entry: Dictionary) -> String: return str(entry["bbcode"]))))
	for other: Array in [["narrate", "Ori narrates 'orcs near the pass'"], ["group", "Nori tells the group 'rest here for now'"]]:
		var held: Array = feed.messages_for(other[0]).map(func(entry: Dictionary) -> String: return str(entry["plain"]))
		check(held.has(other[1]), "the %s message is one line: %s" % [other[0], JSON.stringify(held)])
	var tab: Array = Array(app.console.lines_of("comms")).map(func(line: String) -> String: return ConsolePanel.strip_bbcode(line))
	var floating: Array = Array(app.hud.messages.lines())
	for line: String in wanted:
		check(tab.has(line), "the comms tab holds one line \"%s\": %s" % [line, JSON.stringify(tab)])
		check(floating.has(line), "the floating tell is one line \"%s\": %s" % [line, JSON.stringify(floating)])
