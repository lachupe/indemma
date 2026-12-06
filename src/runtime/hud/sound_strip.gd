class_name SoundStrip
extends HBoxContainer

const STEP: float = 0.05
const SLIDER_WIDTH: float = 120.0

var settings: SoundSettings = null
var mute_button := EdgeMenu.GlyphButton.new()
var music_button := EdgeMenu.GlyphButton.new()
var ambience_button := EdgeMenu.GlyphButton.new()
var volume_button := EdgeMenu.GlyphButton.new()
var volume_popup := PopupPanel.new()
var volume_slider := HSlider.new()

func _init() -> void:
	name = "SoundStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 2)
	for part: Array in [[mute_button, "MuteButton", &"speaker", "Mute"], [music_button, "MusicButton", &"note", "Music"],
			[ambience_button, "AmbienceButton", &"wind", "Ambience"], [volume_button, "VolumeButton", &"volume", "Volume"]]:
		var button: EdgeMenu.GlyphButton = part[0]
		button.name = str(part[1])
		button.glyph = part[2]
		button.tooltip_text = str(part[3])
		add_child(button)
	mute_button.pressed.connect(func() -> void: flip(SoundSettings.MUTE))
	music_button.pressed.connect(func() -> void: flip(SoundSettings.MUSIC_ON))
	ambience_button.pressed.connect(func() -> void: flip(SoundSettings.AMBIENCE_ON))
	volume_button.pressed.connect(open_volume)
	volume_button.gui_input.connect(wheel)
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
	volume_popup.name = "VolumePopup"
	volume_popup.add_child(volume_slider)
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
	mute_button.on = settings.on(SoundSettings.MUTE)
	music_button.on = settings.on(SoundSettings.MUSIC_ON)
	ambience_button.on = settings.on(SoundSettings.AMBIENCE_ON)
	volume_button.fill = settings.level(SoundSettings.MASTER)
	volume_slider.set_value_no_signal(settings.level(SoundSettings.MASTER))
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
	var at: Vector2 = volume_button.get_screen_position() + Vector2(volume_button.size.x - SLIDER_WIDTH, volume_button.size.y)
	volume_popup.popup(Rect2i(Vector2i(at), Vector2i(int(SLIDER_WIDTH), int(HudStyle.HIT))))
