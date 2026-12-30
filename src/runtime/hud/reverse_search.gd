class_name ReverseSearch
extends PanelContainer

signal taken(text: String, index: int)

const ROWS: int = 6
const GAP: float = 4.0
const MARGIN: float = 4.0

var field: LineEdit
var lines: Callable
var title: String
var search := LineSearch.new()
var heading: Label = HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var rows: Array[Button] = []
var _first: int = 0
var _typed: String = ""
var _typed_caret: int = 0
var _follows: HudInputs = HudInputs.on(self, &"hud.reverse_search", _place)
var _chosen_box: StyleBoxFlat = HudStyle.panel(&"button_pressed", MARGIN, true)
var _plain_box: StyleBoxEmpty = HudStyle.margins(MARGIN)

static func attach(on: LineEdit, from: Callable, called: String = "Search back") -> ReverseSearch:
	var made := ReverseSearch.new(on, from, called)
	on.add_child(made)
	return made

static func of(control: Control) -> ReverseSearch:
	if control is LineEdit:
		for child: Node in control.get_children():
			if child is ReverseSearch:
				return child
	return null

static func press(control: Control) -> bool:
	var search_here: ReverseSearch = of(control)
	if search_here == null:
		return false
	return search_here.step(1) if search_here.running() else search_here.start()

static func accept(control: Control) -> bool:
	var search_here: ReverseSearch = of(control)
	if search_here == null or not search_here.running():
		return false
	search_here.take()
	return true

func _init(on: LineEdit, from: Callable, called: String) -> void:
	field = on
	lines = from
	title = called
	on.text_changed.connect(func(_text: String) -> void: refresh())
	on.gui_input.connect(_on_field_input)
	on.editing_toggled.connect(func(editing: bool) -> void:
		if not editing:
			cancel())
	name = "ReverseSearch"
	visible = false
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(self, 6.0)
	DialogStack.join(self, cancel)
	set_meta(DialogStack.KEEPS_LOOK, true)
	_follows.process_mode = Node.PROCESS_MODE_DISABLED
	_follows.fact(field.get_global_rect)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	add_child(column)
	heading.name = "SearchHeading"
	column.add_child(heading)
	rows.resize(ROWS)
	for place: int in range(ROWS - 1, -1, -1):
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		row.pressed.connect(_on_row_pressed.bind(place))
		column.add_child(row)
		rows[place] = row

func running() -> bool:
	return visible

func start() -> bool:
	if running() or field.secret or not field.editable or not field.is_visible_in_tree():
		return false
	var given: PackedStringArray = lines.call()
	if given.is_empty():
		return false
	_typed = field.text
	_typed_caret = field.caret_column
	_first = 0
	if not field.is_editing():
		field.edit()
	search.start(given, _typed)
	visible = true
	_follows.process_mode = Node.PROCESS_MODE_INHERIT
	_show()
	return true

func start_matching() -> bool:
	if field.text.strip_edges().is_empty() or not start():
		return false
	if search.found.is_empty() or (search.chosen() == field.text and not search.step(1)):
		cancel()
		return false
	_show()
	return true

func refresh() -> void:
	if running():
		search.ask(field.text)
		_show()

func step(by: int) -> bool:
	if not running():
		return false
	search.ask(field.text)
	if by < 0 and search.at <= 0:
		_close(field.text, field.caret_column)
		return true
	search.step(by)
	_show()
	return true

func take() -> bool:
	refresh()
	return _hand_over()

func _hand_over() -> bool:
	var index: int = search.chosen_index()
	if not running() or index < 0:
		return false
	var text: String = search.chosen()
	_close(text, text.length())
	taken.emit(text, index)
	return true

func cancel() -> void:
	if running():
		_close(_typed, _typed_caret)

func _close(text: String, caret: int) -> void:
	visible = false
	_follows.process_mode = Node.PROCESS_MODE_DISABLED
	field.text = text
	field.caret_column = caret

func _show() -> void:
	var total: int = search.found.size()
	heading.text = "%s: nothing matches" % title if total == 0 else "%s: %d of %d" % [title, search.at + 1, total]
	_first = clampi(_first, maxi(0, search.at - ROWS + 1), maxi(0, mini(search.at, total - ROWS)))
	for place: int in ROWS:
		var row: Button = rows[place]
		var chosen: bool = _first + place == search.at
		row.visible = _first + place < total
		row.text = search.line_at(_first + place)
		row.add_theme_stylebox_override("normal", _chosen_box if chosen else _plain_box)
		row.add_theme_color_override("font_color", HudStyle.ink(self, &"accent" if chosen else &"text"))
	_place()

func _place() -> void:
	var line: Rect2 = field.get_global_rect()
	custom_minimum_size.x = line.size.x
	reset_size()
	var above: float = line.position.y - size.y - GAP
	position = Vector2(line.position.x, above if above >= 0.0 else line.end.y + GAP)

func _on_row_pressed(place: int) -> void:
	search.at = _first + place
	_hand_over()

func _on_field_input(event: InputEvent) -> void:
	if not running():
		return
	if event.is_action_pressed(&"ui_text_submit"):
		if not take():
			field.accept_event()
		return
	var at_end: bool = field.caret_column == field.text.length() and not field.has_selection()
	if event.is_action_pressed(&"ui_up", true):
		step(1)
	elif event.is_action_pressed(&"ui_down", true):
		if search.at > 0 or not event.is_echo():
			step(-1)
	elif not at_end or not (event.is_action_pressed(&"ui_text_caret_right") or event.is_action_pressed(&"ui_text_caret_line_end")) or not take():
		return
	field.accept_event()
