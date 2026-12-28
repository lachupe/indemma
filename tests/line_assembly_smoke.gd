# tier: fast
extends "res://tests/test_support.gd"

# Every line starts clean (FIX.215; docs/tasks/play-readiness/spec.md, Lines). Synthetic: a ConsolePanel fed chunks
# by hand, as MumeLink.terminal_output gives them, and LineFates.clean on its own. No map, no MUME, no MMapper.
#   - a prompt chunk with a go-ahead ends its line in Main, whether or not MMapper's inserted "\n" chunk follows;
#     when it follows, no blank line is written;
#   - a twiddler (a go-ahead chunk ending in a backspace) ends no line;
#   - without a go-ahead, a prompt stays the line in progress, as before;
#   - a prompt glued to the front of a line (no go-ahead came) is taken off before the Line rules read it, and lines
#     that only look like prompts in part are left alone.
#
#   ./run.sh --headless --script tests/line_assembly_smoke.gd        (no map)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame
	var prompt: String = "o HP:Fine Mana:Burst>"

	# Prompt + GA, then text with no newline in front (MMapper's "\n" did not come).
	console.write("You are hungry.\n")
	console.write(prompt, true)
	check(console._pending.is_empty() and console.all_lines()[-1] == prompt, "a go-ahead ends the prompt's line")
	console.write("You flee head over heels.\n")
	check(console.all_lines()[-1] == "You flee head over heels.", "the text after the prompt starts a line of its own")
	check(console.all_lines()[-2] == prompt, "and the prompt keeps its own line")

	# Prompt + GA, MMapper's inserted "\n" chunk, then the text: the same lines, no blank one.
	var before: int = console.all_lines().size()
	console.write(prompt, true)
	console.write("\n")
	console.write("A large rat arrives from the north.\n")
	check(console.all_lines().size() == before + 2, "MMapper's inserted newline after a go-ahead adds no blank line: %d lines" % (console.all_lines().size() - before))
	check(console.all_lines()[-1] == "A large rat arrives from the north.", "and the text is its own line")
	# MUME's own newline after the prompt ("\r\n" first in the chunk): the same.
	before = console.all_lines().size()
	console.write(prompt, true)
	console.write("\r\nThe rat leaves south.\n")
	check(console.all_lines().size() == before + 2 and console.all_lines()[-1] == "The rat leaves south.", "MUME's own newline after a go-ahead adds no blank line")
	# A blank line MUME means (two newlines) is still written once.
	before = console.all_lines().size()
	console.write(prompt, true)
	console.write("\n\nAfter a blank line.\n")
	check(console.all_lines().size() == before + 3 and console.all_lines()[-2].is_empty(), "a blank line MUME sent after the prompt stays")

	# A twiddler ends no line.
	before = console.all_lines().size()
	console.write("|" + char(8), true)
	check(console.all_lines().size() == before, "a twiddler ends no line")
	check(console._pending.is_empty(), "a twiddler leaves no pending spinner character")
	console.write("\n")

	var bs: String = char(8)
	var esc: String = "\u001b"
	before = console.all_lines().size()
	for frame: String in ["-", "\\", "|", "/", "-", "\\", "|", "/"]:
		console.write(frame + bs, true)
	check(console.all_lines().size() == before and console._pending.is_empty(), "casting spinner ticks commit no line and accumulate nothing")
	console.write("\n")
	check(not console.all_lines()[-1].contains(bs) and console.all_lines()[-1].is_empty(), "casting spinner leaves no backspace or spinner characters")

	for frame: String in ["-", "\\", "|", "/"]:
		console.write(esc + "[32m" + frame + bs + esc + "[0m", true)
	check(console._pending.is_empty(), "coloured casting spinner leaves no empty bbcode tags")
	console.write("\n")

	console.write("-")
	console.write(bs, true)
	check(console._pending.is_empty(), "cross-chunk backspace erases previous character")

	console.write("abc" + bs + "d\n")
	check(console.all_lines()[-1] == "abd" and not console.all_lines()[-1].contains(bs), "plain backspace erases preceding character")

	console.write(esc + "[32mabc" + bs + "d" + esc + "[0m\n")
	var coloured_bs: String = console.all_lines()[-1]
	check(ConsolePanel.strip_bbcode(coloured_bs) == "abd" and not coloured_bs.contains(bs), "coloured backspace preserves valid bbcode: %s" % coloured_bs)

	console.write("ab[" + bs + "d\n")
	check(console.all_lines()[-1] == "abd" and not console.all_lines()[-1].contains("[lb]") and not console.all_lines()[-1].contains(bs),
		"backspace erases escaped bracket token cleanly: %s" % console.all_lines()[-1])

	console.write(esc + "[32ma[2]" + bs + bs + bs + "d" + esc + "[0m\n")
	var bracket_bs: String = console.all_lines()[-1]
	check(ConsolePanel.strip_bbcode(bracket_bs) == "ad" and not bracket_bs.contains(bs), "backspace erases literal closing bracket and escaped open bracket: %s" % bracket_bs)

	console.write(bs + bs + "lead\n")
	check(console.all_lines()[-1] == "lead" and not console.all_lines()[-1].contains(bs), "leading backspaces on empty line are ignored")

	# Without a go-ahead the prompt is the line in progress, as before (text MUME sent with no go-ahead).
	before = console.all_lines().size()
	console.write("HP:Fine> ")
	check(console._pending == "HP:Fine> " and console.all_lines().size() == before, "a prompt without a go-ahead is held as the line in progress")
	console.write("look\n")
	check(console.all_lines()[-1] == "HP:Fine> look", "and continued into the next text")

	# An echo after a go-ahead ends the prompt's line as before; the leading newline after it is MUME's, kept.
	console.write(prompt, true)
	console.echo("> flee")
	before = console.all_lines().size()
	console.write("\nYou flee.\n")
	check(console.all_lines().size() == before + 2, "after an echo the next text is written as it always was")

	# Glued prompts, taken off before the Line rules.
	var fates := LineFates.new()
	check(fates.available(), "the line engine is built (tools/build_native.sh --only=mumecore_godot)")
	check(fates.clean("![ CW HP:Hurt Mana:Warm *X*:Fine>No way! You are fighting for your life!") == "No way! You are fighting for your life!",
		"a glued prompt with status words is taken off")
	check(fates.clean("o>You flee head over heels.") == "You flee head over heels.", "a bare glued prompt is taken off")
	check(fates.clean("*#>o HP:Fine>A rat arrives.") == "A rat arrives.", "several glued prompts all go")
	check(fates.clean("  You are hungry.\r") == "You are hungry.", "blanks and a carriage return at either end go")
	check(fates.clean("*Lummó the Dwarf* panics, and attempts to flee.") == "*Lummó the Dwarf* panics, and attempts to flee.",
		"a name in stars is no prompt")
	check(fates.clean("orc > elf") == "orc > elf", "a word beginning with o is no prompt")
	check(fates.clean(prompt) == prompt, "a line that is only a prompt is left as it is")
	check(fates.clean("Somebody says 'a > b'") == "Somebody says 'a > b'", "a > inside a line is no prompt")
	console.queue_free()
	end_test(1 if failed else 0)
