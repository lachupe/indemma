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
	console.write("Ok.\n")
	lines = lines_of(console)
	check(lines.size() == 3 and lines[1] == "> tell group on my way" and lines[2] == "Ok.", "a group tell is answered by Ok.: the words stand once, by the echo: %s" % [lines])

	console.echo("> t kwarin Hello again")
	console.write("You tell Kwarin 'Hello again'\n")
	check(lines_of(console).size() == 4, "an abbreviated command and the capital of the name make no difference")

	console.echo("> tell Nobody hi")
	console.write("Nobody is not here.\n")
	lines = lines_of(console)
	check(lines.size() == 6 and lines[4] == "> tell Nobody hi" and lines[5] == "Nobody is not here.", "a refused tell still shows what was typed: %s" % [lines])

	console.echo("> tell Kwarin late")
	console.write("A rat arrives.\n")
	console.write("You tell Kwarin 'late'\n")
	check(lines_of(console).size() == 9, "a reply that does not follow its echo directly does not take another line's place")

	console.echo("> say hello")
	console.write("You say 'hello'\n")
	check(lines_of(console).size() == 11, "other commands keep their echo")

	console.echo("> tell Kwarin you tell Kwarin 'x'")
	console.write("You tell Kwarin 'different'\n")
	check(lines_of(console).size() == 13, "a reply with another body is not taken for the answer")

	console.echo("> tell Kwarin x")
	console.write("You tell Kwarin 'x'\n")
	check(lines_of(console).size() == 14, "a short body of the right name still folds")
	console.echo("> say :)")
	console.write("You tell Kwarin ':)'\n")
	lines = lines_of(console)
	check(lines.size() == 15 and lines[14] == "You tell Kwarin ':)'" and lines[13] == "> say :)", "a short body does not take an echo that is not a tell: %s" % [lines])
	console.echo("> tell Gimli :)")
	console.write("You tell Kwarin ':)'\n")
	check(lines_of(console).size() == 17, "nor a tell to another name")

	console.echo("> tell kwarin Accent")
	console.write("You tell Kwar\u00edn 'Accent'\n")
	lines = lines_of(console)
	check(lines.size() == 18 and lines[17] == "You tell Kwar\u00edn 'Accent'", "an accent in the name makes no difference: %s" % [lines])

	console.render()
	var before: int = lines_of(console).size()
	console.echo("> tell Kwarin first")
	console.echo("> tell Gimli second")
	console.render()
	console.write("You tell Kwarin 'first'\n")
	console.write("You tell Gimli 'second'\n")
	lines = lines_of(console)
	check(lines.size() == before + 2 and lines[before] == "You tell Kwarin 'first'" and lines[before + 1] == "You tell Gimli 'second'", "two quick tells stand once each, in order: %s" % [lines.slice(before)])
	check(console.store_of("main").kinds[before] == "mud" and console.store_of("main").kinds[before + 1] == "mud", "both are the game's lines")

	console.echo("> tell Kwarin one")
	console.echo("> tell Gimli two")
	console.write("You tell Gimli 'two'\n")
	console.write("You tell Kwarin 'one'\n")
	lines = lines_of(console)
	check(lines.size() == before + 4 and lines[before + 2] == "You tell Kwarin 'one'" and lines[before + 3] == "You tell Gimli 'two'", "answers in the other order each take their own echo: %s" % [lines.slice(before + 2)])

	var log_lines: int = console.store_of("log").size()
	console.echo("> tell Kwarin hi")
	console.write("You tell Kwarin 'hi'\n")
	check(console.store_of("log").size() == log_lines, "the Log keeps its own lines")

	console.render()
	var label: RichTextLabel = console._views["main"].label
	var expected: PackedStringArray = lines_of(console)
	check(label.get_parsed_text().split("\n") == expected, "the drawn Transcript follows a replaced earlier line")
	if failed:
		print("tell echo smoke FAILED")
		end_test(1)
		return
	print("tell echo smoke OK")
	end_test(0)
