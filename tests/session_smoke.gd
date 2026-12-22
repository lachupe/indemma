# tier: fast
extends "res://tests/test_support.gd"

# Checks the frontend-protocol client without a live MMapper: message decoding, room
# identity resolution, ANSI conversion and the transcript's line handling.

func _initialize() -> void:
	call_deferred("run")

var failed: bool = false

## A failed check is reported and the test runs on to its end, which gives the verdict (as creatures_smoke): ending
## it here left awaited checks running on in the shared runner after the verdict, on nodes the runner had freed.
func catalogue_fixture() -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	# Local ids are MMapper's persistent map-file ids; remote ids are MUME's. They are
	# unrelated number spaces, and deliberately overlap here so a mix-up would show.
	catalogue.room_table.add(room_record("113039", {"room_id": "113039", "server_id": "14199635", "name": "Black Hill Market Square", "exits": {}}))
	catalogue.room_table.add(room_record("4711", {"room_id": "4711", "server_id": "", "name": "A forest path", "exits": {}}))
	catalogue.room_table.set_server("113039", "14199635")
	return catalogue

func run() -> void:
	ansi_checks()
	link_checks()
	resolve_checks()
	await console_checks()
	await history_checks()
	print("session smoke OK")
	end_test(1 if failed else 0)

func ansi_checks() -> void:
	var ansi := AnsiText.new()
	var escape: String = AnsiText.ESCAPE

	check(ansi.to_bbcode("plain") == "plain", "text without escapes is unchanged")
	check("[lb]" in ansi.to_bbcode("a [tag] b"), "bbcode markup in game text is escaped")

	ansi.reset()
	var red: String = ansi.to_bbcode(escape + "[31mdanger" + escape + "[0m")
	check("[color=#cc0000]danger[/color]" in red, "foreground colour is converted")

	# Colour has to survive across chunks: MMapper delivers output in pieces that are not
	# whole lines, and the transcript converts one line at a time.
	ansi.reset()
	var opened: String = ansi.to_bbcode(escape + "[32m")
	check(opened.is_empty(), "an escape with no text emits nothing")
	check("[color=#4e9a06]still green[/color]" in ansi.to_bbcode("still green"), "colour carries into the next chunk")
	ansi.to_bbcode(escape + "[0m")
	check(ansi.to_bbcode("after") == "after", "reset clears the carried colour")

	# Bold selects the bright half of the palette, which is how MUME's white-on-cyan
	# status lines are meant to look.
	ansi.reset()
	check("#eeeeec" in ansi.to_bbcode(escape + "[1;37mbright"), "bold picks the bright palette")

	ansi.reset()
	check("[bgcolor=#06989a]" in ansi.to_bbcode(escape + "[46mband"), "background colour is converted")

	# Non-SGR sequences must be discarded rather than printed.
	ansi.reset()
	check(ansi.to_bbcode(escape + "[2Jcleared") == "cleared", "non-SGR escapes are dropped")
	check(ansi.to_bbcode(escape + "]0;title") == "0;title", "a non-CSI escape consumes only its introducer")

	# A sorted tab's line is trimmed as strip_edges() would, and keeps its escapes: the colour
	# opened ahead of the first word and the reset after the last belong to it.
	var told: String = escape + "[33m  Gandalf tells you 'fly'  " + escape + "[0m\n"
	check(AnsiText.trim(told) == escape + "[33mGandalf tells you 'fly'" + escape + "[0m",
		"trim takes the blanks off what is shown and keeps the escapes: %s" % AnsiText.trim(told).c_escape())
	check(AnsiText.trim("  plain\n") == "plain", "trim of plain text is strip_edges()")
	check(AnsiText.trim(escape + "[0m \n").is_empty(), "a line with nothing to show trims to nothing")

func link_checks() -> void:
	var link := MumeLink.new()
	var seen: Array = []
	link.terminal_output.connect(func(text: String, source: String, go_ahead: bool) -> void:
		seen.append([text, source, go_ahead])
	)
	var positions: Array = []
	link.position_changed.connect(func(payload: Dictionary) -> void: positions.append(payload))
	var errors: Array = []
	link.protocol_error.connect(func(code: String, _message: String) -> void: errors.append(code))

	link.receive('MMapper.Terminal.Output {"text":"hello\\n","source":"mud","goAhead":false}')
	check(seen.size() == 1 and seen[0][0] == "hello\n" and seen[0][1] == "mud", "terminal output is decoded")

	link.receive('MMapper.Terminal.Output {"text":"HP:Fine> ","source":"mud","goAhead":true}')
	check(seen[1][2] == true, "a prompt is marked by goAhead, not by its text")

	link.receive('MMapper.Map.Position {"serverId":14199635,"externalId":113039,"id":20879}')
	check(positions.size() == 1 and int(positions[0]["serverId"]) == 14199635, "position is decoded")

	link.receive('MMapper.Session.Error {"code":"read-only","message":"nope"}')
	check(errors == ["read-only"], "protocol errors are surfaced")

	# MMapper decides who may send input, and can change it mid-session when the client
	# that was driving disconnects.
	check(not link.is_driving(), "a client observes until told otherwise")
	link.receive('MMapper.Session.State {"upstream":"connected","role":"driving"}')
	check(link.role == "driving", "the role is taken from session state")
	link.receive('MMapper.Session.State {"upstream":"connected","role":"observing"}')
	check(link.role == "observing", "the role can be revoked")

	# A package with no payload is legal GMCP and must not be treated as a failure.
	var packages: Array = []
	link.package_received.connect(func(package: String, _payload: Variant) -> void: packages.append(package))
	link.receive("Core.Goodbye")
	check(packages.back() == "Core.Goodbye", "a package without a payload is accepted")

	link.receive("Char.Vitals {this is not json}")
	check(packages.back() == "Core.Goodbye", "an unparsable payload is dropped, not dispatched")

	# Comm.Channel and Room.Known are subscribed so that a frontend can have them, and each has a
	# signal of its own that the map explorer's stubs listen to.
	var speech: Array = []
	link.channel_text.connect(func(payload: Dictionary) -> void: speech.append(payload))
	var known: Array = []
	link.rooms_known.connect(func(package: String, _payload: Variant) -> void: known.append(package))
	link.receive('Comm.Channel.Text {"channel":"tells","talker":"Gandalf","text":"Gandalf tells you \'Fly!\'"}')
	check(speech.size() == 1 and str(speech[0]["channel"]) == "tells", "channel speech reaches its signal")
	link.receive('Room.Known.Add {"id":1}')
	link.receive('Room.Known.List []')
	check(known == ["Room.Known.Add", "Room.Known.List"], "the known rooms reach theirs: %s" % str(known))
	check(packages.back() == "Room.Known.List", "and both still reach the catch-all")
	link.free()

func resolve_checks() -> void:
	var catalogue := catalogue_fixture()

	var by_server: String = MapMatch.new().resolve_room(catalogue, {"serverId": 14199635, "externalId": 113039, "id": 20879})
	check(by_server == "113039", "the server id resolves to the local room")

	# MUME does not always supply a room id; MMapper then omits the field, and MMapper's map id names no room here
	# (ADR 0169): the position places no body.
	check(MapMatch.new().resolve_room(catalogue, {"externalId": 4711, "id": 3}).is_empty(), "without a server id no room is resolved")

	# The session-local id must never be used as an identity: 20879 is a valid handle in
	# the payload above, and resolving by it would silently pick the wrong room or none.
	check(MapMatch.new().resolve_room(catalogue, {"id": 113039}).is_empty(), "the session-local id is not an identity")
	check(MapMatch.new().resolve_room(catalogue, {"serverId": 14199635.0}) == "113039", "the wire's float id resolves too")
	check(MapMatch.new().resolve_room(catalogue, {"serverId": 999999}).is_empty(), "an unknown room resolves to nothing")
	check(MapMatch.new().resolve_room(null, {"serverId": 14199635}).is_empty(), "no catalogue resolves to nothing")

func console_checks() -> void:
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame

	# Output arrives in chunks that are not aligned to lines.
	console.write("one\ntwo\nthr")
	check(console.all_lines().size() == 2, "only completed lines are committed")
	check(console._pending == "thr", "the unfinished line is held back")
	console.write("ee\n")
	check(console.all_lines().size() == 3 and console.all_lines()[2] == "three", "a split line is reassembled")

	console.write("HP:Fine> ")
	check(console._pending == "HP:Fine> ", "a prompt is shown without being committed")
	await process_frame
	check(console.transcript.get_parsed_text().ends_with("HP:Fine> "), "the prompt is rendered")

	console.transcript.select_all()
	var selected: String = console.transcript.get_selected_text()
	console.write_notice("connected")
	await process_frame
	check(not selected.is_empty() and console.transcript.get_selected_text() == selected, "new output preserves transcript selection for copying")
	console.focus_input()
	var copy := InputEventKey.new()
	copy.keycode = KEY_C
	copy.ctrl_pressed = true
	copy.pressed = true
	check(bound_edit(InputBindings.LINE, copy, console), "Ctrl+C on the command line is bound to #edit copy")
	if ConsolePanel.has_clipboard():
		check(DisplayServer.clipboard_get() == selected, "Ctrl+C copies transcript while command input has focus")
	else:
		print("session smoke: this display server has no clipboard, so what Ctrl+C put there is not read back")

	check(console._pending.is_empty(), "a notice finishes the line in progress")
	check(console.all_lines().size() == 5, "the prompt and the notice are both kept")

	check(console.transcript.custom_minimum_size.y >= console.line_height() * ConsolePanel.VISIBLE_LINES,
		"at least VISIBLE_LINES lines fit on screen")

	console.set_read_only(true)
	check("bserv" in console.input.placeholder_text, "the field says why input is refused")
	console.set_read_only(true, "Not connected to MMapper")
	check("Not connected" in console.input.placeholder_text and not "bserv" in console.input.placeholder_text,
		"a link that is down says so, not that another client owns the session (FIX.353)")
	console.set_read_only(false)
	check("command" in console.input.placeholder_text, "and returns to normal when driving")

	var submitted: Array[String] = []
	console.command_submitted.connect(func(text: String) -> void: submitted.append(text))
	console.submit("look")
	check(submitted == ["look"] and console.input.text.is_empty(), "submitting sends the line and clears the field")

	for index: int in range(ConsolePanel.SCROLLBACK_LINES + 50):
		console.write("line %d\n" % index)
	check(console.all_lines().size() == ConsolePanel.SCROLLBACK_LINES, "scrollback is capped")
	check(console.all_lines()[-1] == "line %d" % (ConsolePanel.SCROLLBACK_LINES + 49), "the newest line is kept")

	await sorted_colour_checks(console)
	await selection_checks(console)
	console.queue_free()

## FIX.7: the sorted tabs keep MUME's colours, converted as Main's are, from the escapes inside an
## element's text; a colour left open does not run on into the tab's next line.
func sorted_colour_checks(console: ConsolePanel) -> void:
	var escape: String = AnsiText.ESCAPE
	console.write_to("comms", escape + "[33mGandalf tells you 'fly'" + escape + "[0m\n")
	check(console.lines_of("comms")[-1] == "[color=#c4a000]Gandalf tells you 'fly'[/color]",
		"a tell keeps its colour on Comms: %s" % console.lines_of("comms")[-1])
	console.write_to("combat", escape + "[1;31mYou slash a renegade uruk")
	check(console.lines_of("combat")[-1] == "[color=#ef2929]You slash a renegade uruk[/color]",
		"a blow keeps its colour on Combat: %s" % console.lines_of("combat")[-1])
	console.write_to("combat", "The uruk parries.")
	check(console.lines_of("combat")[-1] == "The uruk parries.",
		"a colour left open on one line does not run on into the next: %s" % console.lines_of("combat")[-1])
	console.write_to("comms", escape + "[36m[x] Frodo says 'hi'" + escape + "[0m", "#8a9bb0")
	check(console.lines_of("comms")[-1] == "[color=#8a9bb0][color=#06989a][lb]x] Frodo says 'hi'[/color][/color]",
		"brackets are still escaped, and a tab's own colour is only what MUME left uncoloured: %s" % console.lines_of("comms")[-1])
	console.write_to("comms", escape + "[0m \n")
	check(console.lines_of("comms")[-1].begins_with("[color=#8a9bb0]"), "a line with nothing to show is not written")
	console.show_channel("comms")
	await process_frame
	check("Gandalf tells you 'fly'" in console.transcript.get_parsed_text() and not escape in console.transcript.get_parsed_text(),
		"Comms shows the tell without its escapes")
	console.show_channel("main")

## FIX.8: a selection in the transcript survives output arriving, old lines being trimmed off the
## top of a full scrollback, and reading another tab; once let go of, the kept lines go.
func selection_checks(console: ConsolePanel) -> void:
	await process_frame
	check(console.all_lines().size() == ConsolePanel.SCROLLBACK_LINES, "the scrollback is full, so every new line trims one")
	console.transcript.select_all()
	await process_frame
	var selected: String = console.transcript.get_selected_text()
	check(selected.contains("line %d" % (ConsolePanel.SCROLLBACK_LINES + 49)), "the whole transcript is selected")
	for index: int in 30:
		console.write("more %d\n" % index)
	await process_frame
	check(console.all_lines().size() == ConsolePanel.SCROLLBACK_LINES, "the stored scrollback is still capped")
	check(console.transcript.get_selected_text() == selected,
		"the selection survives old lines being trimmed while it is held")
	check("more 29" in console.transcript.get_parsed_text(), "and the new lines are shown below it")
	console.write("prompt> ")
	console.write("look\n")
	await process_frame
	check(console.transcript.get_selected_text() == selected, "and a prompt continued into a line")

	console.write_to("comms", "Sam says 'po-tay-toes'")
	console.show_channel("comms")
	await process_frame
	check(console.transcript.get_selected_text().is_empty(), "Comms has a label of its own, with nothing selected")
	console.transcript.select_all()
	await process_frame
	var said: String = console.transcript.get_selected_text()
	console.show_channel("main")
	console.write("while away\n")
	await process_frame
	check(console.transcript.get_selected_text() == selected, "Main's selection is still there after reading Comms")
	console.write_to("comms", "Sam says 'boil em'")
	console.show_channel("comms")
	await process_frame
	check(console.transcript.get_selected_text() == said and "boil em" in console.transcript.get_parsed_text(),
		"and Comms' is still there after reading Main, with what came meanwhile added")
	console.show_channel("main")

	# Let go of, the lines kept above the scrollback go with the next output.
	console.transcript.deselect()
	console.write("after\n")
	await process_frame
	check(console.transcript.get_paragraph_count() == ConsolePanel.SCROLLBACK_LINES,
		"once the selection is let go of, the label is back to the scrollback: %d paragraphs" % console.transcript.get_paragraph_count())
	check(console.transcript.get_parsed_text().begins_with(console.all_lines()[0]),
		"and begins with the oldest line kept: %s" % console.transcript.get_parsed_text().left(40))

	# Ctrl+V with the command line out of edit mode brings it back and pastes there.
	console.input.release_focus()
	await process_frame
	check(not console.is_typing(), "the command line has been left")
	var paste := InputEventKey.new()
	paste.keycode = KEY_V
	paste.ctrl_pressed = true
	paste.pressed = true
	check(bound_edit(InputBindings.PLAY, paste, console), "Ctrl+V in play is bound to #edit paste")
	check(console.is_typing(), "Ctrl+V anywhere brings the command line back into edit mode")
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set("say pasted")
		console.input.clear()
		console.input.release_focus()
		bound_edit(InputBindings.PLAY, paste, console)
		check(console.input.text == "say pasted", "and pastes the clipboard there: '%s'" % console.input.text)
	else:
		print("session smoke: this display server has no clipboard, so what Ctrl+V pastes is not checked")

## The command line's history, gone through as Up (recall(-1)) and Down (recall(1)) do: each tab's
## own, a line brought back selected whole, the line being typed given back past the newest, no
## password, capped, and kept in its file. The keys themselves are input_routing_smoke's.
func history_checks() -> void:
	var path: String = "user://history-smoke-%d.json" % OS.get_process_id()
	var console := ConsolePanel.new()
	console.load_history(path)
	root.add_child(console)
	await process_frame
	check(console.history_of("main").is_empty(), "with no file the history starts empty")

	for line: String in ["look", "north", "", "   ", "north", "kill orc"]:
		console.submit(line)
	check(console.history_of("main") == PackedStringArray(["look", "north", "kill orc"]),
		"Main keeps what was sent from it, but no empty line or repeat of the newest: %s" % str(console.history_of("main")))
	console.show_channel("comms")
	console.submit("tell Bob hi")
	check(console.history_of("comms") == PackedStringArray(["tell Bob hi"]) and console.history_of("main").size() == 3,
		"a line sent from Comms goes into Comms' history, not Main's")
	console.recall(-1)
	check(console.input.text == "tell Bob hi" and console.line_selected(), "Up on Comms brings back Comms' line, selected")
	console.recall(-1)
	check(console.input.text == "tell Bob hi" and console.line_selected(), "and stays on the oldest")

	console.show_channel("main")
	console.input.text = "sa"
	console.recall(-1)
	check(console.input.text == "kill orc" and console.line_selected(), "Up on Main brings back its newest line: '%s'" % console.input.text)
	console.recall(-1)
	check(console.input.text == "north" and console.line_selected(), "and Up again the one before it")
	console.recall(1)
	console.recall(1)
	check(console.input.text == "sa" and not console.input.has_selection() and console.input.caret_column == 2,
		"Down past the newest gives back the line being typed, unselected: '%s'" % console.input.text)
	console.recall(1)
	check(console.input.text == "sa", "and Down there does nothing")

	# A line brought back and changed is the line being typed: Up starts again from the newest, and
	# Down comes back to the change.
	console.recall(-1)
	console.recall(-1)
	console.input.text = "north 2"
	console.recall(-1)
	check(console.input.text == "kill orc", "Up from a changed line starts again from the newest: '%s'" % console.input.text)
	console.recall(1)
	check(console.input.text == "north 2", "and Down gives the change back: '%s'" % console.input.text)
	console.recall(-1)
	console.submit(console.input.text)
	check(console.history_of("main") == PackedStringArray(["look", "north", "kill orc"]),
		"a line sent again as it was brought back is already the newest: %s" % str(console.history_of("main")))
	console.recall(-1)
	console.recall(-1)
	console.submit(console.input.text)
	check(console.history_of("main")[-1] == "north" and console.history_of("main").size() == 4,
		"an older one sent again becomes the newest: %s" % str(console.history_of("main")))

	console.input.secret = true
	console.submit("hunter2")
	console.input.secret = false
	check(not "hunter2" in console.history_of("main"), "a password typed with echo off is not kept")

	for index: int in range(ConsolePanel.HISTORY_LINES + 20):
		console.submit("say %d" % index)
	check(console.history_of("main").size() == ConsolePanel.HISTORY_LINES, "the history is capped at HISTORY_LINES")
	check(console.history_of("main")[-1] == "say %d" % (ConsolePanel.HISTORY_LINES + 19), "and keeps the newest")
	await process_frame

	var emit_order: Array[String] = []
	var check_order: Callable = func(_t: String) -> void:
		emit_order.append("before" if console.history_of("main")[-1] != "order-probe" else "after")
	console.command_submitted.connect(check_order)
	console.submit("order-probe")
	console.command_submitted.disconnect(check_order)
	check(emit_order == ["before"] and console.history_of("main")[-1] == "order-probe",
		"command_submitted emits before history remember/save")
	await process_frame

	var reread := ConsolePanel.new()
	reread.load_history(path)
	root.add_child(reread)
	check(reread.history_of("main") == console.history_of("main") and reread.history_of("comms") == console.history_of("comms"),
		"the history is written to its file and read back tab by tab")
	check(not "hunter2" in FileAccess.get_file_as_string(path), "and the password is not in the file")
	reread.queue_free()
	console.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func bound_edit(context: String, key: InputEventKey, console: ConsolePanel) -> bool:
	var command: String = InputBindings.as_shipped().command_for(context, key)
	if not command.begins_with("#edit "):
		return false
	console.edit_command(command.trim_prefix("#edit ").strip_edges())
	return true
