# tier: fast
extends "res://tests/test_support.gd"

const Shell = preload("res://tests/tile_store_smoke.gd")

const OVER_CUT := Vector3(1.5, 0.0, 0.5)
const BESIDE_CUT := Vector3(1.5, 0.0, 1.8)

var failed: bool = false

func run() -> void:
	var path: String = test_path("open_floor.bin")
	Shell.write(path, Shell.shell_file(ramp_tile(), Shell.fields_of(7, 3, 3)))
	var file: TileStore = TileStore.read(path)
	var storeys: Dictionary = file.frames["space:a"]["storeys"]
	file.frames["space:a"]["secrets"] = {"7:down": {"storey": 0, "rect": [0.0, 0.0, 4.0, 1.0], "block": storeys["0"]["0,0"], "other": "8"}}
	var map: MapCatalogue = cave_map()
	map.set_meta(&"cave_shells", file)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var view := MapRoomView.new()
	view.id = "7"
	root.add_child(view)
	RoomBuild.begin(view, map, null)
	check(CaveRoomField.of(view) != null, "the room has its cave field")
	check(policy.way_unknown(map, "7", "down"), "the way down is not found")
	var unfound: float = DrawnGround.in_room(view, OVER_CUT)
	check(is_zero_approx(unfound), "while the way is not found the floor over its cut is whole (%s)" % unfound)
	policy.learn("7", "down")
	var found: float = DrawnGround.in_room(view, OVER_CUT)
	check(absf(found + 1.5) < 0.05, "once the way is found the height over its cut is the ramp's (%s)" % found)
	var beside: float = DrawnGround.in_room(view, BESIDE_CUT)
	check(is_zero_approx(beside), "beside the cut the height is the floor's (%s)" % beside)
	view.queue_free()
	end_test(1 if failed else 0)

func ramp_tile() -> PackedByteArray:
	var out: PackedByteArray = Shell.batch(4, [0, 1, 2, 0, 2, 3] as Array[int], 0)
	var planes: int = 9 + TileStore.BATCH_HEAD
	var corners: Array[Vector3i] = [Vector3i(0, 256, 0), Vector3i(256, 0, 0), Vector3i(256, 0, 64), Vector3i(0, 256, 64)]
	var before := Vector3i.ZERO
	for k: int in range(corners.size()):
		var step: Vector3i = corners[k] - before
		before = corners[k]
		for axis: int in range(3):
			out[planes + 4 * axis * 2 + k] = step[axis] & 0xFF
			out[planes + 4 * (axis * 2 + 1) + k] = (step[axis] >> 8) & 0xFF
	out.encode_s32(planes - 12, 0)
	out.encode_s32(planes - 8, -256)
	out.encode_s32(planes - 4, 0)
	return out

func cave_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "7", "server_id": "", "name": "Room 7", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["TUNNEL"], "description": [""]},
		"exits": {"down": {"flags": ["DOOR", "EXIT"], "outgoing": ["8"], "door_name": "", "door_flags": ["HIDDEN"], "fields": {}}}})
	BakedFixture.edge_rows(map, {"exit_doors": {"7:down": {"secret": true, "seamless": false, "delayed": false, "label": ""}}})
	return map
