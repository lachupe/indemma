# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var quick: QuickButtons
var console: ConsolePanel
var controller: SessionController

func _initialize() -> void:
	call_deferred("run")

func feed_log(plain: String, tags: Array = [], extra: Dictionary = {}) -> void:
	var entry: Dictionary = {"plain": plain, "text": plain, "route": "log", "tags": tags}
	for key: Variant in extra:
		entry[key] = extra[key]
	link.feed([[Protocol.MMAPPER_LOG_LINE, entry]])

func feed_room(server_id: int) -> void:
	link.feed([[Protocol.ROOM_INFO, {"id": server_id, "name": "Room %d" % server_id}]])

func click_button(label: String) -> Array[String]:
	link.sent.clear()
	await click_quick(quick, label)
	return link.sent.duplicate()

func bbcode_balanced(bbcode: String) -> bool:
	var stack: Array[String] = []
	var i: int = 0
	var n: int = bbcode.length()
	while i < n:
		var open_idx: int = bbcode.find("[", i)
		if open_idx < 0:
			break
		var close_idx: int = bbcode.find("]", open_idx + 1)
		if close_idx < 0:
			return false
		var inner: String = bbcode.substr(open_idx + 1, close_idx - open_idx - 1)
		if inner == "lb" or inner == "rb":
			i = close_idx + 1
			continue
		if inner.begins_with("/"):
			var tag_name: String = inner.substr(1).to_lower()
			if stack.is_empty() or stack[-1] != tag_name:
				return false
			stack.pop_back()
		else:
			var tag_name: String = inner.get_slice("=", 0).to_lower()
			stack.append(tag_name)
		i = close_idx + 1
	return stack.is_empty()

func test_console_hints() -> void:
	var header: String = ConsoleHints.linkify("[color=#d3d7cf]# Hint:[/color]", {})
	check(header == "[b][color=%s]# Hint:[/color][/b]" % HudStyle.markup_colour(&"title"), "hint header styled with title token")

	var enter_line: String = ConsoleHints.linkify("#   Press enter to skip the introduction.", {})
	check("[url=cmd:]Press enter[/url]" in enter_line and bbcode_balanced(enter_line), "press enter wrapped and balanced")

	var colored_open: String = ConsoleHints.linkify("#   Type [color=#fce94f]open exit[/color] to open the door.", {})
	check("[url=cmd:open exit]open exit[/url]" in colored_open and bbcode_balanced(colored_open), "colored open exit wrapped and balanced")

	var split_open: String = ConsoleHints.linkify("#   Type [b][color=#fce94f]open[/color] [color=#fce94f]exit[/color][/b] to open.", {})
	check("[url=cmd:open exit]open[/url]" in split_open and "[url=cmd:open exit]exit[/url]" in split_open and bbcode_balanced(split_open),
		"split colored command wrapped and balanced")

	var tower_hills: String = ConsoleHints.linkify("#   Type [color=#fce94f]pray to the tower hills[/color] to leave.", {})
	check("[url=cmd:pray to the tower hills]pray to the tower hills[/url]" in tower_hills and bbcode_balanced(tower_hills),
		"longest hint command matched before pray")

	var look_sign: String = ConsoleHints.linkify("#   Welcome to MUME! Type [color=#fce94f]look sign[/color] to read it.", {})
	check("[url=cmd:look sign]look sign[/url]" in look_sign and bbcode_balanced(look_sign), "look sign matched before look")

	var confirm_pray: String = ConsoleHints.linkify("Are you sure? Please type [color=#fce94f]pray[/color] again if you wish to skip the tutorial.", {})
	check("[url=cmd:pray]pray[/url]" in confirm_pray and bbcode_balanced(confirm_pray), "confirm pray wrapped and balanced")

	var south_line: String = ConsoleHints.linkify("#   You may also type [color=#fce94f]south[/color] to leave.", {})
	check("[url=cmd:south]south[/url]" in south_line and bbcode_balanced(south_line), "south direction wrapped")

	var non_word: String = ConsoleHints.linkify("#   prototype look and type looking.", {})
	check("[url=" not in non_word, "non-whole-word hints are not wrapped")

	var existing_url: String = ConsoleHints.linkify("#   Type [url=reader:faq]look[/url] now.", {})
	check("[url=cmd:" not in existing_url and bbcode_balanced(existing_url), "existing url span is not nested")

	var spoof_comm: String = ConsoleHints.linkify("#   Type open exit to open the door.", {"tags": ["comm", "comm.say"]})
	var spoof_echo: String = ConsoleHints.linkify("#   Type open exit to open the door.", {"tags": ["echo"]})
	var spoof_local: String = ConsoleHints.linkify("#   Type open exit to open the door.", {"local": true})
	check("[url=" not in spoof_comm and "[url=" not in spoof_echo and "[url=" not in spoof_local,
		"comm, echo, and local lines are never linkified")

	var dir_list: String = ConsoleHints.linkify(
		"#   Type [color=#c4a000]north[/color], [color=#c4a000]south[/color], [color=#c4a000]east[/color], [color=#c4a000]west[/color], [color=#c4a000]up[/color], or [color=#c4a000]down[/color] to move in a given direction.", {})
	var all_dirs_linked: bool = bbcode_balanced(dir_list)
	for dir: String in ["north", "south", "east", "west", "up", "down"]:
		if not ("[url=cmd:%s]%s[/url]" % [dir, dir]) in dir_list:
			all_dirs_linked = false
	check(all_dirs_linked, "direction list links all six directions with balanced bbcode: %s" % dir_list)

	var non_dir_sentence: String = ConsoleHints.linkify("#   Type look to wake up and calm down.", {})
	check("[url=cmd:look]look[/url]" in non_dir_sentence and "[url=cmd:up]" not in non_dir_sentence and "[url=cmd:down]" not in non_dir_sentence,
		"up and down outside direction list are not linked")

	var bracket_line: String = ConsoleHints.linkify("#   Type [lb]x[rb] look to check.", {})
	check("[url=cmd:look]" not in bracket_line and bbcode_balanced(bracket_line), "unrelated bracket text stays balanced")

func test_console_link_clicks() -> void:
	link.sent.clear()
	console.transcript.meta_clicked.emit("cmd:open exit")
	check(link.sent == ["open exit"], "safe cmd link sends command: %s" % [link.sent])

	link.sent.clear()
	console.transcript.meta_clicked.emit("cmd:")
	check(link.sent == [""], "empty cmd link sends enter: %s" % [link.sent])

	link.sent.clear()
	console.transcript.meta_clicked.emit("cmd:quit")
	console.transcript.meta_clicked.emit("cmd:delete")
	check(link.sent.is_empty(), "unsafe cmd links are rejected: %s" % [link.sent])

func test_tutorial_flow() -> void:
	feed_log("#   Type open exit to open the door.", ["comm", "comm.say"])
	feed_log("#   Type open exit to open the door.", ["echo"])
	feed_log("#   Type open exit to open the door.", [], {"local": true})
	await settle()
	check(quick.labels().is_empty(), "spoofed comm, echo, and local lines add no offers: %s" % [quick.labels()])

	feed_log("#   Press enter to skip the introduction.")
	await settle()
	check(quick.entry_of("Skip intro") != null, "skip intro offered")
	check(await click_button("Skip intro") == [""], "skip intro sends empty line: %s" % [link.sent])
	feed_log("You wake with a start.")
	await settle()
	check(quick.entry_of("Skip intro") == null, "wake clears skip intro")

	feed_log("#   Type look to see where you are.")
	await settle()
	check(quick.entry_of("Look") != null, "look offered")
	feed_room(1002)
	await settle()
	check(quick.entry_of("Look") == null, "room change clears look")

	feed_log("#   Type open exit to open the door.")
	await settle()
	check(quick.entry_of("Open exit") != null, "open exit offered")
	feed_log("An old man says 'You might not know me yet.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Open exit") == null, "old man speaking clears open exit")

	feed_log("#   Type say yes to accept.")
	await settle()
	check(quick.entry_of("Say yes") != null, "say yes offered")
	feed_log("You say 'yes'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Say yes") == null, "saying yes clears say yes")

	feed_log("Gandalf says 'Do you agree to join me and take up this quest?'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Nod Gandalf") != null, "nod gandalf offered")
	feed_log("You nod in agreement.", ["comm"])
	await settle()
	check(quick.entry_of("Nod Gandalf") == null, "nodding clears nod gandalf")

	feed_log("#   Type say yes to accept.")
	feed_log("Gandalf says 'Do you agree to join me and take up this quest?'", ["comm", "comm.say"])
	feed_log("Gandalf says 'Good!'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Nod Gandalf") == null and quick.entry_of("Say yes") == null, "gandalf good clears nod and say yes")

	feed_log("Gandalf says 'Check your worn equipment.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Equipment") != null, "equipment offered")
	feed_log("Gandalf says 'Looks like you're ready, traveler.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Equipment") == null, "gandalf ready clears equipment")

	feed_log("Gandalf says 'Follow me, traveler.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Follow Gandalf") != null, "follow offered")
	link.feed([[Protocol.MMAPPER_CHAR_FOLLOWERS, {"following": "Gandalf", "leader": {"name": "Gandalf", "you": false}, "players": [], "followers": []}]])
	await settle()
	check(quick.entry_of("Follow Gandalf") == null, "followers package clears follow")

	feed_log("Gandalf says 'Consider fighting the snake.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Consider snake") != null, "consider snake offered")
	feed_log("A slithering snake is at the edge.")
	await settle()
	check(quick.entry_of("Consider snake") == null, "snake consider output clears consider snake")

	feed_log("Gandalf says 'Always consider your opponent before striking!'", ["comm", "comm.say"])
	feed_log("Gandalf says 'Perhaps we do not need to resort to violence.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Consider snake") == null, "gandalf peace clears consider snake")

	feed_log("Gandalf says 'Let us prepare a campfire.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Camp") != null, "camp offered")
	feed_log("You start making your camp.")
	await settle()
	check(quick.entry_of("Camp") == null, "camp start clears camp")

	feed_log("Gandalf says 'Please rest, traveler.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Rest") != null, "rest offered")
	feed_log("You sit down and rest your tired bones.")
	await settle()
	check(quick.entry_of("Rest") == null, "sitting down clears rest")

	feed_log("Gandalf says 'Ride behind me, traveler.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Ride horse") != null, "ride horse offered")
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "ride", "actor": "you", "detail": "mount"}]])
	await settle()
	check(quick.entry_of("Ride horse") == null, "ride mount event clears ride horse")

	feed_log("Gandalf says 'Please dismount, traveler.'", ["comm", "comm.say"])
	await settle()
	check(quick.entry_of("Dismount") != null, "dismount offered")
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "ride", "actor": "you", "detail": "dismount"}]])
	await settle()
	check(quick.entry_of("Dismount") == null, "ride dismount event clears dismount")

	feed_log("#   Type pray to skip the tutorial.")
	await settle()
	check(quick.entry_of("Skip to Mandos") != null, "skip to mandos offered")
	feed_log("Are you sure? Please type pray again if you wish to skip the tutorial.")
	await settle()
	check(quick.entry_of("Skip to Mandos") == null and quick.entry_of("Confirm pray") != null, "confirm pray replaces skip to mandos")

	feed_log("#   Type south to leave the tutorial.")
	await settle()
	check(quick.entry_of("South (Black Hill)") != null, "south offered")
	feed_log("You gasp and find yourself in the Halls of Mandos.")
	await settle()
	check(quick.entry_of("South (Black Hill)") == null and quick.entry_of("Confirm pray") == null, "mandos arrival line clears hints")

	feed_log("#   Welcome to MUME! Type look sign to begin.")
	await settle()
	check(quick.entry_of("Look sign") != null, "look sign offered")
	feed_log("You blink, you vanish!")
	await settle()
	check(quick.labels().is_empty(), "vanish clears all tutorial offers")

	var place_entry := QuickButtons.Entry.new()
	place_entry.key = "room mume:10578781 Look sign"
	place_entry.label = "Look sign"
	place_entry.command = "look sign"
	place_entry.priority = 7
	quick.show_present([place_entry])
	feed_log("#   Welcome to MUME! Type look sign to begin.")
	await settle()
	check(quick.entry_of("Look sign") == null and quick.labels().count("Look sign") == 1,
		"welcome hint does not duplicate places.txt look sign: %s" % [quick.labels()])
	quick.show_present([])

func test_mandos_and_places() -> void:
	var layer := InputProfile.new()
	layer.clear()
	check(layer.read_text(FileAccess.get_file_as_string("res://data/config/system/places.txt"), "places.txt").is_empty(), "places.txt reads clean")
	var mandos_key: String = "-room mume:10578781 Look sign"
	var awaiting_key: String = "-room mume:4489332 Look sign"
	check(layer.quicks.has(mandos_key) and layer.quicks[mandos_key].command == "look sign" and layer.quicks[mandos_key].priority == 7,
		"places.txt has mandos 10578781 look sign at priority 7")
	check(layer.quicks.has(awaiting_key) and layer.quicks[awaiting_key].command == "look sign" and layer.quicks[awaiting_key].priority == 7,
		"places.txt has mandos 4489332 look sign at priority 7")

	app.profile = {"race": "", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tower Hills") == null, "empty race adds no tower hills fallback")

	app.console.submit("#quick Own=look")
	app.profile = {"race": "dwarf", "subrace": "longbeard", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tower Hills") != null and quick.entry_of("Pray Blue Mountains") != null and quick.entry_of("Pray Bree") != null,
		"dwarf gets mandos pray buttons: %s" % [quick.labels()])
	check(quick.entry_of("Pray Tower Hills").priority == QuickButtons.PRIORITY_USUAL - 1, "tower hills priority below player default")
	check(quick.entry_of("Pray Blue Mountains").priority == QuickButtons.PRIORITY_USUAL - 2, "other pray towns priority below tower hills")
	check(await click_button("Pray Tower Hills") == ["pray to the tower hills"], "tower hills command exact")
	check(await click_button("Pray Blue Mountains") == ["pray blue mountains"], "blue mountains command exact")

	feed_room(-1)
	await settle()
	check(quick.entry_of("Pray Tower Hills") != null, "unknown server id does not clear mandos buttons")

	app.console.submit("#quick -pri 7 Look sign=look sign")
	app.profile = {"race": "elf", "subrace": "noldo", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Own") != null and quick.entry_of("Look sign") != null and quick.entry_of("Pray Tower Hills") != null,
		"5-town elf never evicts player pri-5 quick button or look sign: %s" % [quick.labels()])
	check(await click_button("Pray Lórien") == ["pray lorien"], "elf lorien strips diacritic")
	app.console.submit("#unquick Look sign")

	app.profile = {"race": "hobbit", "subrace": "harfoot", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(await click_button("Pray The Shire") == ["pray shire"], "hobbit shire trims the")

	app.profile = {"race": "man", "subrace": "beorning", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	var mandos_count: int = 0
	for label: String in quick.labels():
		if label.begins_with("Pray "):
			mandos_count += 1
	check(mandos_count == 5 and quick.entry_of("Pray Anduin Vale") != null, "beorning caps at 5 pray buttons with anduin vale: %s" % [quick.labels()])

	app.profile = {"race": "orc", "subrace": "tarkhnarb", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tower Hills") == null and quick.entry_of("Own") != null, "orc gets no free peoples pray buttons")

	app.profile = {"race": "numenorean", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tharbad") != null and quick.entry_of("Pray Tower Hills") == null and quick.entry_of("Pray Bree") == null,
		"black numenorean gets only tharbad: %s" % [quick.labels()])

	app.profile = {"race": "dwarf", "subrace": "longbeard", "name": "Grombald"}
	feed_room(4489332)
	await settle()
	check(quick.entry_of("Pray Tower Hills") == null and quick.entry_of("Pray Bree") == null and layer.quicks.has("-room mume:4489332 Leave") \
		and layer.quicks["-room mume:4489332 Leave"].command == "leave", "the Halls of Awaiting are left first: no pray buttons, a Leave button: %s" % [quick.labels()])
	app.profile = {"race": "dwarf", "subrace": "longbeard", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	feed_room(15496063)
	await settle()
	check(quick.entry_of("Pray Tower Hills") == null and quick.entry_of("Pray Blue Mountains") == null and quick.entry_of("Own") != null,
		"leaving mandos clears pray buttons while keeping player quick button: %s" % [quick.labels()])

func test_pk_and_forget() -> void:
	var pk: PkSwitch = app.readers.pk_switch
	feed_log("#   Type open exit to open the door.")
	await settle()
	check(quick.entry_of("Open exit") != null, "offer present before pk")
	pk.set_manual(true)
	await settle()
	check(quick.entry_of("Open exit") == null, "pk clears offers")
	feed_log("#   Type open exit to open the door.")
	await settle()
	check(quick.entry_of("Open exit") == null, "pk suppresses offers")
	pk.set_manual(false)
	await settle()
	check(quick.entry_of("Open exit") == null, "turning pk off does not resurrect cleared offers")

	app.profile = {"race": "dwarf", "subrace": "longbeard", "name": "Grombald"}
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tower Hills") != null, "mandos buttons present before forget")
	controller.forget_features()
	await settle()
	check(quick.labels().is_empty(), "forget_features clears offers")
	feed_room(10578781)
	await settle()
	check(quick.entry_of("Pray Tower Hills") != null, "re-entering mandos after forget repopulates")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(4)
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "log": 1}],
		[Protocol.CHAR_VITALS, {"hp": 100, "maxhp": 100}]])
	await settle()
	quick = app.hud.quick
	console = app.hud.console
	controller = app.session_controller
	test_console_hints()
	test_console_link_clicks()
	await test_tutorial_flow()
	await test_mandos_and_places()
	await test_pk_and_forget()
	app.free()
	await process_frame
	if not failed:
		print("PASS: tutorial hints linkify safely, Gandalf and Mandos offers appear and clear cleanly, and player buttons survive")
	end_test(1 if failed else 0)
