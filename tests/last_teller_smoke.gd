# tier: fast
extends "res://tests/test_support.gd"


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
	check(prompt.visible and prompt.whom_row.visible and prompt.whom.text == "" and prompt.whom_pick.disabled,
		"R before any tell: the tell field with an empty name box and nobody to pick")
	prompt.field.text = "hello"
	prompt.submit(prompt.field.text)
	await settle()
	check(prompt.visible and link.sent.is_empty(), "with no name nothing is sent and the field stays: %s" % [link.sent])
	prompt.cancel()

	await press("Alt+T")
	check(prompt.visible and prompt.caption.text == "tell:" and prompt.whom_row.visible, "Alt+T: tell, a name box and a words box")
	prompt.whom.text = "Kili"
	prompt.field.text = "wait for me"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["tell Kili wait for me"] and not prompt.visible, "Enter tells them: %s" % [link.sent])

	link.package_received.emit("MMapper.Xml.Element", tell("Kili tells you 'meet me at the ford'", "Kili"))
	await settle(1)
	check(engine.vars.get("tell") == "Kili", "a tell received sets $tell: %s" % [engine.vars.get("tell")])
	link.package_received.emit("MMapper.Xml.Element", tell("The innkeeper tells you 'It will cost you 25 copper pennies per day.'", "innkeeper"))
	await settle(1)
	check(engine.vars.get("tell") == "Kili", "a keeper's quote leaves it: %s" % [engine.vars.get("tell")])
	link.channel_text.emit({"channel": "tells", "talker": "Ellara", "text": "Ellara tells you 'are you there?'"})
	await settle(1)
	check(engine.vars.get("tell") == "Ellara", "GMCP Comm.Channel.Text sets it too: %s" % [engine.vars.get("tell")])

	link.sent.clear()
	await press("R")
	check(prompt.visible and prompt.whom.text == "Ellara", "R fills in the last teller: '%s'" % prompt.whom.text)
	var picks: PopupMenu = prompt.whom_pick.get_popup()
	check(picks.item_count == 2 and picks.get_item_text(0) == "Ellara" and picks.get_item_text(1) == "Kili",
		"the pick lists who told you something, newest first, never the keeper: %d" % picks.item_count)
	await press("Down")
	check(prompt.whom.text == "Kili", "Down in the reply field takes the teller before: '%s'" % prompt.whom.text)
	await press("Down")
	check(prompt.whom.text == "Kili", "Down at the oldest stays: '%s'" % prompt.whom.text)
	await press("Up")
	check(prompt.whom.text == "Ellara", "Up takes the newer one: '%s'" % prompt.whom.text)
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

	typed("#alias te=tell $tell $0")
	check(typed("te on my way") == ["tell Ellara on my way"], "te tells the last teller: %s" % [link.sent])

	reaction_checks()
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a tell received sets $tell from MUME's markup or Comm.Channel.Text (not a keeper's quote, not the player's own); R opens the tell field with the last teller and a pick of the others, and tells them, as `te` does; Alt+T has a name box and a words box; G opens 'gtell:'")
	end_test(1 if failed else 0)

func ranked(sequence: int, kind: String, plain: String) -> Dictionary:
	return {"seq": sequence, "plain": plain, "text": plain, "priority": 10, "tags": ["comm", kind], "rule": "d.tag." + kind}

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
	check(shots.sounding() == 0 and engine.vars.get("tell") == "Kili", "sound off silences both paths and preserves replies")
	engine.run_typed("#reaction comm.tell off")
	link.channel_text.emit({"channel": "tells", "talker": "Kili", "text": "back"})
	link.channel_text.emit({"channel": "tells", "talker": "Gandalf", "text": "back"})
	check(shots.sounding("note.tell") == 2, "removing the reaction restores the default for two distinct senders")
	shots.stop_all()
	engine.run_typed("#reaction comm.gtell sound=spell.fire")
	link.package_received.emit("MMapper.Comm.Group", {"speaker": "Kili", "text": "wait"})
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
