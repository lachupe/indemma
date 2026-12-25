class_name SoundPage
extends VBoxContainer

const SLIDER_WIDTH: float = 176.0
const READOUT_WIDTH: float = 40.0

var settings: SoundSettings = null
var ticks: Dictionary[StringName, CheckBox] = {}
var sliders: Dictionary[StringName, HSlider] = {}
var readouts: Dictionary[StringName, Label] = {}
var choices: Dictionary[StringName, OptionButton] = {}
var stingers: Dictionary[String, CheckBox] = {}
var paths := PathTeller.new()
var folder_told: Label = HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")

func _init() -> void:
	name = "SoundPage"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_to_group(SettingsWindow.ROWS_PAGE)

func section(words: String) -> void:
	if get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = float(HudStyle.GAP_GROUP)
		add_child(gap)
	HudStyle.group_heading(self, words)

func bind(source: SoundSettings, catalogue: SoundCatalogue = null) -> void:
	settings = source
	section("Sound")
	tick(SoundSettings.MUTE, "Mute", "Every sound off; the Sound button over the minimap has the same switch")
	slider(SoundSettings.MASTER, "Volume")
	section("Music")
	tick(SoundSettings.MUSIC_ON, "Music", "Each area's own music")
	slider(SoundSettings.MUSIC, "Music volume")
	slider(SoundSettings.MUSIC_FADE, "Music fade", "Seconds one area's music takes to turn into the next", 1.0)
	choice(SoundSettings.MUSIC_SOURCE, "Music played", ["The game's", "Mine first", "None"],
		"Mine first: a track in the sounds folder's music.zone folder named after an area plays there, music.default where the game has none")
	section("Ambience")
	tick(SoundSettings.AMBIENCE_ON, "Ambience", "The sound of the land and the room")
	slider(SoundSettings.AMBIENCE, "Ambience volume")
	tick(SoundSettings.STINGERS_ON, "Occasional sounds", "Single sounds over the land: birds, drips, a far dog, falling stones")
	var sounds: SoundCatalogue = catalogue if catalogue != null else SoundCatalogue.shipped()
	for id: String in BedStingers.sounds_of(sounds):
		var what: String = TypedRead.text(sounds.entry(id), "what")
		stinger_tick(id, what.left(1).to_upper() + what.substr(1))
	section("Effects")
	tick(SoundSettings.EFFECTS_ON, "Effects", "Fights, spells and skills")
	slider(SoundSettings.EFFECTS, "Effects volume", "Fights, spells and skills, from where they happen")
	tick(SoundSettings.STEPS_ON, "Footsteps", "Steps by the ground, hooves, wading and swimming")
	tick(SoundSettings.DOORS_ON, "Doors", "Doors, gates and hatches opening and closing in your room")
	tick(SoundSettings.ITEMS_ON, "Items", "Things picked up, dropped, worn and wielded, and coins at a shop")
	tick(SoundSettings.NOTIFY_ON, "Notifications", "Tells and alerts")
	slider(SoundSettings.NOTIFY, "Notifications volume")
	tick(SoundSettings.UI_ON, "Interface sounds", "Clicks, windows opening and closing, pages and alerts")
	choice(SoundSettings.TELL, "Tell sound", ["When idle", "Always", "Never"],
		"A ping when a player tells you something; idle is a minute with no key or click, or the window in the background")
	section("My sounds")
	button("Copy my sounds folder path", "Sounds folder",
		"A file there named after a sound id (#audio {list}) plays instead of the game's; ogg, mp3 or wav; #audio {reload} reads the folder again",
		copy_folder_path)
	folder_told.name = "SoundsFolderPath"
	folder_told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	folder_told.visible = false
	add_child(folder_told)
	choice(SoundSettings.OWN_BUS, "New sounds", ["Effects", "Notifications"],
		"Which volume a file with a new name plays on; #audio {play} {name} plays it")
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

func stinger_tick(id: String, words: String) -> void:
	var box := CheckBox.new()
	box.name = id
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(func(pressed: bool) -> void: settings.listed(SoundSettings.STINGERS_OFF, id, not pressed))
	add_child(SettingsWindow.row(words, box, "#audio {mute} %s switches it too" % id))
	stingers[id] = box

static func slider_text(key: StringName, at: float) -> String:
	return "%d s" % roundi(at) if key == SoundSettings.MUSIC_FADE else "%d%%" % roundi(at * 100.0)

func slider(key: StringName, words: String, note: String = "", step: float = 0.01) -> void:
	var holder := HBoxContainer.new()
	holder.name = String(key) + "Holder"
	holder.add_theme_constant_override("separation", HudStyle.GAP)
	var bar := HSlider.new()
	var span: Vector2 = SoundSettings.range_of(key)
	bar.name = String(key)
	bar.min_value = span.x
	bar.max_value = span.y
	bar.step = step
	bar.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	HudStyle.keep_keys_away(bar)
	var readout: Label = HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
	readout.name = String(key) + "Value"
	readout.custom_minimum_size.x = READOUT_WIDTH
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.value_changed.connect(func(at: float) -> void:
		readout.text = slider_text(key, at)
		settings.set_value(key, at, false))
	bar.drag_ended.connect(func(_moved: bool) -> void: settings.store(key))
	holder.add_child(bar)
	holder.add_child(readout)
	add_child(SettingsWindow.row(words, holder, note))
	sliders[key] = bar
	readouts[key] = readout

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

func button(words: String, label: String, note: String, pressed: Callable) -> void:
	var press := Button.new()
	press.name = "CopySoundsPath"
	press.text = words
	press.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(press)
	press.pressed.connect(pressed)
	add_child(SettingsWindow.row(label, press, note))

func copy_folder_path() -> void:
	folder_told.text = paths.tell("Sounds folder", PlayerSounds.make_folder())
	folder_told.visible = true

func refresh() -> void:
	if settings == null:
		return
	for key: StringName in ticks:
		ticks[key].set_pressed_no_signal(settings.on(key))
	for key: StringName in sliders:
		var at: float = settings.level(key)
		sliders[key].set_value_no_signal(at)
		if readouts.has(key):
			readouts[key].text = slider_text(key, at)
	var quiet: PackedStringArray = settings.list(SoundSettings.STINGERS_OFF)
	for id: String in stingers:
		stingers[id].set_pressed_no_signal(not quiet.has(id))
		stingers[id].disabled = not settings.on(SoundSettings.STINGERS_ON)
	for key: StringName in choices:
		choices[key].select(SoundSettings.choices_of(key).find(settings.choice(key)))
