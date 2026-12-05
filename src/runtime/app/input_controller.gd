class_name InputController
extends RefCounted

# Where the keys and the mouse go in the explorer (src/runtime/app/map_explorer.gd): the keys read ahead of the GUI (the
# contexts over play, the global keys, the movement pad), every other key's bound command run (InputBindings, CommandRunner.run_bound(); FEAT.365),
# the built-ins that need the camera and the windows (#walk, #ghost, #view, #turn, #window, #target ...), Escape's order, the
# clicks on the world -- a target picked, an escape that way --, the keys on an open menu, and the help text that
# lists them. Moved out of the explorer as it was (docs/current/architecture.md, "Split files"), with the state only it keeps,
# so that the routing of a keystroke is read in one place; the explorer's _input(), _unhandled_input() and
# _unhandled_key_input() hand their events here. What a key does -- a step, the views, the windows -- belongs to
# whoever owns it, and is reached through the explorer.

## The explorer's ports (Contexts, ARCH.17): the HUD, the console, the figures, the map and the body's eyes.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var commands: CommandRunner
var session_controller: SessionController
var camera_controller: CameraController
var navigator: Navigator
var room_menu: RoomMenu
var thing_card: ThingCard
var zones: ZoneController
var profiles_controller: ProfilesController
var document: OverlayDocument
var editor: OverlayEditor
var search: LineEdit
var mob_panel: MobPanel
var collector: Collector
var map_picker: FileDialog
var overlay_picker: FileDialog
var save_picker: FileDialog

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## A right press in the first-person view with the pointer free, not yet let go: let go, it opens the
## room menu, as a right click on the map does. Only Escape takes the pointer back for looking (the
## user, 2026-09-30: the right button to look around was a bad idea; holding Ctrl is an idea, 9.11).
var _right_hold: bool = false

## A held key aims (`#aim`, shipped `hold:Space=#aim flee`), and whether a click came while it was: let go, its command
## (flee) runs; a hold with a click on a room escapes that way instead, and the command does not run (the user,
## 2026-10-01). A hold cut off (the window lost the keyboard) flees nobody.
var _aiming: bool = false
var _aim_clicked: bool = false

## When each key's command runs and the one release each press gets (FEAT.478): every key event goes through it.
var presses := KeyPresses.new()

## The word of the door row's current door (DoorRow, the door the player picked or the room's first: one current
## door for the keys and the buttons alike), for the followers' order row: its name or MUME's own word for any door,
## "exit". Where the row has none: the door the client offers in the body's room (MapDoorWord, by the Discovery
## setting: FEAT.369), the one the body faces where there are several; "" in a room with no door offered.
func door_word() -> String:
	var picked: Dictionary = ports.ui.hud.doors.door() if ports.ui.hud != null and ports.ui.hud.doors != null else {}
	if not picked.is_empty():
		return DoorRow.word_of(picked)
	var here: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(here):
		return "exit"
	var names: String = session_controller.door_names() if session_controller != null else DiscoveryOptions.DOOR_NAMES_FOUND
	var doors: Array[String] = MapDoorWord.offered_ways(ports.map.catalogue(), here, names)
	if doors.is_empty():
		return ""
	var way: String = doors[0]
	if doors.size() > 1:
		var facing: Vector3 = ports.body.facing()
		var faced: String = ("east" if facing.x > 0.0 else "west") if absf(facing.x) > absf(facing.z) else ("south" if facing.z > 0.0 else "north")
		if faced not in doors:
			return "exit"
		way = faced
	return MapDoorWord.word(ports.map.catalogue(), here, way, names)

## Whether a text field other than the command line is being typed into. Those take the keypad
## as digits: a room id is typed into the search, numbers into the editor's fields.
func editing_field() -> bool:
	return search.is_editing() or editor.editing_text() or mob_panel.typing() or profiles_controller.profile_typing() \
		or feature_typing() or (ports.ui.account_screen() != null and ports.ui.account_screen().typing()) \
		or (ports.ui.login_dialog() != null and ports.ui.login_dialog().typing())

## Hook: whether any feature with a typing() says one of its fields is being typed into.
func feature_typing() -> bool:
	for feature: Node in ports.ui.features:
		if feature.has_method("typing") and TypedRead.flag_of(feature.call("typing")):
			return true
	return false

## Whether the account screen (the characters to play) stands.
func account_open() -> bool:
	return ports.ui.account_screen() != null and ports.ui.account_screen().visible

func pickers_open() -> bool:
	return map_picker.visible or overlay_picker.visible or save_picker.visible

func _input(event: InputEvent) -> void:
	# Every release is read here, ahead of everything: it can land on any control, and a held key's release (Alt's
	# ghost home, Space's flee, a combo) must never be lost (KeyPresses, HeldKeys).
	var released := event as InputEventKey
	if released != null and not released.pressed:
		run_presses(presses_of().release(released))
		return
	# A mouse press on the view that a Binding of the play context names (TODO 9.7): "Left on mob", "Mouse 4" ...,
	# ahead of the view's own handling; one no Binding names goes on to it (the camera, the room menu).
	if event is InputEventMouseButton:
		# Zoomed out, a left click on a Zone opens its card (FEAT.6); at a play distance it is never taken.
		var press := event as InputEventMouseButton
		if zones.mouse(press):
			ports.ui.viewport().set_input_as_handled()
			return
		if not pickers_open() and commands.mouse(press):
			ports.ui.viewport().set_input_as_handled()
		return
	# Runs ahead of the GUI, which is the only place a key can be taken away from a text field: the contexts over
	# play (the top-most dialog's, the field typed into's), the global keys, which work while a field is typed into,
	# and the movement pad. The keypad is read by physical position so that it means the same with Num Lock off, and it
	# keeps moving the character while the command line is being typed into: in a MUD the hands stay on the command line
	# and the keypad is the movement pad, so the field never sees these keys. The search field is the exception -- a
	# room id is typed there, keypad digits included. Modal file pickers keep everything. Which keys are the pad's is
	# the resolver's word (InputBindings.pad_command()): the keypad chords the play context binds.
	if not event is InputEventKey or not event.is_pressed(): return
	if pickers_open(): return
	var key: InputEventKey = event
	# A repeat never runs; one of a key held here is swallowed (held, Escape closes one window, not one a repeat).
	if key.is_echo():
		if presses_of().held.of_key(key) != null:
			ports.ui.viewport().set_input_as_handled()
		return
	for context: String in commands.input_contexts() + [InputBindings.GLOBAL]:
		if press_in(key, context):
			return
	var pad: String = bindings().pad_command(key)
	# The pad's Enter is the Enter of the start, offline, profile and account screens, which read it themselves.
	if (ports.ui.profile_open() or account_open()) and key.physical_keycode == KEY_KP_ENTER:
		return
	# While the profile screen is open the movement pad acts on nothing, and its digits are no part of a MUME name.
	if ports.ui.profile_open() and not pad.is_empty():
		ports.ui.viewport().set_input_as_handled()
		return
	# The editor's fields take numbers, keypad digits included, as the search field does.
	if editing_field(): return
	if bindings().on_pad(key):
		press_in(key, InputBindings.PLAY)

## A key press in one context through KeyPresses: what it runs run, and true when the context took it (the GUI then
## never sees it). `guarded`: a play key off the pad, whose press waits while a window shades the world (may_press()).
func press_in(key: InputEventKey, context: String, guarded: bool = false) -> bool:
	var result: Dictionary = presses_of().press(key, context, keyboard_owner())
	var runs: Array = result["run"]
	for entry: Dictionary in runs:
		if guarded and entry["hold"] != null and not may_press(str(entry["command"]), key):
			continue
		run_one(entry)
	var taken: bool = result["taken"] == true
	if taken:
		ports.ui.viewport().set_input_as_handled()
	return taken

## Runs what KeyPresses said, in order.
func run_presses(runs: Array[Dictionary]) -> void:
	for entry: Dictionary in runs:
		run_one(entry)

## One command of a key, with its Hold as the running binding's (CommandRunner.holding: `#aim`, `#peek` read it).
func run_one(entry: Dictionary) -> void:
	commands.holding = entry["hold"]
	commands.run_bound(str(entry["command"]))
	commands.holding = null

## KeyPresses with the one resolver.
func presses_of() -> KeyPresses:
	presses.bindings = bindings()
	return presses

## Who has the keyboard: the top-most dialog and the text field with the caret, as one word. A change while keys are
## held ends them (watch_holds()).
func keyboard_owner() -> String:
	var top: Control = DialogStack.top(ports.ui.viewport().get_tree())
	var focused: Control = ports.ui.viewport().gui_get_focus_owner()
	var field: bool = focused is LineEdit or focused is TextEdit
	return "%d/%d" % [top.get_instance_id() if top != null else 0, focused.get_instance_id() if field else 0]

## Every held key let go as cancelled (FEAT.478): the window lost the keyboard, the link went down. Each Hold's end
## runs once, told it was cut off; `release:` bindings run (Alt's: the ghost home); nothing collected fires.
func cancel_holds() -> void:
	run_presses(presses_of().cancel())

## Once a frame while a key is held: a dialog or a text field that took the keyboard since ends every hold.
func watch_holds() -> void:
	if presses.held.is_empty() or ports.ui.hud == null:
		return
	if keyboard_owner() != presses.owner:
		cancel_holds()

## #aim COMMAND, from a held key: while it is down a left click escapes towards the room clicked; at its end COMMAND
## runs, unless a click came or the hold was cut off. Says what was wrong, "" when it aims.
func aim(args: String, hold: HeldKeys.Hold) -> String:
	if hold == null:
		return "bind it to a held key (hold:Space=#aim flee)"
	_aiming = true
	_aim_clicked = false
	var command: String = args.strip_edges()
	hold.on_end(func(ended: HeldKeys.Hold) -> void:
		_aiming = false
		if not ended.cancelled and not _aim_clicked and not command.is_empty():
			commands.run_bound(command))
	return ""

## The one resolver of keys and clicks (the HUD's).
func bindings() -> InputBindings:
	return ports.ui.hud.bindings

## Play escape (TODO 9.7, 9.11), the play context's Escape: #back. Close dialog (the top-most
## open window: CommandRunner.close_dialog(), DialogStack) and Leave field (the text field typed into) are the dialog
## and text contexts' Escape, read ahead of this in _input(); the overlay editor's selection is cleared by its own
## handler before this (OverlayEditor._unhandled_key_input), as are the character sheet and the trade windows, which
## read the key bound to #back themselves. Here, the first of these that applies:
##   1. the large map closes (giving the eyes back a pointer it took from them);
##   2. in the first-person view, and in third person with the mouse turning the camera (FEAT.307), the pointer is
##      freed, or taken back for looking when it is free;
##   3. in the map view the camera goes back to the character in the view chosen, as made (reset_view()), and
##      a panned minimap is recentred on the character.
## The order is the user's (2026-10-15, docs/tasks/play-readiness/spec.md): the large map, then the first-person
## look, then the camera reset; ESCAPE_MAP_FIRST false would swap 1 and 3.
func escape() -> void:
	# Swapped, a map view off the character is reset first, with the large map left open, and the
	# next press closes the map.
	var reset_first: bool = not ESCAPE_MAP_FIRST and not ports.body.first_person() and not view_at_rest()
	if ports.ui.hud.map_large and not reset_first:
		camera_controller.set_large_map(false)
	elif ports.body.first_person() or camera_controller.mouse_looks():
		_right_hold = false
		ports.body.look.set_looking(not ports.body.look.looking)
	else:
		camera_controller.reset_view()
		ports.ui.hud.minimap.recentre()

## Whether Escape closes the large map before it resets the map camera (true, as built), or only
## once the camera is back on the character (false). The user, 2026-10-15: the large map first (TODO 9.11).
const ESCAPE_MAP_FIRST: bool = true

## Whether the map view is as Escape's reset leaves it: following the character at the default zoom,
## with the minimap on the character's room.
func view_at_rest() -> bool:
	return ports.body.rig.follow_enabled and is_equal_approx(ports.body.zoom_base(), camera_controller.chosen_base()) \
		and ports.ui.hud.minimap.pan == Vector2.ZERO

## The compass word each camera word stands for: a letter's step goes the way the camera faces in first and third
## person (forward is north in the high view).
const CAMERA_WORDS: Dictionary[String, String] = {"forward": "north", "back": "south", "left": "west", "right": "east",
	"up": "up", "down": "down"}

## #walk WAY and #ghost WAY: a step, or a ghost's look ahead. The camera words (forward, back, left, right) follow the
## camera in first person by its eyes and in third person by the orbit camera (ThirdPersonKeys); up and down follow
## where the eyes look in first person (a stair ahead), as the E and Q letters always did; the compass words (north,
## west, south, east) never turn. A bare direction bound to a key (the keypad's `north`, `up`) is a step as it stands.
## Says what was wrong, "" when it stepped.
func walk(args: String, ghost: bool) -> String:
	var word: String = args.strip_edges().to_lower()
	var compass: bool = word in ["north", "west", "south", "east"]
	if not compass and not CAMERA_WORDS.has(word):
		return "forward, back, left, right, up, down, or north, west, south, east"
	var direction: String = word if compass else CAMERA_WORDS[word]
	if not compass:
		if ports.body.first_person():
			direction = camera_controller.fps_direction(direction)
		elif camera_controller.third_keys.active():
			direction = camera_controller.third_keys.direction(direction)
	if not direction.is_empty():
		navigator.move_key(direction, ghost)
	return ""

## #view next|prev|first|third|high.
func view(args: String) -> String:
	match args.strip_edges().to_lower():
		"next": camera_controller.cycle_view(1)
		"prev", "previous": camera_controller.cycle_view(-1)
		"high": camera_controller.focus_room()
		"third": camera_controller.third_person()
		"first": camera_controller.first_person_view()
		_: return "next, prev, first, third or high"
	return ""

## #turn left|right: a quarter turn of the orbit camera, eased (FEAT.292).
func turn(args: String) -> String:
	match args.strip_edges().to_lower():
		"left": camera_controller.third_keys.turn(-1)
		"right": camera_controller.third_keys.turn(1)
		_: return "left or right"
	return ""

## #window WHICH: opens or closes a window; `line` takes the caret to the command line.
func window(args: String) -> String:
	var which: String = args.strip_edges().to_lower()
	match which:
		"line": ports.ui.console.focus_input()
		"map": camera_controller.toggle_large_map()
		"keys": commands.open_dialog()
		"settings": commands.main_menu.open_settings("")
		"grid":
			ports.map.window().toggle_grid()
			ports.ui.remember_settings()
		"inventory", "sheet", "skills":
			# The windows toggle themselves (inventory.gd, character_sheet.gd, skills_list.gd).
			var file: String = {"inventory": "inventory.gd", "sheet": "character_sheet.gd"}.get(which, "skills_list.gd")
			for feature: Node in ports.ui.features:
				var script: Script = feature.get_script()
				if script != null and script.resource_path.get_file() == file and feature.has_method("toggle"):
					feature.call("toggle")
		_: return "map, inventory, sheet, skills, keys, settings, grid or line"
	return ""

## #dev editor|mobs|collector: a developer's window, only while the Developer menu is on.
func developer_window(args: String) -> String:
	if not bindings().developer:
		return "the Developer menu is off (Settings › Data and logs › Developer menu)"
	match args.strip_edges().to_lower():
		"editor": document.toggle_editor()
		"mobs": mob_panel.toggle()
		"collector": collector.toggle()
		_: return "editor, mobs or collector"
	return ""

## #target next|prev|ally|friend|kind|label|a|b|c|clear: the fight's pick, in MUME's order; a label's figure.
func target(args: String) -> String:
	var targets: TargetState = ports.ui.combat.targets if ports.ui.combat != null else null
	var bar: TargetBar = ports.ui.hud.target if ports.ui.hud != null else null
	var which: String = args.strip_edges().to_lower()
	if targets == null:
		return "no fight line here"
	match which:
		"next": targets.cycle()
		"prev", "previous": targets.cycle(-1)
		"ally": targets.cycle(1, true)
		"friend": targets.cycle_friends()
		"kind": targets.cycle_kind()
		"clear": targets.select(-1)
		"label":
			if bar != null:
				bar.press_label()
		"a", "b", "c":
			if bar != null:
				bar.press_target(which)
		_: return "next, prev, ally, friend, kind, label, a, b, c, clear or a figure's word"
	return ""

## #assist: what the Assist button does, on the ally picked.
func assist() -> void:
	if ports.ui.hud != null and ports.ui.hud.target != null and ports.session.gate.playing():
		ports.ui.hud.target.press_assist()

## #rescue [worst]: the ally picked, else the opponent's buffer (TargetBar.key_rescue()); worst: the member worst off
## and being fought (TargetBar.press_save()).
func rescue(worst: bool) -> void:
	if ports.ui.hud == null or ports.ui.hud.target == null or not ports.session.gate.playing():
		return
	if worst:
		ports.ui.hud.target.press_save()
	else:
		ports.ui.hud.target.key_rescue()

## Space held and a left click at a point of the window: escape towards the room under it. Looking out
## of the eyes with the pointer taken there is no point to click, and the way the eyes face is meant.
func escape_click(point: Vector2) -> void:
	_aim_clicked = true
	if ports.body.look.looking and not ports.body.first_person():
		# Third person with the pointer held: towards the room in the middle of the screen, where the crosshair is.
		escape_towards(room_menu.room_at_screen(ports.ui.viewport().get_visible_rect().get_center()))
		return
	if ports.body.first_person() and ports.body.look.looking:
		var ahead: String = camera_controller.fps_direction("north")
		session_controller.sink.send("escape %s" % ahead if not ahead.is_empty() else "escape")
		return
	escape_towards(room_menu.room_at_screen(point))

## `escape` for the character's own room, `escape <direction>` for another: the direction of the exit
## that leads there, or for a room that is no neighbour the compass direction it lies in.
func escape_towards(picked: String) -> void:
	_aim_clicked = true
	var here: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	if picked.is_empty() or here.is_empty():
		ports.ui.flash("No room there to escape towards.")
		return
	if picked == here:
		session_controller.sink.send("escape")
		return
	session_controller.sink.send("escape %s" % direction_towards(here, picked))

## The way from one room towards another: the exit that leads there, else the compass direction of
## where it is drawn.
func direction_towards(here: String, there: String) -> String:
	for direction: String in ports.map.catalogue().exits_of(here):
		if there in ExitRule.of_room(ports.map.catalogue().rooms, here, direction):
			return direction
	var delta: Vector3 = ports.map.window().center(there) - ports.map.window().center(here)
	if absf(delta.x) > absf(delta.z):
		return "east" if delta.x > 0.0 else "west"
	return "south" if delta.z > 0.0 else "north"

func _unhandled_input(event: InputEvent) -> void:
	# A press that gets this far was stopped by no control, so it landed on the world. That
	# is the way out of the command line with the mouse. The engine alone only hides the
	# focus ring on such a click and leaves the field taking keys, which looks like leaving
	# without being it. The wheel is left alone so that zooming does not cost the caret.
	if event is InputEventMouseMotion:
		return
	if not event is InputEventMouseButton: return
	var button: InputEventMouseButton = event
	# The right button let go: a right click, which opens the room menu under the pointer, as on the
	# map.
	if button.button_index == MOUSE_BUTTON_RIGHT and not button.pressed:
		if _right_hold:
			_right_hold = false
			if ports.body.first_person() and not ports.body.look.looking and not ports.ui.hud.map_large:
				room_menu.show_room_context(button.position)
			ports.ui.viewport().set_input_as_handled()
		return
	if not button.pressed: return
	# A key aiming (Space held): the click is where to escape to, not whom to pick.
	if _aiming and button.button_index == MOUSE_BUTTON_LEFT:
		ports.ui.viewport().gui_release_focus()
		escape_click(button.position)
		ports.ui.viewport().set_input_as_handled()
		return
	if button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		ports.ui.viewport().gui_release_focus()
		# In the first-person view nothing is picked at the edges of the large map, whose pointer it is.
		if ports.body.first_person() and ports.ui.hud.map_large:
			ports.ui.viewport().set_input_as_handled()
			return
		# With the pointer free a left click picks as on the map, below, and does not take the pointer
		# back (FIX.5): only Escape does that.
		if ports.body.first_person() and button.button_index == MOUSE_BUTTON_RIGHT and not ports.body.look.looking:
			_right_hold = true
			ports.ui.viewport().set_input_as_handled()
			return
	# A left click on a figure (its target pick, its card) or a container is a Binding of the play context now
	# ("Left on mob", "Left on item": data/profiles/default/bindings.txt), answered in _input() by CommandRunner.mouse().

## A figure selected by a left click, on it in the scene or on its row of the room card: it is said to have been
## clicked (RoomOccupants.figure_clicked, which for one of the player's own is a click on its frame), it becomes the
## selection (TargetState.shown: the target is `#target`'s), and its card goes up beside it (ThingCard.click_figure():
## not in a fight, where the click only selects). Nothing is sent, but for the inn's price, which a click on an
## innkeeper asks once a visit (ThingCard.price_on_click()).
func select_figure(id: int) -> void:
	ports.session.occupants.figure_clicked.emit(id)
	ports.ui.combat.targets.show(id)
	thing_card.click_figure(id)

## A press on a row of the room card (InfoBar.row_pressed). FIX.239 (the user, 2026-10-17: "Left click in room info and
## left click in the world (right click, middle click etc) is the same as in the world"): on a figure's row every button
## runs the figure's mouse Binding as a click on it in the world does (CommandRunner.figure_press(): Left the selection
## and its card, Right the details dialog, a player's own rebinding included); a thing's row answers its left click as
## before (row_clicked()).
func row_pressed(kind: StringName, key: Variant, press: InputEventMouseButton) -> void:
	ports.ui.viewport().gui_release_focus()
	if kind == InfoBar.PERSON and key is int and ports.session.room_chars.occupants.has(key):
		var figure: int = key
		if not commands.figure_press(figure, press) and press.button_index == MOUSE_BUTTON_LEFT:
			select_figure(figure)
	elif press.button_index == MOUSE_BUTTON_LEFT:
		row_clicked(kind, key)

## A click on a row of the room card (InfoBar.row_clicked): the command line lets go of the keys, as at a click on
## the world. A person's row picks the figure and opens its card, as a click on it in the scene does; a thing's
## row opens the thing's card, in a fight too. Nothing is sent, but for the inn's price (select_figure()).
func row_clicked(kind: StringName, key: Variant) -> void:
	ports.ui.viewport().gui_release_focus()
	if kind == InfoBar.PERSON and key is int and ports.session.room_chars.occupants.has(key):
		var person: int = key
		select_figure(person)
	elif kind == InfoBar.THING and key is int:
		var thing: int = key
		thing_card.click_thing(thing)

## Whether a key aims (Space held): a click then says where to escape to, and opens no card (ThingCard.held).
func flee_held() -> bool:
	return _aiming

static func modified(key: InputEventKey) -> bool:
	return key.ctrl_pressed or key.alt_pressed or key.meta_pressed

## The movement pad on an open drop-down or the room menu: the menu closes, with the menus it hangs
## from, and the key does what it does anywhere else. The menu keeps every other key.
func popup_input(event: InputEvent, popup: PopupMenu) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo(): return
	var key: InputEventKey = event
	var pad: String = bindings().pad_command(key)
	# The pad's Enter is the Enter of the start, offline, profile and account screens, which read it themselves.
	if (ports.ui.profile_open() or account_open()) and key.physical_keycode == KEY_KP_ENTER:
		return
	if pad.is_empty(): return
	popup.set_input_as_handled()
	popup.hide()
	ports.ui.hud.menu.hide_popups()
	search.release_focus()
	commands.run_bound(pad)

func _unhandled_key_input(event: InputEvent) -> void:
	if ports.ui.input_debug() and event is InputEventKey and event.is_pressed():
		var pressed: InputEventKey = event
		var focus_owner: Control = ports.ui.viewport().gui_get_focus_owner()
		print("[unhandled] key=%d unicode=%d shift=%s ctrl=%s alt=%s meta=%s owner=%s editing=%s" % [
			pressed.keycode, pressed.unicode, pressed.shift_pressed, pressed.ctrl_pressed,
			pressed.alt_pressed, pressed.meta_pressed,
			"none" if focus_owner == null else focus_owner.name,
			focus_owner is LineEdit and (focus_owner as LineEdit).is_editing()])
	if pickers_open(): return
	# No hotkey, movement letter or Enter acts on the world while the profile screen is open.
	if ports.ui.profile_open(): return
	if not event is InputEventKey or not event.is_pressed() or event.is_echo(): return
	var key: InputEventKey = event
	# Which command a key is, and when it runs, is the resolver's and KeyPresses' word (FEAT.365, FEAT.478): no key
	# code is compared here. The movement pad is not repeated: _input claims it by physical position ahead of the GUI,
	# which is the one reading that survives Num Lock, and what it left alone (a field being typed into) is not a step.
	if bindings().on_pad(key): return
	# This handler only runs for events the GUI did not consume, so a field that is taking a keystroke has already
	# stopped it from arriving. Function keys and Ctrl chords a field refuses reach here even while the command line
	# is being typed into.
	press_in(key, InputBindings.PLAY, true)

## The groups whose keys always answer: moving, the camera and the windows. The others (a game line, the fight's
## cells and targets) wait while a window shades the world, and a key that would type a character waits while a
## line is being typed (FightKeys.line_busy(): the command line holds text), as the fight's keys always did.
const ALWAYS_ANSWER: Array[String] = ["Moving", "Camera", "Windows", "Text", "Rules", "Developer", "Project"]

func may_press(command: String, key: InputEventKey) -> bool:
	if bindings().group(command) in ALWAYS_ANSWER:
		return true
	var fight: FightKeys = ports.ui.hud.fight_keys() if ports.ui.hud != null else null
	if fight == null:
		return true
	return not fight.modal_open() and not (FightKeys.types_a_character(key) and fight.line_busy())
