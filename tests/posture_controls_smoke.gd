# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var button: Button
var menu: PopupMenu

func _initialize() -> void:
	call_deferred("run")

func click(point: Vector2, mouse: MouseButton) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = mouse
		event.button_mask = (1 << (mouse - 1)) if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func press(mouse: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await click(button.get_global_rect().get_center(), mouse)

func offered() -> PackedStringArray:
	var labels: PackedStringArray = []
	for at: int in range(menu.item_count):
		labels.append(menu.get_item_text(at))
	return labels

func choose(label: String) -> void:
	for at: int in range(menu.item_count):
		if menu.get_item_text(at) == label:
			menu.id_pressed.emit(menu.get_item_id(at))
	menu.hide()
	await process_frame

func stand_as(vitals: Dictionary) -> void:
	link.feed([ProtocolFrames.char_vitals(vitals)])
	await settle(3)

func run() -> void:
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle(3)
	var console: ConsolePanel = app.console
	button = console.find_child("PostureButton", true, false) as Button
	if button == null:
		check(false, "the command line has a posture button")
		end_test(1)
		return
	menu = button.find_child("PostureMenu", true, false) as PopupMenu
	placed(console)
	check(button.is_visible_in_tree() and button.disabled and not button.tooltip_text.is_empty(),
		"before MUME says how the player stands it is greyed and says why: %s" % button.tooltip_text)

	await stand_as({"hp": 90, "maxhp": 100, "position": "standing"})
	await opens(console)
	await portrait()
	await sleeping()
	await riding()

	await stand_as({"position": "dead"})
	check(button.is_visible_in_tree() and button.disabled and "dead" in button.tooltip_text.to_lower(),
		"the dead get the button greyed with the reason: %s" % button.tooltip_text)
	link.sent.clear()
	await press()
	check(not menu.visible and link.sent.is_empty(), "and it does nothing: %s" % [link.sent])
	if not failed:
		print("PASS: the posture menu stands beside the smiley on the command line")
	end_test(1 if failed else 0)

func placed(console: ConsolePanel) -> void:
	var smiley: Button = console.emote_button
	check(button.get_parent() == smiley.get_parent() and button.get_index() == smiley.get_index() + 1,
		"the button is right beside the smiley's")
	check(button.size == smiley.size and button.focus_mode == Control.FOCUS_NONE,
		"the same size, and it keeps the keys away: %s, %s" % [button.size, smiley.size])
	check(button.icon != null and button.icon != smiley.icon, "with a picture of its own")

func opens(console: ConsolePanel) -> void:
	check(not button.disabled, "standing, it can be pressed")
	console.focus_input()
	await settle()
	link.sent.clear()
	for mouse: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		await press(mouse)
		check(menu.visible and offered() == PackedStringArray(["Stand", "Rest", "Sit", "Sleep"]),
			"a click offers stand, rest, sit and sleep: %s" % offered())
		var over: Rect2 = button.get_global_rect()
		check(menu.position.y + menu.size.y <= over.position.y + 1.0 and menu.position.y >= 0
			and menu.position.x >= 0 and menu.position.x + menu.size.x <= root.size.x,
			"the menu opens upwards, on the screen: %s %s over %s" % [menu.position, menu.size, over])
		menu.hide()
		await settle()
		check(console.input.has_focus(), "the command line has the keys again")
	check(link.sent.is_empty(), "opening the menu sends nothing: %s" % [link.sent])
	for label: String in ["Stand", "Rest", "Sit", "Sleep"]:
		await press()
		await choose(label)
	check(link.sent == ["stand", "rest", "sit", "sleep"], "each entry runs its command: %s" % [link.sent])

func portrait() -> void:
	var frame: UnitFrame = app.hud.frame
	check(frame.find_children("*", "PopupMenu", true, false).is_empty()
		and frame.find_child("Posture", true, false) == null, "the avatar's frame has no posture control")
	var said: String = frame.state
	var after: float = frame.effects.position.x
	frame.set_state("")
	var bare: float = frame.effects.position.x
	frame.set_state(said)
	check(is_equal_approx(after - bare, UnitFrame.state_lead(frame, said)),
		"the effects follow the word with no gap: %s" % (after - bare))
	await click(frame.effects.global_position + Vector2(bare - after + 4.0, 4.0), MOUSE_BUTTON_LEFT)
	check(not menu.visible, "and a click on the word opens nothing")

func sleeping() -> void:
	await stand_as({"position": "sleeping"})
	await press()
	check(offered() == PackedStringArray(["Wake", "Stand"]), "asleep, waking and standing are offered: %s" % offered())
	link.sent.clear()
	await choose("Wake")
	check(link.sent == ["wake"], "and it runs wake: %s" % [link.sent])
	link.sent.clear()
	await press()
	await choose("Stand")
	check(link.sent == ["wake", "stand"], "Stand from sleep runs wake, then stand: %s" % [link.sent])

func riding() -> void:
	await stand_as({"position": "standing", "ride": true})
	check(not button.disabled and "dismount" in button.tooltip_text.to_lower(),
		"riding, the button says it dismounts: %s" % button.tooltip_text)
	link.sent.clear()
	for mouse: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		await press(mouse)
	check(link.sent == ["dismount", "dismount"] and not menu.visible,
		"riding, a left and a right click each dismount: %s" % [link.sent])
	await stand_as({"ride": false})
