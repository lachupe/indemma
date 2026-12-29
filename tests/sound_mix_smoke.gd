# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("sound-mix-smoke.cfg")

func run() -> void:
	check_curve()
	check_levels()
	check_store()
	await check_engine()
	await check_strip_and_page()
	await check_row()
	end_test(0)

func check_curve() -> void:
	check(SoundMix.gain(0.0) == 0.0 and SoundMix.gain(1.0) == 1.0, "the slider's ends are silence and full")
	var last: float = -1.0
	var rising: bool = true
	for step: int in 101:
		var at: float = SoundMix.gain(float(step) / 100.0)
		rising = rising and at >= last
		last = at
	check(rising, "the curve never falls")
	check(SoundMix.db_of(0.0) == SoundMix.SILENT_DB and is_equal_approx(SoundMix.db_of(1.0), 0.0), "0 is silent, 1 is 0 dB")
	check(SoundMix.db_of(0.5) < linear_to_db(0.5), "the lower half is quieter than a straight line: perceptual")

func made(values: Dictionary = {}) -> SoundSettings:
	var settings := SoundSettings.new(PATH, false)
	for key: StringName in values:
		settings.set_value(key, values[key], false)
	return settings

func check_levels() -> void:
	var plain: Dictionary[StringName, Dictionary] = SoundMix.levels(made(), false)
	check(SoundMix.BUSES.all(func(bus: StringName) -> bool: return not TypedRead.flag(plain[bus], "mute")), "nothing muted by default")
	var muted: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.MUTE: true}), false)
	check(TypedRead.flag(muted[SoundMix.MASTER], "mute"), "mute silences Master, so every bus")
	var no_music: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.MUSIC_ON: false}), false)
	check(TypedRead.flag(no_music[SoundMix.MUSIC], "mute") and not TypedRead.flag(no_music[SoundMix.AMBIENCE], "mute")
		and not TypedRead.flag(no_music[SoundMix.MASTER], "mute"), "music off silences Music only")
	var no_bed: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.AMBIENCE_ON: false}), false)
	check(TypedRead.flag(no_bed[SoundMix.AMBIENCE], "mute") and not TypedRead.flag(no_bed[SoundMix.MUSIC], "mute"), "ambience off silences Ambience only")
	var no_effects: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.EFFECTS_ON: false}), false)
	check(TypedRead.flag(no_effects[SoundMix.WORLD], "mute") and not TypedRead.flag(no_effects[SoundMix.NOTIFY], "mute")
		and not TypedRead.flag(no_effects[SoundMix.MASTER], "mute"), "effects off silences World only")
	var no_notify: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.NOTIFY_ON: false}), false)
	check(TypedRead.flag(no_notify[SoundMix.NOTIFY], "mute") and not TypedRead.flag(no_notify[SoundMix.WORLD], "mute"),
		"notifications off silences Notify only")
	var louder: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.MASTER: 1.0}), false)
	var moved: Array[StringName] = []
	for bus: StringName in SoundMix.BUSES:
		if not is_equal_approx(TypedRead.num(louder[bus], "db"), TypedRead.num(plain[bus], "db")):
			moved.append(bus)
	check(moved == [SoundMix.MASTER], "the volume moves Master alone: %s" % [moved])
	var effects: Dictionary[StringName, Dictionary] = SoundMix.levels(made({SoundSettings.EFFECTS: 0.0}), false)
	check(TypedRead.num(effects[SoundMix.WORLD], "db") == SoundMix.SILENT_DB, "the Effects slider is the World bus")
	check(TypedRead.flag(SoundMix.levels(made(), true)[SoundMix.MASTER], "mute"), "a silent host mutes Master whatever the settings say")

func check_store() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var quiet := SoundSettings.new(PATH, false)
	quiet.set_value(SoundSettings.MUSIC, 0.2)
	check(not FileAccess.file_exists(PATH), "a host that does not persist writes no file")
	var kept := SoundSettings.new(PATH, true)
	kept.set_value(SoundSettings.MUSIC, 0.25)
	kept.set_value(SoundSettings.MUTE, true)
	var again := SoundSettings.new(PATH, true)
	check(is_equal_approx(again.level(SoundSettings.MUSIC), 0.25) and again.on(SoundSettings.MUTE), "the values survive a new SoundSettings on the same file")
	var heard: Array[StringName] = []
	again.changed.connect(func(key: StringName) -> void: heard.append(key))
	again.set_value(SoundSettings.MUTE, true)
	again.set_value(SoundSettings.MASTER, 3.0)
	check(heard == [SoundSettings.MASTER] and again.level(SoundSettings.MASTER) == 1.0, "only a real change is told; levels stay in 0..1: %s" % [heard])

func check_engine() -> void:
	var settings := SoundSettings.new(PATH, true)
	settings.set_value(SoundSettings.MUTE, false, false)
	var engine := SoundEngine.new(settings)
	root.add_child(engine)
	await settle()
	var buses: int = AudioServer.bus_count
	SoundEngine.make_buses()
	var limiters: int = 0
	var master: int = AudioServer.get_bus_index(SoundMix.MASTER)
	for at: int in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, at) is AudioEffectHardLimiter:
			limiters += 1
	check(AudioServer.bus_count == buses and limiters == 1, "buses made twice exist once, one limiter on Master")
	var meters := SoundEngine.capture_mix(2.0)
	for channel: StringName in SoundMix.BUSES:
		var target := AudioServer.get_bus_index(channel)
		var last := AudioServer.get_bus_effect_count(target) - 1
		check(last >= 0 and AudioServer.get_bus_effect(target, last) == meters.get(channel),
			"capture follows channel processing on " + String(channel))
	settings.set_value(SoundSettings.MUSIC, 0.3, false)
	settings.set_value(SoundSettings.AMBIENCE_ON, false, false)
	var wanted: Dictionary[StringName, Dictionary] = SoundMix.levels(settings, engine.silent)
	var same: bool = true
	for bus: StringName in SoundMix.BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		same = same and index >= 0 and is_equal_approx(AudioServer.get_bus_volume_db(index), TypedRead.num(wanted[bus], "db")) \
			and AudioServer.is_bus_mute(index) == TypedRead.flag(wanted[bus], "mute")
	check(same, "each bus's volume and mute on the AudioServer are SoundMix.levels()'")
	check(engine.listener != null and engine.listener.is_current(), "the engine's own listener is current")
	engine.queue_free()
	var quiet := SoundEngine.new(SoundSettings.new(PATH, false))
	root.add_child(quiet)
	await settle()
	check(quiet.silent and AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundMix.MASTER)), "a non-persisting host is silent")
	quiet.queue_free()
	await settle()

func check_strip_and_page() -> void:
	var settings := made()
	var strip := SoundStrip.new()
	var page := SoundPage.new()
	root.add_child(strip)
	root.add_child(page)
	strip.bind(settings)
	page.bind(settings)
	await settle()
	strip.mute_button.pressed.emit()
	check(page.ticks[SoundSettings.MUTE].button_pressed and strip.mute_button.on, "the strip's mute shows on the page at once")
	check((strip.readouts[SoundSettings.MASTER] as Label).text == "Muted"
		and is_equal_approx(strip.volume_slider.modulate.a, 0.5)
		and is_equal_approx(strip.sliders[SoundSettings.EFFECTS].modulate.a, 0.5)
		and is_equal_approx(strip.readouts[SoundSettings.EFFECTS].modulate.a, 0.5),
		"muting dims master and channel sliders and readouts and labels Master as Muted")
	strip.mute_button.pressed.emit()
	check(is_equal_approx(strip.volume_slider.modulate.a, 1.0)
		and is_equal_approx(strip.sliders[SoundSettings.EFFECTS].modulate.a, 1.0),
		"unmuting restores full opacity on master and enabled channels")
	var channel_keys: Array[StringName] = [SoundSettings.MUSIC_ON, SoundSettings.AMBIENCE_ON, SoundSettings.EFFECTS_ON, SoundSettings.NOTIFY_ON]
	check(strip.ticks.size() == 4 and channel_keys.all(func(key: StringName) -> bool: return strip.ticks.has(key))
		and strip.sliders.size() == 5 and SoundSettings.LEVELS.all(func(key: StringName) -> bool: return strip.sliders.has(key)),
		"the strip popup holds all four channel ticks and all five level sliders")
	page.ticks[SoundSettings.MUSIC_ON].button_pressed = false
	check(not strip.ticks[SoundSettings.MUSIC_ON].button_pressed and not settings.on(SoundSettings.MUSIC_ON), "the page's music tick shows on the strip at once")
	strip.ticks[SoundSettings.AMBIENCE_ON].button_pressed = false
	strip.ticks[SoundSettings.EFFECTS_ON].button_pressed = false
	strip.ticks[SoundSettings.NOTIFY_ON].button_pressed = false
	check(not page.ticks[SoundSettings.AMBIENCE_ON].button_pressed and not settings.on(SoundSettings.AMBIENCE_ON)
		and not page.ticks[SoundSettings.EFFECTS_ON].button_pressed and not settings.on(SoundSettings.EFFECTS_ON)
		and not page.ticks[SoundSettings.NOTIFY_ON].button_pressed and not settings.on(SoundSettings.NOTIFY_ON)
		and is_equal_approx(strip.sliders[SoundSettings.AMBIENCE].modulate.a, 0.5)
		and is_equal_approx(strip.readouts[SoundSettings.EFFECTS].modulate.a, 0.5),
		"the strip's ambience, effects and notifications ticks update the page, settings, and dimming at once")
	strip.sliders[SoundSettings.AMBIENCE].value = 0.35
	strip.sliders[SoundSettings.EFFECTS].value = 0.25
	check(is_equal_approx(page.sliders[SoundSettings.AMBIENCE].value, 0.35) and strip.readouts[SoundSettings.AMBIENCE].text == "35%"
		and is_equal_approx(page.sliders[SoundSettings.EFFECTS].value, 0.25) and is_equal_approx(settings.level(SoundSettings.EFFECTS), 0.25)
		and strip.readouts[SoundSettings.EFFECTS].text == "25%", "the strip's ambience and effects sliders update the page, settings, and readout")
	page.sliders[SoundSettings.NOTIFY].value = 0.4
	check(is_equal_approx(strip.sliders[SoundSettings.NOTIFY].value, 0.4) and is_equal_approx(settings.level(SoundSettings.NOTIFY), 0.4)
		and strip.readouts[SoundSettings.NOTIFY].text == "40%", "the page's notifications slider updates the strip, settings, and readout")
	page.sliders[SoundSettings.MASTER].value = 0.3
	check(is_equal_approx(strip.volume_button.fill, 0.3) and is_equal_approx(strip.volume_slider.value, 0.3), "the page's volume moves the strip's")
	var opened: Array[bool] = [false]
	strip.settings_requested.connect(func() -> void: opened[0] = true)
	strip.open_volume()
	check(strip.volume_popup.visible and strip.volume_popup.position.x >= 4 and strip.volume_popup.position.y >= 4,
		"opening the popup shows it clamped inside the viewport: %s" % [strip.volume_popup.position])
	strip.settings_button.pressed.emit()
	check(not strip.volume_popup.visible and opened[0], "Sound settings hides the popup and emits settings_requested")
	strip.open_volume()
	check(strip.volume_popup.visible, "opening the popup again shows it")
	var click_at: Vector2 = root.get_final_transform() * strip.volume_button.get_global_rect().get_center()
	var hover := InputEventMouseMotion.new()
	hover.position = click_at
	hover.global_position = click_at
	root.push_input(hover)
	await settle()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = click_at
	down.global_position = click_at
	root.push_input(down)
	await settle()
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = click_at
	up.global_position = click_at
	root.push_input(up)
	await settle()
	check(not strip.volume_popup.visible, "clicking the sound button while open closes the popup instead of reopening it")
	var persist_path: String = test_path("sound-strip-persist.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(persist_path))
	var saved := SoundSettings.new(persist_path, true)
	var saved_strip := SoundStrip.new()
	root.add_child(saved_strip)
	saved_strip.bind(saved)
	saved_strip.sliders[SoundSettings.EFFECTS].value = 0.22
	saved_strip.sliders[SoundSettings.EFFECTS].drag_ended.emit(true)
	var reloaded := SoundSettings.new(persist_path, true)
	check(is_equal_approx(reloaded.level(SoundSettings.EFFECTS), 0.22), "drag_ended stores a channel slider change")
	saved_strip.queue_free()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	strip.wheel(wheel)
	check(is_equal_approx(settings.level(SoundSettings.MASTER), 0.35) and is_equal_approx(page.sliders[SoundSettings.MASTER].value, 0.35),
		"the wheel over the volume glyph moves Master by a step, on the page too")
	var switches: Array[StringName] = [SoundSettings.MUTE, SoundSettings.MUSIC_ON, SoundSettings.AMBIENCE_ON, SoundSettings.EFFECTS_ON,
		SoundSettings.NOTIFY_ON]
	check(page.is_in_group(SettingsWindow.ROWS_PAGE) and switches.all(func(key: StringName) -> bool: return page.ticks.has(key))
		and page.sliders.size() == 6, "the Sound page: mute, music, ambience, effects and notifications ticks, five level sliders and the fade")
	strip.queue_free()
	page.queue_free()
	await settle()

func check_row() -> void:
	for screen: Vector2i in [Vector2i(1280, 800), Vector2i(1920, 1080)]:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		hud.bind_sound(made())
		await settle()
		hud.layout(Vector2(screen))
		await settle(2)
		var strip: Rect2 = hud.sound_strip.get_global_rect()
		var rest: Rect2 = hud.ping_field.get_global_rect()
		check(hud.sound_strip.visible and strip.end.x <= rest.position.x and strip.end.y <= hud.map_corner.position.y
			and absf(strip.get_center().y - rest.get_center().y) < 1.0 and strip.position.x < rest.position.x,
			"at %s the sound button stands at the left end of the top strip, over the minimap: %s" % [screen, strip])
		check(hud.map_corner.encloses(hud.compass.get_rect()) and hud.compass.position.y >= strip.end.y,
			"at %s the compass sits inside the minimap below the strip" % [screen])
		hud.queue_free()
		await settle()
