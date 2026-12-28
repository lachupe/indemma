class_name GroupWindow
extends PanelContainer

const TITLE: String = "Group"
const WIDTH: float = 460.0
const SCALE_WORDS: Dictionary = {"small": "Small", "normal": "Normal", "large": "Large"}
const STAND_WORDS: Dictionary = {"top": "Across the top", "left": "Down the side"}
const NEW_WORDS: Dictionary = {"show": "Appear by themselves", "ask": "Wait until I enable them"}
const SECTIONS: Array[StringName] = [&"core", &"small", &"none", &"waiting", &"hidden"]
const SECTION_WORDS: Dictionary = {&"core": "Core", &"small": "Small", &"none": "No place", &"waiting": "Waiting", &"hidden": "Hidden"}
const INTRODUCE_WORDS: String = "Introduce myself"
const INTRODUCE_HINT: String = "Tells your group: %s\nWho plays with Indemma then sees the avatar and body you chose. Everybody else only reads the words."
const ALONE_HINT: String = "There is nobody in your group to tell."
const ABSENT_WORDS: String = "Not in the group"

var view: GroupView
var region: Callable
var frames_shown: Callable
var set_frames_shown: Callable
var put_cards_back: Callable
var greeting: Callable
var introduce: Callable
var focus_id: int = 0

var title := HudStyle.label(TITLE, HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var column: VBoxContainer
var controls: Dictionary[String, Control] = {}
var _filling: bool = false
var _queued: bool = false

func _init() -> void:
	name = "GroupWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(frame)
	close_button.name = "Close"
	frame.add_child(HudStyle.window_head(title, close, [], close_button))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	scroll.add_child(rows)

func bind(source: GroupView) -> void:
	view = source
	view.changed.connect(queue_refresh)

func open(at_member: int = 0) -> void:
	focus_id = at_member
	refresh()
	DialogStack.present(self)
	place()

func close() -> void:
	visible = false

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else get_viewport_rect()
	position = area.position
	size = Vector2(minf(WIDTH, area.size.x), area.size.y)
	WindowFrame.settle(self, place)

func queue_refresh() -> void:
	if visible and not _queued:
		_queued = true
		refresh.call_deferred()

func refresh() -> void:
	_queued = false
	if view == null:
		return
	_filling = true
	controls.clear()
	column = null
	for old: Node in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	fill_greeting()
	fill_layout()
	fill_members()
	HudStyle.window_type(self)
	_filling = false
	var focused: Control = controls.get("member:%d" % focus_id)
	if focused != null:
		scroll.ensure_control_visible.call_deferred(focused)

func fill_greeting() -> void:
	if not greeting.is_valid():
		return
	var words: String = str(greeting.call())
	section("You")
	var button: Button = HudStyle.window_button(null, INTRODUCE_WORDS, &"", introduce)
	button.name = "Introduce"
	button.disabled = words.is_empty()
	button.tooltip_text = INTRODUCE_HINT % words if not words.is_empty() else ALONE_HINT
	controls["introduce"] = button
	column.add_child(SettingsWindow.row("Your avatar", button))

func fill_layout() -> void:
	section("Layout")
	if frames_shown.is_valid():
		check("frames", "Group frames", bool(frames_shown.call()), func(on: bool) -> void:
			if set_frames_shown.is_valid():
				set_frames_shown.call(on))
	var kept: Dictionary = view.settings()
	var places: Array = range(0, GroupView.CORE_MOST + 1)
	choice("core_places", "Core places", places, places.map(func(n: int) -> String: return "%d" % n), int(kept["core_places"]))
	var most: Array = range(int(kept["core_places"]), GroupView.SHOWN_MOST + 1)
	choice("most_shown", "Most shown", most, most.map(func(n: int) -> String: return "%d" % n), int(kept["most_shown"]))
	choice("size", "Card size", Array(GroupView.SIZES), Array(GroupView.SIZES).map(func(key: String) -> String: return SCALE_WORDS[key]), str(kept["size"]))
	choice("stands", "Stands", Array(GroupView.STANDS), Array(GroupView.STANDS).map(func(key: String) -> String: return STAND_WORDS[key]), str(kept["stands"]))
	var news: Array = [GroupView.NEW_SHOW, GroupView.NEW_ASK]
	choice("new_members", "New members", news, news.map(func(key: String) -> String: return NEW_WORDS[key]), str(kept["new_members"]))
	var reset: Button = HudStyle.window_button(null, "Reset", &"", func() -> void:
		view.reset()
		if put_cards_back.is_valid():
			put_cards_back.call())
	reset.name = "Reset"
	controls["reset"] = reset
	column.add_child(SettingsWindow.row("", reset))

func fill_members() -> void:
	var arranged: Array[Dictionary] = view.arranged()
	var kept: Dictionary = view.settings()
	for tier: StringName in SECTIONS:
		var members: Array[Dictionary] = arranged.filter(func(row: Dictionary) -> bool: return row["tier"] == tier)
		if members.is_empty() and tier != &"core":
			continue
		members.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["place"]) < int(b["place"]))
		var heading: String = "%s · %d" % [SECTION_WORDS[tier], members.size()]
		if tier == &"core":
			heading = "%s · %d of %d places" % [SECTION_WORDS[tier], members.size(), int(kept["core_places"])]
		section(heading)
		for row: Dictionary in members:
			member_row(row)
	var absent: Array[Dictionary] = view.absent()
	if absent.is_empty():
		return
	section("%s · %d" % [ABSENT_WORDS, absent.size()])
	for row: Dictionary in absent:
		var forget: Button = HudStyle.window_button(null, "Forget", &"", func() -> void: view.forget(str(row["name"])))
		var made: SettingsWindow.Row = SettingsWindow.row("%s · %s" % [str(row["name"]), choice_name(StringName(str(row["as"])))], forget)
		column.add_child(made)
		controls["absent:%s" % GroupView.key_of(str(row["name"]))] = forget

static func choice_name(choice: StringName) -> String:
	return str(GroupFrames.CHOICE_WORDS.get(choice, String(choice)))

func member_row(row: Dictionary) -> void:
	var id: int = int(row["id"])
	var member: Dictionary = view.state.member_of(id) if view.state != null else {}
	var named: String = str(row["name"])
	var picker := OptionButton.new()
	picker.name = "Shown%d" % id
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(picker)
	for index: int in GroupView.CHOICES.size():
		picker.add_item(choice_name(GroupView.CHOICES[index]), index)
	picker.select(maxi(GroupView.CHOICES.find(row["choice"]), 0))
	picker.item_selected.connect(func(index: int) -> void:
		if not _filling:
			view.choose(named, GroupView.CHOICES[index]))
	var word: String = GroupState.pool_word(member, "hp") if not member.is_empty() else ""
	var made: SettingsWindow.Row = SettingsWindow.row(GroupFrames.name_of(member) if not member.is_empty() else named, picker, word)
	column.add_child(made)
	controls["member:%d" % id] = picker

func section(words: String) -> void:
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	rows.add_child(column)
	HudStyle.group_heading(column, words)

func choice(key: String, words: String, values: Array, names: Array, current: Variant) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = key.capitalize().replace(" ", "")
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.clip_text = true
	HudStyle.keep_keys_away(picker)
	for index: int in values.size():
		picker.add_item(str(names[index]), index)
	picker.select(maxi(values.find(current), 0))
	picker.item_selected.connect(func(index: int) -> void:
		if not _filling:
			view.set_value(key, values[index]))
	column.add_child(SettingsWindow.row(words, picker))
	controls[key] = picker
	return picker

func check(key: String, words: String, on: bool, toggled: Callable) -> CheckBox:
	var box := CheckBox.new()
	box.button_pressed = on
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void:
		if not _filling:
			toggled.call(pressed))
	column.add_child(SettingsWindow.row(words, box))
	controls[key] = box
	return box
