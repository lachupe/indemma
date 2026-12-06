# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("point-sounds-smoke.cfg")

const SOUNDS: Dictionary = {
	"pt.fire": {"files": ["points/drips.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 14.0},
	"pt.torch": {"files": [], "loop": true, "emitter": "nearest", "fallback": "pt.fire", "unit_size": 3.0, "max_distance": 14.0},
	"pt.forge": {"files": ["points/forge.ogg"], "loop": true, "emitter": "nearest", "unit_size": 6.0, "max_distance": 36.0},
	"pt.a": {"files": ["a.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.b": {"files": ["b.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.c": {"files": ["c.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.d": {"files": ["d.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.e": {"files": ["e.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.f": {"files": ["f.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.g": {"files": ["g.ogg"], "loop": true, "emitter": "nearest", "unit_size": 3.0, "max_distance": 40.0},
	"pt.bells": {"files": ["points/bell_1.ogg", "points/bell_2.ogg"], "loop": false, "emitter": "calls",
		"unit_size": 10.0, "max_distance": 60.0, "interval_s": [2.0, 5.0]},
}

func run() -> void:
	check_place()
	check_choice()
	check_calls()
	await check_marked()
	await check_silent()
	end_test(0)

func made_engine(silent: bool) -> SoundEngine:
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return null, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return null)
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.silent = silent
	engine.points = PointSounds.new(engine, contexts, SoundCatalogue.new(SOUNDS.duplicate(true)), {"points": {}})
	engine.add_child(engine.points)
	engine.bind_contexts(contexts)
	root.add_child(engine)
	engine.set_process(false)
	engine.points.set_process(false)
	engine.beds.set_process(false)
	engine.music.set_process(false)
	return engine

func made_points() -> PointSounds:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	return PointSounds.new(engine, Contexts.new(), SoundCatalogue.new(SOUNDS.duplicate(true)), {"points": {}})

func check_place() -> void:
	var centre := Vector3(10.0, 1.6, 20.0)
	check(PointSounds.place_of(centre, "north").is_equal_approx(centre + Vector3(0.0, 0.0, -PointSounds.INSET)),
		"a sound the words put north sits towards -z")
	check(PointSounds.place_of(centre, "south").z > centre.z and PointSounds.place_of(centre, "east").x > centre.x
		and PointSounds.place_of(centre, "west").x < centre.x, "south is +z, east +x, west -x")
	check(PointSounds.place_of(centre, "above").y > centre.y and PointSounds.place_of(centre, "below").y < centre.y,
		"above is higher, below lower")
	check(PointSounds.place_of(centre, "around").is_equal_approx(centre), "a sound around the room sits at its middle")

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
	var torch: Array[PointSounds.Source] = [PointSounds.Source.new("pt.torch", Vector3(2.0, 0.0, 0.0))]
	var played: Array[PointSounds.Source] = points.chosen(torch, ear)
	check(played.size() == 1 and played[0].id == "pt.fire", "an id with no file plays its fallback")
	var many: Array[PointSounds.Source] = []
	var ids: Array[String] = ["pt.a", "pt.b", "pt.c", "pt.d", "pt.e", "pt.f", "pt.g"]
	for index: int in ids.size():
		many.append(PointSounds.Source.new(ids[index], Vector3(4.0 + 3.0 * index, 0.0, 0.0)))
	var kept: Array[PointSounds.Source] = points.chosen(many, ear)
	check(kept.size() == PointSounds.LOOPED and not kept.any(func(s: PointSounds.Source) -> bool: return s.id == "pt.g"),
		"a seventh id drops the quietest at the listener")
	var bells: Array[PointSounds.Source] = [PointSounds.Source.new("pt.bells", Vector3(2.0, 0.0, 0.0))]
	check(points.chosen(bells, ear).is_empty(), "a call is never a looped voice")
	points.engine.free()
	points.free()

func check_calls() -> void:
	var points: PointSounds = made_points()
	points.rng.seed = 531
	var ear := Vector3(5.0, 2.0, -3.0)
	var inside: bool = true
	for count: int in 50:
		var at: Vector3 = points.call_place(ear)
		var flat: float = Vector2(at.x - ear.x, at.z - ear.z).length()
		var wait: float = points.wait_of("pt.bells")
		inside = inside and flat >= PointSounds.CALL_NEAR - 0.001 and flat <= PointSounds.CALL_FAR + 0.001 \
			and is_equal_approx(at.y, ear.y) and wait >= 2.0 and wait <= 5.0
	check(inside, "a call sounds 6 to 14 round the listener, after its interval")
	points.engine.free()
	points.free()

func mark(engine: SoundEngine, group: StringName, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.add_to_group(group)
	engine.add_child(node)
	node.global_position = at
	return node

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
	engine.listener.global_position = Vector3.ZERO
	engine.points.tick(0.0)
	await await_until(func() -> bool:
		engine.points.tick(0.1)
		return not playing(engine).is_empty(), 10.0, "the fire's load")
	for count: int in 12:
		engine.points.tick(0.1)
	var voices: Array[PointSounds.Voice] = playing(engine)
	check(voices.size() == 1 and voices[0].id == "pt.fire", "a fire and a torch falling back to fire are one voice")
	check(voices.size() == 1 and voices[0].player.global_position.is_equal_approx(near.global_position),
		"the marked node nearest the listener holds the sound at its place")
	check(voices.size() == 1 and voices[0].player.bus == SoundMix.AMBIENCE and voices[0].player.playing,
		"the sound plays on the Ambience bus: the ambience toggle silences it")
	engine.listener.global_position = Vector3(-7.0, 0.0, 0.0)
	engine.points.tick(PointSounds.PICK_EVERY)
	for count: int in 6:
		engine.points.tick(0.1)
	voices = playing(engine)
	check(voices.size() == 1 and voices[0].player.global_position.is_equal_approx(Vector3(-8.0, 0.0, 0.0)),
		"walking on moves the sound to the fire now nearest")
	engine.listener.global_position = Vector3(200.0, 0.0, 0.0)
	engine.points.tick(PointSounds.PICK_EVERY)
	for count: int in 20:
		engine.points.tick(0.1)
	check(playing(engine).is_empty(), "out of reach the sound fades out and stops")
	engine.queue_free()
	await settle()

func check_silent() -> void:
	var engine := made_engine(true)
	mark(engine, SoundMarks.FIRE, Vector3(1.0, 0.0, 0.0))
	for count: int in 10:
		engine.points.tick(0.2)
		await process_frame
	check(playing(engine).is_empty(), "a silent engine plays no room sound")
	engine.queue_free()
	await settle()
