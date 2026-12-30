# tier: fast
extends "res://tests/ceiling_halls_smoke.gd"

const PICTURE := "res://assets/murals/bm-ceiling-painted-sky.jpg"
const WEST := 0
const NORTH := 1
const EAST := 2
const SOUTH := 3

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room(room("1", "Hall", [0, 0, 0], {"north": "2", "south": "4"}))
	map.index_room(room("2", "Hall", [0, 1, 0], {"south": "1", "east": "5"}))
	map.index_room(room("5", "Hall", [1, 1, 0], {"west": "2"}))
	map.index_room(room("3", "Forge", [1, 0, 0], {}))
	var park := room("4", "Park", [0, -1, 0], {"north": "1"})
	park["fields"]["terrain"] = ["FIELD"]
	park["fields"].erase("sundeath")
	map.index_room(park)
	var overlay := MapOverlay.new()
	for id: String in ["1", "2", "5"]:
		overlay.set_room_entry(id, {"ceiling_hall": "h5", "ceiling_rise": 6.0, "masonry": "worked"})
	overlay.set_room_entry("3", {"masonry": "worked"})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var view := MapRoomView.new()
	view.id = "1"
	view.bake_sides = [{}, {}, {}, {}] as Array[Dictionary]
	view.set_meta("ceiling_mural", PICTURE)
	var built: MeshInstance3D = RoomCeiling.build(view, map, overlay)
	var plan: Dictionary = built.get_meta("ceiling_plan")
	check_fitted_front(view, map, overlay, plan.duplicate())
	view.free()
	check(bool(plan.get("painted", false)), "the made-up hall has a painted vault")
	for side: int in [WEST, EAST, SOUTH]:
		closed_outside(built, plan, side)
		flush(built, plan, side)
	var front := built.get_node_or_null("HallFront") as MeshInstance3D
	check(front != null and faces(front, outward(plan, NORTH)).x > faces(front, outward(plan, NORTH)).y,
		"no wall stands where the hall runs on")
	check(front != null and faces(front, Vector3.UP, 0.0).y >= float(plan["edge"]) + float(plan["rise"]) * 0.5,
		"seen from above, the painted vault is under a roof")
	built.free()
	if failed:
		end_test(1)
		return
	print("PASS: a painted hall is walled and roofed from outside")
	end_test(0)

func outward(plan: Dictionary, side: int) -> Vector3:
	return (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * RoomCeiling.NORMALS[side]).round()

func faces(piece: MeshInstance3D, toward: Vector3, past: float = Grid.SIZE / 2.0 - 0.01) -> Vector2:
	var span := Vector2(INF, -INF)
	for surface: int in range(piece.mesh.get_surface_count()):
		var points: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i: int in range(0, points.size(), 3):
			var facing: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).normalized()
			if facing.dot(toward) > -0.7 or points[i].dot(toward) < past:
				continue
			for k: int in 3:
				span = Vector2(minf(span.x, points[i + k].y), maxf(span.y, points[i + k].y))
	return span

func closed_outside(built: MeshInstance3D, plan: Dictionary, side: int) -> void:
	var mesh_side: int = posmod(side + int(plan["turn"]), 4)
	var toward: Vector3 = RoomCeiling.NORMALS[mesh_side]
	var half: float = Grid.SIZE / 2.0
	var needed: float = RoomCeiling.vault_height(plan, toward.z * half)
	if mesh_side % 2 == 0:
		needed = maxf(needed, RoomCeiling.vault_height(plan, 0.0))
	var span := Vector2(INF, -INF)
	var pieces: Array[Node] = [built]
	pieces.append_array(built.get_children())
	for piece: MeshInstance3D in pieces:
		var here := faces(piece, toward)
		span = Vector2(minf(span.x, here.x), maxf(span.y, here.y))
	check(span.x <= float(plan["edge"]) + 0.05 and span.y >= needed,
		"%s of the painted hall is walled from outside, %s from %.2f to %.2f" % [Grid.SIDES[side], span, plan["edge"], needed])

func flush(built: MeshInstance3D, plan: Dictionary, side: int) -> void:
	var piece := built.get_node_or_null("HallFront") as MeshInstance3D
	if piece == null:
		return
	var toward: Vector3 = outward(plan, side)
	var edge_on: int = 0
	for surface: int in range(piece.mesh.get_surface_count()):
		var points: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i: int in range(0, points.size(), 3):
			var past: float = minf(points[i].dot(toward), minf(points[i + 1].dot(toward), points[i + 2].dot(toward)))
			var facing: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).normalized()
			if past > Grid.SIZE / 2.0 + 0.001 and absf(facing.dot(toward)) < 0.7:
				edge_on += 1
	check(edge_on == 0, "no stone on the %s wall shows an end to catch the sun in a joint, %d do" % [Grid.SIDES[side], edge_on])

func check_fitted_front(view: MapRoomView, map: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> void:
	plan["painted"] = false
	plan["dwarven"] = true
	var shell := MeshInstance3D.new()
	RoomCeiling.DwarvenFront.close(shell, view, map, overlay, plan)
	var front := shell.get_node_or_null("HallFront") as MeshInstance3D
	check(front != null, "an unpainted fitted hall has a stone back above the outdoor approach")
	if front != null:
		var south := faces(front, outward(plan, SOUTH))
		check(south.x > 0.0 and south.x <= float(plan["edge"]) and south.y > south.x,
			"the outer stone reaches the wall head and leaves the way beneath it")
		for side: int in [WEST, NORTH, EAST]:
			var span := faces(front, outward(plan, side))
			check(span.x > span.y, "no extra face into the next hall, forge or unmapped space")
	shell.free()
