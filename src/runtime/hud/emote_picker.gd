class_name EmotePicker
extends PanelContainer

signal picked(value: String, emote: bool)
signal closed

const COLUMNS: int = 10
const RECENT_LIMIT: int = 10
const ICON_PIXELS: int = 24
const CELL := Vector2(34, 34)
const LIST_SIZE := Vector2(380, 260)

var search := LineEdit.new()
var scroll := ScrollContainer.new()
var sections := VBoxContainer.new()
var hint: Label = HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var recent: PackedStringArray = []
var recent_path: String = ""
var values: PackedStringArray = []
var buttons: Array[Button] = []
var selected: int = -1
var hovered: int = -1
var named: bool = false
var _chosen: StyleBoxFlat

func _init() -> void:
	name = "EmotePicker"
	visible = false
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(self, 6.0)
	DialogStack.join(self, close)
	_chosen = HudStyle.panel(&"button_pressed", 2.0, true)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	search.name = "EmoteSearch"
	search.placeholder_text = "Type to search, Space picks"
	search.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	search.keep_editing_on_text_submit = true
	search.text_changed.connect(func(_text: String) -> void: fill())
	search.gui_input.connect(_on_search_input)
	column.add_child(search)
	scroll.custom_minimum_size = LIST_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sections)
	hint.clip_text = true
	column.add_child(hint)

func open(above: Rect2) -> void:
	_load_recent()
	search.text = ""
	fill()
	visible = true
	reset_size()
	position = Vector2(maxf(0.0, above.end.x - size.x), maxf(0.0, above.position.y - size.y - 4.0))
	if is_inside_tree():
		DialogStack.raise(self)
		search.grab_focus()
		search.edit()

func close() -> void:
	if not visible:
		return
	visible = false
	search.release_focus()
	closed.emit()

func fill() -> void:
	for child: Node in sections.get_children():
		sections.remove_child(child)
		child.queue_free()
	values = PackedStringArray()
	buttons.clear()
	hovered = -1
	var query: String = search.text.strip_edges().to_lower()
	var matcher: SocialMatcher = SocialMatcher.shared()
	if query.is_empty():
		_section("Recently used", recent)
	for category: String in matcher.categories:
		var names := PackedStringArray()
		for social: String in matcher.socials:
			if matcher.category_of(social) == category:
				names.append(social)
		if not query.is_empty() and not category.contains(query):
			names = PromptField.filter_candidates(names, query)
		_section(category.capitalize(), names)
	var marks := PackedStringArray()
	for mark: String in EmoteMarks.SMILEYS:
		if query.is_empty() or "smileys".contains(query) or mark.to_lower().contains(query) \
				or EmoteMarks.SMILEYS[mark].contains(query):
			marks.append(mark)
	_section("Smileys", marks)
	named = not query.is_empty()
	select(_best(query))

func _best(query: String) -> int:
	if values.is_empty():
		return -1
	for at: int in values.size():
		if values[at] == query:
			return at
	for at: int in values.size():
		if values[at].begins_with(query):
			return at
	return 0

func _section(title: String, entries: PackedStringArray) -> void:
	if entries.is_empty():
		return
	sections.add_child(HudStyle.label(title, HudStyle.SMALL_SIZE, &"title"))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	sections.add_child(grid)
	for value: String in entries:
		grid.add_child(_button(value))

func _button(value: String) -> Button:
	var emote: bool = EmoteMarks.is_emote(value)
	var social: String = value if emote else EmoteMarks.SMILEYS[value]
	var button := Button.new()
	button.custom_minimum_size = CELL
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = value if emote else "%s  %s" % [value, social]
	button.icon = SocialBillboard.texture_for("", social, SocialMatcher.shared().category_of(social))[0]
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", ICON_PIXELS)
	button.set_meta("value", value)
	var at: int = values.size()
	button.pressed.connect(func() -> void: pick(at))
	button.mouse_entered.connect(func() -> void: hover(at))
	button.mouse_exited.connect(func() -> void:
		if hovered == at:
			hover(-1))
	values.append(value)
	buttons.append(button)
	return button

func select(at: int) -> void:
	if selected >= 0 and selected < buttons.size():
		buttons[selected].remove_theme_stylebox_override("normal")
	selected = at
	if at < 0 or at >= buttons.size():
		selected = -1
		show_hint()
		return
	buttons[at].add_theme_stylebox_override("normal", _chosen)
	show_hint()
	_reveal.call_deferred()

func hover(at: int) -> void:
	hovered = at
	show_hint()

func show_hint() -> void:
	var at: int = hovered if hovered >= 0 else (selected if named else -1)
	if buttons.is_empty():
		hint.text = "Nothing matches"
	else:
		hint.text = buttons[at].tooltip_text if at >= 0 else ""

func _reveal() -> void:
	if selected >= 0 and selected < buttons.size() and scroll.is_inside_tree():
		scroll.ensure_control_visible(buttons[selected])

func pick(at: int) -> void:
	if at < 0 or at >= values.size():
		return
	var value: String = values[at]
	_remember(value)
	close()
	picked.emit(value, EmoteMarks.is_emote(value))

func _on_search_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		pick(selected)
	elif event.is_action_pressed("ui_left", true):
		_step(-1)
	elif event.is_action_pressed("ui_right", true):
		_step(1)
	elif event.is_action_pressed("ui_up", true):
		_step(-COLUMNS)
	elif event.is_action_pressed("ui_down", true):
		_step(COLUMNS)
	else:
		return
	search.accept_event()

func _step(by: int) -> void:
	if not values.is_empty():
		named = true
		select(clampi(selected + by, 0, values.size() - 1))

func _remember(value: String) -> void:
	var at: int = recent.find(value)
	if at >= 0:
		recent.remove_at(at)
	recent.insert(0, value)
	recent = recent.slice(0, RECENT_LIMIT)
	if not recent_path.is_empty():
		IoQueue.replace(recent_path, JsonFile.text({"schema": 1, "recent": Array(recent)}, JsonFile.Style.TAB))

func _load_recent() -> void:
	if recent_path.is_empty() or not IoQueue.has_file(recent_path):
		return
	var data: Variant = IoQueue.read_json(recent_path)
	var kept: Variant = (data as Dictionary).get("recent") if data is Dictionary else null
	if not kept is Array:
		return
	recent = PackedStringArray()
	for value: Variant in kept:
		if value is String and (EmoteMarks.is_emote(value) or EmoteMarks.SMILEYS.has(value)):
			recent.append(value)
