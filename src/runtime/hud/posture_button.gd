class_name PostureButton
extends Button

signal opening
signal closed

const UNKNOWN_REASON: String = "MUME has not said how you stand yet"
const DEAD_REASON: String = "You are dead"

var state: String = ""
var run: Callable
var menu := PopupMenu.new()

func _init() -> void:
	name = "PostureButton"
	button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	menu.name = "PostureMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.id_pressed.connect(choose)
	menu.popup_hide.connect(closed.emit)
	add_child(menu)
	pressed.connect(press)

func bind(source: AvatarState) -> void:
	var show_state := func() -> void: set_state(source.player())
	source.changed.connect(show_state)
	show_state.call()

func set_state(word: String) -> void:
	state = word
	var reason: String = ""
	if word.is_empty():
		reason = UNKNOWN_REASON
	elif word == AvatarState.DEAD:
		reason = DEAD_REASON
	HudStyle.block(self, reason, "Dismount" if word == AvatarState.RIDING else "Stand, rest, sit or sleep")
	if disabled:
		menu.hide()

func press() -> void:
	if not run.is_valid():
		return
	if state == AvatarState.RIDING:
		run.call(AvatarState.DISMOUNT)
		return
	menu.clear()
	for label: String in AvatarState.frame_choices(state):
		menu.add_item(label)
	if is_inside_tree():
		open_menu()

func open_menu() -> void:
	opening.emit()
	menu.reset_size()
	var wanted: Vector2 = Vector2(menu.get_contents_minimum_size()).max(Vector2(menu.size))
	var from: Rect2 = get_global_rect()
	var fits_under: bool = from.end.y + wanted.y <= get_viewport_rect().end.y
	WindowPlace.menu_at(menu, Vector2(from.position.x, from.end.y if fits_under else from.position.y - wanted.y))

func choose(id: int) -> void:
	if not run.is_valid():
		return
	for command: String in AvatarState.posture_commands(menu.get_item_text(menu.get_item_index(id)), state):
		run.call(command)
