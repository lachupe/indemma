# tier: fast
extends "res://tests/test_support.gd"

const MIDNIGHT: float = 0.0
const NOON: float = 12.0
const STEP: float = 0.05
const SUN_DAYS: Array[Vector2i] = [Vector2i(6, 18), Vector2i(4, 22), Vector2i(5, 21), Vector2i(8, 16)]
const WEATHERS: Array[Dictionary] = [{}, {"cloud": 1.0, "storm": 1.0}, {"cloud": 0.75, "snow": 1.0}, {"darkness": 1.0}, {"moon": 1.0}]
const LIGHT_NUMBERS: Array[String] = ["sun", "ambient", "lantern"]
const LIGHT_COLOURS: Array[String] = ["background", "zenith", "horizon", "tint"]

var failed: bool = false

func _initialize() -> void: run.call_deferred()

func run() -> void:
	for days: Vector2i in SUN_DAYS:
		var clock := WorldClock.new()
		clock.source = "clock"
		clock.dawn_hour = days.x
		clock.dusk_hour = days.y
		blue_hour_lies_between_night_and_day(clock)
		share_is_faint_and_has_no_dip(clock)
		nothing_gets_darker(clock)
		mume_keeps_its_own_hours(clock)
		clock.free()
	for enhanced: bool in [false, true]:
		await world_light_follows(enhanced)
	print("twilight light smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func luminance(colour: Color) -> float:
	return colour.r * 0.3 + colour.g * 0.59 + colour.b * 0.11

func middle_of_the_night(clock: WorldClock) -> float:
	return (clock.dusk_hour + 1 + clock.dawn_hour + 24) * 0.5 - 24.0

func sky_at(clock: WorldClock, hour: float, twilight: bool = true, weather: Dictionary = {}) -> Dictionary:
	clock.hour = fposmod(hour, 24.0)
	var input: Dictionary = {"daylight": clock.daylight(), "warmth": clock.warmth()}
	if twilight:
		input["twilight"] = clock.twilight()
	input.merge(weather)
	return SkyModel.outdoor(MapLighting.SKIES[SkyRule.OPEN], input)

func blue_hour_lies_between_night_and_day(clock: WorldClock) -> void:
	var night: Dictionary = sky_at(clock, middle_of_the_night(clock))
	var day: Dictionary = sky_at(clock, NOON)
	for hour: float in [clock.dawn_hour - 0.8, clock.dusk_hour + 1.2]:
		var now: Dictionary = sky_at(clock, hour)
		var named: String = "sun %d to %d, hour %.1f" % [clock.dawn_hour, clock.dusk_hour, hour]
		var ambient: float = now["ambient"]
		check(ambient > float(night["ambient"]) + 0.02 and ambient < float(day["ambient"]), "%s: ambient %.3f lies between night and day" % [named, ambient])
		for key: String in ["zenith", "horizon", "background"]:
			var shade: float = luminance(now[key])
			check(shade > luminance(night[key]) + 0.01 and shade < luminance(day[key]), "%s: the %s %.3f lies between night and day" % [named, key, shade])
	for hour: float in [middle_of_the_night(clock), NOON]:
		check(sky_at(clock, hour) == sky_at(clock, hour, false), "Sun %d to %d: hour %.1f is as it was" % [clock.dawn_hour, clock.dusk_hour, hour])

func share_is_faint_and_has_no_dip(clock: WorldClock) -> void:
	var before: float = -1.0
	var climbs: bool = true
	var hour: float = middle_of_the_night(clock)
	while hour <= NOON:
		clock.hour = fposmod(hour, 24.0)
		var share: float = clock.daylight() + (1.0 - clock.daylight()) * clock.twilight()
		climbs = climbs and share >= before - 0.0001 and share - maxf(before, 0.0) < 0.12
		before = share
		hour += STEP
	check(climbs and is_equal_approx(before, 1.0), "Sun %d to %d: from the middle of the night to noon the light only climbs, in small steps" % [clock.dawn_hour, clock.dusk_hour])
	before = 2.0
	var falls: bool = true
	while hour < 24.0 + middle_of_the_night(clock):
		clock.hour = fposmod(hour, 24.0)
		var share: float = clock.daylight() + (1.0 - clock.daylight()) * clock.twilight()
		falls = falls and share <= before + 0.0001 and minf(before, 1.0) - share < 0.12
		before = share
		hour += STEP
	check(falls and before < 0.1, "Sun %d to %d: from noon to the middle of the night it only falls, in small steps" % [clock.dawn_hour, clock.dusk_hour])
	for step: int in range(480):
		clock.hour = step * STEP
		if clock.phase() == "night" and clock.twilight() > WorldClock.TWILIGHT_SHARE + 0.0001:
			check(false, "The blue hour stays faint at %.2f: %.3f" % [clock.hour, clock.twilight()])
			return

func nothing_gets_darker(clock: WorldClock) -> void:
	for weather: Dictionary in WEATHERS:
		var worst: float = 0.0
		var where: String = ""
		for step: int in range(480):
			var hour: float = step * STEP
			var now: Dictionary = sky_at(clock, hour, true, weather)
			var plain: Dictionary = sky_at(clock, hour, false, weather)
			for key: String in LIGHT_NUMBERS:
				var loss: float = float(plain[key]) - float(now[key])
				if loss > worst:
					worst = loss
					where = "%s at %.2f" % [key, hour]
			for key: String in LIGHT_COLOURS:
				var loss: float = luminance(plain[key]) - luminance(now[key])
				if loss > worst:
					worst = loss
					where = "%s at %.2f" % [key, hour]
		check(worst < 0.0005, "Sun %d to %d in %s: the blue hour darkens nothing (%.4f %s)" % [clock.dawn_hour, clock.dusk_hour, str(weather), worst, where])

func mume_keeps_its_own_hours(clock: WorldClock) -> void:
	for hour: float in [clock.dawn_hour - 0.8, clock.dusk_hour + 1.2]:
		clock.hour = fposmod(hour, 24.0)
		check(clock.phase() == "night" and clock.ticks_to_night() == -1 and is_zero_approx(clock.daylight()),
			"Sun %d to %d: hour %.1f is still MUME's night" % [clock.dawn_hour, clock.dusk_hour, clock.hour])

func world_light_follows(enhanced: bool) -> void:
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
	lighting.atmosphere_enhanced = enhanced
	lighting.land_natural = enhanced
	lighting.frame(21.0)
	var seen: Array[float] = []
	var lantern: Array[float] = []
	for hour: float in [MIDNIGHT, 5.2, 6.5, NOON, 19.2]:
		clock.set_preview(hour, 0.0)
		for step: int in range(200):
			lighting.advance(0.1)
		seen.append(land_light(lighting))
		lantern.append(lighting.lantern.light_energy)
	print("enhanced %s: land light at 0.0, 5.2, 6.5, 12.0, 19.2: %s" % [enhanced, seen])
	check(seen[0] < seen[1] and seen[1] < seen[2] and seen[2] < seen[3], "Enhanced %s: the land brightens from midnight over the blue hour and dawn to noon: %s" % [enhanced, seen])
	check(seen[4] > seen[0] and seen[4] < seen[3], "Enhanced %s: after dusk it lies between: %s" % [enhanced, seen])
	check(is_equal_approx(lantern[0], lantern[1]) and is_equal_approx(lantern[0], lantern[4]), "Enhanced %s: the carried light is as at midnight" % enhanced)
	drawn_light_never_darkens(lighting, enhanced)
	for node: Node in [clock, weather, lighting]:
		node.queue_free()
	await process_frame

func drawn_light_never_darkens(lighting: MapLighting, enhanced: bool) -> void:
	for moon: float in [0.0, 0.5, 1.0]:
		for warmth: float in [0.0, 0.4, 1.0]:
			for daylight: float in [0.0, 0.3, 0.7, 1.0]:
				lighting.hours = {"daylight": daylight, "twilight": 0.0, "warmth": warmth, "moon": moon}
				var plain: Dictionary = drawn_light(lighting)
				lighting.set_hour("twilight", WorldClock.TWILIGHT_SHARE)
				var lifted: Dictionary = drawn_light(lighting)
				for key: String in plain:
					var before: float = plain[key]
					var after: float = lifted[key]
					check(after >= before - 0.0005, "Enhanced %s, moon %.1f, warmth %.1f, daylight %.1f: the blue hour never dims the %s: %.4f to %.4f"
						% [enhanced, moon, warmth, daylight, key, before, after])

func drawn_light(lighting: MapLighting) -> Dictionary:
	lighting.snap(SkyRule.OPEN)
	return {"land": land_light(lighting), "window glow": lighting.night_glow(), "carried light": lighting.lantern.light_energy,
		"sun": lighting.sun.light_energy, "background": luminance(lighting.environment.background_color)}

func land_light(lighting: MapLighting) -> float:
	var environment: Environment = lighting.environment
	var sky: Color = lighting.shown["zenith"]
	var lit: Color = environment.ambient_light_color.lerp(sky, environment.ambient_light_sky_contribution)
	return luminance(lit) * environment.ambient_light_energy + lighting.sun.light_energy * 0.3
