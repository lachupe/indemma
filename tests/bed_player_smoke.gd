# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("bed-player-smoke.cfg")

const SOUNDS: Dictionary = {
	"bed.field": {"files": ["beds/field_day.ogg"], "open_air": true, "fade_s": 4.0},
	"bed.field.night": {"files": ["beds/field_night.ogg"]},
	"bed.marsh": {"files": ["beds/marsh.ogg"], "open_air": true, "fade_s": 4.0},
	"bed.hills": {"files": ["beds/hills.ogg"], "open_air": true, "fade_s": 4.0},
	"bed.cave": {"files": ["beds/cave.ogg"], "fade_s": 4.0},
	"bed.indoors": {"files": [], "roofed": true},
	"bed.inn": {"files": [], "fallback": "bed.indoors", "roofed": true},
	"bed.town": {"files": [], "fallback": "bed.field", "open_air": true},
	"bed.loop_a": {"files": [], "fallback": "bed.loop_b"},
	"bed.loop_b": {"files": [], "fallback": "bed.loop_a"},
	"weather.rain": {"files": ["beds/rain.ogg"]},
	"weather.storm": {"files": [], "fallback": "weather.rain"},
	"weather.snow": {"files": []},
}

const RAIN: String = SoundCatalogue.FILES + "/beds/rain.ogg"
const SNOW: String = SoundCatalogue.FILES + "/beds/snow.ogg"

class Restarting extends LoopVoices:
	func rest(_key: String, index: int) -> void:
		voices[index].stop()
		voices[index].stream = null

func run() -> void:
	check_fallback()
	check_order()
	check_mix()
	await check_player()
	await check_absent_weather()
	await check_silent()
	await check_settled_mix()
	await check_return()
	await check_same_sound()
	await check_resting_bounds()
	end_test(0)

func made_sounds() -> SoundCatalogue:
	return SoundCatalogue.new(SOUNDS.duplicate(true))

func made_map() -> MapCatalogue:
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {}, "3": {}, "4": {}, "5": {"terrain": "HILLS"},
		"6": {"terrain": "BRUSH"}, "7": {"terrain": "INDOORS"}, "8": {"terrain": "CAVERN"}})
	map.layout = MapLayout.new(map)
	map.layout.frames.spaces[&"village"] = {"members": ["2", "3", "4"]}
	for id: String in ["2", "3", "4"]:
		map.layout.frames.frame_of[id] = &"village"
	BakedFixture.room_rows(map, {"7": {"indoor": true}, "8": {"indoor": true, "cave": true}})
	return map

func made_choice(map: MapCatalogue, sounds: SoundCatalogue) -> BedChoice:
	var key: Callable = func(id: String) -> String: return RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	var rooms: Dictionary = {key.call("1"): "bed.field", key.call("3"): "bed.marsh", key.call("4"): "bed.marsh",
		key.call("7"): "bed.field", key.call("8"): "bed.field"}
	return BedChoice.new({"rooms": rooms, "terrain": {"HILLS": "bed.hills", "FIELD": "bed.field"}, "default": "bed.town"}, sounds)

func check_fallback() -> void:
	var sounds: SoundCatalogue = made_sounds()
	check(sounds.playable("bed.field") == "bed.field", "an id with files plays itself")
	check(sounds.playable("bed.town") == "bed.field", "an id with no file plays its fallback")
	check(sounds.playable("bed.inn") == "", "a fallback chain that ends with no file is silence")
	check(sounds.playable("bed.loop_a") == "", "fallbacks that go round are silence")
	check(sounds.playable("bed.nothing") == "", "an id the catalogue lacks is silence")
	check(sounds.path_of("bed.field") == SoundCatalogue.FILES.path_join("beds/field_day.ogg"), "a file is under the sounds pack")

func check_order() -> void:
	var sounds: SoundCatalogue = made_sounds()
	var map: MapCatalogue = made_map()
	var choice: BedChoice = made_choice(map, sounds)
	check(choice.bed_of(map, "1") == "bed.field", "a room's own reading gives its bed")
	check(choice.bed_of(map, "2") == "bed.marsh", "a room with no reading takes the bed most of its Space shares")
	check(choice.bed_of(map, "5") == "bed.hills", "a room with no reading and no Space takes its terrain's bed")
	check(choice.bed_of(map, "6") == "bed.town", "a terrain the table lacks takes the default")
	check(choice.bed_of(map, "7") == BedChoice.INDOORS, "an indoor room never plays an open-air bed")
	check(choice.bed_of(map, "8") == BedChoice.UNDER_ROCK, "a room under rock plays the cave bed, not an open-air one")
	check(choice.bed_of(map, "9") == "", "a room not on the map has no bed")
	map.layout.frames.spaces[&"village"] = {"members": ["2", "3", "1"]}
	var split: BedChoice = made_choice(map, sounds)
	check(split.bed_of(map, "2") == "bed.field", "a Space whose rooms do not share a bed by two thirds gives none")

func check_mix() -> void:
	var sounds: SoundCatalogue = made_sounds()
	var day: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.field", 1.0, "clear", true)
	check(day.bed == "bed.field" and day.night == "bed.field.night" and is_equal_approx(day.day_gain, 1.0)
		and is_zero_approx(day.night_gain), "by day the bed plays and its night loop is silent")
	var dark: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.field", 0.0, "clear", true)
	check(is_zero_approx(dark.day_gain) and is_equal_approx(dark.night_gain, 1.0), "at night the night loop plays instead")
	var dusk: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.field", 0.5, "clear", true)
	check(is_equal_approx(dusk.day_gain * dusk.day_gain + dusk.night_gain * dusk.night_gain, 1.0), "the dusk mix keeps the power")
	check(BedPlayer.mix(sounds, "bed.marsh", 0.0, "clear", true).night == "", "a bed with no night loop has none")
	check(BedPlayer.mix(sounds, "bed.town", 0.0, "clear", true).night == "bed.field.night", "the night follows the bed that plays")
	var rain: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.field", 1.0, "rain", true)
	check(rain.weather == "weather.rain" and rain.muffled == "", "rain under the sky is heard plain")
	check(BedPlayer.mix(sounds, "bed.field", 1.0, "storm", true).weather == "weather.rain", "a storm with no file of its own falls back to rain")
	check(BedPlayer.mix(sounds, "bed.field", 1.0, "snow", true).weather == "", "snow with no file is silent")
	var roofed: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.inn", 1.0, "rain", false)
	check(roofed.weather == "" and roofed.muffled == "weather.rain" and roofed.bed == "", "under a roof the rain is muffled")
	var cave: BedPlayer.Mix = BedPlayer.mix(sounds, "bed.cave", 1.0, "rain", false)
	check(cave.weather == "" and cave.muffled == "", "under rock no weather is heard")

func made_engine(map: MapCatalogue, silent: bool) -> SoundEngine:
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return null)
	var settings := SoundSettings.new(PATH, false)
	var engine := SoundEngine.new(settings)
	engine.silent = silent
	var sounds: SoundCatalogue = made_sounds()
	engine.beds = BedPlayer.new(engine, contexts, sounds, made_choice(map, sounds))
	engine.add_child(engine.beds)
	engine.bind_contexts(contexts)
	root.add_child(engine)
	engine.beds.set_process(false)
	engine.music.set_process(false)
	return engine

func walk_to(engine: SoundEngine, id: String) -> void:
	engine.beds.ports.body_view.stand(id)
	engine.beds.tick(0.0)
	await await_until(func() -> bool:
		engine.beds.tick(0.0)
		return engine.beds.bed.settled(), 30.0, "the bed's load")

func voice_of(layer: LoopVoices, file: String) -> AudioStreamPlayer:
	for index: int in layer.voices.size():
		var voice: AudioStreamPlayer = layer.voices[index]
		if voice.stream != null and layer.files[index].get_file() == file:
			return voice
	return null

func check_player() -> void:
	var engine := made_engine(made_map(), false)
	await walk_to(engine, "1")
	for count: int in 3:
		engine.beds.tick(2.0)
	var field: AudioStreamPlayer = voice_of(engine.beds.bed, "field_day.ogg")
	check(field != null and field.bus == SoundMix.AMBIENCE and is_equal_approx(field.volume_linear, 1.0),
		"the body's room's bed file is on the Ambience bus at full after the fade")
	check(field != null and (field.stream as AudioStreamOggVorbis).loop, "the bed loops")
	await walk_to(engine, "2")
	engine.beds.tick(1.0)
	var marsh: AudioStreamPlayer = voice_of(engine.beds.bed, "marsh.ogg")
	field = voice_of(engine.beds.bed, "field_day.ogg")
	check(marsh != null and field != null and marsh.volume_linear > 0.0 and marsh.volume_linear < 1.0
		and field.volume_linear > 0.0 and field.volume_linear < 1.0, "a change of bed crossfades the two")
	for count: int in 3:
		engine.beds.tick(2.0)
	check(voice_of(engine.beds.bed, "marsh.ogg") != null and voice_of(engine.beds.bed, "field_day.ogg") == null,
		"after the fade the new bed plays alone")
	engine.settings.set_value(SoundSettings.AMBIENCE_ON, false, false)
	engine.beds.tick(0.1)
	marsh = voice_of(engine.beds.bed, "marsh.ogg")
	check(marsh != null and marsh.stream_paused, "ambience off pauses the bed and keeps it")
	engine.queue_free()
	await settle()

func check_absent_weather() -> void:
	var engine := made_engine(made_map(), false)
	var sky := WeatherState.new()
	engine.add_child(sky)
	engine.beds.ports.session.readers.weather = sky
	engine.beds.sounds.sounds["weather.storm"]["files"] = ["absent.ogg"]
	sky.sky = "storm"
	await walk_to(engine, "1")
	var rain := voice_of(engine.beds.weather, "rain.ogg")
	check(rain != null and rain.playing and rain.bus == SoundMix.AMBIENCE, "a missing storm recording uses outdoor rain")
	sky.exposed = false
	await walk_to(engine, "7")
	var muffled := voice_of(engine.beds.muffled, "rain.ogg")
	check(muffled != null and muffled.playing and muffled.bus == SoundMix.MUFFLED, "the storm fallback stays muffled indoors")
	engine.queue_free()
	await settle()

func check_silent() -> void:
	var engine := made_engine(made_map(), true)
	engine.beds.ports.body_view.stand("1")
	for count: int in 5:
		engine.beds.tick(2.0)
		await process_frame
	var layers: Array[LoopVoices] = [engine.beds.bed, engine.beds.night, engine.beds.weather, engine.beds.muffled]
	check(layers.all(func(layer: LoopVoices) -> bool:
		return layer.voices.all(func(voice: AudioStreamPlayer) -> bool: return voice.stream == null)), "a silent engine plays no bed")
	engine.queue_free()
	await settle()

func check_settled_mix() -> void:
	var engine := made_engine(made_map(), false)
	var beds: BedPlayer = engine.beds
	var sky := WeatherState.new()
	var clock := WorldClock.new()
	clock.set_preview(12.0)
	engine.add_child(sky)
	engine.add_child(clock)
	clock.set_process(false)
	beds.ports.session.readers.weather = sky
	beds.ports.session.readers.world_clock = clock
	await walk_to(engine, "1")
	var held: BedPlayer.Mix = beds.now
	for count: int in 20:
		beds.tick(0.1)
	check(beds.now == held, "settled frames do not work the mix out again")
	var mixes_again := func(change: String) -> void:
		var before: BedPlayer.Mix = beds.now
		beds.tick(0.1)
		var after: BedPlayer.Mix = beds.now
		beds.tick(0.1)
		check(after != before and beds.now == after, "%s works the mix out once again" % change)
	clock.set_preview(0.0)
	mixes_again.call("another daylight")
	check(is_equal_approx(beds.now.night_gain, 1.0), "and the night is in the new mix")
	sky.sky = "rain"
	mixes_again.call("another sky")
	check(beds.now.weather == "weather.rain", "and the rain is in the new mix")
	sky.exposed = false
	mixes_again.call("going under cover")
	check(beds.now.weather == "", "and the open rain is gone from it")
	beds.ports.body_view.stand("5")
	mixes_again.call("another chosen bed")
	check(beds.now.bed == "bed.hills", "and it is the new room's bed")
	beds.sounds.take_own(PlayerSounds.new(), "Master")
	mixes_again.call("a sounds catalogue read again")
	engine.queue_free()
	await settle()

func audible(layer: LoopVoices) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for child: Node in layer.get_children():
		var voice := child as AudioStreamPlayer
		if voice.playing and not voice.stream_paused:
			out.append(voice)
	return out

func heard_alone(layer: LoopVoices, voice: AudioStreamPlayer) -> bool:
	var sounding: Array[AudioStreamPlayer] = audible(layer)
	return sounding.size() == 1 and sounding[0] == voice

func check_return() -> void:
	var engine := made_engine(made_map(), false)
	var layer: LoopVoices = engine.beds.bed
	await walk_to(engine, "1")
	engine.beds.tick(6.0)
	var field: AudioStreamPlayer = voice_of(layer, "field_day.ogg")
	await await_until(func() -> bool: return field.get_playback_position() > 1.0, 10.0, "the bed to play on")
	var playback: AudioStreamPlayback = field.get_stream_playback()
	await walk_to(engine, "2")
	engine.beds.tick(6.0)
	engine.beds.tick(6.0)
	var marsh: AudioStreamPlayer = voice_of(layer, "marsh.ogg")
	check(heard_alone(layer, marsh), "the bed left behind is not heard, only the new one")
	check(layer.fade.places["bed.field"] > 1.0, "its place is kept")
	await walk_to(engine, "1")
	check(voice_of(layer, "field_day.ogg") == field and field.get_stream_playback() == playback and field.playing and not field.stream_paused,
		"a bed come back to goes on with the playback it left, none is made or sought anew")
	check(absf(field.get_playback_position() - layer.fade.places["bed.field"]) < 0.3, "from the place where it stopped")
	engine.beds.tick(6.0)
	engine.beds.tick(6.0)
	check(heard_alone(layer, field), "and is heard once")
	engine.beds.renew()
	check(audible(layer).is_empty() and layer.resting.is_empty() and layer.get_children().all(func(child: Node) -> bool:
		return (child as AudioStreamPlayer).stream == null), "sounds read again leave no old recording behind")
	engine.queue_free()
	await settle()

func check_same_sound() -> void:
	var engine := made_engine(made_map(), false)
	var files: Dictionary[String, String] = {"a": RAIN, "b": SNOW, "c": RAIN}
	var path: Callable = func(key: String) -> String: return files[key]
	var gain: Callable = func(key: String) -> float: return 0.5 if key == "b" else 1.0
	var now := LoopVoices.new(engine, SoundMix.AMBIENCE, "Now", path, gain)
	var before := Restarting.new(engine, SoundMix.AMBIENCE, "Before", path, gain)
	engine.add_child(now)
	engine.add_child(before)
	var differing: PackedStringArray = []
	var ticks: int = 0
	var order: Array[String] = ["a", "b", "a", "c", "b", "", "b", "a", "b", "c", "a"]
	for place: int in order.size():
		var key: String = order[place]
		var off: bool = place == 5 or place == 6
		for layer: LoopVoices in [now, before]:
			layer.fade.want(key)
			layer.tick(0.0, 2.0, 0.8, off)
		await await_until(func() -> bool: return now.settled() and before.settled(), 30.0, "both ways' loads")
		for turn: int in 5 if key != "c" else 2:
			for layer: LoopVoices in [now, before]:
				layer.tick(0.3, 2.0, 0.8, off or key == "b" and turn == 2)
			ticks += 1
			if heard_of(now) != heard_of(before):
				differing.append("%s %d: %s, before %s" % [key, turn, heard_of(now), heard_of(before)])
	check(differing.is_empty() and ticks > 40, "the same recordings sound at the same gains as when each return started anew: %s" % differing)
	engine.queue_free()
	await settle()

func heard_of(layer: LoopVoices) -> Array:
	var out: Array = []
	for index: int in layer.voices.size():
		var voice: AudioStreamPlayer = layer.voices[index]
		out.append([layer.files[index], voice.playing, voice.stream != null, voice.stream_paused, voice.volume_linear, voice.bus])
	return out

func check_resting_bounds() -> void:
	var engine := made_engine(made_map(), false)
	var files: Dictionary[String, String] = {}
	var layer := LoopVoices.new(engine, SoundMix.AMBIENCE, "Many", func(key: String) -> String: return files.get(key, RAIN))
	engine.add_child(layer)
	var keys: Array[String] = []
	for index: int in LoopVoices.KEPT + 4:
		keys.append("loop%d" % index)
		await play_alone(layer, keys[-1])
		if index == 0:
			var first: AudioStreamPlayer = audible(layer)[0]
			await await_until(func() -> bool: return first.get_playback_position() > 1.0, 10.0, "the first loop to play on")
	check(layer.resting.size() == LoopVoices.KEPT and layer.get_child_count() <= LoopVoices.KEPT + layer.voices.size() + 1,
		"only the last loops left rest, %d players for %d loops" % [layer.get_child_count(), keys.size()])
	check(not layer.resting.has(keys[0]) and layer.fade.places.has(keys[0]), "the first one's playback is let go and its place kept")
	var left_at: float = layer.fade.places[keys[0]]
	await play_alone(layer, keys[0])
	check(audible(layer).size() == 1 and layer.holding_path(RAIN) == keys[0], "and it still starts again")
	check(left_at > 1.0 and absf(audible(layer)[0].get_playback_position() - left_at) < 0.3, "at the place it was left")
	var ended: String = keys[-2]
	layer.resting[ended].voice.stop()
	await play_alone(layer, ended)
	check(audible(layer).size() == 1 and layer.holding_path(RAIN) == ended, "a loop whose playback ended while it rested sounds again")
	var late: String = keys[-1]
	files[late] = SNOW
	await play_alone(layer, late)
	check(layer.holding_path(SNOW) == late and audible(layer).size() == 1 and audible(layer)[0].stream.get_length() == (load(SNOW) as AudioStream).get_length(),
		"a loop whose recording changed while it rested plays the new one")
	engine.queue_free()
	await settle()

func play_alone(layer: LoopVoices, key: String) -> void:
	layer.fade.want(key)
	layer.tick(0.0, 1.0, 1.0, false)
	await await_until(func() -> bool: return layer.settled(), 30.0, "the load of " + key)
	layer.tick(2.0, 1.0, 1.0, false)
	layer.tick(2.0, 1.0, 1.0, false)
