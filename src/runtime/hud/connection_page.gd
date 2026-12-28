class_name ConnectionPage
extends VBoxContainer

const CLIENTS_NOTE: String = "Any program of this computer may then read the terminal and play your character; with Player scripts on it can also run scripts, which can do anything on this computer"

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
var clients_on := CheckBox.new()
var clients_port := SpinBox.new()
var clients_row: SettingsWindow.Row = null
var mmapper_on := CheckBox.new()
var mmapper_prefix := LineEdit.new()
var shared_status := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var hide_console_shared := CheckBox.new()
var client_port: ClientPort = null
var mmapper: MmapperCommands = null
var hud: Hud = null
var remember: Callable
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
	mode_picker.add_item(LinkChoice.KIND_WORDS["embedded"])
	mode_picker.add_item(LinkChoice.KIND_WORDS["websocket"])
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

	section(LinkChoice.KIND_WORDS["embedded"])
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

	section(LinkChoice.KIND_WORDS["websocket"])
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

func bind_clients(port: ClientPort, layer: MmapperCommands, keep: Callable) -> void:
	client_port = port
	mmapper = layer
	remember = keep
	section("Other clients")
	clients_on.name = "OtherClient"
	clients_on.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(clients_on)
	clients_on.toggled.connect(func(_on: bool) -> void: apply_clients())
	clients_row = SettingsWindow.row("Let another client connect", clients_on, CLIENTS_NOTE)
	add_child(clients_row)
	clients_port.name = "OtherClientPort"
	clients_port.min_value = 1
	clients_port.max_value = 65535
	clients_port.step = 1
	clients_port.rounded = true
	clients_port.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	clients_port.value_changed.connect(func(_v: float) -> void: apply_clients())
	add_child(SettingsWindow.row("Port for the other client", clients_port, "Default %d, MMapper's own; choose another while MMapper runs" % ClientPort.DEFAULT_PORT))
	mmapper_on.name = "MmapperCommands"
	mmapper_on.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(mmapper_on)
	mmapper_on.toggled.connect(func(_on: bool) -> void: apply_mmapper())
	add_child(SettingsWindow.row("MMapper commands", mmapper_on, "Lines such as _open north and _timer countdown run as the client's own; _help lists them"))
	mmapper_prefix.name = "MmapperPrefix"
	mmapper_prefix.max_length = 1
	mmapper_prefix.custom_minimum_size.x = SettingsWindow.CONTROL_WIDTH
	mmapper_prefix.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	mmapper_prefix.text_submitted.connect(func(_text: String) -> void: apply_mmapper())
	mmapper_prefix.focus_exited.connect(apply_mmapper)
	add_child(SettingsWindow.row("MMapper commands start with", mmapper_prefix, "Default %s" % MmapperCommands.DEFAULT_PREFIX))
	client_port.changed.connect(refresh_clients)
	refresh_clients()

func bind_shared_layout(hud_node: Hud, keep: Callable) -> void:
	hud = hud_node
	if keep.is_valid():
		remember = keep
	section("My client + Indemma")
	shared_status.name = "SharedInputStatus"
	shared_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shared_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(SettingsWindow.row("Shared input", shared_status))
	hide_console_shared.name = "HideConsoleInShared"
	hide_console_shared.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(hide_console_shared)
	hide_console_shared.toggled.connect(func(_on: bool) -> void: apply_shared_layout())
	add_child(SettingsWindow.row("Hide Log & command line in shared mode", hide_console_shared,
		"Keep the 3D view, room panel, minimap, vitals and group while your classic client holds the text log"))
	refresh_shared_layout()

func apply_shared_layout() -> void:
	if _filling or hud == null:
		return
	hud.set_hide_console_in_shared(hide_console_shared.button_pressed)
	if remember.is_valid():
		remember.call()

func refresh_shared_layout() -> void:
	if hud == null:
		return
	var was: bool = _filling
	_filling = true
	hide_console_shared.set_pressed_no_signal(hud.hide_console_in_shared)
	var link: MumeLink = session.link_now() if session != null else null
	if link == null or not link.is_open():
		shared_status.text = "Not connected"
	elif link.role == "shared":
		shared_status.text = "Shared with your client"
	elif link.role == "driving":
		shared_status.text = "Driving alone"
	else:
		shared_status.text = "Observing only"
	_filling = was

func apply_clients() -> void:
	if _filling or client_port == null:
		return
	client_port.use(clients_on.button_pressed, int(clients_port.value))
	remember.call()

func apply_mmapper() -> void:
	if _filling or mmapper == null:
		return
	mmapper.use(mmapper_on.button_pressed, mmapper_prefix.text)
	refresh_clients()

func refresh_clients() -> void:
	if client_port == null:
		return
	var was: bool = _filling
	_filling = true
	clients_on.set_pressed_no_signal(client_port.on)
	clients_on.disabled = not ClientPort.possible()
	clients_port.value = client_port.port
	clients_row.note.text = "%s. %s" % [client_port.state_words(), CLIENTS_NOTE]
	mmapper_on.set_pressed_no_signal(mmapper.on)
	mmapper_prefix.text = mmapper.prefix
	_filling = was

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
		status_label.text = "%s -> %s:%d (%s)" % [LinkChoice.KIND_WORDS["embedded"], m_host, int(mume_port.value), "TLS" if mume_tls.button_pressed else "plain telnet"]
	else:
		status_label.text = "%s -> %s" % [LinkChoice.KIND_WORDS["websocket"], url]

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
			mode_row.note.text = LinkChoice.KIND_WORDS["embedded"] + " unavailable: " + core_missing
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
	refresh_clients()
	refresh_shared_layout()
