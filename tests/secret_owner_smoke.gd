# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = str(exits[direction]).begins_with("*")
		built[direction] = {"flags": ["DOOR", "EXIT"] if hidden else ["EXIT"], "outgoing": [str(exits[direction]).trim_prefix("*")],
			"door_name": "", "door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["FIELD"]}, "exits": built})

func made_up() -> MapCatalogue:
	var map := MapCatalogue.new()
	add(map, "1", Vector3i(0, 0, 0), {"east": "*2", "down": "*3"})
	add(map, "2", Vector3i(1, 0, 0), {"west": "*1"})
	add(map, "3", Vector3i(0, 0, -1), {"up": "1"})
	var secret := {"secret": true, "seamless": false, "delayed": false, "label": ""}
	BakedFixture.edge_rows(map, {"exit_doors": {"1:east": secret, "2:west": secret, "1:down": secret}})
	var row: Dictionary = {"key": "1:east|2:west", "kind": "door", "states": ["open", "closed"], "leaf": {"kind": "slab", "hinge": "a"},
		"faces": {"a": {"room": "1", "dir": "east", "secret": true, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}},
			"b": {"room": "2", "dir": "west", "secret": true, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}}}}
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {"1:east|2:west": row}
	map.set_meta(&"way_records", file)
	return map

func run() -> void:
	var map: MapCatalogue = made_up()
	var row: Dictionary = WayRecords.side_row(map, "1", "east")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	for on: bool in [true, false]:
		policy.configure(map, {}, on)
		var mode: String = "Discovery %s" % ("on" if on else "off")
		check(policy.way_unknown(map, "1", "east") == on and policy.way_unknown(map, "2", "west") == on and policy.way_unknown(map, "1", "down") == on,
			"%s: a secret not found is unknown only with Discovery on; the cartographer knows every secret" % mode)
		check(policy.row_known(row) != on and policy.secret_known(map, "1", "east") != on, "%s: the leaf and the labels give the same answer" % mode)
		check(policy.known_targets(map, "1", "east").is_empty() == on, "%s: the exit's far room is told by the same answer" % mode)
		check(map.known_outgoing("1", "east").is_empty() == on and map.room_table.outgoing("1", "east") == ["2"],
			"%s: the exit's written rooms are told by the same answer, the map itself keeps them" % mode)
		policy.learn("2", "west")
		check(not policy.way_unknown(map, "1", "east") and policy.row_known(row) and policy.secret_known(map, "1", "east"),
			"%s: found from the room beyond, the way is known from both rooms, to labels and leaf alike" % mode)
		check("2" in policy.known_targets(map, "1", "east") and policy.way_unknown(map, "1", "down") == on,
			"%s: the find is that way's alone; the hidden way down stays as it was" % mode)
		policy.configure(map, {"exits": {"1": {"down": {"found": "search"}}}}, on)
		check(policy.secret_known(map, "1", "down") and policy.way_unknown(map, "1", "east") == on,
			"%s: a new session reads the finds back from the profile's knowledge, and only those" % mode)
	print("secret_owner_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
