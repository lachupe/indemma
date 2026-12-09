class_name SoundPage
extends VBoxContainer

const SLIDER_WIDTH: float = 200.0

var settings: SoundSettings = null
var ticks: Dictionary[StringName, CheckBox] = {}
var sliders: Dictionary[StringName, HSlider] = {}
var choices: Dictionary[StringName, OptionButton] = {}

func _init() -> void:
	name = "SoundPage"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_to_group(SettingsWindow.ROWS_PAGE)

func bind(source: SoundSettings) -> void:
	settings = source
	HudStyle.group_heading(self, "Sound")
	tick(SoundSettings.MUTE, "Mute", "Every sound off; the strip over the minimap has the same switch")
	slider(SoundSettings.MASTER, "Volume")
	HudStyle.group_heading(self, "Music")
	tick(SoundSettings.MUSIC_ON, "Music", "Each area's own music")
	slider(SoundSettings.MUSIC, "Music volume")
	slider(SoundSettings.MUSIC_FADE, "Music fade", "Seconds one area's music takes to turn into the next", 1.0)
	HudStyle.group_heading(self, "Ambience")
	tick(SoundSettings.AMBIENCE_ON, "Ambience", "The sound of the land and the room")
	slider(SoundSettings.AMBIENCE, "Ambience volume")
	HudStyle.group_heading(self, "Effects")
	tick(SoundSettings.EFFECTS_ON, "Effects", "Fights, spells and doors")
	slider(SoundSettings.EFFECTS, "Effects volume", "Fights, spells and doors, from where they happen")
	tick(SoundSettings.STEPS_ON, "Footsteps", "Steps by the ground, hooves, wading and swimming")
	tick(SoundSettings.NOTIFY_ON, "Notifications", "Tells, levels and effects on you")
	slider(SoundSettings.NOTIFY, "Notifications volume")
	tick(SoundSettings.UI_ON, "Interface sounds", "Clicks, windows opening and closing, pages and alerts")
	choice(SoundSettings.TELL, "Tell sound", ["When idle", "Always", "Never"],
		"A ping when a player tells you something; idle is a minute with no key or click, or the window in the background")
	settings.changed.connect(func(_key: StringName) -> void: refresh())
	refresh()

func tick(key: StringName, words: String, note: String = "") -> void:
	var box := CheckBox.new()
	box.name = String(key)
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void: settings.set_value(key, pressed))
	add_child(SettingsWindow.row(words, box, note))
	ticks[key] = box

func slider(key: StringName, words: String, note: String = "", step: float = 0.01) -> void:
	var bar := HSlider.new()
	var span: Vector2 = SoundSettings.range_of(key)
	bar.name = String(key)
	bar.min_value = span.x
	bar.max_value = span.y
	bar.step = step
	bar.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	HudStyle.keep_keys_away(bar)
	bar.value_changed.connect(func(at: float) -> void: settings.set_value(key, at, false))
	bar.drag_ended.connect(func(_moved: bool) -> void: settings.store(key))
	add_child(SettingsWindow.row(words, bar, note))
	sliders[key] = bar

func choice(key: StringName, words: String, labels: PackedStringArray, note: String = "") -> void:
	var pick := OptionButton.new()
	pick.name = String(key)
	pick.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(pick)
	for label: String in labels:
		pick.add_item(label)
	pick.item_selected.connect(func(at: int) -> void: settings.set_value(key, SoundSettings.choices_of(key)[at]))
	add_child(SettingsWindow.row(words, pick, note))
	choices[key] = pick

func refresh() -> void:
	if settings == null:
		return
	for key: StringName in ticks:
		ticks[key].set_pressed_no_signal(settings.on(key))
	for key: StringName in sliders:
		sliders[key].set_value_no_signal(settings.level(key))
	for key: StringName in choices:
		choices[key].select(SoundSettings.choices_of(key).find(settings.choice(key)))
