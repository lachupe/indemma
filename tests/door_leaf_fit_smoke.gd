# tier: fast
extends "res://tests/test_support.gd"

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
	for away: bool in [false, true]:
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
			for look: String in ["boulder", "heap", "plug", "rubble"]:
				var holder: Node3D = Node3D.new()
				view.add_child(holder)
				match look:
					"plug":
						WayLid.hang_clump_leaf(view, holder, turn, "rock", wide, 2.6, WayLooks.PLUG_DEPTH, WayLooks.PLUG_DEPTH * 0.9, 1)
					"rubble":
						WayRubbleLook.hang(view, holder, turn, 1, Vector3(wide * 0.5, 2.6, 0.5), Color.GRAY)
					_:
						WayLooks.hang_boulder_leaf(view, holder, turn, 1, Vector2(wide, 2.6), look == "heap")
				var leaf: MeshInstance3D = leaf_in(holder)
				if look != "rubble" or WayRubbleLook.model() != null:
					check(leaf != null, "%s, %.1f wide: a leaf hangs" % [look, wide])
				if leaf != null:
					check_out_of_gap(holder, leaf, wide, look)
				view.remove_child(holder)
				holder.free()
		root.remove_child(view)
		view.free()

func check_rolled_kept() -> void:
	if not NatureKit.available():
		return
	var row: Dictionary = {"states": ["open", "closed"], "leaf": {"kind": "boulder", "hinge": "a", "size": [2.4, 3.0]}, "faces": {
		"a": {"room": "1", "dir": "north", "frame": "world", "window": {"at": [0.0, 8.0]}},
		"b": {"room": "2", "dir": "south", "frame": "world", "window": {"at": [0.0, -8.0]}}}}
	var view: MapRoomView = MapRoomView.new()
	view.id = "1"
	root.add_child(view)
	var holder: Node3D = Node3D.new()
	view.add_child(holder)
	var faces: Dictionary = row["faces"]
	WayLooks.hang_boulder_leaf(view, holder, WayObject.window_transform(faces["a"]), 1, Vector2(2.4, 3.0))
	var leaf: MeshInstance3D = leaf_in(holder)
	var door: Door = Door.of(leaf)
	for away: bool in [false, true]:
		if away:
			door.away_hinge = WayLid.away_hinge(null, leaf)
		door.away = away
		var area: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
		area.reserve_swing(row, "2" if away else "1", Grid.SIDES.find("south" if away else "north"))
		var middle: Vector3 = WayLid.leaf_bounds(leaf, door.transform_at(door.open_angle)).get_center()
		var at: Vector2 = Vector2(middle.x, middle.z + (Grid.SIZE if away else 0.0))
		check(area.swings.size() == 1 and area.swings[0].has_point(at), "the floor a boulder rolled %s comes to rest on is kept free: %s in %s" % [
			"away" if away else "in", at, area.swings])
	root.remove_child(view)
	view.free()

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

func run() -> void:
	check_mouth_openings()
	check_knob_leaves()
	check_boulder_fits()
	check_rolled_clear()
	check_rolled_kept()
	check_field_wall_gate()
	print("Door leaf fit smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
