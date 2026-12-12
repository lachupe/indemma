extends VBoxContainer

signal selected(id: String)
const Catalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")
const Portrait = preload("res://src/runtime/hud/avatar_portrait.gd")
const CARD := Vector2(90, 86)
var catalogue := Catalogue.new()
var selected_id: String = ""
var _profile: Dictionary = {}
var _filter := OptionButton.new()
var _classes: Array[String] = [""]
var _cards := HBoxContainer.new()
var _browser := HBoxContainer.new()
var _previous := Button.new()
var _next := Button.new()
var _position: int = 0
var _empty := Label.new()
var _buttons: Array[Button] = []
var _group := ButtonGroup.new()

func _init() -> void:
	name = "AvatarPicker"
	var header := HBoxContainer.new()
	header.add_child(HudStyle.label("HUD portrait", HudStyle.SMALL_SIZE))
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.item_selected.connect(func(_index: int) -> void: _fill())
	_filter.visible = Catalogue.CLASS_FILTERS
	header.add_child(_filter)
	var clear := Button.new()
	clear.text = "Use silhouette"
	clear.pressed.connect(func() -> void: choose(""))
	header.add_child(clear)
	add_child(header)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	add_child(_empty)
	HudStyle.window_button(_previous, "‹", &"", browse.bind(-1))
	HudStyle.window_button(_next, "›", &"", browse.bind(1))
	_previous.tooltip_text = "Previous portrait"
	_next.tooltip_text = "Next portrait"
	_previous.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_browser.add_child(_previous)
	_browser.add_child(_cards)
	_browser.add_child(_next)
	add_child(_browser)
	_browser.hide()

func configure(profile: Dictionary, keep: String = "", body_of: String = "") -> void:
	_profile = profile.duplicate(true)
	if not Catalogue.CLASS_FILTERS:
		_profile.erase("class")
	selected_id = keep
	var kept: Dictionary = catalogue.entry(keep)
	if not keep.is_empty() and (kept.is_empty() or not catalogue.compatible(kept, profile)):
		selected_id = ""
	_classes = [""]
	_filter.clear()
	_filter.add_item("All portrait classes")
	for item: Dictionary in catalogue.choices(profile):
		var klass: String = str(item.get("class", ""))
		if not klass in _classes:
			_classes.append(klass)
			_filter.add_item(klass.replace("-", " ").capitalize())
	_filter.select(0)
	_fill()
	if selected_id.is_empty() and not body_of.is_empty():
		for index: int in _buttons.size():
			if str(catalogue.entry(str(_buttons[index].get_meta("avatar_id"))).get("body", "")) == body_of:
				_position = index
		update_browser()

func card_ids() -> Array[String]:
	var ids: Array[String] = []
	for button: Button in _buttons:
		ids.append(str(button.get_meta("avatar_id")))
	return ids

func shown_id() -> String:
	return str(_buttons[_position].get_meta("avatar_id")) if not _buttons.is_empty() else ""

func body() -> String:
	return str(catalogue.entry(shown_id()).get("body", ""))

func choose(id: String) -> void:
	selected_id = id
	show_selected()
	selected.emit(id)

func _fill() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_position = 0
	var choices: Array[Dictionary] = catalogue.choices(_profile)
	_empty.visible = choices.is_empty()
	_empty.text = "No portraits available for this race and sex yet. The race silhouette will be used."
	var klass: String = _classes[maxi(_filter.selected, 0)] if Catalogue.CLASS_FILTERS else ""
	for item: Dictionary in choices:
		if not klass.is_empty() and item.get("class", "") != klass:
			continue
		var id: String = str(item["id"])
		var button := Button.new()
		button.custom_minimum_size = CARD
		button.toggle_mode = true
		button.button_group = _group
		var highlight := StyleBoxFlat.new()
		highlight.bg_color = Color("26352f")
		highlight.border_color = HudStyle.ink(null, &"title")
		highlight.set_border_width_all(2)
		highlight.set_corner_radius_all(3)
		button.add_theme_stylebox_override("pressed", highlight)
		button.set_meta("avatar_id", id)
		button.tooltip_text = Catalogue.caption(item)
		var portrait := Portrait.new()
		portrait.catalogue = catalogue
		portrait.position = Vector2(7, 5)
		portrait.size = Vector2(76, 76)
		portrait.set_avatar(id)
		button.add_child(portrait)
		button.pressed.connect(func() -> void: choose(id))
		_cards.add_child(button)
		_buttons.append(button)
	show_selected()

func show_selected() -> void:
	for index: int in _buttons.size():
		var button: Button = _buttons[index]
		var picked: bool = str(button.get_meta("avatar_id")) == selected_id
		button.set_pressed_no_signal(picked)
		if picked:
			_position = index
	update_browser()

func browse(step: int) -> void:
	if _buttons.is_empty():
		return
	_position = clampi(_position + step, 0, _buttons.size() - 1)
	choose(shown_id())

func update_browser() -> void:
	_browser.visible = not _buttons.is_empty()
	_previous.disabled = _position == 0
	_next.disabled = _position >= _buttons.size() - 1
	for index: int in _buttons.size():
		_buttons[index].visible = index == _position
