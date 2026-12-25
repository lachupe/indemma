class_name StartScreen
extends PanelContainer

signal log_in_pressed
signal offline_pressed
signal try_again_pressed
signal cancel_pressed
signal exit_pressed
signal link_chosen(kind: String)
signal address_committed(host: String, port: int)

const LINK_KINDS: Array[String] = ["websocket", "embedded"]
const ABSENT_WORDS: String = "No MMapper at %s. Start it, or check the address and port."
const FIXED_WORDS: String = "Set by --mmapper=, so it cannot be changed here."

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
var address_row: HBoxContainer
var address_host := LineEdit.new()
var address_port := SpinBox.new()
var address_note := HudStyle.text(FIXED_WORDS, HudStyle.SMALL_SIZE, &"text_dim")
var mmapper_at: String = "%s:%d" % [LinkChoice.DEFAULT_MMAPPER_HOST, LinkChoice.DEFAULT_MMAPPER_PORT]
var address_fixed: bool = false
var _filling: bool = false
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
	HudStyle.window_button(log_in_button, "Play online", &"primary", func() -> void:
		commit_typed()
		log_in_pressed.emit())
	HudStyle.window_button(offline_button, "Play offline", &"", func() -> void: offline_pressed.emit())
	offline_choice.add_child(choice_head(offline_button, OFFLINE_OUTCOME))
	link_row = HBoxContainer.new()
	link_row.name = "ProxyRow"
	link_row.add_theme_constant_override("separation", HudStyle.GAP)
	link_row.add_child(HudStyle.text("Proxy", HudStyle.SMALL_SIZE, &"text_dim"))
	for kind: String in LINK_KINDS:
		link_picker.add_item(LinkChoice.KIND_WORDS[kind])
	link_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_picker.item_selected.connect(func(index: int) -> void:
		show_pill(LINK_KINDS[index])
		link_chosen.emit(LINK_KINDS[index]))
	link_row.add_child(link_picker)
	online_choice.add_child(link_row)
	address_row = HBoxContainer.new()
	address_row.name = "AddressRow"
	address_row.add_theme_constant_override("separation", HudStyle.GAP)
	address_row.visible = false
	address_row.add_child(HudStyle.text("Address", HudStyle.SMALL_SIZE, &"text_dim"))
	address_host.name = "MMapperHost"
	address_host.placeholder_text = LinkChoice.DEFAULT_MMAPPER_HOST
	address_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address_host.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	address_host.text_submitted.connect(func(_text: String) -> void: commit_address())
	address_host.focus_exited.connect(commit_address)
	address_row.add_child(address_host)
	address_row.add_child(HudStyle.text("Port", HudStyle.SMALL_SIZE, &"text_dim"))
	address_port.name = "MMapperPort"
	address_port.min_value = 1
	address_port.max_value = 65535
	address_port.step = 1
	address_port.rounded = true
	address_port.value = LinkChoice.DEFAULT_MMAPPER_PORT
	address_port.value_changed.connect(func(_value: float) -> void: commit_address())
	address_row.add_child(address_port)
	online_choice.add_child(address_row)
	address_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	address_note.visible = false
	online_choice.add_child(address_note)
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
	HudStyle.window_button(try_again_button, "Try again", &"", func() -> void:
		commit_typed()
		try_again_pressed.emit())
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
		focus_default()

func focus_default() -> void:
	if not typing():
		default_button().grab_focus()

func typing() -> bool:
	var holder: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return holder != null and (holder == address_host or holder == address_port.get_line_edit())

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
	status.text = ABSENT_WORDS % mmapper_at if state == "absent" else str(said[0]) + {"core-missing": " (play offline)"}.get(state, "")
	HudStyle.tint(status, StringName(said[1]))
	try_again_button.visible = state == "absent"
	try_again_button.disabled = false
	mmapper_absent = state in ["absent", "core-missing"]
	HudStyle.set_role(log_in_button, &"" if mmapper_absent else &"primary")
	HudStyle.set_role(offline_button, &"primary" if mmapper_absent else &"")
	if visible and is_inside_tree():
		focus_default()

func show_link(kind: String, core_missing: String, web: bool = OS.has_feature("web"), address: Dictionary = {}) -> void:
	link_row.visible = not web
	link_picker.set_item_disabled(1, not core_missing.is_empty())
	link_picker.select(maxi(0, LINK_KINDS.find(kind)))
	show_pill(LINK_KINDS[link_picker.selected])
	link_reason.text = "" if core_missing.is_empty() else "%s: not available (%s)." % [LinkChoice.KIND_WORDS["embedded"], core_missing]
	link_reason.visible = not web and not core_missing.is_empty()
	if not address.is_empty():
		show_address(str(address.get("host", LinkChoice.DEFAULT_MMAPPER_HOST)), int(address.get("port", LinkChoice.DEFAULT_MMAPPER_PORT)),
			bool(address.get("fixed", false)))
	address_row.visible = not web and kind == "websocket"
	address_note.visible = address_row.visible and address_fixed

func show_address(host: String, port: int, fixed: bool) -> void:
	_filling = true
	if address_host.text != host:
		address_host.text = host
	if int(address_port.value) != port:
		address_port.value = port
	_filling = false
	mmapper_at = "%s:%d" % [host, port]
	address_fixed = fixed
	refresh()

func commit_typed() -> void:
	address_port.apply()
	commit_address()

func commit_address() -> void:
	if _filling or address_fixed or phase != "choose":
		return
	address_committed.emit(address_host.text, int(address_port.value))

func show_pill(kind: String) -> void:
	proxy_words.text = LinkChoice.KIND_WORDS.get(kind, LinkChoice.KIND_WORDS["websocket"])

func say_notice(text: String) -> void:
	notice.text = text
	notice.visible = not text.is_empty()

func set_loading(on: bool) -> void:
	if loading == on:
		return
	loading = on
	refresh()
	if not on and visible and is_inside_tree():
		focus_default()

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
	address_host.editable = choosing and not address_fixed
	address_port.editable = choosing and not address_fixed
	address_note.visible = address_row.visible and address_fixed
	if not choosing:
		try_again_button.visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and phase == "choose" and not loading and not typing():
		default_button().pressed.emit()
		get_viewport().set_input_as_handled()
