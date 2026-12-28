# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var sent: PackedStringArray = []

func _initialize() -> void:
	call_deferred("run")

func click(point: Vector2, button: MouseButton) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.button_mask = (1 << (button - 1)) if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func offered(menu: PopupMenu) -> PackedStringArray:
	var labels: PackedStringArray = []
	for at: int in range(menu.item_count):
		labels.append(menu.get_item_text(at))
	return labels

func choose(frame: UnitFrame, label: String) -> void:
	for at: int in range(frame.posture_menu.item_count):
		if frame.posture_menu.get_item_text(at) == label:
			frame.posture_menu.id_pressed.emit(frame.posture_menu.get_item_id(at))
	frame.posture_menu.hide()
	await process_frame

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	await settle()
	hud.layout(Vector2(1920, 1080))
	var frame: UnitFrame = hud.frame
	check(not frame.posture.visible, "no control before MUME says how the player stands")
	frame.run = func(command: String) -> void: sent.append(command)
	check(not frame.posture.visible, "nor with nothing said yet")
	frame.set_state(AvatarState.STANDING)
	await settle()
	check(frame.posture.visible and frame.posture.get_global_rect().has_area(), "the state word is a button")
	var middle: Vector2 = frame.posture.get_global_rect().get_center()
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		await click(middle, button)
		check(frame.posture_menu.visible and offered(frame.posture_menu) == PackedStringArray(["Stand", "Rest", "Sit", "Sleep"]),
			"a click offers stand, rest, sit and sleep: %s" % offered(frame.posture_menu))
		frame.posture_menu.hide()
		await process_frame
	check(sent.is_empty(), "opening the menu sends nothing: %s" % sent)
	for label: String in ["Stand", "Rest", "Sit", "Sleep"]:
		await click(middle, MOUSE_BUTTON_LEFT)
		await choose(frame, label)
	check(sent == PackedStringArray(["stand", "rest", "sit", "sleep"]), "each entry runs its command: %s" % sent)

	sent.clear()
	frame.set_state(AvatarState.SLEEPING)
	await click(frame.posture.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	check(offered(frame.posture_menu) == PackedStringArray(["Wake", "Stand"]), "asleep, waking and standing are offered")
	await choose(frame, "Wake")
	check(sent == PackedStringArray(["wake"]), "and it runs wake: %s" % sent)
	sent.clear()
	await click(frame.posture.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	await choose(frame, "Stand")
	check(sent == PackedStringArray(["wake", "stand"]), "Stand from sleep runs wake, then stand: %s" % sent)

	sent.clear()
	frame.set_state(AvatarState.RIDING)
	await settle()
	check(frame.state_room() > UnitFrame.state_lead(frame, frame.state) and "dismount" in frame.posture.tooltip_text,
		"riding, a mark and a tooltip say the word dismounts: %s" % frame.posture.tooltip_text)
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		await click(frame.posture.get_global_rect().get_center(), button)
	check(sent == PackedStringArray(["dismount", "dismount"]) and not frame.posture_menu.visible,
		"riding, a left and a right click each dismount: %s" % sent)

	frame.set_state(AvatarState.DEAD)
	check(not frame.posture.visible, "no control for the dead")
	hud.grip.free()
	hud.queue_free()
	await settle(2)
	print("posture controls smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
