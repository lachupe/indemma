class_name GroupWindow
extends PanelContainer

const TITLE: String = "Group"
const SCALE_WORDS: Dictionary = {"small": "Small", "normal": "Normal", "large": "Large"}
const STAND_WORDS: Dictionary = {"top": "Across the top", "left": "Down the side"}
const NEW_WORDS: Dictionary = {"show": "Appear by themselves", "ask": "Wait until I enable them"}
const SECTIONS: Array[StringName] = [&"core", &"small", &"none", &"waiting", &"hidden"]
const SECTION_WORDS: Dictionary = {&"core": "Core", &"small": "Small", &"none": "No place", &"waiting": "Waiting", &"hidden": "Hidden"}
const INTRODUCE_WORDS: String = "Introduce myself"
const INTRODUCE_HINT: String = "Tells your group: %s\nWho plays with Indemma then sees the avatar and body you chose. Everybody else only reads the words."
const ALONE_HINT: String = "There is nobody in your group to tell."
const ABSENT_WORDS: String = "Not in the group"
const PREFERRED_HEIGHT: float = 480.0

var view: GroupView = null
var region: Callable
var frames_shown: Callable
var set_frames_shown: Callable
var put_cards_back: Callable
var greeting: Callable
var introduce: Callable
var focus_id: int = 0

var shell := WindowShell.new()
var title: Label = null
var refresh_button: Button = null
var close_button: Button = null
var active_tab: String = "members"
var members_scroll := ScrollContainer.new()
var members_rows := VBoxContainer.new()
var layout_scroll := ScrollContainer.new()
var layout_rows := VBoxContainer.new()
var rows: VBoxContainer = null
var column: VBoxContainer = null
var controls: Dictionary[String, Control] = {}
var _filling: bool = false
var _queued: bool = false
var _target_rows: VBoxContainer = null

func _init() -> void:
	name = "GroupWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"list", true)

	add_child(shell)
	shell.configure(TITLE, &"list", true)
	title = shell.title_label
	refresh_button = shell.refresh_button
	close_button = shell.close_button
	shell.set_refresh_state("Rebuild group list", true, false, true)
	shell.refresh_requested.connect(refresh)
	shell.close_requested.connect(close)
	shell.reset_position_requested.connect(_on_reset_position)
	shell.tab_selected.connect(select_tab)

	shell.set_tabs([
		{"id": "members", "label": "Members"},
		{"id": "layout", "label": "Layout"},
	], active_tab)

	members_scroll.name = "MembersScroll"
	members_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	members_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	members_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	members_rows.name = "MembersRows"
	members_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	members_rows.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	members_scroll.add_child(members_rows)

	layout_scroll.name = "LayoutScroll"
	layout_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout_rows.name = "LayoutRows"
	layout_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_rows.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	layout_scroll.add_child(layout_rows)

	rows = members_rows
	shell.set_body_single(members_scroll)

func _exit_tree() -> void:
	for scroll_pane: ScrollContainer in [members_scroll, layout_scroll]:
		if is_instance_valid(scroll_pane) and scroll_pane.get_parent() == null:
			scroll_pane.free()
	view = null
	region = Callable()
	frames_shown = Callable()
	set_frames_shown = Callable()
	put_cards_back = Callable()
	greeting = Callable()
	introduce = Callable()

func _on_reset_position() -> void:
	WindowFrame.forget(self)
	shell.set_reset_visible(false)

func select_tab(tab_id: String) -> void:
	if tab_id != "members" and tab_id != "layout":
		return
	active_tab = tab_id
	shell.select_tab(active_tab, false)
	if active_tab == "layout":
		rows = layout_rows
		shell.set_body_single(layout_scroll)
	else:
		rows = members_rows
		shell.set_body_single(members_scroll)

func bind(source: GroupView) -> void:
	view = source
	if view != null:
		view.changed.connect(queue_refresh)

func open(at_member: int = 0) -> void:
	focus_id = at_member
	if at_member > 0:
		select_tab("members")
	refresh()
	DialogStack.present(self)
	place()

func close() -> void:
	visible = false

func place() -> void:
	if not is_inside_tree():
		return
	var area: Rect2 = region.call() if region.is_valid() else get_viewport_rect()
	var wanted_w: float = minf(WindowPlace.class_width(&"list", area.size), area.size.x)
	var wanted_h: float = minf(maxf(PREFERRED_HEIGHT, WindowPlace.class_min_height(&"list")), area.size.y)
	position = area.position
	size = Vector2(wanted_w, wanted_h)
	WindowFrame.settle(self, place)

func queue_refresh() -> void:
	if visible and not _queued:
		_queued = true
		refresh.call_deferred()

func refresh() -> void:
	_queued = false
	if view == null:
		shell.set_status("No group active")
		return
	_filling = true
	controls.clear()
	for box: VBoxContainer in [members_rows, layout_rows]:
		for old: Node in box.get_children():
			box.remove_child(old)
			old.queue_free()

	column = null
	_target_rows = members_rows
	fill_greeting()
	fill_members()

	column = null
	_target_rows = layout_rows
	fill_layout()

	HudStyle.window_type(self)
	_filling = false

	var arranged: Array[Dictionary] = view.arranged()
	var core_count: int = arranged.filter(func(row: Dictionary) -> bool: return row["tier"] == &"core").size()
	shell.set_status("%d in group · %d core" % [arranged.size(), core_count])

	if active_tab == "members":
		var focused: Control = controls.get("member:%d" % focus_id)
		if focused != null:
			Later.deferred(ReaderPane.scroll_if_ancestor, [members_scroll, focused])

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
		check("frames", "Group frames", TypedRead.flag_of(frames_shown.call(), true), func(on: bool) -> void:
			if set_frames_shown.is_valid():
				set_frames_shown.call(on))
	var kept: Dictionary = view.settings()
	var core_places: int = TypedRead.int_of(kept, "core_places", 0)
	var most_shown: int = TypedRead.int_of(kept, "most_shown", core_places)
	var places: Array = range(0, GroupView.CORE_MOST + 1)
	choice("core_places", "Core places", places, places.map(func(n: int) -> String: return "%d" % n), core_places)
	var most: Array = range(core_places, GroupView.SHOWN_MOST + 1)
	choice("most_shown", "Most shown", most, most.map(func(n: int) -> String: return "%d" % n), most_shown)
	choice("size", "Card size", Array(GroupView.SIZES), Array(GroupView.SIZES).map(func(key: String) -> String: return SCALE_WORDS[key]), TypedRead.text(kept, "size"))
	choice("stands", "Stands", Array(GroupView.STANDS), Array(GroupView.STANDS).map(func(key: String) -> String: return STAND_WORDS[key]), TypedRead.text(kept, "stands"))
	var news: Array = [GroupView.NEW_SHOW, GroupView.NEW_ASK]
	choice("new_members", "New members", news, news.map(func(key: String) -> String: return NEW_WORDS[key]), TypedRead.text(kept, "new_members"))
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
	var core_places: int = TypedRead.int_of(kept, "core_places", 0)
	for tier: StringName in SECTIONS:
		var members: Array[Dictionary] = arranged.filter(func(row: Dictionary) -> bool: return row["tier"] == tier)
		if members.is_empty() and tier != &"core":
			continue
		members.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return TypedRead.int_of(a, "place") < TypedRead.int_of(b, "place"))
		var heading: String = "%s · %d" % [SECTION_WORDS[tier], members.size()]
		if tier == &"core":
			heading = "%s · %d of %d places" % [SECTION_WORDS[tier], members.size(), core_places]
		section(heading)
		for row: Dictionary in members:
			member_row(row)
	var absent: Array[Dictionary] = view.absent()
	if absent.is_empty():
		return
	section("%s · %d" % [ABSENT_WORDS, absent.size()])
	for row: Dictionary in absent:
		var member_name: String = TypedRead.text(row, "name")
		var forget: Button = HudStyle.window_button(null, "Forget", &"", func() -> void: view.forget(member_name))
		var made: SettingsWindow.Row = SettingsWindow.row("%s · %s" % [member_name, choice_name(StringName(TypedRead.text(row, "as")))], forget)
		column.add_child(made)
		controls["absent:%s" % GroupView.key_of(member_name)] = forget

static func choice_name(choice: StringName) -> String:
	return str(GroupFrames.CHOICE_WORDS.get(choice, String(choice)))

func member_row(row: Dictionary) -> void:
	var id: int = TypedRead.int_of(row, "id")
	var member: Dictionary = view.state.member_of(id) if view.state != null else {}
	var named: String = TypedRead.text(row, "name")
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
	_target_rows.add_child(column)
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
