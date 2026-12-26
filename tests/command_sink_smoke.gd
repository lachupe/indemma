# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var link := OfflineLink.new()
var events: Array[String] = []
var sink: CommandSink

func _initialize() -> void: call_deferred("run")

func fresh(remote_echo: bool = true) -> void:
	link.attached = true
	link.driving = true
	link.sent.clear()
	events.clear()
	sink = CommandSink.over(link)
	sink.echo = func(text: String) -> void: events.append("echo:" + text)
	sink.notice = func(text: String, _color: String) -> void: events.append("notice:" + text)
	sink.remote_echo = func() -> bool: return remote_echo
	sink.taps = [
		func(text: String) -> void: events.append("capture:" + text),
		func(text: String) -> void: events.append("actions:" + text),
		func(text: String) -> void: events.append("navigator:" + text)]
	sink.on_unechoed = func(said: String) -> void: events.append("unechoed:" + said)

func boundaries() -> void:
	fresh()
	var reads := QuietRead.new()
	reads.playing = true
	reads.quiet = 1
	reads.may_send = func() -> bool: return true
	reads.send_package = link.send_package
	for text: String in ["a\rb", "a\nb", "a\r\nb"]:
		check(not sink.send_login(text, false) and not sink.send_typed_login(text), "reject multiline credentials")
		check(reads.ask(text) == QuietRead.Way.NONE, "reject multiline quiet reads")
	check(events.is_empty() and link.sent.is_empty() and link.packages.is_empty(), "invalid commands never reach observers or transport")
	check(reads.ask("look") == QuietRead.Way.QUIET, "a valid read still goes")
	reads.free()
	var manual: Array[String] = []
	sink.player_sent = func(text: String) -> void: manual.append(text)
	sink.send_auto_by("outer", "test", func() -> bool:
		sink.send_auto("inner", "test")
		return sink.send("outer"))
	sink.send("manual")
	check(manual == ["manual"] and link.sent == ["inner", "outer", "manual"], "nested automatic commands preserve their caller")

func run() -> void:
	boundaries()
	fresh()
	link.attached = false
	check(not sink.send("x") and link.sent.is_empty(), "not open: nothing sent")
	check(events == ["notice:" + CommandSink.NOT_CONNECTED], "not open: the notice, no tap: %s" % [events])
	check(not sink.driving() and sink.refusal() == CommandSink.NOT_CONNECTED, "not open: not driving")

	fresh()
	link.driving = false
	check(not sink.send("x") and link.sent.is_empty(), "observing: nothing sent")
	check(events == ["notice:" + CommandSink.OBSERVING], "observing: the notice: %s" % [events])
	check(not sink.driving() and sink.refusal() == CommandSink.OBSERVING, "observing: not driving")

	fresh()
	check(sink.driving() and sink.refusal().is_empty(), "driving")
	check(sink.send("x"), "driving: sent")
	check(events == ["echo:> x", "capture:x", "actions:x", "navigator:x"], "echo, then the taps in order: %s" % [events])
	check(link.sent == ["x"], "one send_command: %s" % [link.sent])

	fresh()
	check(sink.send("quiet", false) and events == ["capture:quiet", "actions:quiet", "navigator:quiet"], "echo false: taps, no echo: %s" % [events])

	fresh(false)
	check(sink.send("secret") and events == ["unechoed:"] and link.sent == ["secret"], "remote echo off: no echo, no taps, unechoed(\"\"): %s" % [events])

	fresh()
	check(sink.send_login("hunter2", true) and events == ["unechoed:"] and link.sent == ["hunter2"],
		"a secret login answer: no echo, no taps, unechoed(\"\"): %s" % [events])
	fresh()
	check(sink.send_login("Gandalf", false) and events == ["echo:> Gandalf", "unechoed:Gandalf"] and link.sent == ["Gandalf"],
		"a login name: echoed, noted with its text: %s" % [events])
	fresh()
	link.driving = false
	check(not sink.send_login("Gandalf", false) and events == ["notice:" + CommandSink.OBSERVING] and link.sent.is_empty(),
		"a login answer is refused when observing")

	fresh()
	sink.world_wait = func() -> String: return "Preparing the world · 40 %"
	check(sink.entry_refusal() == "Preparing the world · 40 %", "the entry gate says why a character may not go in yet")
	check(not sink.send_login("hunter2", true) and not sink.send_entry("play Gandalf") and link.sent.is_empty() and events.is_empty(),
		"while the world is prepared a window's pass phrase and its Play send nothing (FIX.1009): %s" % [link.sent])
	check(sink.send_login("Gandalf", false) and link.sent == ["Gandalf"], "the name step still goes: it puts nobody in the game")
	check(sink.send_typed_login("typed") and link.sent == ["Gandalf", "typed"], "a pass phrase typed on the command line is not held (ADR 0242 item 9)")
	sink.world_wait = func() -> String: return ""
	link.sent.clear()
	check(sink.send_login("hunter2", true) and sink.send_entry("play Gandalf") and link.sent == ["hunter2", "play Gandalf"],
		"once ready both go exactly once, in order")

	check_rule_source()
	check_auto_rule()
	check_release()

	link.free()
	if failed:
		end_test(1)
		return
	print("PASS: the command sink: guard and notices, echo, taps in order, secret login answers")
	end_test(0)

func check_rule_source() -> void:
	fresh()
	check(sink.send("examine a\nb\r\nc\rd") and link.sent == ["examine a b c d"] and events[0] == "echo:> examine a b c d", "one line, whatever it holds: %s %s" % [link.sent, events])
	fresh()
	var running: Array[String] = [""]
	var stirred: Array[String] = []
	sink.player_sent = func(text: String) -> void: stirred.append(text)
	sink.rule_source = func() -> String: return running[0]
	check(sink.send("look") and events[0] == "echo:> look" and stirred == ["look"], "the player's own line: no source, and it is input: %s %s" % [events, stirred])
	running[0] = "action heal"
	events.clear()
	check(sink.send("cast heal") and events[0] == "echo:> cast heal (action heal)", "a rule's line is echoed with its source: %s" % [events])
	check(link.sent == ["look", "cast heal"] and "capture:cast heal" in events, "and sent without it: %s" % [link.sent])
	check(stirred == ["look"], "a rule's line is not the player's input: %s" % [stirred])

func check_auto_rule() -> void:
	for source: String in AutoCommands.SOURCES:
		fresh()
		var autos := AutoCommands.new()
		var lines: Array[Dictionary] = []
		autos.write = func(text: String, _color: String, entry: Dictionary) -> void:
			lines.append({"text": text, "entry": entry})
		sink.auto_commands = autos
		check(sink.send_auto("look", source) and link.sent == ["look"], "%s: sent once" % source)
		check(lines.size() == 1, "%s: one Log line, got %d" % [source, lines.size()])
		if lines.size() == 1:
			var tags: Array = lines[0]["entry"]["tags"]
			check("auto:" + source.replace(" ", "-") in tags and "auto" in tags, "%s: tagged: %s" % [source, tags])
			check(str(lines[0]["text"]) == "· look (auto: %s)" % source, "%s: the words: %s" % [source, lines[0]["text"]])
		check(sink.send_auto("look", source) and link.sent == ["look", "look"] and lines.size() == 1,
			"%s: a repeat inside COALESCE_MS is sent but not written again" % source)
		fresh()
		link.driving = false
		sink.auto_commands = autos
		lines.clear()
		check(not sink.send_auto("look", source, "a look") and link.sent.is_empty() and lines.is_empty(),
			"%s: observing sends nothing and writes no line" % source)
		autos.free()
	fresh()
	check(not sink.note_auto("x", "collector"), "no auto rule wired: no line, no error")

func check_release() -> void:
	fresh()
	sink.world_wait = func() -> String: return ""
	sink.auto_wait = func() -> String: return ""
	sink.player_sent = func(_text: String) -> void: pass
	var autos := AutoCommands.new()
	sink.auto_commands = autos
	sink.release()
	var held: Array[String] = []
	for property: Dictionary in sink.get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = sink.get(property["name"])
		if (value is Callable and (value as Callable).is_valid()) or (value is Array and not (value as Array).is_empty()) or (value is Object and value != null):
			held.append(property["name"])
	check(held.is_empty(), "release() lets go of every hook, so no lambda keeps the session alive (FIX.1115): %s" % [held])
	check(not sink.send("x") and sink.link() == null, "a released sink sends nothing")
	autos.free()
