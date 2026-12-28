class_name WayBuilder
extends RefCounted


static func build(view: MapRoomView, well: Node3D, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	if anchor.has("ground_way"):
		return build_ground(view, well, direction, anchor)
	if not WayShape.drawn_room_end(anchor):
		if direction == "down" and WayShape.has_down_opening(anchor):
			return build_room(view, stairs, direction, anchor)
		return WayShape.exit_pivot(direction) + Vector3.UP * 0.35
	return build_room(view, stairs, direction, anchor)

static func build_ground(view: MapRoomView, well: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	well.transform = Transform3D.IDENTITY
	var planned: Dictionary = anchor["ground_way"]
	if root_steps(catalogue, planned):
		var frame: Node3D = RoomGroundFrame.land_frame(view, well)
		var roots := MeshInstance3D.new()
		roots.name = "RootSteps"
		roots.mesh = root_mesh(view, frame.transform.basis, WayShape.local_profile(catalogue.layout, view.id, planned))
		roots.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.TIMBER)
		DrawReach.none(roots)
		frame.add_child(roots)
	elif bool(anchor.get("drawn_here", false)):
		var points: PackedVector3Array = WayShape.local_profile(catalogue.layout, view.id, planned)
		var from: float = float(anchor.get("landing_from", 0.0))
		if from > 0.0 and points.size() > 2:
			points = points.slice(0, int(floorf((1.0 - from) * (points.size() - 1))) + 1)
		var land: Node3D = RoomGroundFrame.land_frame(view, well)
		var model: String = GroundWayBuilder.stair_model(view, direction, anchor)
		if model.is_empty() or GroundWayBuilder.laid_stair(view, land, points, model, str(planned["piece"]) == "model") == null:
			var piece: String = "steps" if str(planned["piece"]) == "model" else str(planned["piece"])
			var stages: Array = []
			for stage: Array in planned.get("stages", []):
				var two: PackedVector3Array = WayShape.local_points(catalogue.layout, view.id, PackedVector3Array([stage[0], stage[1]]))
				stages.append([two[0], two[1]])
			var ladder: Dictionary = planned.get("deck_ladder", {})
			if ladder.has("base"):
				points = WayShape.local_points(catalogue.layout, view.id, sunk_ladder(ladder))
			var out_dir: Vector3 = ladder.get("out", Vector3.ZERO) if ladder.get("out") is Vector3 else Vector3.ZERO
			var rope_across: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x) if out_dir.length() > 0.001 else Vector3.RIGHT
			GroundWayBuilder.build(land, points, piece, WayShape.local_faces(view.id, planned),
				WayShape.width(), WayShape.local_points(catalogue.layout, view.id, planned.get("course", PackedVector3Array())),
				GroundWayBuilder.rock_for(view, points), stages, str(planned.get("look", "")), str(planned.get("look_by", "")),
				view.kit_tint, rope_across, GroundWayBuilder.local_legs(catalogue.layout, view.id, planned))
	return WayShape.point(anchor) + Vector3.UP * 0.35 + WayShape.exit_pivot(direction)

static func root_steps(catalogue: MapCatalogue, way: Dictionary) -> bool:
	if way.get("piece") != "arrow" or way.get("chosen_by") != "hillside":
		return false
	for end: String in ["lo", "hi"]:
		var words: String = RoomWords.joined(catalogue, str(way[end]))
		if "roots and branches as steps" in words or "stairway of tree roots" in words:
			return true
	return false

static func root_mesh(view: MapRoomView, basis: Basis, profile: PackedVector3Array) -> ArrayMesh:
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var run: Vector3 = profile[-1] - profile[0]
	run.y = 0.0
	var along: Vector3 = run.normalized()
	var across: Vector3 = along.cross(Vector3.UP)
	for row: int in range(3):
		var centre: Vector3 = profile[0] + run * ((row + 0.5) / 6.0)
		var reach: float = WayShape.width() * (0.46 + 0.04 * row)
		var last := Vector3.ZERO
		var last_radius: float = 0.0
		for bend: int in range(7):
			var t: float = (bend - 3) / 3.0
			var point: Vector3 = centre + across * (t * reach) + along * (0.065 * sin(row * 4.0 + bend * 1.6))
			var sample: Vector3 = basis * Vector3(point.x, 0.0, point.z)
			point.y = DrawnGround.in_room(view, RoomGroundFrame.from_ground(view, sample)) - 0.11 * pow(t, 4)
			var radius: float = 0.115 - 0.06 * t * t + 0.012 * sin(row + bend)
			if bend > 0:
				mesher.tube(last, point, last_radius, radius, "bark")
			last = point
			last_radius = radius
	return mesher.timber_mesh()

static func sunk_ladder(ladder: Dictionary) -> PackedVector3Array:
	return PackedVector3Array([ladder["base"], ladder["head"]])

static func build_room(view: MapRoomView, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	var way := Node3D.new()
	way.name = "Way"
	way.position = WayShape.exit_pivot(direction)
	stairs.add_child(way)
	RoomWaysBuilder.build(view, way, direction, anchor)
	var arrow: Vector3 = way.position + WayShape.mouth(anchor) + Vector3.UP * 0.35
	var far_down: String = KnownWays.far_end(catalogue, view.id, "down", DiscoveryPolicy.of(catalogue)) if direction == "down" else ""
	var deep: bool = not far_down.is_empty() and view.laid_out(far_down) \
		and catalogue.layout.ground.stand_height(view.id) - catalogue.layout.ground.stand_height(far_down) > WayShape.stair_most()
	var covered: bool = direction == "down" and view.surfaced and view.buried_way(stairs)
	if direction == "down" and not covered:
		LandHoles.forget(view)
	if (covered or (direction == "down" and deep)) and not WayModel.is_way(view, direction):
		var carry := Transform3D.IDENTITY
		var walk: Node = stairs
		while walk != null and walk != view:
			if walk is Node3D:
				carry = (walk as Node3D).transform * carry
			walk = walk.get_parent()
		var ground: Node3D = RoomGroundFrame.ground_node(view)
		var at: Vector3 = ground.transform.affine_inverse() * (carry * (way.position + WayShape.opening(anchor)))
		at.y = DrawnGround.in_room(view, at)
		arrow = carry.affine_inverse() * (ground.transform * (at + Vector3.UP * 0.9))
		if covered:
			LandHoles.mark(view, carry * way.transform, anchor)
		else:
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	return arrow
