class_name TrackPill
extends PanelContainer

signal pursue_requested
signal tracks_requested
signal dismissed

var status_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var pursue_button := Button.new()
var tracks_button := Button.new()
var dismiss_button := Button.new()

func _init() -> void:
	name = "TrackPill"
	visible = false
	HudStyle.on_theme(self, repaint)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(row)

	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.clip_text = true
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
		return
	var target: String = str(info.get("target", "quarry"))
	var dir: String = str(info.get("direction", ""))
	var lost: bool = bool(info.get("lost", false))
	var arrived: bool = bool(info.get("arrived", false))
	if arrived:
		status_label.text = "Quarry here: %s" % target
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Quarry is in this room"
	elif lost:
		status_label.text = "Lost trail: %s" % target
		pursue_button.disabled = true
		pursue_button.tooltip_text = "Trail lost — scan room tracks again"
	elif not dir.is_empty():
		status_label.text = "Tracking %s → %s" % [target, dir]
		pursue_button.disabled = false
		pursue_button.tooltip_text = "Pursue quarry " + dir
	else:
		status_label.text = "Tracking %s" % target
		pursue_button.disabled = false
		pursue_button.tooltip_text = "Follow trail toward quarry"
	reset_size()

func repaint() -> void:
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	HudStyle.tint(status_label, &"title")
