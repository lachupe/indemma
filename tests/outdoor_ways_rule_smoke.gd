# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func room(id: String, terrain: String, position: Array, ways: Dictionary, door: String = "", flags: Array = []) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "" if "DEATHTRAP" in flags else "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["" if "DEATHTRAP" in flags else "A plain place."], "sundeath": ["SUNDEATH" if terrain in ["FIELD", "UNDERWATER"] else "NO_SUNDEATH"],
			"loadflag": flags},
		"exits": {}}
	for direction: String in ways:
		var shut: bool = direction == door
		entry["exits"][direction] = {"flags": ["EXIT", "DOOR"] if shut else ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [ways[direction]]}
	return entry

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "FIELD", [0, 0, 0], {"west": "2"}))
	catalogue.index_room(room("2", "TUNNEL", [-1, 0, 0], {"east": "1"}))
	catalogue.index_room(room("3", "TUNNEL", [-10, 0, 0], {"east": "4"}))
	catalogue.index_room(room("4", "TUNNEL", [-9, 0, 0], {"west": "3"}))
	catalogue.index_room(room("5", "TUNNEL", [-20, 0, 0], {"east": "6"}, "east"))
	catalogue.index_room(room("6", "FIELD", [-19, 0, 0], {"west": "5"}, "west"))
	catalogue.index_room(room("7", "TUNNEL", [-30, 0, 0], {"east": "8"}))
	catalogue.index_room(room("8", "FIELD", [-29, 0, 0], {"west": "7"}, "", ["DEATHTRAP"]))
	catalogue.index_room(room("13", "TUNNEL", [-60, 0, 0], {"up": "14"}))
	catalogue.index_room(room("14", "FIELD", [-60, 0, 1], {"down": "13"}))
	catalogue.index_room(room("15", "TUNNEL", [-70, 0, 1], {"down": "16"}))
	catalogue.index_room(room("16", "FIELD", [-70, 0, 0], {"up": "15"}))
	catalogue.index_room(room("17", "TUNNEL", [-80, 0, 0], {"east": "18"}))
	catalogue.index_room(room("18", "INDOORS", [-79, 0, 0], {"west": "17"}))
	catalogue.index_room(room("11", "TUNNEL", [-50, 0, 0], {"east": "12"}))
	catalogue.index_room(room("12", "FIELD", [-49, 0, 0], {"west": "11"}))
	catalogue.index_room(room("22", "TUNNEL", [-110, 0, 0], {"east": "23", "west": "24"}))
	catalogue.index_room(room("23", "FIELD", [-109, 0, 0], {"west": "22"}))
	catalogue.index_room(room("24", "TUNNEL", [-111, 0, 0], {"east": "22"}))
	catalogue.index_room(room("27", "TUNNEL", [0, 1, 0], {}))
	catalogue.index_room(room("28", "TUNNEL", [-120, 0, 0], {"east": "30", "west": "29"}))
	catalogue.index_room(room("29", "TUNNEL", [-124, 0, 0], {"east": "28"}))
	catalogue.index_room(room("30", "FIELD", [-119, 0, 0], {"west": "28"}))
	catalogue.index_room(room("31", "CAVERN", [-130, 0, 0], {"east": "32"}))
	catalogue.index_room(room("32", "FIELD", [-129, 0, 0], {"west": "31"}))
	catalogue.index_room(room("33", "TUNNEL", [-140, 0, 0], {"east": "34"}))
	catalogue.index_room(room("34", "FIELD", [-139, 0, 0], {"west": "33"}))
	catalogue.index_room(room("35", "TUNNEL", [-150, 0, 0], {"east": "36"}))
	catalogue.index_room(room("36", "UNDERWATER", [-149, 0, 0], {"west": "35"}))
	catalogue.index_room(room("37", "TUNNEL", [-160, 0, 0], {"east": "38"}))
	catalogue.index_room(room("38", "FIELD", [-156, 0, 0], {"west": "37"}))
	catalogue.index_room(room("41", "TUNNEL", [-180, 0, 0], {"east": "42"}))
	catalogue.index_room(room("42", "FIELD", [-176, 0, 0], {"west": "41"}))
	catalogue.index_room(room("43", "TUNNEL", [-179, 0, 0], {}))
	var shaft: Dictionary = room("44", "TUNNEL", [-240, 0, 0], {})
	shaft["server_id"] = str(ChimneyLevels.LEVELS[0]["room"])
	catalogue.index_room(shaft)
	catalogue.index_room(room("45", "TUNNEL", [-235, 0, 0], {"east": "46"}))
	catalogue.index_room(room("46", "FIELD", [-234, 0, 0], {"west": "45"}))
	catalogue.index_room(room("47", "TUNNEL", [-210, 0, 0], {"east": "48"}))
	catalogue.index_room(room("48", "FIELD", [-209, 0, 0], {"west": "47"}))
	catalogue.index_room(room("39", "TUNNEL", [-170, 0, 0], {"east": "40"}, "east"))
	catalogue.index_room(room("40", "FIELD", [-169, 0, 0], {"west": "39"}, "west"))
	catalogue.index_room(room("19", "TUNNEL", [-90, 0, 0], {}))
	catalogue.index_room(room("20", "FIELD", [-89, 0, 0], {}))
	catalogue.room_table.set_exit("19", "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["20"]})
	catalogue.room_table.set_exit("20", "west", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["19"]})
	catalogue.index_room(room("21", "TUNNEL", [-100, 0, 0], {}))
	catalogue.index_room(room("51", "CAVERN", [-260, 0, 0], {"east": "52"}))
	catalogue.index_room(room("52", "FIELD", [-259, 0, 0], {"west": "51"}))
	catalogue.index_room(room("53", "CAVERN", [-279, 0, 0], {"west": "55", "east": "54"}))
	catalogue.index_room(room("54", "FIELD", [-278, 0, 0], {"west": "53"}))
	catalogue.index_room(room("55", "CAVERN", [-280, 0, 0], {"east": "53"}))
	catalogue.index_room(room("56", "CAVERN", [-299, 0, 0], {"west": "58", "east": "57"}))
	catalogue.index_room(room("57", "UNDERWATER", [-298, 0, 0], {"west": "56"}))
	catalogue.index_room(room("58", "CAVERN", [-300, 0, 0], {"east": "56"}))
	catalogue.index_room(room("59", "CAVERN", [-320, 0, 0], {"east": "60"}, "east"))
	catalogue.index_room(room("60", "CAVERN", [-319, 0, 0], {"west": "59", "east": "61"}, "west"))
	catalogue.index_room(room("61", "FIELD", [-318, 0, 0], {"west": "60"}))
	catalogue.index_room(room("62", "CAVERN", [-340, 0, 0], {"east": "63"}))
	catalogue.index_room(room("63", "CAVERN", [-339, 0, 0], {"west": "62", "north": "65"}, "north"))
	catalogue.index_room(room("65", "FIELD", [-339, 1, 0], {"south": "63"}, "south"))
	catalogue.index_room(room("66", "CAVERN", [-360, 0, 0], {"east": "67"}))
	catalogue.index_room(room("67", "CAVERN", [-359, 0, 0], {"west": "66"}))
	catalogue.index_room(room("69", "FIELD", [-359, 1, 0], {}))
	catalogue.room_table.set_exit("67", "north", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["69"]})
	catalogue.room_table.set_exit("69", "south", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["67"]})
	catalogue.index_room(room("71", "CAVERN", [-380, 0, 0], {"east": "72", "west": "73"}))
	catalogue.index_room(room("72", "FIELD", [-379, 0, 0], {"west": "71"}))
	catalogue.index_room(room("73", "CAVERN", [-381, 0, 0], {"east": "71"}))
	var overlay := MapOverlay.new()
	bake_made_up(catalogue, overlay)
	var spaces: Dictionary = {}
	for at: Array in [["13", "14 down"], ["19", "20 west"], ["21", "1 north"], ["22", "23 west"], ["15", "16 up"], ["17", "18 west"], ["5", "6 west"], ["7", "8 west"], ["3", "4 west"], ["35", "36 west"]]:
		spaces["space:%s" % at[0]] = {"rooms": [at[0]], "front": at[1], "origin": "hand", "display": "instance"}
	spaces["space:73"] = {"rooms": ["73"], "front": "71 west", "origin": "hand", "display": "instance", "icon": "cave"}
	spaces["space:2"] = {"rooms": ["2", "27"], "front": "1 west", "origin": "hand", "display": "instance"}
	spaces["space:28"] = {"rooms": ["28", "29"], "front": "30 west", "origin": "hand", "display": "instance"}
	spaces["space:44"] = {"rooms": ["44", "45", "47"], "front": "46 west", "origin": "hand", "display": "instance"}
	spaces["space:51"] = {"rooms": ["51"], "front": "52 west", "origin": "hand", "display": "instance"}
	spaces["space:53"] = {"rooms": ["53", "55"], "front": "54 west", "origin": "hand", "display": "instance"}
	spaces["space:56"] = {"rooms": ["56", "58"], "front": "57 west", "origin": "hand", "display": "instance"}
	spaces["space:62"] = {"rooms": ["62", "63"], "front": "65 south", "origin": "hand", "display": "instance"}
	spaces["space:66"] = {"rooms": ["66", "67"], "front": "69 south", "origin": "hand", "display": "instance"}
	spaces["space:33"] = {"rooms": ["33"], "front": "34 west", "origin": "hand", "display": "instance", "below": "shown"}
	LayoutSpaces.apply_spaces(catalogue.layout, SpaceFixture.section(spaces))
	check(catalogue.layout.frame_of("2") != catalogue.layout.frame_of("1") and catalogue.layout.frame_of("11") == catalogue.layout.frame_of("12"),
		"room 2 stands in a space of its own, room 11 beside its field")
	var lighting := MapLighting.new()
	lighting.closed_behind = MapRoomView.closed_behind
	root.add_child(lighting)
	await process_frame
	lighting.frame(40.0, -1.0, true)
	check(BakedRooms.deathtrap(catalogue, "8"), "room 8 is a deathtrap")
	check(OutdoorWays.leads_outdoors(catalogue, "2", "east"), "a way into a room under the sky leads outdoors")
	check(not OutdoorWays.leads_outdoors(catalogue, "3", "east"), "a way into a room under rock does not")
	check(not OutdoorWays.leads_outdoors(catalogue, "7", "east"), "a way into a deathtrap does not")
	check(BakedRooms.look_sky(catalogue, "36") == BakedRooms.OPEN and not OutdoorWays.leads_outdoors(catalogue, "35", "east"),
		"nor a way into a room under water")
	check(not MapRoomView.dark_behind(catalogue, "2", Grid.SIDES.find("east"), "", Grid.LEVEL_HEIGHT),
		"a doorway that shows the outside has no dark behind it")
	for blind: String in ["35", "17", "3", "22", "33"]:
		check(MapRoomView.dark_behind(catalogue, blind, Grid.SIDES.find("east"), "", Grid.LEVEL_HEIGHT),
			"room %s stays dark: water, roof, rock, a drop or a room that keeps its own sky" % blind)
	check(MapRoomView.dark_behind(catalogue, "1", Grid.SIDES.find("west"), "2", Grid.LEVEL_HEIGHT),
		"under the open sky too, a way into a room of another space has the dark behind it")
	check(not MapRoomView.dark_behind(catalogue, "2", Grid.SIDES.find("east"), "1", Grid.LEVEL_HEIGHT)
		and not MapRoomView.dark_behind(catalogue, "11", Grid.SIDES.find("east"), "12", Grid.LEVEL_HEIGHT),
		"a way into open land that is drawn has none")
	for word: String in ["inlay", "rockdoor"]:
		check(not stands_recess(catalogue, "2", word), "a door in the rock (%s) that shows the outside stands no dark behind its leaves" % word)
		for dark: String in ["1", "3", "22"]:
			check(stands_recess(catalogue, dark, word), "room %s's door in the rock (%s) keeps the dark behind its leaves" % [dark, word])
	check(OutdoorWays.leads_outdoors(catalogue, "11", "east"), "a way into a room drawn open beside this one leads outdoors")
	lighting.enter(catalogue, overlay, "11", true)
	check(shows_sky(lighting), "and the sky stands there unmixed with rock")
	check(lighting.sun.light_energy > 0.0, "and the sun lights that land")
	lighting.enter(catalogue, overlay, "3", true)
	check(is_zero_approx(lighting.sun.light_energy), "no sun shines under rock away from the land")
	check(OutdoorWays.leads_outdoors(catalogue, "37", "east"), "a way into open land drawn elsewhere in the same space leads outdoors")
	check(not OutdoorWays.leads_outdoors(catalogue, "41", "east"), "but not where a room under rock stands across the opening")

	check(BakedRooms.look_sky(catalogue, "18") == BakedRooms.ROOFED and not OutdoorWays.leads_outdoors(catalogue, "17", "east"),
		"a way into a roofed room does not lead outdoors")
	check(not OutdoorWays.leads_outdoors(catalogue, "15", "down"), "a way down shows no sky below the floor")
	lighting.enter(catalogue, overlay, "13", true)
	check(shows_sky(lighting) and not lighting.outside_seen and lighting.open_sides().is_empty(),
		"an opening upwards shows the sky and lights no plain")

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	lighting.enter(catalogue, overlay, "21", true)
	var walled: Dictionary = lighting.current.duplicate()
	lighting.enter(catalogue, overlay, "19", true)
	check(WayRecords.side_concealed(catalogue, "19", "east") and not OutdoorWays.leads_outdoors(catalogue, "19", "east"),
		"an unfound hidden way does not lead outdoors")
	check(not lighting.way_out and not lighting.outside_seen and lighting.open_sides().is_empty(), "no sky, plain or rain stands behind it")
	for key: String in ["background", "zenith", "horizon", "fog_color", "ambient", "fog", "exposure"]:
		check(lighting.current[key] == walled[key], "an unfound hidden way looks as a room with no way there: " + key)
	policy.configure(catalogue, {}, false)
	check(OutdoorWays.leads_outdoors(catalogue, "19", "east"), "and once known it leads outdoors")
	var rows := WayRecords.sides(catalogue)
	var as_read := rows.duplicate()
	for pair: Array in WayRecords.sides_of(catalogue, "19"):
		var row := (rows[str(pair[0])] as Dictionary).duplicate(true)
		for face: Dictionary in row["faces"].values():
			face["secret"] = true
			face["covered"] = face["room"] == "19"
		rows[str(pair[0])] = row
	policy.configure(catalogue, {}, true)
	policy.visit("20")
	check(not WayRecords.side_concealed(catalogue, "19", "east") and not OutdoorWays.leads_outdoors(catalogue, "19", "east"),
		"a way seen only from the other side does not lead outdoors from the room it is covered in")
	lighting.enter(catalogue, overlay, "19", true)
	check(not lighting.way_out and not lighting.outside_seen and lighting.open_sides().is_empty(), "no sky, plain or rain stands behind that cover")
	for key: String in ["background", "zenith", "horizon", "fog_color", "ambient", "fog", "exposure"]:
		check(lighting.current[key] == walled[key], "and it looks as a room with no way there: " + key)
	policy.learn("19", "east")
	check(OutdoorWays.leads_outdoors(catalogue, "19", "east"), "and found, it leads outdoors")
	rows.merge(as_read, true)
	policy.configure(catalogue, {}, false)

	lighting.enter(catalogue, overlay, "22", true)
	check(OutdoorWays.leads_outdoors(catalogue, "22", "east") and not lighting.way_out and lighting.open_sides().is_empty(),
		"a room whose sky would also show behind a way deeper into the rock keeps its own sky")
	check(MapRoomView.dark_behind(catalogue, "22", Grid.SIDES.find("east"), "", Grid.LEVEL_HEIGHT), "and the dark behind its way out")
	check(not MapRoomView.closed_behind(catalogue, "22", "west", "24"), "nothing is drawn behind that way deeper into the rock")
	var asked: Array[String] = []
	lighting.closed_behind = func(_map: MapCatalogue, id: String, direction: String, far: String) -> bool:
		asked.append("%s %s %s" % [id, direction, far])
		return true
	lighting.enter(catalogue, overlay, "22", true)
	check(asked.has("22 west 24") and not asked.has("22 east 23"), "whoever draws the sides is asked about the way deeper in: %s" % [asked])
	check(shows_sky(lighting) and lighting.open_sides() == PackedInt32Array([Grid.SIDES.find("east")]),
		"where dark or rock stands behind the way deeper in, the way out shows the sky")
	check(OutdoorWays.shows_outside(catalogue, "22", "east", lighting.closed_behind) and not OutdoorWays.shows_outside(catalogue, "22", "west", lighting.closed_behind),
		"and it shows at that way alone")
	check(MapRoomView.dark_behind(catalogue, "22", Grid.SIDES.find("west"), "24", Grid.LEVEL_HEIGHT), "while the way deeper in asks for the dark")
	lighting.enter(catalogue, overlay, "33", true)
	check(lighting.over_void and not lighting.way_out, "over a drop the sky stays away whatever stands behind the ways")
	lighting.enter(catalogue, overlay, "35", true)
	check(not lighting.way_out, "and so it does at a way into water")
	lighting.closed_behind = MapRoomView.closed_behind

	lighting.enter(catalogue, overlay, "28", true)
	check(catalogue.layout.frame_of("28") == catalogue.layout.frame_of("29") and not lighting.way_out,
		"a way to a room drawn apart in the same space keeps the room's own sky")

	lighting.enter(catalogue, overlay, "33", true)
	check(lighting.over_void and not lighting.way_out, "over a drop the view shows, the room keeps its own sky")

	lighting.enter(catalogue, overlay, "45", true)
	check(lighting.over_void and OutdoorWays.leads_outdoors(catalogue, "45", "east") and not lighting.way_out,
		"a way out near the open shaft keeps the shaft's dark")
	lighting.enter(catalogue, overlay, "47", true)
	check(lighting.over_void and shows_sky(lighting), "far down the same storey, where the shaft is out of sight, the way out shows the sky")

	var seats_path: String = catalogue.bake_folder.path_join(BakeFolder.MOUTH_SEATS)
	for word: String in ["none", "knob"]:
		var seats_file := FileAccess.open(seats_path, FileAccess.WRITE)
		seats_file.store_string(JSON.stringify({"drawn": {"71:west": {"drawn": word}}}))
		seats_file.close()
		BakedFixture.twin(seats_path)
		WorldPack.forget()
		check(OutdoorWays.shows_outside(catalogue, "71", "east", MapRoomView.closed_behind) == (word != "none"),
			"a cave mouth standing on the way deeper in holds its own dark, so the way out shows the sky; with no mouth drawn it does not (%s)" % word)
	lighting.enter(catalogue, overlay, "71", true)
	check(shows_sky(lighting) and not OutdoorWays.shows_outside(catalogue, "71", "west", MapRoomView.closed_behind),
		"and the sky stands there unmixed, never at the mouth itself")

	var doors: Dictionary[String, bool] = {"open": false}
	lighting.door_open = func(id: String, _direction: String) -> bool: return doors["open"] and id == lighting.room
	lighting.enter(catalogue, overlay, "3", true)
	var deep_sky: Color = lighting.current["background"]
	lighting.enter(catalogue, overlay, "5", true)
	check((lighting.current["background"] as Color).is_equal_approx(deep_sky), "a shut door shows no sky")
	doors["open"] = true
	settle_light(lighting)
	check(shows_sky(lighting), "an open door shows the sky outside")
	doors["open"] = false
	settle_light(lighting)
	check((lighting.current["background"] as Color).is_equal_approx(deep_sky), "and shut again, none")

	lighting.enter(catalogue, overlay, "39", true)
	check((lighting.current["background"] as Color).is_equal_approx(deep_sky) and is_zero_approx(lighting.sun.light_energy),
		"a shut door to the land beside shows no sky and lets in no sun")
	doors["open"] = true
	settle_light(lighting)
	check(shows_sky(lighting) and is_zero_approx(lighting.mouth) and lighting.sun.light_energy > 0.0,
		"and open, the sky and the sun outside, though the room has no mouth")
	doors["open"] = false

	check_behind_a_mouth(lighting, catalogue, overlay, doors)

	check_from_above(lighting, catalogue, overlay)

	var weather := WeatherState.new()
	weather.known = true
	weather.sky = "rain"
	weather.exposed = false
	lighting.bind(null, weather)
	lighting.enter(catalogue, overlay, "3", true)
	check(is_zero_approx(lighting.weather_presence()), "no rain is seen under rock")
	lighting.enter(catalogue, overlay, "2", true)
	check(lighting.weather_presence() > 0.0, "at a way out the rain outside is seen")
	var east: int = Grid.SIDES.find("east")
	check(lighting.open_sides() == PackedInt32Array([east]), "it falls on the side of the way out")
	var inside: int = 0
	for point: Vector3 in WeatherView.beyond_points(Basis.IDENTITY, lighting.open_sides()):
		if point.x <= Grid.SIZE * 0.5:
			inside += 1
	check(inside == 0, "and no drop of it falls inside the room: %d" % inside)
	check(not lighting.covered.is_empty(), "the rooms around a way out are known")
	var over_rooms: int = 0
	for point: Vector3 in WeatherView.beyond_points(Basis.IDENTITY, lighting.open_sides(), lighting.covered):
		for box: AABB in lighting.covered:
			if WeatherView.over(box, point):
				over_rooms += 1
	check(over_rooms == 0, "and no drop falls over another room: %d" % over_rooms)
	var unfiltered: int = 0
	for point: Vector3 in WeatherView.beyond_points(Basis.IDENTITY, lighting.open_sides()):
		for box: AABB in lighting.covered:
			if WeatherView.over(box, point):
				unfiltered += 1
	check(unfiltered > 0, "where the other rooms stand, drops would fall on them")
	weather.exposed = true
	lighting.enter(catalogue, overlay, "13", true)
	check(is_zero_approx(lighting.weather_presence()), "under an opening upwards no rain falls around the character")
	lighting.enter(catalogue, overlay, "31", true)
	check(lighting.mouth > 0.0 and lighting.open_sides() == PackedInt32Array([east]) and lighting.weather_presence() > 0.0,
		"at a mouth beside the land the rain falls on the land's side")
	var on_the_land: int = 0
	for point: Vector3 in WeatherView.beyond_points(Basis.IDENTITY, lighting.open_sides(), lighting.covered):
		if absf(point.x - Grid.SIZE) < Grid.SIZE * 0.5 and absf(point.z) < Grid.SIZE * 0.5:
			on_the_land += 1
	check(on_the_land > 0, "and on the open room drawn beside it")
	var view := WeatherView.new()
	root.add_child(view)
	await process_frame
	for side: int in range(4):
		for blizzard: bool in [false, true]:
			view.drive_snow(blizzard)
			view.fall_beyond(Transform3D.IDENTITY, PackedInt32Array([side]))
			view.drive_snow(blizzard)
			for falling: CPUParticles3D in [view.rain, view.snow]:
				check(strays_into_room(falling) == 0, "no flight of %s reaches into the room, side %d, blizzard %s" % [falling.name, side, blizzard])
	view.free()
	weather.free()
	end_test(1 if failed else 0)

func check_from_above(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.frame(40.0, -1.0, false)
	lighting.enter(catalogue, overlay, "3", true)
	lighting.apply()
	var walled: Dictionary = lighting.current.duplicate()
	var walled_fog: float = lighting.environment.fog_sky_affect
	for id: String in ["2", "51", "55"]:
		lighting.enter(catalogue, overlay, id, true)
		lighting.apply()
		for key: String in ["background", "zenith", "horizon", "fog_color", "mist"]:
			check(lighting.current[key] == walled[key], "from above, room %s with a way out has round its rock what a cave without one has: %s" % [id, key])
		check(is_equal_approx(lighting.environment.fog_sky_affect, walled_fog), "from above, room %s's haze lies over its sky as in a cave without a way out" % id)
	lighting.enter(catalogue, overlay, "2", true)
	lighting.frame(40.0, -1.0, true)
	lighting.advance(0.05)
	check(lighting.current["horizon"] != walled["horizon"] and not shows_sky(lighting), "stepping into first person the sky comes in, not at once")
	settle_light(lighting)
	check(shows_sky(lighting), "and in first person the way out shows the sky")

func check_behind_a_mouth(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, doors: Dictionary[String, bool]) -> void:
	lighting.enter(catalogue, overlay, "3", true)
	var black: Color = lighting.current["background"]
	lighting.enter(catalogue, overlay, "53", true)
	check(shows_sky(lighting), "a mouth beside the land shows the sky")
	var at_the_mouth: Dictionary = dome_sky(lighting)
	check(float(at_the_mouth["presence"]) > 0.9, "and the dome stands there: %s" % [at_the_mouth["presence"]])
	lighting.enter(catalogue, overlay, "58", true)
	check(lighting.mouth > 0.0 and not lighting.way_out and dome_sky(lighting) != at_the_mouth
		and not (lighting.current["background"] as Color).is_equal_approx(black),
		"behind a mouth that shows no sky the room keeps its dim light and is not black")
	var dim: Dictionary = room_light(lighting)
	lighting.enter(catalogue, overlay, "55", true)
	check(lighting.mouth > 0.0 and lighting.open_sides().is_empty(), "one room behind it has the mouth's light and no way out of its own")
	check(dome_sky(lighting) == at_the_mouth, "through the neighbour's mouth is the sky of the mouth: %s, at the mouth %s" % [dome_sky(lighting), at_the_mouth])
	var lit: Dictionary = room_light(lighting)
	for key: String in dim:
		check(lit[key] == dim[key], "and nothing else of the room changes: %s is %s, without the way out %s" % [key, lit[key], dim[key]])
	lighting.enter(catalogue, overlay, "53")
	lighting.advance(0.2)
	check(dome_sky(lighting) == at_the_mouth, "walking to the mouth the sky does not dim on the way")
	lighting.enter(catalogue, overlay, "55")
	lighting.advance(0.2)
	check(dome_sky(lighting) == at_the_mouth, "nor walking back")
	lighting.enter(catalogue, overlay, "59", true)
	check(lighting.mouth > 0.0 and float(dome_sky(lighting)["presence"]) == 0.0, "no sky shows through a shut door to the mouth")
	doors["open"] = true
	settle_light(lighting)
	check(dome_sky(lighting) == at_the_mouth, "and through the open door it does")
	doors["open"] = false
	settle_light(lighting)
	check(float(dome_sky(lighting)["presence"]) == 0.0, "and shut again, not")
	doors["open"] = true
	lighting.enter(catalogue, overlay, "62", true)
	check(MapLighting.ways_beyond(catalogue, "62", lighting.closed_behind).size() == 1
		and float(dome_sky(lighting)["presence"]) == 0.0,
		"a door on the neighbour's way out is never known open from here, so no sky shows through it")
	doors["open"] = false

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	policy.visit("66")
	policy.visit("67")
	check(OutdoorWays.stands_beside(catalogue, "66", "east", "67"), "the room further on is drawn")
	check(MapLighting.ways_beyond(catalogue, "66", lighting.closed_behind).is_empty(), "a hidden way one room further is no way out from here")
	lighting.enter(catalogue, overlay, "66", true)
	check(float(dome_sky(lighting)["presence"]) == 0.0, "and shows no sky")
	policy.learn("67", "north")
	check(MapLighting.ways_beyond(catalogue, "66", lighting.closed_behind).size() == 1, "while the same way, once found, is one")
	policy.configure(catalogue, {}, false)

func dome_sky(lighting: MapLighting) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["zenith_color", "horizon_color", "ground_color", "presence", "haze"]:
		out[key] = lighting.dome.values[key]
	return out

func room_light(lighting: MapLighting) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["exposure", "tint", "mist", "ambient", "ambient_color", "fog", "fog_color", "background", "zenith", "horizon"]:
		out[key] = lighting.current[key]
	lighting.flash = 1.0
	lighting.apply()
	out["flash on the sun"] = lighting.sun.light_energy
	out["flash on the fill"] = lighting.environment.ambient_light_energy
	out["flash behind"] = lighting.environment.background_color
	lighting.flash = 0.0
	lighting.apply()
	return out

func stands_recess(catalogue: MapCatalogue, id: String, word: String) -> bool:
	var view := MapRoomView.new()
	view.id = id
	root.add_child(view)
	var holder := Node3D.new()
	view.add_child(holder)
	var hung: bool = WayLooks.build(view, holder, Grid.SIDES.find("east"), {"kind": word}, word, "rock", Vector2(2.7, 3.4), "", false, catalogue)
	check(hung and holder.find_child("InlaySlab", true, false) != null, "room %s's door in the rock (%s) is built" % [id, word])
	var stands: bool = holder.find_child("InlayRecess", true, false) != null
	view.free()
	return stands

func strays_into_room(falling: CPUParticles3D) -> int:
	var life: float = falling.lifetime
	var sideways := Vector2(falling.direction.x, falling.direction.z) / falling.direction.length()
	var drift: Vector2 = sideways * falling.initial_velocity_max * life + Vector2(falling.gravity.x, falling.gravity.z) * 0.5 * life * life
	var reach: float = sin(deg_to_rad(falling.spread)) * falling.initial_velocity_max * life
	var strays: int = 0
	for point: Vector3 in falling.emission_points:
		var start := Vector2(point.x + falling.position.x, point.z + falling.position.z)
		for part: int in range(11):
			var at: Vector2 = start + drift * (part / 10.0)
			if maxf(absf(at.x), absf(at.y)) < Grid.SIZE * 0.5 + reach - 1.0:
				strays += 1
				break
	return strays

func settle_light(lighting: MapLighting) -> void:
	for step: int in range(20):
		lighting.advance(0.5)

func shows_sky(lighting: MapLighting) -> bool:
	var open_now: Dictionary = lighting.outdoor()
	for key: String in ["zenith", "horizon"]:
		if not (lighting.current[key] as Color).is_equal_approx(open_now[key]):
			return false
	return true
