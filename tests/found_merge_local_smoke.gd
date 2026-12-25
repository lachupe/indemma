# tier: fast
extends "res://tests/found_run_apart_smoke.gd"

## The rooms of the places a found run derives with `spaces` as the hand's lines.
func places_with(base: PackedStringArray, layer_path: String, spaces: Dictionary) -> Array:
	var layer: Dictionary = OverlaySchema.empty()
	layer["spaces"] = spaces
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(layer)) == OK, "the hand's lines are written")
	return places(tool_run(base, ["run", "--steps=1-4"]).rules)

func run() -> void:
	var dir: String = test_path("found_merge_local_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var map_path: String = dir + "/map.xml"
	var layer_path: String = dir + "/spaces.json"
	var found_path: String = dir + "/found.json"
	SeedMaps.write(map_path, hall_map())
	var base := PackedStringArray(["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path, "--layers=" + layer_path,
		"--dir=" + dir + "/work"])
	var whole: Array = places_with(base, layer_path, {})
	var errors: Array[String] = []
	var stored: Dictionary = FoundLayer.read(dir + "/work/found.next.json", errors)
	check(errors.is_empty(), "the found run's places are read: %s" % [errors])
	var place_id: String = ""
	for id: String in stored.get("spaces", {}):
		if (stored["spaces"][id]["rooms"] as Array).size() == 6:
			place_id = id
	check(not place_id.is_empty(), "the hall, its yard and its stable are one place of six rooms: %s" % [whole])
	if place_id.is_empty():
		end_test(1)
		return
	var rooms: Array = stored["spaces"][place_id]["rooms"]
	var hall: Array = rooms.filter(func(key: Variant) -> bool: return str(key).get_slice(":", 1) in ["30", "31", "32", "730", "731", "732"])
	check_eq(hall.size(), 3, "the hall's three rooms are found among the place's: %s" % [rooms])
	var street: String = str(rooms[0]).get_slice(":", 0) + (":74" if str(hall[0]).get_slice(":", 1).begins_with("7") else ":4")
	var split: Dictionary = stored.duplicate(true)
	split["spaces"][place_id]["rooms"] = hall
	for held: Dictionary in [stored, split]:
		var words: String = "found.json holds %d of its rooms" % (held["spaces"][place_id]["rooms"] as Array).size()
		check(FoundLayer.write(found_path, held) == OK, words)
		check_eq(places_with(base, layer_path, {place_id: {"add": [street]}}), whole,
			"a room a hand adds to the place leaves its pieces one place (%s)" % words)
		check_eq(places_with(base, layer_path, {"space:far": {"display": "instance"}, place_id: {"add": [street], "display": "instance"}}), whole,
			"nor does another space's line, whatever the order (%s)" % words)
	for line: Dictionary in [{"remove": [rooms[0]]}, {"state": "rejected"}]:
		check(places_with(base, layer_path, {place_id: line}) != whole, "a place a hand cut or turned down is kept apart: %s" % [line])
	end_test(1 if failed else 0)
