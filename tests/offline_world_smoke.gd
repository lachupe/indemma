# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D

func menu_labels(popup: PopupMenu) -> Array[String]:
	var labels: Array[String] = []
	for index: int in range(popup.item_count):
		labels.append(popup.get_item_text(index))
	return labels

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(4)
	var hud: Hud = app.hud
	var world: OfflineWorld = OfflineWorld.of(hud)
	check(world != null, "the offline world controls are built with the HUD")
	if world == null:
		end_test(1)
		return
	var registry: MenuRegistry = hud.menu.registry
	var clock: WorldClock = world.clock
	var weather: WeatherState = world.weather

	hud.menu.ensure_built()
	var game: PopupMenu = hud.menu.popup_of("Game")
	check(not registry.offline and not "World" in menu_labels(game), "online, the Game menu has no World submenu")
	check(not world.buttons.visible, "and no world buttons show")

	world.set_on(true)
	hud.menu.mark_dirty()
	hud.menu.ensure_built()
	await settle()
	game = hud.menu.popup_of("Game")
	check(registry.offline and "World" in menu_labels(game), "offline, the Game menu holds World: %s" % [menu_labels(game)])
	var top: PopupMenu = hud.menu.popup_of("World")
	check(top != null and menu_labels(top).has("Changing weather") and menu_labels(top).has("The Darkness"),
		"World holds the Darkness and Changing weather: %s" % [menu_labels(top) if top != null else []])
	for part: String in ["Time of day", "Day length", "Weather", "Fog", "Ground"]:
		check(hud.menu.popup_of("World/" + part) != null, "World › %s is there" % part)
	check(clock.previewing() and is_equal_approx(clock.lapse, 24.0 / OfflineWorld.DEFAULT_DAY),
		"a two-minute day runs by default: lapse %f" % clock.lapse)
	check(weather.previewing() and world.changing, "the weather is the offline world's and changes by default")
	check(world.buttons.visible == (hud.minimap.visible and not hud.map_large), "the three buttons show under the minimap")
	hud.info.art_thumb.visible = true
	world.place_buttons()
	var row: Rect2 = world.buttons.get_rect()
	var picture: Rect2 = hud.art_corner.get_rect()
	check(hud.art_corner.visible and is_equal_approx(row.position.y, picture.position.y) and is_equal_approx(row.end.y, picture.end.y),
		"the buttons' top and bottom line up with the place picture's: %s, %s" % [row, picture])
	check(row.end.x < picture.position.x, "and they stand left of it: %s, %s" % [row, picture])
	hud.info.art_thumb.visible = false
	world.place_buttons()
	row = world.buttons.get_rect()
	check(is_equal_approx(row.end.x, hud.map_corner.end.x) and is_equal_approx(row.position.y, hud.map_corner.end.y + Hud.MARGIN),
		"with no picture the row ends at the minimap's edge, the same gap below it: %s, %s" % [row, hud.map_corner])

	var before: float = clock.hour
	await settle(30)
	check(clock.hour != before, "time runs: %f -> %f" % [before, clock.hour])

	world.sky_button.pressed.emit()
	check(world.sky == "cloudy" and weather.sky == "cloudy", "a click on Weather steps to the next sky: %s" % weather.sky)
	world.set_sky("rain")
	check(world.ground_name == "Wet", "rain wets the ground: %s" % world.ground_name)
	world.set_sky("snow")
	world.set_sky("snow")
	check(world.ground_name == "Deep snow", "snow lays snow, then deep snow: %s" % world.ground_name)
	world.set_sky("clear")
	check(world.ground_name == "Frost", "a clear sky after snow leaves frost: %s" % world.ground_name)
	world.ground_button.pressed.emit()
	check(world.ground_name != "Frost", "a click on Ground steps on: %s" % world.ground_name)
	world.set_time("night")
	check(world.time_word() == "night", "World › Time of day › Night: %s" % world.time_word())
	world.time_button.pressed.emit()
	check(world.time_word() == "dawn", "a click on Time steps to dawn: %s" % world.time_word())
	check(is_equal_approx(clock.lapse, 24.0 / OfflineWorld.DEFAULT_DAY), "and the day keeps its length")
	world.set_day(600.0)
	check(is_equal_approx(clock.lapse, 24.0 / 600.0), "World › Day length › 10 minutes")

	for step: int in range(40):
		var was: String = world.sky
		world.change_weather()
		check(world.sky in OfflineWorld.NEXT_SKIES[was], "a change goes to a neighbouring sky: %s -> %s" % [was, world.sky])
	check(world.next_change_msec > Time.get_ticks_msec() + int(OfflineWorld.CHANGE_SECONDS.x * 1000.0) - 1000,
		"the next change is minutes away")

	world.set_darkness(true)
	check(weather.darkness != "none", "World › The Darkness")
	registry.set_developer(true)
	registry.run(&"sky.time.noon")
	registry.run(&"sky.weather.storm")
	registry.set_developer(false)
	check(clock.previewing() and weather.previewing() and world.ground.previewing(),
		"offline, the hour, the sky and the ground stay the World menu's when the developer options go off")
	world.set_on(false)
	hud.menu.ensure_built()
	await settle()
	game = hud.menu.popup_of("Game")
	check(not registry.offline and not "World" in menu_labels(game), "back online: World goes")
	check(not clock.previewing() and not weather.previewing() and not world.ground.previewing(),
		"and MUME's clock, weather and ground stand again")
	check(not world.buttons.visible, "and the buttons go")

	registry.set_developer(true)
	hud.menu.ensure_built()
	check(not "Developer" in menu_labels(hud.menu.popup_of("Game")), "the developer options add nothing to the Game menu")

	if failed:
		print("offline world smoke FAILED")
		end_test(1)
		return
	print("offline world smoke OK")
	end_test(0)
