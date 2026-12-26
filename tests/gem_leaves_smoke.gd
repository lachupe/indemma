# tier: fast
extends "res://tests/test_support.gd"

# FEAT.324: a gem model's own leaves move by their exit's state, on the one door path:
#   - a row's leaf hangs in the view of the room its exit leaves, where WayLid.door_leaves() finds it, shut at the place the model has it;
#   - opened as from either side it swings outward, away from the model's middle, on its hinge (Door.fixed); shut again it is back;
#   - a stone block is pushed out and aside, not turned; hidden and shut it lies where the wall was;
#   - the exit's room hangs no door of its own there (PalisadeRing.holds_door()), another exit of it still does;
#   - only a cut model's leaf nodes leave its body: a model with no cut keeps every node, whatever it is called.
#
#   ./run.sh --headless --script tests/gem_leaves_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const PIECE: String = "fixture_cut_model"

func _initialize() -> void: call_deferred("run")

func curtain_pair() -> void:
	for side: int in 4:
		var view := MapRoomView.new()
		root.add_child(view)
		var model := Node3D.new()
		view.add_child(model)
		model.transform = Transform3D(Basis(Vector3.UP, RectIndex.side_normal(side).signed_angle_to(Vector3.FORWARD, Vector3.UP)).inverse().scaled(Vector3.ONE * 0.75), Vector3(3, 5, 6))
		var halves: Array[MeshInstance3D] = []
		var poses: Array[Transform3D] = []
		for x: int in [-1, 1]:
			var leaf := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(2.0, 3.2, 0.2)
			leaf.mesh = mesh
			model.add_child(leaf)
			leaf.transform = Transform3D(Basis(Vector3.UP, PI if x < 0 else 0.0), Vector3(x, 1.6, -7.0))
			halves.append(leaf)
			poses.append(leaf.global_transform)
		var direction: String = Grid.SIDES[side]
		GemLeaves.hang_pair(view, model, direction, halves)
		check(WayLid.door_leaves(view, direction).size() == 2, "Both existing leaves respond to the gate")
		for open: bool in [false, true, false]:
			WayLid.set_door_open(view, direction, open, false)
			for i: int in 2:
				if open:
					check((halves[i].global_position - poses[i].origin).dot(RectIndex.side_normal(side)) > 0.65, "Gate halves swing into the town")
				else:
					check(halves[i].global_transform.is_equal_approx(poses[i]), "Shut gate preserves the original model")
		view.free()

func run() -> void:
	curtain_pair()
	_body()
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40", "north": "40"})
	map.room_table.change_exit("31", "south", {"flags": ["EXIT", "DOOR"]})
	map.layout.ground = GroundHeight.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 2.0, 0.1)
	var parts: Dictionary = {
		"leaf_south_31_l": {"mesh": _from_hinge(box, 0.5), "at": Transform3D(Basis(), Vector3(-1.0, 0.0, 6.0))},
		"leaf_south_31_r": {"mesh": _from_hinge(box, -0.5), "at": Transform3D(Basis(), Vector3(1.0, 0.0, 6.0))},
		"leaf_north_31": {"mesh": box, "at": Transform3D(Basis(), Vector3(6.0, 0.0, 0.0))}}
	var row: Dictionary = {"id": "gem.l", "gem": "instance_front", "piece": PIECE, "space": "space:l", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 0.0, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away"}, "carrier": "31", "size": [12.0, 12.0], "leaves": [
			{"room": "31", "direction": "south", "kind": "from_wall_double", "nodes": [{"node": "leaf_south_31_l", "turn": -80.0}, {"node": "leaf_south_31_r", "turn": 80.0}]},
			{"room": "31", "direction": "north", "kind": "from_wall", "nodes": [{"node": "leaf_north_31", "slide": [0.45, 0.0, -1.2]}]}]}
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "31")
	check(GemLeaves.holds(row, "31", "south") and not GemLeaves.holds(row, "31", "east") and not GemLeaves.holds(row, "40", "south"), "a leaf belongs to its own exit")
	check(GemLeaves.hang(view, GemStand.spot_in(row, map.layout, "31"), row, parts).size() == 3, "every leaf of the room's exits is hung")
	var pair: Array[MeshInstance3D] = _hung(view, "south")
	check(pair.size() == 2, "the room's door state finds both leaves of the gate (%d)" % pair.size())
	if pair.size() == 2:
		var shut: Array[Vector3] = [_middle(pair[0]), _middle(pair[1])]
		for away: bool in [false, true]:
			WayLid.set_door_open(view, "south", true, false, away)
			for i: int in range(2):
				check(_out(_middle(pair[i])) > _out(shut[i]) + 0.3, "open (away %s) leaf %d swings outward: %s to %s" % [away, i, shut[i], _middle(pair[i])])
			WayLid.set_door_open(view, "south", false, false, away)
			for i: int in range(2):
				check(_middle(pair[i]).is_equal_approx(shut[i]), "shut again, leaf %d is where it was" % i)
	var stone: Array[MeshInstance3D] = _hung(view, "north")
	check(stone.size() == 1, "the stone block is its exit's leaf")
	if stone.size() == 1:
		var wall: Transform3D = stone[0].transform
		WayLid.set_door_open(view, "north", true, false, false)
		var moved: Transform3D = stone[0].transform
		check(moved.basis.is_equal_approx(wall.basis), "a stone block moves, it does not turn")
		check((moved.origin - wall.origin).is_equal_approx(Vector3(0.45, 0.0, -1.2)), "pushed out and aside: %s" % (moved.origin - wall.origin))
		WayLid.set_door_open(view, "north", false, false, false)
		check(stone[0].transform.is_equal_approx(wall), "shut, it lies where the wall was")
	_part_leaf(view, map, row)
	view.queue_free()
	await process_frame
	end_test(1 if failed else 0)

func _part_leaf(view: MapRoomView, map: MapCatalogue, row: Dictionary) -> void:
	var hut: Dictionary = row.duplicate(true)
	hut["piece"] = null
	hut["parts"] = [{"piece": "houses_small_cabin", "at": [2.0, 0.0], "turn": 270.0, "scale": 0.6}]
	hut["leaves"] = [{"room": "31", "direction": "east", "kind": "from_wall", "piece": "houses_small_cabin",
		"nodes": [{"node": "leaf_east_101065", "hinge": [-1.205, 0.08, 2.2248], "turn": -80.0}]}]
	var hung: Array[MeshInstance3D] = GemLeaves.hang(view, GemStand.spot_in(hut, map.layout, "31"), hut)
	check(hung.size() == 1, "a cut model standing as a part hangs its leaf on the exit the row ties it to (%d)" % hung.size())
	if hung.size() != 1:
		return
	var box: AABB = hung[0].global_transform * hung[0].get_aabb()
	check(box.size.y > 0.5 and box.size.y < 2.34 * 0.6 + 0.05, "the leaf has the part's scale of 0.6: %.2f m high" % box.size.y)
	var shut: Vector3 = box.get_center()
	WayLid.set_door_open(view, "east", true, false, false)
	check(not (hung[0].global_transform * hung[0].get_aabb()).get_center().is_equal_approx(shut), "the exit's state opens it")
	WayLid.set_door_open(view, "east", false, false, false)
	check((hung[0].global_transform * hung[0].get_aabb()).get_center().is_equal_approx(shut), "and shuts it again")

## The leaves hung by the gem on the exit, not the room's own.
func _hung(view: MapRoomView, direction: String) -> Array[MeshInstance3D]:
	return WayLid.door_leaves(view, direction).filter(func(leaf: MeshInstance3D) -> bool:
		return str(leaf.get_parent().name) == Door.GEM_GATE + direction)

## A leaf's middle in the model's frame (its holder's).
func _middle(leaf: MeshInstance3D) -> Vector3:
	return leaf.transform * leaf.get_aabb().get_center()

## How far out of the model a point stands on its z wall.
func _out(at: Vector3) -> float:
	return at.z

## `mesh` with its origin moved `by` along x: a leaf whose origin is its hinge.
func _from_hinge(mesh: Mesh, by: float) -> Mesh:
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(vertices.size()):
		vertices[i].x += by
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

func _body() -> void:
	var make := func() -> Node3D:
		var scene := Node3D.new()
		for name: String in ["castle", "leaf_south_31"]:
			var part := MeshInstance3D.new()
			part.name = name
			part.mesh = BoxMesh.new()
			scene.add_child(part)
		return scene
	var plain: Node3D = make.call()
	GemLeaves.body_of(plain, {"gem": {"doors": []}})
	check(plain.get_child_count() == 2, "a model with no cut keeps every node, even one called leaf_")
	plain.free()
	var cut: Node3D = make.call()
	GemLeaves.body_of(cut, {"gem": {"leaves": {"openings": {}}}})
	check(cut.get_child_count() == 1 and cut.get_child(0).name == &"castle", "a cut model's body has no leaves")
	cut.free()

var failed: bool = false
