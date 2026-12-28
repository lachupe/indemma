# tier: fast
extends "res://tests/test_support.gd"

# Capture mode (LiveCapture, docs/current/session-and-protocol.md, "Capture mode and the wishlist"): MUME's lines nobody knows yet, written down while
# the user plays. With a wishlist of its own and a link that only pretends: nothing is taken while the mode
# is off; a typed command or a line of MUME's that matches an entry opens a window; a window holding an
# outcome already known is thrown away; any other is written as one JSON line with the room, the character,
# the lines before and after, and the entry is marked captured, here and in status.json, which a later run
# reads back; a GMCP entry's payloads are written the first few times; output arriving in pieces and in
# colour is read as lines; the profile says whether the mode is on; and nothing is ever sent to MUME. Then
# the shipped wishlist: it loads, every pattern compiles, every id is its own. Synthetic: no map, no MMapper.
#
# And everything (the all-log, since 2026-10-02): the mode is on unless the profile said no; every line of MUME's,
# every command and every package is a line with its time in live/all-<date>-<time>.log, prompts marked, colours
# kept beside the plain text; a pass phrase is never in it by any way it could come (the controller's word that
# one went, a command told while echo is off, a command after a pass phrase prompt, a package named for a login),
# `> [not recorded]` standing for it; the buffer is written within a second by itself; a file ends at its limit
# and the next is -2; the folder keeps under its cap, oldest first, never the file being written; and the words
# for the console's header. The login window's own way is in tests/login_dialog_smoke.gd, through the controller.
#
#   ./run.sh --headless --script tests/live_capture_smoke.gd

## The test's own folder. One per process: every test run shares one user:// (~/.local/share/indemma-tests), and
## two sessions running the fast tier at once ran this test twice over one folder, each wiping the other's files
## (the flake of 2026-10-01: "MUME naming Bn moves the keys to Bn's profile", "There is already a profile called
## Gjurza"). Not a constant for that reason, though it is used as one.
var ROOT: String = "user://live_capture_smoke-%d" % OS.get_process_id()

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func records(capture: LiveCapture) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not FileAccess.file_exists(capture.file_of()):
		return found
	for line: String in FileAccess.get_file_as_string(capture.file_of()).split("\n", false):
		found.append(JSON.parse_string(line))
	return found

func mud(link: OfflineLink, text: String) -> void:
	link.terminal_output.emit(text, "mud", false)

## The all-logs under the capture's folder, by name.
func all_logs(capture: LiveCapture) -> PackedStringArray:
	var found: PackedStringArray = []
	var folder: String = capture.root.path_join("live")
	for file_name: String in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		if file_name.begins_with("all-"):
			found.append(file_name)
	found.sort()
	return found

## What is on disk of the all-logs, as it is: nothing is written for the asking.
func read_all(capture: LiveCapture) -> String:
	var text: String = ""
	for file_name: String in all_logs(capture):
		text += FileAccess.get_file_as_string(capture.root.path_join("live").path_join(file_name))
	return text

## The all-log's lines, after what is buffered was written.
func all_lines(capture: LiveCapture) -> PackedStringArray:
	capture.write_all(true)
	return read_all(capture).split("\n", false)

## The lines without their times: "< A dusty corridor", "> look"; the header as "# all-log".
func marks(lines: PackedStringArray) -> Array:
	var found: Array = []
	for line: String in lines:
		var rest: String = line.substr(line.find(" ") + 1).strip_edges(false, true)
		found.append("# all-log" if rest.begins_with("# all-log") else rest)
	return found

var stamp := RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}\\.\\d{3} \\S")

func check_triggers(capture: LiveCapture) -> void:
	var commands: Array[Dictionary] = []
	var lines: Array[Dictionary] = []
	for item: Dictionary in capture.entries:
		if item["sent"] != null:
			commands.append(item)
		if item["line"] != null:
			lines.append(item)
	check(commands == capture.command_triggers and lines == capture.line_triggers, "both trigger lists retain wishlist order")
	for package: String in ["Char", "Char.Vitals", "Char.Vitals.Update", "Char.VitalsExtra", "Room.Chars.Set"]:
		var expected: Array[String] = []
		var actual: Array[String] = []
		for item: Dictionary in capture.entries:
			if item["sent"] == null and item["line"] == null and LiveCapture.wants_package(item, package):
				expected.append(item["id"])
		for item: Dictionary in capture.package_triggers:
			if LiveCapture.wants_package(item, package):
				actual.append(item["id"])
		check(expected == actual, "same automatic captures for " + package)

func run() -> void:
	wipe(ROOT)
	DirAccess.make_dir_recursive_absolute(ROOT)
	var list: String = ROOT.path_join("wishlist.json")
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string(JSON.stringify({"entries": [
		{"id": "search-exit-found", "need": "What MUME says when a search finds a hidden exit.", "do": "search <direction>",
			"trigger": {"sent": "^sea(rch)? +(n|e|s|w|u|d)$", "line": "^You begin to search the terrain to the "},
			"known": ["^You can't see anything special in that direction\\.$"], "before": 2, "after": 3, "kind": "text", "status": "wanted"},
		{"id": "vitals-keys", "need": "Which keys Char.Vitals carries.", "do": "just play", "trigger": {}, "known": [],
			"kind": "gmcp", "package": "Char.Vitals", "status": "wanted"},
		{"id": "vitals-in-fight", "need": "What Char.Vitals sends when a fight starts.", "do": "kill something",
			"trigger": {"sent": "^k(ill)? "}, "known": [], "before": 0, "after": 2, "kind": "gmcp", "package": "Char", "status": "wanted"},
		{"id": "broken", "need": "x", "do": "x", "trigger": {"line": "(unclosed"}, "known": [], "kind": "text", "status": "wanted"},
		{"need": "an entry with no id"}]}))
	file.close()
	var link := OfflineLink.new()
	var collector := Collector.new(SessionReaders.new().classifier())
	var vitals := CharVitals.new()
	vitals.character = "Seeker"
	var profile: Dictionary = {"slug": "seeker", "name": "Seeker", "prefs": {"capture": false}}
	var saved: Array[Dictionary] = []
	var ctx := Contexts.new()
	ctx.session.link = link
	var quiet := QuietRead.new()
	ctx.session.quiet = quiet
	quiet.quiet = 2
	quiet.playing = true
	quiet.send_package = func(_package: String, _payload: Variant) -> void: pass
	ctx.session.collector = collector
	ctx.session.vitals = vitals
	ctx.session._profile = func() -> Dictionary: return profile
	ctx.session._last_position = func() -> Dictionary: return {"serverId": 102}
	var capture := LiveCapture.new()
	capture.root = ROOT
	capture.bind_contexts(ctx)
	capture.save_profile = func(chosen: Dictionary, field: String, value: Variant) -> void:
		var written: Dictionary = chosen.duplicate(true)
		written[field] = value
		saved.append(written)
	root.add_child(capture)
	await process_frame
	capture.load_wishlist(list)
	check_triggers(capture)
	check(capture.entries.size() == 4 and capture.problems.size() == 2, "the list is read, a pattern that does not compile and an entry without an id named: %s" % [capture.problems])
	check(not capture.enabled and not capture.mark.visible and capture.status_words().is_empty(),
		"a profile that said no has capture off, with no mark and no words")
	# Off: nothing is taken.
	collector.capture.command_sent("search n")
	mud(link, "You begin to search the terrain to the north.\nYou discover a hidden trapdoor!\nline\nline\nline\n")
	link.package_received.emit("Char.Vitals", {"hp": 10})
	check(capture.windows.is_empty() and records(capture).is_empty(), "while it is off nothing is taken")
	check(all_logs(capture).is_empty(), "and no all-log is made: %s" % [all_logs(capture)])
	# On, by a profile that says nothing about it: on is the default.
	profile["prefs"] = {}
	profile["slug"] = "seeker-2"
	await process_frame
	await process_frame
	check(capture.enabled and not capture.mark.visible, "a profile that says nothing has the mode on; no icon without a HUD")
	# FEAT.463: the mark's tooltip says what capture is and what a click does.
	check(capture.mark.lit and capture.mark.text.is_empty() and capture.mark.tooltip_text.begins_with("Capture is on:")
		and capture.mark.tooltip_text.contains("not sent anywhere") and capture.mark.tooltip_text.ends_with("what to keep"),
		"the icon says what capture does and what a click opens: %s" % capture.mark.tooltip_text)
	check(capture.status_words() == "capturing: all" and LiveCapture.MENU_WORDS == "Capture everything MUME sends",
		"with its words for the console's header, and the menu's")
	var panel := ConsolePanel.new()
	root.add_child(panel)
	panel.set_side_status("collecting: off")
	panel.set_side_note(capture.status_words())
	check(panel.side_status.text == "collecting: off · capturing: all", "which stand after the collector's: %s" % panel.side_status.text)
	panel.set_side_status("collecting: 4 waiting")
	panel.set_side_note("")
	check(panel.side_status.text == "collecting: 4 waiting", "and go with the mode")
	panel.queue_free()
	# A search that finds nothing: the outcome is known, and the window is thrown away.
	mud(link, "A dusty corridor\nExits: north.\n")
	collector.capture.command_sent("search n")
	check(capture.windows.size() == 1 and capture.windows[0]["before"] == ["A dusty corridor", "Exits: north."] and capture.windows[0]["command"] == "search n",
		"a typed command that matches opens a window, with the lines just before: %s" % [capture.windows])
	mud(link, "You begin to search the terrain to the north.\n")
	check(capture.windows.size() == 1, "the line that would trigger it too opens no second window for the same entry")
	mud(link, "\u001b[32mYou can't see anything special in that direction.\u001b[0m\n\n")
	check(capture.windows.is_empty() and records(capture).is_empty() and capture.status_of("search-exit-found") == "wanted",
		"a window holding the outcome we already know is thrown away, colours or not")
	# A search that finds something: written.
	collector.capture.command_sent("sea u")
	mud(link, "You begin to search the terrain upwards.\nYou disc")
	mud(link, "over a hidden trapdoor!\n")
	check(capture.windows.size() == 1 and (capture.windows[0]["lines"] as Array).size() == 2, "output in pieces is read as whole lines")
	var heard: Array = []
	capture.captured.connect(func(id: String, record: Dictionary) -> void: heard.append([id, record]))
	mud(link, "\n")
	var written: Array[Dictionary] = records(capture)
	check(written.size() == 1 and heard.size() == 1 and heard[0][0] == "search-exit-found", "an outcome not known is written, once: %s" % [written])
	var record: Dictionary = written[0] if not written.is_empty() else {}
	check(record.get("id") == "search-exit-found" and record.get("room") == "102" and record.get("character") == "Seeker"
		and record.get("trigger") == "sent" and record.get("command") == "sea u" and str(record.get("time", "")).length() >= 16
		and record.get("lines") == ["You begin to search the terrain upwards.", "You discover a hidden trapdoor!", ""],
		"with the time, the room, the character, the command and the lines: %s" % record)
	check(capture.status_of("search-exit-found") == "captured" and int(capture.status["search-exit-found"]["count"]) == 1
		and FileAccess.file_exists(ROOT.path_join("status.json")) and capture.wanted().size() == 3,
		"and the entry is marked captured, here and on disk")
	# A line of MUME's by itself is a trigger too (somebody else's search is not: the pattern says "You").
	mud(link, "You begin to search the terrain to the east.\nThe wall slides aside.\nx\ny\n")
	check(records(capture).size() == 2 and records(capture)[1].get("trigger") == "line"
		and (records(capture)[1].get("lines") as Array)[0] == "You begin to search the terrain to the east.", "a line of MUME's that matches opens a window by itself")
	# A GMCP entry: the payload as it came, the first few times.
	for i: int in range(5):
		link.package_received.emit("Char.Vitals", {"hp": 10 + i, "mood": "wimpy"})
	link.package_received.emit("Room.Info", {"id": 1})
	var payloads: Array[Dictionary] = records(capture).filter(func(entry: Dictionary) -> bool: return entry.get("id") == "vitals-keys")
	check(payloads.size() == LiveCapture.GMCP_PER_RUN and (payloads[0].get("payload") as Dictionary).get("mood") == "wimpy"
		and payloads[0].get("package") == "Char.Vitals" and capture.status_of("vitals-keys") == "captured",
		"a GMCP entry's payloads are written as they came, %d times a run: %d" % [LiveCapture.GMCP_PER_RUN, payloads.size()])
	# A GMCP entry with a trigger: the payloads that come while its window is open, with the lines; packages
	# of the family it names count, others do not; before the trigger nothing of it is written.
	check(capture.status_of("vitals-in-fight") == "wanted", "an entry about a package in a situation waits for the situation")
	collector.capture.command_sent("kill orc")
	link.package_received.emit("Char.Vitals", {"position": "fighting", "opponent": "an orc"})
	link.package_received.emit("Room.Info", {"id": 2})
	mud(link, "You swing at an orc.\n")
	link.package_received.emit("Char.StatusVars", {"level": 10})
	mud(link, "An orc hits you.\n")
	var fights: Array[Dictionary] = records(capture).filter(func(entry: Dictionary) -> bool: return entry.get("id") == "vitals-in-fight")
	check(fights.size() == 1 and (fights[0].get("payloads") as Array).size() == 2 and fights[0]["payloads"][0]["package"] == "Char.Vitals"
		and fights[0]["payloads"][1]["package"] == "Char.StatusVars" and fights[0].get("lines") == ["You swing at an orc.", "An orc hits you."]
		and fights[0].get("command") == "kill orc", "its record holds the packages of its family that came in the window, and the lines: %s" % [fights])
	check((fights[0].get("last") as Dictionary).has("Char.Vitals") and (fights[0]["last"]["Char.Vitals"] as Dictionary).get("hp") == 14.0,
		"and what the package last said before the trigger, to take a difference from: %s" % [fights[0].get("last")])
	# An entry writes at most its limit in a run.
	var searched: Dictionary = capture.entries.filter(func(found: Dictionary) -> bool: return found["id"] == "search-exit-found")[0]
	check(int(searched["limit"]) == LiveCapture.DEFAULT_LIMIT, "an entry that names no limit has the default")
	searched["limit"] = 2
	mud(link, "You begin to search the terrain to the south.\nA crack!\nx\ny\n")
	check(records(capture).filter(func(entry: Dictionary) -> bool: return entry.get("id") == "search-exit-found").size() == 2,
		"and past its limit an entry writes no more this run")
	# -- Everything: the all-log. Every line of MUME's and every command so far is in it, each with its time.
	var all: PackedStringArray = all_lines(capture)
	check(all_logs(capture).size() == 1 and all_logs(capture)[0].begins_with("all-") and all_logs(capture)[0].ends_with(".log")
		and stamp.search(all_logs(capture)[0].trim_prefix("all-").left(10) + "T00:00:00.000 x") != null,
		"one all-log for the run, named for its start: %s" % [all_logs(capture)])
	var stamped: bool = not all.is_empty()
	for line: String in all:
		stamped = stamped and stamp.search(line) != null
	check(stamped, "every line begins with the local time to the millisecond: %s" % [all.slice(0, 3)])
	check(marks(all).slice(0, 6) == ["# all-log", "< A dusty corridor", "< Exits: north.", "> search n", "< You begin to search the terrain to the north.",
		"< You can't see anything special in that direction."],
		"a header, then MUME's lines and the commands in their order: %s" % [marks(all).slice(0, 6)])
	check(marks(all).has("~ \\e[32mYou can't see anything special in that direction.\\e[0m"), "a line that came in colour is kept as it came too, under its plain text")
	check(marks(all).has("< You discover a hidden trapdoor!") and marks(all).has("> sea u") and marks(all).has("> kill orc") and marks(all).has("< An orc hits you."),
		"a line that came in pieces is one line, and the later commands and lines are there")
	check(marks(all).has('gmcp Char.Vitals {"hp":10,"mood":"wimpy"}') and marks(all).has('gmcp Room.Info {"id":1}')
		and marks(all).count('gmcp Char.Vitals {"hp":14,"mood":"wimpy"}') == 1,
		"every package is a line, its payload compact, whatever the wishlist's few-a-run says: %s" % [marks(all).filter(func(m: String) -> bool: return m.begins_with("gmcp"))])
	check(not marks(all).has("< line") and not marks(all).has('gmcp Char.Vitals {"hp":10}'), "nothing of the time it was off is in it")
	link.package_received.emit(Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": "terminal-package-text\n", "source": "mud"})
	link.package_received.emit("Core.Ping", null)
	# A prompt: what stands unfinished at a go-ahead; the command after it is recorded as usual.
	link.terminal_output.emit("\n!#~ HP:Fine>", "mud", true)
	collector.capture.command_sent("look")
	quiet.ask("info", Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, "", false, null, func() -> void: pass)
	var read_id: String = quiet.out.get("id", "")
	quiet.ask("stat")
	link.package_received.emit("MMapper.Input.Reply", {"id": read_id, "text": "info", "status": "done", "complete": true, "sheet": {"mp": 107, "maxmp": 135}})
	link.package_received.emit("Group.Update", {"id": 2, "mp": 107})
	link.terminal_output.emit("echoed by another client\n", "user", false)
	# The pass phrase, by every way it could come. 1: the session controller tells only that one went.
	link.terminal_output.emit("By what name do you wish to be known? ", "mud", true)
	collector.capture.login_noted.emit("Seeker")
	collector.capture.login_noted.emit("")
	# 2: a command told to the capture all the same while MUME's echo is off.
	link.session_state_changed.emit({"echo": false})
	collector.capture.command_sent("Hunter2-echo-off")
	quiet.vital_request.emit("Hunter2-quiet", "score", false, false)
	link.package_received.emit("MMapper.Char.Command", {"text": "Hunter2-in-a-package"})
	link.session_state_changed.emit({"echo": true})
	# 3: echo said to be on, but MUME's last words were a pass phrase prompt, with or without a go-ahead.
	link.terminal_output.emit("Account pass phrase: ", "mud", true)
	collector.capture.command_sent("Hunter2-after-prompt")
	link.terminal_output.emit("\nWrong password.\nPlease enter your account password: ", "mud", false)
	collector.capture.login_noted.emit("Hunter2-as-a-name")
	link.package_received.emit("Char.Login.Credentials", {"password": "Hunter2-login-package"})
	# Somebody saying the word is no prompt: the next command is written.
	mud(link, "\nGandalf tells you 'what is the password: mellon?'\n")
	collector.capture.command_sent("tell gandalf friend")
	all = all_lines(capture)
	var text: String = "\n".join(all)
	check(read_id.begins_with("sheet-") and text.count("# vital-request ") == 1 and text.count(read_id) == 2
		and text.contains('"marked":true') and text.contains('"auto":true') and text.contains("UTC offset minutes")
		and text.contains('gmcp Group.Update {"id":2,"mp":107}'), "paired logs identify dispatch and reply without logging a queued read")
	check(not text.contains("Hunter2"), "no pass phrase is in the file, by any of the ways: %s" % [marks(all).filter(func(m: String) -> bool: return m.contains("Hunter2"))])
	check(marks(all).count("> [not recorded]") == 4 and marks(all).has("> Seeker"),
		"`> [not recorded]` stands for each, and the account's name is written: %d" % marks(all).count("> [not recorded]"))
	check(marks(all).has("gmcp MMapper.Char.Command [not recorded]") and marks(all).has("gmcp Char.Login.Credentials [not recorded]"),
		"a package with a command while echo is off, or named for a login, is written without its payload")
	check(marks(all).has("? !#~ HP:Fine>") and marks(all).has("> look") and marks(all).has("? Account pass phrase:")
		and marks(all).has("> tell gandalf friend") and marks(all).has("gmcp Core.Ping"),
		"prompts are marked as prompts, a package without a payload is its name, and commands after go on being written")
	check(not text.contains("terminal-package-text") and not text.contains("echoed by another client"),
		"the terminal's own package is not written twice, nor what is not MUME's")
	check(capture.windows.is_empty() or not str(capture.windows).contains("Hunter2"), "and no window of the wishlist holds one")
	# The buffer is written by itself within a second or so, on its own thread, with nobody asking.
	mud(link, "A line that waits for the clock.\n")
	check(not read_all(capture).contains("waits for the clock"), "a line is buffered, not written at once")
	await create_timer(1.3).timeout
	for i: int in range(200):
		if read_all(capture).contains("waits for the clock"):
			break
		await process_frame
	check(read_all(capture).contains("< A line that waits for the clock."), "and is on disk a second later")
	# A file ends at its limit, and the next is all-...-2.log.
	var first: String = all_logs(capture)[0]
	capture.write_all(true)
	capture.all_rotate_bytes = 300
	for i: int in range(12):
		mud(link, "Rotation line number %d of the test.\n" % i)
		capture.write_all(true)
	var files: PackedStringArray = all_logs(capture)
	var within: bool = true
	for file_name: String in files:
		var size: int = FileAccess.get_file_as_bytes(ROOT.path_join("live").path_join(file_name)).size()
		within = within and (file_name == first or (size <= 300 and size > 150))
	check(files.size() == 4 and files.has(first.trim_suffix(".log") + "-2.log") and files.has(first.trim_suffix(".log") + "-4.log") and within,
		"a file at its limit is ended and the next is -2, -3, -4, each filled to its limit and not past it: %s" % [files])
	check(read_all(capture).contains("Rotation line number 0 of") and read_all(capture).contains("Rotation line number 11 of"), "with no line lost between them")
	# The folder keeps under its cap: the oldest all-logs go, never the one being written, never a wishlist file.
	var others: int = 0
	for file_name: String in DirAccess.get_files_at(ROOT.path_join("live")):
		if not file_name.begins_with("all-"):
			others += FileAccess.get_file_as_bytes(ROOT.path_join("live").path_join(file_name)).size()
	capture.all_rotate_bytes = 300
	capture.all_cap_bytes = others + 700
	for i: int in range(20):
		mud(link, "Cap line number %d of the test.\n" % i)
		capture.write_all(true)
	files = all_logs(capture)
	var kept: int = 0
	for file_name: String in files:
		kept += FileAccess.get_file_as_bytes(ROOT.path_join("live").path_join(file_name)).size()
	check(not files.has(first) and not files.has(first.trim_suffix(".log") + "-2.log") and FileAccess.file_exists(capture.all_file())
		and kept <= 700 + 300 and files.size() >= 2 and FileAccess.file_exists(capture.file_of()),
		"past the cap the oldest all-logs are deleted, the one being written and the wishlist's file stay: %s, %d bytes" % [files, kept])
	check(read_all(capture).contains("Cap line number 19 of") and not read_all(capture).contains("A dusty corridor"), "the newest lines are there, the oldest gone")
	capture.all_rotate_bytes = LiveCapture.ALL_ROTATE_BYTES
	capture.all_cap_bytes = LiveCapture.ALL_CAP_BYTES
	check(LiveCapture.ALL_ROTATE_BYTES == 50 * 1024 * 1024 and LiveCapture.ALL_CAP_BYTES == 1024 * 1024 * 1024 and LiveCapture.ALL_FLUSH_BYTES == 64 * 1024
		and LiveCapture.ALL_FLUSH_MS == 1000, "the game's own limits: 50 MB a file, 1 GB in all, written every second or 64 KB")
	# Session logs (FEAT.39): the link going down ends the session's file, and the next connection's first line begins
	# another (a second later here: two begun in one second share a file).
	var earlier: PackedStringArray = all_logs(capture)
	link.link_state_changed.emit("disconnected")
	check(capture._all_stamp.is_empty() and read_all(capture).contains("# link disconnected"), "the link going down ends the session's log")
	await create_timer(1.1).timeout
	link.link_state_changed.emit("connecting")
	check(all_logs(capture) == earlier, "a link coming up writes nothing by itself: %s" % [all_logs(capture)])
	mud(link, "The next session's first line.\n")
	capture.write_all(true)
	var later: PackedStringArray = []
	for file_name: String in all_logs(capture):
		if not earlier.has(file_name):
			later.append(file_name)
	check(later.size() == 1 and FileAccess.get_file_as_string(ROOT.path_join("live").path_join(later[0])).contains("< The next session's first line.")
		and FileAccess.get_file_as_string(ROOT.path_join("live").path_join(later[0])).contains("# all-log of Indemma"),
		"and the next session begins a dated file of its own, with its header: %s" % [later])
	# Game › Copy session logs path: the folder's path, on the clipboard (a list here).
	var copied: Array[String] = []
	capture.paths.clipboard = func(text: String) -> void: copied.append(text)
	check(capture.copy_logs_path() == ROOT.path_join("live") and copied == [ProjectSettings.globalize_path(ROOT.path_join("live"))],
		"the menu's item copies the logs' folder path: %s" % [copied])
	# Nothing is ever sent.
	check(link.sent.is_empty() and link.packages.is_empty(), "nothing was sent to MUME or to MMapper: %s %s" % [link.sent, link.packages])
	var source: String = FileAccess.get_file_as_string("res://src/runtime/hud/live_capture.gd")
	var code: PackedStringArray = []
	for line: String in source.split("\n"):
		if not line.strip_edges().begins_with("#"):
			code.append(line)
	check(not "\n".join(code).contains("send_command") and not "\n".join(code).contains("send_to_mume") and not "\n".join(code).contains("send_package")
		and not "\n".join(code).contains(".commands"), "and the capture's own code holds no way to send")
	# The menu's switch: the choice goes into the profile.
	capture.toggle()
	check(not capture.enabled and not capture.mark.visible and saved.size() == 1 and (saved[0]["prefs"] as Dictionary).get("capture") == false,
		"switched off, the profile keeps the choice: %s" % [saved])
	mud(link, "You begin to search the terrain to the west.\nA door!\nx\ny\n")
	check(records(capture).size() == 3 + LiveCapture.GMCP_PER_RUN, "and nothing more is taken")
	# The kinds and the consent (FEAT.865).
	capture.menu.id_pressed.emit(LiveCapture.MENU_ON)
	capture.fill_menu()
	check(capture.enabled and capture.menu.item_count == 2 + LiveCapture.KINDS.size() and capture.menu.is_item_separator(1) and capture.menu.is_item_checked(0),
		"the menu: On, a line, the kinds; On is ticked")
	capture.menu.id_pressed.emit(LiveCapture.MENU_KIND_BASE + LiveCapture.KINDS.find(LiveCapture.TEXT))
	capture.menu.id_pressed.emit(LiveCapture.MENU_KIND_BASE + LiveCapture.KINDS.find(LiveCapture.WORDINGS))
	var choice: Dictionary = (saved[-1]["prefs"] as Dictionary)["capture_kinds"]
	check(choice["text"] == false and choice["commands"] == true, "the kinds are kept in the profile: %s" % str(choice))
	mud(link, "a line nobody wants kept\nPassword: ")
	capture.on_command("a pass phrase typed at the prompt")
	capture.on_command("a command wanted")
	capture.write_all(true)
	var partly: String = FileAccess.get_file_as_string(capture.all_file())
	check(partly.contains("> a command wanted") and not partly.contains("nobody wants"), "text off: the commands are written, MUME's lines are not")
	check(not partly.contains("typed at the prompt"), "and with text off a pass phrase is still never written")
	var asked: Array[int] = [0]
	capture.ask_consent = func() -> void: asked[0] += 1
	capture.set_allowed(false)
	check(not capture.enabled and capture.mark.tooltip_text == LiveCapture.CONSENT_TIP, "without consent the capture is off and says so")
	profile["slug"] = "seeker-3"
	await process_frame
	await process_frame
	capture.mark.pressed.emit()
	check(asked[0] == 1 and not capture.enabled, "another profile does not turn it on, and a click opens the consent page")
	capture.set_allowed(true)
	check(capture.enabled, "consent turns it on, as the profile says")
	# A later run reads what was captured here.
	var again := LiveCapture.new()
	again.root = ROOT
	root.add_child(again)
	await process_frame
	again.load_wishlist(list)
	again.load_status()
	check(again.status_of("search-exit-found") == "captured" and int(again.status["search-exit-found"]["count"]) == 2 and again.status_of("broken") == "wanted",
		"a later run knows what was captured: %s" % [again.status])
	# The shipped list.
	var shipped := LiveCapture.new()
	shipped.root = ROOT.path_join("none")
	root.add_child(shipped)
	await process_frame
	check_triggers(shipped)
	print("Wishlist rows visited per package, full %d, indexed %d" % [shipped.entries.size(), shipped.package_triggers.size()])
	var ids: Dictionary = {}
	var complete: bool = true
	for item: Dictionary in shipped.entries:
		ids[item["id"]] = true
		var entry: Dictionary = item["entry"]
		complete = complete and not str(entry.get("need", "")).is_empty() and not str(entry.get("do", "")).is_empty() \
			and str(entry.get("status", "")) in ["wanted", "captured", "confirmed"] and entry.get("waits") is Array
		if str(entry.get("kind", "text")) == "gmcp":
			complete = complete and not str(entry.get("package", "")).is_empty()
	check(shipped.entries.size() >= 20 and shipped.problems.is_empty() and ids.size() == shipped.entries.size(),
		"the shipped wishlist loads, every pattern compiles and every id is its own: %d entries, %s" % [shipped.entries.size(), shipped.problems])
	check(complete and ids.has("search-exit-found") and ids.has("mob-death-xp") and ids.has("mob-spells") and ids.has("mob-hits"),
		"every entry says what is needed, what to do, who waits and its status; the search for a hidden exit and the hover cards' three are among them")
	# Quitting writes the all-log once (FIX.190): the close request writes what is buffered; the free after it writes
	# nothing again, and the quit's log names the capture written once.
	again.enabled = true
	again.note(">", "the last command before the quit")
	QuitClock.start("live_capture_smoke close request")
	again.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var quit_log: String = again.all_file()
	check(FileAccess.get_file_as_string(quit_log).count("the last command before the quit") == 1 and QuitClock.steps() == PackedStringArray(["the live capture written"]),
		"the close request writes the buffered line: %s" % [QuitClock.steps()])
	again.free()
	check(FileAccess.get_file_as_string(quit_log).count("the last command before the quit") == 1 and QuitClock.steps() == PackedStringArray(["the live capture written"]),
		"and the free after it writes nothing again: %s" % [QuitClock.steps()])
	QuitClock.reset()
	for node: Node in [capture, shipped, collector, vitals, quiet, link]:
		node.queue_free()
	await process_frame
	wipe(ROOT)
	if not failed:
		print("PASS: capture mode takes nothing while off, opens a window on a typed command or a line that matches, throws a known outcome away, writes any other with its room, character and lines and marks the entry captured for later runs, writes a GMCP entry's payloads, follows the profile (on unless it said no), and sends nothing; the all-log holds every line, command and package with its time and no pass phrase, rotates at its limit and keeps under its cap, and begins a file per session, whose folder the menu shows; the shipped wishlist loads whole")
	end_test(1 if failed else 0)

func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for name: String in DirAccess.get_directories_at(path):
		wipe(path.path_join(name))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)
