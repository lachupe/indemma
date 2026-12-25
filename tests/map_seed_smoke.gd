# tier: fast
extends "res://tests/test_support.gd"


const FIXTURE: String = "res://tests/fixtures/parity/map_seed"
const EXPECTED: String = "res://tests/fixtures/parity/map_seed.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

static func neutral(map: MapCatalogue) -> Dictionary:
	var ids: Array = map.room_table.ids()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	var rooms: Array = []
	for id: Variant in ids:
		var room: Dictionary = map.room_table.record(str(id))
		var exits: Array = []
		for direction: Variant in room["exits"]:
			var entry: Dictionary = room["exits"][direction]
			exits.append({"dir": direction, "to": entry["outgoing"], "flags": entry["flags"], "door_flags": entry["door_flags"],
				"door_name": entry["door_name"], "fields": entry["fields"]})
		var at: Array = room["map_position_enu"]
		rooms.append({"id": id, "key": map.stable_key(id), "server": room["server_id"], "name": room["name"], "x": at[0], "y": at[1],
			"z": at[2], "fields": room["fields"], "exits": exits})
	var markers: Array = []
	for mark: Dictionary in map.markers:
		var row: Dictionary = {"type": mark["type"], "class": mark["class"], "text": mark["text"], "angle": mark["angle"]}
		for end: String in ["at", "to"]:
			if mark.has(end):
				var cell: Vector3 = mark[end]
				row[end] = [cell.x, cell.y, cell.z]
		markers.append(row)
	return {"rooms": rooms, "markers": markers}

static func same_markers(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for k: int in range(got.size()):
		var a: Dictionary = got[k]
		var b: Dictionary = want[k]
		if a.keys().size() != b.keys().size():
			return false
		for key: String in b:
			if not a.has(key):
				return false
			if b[key] is Array:
				for n: int in range(3):
					if not is_equal_approx(float(a[key][n]), float(b[key][n])):
						return false
			elif str(a[key]) != str(b[key]) and not (b[key] is float and is_equal_approx(float(a[key]), float(b[key]))):
				return false
	return true

func run() -> void:
	var want: Dictionary = JsonFile.read(EXPECTED)
	for parallel: bool in [false, true]:
		var map := MapCatalogue.new()
		check(map.load_map(FIXTURE, Callable(), parallel), "The fixture seed reads: " + map.error)
		var got: Dictionary = neutral(map)
		check_eq(JSON.stringify(JSON.parse_string(JSON.stringify(got["rooms"])), "", true),
			JSON.stringify(want["rooms"], "", true), "The rooms and exits are the Python reader's (parallel %s)" % parallel)
		check(same_markers(got["markers"], want["markers"]), "The markers are the Python reader's (parallel %s): %s" % [parallel, got["markers"]])
		check(map.xml_version == "1.0.0" and map.source_hash.length() == 64, "The version is read and the seed hashed")
	var missing := MapCatalogue.new()
	check(not missing.load_map("res://tests/fixtures/parity/no_such_seed"), "A folder that is no seed fails: " + missing.error)
	print("Map seed smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
