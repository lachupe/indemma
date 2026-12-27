class_name TrackPill
extends PanelContainer

signal pursue_requested
signal tracks_requested
signal dismissed

var status_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var pursue_button := Button.new()
var tracks_button := Button.new()
var dismiss_button := Button.new()
var _bloody: bool = false

func _init() -> void:
	name = "TrackPill"
	visible = false
	HudStyle.on_theme(self, repaint)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(row)

	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.clip_text = true
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.custom_minimum_size = Vector2(140.0, 0.0)
	row.add_child(status_label)

	HudStyle.window_button(pursue_button, "Pursue", &"primary")
	pursue_button.tooltip_text = "Move toward quarry tracks"
	pursue_button.pressed.connect(func() -> void: pursue_requested.emit())
	row.add_child(pursue_button)

	HudStyle.window_button(tracks_button, "Tracks")
	tracks_button.tooltip_text = "Open first-room track readings"
	tracks_button.pressed.connect(func() -> void: tracks_requested.emit())
	row.add_child(tracks_button)

	HudStyle.close_button(dismiss_button)
	dismiss_button.name = "Dismiss"
	dismiss_button.tooltip_text = "Hide active hunt bar"
	dismiss_button.pressed.connect(func() -> void:
		hide()
		dismissed.emit())
	row.add_child(dismiss_button)

	repaint()

func show_hunting(active: bool, info: Dictionary) -> void:
	visible = active
	if not active:
		_bloody = false
		return
	var target: String = str(info.get("target", "quarry"))
	var dir: String = str(info.get("direction", ""))
	var end_reason: String = str(info.get("end_reason", ""))
	var lost: bool = bool(info.get("lost", false)) or end_reason == "lost"
	var arrived: bool = bool(info.get("arrived", false)) or end_reason == "found"
	var bloody: bool = bool(info.get("bloody", false))
	var pursue_key: String = str(info.get("pursue_key", "U"))
	var bloody_tag: String = " (bloody)" if bloody else ""
	_bloody = bloody and not arrived and not lost and end_reason.is_empty()
	HudStyle.tint(status_label, &"danger" if _bloody else &"title")
	if arrived:
		status_label.text = "Found: %s" % target
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Quarry is in this room"
	elif lost:
		status_label.text = "Lost trail: %s" % target
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Trail lost — scan room tracks again"
	elif end_reason == "cannot":
		status_label.text = "Cannot track here"
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Tracking cannot be used here"
	elif end_reason == "stopped":
		status_label.text = "Stopped tracking"
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Tracking stopped"
	elif end_reason == "no-trail":
		status_label.text = "No active trail"
		pursue_button.disabled = true
		pursue_button.tooltip_text = "No trail to follow"
	elif not dir.is_empty():
		status_label.text = "Tracking %s%s → %s · %s: Pursue" % [target, bloody_tag, dir, pursue_key]
		pursue_button.disabled = false
		pursue_button.tooltip_text = "Pursue quarry %s (%s)" % [dir, pursue_key]
	else:
		status_label.text = "Tracking %s%s" % [target, bloody_tag]
		pursue_button.disabled = false
		pursue_button.tooltip_text = "Follow trail toward quarry"
	status_label.clip_text = true
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.custom_minimum_size.x = 140.0
	reset_size()

func fit_width(max_width: float) -> void:
	var font: Font = status_label.get_theme_font("font")
	var label_w: float = ceilf(font.get_string_size(status_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, HudStyle.SMALL_SIZE).x) + 6.0 if font != null else 140.0
	status_label.clip_text = true
	status_label.custom_minimum_size.x = 0.0
	var chrome: float = get_combined_minimum_size().x
	var avail: float = minf(maxf(max_width - chrome, 0.0), 420.0)
	if label_w > avail:
		status_label.clip_text = true
		status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		status_label.custom_minimum_size.x = avail
	else:
		status_label.clip_text = false
		status_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		status_label.custom_minimum_size.x = maxf(label_w, minf(140.0, avail))

func repaint() -> void:
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	HudStyle.tint(status_label, &"danger" if _bloody else &"title")
