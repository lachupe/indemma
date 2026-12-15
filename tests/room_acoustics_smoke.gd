# tier: map
extends "res://tests/combat_smoke.gd"

func run() -> void:
	class_checks()
	stream_checks()
	table_checks()
	glide_checks()
	bus_checks()
	print("room acoustics smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func class_checks() -> void:
	check(RoomAcoustics.class_of("FIELD", BakedRooms.OPEN, "", 1) == RoomAcoustics.OPEN, "open land is dry")
	check(RoomAcoustics.class_of("FOREST", BakedRooms.OPEN, "", 1) == RoomAcoustics.FOREST, "a forest is soft")
	check(RoomAcoustics.class_of("MOUNTAINS", BakedRooms.OPEN, "", 1) == RoomAcoustics.GORGE, "mountains answer from afar")
	check(RoomAcoustics.class_of("CITY", BakedRooms.OPEN, "", 1) == RoomAcoustics.STREET, "a street slaps back")
	check(RoomAcoustics.class_of("INDOORS", BakedRooms.ROOFED, "house", 2) == RoomAcoustics.ROOM, "a small house is close")
	check(RoomAcoustics.class_of("INDOORS", BakedRooms.ROOFED, "house", RoomAcoustics.HALL_ROOMS) == RoomAcoustics.HALL,
		"a roofed space of many rooms is a hall")
	check(RoomAcoustics.class_of("CITY", BakedRooms.ROOFED, "", 1) == RoomAcoustics.ROOM, "a roof makes a room of any terrain")
	check(RoomAcoustics.class_of("TUNNEL", BakedRooms.OPEN, "", 1) == RoomAcoustics.CAVE, "a tunnel is a cave")
	check(RoomAcoustics.class_of("FIELD", BakedRooms.UNDERGROUND, "", 1) == RoomAcoustics.CAVE, "so is anything under rock")
	check(RoomAcoustics.class_of("INDOORS", BakedRooms.ROOFED, "cave", 9) == RoomAcoustics.CAVE, "and a cave space, however large")

func table_checks() -> void:
	var acoustics := RoomAcoustics.new(null)
	for kind: String in [RoomAcoustics.OPEN, RoomAcoustics.FOREST, RoomAcoustics.GORGE, RoomAcoustics.STREET, RoomAcoustics.ROOM,
			RoomAcoustics.HALL, RoomAcoustics.CAVE]:
		check(acoustics.classes.has(kind), "the class %s has its echo" % kind)
		var row: Dictionary[String, float] = acoustics.wanted(kind)
		check(row.size() == RoomAcoustics.FIELDS.size() and row["wet"] >= 0.0 and row["wet"] <= 0.5, "%s is whole and never drowns the sound" % kind)
	check(acoustics.wanted(RoomAcoustics.OPEN)["wet"] == 0.0, "open land has no echo at all")
	check(acoustics.wanted(RoomAcoustics.HALL)["wet"] > acoustics.wanted(RoomAcoustics.ROOM)["wet"], "a hall rings more than a room")
	check(acoustics.wanted(RoomAcoustics.CAVE)["damping"] > acoustics.wanted(RoomAcoustics.HALL)["damping"], "a cave is darker than a hall")
	acoustics.free()

func glide_checks() -> void:
	var from: Dictionary[String, float] = {"wet": 0.0}
	var to: Dictionary[String, float] = {"wet": 0.3}
	var part: Dictionary[String, float] = RoomAcoustics.glided(from, to, 0.5)
	check(part["wet"] > 0.0 and part["wet"] < 0.3, "the echo moves towards the new room's, never jumps: %.2f" % part["wet"])
	check(RoomAcoustics.glided(from, to, 5.0)["wet"] == 0.3, "and never past it")

func bus_checks() -> void:
	SoundEngine.make_buses()
	var reverb: AudioEffectReverb = RoomAcoustics.effect()
	check(reverb != null and RoomAcoustics.effect() == reverb, "the world bus has one reverb, made once")
	var count: int = 0
	for bus: StringName in [SoundMix.MUSIC, SoundMix.AMBIENCE, SoundMix.NOTIFY]:
		var index: int = AudioServer.get_bus_index(bus)
		for at: int in AudioServer.get_bus_effect_count(index):
			if AudioServer.get_bus_effect(index, at) is AudioEffectReverb:
				count += 1
	check(count == 0, "music, the beds and notices stay dry")
	var acoustics := RoomAcoustics.new(null)
	RoomAcoustics.set_on(reverb, acoustics.wanted(RoomAcoustics.HALL))
	check(is_equal_approx(reverb.wet, acoustics.wanted(RoomAcoustics.HALL)["wet"]) and reverb.dry == 1.0, "the dry sound stays whole")
	acoustics.free()

func stream_checks() -> void:
	var first := made_up_catalogue({"1": {}, "2": {}})
	var second := made_up_catalogue({"1": {}})
	BakedFixture.room_rows(first, {"1": {"sky": BakedRooms.ROOFED}, "2": {"sky": BakedRooms.UNDERGROUND}})
	BakedFixture.room_rows(second, {"1": {"sky": BakedRooms.OPEN}})
	var maps: Array[MapCatalogue] = [first]
	var ports := Contexts.new()
	ports.map.bind_ports(func() -> MapCatalogue: return maps[0], func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return null)
	var acoustics := RoomAcoustics.new(ports)
	ports.body_view.stand("1")
	ports.body_view.view("2")
	acoustics._process(RoomAcoustics.GLIDE)
	check(acoustics.sounding == RoomAcoustics.ROOM, "a roofed room has its echo before the view streams in")
	ports.body_view.set_peeking(true)
	acoustics._process(RoomAcoustics.GLIDE)
	check(acoustics.sounding == RoomAcoustics.CAVE, "the peeking listener hears the cave")
	ports.body_view.set_peeking(false)
	acoustics._process(RoomAcoustics.GLIDE)
	check(acoustics.sounding == RoomAcoustics.ROOM, "releasing peek restores the body's room")
	maps[0] = second
	acoustics._process(RoomAcoustics.GLIDE)
	check(acoustics.sounding == RoomAcoustics.OPEN, "replacing the map invalidates the same room id")
	BakedFixture.room_rows(second, {"1": {"sky": BakedRooms.UNDERGROUND}})
	acoustics._process(RoomAcoustics.GLIDE)
	check(acoustics.sounding == RoomAcoustics.CAVE, "replacing the baked rows refreshes the same room on the same map")
	acoustics.free()
