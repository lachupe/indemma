extends SceneTree

# Pictures of what the transcript leaves out (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"), for the user to judge before it lands: the
# game's HUD in a street of Bree with a character in the game through a link that only pretends to be attached and
# stands in for MMapper (it answers the filter and the quiet reads as the spec's sections 9.3 and 36 say). The
# terminal's stream is fed by hand: three rooms of the loaded map walked, each with its name, its description as
# the map has it, who is there, the exits and a prompt. Nothing is sent anywhere. Off screen only:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> tools/xvfb.sh -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --log-file <scratch>/capture.log \
#       --script tools/transcript_filter_capture.gd -- --map=$(tools/store_paths.py map) --out=<folder> \
#       [--room=117089] [--limit=600]
#
# Each picture is saved whole (NAME.png) and as the bottom window's transcript at full size (NAME-dock.png):
#   1-shown             Main after the walk with View > "Room descriptions in the transcript" ticked: today's look
#   1-shown-large       the same with the transcript opened up (Large transcript), where all three rooms fit
#   2-left-out          the same walk as shipped: the descriptions left out by MMapper's filter
#   2-left-out-large    the same, opened up
#   2-older-mmapper     the same walk with an MMapper that has no filter: the client's own cut
#   3-info-refused      the Info tab after that walk, a quiet prac and two level reads that were done (no line),
#                       and a prac MMapper refused (MUME not idle): the one line
#   4-view-menu         the View menu open, with the new check (NAME-menu.png is the menu at full size)
# It prints `CAPTURE key=value` lines. Nothing is written to the player's settings, and the run quits by itself
# after --limit.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ESC: String = "\u001b"

## An OfflineLink that answers as MMapper would: the filter
## with the filter as it stands; a quiet command is kept for the tool to answer.
class FakeLink extends OfflineLink:
	## What this MMapper has: 1, or 0 for an older one.
	var version: int = 1
	var filter_on: bool = false
	var quiet_waiting: Array[Dictionary] = []

	func send_package(package: String, payload: Variant = null) -> void:
		super.send_package(package, payload)
		if package == Protocol.MMAPPER_TERMINAL_FILTER and version >= 1:
			filter_on = bool((payload as Dictionary).get("roomDescriptions", false))
			feed([[Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": filter_on}]])
		elif package == Protocol.MMAPPER_INPUT_QUIET:
			quiet_waiting.append(payload)

var app: Node3D
var link: FakeLink
var out: String = "user://transcript_filter_capture"
## The rooms walked, on the loaded map, and the way into each.
var walk: Array[String] = []
var ways: Array[String] = []

const PRAC: PackedStringArray = ["You have 2 practice sessions left.", "", "Skill / Spell         Knowledge   Difficulty  Class",
	"Bash                  Fair        Normal      Warrior", "Climb                 Fair        Easy        None",
	"Endurance             Fair        Normal      Warrior", "Kick                  Good        Easy        Warrior",
	"Parry                 Fair        Normal      Warrior", "Rescue                Average     Normal      Warrior",
	"Ride                  Good        Easy        None", "Slashing weapons      Good        Normal      Warrior",
	"Swim                  Good        Easy        None", "Track                 Superb      Normal      None",
	"Wilderness            Superb      Easy        None"]
const SKILLS: Array = [
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Climb", "knowledge": "Fair", "class": "None"},
	{"name": "Endurance", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Parry", "knowledge": "Fair", "class": "Warrior"}, {"name": "Rescue", "knowledge": "Average", "class": "Warrior"},
	{"name": "Ride", "knowledge": "Good", "class": "None"}, {"name": "Slashing weapons", "knowledge": "Good", "class": "Warrior"},
	{"name": "Swim", "knowledge": "Good", "class": "None"}, {"name": "Track", "knowledge": "Superb", "class": "None"},
	{"name": "Wilderness", "knowledge": "Superb", "class": "None"}]
## Who stands in each room walked, as MUME would print them.
const PEOPLE: PackedStringArray = ["A Bree-lander walks here, minding his own business.", "A stray dog sniffs at the ground.", "A watchman stands here, keeping an eye on the street."]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("transcript filter capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "transcript_filter_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	link = FakeLink.new()
	link.state = "connected"
	app.link = link
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	print("transcript filter capture: loading %s" % map_path)
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	var start: String = HeadlessWorld.argument("room", "117089")
	app.navigator.confirm_room(start, true)
	for i: int in range(90):
		await process_frame
	var panel: LoadingPanel = app.loading_panel
	var waited: int = 0
	while panel != null and not panel.gone() and waited < 6000:
		await process_frame
		waited += 1
	print("transcript filter capture: settled after %d more frames" % waited)
	(app.hud.frame as UnitFrame).set_profile("man", "Tester")
	plan_walk(start)
	print("CAPTURE walk=%s ways=%s" % [walk, ways])
	var console: ConsolePanel = app.console
	var filter: TranscriptFilter = app.session_controller.transcript

	# 1. Ticked: the descriptions in Main, as today.
	filter.set_descriptions_shown(true)
	enter_game()
	await answer_quiet()
	clear_console()
	await walk_rooms()
	await take("1-shown")
	console.set_expanded(true)
	await take("1-shown-large")
	console.set_expanded(false)

	# 2. As shipped: left out, by MMapper's filter.
	filter.set_descriptions_shown(false)
	print("CAPTURE filter_on=%s" % [link.filter_on])
	clear_console()
	await walk_rooms()
	await take("2-left-out")
	console.set_expanded(true)
	await take("2-left-out-large")
	console.set_expanded(false)

	# 3. The Info tab after that walk, a quiet prac (Refresh skills) and two level reads, all done: nothing is said
	# of them. Then a prac MMapper refused, MUME not being idle: the one line.
	app.session_controller.skills.request()
	await answer_quiet()
	for count: int in range(2):
		app.level_request.ask()
		await answer_quiet()
	print("CAPTURE info after the reads=%s" % [console.lines_of("info")])
	app.session_controller.skills.request()
	await answer_quiet("refused", "not idle")
	console.show_channel("info")
	await take("3-info-refused")
	print("CAPTURE info=%s" % [console.lines_of("info")])

	# 4. The View menu, with the new check.
	console.show_channel("main")
	var menu: EdgeMenu = app.hud.menu
	menu.set_pinned(true)
	menu.ensure_built()
	for i: int in range(6):
		await process_frame
	var popup: PopupMenu = menu.popup_of("View")
	# Off screen the game's window has no focus, and a popup would close at once: kept open for the picture.
	popup.set_flag(Window.FLAG_POPUP, false)
	menu._menus["View"].show_popup()
	await take("4-view-menu", popup)
	popup.hide()
	popup.set_flag(Window.FLAG_POPUP, true)
	menu.set_pinned(false)

	print("transcript filter capture: done, in %s" % out)
	quit(0)

## Three steps from `start` on the loaded map, never back into a room already walked.
func plan_walk(start: String) -> void:
	var here: String = start
	var seen: Array[String] = [start]
	for step: int in range(3):
		for direction: String in CommandRunner.STEPS:
			var targets: Array[String] = app.catalogue.known_targets(here, direction)
			if not targets.is_empty() and not targets[0] in seen:
				here = targets[0]
				seen.append(here)
				walk.append(here)
				ways.append(direction)
				break

## A character comes into the game: the session's state as an MMapper with both capabilities sends it, and the
## vitals a session gives.
func enter_game() -> void:
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true,
		"quiet": link.version, "hidden": link.version}]])
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "next-level-xp": 250}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "normal", "spell-effort": "normal", "alertness": "normal", "ride": false, "position": "standing"}]])
	link.feed([[Protocol.GROUP_SET, [{"id": 1, "name": "Tester", "type": "you"}]]])

## Answers every quiet command the client has sent, as MMapper does: the reader's package, the notice, the reply.
func answer_quiet(status: String = "done", reason: String = "") -> void:
	while not link.quiet_waiting.is_empty():
		var request: Dictionary = link.quiet_waiting.pop_front()
		var text: String = str(request.get("text", ""))
		var lines: Array = []
		if status == "done":
			if text == "prac":
				lines = Array(PRAC)
				link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 2, "complete": true, "paged": false, "rows": SKILLS}]])
			else:
				lines = ["MMXP 10 45370 1029 2710 0"]
				link.feed([[Protocol.MMAPPER_CHAR_LEVEL, {"level": 10, "xp": 45370, "neededXp": 1029, "tp": 2710, "neededTp": 0, "text": lines[0]}]])
			link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, {"kind": "quiet.command", "id": request.get("id"), "command": text, "count": lines.size()}]])
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": request.get("id"), "text": text, "status": status, "reason": reason,
			"lines": lines, "paged": false, "complete": status == "done"}]])
		await process_frame

## The three rooms walked: the command echoed, Room.Info, the room's text as MUME prints it a line a chunk (without
## the description where this MMapper's filter is on, its notice after the room instead), a prompt, and MMapper's
## position.
func walk_rooms() -> void:
	var console: ConsolePanel = app.console
	for index: int in walk.size():
		var room: Dictionary = app.catalogue.rooms[walk[index]]
		var name_of: String = str(room.get("name", ""))
		var description: String = MapCatalogue.first_field(room, "description").strip_edges()
		var server: String = str(room.get("server_id", ""))
		var info: Dictionary = {"name": name_of, "desc": description}
		if not server.is_empty():
			info["id"] = int(server)
		console.echo("> " + ways[index])
		link.feed([[Protocol.ROOM_INFO, info]])
		say(ESC + "[32m" + name_of + ESC + "[0m\n")
		if not link.filter_on:
			for line: String in description.split("\n"):
				say(line + "\n")
		say(ESC + "[33m" + PEOPLE[index % PEOPLE.size()] + ESC + "[0m\n")
		say("Exits: %s.\n" % ", ".join(PackedStringArray(app.catalogue.exits_of(walk[index]).keys())))
		if link.filter_on:
			var notice: Dictionary = {"kind": "room.description", "text": description}
			if not server.is_empty():
				notice["roomId"] = int(server)
			link.feed([[Protocol.MMAPPER_TERMINAL_HIDDEN, notice]])
		say("\n")
		say("o W C HP:Fine>", true)
		say("\n", false, "mmapper")
		link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": int(server), "name": name_of} if not server.is_empty()
			else {"name": name_of}]])
		# The session's one quiet prac goes with the first room.
		await answer_quiet()
		for i: int in range(20):
			await process_frame

func say(text: String, go_ahead: bool = false, source: String = "mud") -> void:
	link.feed([[Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": text, "source": source, "goAhead": go_ahead}]])

## An empty transcript, Main and Info, for the next picture.
func clear_console() -> void:
	var console: ConsolePanel = app.console
	console._lines = PackedStringArray()
	console._pending = ""
	console._others["info"] = PackedStringArray()
	console._dropped.clear()
	for tab: String in ConsolePanel.CHANNELS:
		console._views[tab].written = false
	console.mark_unread("info", false)
	console.render()

## Lets the HUD settle, then saves the whole window, the transcript at full size, and with `popup` the menu.
func take(name: String, popup: PopupMenu = null) -> void:
	for i: int in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var scale: Vector2 = root.get_final_transform().get_scale()
	var console: ConsolePanel = app.console
	var rect: Rect2 = console.get_global_rect()
	var region := Rect2i(Vector2i(rect.position * scale), Vector2i(rect.size * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.get_region(region).save_png(out.path_join(name + "-dock.png"))
	if popup != null:
		var menu := Rect2i(Vector2i(Vector2(popup.position) * scale) - Vector2i(12, 40), Vector2i(Vector2(popup.size) * scale) + Vector2i(24, 52))
		image.get_region(menu.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png(out.path_join(name + "-menu.png"))
		print("CAPTURE %s menu at=%s size=%s lines=%d" % [name, popup.position, popup.size, popup.item_count])
	print("CAPTURE %s picture=%s scale=%s transcript=%s tab=%s main=%d info=%d" % [name, image.get_size(), scale, rect, console.channel,
		console.lines_of("main").size(), console.lines_of("info").size()])
