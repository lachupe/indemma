# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("place-bed-smoke.cfg")

const SOUNDS: Dictionary = {
	"bed.field": {"files": ["beds/field_day.ogg"], "open_air": true, "fade_s": 4.0},
	"place.smithy": {"files": ["places/smithy.ogg"], "loop": true, "fade_s": 2.0, "night_db": -6.0},
	"place.inn": {"files": [], "loop": true},
}

func run() -> void:
	check_heard()
	check_night()
	await check_player()
	end_test(0)

func made_map() -> MapCatalogue:
	return made_up_catalogue({"1": {"exits": {"east": "2"}}, "2": {"exits": {"west": "1", "east": "3"}},
		"3": {"exits": {"west": "2", "east": "4"}}, "4": {"exits": {"west": "3"}}})

func made_places(map: MapCatalogue, sounds: SoundCatalogue) -> PlaceBed:
	var key: Callable = func(id: String) -> String: return RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	return PlaceBed.new({"places": {key.call("1"): "place.smithy", key.call("4"): "place.inn"}}, sounds)

func check_heard() -> void:
	var sounds := SoundCatalogue.new(SOUNDS.duplicate(true))
	var map: MapCatalogue = made_map()
	var places: PlaceBed = made_places(map, sounds)
	var own: PlaceBed.Heard = places.heard(map, "1")
	check(own.sound == "place.smithy" and is_equal_approx(own.share, 1.0), "a place plays its own bed whole")
	var beside: PlaceBed.Heard = places.heard(map, "2")
	check(beside.sound == "place.smithy" and is_equal_approx(beside.share, PlaceBed.NEXT_DOOR),
		"the room beside a place hears it at the next-door share")
	check(places.heard(map, "3").sound.is_empty(), "two rooms from a place nothing is heard; a place with no file is silence")
	check(places.heard(map, "4").sound.is_empty(), "a place whose sound has no file plays nothing")
	check(places.heard(map, "9").sound.is_empty() and places.heard(null, "1").sound.is_empty(), "no room, no place")

func check_night() -> void:
	var places := PlaceBed.new({}, SoundCatalogue.new(SOUNDS.duplicate(true)))
	check(is_equal_approx(places.by_night("place.smithy", 1.0), 1.0), "by day a place plays whole")
	check(is_equal_approx(places.by_night("place.smithy", 0.0), db_to_linear(-6.0)), "by night it drops by its night_db")
	check(is_equal_approx(places.by_night("bed.field", 0.0), 1.0), "a sound with no night_db never drops")

func made_engine(map: MapCatalogue) -> SoundEngine:
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return null)
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.silent = false
	var sounds := SoundCatalogue.new(SOUNDS.duplicate(true))
	engine.beds = BedPlayer.new(engine, contexts, sounds, BedChoice.new({"rooms": {}, "terrain": {}, "default": ""}, sounds),
		made_places(map, sounds))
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
		return engine.beds.place.settled(), 30.0, "the place bed's load")

func playing(engine: SoundEngine) -> AudioStreamPlayer:
	for voice: AudioStreamPlayer in engine.beds.place.voices:
		if voice.stream != null and voice.stream.resource_path.get_file() == "smithy.ogg":
			return voice
	return null

func check_player() -> void:
	var engine := made_engine(made_map())
	await walk_to(engine, "2")
	for count: int in 3:
		engine.beds.tick(2.0)
	var voice: AudioStreamPlayer = playing(engine)
	check(voice != null and voice.bus == SoundMix.AMBIENCE and is_equal_approx(voice.volume_linear, PlaceBed.NEXT_DOOR),
		"beside the smithy its bed plays on the Ambience bus at the next-door share")
	check(voice != null and (voice.stream as AudioStreamOggVorbis).loop, "the place bed loops")
	await walk_to(engine, "1")
	engine.beds.tick(0.5)
	voice = playing(engine)
	check(voice != null and voice.volume_linear > PlaceBed.NEXT_DOOR and voice.volume_linear < 1.0,
		"walking in, the same bed glides up without a jump")
	for count: int in 3:
		engine.beds.tick(2.0)
	voice = playing(engine)
	check(voice != null and is_equal_approx(voice.volume_linear, 1.0), "in the smithy its bed plays whole")
	await walk_to(engine, "3")
	for count: int in 3:
		engine.beds.tick(2.0)
	check(playing(engine) == null, "two rooms away the place bed has faded out")
	engine.settings.set_value(SoundSettings.AMBIENCE_ON, false, false)
	await walk_to(engine, "1")
	engine.beds.tick(2.0)
	check(playing(engine) == null or playing(engine).stream_paused, "the Ambience switch silences the place bed")
	engine.queue_free()
