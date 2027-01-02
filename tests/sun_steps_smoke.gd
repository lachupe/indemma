# tier: fast
extends "res://tests/test_support.gd"

# The sun's shadows at a low sun (TODO FIX.31): the user saw the light and the shadows tremble at sunrise and dusk.
# The sun's way turned the shadow map's grid at almost every frame there; now the shadows follow the light in steps of
# MapLighting.SUN_STEP_DEGREES and stand still between, a low sun's shadow has more normal bias and is a little lighter.
#
#   ./run.sh --headless --script tests/sun_steps_smoke.gd
#
# A light that stands still does no work (PERF.220): the skies, the state and the dome's colours are worked out again
# only when an input differs, and in the same frame.
#
# Headless, so only state: how often the sun is turned, how far it is from the light's way, and its shadow settings.
# Whether the trembling is gone needs a drawn frame at dawn on the user's NVIDIA card.

var failed: bool = false

func run() -> void:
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
	var built_bias: float = lighting._sun_normal_bias
	check(built_bias > 0.0, "The sun's own normal bias is kept: %.2f" % built_bias)

	# Just after sunrise in summer, the sun low in the east, its height changing fastest.
	clock.receive("MMapper.Time.State", {"hour": 5, "minute": 20, "precision": "minute",
		"dawnHour": 5, "duskHour": 21, "season": "summer", "secondsPerHour": 60})
	# The light eases to the hour first: a jump the clock made is followed every frame, as before.
	run_for(lighting, clock, 12.0)
	check(lighting.light_vector.y < 0.4, "At twenty past five the sun is low: %.2f" % lighting.light_vector.y)

	# A minute of the game's dawn at sixty frames a second.
	var steps: int = lighting.sun_steps
	var turns: int = 0
	var worst: float = 0.0
	var way: Vector3 = lighting.sun.basis.z
	for frame: int in range(60 * 30):
		clock.advance(1.0 / 60.0)
		lighting.advance(1.0 / 60.0)
		var now: Vector3 = lighting.sun.basis.z
		if not now.is_equal_approx(way):
			turns += 1
			way = now
		worst = maxf(worst, rad_to_deg(now.angle_to(lighting.light_vector)))
	print("dawn: %d turns of the sun's shadows in 1800 frames, at most %.3f degrees from the light" % [turns, worst])
	check(turns <= 60, "Over half a minute of dawn the sun's shadows turn in a few steps, not every frame: %d of 1800 frames" % turns)
	check(turns >= 2, "but they do follow the sun: %d steps" % turns)
	check(lighting.sun_steps - steps == turns, "every turn is a step (aim_sun()): %d and %d" % [lighting.sun_steps - steps, turns])
	check(worst <= MapLighting.SUN_STEP_DEGREES + 0.05, "and never stand further than a step from the light: %.3f degrees" % worst)

	# A low sun: more bias against the bands a grazed slope shadows itself in, and a lighter shadow.
	var low_bias: float = lighting.sun.shadow_normal_bias
	var low_opacity: float = lighting.sun.shadow_opacity
	check(lighting.lowness() > 0.5, "at dawn the sun is low: %.2f" % lighting.lowness())
	check(low_bias > built_bias * 1.4, "and its shadow is biased more: %.2f against %.2f" % [low_bias, built_bias])
	check(low_opacity < 0.95 and low_opacity >= MapLighting.LOW_SUN_OPACITY - 0.001, "and a little lighter: %.2f" % low_opacity)

	# Noon: the shadow as it was built.
	clock.receive("MMapper.Time.State", {"hour": 13, "minute": 0, "precision": "minute",
		"dawnHour": 5, "duskHour": 21, "season": "summer", "secondsPerHour": 60})
	run_for(lighting, clock, 12.0)
	check(lighting.lowness() < 0.01, "At one in the afternoon the sun is high: %.2f" % lighting.lowness())
	check(is_equal_approx(lighting.sun.shadow_normal_bias, built_bias) and is_equal_approx(lighting.sun.shadow_opacity, 1.0),
		"and its shadow is as built: bias %.2f, opacity %.2f" % [lighting.sun.shadow_normal_bias, lighting.sun.shadow_opacity])
	check(rad_to_deg(lighting.sun.basis.z.angle_to(lighting.light_vector)) <= MapLighting.SUN_STEP_DEGREES + 0.05,
		"and it came round with the hour")

	idle_light_checks(lighting, clock, weather)

	for node: Node in [clock, weather, lighting]:
		node.queue_free()
	await process_frame
	print("sun steps smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func run_for(lighting: MapLighting, clock: WorldClock, seconds: float, step: float = 0.1) -> void:
	var left: float = seconds
	while left > 0.0:
		clock.advance(step)
		lighting.advance(step)
		left -= step

func idle_light_checks(lighting: MapLighting, clock: WorldClock, weather: WeatherState) -> void:
	lighting.frame(21.0)
	settle_light(lighting)
	var skies: int = made(lighting, "skies_made")
	var states: int = made(lighting, "states_made")
	var drawn: int = made(lighting.dome, "worked")
	var applied: int = lighting.applied
	var drift: Vector2 = lighting.dome.values["cloud_offset"]
	for frame: int in range(120):
		lighting.advance(1.0 / 60.0)
	check(float(lighting.hours["daylight"]) == clock.daylight(), "An eased value lands on its goal: %.12f" % float(lighting.hours["daylight"]))
	check(skies >= 0 and made(lighting, "skies_made") == skies, "Settled, the skies are not worked out again: %d" % (made(lighting, "skies_made") - skies))
	check(states >= 0 and made(lighting, "states_made") - states == lighting.applied - applied,
		"and the state only for the refresh: %d for %d" % [made(lighting, "states_made") - states, lighting.applied - applied])
	check(drawn >= 0 and made(lighting.dome, "worked") == drawn, "nor the dome's colours: %d" % (made(lighting.dome, "worked") - drawn))
	check(lighting.dome.values["cloud_offset"] != drift
		and lighting.dome.material.get_shader_parameter("cloud_offset") == lighting.dome.values["cloud_offset"], "while its clouds drift")

	settle_light(lighting)
	skies = made(lighting, "skies_made")
	states = made(lighting, "states_made")
	drawn = made(lighting.dome, "worked")
	for frame: int in range(120):
		clock.advance(1.0 / 60.0)
		lighting.advance(1.0 / 60.0)
	check(skies >= 0 and made(lighting, "skies_made") == skies, "By day with the clock running the skies stand: %d" % (made(lighting, "skies_made") - skies))
	check(states >= 0 and made(lighting, "states_made") - states <= 24, "and the state is made for refreshes and sun steps alone: %d of 120 frames" % (made(lighting, "states_made") - states))
	check(drawn >= 0 and made(lighting.dome, "worked") - drawn <= 12, "and the dome's colours likewise: %d" % (made(lighting.dome, "worked") - drawn))

	var sky_inputs: Dictionary[String, Callable] = {
		"the hour": func() -> void: lighting.set_hour("twilight", 0.5),
		"the weather": func() -> void: lighting.set_weather("cloud", 0.5),
		"the sky's kind": func() -> void: lighting.sky = BakedRooms.UNDERGROUND,
		"a cave's mouth": func() -> void: lighting.mouth = 0.35,
		"an instance": func() -> void: lighting.in_instance = true,
		"a look-out": func() -> void: lighting.looking_out = true,
		"what is seen outside": func() -> void: lighting.outside_seen = false,
		"a void": func() -> void: lighting.over_void = true,
		"the trees' gloom": func() -> void: lighting.gloom = 0.4,
		"the eye's kind": func() -> void: lighting.first_person = true,
		"the room's light": func() -> void: weather.light = "dark",
	}
	for name: String in sky_inputs:
		settle_light(lighting)
		skies = made(lighting, "skies_made")
		sky_inputs[name].call()
		lighting.advance(1.0 / 60.0)
		check(made(lighting, "skies_made") == skies + 1, "A change of %s is worked out in the same frame" % name)

	var state_inputs: Dictionary[String, Callable] = {
		"a flash": func() -> void: lighting.flash = 1.0,
		"the shown light": func() -> void: lighting.set_shown("ambient", 2.0),
		"the fixed sun": func() -> void: lighting.default_vector = Vector3(1.0, 1.0, 0.0).normalized(),
		"the atmosphere": func() -> void: lighting.atmosphere_enhanced = not lighting.atmosphere_enhanced,
		"the land's light": func() -> void: lighting.land_natural = not lighting.land_natural,
		"the eye in an instance": func() -> void: lighting.frame(60.0),
	}
	for name: String in state_inputs:
		settle_light(lighting)
		applied = lighting.applied
		state_inputs[name].call()
		lighting.advance(1.0 / 60.0)
		check(lighting.applied == applied + 1, "A change of %s is applied in the same frame" % name)

	settle_light(lighting)
	lighting.flash = 1.0
	lighting.advance(1.0 / 60.0)
	check(float(lighting.dome.values["flash"]) > 0.0 or float(lighting.shown.get("exposure", 0.0)) == 0.0, "and the dome flashes with it")
	lighting.sky = BakedRooms.OPEN
	lighting.in_instance = false
	settle_light(lighting)
	lighting.dome.distant_strike("north", 1.0)
	drawn = made(lighting.dome, "worked")
	lighting.advance(1.0 / 60.0)
	check(float(lighting.dome.values["distant_flash"]) > 0.5 and made(lighting.dome, "worked") == drawn,
		"A distant flash shows in the same frame without the colours worked out again")

	settle_light(lighting)
	var daylight: float = float(lighting.hours["daylight"])
	clock.receive("MMapper.Time.State", {"hour": 23, "minute": 0, "precision": "minute",
		"dawnHour": 5, "duskHour": 21, "season": "summer", "secondsPerHour": 60})
	skies = made(lighting, "skies_made")
	lighting.advance(1.0 / 60.0)
	check(float(lighting.hours["daylight"]) < daylight and made(lighting, "skies_made") == skies + 1, "The clock's night starts to fall at once")

func made(owner: Object, counter: String) -> int:
	var value: Variant = owner.get(counter)
	return -1 if value == null else int(value)

func settle_light(lighting: MapLighting) -> void:
	for frame: int in range(1500):
		lighting.advance(0.1)
	var applied: int = lighting.applied
	for frame: int in range(120):
		if lighting.applied != applied:
			return
		lighting.advance(1.0 / 60.0)
