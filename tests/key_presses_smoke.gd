# tier: fast
extends "res://tests/test_support.gd"

# When a key's command runs (FEAT.478, KeyPresses and HeldKeys; replaces key_combos_smoke). The user's rule: a key fires
# on press, unless a bound combo names it; then on release if held alone, and the combo as the first of its keys is let go (FEAT.901). Held here:
#   - pure: the language (press:, release:, hold:, A+B with any modifiers; #list and #cycle parse), one press slot
#     per key; the three rules (a key no combo names runs on press, a member waits, two held together run their
#     combo, a member another key was pressed over runs nothing); repeats never run; every press gets exactly one
#     release: its key up, a modifier of its chord up, cancel();
#   - in the game, with no map (a link that records what would be sent): `#bind W+E=...` makes W run on release and
#     W+E fire once; a `release:` binding's release comes exactly once when the window loses the keyboard, when a text
#     field or a dialog takes it, and when the link goes down, and never again at the real key up.
#
#   ./run.sh --headless --script tests/key_presses_smoke.gd

var ROOT: String = "user://key_presses_smoke-%d" % OS.get_process_id()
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
	# A key let go no longer carries its own modifier flag; the others still held keep theirs.
	return made

static func echo(chord: String) -> InputEventKey:
	var made: InputEventKey = down(chord)
	made.echo = true
	return made

## The commands of what KeyPresses says to run.
static func commands_of(runs: Variant) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in (runs["run"] if runs is Dictionary else runs):
		out.append(str(entry["command"]))
	return out

func language() -> void:
	var spec: InputBindings.Spec = InputBindings.parse("w+e")
	check(InputBindings.is_combo(spec) and spec.text == "W+E" and spec.combo == [KEY_W, KEY_E], "W+E is a combo without Shift: %s" % (spec.text if spec != null else "null"))
	spec = InputBindings.parse("shift+w+e")
	check(InputBindings.is_combo(spec) and spec.text == "Shift+W+E" and spec.shift, "Shift+W+E is one of its own")
	check(InputBindings.parse("W+W") == null and InputBindings.parse("Shift+W+E+D") == null and InputBindings.parse("Keypad 8+W") == null,
		"a combo is exactly two different keys off the pad")
	check(InputBindings.parse("Ctrl+Shift+Keypad 8") != null and not InputBindings.is_combo(InputBindings.parse("Ctrl+Shift+Keypad 8")),
		"a chord with two modifiers is still a chord")
	for written: String in ["press:F1", "release:Alt", "hold:Space", "hold:Ctrl+T"]:
		var parsed: InputBindings.Spec = InputBindings.parse(written)
		check(parsed != null and parsed.event == written.get_slice(":", 0) and parsed.text == written,
			"%s carries its event word: %s" % [written, parsed.text if parsed != null else "null"])
	check(InputBindings.parse("press:W+E") == null and InputBindings.parse("hold:Left on mob") == null and InputBindings.parse("sometimes:F1") == null,
		"an event word is a key's alone, and one of press, release, hold")
	check(InputBindings.key_of("release:Alt") == "play|release:Alt" and InputBindings.key_of("dialog:hold:Escape") == "dialog|hold:Escape"
		and InputBindings.key_of("W+E") == "play|W+E", "the keys a profile keeps them under")
	# A bare modifier matches its own press (which carries its flag) and its release.
	var alt: InputBindings.Chord = InputBindings.parse_chord("Alt")
	var alt_up: InputEventKey = up("Alt")
	alt_up.alt_pressed = false
	var alt_down: InputEventKey = down("Alt")
	alt_down.alt_pressed = true
	check(alt != null and alt.matches(alt_down) and alt.matches(alt_up), "Alt alone is a key: its press and its release")
	# A modifier is named in the files' words on every system, whatever Godot calls it there (FIX.912: on macOS Alt is
	# "Option" to Godot, so a bare `Alt` was no key and the shipped bindings lost the peeks and the ghost's way home).
	for code: Key in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
		var named: String = InputBindings.key_name(code)
		check(InputBindings.keycode_named(named) == code and InputBindings.parse(named) != null
			and InputBindings.parse(named).text == named and InputBindings.parse("release:" + named) != null,
			"%s alone is a key under its own name, and its release" % named)
	check(InputBindings.parse("Option+Keypad 8") != null and InputBindings.parse("Option+Keypad 8").text == InputBindings.parse("Alt+Keypad 8").text
		and InputBindings.parse("Command+T") != null and InputBindings.parse("Command+T").text == "Meta+T"
		and InputBindings.parse("Option") != null and InputBindings.parse("Option").text == "Alt",
		"the system's own words for a modifier are read as the files' (Option is Alt, Command is Meta)")
	# Every line of every shipped profile file is taken: no binding, alias or button the game ships is refused.
	for path: String in shipped_profile_files(ConfigTree.SYSTEM) + shipped_profile_files(ConfigTree.TEMPLATES):
		var shipped := InputProfile.new()
		var refused: PackedStringArray = shipped.read_text(FileAccess.get_file_as_string(path), path.get_file())
		check(refused.is_empty(), "%s: every line is taken: %s" % [path, refused])
	# #list and #cycle lines parse (slice 2 gives them their use).
	var file := InputProfile.new()
	var errors: PackedStringArray = file.read_text("#list view=world, log, transcript\n#bind Ctrl+T=#cycle view\n#bind hold:Alt=#hints\n#bind release:Alt=#ghost home\n", "test")
	check(errors.is_empty() and file.lists.get("view") == "world, log, transcript" and file.bindings.has("play|hold:Alt")
		and file.bindings.has("play|release:Alt"), "#list, #cycle and the event words are read without error: %s" % [errors])
	check(file.text_of("bindings").contains("#list view=world, log, transcript") and file.text_of("bindings").contains("#bind hold:Alt=#hints"),
		"and written back as given")
	# One press slot a key: `press:W` over a lower layer's `W` takes it; a release slot stands beside it.
	var lower := InputProfile.new()
	lower.read_text("#bind W=north\n#bind release:W=say up\n")
	var upper := InputProfile.new()
	upper.read_text("#bind press:W=south\n")
	var resolver := InputBindings.new()
	resolver.lay_one(lower)
	resolver.lay_one(upper)
	check(resolver.press_binding(InputBindings.PLAY, down("W")) == {"command": "south", "when": "press"}
		and resolver.release_command(InputBindings.PLAY, down("W")) == "say up" and resolver.command_for(InputBindings.PLAY, down("W")) == "south",
		"press:W takes W's press slot; its release slot stays: %s" % [resolver.press_binding(InputBindings.PLAY, down("W"))])

## The profile files the game ships (.txt under data/config, the include files and templates among them).
func shipped_profile_files(folder: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(shipped_profile_files(folder.path_join(sub)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "txt":
			found.append(folder.path_join(file))
	return found

## The resolver of the pure checks: W, E, D, Q, A walk, two combos, the event words.
func resolver_of(lines: String) -> InputBindings:
	var layer := InputProfile.new()
	var errors: PackedStringArray = layer.read_text(lines, "pure")
	check(errors.is_empty(), "the pure bindings read: %s" % [errors])
	var resolver := InputBindings.new()
	resolver.lay_one(layer)
	return resolver

func rules() -> void:
	var presses := KeyPresses.new(resolver_of("\n".join([
		"#bind W=north", "#bind E=up", "#bind D=east", "#bind Q=down", "#bind A=west", "#bind Shift+W=sneak north",
		"#bind W+E=wield pounding", "#bind Q+A=qa", "#bind press:F1=cast 1", "#bind hold:Space=#aim flee",
		"#bind release:Alt=#ghost home", "#bind hold:Alt+W=#ghost forward", "#bind dialog:Escape=#dismiss",
		"#bind Alt+1=#quick 1", "#bind Ctrl+R+Y=ry"])))
	var play: String = InputBindings.PLAY
	# Rule 1: a key no combo names runs on press.
	var pressed: Dictionary = presses.press(down("D"), play)
	check((pressed["taken"] == true) and commands_of(pressed) == ["east"], "D, in no combo, runs on press: %s" % [commands_of(pressed)])
	check(commands_of(presses.release(up("D"))).is_empty(), "and nothing on its release")
	check(commands_of(presses.press(down("Shift+W"), play)) == ["sneak north"] and commands_of(presses.release(up("W"))).is_empty(),
		"Shift+W is its own chord, in no combo: on press")
	check(commands_of(presses.press(down("F1"), play)) == ["cast 1"], "press:F1 on press")
	presses.release(up("F1"))
	# Rule 2: a member waits for its release.
	pressed = presses.press(down("W"), play)
	check((pressed["taken"] == true) and commands_of(pressed).is_empty(), "W, named by W+E, waits: %s" % [commands_of(pressed)])
	check(commands_of(presses.release(up("W"))) == ["north"], "and walks when let go")
	# A bound set: the combo, once, in either order.
	presses.press(down("W"), play)
	check(commands_of(presses.press(down("E"), play)).is_empty(), "W then E: nothing while down")
	check(commands_of(presses.release(up("E"))) == ["wield pounding"], "E let go with W held: the combo")
	presses.press(down("E"), play)
	check(commands_of(presses.release(up("E"))) == ["wield pounding"], "E tapped again with W still held: the combo again")
	check(commands_of(presses.release(up("W"))).is_empty(), "W let go after: nothing, the combo has run")
	presses.press(down("W"), play)
	check(commands_of(presses.release(up("W"))) == ["north"], "W alone afterwards walks as before")
	presses.press(down("W"), play)
	presses.press(down("E"), play)
	check(commands_of(presses.release(up("W"))) == ["wield pounding"], "W let go first: the combo")
	check(commands_of(presses.release(up("E"))).is_empty(), "and E nothing of its own")
	presses.press(down("Q"), play)
	check(commands_of(presses.press(down("W"), play)) == ["down"], "W pressed over Q, not its combo's other key: Q runs at once")
	check(commands_of(presses.release(up("Q"))).is_empty(), "Q let go: nothing more")
	check(commands_of(presses.release(up("W"))) == ["north"], "W, nothing pressed over it: its own")
	presses.press(down("W"), play)
	check(commands_of(presses.press(down("D"), play)) == ["north", "east"], "D while W waits: W first, then D, in the order pressed")
	presses.release(up("D"))
	check(commands_of(presses.release(up("W"))).is_empty(), "and W nothing more when let go")
	presses.press(down("W"), play)
	check(commands_of(presses.press(down("X"), play)) == ["north"], "an unbound key pressed over W sends W too")
	check(commands_of(presses.release(up("W"))).is_empty(), "once")
	presses.release(up("X"))
	presses.press(down("W"), play)
	presses.press(down("E"), play)
	check(commands_of(presses.press(down("D"), play)) == ["east"], "D pressed over W and E held together: D alone, the pair still makes its combo")
	check(commands_of(presses.release(up("E"))) == ["wield pounding"], "and E let go runs the combo")
	presses.release(up("D"))
	check(commands_of(presses.release(up("W"))).is_empty(), "and W nothing more")
	var sent: Array[String] = []
	for key: String in ["W", "A", "W", "D", "W"]:
		sent.append_array(commands_of(presses.press(down(key), play)))
	for key: String in ["W", "A", "D"]:
		sent.append_array(commands_of(presses.release(up(key))))
	check(sent.count("north") >= 2 and sent.has("west") and sent.has("east"), "keys rolled over each other lose no step: %s" % [sent])
	# A chord in no combo runs on every press while its modifier stays down.
	var alt: InputEventKey = down("Alt")
	alt.alt_pressed = true
	presses.press(alt, play)
	for tap: int in 3:
		check(commands_of(presses.press(down("Alt+1"), play)) == ["#quick 1"], "Alt held, 1 tapped: on press, tap %d" % (tap + 1))
		check(commands_of(presses.release(up("Alt+1"))).is_empty(), "and nothing on its release")
	presses.release(up("Alt"))
	# Three keys, two combos: each combo as its own key is let go. A `press:` key still joins its combo. A cut-off gives none.
	var more := KeyPresses.new(resolver_of("#bind W=north\n#bind press:E=up\n#bind D=east\n#bind W+E=we\n#bind W+D=wd"))
	more.press(down("W"), play)
	check(commands_of(more.press(down("E"), play)) == ["up"], "press:E runs on press though W+E names it")
	more.press(down("D"), play)
	check(commands_of(more.release(up("E"))) == ["we"] and commands_of(more.release(up("D"))) == ["wd"]
		and commands_of(more.release(up("W"))).is_empty(), "W held, E and D let go: both combos, and W nothing")
	more.press(down("W"), play)
	more.press(down("E"), play)
	check(commands_of(more.cancel()).is_empty() and commands_of(more.release(up("E"))).is_empty()
		and commands_of(more.release(up("W"))).is_empty(), "the keyboard taken with both down: no combo, then or after")
	# A combo with a modifier, ended by the modifier: both keys end at once, the combo once.
	presses.press(down("Ctrl+R"), play)
	presses.press(down("Ctrl+Y"), play)
	check(commands_of(presses.release(up("Ctrl"))) == ["ry"], "Ctrl let go first ends both keys: the combo, once")
	presses.release(up("R"))
	presses.release(up("Y"))
	# Repeats never run.
	presses.press(down("D"), play)
	var repeat: Dictionary = presses.press(echo("D"), play)
	check((repeat["taken"] == true) and commands_of(repeat).is_empty(), "a repeat of a key held is swallowed and runs nothing")
	presses.release(up("D"))
	repeat = presses.press(echo("X"), play)
	check(not (repeat["taken"] == true) and commands_of(repeat).is_empty(), "a repeat of a key not held is left alone")
	# A key nothing binds is not taken.
	check(not (presses.press(down("X"), play)["taken"] == true), "X, unbound, goes on to the windows")
	# Contexts: dialog's Escape is its own, play's Escape unbound.
	check(commands_of(presses.press(down("Escape"), InputBindings.DIALOG)) == ["#dismiss"], "a context's binding in its context")
	presses.release(up("Escape"))
	check(presses.held.is_empty(), "nothing left held: %d" % presses.held.holds.size())

## Rule 4: one release each, whatever ends it.
func releases() -> void:
	var presses := KeyPresses.new(resolver_of("\n".join([
		"#bind W=north", "#bind E=up", "#bind W+E=wield", "#bind hold:Space=#aim flee", "#bind release:Alt=#ghost home",
		"#bind hold:Alt+W=#ghost forward"])))
	var play: String = InputBindings.PLAY
	var ends: Array[bool] = []
	var count := func(hold: HeldKeys.Hold) -> void: ends.append(hold.cancelled)
	# Key up.
	var pressed: Dictionary = presses.press(down("Space"), play)
	check(commands_of(pressed) == ["#aim flee"] and (pressed["run"][0]["hold"] as HeldKeys.Hold) != null, "hold:Space runs on press with its Hold")
	(pressed["run"][0]["hold"] as HeldKeys.Hold).on_end(count)
	presses.release(up("Space"))
	presses.release(up("Space"))
	check(ends == [false], "key up: its end once, not cancelled: %s" % [ends])
	# A modifier of its chord up (Alt+W ends when Alt goes up, W still down).
	ends.clear()
	var alt: InputEventKey = down("Alt")
	alt.alt_pressed = true
	check(commands_of(presses.press(alt, play)).is_empty(), "Alt alone runs nothing on press (release:Alt only)")
	pressed = presses.press(down("Alt+W"), play)
	check(commands_of(pressed) == ["#ghost forward"], "Alt+W on press: %s" % [commands_of(pressed)])
	(pressed["run"][0]["hold"] as HeldKeys.Hold).on_end(count)
	var alt_up: InputEventKey = up("Alt")
	check(commands_of(presses.release(alt_up)) == ["#ghost home"], "Alt up: its release binding")
	check(ends == [false], "and Alt+W's end, by its modifier: %s" % [ends])
	check(commands_of(presses.release(up("W"))).is_empty() and ends == [false], "W up after: nothing more")
	# cancel(): the window lost the keyboard, a field or a dialog took it, the link went down (one path, InputController).
	ends.clear()
	pressed = presses.press(down("Space"), play)
	(pressed["run"][0]["hold"] as HeldKeys.Hold).on_end(count)
	presses.press(alt, play)
	presses.press(down("W"), play)
	var cut: Array[String] = commands_of(presses.cancel())
	check(ends == [true] and cut == ["#ghost home"], "cancel: the hold's end once, cancelled; release:Alt runs; W's deferred walk does not: %s %s" % [ends, cut])
	check(commands_of(presses.release(up("Space"))).is_empty() and commands_of(presses.release(up("Alt"))).is_empty()
		and commands_of(presses.release(up("W"))).is_empty() and ends == [true], "and the real key ups after give nothing")
	# A lost release: the same key pressed again ends the old hold first.
	ends.clear()
	pressed = presses.press(down("Space"), play)
	(pressed["run"][0]["hold"] as HeldKeys.Hold).on_end(count)
	presses.press(down("Space"), play)
	check(ends == [true] and presses.held.holds.size() == 1, "a press of a key still held ends its lost hold once: %s" % [ends])
	presses.release(up("Space"))
	# A Hold's end handler added after its end runs at once (never lost).
	var late := HeldKeys.Hold.new()
	late.press = down("Space")
	late.finish(false)
	var late_ends: Array[bool] = []
	late.on_end(func(hold: HeldKeys.Hold) -> void: late_ends.append(hold.cancelled))
	check(late_ends == [false], "an end asked for after the end comes at once")

func run() -> void:
	language()
	rules()
	releases()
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
	await in_game()
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: keys run on press unless a bound combo names them, a combo fires as its first key is let go, a key"
			+ " of one alone only when held alone; press:, release:, hold: as written; every press gets one release (key up, modifier up, focus loss,"
			+ " a field or dialog taking the keyboard, the link down); repeats never run")
	end_test(1 if failed else 0)

func send(event: InputEventKey) -> void:
	Input.parse_input_event(event)
	await settle(2)

func in_game() -> void:
	# Plain W walks on its press while no combo names it.
	link.sent.clear()
	await send(down("W"))
	var walked: Array[String] = link.sent.duplicate()
	await send(up("W"))
	check(not walked.is_empty(), "W walks on its press, before any release: %s" % [walked])
	app.console.submit("#bind W+E=say combo")
	await settle()
	check(FileAccess.get_file_as_string(ConfigTree.core_path(ROOT)).contains("#bind W+E=say combo"), "the combo is kept in the core file")
	link.sent.clear()
	await send(down("W"))
	check(link.sent.is_empty(), "with W+E bound, W waits: %s" % [link.sent])
	await send(up("W"))
	check(not link.sent.is_empty() and not link.sent.has("say combo"), "and walks when let go: %s" % [link.sent])
	link.sent.clear()
	await send(down("W"))
	await send(down("E"))
	check(link.sent.is_empty(), "nothing goes while both are down: %s" % [link.sent])
	await send(up("E"))
	check(link.sent == ["say combo"], "E let go with W held: the combo: %s" % [link.sent])
	await send(up("W"))
	check(link.sent == ["say combo"], "and W let go adds nothing: %s" % [link.sent])
	app.console.submit("#unbind W+E")
	# One release each, whatever takes the keyboard away.
	app.console.submit("#bind release:K=say k up")
	await settle()
	var cases: Dictionary = {
		"the window loses the keyboard": func() -> void: app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT),
		"a text field takes it": func() -> void: app.console.focus_input(),
		"a dialog takes it": func() -> void: app.commands.open_dialog(),
		"the link goes down": func() -> void: app.session_controller.on_link_state("disconnected"),
	}
	for what: String in cases:
		link.sent.clear()
		await send(down("K"))
		var holds: Array[HeldKeys.Hold] = app.input_controller.presses.held.holds.duplicate()
		check(holds.size() == 1, "%s: K is held: %d" % [what, holds.size()])
		var ends: Array[bool] = []
		if not holds.is_empty():
			holds[0].on_end(func(hold: HeldKeys.Hold) -> void: ends.append(hold.cancelled))
		(cases[what] as Callable).call()
		await settle(3)
		await send(up("K"))
		check(ends == [true] and app.input_controller.presses.held.is_empty(), "%s: K's release comes once, cut off: %s" % [what, ends])
		if what != "the link goes down":
			check(link.sent.count("say k up") == 1, "%s: its release binding runs once: %s" % [what, link.sent])
		app.commands.close_dialog()
		app.console.input.release_focus()
		app.get_viewport().gui_release_focus()
		await settle(2)
