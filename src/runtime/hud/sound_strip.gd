class_name SoundStrip
extends HBoxContainer

const STEP: float = 0.05
const SLIDER_WIDTH: float = 156.0

var settings: SoundSettings = null
var mute_button := EdgeMenu.GlyphButton.new()
var music_button := EdgeMenu.GlyphButton.new()
var ambience_button := EdgeMenu.GlyphButton.new()
var volume_button := EdgeMenu.GlyphButton.new()
var volume_popup := PopupPanel.new()
var volume_slider := HSlider.new()
var _percent := HudStyle.text("100%", HudStyle.TINY_SIZE, &"text_dim")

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
	var pop_panel := PanelContainer.new()
	HudStyle.window_ground(pop_panel, 10.0)
	volume_popup.add_child(pop_panel)
	var pop_col := VBoxContainer.new()
	pop_col.add_theme_constant_override("separation", 8)
	pop_panel.add_child(pop_col)
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	pop_col.add_child(head_row)
	var head := HudStyle.text("SOUND", HudStyle.TINY_SIZE, &"title")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(head)
	head_row.add_child(_percent)
	pop_col.add_child(HudStyle.rule())
	volume_slider.name = "VolumeSlider"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	HudStyle.keep_keys_away(volume_slider)
	volume_slider.value_changed.connect(func(at: float) -> void:
		if settings != null:
			settings.set_value(SoundSettings.MASTER, at, false))
	volume_slider.drag_ended.connect(func(_moved: bool) -> void:
		if settings != null:
			settings.store(SoundSettings.MASTER))
	pop_col.add_child(volume_slider)
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 6)
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	pop_col.add_child(toggles)
	for part: Array in [[mute_button, "MuteButton", &"speaker", "Mute all"], [music_button, "MusicButton", &"note", "Music"],
			[ambience_button, "AmbienceButton", &"wind", "Ambience"]]:
		var button: EdgeMenu.GlyphButton = part[0]
		button.name = str(part[1])
		button.glyph = part[2]
		button.tooltip_text = str(part[3])
		toggles.add_child(button)
	mute_button.pressed.connect(func() -> void: flip(SoundSettings.MUTE))
	music_button.pressed.connect(func() -> void: flip(SoundSettings.MUSIC_ON))
	ambience_button.pressed.connect(func() -> void: flip(SoundSettings.AMBIENCE_ON))
	add_child(volume_popup)
	visible = false

func bind(source: SoundSettings) -> void:
	settings = source
	settings.changed.connect(func(_key: StringName) -> void: show_state())
	visible = true
	show_state()

func flip(key: StringName) -> void:
	if settings != null:
		settings.set_value(key, not settings.on(key))

func show_state() -> void:
	if settings == null:
		return
	var muted: bool = settings.on(SoundSettings.MUTE)
	mute_button.on = muted
	music_button.on = settings.on(SoundSettings.MUSIC_ON)
	ambience_button.on = settings.on(SoundSettings.AMBIENCE_ON)
	var level: float = settings.level(SoundSettings.MASTER)
	volume_button.fill = level
	volume_button.on = muted
	volume_slider.set_value_no_signal(level)
	_percent.text = "Muted" if muted else "%d%%" % roundi(level * 100.0)
	for button: EdgeMenu.GlyphButton in [mute_button, music_button, ambience_button, volume_button]:
		button.queue_redraw()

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
	volume_popup.reset_size()
	var wanted: Vector2i = Vector2i(volume_popup.get_contents_minimum_size().ceil())
	var rect: Rect2 = volume_button.get_global_rect()
	var at := Vector2i(int(rect.end.x - wanted.x), int(rect.end.y + 4.0))
	volume_popup.popup(Rect2i(at, wanted))
