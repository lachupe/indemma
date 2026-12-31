# tier: fast
extends "res://tests/test_support.gd"

const ACROSS: float = 3.0

var failed: bool = false

func rock_room(back: Basis) -> MapRoomView:
	var room := MapRoomView.new()
	room.shape_back = back
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_Rocktest"
	batch.set_meta("decorative", true)
	BatchPoses.keep(batch, [Transform3D(Basis.IDENTITY, Vector3.ZERO)])
	room.add_child(batch)
	return room

func free_at(taken: Array[Vector3], x: float, z: float) -> bool:
	return PropSlots.unoccupied(Vector3(x, 0.0, z), 0.0, taken)

func figure_stands(room: MapRoomView, x: float, z: float) -> bool:
	var point := Vector3(x, 0.0, z)
	return FigureFloor.allows(room, point, 0.0, FigureFloor.taken(room), [], room.transform.affine_inverse())

func run() -> void:
	var near: float = 0.9
	var past: float = 1.0 + PropSlots.MARGIN + 0.05
	for wide: Vector2 in [Vector2(ACROSS, 1.0), Vector2(1.0, ACROSS)]:
		var room := rock_room(RectIndex.shape_back(wide))
		var taken := PropSlots.occupied(room)
		var clear_x: float = 1.0 / wide.x + PropSlots.MARGIN + 0.05
		var clear_z: float = 1.0 / wide.y + PropSlots.MARGIN + 0.05
		check(not free_at(taken, near / wide.x, 0.0) and not free_at(taken, -near / wide.x, 0.0), "A rock keeps its ground along x in a room %s" % wide)
		check(not free_at(taken, 0.0, near / wide.y) and not free_at(taken, 0.0, -near / wide.y), "A rock keeps its ground along z in a room %s" % wide)
		check(free_at(taken, clear_x, 0.0) and free_at(taken, -clear_x, 0.0), "Ground past the rock is free along x in a room %s" % wide)
		check(free_at(taken, 0.0, clear_z) and free_at(taken, 0.0, -clear_z), "Ground past the rock is free along z in a room %s" % wide)
		room.transform = Transform3D(Basis.from_scale(Vector3(wide.x, 1.0, wide.y)))
		check(not figure_stands(room, near, 0.0) and not figure_stands(room, -near, 0.0), "No figure stands in the rock along x in a room %s" % wide)
		check(not figure_stands(room, 0.0, near) and not figure_stands(room, 0.0, -near), "No figure stands in the rock along z in a room %s" % wide)
		check(figure_stands(room, ACROSS, 0.0) and figure_stands(room, 0.0, ACROSS), "A figure stands clear of the rock in a room %s" % wide)
		room.free()
	var single := rock_room(Basis.IDENTITY)
	var kept := PropSlots.occupied(single)
	check_eq(kept, [Vector3(0.0, 0.0, 1.0)] as Array[Vector3], "A room of one cell keeps the rock's own circle")
	check(not free_at(kept, past - 0.1, 0.0) and free_at(kept, past, 0.0), "A room of one cell keeps the rock's own reach")
	single.free()
	end_test(1 if failed else 0)
