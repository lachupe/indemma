# tier: fast
extends "res://tests/test_support.gd"

# The Log's rule editor (LogRuleEditor; the spec's section 37), headless, on an ImportantLog whose sends are recorded
# and whose answers the test hands in. No map, no MMapper.
#   - open_for() asks Explain for the line and shows its own words until the answer; then the suggested template's;
#   - a click on a word cycles literal -> <N> -> <O> -> * -> literal, and a word the template made a placeholder of
#     starts there, its literal one click back; the template string follows;
#   - priority, "Show on screen" and "Only in a fight" make the rule's priority, route and when.inFight;
#   - Save sends SetRule with the line as sample; an ok RuleSaved closes, a refusal is one line and keeps it open;
#   - the user's rule that ranked a line is edited by its id; a default gives "Disable default"; Escape closes.
#
#   ./run.sh --headless --script tests/log_rule_editor_smoke.gd        (no map)

var failed: bool = false
var feed: ImportantLog
var editor: LogRuleEditor
var packages: Array = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	feed = ImportantLog.new()
	feed.send_package = func(package: String, payload: Variant) -> void: packages.append([package, payload])
	root.add_child(feed)
	editor = LogRuleEditor.new()
	root.add_child(editor)
	editor.bind(feed)
	check_words()
	check_explained()
	check_rule_and_save()
	check_user_rule()
	check_default_and_escape()
	check_templates()
	editor.free()
	feed.free()
	end_test(1 if failed else 0)

func check_words() -> void:
	editor.open_for({"plain": "Kili pats you on the head.", "priority": 2, "route": "log", "rule": null})
	check(editor.visible, "open_for() shows the editor")
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_LOG_EXPLAIN
		and packages[0][1]["text"] == "Kili pats you on the head.", "open_for() asks Explain for the line")
	check(editor.template() == "Kili pats you on the head.", "before the answer the words are the line's own")
	check(editor.word_row.get_child_count() == 6, "one button a word (%d)" % editor.word_row.get_child_count())
	var cycle: PackedStringArray = []
	for _step: int in range(4):
		editor.cycle(0)
		cycle.append(editor.template().split(" ")[0])
	check(cycle == PackedStringArray(["<N>", "<O>", "*", "Kili"]), "a word cycles literal -> <N> -> <O> -> * -> literal: %s" % str(cycle))
	check(not editor.delete_button.visible, "no rule ranked the line: no Delete")

func check_explained() -> void:
	feed.receive(Protocol.MMAPPER_LOG_EXPLAINED, {"text": "Someone else's line", "template": "<N>", "priority": 9, "rule": null})
	check(editor.template() == "Kili pats you on the head.", "an answer for another line is not taken")
	feed.receive(Protocol.MMAPPER_LOG_EXPLAINED, {"text": "Kili pats you on the head.", "template": "<N> pats you on the head.",
		"tags": ["text"], "names": ["Kili"], "priority": 2, "rule": null})
	check(editor.template() == "<N> pats you on the head.", "the suggested template replaces the words: %s" % editor.template())
	editor.cycle(0)
	check(editor.template() == "<O> pats you on the head.", "<N> -> <O>")
	editor.cycle(0)
	editor.cycle(0)
	check(editor.template() == "Kili pats you on the head.", "* -> the literal name")
	editor.cycle(0)
	editor.cycle(5)
	check(editor.template() == "<N> pats you on the <N>", "cycling the last word: %s" % editor.template())
	editor.cycle(5)
	editor.cycle(5)
	editor.cycle(5)
	check(editor.template() == "<N> pats you on the head.", "back to the suggested template")
	check(editor.priority == 2 and editor.priority_buttons[2].button_pressed and not editor.priority_buttons[3].button_pressed,
		"the current priority is the one highlighted")

func check_rule_and_save() -> void:
	editor.cycle(0)
	editor.cycle(0)
	editor.priority_buttons[1].pressed.emit()
	check(editor.priority == 1 and editor.priority_buttons[1].button_pressed and not editor.priority_buttons[2].button_pressed,
		"a priority button sets it and moves the highlight")
	check(editor.rule() == {"text": "* pats you on the head.", "priority": 1}, "the rule: %s" % str(editor.rule()))
	editor.screen_box.button_pressed = true
	editor.fight_box.button_pressed = true
	check(editor.rule() == {"text": "* pats you on the head.", "priority": 1, "route": "screen", "when": {"inFight": true}},
		"route and inFight: %s" % str(editor.rule()))
	packages.clear()
	editor.save_button.pressed.emit()
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_LOG_SET_RULE, "Save sends SetRule")
	var payload: Dictionary = packages[0][1] if packages.size() == 1 else {}
	check(payload.get("rule") == editor.rule() and payload.get("sample") == "Kili pats you on the head."
		and payload.get("requestId") == editor.pending, "SetRule carries the rule and the line as sample: %s" % str(payload))
	feed.receive(Protocol.MMAPPER_LOG_RULE_SAVED, {"requestId": editor.pending, "ok": false, "error": "unwritable"})
	check(editor.visible and editor.error_label.visible and editor.error_label.text == LogRuleEditor.ERROR_WORDS["unwritable"],
		"a refusal is one line and the editor stays: %s" % editor.error_label.text)
	var saved: Array[Dictionary] = []
	editor.saved.connect(func(fields: Dictionary) -> void: saved.append(fields))
	var id: String = editor.save()
	check(not editor.error_label.visible, "saving again clears the line")
	feed.receive(Protocol.MMAPPER_LOG_RULE_SAVED, {"requestId": id, "ok": true, "id": "u18", "samplePriority": 1})
	check(not editor.visible and saved.size() == 1, "an ok RuleSaved closes the editor")
	editor.open_for("Kili pats you on the head.")
	editor.words = LogRuleEditor.words_of("", "")
	editor.refresh()
	packages.clear()
	check(editor.save() == "" and packages.is_empty() and editor.error_label.visible, "an empty template is not sent: %s" % editor.error_label.text)
	editor.close()

func check_user_rule() -> void:
	feed.receive(Protocol.MMAPPER_LOG_RULES, {"version": 1, "user": [{"id": "u17", "text": "<N> pats you on *",
		"priority": 1, "route": "screen", "when": {"inFight": true, "grouped": true}, "created": "2026-10-10T21:04:00Z"}],
		"disabled": [], "defaults": 312})
	editor.open_for({"plain": "Kili pats you on the head.", "priority": 1, "rule": "u17"})
	feed.receive(Protocol.MMAPPER_LOG_EXPLAINED, {"text": "Kili pats you on the head.", "template": "<N> pats you on the head.",
		"priority": 1, "rule": "u17"})
	check(editor.template() == "<N> pats you on *", "the user's rule is edited from its own text: %s" % editor.template())
	check(editor.screen_box.button_pressed and editor.fight_box.button_pressed, "its route and fight condition are shown")
	check(editor.delete_button.visible and editor.delete_button.text == "Delete local rule", "a user rule can be deleted")
	check(editor.preview.text.begins_with("\"") and editor.preview.text.contains("ranks"),
		"the Preview says the pattern and what it does: %s" % editor.preview.text)
	editor.fight_box.button_pressed = false
	check(editor.rule() == {"id": "u17", "text": "<N> pats you on *", "priority": 1, "route": "screen", "when": {"grouped": true}},
		"Save replaces it by id, keeping its other conditions: %s" % str(editor.rule()))
	packages.clear()
	editor.delete_button.pressed.emit()
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_LOG_DELETE_RULE and packages[0][1]["id"] == "u17",
		"Delete sends DeleteRule for it")
	editor.close()

func check_default_and_escape() -> void:
	var closes: Array[int] = [0]
	editor.closed.connect(func() -> void: closes[0] += 1)
	editor.open_for({"plain": "The sun rises in the east.", "priority": 10, "route": "screen", "rule": "d.sun.troll"})
	check(editor.screen_box.button_pressed and editor.priority == 10, "the entry's priority and route are the start")
	check(editor.delete_button.visible and editor.delete_button.text == "Disable default", "a default can be disabled")
	check(not editor.rule().has("id"), "a rule over a default is a new user rule")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	editor._unhandled_key_input(escape)
	check(not editor.visible and closes[0] == 1, "Escape closes")
	editor.open_for("x")
	editor.cancel_button.pressed.emit()
	check(not editor.visible and closes[0] == 2, "Cancel closes")

func check_templates() -> void:
	var words: Array[Dictionary] = LogRuleEditor.words_of("<N> tells you '<Q>'", "Kili tells you 'heal me now'")
	var first: Array = []
	for word: Dictionary in words:
		first.append((word["forms"] as PackedStringArray)[int(word["at"])])
	check(first == ["<N>", "tells", "you", "'<Q>'"], "the suggested forms come first: %s" % str(first))
	check(words[3]["forms"] == PackedStringArray(["'heal me now'", "'<Q>'", "<N>", "<O>", "*"]),
		"a quoted word's literal is what it matched: %s" % str(words[3]["forms"]))
	check(words[0]["forms"] == PackedStringArray(["Kili", "<N>", "<O>", "*"]), "a name's literal is the name")
	var starred: Array[Dictionary] = LogRuleEditor.words_of("", "*Kili* hits <you> 3 times.")
	check((starred[0]["forms"] as PackedStringArray)[0] == "\\*Kili\\*" and (starred[2]["forms"] as PackedStringArray)[0] == "\\<you>",
		"literals escape * and <: %s" % str(starred[0]["forms"]))
	var parsed: Array = LogRuleEditor.parse("a\\*b <#> c*")
	check(parsed.size() == 3 and parsed[0] == [{"lit": "a*b"}] and parsed[1] == [{"ph": "<#>"}]
		and parsed[2] == [{"lit": "c"}, {"ph": "*"}], "parse() reads escapes and placeholders: %s" % str(parsed))
	var unmatched: Array[Dictionary] = LogRuleEditor.words_of("<N> waves.", "Something else entirely")
	check(unmatched[0]["forms"][0] == "<N>" and int(unmatched[0]["at"]) == 0, "a template that does not match keeps its placeholder")
