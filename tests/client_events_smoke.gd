# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_events_smoke-%d" % OS.get_process_id()
var failed: bool = false
var sent: Array[String] = []
var notes: Array[String] = []
var bad: Array[String] = []
var now: float = 100.0
var in_play: bool = true
var targeted: Array[String] = []
var current: CommandEngine

func _initialize() -> void:
	call_deferred("run")

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.tree = ConfigTree.new(ROOT)
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, is_bad: bool) -> void:
		notes.append(text)
		if is_bad:
			bad.append(text))
	made.clock = func() -> float: return now
	made.listening = func() -> bool: return in_play
	made.handlers["target"] = func(args: String, _context: Dictionary) -> void:
		targeted.append(args)
		current.hear_event("target", {"word": args, "name": args})
	current = made
	clear()
	return made

func clear() -> void:
	sent.clear()
	notes.clear()
	bad.clear()
	targeted.clear()

func typed(made: CommandEngine, line: String) -> void:
	clear()
	made.run_typed(line)

func fields() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event >hurt Char.Vitals={say $event.hp of $event.maxhp}")
	check(bad.is_empty() and notes.size() == 1, "a rule for a package is taken: %s" % [notes])
	check(made.wants_event("Char.Vitals") and not made.wants_event("Char.Name"), "only the package a rule names is wanted")
	check_eq(made.hear_event("Char.Vitals", {"hp": 40.0, "maxhp": 120.0}), 1, "the package runs its rule once")
	check_eq(sent, ["say 40 of 120"], "with the package's fields, whole numbers written whole")
	check_eq(made.hear_event("Char.Name", {"name": "Kili"}), 0, "a package no rule names runs nothing")
	typed(made, "#event Group.Set={say $event.1.name $event.0.at.room $event.0.lead}")
	made.hear_event("Group.Set", [{"name": "Kili", "at": {"room": 7}, "lead": true}, {"name": "Balin"}])
	check_eq(sent, ["say Balin 7 true"], "a list is read by its index, a nested field with dots")
	typed(made, "#event Char.Name={say [$event.door$event.nothing]}")
	made.hear_event("Char.Name", {"door": {"a": 1}, "nothing": null})
	check(sent == ["say []"] and notes.size() == 1 and bad.is_empty(), "a field that is no scalar, or not there, reads empty and says nothing: %s %s" % [sent, notes])
	check_eq(GmcpValues.flat("event", {"hp": null, "moves": 9}), {"event.moves": "9"}, "a field without a value is absent")
	check_eq(GmcpValues.flat("event", {"a": [1.5, {"b": "x"}]}), {"event.a.0": "1.5", "event.a.1.b": "x"}, "one flattening")

func hostile_values() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event room={say $event.name}")
	for name: String in ["Bree;drop all", "#target troll", "{drop all}", "a} ;#target troll;{", "$1 $target ${event.id}"]:
		clear()
		made.hear_event("room", {"id": "5", "name": name})
		check(sent == ["say " + name] and targeted.is_empty() and bad.is_empty(), "a value stays text: %s gave %s %s" % [name, sent, notes])
	typed(made, "#event room={$event.name}")
	clear()
	made.hear_event("room", {"name": "#target troll"})
	check(targeted.is_empty() and sent.is_empty(), "nor is a value alone a client command: %s %s" % [sent, targeted])

func missing_fields() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event Char.Vitals={#if ($event.hp < 50) quaff;#if ($event.hp * 100 / $event.maxhp < 50) flee;#if ($event.hp != \"\") say hp;#if ($event.mp < 10) rest}")
	clear()
	made.hear_event("Char.Vitals", {"mp": 5})
	check(sent == ["rest"] and notes.is_empty(), "a field the package lacks fires no comparison and stops nothing: %s %s" % [sent, notes])
	clear()
	made.hear_event("Char.Vitals", {"hp": 40, "maxhp": 100})
	check_eq(sent, ["quaff", "flee", "say hp"], "and one it brings does")
	clear()
	made.run_rule("action x", "#if ($event.hp < 50) quaff", {})
	check(sent.is_empty() and bad.size() == 1, "outside an event rule it is unknown: %s" % [notes])

func switched_off_meanwhile() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event >first room={say first;#event -second}")
	typed(made, "#event >second room=say second")
	clear()
	check_eq(made.hear_event("room", {}), 1, "a rule that an earlier one of the same event switched off does not run")
	check_eq(sent, ["say first"], "nor sends")
	typed(made, "#action >one ^Go={say one;#unaction two}")
	typed(made, "#action >two ^Go=say two")
	clear()
	check(made.hear("Go") == 1 and sent == ["say one"], "nor does an action taken away by an earlier one of the same line: %s" % [sent])

func names() -> void:
	var made: CommandEngine = engine()
	for name: String in ["nope", "Char.Vital", "char.Vitals", "Comm.Tell", "="]:
		typed(made, "#event %s={say hi}" % name)
		check(bad.size() == 1 and made.rules_of("event").is_empty(), "#event %s is refused and not kept: %s" % [name, notes])
	typed(made, "#event room")
	check(bad.size() == 1 and bad[0].contains("#help events"), "a rule without commands names the help page: %s" % [bad])
	var read := InputProfile.new()
	read.clear()
	var errors: PackedStringArray = read.read_text("#event room=look\n#event Char.Vital=look\n", "core.txt")
	check(errors.size() == 1 and errors[0].begins_with("core.txt:2") and read.actions.size() == 1, "in a file the line is named: %s" % [errors])
	typed(made, "#help events")
	for name: String in EventNames.OWN:
		check(EventNames.is_known(name) and notes[0].contains(name + ":"), "#help events holds %s" % name)
	for name: String in ProtocolDecoder.known_names():
		check(EventNames.is_known(name) and notes[0].contains(name), "#help events holds %s" % name)
	check(EventNames.is_known("comm.tell"), "a kind of line is an event")

func labels() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event >here room={say $event.name}")
	typed(made, "#event >also room={say $event.id}")
	check_eq(made.hear_event("room", {"id": "5", "name": "Bree"}), 2, "every rule of an event runs")
	check_eq(sent, ["say Bree", "say 5"], "in the order of the file")
	typed(made, "#event -here")
	typed(made, "#event -also")
	check(made.hear_event("room", {}) == 0 and sent.is_empty() and not made.wants_event("room"), "a label that is off runs nothing")
	typed(made, "#event +here")
	check(made.wants_event("room"), "and is switched on again")
	typed(made, "#event")
	check(notes.size() == 1 and notes[0].contains(">here room={say $event.name}") and notes[0].contains("off"), "#event lists them: %s" % [notes])
	typed(made, "#unevent here")
	check(not made.wants_event("room") and made.rules_of("event").size() == 1, "#unevent takes one away by its label")
	typed(made, "#event room=look")
	typed(made, "#unevent room")
	check(bad.is_empty() and not made.wants_event("room"), "and one without a label by its name: %s" % [bad])
	typed(made, "#unevent room")
	check(bad.size() == 1, "one that is not there is said")

func layers() -> void:
	var made: CommandEngine = engine()
	made.character = InputProfile.new("kili")
	typed(made, "#event >here room={say core}")
	typed(made, "#event -char >here room={say kili}")
	made.hear_event("room", {})
	check_eq(sent, ["say kili"], "the character's rule stands in the core's place")

func loops() -> void:
	var made: CommandEngine = engine()
	typed(made, "#event target={say now $event.word;#target troll}")
	made.hear_event("target", {"word": "orc"})
	check(sent == ["say now orc"] and targeted == ["troll"], "a target rule that targets runs once: %s %s" % [sent, targeted])
	typed(made, "#target orc;say after")
	check_eq(sent, ["say after", "say now orc"], "an event of a typed line runs when the line is done")
	check_eq(targeted, ["orc", "troll"], "once")
	typed(made, "#action ^Go=#target bear")
	made.hear("Go")
	check_eq(sent, ["say now bear"], "an action's command raises the event too")
	made.handlers["script"] = func(args: String, _context: Dictionary) -> void:
		current.as_rule("script " + args, current.run.bind("#target " + args))
	typed(made, "#event target={#script bear}")
	clear()
	made.hear_event("target", {"word": "orc"})
	check(targeted == ["bear"] and bad.is_empty(), "nor does what a script started by the rule does: %s %s" % [targeted, bad])
	made.handlers.erase("script")
	made.run("#target orc;say $nothing")
	check(made.stopped(), "what waited leaves the line's own end as it was")
	now += 100.0
	clear()
	typed(made, "#event >often room={say x}")
	clear()
	var fired: int = 0
	for n: int in range(CommandEngine.FIRE_LIMIT + 5):
		fired += made.hear_event("room", {})
	check_eq(fired, CommandEngine.FIRE_LIMIT, "a rule that fires too often is switched off")
	check(bad.size() == 1 and bad[0].contains("#event +often"), "said once, with the way back: %s" % [bad])

func outside_play() -> void:
	var made: CommandEngine = engine()
	in_play = false
	typed(made, "#event Char.Vitals=look")
	typed(made, "#event disconnected={#print gone;look;#print never}")
	typed(made, "#event left={#var away=1}")
	clear()
	check(made.hear_event("Char.Vitals", {}) == 0 and sent.is_empty(), "out of the game a package runs nothing")
	check_eq(made.hear_event("disconnected", {}), 1, "the link going down runs its rule")
	check(sent.is_empty() and notes == ["gone", EventNames.NO_SENDS], "client commands run, a line for MUME is refused and stops it: %s" % [notes])
	made.hear_event("left", {})
	check(made.vars.get("away") == "1" and made.withheld.is_empty(), "left runs its client commands, and the refusal ends with the rule")
	in_play = true
	typed(made, "look")
	check_eq(sent, ["look"], "a typed line goes out as ever")
	var link := OfflineLink.new()
	var sink: CommandSink = CommandSink.over(link)
	sink.withheld = func() -> String: return current.withheld
	made.handlers["send"] = func(args: String, _context: Dictionary) -> void: sink.send(args)
	typed(made, "#event connected={#send Kili}")
	made.hear_event("connected", {})
	check(link.sent.is_empty(), "#send is refused there too")
	typed(made, "#send look")
	check_eq(link.sent, ["look"], "and goes out elsewhere")
	sink.release()
	made.handlers.clear()
	link.free()

func other_peoples_files() -> void:
	var made: CommandEngine = engine()
	var text: String = "#event room=look\n#event >evil target={say hi;#script hello x}\n"
	var folder: String = ConfigTree.folder(ROOT).path_join(ConfigTree.INCLUDES)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("shared.txt"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	made.core.includes["shared"] = 1
	var said: PackedStringArray = made.restack()
	check(made.wants_event("room") and not made.wants_event("target"), "an include's event rule that runs a script is left out: %s" % [said])
	check(said.size() == 1 and said[0].contains("shared.txt:2"), "and named with its line: %s" % [said])
	var parts: Array[Dictionary] = ClientDocs.extract_import_files("```core.txt\n%s```\n" % text)
	check(parts.size() == 1 and (parts[0]["errors"] as PackedStringArray).size() == 1, "an import refuses it as an error: %s" % [parts])

func written_and_read() -> void:
	var text: String = "# mine\n#event >here room={say $event.name}\n\n# the fight\n#event >-hurt Char.Vitals={\n  say $event.hp\n  look\n}\n#event >- comm.tell=#print x\n#action ^x=look\n"
	var profile := InputProfile.new()
	profile.clear()
	check(profile.read_text(text, "core.txt").is_empty(), "event lines read with no diagnostic")
	check_eq(profile.written_over(text).strip_edges(), text.strip_edges(), "written back unchanged, comments and order kept")
	profile.actions[">here"]["on"] = false
	var changed: String = profile.written_over(text)
	check(changed.begins_with("# mine\n#event >-here room={say $event.name}\n\n# the fight\n"), "a change stays in its place: %s" % changed)
	var again := InputProfile.new()
	again.clear()
	check(again.read_text(profile.all_text(), "all").is_empty(), "the whole text reads again")
	check_eq(again.actions, profile.actions, "and holds the same rules")

func nothing_shipped() -> void:
	var files: PackedStringArray = ConfigTree.files_under(ConfigTree.TEMPLATES)
	for at: int in range(files.size()):
		files[at] = ConfigTree.TEMPLATES.path_join(files[at])
	files.append_array(ClientDocs.shipped_files())
	check(files.size() > 3, "the shipped files are found: %s" % [files])
	for path: String in files:
		var profile := InputProfile.new()
		profile.clear()
		profile.read_text(FileAccess.get_file_as_string(path), path)
		check(profile.actions.values().all(func(action: Dictionary) -> bool: return InputProfile.rule_of(action) != "event"),
			"%s ships no event rule (ADR 0272)" % path)

func from_the_link() -> void:
	var made: CommandEngine = engine()
	var link: OfflineLink = detached_link()
	var lifecycle := SessionLifecycle.new()
	lifecycle.link = link
	lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, func(_state: String) -> void: pass)
	var lines := ImportantLog.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var events := ClientEvents.new()
	events.engine = made
	events.playing = func() -> bool: return in_play
	events.targets = TargetState.new()
	events.targets.chars = chars
	var heard: Array[String] = []
	events.raised.connect(func(name: String, payload: Variant) -> void:
		heard.append(name)
		made.hear_event(name, payload))
	events.listen(PackageRouter.of(link), lifecycle, lines)
	in_play = false
	link.set_state("connected")
	check_eq(heard, ["connected"], "the link up is an event")
	link.feed([["Char.Name", {"name": "Kili"}]])
	in_play = true
	heard.clear()
	link.feed([["Char.Vitals", {"hp": 5}], ["Char.Vitals", {"hp": 6}]])
	check_eq(heard, ["playing", "Char.Vitals", "Char.Vitals"], "playing comes once, ahead of the package that shows it")
	typed(made, "#event room={say $event.id $event.name}")
	clear()
	for id: int in [5, 5, 6]:
		link.feed([["MMapper.Map.Position", {"serverId": id, "name": "Bree"}]])
	check_eq(sent, ["say 6 Bree"], "room comes when the room changes, not where you start")
	typed(made, "#event target={say $event.word}")
	clear()
	link.feed([["Room.Chars.Set", [{"id": 3, "name": "an orc", "type": "npc"}]]])
	events.targets.select(3)
	check(sent.size() == 1 and sent[0] == "say " + chars.exact_for(3) and not chars.exact_for(3).is_empty(), "a target picked carries its word: %s" % [sent])
	var vitals := CharVitals.new()
	events.targets.vitals = vitals
	link.feed([["Room.Chars.Set", [{"id": 3, "name": "an orc", "type": "npc"}, {"id": 16, "name": "a warg", "type": "npc", "fighting": "you"}]]])
	vitals.receive("Char.Vitals", {"opponent": "a warg"})
	check_eq(events.targets.opponent_id(), 16, "the warg fights the player")
	typed(made, "#event target={#print [$event.word] [$event.name]}")
	events.targets.select(-1)
	events.targets.select(3)
	clear()
	events.targets.drop_pick()
	check_eq(notes, ["[] []"], "the player's own pick lost in a fight: the event names nobody, never the opponent")
	events.targets.select(3)
	clear()
	events.targets.select(-1)
	check_eq(notes, ["[%s] [%s]" % [events.targets.target_word(), events.targets.target_title()]], "cleared in a fight: the opponent, as $target")
	check(not events.targets.target_word().is_empty(), "which has a word")
	typed(made, "#event comm.tell={#print $event.who/$event.said/$event.level}")
	clear()
	lines.incoming.emit({"kind_id": "comm.tell", "cleaned": "Balin tells you 'come here'", "level": 7})
	check_eq(notes, ["Balin/come here/7"], "a kind of line carries who said what")
	heard.clear()
	link.close()
	check_eq(heard, ["disconnected"], "the link down is an event")
	in_play = false
	link.attached = true
	link.set_state("connected")
	in_play = true
	heard.clear()
	link.feed([["Char.Vitals", {"hp": 5}], ["MMapper.Map.Position", {"serverId": 9, "name": "Archet"}]])
	check(heard.count("playing") == 1 and not heard.has("room"), "a new session starts afresh: %s" % [heard])
	made.handlers.clear()
	events = null
	link.feed([["Char.Vitals", {"hp": 4}]])
	lines.free()
	chars.free()
	vitals.free()
	link.free()

func target_words() -> void:
	var made: CommandEngine = engine()
	var link: OfflineLink = detached_link()
	var lifecycle := SessionLifecycle.new()
	lifecycle.link = link
	var lines := ImportantLog.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var vitals := CharVitals.new()
	vitals.listen(link)
	var targets := TargetState.new()
	targets.chars = chars
	targets.vitals = vitals
	chars.occupant_removed.connect(func(id: int, _mob: Dictionary) -> void:
		if id == targets.selected:
			targets.drop_pick())
	vitals.vitals_changed.connect(func() -> void:
		if targets.selected < 0 and not targets.lost and targets.opponent_id() >= 0:
			targets.select(targets.opponent_id(), false))
	var events := ClientEvents.new()
	events.engine = made
	events.playing = func() -> bool: return in_play
	events.targets = targets
	var heard: Array[String] = []
	events.raised.connect(func(name: String, payload: Variant) -> void:
		if name == "target":
			heard.append(str((payload as Dictionary)["word"]))
		made.hear_event(name, payload))
	events.listen(PackageRouter.of(link), lifecycle, lines)
	var warg: Dictionary = {"id": 16, "name": "a warg", "type": "npc"}
	link.feed([["Room.Chars.Set", [{"id": 3, "name": "an orc", "type": "npc"}, {"id": 4, "name": "an orc", "type": "npc"}, warg]]])
	targets.select(4)
	check(heard.is_empty(), "with no rule for it nothing is raised: %s" % [heard])
	typed(made, "#event target={#print now $event.word}")
	link.feed([["Char.Vitals", {"hp": 5}]])
	check(heard.is_empty(), "a new rule does not hear the target already there: %s" % [heard])

	var before: String = targets.target_word()
	link.feed([["Room.Chars.Remove", 3]])
	check(targets.selected == 4 and targets.target_word() != before, "the orc picked is counted anew: %s, was %s" % [targets.target_word(), before])
	check_eq(heard, [targets.target_word()], "another number is one event")
	heard.clear()
	link.feed([["Room.Chars.Update", {"id": 4, "labels": "b"}], ["Char.Vitals", {"hp": 6}]])
	check_eq(heard, ["b"], "a label is one event")
	heard.clear()
	link.feed([["Room.Chars.Update", {"id": 4, "labels": "c"}], ["Room.Chars.Update", {"id": 16, "fighting": "Kili"}]])
	check_eq(heard, ["c"], "and so is another label")

	heard.clear()
	targets.select(16)
	link.feed([["Char.Vitals", {"hp": 7}]])
	check_eq(heard, [chars.exact_for(16)], "one pick is one event")
	heard.clear()
	targets.select(-1)
	check_eq(heard, [""], "and so is clearing it")
	heard.clear()
	link.feed([["Char.Vitals", {"opponent": "a warg"}]])
	check(heard.is_empty() and targets.selected == -1, "an opponent not yet seen fighting is no target: %s" % [heard])
	link.feed([["Room.Chars.Update", {"id": 16, "fighting": "you"}]])
	check(targets.selected == -1 and heard == [chars.exact_for(16)], "a new opponent with nothing picked is one event: %s" % [heard])
	link.feed([["Char.Vitals", {"hp": 8}]])
	check(targets.selected == 16 and heard.size() == 1, "taking it as the pick is no second one: %s" % [heard])

	link.feed([["Room.Chars.Update", {"id": 4, "fighting": "you"}]])
	heard.clear()
	link.feed([["Room.Chars.Remove", 16], ["Char.Vitals", {"opponent": "an orc"}]])
	check(targets.selected == 4 and heard == ["", "c"], "it dies, the next one fights: one event each: %s" % [heard])

	made.handlers["target"] = func(args: String, _context: Dictionary) -> void:
		targeted.append(args)
		targets.select(args.to_int())
	link.feed([["Room.Chars.Add", warg]])
	typed(made, "#event target=#target 4")
	clear()
	targets.select(16)
	for hp: int in range(9, 12):
		link.feed([["Char.Vitals", {"hp": hp}]])
	check(targets.selected == 4 and targeted == ["4"], "a rule that targets is not raised by its own pick, nor by the packages after it: %s" % [targeted])
	made.handlers.clear()
	events = null
	lines.free()
	chars.free()
	vitals.free()
	link.free()

func the_session() -> void:
	var app_root: String = ROOT.path_join("app")
	var folder: String = ConfigTree.folder(app_root).path_join(ClientScripts.FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("waits.gd"), FileAccess.WRITE)
	file.store_string("func run():\n\tshow(\"started\")\n\tawait wait(5.0)\n\tshow(\"never\")\n")
	file.close()
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = app_root
	root.add_child(app)
	await settle(4)
	var made: CommandEngine = app.commands.engine
	made.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	var scripts: ClientScripts = app.commands.scripts
	scripts.allowed = true
	for line: String in ["#event connected={#print is up;say up}", "#event playing={#print is in;say here}",
			"#event left={#print is out;say gone}", "#event disconnected=#script waits"]:
		made.run_typed(line)
	clear()
	link.sent.clear()
	link.set_state("connected")
	check(printed(app, "is up") == 1 and not link.sent.has("say up"), "the link up runs its rule, with nothing sent: %s %s" % [notes, link.sent])
	var session: Dictionary = {"role": "driving", "upstream": "connected", "echo": true, "log": 1, "game": "playing"}
	link.feed([["MMapper.Session.State", session], ["Char.Vitals", {"hp": 50, "maxhp": 60}], ["Char.Vitals", {"hp": 51}]])
	check(printed(app, "is in") == 1 and link.sent.count("say here") == 1, "in the game its rule runs once and sends: %s %s" % [notes, link.sent])
	lost_in_a_fight(app, link)
	clear()
	session["game"] = "rented"
	link.feed([["MMapper.Session.State", session]])
	check(printed(app, "is out") == 1 and not link.sent.has("say gone"), "the rent runs its rule, with nothing sent: %s %s" % [notes, link.sent])
	clear()
	link.close()
	var at: int = notes.find("started")
	check(at >= 0 and scripts.runs.is_empty(), "the link down starts the script, and stops it as it waits: %s" % [notes])
	check(notes.slice(at + 1).any(func(said: String) -> bool: return said.contains("waits") and said.contains("the link dropped")), "and says so: %s" % [notes])
	scripts.tick(10.0)
	check("never" not in notes, "nothing of it runs later")
	app.queue_free()
	await settle(2)

func printed(app: Node3D, text: String) -> int:
	var found: int = 0
	for line: String in app.console.lines_of("log"):
		if app.console.strip_bbcode(line).strip_edges().ends_with(text):
			found += 1
	if found != 1:
		print("%s: %d in the Log: %s" % [text, found, app.console.lines_of("log")])
	return found

func kills(link: OfflineLink) -> Array[String]:
	var found: Array[String] = []
	for line: String in link.sent:
		if line.begins_with("kill"):
			found.append(line)
	return found

func lost_in_a_fight(app: Node3D, link: OfflineLink) -> void:
	var made: CommandEngine = app.commands.engine
	var targets: TargetState = app.combat.targets
	targets.occupants = null
	link.feed([["Room.Chars.Set", [{"id": 2, "name": "an orc", "type": "npc"}, {"id": 16, "name": "a warg", "type": "npc", "fighting": "you"}]]])
	targets.select(2)
	link.feed([["Char.Vitals", {"opponent": "a warg"}]])
	check(targets.selected == 2 and targets.opponent_id() == 16, "the orc is picked, the warg fights: %d %d" % [targets.selected, targets.opponent_id()])
	made.run_typed("#event target=kill $target")
	link.sent.clear()
	link.feed([["Room.Chars.Remove", 2]])
	check(targets.lost and kills(link).is_empty(), "the player's own pick gone, the rule attacks nobody: %s" % [link.sent])
	made.run_typed("#unevent target")
	targets.select(-1)
	link.feed([["Room.Chars.Add", {"id": 2, "name": "an orc", "type": "npc"}]])
	targets.select(2, false)
	made.run_typed("#event target=kill $target")
	link.sent.clear()
	link.feed([["Room.Chars.Remove", 2]])
	link.feed([["Char.Vitals", {"opponent": "a warg"}]])
	check_eq(kills(link), ["kill " + targets.target_word()], "a pick that was not the player's own gives way to the opponent")
	check(not targets.target_word().is_empty(), "who has a word")
	link.feed([["Room.Chars.Update", {"id": 16, "fighting": "Kili"}]])
	targets.select(-1)
	made.run_typed("#print x")
	link.sent.clear()
	link.feed([["Room.Chars.Update", {"id": 16, "fighting": "you"}]])
	check(targets.selected == -1, "nothing is picked: %d" % targets.selected)
	check_eq(kills(link), ["kill " + targets.target_word()], "a new opponent raises the event, and $target names it")
	made.run_typed("#unevent target")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	fields()
	hostile_values()
	missing_fields()
	switched_off_meanwhile()
	names()
	labels()
	layers()
	loops()
	outside_play()
	other_peoples_files()
	written_and_read()
	nothing_shipped()
	from_the_link()
	target_words()
	await the_session()
	if not failed:
		print("PASS: event rules")
	end_test(1 if failed else 0)
