# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("point-sounds-smoke.cfg")

const SOUNDS: Dictionary = {
	"pt.fire": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 14.0},
	"pt.torch": {"files": [], "loop": true, "emitter": "nearest", "fallback": "pt.fire", "unit_size": 5.0, "max_distance": 24.0},
	"pt.forge": {"files": ["points/forge.ogg"], "loop": true, "emitter": "nearest", "unit_size": 6.0, "max_distance": 36.0},
	"pt.stream": {"files": ["points/stream.ogg"], "loop": true, "emitter": "nearest", "unit_size": 5.0, "max_distance": 26.0},
	"pt.a": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.b": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.c": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.d": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.e": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.f": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.g": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.bells": {"files": ["points/bell_1.ogg", "points/bell_2.ogg"], "loop": false, "emitter": "calls",
		"unit_size": 10.0, "max_distance": 60.0, "interval_s": [2.0, 5.0]},
	"pt.loose": {"files": [], "loop": false, "emitter": "calls", "fallback": "pt.fire",
		"unit_size": 3.0, "max_distance": 14.0, "interval_s": [2.0, 5.0]},
	"pt.hum": {"files": [], "loop": true, "emitter": "nearest", "fallback": "pt.bells", "unit_size": 3.0, "max_distance": 14.0},
	"pt.wolves": {"files": [], "loop": false, "emitter": "calls", "fallback": "pt.bells",
		"unit_size": 4.0, "max_distance": 20.0, "interval_s": [2.0, 5.0]},
}

func run() -> void:
	check_area()
	check_curve()
	check_choice()
	check_loop_admission()
	check_calls()
	check_failed_calls()
	check_rooms()
	check_bearings()
	await check_marked()
	await check_silent()
	end_test(0)

func made_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for room: Array in [["1", Vector3i(0, 0, 0), {"up": "3"}], ["2", Vector3i(0, 0, 1), {}], ["3", Vector3i(1, 0, 1), {"down": "1"}],
			["4", Vector3i(6, 0, 0), {}], ["5", Vector3i(6, 0, -1), {}]]:
		var built: Dictionary = {}
		for direction: String in room[2]:
			built[direction] = {"flags": ["EXIT"], "outgoing": [str(room[2][direction])], "door_name": "", "door_flags": [], "fields": {}}
		var cell: Vector3i = room[1]
		map.index_room({"room_id": room[0], "server_id": "", "name": room[0], "attributes": {},
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": built})
	return map

func made_engine(silent: bool) -> SoundEngine:
	var contexts := Contexts.new()
	var map: MapCatalogue = made_map()
	var window := MapWindow.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return window)
	contexts.body_view.stand("1")
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.silent = silent
	engine.points = PointSounds.new(engine, contexts, SoundCatalogue.new(SOUNDS.duplicate(true)), {"points": {}})
	engine.add_child(engine.points)
	engine.bind_contexts(contexts)
	engine.set_meta(&"window", window)
	root.add_child(engine)
	engine.set_process(false)
	engine.points.set_process(false)
	engine.beds.set_process(false)
	engine.music.set_process(false)
	return engine

func made_points() -> PointSounds:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	return PointSounds.new(engine, Contexts.new(), SoundCatalogue.new(SOUNDS.duplicate(true)), {"points": {}})

func dispose(points: PointSounds) -> void:
	var engine := points.engine
	points.free()
	engine.free()

func inside(place: Vector3, middle: Vector3, half_x: float, half_z: float) -> bool:
	return absf(place.x - middle.x) <= half_x + 0.001 and absf(place.z - middle.z) <= half_z + 0.001

func check_area() -> void:
	var middle := Vector3(100.0, 0.0, 50.0)
	var long_room := Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 1.0)), middle)
	var river: PointSounds.Source = PointSounds.area("pt.stream", long_room, "around", 3.0, 1.0, 1.0)
	var follows: bool = true
	var kept: bool = true
	for step: int in 41:
		var ear := Vector3(40.0 + 3.0 * step, 4.6, 50.0 + 6.0 * sin(step))
		var place: Vector3 = river.nearest(ear)
		kept = kept and inside(place, middle, 16.0, 8.0) and is_equal_approx(place.y, 3.0 + SoundEngine.HEAD)
		if inside(ear, middle, 16.0, 8.0):
			follows = follows and is_equal_approx(place.x, ear.x) and is_equal_approx(place.z, ear.z)
	check(kept, "a room's sound stays inside its rectangle, sized by the room, at head height over its floor")
	check(follows, "inside the room the sound is at the ear: one steady sound, no swing")
	var outside: Vector3 = river.nearest(Vector3(200.0, 1.6, 52.0))
	check(outside.is_equal_approx(Vector3(116.0, 3.0 + SoundEngine.HEAD, 52.0)), "outside it comes from the rectangle's near edge: %s" % outside)
	var north: PointSounds.Source = PointSounds.area("pt.forge", long_room, "north", 0.0, 1.0, 1.0)
	var at_north: Vector3 = north.nearest(Vector3(100.0, 1.6, 90.0))
	check(is_equal_approx(at_north.z, 50.0) and north.nearest(Vector3(100.0, 1.6, 0.0)).z >= 42.0 - 0.001,
		"a side word takes that side's half of the rectangle (north is -z)")
	var corner: PointSounds.Source = PointSounds.area("pt.forge", long_room, "southwest", 0.0, 1.0, 1.0)
	var at_corner: Vector3 = corner.nearest(Vector3(200.0, 1.6, 0.0))
	check(at_corner.is_equal_approx(Vector3(100.0, SoundEngine.HEAD, 50.0)), "a corner word takes that quarter: %s" % at_corner)
	var small := Transform3D(Basis.from_scale(Vector3(0.25, 1.0, 0.25)), middle)
	var forge: PointSounds.Source = PointSounds.area("pt.forge", small, "south", 0.0, 0.25, 1.0)
	check(inside(forge.nearest(Vector3(300.0, 1.6, 300.0)), middle, 2.0, 2.0),
		"in a miniature the sound stays within its small room, never the next room's")
	var high: PointSounds.Source = PointSounds.area("pt.forge", small, "above", 0.0, 0.25, 1.0)
	check(is_equal_approx(high.at.y, SoundEngine.HEAD + PointSounds.ABOVE * 0.25), "above lifts it at the room's scale")

func check_curve() -> void:
	check(is_equal_approx(SoundMix.heard(3.0, 14.0, 2.0), 1.0) and is_equal_approx(SoundMix.heard(3.0, 14.0, 3.0), 1.0),
		"within unit_size the gain is whole, never boosted")
	check(SoundMix.heard(3.0, 14.0, 14.5) == 0.0 and SoundMix.heard(3.0, 14.0, 13.99) < 0.01, "it fades to nothing at max_distance")
	var falls: bool = true
	var last: float = 1.0
	for step: int in 60:
		var now: float = SoundMix.heard(5.0, 26.0, 3.0 + step * 0.4)
		falls = falls and now <= last
		last = now
	check(falls, "the gain only falls with distance")
	var points: PointSounds = made_points()
	var voice: AudioStreamPlayer3D = points.loops[0].player
	check(voice.attenuation_model == AudioStreamPlayer3D.ATTENUATION_DISABLED and voice.max_distance == 0.0
		and voice.max_db == 0.0, "the players' own distance model is off: SoundMix's curve is the one")
	var dull_kept: bool = true
	for fade: float in [0.05, 0.3, 1.0]:
		for entry_db: float in [-8.0, 0.0]:
			var close: float = SoundMix.heard(3.0, 14.0, 6.0)
			var volume: float = fade * db_to_linear(entry_db) * close
			var shelf: float = (1.0 - minf(1.0, volume)) * SoundMix.shelf_db(SoundMix.dull_db(close), volume)
			dull_kept = dull_kept and is_equal_approx(shelf, SoundMix.dull_db(close))
	check(dull_kept, "the high shelf follows the distance only: neither the fade nor gain_db dulls a sound")
	check(is_equal_approx(SoundMix.dull_db(1.0), 0.0), "near, nothing is dulled")
	dispose(points)

func check_choice() -> void:
	var points: PointSounds = made_points()
	var ear := Vector3.ZERO
	var fires: Array[PointSounds.Source] = [PointSounds.Source.new("pt.fire", Vector3(9.0, 0.0, 0.0)),
		PointSounds.Source.new("pt.fire", Vector3(0.0, 0.0, 4.0)), PointSounds.Source.new("pt.fire", Vector3(-12.0, 0.0, 0.0))]
	var one: Array[PointSounds.Source] = points.chosen(fires, ear)
	check(one.size() == 1 and one[0].at.is_equal_approx(Vector3(0.0, 0.0, 4.0)), "of three fires the nearest holds the one voice")
	var two: Array[PointSounds.Source] = []
	two.append_array(fires)
	two.append(PointSounds.Source.new("pt.forge", Vector3(20.0, 0.0, 0.0)))
	check(points.chosen(two, ear).size() == 2, "two ids, two voices")
	var far: Array[PointSounds.Source] = [PointSounds.Source.new("pt.fire", Vector3(30.0, 0.0, 0.0))]
	check(points.chosen(far, ear).is_empty(), "a source past its reach is not heard")
	var loud: Array[PointSounds.Source] = [PointSounds.Source.new("pt.fire", Vector3(20.0, 0.0, 0.0), PointSounds.LOUD_REACH)]
	check(points.chosen(loud, ear).size() == 1, "a loud reading carries further")
	var torch: Array[PointSounds.Source] = [PointSounds.Source.new("pt.torch", Vector3(20.0, 0.0, 0.0))]
	var played: Array[PointSounds.Source] = points.chosen(torch, ear)
	check(played.size() == 1 and played[0].playing == "pt.fire" and played[0].id == "pt.torch",
		"an id with no file plays its fallback's file")
	check(played.size() == 1 and is_equal_approx(points.heard(played[0], ear), SoundMix.heard(5.0, 24.0, 20.0)),
		"a fallback keeps the asked id's reach: a torch at 20 is heard by the torch's 5/24, not the fire's 3/14")
	var many: Array[PointSounds.Source] = []
	var ids: Array[String] = ["pt.a", "pt.b", "pt.c", "pt.d", "pt.e", "pt.f", "pt.g"]
	for index: int in ids.size():
		many.append(PointSounds.Source.new(ids[index], Vector3(4.0 + 3.0 * index, 0.0, 0.0)))
	var kept: Array[PointSounds.Source] = points.chosen(many, ear)
	check(kept.size() == PointSounds.LOOPED and not kept.any(func(s: PointSounds.Source) -> bool: return s.id == "pt.g"),
		"a seventh id drops the quietest at the listener")
	check(points.sounds.playable("pt.loose") == "" and points.sounds.playable("pt.hum") == "",
		"a fallback of another kind is refused: a call never plays a looped file, a looped voice never a one-shot")
	var hum: Array[PointSounds.Source] = [PointSounds.Source.new("pt.hum", Vector3(2.0, 0.0, 0.0))]
	check(points.chosen(hum, ear).is_empty(), "a looped id whose fallback is a one-shot holds no voice")
	var bells: Array[PointSounds.Source] = [PointSounds.Source.new("pt.bells", Vector3(2.0, 0.0, 0.0))]
	check(points.chosen(bells, ear).is_empty(), "a call is never a looped voice")
	dispose(points)

func check_loop_admission() -> void:
	var points := made_points()
	root.add_child(points)
	points.set_process(false)
	var sources: Array[PointSounds.Source] = []
	for id: String in ["pt.a", "pt.b", "pt.c", "pt.d", "pt.e", "pt.f", "pt.g"]:
		sources.append(PointSounds.Source.new(id, Vector3(4.0 + 3.0 * sources.size(), 0.0, 0.0)))
	points.sounds.sounds["pt.a"]["files"] = ["absent.ogg"]
	for cycle: int in 2:
		points.hold(points.chosen(sources, Vector3.ZERO))
		points.glide(PointSounds.FADE, Vector3.ZERO)
		var last := points.voice_of("pt.g")
		check(points.voice_of("pt.a") == null and last != null and last.player.playing
			and points.free_voice(points.loops) == null, "one missing loud loop leaves room for all six quieter recordings")
	points.sounds.sounds["pt.a"]["files"] = SOUNDS["pt.a"]["files"]
	for cycle: int in 2:
		points.hold(points.chosen(sources, Vector3.ZERO))
		points.glide(PointSounds.FADE, Vector3.ZERO)
	var first := points.voice_of("pt.a")
	check(first != null and first.player.playing and points.voice_of("pt.g") == null
		and points.free_voice(points.loops) == null, "the restored loop returns after the quietest voice fades away")
	dispose(points)

func check_calls() -> void:
	var points: PointSounds = made_points()
	points.rng.seed = 531
	var ear := Vector3(5.0, 2.0, -3.0)
	var within: bool = true
	var louder: bool = true
	var fallen: bool = true
	for count: int in 50:
		var at: Vector3 = points.call_place(ear, points.caller("pt.bells", 1.0))
		var flat: float = Vector2(at.x - ear.x, at.z - ear.z).length()
		within = within and flat >= 10.0 - 0.001 and flat <= 30.0 + 0.001 and is_equal_approx(at.y, ear.y)
		at = points.call_place(ear, points.caller("pt.bells", PointSounds.LOUD_REACH))
		flat = Vector2(at.x - ear.x, at.z - ear.z).length()
		louder = louder and flat >= 20.0 - 0.001 and flat <= 60.0 + 0.001
		at = points.call_place(ear, points.caller("pt.wolves", 1.0))
		flat = Vector2(at.x - ear.x, at.z - ear.z).length()
		fallen = fallen and flat >= 4.0 - 0.001 and flat <= 10.0 + 0.001
		var wait: float = points.wait_of("pt.bells")
		within = within and wait >= 2.0 and wait <= 5.0
	check(within, "a call sounds between its unit_size and half its max_distance, after its interval")
	check(louder, "a loud call carries twice as far")
	check(fallen, "a call that falls back to another file keeps the asked id's reach")
	root.add_child(points)
	points.set_process(false)
	points.callers = {"pt.wolves": points.caller("pt.wolves", 1.0)}
	points.call_round(ear)
	points.clock = 100.0
	points.call_round(ear)
	var playing: PointSounds.Voice = points.calls[0]
	check(playing.source != null and playing.source.id == "pt.wolves" and playing.path.begins_with(points.sounds.folder.path_join("points/bell_")),
		"the fallback gives the file, the asked id the reach")
	dispose(points)

func check_failed_calls() -> void:
	var points: PointSounds = made_points()
	root.add_child(points)
	points.set_process(false)
	points.sounds.folder = "res://absent-sounds-pack"
	points.callers = {"pt.bells": points.caller("pt.bells", 1.0), "pt.wolves": points.caller("pt.wolves", 1.0)}
	points.call_round(Vector3.ZERO)
	points.clock = 100.0
	points.call_round(Vector3.ZERO)
	check(points.engine.failed_ids.has("pt.bells") and points.engine.failed_ids.has("pt.wolves"),
		"both intermittent calls tried their recording")
	for voice: PointSounds.Voice in points.calls:
		check(voice.source == null and voice.ticket == null and voice.sound.is_empty(), "a missing call frees its place immediately")
	points.sounds.folder = SoundCatalogue.FILES
	points.clock = 200.0
	points.call_round(Vector3.ZERO)
	points.glide(0.1, Vector3.ZERO)
	for voice: PointSounds.Voice in points.calls:
		check(voice.player.stream != null, "both call slots can play again")
	dispose(points)

func check_bearings() -> void:
	var points := made_points()
	root.add_child(points)
	points.set_process(false)
	var map := made_up_catalogue({"1": {"exits": {"east": "2"}}, "2": {"cell": Vector3i(1, 0, 0), "exits": {"west": "1"}}})
	map.layout.take_grounds({"1": {}, "2": {}})
	var window := MapWindow.new()
	window.catalogue = map
	window.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(window)
	var key := RoomKey.of(map, "2", RoomKey.Purpose.PORTABLE)
	points.points[key] = [["pt.bells", "north", "loud"], ["pt.bells", "around", "normal"]]
	var ear := Vector3.UP * SoundEngine.HEAD
	var reached := RoomHearing.reached(map, "1", null)
	points.written(map, window, reached, ear)
	points.call_round(ear)
	points.clock += 100.0
	points.call_round(ear)
	points.glide(0.1, ear)
	var voice := points.calls[0]
	check(voice.source != null and voice.player.playing and voice.player.global_position.x > 0.0
		and voice.player.global_position.z < 0.0 and voice.source.scale == PointSounds.LOUD_REACH,
		"a bell north in the eastern room keeps both the source room and the named side")
	check(points.calls[1].source == null, "two descriptions of the same call schedule one voice")
	var at := voice.player.global_position
	points.glide(0.1, ear + Vector3.RIGHT)
	check(voice.player.global_position.is_equal_approx(at), "a bell stays in place as the listener moves")
	points.points[key] = [["pt.bells", "above", "normal"]]
	points.written(map, window, reached, ear)
	check(points.call_place(ear, points.callers["pt.bells"]).y > ear.y, "above has a vertical bearing")
	window.free()
	dispose(points)

func check_rooms() -> void:
	var map: MapCatalogue = made_map()
	var reached := RoomHearing.reached(map, "1", null)
	check(not reached.has("2"), "a room a storey up with no way there is not heard through the floor")
	check(reached.has("3"), "a room up a way is heard")
	check(not reached.has("4"), "a disconnected room on the same storey cannot be heard through the wall")
	check(not reached.has("5"), "a room a storey down with no way is not heard")
	check(not reached.has(""), "a mark with no room is not heard")
	var window := MapWindow.new()
	var view := MapRoomView.new()
	view.id = "3"
	var lamp := Node3D.new()
	view.add_child(lamp)
	var fall := Node3D.new()
	SoundMarks.mark(fall, SoundMarks.WATERFALL, "4")
	var loose := Node3D.new()
	check(window.room_of(lamp) == "3" and window.room_of(fall) == "4" and window.room_of(loose) == "",
		"a mark's room is the room view it is built under, or the room its drawer names")
	loose.free()
	view.free()
	fall.free()
	window.free()

func mark(engine: SoundEngine, group: StringName, at: Vector3, room: String = "1") -> Node3D:
	var node := Node3D.new()
	SoundMarks.mark(node, group, room)
	engine.add_child(node)
	node.global_position = at
	return node

func done(engine: SoundEngine) -> void:
	var window: MapWindow = engine.get_meta(&"window")
	engine.free()
	window.free()
	await settle()

func playing(engine: SoundEngine) -> Array[PointSounds.Voice]:
	var out: Array[PointSounds.Voice] = []
	for voice: PointSounds.Voice in engine.points.loops:
		if voice.player.stream != null:
			out.append(voice)
	return out

func check_marked() -> void:
	var engine := made_engine(false)
	var near: Node3D = mark(engine, SoundMarks.FIRE, Vector3(3.0, 0.0, 0.0))
	mark(engine, SoundMarks.FIRE, Vector3(-8.0, 0.0, 0.0))
	mark(engine, SoundMarks.TORCH, Vector3(0.0, 0.0, 9.0))
	mark(engine, SoundMarks.FIRE, Vector3(0.0, Grid.LEVEL_HEIGHT, 0.0), "2")
	mark(engine, SoundMarks.FIRE, Vector3(1.0, 0.0, 0.0)).visible = false
	engine.listener.global_position = Vector3.ZERO
	engine.points.tick(0.0)
	await await_until(func() -> bool:
		engine.points.tick(0.1)
		return not playing(engine).is_empty(), 10.0, "the fire's load")
	for count: int in 12:
		engine.points.tick(0.1)
	var voices: Array[PointSounds.Voice] = playing(engine)
	check(voices.size() == 1 and voices[0].sound == "pt.fire", "a fire and a torch falling back to fire are one voice")
	check(voices.size() == 1 and not voices[0].player.global_position.is_equal_approx(Vector3(0.0, Grid.LEVEL_HEIGHT, 0.0))
		and not voices[0].player.global_position.is_equal_approx(Vector3(1.0, 0.0, 0.0)),
		"a hearth a storey up with no way there and a hidden lamp are silent, though nearer")
	check(voices.size() == 1 and voices[0].player.global_position.is_equal_approx(near.global_position),
		"the marked node nearest the listener holds the sound at its place")
	check(voices.size() == 1 and voices[0].player.bus == SoundMix.AMBIENCE and voices[0].player.playing,
		"the sound plays on the Ambience bus: the ambience toggle silences it")
	check(voices.size() == 1 and is_equal_approx(voices[0].player.volume_db, linear_to_db(SoundMix.heard(3.0, 14.0, 3.0))),
		"the voice's volume is SoundMix's curve at its distance")
	engine.listener.global_position = Vector3(-7.0, 0.0, 0.0)
	engine.points.tick(RoomHearing.PICK_EVERY)
	for count: int in 6:
		engine.points.tick(0.1)
	voices = playing(engine)
	check(voices.size() == 1 and voices[0].player.global_position.is_equal_approx(Vector3(-8.0, 0.0, 0.0)),
		"walking on moves the sound to the fire now nearest")
	engine.listener.global_position = Vector3(200.0, 0.0, 0.0)
	engine.points.tick(RoomHearing.PICK_EVERY)
	for count: int in 20:
		engine.points.tick(0.1)
	check(playing(engine).is_empty(), "out of reach the sound fades out and stops")
	await done(engine)

func check_silent() -> void:
	var engine := made_engine(true)
	mark(engine, SoundMarks.FIRE, Vector3(1.0, 0.0, 0.0))
	for count: int in 10:
		engine.points.tick(0.2)
		await process_frame
	check(playing(engine).is_empty(), "a silent engine plays no room sound")
	await done(engine)
