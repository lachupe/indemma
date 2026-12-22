# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id,
		"description": "A plain place.", "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain]}, "exits": exits})

func make_exit(to: String, flags: Array = ["EXIT"], door_flags: Array = [], door_name: String = "") -> Dictionary:
	return {"flags": flags, "door_flags": door_flags, "door_name": door_name, "outgoing": [to]}

func make_map(overlay: MapOverlay) -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "201", Vector3i(0, 0, 0), "ROAD", {"east": make_exit("200", ["EXIT", "ROAD"])})
	add_room(map, "200", Vector3i(1, 0, 0), "ROAD", {
		"west": make_exit("201", ["EXIT", "ROAD"]),
		"east": make_exit("202", ["EXIT", "ROAD"]),
		"south": make_exit("203", ["EXIT", "DOOR"], ["HIDDEN"], "gate"),
	})
	add_room(map, "202", Vector3i(2, 0, 0), "ROAD", {"west": make_exit("200", ["EXIT", "ROAD"])})
	add_room(map, "203", Vector3i(1, -1, 0), "FIELD", {
		"north": make_exit("200", ["EXIT", "DOOR"], ["HIDDEN"], "gate"),
	})
	add_room(map, "212", Vector3i(5, 0, 0), "FOREST", {"east": make_exit("210")})
	add_room(map, "210", Vector3i(6, 0, 0), "FOREST", {
		"west": make_exit("212"),
		"south": make_exit("211", ["EXIT", "DOOR"], ["HIDDEN"], "bramble"),
	})
	add_room(map, "211", Vector3i(6, -1, 0), "FOREST", {
		"north": make_exit("210", ["EXIT", "DOOR"], ["HIDDEN"], "bramble"),
	})
	overlay.set_room_entry("200", {"props": ["barn", "cart"]})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	BakedFixture.land(map.layout, func(_x: int, _y: int) -> float: return 2.0)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	return map

func build_snapshot(map: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	MapProps.build(view, map, overlay)
	var area: ActiveArea = RoomArea.of(view)
	var ways: Array[PackedVector3Array] = area.ways.duplicate()
	var props: Array[Dictionary] = []
	var group: Node = view.get_node_or_null("Props")
	if group != null:
		for child: Node in group.get_children():
			var node := child as Node3D
			if node == null:
				continue
			props.append({
				"name": String(node.name),
				"position": node.position,
				"yaw": node.rotation.y,
				"footprint": float(node.get_meta("footprint", 0.5)),
			})
	var dressing: Dictionary = {}
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not bool(batch.get_meta("decorative", false)):
			continue
		var poses: Array[Transform3D] = []
		poses.assign(BatchPoses.of(batch))
		dressing[String(batch.name)] = poses
	for batch: DrawnBatch in view.dressing.batches:
		dressing[batch.label] = batch.poses()
	view.free()
	return {"area": area, "ways": ways, "props": props, "dressing": dressing}

func same_props(a: Array[Dictionary], b: Array[Dictionary], label: String) -> void:
	check_eq(a.size(), b.size(), "%s: same prop count (%d vs %d)" % [label, a.size(), b.size()])
	for i: int in range(mini(a.size(), b.size())):
		check_eq(a[i]["name"], b[i]["name"], "%s: prop %d same name" % [label, i])
		check((a[i]["position"] as Vector3).is_equal_approx(b[i]["position"] as Vector3),
			"%s: prop %s same position (%s vs %s)" % [label, a[i]["name"], a[i]["position"], b[i]["position"]])
		check(is_equal_approx(float(a[i]["yaw"]), float(b[i]["yaw"])),
			"%s: prop %s same yaw (%.4f vs %.4f)" % [label, a[i]["name"], float(a[i]["yaw"]), float(b[i]["yaw"])])

func same_dressing(a: Dictionary, b: Dictionary, label: String) -> void:
	var keys_a: Array = a.keys()
	var keys_b: Array = b.keys()
	keys_a.sort()
	keys_b.sort()
	check_eq(keys_a, keys_b, "%s: same dressing batches" % label)
	for key: Variant in keys_a:
		if not b.has(key):
			continue
		var poses_a: Array = a[key]
		var poses_b: Array = b[key]
		check_eq(poses_a.size(), poses_b.size(), "%s: batch %s same count (%d vs %d)" % [label, key, poses_a.size(), poses_b.size()])
		for i: int in range(mini(poses_a.size(), poses_b.size())):
			check((poses_a[i] as Transform3D).is_equal_approx(poses_b[i] as Transform3D),
				"%s: batch %s instance %d same transform" % [label, key, i])

func run() -> void:
	var overlay := MapOverlay.new()
	var map: MapCatalogue = make_map(overlay)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["200", "201", "202", "210", "212"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	check(not bool(KnownExits.closure_on(map, "200", 3)["opening"]),
		"unfound secret south exit of 200 is hidden from KnownExits")
	check(bool(BakedEdges.closure_on(map, "200", 3)["opening"]),
		"unfound secret south exit of 200 stays open in BakedEdges.closure_on")
	var unfound_road: Dictionary = build_snapshot(map, overlay, "200")
	var unfound_forest: Dictionary = build_snapshot(map, overlay, "210")
	knowledge.record_secret(map, "200", "south", "open")
	knowledge.record_secret(map, "210", "south", "open")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	check(bool(KnownExits.closure_on(map, "200", 3)["opening"]),
		"found secret south exit of 200 is open in KnownExits")
	var found_road: Dictionary = build_snapshot(map, overlay, "200")
	var found_forest: Dictionary = build_snapshot(map, overlay, "210")
	check_eq(unfound_road["ways"], found_road["ways"], "road room 200 ActiveArea ways match found vs unfound")
	check_eq(unfound_forest["ways"], found_forest["ways"], "forest room 210 ActiveArea ways match found vs unfound")
	var south_way := Vector3(0.0, 0.0, 6.0)
	check((unfound_road["area"] as ActiveArea).on_way(south_way),
		"road room 200 keeps a way to its unfound south secret door")
	check((unfound_forest["area"] as ActiveArea).on_way(south_way),
		"forest room 210 keeps a way to its unfound south secret door")
	var road_props: Array[Dictionary] = unfound_road["props"]
	check(not road_props.is_empty(), "road room 200 placed its props")
	var has_barn: bool = false
	for prop: Dictionary in road_props:
		if str(prop["name"]) == "barn":
			has_barn = true
		var at: Vector3 = prop["position"]
		var radius: float = float(prop["footprint"])
		check(not (unfound_road["area"] as ActiveArea).on_way(at, radius),
			"prop %s at %s (r=%.2f) does not stand on unfound secret door's way" % [prop["name"], at, radius])
	check(has_barn, "road room 200 placed the barn prop")
	same_props(unfound_road["props"], found_road["props"], "road room 200")
	same_dressing(unfound_road["dressing"], found_road["dressing"], "road room 200")
	same_dressing(unfound_forest["dressing"], found_forest["dressing"], "forest room 210")
	knowledge.free()
	print("Props secret exits smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
