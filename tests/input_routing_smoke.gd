# tier: fast
extends "res://tests/test_support.gd"

# Where a keystroke ends up: in the command line, or driving the map.
#
# The rule is that the engine decides, with two things claimed ahead of it. A text field that
# takes a keystroke stops it from reaching the hotkeys; anything the field does not take is
# fair game, except that a letter carrying Ctrl or Meta is never a hotkey, and Alt only makes a
# movement letter a ghost's step. The physical keypad is taken before the field ever sees it,
# because in a MUD the hands stay on the command line and the keypad is the movement pad. So is
# Tab, which does nothing rather than move focus off the command line. The views, the walls,
# the projection and the menu's pin are in the menu, and their old keys do nothing.
#
# What a movement key does depends on the session. With none attached the explorer walks on its
# own and the body walks with it, drawn as itself. With one attached and this client driving it, the key
# is sent to MUME and the body moves only when MMapper says where it went. Alt sends a ghost
# ahead instead, and letting go of Alt brings it back to the body.
#
# The field must also still be taking keys after Enter. Since Godot 4.4 a LineEdit leaves
# edit mode on submit while keeping focus, and in that state it takes nothing: every key
# typed after a command fell through to the hotkeys, and grabbing focus again could not bring
# the field back because it had never lost focus.
#
#   ./run.sh --headless --script tests/input_routing_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")
const LevelRequest = preload("res://src/runtime/session/char_level_request.gd")

## A link that is attached when the test says so, and records what would have been sent.
var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

## A press and its release. The release matters: the engine consults which keys are held when
## a field gains focus, and a keypad arrow left "down" would stop it entering edit mode.
func send(code: Key, unicode: int, physical: Key = KEY_NONE, ctrl: bool = false, alt: bool = false,
		shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = physical if physical != KEY_NONE else code
	down.unicode = unicode
	down.ctrl_pressed = ctrl
	down.alt_pressed = alt
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## Alt on its own, held or let go, as a keyboard sends it before and after the key it modifies.
func alt(held: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ALT
	key.physical_keycode = KEY_ALT
	key.alt_pressed = held
	key.pressed = held
	Input.parse_input_event(key)
	await settle(2)

## Ctrl+L as a keyboard sends it: Ctrl down, L down and up, Ctrl up (the cycle commits on Ctrl's release, FEAT.478).
func ctrl_l() -> void:
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_CTRL
	ctrl.physical_keycode = KEY_CTRL
	ctrl.ctrl_pressed = true
	ctrl.pressed = true
	Input.parse_input_event(ctrl)
	await settle(1)
	await send(KEY_L, 0, KEY_NONE, true)
	var up: InputEventKey = ctrl.duplicate()
	up.pressed = false
	up.ctrl_pressed = false
	Input.parse_input_event(up)
	await settle(2)

func type_text(text: String) -> void:
	for character: String in text:
		var code: Key = KEY_SPACE if character == " " else OS.find_keycode_from_string(character.to_upper())
		await send(code, character.unicode_at(0))

## A mouse press and release at a point given in canvas coordinates. Injected events carry
## window coordinates, so the point goes through the stretch transform first.
func click(canvas_point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var point: Vector2 = root.get_final_transform() * canvas_point
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## The wheel turned one notch over a point in canvas coordinates.
func wheel(canvas_point: Vector2, button: MouseButton) -> void:
	var point: Vector2 = root.get_final_transform() * canvas_point
	var turn := InputEventMouseButton.new()
	turn.position = point
	turn.global_position = point
	turn.button_index = button
	turn.pressed = true
	Input.parse_input_event(turn)
	await settle(1)
	var done: InputEventMouseButton = turn.duplicate()
	done.pressed = false
	Input.parse_input_event(done)
	await settle(1)

## The right button pressed at a point in canvas coordinates, the mouse moved a little with it held,
## and let go: a right drag, which orbits on the map and takes the pointer back in first person.
func right_drag(canvas_point: Vector2) -> void:
	var point: Vector2 = root.get_final_transform() * canvas_point
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_RIGHT
	down.button_mask = MOUSE_BUTTON_MASK_RIGHT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	for step: int in range(3):
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(5.0, 0.0)
		motion.position = point + motion.relative * float(step + 1)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(motion)
		await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.position = point + Vector2(15.0, 0.0)
	up.global_position = up.position
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	# The explorer's own link was never added to the tree; it is replaced before it is.
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	app.main_menu.load_key_layers()
	app.navigator.confirm_room("1", true)
	await settle()
	check(app.body_view.current == "1", "the run starts in room 1, which exits east to 5, north to 3 and up to 69")
	check(not app.actor.spirit, "with no session attached the body is drawn as itself, not a spirit")

	var console: ConsolePanel = app.console
	var submitted: Array[String] = []
	console.command_submitted.connect(func(text: String) -> void: submitted.append(text))
	console.focus_input()
	await settle()
	check(console.is_typing(), "the command line can be focused, and is then in edit mode")

	# A keystroke the field accepts is typed, and must not also drive the map. D would step
	# east, to room 5, which is easy to observe.
	console.input.text = ""
	await send(KEY_D, 100)
	check(console.input.text == "d", "a normal keystroke reaches the command line")
	check(app.body_view.current == "1", "and does not also trigger the hotkey: %s" % app.body_view.current)

	# A keystroke the field cannot use -- no unicode, as happens with some keyboard layouts
	# and modifier combinations -- falls through, and must still work as a hotkey rather
	# than being swallowed by both.
	var typed: String = console.input.text
	await send(KEY_D, 0)
	check(console.input.text == typed, "a keystroke with no unicode types nothing")
	check(app.body_view.current == "5", "but still reaches the hotkey instead of vanishing: %s" % app.body_view.current)
	await send(KEY_A, 0)
	check(app.body_view.current == "1", "and A, the same way, steps back west: %s" % app.body_view.current)

	# Enter sends the line, and the field keeps taking keys afterwards.
	console.input.text = ""
	await type_text("lo")
	await send(KEY_ENTER, 13)
	await settle(3)
	check(submitted == ["lo"], "Enter submits the line: %s" % str(submitted))
	check(console.input.text.is_empty(), "and clears the field")
	check(console.is_typing(), "the field is still in edit mode after Enter")
	await type_text("nw")
	check(console.input.text == "nw", "text typed after Enter lands in the field, not the hotkeys: '%s'" % console.input.text)
	check(app.body_view.current == "1", "so 'n' and 'w' did not move the character")
	await send(KEY_ENTER, 13)
	await send(KEY_ENTER, 13)
	await settle(3)
	check(submitted == ["lo", "nw", ""], "empty lines are sent too: %s" % str(submitted))
	check(console.is_typing(), "and edit mode survives them")

	# The keypad moves the character while typing, in both Num Lock states, and types nothing.
	await send(KEY_KP_6, 54)
	check(app.body_view.current == "5", "keypad 6 with Num Lock on moves east while typing: %s" % app.body_view.current)
	await send(KEY_LEFT, 0, KEY_KP_4)
	check(app.body_view.current == "1", "keypad 4 with Num Lock off moves west while typing: %s" % app.body_view.current)
	check(console.input.text.is_empty(), "and neither keystroke reached the field: '%s'" % console.input.text)
	check(console.is_typing(), "the field is still in edit mode")
	await send(KEY_6, 54)
	check(console.input.text == "6", "the main-row 6 is still typed")
	console.input.text = ""

	# A letter with Ctrl or Meta is never a hotkey, and Alt only makes a movement letter a
	# ghost's step: the field refuses these, and the hotkeys must refuse them too.
	await send(KEY_E, 0, KEY_NONE, true)
	check(app.body_view.current == "1", "Ctrl+E while typing does not go up")
	await send(KEY_V, 0, KEY_NONE, false, true)
	check(not app.first_person, "Alt+V while typing does not take the first-person view")
	check(console.input.text.is_empty(), "and nothing was typed")

	# MMapper's terminal shortcuts.
	await type_text("look here")
	await send(KEY_W, 0, KEY_NONE, true)
	check(console.input.text == "look ", "Ctrl+W deletes the word before the caret: '%s'" % console.input.text)
	check(app.body_view.current == "1", "and does not step north")
	await send(KEY_H, 0, KEY_NONE, true)
	check(console.input.text == "look", "Ctrl+H is Backspace: '%s'" % console.input.text)
	await send(KEY_U, 0, KEY_NONE, true)
	check(console.input.text.is_empty(), "Ctrl+U clears the line: '%s'" % console.input.text)

	await history_keys(console, submitted)

	# Tab never moves focus, the engine's own use for the key, which would take the caret out of the
	# command line. On an empty line it does nothing; after a word it completes it (the user, 2026-10-01).
	await send(KEY_TAB, 9)
	check(not app.hud.menu.any_popup_open(), "Tab opens no menu")
	check(console.is_typing() and root.gui_get_focus_owner() == console.input, "and the command line keeps the caret")
	check(console.input.text.is_empty(), "and nothing was typed")
	var words: Callable = console.completion_words
	console.completion_words = func() -> PackedStringArray: return PackedStringArray(["gandalf", "gate", "north"])
	await type_text("ki ga")
	await send(KEY_TAB, 9)
	check(console.input.text == "ki gandalf" and console.input.caret_column == 10 and console.is_typing(),
		"Tab completes the word being typed: '%s'" % console.input.text)
	await send(KEY_TAB, 9)
	check(console.input.text == "ki gate", "Tab again steps to the next that fits: '%s'" % console.input.text)
	await send(KEY_TAB, 9)
	check(console.input.text == "ki ga", "and then back to what was typed: '%s'" % console.input.text)
	check(app.combat.targets.selected < 0 and app.body_view.current == "1", "and none of it picked a target or took a step")
	# Typed habits stay as typed (the user, 2026-10-01: "I had assist on 'a' + enter. This is what most
	# people use"): a short command goes as it is, also one that begins a word Tab would complete, and no
	# key of the table takes a letter from the line. A completed line goes as it reads.
	await send(KEY_U, 0, KEY_NONE, true)
	for habit: String in ["a", "f", "k orc", "ga", "1", "i", "p"]:
		await type_text(habit)
		check(console.input.text == habit, "'%s' is typed into the line as it is: '%s'" % [habit, console.input.text])
		await send(KEY_ENTER, 13)
		check(submitted.back() == habit and console.input.text.is_empty(), "'%s' and Enter sends exactly that: %s" % [habit, submitted.back()])
	await type_text("ki ga")
	await send(KEY_TAB, 9)
	await send(KEY_ENTER, 13)
	check(submitted.back() == "ki gandalf", "a completed line is sent as it reads: %s" % submitted.back())
	check(app.body_view.current == "1" and app.combat.targets.selected < 0 and console.is_typing(), "and nothing typed walked, picked or left the line")
	console.completion_words = words
	await send(KEY_U, 0, KEY_NONE, true)

	# Escape and Enter are a pair; a click on the world is the mouse's way out.
	await send(KEY_ESCAPE, 0)
	check(root.gui_get_focus_owner() == null, "Escape leaves the command line")
	await send(KEY_D, 100)
	check(app.body_view.current == "5", "hotkeys work when nothing is focused: %s" % app.body_view.current)
	await send(KEY_A, 97)
	check(app.body_view.current == "1", "and A steps back west: %s" % app.body_view.current)
	await send(KEY_E, 0, KEY_NONE, true)
	check(app.body_view.current == "1", "a modified letter is not a hotkey when nothing is focused either")
	await retired_keys()
	await send(KEY_ENTER, 13)
	check(console.is_typing(), "Enter brings the caret back")
	console.input.unedit()
	check(not console.is_typing() and console.input.has_focus(), "a field can hold focus without edit mode")
	await send(KEY_ENTER, 13)
	check(console.is_typing(), "and Enter restores edit mode in that state, where grabbing focus would not")
	await click(console.input.get_global_rect().get_center())
	check(console.is_typing(), "clicking the command line keeps it")
	await click(Vector2(800, 200))
	check(root.gui_get_focus_owner() == null, "clicking the 3D view releases it")
	await send(KEY_W, 119)
	check(app.body_view.current == "3", "and the next letter is a hotkey, walked by the explorer offline: %s" % app.body_view.current)
	check(not app.actor.spirit, "and the body walked as itself")
	await send(KEY_S, 115)
	check(app.body_view.current == "1", "S steps back south: %s" % app.body_view.current)

	# Ctrl+V from the map brings the command line back and pastes there, and is no hotkey: V alone
	# would take the first-person view.
	console.input.text = ""
	await send(KEY_V, 0, KEY_NONE, true)
	check(console.is_typing() and root.gui_get_focus_owner() == console.input, "Ctrl+V from the map focuses the command line")
	check(not app.first_person and app.body_view.current == "1", "and does nothing on the map")
	if ConsolePanel.has_clipboard():
		check(console.input.text == DisplayServer.clipboard_get(), "and pastes the clipboard there: '%s'" % console.input.text)
	else:
		print("input routing: this display server has no clipboard, so what Ctrl+V pastes is not checked")
	await send(KEY_ESCAPE, 0)
	# Another field that has the keys pastes into itself. Only where there is a clipboard: the
	# field asks for it, and a headless run has none.
	if ConsolePanel.has_clipboard():
		app.search.grab_focus()
		app.search.edit()
		await settle()
		await send(KEY_V, 0, KEY_NONE, true)
		check(root.gui_get_focus_owner() == app.search and not console.is_typing(), "Ctrl+V in the search field stays there")
		await send(KEY_ESCAPE, 0)
		check(root.gui_get_focus_owner() == null, "and Escape leaves it")
	else:
		app.search.grab_focus()
		app.search.edit()
		await settle()
		check(not console.paste_anywhere() and root.gui_get_focus_owner() == app.search and not console.is_typing(),
			"the command line leaves Ctrl+V to the search field when it has the keys")
		await send(KEY_ESCAPE, 0)
		check(root.gui_get_focus_owner() == null, "and Escape leaves it")
		print("input routing: no clipboard, so Ctrl+V is not sent to the search field, only asked about")
	console.input.text = ""

	# FEAT.58: the mouse buttons on a figure are bindings, left = examine, right = the target; a right press
	# waits for its release (the view's orbit), and a press where no figure stands stays the view's own.
	check(app.commands.mouse_binding("Right on mob") == [true, "#target $mob"] and app.commands.mouse_binding("Right on player") == [true, "#target $player"]
		and app.commands.mouse_binding("Left on mob")[1] == "#select $mob", "shipped: Right on a mob or a player is #target, Left on a mob selects")
	check(app.commands.mouse_binding("Right") == [false, ""], "a bare Right stays the view's own")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = Vector2(4.0, 4.0)
	check(not app.commands.mouse(right) and not app.commands.right_click(Vector2(4.0, 4.0)), "a right press with no figure under it is left to the view")

	await escape_order(console)

	await session_checks(link)

	if failed:
		end_test(1)
		return
	print("PASS: typing reaches the command line and survives Enter, Escape takes the first of a field, a window, the large map, the first-person pointer and the map camera, Up and Down go through the history of the tab being read, the keypad bypasses it and Tab does nothing, modified letters are never hotkeys, the keys the menu took over do nothing, clicking the world leaves it, movement keys are sent while driving, the fight keys work alike with a menu open or not, Alt sends a ghost and letting go brings it back, and a rent, a quit, the menu or MUME going away take the figure, the crowd and the vitals away until MUME says a character is in the game")
	end_test(0)

## FIX.5, the user's order of 2026-09-29: one press of Escape takes the first of a text field (left,
## the command line keeping its text), a modal window, the large map (closed), the first-person
## pointer (freed, or taken back), and last the map camera back on the character with the minimap
## recentred. In first person a left click with the pointer free is no longer eaten to take it back;
## holding the right button, or Escape again, takes it.
func escape_order(console: ConsolePanel) -> void:
	var minimap: Minimap = app.hud.minimap
	var world: Vector2 = Vector2(800, 200)
	# Zoomed out with the wheel over the world and panned off the character; the minimap dragged aside.
	for notch: int in range(8):
		await wheel(world, MOUSE_BUTTON_WHEEL_DOWN)
	await await_frames_until(func() -> bool: return not app.rig.zoom_easing(), 1.0)
	await settle(2)
	app.rig.pan(Vector2(400.0, 0.0))
	app.rig.update_camera()
	minimap.pan_by(Vector2(-60.0, 40.0))
	await settle(3)
	var zoomed: float = app.rig.camera.size
	var panned: Vector2 = minimap.pan
	check(zoomed > 30.0 and not app.rig.follow_enabled and panned != Vector2.ZERO,
		"escape order: the map is zoomed out to %f, panned off the character, and the minimap dragged to %s" % [zoomed, panned])

	# 1. A text field first: Escape leaves the command line, keeps what was typed, and does no more.
	console.focus_input()
	await settle()
	console.input.text = ""
	await type_text("say hi")
	# FIX.149: the foreground room window takes Escape before text fields or
	# the camera. Its dismissal preserves the player's half-written command.
	var details: RoomDetailsWindow = app.hud.info.details
	var details_closes: Array[int] = [0]
	details.closed.connect(func() -> void: details_closes[0] += 1)
	app.hud.info.open_details()
	await settle()
	await send(KEY_ESCAPE, 0)
	check(not details.visible and details_closes[0] == 1 and console.is_typing()
		and root.gui_get_focus_owner() == console.input and console.input.text == "say hi",
		"foreground Details Escape closes once and preserves the command line's text and focus")
	check(is_equal_approx(app.rig.camera.size, zoomed) and not app.rig.follow_enabled and minimap.pan == panned,
		"foreground Details Escape leaves camera zoom, follow and minimap pan unchanged")
	await send(KEY_ESCAPE, 0)
	check(root.gui_get_focus_owner() == null, "escape order: Escape leaves the command line")
	check(console.input.text == "say hi", "and keeps what was typed there: '%s'" % console.input.text)
	check(is_equal_approx(app.rig.camera.size, zoomed) and not app.rig.follow_enabled and minimap.pan == panned,
		"and that press does nothing else: %f, follow %s, minimap %s" % [app.rig.camera.size, app.rig.follow_enabled, minimap.pan])
	console.input.text = ""
	# The explorer's other text fields use its earlier input path; they must
	# keep their focus for the same foreground dismissal.
	# The room search (FEAT.59): the prompt field in its search mode, as the magnifier opens it.
	app.main_menu.focus_search()
	app.search.text = "123"
	app.hud.info.open_details()
	await settle()
	await send(KEY_ESCAPE, 0)
	check(not details.visible and details_closes[0] == 2 and app.search.has_focus() and app.search.text == "123",
		"foreground Details Escape preserves the room search field's text and focus")
	await send(KEY_ESCAPE, 0)
	check(not app.search.has_focus(), "with Details dismissed the next Escape still leaves room search")
	app.search.text = ""

	# 2 before 3. A modal window before the large map: with both open, Escape closes the inventory.
	await send(KEY_M, 109)
	check(app.hud.map_large, "escape order: M opens the large map")
	var inventory: Node = null
	for feature: Node in app.features:
		if feature.get_script() != null and str(feature.get_script().resource_path).ends_with("inventory.gd"):
			inventory = feature
	check(inventory != null, "escape order: the inventory is one of the features")
	if inventory != null:
		inventory.call("open")
		await settle(2)
		app.hud.info.open_details()
		await settle(2)
		await send(KEY_ESCAPE, 0)
		check(not details.visible and details_closes[0] == 3 and bool(inventory.call("is_open")) and app.hud.map_large,
			"foreground Details Escape preserves both the inventory and the expanded map underneath")
		check(is_equal_approx(app.rig.camera.size, zoomed) and not app.rig.follow_enabled and minimap.pan == panned,
			"foreground Details dismissal above other windows does not reset the camera or minimap")
		await send(KEY_ESCAPE, 0)
		check(not bool(inventory.call("is_open")) and app.hud.map_large,
			"escape order: with the inventory over the large map, Escape closes the inventory only")
	# 3. The large map: Escape closes it, and only that.
	await send(KEY_ESCAPE, 0)
	check(not app.hud.map_large, "escape order: Escape with the large map open closes it")
	check(is_equal_approx(app.rig.camera.size, zoomed) and not app.rig.follow_enabled,
		"and leaves the camera where it was: %f, follow %s" % [app.rig.camera.size, app.rig.follow_enabled])

	# 5. The map view: Escape puts the camera back on the character at the default zoom, and the
	# minimap back on the character's room.
	if minimap.pan == Vector2.ZERO:
		minimap.pan_by(Vector2(-60.0, 40.0))
	check(minimap.pan != Vector2.ZERO, "escape order: the minimap is still dragged aside: %s" % minimap.pan)
	await send(KEY_ESCAPE, 0)
	await settle(3)
	check(app.rig.follow_enabled and is_equal_approx(app.zoom_base, 21.0) and app.rig.camera.size < 30.0,
		"escape order: Escape in the map view resets the zoom and the camera to the character: size %f, base %f, follow %s" % [
			app.rig.camera.size, app.zoom_base, app.rig.follow_enabled])
	check(app.rig.focus.distance_to(app.actor.global_position + OrbitRig.FOLLOW_OFFSET) < 3.0,
		"and the camera looks at the character: %s, the figure at %s" % [app.rig.focus, app.actor.global_position])
	check(minimap.pan == Vector2.ZERO, "and recentres the panned minimap: %s" % minimap.pan)
	check(not app.first_person, "and stays in the map view")
	app.rig.pan(Vector2(100.0, 0.0))
	await settle(3)
	check(app.hud.quick.is_visible_in_tree() and "Reset view" in app.hud.quick.drawn_labels(), "panning offers Reset view")
	app.hud.quick.press("Reset view")
	await settle(3)
	check(app.rig.follow_enabled and app.rig.follow_target == app.actor and app.hud.quick.entry_of("Reset view") == null,
		"Reset view restores follow and leaves the quick bar")

	# 4. The first-person pointer: Escape frees it, and a left click on the world then does not take it.
	await send(KEY_V, 86, KEY_NONE, false, false, true)
	check(app.first_person and app.camera_controller.look.looking, "escape order: Shift+V from the high view looks out of the character's eyes, with the pointer taken")
	app.hud.info.open_details()
	await settle(2)
	await send(KEY_ESCAPE, 0)
	check(not details.visible and app.first_person and app.camera_controller.look.looking,
		"foreground Details Escape leaves first-person view and pointer capture unchanged")
	await send(KEY_ESCAPE, 0)
	check(app.first_person and not app.camera_controller.look.looking, "escape order: Escape in first person frees the pointer")
	await click(world)
	check(app.first_person and not app.camera_controller.look.looking, "a left click on the world with the pointer free is not taken for looking")
	# A right click on bare room opens no menu and leaves the pointer free.
	app.fps.pitch = -1.0
	app.fps.orient()
	await settle(3)
	await click(root.get_visible_rect().size * 0.5, MOUSE_BUTTON_RIGHT)
	check(not app.room_context.visible and not app.camera_controller.look.looking,
		"a right click with the pointer free on bare room opens no menu: open %s" % app.room_context.visible)
	# The right button never takes the pointer back, dragged or held: only Escape does (2026-09-30).
	await right_drag(world)
	check(not app.camera_controller.look.looking, "a right drag with the pointer free leaves it free")
	app.room_context.hide()
	await settle(2)
	await send(KEY_ESCAPE, 0)
	check(app.camera_controller.look.looking, "Escape again takes the pointer back")
	app.fps.pitch = -1.0
	app.fps.orient()
	await settle(3)
	var sent: int = (app.link as OfflineLink).sent.size()
	await click(root.get_visible_rect().size * 0.5, MOUSE_BUTTON_RIGHT)
	check(not app.room_context.visible and app.camera_controller.look.looking and (app.link as OfflineLink).sent.size() == sent,
		"a right click while looking on bare room opens no menu, sends nothing and keeps the pointer")
	app.commands.run_bound("#roommenu", {"point": root.get_visible_rect().size * 0.5})
	await settle(2)
	check(app.room_context.visible and app.room_menu.room_id == app.body_view.current,
		"#roommenu while looking opens the menu of what the mark in the middle points at: '%s', open %s" % [
			app.room_menu.room_id, app.room_context.visible])
	check(not app.camera_controller.look.looking and app.room_context.visible, "and the pointer is free while the menu is up")
	await click(world)
	check(not app.room_context.visible and (app.link as OfflineLink).sent.size() == sent,
		"a click beside the menu closes it and does nothing else")
	check(app.camera_controller.look.looking and app.first_person, "and the pointer is taken again")
	# FIX.677: an open dialog frees the pointer while it is up, and the eyes take it back when it closes.
	app.main_menu.open_settings(SettingsWindow.INTERFACE)
	await settle(2)
	check(not app.camera_controller.look.looking and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless" and not app.camera_controller.look.looking,
		"an open dialog (Settings) frees the pointer in first person")
	app.main_menu.settings.close()
	await settle(2)
	check(app.camera_controller.look.looking, "closing it gives the pointer back to the eyes")
	# Held Ctrl frees it too, and letting go takes it back (Alt stays the ghost's peek).
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_CTRL
	ctrl.physical_keycode = KEY_CTRL
	ctrl.pressed = true
	Input.parse_input_event(ctrl)
	await settle(2)
	check(not app.camera_controller.look.looking, "held Ctrl frees the pointer")
	var ctrl_up: InputEventKey = ctrl.duplicate()
	ctrl_up.pressed = false
	Input.parse_input_event(ctrl_up)
	await settle(2)
	check(app.camera_controller.look.looking, "letting go of Ctrl takes it back")
	# The large map comes before the pointer: Escape closes it and gives the pointer back to the eyes.
	await send(KEY_M, 109)
	check(app.hud.map_large and not app.camera_controller.look.looking, "escape order: the large map takes the pointer in first person")
	await send(KEY_ESCAPE, 0)
	check(not app.hud.map_large and app.camera_controller.look.looking and app.first_person,
		"and Escape closes the map first, giving the pointer back, still in first person")
	await send(KEY_V, 118)
	check(not app.first_person and app.camera_controller.mode() == CameraController.HIGH_VIEW, "V goes on from the eyes to the high view")
	app.camera_controller.focus_room()
	await settle(3)

## Up and Down on the command line go back through what was sent from the tab being read, and the
## field does not take them for Home and End. A line brought back is selected whole: Backspace
## clears it, Left lets go of the selection with the caret at the end, and Enter sends it again.
func history_keys(console: ConsolePanel, submitted: Array[String]) -> void:
	await type_text("sc")
	await send(KEY_UP, 0)
	check(console.input.text == "nw" and console.line_selected(), "Up brings back the last line sent, selected: '%s'" % console.input.text)
	await send(KEY_UP, 0)
	check(console.input.text == "lo" and console.line_selected(), "and Up again the one before it: '%s'" % console.input.text)
	await send(KEY_DOWN, 0)
	await send(KEY_DOWN, 0)
	check(console.input.text == "sc" and not console.input.has_selection(), "Down past the newest gives back what was being typed: '%s'" % console.input.text)
	await send(KEY_UP, 0)
	await send(KEY_BACKSPACE, 0)
	check(console.input.text.is_empty(), "Backspace clears a line brought back: '%s'" % console.input.text)
	await send(KEY_UP, 0)
	await send(KEY_LEFT, 0)
	check(console.input.text == "nw" and not console.input.has_selection() and console.input.caret_column == 2,
		"Left lets go of the selection and leaves the caret at the end: %d" % console.input.caret_column)
	await send(KEY_LEFT, 0)
	check(console.input.caret_column == 1, "and Left again moves the caret: %d" % console.input.caret_column)
	await send(KEY_UP, 0)
	check(console.input.text == "lo" and console.line_selected(), "an unchanged line goes on back with Up: '%s'" % console.input.text)
	await send(KEY_ENTER, 13)
	check(submitted.back() == "lo" and console.input.text.is_empty(), "Enter sends a line brought back: %s" % str(submitted))
	check(console.history_of("main") == PackedStringArray(["lo", "nw", "lo"]), "and it becomes the newest: %s" % str(console.history_of("main")))
	# Comms keeps its own.
	console.show_channel("comms")
	await send(KEY_UP, 0)
	check(console.input.text.is_empty(), "Up on a tab nothing was sent from brings back nothing: '%s'" % console.input.text)
	await type_text("hi")
	await send(KEY_ENTER, 13)
	await send(KEY_UP, 0)
	check(console.input.text == "hi", "a line sent from Comms comes back there: '%s'" % console.input.text)
	await send(KEY_UP, 0)
	check(console.input.text == "hi", "and only that one")
	console.show_channel("main")
	await send(KEY_UP, 0)
	check(console.input.text == "lo", "while Up on Main brings back Main's: '%s'" % console.input.text)
	await send(KEY_DOWN, 0)
	check(console.input.text == "hi", "and Down what was on the line when it began: '%s'" % console.input.text)
	check(app.body_view.current == "1", "and none of the keys moved the character: %s" % app.body_view.current)
	await send(KEY_U, 0, KEY_NONE, true)

func retired_keys() -> void:
	app.camera_controller.nearby_view()
	app.rig.yaw = 0.7
	var before: Array = [app.rig.follow_enabled, app.rig.camera.size, app.rig.yaw,
		app.window.transparent_walls, app.rig.camera.projection, app.hud.menu.any_popup_open()]
	var unbound: Array[String] = []
	for letter: String in ["F", "R", "H", "C", "Tab"]:
		if app.hud.bindings.command_for(InputBindings.PLAY, InputBindings.parse_chord(letter).event()).is_empty():
			unbound.append(letter)
	check(unbound.has("Tab"), "Tab is bound to nothing in play")
	for letter: String in unbound:
		var key: Key = OS.find_keycode_from_string(letter)
		await send(key, letter.to_lower().unicode_at(0) if letter.length() == 1 else 9)
	var after: Array = [app.rig.follow_enabled, app.rig.camera.size, app.rig.yaw,
		app.window.transparent_walls, app.rig.camera.projection, app.hud.menu.any_popup_open()]
	check(after == before, "%s, bound to nothing, change no view: %s, was %s" % [", ".join(unbound), str(after), str(before)])
	check(root.gui_get_focus_owner() == null, "and Tab gives focus to no control")
	app.camera_controller.focus_room()

func fight_keys(link: OfflineLink) -> void:
	app.hud.bindings.lay([fixture_layer("input/fight_keys.txt")])
	var menus: Array[PopupMenu] = [null, app.hud.menu.popup_of("Game"), app.hud.menu.popup_of("Settings/" + SettingsWindow.INTERFACE + "/Key hints"), app.room_context]
	for menu: PopupMenu in menus:
		var where: String = "with nothing open" if menu == null else "with %s open" % menu.name
		for press: Array in [[KEY_KP_0, false, "flee"], [KEY_KP_5, false, "exits"],
				[KEY_KP_5, true, "escape"], [KEY_KP_8, true, "escape north"]]:
			if menu != null:
				if menu == app.room_context and menu.item_count == 0:
					menu.add_item("Go to this room", 0)
				menu.popup(Rect2i(380, 100, 320, 200))
				await settle(2)
			var before: int = link.sent.size()
			await send(press[0], 0, press[0], press[1], false, press[1])
			check(link.sent.size() == before + 1 and link.sent.back() == press[2],
				"%s sends %s: %s" % [where, press[2], str(link.sent)])
			if menu != null:
				check(not menu.visible, "and closes the menu it was pressed on")
		check(app.body_view.current == app.body_view.body_room and not app.body_view.peeking, "and none of it moved the body %s" % where)
	var sent_before: int = link.sent.size()
	app.hud.menu.popup_of("Game").popup(Rect2i(380, 100, 320, 200))
	await settle(2)
	await send(KEY_KP_8, 0, KEY_KP_8)
	check(link.sent.size() == sent_before + 1 and link.sent.back() == "north", "a plain keypad direction on an open menu still walks: %s" % str(link.sent))
	app.hud.menu.popup_of("Game").hide()
	await settle(2)
	# `kill $target` and `bash $target` need a target (a bound line with none sends nothing: client_bindings_smoke).
	link.feed([ProtocolFrames.room_chars_set([{"id": 31, "name": "a black orc", "desc": "A black orc is here."}])])
	await settle(3)
	await create_timer(RoomChars.SETTLE_SECONDS + 0.3).timeout
	app.combat.targets.select(31)
	for pair: Array in [[KEY_F1, "kill"], [KEY_F2, "bash"], [KEY_F3, "bash"]]:
		var hit_before: int = link.sent.size()
		await send(pair[0], 0)
		check(link.sent.size() == hit_before + 1 and link.sent.back().begins_with(pair[1]),
			"%s sends %s: %s" % [OS.get_keycode_string(pair[0]), pair[1], str(link.sent)])
	app.combat.targets.select(-1)
	await send(KEY_F11, 0)
	check(app.commands.prompt.visible, "F11 asks for a bug report")
	await send(KEY_ESCAPE, 0)
	check(not app.commands.prompt.visible, "Escape closes the bug report's field")
	for code: Key in [KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F10, KEY_F12]:
		var free_before: int = link.sent.size()
		var state: Array = [app.console.expanded, app.window.grid_enabled, app.mob_panel.visible, app.collector.active()]
		await send(code, 0)
		check(link.sent.size() == free_before and state == [app.console.expanded, app.window.grid_enabled,
			app.mob_panel.visible, app.collector.active()], "%s is free: nothing sent, nothing switched" % OS.get_keycode_string(code))
	await space_keys(link)
	await target_keys(link)

## Tab picks the next target of the pick's kind in MUME's order, Shift+Tab the one before and Ctrl+Tab the next
## ally; F3 then bashes the one picked, where F2 is a plain bash. Keypad 9 looks and Ctrl with a keypad direction
## opens the door that way, as the user's own powwow has them, also while typing.
##
## Since TODO 8.13 step 2b (the user, 2026-10-01: "Tab should iterate over the selected target: 1.orc, 2.orc, 3.orc
## and then back"): Tab goes from the only one of a kind on to the next kind, and round among several of one. Since
## 4b8a439d (the user, 2026-10-03: "let tab iterate everyone, for now") it no longer steps over a friend: from the
## only wolf it goes on to Legolas, an ally, then to the orcs and round them.
func target_keys(link: OfflineLink) -> void:
	link.feed([ProtocolFrames.room_chars_set([{"id": 21, "name": "a grey wolf", "desc": "A grey wolf is here."},
		{"id": 22, "name": "Legolas", "type": "ally", "desc": "Legolas is standing here."},
		{"id": 23, "name": "a black orc", "desc": "A black orc is here."},
		{"id": 24, "name": "a black orc", "desc": "A black orc is here."}])])
	await settle(4)
	app.combat.targets.select(-1)
	await send(KEY_TAB, 9)
	check(app.combat.targets.selected == 21, "Tab picks the first in MUME's order: %d" % app.combat.targets.selected)
	await send(KEY_TAB, 9)
	check(app.combat.targets.selected == 22, "Tab from the only wolf goes on to the next kind, the ally (4b8a439d): %d" % app.combat.targets.selected)
	await send(KEY_TAB, 9)
	check(app.combat.targets.selected == 23, "and from the only ally on to the orcs: %d" % app.combat.targets.selected)
	await send(KEY_TAB, 9)
	check(app.combat.targets.selected == 24 and app.combat.targets.target_word() == "2.orc", "Tab again is the second orc: %d" % app.combat.targets.selected)
	await send(KEY_TAB, 9)
	check(app.combat.targets.selected == 23, "and round to the first: %d" % app.combat.targets.selected)
	await send(KEY_TAB, 9, KEY_NONE, false, false, true)
	check(app.combat.targets.selected == 24, "Shift+Tab goes back one among the orcs, wrapping: %d" % app.combat.targets.selected)
	app.combat.targets.select(23)
	await send(KEY_TAB, 9, KEY_NONE, true)
	check(app.combat.targets.selected == 22, "Ctrl+Tab picks the next ally: %d" % app.combat.targets.selected)
	# A bound line naming the target waits out the moment after the room's crowd changed (TargetState.aim_held()).
	await create_timer(RoomChars.SETTLE_SECONDS + 0.3).timeout
	app.combat.targets.select(23)
	var before: int = link.sent.size()
	await send(KEY_F3, 0)
	await send(KEY_F2, 0)
	check(link.sent.slice(before) == ["bash " + app.combat.targets.target_word(), "bash"] and app.combat.targets.target_word().contains("orc"),
		"F3 bashes the target and F2 is a plain bash: %s" % str(link.sent.slice(before)))
	# F1 at a member of the player's own group is the friend block (step 2b: it was a hard refusal): nothing is
	# sent, however fast it is pressed again; the orc it hits.
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Legolas", "type": "ally"}])])
	await settle(2)
	app.combat.targets.select(22)
	before = link.sent.size()
	await send(KEY_F1, 0)
	await send(KEY_F1, 0)
	check(link.sent.size() == before and bool(app.hud.target.hit_about().get("friend", false)),
		"F1 at a group member sends nothing, twice over: %s" % str(link.sent.slice(before)))
	app.combat.targets.select(23)
	await send(KEY_F1, 0)
	check(link.sent.slice(before) == ["kill " + app.combat.targets.target_word()], "F1 at the orc kills: %s" % str(link.sent.slice(before)))
	link.feed([ProtocolFrames.group_set([])])
	await settle(2)
	before = link.sent.size()
	app.console.focus_input()
	await settle(2)
	await send(KEY_KP_9, 0, KEY_KP_9)
	await send(KEY_KP_6, 0, KEY_KP_6, true)
	await send(KEY_TAB, 9, KEY_NONE, false, false, true)
	check(link.sent.slice(before) == ["look", "open exit east"] and app.console.input.text.is_empty() and app.combat.targets.selected == 24,
		"keypad 9 looks, Ctrl+keypad 6 opens the door east and Shift+Tab steps a target back, all while typing: %s" % str(link.sent.slice(before)))
	await send(KEY_ESCAPE, 0)
	app.combat.targets.select(-1)
	link.feed([ProtocolFrames.room_chars_set([])])
	await settle(3)

func space_keys(link: OfflineLink) -> void:
	var before: int = link.sent.size()
	await hold(KEY_SPACE, true)
	check(link.sent.size() == before, "Space pressed sends nothing yet")
	await hold(KEY_SPACE, false)
	check(link.sent.size() == before + 1 and link.sent.back() == "flee", "let go, a tap of Space flees: %s" % str(link.sent.slice(before)))
	var here: String = app.body_view.body_room
	var east: String = RoomWays.far_end(app.catalogue, here, "east")
	var camera: Camera3D = app.rig.camera
	before = link.sent.size()
	await hold(KEY_SPACE, true)
	await click(camera.unproject_position(app.window.center(east)))
	check(link.sent.size() == before + 1 and link.sent.back() == "escape east",
		"Space held and a click on the room to the east escapes east: %s" % str(link.sent.slice(before)))
	await click(camera.unproject_position(app.window.center(here)))
	check(link.sent.size() == before + 2 and link.sent.back() == "escape",
		"and a click on the character's own room just escapes: %s" % str(link.sent.slice(before)))
	await hold(KEY_SPACE, false)
	check(link.sent.size() == before + 2 and app.combat.targets.selected < 0, "letting go after a click sends nothing, and the clicks picked nobody")
	check(app.input_controller.direction_towards(here, east) == "east" and app.input_controller.direction_towards(east, here) == "west",
		"the way towards a neighbour is its exit's")
	before = link.sent.size()
	await hold(KEY_SPACE, true)
	app.hud.minimap.take_presses.call()
	app.input_controller.escape_towards(east)
	await hold(KEY_SPACE, false)
	check(link.sent.size() == before + 1 and link.sent.back() == "escape east", "a room pressed on the minimap with Space held escapes towards it")
	before = link.sent.size()
	app.console.focus_input()
	await settle(2)
	await type_text("a b")
	check(app.console.input.text == "a b" and link.sent.size() == before, "typed into the command line Space is a space: '%s'" % app.console.input.text)
	var expanded: bool = app.console.expanded
	await ctrl_l()
	check(app.console.expanded != expanded and app.console.input.text == "a b", "Ctrl+L opens the transcript up while the command line is typed into")
	await ctrl_l()
	check(app.console.expanded == expanded, "and closes it again")
	app.console.input.text = ""
	await send(KEY_ESCAPE, 0)

func hold(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = 32 if code == KEY_SPACE and down else 0
	event.pressed = down
	Input.parse_input_event(event)
	await settle(2)

## A session attached: what the movement keys do while this client drives it, while it only
## observes, and with Alt held.
func session_checks(link: OfflineLink) -> void:
	link.attached = true
	link.driving = true
	app.session_controller.on_link_state("connected")
	await settle()
	check(app.actor.spirit, "attached but with no position reported, the body is still a spirit")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	check(not app.actor.spirit and app.body_view.body_confirmed, "once MMapper says where the player is, the body is solid")
	check(app.body_view.current == "1" and app.body_view.body_room == "1", "and stands where MMapper said")

	# Driving: the key is MUME's, and the body waits for MMapper.
	await send(KEY_W, 119)
	check(link.sent == ["north"], "W while driving sends north to MUME: %s" % str(link.sent))
	check(app.body_view.current == "1", "and the body does not move on its own")
	await send(KEY_KP_2, 50)
	check(link.sent == ["north", "south"], "the keypad is sent too: %s" % str(link.sent))
	app.session_controller.on_remote_position(position_at(app.catalogue, "3"))
	await settle()
	check(app.body_view.current == "3" and app.body_view.body_room == "3", "MMapper's report moves it: %s" % app.body_view.current)

	# Alt: a ghost looks ahead; the body, and MUME, stay put.
	await alt(true)
	await send(KEY_S, 0, KEY_NONE, false, true)
	check(app.body_view.peeking and app.body_view.current == "1", "Alt+S sends a ghost south: %s" % app.body_view.current)
	check(app.body_view.body_room == "3" and app.ghost.visible, "while the body stays where it was")
	check(link.sent.size() == 2, "and nothing is sent to MUME: %s" % str(link.sent))
	check(app.hud.info.present_text().begins_with("Nothing observed"), "the room panel says the ghost sees no one")
	await send(KEY_D, 0, KEY_NONE, false, true)
	check(app.body_view.current == "5", "Alt+D steps the ghost east: %s" % app.body_view.current)
	# The body can still be moved by the game while the ghost is out.
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	check(app.body_view.body_room == "1" and app.body_view.current == "5", "a report while the ghost is out moves only the body")
	await alt(false)
	check(not app.body_view.peeking and not app.ghost.visible, "letting go of Alt brings the ghost back")
	check(app.body_view.current == "1", "to wherever the body now is: %s" % app.body_view.current)

	# The way out of a fight is on the pad as well, and means the same with a drop-down or the
	# room menu open, which are windows of their own and take the keys before the map does.
	await fight_keys(link)

	# Speech over GMCP is counted, not copied: the Comms tab has the same line from MUME's markup.
	var comms_before: int = app.console.lines_of("comms").size()
	link.feed([["Comm.Channel.Text", {"channel": "tells", "talker": "Gandalf", "text": "Gandalf tells you 'Fly!'"}]])
	link.feed([["Room.Known.Add", {"id": 1}]])
	check(int(app.session_controller.relayed_unread.get("Comm.Channel.Text tells", 0)) == 1, "channel speech reaches its stub: %s" % str(app.session_controller.relayed_unread))
	check(app.console.lines_of("comms").size() == comms_before, "and is not written to Comms a second time")
	check(int(app.session_controller.relayed_unread.get("Room.Known.Add", 0)) == 1, "the known rooms reach theirs")

	# Observing: nothing may be sent, and the key says why.
	link.driving = false
	var observed_before: int = link.sent.size()
	await send(KEY_W, 119)
	check(link.sent.size() == observed_before and app.body_view.current == "1", "an observer's key sends nothing and moves nothing")
	check("Alt" in app.contexts.ui.notice(), "and says Alt still looks around: %s" % app.contexts.ui.notice())
	link.driving = true

	# The Exits menu takes the way through MUME while driving, like a movement key.
	var sent_before: int = link.sent.size()
	app.hud.menu.popup_of("Minimap/Map/Go through").id_pressed.emit(0)
	await settle()
	check(link.sent.size() == sent_before + 1 and app.body_view.current == "1", "an exit chosen from the menu is sent to MUME: %s" % str(link.sent))
	# A room the explorer goes to on its own is not where MUME has the player: a spirit, until
	# MMapper reports again.
	app.navigator.request_room("5", true)
	await settle()
	check(app.body_view.body_room == "5" and app.actor.spirit, "a relocation of the explorer's own leaves the body a spirit")
	app.session_controller.on_remote_position(position_at(app.catalogue, "1"))
	await settle()
	check(app.body_view.body_room == "1" and not app.actor.spirit, "and MMapper's next report brings back the real body")

	await away_checks(link)

	# Detached again: the explorer walks offline, and the body is drawn as itself.
	link.attached = false
	link.driving = false
	app.session_controller.on_link_state("disconnected")
	await settle()
	check(not app.actor.spirit and not app.body_view.body_confirmed, "with the session gone the body is no spirit: offline it walks as itself")
	await send(KEY_D, 100)
	check(app.body_view.current == "5", "and D walks east on the explorer's own: %s" % app.body_view.current)
	await alt(true)
	await send(KEY_A, 0, KEY_NONE, false, true)
	check(app.body_view.current == "1" and not app.body_view.peeking, "Alt with no session simply walks: %s" % app.body_view.current)
	await alt(false)
	check(app.body_view.current == "1", "and letting go changes nothing")

## How many MMapper.Input.Quiet packages asked for the level so far.
func level_notes() -> int:
	var count: int = 0
	for line: String in app.console.all_lines():
		if "MMXP" in line:
			if not "(auto: " in line or "> " in line:
				return -1
			count += 1
	return count

func level_asks(link: OfflineLink) -> int:
	return link.packages.filter(func(one: Array) -> bool: return one[0] == Protocol.MMAPPER_INPUT_QUIET and (one[1] as Dictionary).get("text") == LevelRequest.REQUEST).size()

## FIX.4: MUME goes back to its account menu after a rent or a quit with the connection open, and
## MMapper.Session.State's `game` says so. The figure, the crowd, the pile and the vitals go, the room
## panel says why, and MMapper's replayed position does not bring the body back; MUME's next Char.Name
## or Room.Info does. MUME itself going away does the same.
func away_checks(link: OfflineLink) -> void:
	var state: Dictionary = {"upstream": "connected", "role": "driving", "echo": true, "quiet": 1}
	link.feed([["MMapper.Session.State", state.merged({"game": "playing"})]])
	link.feed([["MMapper.Map.Position", position_at(app.catalogue, "1")]])
	link.feed([ProtocolFrames.room_chars_set([{"id": 7, "name": "a hungry wolf", "desc": "A hungry wolf is here."}])])
	link.feed([ProtocolFrames.char_vitals({"hp": 50.0, "maxhp": 60.0})])
	# FIX.714: the level request is an automatic command, held until the room and its people are known, the vitals
	# come, the last command is answered and five quiet seconds pass (SessionGate.auto_wait()). No MUME prompts here:
	# every command counts as answered, and quiet() moves the gate's clock on (FIX.743, as FIX.741 for the log off).
	var gate: SessionGate = app.contexts.session.gate
	var seconds: Callable = gate.clock
	var skipped: Array[float] = [0.0]
	gate.clock = func() -> float: return float(seconds.call()) + skipped[0]
	gate.answered_source = func() -> bool: return true
	var automatic: AutoCommands = app.session_controller.auto_commands
	automatic.clock = func() -> int: return 0
	await settle()
	skipped[0] += 10.0
	await settle()
	check(app.actor.visible and not app.actor.spirit and app.body_view.body_room == "1", "playing, the body stands solid in room 1")
	check(not app.room_chars.occupants.is_empty() and not app.vitals.vitals.is_empty(), "with a wolf beside it and its pools known")
	# FIX.14: coming into the game asks MUME quietly for the level, experience and travel points.
	check(level_asks(link) == 1, "entering the game sends the level request once, as a quiet command: %s" % str(link.packages))
	app.console.auto_filter.set_transcript_shown(true)
	check(level_notes() == 1, "and the transcript notes it once as automatic, never as typed: %d" % level_notes())
	link.feed([["MMapper.Session.State", state.merged({"game": "playing"})]])
	check(level_asks(link) == 1 and not link.sent.has(LevelRequest.REQUEST), "a second session state while playing asks nothing more, and nothing is typed")

	# Rented: everything observed goes, and the panel says so.
	link.feed([["MMapper.Session.State", state.merged({"game": "rented"})]])
	await settle()
	check(app.game_away == "rented", "a rent is taken in: '%s'" % app.game_away)
	check(not app.actor.visible and not app.occupants.visible and not app.objects_view.visible, "the figure is not drawn after a rent")
	check(not app.body_view.body_confirmed, "and the body is no longer confirmed anywhere")
	check(app.room_chars.occupants.is_empty(), "the crowd is cleared")
	check(app.vitals.vitals.is_empty(), "the vitals are cleared")
	check(app.hud.info.title.text.begins_with("Rented"), "the room panel says Rented: '%s'" % app.hud.info.title.text)
	check("rented" in app.console.status.text, "the session line says rented: '%s'" % app.console.status.text)
	# The menu after the rent is still the rent, as MMapper keeps it; a bare menu is "At the menu".
	link.feed([["MMapper.Session.State", state.merged({"game": "menu"})]])
	await settle()
	check(app.game_away == "menu" and app.hud.info.title.text.begins_with("At the menu"), "the menu is shown as the menu: '%s'" % app.hud.info.title.text)
	check(not app.actor.visible, "and the figure stays away")
	# MMapper replays its last position to a frontend attaching now: no body stands there.
	link.feed([["MMapper.Map.Position", position_at(app.catalogue, "3")]])
	await settle()
	check(not app.actor.visible and app.body_view.body_room == "1" and not app.body_view.body_confirmed, "a position while at the menu brings nothing back")

	# Logging in again: Char.Name brings the figure back, a spirit until MMapper says where.
	link.feed([ProtocolFrames.frame(Protocol.CHAR_NAME, {"name": "Testa", "fullname": "Testa the Tester"})])
	await settle()
	check(app.game_away.is_empty() and app.actor.visible and app.actor.spirit, "Char.Name brings the figure back, as a spirit")
	link.feed([["MMapper.Map.Position", position_at(app.catalogue, "1")]])
	await settle()
	check(not app.actor.spirit and app.body_view.body_room == "1", "and the next position makes it solid")

	# Quit, then Room.Info: MUME's own word that a character is in the game again.
	link.feed([["MMapper.Session.State", state.merged({"game": "quit"})]])
	await settle()
	check(app.game_away == "quit" and not app.actor.visible and app.hud.info.title.text.begins_with("Quit"), "a quit is shown as a quit")
	link.feed([["Room.Info", {"id": 1, "name": "test"}]])
	await settle()
	check(app.game_away.is_empty() and app.actor.visible, "Room.Info brings the figure back")
	link.feed([["MMapper.Session.State", state.merged({"game": "playing"})]])
	link.feed([["MMapper.Map.Position", position_at(app.catalogue, "1")]])
	var notes_asked: int = automatic.said
	# In again: the gate waits for the people and the vitals afresh, then the quiet seconds (FIX.714, FIX.743).
	link.feed([ProtocolFrames.room_chars_set([]), ProtocolFrames.char_vitals({"hp": 50.0, "maxhp": 60.0})])
	await settle()
	skipped[0] += 10.0
	await settle()
	check(level_asks(link) == 2 and automatic.said > notes_asked and level_notes() == 1,
		"back in the game after the quit it asks again, quietly: %s" % str(link.packages))

	# MUME going away under MMapper clears the same things; its coming back undoes it.
	link.feed([ProtocolFrames.room_chars_set([{"id": 8, "name": "a crow", "desc": "A crow is here."}])])
	link.feed([ProtocolFrames.char_vitals({"hp": 40.0, "maxhp": 60.0})])
	link.feed([["MMapper.Session.State", {"upstream": "disconnected", "role": "driving", "echo": true, "game": "unknown"}]])
	await settle()
	check(app.game_away == "gone" and not app.actor.visible, "MUME disconnecting takes the figure away: '%s'" % app.game_away)
	check(app.room_chars.occupants.is_empty() and app.vitals.vitals.is_empty(), "and the crowd and the vitals")
	check(app.hud.info.title.text.begins_with("Disconnected"), "the room panel says Disconnected: '%s'" % app.hud.info.title.text)
	link.feed([["MMapper.Session.State", {"upstream": "disconnected", "role": "driving", "echo": true}]])
	await settle()
	check(app.game_away == "gone", "a second disconnected state changes nothing")
	link.feed([["MMapper.Session.State", state]])
	link.feed([["MMapper.Map.Position", position_at(app.catalogue, "1")]])
	await settle()
	check(app.game_away.is_empty() and app.actor.visible and not app.actor.spirit, "MUME back and a position: the body stands again")
