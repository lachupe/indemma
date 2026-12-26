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
	check_doors()
	check_nearest()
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
	for index: int in engine.beds.place.voices.size():
		var voice: AudioStreamPlayer = engine.beds.place.voices[index]
		if voice.stream != null and engine.beds.place.files[index].get_file() == "smithy.ogg":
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

func check_doors() -> void:
	var map := made_up_catalogue({
		"1": {"exits": {"east": "2", "west": "3"}},
		"2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1"}},
		"3": {"cell": Vector3i(-1, 0, 1), "exits": {"east": "1"}},
	})
	map.layout.take_grounds({"1": {}, "2": {}, "3": {}})
	map.room_table.change_exit("1", "east", {"flags": ["EXIT", "DOOR"]})
	BakedFixture.room_rows(map, {"1": {"sky": BakedRooms.ROOFED}, "2": {"sky": BakedRooms.OPEN}})
	var engine := made_engine(map)
	var ports := engine.beds.ports
	var doors := RoomHearing.DoorStateScript.new()
	ports.session.readers.doors = doors
	var window := MapWindow.new()
	window.catalogue = map
	window.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(window)
	ports.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return window)
	var actor := EntityView.new()
	var ghost := EntityView.new()
	var fps := FirstPersonView.new()
	for node: Node in [actor, ghost, fps]:
		root.add_child(node)
		node.set_process(false)
	ports.body.actor = actor
	ports.body.ghost = ghost
	ports.body.fps = fps
	var mode: Array[StringName] = [&"third"]
	ports.body.host_view_mode = func() -> StringName: return mode[0]
	var lamp := Node3D.new()
	SoundMarks.mark(lamp, SoundMarks.FIRE, "1")
	engine.add_child(lamp)
	var key := RoomKey.of(map, "1", RoomKey.Purpose.PORTABLE)
	engine.points.points = {key: [["pt.bells", "east", "normal"]]}
	engine.points.set_process(false)
	for camera: StringName in [&"first", &"third"]:
		mode[0] = camera
		for here: String in ["1", "2"]:
			var outside: bool = here == "2"
			var way: String = "west" if outside else "east"
			var other: String = "1" if outside else "2"
			ports.body_view.stand(here)
			ports.body_view.view(here)
			actor.global_position = window.center(here)
			ghost.global_position = window.center(other)
			fps.camera.global_position = actor.global_position + Vector3.UP * SoundEngine.HEAD
			engine.place_listener()
			lamp.global_position = window.center("1") + Vector3.UP * SoundEngine.HEAD
			doors.read_room_info({"id": RoomHearing.DoorStateScript.key_of(map, here), "exits": {way: {"flags": ["door", "closed"]}}})
			for opened: bool in [false, true, false]:
				doors.want(way, opened)
				var reached := RoomHearing.reached(map, here, doors)
				check(reached.has(other) == opened and not reached.has("3"), "only an open doorway carries sound, never through the floor")
				engine.beds.tick(4.0)
				engine.beds.tick(4.0)
				engine.points.tick(1.0)
				if outside and opened:
					engine.points.clock += 100.0
					engine.points.call_round(engine.listener.global_position)
					engine.points.glide(0.1, engine.listener.global_position)
					check(engine.points.calls[0].player.playing, "the open doorway admits the smithy's bell")
				if outside and not opened:
					check(engine.points.calls[0].source == null, "closing the door fades a bell already in flight")
				var audible: bool = not outside or opened
				check((playing(engine) != null) == audible, "the smithy fades with the door from room %s in %s person" % [here, camera])
				check(engine.points.callers.has("pt.bells") == audible and (not engine.points.marked(window, reached).is_empty()) == audible,
					"drawn and written sources agree across both faces")
			ports.body_view.set_peeking(true)
			ports.body_view.view(other)
			fps.camera.global_position = ghost.global_position + Vector3.UP * SoundEngine.HEAD
			engine.place_listener()
			engine.beds.tick(4.0)
			engine.points.tick(1.0)
			check(engine.points.room == other and engine.beds.room == other and engine.points.callers.has("pt.bells") == outside
				and engine.listener.global_position.is_equal_approx(fps.camera.global_position), "the local mix and ear follow the ghost")
			ports.body_view.set_peeking(false)
	engine.free()
	window.free()
	doors.free()
	actor.free()
	ghost.free()
	fps.free()

func check_nearest() -> void:
	var map := made_up_catalogue({"1": {"exits": {"east": "2", "west": "3"}},
		"2": {"cell": Vector3i(1, 0, 0)}, "3": {"cell": Vector3i(-1, 0, 0)}})
	map.layout.take_grounds({"1": {}, "2": {}, "3": {}})
	var sounds := SoundCatalogue.shipped()
	var places := PlaceBed.new({"places": {RoomKey.of(map, "2", RoomKey.Purpose.PORTABLE): "place.inn",
		RoomKey.of(map, "3", RoomKey.Purpose.PORTABLE): "place.smithy"}}, sounds)
	var window := MapWindow.new()
	window.catalogue = map
	window.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(window)
	var ear := Vector3.UP * SoundEngine.HEAD
	check(places.heard(map, "1", null, window, ear + Vector3.LEFT).sound == "place.smithy"
		and places.heard(map, "1", null, window, ear + Vector3.RIGHT).sound == "place.inn", "the nearest place wins on either side")
	window.free()
