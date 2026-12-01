# tier: fast
extends "res://tests/test_support.gd"

# Two-key combos (FEAT.45), written "Shift+W+E": Shift held, both keys pressed, the Command runs once both are up.
#   - pure (KeyCombos, InputBindings): the input is parsed and shown; a combo fires once whichever key is let go first;
#     a Shift+key that starts a combo and is let go alone gives its own binding back; a key that starts none, and the
#     plain letter, are not held; a third key that makes no combo goes on as usual;
#   - in the explorer, with no map (a link that records what would be sent): `#bind Shift+W+E=...` fires once, Shift+W
#     alone still runs its single binding, plain W walks on its press, before any release; the combo is shown among the
#     bindings and kept in the Core profile's file.
#
#   ./run.sh --headless --script tests/key_combos_smoke.gd

var ROOT: String = "user://key_combos_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

static func down(chord: String) -> InputEventKey:
	return InputBindings.parse_chord(chord).event()

static func up(chord: String) -> InputEventKey:
	var made: InputEventKey = InputBindings.parse_chord(chord).event()
	made.pressed = false
	return made

func pure() -> void:
	var spec: InputBindings.Spec = InputBindings.parse("shift+w+e")
	check(InputBindings.is_combo(spec) and spec.text == "Shift+W+E" and spec.combo == [KEY_W, KEY_E], "Shift+W+E is a combo, written back as given: %s" % (spec.text if spec != null else "null"))
	check(InputBindings.parse("W+E") == null and InputBindings.parse("Shift+W+W") == null and InputBindings.parse("Shift+W+E+D") == null,
		"a combo needs Shift and exactly two different keys")
	check(InputBindings.parse("Ctrl+Shift+Keypad 8") != null and not InputBindings.is_combo(InputBindings.parse("Ctrl+Shift+Keypad 8")),
		"a chord with two modifiers is still a chord")
	check(InputBindings.key_of("Shift+W+E") == "play|Shift+W+E", "its key in a profile")
	var combos := KeyCombos.new()
	combos.set_bindings({"play|Shift+W+E": "we", "play|Shift+W+S": "ws", "play|Shift+X": "x", "dialog|Shift+A+B": "nope"})
	check(combos.combos.size() == 2, "the play combos are taken, nothing else: %d" % combos.combos.size())
	# W then E, W let go first.
	check(combos.press(down("Shift+W")) and combos.press(down("Shift+E")), "both keys of a combo are taken on press")
	check(combos.release(up("W")).is_empty(), "nothing yet while one is still down")
	var done: Dictionary = combos.release(up("E"))
	check(done.get("command") == "we" and not combos.waiting(), "both up: the combo, once: %s" % [done])
	check(combos.release(up("E")).is_empty(), "and nothing after")
	# E first, then W; E let go last.
	combos.press(down("Shift+E"))
	combos.press(down("Shift+W"))
	combos.release(up("W"))
	check(combos.release(up("E")).get("command") == "we", "the order does not matter")
	# Shift+W alone.
	check(combos.press(down("Shift+W")), "Shift+W, which starts combos, waits")
	check(combos.press(down("Shift+W").duplicate()) == true and combos.waiting(), "a lost release starts the wait again")
	var echo: InputEventKey = down("Shift+W")
	echo.echo = true
	check(combos.press(echo), "its repeats are swallowed")
	done = combos.release(up("W"))
	check(done.has("single") and (done["single"] as InputEventKey).keycode == KEY_W and (done["single"] as InputEventKey).shift_pressed,
		"let go alone: its own binding is asked for: %s" % [done])
	# Keys that start nothing.
	check(not combos.press(down("W")) and not combos.press(down("Shift+X")) and not combos.press(down("E")) and not combos.waiting(),
		"plain W, Shift+X and plain E act on press")
	combos.press(down("Shift+W"))
	check(not combos.press(down("Shift+X")), "a key that makes no combo with the waiting one goes on as usual")
	check(combos.release(up("X")).is_empty() and combos.release(up("W")).has("single"), "and the waiting one still gives its own")

func run() -> void:
	pure()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.main_menu.load_key_layers()
	app.console.input.release_focus()
	app.get_viewport().gui_release_focus()
	await settle()

	app.console.submit("#bind Shift+W=say single")
	app.console.submit("#bind Shift+W+E=say combo")
	await settle()
	check(app.commands.combos.combos.size() == 1, "the combo is in effect")
	check(FileAccess.get_file_as_string(ROOT.path_join("bindings.txt")).contains("#bind Shift+W+E=say combo"), "and kept in the Core profile's bindings.txt")
	check(app.commands.engine.effective_bindings().has("play|Shift+W+E"), "and listed among the bindings (the Keys and aliases window)")

	link.sent.clear()
	Input.parse_input_event(down("Shift+W"))
	await settle(2)
	Input.parse_input_event(down("Shift+E"))
	await settle(2)
	check(link.sent.is_empty(), "nothing goes while the keys are down: %s" % [link.sent])
	Input.parse_input_event(up("W"))
	await settle(2)
	Input.parse_input_event(up("E"))
	await settle(2)
	check(link.sent == ["say combo"], "Shift+W+E pressed and released: the combo, once: %s" % [link.sent])

	link.sent.clear()
	Input.parse_input_event(down("Shift+W"))
	await settle(2)
	Input.parse_input_event(up("W"))
	await settle(2)
	check(link.sent == ["say single"], "Shift+W alone still runs its own binding: %s" % [link.sent])

	link.sent.clear()
	Input.parse_input_event(down("W"))
	await settle(2)
	check(not app.commands.combos.waiting(), "plain W is not held back by the combo")
	var walked: Array[String] = link.sent.duplicate()
	Input.parse_input_event(up("W"))
	await settle(2)
	check(not walked.is_empty(), "and its binding runs on the press, before any release: %s" % [walked])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: two-key combos fire once on release, Shift+letter alone keeps its binding, W walks at once")
	end_test(1 if failed else 0)
