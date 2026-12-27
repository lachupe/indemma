# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func lines_of(console: ConsolePanel) -> PackedStringArray:
	var plain := PackedStringArray()
	for line: String in console.all_lines():
		plain.append(ConsolePanel.strip_bbcode(line))
	return plain

func run() -> void:
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame
	console.echo("> tell Kwarin hello there")
	console.write("You tell Kwarin 'hello there'\n")
	var lines: PackedStringArray = lines_of(console)
	check(lines.size() == 1 and lines[0] == "You tell Kwarin 'hello there'", "a sent tell stands once in the Transcript: %s" % [lines])
	check(console.store_of("main").kinds[0] == "mud", "and it is the game's line")

	console.echo("> tell group on my way")
	console.write("You tell the group 'on my way'\n")
	lines = lines_of(console)
	check(lines.size() == 2 and lines[1] == "You tell the group 'on my way'", "the same for the group: %s" % [lines])

	console.echo("> t kwarin Hello again")
	console.write("You tell Kwarin 'Hello again'\n")
	check(lines_of(console).size() == 3, "an abbreviated command and the capital of the name make no difference")

	console.echo("> tell Nobody hi")
	console.write("Nobody is not here.\n")
	lines = lines_of(console)
	check(lines.size() == 5 and lines[3] == "> tell Nobody hi" and lines[4] == "Nobody is not here.", "a refused tell still shows what was typed: %s" % [lines])

	console.echo("> tell Kwarin late")
	console.write("A rat arrives.\n")
	console.write("You tell Kwarin 'late'\n")
	check(lines_of(console).size() == 8, "a reply that does not follow its echo directly does not take another line's place")

	console.echo("> say hello")
	console.write("You say 'hello'\n")
	check(lines_of(console).size() == 10, "other commands keep their echo")

	console.echo("> tell Kwarin you tell Kwarin 'x'")
	console.write("You tell Kwarin 'different'\n")
	check(lines_of(console).size() == 12, "a reply with another body is not taken for the answer")

	var log_lines: int = console.store_of("log").size()
	console.echo("> tell Kwarin hi")
	console.write("You tell Kwarin 'hi'\n")
	check(console.store_of("log").size() == log_lines, "the Log keeps its own lines")

	if failed:
		print("tell echo smoke FAILED")
		end_test(1)
		return
	print("tell echo smoke OK")
	end_test(0)
