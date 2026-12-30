class_name UnreadBanner
extends PanelContainer

signal open_requested(section: String)
signal dismissed

const LIFETIME: float = 18.0

var message_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var open_button := Button.new()
var dismiss_button := Button.new()

var primary_section: String = "news"
var _hide_timer := Timer.new()

func _init() -> void:
	name = "UnreadBanner"
	visible = false
	HudStyle.on_theme(self, repaint)

	_hide_timer.one_shot = true
	_hide_timer.timeout.connect(dismiss)
	add_child(_hide_timer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(row)

	var badge := HudStyle.text("●", HudStyle.SMALL_SIZE, &"accent")
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)

	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(message_label)

	HudStyle.window_button(open_button, "Open News", &"primary")
	open_button.pressed.connect(func() -> void:
		_hide_timer.stop()
		hide()
		open_requested.emit(primary_section))
	row.add_child(open_button)

	HudStyle.close_button(dismiss_button)
	dismiss_button.name = "Dismiss"
	dismiss_button.tooltip_text = "Dismiss unread notice"
	dismiss_button.pressed.connect(dismiss)
	row.add_child(dismiss_button)

	repaint()

func show_unread(summary: String, section: String = "news") -> void:
	var shown: String = section if not section.is_empty() else "news"
	var title: String = str(TextReaderState.GLOBAL_TITLES.get(shown, shown.capitalize())).split(" ")[0]
	offer(summary, "Open %s" % title, "Read the unread posts", shown)

func offer(words: String, button: String, tip: String, section: String) -> void:
	primary_section = section
	message_label.text = words
	open_button.text = button
	open_button.tooltip_text = tip
	visible = true
	if is_inside_tree():
		_hide_timer.start(LIFETIME)
	reset_size()

func fit_width(max_width: float) -> void:
	var font: Font = message_label.get_theme_font("font")
	var text_w: float = font.get_multiline_string_size(message_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x if font != null else 220.0
	var chrome_w: float = 180.0
	var avail: float = maxf(max_width - chrome_w, 100.0)
	if ceilf(text_w) + 6.0 > avail:
		message_label.clip_text = true
		message_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		message_label.custom_minimum_size.x = avail
	else:
		message_label.clip_text = false
		message_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		message_label.custom_minimum_size.x = ceilf(text_w) + 6.0

func dismiss() -> void:
	_hide_timer.stop()
	if not visible:
		return
	visible = false
	dismissed.emit()

func repaint() -> void:
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, true))
	HudStyle.tint(message_label, &"title")
