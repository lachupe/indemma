class_name StartScreen
extends PanelContainer

signal log_in_pressed
signal offline_pressed
signal try_again_pressed
signal cancel_pressed
signal exit_pressed
signal link_chosen(kind: String)

const LINK_KINDS: Array[String] = ["websocket", "embedded"]
const PILL_WORDS: Dictionary[String, String] = {"websocket": "Separate MMapper", "embedded": "Built-in core"}

const OFFLINE_OUTCOME: String = "Walk the map with a stored profile. Nothing goes to MUME."

var phase: String = "choose"

var title := HudStyle.text("Indemma", HudStyle.HERO_SIZE, &"title")
var proxy_pill := PanelContainer.new()
var proxy_words := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var status := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var log_in_button := Button.new()
var offline_button := Button.new()
var try_again_button := Button.new()
var cancel_button := Button.new()
var exit_button := Button.new()
var link_picker := OptionButton.new()
var link_reason := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var link_row: HBoxContainer
var choices: HBoxContainer
var online_choice := VBoxContainer.new()
var offline_choice := VBoxContainer.new()
var mmapper_absent: bool = false
var loading: bool = false

func _init() -> void:
	name = "StartScreen"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"compact")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	proxy_pill.name = "ProxyPill"
	proxy_pill.add_theme_stylebox_override("panel", HudStyle.soft_panel())
	proxy_words.name = "ProxyWords"
	proxy_pill.add_child(proxy_words)
	show_pill(LINK_KINDS[0])
	column.add_child(HudStyle.window_head(title, Callable(), [proxy_pill] as Array[Control]))
	title.add_theme_font_size_override("font_size", HudStyle.HERO_SIZE)
	online_choice.name = "OnlineChoice"
	offline_choice.name = "OfflineChoice"
	for box: VBoxContainer in [online_choice, offline_choice]:
		box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(online_choice)
	column.add_child(HudStyle.rule())
	column.add_child(offline_choice)
	HudStyle.window_button(log_in_button, "Play online", &"primary", func() -> void: log_in_pressed.emit())
	HudStyle.window_button(offline_button, "Play offline", &"", func() -> void: offline_pressed.emit())
	offline_choice.add_child(choice_head(offline_button, OFFLINE_OUTCOME))
	link_row = HBoxContainer.new()
	link_row.name = "ProxyRow"
	link_row.add_theme_constant_override("separation", HudStyle.GAP)
	link_row.add_child(HudStyle.text("Proxy", HudStyle.SMALL_SIZE, &"text_dim"))
	link_picker.add_item("MMapper")
	link_picker.add_item("Integrated MMapper core")
	link_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_picker.item_selected.connect(func(index: int) -> void:
		show_pill(LINK_KINDS[index])
		link_chosen.emit(LINK_KINDS[index]))
	link_row.add_child(link_picker)
	online_choice.add_child(link_row)
	var play_row := HBoxContainer.new()
	play_row.name = "PlayOnlineRow"
	play_row.alignment = BoxContainer.ALIGNMENT_END
	play_row.add_child(log_in_button)
	online_choice.add_child(play_row)
	link_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link_reason.visible = false
	online_choice.add_child(link_reason)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", HudStyle.GAP)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(status)
	HudStyle.window_button(try_again_button, "Try again", &"", func() -> void: try_again_pressed.emit())
	try_again_button.visible = false
	try_again_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(try_again_button)
	online_choice.add_child(status_row)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	online_choice.add_child(notice)
	log_in_button.focus_mode = Control.FOCUS_ALL
	offline_button.focus_mode = Control.FOCUS_ALL
	HudStyle.window_button(cancel_button, "Cancel", &"", func() -> void: cancel_pressed.emit())
	cancel_button.visible = false
	HudStyle.window_button(exit_button, "Exit", &"", func() -> void: exit_pressed.emit())
	exit_button.name = "Exit"
	choices = HudStyle.window_foot([exit_button, cancel_button] as Array[Button])
	column.add_child(choices)

static func choice_head(button: Button, outcome: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	var words := HudStyle.text(outcome, HudStyle.SMALL_SIZE, &"text_dim")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return row

func default_button() -> Button:
	return offline_button if mmapper_absent else log_in_button

func open(why: String = "") -> void:
	phase = "choose"
	say_notice(why)
	refresh()
	visible = true
	if is_inside_tree():
		default_button().grab_focus()

func close() -> void:
	visible = false

func show_connecting(text: String) -> void:
	phase = "connecting"
	status.text = text
	HudStyle.tint(status, &"text_dim")
	say_notice("")
	refresh()

func show_mmapper(state: String) -> void:
	if phase != "choose":
		return
	var said: Array = LinkStatus.PROBE_WORDS.get(state, LinkStatus.PROBE_WORDS["probing"])
	status.text = str(said[0]) + {"absent": " (start it, or play offline)", "core-missing": " (play offline)"}.get(state, "")
	HudStyle.tint(status, StringName(said[1]))
	try_again_button.visible = state == "absent"
	try_again_button.disabled = false
	mmapper_absent = state in ["absent", "core-missing"]
	HudStyle.set_role(log_in_button, &"" if mmapper_absent else &"primary")
	HudStyle.set_role(offline_button, &"primary" if mmapper_absent else &"")
	if visible and is_inside_tree():
		default_button().grab_focus()

func show_link(kind: String, core_missing: String, web: bool = OS.has_feature("web")) -> void:
	link_row.visible = not web
	link_picker.set_item_disabled(1, not core_missing.is_empty())
	link_picker.select(maxi(0, LINK_KINDS.find(kind)))
	show_pill(LINK_KINDS[link_picker.selected])
	link_reason.text = "" if core_missing.is_empty() else "Integrated MMapper core: not available (%s)." % core_missing
	link_reason.visible = not web and not core_missing.is_empty()

func show_pill(kind: String) -> void:
	proxy_words.text = PILL_WORDS.get(kind, PILL_WORDS["websocket"])

func say_notice(text: String) -> void:
	notice.text = text
	notice.visible = not text.is_empty()

func set_loading(on: bool) -> void:
	if loading == on:
		return
	loading = on
	refresh()
	if not on and visible and is_inside_tree():
		default_button().grab_focus()

func refresh() -> void:
	var choosing: bool = phase == "choose"
	log_in_button.visible = choosing
	offline_button.visible = choosing
	log_in_button.disabled = loading
	offline_button.disabled = loading
	offline_choice.visible = choosing
	cancel_button.visible = not choosing
	exit_button.visible = choosing
	link_picker.disabled = not choosing
	if not choosing:
		try_again_button.visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and phase == "choose" and not loading:
		default_button().pressed.emit()
		get_viewport().set_input_as_handled()
