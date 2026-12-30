class_name PromptField
extends PanelContainer

signal answered(text: String, command: String)

const MAX_VISIBLE_PICKS: int = 6
const DEFAULT_BOTTOM_OFFSET: float = -232.0

var caption := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var field := LineEdit.new()
var pick := LineEdit.new()
var pick_button := MenuButton.new()
var pick_row := HBoxContainer.new()
var pick_list := PanelContainer.new()
var pick_list_box := VBoxContainer.new()
var picks: PackedStringArray = []
var filtered_picks: PackedStringArray = []
var selected_index: int = -1
var command: String = ""
var handler: Callable = Callable()
var search_row := HBoxContainer.new()
var search: LineEdit
var searching: bool = false
var cancel_button := Button.new()
var _selected_style: StyleBoxFlat
var _normal_style: StyleBoxEmpty
var _opening: bool = false
var _return_focus: Control
var _only_pick: bool = false

func _init() -> void:
	name = "PromptField"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(self, 6.0)
	_selected_style = HudStyle.TokenBox.new(&"button_pressed", -1.0, &"focus")
	_selected_style.set_border_width_all(1)
	_selected_style.set_corner_radius_all(3)
	_selected_style.set_content_margin_all(4.0)
	_normal_style = StyleBoxEmpty.new()
	_normal_style.set_content_margin_all(4.0)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	add_child(body)
	pick_list.name = "PickMatches"
	pick_list.visible = false
	pick_list.mouse_filter = Control.MOUSE_FILTER_STOP
	pick_list.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 4.0, true))
	pick_list_box.add_theme_constant_override("separation", 2)
	pick_list.add_child(pick_list_box)
	body.add_child(pick_list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	body.add_child(row)
	row.add_child(caption)
	pick_row.add_theme_constant_override("separation", 2)
	pick_row.visible = false
	pick.name = "Pick"
	pick.custom_minimum_size.x = 110.0
	pick.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	pick.keep_editing_on_text_submit = true
	pick.text_submitted.connect(func(_t: String) -> void: confirm_pick())
	pick.text_changed.connect(_on_pick_text_changed)
	pick.focus_entered.connect(_on_pick_focus_entered)
	pick.focus_exited.connect(_hide_pick_list)
	pick.gui_input.connect(_on_pick_gui_input)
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
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = DEFAULT_BOTTOM_OFFSET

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
	_remember_focus()
	pick_row.visible = false
	_hide_pick_list()
	field.visible = false
	search_row.visible = true
	come_forward()
	if is_inside_tree():
		search.grab_focus()
		search.edit()

func ask(label: String, run_command: String, initial: String = "", taker: Callable = Callable(),
		pick_from: PackedStringArray = PackedStringArray(), picking: bool = false, only_pick: bool = false) -> void:
	leave_search()
	_remember_focus()
	caption.text = label if label.ends_with(":") else label + ":"
	command = run_command
	handler = taker
	pick_row.visible = picking
	_only_pick = picking and only_pick
	field.visible = not _only_pick
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _only_pick else Control.SIZE_FILL
	picks = pick_from if picking else PackedStringArray()
	pick.text = initial if picking else ""
	field.text = "" if picking else initial
	var popup: PopupMenu = pick_button.get_popup()
	popup.clear()
	for option: String in picks:
		popup.add_item(option)
	pick_button.disabled = picks.is_empty()
	var focus_pick: bool = picking and (only_pick or initial.is_empty())
	_opening = true
	if picking:
		_update_filtered(focus_pick)
	else:
		filtered_picks = PackedStringArray()
		selected_index = -1
		_hide_pick_list()
	come_forward()
	if is_inside_tree():
		var first: LineEdit = pick if focus_pick else field
		first.grab_focus()
		first.edit()
		first.select_all()
	_opening = false

static func filter_candidates(candidates: PackedStringArray, query: String) -> PackedStringArray:
	var needle: String = query.strip_edges().to_lower()
	if needle.is_empty():
		return candidates.duplicate()
	var exact: PackedStringArray = []
	var prefix: PackedStringArray = []
	var middle: PackedStringArray = []
	for option: String in candidates:
		var folded: String = option.to_lower()
		if folded == needle:
			exact.append(option)
		elif folded.begins_with(needle):
			prefix.append(option)
		elif folded.contains(needle):
			middle.append(option)
	exact.append_array(prefix)
	exact.append_array(middle)
	return exact

func selected_pick() -> String:
	if selected_index >= 0 and selected_index < filtered_picks.size():
		return filtered_picks[selected_index]
	return ""

func confirm_pick() -> bool:
	if not pick_row.visible:
		return false
	var chosen: String = selected_pick()
	if chosen.is_empty():
		chosen = pick.text.strip_edges()
	if chosen.is_empty():
		return false
	choose(chosen)
	return true

func step_pick(by: int) -> void:
	if not pick_row.visible or picks.is_empty():
		return
	var at: int = picks.find(pick.text.strip_edges())
	pick.text = picks[clampi(at + by, 0, picks.size() - 1)] if at >= 0 else picks[0]
	pick.caret_column = pick.text.length()

func _on_pick_text_changed(_new_text: String) -> void:
	if not pick_row.visible:
		return
	_update_filtered(true)

func _on_pick_focus_entered() -> void:
	if _opening or not pick_row.visible:
		return
	_update_filtered(true)

func _hide_pick_list() -> void:
	pick_list.visible = false

func _update_filtered(show_list: bool) -> void:
	filtered_picks = filter_candidates(picks, pick.text)
	selected_index = 0 if not filtered_picks.is_empty() and (not _only_pick or _completes(filtered_picks[0])) else -1
	_rebuild_pick_list(show_list)

func _completes(option: String) -> bool:
	var typed: String = pick.text.strip_edges().to_lower()
	return not typed.is_empty() and option.to_lower().begins_with(typed)

func _rebuild_pick_list(show_list: bool) -> void:
	for child: Node in pick_list_box.get_children():
		pick_list_box.remove_child(child)
		child.queue_free()
	if not show_list or not pick_row.visible or filtered_picks.is_empty():
		pick_list.visible = false
		return
	var total: int = filtered_picks.size()
	var count: int = mini(total, MAX_VISIBLE_PICKS)
	var start: int = 0
	if selected_index >= count:
		start = mini(selected_index - count + 1, total - count)
	for idx: int in range(start, start + count):
		var option: String = filtered_picks[idx]
		var item := Button.new()
		item.text = option
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_NONE
		item.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		var chosen: bool = idx == selected_index
		var style: StyleBox = _selected_style if chosen else _normal_style
		item.add_theme_stylebox_override("normal", style)
		item.add_theme_color_override("font_color", HudStyle.ink(self, &"accent" if chosen else &"text"))
		item.pressed.connect(choose.bind(option))
		pick_list_box.add_child(item)
	pick_list.visible = true

func _on_pick_gui_input(event: InputEvent) -> void:
	if not pick_row.visible:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and (key.unicode == 32 or key.as_text_keycode() == "Space") \
			and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
		if not key.echo:
			confirm_pick()
		pick.accept_event()
		return
	if event.is_action_pressed("ui_down", true):
		if not filtered_picks.is_empty():
			selected_index = clampi(selected_index + 1, 0, filtered_picks.size() - 1)
			_rebuild_pick_list(true)
		pick.accept_event()
	elif event.is_action_pressed("ui_up", true):
		if not filtered_picks.is_empty():
			selected_index = clampi(selected_index - 1, -1 if _only_pick else 0, filtered_picks.size() - 1)
			_rebuild_pick_list(true)
		pick.accept_event()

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
	pick.caret_column = pick.text.length()
	_hide_pick_list()
	if _only_pick:
		submit("")
		return
	if is_inside_tree():
		field.grab_focus()
		field.edit()

func _remember_focus() -> void:
	if not is_inside_tree():
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and owner != self and not is_ancestor_of(owner):
		_return_focus = owner

func _holds_focus() -> bool:
	if not is_inside_tree():
		return false
	var owner: Control = get_viewport().gui_get_focus_owner()
	return owner == self or (owner != null and is_ancestor_of(owner))

func _give_back_focus(held: bool) -> void:
	var target: Control = _return_focus
	_return_focus = null
	if held and target != null and is_instance_valid(target) and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
		target.grab_focus()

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
	_hide_pick_list()
	var held: bool = _holds_focus()
	visible = false
	field.release_focus()
	_give_back_focus(held)
	if handler.is_valid():
		var taker: Callable = handler
		handler = Callable()
		taker.call(text)
		return
	answered.emit(text, command)

func cancel() -> void:
	_hide_pick_list()
	filtered_picks = PackedStringArray()
	selected_index = -1
	var held: bool = _holds_focus()
	visible = false
	handler = Callable()
	field.text = ""
	field.release_focus()
	pick.release_focus()
	leave_search()
	_give_back_focus(held)

func leave_search() -> void:
	if not searching:
		return
	searching = false
	search_row.visible = false
	field.visible = true
	if search != null:
		search.release_focus()
