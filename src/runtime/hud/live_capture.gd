class_name LiveCapture
extends Node

# Capture mode (docs/current/session-and-protocol.md, "Capture mode and the wishlist"): while the user plays as usual with MMapper attached, the lines
# of MUME that nobody knows yet are written down, so that no wording has to be guessed. The user,
# 2026-10-01: "Improve / implement the capture mode, and write down a list of things to do."
#
# What is wanted is a list, data/ui/capture_wishlist.json: per entry what to learn, what the player does
# to bring it about, a trigger (a command typed, a line MUME prints, or a GMCP package), the outcomes
# already known, and how many lines to keep around it. While the mode is on:
#
#   - a typed command or a line of MUME's that matches an entry's trigger opens a window: the lines just
#     before it are kept, and the next `after` lines are taken as they come;
#   - a window that holds one of the entry's `known` outcomes is thrown away: that was the answer we
#     already have (a search that found nothing);
#   - any other window is written as one line of JSON to user://captures/live/<date>.jsonl, with the time,
#     the room MUME named and the character, the entry is marked captured in user://captures/status.json,
#     and the Info tab says so;
#   - an entry writes at most its `limit` records in a run (200 unless it says);
#   - for an entry about a GMCP package (named whole, or by its family: "Room.Chars" is Room.Chars.Set and
#     the rest), the payloads that come while its window is open go into the record with the lines; an
#     entry with no trigger has the package's payload written as it comes, the first few times in a run.
#
# It sends nothing. It holds no way to send: it listens to the link's output and to the commands the
# player sends, and writes files. No automation, as MUME's rules ask (docs/current/session-and-protocol.md, "Contracts and invariants").
#
# Everything, too (the user, 2026-10-02: "set default to capture everything MUME sends. And analyse it."): while
# the mode is on, every line of MUME's, every command the player sent and every package MMapper handed over is
# written with its time to user://captures/live/all-<date>-<time>.log, one file per run of the game (made at the
# first line, so a run that hears nothing leaves no file). A line is the time, a mark and the text:
#
#   2026-10-02T10:31:07.123 < A black wolf arrives from the north.     a line of MUME's, without its colours
#   2026-10-02T10:31:07.123 ~ \e[32mA black wolf ...\e[0m              the same line as it came, when it had colours
#   2026-10-02T10:31:07.431 ? !#~ HP:Fine>                              a prompt: what stood unfinished at a go-ahead
#   2026-10-02T10:31:08.002 > look                                      a command the player sent
#   2026-10-02T10:31:08.050 gmcp Char.Vitals {"hp":10}                  a package, its payload as compact JSON
#   2026-10-02T10:31:07.000 # all-log of Indemma ...                     a note of the capture's own
#
# A pass phrase is never written. The session controller tells the capture of no line sent while MUME's echo is
# off, only that one went (ExamineCapture.login_noted with no text), and `> [not recorded]` stands in its place;
# were a command to reach on_command() all the same while echo is off, or right after a prompt worded as a pass
# phrase prompt, it is dropped for the same mark here. Packages named for a login are written without a payload.
#
# It is written from a buffer, on a thread of its own (JsonStore's way: at most one write under way), every
# second or 64 KB and when the game closes; a file ends at 50 MB and the next is all-...-2.log; under
# user://captures/live at most 1 GB is kept, the oldest all-logs going first and never the one being written.
#
# They stay in this machine's user folder, in a release and a checkout alike (ADR 0183: no build writes the checkout).
# Sending them to the project's Worker is a later step (FEAT ticket under ADR 0183).
#
# Only with the player's consent (`allowed`, the data collection program; the user, 2026-12-28: "No consent given, no
# capture"). With it on by default, and the profile's own choice (Settings › Data and logs › Capture everything MUME sends;
# "capture" in its preferences: a profile that said false stays off). The icon in the top strip shows the state; a click
# opens its menu: On, then what is kept (KINDS; FEAT.865).
# tools/capture_review.py reads what was captured (`--all` for the all-log).
#
# Session logs (FEAT.39; the user, 2026-10-15, after Powwow's dated logs: "logging might be interesting, also for
# debugging"): the all-log is the session's log. It already holds the whole Transcript, each line also as it came with
# its colours (`~`), so nothing writes a second copy. Each connection begins a file of its own: the link going down
# ends the file, and the next line after it names the next one (on_link_state()). Game › Copy session logs path says
# where the folder is on the Info tab and copies that (copy_logs_path()). Old logs stay until the folder passes its cap;
# nothing is sent anywhere.
#
# Not built: knowing here which lines no parser matched. The client does not parse MUME's text, MMapper does;
# tools/capture_review.py --all says it afterwards from the repository's own patterns.

const WISHLIST: String = "res://data/ui/capture_wishlist.json"
const DEFAULT_ROOT: String = "user://captures"
const STATUS_FILE: String = "status.json"
## The lines kept behind, for an entry's `before`.
const BACKLOG: int = 24
## The most lines one window takes, whatever its entry asks.
const MOST_AFTER: int = 40
## How many payloads of one GMCP entry are written in a run.
const GMCP_PER_RUN: int = 3
## How many records one entry may write in a run unless it says its own "limit": a fight full of spells
## must not fill the disk.
const DEFAULT_LIMIT: int = 200
## The all-log: a file ends at ALL_ROTATE_BYTES, the folder is kept under ALL_CAP_BYTES, the buffer is written
## when it holds ALL_FLUSH_BYTES or its oldest line is ALL_FLUSH_MS old.
const ALL_ROTATE_BYTES: int = 50 * 1024 * 1024
const ALL_CAP_BYTES: int = 1024 * 1024 * 1024
const ALL_FLUSH_BYTES: int = 64 * 1024
const ALL_FLUSH_MS: int = 1000
## The most characters of one package's payload that are written.
const ALL_PAYLOAD_LIMIT: int = 16000
## What stands in the all-log for a line that is never written: a pass phrase.
const NOT_RECORDED: String = "[not recorded]"
const MENU_WORDS: String = "Capture everything MUME sends"
const LOGS_WORDS: String = "Copy session logs path"
## The words beside the collector's line in the console's header while the mode is on.
const TEXT: String = "text"
const COMMANDS: String = "commands"
const DATA: String = "data"
const WORDINGS: String = "wordings"
const KINDS: PackedStringArray = [TEXT, COMMANDS, DATA, WORDINGS]
const KIND_NAMES: Dictionary[String, String] = {TEXT: "MUME's text", COMMANDS: "Commands you send (never the password)",
	DATA: "Game data (health, group, room)", WORDINGS: "Wordings the project still looks for"}
const ON_WORDS: String = "Capture on"
const MENU_ON: int = 1
const MENU_KIND_BASE: int = 10
const STATUS_WORDS: String = "capturing: all"
const STATUS_WANTED: String = "wanted"
const STATUS_CAPTURED: String = "captured"

## A capture was written: the entry's id and the record as it went to the file.
signal captured(id: String, record: Dictionary)

var ctx: Contexts = null
var enabled: bool = false
## Whether the player agreed to the data collection program (FindsShare.consent_changed): without it nothing is captured.
var allowed: bool = true
## Opens the program's page; what a click does while `allowed` is false.
var ask_consent: Callable = Callable()
## What is captured while the mode is on, by KINDS; the profile's own choice ("capture_kinds" in its preferences).
var kinds: Dictionary[String, bool] = {TEXT: true, COMMANDS: true, DATA: true, WORDINGS: true}
var menu := PopupMenu.new()
## user://captures; a test sets its own.
var root: String = DEFAULT_ROOT
## The wishlist's entries, each with its regexes made: {id, entry, sent, line, known: [RegEx], before, after}.
var entries: Array[Dictionary] = []
var command_triggers: Array[Dictionary] = []
var line_triggers: Array[Dictionary] = []
var package_triggers: Array[Dictionary] = []
## Per entry id: {"status", "count", "last"}; what the shipped list says, then what was captured here.
var status: Dictionary = {}
## What was wrong with the wishlist, one line each.
var problems: PackedStringArray = []
## The windows open now: {item, trigger, command, before, lines, left}.
var windows: Array[Dictionary] = []
var mark := MarkButton.new(&"record")
var mark_layer := CanvasLayer.new()

var _backlog: Array[String] = []
## A line of MUME's still without its end.
var _partial: String = ""
var _gmcp_written: Dictionary[String, int] = {}
## How many records each entry wrote this run, against its limit.
var _written: Dictionary[String, int] = {}
## The last payload of each package, so that a record can say what stood before its trigger (the
## experience before a kill, to take from the experience after).
var _last_payloads: Dictionary[String, Variant] = {}
var _profile_slug: String = ""

## The all-log's limits, lowered by a test.
var all_rotate_bytes: int = ALL_ROTATE_BYTES
var all_cap_bytes: int = ALL_CAP_BYTES
## The run's date and time as its files are named ("2026-10-02-103107"); empty until the first line.
var _all_stamp: String = ""
var _all_part: int = 1
## Bytes in the file being written, those handed to the writer included.
var _all_bytes: int = 0
var _all_buffer := PackedByteArray()
var _all_due_ms: int = -1
## What the close request, the free and the quit write is found through this (SavedStore); its own timing is the all-log's.
var saver: SavedStore = SavedStore.new(self, save_at_exit)
## The write under way. At most one, and the next waits for it.
var _all_writer: Thread = null
## A line of MUME's still without its end, for the all-log (a prompt ends it there; the wishlist's own keeps it).
var _all_partial: String = ""
## MUME has echo off (MMapper.Session.State): what is typed now is a pass phrase.
var _echo_off: bool = false
## The last thing MUME printed is a prompt worded as a pass phrase prompt.
var _secret_prompt: bool = false
var _pass_prompt := RegEx.new()
var _all_name := RegEx.new()
var paths := PathTeller.new()

func _init() -> void:
	add_to_group(QuitExit.LEAVERS)
	HeldNodes.own(self)
	name = "LiveCapture"
	_pass_prompt.compile("(pass ?phrase|password)[^:]*: *$")
	_all_name.compile("^all-(\\d{4}-\\d{2}-\\d{2}-\\d{6})(?:-(\\d+))?\\.log$")

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	load_wishlist(WISHLIST)
	load_status()
	mark_layer.name = "CaptureMark"
	mark_layer.layer = 2
	add_child(mark_layer)
	mark.name = "CaptureMark"
	mark.pressed.connect(open_menu)
	menu.name = "CaptureMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.hide_on_checkable_item_selection = false
	menu.id_pressed.connect(_on_menu_id)
	mark.add_child(menu)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 2)
	look_mark()
	mark.visible = false
	mark_layer.add_child(mark)
	if ctx == null:
		return
	if ctx.ui.hud != null:
		ctx.ui.hud.attach_capture_mark(mark, TopStrip.Mark.CAPTURE)
	var link: MumeLink = ctx.session.link
	if link != null:
		var router: PackageRouter = ctx.session.router()
		router.on_terminal(on_output)
		router.on_every(on_package)
		router.on_session_state(on_session_state)
		router.on_link_state(on_link_state)
	if ctx.session.quiet != null:
		ctx.session.quiet.vital_request.connect(on_vital_request)
	var collector: Collector = ctx.session.collector
	if collector != null and collector.capture != null:
		collector.capture.command_noted.connect(on_command)
		collector.capture.login_noted.connect(on_login)
	var hud: Hud = ctx.ui.hud
	if hud != null:
		# The Settings window's Data and logs tab (FEAT.59).
		var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
		hud.menu.registry.add_check(&"game.capture", data, MENU_WORDS, toggle, func() -> bool: return enabled, 10)
		hud.menu.registry.add(&"game.logs", data, LOGS_WORDS, copy_logs_path, 11)
	# On unless the profile says no, and from the first line: MUME's login is part of everything.
	_profile_slug = str(ctx.session.profile().get("slug", ""))
	follow_profile(ctx.session.profile())

# -- The list ---------------------------------------------------------------------------------------

## Reads the wishlist; an entry whose pattern does not compile is left out and named in `problems`.
func load_wishlist(path: String) -> void:
	entries.clear()
	command_triggers.clear()
	line_triggers.clear()
	package_triggers.clear()
	problems = []
	var parsed: Variant = JsonFile.read_if_exists(path)
	if not parsed is Dictionary or not (parsed as Dictionary).get("entries") is Array:
		problems.append("%s: no list of entries" % path)
		return
	for raw: Variant in (parsed as Dictionary)["entries"] as Array:
		if not raw is Dictionary or str((raw as Dictionary).get("id", "")).is_empty():
			problems.append("an entry without an id")
			continue
		var entry: Dictionary = raw
		var id: String = str(entry["id"])
		var trigger: Dictionary = entry.get("trigger", {}) if entry.get("trigger") is Dictionary else {}
		var item: Dictionary = {"id": id, "entry": entry, "sent": pattern(id, str(trigger.get("sent", ""))),
			"line": pattern(id, str(trigger.get("line", ""))), "known": [],
			"before": clampi(int(entry.get("before", 3)), 0, BACKLOG), "after": clampi(int(entry.get("after", 8)), 1, MOST_AFTER),
			"limit": maxi(1, int(entry.get("limit", DEFAULT_LIMIT)))}
		for text: Variant in entry.get("known", []) if entry.get("known") is Array else []:
			var known: RegEx = pattern(id, str(text))
			if known != null:
				(item["known"] as Array).append(known)
		entries.append(item)
		if item["sent"] != null:
			command_triggers.append(item)
		if item["line"] != null:
			line_triggers.append(item)
		if item["sent"] == null and item["line"] == null and str(entry.get("kind", "text")) == "gmcp":
			package_triggers.append(item)
		status[id] = {"status": str(entry.get("status", STATUS_WANTED)), "count": 0, "last": 0}

func pattern(id: String, text: String) -> RegEx:
	if text.is_empty():
		return null
	var made := RegEx.new()
	if made.compile(text, false) != OK:
		problems.append("%s: the pattern '%s' does not compile" % [id, text])
		return null
	return made

func load_status() -> void:
	var path: String = root.path_join(STATUS_FILE)
	if not IoQueue.has_file(path):
		return
	var parsed: Variant = IoQueue.read_json(path)
	if parsed is Dictionary:
		for id: Variant in parsed:
			if status.has(id) and (parsed as Dictionary)[id] is Dictionary:
				status[id] = (parsed as Dictionary)[id]

## Written by the writer (IoQueue.replace()), off the main thread.
func save_status() -> void:
	var kept: Dictionary = {}
	for id: String in status:
		if int((status[id] as Dictionary).get("count", 0)) > 0:
			kept[id] = status[id]
	IoQueue.replace(root.path_join(STATUS_FILE), JsonFile.text(kept, JsonFile.Style.TAB, false))

func status_of(id: String) -> String:
	return str((status.get(id, {}) as Dictionary).get("status", ""))

## The entries still wanted, most valuable first, as the list has them.
func wanted() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item: Dictionary in entries:
		if status_of(item["id"]) == STATUS_WANTED:
			found.append(item["entry"])
	return found

# -- On and off -------------------------------------------------------------------------------------

## Settings › Data and logs › Capture: the profile's own choice, kept in its preferences.
func toggle() -> void:
	if not allowed:
		if ask_consent.is_valid():
			ask_consent.call()
		return
	set_enabled(not enabled)
	keep_choice()

func set_kind(kind: String, on: bool) -> void:
	kinds[kind] = on
	if not on:
		windows.clear()
	keep_choice()

func set_allowed(on: bool) -> void:
	if on == allowed:
		return
	allowed = on
	follow_profile(ctx.session.profile() if ctx != null else {})
	look_mark()

## The menu under the icon (On, a line, the kinds); without consent the data collection program's page instead.
func open_menu() -> void:
	if not allowed:
		toggle()
		return
	fill_menu()
	mark.open_under(menu)

func fill_menu() -> void:
	menu.clear()
	menu.add_check_item(ON_WORDS, MENU_ON)
	menu.add_separator()
	for index: int in KINDS.size():
		menu.add_check_item(KIND_NAMES[KINDS[index]], MENU_KIND_BASE + index)
	tick_menu()

func tick_menu() -> void:
	menu.set_item_checked(menu.get_item_index(MENU_ON), enabled)
	for index: int in KINDS.size():
		menu.set_item_checked(menu.get_item_index(MENU_KIND_BASE + index), kinds[KINDS[index]])

func _on_menu_id(id: int) -> void:
	if id == MENU_ON:
		toggle()
	elif id >= MENU_KIND_BASE and id < MENU_KIND_BASE + KINDS.size():
		var kind: String = KINDS[id - MENU_KIND_BASE]
		set_kind(kind, not kinds[kind])
	tick_menu()

## The mode and the kinds into the profile's preferences.
func keep_choice() -> void:
	if ctx == null:
		return
	var profile: Dictionary = ctx.session.profile()
	if profile.is_empty():
		return
	var prefs: Dictionary = profile.get("prefs", {}) if profile.get("prefs") is Dictionary else {}
	prefs["capture"] = enabled
	prefs["capture_kinds"] = kinds.duplicate()
	if save_profile.is_valid():
		save_profile.call(profile, "prefs", prefs)
	else:
		ProfileStore.put_field(profile, "prefs", prefs)

## Sets a field of a profile and writes it (the explorer's profile store: save_profile.call(profile, field, value)); none in a test.
var save_profile: Callable

func set_enabled(on: bool) -> void:
	if on == enabled:
		return
	if not on:
		if not _all_stamp.is_empty():
			note("#", "capture off")
		write_all(true)
	enabled = on
	look_mark()
	mark.visible = mark_wanted()
	windows.clear()
	_all_partial = ""
	_secret_prompt = false
	say(("Capture is on: everything MUME sends is written to %s; %d of %d wanted lines still to catch "
		+ "(docs/current/session-and-protocol.md). Nothing is sent to MUME, and no pass phrase is written.") % [
		ProjectSettings.globalize_path(root.path_join("live")), wanted().size(), entries.size()] if on else "Capture is off.")
	for problem: String in problems if on else PackedStringArray():
		say("Capture: " + problem)

## The profile played says whether the mode is on: on, unless it said no.
func follow_profile(profile: Dictionary) -> void:
	var prefs: Dictionary = TypedRead.dict(profile, "prefs")
	var chosen: Dictionary = TypedRead.dict(prefs, "capture_kinds")
	for kind: String in KINDS:
		kinds[kind] = TypedRead.flag(chosen, kind, true)
	set_enabled(allowed and TypedRead.flag(prefs, "capture", true))

## Whether the icon stands in the top strip: for every player since FEAT.865, so that what is captured is seen and
## chosen there; green, not the red of 2026-10-10. The console's header says "capturing: all" for a developer.
func mark_wanted() -> bool:
	return ctx != null and ctx.ui.hud != null

const ON_TIP: String = "Capture is on: a log of your play is kept on this computer. It is not sent anywhere.\nClick for on, off and what to keep"
const OFF_TIP: String = "Capture is off: no log of your play is kept.\nClick for on, off and what to keep"
const CONSENT_TIP: String = "Capture is off, needs your consent.\nClick to read what is collected"

func look_mark() -> void:
	mark.tooltip_text = ON_TIP if enabled else (OFF_TIP if allowed else CONSENT_TIP)
	mark.look(&"good" if enabled else &"text_dim", enabled)

func say(text: String) -> void:
	if ctx != null and ctx.ui.hud != null and ctx.ui.hud.console != null:
		ctx.ui.hud.console.write_to("info", text, HudStyle.markup_colour(&"text_dim"))

## The profile played says whether the mode is on; looked at as it changes, so that nobody has to tell.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.live_capture")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.live_capture")

func process_frame_work(_delta: float) -> void:
	if _all_due_ms >= 0 and Time.get_ticks_msec() >= _all_due_ms:
		write_all()
	if mark.visible != mark_wanted():
		mark.visible = mark_wanted()
	if ctx == null:
		return
	var console: ConsolePanel = ctx.ui.hud.console if ctx.ui.hud != null else null
	if console != null and console.side_note != status_words():
		console.set_side_note(status_words())
	var profile: Dictionary = ctx.session.profile()
	var slug: String = str(profile.get("slug", ""))
	if slug != _profile_slug:
		_profile_slug = slug
		follow_profile(profile)

# -- Listening --------------------------------------------------------------------------------------

## The words for the console's header: "capturing: all" while the mode is on.
func status_words() -> String:
	return STATUS_WORDS if enabled else ""

## A command the player sent (never a password: ExamineCapture is not told those). Were one told all the same
## while MUME's echo is off, or right after a prompt for a pass phrase, it goes no further than here.
func on_command(command: String) -> void:
	if not enabled:
		return
	if _echo_off or _secret_prompt:
		_secret_prompt = false
		note(">", NOT_RECORDED)
		return
	var typed: String = command.strip_edges()
	note(">", typed)
	if not kinds[WORDINGS]:
		return
	for item: Dictionary in command_triggers:
		var sent: RegEx = item["sent"]
		if sent.search(typed) != null:
			open_window(item, "sent", typed)

## MUME's output as it comes, in pieces: cut into lines, each without its colours.
func on_output(text: String, source: String, go_ahead: bool) -> void:
	if not enabled or source != "mud":
		return
	note_output(text, go_ahead)
	_partial += text
	var pieces: PackedStringArray = _partial.split("\n")
	_partial = pieces[pieces.size() - 1]
	for index: int in range(pieces.size() - 1):
		on_line(AnsiText.strip(pieces[index]).strip_edges(false, true).trim_suffix("\r"))

func on_line(line: String) -> void:
	if not kinds[WORDINGS]:
		return
	# The lines after a trigger, for every window open; then the triggers this line is itself.
	for window: Dictionary in windows.duplicate():
		(window["lines"] as Array).append(line)
		window["left"] = int(window["left"]) - 1
		if int(window["left"]) <= 0:
			close_window(window)
	if not line.is_empty():
		for item: Dictionary in line_triggers:
			var wanted_line: RegEx = item["line"]
			if wanted_line.search(line) != null:
				open_window(item, "line", line)
	_backlog.append(line)
	if _backlog.size() > BACKLOG:
		_backlog.pop_front()

func on_package(package: String, payload: Variant) -> void:
	if not enabled:
		return
	note_package(package, payload)
	if not kinds[WORDINGS]:
		return
	_last_payloads[package] = payload
	# Into the windows open for an entry about this package: what MUME sent in the situation asked for.
	for window: Dictionary in windows:
		if wants_package(window["item"], package):
			(window["payloads"] as Array).append({"package": package, "payload": payload})
	# An entry with no trigger takes the package whenever it comes, a few times a run.
	for item: Dictionary in package_triggers:
		if not wants_package(item, package):
			continue
		var id: String = item["id"]
		if int(_gmcp_written.get(id, 0)) >= GMCP_PER_RUN:
			continue
		_gmcp_written[id] = int(_gmcp_written.get(id, 0)) + 1
		write(item, {"trigger": "gmcp", "package": package, "payload": payload})

## The last payloads of the packages an entry asks about, as they stood: {package: payload}.
func last_of(item: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	for package: String in _last_payloads:
		if wants_package(item, package):
			found[package] = _last_payloads[package]
	return found

## Whether an entry asks about a package: its own name, or one of the family it names.
static func wants_package(item: Dictionary, package: String) -> bool:
	var entry: Dictionary = item["entry"]
	var wanted_name: String = str(entry.get("package", ""))
	return str(entry.get("kind", "text")) == "gmcp" and not wanted_name.is_empty() \
		and (package == wanted_name or package.begins_with(wanted_name + "."))

func open_window(item: Dictionary, trigger: String, what: String) -> void:
	for window: Dictionary in windows:
		if window["item"] == item:
			return
	var before: int = int(item["before"])
	windows.append({"item": item, "trigger": trigger, "command": what if trigger == "sent" else "",
		"before": _backlog.slice(maxi(0, _backlog.size() - before)), "lines": [what] if trigger == "line" else [],
		"payloads": [], "last": last_of(item), "left": int(item["after"])})

## A window is full: thrown away if it holds an outcome already known, else written.
func close_window(window: Dictionary) -> void:
	windows.erase(window)
	var item: Dictionary = window["item"]
	for line: String in window["lines"]:
		for known: RegEx in item["known"]:
			if known.search(line) != null:
				return
	var record: Dictionary = {"trigger": window["trigger"], "command": window["command"], "before": window["before"], "lines": window["lines"]}
	# For an entry about a package the payloads are the answer, an empty list too: it was not sent.
	if str((item["entry"] as Dictionary).get("kind", "text")) == "gmcp":
		record["last"] = window["last"]
		record["payloads"] = window["payloads"]
	write(item, record)

## Windows still open when the game closes are closed as they are.
func flush() -> void:
	for window: Dictionary in windows.duplicate():
		close_window(window)

## The close request and the free each write what is left, once: what was written at the close request is not written
## again, and the quit's log names the capture only when it wrote (FIX.190).
func _notification(what: int) -> void:
	saver.notify(what, "the live capture")

## What is left to write, written (the close request, the free, and QuitExit before the process ends without the
## free). Whether it wrote.
func save_at_exit() -> bool:
	var wrote: bool = not _all_buffer.is_empty() or (enabled and not windows.is_empty())
	if enabled and not windows.is_empty():
		flush()
	write_all(true)
	if wrote:
		QuitClock.mark("the live capture written")
	return wrote

func leave_at_quit() -> void:
	write_all(true)

func _exit_tree() -> void:
	write_all(true)

# -- Everything: the all-log ------------------------------------------------------------------------

## An answer to MUME's login went out (ExamineCapture.login_noted): the name, or nothing for what is never told.
func on_login(text: String) -> void:
	if not enabled:
		return
	var secret: bool = text.is_empty() or _echo_off or _secret_prompt
	_secret_prompt = false
	note(">", NOT_RECORDED if secret else text)

func on_session_state(payload: Dictionary) -> void:
	_echo_off = not bool(payload.get("echo", true))

func on_link_state(state: String) -> void:
	if state == "disconnected":
		_echo_off = false
	if enabled and not _all_stamp.is_empty():
		note("#", "link " + state)
	# The session is over: its log ends here, and the next connection's line begins a file of its own.
	if state == "disconnected" and not _all_stamp.is_empty():
		close_all_log()

## Game › Copy session logs path: the folder of the all-logs, made if no run wrote one yet; its path goes to the Info
## tab and the clipboard.
func copy_logs_path() -> String:
	var folder: String = root.path_join("live")
	DirAccess.make_dir_recursive_absolute(folder)
	write_all(true)
	say(paths.tell("Session logs", folder))
	return folder

## MUME's output into the all-log: whole lines as `<`, and what stands unfinished at a go-ahead, a prompt, as `?`.
func note_output(text: String, go_ahead: bool) -> void:
	_all_partial += text
	var pieces: PackedStringArray = _all_partial.split("\n")
	_all_partial = pieces[pieces.size() - 1]
	for index: int in range(pieces.size() - 1):
		note_line("<", pieces[index])
	var waiting: String = AnsiText.strip(_all_partial)
	if go_ahead and not _all_partial.is_empty():
		note_line("?", _all_partial)
		_all_partial = ""
	_secret_prompt = _pass_prompt.search(waiting.to_lower()) != null

## One line of MUME's: its plain text, and under it the line as it came when colours made it differ.
func note_line(kind: String, raw: String) -> void:
	var came: String = raw.strip_edges(false, true)
	var plain: String = AnsiText.strip(came).strip_edges(false, true)
	note(kind, plain)
	if plain != came:
		note("~", came.replace("\u001b", "\\e"))

func on_vital_request(id: String, verb: String, marked: bool, automatic: bool) -> void:
	if not enabled or not kinds[COMMANDS] or _echo_off or _secret_prompt:
		return
	note("#", "vital-request " + JSON.stringify({"id": id, "verb": verb, "marked": marked, "auto": automatic}))

## A package into the all-log, but for the terminal's own (its text is there as lines). One named for a login,
## or that carries a command while MUME's echo is off, is written without its payload.
func note_package(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_TERMINAL_OUTPUT:
		return
	var lower: String = package.to_lower()
	if lower.contains("login") or lower.contains("auth") or lower.contains("pass") or (_echo_off and lower.contains("command")):
		note("gmcp", package + " " + NOT_RECORDED)
		return
	if payload == null:
		note("gmcp", package)
		return
	var text: String = JSON.stringify(payload)
	if text.length() > ALL_PAYLOAD_LIMIT:
		text = "%s… [cut, %d characters]" % [text.left(ALL_PAYLOAD_LIMIT), text.length()]
	note("gmcp", package + " " + text)

## The time now, local, to the millisecond: "2026-10-02T10:31:07.123".
static func stamp_now() -> String:
	var unix: float = Time.get_unix_time_from_system()
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return "%s.%03d" % [Time.get_datetime_string_from_unix_time(int(unix) + bias), int((unix - floor(unix)) * 1000.0)]

## The all-log being written, or another of the run's files.
func all_file(part: int = -1) -> String:
	var number: int = _all_part if part < 0 else part
	return root.path_join("live").path_join("all-%s%s.log" % [_all_stamp, "" if number <= 1 else "-%d" % number])

## The kind each of the all-log's marks belongs to; the capture's own notes ("#") have none.
const MARK_KINDS: Dictionary[String, String] = {"<": TEXT, "~": TEXT, "?": TEXT, ">": COMMANDS, "gmcp": DATA}

## One line into the all-log's buffer; the run's file is named at its first.
func note(kind: String, text: String) -> void:
	if not enabled or not kinds.get(MARK_KINDS.get(kind, ""), true):
		return
	var stamp: String = stamp_now()
	if _all_stamp.is_empty():
		_all_stamp = stamp.left(19).replace("T", "-").replace(":", "")
		_all_part = 1
		DirAccess.make_dir_recursive_absolute(root.path_join("live"))
		# Two runs begun in one second share the file: the later one writes on after the earlier.
		_all_bytes = size_of(all_file())
		prune_all()
		_all_buffer.append_array(("%s # all-log of Indemma %s, profile %s; UTC offset minutes %d; marks: < line, ~ the line with its colours, ? prompt, > command sent, gmcp package\n" % [
			stamp, str(ProjectSettings.get_setting("application/config/version", "")), _profile_slug, int(Time.get_time_zone_from_system().get("bias", 0))]).to_utf8_buffer())
	_all_buffer.append_array(("%s %s %s\n" % [stamp, kind, text]).to_utf8_buffer())
	if _all_due_ms < 0:
		_all_due_ms = Time.get_ticks_msec() + ALL_FLUSH_MS
	if _all_buffer.size() >= ALL_FLUSH_BYTES:
		write_all()

## Writes the buffer out, by the game's writer (IoQueue; a thread of its own where none is installed); `wait` writes it
## and waits for it (the game closing, the mode going off, a test). While a thread's write is under way the buffer
## waits for the next frame.
func write_all(wait: bool = false) -> void:
	if _all_writer != null:
		if not wait and _all_writer.is_alive():
			return
		_all_writer.wait_to_finish()
		_all_writer = null
	if _all_buffer.is_empty():
		_all_due_ms = -1
		return
	if _all_bytes > 0 and _all_bytes + _all_buffer.size() > all_rotate_bytes:
		_all_part += 1
		_all_bytes = size_of(all_file())
		prune_all()
	var chunk: PackedByteArray = _all_buffer
	_all_buffer = PackedByteArray()
	_all_due_ms = -1
	_all_bytes += chunk.size()
	if IoQueue.shared() == null and not wait:
		# No writer installed (a test, a tool): a thread of its own, as before.
		_all_writer = Workers.thread(append_bytes.bind(all_file(), chunk))
		return
	# The game's one writer (IoQueue) takes it, in order with the capture's other files; at once where there is none.
	IoQueue.append_bytes(all_file(), chunk)
	if wait:
		IoQueue.flush_shared()

## The run's all-log is ended: what is buffered is written, and the next line begins a new file (under `root`
## as it then is).
func close_all_log() -> void:
	write_all(true)
	_all_stamp = ""
	_all_partial = ""

static func append_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_buffer(bytes)
	file.close()

static func size_of(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var file := FileAccess.open(path, FileAccess.READ)
	return int(file.get_length()) if file != null else 0

## Keeps the folder under its cap: the oldest all-logs go first, never the one being written, and never a
## wishlist capture (the .jsonl files are small and are what was asked for), though those count.
func prune_all() -> void:
	var folder: String = root.path_join("live")
	var total: int = 0
	var old: Array[Dictionary] = []
	for file_name: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file_name)
		var size: int = size_of(path)
		total += size
		var named: RegExMatch = _all_name.search(file_name)
		if named != null and path != all_file():
			old.append({"path": path, "size": size, "time": int(FileAccess.get_modified_time(path)), "stamp": named.get_string(1),
				"part": maxi(1, int(named.get_string(2)))})
	old.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["time"]) != int(b["time"]):
			return int(a["time"]) < int(b["time"])
		if str(a["stamp"]) != str(b["stamp"]):
			return str(a["stamp"]) < str(b["stamp"])
		return int(a["part"]) < int(b["part"]))
	for found: Dictionary in old:
		if total <= all_cap_bytes:
			break
		if DirAccess.remove_absolute(found["path"]) == OK:
			total -= int(found["size"])

# -- Writing ----------------------------------------------------------------------------------------

func file_of(day: String = "") -> String:
	var date: String = day if not day.is_empty() else Time.get_date_string_from_system()
	return root.path_join("live").path_join(date + ".jsonl")

func write(item: Dictionary, what: Dictionary) -> void:
	var id: String = item["id"]
	if int(_written.get(id, 0)) >= int(item["limit"]):
		return
	_written[id] = int(_written.get(id, 0)) + 1
	var position: Dictionary = ctx.session.last_position() if ctx != null else {}
	var record: Dictionary = {"id": id, "time": Time.get_datetime_string_from_system(false, true),
		"room": MumeLink.server_token(position),
		"character": ctx.session.vitals.character if ctx != null and ctx.session.vitals != null else ""}
	record.merge(what)
	# Appended by the writer (IoQueue), off the main thread: a write can wait seconds for a busy disk. A write that
	# fails is the writer's warning in the game's log.
	IoQueue.append(file_of(), JSON.stringify(record) + "\n")
	var was: Dictionary = status.get(id, {})
	status[id] = {"status": STATUS_CAPTURED if str(was.get("status", STATUS_WANTED)) == STATUS_WANTED else str(was.get("status")),
		"count": int(was.get("count", 0)) + 1, "last": int(Time.get_unix_time_from_system())}
	save_status()
	say("Captured %s: %s" % [id, str((item["entry"] as Dictionary).get("need", ""))])
	captured.emit(id, record)
