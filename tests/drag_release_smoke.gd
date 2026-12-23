# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var resolver := InputBindings.new()

const ROLES: Array[Dictionary] = [
	{"name": "primary left", "button": MOUSE_BUTTON_LEFT, "shift": false, "alt": false},
	{"name": "shift left pan", "button": MOUSE_BUTTON_LEFT, "shift": true, "alt": false},
	{"name": "alt left orbit", "button": MOUSE_BUTTON_LEFT, "shift": false, "alt": true},
	{"name": "middle pan", "button": MOUSE_BUTTON_MIDDLE, "shift": false, "alt": false},
	{"name": "right orbit", "button": MOUSE_BUTTON_RIGHT, "shift": false, "alt": false},
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var refused: PackedStringArray = resolver.lay([])
	check(refused.is_empty(), "the shipped bindings lay: %s" % [refused])
	for role: Dictionary in ROLES:
		drag_ends_on_release_seen_first(role)
		drag_ends_on_release_seen_by_both(role)
		drag_ends_on_motion_without_button(role)
		drag_ends_on_focus_out(role)
		drag_ends_on_view_switch(role)
	middle_clicks()
	context_click()
	primary_click()
	print("Drag release smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func fresh() -> OrbitRig:
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.room_context_enabled = true
	var pointer := InputBindings.Pointer.new()
	pointer.bindings = resolver
	rig.pointer = pointer
	return rig

func button_event(role: Dictionary, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = role["button"]
	event.pressed = pressed
	event.shift_pressed = role["shift"]
	event.alt_pressed = role["alt"]
	event.position = Vector2(300.0, 200.0)
	event.button_mask = ((1 << (event.button_index - 1)) if pressed else 0) as MouseButtonMask
	return event

func motion_event(role: Dictionary, held: bool) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	var button: MouseButton = role["button"]
	event.shift_pressed = role["shift"]
	event.alt_pressed = role["alt"]
	event.button_mask = ((1 << (button - 1)) if held else 0) as MouseButtonMask
	event.position = Vector2(340.0, 230.0)
	event.relative = Vector2(40.0, 30.0)
	return event

func send(rig: OrbitRig, event: InputEvent) -> void:
	rig._input(event)
	rig.handle_event(event)

func state_of(rig: OrbitRig) -> Array[float]:
	return [rig.focus.x, rig.focus.z, rig.yaw, rig.pitch]

func moves(rig: OrbitRig, event: InputEvent) -> bool:
	var before: Array[float] = state_of(rig)
	send(rig, event)
	return state_of(rig) != before

func started(rig: OrbitRig, role: Dictionary) -> bool:
	send(rig, button_event(role, true))
	return moves(rig, motion_event(role, true))

func drag_ends_on_release_seen_first(role: Dictionary) -> void:
	var rig: OrbitRig = fresh()
	var label: String = role["name"]
	check(started(rig, role), "%s: a drag moves the camera while its button is held" % label)
	rig._input(button_event(role, false))
	check(not moves(rig, motion_event(role, true)), "%s: a release only the first look saw ends the drag, a stale mask moves nothing" % label)
	check(not moves(rig, motion_event(role, true)), "%s: and it stays ended" % label)
	rig.queue_free()

func drag_ends_on_release_seen_by_both(role: Dictionary) -> void:
	var rig: OrbitRig = fresh()
	var label: String = role["name"]
	check(started(rig, role), "%s: a drag moves the camera while its button is held" % label)
	send(rig, button_event(role, false))
	check(not moves(rig, motion_event(role, true)), "%s: a release both looks saw ends the drag, a stale mask moves nothing" % label)
	rig.queue_free()

func drag_ends_on_motion_without_button(role: Dictionary) -> void:
	var rig: OrbitRig = fresh()
	var label: String = role["name"]
	check(started(rig, role), "%s: a drag moves the camera while its button is held" % label)
	check(not moves(rig, motion_event(role, false)), "%s: a move with the button gone from its mask moves nothing" % label)
	check(not moves(rig, motion_event(role, true)), "%s: and the mask coming back with no press moves nothing" % label)
	rig.queue_free()

func drag_ends_on_focus_out(role: Dictionary) -> void:
	var rig: OrbitRig = fresh()
	var label: String = role["name"]
	check(started(rig, role), "%s: a drag moves the camera while its button is held" % label)
	rig.lose_pointer()
	check(not moves(rig, motion_event(role, true)), "%s: after focus out a stale mask moves nothing" % label)
	check(rig.pointer.held.is_empty(), "%s: and the pointer holds no button" % label)
	rig.queue_free()

func drag_ends_on_view_switch(role: Dictionary) -> void:
	var rig: OrbitRig = fresh()
	var label: String = role["name"]
	check(started(rig, role), "%s: a drag moves the camera while its button is held" % label)
	rig.set_map_input(false)
	rig.set_map_input(true)
	check(not moves(rig, motion_event(role, true)), "%s: after the map input was off, a stale mask moves nothing" % label)
	check(rig.pointer.held.is_empty(), "%s: and the pointer holds no button" % label)
	rig.queue_free()

func middle_clicks() -> void:
	for role: Dictionary in [ROLES[1], ROLES[3]]:
		var label: String = role["name"]
		var rig: OrbitRig = fresh()
		var clicks: Array[Vector2] = []
		rig.middle_clicked.connect(func(point: Vector2) -> void: clicks.append(point))
		send(rig, button_event(role, true))
		send(rig, button_event(role, false))
		check(clicks.size() == 1, "%s: a bare click emits middle_clicked once: %s" % [label, clicks])
		send(rig, button_event(role, true))
		rig._input(button_event(role, false))
		rig.handle_event(button_event(role, false))
		check(clicks.size() == 2, "%s: a click whose release the first look saw first still emits it: %s" % [label, clicks])
		send(rig, button_event(role, true))
		send(rig, motion_event(role, true))
		send(rig, button_event(role, false))
		check(clicks.size() == 2, "%s: a drag emits no click: %s" % [label, clicks])
		rig.queue_free()

func context_click() -> void:
	var role: Dictionary = ROLES[4]
	var rig: OrbitRig = fresh()
	var asked: Array[Vector2] = []
	rig.room_context_requested.connect(func(point: Vector2) -> void: asked.append(point))
	send(rig, button_event(role, true))
	rig._input(button_event(role, false))
	rig.handle_event(button_event(role, false))
	check(asked.size() == 1, "right: a click with the first look first asks for the room context: %s" % [asked])
	send(rig, button_event(role, true))
	send(rig, motion_event(role, true))
	send(rig, button_event(role, false))
	check(asked.size() == 1, "right: a drag asks for nothing: %s" % [asked])
	rig.queue_free()

func primary_click() -> void:
	var role: Dictionary = ROLES[0]
	var rig: OrbitRig = fresh()
	var before: Array[float] = state_of(rig)
	send(rig, button_event(role, true))
	send(rig, button_event(role, false))
	check(state_of(rig) == before, "primary left: a click moves nothing")
	rig.queue_free()
