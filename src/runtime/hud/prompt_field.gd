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
var pick := LineEdit.new()
var pick_button := MenuButton.new()
var pick_row := HBoxContainer.new()
var picks: PackedStringArray = []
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
	pick_row.add_theme_constant_override("separation", 2)
	pick_row.visible = false
	pick.name = "Pick"
	pick.custom_minimum_size.x = 110.0
	pick.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	pick.keep_editing_on_text_submit = false
	pick.text_submitted.connect(func(_t: String) -> void: field.grab_focus(); field.edit())
	pick.gui_input.connect(_step_keys)
	pick_row.add_child(pick)
	pick_button.name = "PickList"
	pick_button.text = "▾"
	pick_button.focus_mode = Control.FOCUS_NONE
	pick_button.get_popup().id_pressed.connect(func(id: int) -> void: choose(pick_button.get_popup().get_item_text(id)))
	pick_row.add_child(pick_button)
	row.add_child(pick_row)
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

func ask(label: String, run_command: String, initial: String = "", taker: Callable = Callable(),
		pick_from: PackedStringArray = PackedStringArray(), picking: bool = false) -> void:
	leave_search()
	caption.text = label if label.ends_with(":") else label + ":"
	command = run_command
	handler = taker
	pick_row.visible = picking
	picks = pick_from if picking else PackedStringArray()
	pick.text = initial if picking else ""
	field.text = "" if picking else initial
	var popup: PopupMenu = pick_button.get_popup()
	popup.clear()
	for option: String in picks:
		popup.add_item(option)
	pick_button.disabled = picks.is_empty()
	come_forward()
	if not is_inside_tree():
		return
	var first: LineEdit = pick if picking and initial.is_empty() else field
	first.grab_focus()
	first.edit()
	first.select_all()

func step_pick(by: int) -> void:
	if not pick_row.visible or picks.is_empty():
		return
	var at: int = picks.find(pick.text.strip_edges())
	pick.text = picks[clampi(at + by, 0, picks.size() - 1)] if at >= 0 else picks[0]
	pick.caret_column = pick.text.length()

func _step_keys(event: InputEvent) -> void:
	if not pick_row.visible:
		return
	if event.is_action_pressed("ui_down", true):
		step_pick(1)
	elif event.is_action_pressed("ui_up", true):
		step_pick(-1)
	else:
		return
	accept_event()

func choose(option: String) -> void:
	pick.text = option
	if is_inside_tree():
		field.grab_focus()
		field.edit()

## Shows the field over every window open now (FIX.828), through DialogStack.raise().
func come_forward() -> void:
	visible = true
	if is_inside_tree():
		DialogStack.raise(self)

func submit(text: String) -> void:
	if not visible:
		return
	if pick_row.visible:
		if pick.text.strip_edges().is_empty():
			if is_inside_tree():
				pick.grab_focus()
				pick.edit()
			return
		text = pick.text.strip_edges() + " " + text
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
	pick.release_focus()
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
