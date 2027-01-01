# tier: fast
extends "res://tests/test_support.gd"

# The way records (FIX.795): an end written by the way bake (WayRecords.encode()) reads back as the place the rules made, whatever it holds
# (a way over the ground's plan with its points, a deck ladder's reach, the way's words), its plain fields winning (the bake's Python stages
# move `at` there: a way seated in the cave's hollow); and the game reads only them: with the rules' mode off, RoomLayout.placed_ways() is
# the records.

var failed: bool = false

func run() -> void:
	var anchor: Dictionary = {"at": [1.25, -2.5, 0.4], "facing": 270.0, "size": [1.8, 5.0], "way": "stairs", "placed_by": "described",
		"way_origin": "words", "way_door": false, "reach": 3.4, "ground_route": PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 2, 3)]),
		"ground_way": {"piece": "steps", "a": Vector3(1, 2, 3), "profile": PackedVector3Array([Vector3(4, 5, 6)])}}
	var record: Dictionary = WayRecords.encode("down", anchor)
	check(record["at"] == [1.25, -2.5, 0.4] and is_equal_approx(float(record["facing"]), 270.0) and record["way"] == "stairs"
		and record["placed_by"] == "described" and bool(record["ground"]), "The plain fields: %s" % [record.keys()])
	var text: String = JSON.stringify(record)
	var back: Dictionary = WayRecords.decode(JSON.parse_string(text), "down")
	check(back["ground_route"] is PackedVector3Array and (back["ground_route"] as PackedVector3Array)[1] == Vector3(1, 2, 3),
		"A way over the ground's points come back as points")
	check((back["ground_way"] as Dictionary)["a"] == Vector3(1, 2, 3) and is_equal_approx(float(back["reach"]), 3.4) and back["way_origin"] == "words",
		"The rest of the place comes back as it was")
	var moved: Dictionary = JSON.parse_string(text)
	moved["at"] = [2.0, -1.0, 0.4]
	var seated: Dictionary = WayRecords.decode(moved, "down")
	check(seated["at"] == [2.0, -1.0, 0.4], "The record's own spot wins over the anchor's: %s" % [seated["at"]])
	moved["shell_cut"] = true
	check(WayShape.shell_cut(WayRecords.decode(moved, "down")) and not WayShape.shell_cut(back), "The cave shell's cut is read off the record")
	mouth_checks(anchor)
	ground_mouth_checks()
	stretched_ground_checks()
	check(not WayRules.rules_on(), "The game reads the records: the rules' mode is a bake step's alone")
	var made_up := MapCatalogue.new()
	check(not WayRules.records_apply(made_up), "A catalogue of made-up rooms is no map the bake saw: the rules stand its ways")
	made_up.set_meta(WayRecords.LAID_MAP, true)
	check(not WayRules.records_apply(made_up), "Laid out by the pipeline but not the map the records were baked from: still the rules'")
	front_stairs_read_checks()
	deck_ladder_checks()
	stood_flight_checks()
	arrow_down_checks()
	mirrored_mouth_checks(anchor)
	own_gate_by_exit_checks()
	own_arm_checks()
	end_test(1 if failed else 0)


func front_stairs_read_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}},
		"2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}}})
	var overlay := MapOverlay.new()
	var record: Dictionary = WayRecords.encode("up", {"at": [1.5, -2.25], "facing": 90.0, "way": "ladder", "placed_by": "described"})
	record["room_name"] = "Room 1"
	record["far"] = "2"
	record["keep_spot"] = true
	map.set_meta(FrontStairsRead.HELD, {"1": {"up": record}, "2": {"down": record.merged({"room_name": "Another room"}, true)}})
	check(not FrontStairsRead.holds(map, "1"), "A catalogue not laid out as the game lays it reads no front stairs")
	map.set_meta(WayRecords.LAID_MAP, true)
	check(FrontStairsRead.holds(map, "1"), "A room of the file is held")
	check(not FrontStairsRead.holds(map, "2"), "A room whose name is not the file's is not")
	var ends: Dictionary = FrontStairsRead.ends(map, "1", [])
	check((ends.get("up", {}) as Dictionary).get("at", []) == [1.5, -2.25] and str((ends["up"] as Dictionary).get("way", "")) == "ladder",
		"FrontStairsRead.ends() decodes a held room's front stair: %s" % [ends])
	var placed: Dictionary = RoomLayout.placed_ways(map, overlay, "1")
	check((placed.get("up", {}) as Dictionary).get("at", []) == [1.5, -2.25] and str((placed["up"] as Dictionary).get("way", "")) == "ladder",
		"placed_ways() answers a held room from the file: %s" % [placed])
	var places: Dictionary = RoomLayout.resolve(map, overlay, "1", ["up"])
	check((places.get("exit:up", {}) as Dictionary).get("at", []) == [1.5, -2.25], "The room's place for its way up is the file's")
	var below: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2", "down": "3"}},
		"2": {"cell": Vector3i(0, 0, 1), "exits": {"down": "1"}}, "3": {"cell": Vector3i(0, 0, -1), "exits": {"up": "1"}}})
	below.set_meta(FrontStairsRead.HELD, {"1": {"up": record}})
	below.set_meta(WayRecords.LAID_MAP, true)
	var both: Dictionary = RoomLayout.placed_ways(below, overlay, "1")
	check((both.get("up", {}) as Dictionary).get("at", []) == [1.5, -2.25] and both.has("down"),
		"A held room's front way is the file's and its other way the rules': %s" % [both])

class UpDoorOpen extends Node:
	func key_of(_catalogue: MapCatalogue, id: String) -> String:
		return id
	func is_open(key: String, direction: String) -> bool:
		return key == "1" and direction == "up"

func stood_flight_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}},
		"2": {"cell": Vector3i(-1, 0, 1), "exits": {"down": "1"}}})
	var row := {"states": ["open", "closed"], "faces": {
		"a": {"room": "1", "dir": "west", "stands": "up", "secret": true, "covered": true},
		"b": {"room": "2", "dir": "east", "stands": "down", "secret": true, "covered": true}}}
	var held := WayRecords.new()
	held.side_rows = {"1:west|2:east": row}
	map.set_meta(WayRecords.HELD, held)
	check(WayRecords.stood(map, "1", "up") and WayRecords.stood(map, "2", "down") and not WayRecords.stood(map, "1", "west"),
		"A side face that stands for an exit up or down is that exit's")
	check(RoomExits.leaf_replaces_hatch(map, "1", "up") and not RoomExits.leaf_replaces_hatch(map, "2", "down"),
		"The leaf replaces the hatch of the room below; the room above keeps its own look")
	check(WayRecords.side_row(map, "1", "west") == row and WayRecords.side_row(map, "1", "up") == row, "The row is read by its side and by its exit")
	var policy := DiscoveryPolicy.of(map)
	policy.enabled = true
	var way := WayObject.new()
	way.row = row
	way.face = "a"
	way.follow(map, null, policy)
	check(not way.is_found() and not policy.way_found(map, "1", "west") and not policy.way_found(map, "2", "down"),
		"A secret flight's leaf is hidden until its exit is found")
	check(KnownWays.secret_of(map, "1", "up") and KnownWays.secret_of(map, "2", "down")
		and policy.way_unknown(map, "1", "up") and policy.way_unknown(map, "2", "down"),
		"The exits up and down behind the leaf stay secret until found")
	var west: int = BakedEdges.SIDE_DIRS.find("west")
	var east: int = BakedEdges.SIDE_DIRS.find("east")
	check(policy.side_unknown(map, "1", west, []) and policy.side_unknown(map, "2", east, []),
		"The wall the leaf stands in is whole from both rooms until found")
	policy.learn("1", "up")
	check(way.is_found() and policy.way_found(map, "1", "west") and policy.way_found(map, "2", "down"),
		"Finding the exit up shows the leaf from both rooms")
	check(KnownWays.secret_of(map, "1", "up") and not policy.way_unknown(map, "1", "up") and way.exit_direction() == "up",
		"Found, the exit up is still a secret one, and the leaf answers for it")
	check(not policy.side_unknown(map, "1", west, []) and not policy.side_unknown(map, "2", east, []),
		"Found, the wall shows its door from both rooms")
	var doors := UpDoorOpen.new()
	way.follow(map, doors, policy)
	check(way.is_open(), "The leaf opens with the exit's door, not the side's")
	doors.free()
	way.free()

func arrow_down_checks() -> void:
	var record: Dictionary = WayRecords.encode("down", {"at": [1.0, -1.0, 0.0], "facing": 90.0, "size": [1.6, 2.0], "way": "stairs",
		"placed_by": "described", "facing_way": "arrow", "in_passage": "north"})
	check(record.has("opening_off") and record.has(WayRecords.ARRIVE_OFF), "An arrow down with an opening records where its traveller arrives: %s" % [record.keys()])
	check(str(record.get("in_passage", "")) == "north", "The record says the passage its end stands in: %s" % [record.keys()])

func mirrored_mouth_checks(anchor: Dictionary) -> void:
	var mirrored: Dictionary = anchor.duplicate(true)
	mirrored.erase("ground_way")
	mirrored[WayShape.BACK] = [-1.0, -1.0]
	var back: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(WayRecords.encode("up", mirrored))), "up")
	check(WayShape.mouth(back).distance_to(WayShape.mouth(mirrored)) < 0.02,
		"A mirrored end reads back with its mouth where it was: %s vs %s" % [WayShape.mouth(back), WayShape.mouth(mirrored)])

func own_gate_by_exit_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}},
		"2": {"cell": Vector3i(-1, 0, 1), "exits": {"down": "1"}}})
	var held := WayRecords.new()
	held.side_rows = {"1:west|2:east": {"states": ["open", "closed"], "leaf": {"hung": {"stands": {"a": {}}}},
		"faces": {"a": {"room": "1", "dir": "west", "stands": "up"}, "b": {"room": "2", "dir": "east", "stands": "down"}}}}
	map.set_meta(WayRecords.HELD, held)
	check(WayRecords.side_hangs_own_gate(map, "1", "west") and WayRecords.side_hangs_own_gate(map, "1", "up"),
		"A gate of its own is found by its side and by the exit it stands for")
	check(not WayRecords.side_hangs_own_gate(map, "2", "down"), "The face without the gate hangs none")

func own_arm_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"north": "2"}},
		"2": {"cell": Vector3i(0, 1, 0), "exits": {"south": "1"}}})
	var arms: Array[Dictionary] = []
	for said: Array in [[3.0, false], [1.0, true], [5.0, false]]:
		arms.append({"dir": "north", "arm": {"offset": said[0], "own": said[1]}, "course": {"from": "1", "to": "2", "dir": "north"}, "leaving": true})
	BakedFixture.room_rows(map, {"1": {"path_arms": arms}})
	var road: Dictionary = KnownWays.roads(map, "1", WayKnowledge.new()).get("north", {})
	check(is_equal_approx(float(road.get("offset", 0.0)), 1.0), "The room's own path sets the offset, whichever arm is listed first: %s" % [road])

func mouth_checks(anchor: Dictionary) -> void:
	for direction: String in ["up", "down"]:
		var plain: Dictionary = anchor.duplicate(true)
		plain.erase("ground_way")
		var made: Vector3 = WayShape.mouth(plain)
		var record: Dictionary = WayRecords.encode(direction, plain)
		var back: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(record)), direction)
		check(WayShape.mouth(back).distance_to(made) < 0.02, "%s: the record's arrow point is the way's own mouth: %s vs %s" % [direction, WayShape.mouth(back), made])
		var shifted: Dictionary = JSON.parse_string(JSON.stringify(record))
		shifted["arrow_off"] = [float(record["arrow_off"][0]) + 1.0, float(record["arrow_off"][1])]
		var moved: Vector3 = WayShape.in_room(direction, WayRecords.decode(shifted, direction), WayShape.mouth(WayRecords.decode(shifted, direction)))
		var was: Vector3 = WayShape.in_room(direction, back, WayShape.mouth(back))
		check(is_equal_approx(moved.x - was.x, 1.0) and absf(moved.z - was.z) < 0.02,
			"%s: an arrow the bake moved one unit east stands one unit east of where it was: %s" % [direction, moved - was])

func ground_mouth_checks() -> void:
	var route := PackedVector3Array([Vector3(-5, 4, 0), Vector3(2.5, 0, 0)])
	for case: Array in [["up", 270.0, 2.5, 0.0, route, 1.0], ["down", 90.0, -5.0, 4.0, route, -1.0]]:
		var direction: String = case[0]
		var record: Dictionary = WayRecords.encode(direction, {"at": [case[2], 0.0, case[3]], "facing": case[1], "size": [1.6, 2.0], "way": "stairs",
			"placed_by": "ground", "ground_way": {"piece": "steps"}, "ground_route": case[4]})
		var back: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(record)), direction)
		for local: Vector3 in [WayShape.mouth(back), WayShape.arrive(back)]:
			var spot: Vector3 = WayShape.in_room(direction, back, local)
			check((spot.x - float(case[2])) * float(case[5]) > 1.0 and absf(spot.z) < 0.02,
				"%s: a traveller of a way over the ground arrives past its end, not on the way: %s" % [direction, spot])


func stretched_ground_checks() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"up": "2"}},
		"2": {"cell": Vector3i(3, 0, 1), "exits": {"down": "1"}}})
	var dims := Vector3(2.0, 1.0, 4.0)
	map.layout.rects.sizes["1"] = Vector2(dims.x, dims.z)
	var low := Vector3(4.0, 0.0, -8.0)
	var high := Vector3(-2.0, 2.0, -2.0)
	var record: Dictionary = WayRecords.encode("up", {"at": [low.x / dims.x, -low.z / dims.z, 0.0], "facing": 45.0, "size": [1.6, 2.0],
		"way": "stairs", "placed_by": "ground", "ground_way": {"piece": "steps"}, "ground_route": PackedVector3Array([high / dims, low / dims])})
	var read: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(record)), "up")
	var end: Dictionary = RoomAnchors.sized(map.layout, map, "1", {"up": read})["up"]
	var onward: Vector3 = (low - high) * Vector3(1.0, 0.0, 1.0)
	var out: Vector3 = (WayShape.in_room("up", end, WayShape.mouth(end)) - WayShape.point(end)) * dims
	check(out.length() > 0.5 and out.normalized().dot(onward.normalized()) > 0.99,
		"A stretched room's traveller arrives on past the drawn stair's foot: %s along %s" % [out, onward])
	var faced: Vector3 = WayShape.turned("up", end) * WayShape.climb_facing(end, "up") * dims
	check(faced.normalized().dot(-onward.normalized()) > 0.99, "The climb faces up the drawn stair: %s against %s" % [faced, -onward])
	var walked: PackedVector3Array = WayShape.route(end, "up")
	for i: int in walked.size():
		var spot: Vector3 = WayShape.in_room("up", end, walked[i]) * dims
		var drawn: Vector3 = [high, low][i]
		check(spot.distance_to(drawn) < 0.02, "The walk's path lies on the drawn stair: %s, drawn %s" % [spot, drawn])


func deck_ladder_checks() -> void:
	var deck_anchor: Dictionary = {"at": [3.8, -3.5, 0.0], "facing": 270.0, "size": [1.6, 2.0], "way": "rope_ladder",
		"placed_by": "ground", "beside_deck": true, "facing_way": "arrow", "drawn_here": false,
		"ground_way": {"piece": "rope", "deck_ladder": {"base": Vector3(3.8, -0.5, 3.5)}}, "support": {"kind": "deck", "normal": [1.0, 0.0]}}
	var record: Dictionary = WayRecords.encode("down", deck_anchor)
	check(record.has(WayRecords.ARRIVE_OFF) and record.has("arrow_off"), "A deck ladder down end records its arrival and arrow on the deck")
	var back: Dictionary = WayRecords.decode(JSON.parse_string(JSON.stringify(record)), "down")
	check((back["ground_way"] as Dictionary)["deck_ladder"]["base"] == Vector3(3.8, -0.5, 3.5), "A low deck ladder's base under the water comes back")
	var arrived: Vector3 = WayShape.in_room("down", back, WayShape.arrive(back))
	check(absf(arrived.x) < WayShape.deck_width() * 0.5 and is_equal_approx(arrived.z, 3.5),
		"Arriving up a deck ladder lands inside the bridge deck: %s" % [arrived])
	var holder := Node3D.new()
	var built: Node3D = GroundWayBuilder.hang(holder, GroundWayBuilder.plan(PackedVector3Array([Vector3(3.8, 4.0, 0.0), Vector3(3.8, 0.0, 0.0)]),
		"rope", [], WayShape.width(), PackedVector3Array(), null, [], "", "", Color.WHITE, Vector3(0.0, 0.0, 1.0)))
	var timber: MeshInstance3D = built.get_node_or_null("Timber") as MeshInstance3D
	check(timber != null and timber.mesh != null, "A ground rope ladder builds its timber mesh")
	if timber != null and timber.mesh != null:
		var bounds: AABB = timber.mesh.get_aabb()
		check(bounds.size.z > bounds.size.x * 2.0, "A rope ladder beside a north-south deck aligns its rungs along the deck edge: %s" % [bounds.size])
	holder.free()
