# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("bed-stingers-smoke.cfg")

const STEP: float = 0.1
const DRIP: Dictionary = {"sound": "pt.drip", "every_s": 20.0, "gap_s": 8.0, "near": 3.0, "far": 9.0, "span_s": 2.0,
	"when": "any", "gain_db": -3.0}
const ROCK: Dictionary = {"sound": "pt.rock", "every_s": 60.0, "gap_s": 25.0, "near": 12.0, "far": 20.0, "span_s": 0.0,
	"when": "night", "gain_db": 0.0}
const BIRD: Dictionary = {"sound": "pt.bird", "every_s": 30.0, "gap_s": 10.0, "near": 4.0, "far": 12.0, "span_s": 0.0,
	"when": "day", "weather": "dry", "seasons": ["spring", "summer"], "gain_db": 0.0}
const SOUNDS: Dictionary = {
	"bed.wood": {"files": ["beds/forest.ogg"], "stingers": [BIRD, DRIP]},
	"pt.bird": {"files": ["points/bird_forest_1.ogg"], "loop": false, "emitter": "calls", "unit_size": 6.0, "max_distance": 36.0},
	"bed.cave": {"files": ["beds/cave.ogg"], "fade_s": 4.0, "stingers": [DRIP, ROCK]},
	"bed.mine": {"files": [], "fallback": "bed.cave"},
	"bed.field": {"files": ["beds/field_day.ogg"], "fade_s": 4.0, "open_air": true},
	"bed.shore": {"files": [], "fallback": "bed.field", "stingers": [ROCK]},
	"pt.drip": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 14.0},
	"pt.rock": {"files": ["points/rockfall_1.ogg", "points/rockfall_2.ogg"], "loop": false, "emitter": "calls",
		"unit_size": 6.0, "max_distance": 36.0, "interval_s": [15.0, 50.0]},
}

func run() -> void:
	check_table()
	check_filters()
	check_owl()
	check_settings_persist()
	check_wait()
	await check_rate()
	await check_muted()
	await check_place()
	await check_follows_bed()
	end_test(0)

func made_sounds() -> SoundCatalogue:
	return SoundCatalogue.new(SOUNDS.duplicate(true))

func made_points() -> PointSounds:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	var points := PointSounds.new(engine, Contexts.new(), made_sounds(), {"points": {}})
	engine.add_child(points)
	root.add_child(engine)
	points.set_process(false)
	points.rng.seed = 553
	return points

func drop(points: PointSounds) -> void:
	points.engine.free()
	await settle()

func fires(points: PointSounds, ear: Vector3, seconds: float, seen: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for step: int in int(seconds / STEP):
		points.clock += STEP
		points.call_round(ear)
		out.append_array(started(points, seen))
	return out

func started(points: PointSounds, seen: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for voice: PointSounds.Voice in points.calls:
		if voice.source == null or seen.has(voice.source):
			continue
		seen[voice.source] = true
		out.append({"at": points.clock, "id": voice.source.id, "place": voice.source.at, "voice": voice.player.global_position,
			"gain": voice.source.gain, "span": voice.source.span})
		points.silence(voice)
	return out

func of_id(list: Array[Dictionary], id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fired: Dictionary in list:
		if fired["id"] == id:
			out.append(fired)
	return out

func check_table() -> void:
	var sounds: SoundCatalogue = made_sounds()
	var day: Array[BedStingers.Stinger] = BedStingers.of(sounds, "bed.cave", BedStingers.moment_of(1.0))
	var night: Array[BedStingers.Stinger] = BedStingers.of(sounds, "bed.cave", BedStingers.moment_of(0.0))
	check(day.size() == 1 and day[0].sound == "pt.drip", "by day only the rows heard by day: the drips, not the night's rocks")
	check(night.size() == 2 and night.any(func(s: BedStingers.Stinger) -> bool: return s.sound == "pt.rock"),
		"at night the night's rows join")
	check(BedStingers.of(sounds, "bed.field", BedStingers.moment_of(1.0)).is_empty(), "a bed with no stinger rows has none")
	check(BedStingers.of(sounds, "", BedStingers.moment_of(1.0)).is_empty(), "no bed, no stingers")
	check(day.size() == 1 and is_equal_approx(day[0].gain, db_to_linear(-3.0)) and is_equal_approx(day[0].span, 2.0)
		and is_equal_approx(day[0].near, 3.0) and is_equal_approx(day[0].far, 9.0), "a row gives its level, span and reach")
	var held := BedStingers.new(sounds)
	var mine: String = BedPlayer.mix(sounds, "bed.mine", 1.0, "", false).bed
	var kept: Array[BedStingers.Stinger] = held.at(mine, BedStingers.moment_of(1.0))
	check(mine == "bed.cave" and kept.size() == 1 and kept[0].sound == "pt.drip",
		"a bed that plays its fallback's file plays its fallback's stingers")
	check(BedStingers.owner(sounds, "bed.mine") == "bed.cave" and BedStingers.owner(sounds, "bed.shore") == "bed.shore"
		and BedStingers.owner(sounds, "bed.nowhere").is_empty(), "a bed with rows of its own keeps them over its fallback's")
	check(is_same(held.at(mine, BedStingers.moment_of(0.9)), kept), "the rows are read again only when the bed or day and night change")
	check(held.at(mine, BedStingers.moment_of(0.1)).size() == 2, "nightfall reads them again")
	check(held.at(BedPlayer.mix(sounds, "bed.field", 1.0, "", true).bed, BedStingers.moment_of(0.1)).is_empty(), "the bed that plays with none brings none")

func sounds_in(stingers: Array[BedStingers.Stinger]) -> PackedStringArray:
	var out: PackedStringArray = []
	for stinger: BedStingers.Stinger in stingers:
		out.append(stinger.sound)
	return out

func check_owl() -> void:
	var sounds: SoundCatalogue = SoundCatalogue.shipped()
	var owl: Callable = func(bed: String, daylight: float, sky: String) -> bool:
		return BedStingers.of(sounds, BedStingers.owner(sounds, bed), BedStingers.moment_of(daylight, sky)).any(
			func(row: BedStingers.Stinger) -> bool: return row.sound == "pt.owl")
	check(not sounds.playable("pt.owl").is_empty(), "the owl has a take")
	for bed: String in ["bed.forest", "bed.forest_dark", "bed.forest_elven", "bed.hills"]:
		check(sounds.has(bed) and owl.call(bed, 0.0, ""), "an owl hoots at night in %s" % bed)
		check(not owl.call(bed, 1.0, ""), "never by day in %s" % bed)
		for sky: String in ["rain", "storm", "snow"]:
			check(not owl.call(bed, 0.0, sky), "nor under %s in %s" % [sky, bed])
	for bed: String in ["bed.field", "bed.cave", "bed.shore", "bed.forest_dead", "bed.indoors"]:
		check(sounds.has(bed) and not owl.call(bed, 0.0, "") and not owl.call(bed, 1.0, ""), "none in %s" % bed)

func check_filters() -> void:
	var sounds: SoundCatalogue = made_sounds()
	var heard: Callable = func(daylight: float, sky: String, season: String, settings: SoundSettings = null) -> PackedStringArray:
		return sounds_in(BedStingers.of(sounds, "bed.wood", BedStingers.moment_of(daylight, sky, season, settings)))
	check(heard.call(1.0, "clear", "summer") == PackedStringArray(["pt.bird", "pt.drip"]), "a dry summer day hears both rows")
	check(heard.call(1.0, "cloudy", "spring").has("pt.bird"), "clouds are no rain: the dry row stays")
	for sky: String in ["rain", "storm", "snow"]:
		check(heard.call(1.0, sky, "summer") == PackedStringArray(["pt.drip"]), "under %s the dry row is quiet, the rest plays" % sky)
	check(heard.call(1.0, "clear", "winter") == PackedStringArray(["pt.drip"]), "a row for spring and summer is quiet in winter")
	check(heard.call(1.0, "clear", "").has("pt.bird"), "an unknown season keeps every row")
	check(heard.call(1.0, "", "summer").has("pt.bird"), "no weather reader is a dry sky")
	var settings := SoundSettings.new(PATH, false)
	settings.listed(SoundSettings.STINGERS_OFF, "pt.bird", true)
	check(heard.call(1.0, "clear", "summer", settings) == PackedStringArray(["pt.drip"]), "a sound switched off is never a stinger")
	settings.listed(SoundSettings.STINGERS_OFF, "pt.bird", false)
	check(heard.call(1.0, "clear", "summer", settings).size() == 2, "switched on again it is")
	settings.set_value(SoundSettings.STINGERS_ON, false)
	check(heard.call(1.0, "clear", "summer", settings).is_empty(), "the layer's switch silences them all")
	settings.set_value(SoundSettings.STINGERS_ON, true)
	var held := BedStingers.new(sounds)
	var dry: Array[BedStingers.Stinger] = held.at("bed.wood", BedStingers.moment_of(1.0, "clear", "summer", settings))
	check(is_same(held.at("bed.wood", BedStingers.moment_of(1.0, "cloudy", "summer", settings)), dry), "a change of sky that is no rain keeps the rows")
	check(held.at("bed.wood", BedStingers.moment_of(1.0, "rain", "summer", settings)).size() == 1, "rain reads them again")
	settings.listed(SoundSettings.STINGERS_OFF, "pt.drip", true)
	check(held.at("bed.wood", BedStingers.moment_of(1.0, "rain", "summer", settings)).is_empty(), "a switch read them again at once")
	check(BedStingers.sounds_of(sounds) == PackedStringArray(["pt.bird", "pt.drip", "pt.rock"]), "the switches list every sound a bed can sting with")

func check_settings_persist() -> void:
	var cfg: String = test_path("bed-stingers-persist.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
	var saved := SoundSettings.new(cfg, true)
	saved.listed(SoundSettings.STINGERS_OFF, "pt.rock", true)
	saved.listed(SoundSettings.STINGERS_OFF, "pt.bird", true)
	var loaded := SoundSettings.new(cfg, true)
	check(loaded.list(SoundSettings.STINGERS_OFF) == PackedStringArray(["pt.bird", "pt.rock"]),
		"STINGERS_OFF survives a ConfigFile save and reload")
	loaded.listed(SoundSettings.STINGERS_OFF, "pt.bird", false)
	var reloaded := SoundSettings.new(cfg, true)
	check(reloaded.list(SoundSettings.STINGERS_OFF) == PackedStringArray(["pt.rock"]),
		"removing a muted stinger persists through ConfigFile")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))

func check_wait() -> void:
	var drip: BedStingers.Stinger = BedStingers.of(made_sounds(), "bed.cave", BedStingers.moment_of(1.0))[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 553
	var total: float = 0.0
	var least: float = INF
	var draws: int = 20000
	for count: int in draws:
		var wait: float = drip.wait(rng)
		total += wait
		least = minf(least, wait)
	check(least >= drip.gap, "a wait is never shorter than the gap: %.2f" % least)
	check(absf(total / draws - drip.every) <= 0.03 * drip.every, "the waits average the stated every_s: %.2f" % (total / draws))

func check_rate() -> void:
	var points: PointSounds = made_points()
	var ear := Vector3(4.0, 1.6, -2.0)
	points.stingers = BedStingers.of(points.sounds, "bed.cave", BedStingers.moment_of(0.0))
	var hours: float = 3600.0
	var fired: Array[Dictionary] = fires(points, ear, hours, {})
	var drips: Array[Dictionary] = of_id(fired, "pt.drip")
	var rocks: Array[Dictionary] = of_id(fired, "pt.rock")
	check(absf(drips.size() - hours / 20.0) <= 0.15 * hours / 20.0, "over an hour the drips sound near their rate: %d" % drips.size())
	check(absf(rocks.size() - hours / 60.0) <= 0.25 * hours / 60.0, "over an hour the rocks sound near theirs: %d" % rocks.size())
	var apart: bool = true
	for row: Array in [[drips, 8.0], [rocks, 25.0]]:
		var list: Array[Dictionary] = row[0]
		for index: int in range(1, list.size()):
			apart = apart and TypedRead.num_of(list[index]["at"]) - TypedRead.num_of(list[index - 1]["at"]) >= TypedRead.num_of(row[1]) - 0.001
	check(apart, "never two of one row within its gap")
	check(drips.all(func(f: Dictionary) -> bool: return is_equal_approx(TypedRead.num_of(f["gain"]), db_to_linear(-3.0)) and is_equal_approx(TypedRead.num_of(f["span"]), 2.0)),
		"a stinger plays at its row's level for its row's span")
	var held: bool = true
	points.stingers = BedStingers.of(points.sounds, "bed.cave", BedStingers.moment_of(0.0))
	for step: int in 3000:
		points.clock += STEP
		points.call_round(ear)
		held = held and points.calls.filter(func(v: PointSounds.Voice) -> bool: return v.source != null).size() <= PointSounds.CALLED
	check(held, "stingers never take more than the calls' voices")
	await drop(points)

func check_muted() -> void:
	var points: PointSounds = made_points()
	var ear := Vector3.ZERO
	var settings: SoundSettings = points.engine.settings
	points.stingers = BedStingers.of(points.sounds, "bed.cave", BedStingers.moment_of(0.0))
	var seen: Dictionary = {}
	settings.set_value(SoundSettings.AMBIENCE_ON, false, false)
	check(fires(points, ear, 600.0, seen).is_empty() and points.due.is_empty(), "ambience off: no stinger sounds")
	settings.set_value(SoundSettings.AMBIENCE_ON, true, false)
	settings.set_value(SoundSettings.MUTE, true, false)
	check(fires(points, ear, 600.0, seen).is_empty(), "all sound muted: no stinger sounds")
	settings.set_value(SoundSettings.MUTE, false, false)
	check(not fires(points, ear, 600.0, seen).is_empty(), "back on, they sound again")
	await drop(points)

func check_place() -> void:
	var points: PointSounds = made_points()
	var ear := Vector3(10.0, 3.0, -6.0)
	points.stingers = BedStingers.of(points.sounds, "bed.cave", BedStingers.moment_of(0.0))
	var fired: Array[Dictionary] = fires(points, ear, 3600.0, {})
	var within: bool = true
	var east: int = 0
	var north: int = 0
	for f: Dictionary in fired:
		var place: Vector3 = f["place"]
		var flat: float = Vector2(place.x - ear.x, place.z - ear.z).length()
		var reach: Vector2 = Vector2(3.0, 9.0) if f["id"] == "pt.drip" else Vector2(12.0, 20.0)
		within = within and flat >= reach.x - 0.001 and flat <= reach.y + 0.001 and is_equal_approx(place.y, ear.y)
		var voice_at: Vector3 = f["voice"]
		within = within and voice_at.is_equal_approx(place)
		east += 1 if place.x > ear.x else 0
		north += 1 if place.z < ear.z else 0
	check(fired.size() > 50 and within, "every stinger's voice stands at its place, its row's near to far from the listener")
	var all_round: float = float(fired.size())
	check(east > all_round * 0.25 and east < all_round * 0.75 and north > all_round * 0.25 and north < all_round * 0.75,
		"the bearings go all round: %d east, %d north of %d" % [east, north, fired.size()])
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.set_process(false)
	var contexts := Contexts.new()
	var rig := OrbitRig.new()
	contexts.body.rig = rig
	var fps := FirstPersonView.new()
	root.add_child(fps)
	fps.set_process(false)
	var mode: Array[StringName] = [&"third"]
	contexts.body.host_view_mode = func() -> StringName: return mode[0]
	contexts.body.fps = fps
	engine.bind_contexts(contexts)
	for node: Node in [engine.music, engine.beds, engine.points, engine.commands]:
		node.set_process(false)
	var drip: PointSounds.Call = points.stinging(points.stingers[0])
	for view: StringName in [&"third", &"first"]:
		mode[0] = view
		for yaw: float in [0.0, PI]:
			rig.yaw = yaw
			fps.camera.global_transform = Transform3D(Basis(Vector3.UP, yaw), ear)
			engine.place_listener()
			var listener: Transform3D = engine.listener.global_transform
			var sided: bool = true
			for count: int in 200:
				var place: Vector3 = points.call_place(listener.origin, drip)
				var heard_right: bool = (listener.affine_inverse() * place).x > 0.0
				var is_east: bool = place.x > listener.origin.x
				sided = sided and heard_right == (is_east if yaw == 0.0 else not is_east)
			check(sided, "in %s person facing %s, a stinger east of the listener is heard on the %s" % [view,
				"north" if yaw == 0.0 else "south", "right" if yaw == 0.0 else "left"])
	engine.free()
	rig.free()
	fps.queue_free()
	await drop(points)

func made_engine() -> SoundEngine:
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {}})
	var contexts := Contexts.new()
	var window := MapWindow.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return window)
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.silent = false
	var sounds: SoundCatalogue = made_sounds()
	var key: Callable = func(id: String) -> String: return RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	var choice := BedChoice.new({"rooms": {key.call("1"): "bed.cave", key.call("2"): "bed.field"}, "terrain": {},
		"default": ""}, sounds)
	engine.beds = BedPlayer.new(engine, contexts, sounds, choice)
	engine.add_child(engine.beds)
	engine.points = PointSounds.new(engine, contexts, sounds, {"points": {}})
	engine.points.rng.seed = 553
	engine.add_child(engine.points)
	engine.bind_contexts(contexts)
	engine.set_meta(&"window", window)
	root.add_child(engine)
	for node: Node in [engine, engine.beds, engine.points, engine.music]:
		node.set_process(false)
	return engine

func walk_to(engine: SoundEngine, id: String) -> void:
	engine.beds.ports.body_view.stand(id)
	engine.beds.tick(0.0)
	await await_until(func() -> bool:
		engine.beds.tick(0.0)
		return engine.beds.bed.settled(), 30.0, "the bed's load")

func walk(engine: SoundEngine, seconds: float, seen: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for step: int in int(seconds / STEP):
		engine.beds.tick(STEP)
		engine.points.tick(STEP)
		out.append_array(started(engine.points, seen))
	return out

func cave_heard(engine: SoundEngine) -> float:
	for index: int in engine.beds.bed.voices.size():
		var voice: AudioStreamPlayer = engine.beds.bed.voices[index]
		if voice.stream != null and engine.beds.bed.files[index].get_file() == "cave.ogg":
			return voice.volume_linear
	return 0.0

func check_follows_bed() -> void:
	var engine: SoundEngine = made_engine()
	var seen: Dictionary = {}
	await walk_to(engine, "1")
	var first_stingers: Array[BedStingers.Stinger] = engine.beds.now.stingers
	engine.beds.tick(STEP)
	check(is_same(engine.beds.now.stingers, first_stingers), "an unchanged tick reuses the cached stinger list")
	engine.settings.listed(SoundSettings.STINGERS_OFF, "pt.drip", true)
	engine.beds.tick(STEP)
	check(engine.beds.now.stingers.is_empty(), "muting a stinger via settings updates the cached list on the next tick")
	engine.settings.listed(SoundSettings.STINGERS_OFF, "pt.drip", false)
	engine.beds.tick(STEP)
	check(engine.beds.now.stingers.size() == 1, "unmuting restores the cached stinger list")
	var in_cave: Array[Dictionary] = walk(engine, 240.0, seen)
	check(not of_id(in_cave, "pt.drip").is_empty(), "in the cave the cave bed's stingers sound")
	engine.beds.ports.body_view.stand("2")
	var fading: Array[Dictionary] = walk(engine, 1.0, seen)
	check(cave_heard(engine) > 0.0, "a second after leaving, the cave bed is still fading out")
	fading.append_array(walk(engine, 4.0, seen))
	check(fading.is_empty(), "no stinger starts on a bed that fades out")
	check(walk(engine, 600.0, seen).is_empty(), "the field bed, with no stingers, plays none")
	var window: MapWindow = engine.get_meta(&"window")
	engine.free()
	window.free()
	await settle()
