# tier: fast
extends "res://tests/test_support.gd"

const SENT: PackedStringArray = ["look", "kill orc", "north", "Kill troll", "kill orc", "say hello", "rest"]

var failed: bool = false
var submitted: Array[String] = []
var took: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

func key(chord: String, unicode: int = 0) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	down.unicode = unicode
	root.push_input(down)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	root.push_input(up)
	await settle(1)

func type(text: String) -> void:
	for at: int in text.length():
		await key(text[at].to_upper(), text.unicode_at(at))

func run() -> void:
	root.size = Vector2i(1000, 700)
	the_search_alone()
	await on_a_plain_field()
	await on_the_command_line()
	if not failed:
		print("PASS: the reverse search finds newest first in any field, sends or hands over the chosen line, and gives back what was typed")
	end_test(1 if failed else 0)

func the_search_alone() -> void:
	var search := LineSearch.new()
	search.start(SENT)
	check(search.found == PackedInt32Array([6, 5, 4, 3, 2, 0]) and search.chosen() == "rest", "with nothing asked every line once, newest first: %s" % search.found)
	search.ask("KILL")
	check(search.found == PackedInt32Array([4, 3]) and search.chosen() == "kill orc", "any part of a line, letter case ignored: %s" % search.found)
	check(search.step(1) and search.chosen() == "Kill troll" and not search.step(1) and search.chosen() == "Kill troll", "a step goes to an older one and stops at the oldest")
	search.ask("kill t")
	check(search.chosen() == "Kill troll", "typing on keeps the line chosen while it still fits: %s" % search.chosen())
	search.ask("k")
	check(search.chosen() == "Kill troll", "and so does taking letters away: %s" % search.chosen())
	search.ask("o")
	check(search.chosen() == "Kill troll" and search.step(-1) and search.chosen() == "kill orc", "a step back goes to a newer one: %s" % search.chosen())
	search.ask("xyzzy")
	check(search.chosen().is_empty() and search.chosen_index() == -1 and not search.step(1), "nothing fits: no line chosen")
	search.ask("lo")
	check(search.chosen() == "say hello", "and the newest that fits after that: %s" % search.chosen())

func on_a_plain_field() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var other := LineEdit.new()
	layer.add_child(other)
	var field := LineEdit.new()
	field.position = Vector2(100, 400)
	field.size = Vector2(300, 30)
	field.keep_editing_on_text_submit = true
	field.text_submitted.connect(func(text: String) -> void: submitted.append(text))
	layer.add_child(field)
	var given: Array[PackedStringArray] = [SENT]
	var search := ReverseSearch.attach(field, func() -> PackedStringArray: return given[0], "Search")
	search.taken.connect(func(_text: String, index: int) -> void: took.append(index))
	check(ReverseSearch.of(field) == search and ReverseSearch.of(other) == null and not ReverseSearch.press(other) and not ReverseSearch.press(null),
		"a field knows its own search, and one without it ignores the key")
	field.edit()
	field.text = "dra"
	field.caret_column = 1
	check(ReverseSearch.press(field) and search.running() and search.heading.text == "Search: nothing matches", "it starts from what is typed: %s" % search.heading.text)
	await key("Enter")
	var held: InputEventKey = InputBindings.parse_chord("Enter").event()
	held.echo = true
	root.push_input(held)
	check(submitted.is_empty() and search.running() and field.text == "dra", "with nothing found Enter sends nothing, held down neither")
	search.cancel()
	check(field.text == "dra" and field.caret_column == 1 and not search.running(), "cancelled, the field is as it was, the caret too")
	field.clear()
	check(ReverseSearch.press(field), "it starts in an empty field")
	await type("kill")
	check(field.text == "kill" and search.search.chosen() == "kill orc" and search.heading.text == "Search: 1 of 2", "typed letters search: '%s' %s" % [field.text, search.heading.text])
	check(search.rows[0].text == "kill orc" and search.rows[1].text == "Kill troll" and not search.rows[2].visible
		and search.rows[0].global_position.y > search.rows[1].global_position.y, "the matches stand newest nearest the field")
	check(search.get_global_rect().end.y <= field.get_global_rect().position.y, "over the field: %s, %s" % [search.get_global_rect(), field.get_global_rect()])
	ReverseSearch.press(field)
	check(search.search.chosen() == "Kill troll", "the key again goes to an older one")
	await key("Down")
	check(search.search.chosen() == "kill orc", "Down to a newer one")
	var repeated: InputEventKey = InputBindings.parse_chord("Down").event()
	repeated.echo = true
	root.push_input(repeated)
	check(search.running() and search.search.chosen() == "kill orc", "a held Down stops at the newest")
	await key("Down")
	check(not search.running() and field.text == "kill", "and Down past the newest leaves, what was typed still there: '%s'" % field.text)
	ReverseSearch.press(field)
	await key("Up")
	await key("Enter")
	check(submitted == ["Kill troll"] and took == [3] and not search.running(), "Enter submits the chosen line once, by the field's own signal: %s %s" % [submitted, took])
	field.clear()
	ReverseSearch.press(field)
	await type("kill")
	var letter: InputEventKey = InputBindings.parse_chord("Space").event()
	letter.unicode = " ".unicode_at(0)
	root.push_input(letter)
	letter = InputBindings.parse_chord("T").event()
	letter.unicode = "t".unicode_at(0)
	root.push_input(letter)
	await key("Enter")
	check(submitted == ["Kill troll", "Kill troll"], "a letter and Enter in one frame send what fits the letter too: %s" % [submitted])
	submitted.pop_back()
	field.clear()
	ReverseSearch.press(field)
	await type("hel")
	await key("Right")
	check(field.text == "say hello" and field.caret_column == 9 and submitted.size() == 1 and not search.running(), "Right at the end takes it to change, nothing submitted: '%s'" % field.text)
	field.clear()
	ReverseSearch.press(field)
	search.rows[2].pressed.emit()
	check(field.text == "kill orc" and submitted.size() == 1, "so does a click on a row: '%s'" % field.text)
	field.clear()
	ReverseSearch.press(field)
	await type("say")
	check(ReverseSearch.accept(field) and field.text == "say hello" and not ReverseSearch.accept(field) and not ReverseSearch.accept(other),
		"Tab's Complete takes it in any field, and is left alone where no search runs: '%s'" % field.text)
	field.text = "typed"
	ReverseSearch.press(field)
	field.position.x += 60
	await settle(2)
	check(is_equal_approx(search.get_global_rect().position.x, field.get_global_rect().position.x), "the matches follow the field when it moves")
	other.edit()
	await settle(1)
	check(not search.running() and field.text == "typed", "leaving the field gives back what was typed: '%s'" % field.text)
	field.secret = true
	check(not ReverseSearch.press(field), "a hidden field never searches")
	field.secret = false
	given[0] = PackedStringArray(["kill orc", "say kill orc", "kill orc"])
	field.text = "kill orc"
	check(search.start_matching() and search.search.chosen() == "say kill orc", "started by what is typed it passes over that very line: '%s'" % search.search.chosen())
	search.cancel()
	field.text = "say kill orc"
	check(not search.start_matching() and not search.running() and field.text == "say kill orc", "and does not start where nothing else fits")
	given[0] = PackedStringArray()
	check(not ReverseSearch.press(field), "nor one with no lines")
	var many: PackedStringArray = []
	for at: int in 20:
		many.append("line %d" % at)
	given[0] = many
	field.clear()
	ReverseSearch.press(field)
	for press: int in 9:
		ReverseSearch.press(field)
	check(search.search.chosen() == "line 10" and search.rows.any(func(row: Button) -> bool: return row.visible and row.text == "line 10"), "a long list follows the chosen line")
	field.position.y = 2
	search.cancel()
	ReverseSearch.press(field)
	check(search.get_global_rect().position.y >= field.get_global_rect().end.y, "under a field at the top of the window")
	layer.queue_free()
	await settle(1)

func on_the_command_line() -> void:
	var keys: InputBindings = InputBindings.as_shipped()
	check(keys.command_for(InputBindings.TEXT, InputBindings.parse_chord("Ctrl+R").event()) == "#edit search", "Ctrl+R searches in a text field as shipped")
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var console := ConsolePanel.new()
	layer.add_child(console)
	console.position = Vector2(50, 300)
	await settle(2)
	var out: Array[String] = []
	console.command_submitted.connect(func(text: String) -> void: out.append(text))
	for line: String in SENT:
		console.submit(line)
	out.clear()
	console.input.edit()
	console.input.text = "kill"
	console.edit_command("earlier")
	check(console.search.running() and console.search.search.chosen() == "kill orc" and console.input.text == "kill",
		"Up with something typed searches for it, the newest first: '%s'" % console.search.search.chosen())
	console.edit_command("earlier")
	check(console.search.search.chosen() == "Kill troll", "Up again goes to an older one: '%s'" % console.search.search.chosen())
	console.edit_command("later")
	console.edit_command("later")
	check(not console.search.running() and console.input.text == "kill", "Down past the newest leaves the search: '%s'" % console.input.text)
	console.input.clear()
	console.edit_command("earlier")
	check(not console.search.running() and console.input.text == "rest", "Up on an empty line brings the last line sent, as before: '%s'" % console.input.text)
	console.edit_command("earlier")
	check(not console.search.running() and console.input.text == "say hello", "and on through all of them: '%s'" % console.input.text)
	console.input.text = "xyzzy"
	console.edit_command("earlier")
	check(not console.search.running() and console.input.text == "rest", "as it does where nothing matches: '%s'" % console.input.text)
	console.input.text = "Kill troll"
	console.edit_command("earlier")
	check(not console.search.running() and console.input.text == "rest", "and on a line that only finds itself: '%s'" % console.input.text)
	console.input.text = "half a li"
	ReverseSearch.press(console.input)
	check(console.search.running(), "the command line has one")
	console.edit_command("clear")
	await settle(1)
	check(console.search.search.found.size() == 6, "clearing the line asks for everything: %d" % console.search.search.found.size())
	console.edit_command("earlier")
	check(console.search.search.chosen() == "say hello" and console.input.text.is_empty(), "Up steps through the matches, not the history: '%s'" % console.input.text)
	console.edit_command("later")
	check(console.search.search.chosen() == "rest", "and Down back")
	await type("troll")
	check(ReverseSearch.accept(console.input) and console.input.text == "Kill troll" and out.is_empty() and not console.search.running(), "Tab takes the line to change: '%s'" % console.input.text)
	console.input.clear()
	ReverseSearch.press(console.input)
	await type("orc")
	await key("Enter")
	check(out == ["kill orc"] and console.input.text.is_empty() and console.history_of("main")[-1] == "kill orc", "Enter sends it and it is the newest line sent: %s" % [out])
	console.input.text = "half"
	ReverseSearch.press(console.input)
	console.show_channel("log")
	check(console.search.running(), "the Log and the Transcript share their lines: the search goes on")
	console.show_channel("comms")
	check(not console.search.running() and console.input.text == "half", "a tab with lines of its own ends it: '%s'" % console.input.text)
	console.show_channel("main")
	ReverseSearch.press(console.input)
	check(DialogStack.top(self) == console.search and DialogStack.close_top(self) and console.input.text == "half" and console.input.is_editing(),
		"Escape's Close dialog ends the search and gives the line back, still typing: '%s'" % console.input.text)
	ReverseSearch.press(console.input)
	console.set_secret(true)
	check(not console.search.running() and not ReverseSearch.press(console.input), "MUME hiding echo ends it, and a pass phrase is never searched with")
	console.set_secret(false)
	ReverseSearch.press(console.input)
	console.propose("tell Bob ")
	check(not console.search.running() and console.input.text == "tell Bob ", "a line put there by a card stands: '%s'" % console.input.text)
	layer.queue_free()
	await settle(1)
