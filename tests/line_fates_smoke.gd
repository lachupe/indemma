# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var sent: Array[String] = []
var notes: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	return made

func typed(made: CommandEngine, line: String) -> void:
	notes.clear()
	made.run_typed(line)

func entry(plain: String, priority: int = 2, rule: String = "", text: String = "") -> Dictionary:
	return {"seq": 1, "plain": plain, "text": text if not text.is_empty() else plain, "priority": priority, "route": "log",
		"tags": [], "rule": rule}

func level_of(made: CommandEngine, line: Dictionary) -> int:
	return int(made.fate_of_entry(line).get("level", -1))

func run() -> void:
	var probe := LineFates.new()
	check(probe.available(), "the line engine is built (tools/build_native.sh --only=mumecore_godot): %s" % probe.missing)
	if not probe.available():
		end_test(1)
		return
	levels_and_reactions()
	gags()
	marks()
	own_lines()
	actions_fan_out()
	explain()
	await log_feed()
	table_and_dialog()
	migration()
	log_rules_migration()
	if not failed:
		print("PASS: the line engine in the client")
	end_test(1 if failed else 0)

func levels_and_reactions() -> void:
	var made: CommandEngine = engine()
	var tell: Dictionary = entry("Kili tells you 'hi'", 10, "d.tag.comm.tell")
	check(level_of(made, tell) == 10, "no rule: MMapper's ranking stands")
	typed(made, "#level comm.tell=4")
	check(level_of(made, tell) == 4, "#level KIND=N sets the level of a kind of line: %s" % [notes])
	check(level_of(made, entry("You feel hungry.", 7, "d.t.g2")) == 7, "and only of that kind")
	typed(made, "#level ^Kili tells=6")
	check(level_of(made, tell) == 6, "#level PATTERN=N, later in the file, wins")
	typed(made, "#reaction comm.tell level=2 zone=toast sound=chime")
	var fate: Dictionary = made.fate_of_entry(tell)
	check(int(fate["level"]) == 2 and fate["zone"] == "toast" and fate["sound"] == "chime", "a later reaction row sets level, zone and sound: %s" % [fate])
	check(LineFates.sound_of(fate, "default") == "chime", "the native winner supplies a replacement")
	typed(made, "#reaction comm.tell sound=off")
	check(LineFates.sound_of(made.fate_of_entry(tell), "default").is_empty(), "an explicit silent winner suppresses the default")
	typed(made, "#reaction comm.tell off")
	fate = made.fate_of_entry(tell)
	check(int(fate["level"]) == 0 and fate["zone"] == "none" and LineFates.sound_of(fate, "default").is_empty(), "#reaction KIND off shows and sounds nowhere: %s" % [fate])
	typed(made, "#unreaction comm.tell")
	fate = made.fate_of_entry(tell)
	check(int(fate["level"]) == 6 and fate["zone"] == "comms" and fate["sound"] == "note.tell", "#unreaction KIND brings the shipped reaction back: %s" % [fate])
	typed(made, "#level 11")
	check(not notes.is_empty() and notes[0].contains("#level"), "a level out of 0..10 is refused: %s" % [notes])
	typed(made, "#level hungry=12")
	check(notes[0].contains("0 to 10"), "a level above 10 is refused: %s" % [notes])

func gags() -> void:
	var made: CommandEngine = engine()
	var line: Dictionary = entry("Ragface tells you 'i rent'")
	typed(made, "#gag ^$1 tells you &2")
	check(level_of(made, line) == 0, "#gag keeps a line out of the Log (level 0)")
	check(level_of(made, entry("![ CW HP:Hurt Mana:Warm *X*:Fine>Ragface tells you 'x'")) == 0, "a glued prompt is taken off before the pattern reads")
	check(level_of(made, entry("Cthar closes the gate.")) == 2, "another line is as ranked")
	typed(made, "#gag")
	check(notes[0].contains("Gags:") and notes[0].contains("2 hits") and notes[0].contains("core"), "#gag lists the Gags with their hits: %s" % [notes])
	made.character = InputProfile.new("Bn")
	var off: Dictionary = InputProfile.parse_gag(">-g1 ^$1 tells you &2")
	made.character.actions[InputProfile.action_key(off)] = off
	made.rules_edited()
	check(level_of(made, line) == 0, "a Character layer keeps the Core's Gag (another key)")
	typed(made, "#level >lv ^Ragface=5")
	check(level_of(made, line) == 5, "a later level rule overrides a gag: the later row wins")
	typed(made, "#level -lv")
	check(level_of(made, line) == 0, "switched off, the earlier gag stands again: %s" % [notes])
	typed(made, "#ungag ^$1 tells you &2")
	check(level_of(made, line) == 2, "removed, the line is as ranked")

func marks() -> void:
	var made: CommandEngine = engine()
	typed(made, "#mark ^$1 tells you &2=green bold notice {$1}")
	check(made.core.actions.has("mark ^$1 tells you &2"), "a mark is kept in the file: %s" % [notes])
	check(InputProfile.action_line(made.core.actions["mark ^$1 tells you &2"]) == "#mark ^$1 tells you &2=green bold notice {$1}",
		"and written as it was typed")
	var tell: Dictionary = made.fate_of_entry(entry("Gandalf tells you 'hi'"))
	var style: Dictionary = tell["style"]
	check(style.get("colour") == LineFates.PALETTE["green"] and bool(style["bold"]) and int(style["level"]) == 3
		and int(style["start"]) == 0 and int(style["end"]) == 7, "colour from the palette, bold, notice (3), the part $1: %s" % [style])
	typed(made, "#mark You are hungry.=yellow")
	style = made.fate_of_entry(entry("You are hungry."))["style"]
	check(style["level"] == 1 and style["start"] == -1 and style["colour"] == LineFates.PALETTE["yellow"], "a whole line in a colour is level 1: %s" % [style])
	typed(made, "#mark * is in awful condition.=yellow bold {awful}")
	typed(made, "#mark is in awful condition.=red {awful}")
	style = made.fate_of_entry(entry("Orc is in awful condition."))["style"]
	check(style["colour"] == LineFates.PALETTE["red"] and style["start"] == 10 and style["end"] == 15, "the last mark wins, a word of the line is the part: %s" % [style])
	typed(made, "#mark >m1 loud=white")
	typed(made, "#mark >m2 loud=red pulse")
	check(made.fate_of_entry(entry("a loud noise"))["style"]["level"] == 2, "pulse is level 2")
	typed(made, "#mark -m2")
	check(made.fate_of_entry(entry("a loud noise"))["style"]["colour"] == LineFates.PALETTE["white"], "a mark switched off lets the earlier one show")
	typed(made, "#mark zzz=purple")
	check(notes[0].contains("not a style"), "an unknown colour is refused: %s" % [notes])
	typed(made, "#mark zzz=")
	check(notes[0].contains("no colour"), "no colour and not bold is refused: %s" % [notes])
	typed(made, "#mark ^$1 x=red {$2}")
	check(notes[0].contains("no $2"), "a part the pattern has not is refused: %s" % [notes])
	var shown: String = HighlightStyle.bbcode("Gandalf tells you 'hi'", made.fate_of_entry(entry("Gandalf tells you 'hi'"))["style"], 0)
	check(shown.begins_with("[hlpulse at=") and shown.contains("[b]Gandalf[/b]"), "the console draws it: %s" % shown)
	typed(made, "#gag secret")
	var hidden: Dictionary = made.fate_of_entry(entry("a secret"))
	check(int(hidden["level"]) == 0, "a gagged line is level 0, which the Log does not keep")

func own_lines() -> void:
	var made: CommandEngine = engine()
	typed(made, "#gag tells you")
	var echo: Dictionary = entry("Ragface tells you 'echo'")
	echo["tags"] = ["echo"]
	check(level_of(made, echo) != 0, "the player's own command in the Log is never gagged")
	var local: Dictionary = entry("Ragface tells you 'local'")
	local["local"] = true
	check(level_of(made, local) != 0, "nor the client's own line")

func actions_fan_out() -> void:
	var made: CommandEngine = engine()
	typed(made, "#action >a1 ^$1 tells you=first $1")
	typed(made, "#action >a2 tells you &1=second")
	typed(made, "#gag tells you")
	sent.clear()
	var fired: int = made.hear("Kili tells you 'hi'")
	check(fired == 2 and sent == ["first Kili", "second"], "every matching action fires in file order, a gag too: %s" % [sent])
	sent.clear()
	made.hear_output("Kili tells you 'hi'\n", true)
	check(sent.size() == 2, "a whole line of MUME's output is heard")
	sent.clear()
	made.hear_output("HP:Fine> Kili tells you 'x'", true)
	check(sent.is_empty(), "the prompt is not heard: %s" % [sent])
	var echoed := engine()
	typed(echoed, "#action >e tells you=boom")
	echoed.run_typed("tell kili hi")
	sent.clear()
	echoed.hear("tell kili hi")
	check(sent.is_empty(), "the echo of the player's own command is not heard")

func explain() -> void:
	var made: CommandEngine = engine()
	typed(made, "#level >quiet ^Kili=1")
	typed(made, "#mark >loud ^Kili=red")
	var shown: Dictionary = made.rule_fates().explain_line("Kili tells you 'hi'", "", false, {"level": 10, "route": "log", "rule": "d.tag.comm.tell"})
	var by: Dictionary = {}
	for decision: Dictionary in shown["decisions"]:
		by[decision["field"]] = decision
	check(str(by["level"]["rule_id"]) == ">quiet" and str(by["mark"]["rule_id"]) == ">loud", "explain names the rule that won each field: %s" % [by])
	check(made.rule_fates().hits(">quiet") == 0, "and counts no hit")

func log_feed() -> void:
	var made: CommandEngine = engine()
	var feed := ImportantLog.new()
	root.add_child(feed)
	feed.fate = made.fate_of_entry
	var said: Array[Dictionary] = []
	feed.noticed = func(line: String, style: Dictionary) -> void: said.append({"line": line, "level": style["level"]})
	typed(made, "#gag ^Quux")
	typed(made, "#mark ^$1 tells you=green bold notice {$1}")
	typed(made, "#level ^A rat=7")
	feed.add_line(entry("Quux barks."))
	feed.add_line(entry("Gandalf tells you 'hi'", 10, "d.tag.comm.tell"))
	feed.add_line(entry("A rat scurries in.", 2))
	var kept: Array[Dictionary] = feed.entries()
	check(feed.gagged == 1 and kept.size() == 2, "a gagged line is not kept: %d kept, %d gagged" % [kept.size(), feed.gagged])
	check(kept[0].has("highlight") and not kept[1].has("highlight"), "a marked line has its style, another not")
	check(int(kept[1]["priority"]) == 7 and int(kept[1]["ranked"]) == 2, "a #level rule re-ranks the entry, MMapper's number kept as ranked")
	check(said.size() == 1 and said[0]["level"] == 3 and said[0]["line"] == "Gandalf tells you 'hi'", "a notice mark says the line beside the frame: %s" % [said])
	feed.free()

func table_and_dialog() -> void:
	var made: CommandEngine = engine()
	typed(made, "#gag ^Quux")
	typed(made, "#level >lv ^A rat=7")
	typed(made, "#mark ^$1 tells you=green bold notice {$1}")
	typed(made, "#reaction comm.tell level=3 zone=toast sound=chime")
	typed(made, "#action >a1 hello=wave")
	var table := LogRulesTable.new()
	table.engine = made
	root.add_child(table)
	table.refresh()
	check(table.rows().size() == 4, "the table lists gags, levels, marks and reactions, no action: %d" % table.rows().size())
	table.show_filter("gag")
	check(table.rows().size() == 1 and LogRulesTable.level_words(table.rows()[0]) == "0 · Gagged", "the Gags filter shows level 0")
	table.show_filter("mark")
	var mark_row: Dictionary = table.rows()[0]
	check(LogRulesTable.style_words(mark_row) == "green bold notice {$1}" and LogRulesTable.zone_words(mark_row) == "notice", "a mark row shows its style and the notice zone")
	table.show_filter("reaction")
	var reaction_row: Dictionary = table.rows()[0]
	check(LogRulesTable.zone_words(reaction_row) == "toast" and LogRulesTable.sound_words(reaction_row) == "chime" and LogRulesTable.level_words(reaction_row) == "3",
		"a reaction row shows level, zone and sound")
	table.show_filter("all")
	check(made.set_key_on(">lv", false) and level_of(made, entry("A rat scurries in.", 2)) == 2, "the On switch turns a rule off by its key")
	check(made.set_key_on(">lv", true) and level_of(made, entry("A rat scurries in.", 2)) == 7, "and on")
	made.remove_rule_of(made.core.actions[">lv"])
	check(not made.core.actions.has(">lv") and level_of(made, entry("A rat scurries in.", 2)) == 2, "Remove takes the rule out of the file's layer")
	var dialog := LineFateDialog.new()
	root.add_child(dialog)
	dialog.fates_source = func() -> LineFates: return made.rule_fates()
	dialog.save_rule = func(verb: String, args: String) -> String:
		made.run_client(verb, args)
		return "it is not a rule" if made.stopped() else ""
	dialog.drop_rule = func(action: Dictionary) -> void: made.remove_rule_of(action)
	dialog.open_for(entry("Quux barks."), true)
	check(dialog.pattern_field.text == "^Quux barks." and dialog.winner_label.text == "Now: level 0 by #gag ^Quux",
		"Edit Line Fate opens on a line with its pattern and what rules it now: %s" % dialog.winner_label.text)
	dialog.open_rule(made.core.actions["gag ^Quux"])
	check(dialog.level_choice() == 0 and dialog.pattern_field.text == "^Quux", "Edit opens an existing gag as it stands")
	dialog.level_button.select(4)
	dialog.save()
	check(not made.core.actions.has("gag ^Quux") and made.core.actions.has("level ^Quux") and int(made.core.actions["level ^Quux"]["level"]) == 3,
		"saving an edit replaces the rule: %s" % [made.core.actions.keys()])
	made.run_client("mark", "^Hex=#ff8800 bold")
	dialog.open_rule(made.core.actions["mark ^Hex"])
	check(dialog.colour_choice() == "#ff8800" and dialog.match_label.text == "Pattern valid", "an edited mark keeps a custom colour, and no line is not a mismatch")
	dialog.pattern_field.text = "$1 and $1"
	dialog.save()
	check(made.core.actions.has("mark ^Hex") and dialog.error_label.visible, "a save that cannot be parsed leaves the rule as it was")
	dialog.open_for("")
	check(dialog.pattern_field.text.is_empty() and dialog.save_button.disabled, "+ New opens empty and cannot be saved yet")
	dialog.pattern_field.text = "^Hello"
	dialog.refresh()
	dialog.colour_button.select(2)
	dialog.save()
	check(made.core.actions.has("mark ^Hello"), "a new mark is written from the dialog: %s" % [made.core.actions.keys()])
	table.free()
	dialog.free()

func migration() -> void:
	var text: String = "# a comment\n[tells]\n* tells you * => green bold pulse\n[doors]\nThe %w seems to be closed* => $1: cyan bold\n* sends * sprawling. => $2: yellow\n" \
		+ "[special]\n%w tells you * @ $1=bold => $1: green\nre:^Foo (?<w>\\w+) => red\nYou are {hungry|thirsty}. => {x}\n[quiet]\nYou smell blood. => yellow\n"
	var made: Dictionary = RulesMigration.mark_lines_of(text, ["quiet"])
	var lines: PackedStringArray = made["lines"]
	check(lines == PackedStringArray([
		"#mark >-quiet ^You smell blood.=yellow",
		"#mark ^&1 sends &2 sprawling.=yellow {$2}",
		"#mark ^The $1 seems to be closed&2=cyan bold {$1}",
		"#mark ^&1 tells you &2=green bold pulse",
	]), "the Highlights became #mark lines, last first so the first still wins: %s" % [lines])
	var report: PackedStringArray = made["report"]
	check(report.size() == 3 and "colour condition" in report[0] and "regular expression" in report[1] and "not a style" in report[2] or "style is not one" in report[2],
		"a colour condition, a regular expression and a bad style are listed, never dropped: %s" % [report])
	var root_path: String = test_path("marks-migration")
	DirAccess.make_dir_recursive_absolute(root_path)
	AtomicFile.write_text(root_path.path_join("highlights.txt"), text)
	AtomicFile.write_text(root_path.path_join("highlights-state.json"), JSON.stringify({"off": ["quiet"]}))
	DirAccess.make_dir_recursive_absolute(ConfigTree.core_path(root_path).get_base_dir())
	AtomicFile.write_text(ConfigTree.core_path(root_path), "#alias kk=kill $1\n")
	var said: PackedStringArray = RulesMigration.migrate_highlights(root_path)
	var written: String = FileAccess.get_file_as_string(ConfigTree.core_path(root_path))
	check(written.begins_with("#alias kk=kill $1\n") and written.contains("#mark >-quiet ^You smell blood.=yellow"), "the marks are appended to core.txt: %s" % written)
	check(FileAccess.file_exists(ConfigTree.core_path(root_path) + ".bak") and FileAccess.file_exists(root_path.path_join("highlights.txt.bak"))
		and not FileAccess.file_exists(root_path.path_join("highlights.txt")), "the files before are kept as .bak")
	var report_text: String = FileAccess.get_file_as_string(root_path.path_join(RulesMigration.MARKS_REPORT))
	check(report_text.contains("colour condition") and report_text.contains("regular expression"), "the report beside the .bak lists what was not migrated: %s" % report_text)
	check(said.size() == 2, "and the player is told: %s" % [said])
	check(RulesMigration.migrate_highlights(root_path).is_empty(), "once")
	var profile := InputProfile.new()
	var errors: PackedStringArray = profile.read_text(written)
	check(errors.is_empty() and profile.actions.size() == 4, "the written lines read back: %s" % [errors])

func log_rules_migration() -> void:
	var kept: Dictionary = {"user": [
		{"text": "<N> pats you on the head.", "priority": 1},
		{"text": "The sun slowly disappears in the west.", "priority": 0},
		{"tags": ["comm.say"], "priority": 6},
		{"text": "<N> hits you", "priority": 9, "when": {"inFight": true}},
		{"text": "<N> yells *", "priority": 8, "route": "screen"},
		{"regex": "^x", "priority": 3},
		{"tags": ["combat"], "priority": 4},
		{"text": "<#> gold coins for <Q>", "priority": 5},
	], "disabled": ["d.t.g12"]}
	var made: Dictionary = RulesMigration.level_lines_of(kept)
	check(made["lines"] == PackedStringArray([
		"#level ^&1 pats you on the head.=1",
		"#gag ^The sun slowly disappears in the west.",
		"#level comm.say=6",
		"#level ^$1 gold coins for &2=5",
	]), "Log rules a level can say became #level lines, a priority 0 a #gag: %s" % [made["lines"]])
	var report: PackedStringArray = made["report"]
	check(report.size() == 5 and "condition" in report[0] and "screen" in report[1] and "regular" in report[2] and "kind of line" in report[3] and "switched off" in report[4],
		"a condition, the screen route, a regex, an unknown tag and a switched off default are listed: %s" % [report])
	var root_path: String = test_path("levels-migration")
	DirAccess.make_dir_recursive_absolute(root_path)
	AtomicFile.write_text(root_path.path_join("log-rules.json"), JSON.stringify(kept))
	var said: PackedStringArray = RulesMigration.migrate_log_rules(root_path)
	var written: String = FileAccess.get_file_as_string(ConfigTree.core_path(root_path))
	check(written.contains("#level comm.say=6") and FileAccess.file_exists(root_path.path_join("log-rules.json.bak"))
		and not FileAccess.file_exists(root_path.path_join("log-rules.json")) and FileAccess.file_exists(root_path.path_join(RulesMigration.LEVELS_REPORT)),
		"the levels are in core.txt, the file is .bak, the report beside it: %s" % [said])
	var model := engine()
	model.core.read_text(written)
	check(level_of(model, entry("Kili pats you on the head.", 5)) == 1 and level_of(model, entry("The sun slowly disappears in the west.", 5)) == 0
		and level_of(model, entry("Kili says 'hi'", 2, "d.tag.comm.say")) == 6, "and they rank lines as the rules did")
	check(RulesMigration.migrate_log_rules(root_path).is_empty(), "once")
