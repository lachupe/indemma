# tier: fast
extends "res://tests/test_support.gd"

const COLOURED_KILI: String = "\u001b[32;1mKili\u001b[0;32m"

var ROOT: String = "user://last_teller_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func press(chord: String) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func type_text(chars: String) -> void:
	for idx: int in chars.length():
		var code: int = chars.unicode_at(idx)
		var down := InputEventKey.new()
		down.pressed = true
		down.keycode = OS.find_keycode_from_string(chars[idx].to_upper())
		down.physical_keycode = down.keycode
		down.unicode = code
		Input.parse_input_event(down)
		await settle(1)
		var up: InputEventKey = down.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await settle(1)

func press_space() -> void:
	var down := InputEventKey.new()
	down.pressed = true
	down.keycode = KEY_SPACE
	down.physical_keycode = KEY_SPACE
	down.unicode = 32
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

static func tell(line: String, named: String) -> Dictionary:
	return {"category": "communication", "tag": "tell", "text": line,
		"children": [{"category": "entity", "tag": "character", "text": named}]}

func run() -> void:
	check(LastTeller.from_speech(tell("Kili tells you 'meet me at the ford'", "Kili")) == "Kili", "a player's tell names them")
	check(LastTeller.from_speech(tell("\u001b[32mThe \u001b[1minnkeeper\u001b[0;32m tells you 'It will cost you 25 copper pennies per day.'\u001b[0m",
		"\u001b[1minnkeeper\u001b[0;32m")) == "", "a keeper's quote is no teller")
	check(LastTeller.from_speech(tell("You tell Kili 'on my way'", "Kili")) == "", "nor is the player's own tell")
	check(LastTeller.from_speech({"category": "communication", "tag": "say", "text": "Kili says 'hi'",
		"children": [{"tag": "character", "text": "Kili"}]}) == "", "nor a say")
	check(LastTeller.from_channel({"channel": "tells", "talker": "Ellara", "text": "Ellara tells you 'hi'"}) == "Ellara",
		"Comm.Channel.Text on the tells channel names its talker")
	check(LastTeller.from_channel({"channel": "tales", "talker": "Ellara", "text": "Ellara narrates 'hi'"}) == ""
		and LastTeller.from_channel({"channel": "tells", "talker": "You", "text": "You tell Ellara 'hi'"}) == "",
		"another channel, or the player's own, names nobody")
	group_tell_rule()

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.main_menu.load_key_layers()
	app.remote_echo = true
	var engine: CommandEngine = app.commands.engine
	var prompt: PromptField = app.commands.prompt

	link.sent.clear()
	await press("R")
	check(prompt.visible and prompt.pick_row.visible and prompt.pick.text == "" and prompt.pick_button.disabled,
		"R before any tell: the tell field with an empty name box and nobody to pick")
	prompt.field.text = "hello"
	prompt.submit(prompt.field.text)
	await settle()
	check(prompt.visible and link.sent.is_empty(), "with no name nothing is sent and the field stays: %s" % [link.sent])
	prompt.cancel()
	check(engine.value_of("tell", {}) == "" and engine.value_of("tellers", {}) == "", "before any tell $tell and $tellers are empty")

	await press("T")
	check(prompt.visible and prompt.caption.text == "tell:" and prompt.pick_row.visible and prompt.pick.text == "",
		"T: tell, an empty name box and a words box")
	prompt.pick.text = "Kili"
	prompt.field.text = "wait for me"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell Kili wait for me"] and not prompt.visible, "Enter tells them: %s" % [link.sent])

	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'meet me at the ford'", "Kili"))
	await settle(1)
	check(engine.value_of("tell", {}) == "Kili", "a tell received sets $tell: %s" % [engine.value_of("tell", {})])
	link.package_received.emit("MMapper.Xml.Element", tell("The innkeeper tells you 'It will cost you 25 copper pennies per day.'", "innkeeper"))
	await settle(1)
	check(engine.value_of("tell", {}) == "Kili", "a keeper's quote leaves it: %s" % [engine.value_of("tell", {})])
	link.channel_text.emit({"channel": "tells", "talker": "Ellara", "text": "Ellara tells you 'are you there?'"})
	await settle(1)
	check(engine.value_of("tell", {}) == "Ellara", "GMCP Comm.Channel.Text sets it too: %s" % [engine.value_of("tell", {})])
	check(engine.value_of("tellers", {}) == "Ellara, Kili", "$tellers lists them, newest first: %s" % [engine.value_of("tellers", {})])
	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells the group 'works'", "Kili"))
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": "Kili tells the group 'works'"})
	link.channel_text.emit({"channel": "group", "talker": "Kili", "text": "works"})
	link.feed([ProtocolFrames.comm_group(COLOURED_KILI, "works")])
	link.package_received.emit("MMapper.Log.Line", ranked(-1, "comm.gtell", "Kili tells the group 'works'"))
	await settle(1)
	check(engine.value_of("tell", {}) == "Ellara" and engine.value_of("tellers", {}) == "Ellara, Kili",
		"a group tell after a private one leaves whom the reply key answers, and the list's order: %s" % [engine.value_of("tellers", {})])
	link.sent.clear()
	await press("R")
	check(prompt.visible and prompt.pick.text == "Ellara", "R fills in the last teller: '%s'" % prompt.pick.text)
	var picks: PopupMenu = prompt.pick_button.get_popup()
	check(picks.item_count == 2 and picks.get_item_text(0) == "Ellara" and picks.get_item_text(1) == "Kili",
		"the pick lists who told you something, newest first, never the keeper: %d" % picks.item_count)
	await press("Down")
	check(prompt.pick.text == "Kili", "Down in the reply field takes the teller before: '%s'" % prompt.pick.text)
	await press("Down")
	check(prompt.pick.text == "Kili", "Down at the oldest stays: '%s'" % prompt.pick.text)
	await press("Up")
	check(prompt.pick.text == "Ellara", "Up takes the newer one: '%s'" % prompt.pick.text)
	link.sent.clear()
	await press("F")
	await press("R")
	check(link.sent.is_empty() and prompt.visible, "F and R are letters while the field has the focus: %s" % [link.sent])
	prompt.field.text = "yes, at the ford"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell Ellara yes, at the ford"], "Enter tells them: %s" % [link.sent])
	link.sent.clear()
	await press("F")
	check(link.sent == ["look"], "F looks: %s" % [link.sent])
	link.sent.clear()
	await press("L")
	check(link.sent.is_empty(), "L has no shipped binding: %s" % [link.sent])
	await press_space()
	check(link.sent == ["flee"], "the spacebar flees: %s" % [link.sent])

	link.sent.clear()
	await press("G")
	check(prompt.visible and prompt.caption.text == "gtell:", "G opens the group tell's field: '%s'" % prompt.caption.text)
	prompt.field.text = "heal me"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell group heal me"], "Enter tells the group: %s" % [link.sent])
	await press("N")
	check(prompt.visible and prompt.caption.text == "narrate:" and not prompt.pick_row.visible, "N opens narrate's field: '%s'" % prompt.caption.text)
	prompt.cancel()

	typed("#alias te=tell $tell $0")
	check(typed("te on my way") == ["tell Ellara on my way"], "te tells the last teller: %s" % [link.sent])
	await prompt_checks(engine, prompt)
	await candidate_and_filter_checks(engine, prompt)
	reaction_checks()
	await older_starter_checks(engine, prompt)
	await seen_everywhere_checks(engine, prompt)
	await mob_speaker_checks(engine)
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a tell received sets $tell and $tellers, the player's own names too, from MUME's markup or Comm.Channel.Text (not a keeper's quote, not the player's own); R (#prompt -pick=tellers -value=$tell) opens the tell field with the last teller and a pick of the others, and tells them, as `te` does; T has an empty name box; G and N open 'gtell:' and 'narrate:'; #prompt -value fills the field (an unset variable reads empty), -pick takes any variable's list; T offers tell partners first, then whoever the room, the group or a channel showed; Tab picks as Space does; a mob the client knows is offered only as a tell partner or when a player of that name is here; Y, X and Ctrl+W set the target, the door and the wimpy")
	end_test(1 if failed else 0)

func hear_tell(named: String) -> void:
	var line: String = "%s tells you 'are you there?'" % named
	link.feed([ProtocolFrames.terminal_output(line + "\n")])
	link.package_received.emit("MMapper.Xml.Element", tell(line, named))
	await settle(1)

func older_starter_checks(engine: CommandEngine, prompt: PromptField) -> void:
	var refused: PackedStringArray = []
	engine.said.connect(func(text: String, bad: bool) -> void:
		if bad:
			refused.append(text))
	app.session_controller.forget_features()
	link.feed([ProtocolFrames.session_state(), [Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "in the game, the player's rules run")
	typed("#var tell=nobody")
	typed("#action >tell ^$1 tells you=#var tell=$1")
	await hear_tell("Ellara")
	check(refused.is_empty() and engine.value_of("tell", {}) == "Ellara",
		"the older starter rules run with no error and $tell is the sender: '%s' %s" % [engine.value_of("tell", {}), refused])
	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'here'", "Kili"))
	link.feed([ProtocolFrames.terminal_output("Kili tells you 'here'\n")])
	await settle(1)
	check(refused.is_empty() and engine.value_of("tell", {}) == "Kili",
		"the game's write before the player's rule gives the sender too: '%s' %s" % [engine.value_of("tell", {}), refused])
	for named: String in [COLOURED_KILI, "Dúrin"]:
		var plain: String = AnsiText.plain(named)
		var line: String = "%s tells you 'here'" % named
		typed("#var tell=nobody")
		link.feed([ProtocolFrames.terminal_output(line + "\n")])
		await settle(1)
		var ruled: String = str(engine.value_of("tell", {}))
		typed("#var tell=nobody")
		link.package_received.emit("MMapper.Xml.Element", tell(line, named))
		await settle(1)
		check(refused.is_empty() and ruled == plain and engine.value_of("tell", {}) == plain,
			"the player's rule and the game give one $tell for '%s': '%s' '%s'" % [plain, ruled, engine.value_of("tell", {})])
	typed("#unaction >tell")
	refused.clear()
	typed("#var tell=Gimli")
	check(refused.is_empty() and engine.value_of("tell", {}) == "Gimli", "$tell is the player's to set: '%s' %s" % [engine.value_of("tell", {}), refused])
	await press("R")
	check(prompt.visible and prompt.pick.text == "Gimli", "and R opens on it: '%s'" % prompt.pick.text)
	prompt.cancel()
	await hear_tell("Ellara")
	check(engine.value_of("tell", {}) == "Ellara", "the next private tell replaces it: '%s'" % engine.value_of("tell", {}))
	typed("#var tellers=Dori, Nori")
	check(refused.is_empty() and engine.value_of("tellers", {}) == "Dori, Nori", "nor is $tellers refused: '%s' %s" % [engine.value_of("tellers", {}), refused])
	await hear_tell("Kili")
	check(str(engine.value_of("tellers", {})).begins_with("Kili, Ellara"), "the next tell brings the list back: '%s'" % engine.value_of("tellers", {}))
	refused.clear()
	typed("#var gmcp.x=1")
	typed("#var map.x=1")
	check(refused.size() == 2, "$gmcp and $map stay read-only: %s" % [refused])
	app.session_controller.forget_features()
	await hear_tell("Ellara")
	check(not engine.core.vars.has("tell") or engine.core.vars["tell"] != "Ellara", "a tell is not saved into the player's file: %s" % [engine.core.vars])

func offered(engine: CommandEngine) -> PackedStringArray:
	return str(engine.value_of("tellers", {})).split(", ", false)

func seen_everywhere_checks(engine: CommandEngine, prompt: PromptField) -> void:
	app.session_controller.forget_features()
	link.feed([ProtocolFrames.session_state(), [Protocol.CHAR_NAME, {"name": "Idwar"}]])
	link.channel_text.emit({"channel": "tales", "talker": "Bofur", "text": "Bofur narrates 'west road clear'"})
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 41, "name": "Frerin", "type": "neutral"}]]])
	await settle(1)
	check(offered(engine) == PackedStringArray(["Frerin", "Bofur"]),
		"below a tell, whoever was shown last ranks first: %s" % [offered(engine)])
	await hear_tell("Kili")
	typed("tell Ellara hello")

	check(offered(engine) == PackedStringArray(["Ellara", "Kili", "Frerin", "Bofur"]),
		"a tell either way ranks above whoever was only seen: %s" % [offered(engine)])

	app.commands.forget_tellers()
	await hear_tell("Kili")
	var crowd: PackedStringArray = ["*Gorbag*", "Idwar"]
	for index: int in 600:
		crowd.append("Nab%s%s" % [char(97 + floori(index / 26.0)), char(97 + index % 26)])
	app.commands.note_people(crowd)
	var listed: PackedStringArray = offered(engine)
	check(listed.size() == LastTeller.MAX_CANDIDATES and listed[0] == "Kili" and listed[1] == "Nabaa" and not listed.has("Gorbag") and not listed.has("Idwar"),
		"a list of people keeps its order below the tell partners and never pushes one out: %d, %s" % [listed.size(), listed.slice(0, 2)])

	app.commands.forget_tellers()
	var intel: SkillIntelState = app.session_controller.readers.skill_intel
	intel.note_command("who")
	intel.feed_terminal("Players\n-------\n      Kili the Archer\n  <W> Ellara\n\n2 allies on.\n", false)
	intel.feed_terminal("o HP:Fine>", true)
	check(offered(engine) == PackedStringArray(["Kili", "Ellara"]), "whoever the who list names is offered for a tell: %s" % [offered(engine)])

	app.commands.forget_tellers()
	var channels: Array[Array] = [["says", "Alda", "says"], ["yells", "Bera", "yells"], ["songs", "Cira", "sings"],
		["prayers", "Dora", "prays"], ["narrates", "Erin", "narrates"]]
	for row: Array in channels:
		link.channel_text.emit({"channel": row[0], "talker": row[1], "text": "%s %s 'hail'" % [row[1], row[2]]})
	link.package_received.emit("MMapper.Xml.Element", {"category": "communication", "tag": "say", "text": "Mata says:  pink?",
		"children": [{"category": "entity", "tag": "character", "text": "Mata"}]})
	link.feed([ProtocolFrames.comm_group("Frar", "wait")])
	link.channel_text.emit({"channel": "says", "talker": "*an Orc*", "text": "*an Orc* says 'grr'"})
	link.channel_text.emit({"channel": "says", "talker": "a hungry wolf", "text": "A hungry wolf says 'grr'"})
	link.channel_text.emit({"channel": "says", "talker": "Someone", "text": "Someone says 'psst'"})
	link.package_received.emit("MMapper.Xml.Element", {"category": "communication", "tag": "say", "text": "The storyteller says 'long ago' in Westron.", "children": []})
	link.package_received.emit("MMapper.Xml.Element", {"category": "communication", "tag": "yell", "text": "Ugluk yells 'charge'",
		"children": [{"category": "entity", "tag": "enemy", "text": "Ugluk"}]})
	link.channel_text.emit({"channel": "socials", "talker": "Gror", "text": "Gror bows."})
	await settle(1)
	check(offered(engine) == PackedStringArray(["Frar", "Mata", "Erin", "Dora", "Cira", "Bera", "Alda"]),
		"say, yell, song, prayer, narrate and group name their speaker, never a mob or an enemy: %s" % [offered(engine)])

	await press("T")
	await type_text("er")
	await press("Down")
	var highlighted: String = prompt.selected_pick()
	await press("Tab")
	check(highlighted == "Bera" and prompt.visible and prompt.pick.text == highlighted and not prompt.pick_list.visible and prompt.field.has_focus(),
		"Tab picks the highlighted name and moves to the message: '%s' '%s'" % [highlighted, prompt.pick.text])
	prompt.cancel()
	app.commands.forget_tellers()
	await press("T")
	await press("Tab")
	check(prompt.visible and prompt.pick.has_focus() and prompt.pick.text == "", "Tab with nothing to pick stays in the name box")
	prompt.cancel()

func says(named: String, channel: String = "says") -> void:
	link.channel_text.emit({"channel": channel, "talker": named, "text": "%s %s 'hail'" % [named, channel]})

func mob_speaker_checks(engine: CommandEngine) -> void:
	app.session_controller.forget_features()
	link.feed([ProtocolFrames.session_state(), [Protocol.CHAR_NAME, {"name": "Idwar"}]])
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 51, "name": "Zorblax", "type": "npc"}]]])
	says("Zorblax")
	says("Baker")
	says("Dúnadan", "narrates")
	link.package_received.emit("MMapper.Xml.Element", {"category": "communication", "tag": "say", "text": "Barliman says 'hail'",
		"children": [{"category": "entity", "tag": "character", "text": "Barliman"}]})
	says("Alda")
	await settle(1)
	check(offered(engine) == PackedStringArray(["Alda"]),
		"a mob of the database or an npc in the room that speaks is not offered, a player is: %s" % [offered(engine)])

	typed("tell Barliman hello")
	says("Barliman")
	await settle(1)
	check(offered(engine) == PackedStringArray(["Barliman", "Alda"]), "a mob's name you told stays offered: %s" % [offered(engine)])

	app.commands.forget_tellers()
	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 52, "name": "Baker", "type": "neutral"}]],
		["Group.Set", [{"id": 2, "name": "Dúnadan", "type": "ally"}]]])
	await settle(1)
	app.commands.forget_tellers()
	says("Baker")
	says("Dúnadan", "narrates")
	await settle(1)
	check(offered(engine) == PackedStringArray(["Dúnadan", "Baker"]),
		"a player in the room or the group wins over a mob of the same name: %s" % [offered(engine)])

func prompt_checks(engine: CommandEngine, prompt: PromptField) -> void:
	typed("#unvar target")
	await press("Y")
	check(prompt.visible and prompt.caption.text == "target:" and not prompt.pick_row.visible and prompt.field.text == "",
		"Y opens the target's field, empty with no $target: '%s' '%s'" % [prompt.caption.text, prompt.field.text])
	prompt.field.text = "orc"
	prompt.submit(prompt.field.text)
	await settle()
	check(engine.vars.get("target") == "orc", "Enter sets $target: %s" % [engine.vars.get("target")])
	await press("Y")
	check(prompt.field.text == "orc", "Y again holds the target to edit: '%s'" % prompt.field.text)
	check(prompt.field.get_selected_text() == "orc", "typing replaces the held target: '%s' selected" % prompt.field.get_selected_text())
	prompt.cancel()
	await press("X")
	check(prompt.visible and prompt.caption.text == "door:", "X opens the door's field: '%s'" % prompt.caption.text)
	prompt.field.text = "gate"
	prompt.submit(prompt.field.text)
	await settle()
	check(engine.vars.get("door") == "gate", "Enter sets $door: %s" % [engine.vars.get("door")])
	link.sent.clear()
	await press("Ctrl+W")
	check(prompt.visible and prompt.caption.text == "wimpy:", "Ctrl+W opens the wimpy's field: '%s'" % prompt.caption.text)
	prompt.field.text = "40"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["wimpy 40"], "Enter sends wimpy: %s" % [link.sent])
	typed("#var friends=Bofur, Bombur,, Dori")
	typed("#prompt -pick=friends -value=Dori ask: ask $0")
	check(prompt.pick_row.visible and prompt.pick.text == "Dori" and prompt.picks == PackedStringArray(["Bofur", "Bombur", "Dori"]),
		"-pick takes a player's variable as its list, -value fills the box: %s '%s'" % [prompt.picks, prompt.pick.text])
	prompt.cancel()
	typed("#prompt -value=${door}s say: say $0")
	check(prompt.field.text == "gates" and not prompt.pick_row.visible, "-value fills the field with no -pick: '%s'" % prompt.field.text)
	prompt.cancel()
	typed("#prompt -pick=nothing_here who: tell $0")
	check(prompt.pick_row.visible and prompt.picks.is_empty() and prompt.pick_button.disabled, "-pick of an unset variable: nothing to pick")
	prompt.cancel()

func group_tell_rule() -> void:
	for line: String in ["Kili tells the group 'works'", "Kili tells the group 'don't wait'", "The old guide tells the group 'east'", "You tell the group 'test'"]:
		check(LastTeller.is_group_tell(line), "a group tell: %s" % line)
	for line: String in ["Kili tells you 'works'", "Kili tells you 'Bofur tells the group 'east''", "You tell Kili 'You tell the group 'east''",
			"Kili says 'she tells the group 'east''", "tells the group", ""]:
		check(not LastTeller.is_group_tell(line), "no group tell: %s" % line)
	var spoken: Dictionary = tell("%s tells the group 'works'\u001b[0m" % COLOURED_KILI, COLOURED_KILI)
	check(LastTeller.from_speech(spoken) == "" and LastTeller.from_speech(spoken, LastTeller.GROUP) == "Kili",
		"the markup of a group tell names its speaker for the group's sound only")
	var quoting: Dictionary = tell("Kili tells you 'Bofur tells the group 'east''", "Kili")
	check(LastTeller.from_speech(quoting) == "Kili" and LastTeller.from_speech(quoting, LastTeller.GROUP) == "",
		"a private tell that quotes a group tell stays private")
	for payload: Dictionary in [{"channel": "tells", "talker": "Kili", "text": "Kili tells the group 'works'"}, {"channel": "group", "talker": "Kili", "text": "works"}]:
		check(LastTeller.from_channel(payload) == "" and LastTeller.from_channel(payload, LastTeller.GROUP) == "Kili",
			"nor does the channel text of a group tell name a private teller: %s" % [payload])

func ranked(sequence: int, kind: String, plain: String) -> Dictionary:
	return {"seq": sequence, "plain": plain, "text": plain, "priority": 10, "tags": ["comm", kind], "rule": "d.tag." + kind}

func group_tell_sounds(shots: ShotVoices) -> void:
	var arrivals: Dictionary[String, Callable] = {
		"markup": func(words: String) -> void: link.package_received.emit("MMapper.Xml.Element", tell("%s tells the group '%s'\u001b[0m" % [COLOURED_KILI, words], COLOURED_KILI)),
		"channel": func(words: String) -> void: link.feed([[Protocol.COMM_CHANNEL_TEXT,
			{"channel": "tells", "talker": COLOURED_KILI, "text": "%s tells the group '%s'\u001b[0m" % [COLOURED_KILI, words]}]]),
		"package": func(words: String) -> void: link.feed([ProtocolFrames.comm_group(COLOURED_KILI, words)]),
		"log": func(words: String) -> void: link.package_received.emit("MMapper.Log.Line", ranked(-1, "comm.gtell", "Kili tells the group '%s'" % words)),
	}
	for first: String in arrivals:
		var words: String = "by %s first" % first
		arrivals[first].call(words)
		check(shots.sounding("note.group_tell") == 1 and shots.sounding() == 1, "a group tell by %s alone plays the group's sound and no other" % first)
		for other: String in arrivals:
			if other != first:
				arrivals[other].call(words)
		check(shots.sounding("note.group_tell") == 1 and shots.sounding() == 1, "with %s first its copies stay quiet: %d" % [first, shots.sounding()])
		shots.stop_all()

func reaction_checks() -> void:
	var sound: SoundEngine = app.contexts.ui.sound
	var shots: ShotVoices = sound.shots
	shots.set_process(false)
	var log: ImportantLog = app.session_controller.important_log
	var engine: CommandEngine = app.commands.engine
	sound.settings.set_value(SoundSettings.TELL, SoundSettings.TELL_ALWAYS, false)
	engine.run_typed("#reaction comm.tell sound=ui.alert")
	shots.stop_all()
	var first: String = "Kili tells you 'meet at the bridge'"
	var entry: Dictionary = ranked(101, "comm.tell", first)
	link.package_received.emit("MMapper.Xml.Element", tell(first, "Kili"))
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": "meet at the bridge"})
	link.package_received.emit("MMapper.Log.Line", entry)
	check(shots.sounding() == 1 and shots.sounding("ui.alert") == 1, "markup, body-only GMCP and Log play the replacement once")
	link.package_received.emit("MMapper.Log.Line", entry)
	check(shots.sounding() == 1, "repeated sequence stays quiet")
	var second: String = "Kili tells you 'meet at the inn'"
	link.package_received.emit("MMapper.Log.Line", ranked(102, "comm.tell", second))
	link.package_received.emit("MMapper.Xml.Element", tell(second, "Kili"))
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": second})
	check(shots.sounding("ui.alert") == 2 and shots.sounding() == 2, "a different rapid tell sounds even with the Log first")
	for voice: ShotVoices.Voice in shots.flats:
		if voice.shot != null:
			check(voice.started and voice.flat.bus == SoundMix.NOTIFY, "tell replacement plays on Notify")
	shots.stop_all()
	engine.run_typed("#reaction comm.tell sound=off")
	link.channel_text.emit({"channel": "tell", "talker": "Kili", "text": "quiet"})
	link.package_received.emit("MMapper.Log.Line", ranked(103, "comm.tell", "Kili tells you 'quiet'"))
	check(shots.sounding() == 0 and engine.value_of("tell", {}) == "Kili", "sound off silences both paths and preserves replies")
	engine.run_typed("#reaction comm.tell off")
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": "hush"})
	check(shots.sounding() == 0, "a reaction switched off is silent")
	engine.run_typed("#unreaction comm.tell")
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": "back"})
	link.channel_text.emit({"channel": "tells", "talker": "Gandalf", "text": "back"})
	check(shots.sounding("note.tell") == 2, "removing the reaction restores the default for two distinct senders")
	shots.stop_all()
	group_tell_sounds(shots)
	engine.run_typed("#reaction comm.gtell sound=spell.fire")
	link.feed([ProtocolFrames.comm_group(COLOURED_KILI, "wait")])
	link.package_received.emit("MMapper.Log.Line", ranked(104, "comm.gtell", "Kili tells the group 'wait'"))
	link.package_received.emit("MMapper.Comm.Group", {"speaker": "you", "text": "on my way"})
	check(shots.sounding() == 1 and shots.sounding("spell.fire") == 1, "only the incoming group tell sounds once")
	sound.settings.set_value(SoundSettings.EFFECTS_ON, false, false)
	check(shots.sounding() == 1 and shots.flats[0].flat.bus == SoundMix.NOTIFY, "a world sample used for a tell stays on Notify")
	sound.settings.set_value(SoundSettings.NOTIFY_ON, false, false)
	link.package_received.emit("MMapper.Comm.Group", {"speaker": "Kili", "text": "here"})
	check(shots.sounding() == 0, "muting Notify releases and silences custom pings")
	sound.settings.set_value(SoundSettings.NOTIFY_ON, true, false)
	sound.settings.set_value(SoundSettings.EFFECTS_ON, true, false)
	sound.settings.set_value(SoundSettings.TELL, SoundSettings.TELL_NEVER, false)
	link.package_received.emit("MMapper.Comm.Group", {"speaker": "Kili", "text": "now"})
	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'ready'", "Kili"))
	check(shots.sounding() == 0, "Never applies to both custom and default tell sounds")
	engine.run_typed("#reaction comm.narrate sound=ui.click level=0")
	var other: Dictionary = ranked(105, "comm.narrate", "Kili narrates 'here'")
	link.package_received.emit("MMapper.Log.Line", other)
	check(shots.sounding("ui.click") == 1, "a live non-tell reaction is independent of Log visibility and tell policy")
	shots.stop_all()
	log.add_line(other)
	engine.fate_of_entry(other)
	log.entries()
	var echoed: Dictionary = ranked(106, "comm.narrate", "echo")
	echoed["tags"] = ["echo"]
	link.package_received.emit("MMapper.Log.Line", echoed)
	check(shots.sounding() == 0, "history, re-evaluation and echoed commands do not make sounds")
	engine.run_typed("#reaction comm.narrate sound=pt.bells")
	engine.rule_fates()
	for path: String in shots.sounds.paths_of("pt.bells"):
		check(shots.asked.has(path), "the profile warms each custom take before a message arrives")
	link.package_received.emit("MMapper.Log.Line", ranked(107, "comm.narrate", "Kili narrates 'listen'"))
	check(shots.sounding("pt.bells") == 1, "the first message plays a custom recording")
	shots.stop_all()
	engine.run_typed("#reaction comm.narrate sound=bed.cave")
	link.package_received.emit("MMapper.Log.Line", ranked(108, "comm.narrate", "Kili narrates 'later'"))
	check(shots.sounding() == 0, "a loop cannot occupy a notification voice")
	var pairs := LastTeller.new()
	check(pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.MARKUP, 0.0)
		and pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.MARKUP, 0.1)
		and not pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.CHANNEL, 0.2)
		and not pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.CHANNEL, 0.3),
		"two repeated messages pair with two channel copies")
	check(pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.LOG, 3.0),
		"after the copy window an identical message stands alone")
	pairs.forget()
	check(pairs.first_copy(LastTeller.DIRECT, "Kili", "again", LastTeller.Source.MARKUP, 3.1),
		"copies from an old session cannot swallow a new message")
	shots.set_process(true)

func candidate_and_filter_checks(engine: CommandEngine, prompt: PromptField) -> void:
	var pool := LastTeller.Candidates.new()
	pool.note("Beli", LastTeller.Tier.SEEN, "Idwar")
	pool.note("Idwar", LastTeller.Tier.TELL, "Idwar")
	pool.note("Bofur", LastTeller.Tier.SEEN, "Idwar")
	pool.note("Kili", LastTeller.Tier.TELL, "Idwar")
	pool.note("Aldor", LastTeller.Tier.SEEN, "Idwar")
	pool.note("Dwalin", LastTeller.Tier.SEEN, "Idwar")
	pool.note("Kili", LastTeller.Tier.SEEN, "Idwar")
	check(pool.ranked() == PackedStringArray(["Kili", "Dwalin", "Aldor", "Bofur", "Beli"]),
		"candidates rank tells first, then everyone else by freshness alone, and exclude own name: %s" % [pool.ranked()])
	check(PromptField.filter_candidates(PackedStringArray(["Ellara", "Kili", "Bofur", "Beli"]), "e") == PackedStringArray(["Ellara", "Beli"]),
		"filter puts prefix matches before substring matches, preserving freshness order")
	check(PromptField.filter_candidates(PackedStringArray(["Joanna", "Annie", "Ann"]), "ann") == PackedStringArray(["Ann", "Annie", "Joanna"]),
		"the name typed in full comes first")
	check(LastTeller.sent_tell_target("tell Ellara hello") == "Ellara"
		and LastTeller.sent_tell_target("tell group hello") == "",
		"sent_tell_target extracts private tell targets and ignores group tells")
	check(LastTeller.same_side_room_player({"id": 1, "name": "*Beli*", "type": "ally"}) == "Beli"
		and LastTeller.same_side_room_player({"id": 2, "name": "*Ugluk*", "type": "enemy"}) == ""
		and LastTeller.same_side_room_player({"id": 3, "name": "a wolf", "type": "npc"}) == ""
		and LastTeller.same_side_room_player({"id": 4, "name": "*an Orc*"}) == ""
		and LastTeller.same_side_room_player({"id": 5, "name": "*the Troll*"}) == "",
		"same_side_room_player keeps allies/neutral players and excludes enemies and mobs")
	check(LastTeller.speaker_from_channel({"channel": "tales", "talker": "*Ugluk*", "text": "*Ugluk* narrates 'charge'"}) == ""
		and LastTeller.speaker_from_speech({"category": "communication", "tag": "narrate", "text": "Ugluk narrates 'charge'",
			"children": [{"category": "entity", "tag": "enemy", "text": "Ugluk"}]}) == ""
		and LastTeller.speaker_from_line("*Ugluk* narrates 'charge'") == "",
		"narrate extractors exclude enemy-tagged speakers")
	var late_own := LastTeller.Candidates.new()
	late_own.note("Idwar", LastTeller.Tier.SEEN)
	late_own.note("Beli", LastTeller.Tier.SEEN)
	check(late_own.ranked("Idwar") == PackedStringArray(["Beli"]),
		"ranked() filters out own_name even when noted before Char.Name arrived: %s" % [late_own.ranked("Idwar")])
	check(LastTeller.same_side_group_player({"id": 1, "name": "Balin", "type": "player"}) == "Balin"
		and LastTeller.same_side_group_player({"id": 2, "name": "Idwar", "type": "you"}) == ""
		and LastTeller.same_side_group_player({"id": 3, "name": "a horse", "type": "npc"}) == "",
		"same_side_group_player keeps group players and excludes self and NPCs")

	app.commands.forget_tellers()
	link.feed([[Protocol.ROOM_CHARS_SET, [
		{"id": 10, "name": "*Beli*", "type": "ally"},
		{"id": 11, "name": "Dwalin", "type": "neutral"},
		{"id": 12, "name": "*Ugluk*", "type": "enemy"},
		{"id": 13, "name": "a hungry wolf", "type": "npc"},
		{"id": 14, "name": "Idwar", "type": "ally"},
		{"id": 15, "name": "*an Orc*"},
	]]])
	link.feed([[Protocol.CHAR_NAME, {"name": "Idwar"}]])
	await settle(1)
	link.feed([[Protocol.GROUP_SET, [
		{"id": 1, "name": "Idwar", "type": "you"},
		{"id": 2, "name": "a pack horse", "type": "npc"},
		{"id": 3, "name": "Balin", "type": "player"},
	]]])
	link.channel_text.emit({"channel": "tales", "talker": "Bofur", "text": "Bofur narrates 'west road clear'"})
	link.package_received.emit("MMapper.Xml.Element", {"category": "communication", "tag": "narrate",
		"text": "Aldor narrates 'anyone near Bree?'", "children": [{"category": "entity", "tag": "character", "text": "Aldor"}]})
	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'ready?'", "Kili"))
	typed("tell Ellara on my way")
	await settle(1)
	check(engine.value_of("tell", {}) == "Kili", "sending a tell leaves $tell as the last received teller: %s" % [engine.value_of("tell", {})])
	check(engine.value_of("tellers", {}) == "Ellara, Kili, Aldor, Bofur, Balin, Dwalin, Beli",
		"$tellers ranks tells first, then the rest, newest first, excluding own name/mobs/enemies: %s" % [engine.value_of("tellers", {})])

	link.sent.clear()
	await press("T")
	check(prompt.visible and prompt.pick.has_focus() and prompt.pick_list.visible and prompt.selected_pick() == "Ellara",
		"T focuses pick and shows freshness-ranked matches with top selected: '%s'" % prompt.selected_pick())
	await type_text("b")
	check(prompt.pick.has_focus() and prompt.filtered_picks == PackedStringArray(["Bofur", "Balin", "Beli"]) and prompt.selected_pick() == "Bofur",
		"typing 'b' filters live without stealing focus and selects top match: %s '%s'" % [prompt.filtered_picks, prompt.selected_pick()])
	await press("Down")
	check(prompt.selected_pick() == "Balin", "Down steps to next filtered match: '%s'" % prompt.selected_pick())
	await press("Up")
	check(prompt.selected_pick() == "Bofur", "Up steps back to previous filtered match: '%s'" % prompt.selected_pick())
	await type_text("a")
	check(prompt.filtered_picks == PackedStringArray(["Balin"]) and prompt.selected_pick() == "Balin",
		"typing 'a' narrows to Balin: %s" % [prompt.filtered_picks])
	await press_space()
	check(prompt.pick.text == "Balin" and not prompt.pick_list.visible and prompt.field.has_focus() and prompt.field.text == "",
		"Space confirms selected candidate, hides list, and moves focus to message field: pick='%s' field='%s'" % [prompt.pick.text, prompt.field.text])
	prompt.field.text = "meet at east gate"
	prompt.submit(prompt.field.text)
	await settle(1)
	check(link.sent == ["tell Balin meet at east gate"] and not prompt.visible,
		"Enter sends tell with confirmed name and closes prompt: %s" % [link.sent])

	await press("T")
	await type_text("li")
	check(prompt.filtered_picks == PackedStringArray(["Balin", "Kili", "Dwalin", "Beli"]) and prompt.selected_pick() == "Balin",
		"substring match preserves freshness order after tell promotion: %s" % [prompt.filtered_picks])
	await press("Escape")
	check(not prompt.visible and not prompt.pick_list.visible, "Escape cancels prompt and hides match list")

	link.sent.clear()
	await press("T")
	await type_text("Thorin")
	check(prompt.filtered_picks.is_empty() and not prompt.pick_list.visible,
		"unmatched typing hides match list: %s" % [prompt.filtered_picks])
	await press_space()
	check(prompt.pick.text == "Thorin" and prompt.field.has_focus() and prompt.field.text == "",
		"Space confirms typed text when no candidate matches: '%s'" % prompt.pick.text)
	prompt.field.text = "hold the gate"
	prompt.submit(prompt.field.text)
	await settle(1)
	check(link.sent == ["tell Thorin hold the gate"], "Enter sends tell to typed name: %s" % [link.sent])

	await press("T")
	check(prompt.pick_list_box.get_child_count() > 1, "candidate list renders clickable items")
	var first_item := prompt.pick_list_box.get_child(0) as Button
	var second_item := prompt.pick_list_box.get_child(1) as Button
	check(first_item != null and first_item.text == "Thorin" and second_item != null and second_item.text == "Balin",
		"sent tell promotes Thorin to top ahead of Balin: '%s', '%s'" % [first_item.text if first_item != null else "", second_item.text if second_item != null else ""])
	if second_item != null:
		second_item.pressed.emit()
		await settle(1)
	check(prompt.pick.text == "Balin" and not prompt.pick_list.visible and prompt.field.has_focus(),
		"clicking a candidate fills pick, hides list, and focuses message field")
	prompt.cancel()
	app.session_controller.forget_features()
	check(engine.value_of("tell", {}) == "" and engine.value_of("tellers", {}) == "",
		"forget_features clears session tell candidates and last teller")
