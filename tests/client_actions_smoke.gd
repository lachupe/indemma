# tier: fast
extends "res://tests/test_support.gd"

# Actions, Gags and output zones (FEAT.368; docs/tasks/client-language/spec.md, "Actions, gags and output zones"),
# pure: a CommandEngine fed MUME's lines as a session recorded them (tests/fixtures/gags/session_lines.txt), an
# ImportantLog handed MMapper.Log.Line by hand, a ConsolePanel. No map, no MUME, no MMapper.
#   - the ticket's acceptance: `#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1` sets the variable from the line;
#     a gagged line is gone from the Log and present in the Transcript; a routed line appears in its zone; an action
#     cannot fire on text its own command produced (the loop bound);
#   - powwow's pattern: $n one word, &n the shortest text (the rest at the end), ^ the line's start, else anywhere;
#   - +label / -label, #unaction, #gag / #ungag, the Character layer winning, the files written and read back;
#   - an action may send to MUME (ADR 0156), and is bounded like an Alias;
#   - the old gags.txt migrated once into #gag lines.
#
#   ./run.sh --headless --script tests/client_actions_smoke.gd        (no map)

const SESSION: String = "res://tests/fixtures/gags/session_lines.txt"
var ROOT: String = "user://client_actions_smoke-%d" % OS.get_process_id()
var failed: bool = false
var sent: Array[String] = []
var notes: Array[String] = []
var now: float = 100.0

func _initialize() -> void:
	call_deferred("run")

func said_by(tree: ConfigTree, layer: InputProfile) -> PackedStringArray:
	var said: Array[String] = []
	var hear: Callable = func(answer: RuleSave.Answer) -> void:
		for line: String in answer.said:
			said.append(line)
	tree.saved.connect(hear)
	tree.save(layer)
	tree.saved.disconnect(hear)
	return PackedStringArray(said)

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	made.clock = func() -> float: return now
	return made

func typed(made: CommandEngine, line: String) -> void:
	notes.clear()
	made.run_typed(line)

func recorded() -> PackedStringArray:
	return FileAccess.get_file_as_string(SESSION).split("\n", false)

func log_line(plain: String) -> Dictionary:
	return {"seq": 1, "plain": plain, "text": plain, "priority": 2, "route": "log", "tags": []}

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	patterns()
	acceptance_variable()
	acceptance_speech()
	await acceptance_gag_and_zone()
	acceptance_loop_bound()
	rules()
	built_once()
	migration()
	if not failed:
		print("PASS: actions, gags and output zones")
	end_test(1 if failed else 0)

func captured(pattern: String, line: String) -> Dictionary:
	var fates := LineFates.new()
	fates.engine.call(&"set_rules", [{"kind": "action", "id": "p", "pattern": pattern}])
	var fate: Dictionary = fates.evaluate_line(line, "", false, {}, PackedStringArray(), false, true)
	var fired: Array = fate.get("actions", [])
	return fired[0]["captures"] if not fired.is_empty() else {}

func gagged(made: CommandEngine, entry: Dictionary) -> bool:
	return int(made.fate_of_entry(entry).get("level", 2)) == 0

func patterns() -> void:
	var opened: String = "^&1 opens the $2."
	var found: Dictionary = captured(opened, "*Dagobert the Stoor Hobbit* opens the door.")
	check(found.get("1") == "*Dagobert the Stoor Hobbit*" and found.get("2") == "door" and found.get("0") == "*Dagobert the Stoor Hobbit* opens the door.",
		"&1 takes several words, $2 one, $0 the line: %s" % [found])
	var one: String = "^$1 opens the $2."
	check(captured(one, "Ragface tells you 'Cthar opens the door.'").is_empty() and not captured(one, "Cthar opens the gate.").is_empty(),
		"^ holds the pattern to the line's start")
	check(not captured("opens the $1.", "Ragface tells you 'Cthar opens the door.'").is_empty(), "without ^ a pattern may stand anywhere")
	check(captured("^$1 tells you &2", "Ragface tells you 'i rent'").get("2") == "'i rent'", "&n at the end is the rest of the line")
	check(captured("^$1 opens the", "Two words opens the door.").is_empty(), "$n is one word")
	check(not LineFates.pattern_error("^").is_empty() and not LineFates.pattern_error("$1 and $1").is_empty(),
		"an empty pattern and a slot twice are refused")
	check(not captured("^Price \\$1 (gold)", "Price $1 (gold) each").is_empty(), "\\$ is a dollar, and regex marks are text")
	var hits: int = 0
	var expected: int = 0
	for line: String in recorded():
		var at: int = line.find(" opens the ")
		var word: String = line.substr(at + 11).get_slice(" ", 0) if at >= 0 else ""
		if word.find(".", 1) >= 0:
			expected += 1
		if not captured(opened, line).is_empty():
			hits += 1
	check(expected > 0 and hits == expected, "on %d recorded lines the pattern finds every door opened, and nothing else: %d of %d" % [recorded().size(), hits, expected])

func place(tag: String, start: int, end: int) -> Dictionary:
	return {"tag": tag, "id": 1, "start": start, "end": end}

func acceptance_speech() -> void:
	var made: CommandEngine = engine()
	typed(made, "#action >unlocks ^&3 unlocks the $1.=open $1")
	typed(made, "#action >asked ^$1 tells you '&2'=tell $1 yes")
	sent.clear()
	var said: String = "Bob tells you 'Orc unlocks the gate.'"
	var whole: Array = [place("tell", 0, said.length())]
	made.hear_output(said + "\r\n", false, whole)
	check(sent == ["tell Bob yes"], "ACCEPTANCE: a tell fires the rule written for it and no other: %s" % [sent])
	sent.clear()
	made.hear_output("An Orc unlocks the gate.\r\n")
	check(sent == ["open gate"], "ACCEPTANCE: the game's own line still fires: %s" % [sent])
	sent.clear()
	made.hear_output("\u001b[32m" + said + "\u001b[0m\r\nAn Orc unlocks the hatch.\r\n", false, whole)
	check(sent == ["tell Bob yes", "open hatch"], "in one chunk each line has its own speech: %s" % [sent])
	sent.clear()
	made.hear_output(said.left(20), false, [place("tell", 0, 20)])
	var rest: Dictionary = place("tell", 0, said.length() - 20)
	rest["continued"] = true
	made.hear_output(said.substr(20) + "\r\n", false, [rest])
	check(sent == ["tell Bob yes"], "a tell split between two chunks is still speech: %s" % [sent])
	sent.clear()
	var astral: String = "\U01F600 waves.\r\n"
	made.hear_output(astral + said + "\r\n", false, [place("tell", astral.length() + 1, astral.length() + 1 + said.length())])
	check(sent == ["tell Bob yes"], "a character outside the basic plane moves no range: %s" % [sent])
	sent.clear()
	made.hear_output("Bob tells you 'one\r\nOrc unlocks the gate.'\r\n", false, [place("tell", 0, 43)])
	check(sent.is_empty(), "the second line of a tell is speech: %s" % [sent])
	made.hear_output(said + "\r\n")
	check(sent.has("open gate"), "without ranges an older mapper's line fires as before: %s" % [sent])
	var link := MumeLink.new()
	var got: Array = []
	link.terminal_output.connect(func(_text: String, _source: String, _go_ahead: bool) -> void: got.append_array(link.terminal_places))
	var sent_frame: Array = ProtocolFrames.terminal_output(said + "\r\n", "mud", false, whole)
	link.receive_package(str(sent_frame[0]), JSON.stringify(sent_frame[1]))
	check(got.size() == 1 and link.terminal_places.is_empty(), "the link hands on a chunk's ranges with that chunk: %s" % [got])
	link.free()

func acceptance_variable() -> void:
	var made: CommandEngine = engine()
	typed(made, "#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1")
	check(made.core.actions.has(">unlocks"), "the action is defined: %s" % [notes])
	sent.clear()
	made.hear_output("*Dagobert the Stoor Hobbit* unlocks the irondoor.\r\n")
	check(made.vars.get("tmpdoor") == "irondoor" and sent.is_empty(), "ACCEPTANCE: the action sets $tmpdoor from the line: %s" % [made.vars])
	# Lines arrive in chunks: a line is heard when it is whole; a prompt (go-ahead) is no line.
	made.hear_output("*Cthar* unlocks the ")
	check(made.vars["tmpdoor"] == "irondoor", "half a line is not heard yet")
	made.hear_output("gate.\r\n")
	check(made.vars["tmpdoor"] == "gate", "the rest of it completes the line")
	made.hear_output("*Cthar* unlocks the hatch.", true)
	check(made.vars["tmpdoor"] == "gate", "a go-ahead chunk (a prompt) is heard by no action")
	made.hear_output("o+ CW>*Cthar* unlocks the grate.\n")
	check(made.vars["tmpdoor"] == "grate", "a prompt glued to the front of a line does not hide it")
	made.hear_output("\u001b[3")
	made.hear_output("2m*Cthar* unlocks the cellar.\u001b[0m\r\n")
	check(made.vars["tmpdoor"] == "cellar", "a colour code split between two chunks does not hide the line")
	made.listening = func() -> bool: return false
	made.hear_output("*Cthar* unlocks the vault.\n")
	check(made.vars["tmpdoor"] == "cellar", "out of the game no action hears a line")
	made.listening = func() -> bool: return true
	# An action may send to MUME (ADR 0156).
	typed(made, "#action >opened ^The $1 is closed.=open $1")
	sent.clear()
	made.hear("The door is closed.")
	check(sent == ["open door"], "an action sends to MUME: %s" % [sent])
	sent.clear()
	# Bounded as an Alias is.
	typed(made, "#alias spin=spin")
	typed(made, "#action >spinner ^A wheel turns.=spin")
	notes.clear()
	made.hear("A wheel turns.")
	check(notes.size() == 1 and notes[0].contains("deep"), "an action's run is bounded like an Alias's: %s" % [notes])

func acceptance_gag_and_zone() -> void:
	var made: CommandEngine = engine()
	var feed := ImportantLog.new()
	root.add_child(feed)
	feed.fate = made.fate_of_entry
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame
	console.set_source(feed, &"line_added", "log")
	typed(made, "#gag ^$1 tells you &2")
	var line: String = "Ragface tells you 'i rent'"
	# The Transcript is what MUME sent, as it came; the Log is MMapper's ranked lines with the Gags on top.
	console.write(line + "\n")
	feed.add_line(log_line(line))
	feed.add_line(log_line("Cthar closes the gate."))
	var kept: PackedStringArray = []
	for entry: Dictionary in feed.entries():
		kept.append(str(entry["plain"]))
	check(kept == PackedStringArray(["Cthar closes the gate."]) and console.lines_of("log").size() == 1,
		"ACCEPTANCE: the gagged line is gone from the Log: %s" % [kept])
	check(console.all_lines().size() == 1 and console.all_lines()[0].contains("i rent"), "ACCEPTANCE: and present in the Transcript")
	var echo: Dictionary = log_line("Ragface tells you 'echo'")
	echo["tags"] = ["echo"]
	check(not gagged(made, echo), "the player's own command in the Log is never gagged")
	typed(made, "#gag")
	check(notes.size() == 1 and notes[0].contains("tells you") and notes[0].contains("1 hits"), "#gag lists the Gags with their hits: %s" % [notes])
	var zones := OutputZones.new()
	zones.console = console
	var banners: Array[Dictionary] = []
	var notices: Array[Dictionary] = []
	zones.banner = func(text: String, colour: String, duration: float, bold: bool) -> void:
		banners.append({"text": text, "colour": colour, "duration": duration, "bold": bold})
	zones.notice = func(text: String, colour: String, duration: float, bold: bool) -> void:
		notices.append({"text": text, "colour": colour, "duration": duration, "bold": bold})
	made.handlers["print"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_print(args, context)
		if not why.is_empty():
			notes.append(why)
	made.handlers["banner"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_banner(args, context)
		if not why.is_empty():
			notes.append(why)
	made.handlers["notice"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_notice(args, context)
		if not why.is_empty():
			notes.append(why)
	typed(made, "#action >door ^&1 closes the $2.=#print -to comms")
	made.hear("Cthar closes the gate.")
	check(console.lines_of("comms").size() == 1 and console.lines_of("comms")[0].contains("Cthar closes the gate."),
		"ACCEPTANCE: a routed line appears in its tab: %s" % [console.lines_of("comms")])
	typed(made, "#action >flee ^&1 tells you 'flee'={#banner -for 9 red bold $1: FLEE}")
	made.hear("Ragface tells you 'flee'")
	check(banners.size() == 1 and banners[0]["text"] == "Ragface: FLEE"
		and banners[0]["colour"] == LineFates.PALETTE["red"] and float(banners[0]["duration"]) == 9.0
		and bool(banners[0]["bold"]),
		"the banner command carries captures, colour, bold and -for: %s" % [banners])
	typed(made, "#notice -for 0 plain first word stays text")
	check(notices.size() == 1 and notices[0]["text"] == "plain first word stays text"
		and str(notices[0]["colour"]).is_empty() and float(notices[0]["duration"]) == 0.0,
		"non-colour first word stays text and -for 0 keeps duration 0: %s" % [notices])
	typed(made, "#print -to nowhere hello")
	check(notes.size() == 1 and notes[0].contains("no tab"), "an unknown tab is said: %s" % [notes])
	var tells_seen: Array[Dictionary] = []
	var fight_seen: Array[Dictionary] = []
	var gauges := GaugesRow.new()
	var gauge_clock: Array[float] = [10.0]
	gauges.clock = func() -> float: return gauge_clock[0]
	var gauge_replies: Array[String] = []
	var tells_cleared: Array[int] = [0]
	var fight_cleared: Array[int] = [0]
	zones.tells = func(text: String, colour: String, duration: float, bold: bool) -> void:
		tells_seen.append({"text": text, "colour": colour, "duration": duration, "bold": bold})
	zones.tells_clear = func() -> void: tells_cleared[0] += 1
	zones.fight = func(text: String, colour: String, duration: float, bold: bool) -> void:
		fight_seen.append({"text": text, "colour": colour, "duration": duration, "bold": bold})
	zones.fight_clear = func() -> void: fight_cleared[0] += 1
	zones.gauge_set = func(label: String, value: String, colour: String, duration: float, bold: bool) -> String:
		return gauges.set_gauge(label, value, colour, duration, bold)
	zones.gauge_remove = func(label: String) -> void: gauges.remove(label)
	zones.gauge_clear = func() -> void: gauges.clear()
	zones.gauge_list = func() -> String: return gauges.listing()
	made.handlers["tells"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_tells(args, context)
		if not why.is_empty():
			notes.append(why)
	made.handlers["fight"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_fight(args, context)
		if not why.is_empty():
			notes.append(why)
	made.handlers["gauge"] = func(args: String, context: Dictionary) -> void:
		var why: String = zones.run_gauge(args, context, func(text: String) -> void: gauge_replies.append(text))
		if not why.is_empty():
			notes.append(why)
	notes.clear()
	typed(made, "#action >warn ^&1 shouts 'help'={#tells -for 8 cyan bold $1 needs help}")
	made.hear("Dwalin shouts 'help'")
	check(tells_seen.size() == 1 and tells_seen[0]["text"] == "Dwalin needs help"
		and tells_seen[0]["colour"] == LineFates.PALETTE["cyan"] and float(tells_seen[0]["duration"]) == 8.0
		and bool(tells_seen[0]["bold"]),
		"tells carries captures, colour, bold and -for: %s" % [tells_seen])
	typed(made, "#tells -clear")
	check(tells_cleared[0] == 1, "tells -clear invokes tells_clear")
	typed(made, "#action >rally ^&1 rallies={#fight -for 0 orange bold $1 attacks}")
	made.hear("Balin rallies")
	check(fight_seen.size() == 1 and fight_seen[0]["text"] == "Balin attacks"
		and fight_seen[0]["colour"] == LineFates.PALETTE["orange"] and float(fight_seen[0]["duration"]) == 0.0
		and bool(fight_seen[0]["bold"]),
		"fight carries captures, colour, bold and -for 0: %s" % [fight_seen])
	typed(made, "#fight -clear")
	check(fight_cleared[0] == 1, "fight -clear invokes fight_clear")
	typed(made, "#gauge -for 5 yellow bold blind=2")
	check(gauges.value_of("blind") == "2" and str(gauges.entry_of("blind").get("colour", "")) == LineFates.PALETTE["yellow"]
		and bool(gauges.entry_of("blind").get("bold", false)),
		"gauge stores value, colour and bold")
	typed(made, "#gauge")
	check(gauge_replies.size() == 1 and gauge_replies[0].contains("blind=2"), "bare #gauge lists gauges: %s" % [gauge_replies])
	gauge_clock[0] = 16.0
	check(gauges.value_of("blind").is_empty(), "gauge expires after -for duration")
	for slot: int in range(GaugesRow.MAX_GAUGES):
		typed(made, "#gauge g%d=%d" % [slot, slot])
	check(notes.is_empty(), "up to MAX_GAUGES gauges are accepted: %s" % [notes])
	typed(made, "#gauge g0=updated")
	check(notes.is_empty() and gauges.value_of("g0") == "updated", "updating an existing gauge at MAX_GAUGES succeeds: %s" % [notes])
	typed(made, "#gauge extra=1")
	check(notes.size() == 1 and notes[0].contains("at most"), "exceeding MAX_GAUGES is refused: %s" % [notes])
	notes.clear()
	typed(made, "#gauge g0=")
	check(gauges.value_of("g0").is_empty(), "NAME= removes that gauge")
	typed(made, "#gauge -for 1 temp=9")
	check(notes.is_empty(), "filling freed slot with expiring gauge works: %s" % [notes])
	gauge_clock[0] = 18.0
	typed(made, "#gauge fresh=1")
	check(notes.is_empty() and gauges.value_of("fresh") == "1", "set_gauge prunes expired gauges before enforcing MAX_GAUGES: %s" % [notes])
	typed(made, "#gauge g1=")
	check(zones.run_gauge("bad;name=1", {}).contains("cannot contain"), "forbidden characters in gauge name are refused")
	typed(made, "#gauge %s=1" % "a".repeat(GaugesRow.MAX_NAME + 1))
	check(notes.size() == 1 and notes[0].contains("longer than"), "overlong gauge name is refused: %s" % [notes])
	notes.clear()
	typed(made, "#gauge ok=%s" % "v".repeat(GaugesRow.MAX_VALUE + 1))
	check(notes.size() == 1 and notes[0].contains("longer than"), "overlong gauge value is refused: %s" % [notes])
	notes.clear()
	typed(made, "#gauge red=5")
	check(gauges.value_of("red") == "5", "gauge name matching a colour word stays a name when glued to =")
	typed(made, "#gauge red =5")
	check(notes.size() == 1 and notes[0].contains("before ="), "empty name before = after a colour word is rejected: %s" % [notes])
	notes.clear()
	typed(made, "#action >badgauge ^test gauge={#gauge red}")
	notes.clear()
	made.hear("test gauge")
	check(notes.size() == 1 and notes[0].contains("NAME=VALUE"), "malformed #gauge in an action never borrows $0: %s" % [notes])
	typed(made, "#gauge -clear")
	check(gauges.entries.is_empty(), "gauge -clear empties all gauges")
	gauges.queue_free()
	feed.queue_free()
	console.queue_free()
	await process_frame

func acceptance_loop_bound() -> void:
	var made: CommandEngine = engine()
	# What an action's command produces comes back at once (offline, MMapper's simulated output): no action hears it.
	made.send = func(text: String) -> void:
		sent.append(text)
		made.hear_output("You say '%s'\n" % text)
	typed(made, "#action >parrot ^You say '&1'=say $1")
	sent.clear()
	made.hear("You say 'hello'")
	check(sent == ["say hello"], "ACCEPTANCE: an action does not fire on the text its own command produced: %s" % [sent])
	# A loop through MUME (the reply comes later and matches again): FIRE_LIMIT fires in the window, then off.
	made.send = func(text: String) -> void: sent.append(text)
	sent.clear()
	now += 10.0
	for n: int in range(CommandEngine.FIRE_LIMIT + 5):
		now += 0.01
		made.hear("You say 'again'")
	check(sent.size() == CommandEngine.FIRE_LIMIT, "a loop through MUME stops at the fire bound: %d sent" % sent.size())
	check(notes.any(func(text: String) -> bool: return text.contains("off for this session")), "and says so")
	typed(made, "#action +parrot")
	sent.clear()
	now += 10.0
	made.hear("You say 'later'")
	check(sent == ["say later"], "#action +label switches it on again: %s" % [sent])

func rules() -> void:
	var made: CommandEngine = engine()
	made.character = InputProfile.new("Bn")
	typed(made, "#action >hungry ^You are hungry.=eat bread")
	typed(made, "#action -char >hungry ^You are hungry.=eat lembas")
	sent.clear()
	made.hear("You are hungry.")
	check(sent == ["eat lembas"], "the Character's action of the same label wins: %s" % [sent])
	typed(made, "#action -hungry")
	sent.clear()
	made.hear("You are hungry.")
	check(sent.is_empty() and not bool(made.character.actions[">hungry"]["on"]), "#action -label switches it off")
	typed(made, "#action ^You are thirsty.=drink water")
	typed(made, "#gag >noise ^You hear some noise")
	typed(made, "#action")
	check(notes.size() == 1 and notes[0].contains("hungry") and notes[0].contains("thirsty") and not notes[0].contains("noise"),
		"#action lists the actions, not the Gags: %s" % [notes])
	var tree := ConfigTree.new(ROOT)
	var errors: PackedStringArray = said_by(tree, made.core)
	errors.append_array(said_by(tree, made.character))
	var core: InputProfile = tree.read_core()
	var mine: InputProfile = tree.read_character("Bn")
	errors.append_array(tree.notices)
	check(errors.is_empty() and core.actions == made.core.actions and mine.actions == made.character.actions,
		"the actions are written to the config files and read back as they were: %s" % [errors])
	typed(made, "#unaction ^You are thirsty.")
	typed(made, "#ungag noise")
	check(not made.core.actions.has("^You are thirsty.") and not made.core.actions.has(">noise"), "#unaction and #ungag take them away")
	typed(made, "#action ^You are hungry.")
	check(not notes.is_empty() and notes[0].contains("wants"), "an action without = is refused: %s" % [notes])

## PERF.49: the effective actions are built once per change of the rules, never per line (the user, 2026-12-04: "Player
## keypresses MUST be processed instantly"); an edit is heard at once on the next line. The time per line is printed, a
## warning only.
func built_once() -> void:
	var made: CommandEngine = engine()
	for at: int in 50:
		typed(made, "#action >a%d ^Zorg%d $1 arrives.={#var x=$1}" % [at, at])
		typed(made, "#gag >g%d Qux%d *" % [at, at])
	made.hear("A rat arrives.")
	var before: int = made.actions_builds
	var started: int = Time.get_ticks_usec()
	for at: int in 1000:
		gagged(made, log_line("A large rat number %d arrives from the north." % at))
		made.hear("A large rat number %d arrives from the north." % at)
	var per_line: float = float(Time.get_ticks_usec() - started) / 1000.0
	check(made.actions_builds == before, "1000 lines with no edit build the actions no more: %d builds" % [made.actions_builds - before])
	print("PERF.49: gag_of()+hear() with 100 actions: %.1f us a line (warn only)" % per_line)
	sent.clear()
	typed(made, "#action >new ^A wolf howls.=hide")
	made.hear("A wolf howls.")
	check(sent == ["hide"] and made.actions_builds == before + 1, "a new action is heard on the very next line, one build: %s" % [sent])
	typed(made, "#action -new")
	sent.clear()
	made.hear("A wolf howls.")
	check(sent.is_empty(), "switched off, it is not heard on the next line")
	check(not gagged(made, log_line("Quux the dog barks.")), "no Gag for the line yet")
	typed(made, "#gag >dog Quux the dog")
	check(gagged(made, log_line("Quux the dog barks.")), "a new Gag gags the next Log line")
	made.character = InputProfile.new("Bn")
	check(gagged(made, log_line("Quux the dog barks.")), "a Character profile laid keeps the Core's Gag")
	var quiet: Dictionary = InputProfile.parse_gag(">-dog Quux the dog")
	made.character.actions[InputProfile.action_key(quiet)] = quiet
	made.rules_edited()
	check(not gagged(made, log_line("Quux the dog barks.")), "an edit written into a profile directly is seen after rules_edited()")

func migration() -> void:
	var folder: String = ROOT.path_join("migrate")
	DirAccess.make_dir_recursive_absolute(folder)
	var old := FileAccess.open(folder.path_join("gags.txt"), FileAccess.WRITE)
	old.store_string("# my gags\nYou are hungry.\n[combat]\n%w misses you*\n{A|The} rat leaves.\n[chatter]\n%w tells you * @ $1=bold\n")
	old.close()
	var state := FileAccess.open(folder.path_join("gags-state.json"), FileAccess.WRITE)
	state.store_string("{\"schema\": 1, \"off\": [\"chatter\", \"combat\"], \"hits\": {}}")
	state.close()
	var said: PackedStringArray = RulesMigration.migrate_gags(folder)
	var core := InputProfile.new()
	var errors: PackedStringArray = core.read_text(FileAccess.get_file_as_string(folder.path_join("actions.txt")), "actions.txt")
	var patterns: PackedStringArray = []
	for key: String in core.actions:
		patterns.append(str(core.actions[key]["pattern"]))
	check(said.size() == 1 and errors.is_empty() and patterns == PackedStringArray(["^You are hungry.", "^$1 misses you&2", "^A rat leaves.", "^The rat leaves."]),
		"gags.txt's rules become #gag lines: %s %s" % [patterns, errors])
	check(not bool(core.actions[">combat"]["on"]) and core.actions.has(">combat.3") and FileAccess.get_file_as_string(folder.path_join("actions.txt")).contains("# not migrated"),
		"a switched-off group's Gags are off, labelled by the group; a colour condition is kept as a comment")
	check(FileAccess.file_exists(folder.path_join("gags.txt.bak")) and not FileAccess.file_exists(folder.path_join("gags.txt")), "gags.txt is kept as gags.txt.bak")
	check(RulesMigration.migrate_gags(folder).is_empty(), "the pass runs once")
	var made: CommandEngine = engine()
	made.core = core
	check(gagged(made, log_line("You are hungry.")) and not gagged(made, log_line("Grishnakh misses you.")), "a migrated Gag gags; one switched off does not")
