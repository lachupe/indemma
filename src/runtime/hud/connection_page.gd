class_name ConnectionPage
extends VBoxContainer

var session: Contexts.SessionContext = null
var mode_picker := OptionButton.new()
var mode_row: SettingsWindow.Row = null
var mume_host := LineEdit.new()
var mume_port := SpinBox.new()
var mume_tls := CheckBox.new()
var mmapper_host := LineEdit.new()
var mmapper_port := SpinBox.new()
var url_preview := HudStyle.text(MumeLink.DEFAULT_URL, HudStyle.SMALL_SIZE, &"text_dim")
var status_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"accent")
var reset_button := Button.new()
var _filling: bool = false

func _init() -> void:
	HeldNodes.own(self)
	name = "ConnectionPage"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_to_group(SettingsWindow.ROWS_PAGE)

func section(words: String) -> void:
	if get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = float(HudStyle.GAP_GROUP)
		add_child(gap)
	HudStyle.group_heading(self, words)

func bind(context: Contexts.SessionContext) -> void:
	session = context
	section("Connection mode")
	mode_picker.name = "TransportMode"
	mode_picker.add_item("Built-in core (direct to MUME)")
	mode_picker.add_item("Local MMapper (external proxy)")
	mode_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(mode_picker)
	mode_picker.item_selected.connect(on_mode_selected)
	mode_row = SettingsWindow.row("Proxy / transport", mode_picker, "Disconnect before switching transport")
	add_child(mode_row)
	status_label.name = "ConnectionStatus"
	status_label.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(SettingsWindow.row("Next target", status_label))

	section("Built-in core (direct to MUME)")
	mume_host.name = "MumeHost"
	mume_host.placeholder_text = CoreTransport.DEFAULT_HOST
	mume_host.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	mume_host.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	mume_host.text_submitted.connect(func(_text: String) -> void: apply_fields())
	mume_host.focus_exited.connect(apply_fields)
	add_child(SettingsWindow.row("MUME address", mume_host, "Server hostname or IP when using the built-in core"))

	mume_port.name = "MumePort"
	mume_port.min_value = 1
	mume_port.max_value = 65535
	mume_port.step = 1
	mume_port.rounded = true
	mume_port.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	mume_port.value_changed.connect(func(_v: float) -> void: apply_fields())
	add_child(SettingsWindow.row("MUME port", mume_port, "Default 4242"))

	mume_tls.name = "MumeTls"
	mume_tls.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(mume_tls)
	mume_tls.toggled.connect(func(_on: bool) -> void: apply_fields())
	add_child(SettingsWindow.row("Use TLS encryption", mume_tls, "Recommended; turn off only for plain telnet"))

	section("Local MMapper (external proxy)")
	mmapper_host.name = "MMapperHost"
	mmapper_host.placeholder_text = LinkChoice.DEFAULT_MMAPPER_HOST
	mmapper_host.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	mmapper_host.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	mmapper_host.text_submitted.connect(func(_text: String) -> void: apply_fields())
	mmapper_host.focus_exited.connect(apply_fields)
	add_child(SettingsWindow.row("MMapper address", mmapper_host, "Host where your local MMapper WebSocket listens"))

	mmapper_port.name = "MMapperPort"
	mmapper_port.min_value = 1
	mmapper_port.max_value = 65535
	mmapper_port.step = 1
	mmapper_port.rounded = true
	mmapper_port.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	mmapper_port.value_changed.connect(func(_v: float) -> void: apply_fields())
	add_child(SettingsWindow.row("MMapper port", mmapper_port, "Default 4243"))

	url_preview.name = "WebSocketUrl"
	url_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	url_preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(SettingsWindow.row("WebSocket URL", url_preview))

	var spacer := Control.new()
	spacer.custom_minimum_size.y = float(HudStyle.GAP)
	add_child(spacer)
	HudStyle.window_button(reset_button, "Reset connection defaults", &"", reset_defaults)
	reset_button.name = "ResetConnectionDefaults"
	add_child(SettingsWindow.row("", reset_button))
	refresh()

func on_mode_selected(index: int) -> void:
	if _filling or session == null:
		return
	var kind: String = "embedded" if index == 0 else "websocket"
	session.update_connection_settings({"link": kind})
	refresh()

func apply_fields() -> void:
	if _filling or session == null:
		return
	var host_val: String = mume_host.text.strip_edges()
	var ws_host: String = mmapper_host.text.strip_edges()
	session.update_connection_settings({
		"mume_host": host_val if not host_val.is_empty() else CoreTransport.DEFAULT_HOST,
		"mume_port": int(mume_port.value),
		"mume_tls": mume_tls.button_pressed,
		"mmapper_host": ws_host if not ws_host.is_empty() else LinkChoice.DEFAULT_MMAPPER_HOST,
		"mmapper_port": int(mmapper_port.value),
	})
	update_preview()

func reset_defaults() -> void:
	if session != null:
		session.update_connection_settings({
			"mume_host": CoreTransport.DEFAULT_HOST,
			"mume_port": CoreTransport.DEFAULT_PORT,
			"mume_tls": true,
			"mmapper_host": LinkChoice.DEFAULT_MMAPPER_HOST,
			"mmapper_port": LinkChoice.DEFAULT_MMAPPER_PORT,
		})
	refresh()

func update_preview() -> void:
	var ws_host: String = mmapper_host.text.strip_edges()
	var url: String = LinkChoice.mmapper_url_of(ws_host, int(mmapper_port.value))
	url_preview.text = url
	var mode_index: int = mode_picker.selected
	if mode_index == 0:
		var m_host: String = mume_host.text.strip_edges()
		if m_host.is_empty():
			m_host = CoreTransport.DEFAULT_HOST
		status_label.text = "Built-in core -> %s:%d (%s)" % [m_host, int(mume_port.value), "TLS" if mume_tls.button_pressed else "plain telnet"]
	else:
		status_label.text = "Local MMapper -> %s" % url

func refresh() -> void:
	_filling = true
	var data: Dictionary = session.connection_settings() if session != null else {}
	var link: MumeLink = session.link_now() if session != null else null
	var current_kind: String = str(data.get("link", ""))
	if current_kind.is_empty() and link != null:
		current_kind = LinkChoice.kind_of(link.current_transport())
	var embedded: bool = current_kind == "embedded"
	mode_picker.select(0 if embedded else 1)
	var online: bool = link != null and (link.state != "disconnected" or link is OfflineLink)
	var core_missing: String = LinkChoice.core_unavailable()
	mode_picker.set_item_disabled(0, not core_missing.is_empty())
	mode_picker.disabled = online
	if mode_row != null:
		if online:
			mode_row.note.text = "Disconnect before switching transport"
		elif not core_missing.is_empty():
			mode_row.note.text = "Built-in core unavailable: " + core_missing
		else:
			mode_row.note.text = "Changes take effect on your next connection"
		mode_row.set_enabled(not online)
	mume_host.text = str(data.get("mume_host", CoreTransport.DEFAULT_HOST))
	mume_port.value = TypedRead.int_of(data, "mume_port", CoreTransport.DEFAULT_PORT)
	mume_tls.set_pressed_no_signal(TypedRead.flag(data, "mume_tls", true))
	mmapper_host.text = str(data.get("mmapper_host", LinkChoice.DEFAULT_MMAPPER_HOST))
	mmapper_port.value = TypedRead.int_of(data, "mmapper_port", LinkChoice.DEFAULT_MMAPPER_PORT)
	_filling = false
	update_preview()
