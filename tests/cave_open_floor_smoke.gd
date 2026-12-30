# tier: fast
extends "res://tests/test_support.gd"

const Shell = preload("res://tests/tile_store_smoke.gd")

const OVER_CUT := Vector3(1.5, 0.0, 0.5)
const BESIDE_CUT := Vector3(1.5, 0.0, 1.8)
const OVER_LADDER := Vector3(2.5, 0.0, 0.5)

var failed: bool = false
var map: MapCatalogue
var file: TileStore

func run() -> void:
	var path: String = test_path("open_floor.bin")
	Shell.write(path, Shell.shell_file(ramp_tile(), Shell.fields_of(7, 3, 3)))
	file = TileStore.read(path)
	map = cave_map()
	map.set_meta(&"cave_shells", file)
	cut_keyed_from_the_upper_room()
	cut_keyed_from_the_lower_room()
	joint_decided_by_each_way()
	land_open_under_each_known_way()
	end_test(1 if failed else 0)

func cut_keyed_from_the_upper_room() -> void:
	var view: MapRoomView = build({"7:down": cut("8", 0.0, 4.0)})
	check(CaveRoomField.of(view) != null, "the room has its cave field")
	var unfound: float = DrawnGround.in_room(view, OVER_CUT)
	check(is_zero_approx(unfound), "while the way is not found the floor over its cut is whole (%s)" % unfound)
	DiscoveryPolicy.of(map).learn("7", "down")
	var found: float = DrawnGround.in_room(view, OVER_CUT)
	check(absf(found + 1.5) < 0.05, "once the way is found the height over its cut is the ramp's (%s)" % found)
	var beside: float = DrawnGround.in_room(view, BESIDE_CUT)
	check(is_zero_approx(beside), "beside the cut the height is the floor's (%s)" % beside)
	view.queue_free()

func cut_keyed_from_the_lower_room() -> void:
	var view: MapRoomView = build({"8:up": cut("7", 0.0, 4.0)})
	var window := MapWindow.new()
	window.views["7"] = view
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return null, func() -> MapWindow: return window)
	var walker := Walker.new(contexts)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.ground = GroundField.new(map, null, {"7": view})
	occupants.ground_view = view
	var figure := EntityView.new()
	occupants.add_child(figure)
	figure.position = OVER_CUT
	occupants.views[1] = figure
	occupants.settle_heights()
	check(is_zero_approx(figure.position.y), "a figure stands on the whole floor while the way is not found (%s)" % figure.position.y)
	var raised := Vector3(0.0, 0.7, 0.0)
	check(walker.on_drawn_ground(OVER_CUT + raised, "7").is_equal_approx(OVER_CUT + raised), "the walker keeps its height over an unfound cut")
	DiscoveryPolicy.of(map).learn("8", "up")
	var found: float = DrawnGround.in_room(view, OVER_CUT)
	check(absf(found + 1.5) < 0.05, "a cut keyed from the lower room opens in the upper room's floor (%s)" % found)
	occupants.settle_heights()
	check(absf(figure.position.y + 1.5) < 0.05, "a figure already there is stood again when the way is found (%s)" % figure.position.y)
	var over: float = walker.on_drawn_ground(OVER_CUT, "7").y
	check(absf(over + 1.5) < 0.05, "the walker over the cut stands on the ramp (%s)" % over)
	var beside: float = walker.on_drawn_ground(BESIDE_CUT + raised, "7").y
	check(absf(beside - 0.7) < 0.001, "the walker beside the cut keeps its height (%s)" % beside)
	var left: float = walker.on_drawn_ground(BESIDE_CUT - raised, "7").y
	check(is_zero_approx(left), "the walker leaving the cut is back on the room's level (%s)" % left)
	occupants.free()
	window.free()
	view.queue_free()

func joint_decided_by_each_way() -> void:
	var joint: Dictionary = cut("", 0.0, 4.0)
	joint["ways"] = ["8:up", "9:up"]
	var view: MapRoomView = build({"8:up": cut("7", 0.0, 2.0), "9:up": cut("7", 2.0, 4.0), "8:up+9:up": joint})
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.learn("9", "up")
	var ladder: float = DrawnGround.in_room(view, OVER_LADDER)
	check(is_zero_approx(ladder), "a found ladder keeps the closed floor's height (%s)" % ladder)
	var unfound: float = DrawnGround.in_room(view, OVER_CUT)
	check(is_zero_approx(unfound), "the other way of the joint stays whole until it is found (%s)" % unfound)
	policy.learn("8", "up")
	var found: float = DrawnGround.in_room(view, OVER_CUT)
	check(absf(found + 1.5) < 0.05, "the walked way of a joint opens its cut (%s)" % found)
	var still: float = DrawnGround.in_room(view, OVER_LADDER)
	check(is_zero_approx(still), "the joint does not open the ladder's part (%s)" % still)
	view.queue_free()

func land_open_under_each_known_way() -> void:
	map = land_map()
	var origin := Vector3i(2, 1, 0)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	for way: String in ["7:down", "8:up"]:
		hide_ways({way: cut("8" if way == "7:down" else "7", 0.0, 4.0)})
		policy.visited["7"] = true
		var unfound: Array[Rect2] = LandHoles.room_well(map, "7", 0, origin)
		check(unfound.is_empty(), "the land under the whole floor gives nothing away while %s is not found (%s)" % [way, unfound])
		policy.learn(way.get_slice(":", 0), way.get_slice(":", 1))
		var found: Array[Rect2] = LandHoles.room_well(map, "7", 0, origin)
		var open := Rect2(-2.0 * Grid.SIZE, Grid.SIZE, 4.0, 1.0)
		check(found.size() == 1 and found[0].is_equal_approx(open), "once %s is found no land lies in the floor's cut (%s, cut %s)" % [way, found, open])
	file.frames["space:a"]["secrets"] = {}
	policy.configure(map, {}, false)
	check(LandHoles.room_well(map, "7", 0, origin).is_empty(), "a way out of the shell that was never hidden leaves the land whole")
	file.frame_of["8"] = "space:a"
	var plain: Array[Rect2] = LandHoles.room_well(map, "7", 0, Vector3i.ZERO)
	var course: Rect2 = Rect2(1.0, 2.0, 3.0, 0.0).grow(LandHoles.PASSAGE_HALF)
	check(plain.size() == 1 and plain[0].is_equal_approx(course), "a way that was never hidden opens the land as wide as the shell's passage along its course (%s, course %s)" % [plain, course])

func land_map() -> MapCatalogue:
	var out: MapCatalogue = cave_map()
	out.set_meta(&"cave_shells", file)
	out.layout.take_grounds({"7": {"f": 0.0}})
	BakedFixture.room_rows(out, {"7": {"exits": {"down": {"visible": true, "target": "8"}}}})
	var profile := PackedVector3Array([Vector3(1.0, 0.0, 2.0), Vector3(4.0, -3.0, 2.0)])
	var down: Dictionary = {"at": [4.0, 4.0], "room_name": "Room 7", "place": JSON.from_native({"facing_way": "arrow", "ground_way": {"piece": "steps", "profile": profile}})}
	WayRecords.of(out).rooms["7"] = {"down": down}
	out.set_meta(WayRecords.OURS, true)
	return out

func build(secrets: Dictionary) -> MapRoomView:
	hide_ways(secrets)
	var view := MapRoomView.new()
	view.id = "7"
	root.add_child(view)
	RoomBuild.begin(view, map, null)
	return view

func hide_ways(secrets: Dictionary) -> void:
	file.frames["space:a"]["secrets"] = secrets
	DiscoveryPolicy.of(map).configure(map, {}, true)
	for way: String in secrets:
		if not (secrets[way] as Dictionary).has("ways"):
			check(DiscoveryPolicy.of(map).way_unknown(map, way.get_slice(":", 0), way.get_slice(":", 1)), "%s is not found" % way)

func cut(other: String, from: float, to: float) -> Dictionary:
	var storeys: Dictionary = file.frames["space:a"]["storeys"]
	return {"storey": 0, "rect": [from, 0.0, to, 1.0], "block": storeys["0"]["0,0"], "other": other}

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
	var out := MapCatalogue.new()
	add_room(out, "7", [0, 0, 0], "down", "8")
	add_room(out, "8", [0, 0, -1], "up", "7")
	add_room(out, "9", [1, 0, -1], "up", "7")
	var hidden: Dictionary = {"secret": true, "seamless": false, "delayed": false, "label": ""}
	BakedFixture.edge_rows(out, {"exit_doors": {"7:down": hidden, "8:up": hidden, "9:up": hidden}})
	var records := WayRecords.new()
	records.rooms = {"7": {"down": way_record("steps")}, "8": {"up": way_record("steps")}, "9": {"up": way_record("ladder")}}
	out.set_meta(WayRecords.HELD, records)
	return out

func add_room(out: MapCatalogue, id: String, cell: Array[int], direction: String, target: String) -> void:
	out.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": ["TUNNEL"], "description": [""]},
		"exits": {direction: {"flags": ["DOOR", "EXIT"], "outgoing": [target], "door_name": "", "door_flags": ["HIDDEN"], "fields": {}}}})

func way_record(piece: String) -> Dictionary:
	return {"at": [4.0, 4.0], "place": JSON.from_native({"ground_way": {"piece": piece}})}
