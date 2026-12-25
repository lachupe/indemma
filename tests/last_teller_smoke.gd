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
	typed("#var tell=Gimli")
	check(engine.value_of("tell", {}) == "Ellara" and not engine.vars.has("tell"), "$tell is the game's, read-only: #var leaves it")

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
	check(link.sent == ["flee"], "F flees: %s" % [link.sent])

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
	reaction_checks()
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a tell received sets the read-only $tell and $tellers from MUME's markup or Comm.Channel.Text (not a keeper's quote, not the player's own); R (#prompt -pick=tellers -value=$tell) opens the tell field with the last teller and a pick of the others, and tells them, as `te` does; T has an empty name box; G and N open 'gtell:' and 'narrate:'; #prompt -value fills the field (an unset variable reads empty), -pick takes any variable's list; Y, X and Ctrl+W set the target, the door and the wimpy")
	end_test(1 if failed else 0)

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
