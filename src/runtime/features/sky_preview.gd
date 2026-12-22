class_name SkyPreview
extends RefCounted

const GROUP: String = "Sky and weather preview"
const AS_MUME: String = "As MUME says"
const CLOCK_NOTE: String = "Time of day and Moon are one preview: \"As MUME says\" in either list ends both."
const WEATHER_NOTE: String = "Weather, The Darkness and Fog are one preview: \"As MUME says\" in either list ends all three."
const GROUNDS: Array = [
	["Some snow", Vector4(0.4, 0.0, 0.0, 0.0)],
	["Deep snow", Vector4(1.0, 0.3, 0.9, 0.0)],
	["Frost", Vector4(0.0, 0.8, 0.3, 0.0)],
	["Frozen water", Vector4(0.3, 0.6, 1.0, 0.0)],
	["Wet ground", Vector4(0.0, 0.0, 0.0, 1.0)],
]
const MOONS: Array = [
	["Full moon", 1.0, false],
	["Half moon, waxing", 0.5, true],
	["Crescent, evening", 0.25, true],
	["Crescent, before dawn", 0.25, false],
	["New moon", 0.0, true],
]
const SKIES: Array = [["Clear", "clear"], ["Cloudy", "cloudy"], ["Rain", "rain"], ["Storm", "storm"], ["Snow", "snow"],
	["Blizzard", "blizzard"]]
const FOGS: Array = [["No fog", "none"], ["Light fog", "light"], ["Dense fog", "dense"]]

static func build(menu: EdgeMenu, clock: WorldClock, weather: WeatherState, lighting: MapLighting,
		ground: GroundCover = null) -> void:
	var registry: MenuRegistry = menu.registry
	var page: String = MenuRegistry.DEVELOPER
	registry.add_separator(page, 200, GROUP)
	var follow := func() -> void:
		clock.stop_preview()
		weather.stop_preview()
		if ground != null: ground.stop_preview()
	var following := func() -> bool:
		return not clock.previewing() and not weather.previewing() and (ground == null or not ground.previewing())
	registry.add_check(&"sky.follow", page, "Follow the game", follow, following, 210)
	build_clock(registry, page, clock)
	build_weather(registry, page, weather)
	if ground != null:
		build_ground(registry, page, ground)
	build_comfort(registry, lighting)

static func end_choices(clock: WorldClock, weather: WeatherState, ground: GroundCover) -> void:
	if not clock.preview_choice.is_empty():
		clock.stop_preview()
	if not weather.preview_choice.is_empty():
		weather.stop_preview()
	if ground != null and not ground.preview_choice.is_empty():
		ground.stop_preview()

static func build_clock(registry: MenuRegistry, page: String, clock: WorldClock) -> void:
	var by_game := func() -> bool: return not clock.previewing()
	var time: String = registry.add_submenu(page, "Time of day", 220).child_path()
	registry.add_radio(&"sky.time.mume", time, AS_MUME, clock.stop_preview, by_game, 0)
	add_clock_choice(registry, clock, &"sky.time.dawn", time, "Dawn",
		func(id: StringName) -> void: clock.set_preview(clock.dawn_hour + 0.5, 0.3, id))
	add_clock_choice(registry, clock, &"sky.time.morning", time, "Morning",
		func(id: StringName) -> void: clock.set_preview(clock.dawn_hour + 2.5, 0.0, id))
	add_clock_choice(registry, clock, &"sky.time.noon", time, "Noon",
		func(id: StringName) -> void: clock.set_preview((clock.dawn_hour + clock.dusk_hour + 1) / 2.0, 0.0, id))
	add_clock_choice(registry, clock, &"sky.time.dusk", time, "Dusk",
		func(id: StringName) -> void: clock.set_preview(clock.dusk_hour + 0.5, 0.3, id))
	add_clock_choice(registry, clock, &"sky.time.night", time, "Night",
		func(id: StringName) -> void: clock.set_preview(1.0, 0.0, id))
	add_clock_choice(registry, clock, &"sky.time.night_moon", time, "Night, full moon",
		func(id: StringName) -> void: clock.set_preview(1.0, 1.0, id))
	add_clock_choice(registry, clock, &"sky.time.lapse", time, "A day in two minutes",
		func(id: StringName) -> void: clock.set_time_lapse(120.0, id))
	var moon: String = registry.add_submenu(page, "Moon", 230).noted(CLOCK_NOTE).child_path()
	registry.add_radio(&"sky.moon.mume", moon, AS_MUME, clock.stop_preview, by_game, 0)
	for entry: Array in MOONS:
		var fullness: float = entry[1]
		var waxing: bool = entry[2]
		add_clock_choice(registry, clock, id_of("sky.moon", entry[0]), moon, entry[0],
			func(id: StringName) -> void: clock.set_moon_preview(fullness, waxing, id))

static func add_clock_choice(registry: MenuRegistry, clock: WorldClock, id: StringName, path: String, label: String,
		show: Callable) -> void:
	registry.add_radio(id, path, label, show.bind(id), func() -> bool: return clock.previewing() and clock.preview_choice == id)

static func build_weather(registry: MenuRegistry, page: String, weather: WeatherState) -> void:
	var by_game := func() -> bool: return not weather.previewing()
	var skies: String = registry.add_submenu(page, "Weather", 240).child_path()
	registry.add_radio(&"sky.weather.mume", skies, AS_MUME, weather.stop_preview, by_game, 0)
	for entry: Array in SKIES:
		var sky: String = entry[1]
		var id: StringName = id_of("sky.weather", entry[0])
		registry.add_radio(id, skies, entry[0], func() -> void: weather.set_preview(sky, "", "", id),
			func() -> bool: return weather.previewing() and shown_sky(weather) == sky, 10)
	registry.add_check(&"sky.weather.darkness", skies, "The Darkness",
		func() -> void: weather.set_preview("", "", "none" if weather.darkness != "none" else "grow", &"sky.weather.darkness"),
		func() -> bool: return weather.previewing() and weather.darkness != "none", 50)
	var fogs: String = registry.add_submenu(page, "Fog", 250).noted(WEATHER_NOTE).child_path()
	registry.add_radio(&"sky.fog.mume", fogs, AS_MUME, weather.stop_preview, by_game, 0)
	for entry: Array in FOGS:
		var fog: String = entry[1]
		var id: StringName = id_of("sky.weather", entry[0])
		registry.add_radio(id, fogs, entry[0], func() -> void: weather.set_preview("", fog, "", id),
			func() -> bool: return weather.previewing() and weather.fog == fog, 10)

static func shown_sky(weather: WeatherState) -> String:
	return "blizzard" if weather.blizzard() else weather.sky

static func build_ground(registry: MenuRegistry, page: String, ground: GroundCover) -> void:
	var grounds: String = registry.add_submenu(page, "Ground", 260).child_path()
	registry.add_radio(&"sky.ground.mume", grounds, AS_MUME, ground.stop_preview,
		func() -> bool: return not ground.previewing(), 0)
	for entry: Array in GROUNDS:
		var cover: Vector4 = entry[1]
		var id: StringName = id_of("sky.ground", entry[0])
		registry.add_radio(id, grounds, entry[0], func() -> void: ground.set_preview(cover, id),
			func() -> bool: return ground.previewing() and ground.preview.is_equal_approx(cover), 10)

static func build_comfort(registry: MenuRegistry, lighting: MapLighting) -> void:
	var comfort: String = SettingsWindow.PATH + "/" + SettingsWindow.GAMEPLAY
	registry.add_submenu(comfort, FLASHES_MENU, 75)
	for entry: Array in [["Full", "on"], ["Soft", "soft"], ["Off", "off"]]:
		var mode: String = entry[1]
		registry.add_radio(id_of("game.flashes", mode), comfort + "/" + FLASHES_MENU, entry[0], func() -> void: lighting.set_flashes(mode),
			func() -> bool: return lighting.flashes == mode)

	registry.add_submenu(comfort, GROUND_MIST_MENU, 77)
	for entry: Array in [["On", "on"], ["Faint", "faint"], ["Off", "off"]]:
		var strength: String = entry[1]
		registry.add_radio(id_of("game.ground_mist", strength), comfort + "/" + GROUND_MIST_MENU, entry[0],
			func() -> void: lighting.set_ground_mist(strength), func() -> bool: return lighting.ground_mist == strength)

const FLASHES_MENU: String = "Lightning flashes"
const GROUND_MIST_MENU: String = "Ground mist"

static func id_of(prefix: String, label: String) -> StringName:
	return StringName(prefix + "." + label.to_lower().replace(",", "").replace(" ", "_"))
