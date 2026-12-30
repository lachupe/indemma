# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func room(id: String, terrain: String, position: Array, ways: Dictionary, door: String = "", flags: Array = []) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "" if "DEATHTRAP" in flags else "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["" if "DEATHTRAP" in flags else "A plain place."], "sundeath": ["SUNDEATH" if terrain == "FIELD" else "NO_SUNDEATH"],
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
	catalogue.index_room(room("7", "TUNNEL", [-30, 0, 0], {"east": "8"}))
	catalogue.index_room(room("8", "FIELD", [-29, 0, 0], {"west": "7"}, "", ["DEATHTRAP"]))
	catalogue.index_room(room("9", "CAVERN", [-40, 0, 0], {"east": "10"}))
	catalogue.index_room(room("10", "FIELD", [-39, 0, 0], {"west": "9"}))
	catalogue.index_room(room("11", "TUNNEL", [-50, 0, 0], {"east": "12"}))
	catalogue.index_room(room("12", "FIELD", [-49, 0, 0], {"west": "11"}))
	var overlay := MapOverlay.new()
	bake_made_up(catalogue, overlay)
	var spaces: Dictionary = {}
	for at: Array in [["2", "1 west"], ["9", "10 west"], ["7", "8 west"], ["3", "4 west"]]:
		spaces["space:%s" % at[0]] = {"rooms": [at[0]], "front": at[1], "origin": "hand", "display": "instance"}
	LayoutSpaces.apply_spaces(catalogue.layout, SpaceFixture.section(spaces))
	check(catalogue.layout.frame_of("2") != catalogue.layout.frame_of("1") and catalogue.layout.frame_of("11") == catalogue.layout.frame_of("12"),
		"room 2 stands in a space of its own, room 11 beside its field")
	var lighting := MapLighting.new()
	root.add_child(lighting)
	await process_frame
	lighting.first_person = true
	check(BakedRooms.sky(catalogue, "2") == BakedRooms.UNDERGROUND and BakedRooms.look_sky(catalogue, "1") == BakedRooms.OPEN,
		"a tunnel leads to a field")
	lighting.enter(catalogue, overlay, "3", true)
	var deep_sky: Color = lighting.current["background"]
	check(not lighting.outside_seen, "under rock the outside is not seen")

	lighting.enter(catalogue, overlay, "2", true)
	check(shows_sky(lighting), "at a way out the sky is the sky outside, unmixed: %s of %s" % [lighting.current["horizon"], lighting.outdoor()["horizon"]])
	check(lighting.outside_seen, "and the outside is seen")
	var below: Color = lighting.current["background"]
	var backdrop: Color = lighting.outdoor()["background"]
	var horizon: Color = lighting.outdoor()["horizon"]
	check(below.get_luminance() > backdrop.get_luminance() and below.get_luminance() < horizon.get_luminance(),
		"and below the horizon the sky follows the light outside: %s between %s and %s" % [below, backdrop, horizon])
	check(is_zero_approx(lighting.environment.fog_sky_affect), "and no fog is painted over the sky")
	check(is_equal_approx(float(lighting.current["ambient"]), float(MapLighting.through_mouth(lighting.outdoor(), lighting.mouth)["ambient"])),
		"and the rock is lit as it was")

	lighting.enter(catalogue, overlay, "9", true)
	check(lighting.mouth > 0.0, "a cave beside a field has a mouth")
	check(shows_sky(lighting), "at a cave's mouth the sky is not mixed with the rock: %s of %s" % [lighting.current["horizon"], lighting.outdoor()["horizon"]])

	lighting.enter(catalogue, overlay, "7", true)
	check(not shows_sky(lighting), "a deathtrap leaves the sky as a mouth has it")

	lighting.enter(catalogue, overlay, "11", true)
	check(shows_sky(lighting), "beside a field drawn right there the sky is not mixed with the rock: %s of %s" % [lighting.current["horizon"], lighting.outdoor()["horizon"]])

	lighting.first_person = false
	for at: String in ["2", "9"]:
		lighting.enter(catalogue, overlay, at, true)
		for key: String in ["background", "zenith", "horizon", "fog_color"]:
			check((lighting.current[key] as Color).is_equal_approx(CaveLight.BACKDROP), "from above the dark stands round the rock of room %s, %s: %s" % [at, key, lighting.current[key]])

	end_test(1 if failed else 0)

func shows_sky(lighting: MapLighting) -> bool:
	var open_now: Dictionary = lighting.outdoor()
	for key: String in ["zenith", "horizon"]:
		if not (lighting.current[key] as Color).is_equal_approx(open_now[key]):
			return false
	return true
