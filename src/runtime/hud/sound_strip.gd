class_name SoundStrip
extends HBoxContainer

signal settings_requested

const STEP: float = 0.05
const SLIDER_WIDTH: float = 136.0
const READOUT_WIDTH: float = 44.0
const TOGGLE_GUARD_MS: int = 300
const CHANNELS: Array[Array] = [
	[SoundSettings.MUSIC_ON, SoundSettings.MUSIC, "Music", "Each area's own music"],
	[SoundSettings.AMBIENCE_ON, SoundSettings.AMBIENCE, "Ambience", "The sound of the land and the room"],
	[SoundSettings.EFFECTS_ON, SoundSettings.EFFECTS, "Effects", "Fights, spells, skills, footsteps, doors and items"],
	[SoundSettings.NOTIFY_ON, SoundSettings.NOTIFY, "Notifications", "Tells, alerts and interface sounds"],
]

var settings: SoundSettings = null
var mute_button := EdgeMenu.GlyphButton.new()
var volume_button := EdgeMenu.GlyphButton.new()
var volume_popup := PopupPanel.new()
var volume_slider := HSlider.new()
var settings_button := Button.new()
var ticks: Dictionary[StringName, CheckBox] = {}
var sliders: Dictionary[StringName, HSlider] = {}
var readouts: Dictionary[StringName, Label] = {}
var _percent := HudStyle.text("100%", HudStyle.TINY_SIZE, &"text_dim")
var _popup_closed_ms: int = -1000
var _closing_self: bool = false

func _init() -> void:
	name = "SoundStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 2)
	volume_button.name = "VolumeButton"
	volume_button.glyph = &"volume"
	volume_button.tooltip_text = "Sound (click for controls, wheel adjusts volume)"
	volume_button.pressed.connect(open_volume)
	volume_button.gui_input.connect(wheel)
	add_child(volume_button)
	volume_popup.name = "VolumePopup"
	volume_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	volume_popup.popup_hide.connect(_on_popup_hidden)
	var pop_panel := PanelContainer.new()
	HudStyle.window_ground(pop_panel, 10.0)
	volume_popup.add_child(pop_panel)
	var pop_col := VBoxContainer.new()
	pop_col.add_theme_constant_override("separation", 8)
	pop_panel.add_child(pop_col)
	pop_col.add_child(HudStyle.text("SOUND", HudStyle.TINY_SIZE, &"title"))
	pop_col.add_child(HudStyle.rule())
	var grid := GridContainer.new()
	grid.name = "ChannelsGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	pop_col.add_child(grid)
	var master_cell := HBoxContainer.new()
	master_cell.add_theme_constant_override("separation", 4)
	mute_button.name = "MuteButton"
	mute_button.glyph = &"speaker"
	mute_button.tooltip_text = "Mute all"
	mute_button.pressed.connect(func() -> void: flip(SoundSettings.MUTE))
	master_cell.add_child(mute_button)
	var master_label: Label = HudStyle.text("Master", HudStyle.SMALL_SIZE, &"text")
	master_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	master_cell.add_child(master_label)
	grid.add_child(master_cell)
	volume_slider.name = "VolumeSlider"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudStyle.keep_keys_away(volume_slider)
	volume_slider.value_changed.connect(func(at: float) -> void: set_level(SoundSettings.MASTER, at))
	volume_slider.drag_ended.connect(func(_moved: bool) -> void: store_level(SoundSettings.MASTER))
	grid.add_child(volume_slider)
	sliders[SoundSettings.MASTER] = volume_slider
	_percent.name = "MasterValue"
	_percent.custom_minimum_size.x = READOUT_WIDTH
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(_percent)
	readouts[SoundSettings.MASTER] = _percent
	for row: Array in CHANNELS:
		var on_key: StringName = row[0]
		var level_key: StringName = row[1]
		add_channel(grid, on_key, level_key, str(row[2]), str(row[3]))
	pop_col.add_child(HudStyle.rule())
	settings_button.name = "SoundSettingsButton"
	HudStyle.window_button(settings_button, "Sound settings…", &"", open_settings)
	settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pop_col.add_child(settings_button)
	add_child(volume_popup)
	visible = false

func add_channel(grid: GridContainer, on_key: StringName, level_key: StringName, label: String, tip: String) -> void:
	var box := CheckBox.new()
	box.name = String(on_key)
	box.text = label
	box.tooltip_text = tip
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void: set_flag(on_key, pressed))
	grid.add_child(box)
	ticks[on_key] = box
	var bar := HSlider.new()
	bar.name = String(level_key)
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.01
	bar.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudStyle.keep_keys_away(bar)
	bar.value_changed.connect(func(at: float) -> void: set_level(level_key, at))
	bar.drag_ended.connect(func(_moved: bool) -> void: store_level(level_key))
	grid.add_child(bar)
	sliders[level_key] = bar
	var readout: Label = HudStyle.text("100%", HudStyle.TINY_SIZE, &"text_dim")
	readout.name = String(level_key) + "Value"
	readout.custom_minimum_size.x = READOUT_WIDTH
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(readout)
	readouts[level_key] = readout

func bind(source: SoundSettings) -> void:
	settings = source
	settings.changed.connect(func(_key: StringName) -> void: show_state())
	visible = true
	show_state()

func flip(key: StringName) -> void:
	if settings != null:
		settings.set_value(key, not settings.on(key))

func set_flag(key: StringName, on: bool) -> void:
	if settings != null:
		settings.set_value(key, on)

func set_level(key: StringName, at: float) -> void:
	if settings != null:
		settings.set_value(key, at, false)

func store_level(key: StringName) -> void:
	if settings != null:
		settings.store(key)

func hide_popup() -> void:
	_closing_self = true
	_popup_closed_ms = -1000
	volume_popup.hide()
	_closing_self = false

func _on_popup_hidden() -> void:
	if _closing_self:
		return
	if volume_button.is_inside_tree() and volume_button.get_global_rect().has_point(volume_button.get_global_mouse_position()):
		_popup_closed_ms = Time.get_ticks_msec()

func open_settings() -> void:
	hide_popup()
	settings_requested.emit()

func show_state() -> void:
	if settings == null:
		return
	var muted: bool = settings.on(SoundSettings.MUTE)
	mute_button.on = muted
	var level: float = settings.level(SoundSettings.MASTER)
	volume_button.fill = level
	volume_button.on = muted
	volume_slider.set_value_no_signal(level)
	volume_slider.modulate = Color.WHITE if not muted else HudStyle.fade(0.5)
	_percent.text = "Muted" if muted else "%d%%" % roundi(level * 100.0)
	for row: Array in CHANNELS:
		var on_key: StringName = row[0]
		var level_key: StringName = row[1]
		var on: bool = settings.on(on_key)
		var at: float = settings.level(level_key)
		var tint: Color = Color.WHITE if (on and not muted) else HudStyle.fade(0.5)
		ticks[on_key].set_pressed_no_signal(on)
		sliders[level_key].set_value_no_signal(at)
		sliders[level_key].modulate = tint
		readouts[level_key].text = "%d%%" % roundi(at * 100.0)
		readouts[level_key].modulate = tint
	mute_button.queue_redraw()
	volume_button.queue_redraw()

func wheel(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or settings == null:
		return
	var step: float = STEP if click.button_index == MOUSE_BUTTON_WHEEL_UP else -STEP if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0
	if step == 0.0:
		return
	settings.set_value(SoundSettings.MASTER, settings.level(SoundSettings.MASTER) + step)
	volume_button.accept_event()

func open_volume() -> void:
	if volume_popup.visible:
		hide_popup()
		return
	if Time.get_ticks_msec() - _popup_closed_ms < TOGGLE_GUARD_MS:
		_popup_closed_ms = -1000
		return
	volume_popup.reset_size()
	var wanted: Vector2i = Vector2i(volume_popup.get_contents_minimum_size().ceil())
	var rect: Rect2 = volume_button.get_global_rect()
	var at := Vector2i(int(rect.end.x - wanted.x), int(rect.end.y + 4.0))
	var view: Vector2 = get_viewport_rect().size
	if view.x > 0.0 and view.y > 0.0:
		at.x = clampi(at.x, 4, maxi(4, int(view.x) - wanted.x - 4))
		at.y = clampi(at.y, 4, maxi(4, int(view.y) - wanted.y - 4))
	volume_popup.popup(Rect2i(at, wanted))
