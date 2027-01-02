# tier: fast
extends "res://tests/test_support.gd"

# The hour and the weather, and what they do to the light.
#
#   ./run.sh --headless --script tests/weather_smoke.gd
#
# Headless, so only state: the energies, colours and fog settings MapLighting hands the
# renderer, what the particles are told, and the menu. How any of it looks needs a drawn frame.

const RETIRED_CLOUDS_KEY: String = "sky_clouds"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func near(a: float, b: float, tolerance: float = 0.01) -> bool:
	return absf(a - b) <= tolerance

## Frees a MapLighting that was never in the tree, and with it the lights it makes as it is made and adopts only in
## _ready(): the sun, the rock's and the outside's suns, the lantern and its spot. Left alone they leaked at exit (nine
## DirectionalLight3D and their instances, 2026-09-30).
func free_lighting(lighting: MapLighting) -> void:
	for light: Light3D in [lighting.sun, lighting.rock_sun, lighting.open_sun_light, lighting.open_fill_light,
			lighting.lantern, lighting.lantern_spot]:
		if is_instance_valid(light) and light.get_parent() == null:
			light.free()
	lighting.free()

func luminance(color: Color) -> float:
	return color.r * 0.3 + color.g * 0.59 + color.b * 0.11

func run() -> void:
	GraphicsSettings.set_live_atmosphere("classic")
	clock_follows_the_sun()
	clock_follows_mmapper()
	clock_previews()
	moon_model()
	weather_follows_vitals()
	weather_events()
	sky_model()
	await lighting_follows_the_hour()
	await lighting_follows_the_weather()
	await weather_transitions()
	await lightning()
	await thunder()
	await sky_dome()
	await weather_view()
	await ground_cover()
	roof_snow()
	menu()
	print("Weather smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func clock_follows_the_sun() -> void:
	var clock := WorldClock.new()
	check(not clock.known(), "Nothing is known before MUME says anything")
	clock.receive("Event.Sun", {"what": "rise"})
	check(clock.known() and clock.source == "sun", "The sun's rising says what time it is")
	check(near(clock.hour, WorldClock.DAWN_DEFAULT) and clock.phase() == "dawn", "Rise is the dawn hour")
	check(near(clock.daylight(), 0.0), "At the start of dawn the sun is not up yet")
	clock.advance(30.0)
	check(clock.daylight() > 0.3 and clock.daylight() < 0.7, "Half way through the dawn hour, half the light")
	check(clock.warmth() > 0.8, "Sunrise colours the light")
	clock.advance(30.0)
	check(clock.phase() == "day" and near(clock.daylight(), 1.0), "An hour later it is day")
	clock.receive("Event.Sun", {"what": "set"})
	check(near(clock.hour, WorldClock.DUSK_DEFAULT) and clock.phase() == "dusk", "Set is the dusk hour")
	var falling: Array[float] = []
	for step: int in range(6):
		clock.advance(10.0)
		falling.append(clock.daylight())
	var gradual: bool = true
	for i: int in range(1, falling.size()):
		if falling[i] > falling[i - 1] + 0.0001: gradual = false
	check(gradual and falling[0] > 0.5 and near(falling[-1], 0.0), "Dusk takes its hour, a little at a time: %s" % str(falling))
	check(clock.phase() == "night", "and then it is night")
	clock.receive("Event.Sun", {"what": "light"})
	check(near(clock.hour, WorldClock.DAWN_DEFAULT + 1), "Light puts the clock right again, whatever it believed")
	clock.receive("Event.Moon", {"what": "rise"})
	check(clock.moon_up and clock.moon_light > 0.0, "The moon rose")
	clock.receive("Event.Moon", {"what": "set"})
	check(not clock.moon_up and clock.moon_light == 0.0, "and set")
	clock.clear()
	check(not clock.known(), "Nothing is claimed once the link is gone")
	clock.free()

func clock_follows_mmapper() -> void:
	var clock := WorldClock.new()
	var time := {"year": 3030, "month": 9, "monthName": "Halimath", "day": 18, "weekday": "Highday",
		"hour": 15, "minute": 30, "precision": "minute", "secondsPerHour": 60, "season": "summer",
		"dawnHour": 5, "duskHour": 21, "phase": "day",
		"moon": {"phase": "full", "level": 12, "waxing": false, "position": "south", "visibility": "bright"}}
	clock.receive("MMapper.Time.State", time)
	check(clock.source == "clock" and near(clock.hour, 15.5), "MMapper's clock gives the hour and minute")
	check(clock.dawn_hour == 5 and clock.dusk_hour == 21 and clock.season == "summer", "and the month's dawn and dusk")
	check(near(clock.sun_arc(), (15.5 - 5.0) / 17.0), "The sun's arc runs from dawn to the end of dusk")
	check(clock.moon_up and near(clock.moon_light, 1.0) and clock.moon_position == "south", "A full moon in the south")
	clock.advance(60.0)
	check(near(clock.hour, 16.5), "A real minute is a MUME hour")
	clock.receive("Event.Sun", {"what": "set"})
	check(near(clock.hour, 21.0), "The sun's word uses the month's own dusk")
	var guess: Dictionary = time.duplicate(true)
	guess["precision"] = "day"
	guess["hour"] = 3
	clock.receive("MMapper.Time.State", guess)
	check(near(clock.hour, 21.0), "An hour MMapper only guesses at does not move the sun")
	clock.free()

func clock_previews() -> void:
	var clock := WorldClock.new()
	clock.receive("Event.Sun", {"what": "light"})
	clock.set_preview(1.0, 1.0)
	check(clock.previewing() and clock.phase() == "night" and clock.moon_up, "A preview shows the hour chosen")
	clock.receive("Event.Sun", {"what": "set"})
	check(near(clock.hour, 1.0), "and the game does not take it back")
	clock.stop_preview()
	check(not clock.previewing() and near(clock.hour, WorldClock.DUSK_DEFAULT, 0.05), "Following the game again shows what MUME said meanwhile")
	clock.set_time_lapse(120.0)
	var before: float = clock.hour
	clock.advance(5.0)
	check(near(fposmod(clock.hour - before, 24.0), 1.0 + 5.0 / 60.0, 0.01), "A time-lapse day passes an hour every five seconds")
	clock.stop_preview()
	var offline := WorldClock.new()
	offline.set_time_lapse(120.0)
	check(offline.known() and offline.phase() == "night", "Without a session a time-lapse starts before dawn")
	offline.stop_preview()
	check(not offline.known(), "and leaves nothing known behind")
	clock.free()
	offline.free()

func weather_follows_vitals() -> void:
	var weather := WeatherState.new()
	var link := OfflineLink.new()
	weather.listen(link)
	check(not weather.known, "No weather before MUME reports one")
	link.feed([["Char.Vitals", {"hp": 100, "weather": "'", "fog": "-", "light": "!"}]])
	check(weather.known and weather.sky == "rain" and weather.fog == "light" and weather.light == "artificial" and weather.exposed,
		"Char.Vitals' symbols: rain, light fog, a carried light")
	link.feed([["Char.Vitals", {"hp": 90}]])
	check(weather.sky == "rain" and weather.fog == "light", "A report without the keys changes nothing")
	link.feed([["Char.Vitals", {"weather": null}]])
	check(not weather.exposed and weather.sky == "rain", "No sky in sight keeps the last weather seen")
	link.feed([["Char.Vitals", {"weather": "\"", "fog": null}]])
	check(weather.exposed and weather.sky == "storm" and weather.fog == "none" and near(weather.cloud_cover(), 1.0),
		"Heavy rain is a storm; null fog is no fog")
	link.feed([["Char.Vitals", {"weather": " "}]])
	check(weather.sky == "clear" and near(weather.cloud_cover(), 0.0), "A space is a clear sky")
	link.feed([["Char.Vitals", {"weather": "*", "fog": "="}]])
	check(weather.sky == "snow" and weather.fog == "dense" and near(weather.fog_weight(), 1.0), "Snow in dense fog")
	link.feed([["Event.Darkness", {"what": "start"}]])
	check(weather.darkness == "start" and weather.darkness_weight() > 0.5, "The Darkness begins")
	link.feed([["Event.Darkness", {"what": "end-soon"}]])
	check(weather.darkness_weight() < 0.5 and weather.darkness_weight() > 0.0, "and lifts before it ends")
	link.feed([["Event.Darkness", {"what": "end"}]])
	check(weather.darkness == "none" and weather.darkness_weight() == 0.0, "and ends")
	weather.set_preview("clear", "none")
	link.feed([["Char.Vitals", {"weather": "~"}]])
	check(weather.previewing() and weather.sky == "clear", "A preview is not overwritten by the game")
	weather.stop_preview()
	check(weather.sky == "cloudy" and weather.fog == "dense", "and the game's weather returns, as it stands now")
	weather.on_element({"tag": "weather", "category": "status", "text": "It starts to rain.\n"})
	weather.on_element({"tag": "hit", "category": "combat", "text": "You hit."})
	check(weather.weather_lines == 1 and weather.last_weather_line == "It starts to rain.", "MUME's weather lines are counted, for now")
	weather.clear()
	check(not weather.known and weather.sky == "clear", "Nothing is claimed once the link is gone")
	weather.free()
	link.free()

func sky_model() -> void:
	var day: Dictionary = MapLighting.SKIES[SkyRule.OPEN]
	var noon: Dictionary = SkyModel.outdoor(day, {})
	for key: String in ["sun", "ambient", "fog", "lantern", "darkness", "mist"]:
		check(near(float(noon[key]), float(day[key]), 0.0001), "A clear midday is the old open sky: %s" % key)
	for key: String in ["sun_color", "ambient_color", "background"]:
		check((noon[key] as Color).is_equal_approx(day[key] as Color), "A clear midday is the old open sky: %s" % key)
	check((noon["tint"] as Color).is_equal_approx(Color(1, 1, 1)), "and leaves the distant map as it is")

	var night: Dictionary = SkyModel.outdoor(day, {"daylight": 0.0})
	var moonlit: Dictionary = SkyModel.outdoor(day, {"daylight": 0.0, "moon": 1.0})
	check(float(night["sun"]) < 0.01, "No sun at night")
	check(float(night["ambient"]) >= SkyModel.AMBIENT_FLOOR and float(night["ambient"]) < float(day["ambient"]),
		"Night is darker but never below the floor")
	check(luminance(night["background"]) < luminance(day["background"]), "The sky is darker at night")
	check(float(moonlit["sun"]) > 0.1 and float(moonlit["ambient"]) > float(night["ambient"]), "A full moon lights the night")
	check((moonlit["sun_color"] as Color).b > (moonlit["sun_color"] as Color).r, "Moonlight is blue")
	check(float(night["lantern"]) > 1.0 and float(noon["lantern"]) == 0.0, "The carried light matters at night, not at noon")
	check((night["tint"] as Color).b < 0.6 and (night["tint"] as Color).r >= SkyModel.TINT_FLOOR, "The distant map dims at night, not to nothing")

	var dusk: Dictionary = SkyModel.outdoor(day, {"daylight": 0.5, "warmth": 1.0})
	var dusk_color: Color = dusk["sun_color"]
	check(dusk_color.r > dusk_color.b + 0.3, "A low sun is red")

	var cloudy: Dictionary = SkyModel.outdoor(day, {"cloud": 0.55})
	var storm: Dictionary = SkyModel.outdoor(day, {"cloud": 1.0, "storm": 1.0})
	check(float(cloudy["sun"]) < float(day["sun"]) and float(storm["sun"]) < float(cloudy["sun"]), "Cloud and storm take the sun")
	check(luminance(storm["background"]) < luminance(cloudy["background"]), "A storm darkens the sky")
	var snowy: Dictionary = SkyModel.outdoor(day, {"cloud": 0.75, "snow": 1.0})
	check(float(snowy["ambient"]) > float(SkyModel.outdoor(day, {"cloud": 0.75})["ambient"]), "Snow light is bright")

	var dark: Dictionary = SkyModel.outdoor(day, {"darkness": 1.0})
	check(float(dark["sun"]) < 0.01 and float(dark["ambient"]) < float(day["ambient"]), "The Darkness takes the sun at noon")
	var dark_night: Dictionary = SkyModel.outdoor(day, {"daylight": 0.0, "moon": 1.0, "darkness": 1.0})
	check(float(dark_night["sun"]) < 0.01, "and the moon")
	check(near(float(SkyModel.outdoor(day, {"fog": 0.55})["mist"]), 0.55), "Fog is passed on as mist")

	var sunrise: Vector3 = SkyModel.sun_vector(0.0, "summer")
	var noonward: Vector3 = SkyModel.sun_vector(0.5, "summer")
	var sunset: Vector3 = SkyModel.sun_vector(1.0, "summer")
	check(sunrise.x > 0.9 and sunset.x < -0.9, "The sun rises in the east and sets in the west")
	check(noonward.z > 0.4 and noonward.y > sunrise.y and noonward.y > 0.8, "and stands high in the south at noon")
	check(SkyModel.sun_vector(0.5, "winter").y < noonward.y, "lower in winter")
	check(SkyModel.moon_vector("west").x < -0.8 and SkyModel.moon_vector("south").z > 0.6, "The moon's bearing")

func make_lighting() -> Array:
	var clock := WorldClock.new()
	var weather := WeatherState.new()
	var lighting := MapLighting.new()
	root.add_child(clock)
	root.add_child(weather)
	root.add_child(lighting)
	lighting.bind(clock, weather)
	await process_frame
	lighting.set_process(false)
	clock.set_process(false)
	lighting.frame(21.0)
	return [clock, weather, lighting]

func run_for(lighting: MapLighting, clock: WorldClock, seconds: float, step: float = 0.1) -> void:
	var left: float = seconds
	while left > 0.0:
		clock.advance(step)
		lighting.advance(step)
		left -= step

## MUME's new weather, reported as the character steps into another room.
func walk_into(lighting: MapLighting, clock: WorldClock, weather: WeatherState, vitals: Dictionary, seconds: float) -> void:
	lighting.stepped()
	weather.receive("Char.Vitals", vitals)
	run_for(lighting, clock, seconds)

func lighting_follows_the_hour() -> void:
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	lighting.advance(0.1)
	check(near(lighting.sun.light_energy, 0.74 * RenderPath.sun_gain()) and lighting.environment.ambient_light_energy > 0.6,
		"Bound but told nothing, the old afternoon")
	clock.receive("Event.Sun", {"what": "dark"})
	run_for(lighting, clock, 8.0)
	var night_ambient: float = lighting.environment.ambient_light_energy
	check(night_ambient < 0.45 and night_ambient >= SkyModel.AMBIENT_FLOOR - 0.01, "Night has fallen: ambient %.2f" % night_ambient)
	check(lighting.lantern.visible and lighting.lantern.light_energy > 1.0, "and the character's light is lit outdoors")
	check(lighting.tint().b < 0.7, "The distant map is told it is night")
	# Dawn arrives a little at a time over its hour, not in one step.
	clock.receive("Event.Sun", {"what": "rise"})
	var rising: Array[float] = []
	for step: int in range(12):
		run_for(lighting, clock, 10.0)
		rising.append(lighting.environment.ambient_light_energy)
	var monotonic: bool = true
	for i: int in range(1, rising.size()):
		if rising[i] < rising[i - 1] - 0.002: monotonic = false
	check(monotonic and rising[0] < rising[-1] - 0.15, "Dawn brightens gradually: %s" % str(rising))
	check(near(lighting.environment.ambient_light_energy, 0.62, 0.05), "By the end of the dawn hour it is day")
	# Zooming out keeps the night (the user, 2026-10-02: "The lighting shouldn't change when you zoom out").
	clock.receive("Event.Sun", {"what": "dark"})
	run_for(lighting, clock, 8.0)
	var night_fill: float = lighting.environment.ambient_light_energy
	var night_lantern: float = lighting.lantern.light_energy
	var night_way: Vector3 = lighting.sun.basis.z
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(0.0)
	check(is_equal_approx(lighting.environment.ambient_light_energy, night_fill) and night_fill < 0.55,
		"Zoomed out at night, the night stays: %.2f" % lighting.environment.ambient_light_energy)
	check(is_equal_approx(lighting.lantern.light_energy, night_lantern), "and the carried light with it")
	check(lighting.sun.basis.z.is_equal_approx(night_way), "and the light comes from where it did")
	lighting.frame(21.0)
	# Noon in summer: the sun is in the south.
	clock.receive("MMapper.Time.State", {"hour": 13, "minute": 0, "precision": "minute",
		"dawnHour": 5, "duskHour": 21, "season": "summer", "secondsPerHour": 60})
	run_for(lighting, clock, 10.0)
	check(lighting.light_vector.z > 0.3 and lighting.light_vector.y > 0.7, "At one in the afternoon the sun is high in the south")
	for node: Node in made: node.queue_free()
	await process_frame

func lighting_follows_the_weather() -> void:
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	weather.receive("Char.Vitals", {"weather": "'"})
	run_for(lighting, clock, 0.4)
	# The sky's sun, without what the renderer's sun is multiplied by (RenderPath.sun_gain()).
	var early: float = lighting.sun.light_energy / RenderPath.sun_gain()
	run_for(lighting, clock, 6.0)
	var late: float = lighting.sun.light_energy / RenderPath.sun_gain()
	run_for(lighting, clock, 40.0)
	var settled: float = lighting.sun.light_energy / RenderPath.sun_gain()
	check(near(early, 0.74, 0.005), "A change of weather waits a moment before it shows: %.2f" % early)
	check(late < early - 0.1 and late > settled + 0.1 and settled < 0.4,
		"Rain setting in where the character stands comes over most of a minute: %.2f, %.2f, %.2f" % [early, late, settled])
	check(lighting.weather_presence() > 0.9, "Rain is to be seen at room framing under the open sky")
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	check(lighting.weather_presence() == 0.0, "and not while reading the map")
	lighting.frame(21.0)
	weather.receive("Char.Vitals", {"weather": null})
	check(lighting.weather_presence() == 0.0, "nor with no sky in sight")
	weather.receive("Char.Vitals", {"weather": "'", "fog": "="})
	run_for(lighting, clock, 40.0)
	var env: Environment = lighting.environment
	check(env.fog_enabled and env.fog_mode == Environment.FOG_MODE_DEPTH, "Dense fog is a band around the character")
	check(env.fog_depth_begin > lighting.eye_distance and env.fog_depth_begin < lighting.eye_distance + Grid.SIZE,
		"starting inside the next room: %.1f from %.1f" % [env.fog_depth_begin, lighting.eye_distance])
	check(env.fog_density > 0.8, "and thick")
	var band: float = env.fog_depth_begin - lighting.eye_distance
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(0.0)
	check(env.fog_mode == Environment.FOG_MODE_DEPTH and absf(env.fog_depth_begin - lighting.eye_distance - band) < 0.01,
		"Zoomed out, the fog stands round the character as it did")
	lighting.frame(21.0)
	weather.receive("Char.Vitals", {"weather": " ", "fog": null})
	weather.receive("Event.Darkness", {"what": "grow"})
	run_for(lighting, clock, 3.0)
	var rolling: float = lighting.sun.light_energy
	run_for(lighting, clock, 25.0)
	check(rolling > lighting.sun.light_energy and lighting.sun.light_energy < 0.1 * RenderPath.sun_gain(),
		"The Darkness rolls in slowly and takes the sun: %.2f then %.2f" % [rolling, lighting.sun.light_energy])
	for node: Node in made: node.queue_free()
	await process_frame

func lightning() -> void:
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	var seen: Array[float] = []
	lighting.lightning.connect(func(strength: float) -> void: seen.append(strength))
	weather.receive("Char.Vitals", {"weather": "\""})
	run_for(lighting, clock, 6.0)
	var before: float = lighting.environment.ambient_light_energy
	check(lighting.strike(), "A strike is shown")
	lighting.advance(0.0)
	check(lighting.environment.ambient_light_energy > before + 0.3, "and lights everything for a moment")
	check(not lighting.strike(), "but not a second one straight after")
	run_for(lighting, clock, 1.0)
	check(near(lighting.environment.ambient_light_energy, before, 0.08), "The flash is gone within a second")
	check(seen.size() == 1 and near(seen[0], 1.0), "The weather view is told of it")
	lighting.flashes = "off"
	lighting._last_strike_msec = -MapLighting.STRIKE_GAP_MSEC
	check(lighting.strike(), "With flashes off a strike still happens")
	lighting.advance(0.0)
	check(near(lighting.environment.ambient_light_energy, before, 0.08) and near(seen[-1], 0.0), "but shows nothing")
	# A storm left to itself brings its own lightning.
	lighting.flashes = "on"
	lighting._last_strike_msec = -MapLighting.STRIKE_GAP_MSEC
	var count: int = seen.size()
	run_for(lighting, clock, 40.0, 0.25)
	check(seen.size() > count, "A storm strikes of its own accord")
	for node: Node in made: node.queue_free()
	await process_frame

func thunder() -> void:
	var heard: Array[bool] = []
	for way: String in ["strike", "strike_at", "sky_strike", "distant"]:
		var lighting := MapLighting.new()
		root.add_child(lighting)
		await process_frame
		lighting.thundered.connect(func(far: bool) -> void: heard.append(far))
		heard.clear()
		match way:
			"strike":
				check(lighting.strike(), "a strike is made")
				check(heard.is_empty(), "a flash that is no sky's (a spell, a blow) makes no thunder")
			"strike_at":
				check(lighting.strike_at(Vector3.ZERO), "a bolt is called down")
				check(heard.is_empty(), "a bolt called at a point makes no thunder")
			"sky_strike":
				lighting.sky_strike()
				check(heard == [false], "the sky's own strike thunders once, near: %s" % [heard])
			"distant":
				lighting.on_weather_event({"kind": "lightning", "direction": "north", "text": "Lightning lights the sky."})
				check(heard == [true], "lightning seen far off thunders once, far: %s" % [heard])
		lighting.queue_free()
	var quiet := MapLighting.new()
	root.add_child(quiet)
	await process_frame
	quiet.thundered.connect(func(far: bool) -> void: heard.append(far))
	heard.clear()
	quiet.set_flashes("off")
	quiet.sky_strike()
	check(heard == [false], "thunder still sounds with the flashes off: %s" % [heard])
	quiet.queue_free()
	await process_frame

func weather_view() -> void:
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	var view := WeatherView.new()
	root.add_child(view)
	view.bind(lighting)
	await process_frame
	view.set_process(false)
	view.show_weather()
	check(not view.rain.emitting and not view.snow.emitting, "Nothing falls from a clear sky")
	walk_into(lighting, clock, weather, {"weather": "'"}, 12.0)
	view.show_weather()
	check(view.rain.emitting and view.rain_shown > 0.4 and not view.snow.emitting, "Rain falls")
	check(view.rain.amount < WeatherView.RAIN_AMOUNT, "lighter than a storm")
	walk_into(lighting, clock, weather, {"weather": "\""}, 12.0)
	view.show_weather()
	check(view.rain.amount == WeatherView.RAIN_AMOUNT and view.rain_shown > 0.8, "A storm is more rain")
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	view.show_weather()
	check(not view.rain.emitting and not view.rain.visible, "Zoomed out, nothing falls across the map")
	lighting.frame(21.0)
	walk_into(lighting, clock, weather, {"weather": "*"}, 16.0)
	view.show_weather()
	check(view.snow.emitting and not view.rain.emitting, "Snow falls, and rain stops")
	check(not view.driven and view.snow.amount == WeatherView.SNOW_AMOUNT, "and falls as snow does")
	# The same snow in a storm is a blizzard: more of it, driven by the wind.
	weather.receive("MMapper.Weather.Event", {"kind": "storm", "precipitation": "snow",
		"text": "The sky cracks and booms, and snow falls on you."})
	run_for(lighting, clock, 16.0)
	view.show_weather()
	check(view.driven and view.snow.amount == WeatherView.BLIZZARD_AMOUNT and absf(view.snow.gravity.x) > 2.0,
		"A snowstorm drives the snow sideways")
	check(float(lighting.shown.get("mist", 0.0)) > 0.4, "and closes the view in: mist %.2f" % float(lighting.shown.get("mist", 0.0)))
	walk_into(lighting, clock, weather, {"weather": "~"}, 16.0)
	view.show_weather()
	check(not view.driven and not weather.blizzard(), "Cloud ends the blizzard")
	view.on_lightning(1.0)
	check(view.bolt.visible, "A bolt comes down with the flash")
	check(Vector2(view.bolt.position.x, view.bolt.position.z).length() >= WeatherView.BOLT_DISTANCE.x - 0.01, "a few rooms away")
	view._process(WeatherView.BOLT_SECONDS + 0.05)
	check(not view.bolt.visible, "and is gone a moment later")
	# With a camera south of the character, looking north at them, every bolt lands north of
	# them: never between the camera and the character.
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0.0, 20.0, 30.0)
	camera.current = true
	await process_frame
	var behind: int = 0
	for attempt: int in range(40):
		view.on_lightning(1.0)
		if view.bolt.position.z >= 0.0: behind += 1
	check(behind == 0, "Bolts come down beyond the character, never in front of the camera (%d of 40 were not)" % behind)
	camera.queue_free()
	view.follow(Vector3(32.0, 0.0, -16.0))
	check(view.position == Vector3(32.0, 0.0, -16.0), "The weather follows the character")
	view.queue_free()
	for node: Node in made: node.queue_free()
	await process_frame

func moon_model() -> void:
	# MumeMoment: level |12 - zenith hour|, waxing while the zenith is after noon.
	var full: Dictionary = WorldClock.moon_for_zenith(0.0)
	var new: Dictionary = WorldClock.moon_for_zenith(720.0)
	var first_quarter: Dictionary = WorldClock.moon_for_zenith(1080.0)
	check(near(float(full["level"]), 12.0) and near(float(new["level"]), 0.0), "Full at a midnight zenith, new at a noon one")
	check(bool(first_quarter["waxing"]) and near(float(first_quarter["level"]), 6.0), "A six o'clock evening zenith is a waxing half moon")
	for fullness: float in [0.0, 0.25, 0.5, 1.0]:
		for waxing: bool in [true, false]:
			var model: Dictionary = WorldClock.moon_for_zenith(WorldClock.zenith_for(fullness, waxing))
			check(near(float(model["level"]) / 12.0, fullness, 0.001) and (bool(model["waxing"]) == waxing or fullness >= 1.0 or fullness <= 0.0),
				"zenith_for(%.2f, %s) round-trips" % [fullness, waxing])

	var clock := WorldClock.new()
	clock.receive("MMapper.Time.State", {"hour": 23, "minute": 0, "precision": "minute",
		"dawnHour": 6, "duskHour": 19, "season": "winter", "secondsPerHour": 60,
		"moon": {"phase": "full", "level": 12, "waxing": false, "position": "south",
			"visibility": "bright", "zenithMinute": 1410}})
	check(near(clock.moon_zenith, 1410.0) and near(clock.moon_fullness(), 1.0), "MMapper's zenith and level are taken")
	check(clock.moon_up and clock.moon_arc() > 0.4 and clock.moon_arc() < 0.5, "Half an hour before its zenith the moon is nearly highest: %.2f" % clock.moon_arc())
	var before: float = clock.moon_zenith
	clock.advance(60.0 * 24.0)
	check(near(fposmod(clock.moon_zenith - before, 1440.0), 1440.0 * 1440.0 / WorldClock.MINUTES_PER_MOON_CYCLE, 0.5),
		"A day on, the zenith has come about 49 minutes later")
	check(clock.sun_arc_full() > 1.0 and clock.sun_arc_full() < 2.0, "At night the sun is under the horizon")
	# MUME's own word puts the moon right.
	clock.receive("Event.Moon", {"what": "set"})
	check(near(clock.moon_zenith, fposmod(clock.hour * 60.0 - 360.0, 1440.0), 0.01) and not clock.moon_up,
		"Moonset puts the zenith six hours back")
	check(near(clock.moon_arc(), 1.0, 0.01), "and the moon on the western horizon")
	var sunset: Vector3 = SkyModel.true_sun_vector(1.0, "summer")
	var midnight: Vector3 = SkyModel.true_sun_vector(1.5, "summer")
	check(absf(sunset.y) < 0.01 and sunset.x < -0.99, "The sun truly sets on the western horizon")
	check(midnight.y < -0.5 and midnight.z < 0.0, "and passes under the north at midnight")
	check(SkyModel.moon_peak("summer", 1.0) < SkyModel.moon_peak("winter", 1.0), "A full moon rides higher in winter")
	check(SkyModel.moon_light_vector(0.0, "").y >= sin(deg_to_rad(SkyModel.MIN_ELEVATION)) - 0.001, "Moonlight never comes from lower than sunlight may")
	clock.free()

func weather_events() -> void:
	var weather := WeatherState.new()
	var events: Array[Dictionary] = []
	var grounds: Array[Dictionary] = []
	weather.weather_event.connect(func(event: Dictionary) -> void: events.append(event))
	weather.ground_changed.connect(func(ground: Dictionary) -> void: grounds.append(ground))
	weather.receive("Char.Vitals", {"weather": "*"})
	check(not weather.blizzard(), "Snow is not a blizzard by itself")
	weather.receive("MMapper.Weather.Event", {"kind": "lightning", "text": "A flare of lightning branches out into several small streaks above the mountains."})
	check(events.size() == 1 and weather.blizzard(), "Lightning seen in the snow makes it a snowstorm")
	weather.receive("Char.Vitals", {"weather": "~"})
	check(not weather.blizzard() and not weather.storm_snow, "and cloud ends it")
	weather.receive("Char.Vitals", {"weather": "\""})
	weather.receive("MMapper.Weather.Event", {"kind": "storm", "precipitation": "snow"})
	check(weather.blizzard(), "A storm that brings snow is a blizzard")
	weather.receive("MMapper.Weather.Event", {"kind": "storm", "precipitation": "rain"})
	check(not weather.blizzard(), "and one that brings rain is not")
	weather.receive("MMapper.Weather.Event", {"kind": "fog", "level": "light", "changing": true, "direction": "north"})
	check(weather.fog_from == "north", "Fog drifting in keeps its side")
	weather.receive("MMapper.Weather.Ground", {"snow": "lot", "frost": "none", "ice": "none", "entered": true,
		"room": {"serverId": 7}})
	check(grounds.size() == 1 and str(grounds[0]["snow"]) == "lot" and weather.ground["room"]["serverId"] == 7,
		"The ground where the body stands is passed on")
	weather.set_preview("clear")
	weather.receive("MMapper.Weather.Event", {"kind": "storm", "precipitation": "snow"})
	check(not weather.blizzard(), "A preview is not made a blizzard by the game")
	weather.stop_preview()
	check(weather.storm_snow and weather.blizzard(), "but the game's blizzard is there when it returns")
	weather.free()

func weather_transitions() -> void:
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	# Walked into: MUME's report and MMapper's new room arrive together.
	walk_into(lighting, clock, weather, {"weather": "\""}, 0.4)
	check(near(float(lighting.mix["cloud"]), 0.0, 0.001), "Walked into, the weather still waits a moment")
	run_for(lighting, clock, 3.0)
	var walked: float = float(lighting.mix["cloud"])
	run_for(lighting, clock, 6.0)
	check(walked > 0.4 and walked < 0.8 and float(lighting.mix["cloud"]) > 0.93,
		"and comes over eight or nine seconds: %.2f after three, %.2f after nine" % [walked, float(lighting.mix["cloud"])])
	# MUME's weather first, the room a moment later: still walked into.
	weather.receive("Char.Vitals", {"weather": " "})
	run_for(lighting, clock, 0.3)
	lighting.stepped()
	run_for(lighting, clock, 3.1)
	check(float(lighting.mix["cloud"]) < 0.45, "whichever arrives first: %.2f" % float(lighting.mix["cloud"]))
	# Changing where the character stands: slower.
	run_for(lighting, clock, 20.0)
	weather.receive("Char.Vitals", {"weather": "~"})
	run_for(lighting, clock, 3.4)
	var settling: float = float(lighting.mix["cloud"])
	check(settling > 0.02 and settling < 0.25, "Cloud gathering overhead takes its time: %.2f of 0.55 after three seconds" % settling)
	# A change on its way is overtaken by the next: the wait starts again.
	weather.receive("Char.Vitals", {"weather": "'"})
	run_for(lighting, clock, 0.3)
	weather.receive("Char.Vitals", {"weather": " "})
	run_for(lighting, clock, 0.5)
	var held: float = float(lighting.mix["cloud"])
	run_for(lighting, clock, 0.2)
	check(float(lighting.mix["cloud"]) <= held + 0.02, "A second change within the wait replaces the first")
	# A preview does not wait.
	weather.set_preview("storm")
	run_for(lighting, clock, 2.0)
	check(float(lighting.mix["cloud"]) > 0.8, "A preview shows at once: %.2f" % float(lighting.mix["cloud"]))
	weather.stop_preview()
	for node: Node in made: node.queue_free()
	await process_frame

func sky_dome() -> void:
	var probe := SkyDome.new()
	probe.update(0.0, {"sun": Vector3.UP})
	var horizon: Vector3 = probe.material.get_shader_parameter("air_horizon")
	var zenith: Vector3 = probe.material.get_shader_parameter("air_zenith")
	check(horizon.is_equal_approx(Vector3(0.07159977, 0.07159977, 0.07929495))
		and zenith.is_equal_approx(Vector3(0.07705365, 0.07705365, 0.09085589)),
		"the overhead sun keeps the original scattering gradient")
	probe.update(20.0, {"sun": Vector3(0.4, 0.01, 0.8)})
	horizon = probe.material.get_shader_parameter("air_horizon")
	zenith = probe.material.get_shader_parameter("air_zenith")
	check(horizon.is_equal_approx(Vector3(0.01505253, 0.01505253, 0.00123253))
		and zenith.is_equal_approx(Vector3(0.00356312, 0.00356312, 0.00941655)),
		"the gradient follows the setting sun even with unchanged weather")
	var made: Array = await make_lighting()
	var clock: WorldClock = made[0]
	var weather: WeatherState = made[1]
	var lighting: MapLighting = made[2]
	check(lighting.environment.background_mode == Environment.BG_SKY and lighting.environment.sky == lighting.dome.sky,
		"The backdrop is the dome")
	check(lighting.environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR
		and lighting.environment.reflected_light_source == Environment.REFLECTION_SOURCE_DISABLED,
		"and lights nothing: the ambient light stays MapLighting's own")
	lighting.advance(0.1)
	var values: Dictionary = lighting.dome.values
	check(float(values["presence"]) > 0.99 and float(values["cloud_cover"]) == 0.0, "Told nothing, a clear open sky")
	check((values["zenith_color"] as Color).is_equal_approx(SkyModel.DAY_ZENITH), "blue overhead")
	check(float(values["atmosphere"]) > 0.5 and (values["cloud_lamp"] as Vector3).is_equal_approx(values["sun_direction"]),
		"and the sunlit air shapes it, the sun lighting the clouds")
	# Midnight, a full moon high in the south.
	clock.receive("MMapper.Time.State", {"hour": 0, "minute": 30, "precision": "minute",
		"dawnHour": 6, "duskHour": 19, "season": "winter", "secondsPerHour": 60,
		"moon": {"phase": "full", "level": 12, "waxing": false, "position": "south",
			"visibility": "bright", "zenithMinute": 0}})
	run_for(lighting, clock, 10.0)
	values = lighting.dome.values
	var moon: Vector3 = values["moon_direction"]
	var sun: Vector3 = values["sun_direction"]
	check(float(values["sun_disc"]) < 0.01 and sun.y < -0.3, "At midnight the sun is under the horizon")
	check(moon.y > 0.5 and moon.z > 0.0 and float(values["moon_disc"]) > 0.8, "and the full moon high in the south")
	check(moon.dot(sun) < -0.8, "opposite the sun, which is what makes it full")
	check(float(values["stars"]) > 0.2 and float(values["night"]) > 0.95, "The stars are out")
	check(luminance(values["zenith_color"]) < 0.1, "and the sky is dark")
	check(float(values["atmosphere"]) < 0.01, "No sunlit air shapes the night sky")
	check((values["cloud_lamp"] as Vector3).is_equal_approx(moon) and float(values["cloud_lamp_light"]) > 0.0,
		"The clouds' edges catch the full moon's light")
	# Cloud covers them; the Darkness covers everything.
	walk_into(lighting, clock, weather, {"weather": "~"}, 12.0)
	values = lighting.dome.values
	var through_cloud: float = float(values["stars"])
	check(float(values["cloud_cover"]) > 0.5 and through_cloud < 0.3, "Cloud hides some of the stars: %.2f" % through_cloud)
	walk_into(lighting, clock, weather, {"weather": "\""}, 12.0)
	values = lighting.dome.values
	check(float(values["cloud_cover"]) > 0.9 and float(values["stars"]) < 0.05, "and a storm all of them")
	weather.receive("Event.Darkness", {"what": "grow"})
	run_for(lighting, clock, 25.0)
	values = lighting.dome.values
	check(float(values["darkness"]) > 0.9 and float(values["moon_disc"]) < 0.1, "The Darkness rolls its shroud over the moon")
	check(float(values["cloud_lamp_light"]) < 0.1, "and nothing lights the clouds under it")
	# Under a roof, and pulled back to read the map, there is no dome.
	lighting.sky = SkyRule.UNDERGROUND
	run_for(lighting, clock, 3.0)
	check(float(lighting.dome.values["presence"]) < 0.01, "Under rock there is no sky")
	lighting.sky = SkyRule.OPEN
	run_for(lighting, clock, 3.0)
	var presence: float = float(lighting.dome.values["presence"])
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(0.0)
	check(presence > 0.9 and is_equal_approx(float(lighting.dome.values["presence"]), presence), "and the zoom does not take it")
	lighting.frame(21.0)
	# A storm elsewhere lights the horizon on its side.
	lighting.on_weather_event({"kind": "lightning", "direction": "north", "text": "Lightning lights the sky, followed by a rolling thunder from the north."})
	lighting.advance(0.0)
	check(float(lighting.dome.values["distant_flash"]) > 0.5 and (lighting.dome.values["distant_bearing"] as Vector2).y < -0.9,
		"Lightning seen from the north lights the northern horizon")
	var seen: Array[float] = []
	lighting.lightning.connect(func(strength: float) -> void: seen.append(strength))
	lighting._last_strike_msec = -MapLighting.STRIKE_GAP_MSEC
	lighting.on_weather_event({"kind": "lightning", "text": "A flare of lightning branches out into several small streaks above the mountains."})
	check(seen.size() == 1, "MUME's own lightning here is a strike")
	lighting._last_strike_msec = -MapLighting.STRIKE_GAP_MSEC
	lighting.on_weather_event({"kind": "lightning", "level": "none", "text": "The lightning has stopped."})
	check(seen.size() == 1, "but its stopping is not")
	check(SkyDome.noise() != null and SkyDome.noise() == SkyDome.noise(), "The clouds' texture is made once")
	var uniforms_before: Array = uniform_names(lighting.dome.material)
	var values_before: Array = lighting.dome.values.keys()
	var told: Array[String] = []
	lighting.said.connect(func(text: String) -> void: told.append(text))
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, RETIRED_CLOUDS_KEY], "volumetric")
	run_for(lighting, clock, 1.0)
	check(lighting.dome.material.shader == SkyDome.SHADER and uniform_names(lighting.dome.material) == uniforms_before
		and lighting.dome.values.keys() == values_before and told.is_empty(),
		"FEAT.723: a stored retired sky clouds word changes neither the sky's shader, its uniforms nor its values, and says nothing: %s" % str(told))
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, RETIRED_CLOUDS_KEY], null)
	for node: Node in made: node.queue_free()
	await process_frame

func uniform_names(material: ShaderMaterial) -> Array:
	return material.shader.get_shader_uniform_list().map(func(each: Dictionary) -> String: return str(each["name"]))

func make_ground(overlay: MapOverlay = MapOverlay.new(), roof_area: String = "The Shire", roof_at: Array = [1, 1, 0]) -> Array:
	var catalogue := MapCatalogue.new()
	var window := MapWindow.new()
	window.catalogue = catalogue
	window.origin = Vector3i(2, 0, 0)
	for x: int in range(6):
		var id: String = str(100 + x)
		catalogue.index_room({"room_id": id, "server_id": str(9000 + x), "map_position_enu": [x, 0, 0], "fields": {"area": ["The Shire" if x < 5 else "Bree"], "terrain": ["FIELD"]}, "exits": {}})
		catalogue.room_table.set_server(id, str(9000 + x))
		var view := MapRoomView.new()
		view.id = id
		view.sky = SkyRule.OPEN
		var surface := MeshInstance3D.new()
		surface.name = "TerrainSurface"
		surface.material_override = RoomAttach.ground_material(null, {})
		RoomGroundFrame.ground_node(view).add_child(surface)
		view.floor_surface = surface
		window.views[id] = view
	catalogue.index_room({"room_id": "200", "server_id": "9200", "map_position_enu": roof_at, "fields": {"area": [roof_area], "terrain": ["INDOORS"]}, "exits": {}})
	var roofed := MapRoomView.new()
	roofed.id = "200"
	roofed.sky = SkyRule.ROOFED
	var roof_surface := MeshInstance3D.new()
	roof_surface.name = "TerrainSurface"
	roof_surface.material_override = ShaderMaterial.new()
	RoomGroundFrame.ground_node(roofed).add_child(roof_surface)
	roofed.floor_surface = roof_surface
	window.views["200"] = roofed
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up ground's layout is baked")
	return [catalogue, window]

func cover_of(window: MapWindow, id: String) -> Vector4:
	var value: Variant = GroundCover.floor_material(window.views[id]).get_shader_parameter("cover")
	return value if value is Vector4 else Vector4.ZERO

func ground_cover() -> void:
	var made: Array = make_ground()
	var catalogue: MapCatalogue = made[0]
	var window: MapWindow = made[1]
	var weather := WeatherState.new()
	var lighting := MapLighting.new()
	var ground := GroundCover.new()
	ground.bind(window, weather, lighting)
	ground.set_catalogue(catalogue)
	ground.body_room = "100"
	# MUME says there is a lot of snow in room 100, which MMapper names by MUME's own id.
	weather.receive("MMapper.Weather.Ground", {"snow": "lot", "frost": "frosty", "ice": "none", "entered": true,
		"room": {"serverId": 9000}})
	ground.advance(0.0)
	check(near(ground.estimate("100").x, 0.75) and near(ground.estimate("100").y, 0.55), "The room MUME described has what it said")
	check(near(ground.estimate("101").x, 0.75), "next door has the same")
	check(ground.estimate("102").x < 0.75 and ground.estimate("102").x > 0.0, "further off, less")
	check(ground.estimate("104").x == 0.0, "and past the spread, nothing")
	check(ground.estimate("200") == Vector4.ZERO, "A room under a roof has nothing on its floor")
	for step: int in range(40): ground.advance(0.25)
	check(cover_of(window, "100").x > 0.7, "The floor settles to it: %.2f" % cover_of(window, "100").x)
	var surveys: int = ground.surveys
	var lendings: int = ground.lendings
	for step: int in range(40): ground.advance(0.25)
	check(ground.surveys == surveys and ground.lendings == lendings,
		"With nothing new said and no room drawn or gone, the rooms are not walked again: %d, %d" % [ground.surveys - surveys, ground.lendings - lendings])
	var halfway: Vector4 = cover_of(window, "101")
	check(halfway.x > 0.5, "and the next room's")
	check(cover_of(window, "200") == Vector4.ZERO, "and the roofed one's not at all")
	check(near(ground.prop_snow("100"), cover_of(window, "100").x * GroundCover.PROP_SHARE, 0.01),
		"What stands in the room takes a share of its snow: %.2f" % ground.prop_snow("100"))
	check(ground.prop_snow("100") < cover_of(window, "100").x, "a dusting, less than the ground's")
	check(ground.prop_snow("104") == 0.0, "and nothing where no snow lies")
	check(ground.prop_snow("200") > 0.2 and ground.roof_only("200") and not ground.roof_only("100"),
		"A roofed room next door takes it on its roof only: %.2f" % ground.prop_snow("200"))
	var centre: Vector3 = window.center("100")
	var texel: Vector2 = (Vector2(centre.x, centre.z) - ground.map_origin) / Grid.SIZE
	check(near(texel.x, GroundCover.MAP_SIZE / 2 + 0.5) and near(texel.y, GroundCover.MAP_SIZE / 2 + 0.5),
		"The map's texel for the room is centred on where the room stands: %s" % str(texel))
	# Dense fog hides the ground: nothing is learned, nothing forgotten.
	weather.receive("MMapper.Weather.Ground", {"snow": "unknown", "frost": "unknown", "ice": "unknown", "entered": true,
		"room": {"serverId": 9001}})
	ground.advance(0.3)
	check(near(ground.estimate("101").x, 0.75), "An unseen room keeps what it was lent")
	# Its own report outweighs what it was lent.
	weather.receive("MMapper.Weather.Ground", {"snow": "none", "frost": "none", "ice": "none", "entered": true,
		"room": {"serverId": 9001}})
	ground.advance(0.3)
	check(ground.estimate("101").x == 0.0 and ground.estimate("100").x > 0.7, "A room with no snow has none, beside one with")
	# Reports fade after a while.
	ground.advance(GroundCover.TRUSTED_SECONDS + GroundCover.FORGET_SECONDS + 1.0)
	check(ground.estimate("100") == Vector4.ZERO, "An old report is forgotten")
	# Rain soaks the ground round the body, and it dries.
	weather.receive("Char.Vitals", {"weather": "'"})
	lighting.sky = SkyRule.OPEN
	lighting.set_weather("rain", 1.0)
	for step: int in range(int(GroundCover.SOAK_SECONDS / 0.25) + 4): ground.advance(0.25)
	check(ground.estimate("100").w > 0.95 and ground.estimate("102").w > 0.95, "Rain soaks the rooms round the body")
	check(ground.estimate("104").w == 0.0, "and not beyond")
	lighting.set_weather("rain", 0.0)
	for step: int in range(int(GroundCover.DRY_SECONDS / 2.0 / 0.25)): ground.advance(0.25)
	var drying: float = ground.estimate("100").w
	check(drying > 0.3 and drying < 0.7, "and dries over minutes: %.2f half way" % drying)
	for step: int in range(int(GroundCover.DRY_SECONDS / 0.25)): ground.advance(0.25)
	check(ground.estimate("100").w == 0.0, "until it is dry")
	# A previewed rain soaks the ground while it is shown, and the game's dry ground comes back.
	weather.set_preview("rain")
	lighting.set_weather("rain", 1.0)
	for step: int in range(int(GroundCover.SOAK_SECONDS / 0.25) + 4): ground.advance(0.25)
	check(ground.estimate("100").w > 0.9, "A previewed rain soaks the ground")
	weather.stop_preview()
	lighting.set_weather("rain", 0.0)
	ground.advance(0.25)
	check(ground.estimate("100").w == 0.0, "and leaves no puddles in the game once it is over")
	# The preview shows the same everywhere open.
	ground.set_preview(Vector4(1.0, 0.0, 0.0, 0.0))
	ground.advance(0.25)
	check(ground.estimate("104").x == 1.0 and ground.estimate("200") == Vector4.ZERO, "A ground preview covers every open room")
	ground.stop_preview()
	ground.advance(0.25)
	check(ground.estimate("104") == Vector4.ZERO, "and stops")
	ground.forget()
	for view: MapRoomView in window.views.values(): view.free()
	window.free()
	ground.free()
	free_lighting(lighting)
	weather.free()

## TODO 4.4: snow on roofs, in cold places and when it is snowing, and a roof's coat is the snow itself where what
## stands in a room takes a dusting of it. Rooms 100 to 104 are the Shire, 105 Bree, here made a cold region; the roofed
## room 200 is made Bree too, and moved to stand over 105.
func roof_snow() -> void:
	var overlay := MapOverlay.new()
	overlay.data["regions"]["cold"] = {"snow": 0.8}
	overlay.data["areas"]["Bree"] = {"region": "cold"}
	var made: Array = make_ground(overlay, "Bree", [5, 1, 0])
	var catalogue: MapCatalogue = made[0]
	var window: MapWindow = made[1]
	window.overlay = overlay
	stand_at(catalogue, window.views.keys(), GroundCover.HIGH_TOPS.y)
	var weather := WeatherState.new()
	var lighting := MapLighting.new()
	var clock := WorldClock.new()
	lighting.clock = clock
	var ground := GroundCover.new()
	ground.bind(window, weather, lighting)
	ground.set_catalogue(catalogue)
	ground.body_room = "100"
	clock.season = "winter"
	ground.advance(0.0)
	check(near(ground.estimate("105").x, 0.8), "In winter a cold region has its snow where MUME said nothing: %.2f" % ground.estimate("105").x)
	check(ground.estimate("104").x > 0.2 and ground.estimate("104").x < 0.6 and ground.estimate("102").x < ground.estimate("104").x,
		"thinning out into the Shire beside it rather than stopping at a line: %.2f, %.2f" % [ground.estimate("104").x,
		ground.estimate("102").x])
	check(ground.estimate("101").x == 0.0, "and gone a few rooms in")
	check(near(float(ground.roof_believed.get("200", 0.0)), 0.8), "A roof there takes it too: %.2f" % float(ground.roof_believed.get("200", 0.0)))
	for step: int in range(40): ground.advance(0.25)
	check(ground.roof_only("200") and near(ground.roof_snow("200"), 0.8, 0.02),
		"The cover map gives the roof the whole of its snow: %.2f" % ground.roof_snow("200"))
	check(ground.prop_snow("200") < ground.roof_snow("200") * 0.5, "where what stands in a room takes a share: %.2f" % ground.prop_snow("200"))
	check(ground.roof_snow("100") == 0.0, "and none where no snow lies")
	clock.season = "summer"
	ground.advance(GroundCover.REFRESH + 0.1)
	check(ground.estimate("105").x < 0.2 and float(ground.roof_believed.get("200", 0.0)) < 0.2,
		"In summer it has little: %.2f" % ground.estimate("105").x)
	clock.season = "winter"
	ground.advance(GroundCover.REFRESH + 0.1)
	weather.receive("MMapper.Weather.Ground", {"snow": "none", "frost": "none", "ice": "none", "entered": true,
		"room": {"serverId": 9005}})
	ground.advance(0.0)
	check(ground.estimate("105").x == 0.0, "A report of no snow in the cold region is believed: %.2f" % ground.estimate("105").x)
	weather.set_preview("snow")
	lighting.sky = SkyRule.OPEN
	lighting.set_weather("snow", 1.0)
	ground.advance(GroundCover.REFRESH + 0.1)
	check(ground.estimate("100").x > 0.4 and ground.estimate("101").x > 0.4, "Snow falling round the body settles: %.2f" % ground.estimate("100").x)
	check(ground.estimate("105").x == 0.0, "but not where MUME said there was none")
	lighting.set_weather("snow", 0.0)
	weather.stop_preview()
	ground.advance(GroundCover.REFRESH + 0.1)
	check(ground.estimate("100").x == 0.0, "and none once it has stopped and nothing was reported")
	ground.forget()
	stand_at(catalogue, window.views.keys(), GroundCover.HIGH_TOPS.x * 0.5)
	ground.advance(GroundCover.REFRESH + 0.1)
	check(ground.estimate("105").x == 0.0 and ground.estimate("104").x == 0.0,
		"A cold region's low land has no snow: %.2f, %.2f" % [ground.estimate("105").x, ground.estimate("104").x])
	stand_at(catalogue, ["105"], GroundCover.HIGH_TOPS.y)
	ground.advance(GroundCover.REFRESH + 0.1)
	check(near(ground.estimate("105").x, 0.8) and ground.estimate("104").x == 0.0,
		"A high top has it, and lends none to the low land beside it: %.2f, %.2f" % [ground.estimate("105").x, ground.estimate("104").x])
	check(ground.climatic.has("105"), "and it is marked as the climate's own snow")
	check(GroundCover.land_snow(0.0, true) > 0.5 and GroundCover.land_snow(1.0, false) < 0.5
		and near(GroundCover.snow_of_land(GroundCover.land_snow(0.8, true)), 0.8)
		and near(GroundCover.snow_of_land(GroundCover.land_snow(0.8, false)), 0.8), "The land's map keeps climate and weather snow apart")
	ground.forget()
	for view: MapRoomView in window.views.values(): view.free()
	window.free()
	ground.free()
	snow_words()
	free_lighting(lighting)
	weather.free()
	clock.free()

func stand_at(catalogue: MapCatalogue, ids: Array, height: float) -> void:
	var made: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		made[id] = catalogue.layout.ground_record(id).duplicate()
		if id in ids:
			made[id]["f"] = height
	catalogue.layout.take_grounds(made)

func snow_words() -> void:
	var overlay := MapOverlay.new()
	overlay.data["regions"]["cold"] = {"snow": 0.8}
	overlay.data["areas"]["Bree"] = {"region": "cold"}
	overlay.data["rooms"]["105"] = {"ground_cover": {"kind": "snow", "family": "snow"}}
	var made: Array = make_ground(overlay, "Bree", [5, 1, 0])
	var catalogue: MapCatalogue = made[0]
	var window: MapWindow = made[1]
	window.overlay = overlay
	var lighting := MapLighting.new()
	var clock := WorldClock.new()
	clock.season = "winter"
	lighting.clock = clock
	var ground := GroundCover.new()
	ground.bind(window, null, lighting)
	ground.set_catalogue(catalogue)
	ground.body_room = "100"
	stand_at(catalogue, window.views.keys(), 0.0)
	ground.advance(0.0)
	check(near(ground.estimate("105").x, 0.8), "A low room whose words say snow keeps it: %.2f" % ground.estimate("105").x)
	for view: MapRoomView in window.views.values(): view.free()
	window.free()
	ground.free()
	clock.free()
	lighting.free()

func menu() -> void:
	var clock := WorldClock.new()
	var weather := WeatherState.new()
	var lighting := MapLighting.new()
	var ground := GroundCover.new()
	var edge := EdgeMenu.new()
	edge.registry.set_developer(true)
	SkyPreview.build(edge, clock, weather, lighting, ground)
	var ids: Dictionary = {}
	for line: String in edge.registry.tree():
		ids[line.get_slice(" › ", line.get_slice_count(" › ") - 1)] = edge.registry.id_at(line)
	check(edge.popup_of(MenuRegistry.DEVELOPER + "/Weather") != null and edge.popup_of(SettingsWindow.PATH + "/" + SettingsWindow.GAMEPLAY + "/Lightning flashes") != null,
		"the Developer page has the sky preview's lists, and Settings › Comfort the lightning's flashes")
	for label: String in ["Follow the game", "Dawn", "Noon", "Night, full moon", "A day in two minutes",
			"Full moon", "Crescent, evening", "New moon", "Rain", "Storm", "Snow", "Blizzard",
			"Dense fog", "The Darkness", "Deep snow", "Frozen water", "Wet ground"]:
		check(ids.has(label), "The sky preview offers %s" % label)
	edge.registry.run(ids["Crescent, evening"])
	check(clock.previewing() and clock.moon_up and clock.moon_waxing and clock.moon_fullness() < 0.35,
		"A crescent moon previews a thin waxing moon")
	check(clock.hour > 12.0 and clock.moon_height() > 0.2, "in the evening, when it is up: %.2f" % clock.hour)
	edge.registry.run(ids["New moon"])
	check(clock.phase() == "night" and not clock.moon_up, "A new moon's night has no moon in it")
	edge.registry.run(ids["Blizzard"])
	check(weather.previewing() and weather.blizzard() and weather.sky == "snow", "Blizzard previews snow in a storm")
	check(edge.registry.find(ids["Blizzard"]).is_ticked() and not edge.registry.find(ids["Snow"]).is_ticked(), "and is the sky shown as chosen")
	edge.registry.run(&"sky.weather.mume")
	check(not weather.previewing(), "As MUME says gives the weather back")
	edge.registry.run(ids["Blizzard"])
	check(weather.previewing() and weather.blizzard(), "and Blizzard previews it again")
	edge.registry.run(ids["Deep snow"])
	check(ground.previewing() and ground.preview.x > 0.9, "Deep snow previews the ground")
	edge.registry.run(&"sky.ground.mume")
	check(not ground.previewing(), "and As MUME says gives the ground back")
	edge.registry.run(ids["Deep snow"])
	edge.registry.run(ids["Night, full moon"])
	check(clock.previewing() and clock.phase() == "night" and clock.moon_light > 0.9, "Night, full moon previews it")
	edge.registry.run(ids["Storm"])
	check(weather.previewing() and weather.sky == "storm", "Storm previews a storm")
	edge.registry.run(ids["The Darkness"])
	check(weather.darkness != "none", "The Darkness can be previewed")
	edge.registry.run(ids["The Darkness"])
	check(weather.darkness == "none", "and taken away again")
	edge.registry.run(ids["The Darkness"])
	edge.registry.run(&"sky.fog.mume")
	check(not weather.previewing() and weather.sky == "clear" and weather.darkness == "none"
		and edge.registry.find(StringName(MenuRegistry.DEVELOPER + "/Fog")).note == SkyPreview.WEATHER_NOTE,
		"As MUME says under Fog ends the weather and the Darkness too, and the row says so")
	edge.registry.run(&"sky.moon.mume")
	check(not clock.previewing() and edge.registry.find(StringName(MenuRegistry.DEVELOPER + "/Moon")).note == SkyPreview.CLOCK_NOTE,
		"As MUME says under Moon ends the previewed hour too, and the row says so")
	edge.registry.run(ids["Night, full moon"])
	edge.registry.run(ids["Storm"])
	var saved: Array[int] = [0]
	lighting.settings_changed.connect(func() -> void: saved[0] += 1)
	edge.registry.run(SkyPreview.id_of("game.flashes", "off"))
	check(lighting.flashes == "off", "Flashes can be turned off")
	check(saved[0] == 1, "and the choice is announced, to be remembered between runs")
	lighting.set_flashes("bright")
	check(lighting.flashes == "off" and saved[0] == 1, "A setting that is not one of the three is refused")
	edge.registry.run(ids["Follow the game"])
	check(not clock.previewing() and not weather.previewing() and not clock.known() and not weather.known,
		"Following the game again, with no game, knows nothing")
	check(not ground.previewing(), "and gives the ground back too")
	edge.free()
	free_lighting(lighting)
	clock.free()
	weather.free()
	ground.free()
