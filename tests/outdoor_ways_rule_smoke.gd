# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func room(id: String, terrain: String, position: Array, ways: Dictionary, door: String = "", flags: Array = []) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A plain place."], "sundeath": ["SUNDEATH" if terrain == "FIELD" else "NO_SUNDEATH"],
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
	catalogue.index_room(room("11", "TUNNEL", [-50, 0, 0], {"east": "12"}))
	catalogue.index_room(room("12", "FIELD", [-49, 0, 0], {"west": "11"}))
	var overlay := MapOverlay.new()
	bake_made_up(catalogue, overlay)
	var spaces: Dictionary = {}
	for at: Array in [["2", "1 west"], ["5", "6 west"], ["7", "8 west"], ["3", "4 west"]]:
		spaces["space:%s" % at[0]] = {"rooms": [at[0]], "front": at[1], "origin": "hand", "display": "instance"}
	LayoutSpaces.apply_spaces(catalogue.layout, SpaceFixture.section(spaces))
	check(catalogue.layout.frame_of("2") != catalogue.layout.frame_of("1") and catalogue.layout.frame_of("11") == catalogue.layout.frame_of("12"),
		"room 2 stands in a space of its own, room 11 beside its field")
	var lighting := MapLighting.new()
	root.add_child(lighting)
	await process_frame
	check(BakedRooms.deathtrap(catalogue, "8"), "room 8 is a deathtrap")
	check(BakedRooms.leads_outdoors(catalogue, "2", "east"), "a way into a room under the sky leads outdoors")
	check(not BakedRooms.leads_outdoors(catalogue, "3", "east"), "a way into a room under rock does not")
	check(not BakedRooms.leads_outdoors(catalogue, "7", "east"), "a way into a deathtrap does not")
	check(not BakedRooms.leads_outdoors(catalogue, "11", "east"), "a way into a room drawn beside this one asks for no sky")

	var doors: Dictionary[String, bool] = {"open": false}
	lighting.door_open = func(_id: String, _direction: String) -> bool: return doors["open"]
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
	weather.free()
	end_test(1 if failed else 0)

func settle_light(lighting: MapLighting) -> void:
	for step: int in range(20):
		lighting.advance(0.5)

func shows_sky(lighting: MapLighting) -> bool:
	var open_now: Dictionary = lighting.outdoor()
	for key: String in ["background", "zenith", "horizon"]:
		if not (lighting.current[key] as Color).is_equal_approx(open_now[key]):
			return false
	return true
