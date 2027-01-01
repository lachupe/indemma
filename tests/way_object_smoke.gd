# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")

class FakeDoors extends WayFixture.FakeDoors:
	func key_of(catalogue: MapCatalogue, id: String) -> String:
		return catalogue.room_table.server_of(id)

var sides := SideDraw.new()

const OWN_GATE := Vector2(5.56, 4.9)
const OWN_GATE_DEEP: float = 0.966
const OWN_GATE_ROW: String = "fornost-gate-1223"

func _initialize() -> void: call_deferred("run")

func parts(node: Node) -> Vector2i:
	return Vector2i(node.find_children("*", "MeshInstance3D", true, false).size(), node.find_children("*", "CollisionShape3D", true, false).size())

func bounds(way: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for found: Node in way.find_children("*", "MeshInstance3D", true, false) + way.find_children("*", "MultiMeshInstance3D", true, false):
		var m := found as GeometryInstance3D
		var own: AABB = m.custom_aabb if m.custom_aabb.has_volume() else m.get_aabb()
		var local: AABB = way.global_transform.affine_inverse() * m.global_transform * own
		box = local if first else box.merge(local)
		first = false
	return box

func run() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/way_sides_rows.json"))
	var rows: Dictionary = (doc as Dictionary)["rows"]
	var holder := Node3D.new()
	root.add_child(holder)
	for key: String in rows:
		var row: Dictionary = rows[key]
		for f: String in ["a", "b"]:
			var way: WayObject = WayObject.make(row, f)
			if not WayObject.draws_face(row, f):
				check(way == null, "%s %s: a model's outside face or a missing face gets no WayObject" % [key, f])
				continue
			holder.add_child(way)
			var face: Dictionary = row["faces"][f]
			var size: Vector3 = way.window_size()
			for open: bool in [false, true]:
				for found: bool in [false, true]:
					way.draw_state(open, found)
					var have: Vector2i = parts(way)
					var said: String = "%s %s open=%s found=%s" % [key, f, open, found]
					if not "closed" in (row["states"] as Array):
						check(have == Vector2i.ZERO, "%s: nothing in the window (%s)" % [said, have])
					elif open:
						check(WayFixture.swung_open(way) and (way.shown == WayObject.LEAF) == WayObject.seats(row).has(f),
							"%s: the seated face's leaf stands swung open, its collider off; elsewhere nothing (%s)" % [said, way.shown])
					elif bool(face["secret"]) and not found:
						check(way.shown == WayObject.COVER, "%s: the cover (%s)" % [said, way.shown])
						if str(face["cover"]["of"]) == "leaf" or not WallKits.available(str(face["cover"].get("family", ""))):
							check(have == Vector2i.ZERO, "%s: a cover whose look is not there (no room view, no pack) draws nothing (%s)" % [said, have])
						else:
							check(have.x > 0 and have.y > 0, "%s: the kit's own wall, solid (%s)" % [said, have])
							var box: AABB = bounds(way)
							check(box.position.x <= -size.x * 0.5 + 0.01 and box.end.x >= size.x * 0.5 - 0.01 and box.position.y <= 0.01
									and box.end.y >= size.y - 0.01, "%s: the cover fills the window (%s)" % [said, box])
							check(in_own_half(box, float(face["cover"]["reach"][0])), "%s: the cover lies in its own face's half of the doorway piece, in neither room (%s)" % [said, box])
							check(within_window(box, size), "%s: the kit cover lies within the doorway's opening, over no jamb or lintel (%s)" % [said, box])
					elif str(row["leaf"]["kind"]) == "none":
						check(have == Vector2i.ZERO, "%s: no leaf, nothing" % said)
					elif not WayObject.seats(row).has(f):
						check(have == Vector2i.ZERO, "%s: only a seat face draws the leaf, this one nothing" % said)
					elif have.x == 0:
						check(way.shown == WayObject.LEAF and have == Vector2i.ZERO, "%s: a leaf whose look needs the room view draws nothing without it, no board (%s)" % [said, have])
					else:
						check(way.shown == WayObject.LEAF, "%s: the leaf (%s)" % [said, have])
						check((have.y > 0) != (str(row["leaf"]["kind"]) in WayObject.SOFT_LEAVES), "%s: a solid leaf has a collider, a hanging none" % said)
						if not str(row["leaf"]["kind"]) in WayObject.SOFT_LEAVES:
							var leaf_box: AABB = bounds(way)
							var want: Array = row["leaf"]["size"]
							check(absf(leaf_box.size.x - float(want[0])) < 0.05 and absf(leaf_box.size.y - float(want[1])) < 0.01,
									"%s: the leaf is as large as the row's leaf.size %s (%s)" % [said, want, leaf_box.size])
	var catalogue := MapCatalogue.new()
	catalogue.room_table.add(room_record("3", {"server_id": "S3"}))
	catalogue.room_table.add(room_record("4", {"server_id": "S4"}))
	var doors := FakeDoors.new()
	holder.add_child(doors)
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	var secret: WayObject = WayObject.make(rows["3:north|4:south"], "a")
	holder.add_child(secret)
	secret.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
	var hinge: WayObject = WayObject.make(rows["3:north|4:south"], "b")
	holder.add_child(hinge)
	hinge.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
	check(secret.shown == WayObject.COVER, "unknown: the cover stands")
	var made: int = secret.made
	DiscoveryPolicy.of(catalogue).learn("4", "south")
	check(secret.shown == WayObject.NOTHING and secret.made == made + 1 and is_instance_valid(secret), "found from the other room: the cover goes at once, same node")
	check(hinge.shown == WayObject.LEAF, "found and shut: the hinge face draws the leaf")
	check(secret.find_child(WayObject.COVER_NODE, true, false) == null, "no cover left once found")
	doors.open("S4", "south", true)
	check(secret.shown == WayObject.NOTHING and parts(secret) == Vector2i.ZERO and hinge.shown == WayObject.LEAF
			and WayFixture.swung_open(hinge), "opened from the other room: the hinge face's leaf swings open, the secret face holds nothing")
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	doors.open("S4", "south", false)
	check(secret.shown == WayObject.COVER, "knowledge read again without the find, shut: the cover again")
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	secret.refresh()
	hinge.refresh()
	check(secret.shown == WayObject.NOTHING and hinge.shown == WayObject.LEAF,
			"Discovery off, nothing found: the cartographer knows the secret, its leaf and no cover (%s, %s)" % [secret.shown, hinge.shown])
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	var bent: Dictionary = (rows["3:north|4:south"] as Dictionary).duplicate(true)
	bent["key"] = "3:north|"
	(bent["faces"] as Dictionary).erase("b")
	bent["leaf"]["hinge"] = "a"
	(bent["faces"]["a"] as Dictionary)["far"] = "4"
	catalogue.room_table.set_name_of("4", "A Far Room")
	var one: WayObject = WayObject.make(bent, "a")
	check(one != null and WayObject.make(bent, "b") == null, "a one-face row: its one face draws it")
	holder.add_child(one)
	one.over_wall = "5:south|"
	one.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
	var signs: Array[Node] = one.find_children("*", "Label3D", true, false)
	var sign: Label3D = signs[0] as Label3D if not signs.is_empty() else null
	check(one.shown == WayObject.MARKER and parts(one) == Vector2i.ZERO and sign != null and sign.text.contains("A Far Room"),
			"under another room's wall: RoomExits' marker alone, naming the far room (%s)" % (sign.text if sign != null else "no marker"))
	doors.open("S3", "north", true)
	check(one.shown == WayObject.MARKER and parts(one) == Vector2i.ZERO, "opened: still the marker, the wall stands")
	check_small_rooms(rows, holder)
	check_gatehouse(rows, holder)
	check_free_frame(rows, holder)
	holder.free()
	check_unstamped(rows)
	check_behind_falls(rows)
	check_covers()
	check_half_covered_door()
	check_only_made_things_are_prepared()
	check_hand_open_face()
	check_model_keeps_cover()
	check_kit_fronts()
	check_ring_covers()
	await check_run_behind_a_course()
	check_own_bay()
	check_stretched_ring_cover()
	check_leaning_ring_cover()
	check_cuts_of_stand_ins()
	check_own_gate()
	check_town_face_gate()
	check_leaf_by_the_jamb()
	check_support_beam()
	check_support_keeps_a_secret()
	check_both_secret()
	check_course_halves()
	check_no_board(rows)
	check_portal_model_inside()
	check_found_secret_plank()
	check_looks()
	check_creation_orders(rows["3:north|4:south"])
	check_gate_without_bars()
	check_gate_swing_reach()
	sides.free()
	end_test(0)

func check_gate_swing_reach() -> void:
	var row: Dictionary = WayFixture.row_between("41", 1, "42", {"kind": "field_gate", "material": "timber", "opening": {"depth": 1.2}}, false, 1.4, 1.4, 0.1)
	var way: WayObject = WayObject.make(row, "a")
	root.add_child(way)
	way.draw_state(true, false)
	var drawn: float = -bounds(way).position.z
	var kept: float = DoorwayOpenings.reach_in(ActiveArea.leaf_on(row, "a"), 0.1)
	check(WayFixture.swung_open(way) and drawn <= kept + 0.08 and drawn >= kept - 0.08,
			"a swung gate reaches into the room as far as the floor kept free for it: drawn %.3f, kept %.3f" % [drawn, kept])
	way.free()

func check_gate_without_bars() -> void:
	var leaves: Dictionary = WallKits.table()["leaves"]
	var held: Dictionary = leaves["iron_gate"]
	var gone: Dictionary = held.duplicate()
	gone["file"] = "no_such_leaf"
	leaves["iron_gate"] = gone
	check(WayLid.bars_leaf() == null, "a kit table naming a missing file leaves no bars to load")
	var row: Dictionary = WayFixture.row_between("45", 1, "46", {"kind": "iron_gate", "material": "iron", "hinge": "b"}, false, 2.7, 3.4, 0.6)
	var way: WayObject = WayObject.make(row, "b")
	root.add_child(way)
	way.draw_state(false, true)
	check(way.shown == WayObject.LEAF, "a gate whose bars cannot be loaded still draws its state (%s)" % way.shown)
	way.free()
	leaves["iron_gate"] = held

func check_behind_falls(rows: Dictionary) -> void:
	for key: String in rows:
		var row: Dictionary = (rows[key] as Dictionary).duplicate(true)
		var faces: Dictionary = row["faces"]
		if not faces.has("a"):
			continue
		var other: bool = WayObject.draws_face(row, "b")
		(faces["a"] as Dictionary)["falls"] = true
		check(not WayObject.draws_face(row, "a") and WayObject.make(row, "a") == null,
				"%s: the face behind the waterfall's opening gets no WayObject" % key)
		check(WayObject.draws_face(row, "b") == other, "%s: the other face is drawn as before" % key)

func tops(way: WayObject) -> float:
	var top: float = 0.0
	for found: Node in way.find_children("*", "MeshInstance3D", true, false):
		var m := found as MeshInstance3D
		var box: AABB = (way.get_parent() as Node3D).global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		top = maxf(top, box.end.y)
	return top

func check_gatehouse(rows: Dictionary, holder: Node3D) -> void:
	var row := TypedRead.dict(rows, "1:east|2:west").duplicate(true)
	row["key"] = "11507:south|11602:north"
	row["frame"] = {"kind":"kit_gate"}
	row["leaf"] = {"kind":"plank", "material":"iron", "hinge":"a", "pivot":"left", "size":[1.1,2.6]}
	var model := HouseKitCrown.gate_model("11507:south|11602:north")
	var leaves := TypedRead.dict(model, "leaves")
	check(not TypedRead.text(model, "gatehouse").is_empty() and TypedRead.num(leaves, "half") * 2.0 >= 3.8, "The south gate's passage is as wide as the road")
	for f: String in ["a", "b"]:
		var way := WayObject.make(row, f)
		holder.add_child(way)
		way.frame_node(Callable())
		var frame := way.get_node_or_null(WayObject.FRAME_NODE) as Node3D
		check((frame != null) == (f == "a"), "Only the hinge seat carries the gatehouse")
		if frame != null:
			var box: AABB = (frame.get_child(0) as MeshInstance3D).get_aabb()
			check(box.size.x > 12.0 and box.size.y > 10.0 and box.size.z > 6.0, "The gatehouse stands higher and wider than the ring's wall")
			for open: bool in [false, true, false]:
				way.draw_state(open, true)
				check(way.shown == WayObject.LEAF and way.get_node_or_null(WayObject.FRAME_NODE) == frame, "Swinging the great leaves leaves the gatehouse in place")
				var node := way.get_node_or_null(WayObject.LEAF_NODE)
				check(node != null and WayObject.hung_leaves(node).size() == 2, "The way's door is two great leaves")
		way.free()

func check_free_frame(rows: Dictionary, holder: Node3D) -> void:
	for key: String in rows:
		var row: Dictionary = (rows[key] as Dictionary).duplicate(true)
		if str(row["drawer"]) != WayObject.DRAWER or str((row.get("leaf", {}) as Dictionary).get("kind", "none")) in ["none", ""]:
			continue
		var size: Array = (row["leaf"] as Dictionary).get("size", [1.4, 2.4])
		row["frame"] = {"kind": WayObject.FREE_FRAME, "file": "", "piece": "", "size": [float(size[0]), float(size[1])]}
		var drawn: int = 0
		for f: String in (row["faces"] as Dictionary):
			var way: WayObject = WayObject.make(row, f)
			holder.add_child(way)
			way.frame_node(Callable())
			way.draw_state(false, true)
			var frame: Node = way.get_node_or_null(WayObject.FRAME_NODE)
			if frame != null:
				drawn += 1
				var box: AABB = bounds(frame as Node3D)
				check(box.size.x > float(size[0]) and box.end.y >= float(size[1]) and box.position.y <= 0.01,
					"%s: the free frame stands on the floor, wider than its leaf and over it (%s for %s)" % [key, box.size, size])
				way.draw_state(true, true)
				check(way.get_node_or_null(WayObject.FRAME_NODE) != null and way.shown == WayObject.LEAF and WayFixture.swung_open(way), "%s: opened, the leaf swings open in its frame" % key)
			check((frame != null) == WayObject.seats(row).has(f), "%s %s: the frame is drawn where the leaf is, once a window" % [key, f])
			way.free()
		check(drawn >= 1, "%s: a leaf no course flanks stands in its own frame" % key)
		return

func check_small_rooms(rows: Dictionary, holder: Node3D) -> void:
	var looked: int = 0
	for key: String in rows:
		var row: Dictionary = rows[key]
		if str(row["drawer"]) != WayObject.DRAWER or str((row.get("leaf", {}) as Dictionary).get("kind", "none")) in ["none", ""]:
			continue
		var f: String = WayObject.hinge_of(row)
		var full: WayObject = WayObject.make(row, f)
		var small: WayObject = WayObject.make(row, f, 0.25)
		holder.add_child(full)
		holder.add_child(small)
		full.draw_state(false, true)
		small.draw_state(false, true)
		if tops(full) > 0.0:
			looked += 1
			check(is_equal_approx(tops(small), tops(full) * 0.25),
				"%s: in a room drawn at a quarter its leaf stands a quarter as tall (%.2f of %.2f)" % [key, tops(small), tops(full)])
		full.free()
		small.free()
	check(looked > 0, "leaves were measured in a room drawn smaller")

func check_creation_orders(row: Dictionary) -> void:
	const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
	for order: String in ["ways first", "door state first", "way made first, joined after"]:
		var catalogue := MapCatalogue.new()
		catalogue.room_table.add(room_record("3", {"server_id": "S3"}))
		catalogue.room_table.add(room_record("4", {"server_id": "S4"}))
		DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
		var holder := Node3D.new()
		root.add_child(holder)
		var way: WayObject = WayObject.make(row, "b")
		var doors: Node = DoorStateScript.new()
		match order:
			"ways first":
				holder.add_child(way)
				way.follow(catalogue, WayObject.doors_in(self), DiscoveryPolicy.of(catalogue))
				root.add_child(doors)
			"door state first":
				root.add_child(doors)
				holder.add_child(way)
				way.follow(catalogue, WayObject.doors_in(self), DiscoveryPolicy.of(catalogue))
			_:
				way.follow(catalogue, WayObject.doors_in(self), DiscoveryPolicy.of(catalogue))
				root.add_child(doors)
				holder.add_child(way)
		check(way.shown == WayObject.LEAF, "%s: shut, the leaf (%s)" % [order, way.shown])
		doors.call(&"read_room_info", {"id": "S4", "exits": {"s": {"flags": ["door"]}}})
		check(way.shown == WayObject.LEAF and WayFixture.swung_open(way), "%s: MUME says open, the leaf swings open (%s)" % [order, way.shown])
		doors.call(&"read_room_info", {"id": "S3", "exits": {"n": {"flags": ["door"]}}})
		check(way.shown == WayObject.LEAF and WayFixture.swung_open(way), "%s: moving to the adjacent room keeps the open leaf open (%s)" % [order, way.shown])
		doors.call(&"read_room_info", {"id": "S4", "exits": {"s": {"flags": ["door", "closed"]}}})
		check(way.shown == WayObject.LEAF and not WayFixture.swung_open(way), "%s: shut again, the leaf is back (%s)" % [order, way.shown])
		holder.free()
		doors.free()
	check(WayObject.doors_in(self) == null, "a door state gone is followed by no way")

func check_unstamped(rows: Dictionary) -> void:
	var plain: Dictionary = rows["1:east|2:west"]
	check(WayObject.refusal(plain).is_empty() and WayObject.make(plain, "a") != null, "a stamped row is drawn")
	var no_wall: Dictionary = plain.duplicate(true)
	no_wall["key"] = "1:east|2:west (no wall)"
	(no_wall["faces"]["b"] as Dictionary).erase("wall")
	check(not WayObject.refusal(no_wall).is_empty() and WayObject.make(no_wall, "a") == null, "a row with a face without its wall: refused")
	var no_depth: Dictionary = plain.duplicate(true)
	no_depth["key"] = "1:east|2:west (no depth)"
	(no_depth["faces"]["a"]["window"] as Dictionary).erase("depth")
	check(WayObject.make(no_depth, "a") == null, "a row with a window without its depth: refused")
	var no_seat: Dictionary = plain.duplicate(true)
	no_seat["key"] = "1:east|2:west (no seat)"
	(no_seat["leaf"] as Dictionary).erase("hinge")
	check(WayObject.hinge_of(no_seat).is_empty() and WayObject.make(no_seat, "a") == null and WayObject.make(no_seat, "b") == null,
			"a leaf with no seat: refused, never face a")
	var doorless: Dictionary = rows["9:west|10:east"]
	check(WayObject.make(doorless, "a") != null, "a doorless way needs no seat")
	var open_land: Dictionary = plain.duplicate(true)
	for f: String in ["a", "b"]:
		open_land["faces"][f]["wall"] = "none"
		open_land["faces"][f]["window"]["depth"] = 0.0
	var own: WallKits.Leaf = WallKits.leaf_of("dwarven_hall", "")
	if own == null:
		return
	open_land["leaf"]["file"] = own.path.trim_prefix("res://assets/").trim_suffix(".glb")
	var way: WayObject = WayObject.make(open_land, "a")
	root.add_child(way)
	way.draw_state(false, true)
	var box: AABB = bounds(way)
	check(way.shown == WayObject.LEAF and box.size.z >= WayObject.LEAF_DEPTH - 0.01, "a leaf where nothing stands keeps its own thickness: %s" % box)
	way.free()

func build_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {}, {"area": "Delving"})
	for pair: Array in [["1", "east", "2"], ["2", "west", "1"]]:
		map.room_table.set_exit(pair[0], pair[1], {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "door", "outgoing": [pair[2]]})
	return map

func check_looks() -> void:
	var map: MapCatalogue = build_map()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["regions"]["delving"] = {"culture": "dwarven", "masonry": "worked", "sky": "underground"}
	overlay.data["areas"]["Delving"] = {"region": "delving"}
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	RoomMaterials.dress(view, map, overlay)
	var doors := FakeDoors.new()
	root.add_child(doors)
	var cases: Dictionary = {
		"kit": [{"kind": "kit", "material": "stone"}, "dwarven"],
		"slab": [{"kind": "slab", "material": "stone"}, ""],
		"thicket": [{"kind": "thicket", "material": "growth", "growth": {"style": "", "tall": 0.0, "thorny": false}}, ""],
		"plug": [{"kind": "plug", "material": "stone"}, ""]}
	for word: String in cases:
		var leaf: Dictionary = WayFixture.leaf_as_baked((cases[word][0] as Dictionary).duplicate(), str(cases[word][1]))
		var way: WayObject = WayFixture.hang(view, map, doors, WayFixture.row_of(view, 2, "2", leaf), overlay)
		check(way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty(), "a %s row shows a leaf: %s" % [word, way.shown])
		check(WayFixture.looked(way), "a %s row draws its look's pieces, not a plain board: %s" % [word,
				WayFixture.pieces(way).map(func(piece: MeshInstance3D) -> String: return str(piece.name))])

func within_window(box: AABB, window: Vector3) -> bool:
	const TOLERANCE: float = 0.02
	return box.position.x >= -window.x * 0.5 - TOLERANCE and box.end.x <= window.x * 0.5 + TOLERANCE and box.position.y >= -TOLERANCE \
			and box.end.y <= window.y + TOLERANCE

func doorway_half(cover: Dictionary) -> float:
	var gate: Mesh = CaveKit.mesh("gate", str(cover.get("family", "")), str(cover.get("kit", "")))
	return gate.get_aabb().size.z * 0.5 if gate != null else 0.0

func in_own_half(box: AABB, half: float) -> bool:
	const TOLERANCE: float = 0.02
	return half > 0.0 and box.position.z >= -half - TOLERANCE and box.end.z <= TOLERANCE

func front_coverage(mesh: Mesh, window: Vector2) -> float:
	var fronts: Array[PackedVector2Array] = []
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for t: int in range(0, order.size() - 2, 3):
			if normals[order[t]].z + normals[order[t + 1]].z + normals[order[t + 2]].z < 0.0:
				fronts.append(PackedVector2Array([Vector2(points[order[t]].x, points[order[t]].y), Vector2(points[order[t + 1]].x, points[order[t + 1]].y),
						Vector2(points[order[t + 2]].x, points[order[t + 2]].y)]))
	var steps: int = 24
	var hit: int = 0
	for i: int in steps:
		for j: int in steps:
			var at := Vector2((i + 0.5) / steps * window.x - window.x * 0.5, (j + 0.5) / steps * window.y)
			for tri: PackedVector2Array in fronts:
				if Geometry2D.point_is_inside_triangle(at, tri[0], tri[1], tri[2]):
					hit += 1
					break
	return float(hit) / float(steps * steps)

func check_kit_fronts() -> void:
	var window := Vector2(2.7, 3.4)
	var open: Dictionary = WayFixture.row_between("41", 1, "42", {"kind": "none"}, true, window.x, window.y, 0.6)
	var curtained: Dictionary = WayFixture.row_between("43", 1, "44", {"kind": "curtain", "material": "cloth", "hinge": "b"}, true, window.x, window.y, 0.6)
	var leaf_face: float = -WayObject.leaf_end(curtained, "b")
	var said: PackedStringArray = []
	for pair: Array in [["worked", "elven"], ["worked", "dwarven"], ["worked", "mannish"], ["worked", "orcish"], ["worked", "orcish_hewn"], ["natural", ""]]:
		var name: String = "%s %s" % pair
		var wall: Mesh = CaveKit.mesh("wall", str(pair[0]), str(pair[1]))
		var half: float = doorway_half({"family": pair[0], "kit": pair[1]})
		check(WallKits.available(str(pair[0])) and wall != null and half > 0.0, "the %s kit's wall and doorway piece are there to cut a cover from" % name)
		if wall == null or half <= 0.0:
			continue
		for row: Dictionary in [open, curtained]:
			var span: Vector2 = WayObject.cover_span(row, "a", half)
			var cut: ArrayMesh = WayObject.cut_to_window(wall, window, span)
			var box: AABB = cut.get_aabb() if cut != null else AABB()
			var share: float = front_coverage(cut, window) if cut != null else 0.0
			var behind: bool = row == curtained
			said.append("%s%s z %.2f..%.2f %.0f%%" % [name, " behind a curtain" if behind else "", box.position.z, box.end.z, share * 100.0])
			check(in_own_half(box, half), "a %s kit cover lies in its face's half of the doorway piece (%.2f deep), in neither room: %s" % [name, half, box])
			check(not behind or box.end.z <= leaf_face + 0.001, "a %s kit cover stops before the other face's curtain at %.2f: %s" % [name, leaf_face, box])
			check(share >= 0.95, "a %s kit cover shows the wall's front to the face's own room over the whole opening: %.1f%%" % [name, share * 100.0])
	print("kit cover depths and fronts: ", ", ".join(said))

func ring_row(secret_both: bool, wide: float, high: float, spans: Array, scale_to: float, path: String) -> Dictionary:
	var row: Dictionary = WayFixture.row_between("47", 3, "48", {"kind": "slab", "material": "stone"}, true, 3.0, 3.2, 0.6, secret_both)
	for i: int in 2:
		var face: Dictionary = row["faces"][["a", "b"][i]]
		face["cover"] = {"of": "ring", "path": path, "scale": scale_to, "width": wide, "height": high, "foot": -0.25, "span": spans[i],
			"turned": i == 0, "shade": 2}
	return row

func depth_under(wall: Mesh, height: float) -> float:
	var bounds: AABB = wall.get_aabb()
	var far: float = bounds.position.z
	for surface: int in range(wall.get_surface_count()):
		var points: PackedVector3Array = GpuReadback.arrays(wall, surface)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			if point.y - bounds.position.y <= height:
				far = maxf(far, point.z)
	return far - bounds.position.z

func check_ring_covers() -> void:
	const PATH: String = "res://assets/props/meshy-p1/Wall_Ashlar_Straight.glb"
	const SCALE_TO: float = 2.4
	const HIGH: float = 6.5
	var wall: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + PATH.trim_prefix("res://assets/").trim_suffix(".glb"), PATH)
	check(wall != null, "the ring wall's model is there to cut a cover from")
	if wall == null:
		return
	var deep: float = wall.get_aabb().size.z * SCALE_TO
	var standing: float = depth_under(wall, HIGH / SCALE_TO) * SCALE_TO
	for wide: float in [2.0, 7.4, 13.0]:
		for secret_both: bool in [false, true]:
			var row: Dictionary = ring_row(secret_both, wide, HIGH, [[-deep, 0.0], [0.0, deep]], SCALE_TO, PATH)
			for i: int in 2:
				var f: String = ["a", "b"][i]
				var said: String = "ring cover %.1f wide, both secret %s, face %s" % [wide, secret_both, f]
				check(WayObject.filling(row, f, false, false) == WayObject.COVER, "%s: unfound it closes the way from both rooms" % said)
				check(WayObject.filling(row, f, false, true) != WayObject.COVER, "%s: found it is gone" % said)
				var way: WayObject = WayObject.make(row, f)
				root.add_child(way)
				way.draw_state(false, false)
				var piece := way.find_child("CoverPiece", true, false) as MeshInstance3D
				check(piece != null, "%s: the wall's own piece stands" % said)
				if piece != null:
					var scales: Vector3 = piece.transform.basis.get_scale()
					check(scales.is_equal_approx(Vector3.ONE * SCALE_TO), "%s: one scale, the wall's: %s" % [said, scales])
					var box: AABB = piece.transform * piece.mesh.get_aabb()
					check(absf(box.size.x - wide) < 0.02 and absf(box.position.y + 0.25) < 0.02 and box.end.y > 5.5 and box.end.y < 6.27,
							"%s: as wide as asked, from its foot to the wall's height: %s" % [said, box])
					check(absf(box.position.z - (-standing if i == 0 else 0.0)) < 0.03 and absf(box.size.z - standing) < 0.03,
							"%s: as deep as the wall is at that height, %.2f, flush: %s" % [said, standing, box])
				way.free()
	var bounds_of: AABB = wall.get_aabb()
	var across := Vector2(bounds_of.position.z, bounds_of.end.z)
	var low: float = bounds_of.size.y * 0.5
	var upper: AABB = WayObject.cut_to_window(wall, Vector2(1.0, low), across, low, 1, true).get_aabb()
	check(absf(upper.position.y) < 0.01 and absf(upper.size.y - low) < 0.01, "a wall cut from below keeps its upper part, laid on the cut: %s" % upper)
	var open_cut: ArrayMesh = WayObject.cut_to_window(wall, Vector2(1.0, low), across)
	var closed_cut: ArrayMesh = WayObject.cut_to_window(wall, Vector2(1.0, low), across, 0.0, 1, true)
	check(closed_cut.get_faces().size() > open_cut.get_faces().size() and closed_cut.get_aabb().is_equal_approx(open_cut.get_aabb()), "a closed cut has caps inside the same box")

func check_run_behind_a_course() -> void:
	const PATH: String = "res://assets/props/meshy-p1/Wall_Ashlar_Straight.glb"
	var row: Dictionary = ring_row(true, 5.4, 2.4, [[-0.44, 0.0], [0.0, 0.44]], 1.0, PATH)
	var run: Dictionary = row["faces"]["b"]["cover"]
	row["faces"]["b"]["cover"] = {"of": "course", "kind": "fence", "mesh": "fence", "piece": "", "colour": "", "stones": [], "behind": run}
	var way: WayObject = WayObject.make(row, "b")
	root.add_child(way)
	way.draw_state(false, false)
	var behind: Node = way.find_child("Behind", true, false)
	check(behind != null and behind.find_child("CoverPiece", false, false) != null, "unfound, the ring's run stands behind the face's own course")
	way.draw_state(false, true)
	await process_frame
	check(way.find_child("Behind", true, false) == null, "found, the run behind the course is gone")
	way.free()

func check_own_bay() -> void:
	const PATH: String = "res://assets/props/meshy-p1/Wall_Ashlar_Straight.glb"
	const DEEP: float = 3.1
	const REACH: float = 0.5
	var row: Dictionary = ring_row(false, 7.4, 6.5, [[-DEEP, 0.0], [0.0, DEEP]], 2.4, PATH)
	row["faces"]["b"]["cover"]["bay"] = {"of": "kit", "family": "worked", "kit": "numenorean", "reach": [REACH, 0.15], "width": 4.0, "height": 4.15}
	for f: String in ["a", "b"]:
		var way: WayObject = WayObject.make(row, f)
		root.add_child(way)
		way.draw_state(false, false)
		var own: Node = way.find_child("OwnBay", true, false)
		check((own != null) == (f == "b"), "face %s: the room with a gap in its own kit wall sees its own bay, the other face the ring's wall" % f)
		var piece: MeshInstance3D = own.find_child("CoverPiece", true, false) as MeshInstance3D if own != null else null
		if f == "b":
			check(piece != null, "the bay is a piece of the room's kit")
		if piece != null:
			var box: AABB = piece.transform * piece.mesh.get_aabb()
			check(absf(box.size.x - 4.0) < 0.02 and absf(box.position.y) < 0.02 and box.end.y > 4.0 and box.end.y < 4.17, "the bay fills the wall's gap: %s" % box)
			check(box.position.z >= -REACH - 0.02 and box.end.z <= 0.02, "the bay stands in the wall's own line, the ring's wall outside it: %s" % box)
			check(front_coverage(piece.mesh, Vector2(4.0, 4.15)) >= 0.95, "no niche is left open in the bay")
		way.draw_state(false, true)
		check(way.find_child("OwnBay", true, false) == null or way.shown != WayObject.COVER, "face %s: once found the bay is gone" % f)
		way.free()

func check_leaning_ring_cover() -> void:
	const PATH: String = "res://assets/props/meshy-urgent/Palisade_Run_Village.glb"
	var mesh: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + PATH.trim_prefix("res://assets/").trim_suffix(".glb"), PATH)
	var wide: float = mesh.get_aabb().size.x
	var cover: Dictionary = {"of": "ring", "path": PATH, "scale": 1.0, "width": wide, "height": 2.4, "foot": 0.0, "rise": 0.3, "span": [2.0, 2.44],
		"turned": true, "shade": 2}
	var way := WayObject.new()
	var node := Node3D.new()
	way.ring_cover(node, cover)
	var piece := node.get_node_or_null("CoverPiece") as MeshInstance3D
	var feet := Vector2(INF, INF)
	if piece != null:
		for surface: int in range(piece.mesh.get_surface_count()):
			for vertex: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = piece.transform * vertex
				if at.x < -wide * 0.45:
					feet.x = minf(feet.x, at.y)
				elif at.x > wide * 0.45:
					feet.y = minf(feet.y, at.y)
	check(absf(feet.y - feet.x - 0.3 * 0.95) < 0.08, "a leaning ring cover's foot rises from one neighbour's to the other's: %s" % feet)
	node.free()
	way.free()

func check_stretched_ring_cover() -> void:
	const PATH: String = "res://assets/props/meshy-urgent/Palisade_Run_Village.glb"
	const STRETCH: float = 1.36
	var mesh: Mesh = CaveKit.loaded(CaveKit.DRAWN_KEY + PATH.trim_prefix("res://assets/").trim_suffix(".glb"), PATH)
	var wide: float = mesh.get_aabb().size.x * STRETCH
	var cover: Dictionary = {"of": "ring", "path": PATH, "scale": 1.0, "stretch": STRETCH, "width": wide, "height": 2.4, "foot": 0.0, "span": [2.0, 2.44],
		"turned": false, "shade": 2}
	var way := WayObject.new()
	var node := Node3D.new()
	way.ring_cover(node, cover)
	var piece := node.get_node_or_null("CoverPiece") as MeshInstance3D
	var box: AABB = piece.transform * piece.mesh.get_aabb() if piece != null else AABB()
	check(piece != null and is_equal_approx(piece.transform.basis.get_scale().x, STRETCH), "a stretched ring cover is stretched along the wall as its neighbours are")
	check(absf(box.size.x - wide) < 0.02 and absf(box.size.y - 2.4) < 0.02, "a stretched ring cover is as wide and as high as it says: %s" % box)
	node.free()
	way.free()

func check_cuts_of_stand_ins() -> void:
	const PATH: String = "res://assets/props/meshy-p1/Wall_Ashlar_Straight.glb"
	var key: String = CaveKit.DRAWN_KEY + PATH.trim_prefix("res://assets/").trim_suffix(".glb")
	var real: Mesh = CaveKit.loaded(key, PATH)
	var cover: Dictionary = {"of": "ring", "path": PATH, "scale": 2.4, "width": 5.3, "height": 5.9, "foot": -0.25, "span": [0.0, 3.1], "turned": false, "shade": 2}
	CaveKit._cache[key] = KitLoad.stand_in_mesh(PATH)
	var early: Array = WayObject.ring_cut(cover)
	CaveKit._cache[key] = real
	var late: Array = WayObject.ring_cut(cover)
	check(early.size() == 3 and KitLoad.paths_of(early[1] as Mesh).has(PATH), "a cut made from a stand-in says which model it waits for")
	check(late.size() == 3 and late[0] == real and late[1] != early[1] and not ModelMeshes.is_stand_in(late[1] as Mesh), "the model's own cut follows the stand-in's")
	check(WayObject.ring_cut(cover)[1] == late[1], "the model's cut is kept")

func own_gate_row(leaf_path: String, wall_path: String, secret: bool) -> Dictionary:
	var row: Dictionary = WayFixture.row_between("47", 3, "48", {"kind": "palisade_gate", "material": "timber"}, true, OWN_GATE.x, OWN_GATE.y, 1.0, secret)
	var stands: Dictionary = {}
	for i: int in 2:
		var f: String = ["a", "b"][i]
		var face: Dictionary = row["faces"][f]
		face["frame"] = ["space:town", "space:ruins"][i]
		face["wall"] = "course:palisade"
		face["secret"] = secret
		face["covered"] = secret
		face["cover"] = {"of": "ring", "path": wall_path, "scale": 1.0, "width": 7.93, "height": 5.0, "foot": 0.0, "span": [[0.0, OWN_GATE_DEEP], [-OWN_GATE_DEEP, 0.0]][i], "turned": i == 1, "shade": 2} \
				if secret else null
		stands[f] = {"out": [OWN_GATE_DEEP * 0.5, -OWN_GATE_DEEP * 0.5][i], "foot": -0.02, "turned": i == 1}
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/gate_assembly.json"))
	var rows: Dictionary = (said as Dictionary)["assemblies"]
	var leaves: Dictionary = (rows[OWN_GATE_ROW] as Dictionary)["leaves"]
	row["leaf"]["hung"] = {"path": leaf_path, "shade": 2, "size": [OWN_GATE.x, OWN_GATE.y, 0.5], "offset": leaves["offset"], "stands": stands, "leaves": [leaves["left"], leaves["right"]]}
	return row

func hung_boxes(way: WayObject) -> Array[AABB]:
	var out: Array[AABB] = []
	for leaf: MeshInstance3D in WayObject.hung_leaves(way):
		out.append(leaf.transform * leaf.mesh.get_aabb())
	return out

func shut_shapes(way: WayObject) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for found: Node in way.find_children("*", "CollisionShape3D", true, false):
		if not (found as CollisionShape3D).disabled:
			out.append(found as CollisionShape3D)
	return out

func check_own_gate() -> void:
	const LEAF: String = "res://assets/props/meshy-fornost-gate/Gate_Leaf.glb"
	const WALL: String = "res://assets/props/meshy-fornost-gate/Gate_Palisade.glb"
	var town: Array[float] = [-1.0, 1.0]
	for secret: bool in [false, true]:
		var row: Dictionary = own_gate_row(LEAF, WALL, secret)
		check(WayRecords.hangs_own_gate(row, "a") and WayRecords.hangs_own_gate(row, "b") and WayObject.seats(row) == ["a", "b"], "a gate between two spaces hangs in both")
		var places: Array[Transform3D] = []
		for i: int in 2:
			var f: String = ["a", "b"][i]
			var said: String = "own gate, secret %s, face %s" % [secret, f]
			var way: WayObject = WayObject.make(row, f)
			root.add_child(way)
			way.draw_state(false, false)
			if secret:
				check(way.shown == WayObject.COVER and WayObject.hung_leaves(way).is_empty() and way.get_node_or_null(WayObject.LEAF_NODE) == null, "%s: unfound no leaf shows" % said)
				check(way.find_children("*", "MeshInstance3D", true, false).size() == 1, "%s: unfound one run of the wall stands and nothing else" % said)
				var run: AABB = bounds(way)
				check(absf(run.size.x - 7.93) < 0.05 and absf(run.size.y - 5.0) < 0.05 and absf(run.size.z - OWN_GATE_DEEP) < 0.05 and absf(run.get_center().z + town[i] * OWN_GATE_DEEP * 0.5) < 0.05,
						"%s: the run stands at its own size on the wall's line: %s" % [said, run])
				check(shut_shapes(way).size() == 1, "%s: unfound the way is shut" % said)
			way.draw_state(false, true)
			var shut: Array[AABB] = hung_boxes(way)
			check(way.shown == WayObject.LEAF and shut.size() == 2 and way.get_node_or_null(WayObject.COVER_NODE) == null, "%s: found both leaves hang there" % said)
			if shut.size() != 2:
				way.free()
				continue
			var both: AABB = shut[0].merge(shut[1])
			check(absf(both.size.x - OWN_GATE.x) < 0.05 and absf(both.get_center().x) < 0.03 and absf(both.end.y - OWN_GATE.y) < 0.05, "%s: shut they fill the opening: %s" % [said, both])
			check(absf(shut[0].intersection(shut[1]).size.x) < 0.06, "%s: shut they meet in the middle" % said)
			var barred: Array[CollisionShape3D] = shut_shapes(way)
			check(barred.size() == 1 and (barred[0].shape as BoxShape3D).size.is_equal_approx(Vector3(OWN_GATE.x, OWN_GATE.y, 0.5)), "%s: shut one box closes the opening" % said)
			if not barred.is_empty():
				check(absf(barred[0].position.z - both.get_center().z) < 0.05, "%s: the box stands where the leaves stand" % said)
			for leaf: MeshInstance3D in WayObject.hung_leaves(way):
				check(Door.of(leaf).fixed, "%s: whoever opens it, it turns one way" % said)
				places.append(leaf.transform)
			way.draw_state(true, true)
			check(shut_shapes(way).is_empty(), "%s: open nothing bars the way" % said)
			for box: AABB in hung_boxes(way):
				check(absf(box.get_center().x) > 1.9 and box.get_center().z * town[i] > 0.4, "%s: open each leaf stands at its post, turned into the town: %s" % [said, box])
			way.draw_state(false, true)
			check(hung_boxes(way)[0].is_equal_approx(shut[0]) and shut_shapes(way).size() == 1, "%s: shut again it is as before" % said)
			way.free()
		var across := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		check(places.size() == 4 and (across * places[2]).is_equal_approx(places[0]) and (across * places[3]).is_equal_approx(places[1]), "both rooms see the leaves in one place")

func check_town_face_gate() -> void:
	const LEAF: String = "res://assets/props/meshy-fornost-gate/Gate_Leaf.glb"
	var row: Dictionary = own_gate_row(LEAF, "", false)
	row["drawer"] = "model:space:ruins"
	row["frame"] = {"kind": "none", "file": "", "piece": ""}
	row["leaf"].erase("hinge")
	row["leaf"]["hung"]["stands"].erase("a")
	row["faces"]["a"].merge({"frame": "world", "wall": "none", "leafless": true, "secret": true}, true)
	row["faces"]["b"]["secret"] = true
	check(WayObject.seats(row) == ["b"] and not WayRecords.hangs_own_gate(row, "a") and WayRecords.hangs_own_gate(row, "b"), "a town shown as its model outside hangs its gate on its own face alone")
	check(WayObject.make(row, "a") == null, "the face that shows the model has no leaf, no cover and no shape of the way's")
	check(WayObject.filling(row, "b", false, false) == WayObject.LEAF, "a gate the room's words name stands shut before anyone finds it")
	var way: WayObject = WayObject.make(row, "b")
	root.add_child(way)
	way.draw_state(false, false)
	var shut: Array[AABB] = hung_boxes(way)
	check(shut.size() == 2 and shut_shapes(way).size() == 1, "town face: shut both leaves hang and one box bars the way")
	way.draw_state(true, false)
	check(shut_shapes(way).is_empty(), "town face: open nothing bars the way")
	for box: AABB in hung_boxes(way):
		check(absf(box.get_center().x) > 1.9 and box.get_center().z > 0.4, "town face: open each leaf stands at its post, turned into the town: %s" % box)
	way.free()

func check_leaf_by_the_jamb() -> void:
	check(is_equal_approx(WayLooks.seat_depth({"near": -0.1, "opening": {"depth": 1.3}}), -0.2) and is_equal_approx(WayLooks.seat_depth({"opening": {"depth": 1.3}}), 1.3),
			"a leaf stands where the baked jamb of its face is, by its opening's half depth where the bake measured none")
	var row: Dictionary = WayFixture.row_between("45", 1, "46", {"kind": "plank", "material": "timber", "hinge": "b"}, true, 2.7, 3.4, 0.6)
	for near: float in [-0.1, 0.02, 0.43]:
		row["faces"]["b"]["window"]["near"] = near
		var span: Vector2 = WayObject.cover_span(row, "a", 0.5)
		check(span.y <= 0.0 and span.y <= near - WayObject.thickness_of(row, "b") and span.x <= span.y - WayObject.COVER_THIN + 0.001,
				"a cover ends before the leaf hung %.2f into the other room: %s" % [near, span])

func check_support_beam() -> void:
	var piece: Vector3 = Vector3(0.96, 0.33, 0.23)
	var box: AABB = AABB(-piece * 0.5, piece)
	check(WayObject.beam_lies(piece), "a beam longer along x lies")
	var narrow: Vector2 = Vector2(1.2, 2.8)
	var wide_low: Vector2 = Vector2(14.0, 0.9)
	check(WayObject.beam_count(piece, narrow) == 1, "a narrow opening takes one beam length")
	var many: int = WayObject.beam_count(piece, wide_low)
	check(many > 1, "a very wide, low opening takes several beam lengths (%d)" % many)
	for opening: Vector2 in [narrow, wide_low]:
		var count: int = WayObject.beam_count(piece, opening)
		var scale: float = WayObject.beam_scale(piece, opening, count)
		var made: Array[Transform3D] = WayObject.beam_transforms(box, opening, 0.0)
		check(made.size() == count, "the beam's pieces are its fewest lengths (%d)" % made.size())
		var left: float = INF
		var right: float = -INF
		for at: Transform3D in made:
			var axes: Vector3 = at.basis.get_scale()
			check(axes.is_equal_approx(Vector3.ONE * scale), "each beam length scales evenly on all axes (%s for %.3f)" % [axes, scale])
			var placed: AABB = at * box
			check(is_equal_approx(placed.end.y, opening.y), "a beam length's top edge touches the opening's top (%.3f of %.3f)" % [placed.end.y, opening.y])
			check(placed.size.y <= opening.y / 3.0 + 0.0001,
					"a beam length is at most a third of the opening's height tall (%.3f of %.3f)" % [placed.size.y, opening.y])
			left = minf(left, placed.position.x)
			right = maxf(right, placed.end.x)
		check(absf(left - (-opening.x * 1.1 * 0.5)) < 0.001 and absf(right - opening.x * 1.1 * 0.5) < 0.001,
				"the lengths end to end span the opening's width times 1.1 (%s..%s)" % [left, right])
		check(absf(left + right) < 0.001, "the beam's middle is on the opening's middle (%.4f)" % (left + right))
		check(absf(scale * piece.x - (opening.x * 1.1) / float(count)) < 0.0001, "each length fills its share of the span")
	var standing_piece: Vector3 = Vector3(0.06, 1.0, 0.05)
	var standing_box: AABB = AABB(-standing_piece * 0.5, standing_piece)
	var standing: Transform3D = WayObject.beam_transforms(standing_box, narrow, 0.0)[0]
	var standing_placed: AABB = standing * standing_box
	check(is_equal_approx(standing_placed.end.y, narrow.y) and absf(standing_placed.size.x - narrow.x) < 0.001,
			"a beam longer along y is turned on its side and spans the opening (%s)" % standing_placed)

func check_support_keeps_a_secret() -> void:
	var row: Dictionary = WayFixture.row_between("45", 1, "46", {"kind": "plank", "material": "timber", "hinge": "a"}, true, 2.0, 3.0, 0.6)
	row["faces"]["b"].merge({"secret": true, "covered": true, "cover": row["faces"]["a"]["cover"]}, true)
	row["faces"]["a"].merge({"secret": false, "covered": false, "cover": null}, true)
	var way: WayObject = WayObject.make(row, "a")
	root.add_child(way)
	var support := Node3D.new()
	support.name = WayObject.SUPPORT_NODE
	way.add_child(support)
	way.draw_state(false, false)
	InsideOnly.follow(way.get_tree(), "46")
	check(not support.visible, "the posts of a way nobody found are not seen from the room it is hidden in")
	InsideOnly.follow(way.get_tree(), "45")
	check(support.visible, "the room the way is open in sees its posts")
	for state: Array in [[false, true], [true, false]]:
		way.draw_state(false, false)
		InsideOnly.follow(way.get_tree(), "46")
		way.draw_state(state[0], state[1])
		InsideOnly.follow(way.get_tree(), "46")
		check(support.visible, "found or open, both rooms see the posts: %s" % [state])
	way.free()

func check_both_secret() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for leaf: String in ["none", "slab"]:
		var row: Dictionary = WayFixture.row_between("51", 1, "52", {"kind": leaf, "material": "stone"}, true, 1.4, 2.4, 0.6, true)
		var boxes: Array[AABB] = []
		for f: String in ["a", "b"]:
			var way: WayObject = WayObject.make(row, f)
			holder.add_child(way)
			way.draw_state(false, false)
			check(way.shown == WayObject.COVER and not WayFixture.pieces(way, WayObject.COVER_NODE).is_empty(), "both faces secret (%s), face %s: its cover" % [leaf, f])
			boxes.append(bounds(way))
		var half: float = float(row["faces"]["a"]["cover"]["reach"][0])
		check(in_own_half(boxes[0], half) and in_own_half(boxes[1], half), "both faces secret (%s): each cover stays in its own half, in neither room: %s" % [leaf, boxes])
		check(boxes[0].end.z <= -boxes[1].end.z + 0.001, "both faces secret (%s): the two covers meet back to back on the side line, never overlapping: a %s, b %s"
				% [leaf, boxes[0], boxes[1]])
	holder.free()

func course_half(cover: Dictionary) -> float:
	var laid: Node3D = sides.course_stones(cover.get("stones", []))
	if laid == null:
		return 0.0
	var half: float = (laid.get_meta(&"box") as AABB).size.z * 0.5
	laid.free()
	return half

func course_holder() -> Node3D:
	var view := MapRoomView.new()
	view.course_stones = sides.course_stones
	root.add_child(view)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	return holder

func laid_wall(mesh_name: String, width: float, top: float, rows: int, colour: String) -> Array:
	var stones: Array = []
	var each: float = top / rows
	for course: int in rows:
		var count: int = 5 - course % 2
		for i: int in count:
			var wide: float = width / count
			stones.append([mesh_name, 0, -width * 0.5 + wide * (i + 0.5), each * course, 0.0, wide, each, 0.03 * (i - 2), colour])
	return stones

func wall_cover(kind: String, mesh_name: String, colour: String) -> Dictionary:
	return {"of": "course", "kind": kind, "mesh": mesh_name, "piece": 0.6, "colour": colour, "stones": laid_wall(mesh_name, 2.95, 1.79, 3, colour)}

func stone_cover() -> Dictionary:
	return {"of": "course", "kind": "drystone_wall", "mesh": "field_wall", "piece": 0.6, "colour": "9a9486", "stones": [
		["field_wall_short", 1, -0.738, 0.0, 0.0, 1.475, 1.79, 0.0, "58544c"], ["field_wall_short", 1, 0.738, 0.0, 0.0, 1.475, 1.79, 3.1416, "605c54"]]}

func check_course_halves() -> void:
	var holder: Node3D = course_holder()
	var said: PackedStringArray = []
	for cover: Dictionary in [stone_cover(), wall_cover("hedgerow", "thicket", "3f6232")]:
		var half: float = course_half(cover)
		check(half > 0.0, "the %s course's own piece is there to continue it" % cover["kind"])
		for both: bool in [false, true]:
			var row: Dictionary = covered_row(cover, [1.74, 1.79])
			if both:
				row["faces"]["b"]["cover"] = cover
				row["faces"]["b"]["covered"] = true
				row["faces"]["b"]["secret"] = true
				row["faces"]["b"]["wall"] = row["faces"]["a"]["wall"]
				row["faces"]["b"]["flanks"] = [1.74, 1.79]
			var boxes: Array[AABB] = []
			for f: String in (["a", "b"] if both else ["a"]):
				var way: WayObject = WayObject.make(row, f)
				holder.add_child(way)
				way.draw_state(false, false)
				boxes.append(bounds(way))
				check(way.shown == WayObject.COVER and in_own_half(boxes[-1], half),
						"a %s cover of face %s (both %s) lies in its own half of the course (%.2f deep), in neither room: %s" % [cover["kind"], f, both, half, boxes[-1]])
			said.append("%s%s z %.2f..%.2f" % [cover["kind"], " both" if both else "", boxes[0].position.z, boxes[0].end.z])
			if both:
				check(boxes[0].end.z <= -boxes[1].end.z + 0.02 and absf(boxes[0].position.z + half) < 0.05 and absf(boxes[1].position.z + half) < 0.05,
						"both faces of a %s covered: the two halves meet on the side line and make the course's full depth: %s" % [cover["kind"], boxes])
	print("course cover depths: ", ", ".join(said))
	holder.get_parent().free()

func dict_without(source: Dictionary, field: String) -> Dictionary:
	var out: Dictionary = source.duplicate(true)
	out.erase(field)
	return out

func plain_boxes(node: Node) -> Array[String]:
	var out: Array[String] = []
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		if (found as MeshInstance3D).mesh is BoxMesh:
			out.append(str(found.name))
	return out

func covered_row(cover: Dictionary, flanks: Array = []) -> Dictionary:
	var row: Dictionary = WayFixture.row_between("21", 1, "22", {"kind": "field_gate", "material": "timber", "size": [2.95, 1.4]}, true, 2.95, 1.4, 0.6)
	row["faces"]["a"]["cover"] = cover
	row["faces"]["a"]["covered"] = true
	row["faces"]["a"]["wall"] = "course:" + str(cover.get("kind", "")) if str(cover["of"]) == "course" else "kit"
	if not flanks.is_empty():
		row["faces"]["a"]["flanks"] = flanks
	return row

func check_only_made_things_are_prepared() -> void:
	var plain: Dictionary = WayFixture.row_between("21", 1, "22", {"kind": "plank"})
	check(not WayObject.makes_meshes(plain), "a plank door in a plain wall needs nothing made ahead")
	check(not WayObject.makes_meshes({}) and not WayObject.makes_meshes({"faces": {"a": null}, "leaf": null}), "a row with nothing in it needs nothing made ahead")
	var hung: Dictionary = own_gate_row("res://assets/props/meshy-fornost-gate/Gate_Leaf.glb", "res://assets/props/meshy-fornost-gate/Gate_Palisade.glb", false)
	hung["leaf"]["kind"] = "plank"
	var made: Dictionary[String, Dictionary] = {
		"a kit cover": WayFixture.row_between("21", 1, "22", {"kind": "plank"}, true),
		"a course cover": covered_row(stone_cover()),
		"a ring cover": ring_row(true, 3.0, 3.2, [[0.0, 1.0], [-1.0, 0.0]], 1.0, "res://assets/props/meshy-fornost-gate/Gate_Palisade.glb"),
		"a gate of its own": hung,
		"a curtain on one face": WayFixture.row_between("21", 1, "22", {"kind": "plank", "per_face": {"b": {"kind": "curtain"}}}),
	}
	for kind: String in WayObject.PREPARED_LEAVES:
		made["a %s" % kind] = WayFixture.row_between("21", 1, "22", {"kind": kind})
	for said: String in made:
		check(WayObject.makes_meshes(made[said]), "%s is made ahead of the first look at it" % said)

func check_half_covered_door() -> void:
	for open_face: String in ["a", "b"]:
		var hidden: String = "b" if open_face == "a" else "a"
		var row: Dictionary = WayFixture.row_between("21", 1, "22", {"kind": "plank", "material": "timber", "hinge": open_face}, true, 1.4, 2.4, 0.6, true)
		row["faces"][open_face].merge({"covered": false, "cover": null}, true)
		check(WayObject.filling(row, open_face, false, false) == WayObject.LEAF and WayObject.filling(row, hidden, false, false) == WayObject.COVER,
				"a secret one room names shows its leaf there and its cover in the other room (%s open)" % open_face)
		check(WayObject.filling(row, open_face, false, true) == WayObject.LEAF and WayObject.filling(row, hidden, false, true) == WayObject.NOTHING,
				"found, the one leaf stands for both rooms (%s open)" % open_face)
		row["faces"][open_face]["cover"] = row["faces"][hidden]["cover"]
		check(WayObject.filling(row, open_face, false, false) == WayObject.LEAF,
				"a secret face that is not covered shows its leaf though its row still holds a cover (%s open)" % open_face)

func check_hand_open_face() -> void:
	var row: Dictionary = WayFixture.row_between("21", 1, "22", {"kind": "boulder", "material": "rock", "size": [1.1, 2.6]}, false, 1.1, 2.6)
	row["faces"]["b"]["frame"] = "space:den"
	row["leaf"]["hinge"] = "b"
	check(WayObject.hangs_leaf(row, "a") and WayObject.hangs_leaf(row, "b"), "a way between two frames shows its leaf in both")
	row["faces"]["a"]["secret"] = true
	row["faces"]["a"]["leafless"] = true
	check(not WayObject.hangs_leaf(row, "a") and WayObject.hangs_leaf(row, "b"), "a face a hand states open hangs no leaf, the inner face keeps it")
	for found: bool in [false, true]:
		check(WayObject.filling(row, "a", false, found) == WayObject.NOTHING, "a face a hand states open is empty while MUME's door is shut, found %s" % found)
	row["drawer"] = "model:space:den"
	check(not WayObject.hangs_leaf(row, "a") and WayObject.hangs_leaf(row, "b"), "the same with the inner space's model as the drawer")

func entered_house(outside: Dictionary, inside: Dictionary, secret: bool = true) -> Dictionary:
	var row: Dictionary = WayFixture.row_between("61", 3, "62", {"kind": "plank", "material": "timber", "hinge": "b"}, false, 2.95, 3.5)
	row["drawer"] = "model:space:snug"
	row["faces"]["a"].merge({"secret": secret, "covered": secret, "cover": outside if secret else null}, true)
	row["faces"]["a"]["wall"] = "course:" + str(outside["kind"]) if str(outside["of"]) == "course" else "none"
	row["faces"]["b"].merge({"frame": "space:snug", "secret": secret and not inside.is_empty(), "covered": secret and not inside.is_empty(),
		"cover": inside if secret and not inside.is_empty() else null}, true)
	return row

func check_model_keeps_cover() -> void:
	var wood: Dictionary = wall_cover("forest_edge", "thicket", "3f6232")
	var kit: Dictionary = {"of": "kit", "family": "worked", "kit": "", "reach": [0.35, 0.35]}
	var houses: Array[Array] = [["a gap in a wood", wood, {}], ["an open line", {"of": "leaf", "word": ""}, kit], ["a gap in a wood, secret from both", wood, kit]]
	for each: Array in houses:
		check_hidden_house(str(each[0]), entered_house(each[1], each[2]))
	var plain: Dictionary = entered_house(wood, {}, false)
	check(WayObject.make(plain, "a") == null and WayObject.seats(plain) == ["b"], "a house whose way is no secret: the model alone outside, the leaf inside")
	var falls: Dictionary = entered_house(wood, {})
	falls["faces"]["a"]["falls"] = true
	check(not WayObject.draws_face(falls, "a"), "a covered face behind a waterfall gets no WayObject, a model's too")
	var standing: Dictionary = house_way("model:space:hut", "kit", "a")
	standing["faces"]["a"].merge({"secret": true, "covered": true, "cover": {"of": "leaf", "word": ""}}, true)
	check(WayObject.make(standing, "a") == null, "a house that stands in place before the find keeps its own front")

func check_hidden_house(said: String, row: Dictionary) -> void:
	var holder: Node3D = course_holder()
	var view := holder.get_parent() as MapRoomView
	view.id = "61"
	view.door_entries.assign([{}, {}, {}, {}])
	var home := Node3D.new()
	root.add_child(home)
	var catalogue := MapCatalogue.new()
	catalogue.room_table.add({"room_id": "61", "server_id": "S61", "map_position_enu": [0, 0, 0]})
	catalogue.room_table.add({"room_id": "62", "server_id": "S62", "map_position_enu": [1, 0, 0]})
	var doors := FakeDoors.new()
	home.add_child(doors)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	policy.visit("61")
	var walled: bool = str(row["faces"]["a"]["cover"]["of"]) == "course"
	var hidden_inside: bool = bool(row["faces"]["b"]["covered"])
	check(WayObject.seats(row) == ["b"], "%s: the house owns the way's door outside, only the inner face seats a leaf (%s)" % [said, WayObject.seats(row)])
	var outside: WayObject = WayObject.make(row, "a")
	check((outside != null) == walled, "%s: a cover that continues a wall is drawn; a cover that is the door itself is the house's, and stands nowhere before it" % said)
	var inside: WayObject = WayObject.make(row, "b")
	home.add_child(inside)
	inside.follow(catalogue, doors, policy)
	check(inside.shown == (WayObject.COVER if hidden_inside else WayObject.LEAF), "%s: unfound, the inner face (%s)" % [said, inside.shown])
	if outside != null:
		holder.add_child(outside)
		outside.follow(catalogue, doors, policy)
		check(outside.shown == WayObject.COVER and not outside.find_children("*", "MultiMeshInstance3D", true, false).is_empty()
				and outside.get_node_or_null(WayObject.LEAF_NODE) == null and outside.label == null,
				"%s: unfound, the wall goes on over the way: no leaf, no name (%s)" % [said, outside.shown])
		view.door_entries[3] = {"label": "woodendoor"}
	policy.learn("61", "south")
	check(inside.shown == WayObject.LEAF, "%s: found, the inner face shows its leaf (%s)" % [said, inside.shown])
	if outside != null:
		check(outside.shown == WayObject.NOTHING and parts(outside) == Vector2i.ZERO and outside.find_child(WayObject.COVER_NODE, true, false) == null,
				"%s: found, no cover and no second leaf before the house's door (%s)" % [said, outside.shown])
		check(outside.label != null and outside.label.visible and outside.label.text == "woodendoor", "%s: found, the way's name shows" % said)
		doors.open("S61", "south", true)
		check(outside.shown == WayObject.NOTHING, "%s: opened, still nothing before the house's door" % said)
		doors.open("S61", "south", false)
	policy.configure(catalogue, {}, true)
	check(inside.shown == (WayObject.COVER if hidden_inside else WayObject.LEAF) and (outside == null or outside.shown == WayObject.COVER),
			"%s: read again without the find, covered again" % said)
	policy.configure(catalogue, {}, false)
	check(inside.shown == WayObject.LEAF and (outside == null or outside.shown == WayObject.NOTHING), "%s: Discovery off, all is shown: no cover" % said)
	view.free()
	home.free()

func check_covers() -> void:
	var holder: Node3D = course_holder()
	var cover: Dictionary = stone_cover()
	var drystone: Dictionary = covered_row(cover, [1.74, 1.79])
	var way: WayObject = WayObject.make(drystone, "a")
	holder.add_child(way)
	way.draw_state(false, false)
	var stones: Array[Node] = way.find_children("*", "MultiMeshInstance3D", true, false)
	var drawn: int = 0
	var modelled: bool = true
	for layer: Node in stones:
		var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh
		drawn += multi.instance_count
		modelled = modelled and not multi.use_colors and str(layer.name).begins_with("Side_field_wall_short")
	var box: AABB = bounds(way)
	check(way.shown == WayObject.COVER and drawn == (cover["stones"] as Array).size() and WayFixture.pieces(way, WayObject.COVER_NODE).is_empty() and modelled,
			"a dry-stone course is continued by its own short wall models, drawn as the side tiles draw them, in their own material: %d of %d" % [drawn, (cover["stones"] as Array).size()])
	check(absf(box.size.x - 2.95) < 0.1 and absf(box.end.y - 1.79) < 0.02 and box.position.y > -0.01 and in_own_half(box, course_half(cover)),
			"the course's stones span the window, as tall as the course beside it, in its own face's half of the course: %s" % box)
	var bare: Dictionary = covered_row(dict_without(cover, "stones"), [1.74, 1.79])
	var old: WayObject = WayObject.make(bare, "a")
	holder.add_child(old)
	old.draw_state(false, false)
	check(parts(old) == Vector2i.ZERO and plain_boxes(old).is_empty(), "a course cover with no stones of its own draws nothing, never a stretched block")
	way.draw_state(false, true)
	check(way.shown == WayObject.LEAF and way.find_child(WayObject.COVER_NODE, true, false) == null, "found: the door its words name, no cover")
	var shell: WayObject = WayObject.make(covered_row({"of": "shell"}), "a")
	holder.add_child(shell)
	shell.draw_state(false, false)
	check(shell.shown == WayObject.COVER and parts(shell) == Vector2i.ZERO, "in a cave shell the shell's own rock closes the way: nothing drawn over it")
	for wide: Array in [[2.95, 1.4], [5.5, 4.6]]:
		var row: Dictionary = covered_row({"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]})
		for f: String in ["a", "b"]:
			row["faces"][f]["window"]["width"] = wide[0]
			row["faces"][f]["window"]["height"] = wide[1]
		var kit: WayObject = WayObject.make(row, "a")
		holder.add_child(kit)
		kit.draw_state(false, false)
		var walls: Array[MeshInstance3D] = WayFixture.pieces(kit, WayObject.COVER_NODE)
		check(plain_boxes(kit).is_empty() and (walls.is_empty() != WallKits.available("worked")),
				"a kit cover is cut from the kit's own wall where its pack is there, else nothing; never a plain block (%d pieces)" % walls.size())
		if not walls.is_empty():
			var window: Vector3 = kit.window_size()
			var cut: AABB = bounds(kit)
			check(within_window(cut, window) and cut.size.x >= window.x - 0.02 and cut.size.y >= window.y - 0.02,
					"a kit cover fills exactly the doorway's opening %s, never wider or taller, never the whole piece: %s" % [window, cut])
	holder.get_parent().free()

func check_no_board(rows: Dictionary) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for key: String in rows:
		var row: Dictionary = rows[key]
		for f: String in (row["faces"] as Dictionary):
			if not WayObject.draws_face(row, f):
				continue
			var way: WayObject = WayObject.make(row, f)
			holder.add_child(way)
			for found: bool in [false, true]:
				way.draw_state(false, found)
				check(plain_boxes(way).is_empty(), "%s %s found=%s: no plain block in the window (%s)" % [key, f, found, plain_boxes(way)])
	holder.free()

func check_portal_model_inside() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for drawer: String in ["model:space:fortress", "model:gem:space:fortress"]:
		var row: Dictionary = {
			"key": "10:east|11:west",
			"drawer": drawer,
			"kind": "portal",
			"states": ["open", "closed"],
			"leaf": {"kind": "kit", "material": "timber", "size": [2.75, 3.4], "pivot": "left"},
			"faces": {
				"a": {"room": "10", "dir": "east", "frame": "world", "wall": "land", "secret": false, "cover": null,
					"window": {"at": [8.0, 0.0], "width": 2.75, "height": 3.4, "depth": 1.2}},
				"b": {"room": "11", "dir": "west", "frame": "space:fortress", "wall": "kit", "secret": false, "cover": null,
					"window": {"at": [-8.0, 0.0], "width": 2.75, "height": 3.4, "depth": 0.6}},
			},
		}
		check(WayObject.make(row, "a") == null, "%s outside face gets no WayObject" % drawer)
		var inside: WayObject = WayObject.make(row, "b")
		check(inside != null, "%s inside face in separate portal frame gets a WayObject" % drawer)
		if inside != null:
			holder.add_child(inside)
			inside.draw_state(false, true)
			check(inside.shown == WayObject.LEAF, "%s inside face draws its door leaf (%s)" % [drawer, inside.shown])
			check(WayObject.seats(row) == ["b"], "%s only the inside face is seated (%s)" % [drawer, WayObject.seats(row)])
	check_one_owner(holder)
	holder.free()

func house_way(wall_a: String, wall_b: String, hinge: String) -> Dictionary:
	var leaf: Dictionary = {"kind": "timber_gate", "material": "timber", "size": [1.6, 2.65], "pivot": "left"}
	if not hinge.is_empty():
		leaf["hinge"] = hinge
	return {
		"key": "20:east|21:west",
		"drawer": "model:space:hut",
		"kind": "door",
		"states": ["open", "closed"],
		"leaf": leaf,
		"faces": {
			"a": {"room": "20", "dir": "east", "frame": "world", "wall": wall_a, "secret": false, "cover": null,
				"window": {"at": [8.0, 0.0], "width": 1.6, "height": 2.65, "depth": 0.6}},
			"b": {"room": "21", "dir": "west", "frame": "world", "wall": wall_b, "secret": false, "cover": null,
				"window": {"at": [-8.0, 0.0], "width": 1.1, "height": 2.6, "depth": 0.6}},
		},
	}

func check_one_owner(holder: Node3D) -> void:
	var cases: Array[Array] = [
		["model:space:hut", "kit", "a", "a"],
		["kit", "model:space:hut", "b", "b"],
		["model:space:hut", "course:fence", "", "a"],
		["model:space:hut", "model:space:hut", "a", "a"],
		["model:space:hut", "model:space:hut", "b", "b"],
	]
	for each: Array in cases:
		var row := house_way(str(each[0]), str(each[1]), str(each[2]))
		var outside: String = str(each[3])
		var inside: String = "b" if outside == "a" else "a"
		check(WayObject.model_face(row) == outside, "%s: the model owns the face it stands on (%s)" % [each, WayObject.model_face(row)])
		check(WayObject.make(row, outside) == null, "%s: no second leaf on the model's face" % [each])
		check(WayObject.seats(row) == [inside], "%s: the other face seats one leaf (%s)" % [each, WayObject.seats(row)])
		check(WayObject.behind_model(row, inside) and not WayObject.behind_model(row, outside), "%s: only the inner face is behind the model" % [each])
		var way: WayObject = WayObject.make(row, inside)
		check(way != null, "%s: the inside face gets a WayObject" % [each])
		if way == null:
			continue
		holder.add_child(way)
		var rooms := PackedStringArray([str(row["faces"][inside]["room"])])
		InsideOnly.tag(way, rooms)
		for _crossing: int in range(2):
			for opened: bool in [false, true]:
				way.draw_state(opened, true)
				var leaves: Array[MeshInstance3D] = WayFixture.pieces(way)
				check(way.shown == WayObject.LEAF and leaves.size() == 1 and leaves[0].mesh != null and leaves[0].mesh.get_surface_count() > 0,
						"%s open=%s: one leaf with a mesh inside (%d)" % [each, opened, leaves.size()])
				var bodies: Array[Node] = way.find_children("*", "CollisionShape3D", true, false)
				check(bodies.size() == 1 and (bodies[0] as CollisionShape3D).shape != null and (bodies[0] as CollisionShape3D).disabled == opened,
						"%s open=%s: one body, in the way only while shut (%d)" % [each, opened, bodies.size()])
				check(WayFixture.swung_open(way) == opened, "%s open=%s: the leaf stands as its door does" % [each, opened])
				InsideOnly.follow(way.get_tree(), rooms[0])
				check(way.visible, "%s: shown with the body inside" % [each])
				InsideOnly.follow(way.get_tree(), str(row["faces"][outside]["room"]))
				check(not way.visible, "%s: hidden outside, where the model is the door" % [each])
		way.free()
		row["states"] = ["open"]
		check(WayObject.make(row, "a") == null and WayObject.make(row, "b") == null, "%s: an open arch gets no WayObject" % [each])
	var bare := house_way("kit", "kit", "")
	check(WayObject.model_face(bare).is_empty() and WayObject.seats(bare) == ["a"], "a model on neither face: one leaf between the rooms (%s)" % [WayObject.seats(bare)])
	check(not WayObject.behind_model(bare, "a") and not WayObject.behind_model(bare, "b"), "a model on neither face hides no leaf")
	var walled := PackedStringArray(["21"])
	var unhung := house_way("model:space:hut", "kit", "a")
	unhung["drawer"] = WayObject.DRAWER
	check(WayObject.seats(unhung) == ["a"], "a model with no leaf of its own: the way's one leaf hangs on the model's face (%s)" % [WayObject.seats(unhung)])
	check(InsideOnly.viewers(unhung, "a", walled, walled).is_empty(), "a leaf on a model that carries none is seen from every side")
	var small := house_way("model:space:hut", "kit", "b")
	small["drawer"] = WayObject.DRAWER
	check(WayObject.seats(small) == ["b"], "a model drawn smaller than its cell: the leaf hangs in the house's own front (%s)" % [WayObject.seats(small)])
	check(InsideOnly.viewers(small, "b", walled, walled).is_empty(), "a leaf in the front of a model that carries none is seen from every side")
	var inner := house_way("kit", "kit", "a")
	inner["drawer"] = WayObject.DRAWER
	check(InsideOnly.viewers(inner, "a", walled, PackedStringArray()) == walled, "a leaf in a wall shown only inside is seen with that wall")
	var hung := house_way("model:space:hut", "kit", "a")
	check(InsideOnly.viewers(hung, "b", PackedStringArray(), walled) == walled, "a leaf behind a model that carries its own is seen inside that house")
	var carried := house_way("kit", "kit", "")
	carried["drawer"] = "model:kit:mannish"
	check(WayObject.seats(carried).is_empty(), "a kit doorway that carries its own doors keeps them")

func has_plank_detail(way: Node3D) -> bool:
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(way)
	if leaves.is_empty():
		return false
	for leaf: MeshInstance3D in leaves:
		for piece: String in ["Planks", "Straps", "Rivets"]:
			if leaf.get_node_or_null(piece) == null:
				return false
	return true

func check_found_secret_plank() -> void:
	var holder: Node3D = course_holder()
	var view := holder.get_parent() as MapRoomView
	view.id = "71"
	view.door_entries.assign([{}, {}, {}, {}])
	var row: Dictionary = WayFixture.row_between("71", 2, "72", {"kind": "plank", "material": "timber", "hinge": "a"}, true, 2.95, 3.5, 0.6, true)
	row["faces"]["a"]["cover"] = {"of": "leaf", "word": ""}
	var way: WayObject = WayObject.make(row, "a")
	holder.add_child(way)
	way.draw_state(false, false)
	check(way.shown == WayObject.COVER and WayObject.hung_leaves(way).size() == 2 and not has_plank_detail(way),
			"unfound secret plank cover stays plain")
	way.draw_state(false, true)
	check(way.shown == WayObject.LEAF and WayObject.hung_leaves(way).size() == 2 and has_plank_detail(way),
			"found secret paired plank leaf draws boards, straps and latch on both leaves")
	row["faces"]["a"].merge({"covered": false, "cover": null}, true)
	var open_way: WayObject = WayObject.make(row, "a")
	holder.add_child(open_way)
	open_way.draw_state(false, false)
	check(open_way.shown == WayObject.LEAF and not has_plank_detail(open_way), "unfound uncovered secret plank leaf stays plain")
	open_way.draw_state(false, true)
	check(open_way.shown == WayObject.LEAF and has_plank_detail(open_way), "same leaf rebuilt with plank detail once found")
	open_way.draw_state(false, false)
	check(open_way.shown == WayObject.LEAF and not has_plank_detail(open_way), "reset to unfound drops plank detail again")
	for mat: String in ["iron", "stone"]:
		var hard: Dictionary = WayFixture.row_between("71", 2, "72", {"kind": "plank", "material": mat, "hinge": "a"}, true, 1.4, 2.4, 0.6, true)
		var hard_way: WayObject = WayObject.make(hard, "a")
		holder.add_child(hard_way)
		hard_way.draw_state(false, true)
		check(hard_way.shown == WayObject.LEAF and not has_plank_detail(hard_way), "found secret %s plank stays without timber detail" % mat)
		hard_way.free()
	var catalogue := MapCatalogue.new()
	catalogue.room_table.add({"room_id": "71", "server_id": "S71", "map_position_enu": [0, 0, 0]})
	catalogue.room_table.add({"room_id": "72", "server_id": "S72", "map_position_enu": [1, 0, 0]})
	var doors := FakeDoors.new()
	holder.add_child(doors)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	var tracked_row: Dictionary = WayFixture.row_between("71", 2, "72", {"kind": "plank", "material": "timber", "hinge": "a"}, true, 2.95, 3.5, 0.6, true)
	tracked_row["faces"]["a"]["cover"] = {"of": "leaf", "word": ""}
	var tracked: WayObject = WayObject.make(tracked_row, "a")
	holder.add_child(tracked)
	tracked.follow(catalogue, doors, policy)
	check(tracked.shown == WayObject.COVER and not has_plank_detail(tracked), "Discovery on, unfound: secret plank has no detail")
	policy.learn("71", "east")
	check(tracked.shown == WayObject.LEAF and has_plank_detail(tracked), "Discovery on, found: secret plank shows detail")
	policy.configure(catalogue, {}, false)
	check(tracked.shown == WayObject.LEAF and has_plank_detail(tracked), "Discovery off: secret plank shows detail")
	view.free()
