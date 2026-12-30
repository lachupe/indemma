# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Graded = preload("res://src/runtime/rooms/graded_hall.gd")
const MeshRays = preload("res://tests/mesh_rays.gd")
const RAMP := "97313"
const LEVEL: Array[String] = ["50", "97325", "97327"]


func plan_of(laid: BakedMapLoad.Loaded, index: BuildingIndex, room: String) -> Dictionary:
	var view := MapRoomView.new()
	view.begin_build(laid.catalogue, laid.overlay, room, index)
	var plan := Ceiling.plan_for(view, laid.catalogue, laid.overlay)
	view.free()
	return plan


func closed_over(grade: Dictionary, edge: PackedFloat32Array, side: int, along: float, top: float) -> bool:
	var level := Graded.floor_at(edge, Graded.at(side, along, Grid.SIZE * 0.5))
	return TypedRead.arr(grade, "fields").any(func(field: Array) -> bool:
		return field[0] == side and field[1] <= along and along <= field[2] and field[3] <= level and field[4] >= top)


func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	for room: String in LEVEL:
		check(not plan_of(laid, index, room).has("grade"), "The hall on a level floor keeps its ceiling at " + room)
	var edge := Graded.edge_of(laid.catalogue, RAMP)
	var plan := plan_of(laid, index, RAMP)
	var grade := TypedRead.dict(plan, "grade")
	check(not edge.is_empty() and not grade.is_empty(), "The hall on the ramp is measured from its floor")
	if edge.is_empty() or grade.is_empty():
		end_test()
		return
	var turn := TypedRead.int_of(plan, "turn")
	for side: int in 4:
		var openings := Graded.passages(laid.catalogue, RAMP, side)
		check(openings.size() == (0 if side == 1 else 1), "The ramp has its three passages: %d %s" % [side, openings])
		if side == 2:
			continue
		for run: Vector2 in Ceiling.runs_less(Vector2(-8.0, 8.0), openings):
			for along: int in range(ceili(run.x), floori(run.y) + 1):
				check(closed_over(grade, edge, side, along, TypedRead.num_of(TypedRead.arr(plan, "tops")[side])),
					"Side %d is closed from the ramp to the vault at %d" % [side, along])
	check(Hall.piers(plan, 1).size() == 2 and Hall.piers(plan, 3).size() == 1, "Three piers stand on the ramp")
	check(Hall.bears(plan, posmod(1 + turn, 4)) and Hall.bears(plan, posmod(3 + turn, 4)), "The vault springs from both long sides")
	var heads := TypedRead.arr(grade, "heads")
	check(heads.size() == 1 and heads[0][0] == 3, "One beam, over the way south: %s" % [heads])
	for head: Array in heads:
		var level := Graded.reach(edge, Graded.at(3, head[1], 8.0), Graded.at(3, head[2], 8.0)).y
		var scale := TypedRead.num(plan, "scale", 1.0)
		var faces := Ceiling.mesh_for(plan).get_faces()
		for step: int in range(1, 12):
			for out: float in [0.5, 3.0, 5.5, 6.7, 6.9, 7.3, 7.7, 7.9]:
				var point := Graded.at(3, lerpf(head[1], head[2], step / 12.0), out)
				var clear := MeshRays.over(faces, Basis(Vector3.UP, -turn * PI / 2.0) * (point + Vector3.UP * level / scale)) * scale
				check(clear >= 3.6 and clear < 7.0, "Rib, corbel and beam leave 3.6 m on the way south at %s: %.2f" % [point, clear])
	end_test()
