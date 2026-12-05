class_name PromptField
extends PanelContainer


signal answered(text: String, command: String)

var caption := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var field := LineEdit.new()
var command: String = ""
var handler: Callable = Callable()
var search_row := HBoxContainer.new()
var search: LineEdit
var searching: bool = false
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
	field.custom_minimum_size.x = 260.0
	field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	field.keep_editing_on_text_submit = false
	field.text_submitted.connect(submit)
	row.add_child(field)
	search_row.add_theme_constant_override("separation", 6)
	search_row.visible = false
	row.add_child(search_row)
	cancel_button.name = "Cancel"
	HudStyle.close_button(cancel_button)
	cancel_button.focus_mode = Control.FOCUS_NONE
	cancel_button.pressed.connect(cancel)
	row.add_child(cancel_button)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -232.0

func attach_search(line: LineEdit, results: Control, go: Button) -> void:
	search = line
	for control: Control in [line, results, go]:
		if control.get_parent() != null:
			control.get_parent().remove_child(control)
		search_row.add_child(control)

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

func ask(label: String, run_command: String, initial: String = "", taker: Callable = Callable()) -> void:
	leave_search()
	caption.text = label if label.ends_with(":") else label + ":"
	command = run_command
	handler = taker
	field.text = initial
	come_forward()
	if is_inside_tree():
		field.grab_focus()
		field.edit()

func come_forward() -> void:
	visible = true
	DialogStack.raise(self)

func submit(text: String) -> void:
	if not visible:
		return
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
	leave_search()

func leave_search() -> void:
	if not searching:
		return
	searching = false
	search_row.visible = false
	field.visible = true
	if search != null:
		search.release_focus()
