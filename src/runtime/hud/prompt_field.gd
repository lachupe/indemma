class_name PromptField
extends PanelContainer

# The field of a Prompted binding (CONTEXT.md; TODO 9.7): one small field, always at the same spot just over the
# command line, labelled with the binding's own label ("target:", "tell:"). Enter runs the binding's Command with the
# typed text as its argument ($0 all of it, $1, $2 ... its words); Escape cancels (it is a dialog: Close dialog).
# One prompt at a time: a second one replaces the first.
#
# The room search (FEAT.59; the user, 2026-10-17: "it uses the same input field as gtell, reply etc."): the minimap's
# magnifier puts this field in its search mode (ask_search()), labelled "find:", with the search's own line, its
# results and Go (attach_search(): the explorer's, MainMenu.find_rooms()) in place of the binding's line. Enter
# searches and the field stays; Go goes to the chosen room and closes it; Escape closes it.

## The typed text, for the Command waiting on it.
signal answered(text: String, command: String)

var caption := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var field := LineEdit.new()
var whom := LineEdit.new()
var whom_pick := MenuButton.new()
var whom_row := HBoxContainer.new()
## Who told the player something, newest first: what Up and Down step through in a tell.
var tellers: PackedStringArray = []
## The Command run with the answer.
var command: String = ""
## Takes the answer in place of `answered` where set (an action bar cell's input or one of its variables, FEAT.60):
## Callable(text: String). Each ask() sets it anew; Escape drops it.
var handler: Callable = Callable()
## The room search's line, results and Go, shown in search mode in place of `field` (attach_search()).
var search_row := HBoxContainer.new()
var search: LineEdit
var searching: bool = false
## A visible way out (FEAT.437; the dialogs review, page 7: "Find room and prompts: a visible cancel"), as Escape.
var cancel_button := Button.new()

func _init() -> void:
	name = "PromptField"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(self, 6.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	row.add_child(caption)
	whom_row.add_theme_constant_override("separation", 2)
	whom_row.visible = false
	whom.name = "Whom"
	whom.placeholder_text = "name"
	whom.custom_minimum_size.x = 110.0
	whom.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	whom.keep_editing_on_text_submit = false
	whom.text_submitted.connect(func(_t: String) -> void: field.grab_focus(); field.edit())
	whom.gui_input.connect(_step_keys)
	whom_row.add_child(whom)
	whom_pick.name = "WhomPick"
	whom_pick.text = "▾"
	whom_pick.tooltip_text = "Who told you something, newest first"
	whom_pick.focus_mode = Control.FOCUS_NONE
	whom_pick.get_popup().id_pressed.connect(func(id: int) -> void: pick_whom(whom_pick.get_popup().get_item_text(id)))
	whom_row.add_child(whom_pick)
	row.add_child(whom_row)
	field.custom_minimum_size.x = 260.0
	field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	field.keep_editing_on_text_submit = false
	field.text_submitted.connect(submit)
	field.gui_input.connect(_step_keys)
	row.add_child(field)
	search_row.add_theme_constant_override("separation", 6)
	search_row.visible = false
	row.add_child(search_row)
	cancel_button.name = "Cancel"
	HudStyle.close_button(cancel_button)
	cancel_button.focus_mode = Control.FOCUS_NONE
	cancel_button.pressed.connect(cancel)
	row.add_child(cancel_button)
	# Bottom centre, over the command line: always the same spot.
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -232.0

## Takes in the room search's line, its results and Go, for search mode.
func attach_search(line: LineEdit, results: Control, go: Button) -> void:
	search = line
	for control: Control in [line, results, go]:
		if control.get_parent() != null:
			control.get_parent().remove_child(control)
		search_row.add_child(control)

## Opens the field in search mode: "find:", the search's line focused, its results and Go beside it.
func ask_search() -> void:
	if search == null:
		return
	caption.text = "find:"
	command = ""
	handler = Callable()
	searching = true
	field.visible = false
	search_row.visible = true
	come_forward()
	if is_inside_tree():
		search.grab_focus()
		search.edit()

## Opens the field labelled `label` for `run_command`, holding `initial` (an entry being edited) or nothing.
## `taker`, where given, takes the answer (handler) instead of `run_command`.
func ask(label: String, run_command: String, initial: String = "", taker: Callable = Callable()) -> void:
	leave_search()
	whom_row.visible = false
	caption.text = label if label.ends_with(":") else label + ":"
	command = run_command
	handler = taker
	field.text = initial
	come_forward()
	if is_inside_tree():
		field.grab_focus()
		field.edit()

func ask_whom(label: String, run_command: String, named: String, recent: PackedStringArray) -> void:
	ask(label, run_command)
	whom_row.visible = true
	whom.text = named
	tellers = recent
	var popup: PopupMenu = whom_pick.get_popup()
	popup.clear()
	for person: String in recent:
		popup.add_item(person)
	whom_pick.disabled = recent.is_empty()
	if is_inside_tree() and named.is_empty():
		whom.grab_focus()
		whom.edit()

## The name `by` places further down the tellers (1: the one before, -1: the newer one); the newest where the box
## holds none of them.
func step_whom(by: int) -> void:
	if not whom_row.visible or tellers.is_empty():
		return
	var at: int = tellers.find(whom.text.strip_edges())
	whom.text = tellers[clampi(at + by, 0, tellers.size() - 1)] if at >= 0 else tellers[0]
	whom.caret_column = whom.text.length()

func _step_keys(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not whom_row.visible or key.keycode not in [KEY_UP, KEY_DOWN]:
		return
	step_whom(1 if key.keycode == KEY_DOWN else -1)
	accept_event()

func pick_whom(person: String) -> void:
	whom.text = person
	if is_inside_tree():
		field.grab_focus()
		field.edit()

## Shows the field over every window open now (FIX.828): last on its layer, and the newest dialog for Close dialog.
func come_forward() -> void:
	visible = true
	if is_inside_tree():
		move_to_front()
		DialogStack.raise(self)

func submit(text: String) -> void:
	if not visible:
		return
	if whom_row.visible:
		if whom.text.strip_edges().is_empty():
			if is_inside_tree():
				whom.grab_focus()
				whom.edit()
			return
		text = whom.text.strip_edges() + " " + text
	visible = false
	field.release_focus()
	if handler.is_valid():
		var taker: Callable = handler
		handler = Callable()
		taker.call(text)
		return
	answered.emit(text, command)

func cancel() -> void:
	visible = false
	handler = Callable()
	field.text = ""
	field.release_focus()
	whom.release_focus()
	leave_search()

## Back from search mode to the binding's line; the search keeps what it found.
func leave_search() -> void:
	if not searching:
		return
	searching = false
	search_row.visible = false
	field.visible = true
	if search != null:
		search.release_focus()
