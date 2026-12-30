# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D

func menu_labels(popup: PopupMenu) -> Array[String]:
	var labels: Array[String] = []
	for index: int in range(popup.item_count):
		labels.append(popup.get_item_text(index))
	return labels

func ticked(popup: PopupMenu) -> Array[String]:
	var found: Array[String] = []
	for index: int in range(popup.item_count):
		if popup.is_item_checked(index):
			found.append(popup.get_item_text(index))
	return found

func running(world: OfflineWorld) -> bool:
	return world.changing and not world.clock.held and world.clock.lapse > 0.0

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
	var labels: Array[String] = menu_labels(game)
	var world_at: int = labels.find("World")
	var exit_at: int = labels.find("Exit Indemma")
	check(world_at >= 0 and exit_at > world_at and exit_at == labels.size() - 1,
		"offline, World sits above Exit Indemma and Exit Indemma stays last: %s" % [labels])
	check(exit_at > 0 and game.is_item_separator(exit_at - 1),
		"a separator stands between World and Exit Indemma")
	hud.menu.refresh("Game")
	check(not game.is_item_disabled(exit_at), "Exit Indemma stays enabled after refresh")
	var top: PopupMenu = hud.menu.popup_of("World")
	check(top != null and menu_labels(top).has("Changing weather") and menu_labels(top).has("The Darkness"),
		"World holds the Darkness and Changing weather: %s" % [menu_labels(top) if top != null else []])
	for part: String in ["Time of day", "Day length", "Weather", "Fog", "Ground"]:
		check(hud.menu.popup_of("World/" + part) != null, "World › %s is there" % part)
	check(clock.previewing() and is_equal_approx(clock.lapse, 24.0 / OfflineWorld.DEFAULT_DAY),
		"a two-minute day runs by default: lapse %f" % clock.lapse)
	check(weather.previewing() and world.changing, "the weather is the offline world's and changes by default")
	check(world.buttons.visible and world.buttons.is_visible_in_tree() == (hud.minimap.visible and not hud.map_large), "the world buttons show under the minimap")
	hud.info.art_thumb.visible = true
	hud.layout()
	await settle(2)
	var row: Rect2 = world.buttons.get_global_rect()
	var picture: Rect2 = hud.art_corner.get_global_rect()
	check(hud.art_corner.visible and is_equal_approx(row.position.y, picture.position.y) and is_equal_approx(row.end.y, picture.end.y),
		"the buttons' top and bottom line up with the place picture's: %s, %s" % [row, picture])
	check(row.end.x < picture.position.x and is_equal_approx(picture.end.x, hud.map_corner.end.x),
		"they stand left of the picture, one row on the minimap's right edge: %s, %s" % [row, picture])
	hud.info.art_thumb.visible = false
	hud.layout()
	await settle(2)
	row = world.buttons.get_global_rect()
	check(is_equal_approx(row.end.x, hud.map_corner.end.x) and is_equal_approx(row.position.y, hud.map_clock.get_global_rect().end.y + Hud.MARGIN),
		"with no picture the row ends at the minimap's edge, a gap below the clock under it: %s, %s" % [row, hud.map_clock.get_global_rect()])

	hud.minimap.restore_corner_settings({"minimap_width": 1.0, "minimap_height": 1.0})
	hud.info.art_thumb.visible = true
	hud.layout()
	await settle(2)
	row = world.buttons.get_global_rect()
	picture = hud.art_corner.get_global_rect()
	check(row.position.x >= 0.0 and row.end.x < picture.position.x and is_equal_approx(row.end.y, picture.end.y),
		"at the narrowest minimap the row is on the screen and left of the picture: %s, %s" % [row, picture])
	hud.minimap.restore_corner_settings({})
	hud.info.art_thumb.visible = false
	hud.layout()
	await settle(2)

	var before: float = clock.hour
	await settle(30)
	check(clock.hour != before, "time runs: %f -> %f" % [before, clock.hour])
	check(not world.is_paused() and running(world), "running, the button offers the pause: %s" % world.pause_button.tooltip_text)
	var offers_pause: String = world.pause_button.tooltip_text

	world.set_time("night")
	world.set_sky("storm")
	world.set_darkness(true)
	world.pause_button.pressed.emit()
	check(world.is_paused() and clock.held and not world.changing, "the pause button pauses")
	check(world.time_word() == "noon" and world.sky == "clear" and weather.sky == "clear" and world.ground_name == "Dry"
		and weather.fog == "none" and weather.darkness == "none",
		"paused: noon, clear, dry, no fog, no Darkness: %s %s %s" % [world.time_word(), world.sky, world.ground_name])
	check(world.pause_button.tooltip_text != offers_pause, "and the button now offers to go on")
	var held_hour: float = clock.hour
	clock.advance(30.0)
	await settle(20)
	check(is_equal_approx(clock.hour, held_hour), "the hour stands still: %f -> %f" % [held_hour, clock.hour])
	world.next_change_msec = 0
	world.process_frame_work()
	check(world.sky == "clear", "and the weather does not change by itself")

	world.set_time("night")
	world.set_sky("rain")
	world.set_ground("Frost")
	clock.advance(30.0)
	check(world.is_paused() and world.time_word() == "night" and world.sky == "rain" and world.ground_name == "Frost",
		"while paused a chosen time, sky and ground show and it stays paused: %s %s %s" % [world.time_word(), world.sky, world.ground_name])
	check(is_equal_approx(clock.hour, world.hour_of("night")), "and the chosen hour stands")
	world.set_sky("snow")
	world.set_sky("clear")
	world.pause()
	check(world.ground_name == "Dry", "pausing after snow leaves dry ground, not frost: %s" % world.ground_name)

	world.pause_button.pressed.emit()
	check(not world.is_paused() and running(world), "pressed again it goes on: the day and the weather run")
	check(is_equal_approx(clock.lapse, 24.0 / world.day_seconds), "at the chosen day length: %f" % clock.lapse)
	check(world.next_change_msec > Time.get_ticks_msec(), "and a change is planned")
	check(world.pause_button.tooltip_text == offers_pause, "and the button offers the pause again")

	world.pause()
	clock.set_time_lapse(120.0)
	world.process_frame_work()
	check(world.pause_button.tooltip_text == offers_pause, "a clock set running by the developer page shows on the button")
	world.pause()
	world.set_day(600.0)
	check(not clock.held and clock.lapse > 0.0 and not world.is_paused(), "World > Day length runs the clock again")
	check(not world.changing, "and leaves the weather as it was")
	world.set_changing(true)
	world.pause()
	world.set_changing(true)
	check(not world.is_paused() and clock.held, "World > Changing weather alone shows the pause: the clock stands, the weather runs")
	world.set_day(0.0)
	check(not clock.held and not world.is_paused(), "As in MUME runs the clock")
	var mume_hour: float = clock.hour
	clock.advance(30.0)
	check(clock.hour != mume_hour, "at MUME's own pace")
	world.set_day(OfflineWorld.DEFAULT_DAY)
	world.pause()
	world.set_on(false)
	world.set_on(true)
	check(not clock.held and clock.lapse > 0.0 and world.changing and not world.is_paused() and world.pause_button.tooltip_text == offers_pause,
		"leaving and entering again, the day and the weather run and the button offers the pause")

	for part: Array in [[world.time_button, "Time of day"], [world.sky_button, "Weather"], [world.ground_button, "Ground"]]:
		var button: Button = part[0]
		var popup: PopupMenu = hud.menu.popup_of("World/" + str(part[1]))
		var sky_before: String = world.sky
		var time_before: float = clock.hour
		var ground_before: String = world.ground_name
		button.pressed.emit()
		check(popup.visible, "a click on %s opens its list" % part[1])
		var at: Rect2 = button.get_global_rect()
		var list := Rect2(Vector2(popup.position), Vector2(popup.size))
		check(list.position.x <= at.end.x and list.end.x >= at.position.x and absf(list.position.y - at.end.y) <= 2.0,
			"the list of %s stands at its button: %s, button %s" % [part[1], list, at])
		check(ticked(popup).size() == 1, "with the present entry ticked: %s" % [ticked(popup)])
		check(world.sky == sky_before and world.ground_name == ground_before and absf(clock.hour - time_before) < 1.0,
			"and changes nothing by itself")
		check(button.text.ends_with(OfflineWorld.LIST_MARK), "the button shows a mark that it opens a list: %s" % button.text)
		check(button.tooltip_text != "", "and has a tooltip")
		popup.hide()
	world.set_time("night")
	hud.menu.refresh("World/Time of day")
	check(ticked(hud.menu.popup_of("World/Time of day")) == ["Night"], "the Time of day list ticks the present time")
	check(world.time_button.text.begins_with("Night"), "and the button says the present time: %s" % world.time_button.text)
	world.set_sky("rain")
	world.sky_button.pressed.emit()
	check(world.sky == "rain" and weather.sky == "rain", "a click on Weather does not step the sky: %s" % weather.sky)
	hud.menu.hide_popups()
	world.set_sky("rain")
	check(world.ground_name == "Wet", "rain wets the ground: %s" % world.ground_name)
	world.set_sky("snow")
	world.set_sky("snow")
	check(world.ground_name == "Deep snow", "snow lays snow, then deep snow: %s" % world.ground_name)
	world.set_sky("clear")
	check(world.ground_name == "Frost", "a clear sky after snow leaves frost: %s" % world.ground_name)
	world.set_time("night")
	check(world.time_word() == "night", "World › Time of day › Night: %s" % world.time_word())
	check(is_equal_approx(clock.lapse, 24.0 / world.day_seconds), "and the day keeps its length")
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
