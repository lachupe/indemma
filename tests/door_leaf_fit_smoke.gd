# tier: fast
extends "res://tests/test_support.gd"

const WayFixture = preload("res://tests/way_fixture.gd")

var failed: bool = false

func leaf_piece_bounds(way: WayObject) -> AABB:
	var box := AABB()
	var first: bool = true
	for found: Node in way.find_children(WayLooks.PIECE, "MeshInstance3D", true, false):
		var m := found as MeshInstance3D
		if m.mesh == null:
			continue
		var local: AABB = way.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

func make_boulder_row(room_id: String, dir: String, at: Array, size: Array) -> Dictionary:
	return {
		"key": "%s:%s|" % [room_id, dir],
		"drawer": WayObject.DRAWER,
		"kind": "door",
		"states": ["open", "closed"],
		"faces": {
			"a": {
				"room": room_id,
				"dir": dir,
				"frame": "world",
				"wall": "land",
				"secret": false,
				"covered": false,
				"cover": null,
				"window": {"at": at, "width": size[0], "height": size[1], "depth": 1.2}
			}
		},
		"leaf": {
			"kind": "boulder",
			"material": "rock",
			"hinge": "a",
			"pivot": "left",
			"size": size
		},
		"frame": {"kind": "none", "file": "", "piece": ""}
	}

func make_field_wall_row(per_face_override: Dictionary = {}) -> Dictionary:
	var leaf: Dictionary = {
		"kind": "kit",
		"material": "timber",
		"hinge": "a",
		"pivot": "left",
		"size": [2.75, 3.4],
		"per_face": {
			"a": {"model": {"kit": "mannish", "file": "res://assets/wallkits/mannish/door-leaf.glb", "size": [2.62, 3.36, 0.25], "pair": false}},
			"b": {"model": {"kit": "mannish", "file": "res://assets/wallkits/mannish/door-leaf.glb", "size": [2.62, 3.36, 0.25], "pair": false}}
		}
	}
	if not per_face_override.is_empty():
		(leaf["per_face"] as Dictionary)["a"] = per_face_override
	return {
		"key": "10:east|11:west",
		"drawer": WayObject.DRAWER,
		"kind": "door",
		"states": ["open", "closed"],
		"faces": {
			"a": {
				"room": "10",
				"dir": "east",
				"frame": "world",
				"wall": "course:drystone_wall",
				"flanks": [1.71, 1.55],
				"secret": false,
				"covered": false,
				"cover": null,
				"window": {"at": [8.0, 0.0], "width": 2.75, "height": 3.4, "depth": 0.6}
			},
			"b": {
				"room": "11",
				"dir": "west",
				"frame": "space:barn",
				"wall": "kit",
				"flanks": [4.15, 4.15],
				"secret": false,
				"covered": false,
				"cover": null,
				"window": {"at": [-8.0, 0.0], "width": 2.75, "height": 3.4, "depth": 0.6}
			}
		},
		"leaf": leaf,
		"frame": {"kind": "kit_gate", "file": "wallkits/mannish/gate", "piece": "gate", "laid": true}
	}

func check_mouth_openings() -> void:
	var seats: Dictionary = {
		"drawn": {
			"8567:north": {"drawn": "pocket"},
			"117114:west": {"drawn": "pocket"},
			"999:east": {"drawn": "knob"}
		},
		"seats": {
			"8567:north": [-1.9, -2.0],
			"117114:west": [2.1, 0.0]
		},
		"frames": {
			"8567:north": {"bare": [5.0, 2.4], "open": true},
			"117114:west": {"model": "way_cave_mouth_narrow", "scale": [1.5, 1.06, 1.5]}
		}
	}
	var bare_open: Dictionary = WayObject.mouth_of_seats(seats, {"room": "8567", "dir": "north"})
	check(absf(float(bare_open.get("width", 0.0)) - 5.0) < 0.01 and absf(float(bare_open.get("height", 0.0)) - 2.4) < 0.01,
		"bare cave mouth opening is 5.0 x 2.4 (%s)" % [bare_open])
	check(bare_open.get("seat") == Vector2(-1.9, -2.0), "bare cave mouth seat is (-1.9, -2.0) (%s)" % [bare_open.get("seat")])
	var model_open: Dictionary = WayObject.mouth_of_seats(seats, {"room": "117114", "dir": "west"})
	check(absf(float(model_open.get("width", 0.0)) - 3.6) < 0.02 and absf(float(model_open.get("height", 0.0)) - 2.915) < 0.02,
		"model cave mouth opening is 3.6 x 2.915 (%s)" % [model_open])
	check(model_open.get("seat") == Vector2(2.1, 0.0), "model cave mouth seat is (2.1, 0.0) (%s)" % [model_open.get("seat")])
	var knob_open: Dictionary = WayObject.mouth_of_seats(seats, {"room": "999", "dir": "east"})
	check(knob_open.is_empty(), "non-pocket knob mouth does not override pocket opening")

	var row_8567: Dictionary = make_boulder_row("8567", "north", [0.0, 8.0], [2.0, 3.65])
	var way_8567: WayObject = WayObject.make(row_8567, "a")
	check(way_8567.seat_mouth_of(bare_open), "8567 cave mouth seats the WayObject")
	check(way_8567.position.is_equal_approx(Vector3(-2.0, 0.0, -5.9)),
		"8567 cave mouth WayObject stands at mouth seat (-2.0, 0.0, -5.9), not above cliff (%s)" % [way_8567.position])
	var open_8567: Dictionary = WayObject.opening_of_seats(row_8567, "a", seats)
	check(absf(float(open_8567["width"]) - 5.0) < 0.01 and absf(float(open_8567["height"]) - 2.4) < 0.01,
		"8567 opening_of reads bare cave mouth 5.0 x 2.4 (%s)" % [open_8567])
	var row_117114: Dictionary = make_boulder_row("117114", "west", [-8.0, 0.0], [2.0, 3.65])
	var way_117114: WayObject = WayObject.make(row_117114, "a")
	check(way_117114.seat_mouth_of(model_open), "117114 cave mouth seats the WayObject")
	check(way_117114.position.is_equal_approx(Vector3(-9.9, 0.0, 0.0)),
		"117114 cave mouth WayObject stands at mouth seat (-9.9, 0.0, 0.0) (%s)" % [way_117114.position])
	var open_117114: Dictionary = WayObject.opening_of_seats(row_117114, "a", seats)
	check(absf(float(open_117114["width"]) - 3.6) < 0.02 and absf(float(open_117114["height"]) - 2.915) < 0.02,
		"117114 opening_of reads model cave mouth 3.6 x 2.915 (%s)" % [open_117114])
	way_8567.free()
	way_117114.free()

func made_up_way(to: String, dir: String, back: String, at: Array) -> Dictionary:
	var side: Dictionary = {"cover": null, "covered": false, "secret": false, "exit": true}
	var near_face: Dictionary = side.merged({"room": "90", "dir": dir, "far": to, "frame": "world", "wall": "land",
		"window": {"at": at, "width": 2.0, "height": 3.65, "depth": 1.2}})
	var far_face: Dictionary = side.merged({"room": to, "dir": back, "far": "90", "frame": "space:tunnel", "wall": "kit",
		"window": {"at": [-float(at[0]), -float(at[1])], "width": 2.0, "height": 3.65, "depth": 0.0}})
	return {"key": "90:%s|%s:%s" % [dir, to, back], "drawer": WayObject.DRAWER, "kind": "portal", "states": ["open", "closed"],
		"faces": {"a": near_face, "b": far_face},
		"frame": {"file": "cavekit/gate-rock", "kind": "kit_gate", "laid": true, "piece": "gate_rock"},
		"leaf": {"kind": "kit", "material": "timber", "hinge": "a", "pivot": "left", "size": [2.0, 3.65],
			"opening": {"depth": 1.85, "height": 3.65, "width": 2.0}}}

func made_up_mouth_map() -> MapCatalogue:
	var mouth_bake: String = test_path("door_leaf_fit_mouth")
	DirAccess.make_dir_recursive_absolute(mouth_bake)
	var seats := FileAccess.open_compressed(WorldPack.twin_of(mouth_bake.path_join(BakeFolder.MOUTH_SEATS)), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	seats.store_var({"drawn": {"90:east": {"drawn": "pocket"}}, "seats": {"90:east": [2.9, 0.0]},
		"frames": {"90:east": {"model": "p1_natural_rock_arch", "scale": [1.091, 0.88, 1.091]}}})
	seats.close()
	var map := MapCatalogue.new()
	map.bake_folder = mouth_bake
	for id: String in ["90", "91", "92"]:
		map.room_table.add({"room_id": id, "name": "Made-up room %s" % id, "map_position_enu": [int(id), 0, 0]})
	var records := WayRecords.new()
	for row: Dictionary in [made_up_way("91", "east", "west", [8.0, 0.0]), made_up_way("92", "west", "east", [-8.0, 0.0])]:
		records.side_rows[str(row["key"])] = row
	map.set_meta(WayRecords.HELD, records)
	return map

func leaf_in_way(way: WayObject, leaf: MeshInstance3D) -> AABB:
	return way.global_transform.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()

func check_mouth_door_as_hung() -> void:
	if CaveKit.door_leaf() == null:
		print("Door leaf fit smoke: no cave kit here, the hung mouth door is not checked")
		return
	var map: MapCatalogue = made_up_mouth_map()
	var view := MapRoomView.new()
	view.id = "90"
	root.add_child(view)
	WayObject.hang_all(view, "90", map)
	var doors := WayFixture.FakeDoors.new()
	var mouth: WayObject = WayFixture.way_on(view, Grid.SIDES.find("east"), doors)
	var wall: WayObject = WayFixture.way_on(view, Grid.SIDES.find("west"), doors)
	check(WayObject.of_view(view).size() == 2 and mouth != null and wall != null, "one way hangs on each side")
	if mouth == null or wall == null:
		view.free()
		doors.free()
		return
	var in_mouth: Array[MeshInstance3D] = WayObject.hung_leaves(mouth)
	var in_wall: Array[MeshInstance3D] = WayObject.hung_leaves(wall)
	check(in_mouth.size() == 1 and in_wall.size() == 1, "one leaf hangs in the mouth and one in the wall (%d, %d)" % [in_mouth.size(), in_wall.size()])
	check(mouth.get_node_or_null(WayObject.FRAME_NODE) == null, "the mouth's arch is the only frame: the way draws none of its own")
	if in_mouth.size() == 1 and in_wall.size() == 1:
		var at_mouth: AABB = leaf_in_way(mouth, in_mouth[0])
		var at_wall: AABB = leaf_in_way(wall, in_wall[0])
		check(absf(at_mouth.position.z) <= 0.1, "a mouth's leaf starts at the arch's front, not in the air before it (%s)" % [at_mouth])
		check(absf(at_wall.position.z + 1.85 * 0.5) <= 0.1, "a wall's leaf keeps its opening's half depth toward the room (%s)" % [at_wall])
		var shut: Transform3D = in_mouth[0].transform
		doors.open(WayFixture.DoorStateScript.key_of(map, "90"), "east", true)
		var door: Door = Door.of(in_mouth[0])
		if door.tween != null and door.tween.is_valid():
			door.tween.custom_step(Door.SWING_SECONDS * 2.0)
		check(door.open and not in_mouth[0].transform.is_equal_approx(shut), "the mouth's leaf turns when its exit opens")
		check(not Door.of(in_wall[0]).open, "the other side's leaf stays shut")
	root.remove_child(view)
	view.free()
	doors.free()

func hung_side(view: MapRoomView, map: MapCatalogue, doors: Node, row: Dictionary, face: String) -> WayObject:
	var way: WayObject = WayObject.make(row, face)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	holder.add_child(way)
	way.stand_on(Placement.view_ground(view))
	way.labelled(view)
	way.follow(map, doors, DiscoveryPolicy.of(map))
	return way

func leaf_middle(way: WayObject) -> Vector3:
	var leaf: MeshInstance3D = WayObject.hung_leaves(way)[0]
	var door: Door = Door.of(leaf)
	if door.tween != null and door.tween.is_valid():
		door.tween.custom_step(Door.SWING_SECONDS * 2.0)
	return leaf.global_transform * leaf.mesh.get_aabb().get_center()

func check_leaves_turn_away() -> void:
	for spec: Array in [["world", "kit"], ["space:behind", "kit"], ["space:behind", "course:drystone_wall"], ["space:behind", "course:cliff_face"]]:
		var far_frame: String = spec[0]
		var wall: String = spec[1]
		var map := MapCatalogue.new()
		var views: Array[MapRoomView] = []
		for place: Array in [["90", 0.0], ["91", 4.0]]:
			map.room_table.add({"room_id": place[0], "map_position_enu": [int(place[0]), 0, 0]})
			var view := MapRoomView.new()
			view.id = place[0]
			view.position.x = place[1]
			root.add_child(view)
			views.append(view)
		bake_made_up(map)
		var row: Dictionary = WayFixture.row_between("90", Grid.SIDES.find("east"), "91", {})
		row["faces"]["b"]["frame"] = far_frame
		row["faces"]["a"]["wall"] = wall
		var doors := WayFixture.FakeDoors.new()
		var ways: Array[WayObject] = [hung_side(views[0], map, doors, row, "a"), hung_side(views[1], map, doors, row, "b")]
		if far_frame == "world":
			check(WayObject.hung_leaves(ways[1]).is_empty(), "far frame world: the two copies share one leaf")
			ways.resize(1)
		var shut: Array[Vector3] = []
		for way: WayObject in ways:
			shut.append(leaf_middle(way))
		for body: Array in [["90", "east", 1.0], ["91", "west", -1.0]]:
			var key: String = WayFixture.DoorStateScript.key_of(map, body[0])
			doors.open(key, body[1], true)
			for index: int in ways.size():
				var dx: float = leaf_middle(ways[index]).x - shut[index].x
				var turns: bool = far_frame == "world" or (index == 0 and wall == "course:drystone_wall")
				var want: float = float(body[2]) if turns else (-1.0 if index == 0 else 1.0)
				check(dx * want > 0.1, "far frame %s, wall %s, seen from room %s, copy %d opens toward x %d (%.2f)" % [far_frame, wall, body[0], index, int(want), dx])
			doors.open(key, body[1], false)
		if far_frame == "world":
			for view: MapRoomView in views:
				WayObject.hold_open(view, true, "91")
			check(leaf_middle(ways[0]).x < shut[0].x - 0.1, "held open from room 91 the shared leaf opens away from it")
		for view: MapRoomView in views:
			root.remove_child(view)
			view.free()
		doors.free()

func check_knob_leaves() -> void:
	for word: String in ["knob", "water_rock", "free_rock"]:
		var icon := PortalIcon.new()
		CaveMouth.build_knob(icon, {}, word == "free_rock")
		var rock := AABB()
		for piece: MeshInstance3D in icon.pieces:
			var part: AABB = piece.transform * piece.mesh.get_aabb()
			rock = part if rock.size == Vector3.ZERO else rock.merge(part)
		if str(icon.get_meta("frame_model", "")) in CaveMouth.FREE_FRAMES:
			var seats: Dictionary = {"drawn": {"999:east": {"drawn": word}}, "seats": {}, "frames": {}}
			var row: Dictionary = make_boulder_row("999", "east", [8.0, 0.0], [2.0, 3.65])
			var open: Dictionary = WayObject.opening_of_seats(row, "a", seats)
			var hole: Vector2 = CaveMouth.knob_opening(word)
			check(float(open["width"]) == hole.x and float(open["height"]) == hole.y and hole.x > 0.0,
				"%s: the leaf is as large as the rock's own hole %s (%s)" % [word, hole, open])
			check(hole.x < rock.size.x * 0.5 and hole.y < rock.size.y * 0.75, "%s: a leaf within its rock %s (%s)" % [word, rock.size, hole])
			var away: Dictionary = WayObject.opening_of_seats(row, "a", {"drawn": {"999:east": {"drawn": "front"}}})
			check(float(away["width"]) == 2.0 and float(away["height"]) == 3.65, "%s: a leaf at no cave's rock keeps the row's size (%s)" % [word, away])
		icon.free()

func check_boulder_fits() -> void:
	if not NatureKit.available():
		return
	var view := MapRoomView.new()
	view.id = "116313"
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	root.add_child(view)
	for spec: Array in [[2.7, 3.4, "cave_gate"], [3.6, 2.915, "model_mouth"], [5.0, 2.4, "bare_mouth"]]:
		var w: float = float(spec[0])
		var h: float = float(spec[1])
		var label: String = str(spec[2])
		var row: Dictionary = make_boulder_row("116313", "west", [-8.0, 0.0], [w, h])
		var way: WayObject = WayObject.make(row, "a")
		holder.add_child(way)
		way.draw_state(false, true)
		var box: AABB = leaf_piece_bounds(way)
		check(box.has_volume(), "%s: boulder leaf has geometry" % label)
		check(box.position.x <= -w * 0.5 + 0.02 and box.end.x >= w * 0.5 - 0.02,
			"%s: boulder covers opening width %.2f (%s)" % [label, w, box])
		check(box.position.y <= 0.02, "%s: boulder foot rests on or below sill y=0 (%s)" % [label, box.position.y])
		check(absf(box.end.y - h) <= 0.15,
			"%s: boulder top %.2f matches opening height %.2f" % [label, box.end.y, h])
		holder.remove_child(way)
		way.free()
	root.remove_child(view)
	view.free()

func check_out_of_gap(holder: Node3D, leaf: MeshInstance3D, wide: float, label: String) -> void:
	var door: Door = Door.of(leaf)
	var into: Transform3D = door.frame.affine_inverse()
	if door.laid != null:
		WayLid.turn_leaf(null, door.open_angle, leaf)
		check(not leaf.visible and door.laid.visible and door.laid.get_child_count() > 0, "%s, %.1f wide, open: the stones lie laid out" % [label, wide])
		for laid: Node in door.laid.get_children():
			var rock := laid as MeshInstance3D
			var lies: AABB = into * door.laid.transform * rock.transform * rock.mesh.get_aabb()
			check(lies.position.x >= WayRubbleLook.LANE - 0.02 or lies.end.x <= -WayRubbleLook.LANE + 0.02,
				"%s, %.1f wide: a laid stone stands beside the way (%s)" % [label, wide, lies])
		WayLid.turn_leaf(null, 0.0, leaf)
		check(leaf.visible and not door.laid.visible, "%s, %.1f wide, shut: only the heap stands" % [label, wide])
	for away: bool in [false, true] if door.laid == null else []:
		if away:
			door.away_hinge = WayLid.away_hinge(null, leaf)
		door.away = away
		leaf.transform = door.transform_at(door.open_angle)
		var open: AABB = WayLid.leaf_bounds(leaf, into * leaf.transform)
		check(open.position.x >= wide * 0.5 - 0.02 or open.end.x <= -wide * 0.5 + 0.02,
			"%s, %.1f wide, rolled %s: the gap is clear (%s)" % [label, wide, "away" if away else "in", open])
	for child: Node in holder.get_children():
		if child.name.begins_with("DoorShoulder"):
			var stone: MeshInstance3D = child as MeshInstance3D
			var box: AABB = into * stone.transform * stone.mesh.get_aabb()
			check(box.position.x >= wide * 0.5 - 0.02 or box.end.x <= -wide * 0.5 + 0.02, "%s, %.1f wide: a shoulder stone stands beside the gap (%s)" % [label, wide, box])

func check_no_way_round(holder: Node3D, leaf: MeshInstance3D, size: Vector2, label: String) -> void:
	WayLid.turn_leaf(null, 0.0, leaf)
	var into: Transform3D = Door.of(leaf).frame.affine_inverse()
	var stood: Array[PackedVector3Array] = []
	for child: Node in holder.get_children():
		var stone := child as MeshInstance3D
		if stone != null and (stone == leaf or stone.name.begins_with("DoorShoulder")):
			stood.append(into * stone.transform * stone.mesh.get_faces())
			for part: Node in stone.get_children():
				var rock := part as MeshInstance3D
				if rock != null and rock.visible:
					stood.append(into * stone.transform * rock.transform * rock.mesh.get_faces())
	for share: float in [0.15, 0.3, 0.45, 0.6, 0.75]:
		var seen: Array[Vector2] = []
		for faces: PackedVector3Array in stood:
			var span: Vector2 = span_at(faces, size.y * share)
			if span.x < span.y:
				seen.append(span)
		seen.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var reach: float = seen[0].y
		var open: float = 0.0
		for span: Vector2 in seen:
			open = maxf(open, span.x - reach)
			reach = maxf(reach, span.y)
		check(open <= 0.02, "%s, %.1f wide: no light between the shut rock and its shoulders %.2f up (%.2f open)" % [label, size.x, size.y * share, open])
		check(seen[0].x <= -size.x * 0.5 - 1.0 and reach >= size.x * 0.5 + 1.0,
			"%s, %.1f wide: rock stands a stride beyond the way on both sides %.2f up (%.2f to %.2f)" % [label, size.x, size.y * share, seen[0].x, reach])

func span_at(faces: PackedVector3Array, height: float) -> Vector2:
	var span := Vector2(INF, -INF)
	for i: int in range(faces.size()):
		var a: Vector3 = faces[i]
		var b: Vector3 = faces[i + 1 if i % 3 < 2 else i - 2]
		if (a.y < height) != (b.y < height):
			var x: float = lerpf(a.x, b.x, (height - a.y) / (b.y - a.y))
			span = Vector2(minf(span.x, x), maxf(span.y, x))
	return span

func leaf_in(holder: Node3D) -> MeshInstance3D:
	for child: Node in holder.get_children():
		if Door.of(child) != null:
			return child as MeshInstance3D
	return null

func check_rolled_clear() -> void:
	if not NatureKit.available():
		return
	var turn: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-8.0, 0.0, 0.0))
	for id: String in ["1", "2", "3"]:
		var view: MapRoomView = MapRoomView.new()
		view.id = id
		root.add_child(view)
		for wide: float in [1.2, 2.0, 2.7, 5.0]:
			for look: String in ["boulder", "heap", "plug", "rubble", "stone"]:
				var holder: Node3D = Node3D.new()
				view.add_child(holder)
				match look:
					"plug":
						WayLid.hang_clump_leaf(view, holder, turn, "rock", wide, 2.6, WayLooks.PLUG_DEPTH, WayLooks.PLUG_DEPTH * 0.9, 1)
					"rubble":
						WayRubbleLook.hang(view, holder, turn, 1, Vector3(wide * 0.5, 2.6, 0.5), Color.GRAY)
					"stone":
						WayRubbleLook.hang(view, holder, turn, 1, Vector3(wide * 0.5, 2.6, 0.5), Color.GRAY, 0, null, true)
					_:
						WayLooks.hang_boulder_leaf(view, holder, turn, 1, Vector2(wide, 2.6), look == "heap")
				var leaf: MeshInstance3D = leaf_in(holder)
				check(leaf != null, "%s, %.1f wide: a leaf hangs" % [look, wide])
				if leaf != null:
					check_out_of_gap(holder, leaf, wide, look)
					if look in ["boulder", "heap"]:
						check_no_way_round(holder, leaf, Vector2(wide, 2.6), "%s in room %s" % [look, id])
				view.remove_child(holder)
				holder.free()
		root.remove_child(view)
		view.free()

func check_worked_door() -> void:
	if not NatureKit.available():
		return
	var turn := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-8.0, 0.0, 0.0))
	var view := MapRoomView.new()
	view.id = "1"
	root.add_child(view)
	for shape: String in ["square", "open", "arch"]:
		for hidden: bool in [false, true]:
			var size := Vector2(1.2, 2.2) if shape == "square" else Vector2(2.7, 3.4)
			var label: String = "a %s rock door in a %s opening" % ["hidden" if hidden else "known", shape]
			var holder := Node3D.new()
			view.add_child(holder)
			WayLooks.build(view, holder, 1, {"kind": "boulder", "opening": {"shape": shape}}, "boulder", "rock", size, "", hidden)
			var leaf: MeshInstance3D = leaf_in(holder)
			check((leaf.mesh is BoxMesh) != hidden, "%s: a cut slab when known, bare rock when hidden" % label)
			var framed: bool = holder.get_children().any(func(stone: Node) -> bool: return (stone as MeshInstance3D).mesh is BoxMesh and stone != leaf)
			check(framed == (shape != "arch" and not hidden), "%s: hewn jambs only where nothing else frames it" % label)
			check_out_of_gap(holder, leaf, size.x, label)
			if shape != "arch":
				check_no_way_round(holder, leaf, size, label)
			if framed:
				check_closed_above(holder, size, label)
			view.remove_child(holder)
			holder.free()
	root.remove_child(view)
	view.free()

func check_closed_above(holder: Node3D, size: Vector2, label: String) -> void:
	var span := AABB()
	for named: String in ["DoorLintel", "DoorBrow"]:
		var over := holder.get_node(named) as MeshInstance3D
		var frame: Transform3D = Door.of(leaf_in(holder)).frame.affine_inverse()
		var box: AABB = frame * over.transform * over.mesh.get_aabb()
		check(box.position.x <= -size.x * 0.5 and box.end.x >= size.x * 0.5, "%s: %s spans the gap (%s)" % [label, named, box])
		span = box if not span.has_volume() else span.merge(box)
	check(absf(span.position.y - size.y) <= 0.02 and span.end.y >= size.y + 1.0, "%s: rock closes it from the top of the slab up (%s)" % [label, span])

func hung_boulder(view: MapRoomView, covering: Array) -> Dictionary:
	var holder := Node3D.new()
	view.add_child(holder)
	var turn := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-8.0, 0.0, 0.0))
	WayLooks.hang_boulder_leaf(view, holder, turn, 1, Vector2(2.7, 3.4), false, covering)
	return {"holder": holder, "leaf": leaf_in(holder)}

func distance_to_surface(shape: TriangleMesh, point: Vector3) -> float:
	var faces: PackedVector3Array = shape.get_faces()
	var best: float = INF
	for i: int in range(0, faces.size() - 2, 3):
		var a: Vector3 = faces[i]
		var b: Vector3 = faces[i + 1]
		var c: Vector3 = faces[i + 2]
		var plane := Plane(a, b, c)
		var flat: Vector3 = plane.project(point)
		var inside: bool = (b - a).cross(flat - a).dot(plane.normal) >= 0.0 and (c - b).cross(flat - b).dot(plane.normal) >= 0.0 \
			and (a - c).cross(flat - c).dot(plane.normal) >= 0.0
		if inside:
			best = minf(best, point.distance_to(flat))
		else:
			for edge: Array in [[a, b], [b, c], [c, a]]:
				best = minf(best, point.distance_to(Geometry3D.get_closest_point_to_segment(point, edge[0], edge[1])))
	return best

func vine_clumps(leaf: MeshInstance3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in leaf.get_children():
		if child.name.begins_with("DoorVines"):
			found.append(child as MeshInstance3D)
	return found

func check_vine_cover() -> void:
	if not NatureKit.available() or NatureKit.present(WayLooks.IVY_CLUMPS).is_empty():
		print("Door leaf fit smoke: no ivy kit here, the vine cover is not checked")
		return
	var view := MapRoomView.new()
	view.id = "108901"
	root.add_child(view)
	var bare: Dictionary = hung_boulder(view, [])
	var covered: Dictionary = hung_boulder(view, ["moss", "vines"])
	var plain: MeshInstance3D = bare["leaf"]
	var ivied: MeshInstance3D = covered["leaf"]
	check(plain != null and ivied != null, "a boulder leaf hangs with and without a covering")
	if plain != null and ivied != null:
		check(vine_clumps(plain).is_empty(), "a boulder leaf with no covering carries no DoorVines")
		var clumps: Array[MeshInstance3D] = vine_clumps(ivied)
		var shape: TriangleMesh = GpuReadback.triangles(ivied.mesh)
		var box: AABB = ivied.mesh.get_aabb()
		var faces: Dictionary[float, int] = {-1.0: 0, 1.0: 0}
		for clump: MeshInstance3D in clumps:
			var own: AABB = clump.mesh.get_aabb()
			var top: Vector3 = clump.transform * Vector3(own.get_center().x, own.end.y, own.get_center().z)
			var face: float = signf(top.z - box.get_center().z)
			faces[face] += 1
			var gap: float = distance_to_surface(shape, top)
			check(gap <= box.size.z * 0.1, "a vine clump's top lies on the boulder's surface (%s, %.3f off)" % [top, gap])
			var low: Vector3 = clump.transform * Vector3(own.get_center().x, own.end.y - own.size.y * 0.6, own.get_center().z)
			check(distance_to_surface(shape, low) <= box.size.z * 0.15, "a vine clump follows the stone below its top (%s, %.3f off)" % [low, distance_to_surface(shape, low)])
			check(top.y >= box.position.y + box.size.y * 0.6, "a vine clump hangs from the boulder's brow (%s in %s)" % [top, box])
			check(clump.has_meta("opaque_material") and clump.material_override != null, "a vine clump carries the room's material and fades with the wall")
		check(faces[-1.0] >= 2 and faces[-1.0] <= 3 and faces[1.0] >= 2 and faces[1.0] <= 3, "two or three vine clumps on each face (%s)" % [faces])
		var door_plain: Door = Door.of(plain)
		var door_ivied: Door = Door.of(ivied)
		check(door_plain.hinge.is_equal_approx(door_ivied.hinge) and door_plain.offset.is_equal_approx(door_ivied.offset),
			"vines leave the hinge and the offset as they were (%s, %s)" % [door_plain.hinge, door_ivied.hinge])
		check(WayLid.leaf_bounds(plain, Transform3D.IDENTITY).is_equal_approx(WayLid.leaf_bounds(ivied, Transform3D.IDENTITY)),
			"vines leave the leaf's bounds as they were")
		check(WayLid.away_hinge(null, plain).is_equal_approx(WayLid.away_hinge(null, ivied)), "vines leave the swing-away hinge as it was")
	for made: Dictionary in [bare, covered]:
		view.remove_child(made["holder"])
		(made["holder"] as Node).free()
	root.remove_child(view)
	view.free()

func check_shell_arch_filled() -> void:
	if not NatureKit.available():
		print("Door leaf fit smoke: no rock kit here, the shell's arch is not checked")
		return
	var arch := Vector3(1.4, 5.0, 1.1)
	var map := MapCatalogue.new()
	var shell := TileStore.new()
	shell.doors["90:west"] = {"leaf": "plug", "clear": [arch.x, arch.y, arch.z]}
	shell.rock_of["90"] = "6a6058"
	map.set_meta(&"cave_shells", shell)
	var view := MapRoomView.new()
	view.id = "90"
	root.add_child(view)
	for look: String in ["boulder", "heap", "plug"]:
		var holder := Node3D.new()
		view.add_child(holder)
		check(WayLooks.build(view, holder, Grid.SIDES.find("west"), {"kind": look}, look, "rock",
				Vector2(2.7, 3.4), "", false, map), "%s in a shell's arch: a leaf hangs" % look)
		var leaf: MeshInstance3D = leaf_in(holder)
		if leaf != null:
			var box: AABB = holder.global_transform.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()
			check(box.position.x <= -arch.x and box.end.x >= arch.x and box.position.y <= 0.0 and box.end.y >= arch.y,
					"%s in a shell's arch: the leaf covers the whole arch (%s)" % [look, box])
			var whole: AABB = WayLid.leaf_bounds(leaf,
					holder.global_transform.affine_inverse() * leaf.global_transform)
			check(whole.end.z > WayRubbleLook.DEPTH and whole.position.z < -WayRubbleLook.DEPTH,
					"%s in a tall shell arch: the rubble spills past the shallow slab depth (%s)" % [look, whole])
		view.remove_child(holder)
		holder.free()
	var one_face := Node3D.new()
	view.add_child(one_face)
	check(WayRubbleLook.hang(view, one_face, Transform3D.IDENTITY, 1, arch, Color.GRAY, 1),
			"one-faced rubble door hangs")
	var single: MeshInstance3D = leaf_in(one_face)
	if single != null:
		var single_box: AABB = WayLid.leaf_bounds(single,
				one_face.global_transform.affine_inverse() * single.global_transform)
		check(single_box.position.z >= -0.02,
				"one-faced rubble keeps all stones off the hidden side (%s)" % [single_box])
		var across: Vector2 = width_in_band(single, one_face.global_transform.affine_inverse() * single.global_transform,
				arch.y * 0.75, arch.y * 0.85)
		check(across.x <= -arch.x * 0.85 and across.y >= arch.x * 0.85,
				"one-faced rubble fills both shoulders of the opening (%s in %.1f)" % [across, arch.x])
	view.remove_child(one_face)
	one_face.free()
	root.remove_child(view)
	view.free()

func width_in_band(node: Node3D, local: Transform3D, low: float, high: float) -> Vector2:
	var across := Vector2(INF, -INF)
	var piece := node as MeshInstance3D
	if piece != null and piece.mesh != null:
		for point: Vector3 in piece.mesh.get_faces():
			var at: Vector3 = local * point
			if at.y >= low and at.y <= high:
				across = Vector2(minf(across.x, at.x), maxf(across.y, at.x))
	for child: Node in node.get_children():
		if child is Node3D:
			var inner: Vector2 = width_in_band(child as Node3D, local * (child as Node3D).transform, low, high)
			across = Vector2(minf(across.x, inner.x), maxf(across.y, inner.y))
	return across

func check_field_wall_gate() -> void:
	var row: Dictionary = make_field_wall_row()
	var open_a: Dictionary = WayObject.opening_of(row, "a")
	var open_b: Dictionary = WayObject.opening_of(row, "b")
	check(float(open_a["height"]) <= 1.55 + 0.001,
		"low drystone field wall face caps leaf height to flanks 1.55 (got %.2f)" % float(open_a["height"]))
	check(absf(float(open_b["height"]) - 3.4) < 0.01,
		"indoor barn kit face keeps full 3.4 height (got %.2f)" % float(open_b["height"]))
	var per_row: Dictionary = make_field_wall_row({"kind": "field_gate", "material": "timber", "size": [2.75, 1.4]})
	var holder := Node3D.new()
	root.add_child(holder)
	var way_a: WayObject = WayObject.make(per_row, "a")
	holder.add_child(way_a)
	way_a.draw_state(false, true)
	check(way_a.leaf_kind() == "field_gate", "yard face uses per-face field_gate kind (%s)" % way_a.leaf_kind())
	var box_a: AABB = leaf_piece_bounds(way_a)
	check(box_a.has_volume() and box_a.end.y <= 1.55 + 0.02,
		"field gate in drystone wall stays within wall height 1.55 (top %.2f)" % box_a.end.y)
	var small_row: Dictionary = make_field_wall_row({"kind": "field_gate", "material": "timber", "size": [2.75, 1.62]})
	small_row["faces"]["a"].merge({"flanks": [0.95, 0.9], "course_top": 1.62}, true)
	var small: WayObject = WayObject.make(small_row, "a", 0.5)
	holder.add_child(small)
	small.draw_state(false, true)
	check(absf(float(WayObject.opening_of(small_row, "a")["height"]) - 1.62) < 0.01,
		"a gate in a room drawn at half scale is as tall as its course in the room's units, not cut to the flanks' world height (got %.2f)" % float(WayObject.opening_of(small_row, "a")["height"]))
	var drawn: AABB = small.transform * leaf_piece_bounds(small)
	check(absf(drawn.end.y - 0.81) < 0.06, "that gate is drawn 0.81 high beside its course of 0.81 (top %.2f)" % drawn.end.y)
	var way_b: WayObject = WayObject.make(per_row, "b")
	holder.add_child(way_b)
	check(way_b.leaf_kind() == "kit", "indoor barn face keeps kit kind (%s)" % way_b.leaf_kind())
	var plank_row: Dictionary = {
		"key": "20:east|21:west",
		"drawer": WayObject.DRAWER,
		"kind": "door",
		"states": ["open", "closed"],
		"faces": {
			"a": {"room": "20", "dir": "east", "frame": "world", "wall": "course:drystone_wall", "flanks": [1.65, 1.6], "secret": false, "covered": false, "cover": null, "window": {"at": [8.0, 0.0], "width": 1.5, "height": 1.4, "depth": 0.6}},
			"b": {"room": "21", "dir": "west", "frame": "space:house", "wall": "kit", "flanks": [3.8, 3.8], "secret": false, "covered": false, "cover": null, "window": {"at": [-8.0, 0.0], "width": 1.5, "height": 2.6, "depth": 0.6}}
		},
		"leaf": {
			"kind": "plank",
			"material": "timber",
			"hinge": "a",
			"pivot": "left",
			"size": [1.5, 2.6],
			"per_face": {"a": {"kind": "field_gate", "material": "timber", "size": [1.5, 1.4]}, "b": {}}
		},
		"frame": {"kind": "none", "file": "", "piece": ""}
	}
	var plank_a: WayObject = WayObject.make(plank_row, "a")
	var plank_b: WayObject = WayObject.make(plank_row, "b")
	holder.add_child(plank_a)
	holder.add_child(plank_b)
	check(plank_a.leaf_kind() == "field_gate" and absf(plank_a.leaf_size().y - 1.4) < 0.01,
		"mixed plank door yard face uses field_gate 1.4m (%s, %.2f)" % [plank_a.leaf_kind(), plank_a.leaf_size().y])
	check(plank_b.leaf_kind() == "plank" and absf(plank_b.leaf_size().y - 2.6) < 0.01,
		"mixed plank door indoor face keeps plank 2.6m (%s, %.2f)" % [plank_b.leaf_kind(), plank_b.leaf_size().y])
	root.remove_child(holder)
	holder.free()

func drawn_in_way(way: WayObject, leaf: MeshInstance3D) -> AABB:
	return WayLid.leaf_bounds(leaf, way.global_transform.affine_inverse() * leaf.global_transform)

func check_leaves_fold_back() -> void:
	var map := MapCatalogue.new()
	for id: String in ["90", "91"]:
		map.room_table.add({"room_id": id, "map_position_enu": [int(id), 0, 0]})
	var view := MapRoomView.new()
	view.id = "90"
	root.add_child(view)
	bake_made_up(map)
	var doors := WayFixture.FakeDoors.new()
	for side: int in Grid.SIDES.size():
		for width: float in [1.4, 2.7]:
			for faces: int in [1, 2]:
				var row: Dictionary = WayFixture.row_between("90", side, "91", {}, false, width)
				if faces == 2:
					row["faces"]["b"]["frame"] = "space:behind"
				else:
					(row["faces"] as Dictionary).erase("b")
				check_folded(view, map, doors, row, width, "%s, %.1f wide, %d faced" % [Grid.SIDES[side], width, faces])
	for spec: Array in [["kit", "world"], ["course:drystone_wall", "space:behind"]]:
		var row: Dictionary = WayFixture.row_between("90", Grid.SIDES.find("east"), "91", {})
		row["faces"]["a"]["wall"] = spec[0]
		row["faces"]["b"]["frame"] = spec[1]
		var way: WayObject = hung_side(view, map, doors, row, "a")
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			check(Door.of(leaf).open_angle >= WayLid.DOOR_SWING - 0.001 and Door.of(leaf).open_angle <= WayLooks.SLAB_SWING + 0.001,
				"wall %s, far frame %s: the leaf is not folded back (%.2f)" % [spec[0], spec[1], Door.of(leaf).open_angle])
		drop_way(way)
	var cornered: Dictionary = WayFixture.row_between("90", Grid.SIDES.find("east"), "91", {})
	cornered["faces"]["b"]["frame"] = "space:behind"
	cornered["faces"]["a"]["window"]["at"] = [2.0, OverlaySchema.ROOM_HALF - 2.0]
	var near_corner: WayObject = hung_side(view, map, doors, cornered, "a")
	WayObject.hold_open(view, true)
	for leaf: MeshInstance3D in WayObject.hung_leaves(near_corner):
		var door: Door = Door.of(leaf)
		leaf.transform = door.transform_at(door.open_angle)
		var lies: AABB = near_corner.transform * drawn_in_way(near_corner, leaf)
		var far: float = maxf(absf(lies.position.z), absf(lies.end.z))
		check(door.open_angle > PI / 2.0 and door.open_angle < PI and far <= OverlaySchema.ROOM_HALF and far >= OverlaySchema.ROOM_HALF - 0.4,
			"with no room beside the opening the leaf turns until it meets the corner wall (%.2f, out to %.2f)" % [door.open_angle, far])
	drop_way(near_corner)
	root.remove_child(view)
	view.free()
	doors.free()

func drop_way(way: WayObject) -> void:
	var holder: Node = way.get_parent()
	holder.get_parent().remove_child(holder)
	holder.free()

func check_folded(view: MapRoomView, map: MapCatalogue, doors: Node, row: Dictionary, width: float, label: String) -> void:
	var way: WayObject = hung_side(view, map, doors, row, "a")
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(way)
	check(not leaves.is_empty(), "%s: a leaf hangs" % label)
	var shut: Array[AABB] = []
	for leaf: MeshInstance3D in leaves:
		shut.append(drawn_in_way(way, leaf))
	WayObject.hold_open(view, true)
	for index: int in leaves.size():
		var door: Door = Door.of(leaves[index])
		if door.tween != null and door.tween.is_valid():
			door.tween.custom_step(Door.SWING_SECONDS * 2.0)
		var open: AABB = drawn_in_way(way, leaves[index])
		var gap: float = shut[index].position.z - open.end.z
		check(open.size.z <= shut[index].size.z + 0.01 and absf(open.size.x - shut[index].size.x) < 0.01,
			"%s: the open leaf lies parallel to its wall (%s)" % [label, open])
		check(gap >= -0.01 and gap <= 0.1, "%s: it lies on the wall's room face, neither in it nor off it (%.2f)" % [label, gap])
		check(open.position.x >= width * 0.5 - 0.02 or open.end.x <= -width * 0.5 + 0.02,
			"%s: it lies beside the opening (%s)" % [label, open])
	drop_way(way)

func run() -> void:
	check_mouth_openings()
	check_mouth_door_as_hung()
	check_leaves_turn_away()
	check_leaves_fold_back()
	check_knob_leaves()
	check_boulder_fits()
	check_rolled_clear()
	check_worked_door()
	check_vine_cover()
	check_shell_arch_filled()
	check_field_wall_gate()
	print("Door leaf fit smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
