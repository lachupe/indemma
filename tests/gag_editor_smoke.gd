# tier: fast
extends "res://tests/test_support.gd"

# The Gag editor (FEAT.35; since FEAT.368 an editor of `#gag` actions). Synthetic: a GagEditor saving to a
# CommandEngine and an ImportantLog fed by hand; the clicks are sent as the buttons and fields get them. No map, no MUME.
#   - opened on a line (a glued prompt taken off), the pattern is the line from its start (^) and matches it;
#   - a click cycles a word literal -> $N (one word) -> &N (any text); Alt-click makes no choice in a Gag;
#   - a drag over a span, across words or inside a word, makes it &N;
#   - a word shown in bold offers no colour condition in a Gag (powwow's patterns have none);
#   - the preview says the `#gag` line and whether it matches the clicked line;
#   - Save adds the `#gag` action (labelled where a label is typed) and the next matching line is gagged at once; the
#     Log's menu opens the editor on a line.
#
#   ./run.sh --headless --script tests/gag_editor_smoke.gd        (no map)

const ESC: String = AnsiText.ESCAPE

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func click(button: Button, alt: bool = false) -> void:
	if alt:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.alt_pressed = true
		button.gui_input.emit(press)
	else:
		button.pressed.emit()

func run() -> void:
	var rules := CommandEngine.new()
	var editor := GagEditor.new()
	editor.save_gag = func(pattern: String, label: String) -> String:
		rules.run_client("gag", (">%s " % label if not label.is_empty() else "") + pattern)
		return "refused" if rules.stopped() else ""
	root.add_child(editor)
	await process_frame

	# Exact.
	editor.open_for({"plain": "o+ CW>You have 120 gold coins.", "text": "o+ CW>You have 120 gold coins."})
	check(editor.visible and editor.sample == "You have 120 gold coins.", "opened on a line, the glued prompt taken off")
	check(editor.saved_text() == "^You have 120 gold coins." and editor.verdict_label.text == "Matches this line",
		"the pattern starts as the line from its start, and matches it")
	# Cycle a word: one word, any text, back to the text.
	var number: Button = editor.word_buttons[2]
	click(number)
	check(editor.saved_text() == "^You have $1 gold coins." and editor.verdict_label.text == "Matches this line", "a click makes the word $1: %s" % editor.saved_text())
	click(number)
	check(editor.saved_text() == "^You have &1 gold coins." and editor.rule_label.text == "#gag " + editor.saved_text(), "a second &1, shown in the preview")
	click(number)
	check(editor.saved_text() == "^You have 120 gold coins.", "and a third back to the text")
	click(editor.word_buttons[3], true)
	check(not editor.choice_field.visible and editor.saved_text() == "^You have 120 gold coins.", "Alt-click makes no choice in a Gag")
	# Drag: across words, and inside a word.
	editor.span_field.select(4, 12)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	editor.span_field.gui_input.emit(release)
	check(editor.saved_text() == "^You &1 gold coins." and editor.word_buttons[1].disabled, "a drag across words makes them &1 (%s)" % editor.saved_text())
	editor.clear_spans()
	editor.mark_span(19, 23)
	check(editor.saved_text() == "^You have 120 gold c&1." and editor.verdict_label.text == "Matches this line", "a span inside a word: %s" % editor.saved_text())
	click(editor.word_buttons[0])
	check(editor.saved_text() == "^$1 have 120 gold c&2.", "the slots count up along the line: %s" % editor.saved_text())
	editor.close()
	check(not editor.visible, "Cancel closes")

	# Colour: offered by a Highlight only.
	var tell: String = ESC + "[1mGandalf" + ESC + "[0m tells you 'come here, now'"
	editor.open_for({"plain": "Gandalf tells you 'come here, now'", "text": tell})
	check(not editor.colour_buttons[0].visible, "a bold word offers no condition in a Gag")
	click(editor.word_buttons[0])
	editor.mark_span(18, editor.sample.length())
	check(editor.saved_text() == "^$1 tells you &2" and editor.verdict_label.text == "Matches this line", "a tell from anyone: %s" % editor.saved_text())
	# The rule by hand (FEAT.432): the advanced detail holds the rule; a change there is the rule saved, a click on a
	# word builds it anew.
	check(not editor.raw_field.visible and editor.raw_field.text == editor.saved_text(), "the rule by hand is folded away, holding the rule")
	editor.raw_button.button_pressed = true
	editor.raw_field.text = "^$1 tells you &2!"
	editor.raw_field.text_changed.emit(editor.raw_field.text)
	check(editor.raw_field.visible and editor.saved_text() == "^$1 tells you &2!" and editor.rule_label.text == "#gag ^$1 tells you &2!",
		"a rule written by hand is the rule: %s" % editor.saved_text())
	editor.raw_button.button_pressed = false
	check(editor.saved_text() == "^$1 tells you &2", "folding it away goes back to the built rule: %s" % editor.saved_text())
	# Save: the next such line is gagged at once.
	var feed := ImportantLog.new()
	root.add_child(feed)
	feed.gag = rules.gags_entry
	feed.add_line({"plain": "Gandalf tells you 'hi'", "text": tell})
	editor.group_field.text = "tells"
	editor.save_button.pressed.emit()
	check(not editor.visible and rules.core.actions.has(">tells") and bool(rules.core.actions[">tells"]["gag"]), "Save adds the labelled #gag action and closes")
	feed.add_line({"plain": "Gandalf tells you 'bye'", "text": "Gandalf tells you 'bye'"})
	feed.add_line({"plain": "You are thirsty.", "text": "You are thirsty."})
	check(feed.entries().size() == 2 and str(feed.entries()[1]["plain"]) == "You are thirsty.",
		"the next tell is gagged at once; the earlier line stays, another line is kept")
	# A line with the pattern's own marks round-trips.
	editor.open_for({"plain": "\\Gimli has $1 & more", "text": "\\Gimli has $1 & more"})
	check(editor.saved_text() == "^\\\\Gimli has \\$1 \\& more" and editor.verdict_label.text == "Matches this line",
		"backslashes and $ & of the line itself are escaped: %s" % editor.saved_text())
	editor.close()
	# The Log's menu opens the editor on a line.
	var menu := LogMenu.new()
	menu.gag_line = editor.open_for
	root.add_child(menu)
	menu.fill({"plain": "A rat arrives.", "text": "A rat arrives."})
	check(menu.get_item_index(LogMenu.GAG_LINE) == 0, "the Log's menu on a line offers Gag this line…")
	menu.choose(LogMenu.GAG_LINE)
	check(editor.visible and editor.sample == "A rat arrives.", "and opens the editor on it")
	menu.fill({})
	check(menu.get_item_index(LogMenu.GAG_LINE) < 0, "off a line it does not")
	feed.queue_free()
	end_test(1 if failed else 0)
