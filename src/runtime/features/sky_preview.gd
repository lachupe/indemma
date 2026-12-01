class_name SkyPreview
extends RefCounted

# The Sky menu: any hour, any phase of the moon, any of MUME's weather and anything lying on
# the ground on demand, to see how each looks without a session, or ahead of the game with
# one; and how lightning is shown.
#
# A preview takes over the clock, the weather or the ground until "Follow the game" hands them
# back, so nothing MUME says in the meantime is lost: it is kept and shown again then.

## The ground previews: snow, frost, ice and wet, as GroundCover's `cover`.
const GROUNDS: Array = [
	["Some snow", Vector4(0.4, 0.0, 0.0, 0.0)],
	["Deep snow", Vector4(1.0, 0.3, 0.9, 0.0)],
	["Frost", Vector4(0.0, 0.8, 0.3, 0.0)],
	["Frozen water", Vector4(0.3, 0.6, 1.0, 0.0)],
	["Wet ground", Vector4(0.0, 0.0, 0.0, 1.0)],
]
## The moon previews: how full, and whether waxing. Each is shown at an hour it is up.
const MOONS: Array = [
	["Full moon", 1.0, false],
	["Half moon, waxing", 0.5, true],
	["Crescent, evening", 0.25, true],
	["Crescent, before dawn", 0.25, false],
	["New moon", 0.0, true],
]

## The previews' place on the bar: a developer's, since a player's sky is MUME's.
const MENU: String = "Developer/Sky"

static func build(menu: EdgeMenu, clock: WorldClock, weather: WeatherState, lighting: MapLighting,
		ground: GroundCover = null) -> void:
	var registry: MenuRegistry = menu.registry
	registry.add_submenu("Developer", "Sky", 200)
	var follow := func() -> void:
		clock.stop_preview()
		weather.stop_preview()
		if ground != null: ground.stop_preview()
	var following := func() -> bool:
		return not clock.previewing() and not weather.previewing() and (ground == null or not ground.previewing())
	registry.add_check(&"sky.follow", MENU, "Follow the game", follow, following, 10)

	var time: String = MENU + "/Time of day"
	registry.add_submenu(MENU, "Time of day", 20)
	registry.add(&"sky.time.dawn", time, "Dawn", func() -> void: clock.set_preview(clock.dawn_hour + 0.5, 0.3))
	registry.add(&"sky.time.morning", time, "Morning", func() -> void: clock.set_preview(clock.dawn_hour + 2.5, 0.0))
	registry.add(&"sky.time.noon", time, "Noon", func() -> void: clock.set_preview((clock.dawn_hour + clock.dusk_hour + 1) / 2.0, 0.0))
	registry.add(&"sky.time.dusk", time, "Dusk", func() -> void: clock.set_preview(clock.dusk_hour + 0.5, 0.3))
	registry.add(&"sky.time.night", time, "Night", func() -> void: clock.set_preview(1.0, 0.0))
	registry.add(&"sky.time.night_moon", time, "Night, full moon", func() -> void: clock.set_preview(1.0, 1.0))
	registry.add(&"sky.time.lapse", time, "A day in two minutes", func() -> void: clock.set_time_lapse(120.0))

	var moon: String = MENU + "/Moon"
	registry.add_submenu(MENU, "Moon", 30)
	for entry: Array in MOONS:
		var fullness: float = entry[1]
		var waxing: bool = entry[2]
		registry.add(id_of("sky.moon", entry[0]), moon, entry[0], func() -> void: clock.set_moon_preview(fullness, waxing))

	var skies: String = MENU + "/Weather"
	registry.add_submenu(MENU, "Weather", 40)
	for entry: Array in [["Clear", "clear"], ["Cloudy", "cloudy"], ["Rain", "rain"],
			["Storm", "storm"], ["Snow", "snow"], ["Blizzard", "blizzard"]]:
		var sky: String = entry[1]
		var shown := func() -> bool:
			if not weather.previewing(): return false
			if sky == "blizzard": return weather.blizzard()
			return weather.sky == sky and not weather.blizzard()
		# A checked entry clicked again goes back to MUME's weather, as a check box should.
		var pick := func() -> void:
			if shown.call(): weather.stop_preview()
			else: weather.set_preview(sky)
		registry.add_check(id_of("sky.weather", entry[0]), skies, entry[0], pick, shown, 10)
	registry.add_separator(skies, 20)
	for entry: Array in [["No fog", "none"], ["Light fog", "light"], ["Dense fog", "dense"]]:
		var fog: String = entry[1]
		registry.add_check(id_of("sky.weather", entry[0]), skies, entry[0], func() -> void: weather.set_preview("", fog),
			func() -> bool: return weather.previewing() and weather.fog == fog, 30)
	var toggle_darkness := func() -> void:
		weather.set_preview("", "", "none" if weather.darkness != "none" else "grow")
	registry.add_separator(skies, 40)
	registry.add_check(&"sky.weather.darkness", skies, "The Darkness", toggle_darkness,
		func() -> bool: return weather.previewing() and weather.darkness != "none", 50)

	if ground != null:
		var grounds: String = MENU + "/Ground"
		registry.add_submenu(MENU, "Ground", 50)
		registry.add_check(&"sky.ground.mume", grounds, "As MUME says", ground.stop_preview,
			func() -> bool: return not ground.previewing())
		for entry: Array in GROUNDS:
			var cover: Vector4 = entry[1]
			var laid := func() -> bool:
				return ground.previewing() and ground.preview.is_equal_approx(cover)
			var lay := func() -> void:
				if laid.call(): ground.stop_preview()
				else: ground.set_preview(cover)
			registry.add_check(id_of("sky.ground", entry[0]), grounds, entry[0], lay, laid)

	# How lightning flashes is a player's comfort, not a preview: the Settings window's Comfort tab (FEAT.59).
	var comfort: String = SettingsWindow.PATH + "/" + SettingsWindow.COMFORT
	registry.add_submenu(comfort, FLASHES_MENU, 10)
	for entry: Array in [["Flashes", "on"], ["Soft flashes", "soft"], ["No flashes", "off"]]:
		var mode: String = entry[1]
		registry.add_radio(id_of("game.flashes", mode), comfort + "/" + FLASHES_MENU, entry[0], func() -> void: lighting.set_flashes(mode),
			func() -> bool: return lighting.flashes == mode)

	# How strong the misty places' ground mist is (TODO Y.11), a player's comfort too: the user judges it live.
	registry.add_submenu(comfort, GROUND_MIST_MENU, 20)
	for entry: Array in [["Ground mist", "on"], ["Faint ground mist", "faint"], ["No ground mist", "off"]]:
		var strength: String = entry[1]
		registry.add_radio(id_of("game.ground_mist", strength), comfort + "/" + GROUND_MIST_MENU, entry[0],
			func() -> void: lighting.set_ground_mist(strength), func() -> bool: return lighting.ground_mist == strength)

const FLASHES_MENU: String = "Lightning flashes"
const GROUND_MIST_MENU: String = "Ground mist"

## "sky.moon" and "Half moon, waxing" as the id sky.moon.half_moon_waxing.
static func id_of(prefix: String, label: String) -> StringName:
	return StringName(prefix + "." + label.to_lower().replace(",", "").replace(" ", "_"))
