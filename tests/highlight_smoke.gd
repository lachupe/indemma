# tier: fast
extends "res://tests/test_support.gd"

# Highlights (FEAT.43; HighlightRule, HighlightList, HighlightStyle, HighlightPulse, HighlightNotice). Synthetic: a
# HighlightList over a highlights.txt in a test folder, an ImportantLog handed MMapper.Log.Line by hand, a ConsolePanel,
# the Log's menu and the Gag editor in highlight mode. No map, no MUME, no MMapper.
#   - the style after " => ": part, colour, bold, pulse, notice; what does not read is said and skipped;
#   - a new highlights.txt is the starter list, every rule of it valid, in its groups;
#   - the starter's level-3 lines (PANIC, a bash on you, the three poisons) are level 3, a tell level 2 (FIX.698: it
#     floats above the action bar, no second notice; an old starter file is migrated once), a door's name is the
#     marked part, a condition word too;
#   - on the Log: a highlighted line is drawn in its colour and bold, MUME's colours kept outside the part; level 2 and
#     up glow (hlpulse) on a faint ground; a gagged line is not highlighted; Main is not touched;
#   - groups switch off and on, from the Log's menu too, which offers "Highlight this line…";
#   - the editor in highlight mode writes "RULE => PART: STYLE", and the next line matching is highlighted;
#   - the pulse fades and stops; the notice counts a repeat and goes after its lifetime;
#   - both engines give the same answers.
#
#   ./run.sh --headless --script tests/highlight_smoke.gd        (no map)

var FOLDER: String = "user://highlight_smoke-%d" % OS.get_process_id()
const ESC: String = AnsiText.ESCAPE

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func line(plain: String, text: String = "") -> Dictionary:
	return {"seq": 1, "plain": plain, "text": text if not text.is_empty() else plain, "priority": 2, "route": "log", "tags": []}

func clean() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for name: String in [HighlightList.HIGHLIGHTS_NAME, HighlightList.HIGHLIGHTS_STATE]:
		if FileAccess.file_exists(FOLDER.path_join(name)):
			DirAccess.remove_absolute(FOLDER.path_join(name))

func make_list(kind: String) -> HighlightList:
	var list := HighlightList.new()
	list.folder = FOLDER
	list.watching = false
	list.force_gdscript = kind == "gdscript"
	root.add_child(list)
	return list

func run() -> void:
	rule_checks()
	clean()
	for kind: String in ["native", "gdscript"]:
		await starter_checks(kind)
	await log_checks()
	await editor_checks()
	effect_checks()
	migration_checks()
	end_test(1 if failed else 0)

func rule_checks() -> void:
	var tell := HighlightRule.compile("%w tells you * => $1: green bold notice")
	check(tell.error.is_empty() and tell.mark == "$1" and tell.colour == "green" and tell.bold and tell.level == 3
		and tell.rule.mark_group == GagRule.MARK_GROUP, "a part, a colour, bold and notice read: %s" % tell.error)
	var hungry := HighlightRule.compile("You are hungry. => yellow")
	check(hungry.error.is_empty() and hungry.mark.is_empty() and hungry.level == 1 and not hungry.bold, "a whole line in a colour is level 1")
	check(HighlightRule.compile("PANIC! * => blue pulse").level == 2, "pulse is level 2")
	var word := HighlightRule.compile("* is in awful condition. => awful: yellow bold")
	var found: RegExMatch = RegEx.create_from_string(word.rule.regex).search("The orc is in awful condition.")
	check(word.error.is_empty() and found != null and found.get_string(word.rule.mark_group) == "awful", "a word of the rule is a part")
	var dotted := HighlightRule.compile("* looks pretty hurt. => hurt: magenta")
	found = RegEx.create_from_string(dotted.rule.regex).search("The orc looks pretty hurt.")
	check(dotted.error.is_empty() and found != null and found.get_string(dotted.rule.mark_group) == "hurt",
		"a word before punctuation is a part too")
	var both := HighlightRule.compile("%w tells you * @ $1=bold => $1: green")
	check(both.error.is_empty() and both.rule.mark_group == "c1" and both.rule.colour.size() == 1,
		"a part that is also a colour condition shares its group")
	var raw := HighlightRule.compile("re:(?<who>\\w+) shouts .* => who: red")
	check(raw.error.is_empty() and raw.rule.mark_group == "who", "a re: rule's named group is a part")
	for bad: String in ["You are hungry.", "You are hungry. => mauve", "You are hungry. => pulse", "You are hungry. => thirsty: red",
			"You are hungry. => red green", "re:x+ => y: red"]:
		check(not HighlightRule.compile(bad).error.is_empty(), "not a Highlight: %s (%s)" % [bad, HighlightRule.compile(bad).error])
	check(HighlightRule.style_text("$2", "cyan", true, 3) == "$2: cyan bold notice" and HighlightRule.style_text("", "", true, 2) == "bold pulse",
		"the style is written back as it reads")

func starter_checks(kind: String) -> void:
	var list: HighlightList = make_list(kind)
	check(list.engine_kind == kind, "%s: the %s engine (%s)" % [kind, kind, list.native_missing])
	check(FileAccess.file_exists(list.path()) and list.problems.is_empty() and list.rules().size() >= 40,
		"%s: a new highlights.txt is the starter list, %d rules, all valid: %s" % [kind, list.rules().size(), list.problems])
	for group: String in ["tells", "danger", "bash", "poison", "links", "condition", "aura", "corpses", "doors"]:
		check(group in list.groups(), "%s: the starter has a %s group" % [kind, group])
	# A tell glows (level 2) with no notice beside the frame: it floats above the action bar already (FIX.698).
	var told: Dictionary = list.highlight(line("Gandalf tells you 'meet me at the bridge'"))
	check(int(told.get("level", 0)) == 2, "%s: a tell is level 2, no notice: %s" % [kind, told.get("rule", "none")])
	var loud: PackedStringArray = ["PANIC! You couldn't escape!",
		"A huge troll sends you sprawling with a powerful bash.", "You suddenly feel a terrible headache!",
		"Your body turns numb as the poison speeds to your brain!", "The venom enters your body!"]
	for text: String in loud:
		var style: Dictionary = list.highlight(line(text))
		check(int(style.get("level", 0)) == 3, "%s: level 3: %s (%s)" % [kind, text, style.get("rule", "none")])
	var door: Dictionary = list.highlight(line("The gate seems to be closed."))
	check(door.get("start", -1) == 4 and door.get("end", -1) == 8 and int(door["level"]) == 1 and bool(door["bold"]),
		"%s: a door's name is the part, bold: %s" % [kind, door])
	var opened: Dictionary = list.highlight(line("Gandalf opens the hatch."))
	check(opened.get("start", -1) == 18 and opened.get("end", -1) == 23, "%s: and where someone opens it: %s" % [kind, opened])
	var awful: Dictionary = list.highlight(line("The orc is in awful condition."))
	check(awful.get("start", -1) == 14 and str(awful["colour"]) == HighlightRule.PALETTE["yellow"], "%s: a condition word: %s" % [kind, awful])
	var linkless: Dictionary = list.highlight(line("Gandalf the Grey is standing here (linkless)."))
	check(linkless.get("start", -1) == 35 and linkless.get("end", -1) == 43, "%s: linkless anywhere in a line: %s" % [kind, linkless])
	check(list.highlight(line("The bridge is shrouded in fog.")).is_empty(), "%s: an ordinary line is not highlighted" % kind)
	# Glued prompt: the part's place counts the prompt in front of the line.
	var glued: Dictionary = list.highlight(line("o+ CW>The gate is closed."))
	check(glued.get("start", -1) == 10 and glued.get("end", -1) == 14, "%s: a glued prompt shifts the part: %s" % [kind, glued])
	list.set_group_on("doors", false)
	check(list.highlight(line("The gate seems to be closed.")).is_empty(), "%s: a group switched off highlights nothing" % kind)
	list.set_group_on("doors", true)
	check(not list.highlight(line("The gate seems to be closed.")).is_empty(), "%s: switched on again, it does" % kind)
	list.queue_free()
	await process_frame

func log_checks() -> void:
	# The Gags are `#gag` actions (FEAT.368).
	var gags := CommandEngine.new()
	gags.run_typed("#gag ^You are hungry.")
	var list: HighlightList = make_list("native")
	list.add_rule("You are hungry. => red bold notice")
	var feed := ImportantLog.new()
	root.add_child(feed)
	feed.gag = gags.gags_entry
	feed.highlight = list.highlight
	var said: Array[Dictionary] = []
	list.highlighted.connect(func(_rule: Dictionary, text: String, style: Dictionary) -> void: said.append({"line": text, "level": style["level"]}))
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame
	console.set_source(feed, &"line_added", "log")
	feed.add_line(line("You are hungry."))
	check(feed.entries().is_empty() and said.is_empty(), "a gagged line is not highlighted")
	var green: String = ESC + "[32m"
	var reset: String = ESC + "[0m"
	feed.add_line(line("Gandalf tells you 'hi'", ESC + "[1mGandalf" + reset + " tells you 'hi'"))
	feed.add_line(line("The gate seems to be closed.", "The gate seems to be " + green + "closed." + reset))
	feed.add_line(line("A rat scurries in."))
	var shown: PackedStringArray = console.lines_of("log")
	check(shown.size() == 3 and feed.entries()[0].has("highlight") and not feed.entries()[2].has("highlight"),
		"highlighted lines carry their style in the entry: %s" % [shown])
	var tint: String = HighlightRule.PALETTE["green"]
	check(shown[0].begins_with("[hlpulse at=") and ("[bgcolor=#" in shown[0]) and ("[color=%s][b]Gandalf tells you 'hi'[/b][/color]" % tint) in shown[0],
		"a tell: green, bold, the whole line, glowing on a faint ground: %s" % shown[0])
	check(shown[1].begins_with("The [color=%s][b]gate[/b][/color] seems to be [color=%s]closed.[/color]" % [HighlightRule.PALETTE["cyan"], AnsiText.NORMAL[2]]),
		"a door's name in cyan bold; MUME's own green kept outside the part: %s" % shown[1])
	check(shown[2] == "A rat scurries in.", "an ordinary line as before")
	check(said.size() == 2 and int(said[0]["level"]) == 2 and str(said[0]["line"]) == "Gandalf tells you 'hi'",
		"highlighted says the line and its level: %s" % [said])
	check(console.all_lines().is_empty(), "Main is not touched")
	# FIX.700: a highlighted message of two lines shows as a glow, never as raw [hlpulse ...] tags, in every label it
	# reaches: the Comms tab's, the Log's, and the split's live part while the Log is read back.
	var style: Dictionary = feed.entries()[0]["highlight"]
	console.write_highlighted("comms", "The innkeeper tells you\n'It will cost you 19 copper pennies per day.'", style)
	for tab: String in ["comms", "log"]:
		console.show_channel(tab)
		console.render()
		var parsed: String = console.transcript.get_parsed_text()
		check(not parsed.is_empty() and not ("[hlpulse" in parsed or "[/hlpulse]" in parsed), "the %s tab shows no raw glow tags: %s" % [tab, parsed])
	console.set_split(true)
	console.refresh_live()
	var live_text: String = console.live.get_parsed_text()
	check(not live_text.is_empty() and not ("[hlpulse" in live_text or "[/hlpulse]" in live_text), "nor does the split's live part: %s" % live_text)
	console.set_split(false)
	console.show_channel("log")
	# The Log's menu: the line's items only (FEAT.57).
	var menu := LogMenu.new()
	var opened: Array[Dictionary] = []
	menu.highlight_line = func(entry: Dictionary) -> void: opened.append(entry)
	root.add_child(menu)
	menu.fill(feed.entries()[0])
	check(menu.get_item_index(LogMenu.HIGHLIGHT_LINE) >= 0, "the Log's menu offers \"Highlight this line…\" on a line")
	menu.choose(LogMenu.HIGHLIGHT_LINE)
	check(opened.size() == 1 and str(opened[0]["plain"]) == "Gandalf tells you 'hi'", "which opens the editor on that line")
	menu.queue_free()
	# The groups in the Log & Transcript settings (FEAT.57).
	var dialog := LogSettingsDialog.new()
	dialog.console = console
	dialog.engine = func() -> CommandEngine: return gags
	dialog.highlights = list
	root.add_child(dialog)
	dialog.refresh()
	var lit := dialog.controls.get("highlight:doors") as CheckBox
	check(lit != null and lit.button_pressed, "the Highlight groups are checks in the settings")
	lit.button_pressed = false
	check(not list.group_on("doors"), "and switch a Highlight group")
	(dialog.controls["highlight:doors"] as CheckBox).button_pressed = true
	check(list.group_on("doors"), "and on again")
	(dialog.controls["reload"] as Button).pressed.emit()
	check("Highlights:" in dialog.said and "1 Gags" in dialog.said, "Reload reads the rules and the Highlights: %s" % dialog.said)
	dialog.queue_free()
	feed.queue_free()
	console.queue_free()
	list.queue_free()
	await process_frame

func editor_checks() -> void:
	var list: HighlightList = make_list("native")
	var editor := GagEditor.new()
	editor.highlights = list
	root.add_child(editor)
	editor.open_highlight_for(line("Grishnakh shouts 'charge!'"))
	check(editor.visible and editor.mode == "highlight" and editor.title.text == "Highlight" and editor.style_row.visible,
		"the editor opens in highlight mode")
	check(editor.saved_text() == "Grishnakh shouts 'charge!' => yellow bold", "the default: the whole line, yellow, bold: %s" % editor.saved_text())
	editor.cycle(0)
	editor.mark_span(17, 26)
	editor.refresh()
	check(editor.part_button.item_count >= 2, "the rule's words and placeholders are offered as parts")
	editor.part_button.select(editor.part_button.get_item_index(1))
	editor.part_button.item_selected.emit(editor.part_button.get_item_index(1))
	editor.colour_button.select(HighlightRule.PALETTE.keys().find("orange"))
	editor.colour_button.item_selected.emit(HighlightRule.PALETTE.keys().find("orange"))
	editor.attention_button.item_selected.emit(1)
	check(editor.saved_text() == "%w shouts * => $1: orange bold pulse", "a part, a colour, pulse: %s" % editor.saved_text())
	check(editor.verdict_label.text == "Matches this line", "the preview matches the line")
	var saved: Array[String] = []
	editor.saved.connect(func(text: String) -> void: saved.append(text))
	editor.group_field.text = "shouts"
	editor.save()
	check(saved == ["%w shouts * => $1: orange bold pulse"] and not editor.visible, "Save writes it and closes")
	check(FileAccess.get_file_as_string(list.path()).contains("[shouts]\n%w shouts * => $1: orange bold pulse"), "in its group in highlights.txt")
	var style: Dictionary = list.highlight(line("Ugluk shouts 'run!'"))
	check(style.get("start", -1) == 0 and style.get("end", -1) == 5 and int(style["level"]) == 2, "the next line matching is highlighted: %s" % style)
	editor.open_for(line("You are thirsty."))
	check(editor.mode == "gag" and editor.title.text == "Gag" and not editor.style_row.visible and editor.saved_text() == "^You are thirsty.",
		"opened for a Gag again, it is the Gag editor")
	editor.queue_free()
	list.queue_free()
	await process_frame

func effect_checks() -> void:
	var base := Color(0.5, 0.5, 0.5)
	var colour := Color("#d36b52")
	check(HighlightPulse.glowing(base, colour, 0.0).is_equal_approx(base), "the pulse starts at the line's own colour")
	var peak: Color = HighlightPulse.glowing(base, colour, HighlightPulse.SECONDS / HighlightPulse.PULSES * 0.5)
	check(not peak.is_equal_approx(base), "and glows toward its colour")
	check(HighlightPulse.glowing(base, colour, HighlightPulse.SECONDS).is_equal_approx(base), "and is done after its seconds")
	check(HighlightStyle.ground_of("#d36b52").length() == 9, "the faint ground is a colour with alpha")
	var notice := HighlightNotice.new()
	notice.add("Gandalf tells you 'hi'", HighlightRule.PALETTE["green"])
	notice.add("Gandalf tells you 'hi'", HighlightRule.PALETTE["green"])
	notice.add("PANIC! You couldn't escape!", HighlightRule.PALETTE["blue"])
	check(notice.lines.size() == 2 and HighlightNotice.words_of(notice.lines[0]) == "Gandalf tells you 'hi' ×2",
		"the notice counts a repeat rather than adding a row")
	notice.add("x".repeat(200))
	check(str(notice.lines[-1]["text"]).length() == HighlightNotice.LONGEST and str(notice.lines[-1]["text"]).ends_with("…"), "a long line is cut")
	notice.advance(HighlightNotice.LIFETIME + 0.1)
	check(notice.lines.is_empty(), "and the rows go after their lifetime")
	check(notice.mouse_filter == Control.MOUSE_FILTER_IGNORE and notice.tooltip_text.is_empty(), "no tooltip, the pointer passes through")
	notice.free()

## FIX.698: a highlights.txt written by the old starter has its tell line made a pulse, once; a changed line is kept.
func migration_checks() -> void:
	var folder: String = test_path("tell-migration")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(RulesMigration.HIGHLIGHTS)
	FileAccess.open(path, FileAccess.WRITE).store_string("[tells]\n* tells you * => green bold notice\nPANIC! * => blue bold notice\n")
	var said: PackedStringArray = RulesMigration.run(folder)
	var text: String = FileAccess.get_file_as_string(path)
	check(text == "[tells]\n* tells you * => green bold pulse\nPANIC! * => blue bold notice\n" and said.size() == 1,
		"the old starter's tell notice becomes a pulse, the rest kept: %s / %s" % [text, said])
	FileAccess.open(path, FileAccess.WRITE).store_string("* tells you * => green bold notice\n")
	check(RulesMigration.run(folder).is_empty() and FileAccess.get_file_as_string(path) == "* tells you * => green bold notice\n",
		"once only: a notice the player puts back stays")
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
