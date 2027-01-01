# tier: fast
extends "res://tests/test_support.gd"

# FEAT.365's acceptance: every key and menu entry is a binding to a command (docs/tasks/client-language/spec.md,
# rules 1, 5, 6, 7). No golden of today's keys: what is checked holds for any set of shipped bindings.
#   - pure (InputBindings over the shipped files): for every shipped key binding a synthesized press resolves to
#     exactly that command; a later layer takes an input and says from whom; the refusals (a Camera or Windows command
#     on an F key, a key a text field keeps, a printing key read while typing); developer commands answer only with
#     the switch on; a menu entry's key is the key bound exactly to its command, never one bound to an alias;
#   - the language: #bind refuses as the resolver does and says what it took; #help has a page per group;
#   - the rules migration rewrites #do, #close and #keys once, with a .bak;
#   - in the explorer, with no map (a link that records what goes out): the keys window lists exactly what the resolver
#     answers; a keypad binding runs with the command line focused; a bound `flee` asks the action model and a typed
#     one does not; a bound `kill $target` with no target sends nothing.
#
#   ./run.sh --headless --script tests/client_bindings_smoke.gd

var ROOT: String = "user://client_bindings_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

## Records what the action guard is asked, and lets it through.
class SpyModel extends ActionModel:
	var asked: Array[String] = []
	func press(action: StringName, _target: Dictionary = {}, _at: float = -1.0) -> bool:
		asked.append(String(action))
		return true

func _initialize() -> void:
	call_deferred("run")

static func key(chord: String) -> InputEventKey:
	return InputBindings.parse_chord(chord).event()

func groups_of(command: String) -> String:
	var word: String = InputBindings.first_word(command)
	return {"#window": "Windows", "#view": "Camera", "#turn": "Camera", "#dev": "Developer", "#walk": "Moving"}.get(word, "")

func pure() -> void:
	var resolver := InputBindings.new()
	resolver.group_of = groups_of
	var refused: PackedStringArray = resolver.lay([])
	check(refused.is_empty(), "the shipped files lay with nothing refused: %s" % [refused])
	var shipped: Array[InputProfile] = ConfigTree.read_system()
	check(not shipped.is_empty() and not shipped[0].bindings.is_empty(), "the system files are read")
	# A pad key and the navigation key it means with Num Lock off are two keys (the user, 2026-11-29: "Page_Up is a
	# different key depending on numpad"): Keypad 9 by position whatever Num Lock says, PageUp only from its own key.
	var pad_nine: InputBindings.Chord = InputBindings.parse_chord("Keypad 9")
	var page_up: InputBindings.Chord = InputBindings.parse_chord("PageUp")
	var nine_locked := InputEventKey.new()
	nine_locked.physical_keycode = KEY_KP_9
	nine_locked.keycode = KEY_KP_9
	var nine_unlocked := InputEventKey.new()
	nine_unlocked.physical_keycode = KEY_KP_9
	nine_unlocked.keycode = KEY_PAGEUP
	var nav := InputEventKey.new()
	nav.physical_keycode = KEY_PAGEUP
	nav.keycode = KEY_PAGEUP
	check(pad_nine.matches(nine_locked) and pad_nine.matches(nine_unlocked) and not pad_nine.matches(nav),
		"Keypad 9 answers its own key with Num Lock on and off, not PageUp")
	check(page_up.matches(nav) and not page_up.matches(nine_unlocked) and not page_up.matches(nine_locked),
		"PageUp answers its own key only, not Keypad 9 with Num Lock off")
	var enter: InputBindings.Chord = InputBindings.parse_chord("Keypad Enter")
	var pad_enter := InputEventKey.new()
	pad_enter.physical_keycode = KEY_KP_ENTER
	pad_enter.keycode = KEY_KP_ENTER
	check(enter.matches(pad_enter), "Keypad Enter still answers its key")
	# FIX.699: a key under any spelling a player types is one binding, written one way.
	for written: String in ["Keypad5", "Keypad_5", "kp5", "KP 5", "keypad 5"]:
		check(InputBindings.key_of(written) == InputBindings.key_of("Keypad 5"), "%s binds Keypad 5: %s" % [written, InputBindings.key_of(written)])
	check(InputBindings.key_of("Ctrl+Kp_8") == InputBindings.key_of("Ctrl+Keypad 8"), "Ctrl+Kp_8 is Ctrl+Keypad 8: %s" % InputBindings.key_of("Ctrl+Kp_8"))
	check(InputBindings.key_of("Keypad_Period") == InputBindings.key_of("Keypad Period"), "Keypad_Period is Keypad Period")
	for written: String in ["Page Up", "Page_Up", "pageup", "Num_Lock"]:
		check(not InputBindings.key_of(written).is_empty(), "%s is a key: %s" % [written, InputBindings.key_of(written)])
	check(InputBindings.key_of("Page_Up") == InputBindings.key_of("PageUp"), "Page_Up is PageUp")
	check(InputBindings.key_of("Space") != InputBindings.key_of("Keypad 5") and not InputBindings.key_of("Space").is_empty(), "Space is its own key")
	check(InputBindings.key_of("Keypad").is_empty(), "a bare Keypad is no key")
	# Every shipped key binding, pressed: exactly its command.
	var wrong: PackedStringArray = []
	var checked: int = 0
	for entry: Dictionary in resolver.entries():
		var spec: InputBindings.Spec = InputBindings.parse(str(entry["input"]))
		if spec == null or spec.mouse or InputBindings.is_combo(spec) or str(entry["command"]).is_empty():
			continue
		checked += 1
		var event: InputEventKey = spec.chord.event()
		# A `release:` binding answers the key's release (FEAT.478), the others its press.
		var got: String = resolver.release_command(str(entry["context"]), event) if spec.event == "release" \
			else resolver.command_for(str(entry["context"]), event)
		if got != str(entry["command"]):
			wrong.append("%s: %s, not %s" % [entry["key"], got, entry["command"]])
		if spec.chord.pad and str(entry["context"]) == InputBindings.PLAY and resolver.pad_command(event) != got:
			wrong.append("%s is a keypad key the pad does not answer" % entry["key"])
	check(checked > 20 and wrong.is_empty(), "every shipped key runs exactly its command (%d): %s" % [checked, wrong])
	position_keys()
	# The arrow keys are keys: no plain click is named like them (a click on the world once ran `#turn left`).
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(resolver.command_for(InputBindings.PLAY, key("Left")).begins_with("#turn") and InputBindings.of_mouse(click) == "Mouse Left"
		and not resolver.mouse_binding(InputBindings.of_mouse(click, "mob"))[1].begins_with("#turn"), "an arrow key is a key, and a plain click is bound to no arrow's command")
	# Mouse bindings answer too.
	check(resolver.mouse_binding("Left on mob")[0] == true, "a shipped click is answered")

	# A later layer takes the input and says from whom; an empty command unbinds.
	var core := InputProfile.new()
	core.bindings["play|F5"] = "kill $target"
	core.bindings["play|M"] = ""
	resolver.lay([core])
	check(resolver.command_for(InputBindings.PLAY, key("F5")) == "kill $target", "Core over the default takes F5")
	check(resolver.taken().any(func(t: Dictionary) -> bool: return t["input"] == "F5" and t["layer"] == "core"),
		"and says what it took: %s" % [resolver.taken()])
	check(resolver.command_for(InputBindings.PLAY, key("M")).is_empty() and resolver.binds(InputBindings.PLAY, key("M")),
		"an empty command unbinds and still hides what is under it")

	for binding: String in ["play|F6", "play|Shift+F6", "play|Ctrl+U", "line|Ctrl+H", "global|Ctrl+Shift+Escape"]:
		check(resolver.refusal(binding, "#window map").is_empty(), "%s can be reassigned" % binding)
	for context: String in ["text", "line", "global"]:
		check(not resolver.refusal(context + "|J", "say hi").is_empty(), "a printing key stays available while typing")
	var bad := InputProfile.new()
	bad.bindings["line|J"] = "look"
	check(not resolver.lay([bad]).is_empty() and not resolver.binds("line", key("J")), "a refused binding never captures typing")

	# Developer commands answer only with the switch on.
	resolver.lay([])
	resolver.developer = false
	check(resolver.command_for(InputBindings.PLAY, key("Ctrl+Shift+B")).is_empty(), "a developer key is silent with the switch off")
	resolver.developer = true
	check(resolver.command_for(InputBindings.PLAY, key("Ctrl+Shift+B")) == "#dev mobs", "and answers with it on")

	# Rule 5: a menu entry shows the key bound exactly to its command; a key bound to an alias shows on none.
	var aliased := InputProfile.new()
	aliased.bindings["play|F8"] = "bigmap"
	aliased.bindings["play|J"] = "  #window   map "
	resolver.lay([aliased])
	check(resolver.hint("#window map") == "M" and "J" in resolver.hints("#window map"), "whitespace is normalised: %s" % [resolver.hints("#window map")])
	check(not "F8" in resolver.hints("#window map"), "a key bound to an alias is no hint of what the alias runs")
	check(resolver.hint("#window sheet") == "P" and resolver.hint("#nothing") == "", "a command with no key has no hint")

static func at_position(typed: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = KEY_QUOTELEFT
	event.keycode = typed
	return event

func position_keys() -> void:
	var resolver := InputBindings.new()
	resolver.lay([])
	for typed: Key in [KEY_QUOTELEFT, KEY_SECTION, KEY_NONE]:
		check(resolver.command_for(InputBindings.PLAY, at_position(typed)) == "#peek stat" and resolver.by_position(at_position(typed))
			and not resolver.on_pad(at_position(typed)), "the key left of 1 peeks whatever it types: %s" % typed)
	var elsewhere := InputEventKey.new()
	elsewhere.physical_keycode = KEY_BACKSLASH
	elsewhere.keycode = KEY_QUOTELEFT
	check(resolver.command_for(InputBindings.PLAY, elsewhere) != "#peek stat", "a grave accent typed by another key is not that key")
	var by_symbol := InputProfile.new()
	by_symbol.bindings["play|Section"] = "look"
	resolver.lay([by_symbol])
	check(resolver.command_for(InputBindings.PLAY, at_position(KEY_SECTION)) == "look", "the player's binding of what it types wins")
	var by_place := InputProfile.new()
	check(by_place.read_text("#bind Physical F=score", "own").is_empty(), "a player binds by position")
	resolver.lay([by_place])
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.keycode = KEY_F
	check(resolver.command_for(InputBindings.PLAY, f) == "score", "the player's binding by position wins over a shipped letter")

func language() -> void:
	var engine := CommandEngine.new()
	var resolver := InputBindings.new()
	resolver.group_of = engine.group_of
	engine.groups["window"] = "Windows"
	engine.groups["slot"] = "Slots"
	engine.help["window"] = "#window WHICH"
	engine.help["slot"] = "#slot N"
	engine.shipped = engine.tree.system()
	engine.check_bind = resolver.refusal
	var said: Array[String] = []
	engine.said.connect(func(text: String, _bad: bool) -> void: said.append(text))
	engine.run_typed("#bind F6=#window map")
	check(engine.core.bindings.get("play|F6") == "#window map", "a player can use F6 for a window")
	engine.run_typed("#bind F5=kill $target")
	check(engine.core.bindings.get("play|F5") == "kill $target" and said.back().contains("#slot 5"), "#bind says what it took: %s" % [said.back()])
	engine.run_typed("#help slots")
	check(said.back().contains("#slot N") and not said.back().contains("#window WHICH"), "#help GROUP is one page: %s" % [said.back()])
	check(engine.group_of("#window map") == "Windows" and engine.group_of("look") == "" and engine.group_of("#alias x=y") == "Rules",
		"the registry knows each command's group")
	# The two hold each other's callables: let go, or neither is freed.
	resolver.group_of = Callable()
	engine.check_bind = Callable()
	for connection: Dictionary in engine.said.get_connections():
		engine.said.disconnect(connection["callable"])

func migration() -> void:
	var folder: String = ROOT.path_join("migrate")
	DirAccess.make_dir_recursive_absolute(folder)
	AtomicFile.write_text(folder.path_join("bindings.txt"), "#bind F5=#do large_map\n#bind F6=#do slot.3\n#bind F7=#close\n#bind F8=#do smart.do\n")
	AtomicFile.write_text(folder.path_join("aliases-bob.txt"), "#alias kk=#keys;#do move.north\n")
	var said: PackedStringArray = RulesMigration.run(folder)
	var bound: String = FileAccess.get_file_as_string(ConfigTree.core_path(folder))
	var rewritten: int = Array(said).filter(func(line: String) -> bool: return line.contains("rewritten")).size()
	check(rewritten == 2 and bound.contains("#bind F5=#window map") and bound.contains("#bind F6=#slot 3") and bound.contains("#bind F7=#dismiss"),
		"#do, #close rewritten: %s" % bound)
	check(bound.contains("F8=#print smart.do"), "an id with no command says so: %s" % bound)
	check(FileAccess.get_file_as_string(ConfigTree.character_path(folder, "bob")).contains("kk=#window keys;north"), "a character's aliases too")
	check(FileAccess.file_exists(folder.path_join("bindings.txt.bak")), "the file before is kept")
	# FEAT.479 (the user, 2026-12-04: "Ctrl+P does not work"): a key's `#stat` peeks, held; an alias's stays.
	check(RulesMigration.stat_line_of("#bind Ctrl+P=#stat") == "#bind Ctrl+P=#peek stat"
		and RulesMigration.stat_line_of("#alias st=#stat") == "#alias st=#stat"
		and RulesMigration.stat_line_of("#bind F2=#status") == "#bind F2=#status", "a key's #stat becomes #peek stat, nothing else")
	AtomicFile.write_text(folder.path_join("bindings.txt"), "#bind F5=#do large_map\n")
	check(RulesMigration.run(folder).is_empty() and FileAccess.get_file_as_string(folder.path_join("bindings.txt")).contains("#do"), "it runs once")
	prompt_migration()

func prompt_migration() -> void:
	var folder: String = ROOT.path_join("migrate-prompt")
	var config: String = ConfigTree.folder(folder)
	DirAccess.make_dir_recursive_absolute(config.path_join("characters"))
	DirAccess.make_dir_recursive_absolute(config.path_join("system"))
	AtomicFile.write_text(folder.path_join(ConfigMove.MARK), "moved\n")
	AtomicFile.write_text(ConfigTree.core_path(folder), "#bind Alt+T=#tellto\n#bind R=#reply\n#alias tg=#tellto Gandalf;say hi\n#alias replyall=say #replying\n")
	AtomicFile.write_text(ConfigTree.character_path(folder, "bob"), "#bind F9=#reply\n")
	AtomicFile.write_text(config.path_join("system/keys.txt"), "#bind R=#reply\n")
	var said: PackedStringArray = RulesMigration.run(folder)
	var core: String = FileAccess.get_file_as_string(ConfigTree.core_path(folder))
	check(core.contains("#bind Alt+T=#prompt -pick=tellers tell: tell $0\n") and core.contains("#bind R=#prompt -pick=tellers -value=$tell reply: tell $0\n")
		and core.contains("#alias tg=#prompt -pick=tellers -value=Gandalf tell: tell $0;say hi") and core.contains("say #replying"),
		"#tellto [NAME] and #reply become #prompt -pick=tellers, a word that only begins so stays: %s" % core)
	check(FileAccess.get_file_as_string(ConfigTree.character_path(folder, "bob")).contains("#bind F9=#prompt -pick=tellers -value=$tell reply: tell $0"),
		"a character's file too")
	check(FileAccess.get_file_as_string(config.path_join("system/keys.txt")) == "#bind R=#reply\n", "the shipped copies are left to the release")
	check(FileAccess.file_exists(ConfigTree.core_path(folder) + ".bak") and said.size() == 2, "the files before are kept, each said: %s" % [said])
	check(RulesMigration.run(folder).is_empty(), "the prompt pass runs once")

func run() -> void:
	pure()
	language()
	migration()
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
	await settle()
	var resolver: InputBindings = app.hud.bindings

	# The keys window lists exactly what the resolver answers.
	var listed: Dictionary = app.commands.engine.effective_bindings()
	var mismatched: PackedStringArray = []
	for entry: Dictionary in resolver.entries():
		if str((listed.get(entry["key"], [""]) as Array)[0]) != str(entry["command"]):
			mismatched.append(str(entry["key"]))
	check(listed.size() == resolver.entries().size() and mismatched.is_empty(), "the keys window's list is the resolver's: %s" % [mismatched])
	check(app.commands.engine.groups.get("walk") == "Moving" and app.commands.engine.groups.get("window") == "Windows", "the built-ins carry their groups")

	# A keypad binding fires while the command line has the caret.
	app.console.focus_input()
	await settle()
	link.sent.clear()
	Input.parse_input_event(key("Keypad 9"))
	await settle(2)
	check(link.sent.has("look"), "keypad 9 looks with the command line focused: %s" % [link.sent])
	app.console.input.release_focus()
	app.get_viewport().gui_release_focus()

	# The action guard is on the outgoing line of a binding, not on a typed one.
	var spy := SpyModel.new()
	var was: ActionModel = app.session_controller.actions
	app.session_controller.actions = spy
	app.commands.run_bound("flee")
	check(spy.asked == ["flee"], "a bound flee asks the action model: %s" % [spy.asked])
	spy.asked.clear()
	app.commands.run_typed("flee")
	check(spy.asked.is_empty(), "a typed flee is not guarded")
	link.sent.clear()
	app.commands.run_bound("kill $target")
	check(link.sent.is_empty() and spy.asked.is_empty(), "a bound kill with no target sends nothing: %s" % [link.sent])
	app.session_controller.actions = was

	app.console.focus_input()
	await settle()
	var held: InputEventKey = at_position(KEY_QUOTELEFT)
	held.unicode = 96
	link.sent.clear()
	Input.parse_input_event(held)
	await settle(2)
	check(not link.sent.has("stat") and app.console.input.text.ends_with("`"),
		"the key left of 1 types into the command line: %s '%s'" % [link.sent, app.console.input.text])
	app.console.input.clear()
	app.console.input.release_focus()
	app.get_viewport().gui_release_focus()
	await settle()
	link.sent.clear()
	Input.parse_input_event(held.duplicate())
	await settle(2)
	check(link.sent.has("stat"), "and peeks at stat with no field typing: %s" % [link.sent])

	link.feed([["Char.Vitals", {"mood": "wimpy", "spell-effort": "quick"}]])
	await settle()
	link.sent.clear()
	app.commands.run_typed("#change mood swap")
	app.commands.run_typed("#change cast swap")
	check(link.sent == ["change mood aggressive"] and app.hud.stats.effort_now() == "normal"
		and str(app.commands.game_var("effort")) == "normal",
		"mood swap sends to MUME; cast swap is client-local and updates $effort: %s / %s" % [link.sent, app.hud.stats.effort_now()])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: every key a binding to a command; one resolver; the guard on bound lines; the migration once")
	end_test(1 if failed else 0)
