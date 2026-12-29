# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	var camera := Camera3D.new()
	holder.add_child(camera)
	camera.current = true
	row_of_rooms(holder, camera, 1.0)
	row_of_rooms(holder, camera, 0.09)
	small_walls_far_off(holder, camera)
	kit_walls(holder, camera)
	cone_span()
	print("wall_fade_cone_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func make_room(holder: Node3D, at: Vector3, scale: float) -> Chamber:
	var room := Chamber.new()
	holder.add_child(room)
	room.position = at
	room.scale = Vector3(scale, 1.0, scale)
	room.wall_scale = scale
	var stone: StandardMaterial3D = room.make_material(Color(0.4, 0.4, 0.42))
	for side: int in range(4):
		var group := Node3D.new()
		room.add_child(group)
		room.wall_groups.append(group)
		group.set_meta("plane_center", room.normals[side] * Grid.SIZE / 2)
		var along: Vector3 = room.normals[side].cross(Vector3.UP).abs()
		room.box(group, room.normals[side] * Grid.SIZE / 2 + Vector3.UP * SightCone.Wall.HEIGHT * scale * 0.5,
			along * Grid.SIZE + (Vector3.ONE - along) * 0.3 + Vector3.UP * (SightCone.Wall.HEIGHT * scale - 0.3), stone)
	return room

func look(camera: Camera3D, figure: Vector3, turn: float, scale: float) -> void:
	camera.position = figure + Vector3(sin(turn) * 18.0, 14.0, cos(turn) * 18.0) * scale
	camera.look_at(figure + Vector3.UP * SightCone.MIDDLE * scale)

func row_of_rooms(holder: Node3D, camera: Camera3D, scale: float) -> void:
	var rooms: Array[Chamber] = []
	var cell: float = Grid.SIZE * scale
	for column: int in range(-2, 3):
		rooms.append(make_room(holder, Vector3(column * cell, 0.0, 0.0), scale))
	var south: int = rooms[0].normals.find(Vector3.BACK)
	for here: int in range(1, 4):
		var figure: Vector3 = rooms[here].position
		look(camera, figure, 0.0, scale)
		for room: Chamber in rooms:
			room.update_wall_visibility(camera, figure)
		check(rooms[here].is_wall_faded(south), "at scale %.2f the wall between the camera and the figure fades" % scale)
		var piece := rooms[here].wall_groups[south].get_child(0) as MeshInstance3D
		var shown: Material = piece.material_override
		check(piece.visible and wears_lens(shown) and shown == Palette.lensed(Chamber.opaque_of(piece)),
			"at scale %.2f the faded wall is still drawn, solid with the lens" % scale)
		for other: int in range(rooms.size()):
			if other == here:
				continue
			var beside := rooms[other].wall_groups[south].get_child(0) as MeshInstance3D
			check(not rooms[other].any_wall_faded() and beside.material_override == Chamber.opaque_of(beside),
				"at scale %.2f a wall in the same line %d rooms beside the figure stays solid" % [scale, absi(other - here)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var beside_faded: int = 0
	var cases: int = 0
	for case: int in range(200):
		var figure: Vector3 = rooms[2].position + Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(-6.0, 6.0)) * scale
		look(camera, figure, rng.randf_range(0.0, TAU), scale)
		var eye: Vector3 = camera.get_camera_transform().origin
		for room: Chamber in rooms:
			room.update_wall_visibility(camera, figure)
			for side: int in range(4):
				if not room.is_wall_faded(side):
					continue
				cases += 1
				var middle: Vector3 = room.to_global(room.normals[side] * Grid.SIZE / 2)
				var run: Vector3 = room.normals[side].cross(Vector3.UP) * cell * 0.5
				var nearest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(Vector2(eye.x, eye.z), Vector2(figure.x, figure.z),
					Vector2(middle.x - run.x, middle.z - run.z), Vector2(middle.x + run.x, middle.z + run.z))
				var off: float = nearest[0].distance_to(nearest[1])
				if off > SightCone.RADIUS * scale * (1.0 + SightCone.AT_EYE) + 0.001:
					beside_faded += 1
	check(cases > 0, "at scale %.2f the random looks fade some wall" % scale)
	check(beside_faded == 0, "at scale %.2f no wall further from the line of sight than the cone is wide fades (%d of %d)" % [scale, beside_faded, cases])
	for room: Chamber in rooms:
		room.queue_free()

func small_walls_far_off(holder: Node3D, camera: Camera3D) -> void:
	var room: Chamber = make_room(holder, Vector3.ZERO, 0.09)
	look(camera, Vector3.ZERO, 0.0, 1.0)
	room.update_wall_visibility(camera, Vector3.ZERO)
	check(not room.any_wall_faded(), "a miniature's walls seen from a full-size room's distance are too low to be in the way and stay solid")
	room.queue_free()

func kit_edge(tile: Node3D, from: Vector3, to: Vector3) -> Node3D:
	var edge := Node3D.new()
	tile.add_child(edge)
	edge.set_meta("plane_center", (from + to) * 0.5)
	edge.set_meta("plane_normal", Vector3.BACK)
	edge.set_meta("plane_span", [from, to])
	var piece := MeshInstance3D.new()
	piece.mesh = ShapeLibrary.make_box(Vector3(from.distance_to(to), 3.0, 0.3))
	piece.position = (from + to) * 0.5 + Vector3.UP * 1.5
	var stone: StandardMaterial3D = MaterialLibrary.standard(Color(0.5, 0.45, 0.4), Chamber.PLAIN_ROUGHNESS)
	piece.material_override = stone
	piece.set_meta("opaque_material", stone)
	edge.add_child(piece)
	return edge

func kit_walls(holder: Node3D, camera: Camera3D) -> void:
	var tile := Node3D.new()
	holder.add_child(tile)
	var in_way: Node3D = kit_edge(tile, Vector3(-8.0, 0.0, 8.0), Vector3(8.0, 0.0, 8.0))
	var beside: Node3D = kit_edge(tile, Vector3(8.0, 0.0, 8.0), Vector3(24.0, 0.0, 8.0))
	var behind: Node3D = kit_edge(tile, Vector3(-8.0, 0.0, -8.0), Vector3(8.0, 0.0, -8.0))
	look(camera, Vector3.ZERO, 0.0, 1.0)
	SideKitDraw.fade({0: tile}, camera, Vector3.ZERO, true)
	check(bool(in_way.get_meta("faded", false)), "a kit wall between the camera and the figure fades")
	check(not bool(beside.get_meta("faded", false)), "a kit wall in the same line beside the figure's room stays solid")
	check(not bool(behind.get_meta("faded", false)), "a kit wall behind the figure stays solid")
	tile.queue_free()

func cone_span() -> void:
	var eye := Vector3(0.0, 14.0, 18.0)
	var figure := Vector3(0.0, 0.85, 0.0)
	check(SightCone.covers_span(eye, figure, SightCone.RADIUS, Vector3(-8.0, 0.0, 8.0), Vector3(8.0, 0.0, 8.0)), "a wall across the line is in the cone")
	check(not SightCone.covers_span(eye, figure, SightCone.RADIUS, Vector3(8.0, 0.0, 8.0), Vector3(24.0, 0.0, 8.0)), "a wall beside it is not")
	check(not SightCone.covers_span(eye, figure, SightCone.RADIUS, Vector3(-8.0, 0.0, -8.0), Vector3(8.0, 0.0, -8.0)), "a wall behind the figure is not")
	check(not SightCone.covers_span(eye, figure, SightCone.RADIUS, Vector3(-8.0, 0.0, 30.0), Vector3(8.0, 0.0, 30.0)), "a wall behind the eye is not")
	check(not SightCone.covers_span(eye, figure, 0.0, Vector3(-8.0, 0.0, 8.0), Vector3(8.0, 0.0, 8.0)), "in first person nothing is")
