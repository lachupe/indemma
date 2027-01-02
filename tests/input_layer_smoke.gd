# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")
const Rules = preload("res://src/runtime/app/command_runner.gd")

## Counts the left presses no control took, which the world's handlers (InputController, the camera) are given.
class WorldProbe extends Node:
	var left_presses: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			left_presses += 1

var ROOT: String = "user://input_layer_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

## A press and its release through the engine's input, as a keyboard gives them.
func press(chord: String) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## A rules file written as a player's editor writes it, beside the game.
func write_rules(file_name: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ConfigTree.folder(ROOT).path_join(file_name).get_base_dir())
	var file := FileAccess.open(ConfigTree.folder(ROOT).path_join(file_name), FileAccess.WRITE)
	file.store_string(text)
	file.close()

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

## A mouse button pressed (or let go) at a point in canvas coordinates, through the engine's input as a mouse gives it.
func mouse_button(canvas_point: Vector2, button: MouseButton, down: bool, mask: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * canvas_point
	event.global_position = event.position
	event.button_index = button
	event.button_mask = mask
	event.pressed = down
	Input.parse_input_event(event)
	await settle(1)

func drag(canvas_point: Vector2, button: MouseButton) -> void:
	var mask: int = 1 << (button - 1)
	await mouse_button(canvas_point, button, true, mask)
	for step: int in range(4):
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(6.0, 3.0)
		motion.position = root.get_final_transform() * (canvas_point + motion.relative * float(step + 1))
		motion.global_position = motion.position
		motion.button_mask = mask
		Input.parse_input_event(motion)
		await settle(1)
	await mouse_button(canvas_point + Vector2(24.0, 12.0), button, false)
	await settle(1)

## A click: pressed and let go where it was pressed.
func tap(canvas_point: Vector2, button: MouseButton) -> void:
	var mask: int = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	await mouse_button(canvas_point, button, true, mask)
	await mouse_button(canvas_point, button, false)
	await settle(1)

## FEAT (2026-10-16, the user: "all mouse events landing on 'free' space in room info and log ... should be passed
## further to the ... main game rendering view"): at `point` a click, a right click, a right drag, a middle drag and
## the wheel each reach the world -- the click takes the caret out of the command line (InputController), the right
## click asks to target, the drags orbit and pan, the notch zooms -- or, `reaches` false, none of them does.
func world_answers(point: Vector2, reaches: bool, where: String) -> void:
	var rig: OrbitRig = app.rig
	var asked: Array[Vector2] = []
	var on_ask: Callable = func(at: Vector2) -> void: asked.append(at)
	rig.right_clicked.connect(on_ask)
	var probe := WorldProbe.new()
	app.add_child(probe)
	await tap(point, MOUSE_BUTTON_LEFT)
	var left: bool = probe.left_presses > 0
	probe.queue_free()
	await tap(point, MOUSE_BUTTON_RIGHT)
	var right: bool = not asked.is_empty()
	app.room_context.hide()
	var yaw: float = rig.yaw
	await drag(point, MOUSE_BUTTON_RIGHT)
	var orbit: bool = not is_equal_approx(rig.yaw, yaw)
	app.room_context.hide()
	var focus: Vector3 = rig.focus
	await drag(point, MOUSE_BUTTON_MIDDLE)
	var pan: bool = not rig.focus.is_equal_approx(focus)
	# The zoom's goal, not the eased size: an earlier notch may still be easing in.
	var size_was: float = rig.zoom_target()
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, true)
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, false)
	var zoom: bool = not is_equal_approx(rig.zoom_target(), size_was)
	rig.right_clicked.disconnect(on_ask)
	var got: Array[bool] = [left, right, orbit, pan, zoom]
	var hovered: Control = app.get_viewport().gui_get_hovered_control()
	if reaches:
		check(got == [true, true, true, true, true],
			"%s: the click, the right click, the right and middle drags and the wheel reach the world: %s (over %s)" % [where, got, hovered])
	else:
		check(got == [false, false, false, false, false],
			"%s: they stay in the panel: %s (over %s)" % [where, got, hovered])

func search_sent_lines() -> void:
	var console: ConsolePanel = app.console
	for line: String in ["say older orc", "say newer orc", "say something else"]:
		typed(line)
	console.propose("orc")
	await settle()
	link.sent.clear()
	await press("Ctrl+R")
	check(console.search.running() and console.search.search.chosen() == "say newer orc", "Ctrl+R searches the lines sent for what is typed: '%s'" % console.search.search.chosen())
	await press("Ctrl+R")
	check(console.search.search.chosen() == "say older orc", "Ctrl+R again goes to an older one: '%s'" % console.search.search.chosen())
	await press("Down")
	check(console.search.search.chosen() == "say newer orc" and console.input.text == "orc", "Down to a newer one, the search as typed: '%s'" % console.input.text)
	await press("Up")
	await press("Escape")
	check(not console.search.running() and console.input.text == "orc" and console.is_typing() and link.sent.is_empty(),
		"Escape ends the search and gives the line back, still typing: '%s' %s" % [console.input.text, link.sent])
	await press("Up")
	check(console.search.running() and console.search.search.chosen() == "say newer orc", "Up with something typed searches for it too: '%s'" % console.search.search.chosen())
	await press("Tab")
	check(not console.search.running() and console.input.text == "say newer orc" and link.sent.is_empty(), "Tab takes the line to change: '%s'" % console.input.text)
	console.propose("older")
	await press("Ctrl+R")
	await press("Enter")
	check(link.sent == ["say older orc"] and console.input.text.is_empty() and not console.search.running(), "Enter sends the line found, once: %s" % [link.sent])
	app.get_viewport().gui_release_focus()

func rebind_controls() -> void:
	var console: ConsolePanel = app.console
	typed("#bind line:Ctrl+U=#edit word")
	typed("#bind line:Ctrl+K=#edit clear")
	typed("#bind Mouse Right=#camera pan")
	typed("#bind Middle=#camera orbit")
	typed("#bind Wheel Down=")
	typed("#reload")
	console.propose("look east")
	await settle()
	await press("Ctrl+U")
	check(console.input.text == "look ", "a rebound editing shortcut replaces its old command")
	await press("Ctrl+K")
	check(console.input.text.is_empty(), "a moved editing command works on its new shortcut")
	app.get_viewport().gui_release_focus()
	var point: Vector2 = root.get_visible_rect().size * Vector2(0.6, 0.45)
	var rig: OrbitRig = app.rig
	var yaw: float = rig.yaw
	var focus: Vector3 = rig.focus
	await drag(point, MOUSE_BUTTON_LEFT)
	check(not rig.focus.is_equal_approx(focus) and is_equal_approx(rig.yaw, yaw), "the default left drag pans without orbiting")
	focus = rig.focus
	await tap(point, MOUSE_BUTTON_LEFT)
	check(rig.focus.is_equal_approx(focus), "a left click leaves the panned view alone")
	await drag(point, MOUSE_BUTTON_RIGHT)
	check(not rig.focus.is_equal_approx(focus) and is_equal_approx(rig.yaw, yaw), "the right drag pans without orbiting")
	await drag(point, MOUSE_BUTTON_MIDDLE)
	check(not is_equal_approx(rig.yaw, yaw), "the middle drag now orbits")
	var size: float = rig.zoom_target()
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, true)
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, false)
	check(is_equal_approx(size, rig.zoom_target()), "an unbound wheel never zooms")
	for input: String in ["line:Ctrl+U", "line:Ctrl+K", "Mouse Right", "Middle", "Wheel Down"]:
		app.commands.engine.reset_binding(InputBindings.key_of(input))
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, true)
	await mouse_button(point, MOUSE_BUTTON_WHEEL_DOWN, false)
	check(not is_equal_approx(size, rig.zoom_target()), "reset restores the zoom binding")

func run() -> void:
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
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	app.remote_echo = true
	var keys: InputBindings = app.hud.bindings

	# The free space of the room info panel and the Log passes the mouse on to the world (FEAT, 2026-10-16); first,
	# while the Log and the transcript hold a line or two.
	await panels_pass_the_mouse()
	await rebind_controls()
	await search_sent_lines()

	# Typed lines.
	check(typed("look;exits") == ["look", "exits"], "a typed line is split at ; : %s" % [link.sent])
	check(typed("#alias tt=tell $1 hello $2") == [] and typed("tt bob there") == ["tell bob hello there"], "an Alias typed and used: %s" % [link.sent])
	check(typed("#var pack=bag") == [] and typed("get all $pack") == ["get all bag"], "a variable typed and used")
	check(typed("#nosuch") == [], "an unknown # command never reaches MUME")
	check(typed("#gag") == [] and typed("#reload") == [], "#gag and #reload are Client commands (the Gags', FEAT.34), never sent")
	check(typed("") == [""], "an empty line still goes, as a prompt request")

	# Keys bound by #bind.
	typed("#bind F11=tt al hi")
	await settle()
	link.sent.clear()
	await press("F11")
	check(link.sent == ["tell al hello hi"], "a key bound to a Command runs it through the Aliases: %s" % [link.sent])
	typed("#bind Ctrl+Keypad 9=look")
	link.sent.clear()
	await press("Ctrl+Keypad 9")
	check(link.sent == ["look"], "a second key bound to a line sends it: %s" % [link.sent])
	typed("#unbind Keypad 9")
	link.sent.clear()
	await press("Keypad 9")
	check(link.sent.is_empty() and keys.command_for(InputBindings.PLAY, InputBindings.parse_chord("Keypad 9").event()).is_empty(),
		"#unbind of a shipped key leaves it doing nothing: %s" % [link.sent])

	await login_keeps_play_keys_away()

	# The dispatch regression: a slot on the keypad.
	var sent: Array[String] = []
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(command: String) -> bool:
		sent.append(command)
		return true
	var known := KnownSkills.new()
	app.hud.add_child(known)
	var model := ActionModel.new()
	model.load_rules()
	for row: ActionButtons in [app.hud.skill_buttons, app.hud.spell_buttons]:
		row.bind(app.combat.targets, send, SessionGate.playing_when(playing))
		row.bind_skills(known)
		row.bind_actions(model)
	var fight: FightKeys = app.hud.fight_keys()
	fight.bind(keys, null, null, app.hud.skill_buttons, app.hud.spell_buttons, app.combat.targets, SessionGate.playing_when(playing))
	await settle()
	app.hud.skill_buttons.put(0, "bandage")
	await settle()
	typed("#bind Keypad 3=#slot 1")
	await settle()
	check(keys.pad_command(InputBindings.parse_chord("Keypad 3").event()) == "#slot 1", "slot 1 is on the keypad now")
	sent.clear()
	await press("Keypad 3")
	check(sent == ["bandage"], "a slot rebound to the keypad does what its click does, once: %s" % [sent])
	app.console.focus_input()
	await settle()
	sent.clear()
	await press("Keypad 3")
	check(sent == ["bandage"] and app.console.input.text.is_empty(), "and so while the command line is typed into: %s" % [sent])

	# Escape: Leave field, Dismiss, Play escape.
	app.console.input.text = "half typed"
	await press("Escape")
	check(not app.console.is_typing() and app.console.input.text == "half typed", "Leave field: the command line lets go and keeps its text")
	app.main_menu.open_settings(SettingsWindow.GRAPHICS)
	await settle()
	app.commands.open_dialog()
	await settle()
	var settings: SettingsWindow = app.main_menu.settings
	var page: BindingsPage = app.commands.bindings_page
	check(settings.visible and settings.current() == SettingsWindow.BINDINGS and page.is_visible_in_tree()
		and DialogStack.top(app.get_tree()) == settings, "the keys editor opens as the Settings window's Keymap & Bindings tab")
	await press("Escape")
	check(not settings.visible and not page.is_visible_in_tree(), "Dismiss closes the Settings window, the keys tab with it")
	await press("Ctrl+Shift+Escape")
	check(page.is_visible_in_tree() and settings.current() == SettingsWindow.BINDINGS,
		"Ctrl+Shift+Esc opens the keys tab by default")
	await press("Escape")
	typed("#bind dialog:Escape=")
	await press("Ctrl+Shift+Escape")
	check(page.is_visible_in_tree(), "a global shortcut still works with dialog Escape unbound")
	page.new_entry()
	page.capture.start_capture()
	await press("Ctrl+Shift+Escape")
	check(not page.capture.capturing and page.capture.input_field.text == "Ctrl+Shift+Escape", "the default settings shortcut can be captured")
	var clear_row: int = page.shown.find_custom(func(row: Array) -> bool: return row[2] == "#edit clear")
	check(clear_row >= 0, "the command line shortcut is editable")
	page.pick(clear_row)
	page.capture.start_capture()
	await press("Ctrl+K")
	check(not page.capture.capturing and page.capture.input_field.text == "Ctrl+K", "Ctrl+K is captured without auto-saving")
	page.save_entry()
	check(keys.command_for("line", InputBindings.parse_chord("Ctrl+K").event()) == "#edit clear"
		and keys.command_for("line", InputBindings.parse_chord("Ctrl+U").event()).is_empty(), "moving a shortcut through the editor replaces the original")
	app.commands.engine.reset_binding(InputBindings.key_of("line:Ctrl+K"))
	app.commands.engine.reset_binding(InputBindings.key_of("line:Ctrl+U"))
	typed("#bind dialog:Escape=#dismiss")
	typed("#bind dialog:Ctrl+Q=#dismiss")
	await press("Ctrl+Q")
	check(not page.is_visible_in_tree(), "a dialog binding of the player's closes it")

	# A Prompted binding.
	typed("#bind F10={#prompt target: {#var target=$0;kill $target}}")
	link.sent.clear()
	await press("F10")
	var prompt: PromptField = app.commands.prompt
	check(prompt.visible and prompt.caption.text == "target:", "a Prompted binding opens its field, labelled: '%s'" % prompt.caption.text)
	prompt.field.text = "2.orc"
	prompt.submit(prompt.field.text)
	await settle()
	check(link.sent == ["kill 2.orc"] and app.commands.engine.vars.get("target") == "2.orc", "Enter runs it with what was typed: %s" % [link.sent])
	await press("F10")
	await press("Escape")
	check(not prompt.visible, "Escape cancels the field")

	# Profiles: files, reload, the character's layer.
	var core_text: String = FileAccess.get_file_as_string(ConfigTree.core_path(ROOT))
	check(core_text.contains("#bind ") and core_text.contains("#alias tt=tell $1 hello $2"), "#alias and #bind are written to the Core's file: %s" % core_text)
	write_rules("core.txt", "#alias tt=tell $1 edited\n")
	typed("#reload")
	check(typed("tt al") == ["tell al edited"], "#reload reads the files again: %s" % [link.sent])
	var bn: Dictionary = app.profiles.create({"name": "Bn", "side": "free", "race": "man", "class": "mage"})
	app.profiles_controller.apply_profile(bn)
	await settle()
	typed("#alias -char tt=tell $1 from Bn")
	check(typed("tt al") == ["tell al from Bn"]
		and FileAccess.get_file_as_string(ConfigTree.character_path(ROOT, "Bn")).begins_with("#include core\n"), "the Character profile's Alias wins: %s" % [link.sent])
	app.main_menu.keys_follow("Stranger")
	check(typed("tt al") == ["tell al edited"], "a character with no profile has the Core profile alone: %s" % [link.sent])
	app.main_menu.keys_follow("Bn")
	check(typed("tt al") == ["tell al from Bn"], "and Bn's comes back with Bn")
	write_rules("import.txt", "#alias mylook=look\n#bind F8=mylook\n#list pace=slow,fast\n#button -icon flee Run=flee\n")
	typed("#import -char import.txt")
	typed("#reload")
	var imported: InputProfile = app.commands.engine.character
	check(imported.buttons.get("Run") == "flee" and imported.button_icons.get("Run") == "flee" and imported.lists.has("pace")
		and imported.bindings.get("play|F8") == "mylook" and imported.aliases.has("mylook")
		and imported.aliases.has("tt") and not app.commands.engine.core.aliases.has("mylook"), "character import merges every kind and survives reload")
	typed("#export")
	check(FileAccess.get_file_as_string(ConfigTree.folder(ROOT).path_join("export.txt")).contains("#alias tt=tell $1 from Bn"), "#export writes both profiles to one file")

	# A Client command's reply in the Log (the play-test: the Log showed nothing of #alias, #help ...).
	var log_before: int = app.console.lines_of("log").size()
	typed("#alias")
	var log_lines: PackedStringArray = app.console.lines_of("log")
	check(log_lines.size() == log_before + 1 and log_lines[log_lines.size() - 1].contains("Aliases:")
		and bool(app.console.log_entries[app.console.log_entries.size() - 1].get("local", false)),
		"a Client command's reply stands in the Log too, a local line (no Gag rule from it)")
	typed("#nosuch")
	check(app.console.lines_of("log")[app.console.lines_of("log").size() - 1].contains("nosuch"), "and so does its complaint")

	# The play-test's Character profile, written by hand while the game ran.
	var ennor: Dictionary = app.profiles.create({"name": "Ennor", "side": "free", "race": "man", "class": "warrior"})
	app.profiles_controller.apply_profile(ennor)
	await settle()
	write_rules("core.txt", "#alias w=say core w\n#bind Shift+W=w\n")
	write_rules("characters/ennor.txt", "#include core\n#alias w=say ennor w\n#alias b=say ennor b\n#bind Shift+B=b\n")
	app.main_menu.load_key_layers()
	app.get_viewport().gui_release_focus()
	await settle()
	link.sent.clear()
	await press("Shift+W")
	check(link.sent == ["say ennor w"], "loaded through load_key_layers(), the Character profile's alias wins under the Core's Shift+W: %s" % [link.sent])
	link.sent.clear()
	await press("Shift+B")
	check(link.sent == ["say ennor b"], "and its own Shift+B binding fires, once: %s" % [link.sent])
	# Changed on disk again, with no #reload: read again by itself.
	write_rules("characters/ennor.txt", "#include core\n#alias w=say ennor w again\n#alias b=say ennor b\n#bind Shift+B=b\n#bind Shift+N=say n\n")
	await create_timer(Rules.POLL_S * 2.5).timeout
	await settle()
	link.sent.clear()
	await press("Shift+W")
	await press("Shift+N")
	check(link.sent == ["say ennor w again", "say n"], "a change on disk is read again by itself, aliases and bindings: %s" % [link.sent])
	check(not app.commands.poll_rules(), "and only once")
	write_rules("characters/ennor.txt", "#include core\n# my own\n#alias w=say ennor w again\n#alias b=say ennor b\n#bind Shift+B=b\n#bind Shift+N=say n\n#button -icon flee Run=flee\n")
	await create_timer(Rules.POLL_S * 2.5).timeout
	await settle()
	check(app.commands.engine.character.buttons.has("Run"), "the buttons too")

	# The window's New action.
	app.commands.open_dialog("aliases")
	await settle()
	var aliases_page: AliasesPage = app.commands.aliases_page
	aliases_page.new_entry()
	check(aliases_page.shell.detail_title.text == "New alias" and aliases_page.shell.layer_picker.selected == 1 and aliases_page.name_field.has_focus(),
		"New alias: the character's profile, the caret in the name")
	aliases_page.name_field.text = "nw"
	aliases_page.name_field.text_changed.emit("nw")
	aliases_page.code_box.edit.text = "say new $1"
	aliases_page.code_box.edit.text_changed.emit()
	aliases_page.save_entry()
	app.commands.open_dialog("bindings")
	await settle()
	var bindings_page: BindingsPage = app.commands.bindings_page
	bindings_page.new_entry()
	bindings_page.capture.input_field.text = "F8"
	bindings_page.capture.input_field.text_changed.emit("F8")
	bindings_page.code_box.edit.text = "nw there"
	bindings_page.code_box.edit.text_changed.emit()
	bindings_page.save_entry()
	app.main_menu.close_settings()
	app.get_viewport().gui_release_focus()
	await settle()
	check(typed("nw x") == ["say new x"] and FileAccess.get_file_as_string(ConfigTree.character_path(ROOT, "Ennor")).contains("#alias nw=say new $1")
		and FileAccess.get_file_as_string(ConfigTree.character_path(ROOT, "Ennor")).contains("# my own\n"),
		"an alias made with New is used and kept in the character's file, beside what was written there by hand: %s" % [link.sent])
	link.sent.clear()
	await press("F8")
	check(link.sent == ["say new there"], "and a binding made with New: %s" % [link.sent])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: typed commands, bindings, the keypad slot, Escape's three Commands, prompts and profiles")
	end_test(1 if failed else 0)

## No play key acts before a character is in: the login screen has no use for them (FIX.1976).
func login_keeps_play_keys_away() -> void:
	typed("#bind F11=look")
	app.hud.gate.set_in_game(false)
	link.sent.clear()
	var bag: Node = null
	for feature: Node in app.features:
		if feature.has_method("enter_give"):
			bag = feature
	check(bag != null, "the inventory is a feature")
	bag.call("close")
	await press("I")
	await press("F11")
	await press("Keypad 8")
	check(not bool(bag.call("is_open")) and link.sent.is_empty(),
		"no play key acts on the login screen: inventory %s, sent %s" % [bag.call("is_open"), link.sent])
	typed("#bind global:F10=score")
	typed("#bind Mouse Middle=look")
	typed("#bind release:F9=stand")
	link.sent.clear()
	await press("F10")
	await press("F9")
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	middle.pressed = true
	middle.position = root.get_visible_rect().size * Vector2(0.6, 0.45)
	check(not app.commands.mouse(middle) and link.sent.is_empty(),
		"no global key, no key let go and no mouse binding sends to the game on the login screen: %s" % [link.sent])
	var line: LineEdit = app.console.input
	app.hud.gate.set_terminal_login(true)
	await settle(2)
	line.release_focus()
	await press("T")
	check(root.gui_get_focus_owner() == null and link.sent.is_empty(),
		"T opens no tell field in the terminal login: %s, sent %s" % [root.gui_get_focus_owner(), link.sent])
	await press("Enter")
	check(root.gui_get_focus_owner() == line, "Enter goes back to the command line in the terminal login: %s" % [root.gui_get_focus_owner()])
	line.release_focus()
	app.hud.gate.set_terminal_login(false)
	app.hud.gate.set_in_game(true)
	await press("F11")
	check(link.sent == ["look"], "the same key acts once a character is in: %s" % [link.sent])
	await press("I")
	check(bool(bag.call("is_open")), "I opens the inventory in the game")
	bag.call("close")
	app.commands.mouse(middle)
	await press("F10")
	await press("F9")
	check("look" in link.sent and "score" in link.sent and "stand" in link.sent, "the same button and keys act in the game: %s" % [link.sent])
	for chord: String in ["F11", "global:F10", "release:F9", "Mouse Middle"]:
		typed("#unbind " + chord)
	link.sent.clear()

## The room info panel and the Log (compact Log view and the Main transcript) let the mouse through where they show
## nothing to take it -- below the last line, around the words, the description that cannot be selected -- and
## keep it over their rows, their scroll bar and their buttons; a wheel over a Log that can scroll scrolls it, at its
## end too (FIX.23).
func panels_pass_the_mouse() -> void:
	var hud: Hud = app.hud
	var console: ConsolePanel = app.console
	var info: InfoBar = hud.info
	hud.set_panels_shown(true)
	info.show_room("A Quiet Glade", "Tall grass sways under old oaks; a path leads away to the north and to the east.", "7", "")
	info.set_description_shown(true)
	info.people_list.set_rows([{"name": "a grey wolf", "kind": &"mob", "key": 11}])
	info.people_list.visible = true
	info.set_autoresize(false)
	hud.room_height_now = 320.0
	console.use_log(true)
	# A line of MUME's (one of the client's own has no menu, FEAT.57).
	console.add_log_entry("log", {"text": "One line of the Log.", "plain": "One line of the Log.", "seq": 5})
	await settle(4)
	hud.layout()
	await settle(2)
	var screen: Vector2 = app.get_viewport().get_visible_rect().size
	await world_answers(Vector2(screen.x * 0.6, screen.y * 0.45), true, "the open view")
	check(info.visible and console.visible and console.channel == "log", "the room panel and the compact Log show: %s %s %s" % [info.visible, console.visible, console.channel])
	var label: RichTextLabel = console.transcript
	var lines_end: float = label.global_position.y + float(label.get_content_height())
	var below_log := Vector2(label.global_position.x + label.size.x * 0.5, minf(lines_end + 20.0, label.get_global_rect().end.y - 4.0))
	check(label.get_global_rect().has_point(below_log) and below_log.y > lines_end + 2.0, "a free point under the Log's line: %s in %s" % [below_log, label.get_global_rect()])
	await world_answers(below_log, true, "the compact Log under its last line")
	var desc: Rect2 = info.description.get_global_rect()
	await world_answers(desc.get_center(), true, "the room's description, which cannot be selected")
	var list: RoomList = info.people_list
	var under_rows := Vector2(list.global_position.x + 30.0, list.global_position.y + list.total_height() + 6.0)
	if list.get_global_rect().has_point(under_rows):
		await world_answers(under_rows, true, "the people list under its last row")
	var room_free := Vector2(info.global_position.x + info.size.x * 0.5, info.get_global_rect().end.y - 14.0)
	await world_answers(room_free, true, "the room panel's free lower part")

	# Over the words: a Log line is a row (its right click is the line's own menu), a row of the room list picks.
	var menus: Array[Dictionary] = []
	var on_menu: Callable = func(entry: Dictionary, _at: Vector2) -> void: menus.append(entry)
	console.log_menu.connect(on_menu)
	var on_line := Vector2(label.global_position.x + 20.0, label.global_position.y + 4.0)
	await world_answers(on_line, false, "a line of the Log")
	check(not menus.is_empty(), "a right click on a Log line opens its own menu")
	app.session_controller.log_menu.hide()
	await settle(1)
	# Past the end of the line it is free space (FEAT.57, decision 6): the clicks reach the world, no menu opens.
	menus.clear()
	var past_end := Vector2(label.global_position.x + float(label.get_line_width((label as PassingText).line_at_y(4.0))) + 40.0, on_line.y)
	check(label.get_global_rect().has_point(past_end), "a point past the Log line's end, in the label: %s" % past_end)
	await world_answers(past_end, true, "past the end of a Log line")
	check(menus.is_empty(), "and no line menu opens there")
	console.log_menu.disconnect(on_menu)
	var picked: Array = []
	var on_row: Callable = func(_kind: StringName, key: Variant) -> void: picked.append(key)
	list.row_clicked.connect(on_row)
	await world_answers(list.global_position + Vector2(30.0, list.row_rect(0).get_center().y), false, "a row of the people list")
	check(picked.has(11), "and a click there picks its figure: %s" % [picked])
	list.row_clicked.disconnect(on_row)

	# The Main transcript: selectable text wherever there are lines, free under them.
	console.use_log(false)
	console.write("You are standing in a quiet glade.\n")
	await settle(3)
	label = console.transcript
	check(console.channel == "main", "the Main transcript shows")
	await world_answers(Vector2(label.global_position.x + 20.0, label.global_position.y + 4.0), false, "a line of the Main transcript")
	var top_row: int = (label as PassingText).line_at_y(4.0)
	await world_answers(Vector2(label.global_position.x + float(label.get_line_width(top_row)) + 40.0, label.global_position.y + 4.0),
		true, "past the end of a Main line (FEAT.57)")
	# Selecting is the label's own work on the press and the drag it is given (a synthetic drag selects nothing
	# headless, with or without this change): the press and the motion over its line reach it.
	var given: Array[String] = []
	var on_given: Callable = func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			given.append("press" if event.is_pressed() else "release")
		elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			given.append("drag")
	label.gui_input.connect(on_given)
	var start := Vector2(label.global_position.x + 4.0, label.global_position.y + 6.0)
	await mouse_button(start, MOUSE_BUTTON_LEFT, true, MOUSE_BUTTON_MASK_LEFT)
	for step: int in range(1, 4):
		var sweep := InputEventMouseMotion.new()
		# The last step below the line: a selection's drag goes on there, to the label it began on.
		sweep.position = root.get_final_transform() * (start + Vector2(30.0 * step, 12.0 * step))
		sweep.global_position = sweep.position
		sweep.relative = Vector2(30.0, 12.0)
		sweep.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(sweep)
		await settle(1)
	await mouse_button(start + Vector2(90.0, 36.0), MOUSE_BUTTON_LEFT, false)
	label.gui_input.disconnect(on_given)
	check(given == ["press", "drag", "drag", "drag", "release"], "a left drag begun on its line is the transcript's, below the line too: %s" % [given])
	lines_end = label.global_position.y + float(label.get_content_height())
	await world_answers(Vector2(label.global_position.x + label.size.x * 0.5, minf(lines_end + 20.0, label.get_global_rect().end.y - 4.0)), true,
		"the Main transcript under its last line")

	# A Log long enough to scroll keeps the wheel, and at its end lets no notch through (FIX.23).
	console.use_log(true)
	for index: int in range(80):
		console.write_log_note("· line %d of a long Log" % index)
	await settle(4)
	label = console.transcript
	var bar: VScrollBar = label.get_v_scroll_bar()
	var inside: Vector2 = label.get_global_rect().get_center()
	var size_was: float = app.rig.zoom_target()
	var at: float = bar.value
	await mouse_button(inside, MOUSE_BUTTON_WHEEL_UP, true)
	await mouse_button(inside, MOUSE_BUTTON_WHEEL_UP, false)
	check(bar.value < at and is_equal_approx(app.rig.zoom_target(), size_was), "the wheel scrolls a long Log, not the camera: %f -> %f, %f" % [at, bar.value, app.rig.zoom_target()])
	bar.value = bar.max_value
	await settle()
	await mouse_button(inside, MOUSE_BUTTON_WHEEL_DOWN, true)
	await mouse_button(inside, MOUSE_BUTTON_WHEEL_DOWN, false)
	check(is_equal_approx(app.rig.zoom_target(), size_was), "and at its end the notch zooms nothing behind it: %f" % app.rig.zoom_target())
