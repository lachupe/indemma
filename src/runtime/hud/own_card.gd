class_name OwnCard
extends Control

const BUTTON_GAP: int = 4
const CLICK_SLACK: float = 6.0

var card := PanelContainer.new()
var row := HBoxContainer.new()
var buttons: Array[Button] = []
var shown: String = ""
var ctx: Contexts
var thing_card: ThingCard
var run: Callable = Callable()
var _camera_at := Transform3D()
var _room: String = ""
var _dismissed_frame: int = -1
var _pressed: bool = false
var _pressed_at := Vector2.ZERO
var _pressed_camera := Transform3D()
var _inputs: HudInputs

func _init() -> void:
	name = "OwnCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	HudStyle.keep_keys_away(card)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", BUTTON_GAP)
	card.add_child(row)
	add_child(card)
	_inputs = HudInputs.on(self, &"hud.own_card", refresh)
	_inputs.fact(standing_now)
	_inputs.fact(camera_transform)
	_inputs.fact(driving)
	_inputs.fact(func() -> Variant: return ctx.body.room() if ctx != null else "")
	_inputs.fact(func() -> Variant: return ctx != null and ctx.session.gate.in_fight_self())
	_inputs.process_mode = Node.PROCESS_MODE_DISABLED

func bind(contexts: Contexts, subjects: ThingCard, runner: Callable) -> void:
	ctx = contexts
	thing_card = subjects
	run = runner
	subjects.changed.connect(func(kind: StringName, _key: int) -> void:
		if kind != &"":
			close())

func avatar() -> AvatarState:
	return ctx.session.readers.avatar_state if ctx != null else null

func driving() -> bool:
	return ctx != null and ctx.session.gate.driving()

func standing_now() -> String:
	return avatar().player() if avatar() != null else ""

func up() -> bool:
	return visible

func may_open() -> bool:
	if ctx == null or ctx.body.first_person() or not thing_card.may_open(ThingCard.FIGURE):
		return false
	return not AvatarState.card_choices(standing_now()).is_empty()

func press(at: Vector2) -> void:
	if _dismissed_frame == Engine.get_process_frames():
		return
	_pressed = true
	_pressed_at = at
	_pressed_camera = camera_transform()

func release(at: Vector2) -> void:
	if not _pressed:
		return
	_pressed = false
	if at.distance_to(_pressed_at) <= CLICK_SLACK and camera_transform().is_equal_approx(_pressed_camera):
		open()

func open() -> bool:
	if not may_open():
		close()
		return false
	thing_card.close()
	shown = ""
	fill()
	_room = ctx.body.room()
	_camera_at = camera_transform()
	visible = true
	_inputs.process_mode = Node.PROCESS_MODE_INHERIT
	_inputs.touch()
	place()
	return true

func close() -> void:
	if not visible:
		return
	visible = false
	_inputs.process_mode = Node.PROCESS_MODE_DISABLED
	shown = ""

func camera_transform() -> Transform3D:
	var through: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return through.global_transform if through != null else Transform3D()

func fill() -> void:
	var at: String = standing_now()
	if at == shown:
		for button: Button in buttons:
			button.disabled = not driving()
		return
	shown = at
	buttons.clear()
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for label: String in AvatarState.card_choices(at):
		var button := Button.new()
		HudStyle.soft_button(button, label)
		button.name = label
		button.disabled = not driving()
		KeyHints.set_hint(button, " then ".join(AvatarState.posture_commands(label, at)))
		button.pressed.connect(choose.bind(label))
		row.add_child(button)
		buttons.append(button)
	if visible:
		resize()

func choose(label: String) -> void:
	if not run.is_valid() or not driving():
		return
	for command: String in AvatarState.posture_commands(label, shown):
		run.call(command)

func button_of(label: String) -> Button:
	return row.get_node_or_null(label) as Button

func place() -> void:
	var board: Hud = ctx.ui.hud
	var avoid: Array[Rect2] = []
	if board != null:
		avoid.assign([board.map_corner, board.frame.get_global_rect()])
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	card.size = extent
	card.position = ThingCard.beside(extent, thing_card.player_rect(), Rect2(), thing_card.world_rect(), avoid)

func resize() -> void:
	var corner: Vector2 = card.position
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	card.size = extent
	card.position = ThingCard.clamped(corner, extent, thing_card.world_rect())

func stale() -> bool:
	if ctx == null or ctx.body.room() != _room or ctx.body.first_person():
		return true
	if thing_card.pointer_taken() or (ctx.ui.hud != null and ctx.ui.hud.map_large) or ctx.session.gate.in_fight_self():
		return true
	if AvatarState.card_choices(standing_now()).is_empty():
		return true
	return not camera_transform().is_equal_approx(_camera_at)

func refresh() -> void:
	if not up():
		return
	if stale():
		close()
		return
	fill()

func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null:
		return
	if not button.pressed:
		if button.button_index == MOUSE_BUTTON_LEFT:
			release((make_input_local(button) as InputEventMouseButton).position)
		return
	if not up():
		return
	if not button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		return
	if card.get_global_rect().has_point((make_input_local(button) as InputEventMouseButton).position):
		return
	_dismissed_frame = Engine.get_process_frames()
	close()

func _unhandled_key_input(event: InputEvent) -> void:
	var pressed := event as InputEventKey
	if pressed != null and pressed.is_action_pressed(&"ui_cancel") and up():
		close()
		get_viewport().set_input_as_handled()
