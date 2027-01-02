# tier: fast
extends "res://tests/test_support.gd"

const WayFixture = preload("res://tests/way_fixture.gd")
const SQUARE: Array = [[0.0, 3.51], [1.46, 3.51], [1.46, 0.0]]
const STEPPED: Array = [[0.0, 3.48], [1.0515, 3.48], [1.46, 2.8332], [1.46, 0.0]]
const SQUARE_STOP: Array = [[[0.0, 3.454], [1.404, 3.454], [1.404, 0.0]], [[0.0, 3.46], [1.41, 3.46], [1.41, 0.0]],
	[[0.0, 3.47], [1.42, 3.47], [1.42, 0.0]], [[0.0, 3.476], [1.426, 3.476], [1.426, 0.0]]]
const STEPPED_STOP: Array = [[[0.0, 3.454], [1.0372, 3.454], [1.404, 2.8732], [1.404, 0.0]], [[0.0, 3.46], [1.0405, 3.46], [1.41, 2.8749], [1.41, 0.0]],
	[[0.0, 3.47], [1.046, 3.47], [1.42, 2.8778], [1.42, 0.0]], [[0.0, 3.476], [1.0493, 3.476], [1.426, 2.8795], [1.426, 0.0]]]
const CUT_FRONT: Array = [[0.0, 3.398], [0.2397, 3.398], [0.5842, 3.2912], [0.9936, 3.0305], [1.2681, 2.6362], [1.348, 2.2818], [1.348, 0.0]]
const CUT_BACK: Array = [[0.0, 3.385], [0.2377, 3.385], [0.5786, 3.2793], [0.9844, 3.021], [1.256, 2.6308], [1.335, 2.2803], [1.335, 0.0]]

var failed: bool = false

func run() -> void:
	the_slab_lies_shut_on_its_seat()
	it_turns_one_way_whoever_opens_it()
	both_rooms_see_it_in_one_place()
	its_mesh_is_closed_and_faces_out()
	its_stop_stays_on_the_stone()
	its_stone_turns_with_it()
	a_slab_with_no_seat_hangs_as_before()
	a_leaf_told_to_turns_one_way()
	the_floor_it_sweeps_is_kept_clear()
	the_floor_a_cut_leaf_sweeps_is_kept_clear()
	its_sweep_is_kept_clear_once_the_way_is_known()
	a_cut_leaf_shuts_its_arch_and_turns_one_way()
	a_cut_leaf_is_closed_and_seen_from_both_rooms()
	end_test(1 if failed else 0)

func row_of(rim: Array = SQUARE, found_leaf: String = "") -> Dictionary:
	return WayFixture.row_between("1", 2, "2", {"kind": "slab", "material": "rock", "hinge": "a", "found_leaf": found_leaf, "size": [2.8, 3.45],
		"opening": {"width": 2.8, "height": 3.45, "depth": 0.15, "shape": "open"},
		"seat": {"face": "a", "rim": rim, "stop": stop_of(rim), "out": 0.81, "thick": 0.48, "hinge": 1.46, "reach": 3.0392}}, false, 2.8, 3.45, 0.15)

func stop_of(rim: Array) -> Dictionary:
	return {"rims": STEPPED_STOP if rim == STEPPED else SQUARE_STOP, "in": 0.02, "deep": 0.026, "foot": 0.03}

func way_of(row: Dictionary, face: String, floor: float = 0.0) -> WayObject:
	var way: WayObject = WayObject.make(row, face)
	root.add_child(way)
	way.position.y = floor
	way.draw_state(false, false)
	return way

func slab_of(way: WayObject) -> MeshInstance3D:
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(way)
	check_eq(leaves.size(), 1, "one slab hangs")
	return leaves[0]

func box_of(slab: MeshInstance3D) -> AABB:
	return slab.transform * slab.mesh.get_aabb()

func near(found: AABB, from: Vector3, to: Vector3, what: String) -> void:
	check(found.position.distance_to(from) < 0.001 and found.end.distance_to(to) < 0.001, "%s: %s" % [what, found])

func the_slab_lies_shut_on_its_seat() -> void:
	for rim: Array in [SQUARE, STEPPED]:
		var way := way_of(row_of(rim), "a", 0.03)
		var slab := slab_of(way)
		near(box_of(slab), Vector3(-1.46, -0.03, -1.29), Vector3(1.46, float(rim[0][1]) - 0.03, -0.81), "it stands from the room's zero, its back on the seat")
		check_eq(slab.find_children(SeatedSlab.BACK, "MeshInstance3D", true, false).size(), 1, "its back has its own stone")
		var shapes: Array[Node] = way.find_children("*", "CollisionShape3D", true, false)
		check_eq(shapes.size(), 1, "one box bars the way")
		way.free()
	var found := way_of(row_of(SQUARE, "board"), "a")
	check_eq(found.leaf_kind(), "slab", "it stays the slab it is once it is found")
	found.free()

func it_turns_one_way_whoever_opens_it() -> void:
	for away: bool in [false, true]:
		var way := way_of(row_of(), "a")
		var slab := slab_of(way)
		var leaves: Array[MeshInstance3D] = [slab]
		check(Door.of(slab).fixed, "its hinge is fixed")
		for angle: float in [0.0, 0.4, 1.0, PI / 2.0]:
			var edge: Vector3 = Door.of(slab).transform_at(angle) * Vector3(-1.46, 0.0, 0.0)
			check(edge.distance_to(Vector3(1.46 - 2.92 * cos(angle), 0.0, -0.81 - 2.92 * sin(angle))) < 0.001, "it turns about its edge at %.2f: %s" % [angle, edge])
		WayLid.swing_leaves(null, leaves, true, false, away)
		near(box_of(slab), Vector3(1.46, 0.0, -3.73), Vector3(1.94, 3.51, -0.81), "open it stands in its own room beside the way")
		way.free()

func both_rooms_see_it_in_one_place() -> void:
	var row := row_of()
	row["faces"]["a"]["window"]["at"] = [0.0, 0.0]
	row["faces"]["b"]["window"]["at"] = [0.0, 0.0]
	row["faces"]["b"][WayObject.APART] = true
	for open: bool in [false, true]:
		var boxes: Array[AABB] = []
		for face: String in ["a", "b"]:
			var way := way_of(row, face)
			var slab := slab_of(way)
			if open:
				var leaves: Array[MeshInstance3D] = [slab]
				WayLid.swing_leaves(null, leaves, true, false, face == "b")
			boxes.append(way.transform * (slab.get_parent() as Node3D).transform * box_of(slab))
			way.free()
		near(boxes[1], boxes[0].position, boxes[0].end, "the room across sees the same slab%s" % (" open" if open else ""))

func its_mesh_is_closed_and_faces_out() -> void:
	for rim: Array in [SQUARE, STEPPED]:
		var edges: Dictionary[String, int] = {}
		var volume: float = 0.0
		for mesh: Mesh in SeatedSlab.meshes({"rim": rim, "stop": stop_of(rim), "thick": 0.48}).slice(0, 2):
			var arrays: Array = GpuReadback.arrays(mesh, 0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for at: int in range(0, points.size(), 3):
				check((points[at + 1] - points[at]).cross(points[at + 2] - points[at]).dot(normals[at]) < 0.0, "a side is drawn from outside")
				volume -= points[at].dot(points[at + 1].cross(points[at + 2])) / 6.0
				for step: int in 3:
					var ends: Array[String] = [str(points[at + step].snappedf(0.0001)), str(points[at + (step + 1) % 3].snappedf(0.0001))]
					ends.sort()
					edges[ends[0] + ends[1]] = edges.get(ends[0] + ends[1], 0) + 1
		check(edges.values().all(func(count: int) -> bool: return count == 2), "the slab is closed")
		check(volume > 4.0 and volume < 2.92 * 3.52 * 0.48, "and solid (%.2f)" % volume)

func its_stop_stays_on_the_stone() -> void:
	for rim: Array in [SQUARE, STEPPED]:
		var way := way_of(row_of(rim), "a")
		var slab := slab_of(way)
		var found: Array[Node] = way.find_children(SeatedSlab.STOP, "MeshInstance3D", true, false)
		check_eq(found.size(), 1, "one stop stands behind it")
		var stop: MeshInstance3D = found[0]
		for angle: float in [0.0, PI / 4.0, PI / 2.0]:
			WayLid.turn_leaf(null, angle, slab)
			near(stop.transform * stop.mesh.get_aabb(), Vector3(-1.42, 0.0, -0.83), Vector3(1.42, 3.47, -0.78), "it stays where it stands at %.2f" % angle)
		for point: Vector3 in GpuReadback.arrays(stop.mesh, 0)[Mesh.ARRAY_VERTEX]:
			check(absf(point.x) > 1.409 or point.y > 2.87, "it stands outside the opening: %s" % point)
		way.free()

func its_stone_turns_with_it() -> void:
	var stones: Array[ShaderMaterial] = []
	for side: int in 2:
		var stone := ShaderMaterial.new()
		stone.shader = RockMass.SHELL_SHADER
		stones.append(stone)
	for turned: bool in [false, true]:
		var holder := Node3D.new()
		holder.position = Vector3(40.0, 4.6, -24.0)
		holder.rotation.y = PI / 2.0
		root.add_child(holder)
		var slab := SeatedSlab.hang(null, holder, row_of()["leaf"]["seat"], 0.0, turned, stones[0], stones[1])
		var behind := slab.get_node(SeatedSlab.BACK) as MeshInstance3D
		var shut: Transform3D = holder.transform * slab.transform
		for angle: float in [0.0, PI / 4.0, PI / 2.0]:
			WayLid.turn_leaf(null, angle, slab)
			var stands: Transform3D = holder.transform * slab.transform
			for piece: MeshInstance3D in [slab, behind]:
				var worn := piece.material_override as ShaderMaterial
				check(not worn in stones, "its stone is its own")
				check_eq(Palette.faded(worn), Palette.faded(Palette.root_of(worn)), "it fades into the wall's one faded stone")
				var turn: Vector4 = worn.get_shader_parameter("stone_turn")
				var pivot: Vector3 = stands * Vector3(turn.x, 0.0, turn.y)
				for point: Vector3 in GpuReadback.arrays(piece.mesh, 0)[Mesh.ARRAY_VERTEX]:
					var way: Vector3 = stands * point - pivot
					var laid: Vector3 = pivot + Vector3(way.x * turn.z + way.z * turn.w, way.y, way.z * turn.z - way.x * turn.w)
					check(laid.distance_to(shut * point) < 0.001, "the stone at %s lies on it as it lay shut, at %.2f" % [point, angle])
		holder.free()
	check_eq(stones[0].get_shader_parameter("stone_turn"), null, "the wall's own stone is not turned")

func a_slab_with_no_seat_hangs_as_before() -> void:
	var row := row_of()
	row["leaf"].erase("seat")
	check(SeatedSlab.seat_of(WayObject.seated_leaf(row, "a")).is_empty(), "no seat is told")
	row["leaf"]["kind"] = "plank"
	row["leaf"]["seat"] = {"face": "a"}
	check(SeatedSlab.seat_of(WayObject.seated_leaf(row, "a")).is_empty(), "only a slab has one")

func a_leaf_told_to_turns_one_way() -> void:
	for fixed: bool in [true, false]:
		var row := WayFixture.row_between("1", 2, "2", {"kind": "iron_gate", "material": "iron", "hinge": "a", "opening": {"width": 2.75, "height": 3.4, "depth": 1.6}},
			false, 2.75, 3.4, 1.6)
		if fixed:
			row["leaf"]["fixed"] = true
		var way := way_of(row, "a")
		for leaf: MeshInstance3D in WayObject.hung_leaves(way):
			check_eq(Door.of(leaf).fixed, fixed, "a leaf turns one way where its row says so")
		way.free()

func the_floor_it_sweeps_is_kept_clear() -> void:
	var row := row_of()
	var seat: Dictionary = row["leaf"]["seat"]
	for side: String in Grid.SIDES:
		var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find(side))
		var face := {"dir": side, "window": {"at": [out.x * 8.0, -out.z * 8.0]}}
		var kept: Rect2 = KeptClear.slab_swing(face, seat).grow(0.001)
		var way: Transform3D = WayObject.window_transform(face)
		var holder := Node3D.new()
		root.add_child(holder)
		var slab := SeatedSlab.hang(null, holder, seat, 0.0, false, null, null)
		for angle: float in [0.0, 0.5, 1.0, PI / 2.0]:
			var box: AABB = slab.mesh.get_aabb()
			for corner: int in 8:
				var at: Vector3 = way * Door.of(slab).transform_at(angle) * box.get_endpoint(corner)
				check(kept.has_point(Vector2(at.x, at.z)), "%s: %s is swept and kept clear (%s)" % [side, at, kept])
		check(not kept.has_point(Vector2.ZERO), "%s: the room's middle stays free" % side)
		holder.free()

func the_floor_a_cut_leaf_sweeps_is_kept_clear() -> void:
	var row := cut_row()
	var cut: Dictionary = row["leaf"]["cut"]
	for side: String in Grid.SIDES:
		var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find(side))
		var face := {"dir": side, "window": {"at": [out.x * 8.0, -out.z * 8.0], "near": 0.8}}
		var kept: Rect2 = KeptClear.cut_swing(face, cut).grow(0.001)
		var way: Transform3D = WayObject.window_transform(face)
		var holder := Node3D.new()
		root.add_child(holder)
		var leaf: MeshInstance3D = CutLeaf.hang(null, holder, cut, 0.8, 0.0, false, null)
		for angle: float in [0.0, 0.5, 1.0, WayLid.DOOR_SWING]:
			var box: AABB = leaf.mesh.get_aabb()
			for corner: int in 8:
				var at: Vector3 = way * Door.of(leaf).transform_at(angle) * box.get_endpoint(corner)
				check(kept.has_point(Vector2(at.x, at.z)), "%s: %s is swept by the cut leaf and kept clear (%s)" % [side, at, kept])
		check(not kept.has_point(Vector2.ZERO), "%s: the room's middle stays free of the cut leaf" % side)
		holder.free()
	var map := MapCatalogue.new()
	var records := WayRecords.new()
	records.side_rows = {row["key"]: row}
	map.set_meta(&"way_records", records)
	check_eq(KeptClear.slab_swings(map, "1").size(), 1, "the room it is hinged in keeps its sweep clear")
	check_eq(KeptClear.slab_swings(map, "2").size(), 0, "the room across keeps nothing clear of it")

func its_sweep_is_kept_clear_once_the_way_is_known() -> void:
	for covered: bool in [false, true]:
		var row := row_of()
		for word: String in ["secret", "covered"]:
			row["faces"]["a"][word] = covered
		var map := MapCatalogue.new()
		var records := WayRecords.new()
		records.side_rows = {row["key"]: row}
		map.set_meta(&"way_records", records)
		check_eq(KeptClear.slab_swings(map, "1").size(), 1, "with every way known its sweep is kept clear")
		check_eq(KeptClear.slab_swings(map, "2").size(), 0, "the room across keeps nothing clear")
		var policy := DiscoveryPolicy.of(map)
		policy.enabled = true
		check_eq(KeptClear.slab_swings(map, "1").size(), 0 if covered else 1, "before the way is known")
		policy.learn("1", "east")
		check_eq(KeptClear.slab_swings(map, "1").size(), 1, "and after")

func cut_row() -> Dictionary:
	var row := WayFixture.row_between("1", 2, "2", {"kind": "kit", "material": "rock", "hinge": "a", "fixed": true, "size": [2.7, 3.4],
		"opening": {"width": 2.7, "height": 3.4, "depth": 1.1, "shape": "arch"},
		"cut": {"front": CUT_FRONT, "back": CUT_BACK, "thick": 0.25}}, false, 2.7, 3.4, 1.1)
	row["faces"]["a"]["window"]["near"] = 0.8
	return row

func a_cut_leaf_shuts_its_arch_and_turns_one_way() -> void:
	var way := way_of(cut_row(), "a", 0.03)
	var leaf := slab_of(way)
	near(box_of(leaf), Vector3(-1.348, -0.03, -0.8), Vector3(1.348, 3.368, -0.55), "it stands from the room's zero, its front at the wall's face")
	check(Door.of(leaf).fixed, "its hinge is fixed")
	var leaves: Array[MeshInstance3D] = [leaf]
	WayLid.swing_leaves(null, leaves, true, false, true)
	check(box_of(leaf).position.z < -3.3 and box_of(leaf).end.z < -0.7, "it opens into the room it is hinged in: %s" % box_of(leaf))
	check_eq(way.find_children("*", "CollisionShape3D", true, false).size(), 1, "one box bars the way")
	way.free()

func a_cut_leaf_is_closed_and_seen_from_both_rooms() -> void:
	var row := cut_row()
	var edges: Dictionary[String, int] = {}
	var arrays: Array = GpuReadback.arrays(CutLeaf.mesh(row["leaf"]["cut"]), 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var middle := Vector3(0.0, 1.6, 0.125)
	for at: int in range(0, points.size(), 3):
		check((points[at + 1] - points[at]).cross(points[at + 2] - points[at]).dot(normals[at]) < 0.0, "a side is drawn from outside")
		check(normals[at].dot(points[at] - middle) > 0.0, "and faces out")
		for step: int in 3:
			var ends: Array[String] = [str(points[at + step].snappedf(0.0001)), str(points[at + (step + 1) % 3].snappedf(0.0001))]
			ends.sort()
			edges[ends[0] + ends[1]] = edges.get(ends[0] + ends[1], 0) + 1
	check(edges.values().all(func(count: int) -> bool: return count == 2), "the leaf is closed")
	check(not CutLeaf.cut_of(row, "b").is_empty(), "the room across in the same place sees it")
	row["faces"]["b"]["frame"] = "elsewhere"
	check_eq(CutLeaf.cut_of(row, "b"), row["leaf"]["cut"], "and so does the room across in another place")
