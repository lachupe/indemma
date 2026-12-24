class_name OfflineWorld
extends Node

const NODE_NAME: String = "OfflineWorld"
const MENU: String = MenuRegistry.WORLD
const DAY_LENGTHS: Array = [["2 minutes", 120.0], ["10 minutes", 600.0], ["As in MUME", 0.0]]
const TIMES: Array = [["Dawn", "dawn"], ["Morning", "morning"], ["Noon", "noon"], ["Dusk", "dusk"], ["Night", "night"]]
const SKIES: Array = [["Clear", "clear"], ["Cloudy", "cloudy"], ["Rain", "rain"], ["Storm", "storm"], ["Snow", "snow"],
	["Blizzard", "blizzard"]]
const FOGS: Array = [["No fog", "none"], ["Light fog", "light"], ["Dense fog", "dense"]]
const GROUNDS: Array = [["Dry", Vector4.ZERO], ["Wet", Vector4(0.0, 0.0, 0.0, 1.0)], ["Some snow", Vector4(0.4, 0.0, 0.0, 0.0)],
	["Deep snow", Vector4(1.0, 0.3, 0.9, 0.0)], ["Frost", Vector4(0.0, 0.8, 0.3, 0.0)], ["Frozen water", Vector4(0.3, 0.6, 1.0, 0.0)]]
const NEXT_SKIES: Dictionary[String, Array] = {"clear": ["cloudy"], "cloudy": ["clear", "rain", "snow", "clear"],
	"rain": ["cloudy", "storm", "cloudy"], "storm": ["rain"], "snow": ["cloudy", "blizzard", "snow"], "blizzard": ["snow"]}
const CHANGE_SECONDS: Vector2 = Vector2(180.0, 360.0)
const DARKNESS_ONE_IN: int = 12
const LIGHT_FOG_ONE_IN: int = 5
const DENSE_FOG_ONE_IN: int = 15
const START_TIME: String = "morning"
const DEFAULT_DAY: float = 120.0
const BUTTON_SIZE: Vector2 = Vector2(68.0, 26.0)
const BUTTON_GAP: float = 4.0

var clock: WorldClock = null
var weather: WeatherState = null
var ground: GroundCover = null
var hud: Hud = null
var on: bool = false
var day_seconds: float = DEFAULT_DAY
var changing: bool = true
var sky: String = "clear"
var ground_name: String = "Dry"
var rng := RandomNumberGenerator.new()
var buttons := HBoxContainer.new()
var time_button := Button.new()
var sky_button := Button.new()
var ground_button := Button.new()
var next_change_msec: int = 0

func _init() -> void:
	HeldNodes.own(self)

static func of(holder: Node) -> OfflineWorld:
	return holder.get_node_or_null(NODE_NAME) as OfflineWorld if holder != null else null

static func build(host: Hud, world_clock: WorldClock, state: WeatherState, cover: GroundCover) -> OfflineWorld:
	var world := OfflineWorld.new()
	world.name = NODE_NAME
	world.hud = host
	world.clock = world_clock
	world.weather = state
	world.ground = cover
	host.add_child(world)
	world.set_process(false)
	world.register(host.menu.registry)
	world.make_buttons()
	return world

func register(registry: MenuRegistry) -> void:
	var time_path: String = MENU + "/Time of day"
	registry.add_submenu(MENU, "Time of day", 10)
	for entry: Array in TIMES:
		var word: String = entry[1]
		registry.add(StringName("world.time." + word), time_path, entry[0], func() -> void: set_time(word))
	var day_path: String = MENU + "/Day length"
	registry.add_submenu(MENU, "Day length", 20)
	for entry: Array in DAY_LENGTHS:
		var seconds: float = entry[1]
		registry.add_radio(StringName("world.day." + str(int(seconds))), day_path, entry[0], func() -> void: set_day(seconds),
			func() -> bool: return is_equal_approx(day_seconds, seconds))
	var sky_path: String = MENU + "/Weather"
	registry.add_submenu(MENU, "Weather", 30)
	for entry: Array in SKIES:
		var word: String = entry[1]
		registry.add_radio(StringName("world.weather." + word), sky_path, entry[0], func() -> void: set_sky(word),
			func() -> bool: return sky == word)
	var fog_path: String = MENU + "/Fog"
	registry.add_submenu(MENU, "Fog", 40)
	for entry: Array in FOGS:
		var word: String = entry[1]
		registry.add_radio(StringName("world.fog." + word), fog_path, entry[0], func() -> void: weather.set_preview("", word),
			func() -> bool: return weather.fog == word)
	var ground_path: String = MENU + "/Ground"
	registry.add_submenu(MENU, "Ground", 50)
	for entry: Array in GROUNDS:
		var label: String = entry[0]
		registry.add_radio(StringName("world.ground." + label.to_lower().replace(" ", "_")), ground_path, label,
			func() -> void: set_ground(label), func() -> bool: return ground_name == label)
	registry.add_separator(MENU, 60)
	registry.add_check(&"world.darkness", MENU, "The Darkness", func() -> void: set_darkness(weather.darkness == "none"),
		func() -> bool: return weather.darkness != "none", 70)
	registry.add_check(&"world.changing", MENU, "Changing weather", func() -> void: set_changing(not changing),
		func() -> bool: return changing, 80)

func make_buttons() -> void:
	buttons.name = "OfflineWorldButtons"
	buttons.add_theme_constant_override("separation", int(BUTTON_GAP))
	buttons.visible = false
	for pair: Array in [[time_button, "TimeButton", "Time of day"], [sky_button, "WeatherButton", "Weather"],
			[ground_button, "GroundButton", "Ground"]]:
		var button: Button = pair[0]
		var part: String = pair[2]
		button.name = pair[1]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = BUTTON_SIZE
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		button.gui_input.connect(func(event: InputEvent) -> void: on_button_input(event, part))
		buttons.add_child(button)
	time_button.pressed.connect(step_time)
	sky_button.pressed.connect(func() -> void: set_sky(step_in(SKIES, sky)))
	ground_button.pressed.connect(func() -> void: set_ground(step_in(GROUNDS, ground_name)))
	hud.top.add_child(buttons)

func on_button_input(event: InputEvent, part: String) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	var popup: PopupMenu = hud.menu.popup_of(MENU + "/" + part)
	if popup != null:
		popup.position = Vector2i(get_viewport().get_mouse_position())
		popup.popup()
	get_viewport().set_input_as_handled()

static func step_in(options: Array, current: String) -> String:
	var at: int = -1
	for index: int in range(options.size()):
		if str(options[index][1]) == current or str(options[index][0]) == current:
			at = index
	var next: Array = options[(at + 1) % options.size()]
	return str(next[1]) if next[1] is String else str(next[0])

func set_on(wanted: bool) -> void:
	if on == wanted:
		return
	on = wanted
	hud.menu.registry.set_offline(on)
	buttons.visible = on
	set_process(on)
	if on:
		rng.randomize()
		set_time(START_TIME)
		set_sky("clear")
		set_ground("Dry")
		weather.set_preview("", "none", "none")
		plan_change()
	else:
		clock.stop_preview()
		weather.stop_preview()
		ground.stop_preview()
	show_state()

func hour_of(word: String) -> float:
	match word:
		"dawn": return clock.dawn_hour + 0.5
		"morning": return clock.dawn_hour + 2.5
		"noon": return (clock.dawn_hour + clock.dusk_hour + 1) / 2.0
		"dusk": return clock.dusk_hour + 0.5
	return 1.0

func set_time(word: String) -> void:
	clock.set_preview(hour_of(word), 0.6 if word == "night" else 0.3)
	if day_seconds > 0.0:
		clock.set_time_lapse(day_seconds)
	show_state()

func time_word() -> String:
	match clock.phase():
		"dawn": return "dawn"
		"dusk": return "dusk"
		"night": return "night"
	return "morning" if clock.hour < hour_of("noon") else "noon"

func step_time() -> void:
	set_time(step_in(TIMES, time_word()))

func set_day(seconds: float) -> void:
	day_seconds = seconds
	if seconds > 0.0:
		clock.set_time_lapse(seconds)
	else:
		clock.set_preview(clock.hour, clock.moon_light)

func set_sky(word: String) -> void:
	sky = word
	weather.set_preview(word)
	follow_ground()
	show_state()

func set_ground(label: String) -> void:
	for entry: Array in GROUNDS:
		if entry[0] == label:
			ground_name = label
			ground.set_preview(entry[1])
	show_state()

func set_darkness(wanted: bool) -> void:
	weather.set_preview("", "", "grow" if wanted else "none")

func set_changing(wanted: bool) -> void:
	changing = wanted
	if changing:
		plan_change()

func follow_ground() -> void:
	match sky:
		"rain", "storm": set_ground("Wet")
		"snow": set_ground("Deep snow" if ground_name in ["Some snow", "Deep snow"] else "Some snow")
		"blizzard": set_ground("Deep snow")
		"clear": set_ground("Frost" if ground_name in ["Some snow", "Deep snow"] else "Dry")

func plan_change() -> void:
	next_change_msec = Time.get_ticks_msec() + int(rng.randf_range(CHANGE_SECONDS.x, CHANGE_SECONDS.y) * 1000.0)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"features.offline_world")
	process_frame_work()
	FrameBudget.end(&"features.offline_world")

func process_frame_work() -> void:
	if not on:
		return
	place_buttons()
	var shown: String = label_of(TIMES, time_word())
	if time_button.text != shown:
		time_button.text = shown
	if changing and Time.get_ticks_msec() >= next_change_msec:
		change_weather()

func change_weather() -> void:
	var choices: Array = NEXT_SKIES.get(sky, ["clear"])
	set_sky(str(choices[rng.randi_range(0, choices.size() - 1)]))
	var fog: String = "none"
	if rng.randi_range(1, DENSE_FOG_ONE_IN) == 1:
		fog = "dense"
	elif rng.randi_range(1, LIGHT_FOG_ONE_IN) == 1:
		fog = "light"
	var dark: bool = rng.randi_range(1, DARKNESS_ONE_IN) == 1
	weather.set_preview("", fog, "grow" if dark else "none")
	plan_change()

func place_buttons() -> void:
	var size: Vector2 = buttons.get_combined_minimum_size()
	var right: float = hud.map_corner.end.x
	if hud.art_corner.visible and hud.info.art_thumb.visible:
		right = hud.art_corner.position.x - BUTTON_GAP
		size.y = maxf(size.y, hud.art_corner.size.y)
	buttons.size = size
	buttons.position = Vector2(right - size.x, hud.map_corner.end.y + Hud.MARGIN)
	buttons.visible = on and hud.minimap.visible and not hud.map_large

func show_state() -> void:
	time_button.text = label_of(TIMES, time_word())
	sky_button.text = label_of(SKIES, sky)
	ground_button.text = ground_name

static func label_of(options: Array, word: String) -> String:
	for entry: Array in options:
		if entry[1] == word:
			return entry[0]
	return word.capitalize()
