# tier: fast
extends "res://tests/test_support.gd"

const TOLERANCE: float = 0.01
const LOOK: Dictionary = {"roof": Color.GRAY, "gable": Color.GRAY}


func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var full: Array = house(1.0, [4.15, 4.15, 4.15, 4.15], 4.6)
	seated(full, "A full-size house with a way up")
	var squeezed: Array = house(0.707, [2.93, 2.93, 2.93, 2.93], 4.6)
	seated(squeezed, "A squeezed house with a way up a full storey")
	var low: Array = house(1.0, [3.5, 3.5, 3.5, 3.5], 0.0)
	seated(low, "A house with walls lower than every kit's")
	var mixed: Array = house(1.0, [4.15, 4.4, 4.15, 0.0], 0.0)
	seated(mixed, "A house with one side taller and one side open")
	var roof: MapRoof = mixed[0]
	check(roof.fascia != null and roof.fascia.visible, "The board under the eaves closes the gap over the lower walls")
	if roof.fascia != null:
		var board: AABB = roof.fascia.global_transform * roof.fascia.mesh.get_aabb()
		check(board.position.y <= 4.15 + TOLERANCE and absf(board.end.y - lowest_edge(roof)) < TOLERANCE,
			"from the lowest wall's top to the eaves: %s" % board)
		check(faces_out(roof.fascia.mesh), "and turns its lit side to whoever stands outside")
	var balcony := house(1.0, [4.15, 4.4, 4.15, 1.0], 0.0, 3)
	var lid: MapRoof = balcony[0]
	var view: MapRoomView = balcony[1]
	check(is_equal_approx(lid.base, 4.4) and lid.fascia != null and is_equal_approx(lid.fascia_bottom, 4.15 - MapRoof.FASCIA_MIN),
		"A balcony rail leaves the fascia at the lowest supporting wall")
	check(is_zero_approx(RoomSides.side_top(view, 3, false)), "The ceiling has no skirt over a railing")
	var flat: MapRoof = full[0]
	check(flat.fascia == null or not flat.fascia.visible, "and none stands where every wall reaches the eaves")
	var bare: Array = house(1.0, [0.0, 0.0, 0.0, 0.0], 4.6)
	var unwalled: MapRoof = bare[0]
	check(absf(unwalled.base - MapRoof.eave_height()) < TOLERANCE,
		"A lid over rooms with no wall measured keeps its height: %.2f" % unwalled.base)
	way_lid_follows(full)
	end_test(0)

func way_lid_follows(made: Array) -> void:
	var roof: MapRoof = made[0]
	var view: MapRoomView = made[1]
	var way_lid := Node3D.new()
	way_lid.name = RoomExits.HATCH + "up"
	view.add_child(way_lid)
	var views: Dictionary = {"a": view}
	WindowRoofs.follow_way_lids(views, roof, true)
	check(not way_lid.visible, "A way up's lid is taken off with the house's lid while the body is inside, never left over the walls' top")
	WindowRoofs.follow_way_lids(views, roof, false)
	check(way_lid.visible, "and is back with it when the body is out")
	roof.keeps_inside = true
	WindowRoofs.follow_way_lids(views, roof, true)
	check(way_lid.visible, "and stays with a lid that stays while the body is inside")
	roof.keeps_inside = false
	var down := Node3D.new()
	down.name = RoomExits.HATCH + "down"
	view.add_child(down)
	WindowRoofs.follow_way_lids(views, roof, false)
	check(down.visible, "Ordinary roofs preserve the floor hatch")
	roof.set_meta("turf_model", true)
	for inside: bool in [false, true, false]:
		WindowRoofs.follow_way_lids(views, roof, inside)
		check(down.visible == inside, "Only the model interior shows the descent")
	roof.remove_meta("turf_model")

func house(scale: float, walls: Array, ascent: float, railing: int = -1) -> Array:
	var holder := Node3D.new()
	root.add_child(holder)
	var view := MapRoomView.new()
	view.name = "Room"
	holder.add_child(view)
	view.wall_shells.clear()
	view.bake_sides.clear()
	for side: int in range(4):
		var shell := Node3D.new()
		view.add_child(shell)
		view.wall_shells.append(shell)
		view.bake_sides.append({"top": float(walls[side]), "railing": side == railing})
	if ascent > 0.0:
		var ground := Node3D.new()
		ground.name = "Ground"
		view.add_child(ground)
		var well := Node3D.new()
		well.name = "Ascent"
		ground.add_child(well)
		var stair := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, ascent, 0.6)
		stair.mesh = box
		stair.position = Vector3(4.45, ascent * 0.5, 0.0)
		well.add_child(stair)
	var roof := MapRoof.new()
	roof.anchor_id = "lid-seat-smoke"
	roof.covering = "slate"
	roof.rooms.assign(["a"])
	roof.cells.assign([Vector3i.ZERO])
	roof.scale = Vector3(1.0, scale, 1.0)
	holder.add_child(roof)
	roof.base = MapRoof.eave_height()
	var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
	var eaves: Dictionary[Vector3i, Array] = {Vector3i.ZERO: [true, true, true, true]}
	roof.build_plain_roof([Vector3i.ZERO], present, eaves, Vector3i.ZERO, true, LOOK)
	roof.build_fascia([Vector3i.ZERO], present, eaves, Vector3i.ZERO, LOOK)
	roof.refresh_extent()
	roof.fit({"a": view}, null)
	return [roof, view, walls, ascent]

func faces_out(board: Mesh) -> bool:
	var arrays: Array = board.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var corners: PackedInt32Array = PackedInt32Array(range(points.size()))
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	var middle: Vector3 = board.get_aabb().get_center()
	for first: int in range(0, corners.size(), 3):
		var a: Vector3 = points[corners[first]]
		var b: Vector3 = points[corners[first + 1]]
		var c: Vector3 = points[corners[first + 2]]
		var normal: Vector3 = normals[corners[first]]
		var out: Vector3 = (a + b + c) / 3.0 - middle
		if normal.dot(Vector3(out.x, 0.0, out.z)) <= 0.0 or normal.dot((c - a).cross(b - a)) <= 0.0:
			return false
	return not corners.is_empty()

func lowest_edge(roof: MapRoof) -> float:
	var lowest: float = INF
	for piece: MeshInstance3D in roof.pieces:
		if piece == roof.fascia or piece.mesh == null:
			continue
		lowest = minf(lowest, (piece.global_transform * piece.mesh.get_aabb()).position.y)
	return lowest

func seated(made: Array, label: String) -> void:
	var roof: MapRoof = made[0]
	var tallest: float = 0.0
	for top: Variant in made[2]:
		tallest = maxf(tallest, float(top))
	var edge: float = lowest_edge(roof)
	check(absf(edge - tallest) < TOLERANCE,
		"%s: the roof's lowest edge touches the walls' top (%.2f at %.2f)" % [label, edge, tallest])
	if float(made[3]) > tallest:
		check(edge < float(made[3]) - TOLERANCE,
			"%s: the lid is not lifted for its way up (eaves %.2f, the way's top %.2f)" % [label, edge, float(made[3])])
