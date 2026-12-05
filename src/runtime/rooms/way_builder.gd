class_name WayBuilder
extends RefCounted


static func build(view: MapRoomView, well: Node3D, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	if direction == "up" and BankMouth.from_room(view.room_build.catalogue, view.id):
		return WayShape.exit_pivot(direction) + Vector3.UP * 0.35
	if anchor.has("ground_way"):
		return build_ground(view, well, direction, anchor)
	if anchor.has("way") and WayShape.arrow_only(anchor):
		return WayShape.exit_pivot(direction) + Vector3.UP * 0.35
	return build_room(view, stairs, direction, anchor)

static func build_ground(view: MapRoomView, well: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	well.position = Vector3.ZERO
	well.rotation.y = 0.0
	if bool(anchor.get("drawn_here", false)):
		var planned: Dictionary = anchor["ground_way"]
		var points: PackedVector3Array = GroundWays.local_profile(catalogue.layout, view.id, planned)
		var from: float = float(anchor.get("landing_from", 0.0))
		if from > 0.0 and points.size() > 2:
			points = points.slice(0, int(floorf((1.0 - from) * (points.size() - 1))) + 1)
		var land: Node3D = RoomGroundFrame.land_frame(view, well)
		var model: String = GroundWayBuilder.stair_model(view, direction, anchor)
		if model.is_empty() or GroundWayBuilder.laid_stair(view, land, points, model, str(planned["piece"]) == "model") == null:
			var piece: String = "steps" if str(planned["piece"]) == "model" else str(planned["piece"])
			var stages: Array = []
			for stage: Array in planned.get("stages", []):
				var two: PackedVector3Array = GroundWays.local_points(catalogue.layout, view.id, PackedVector3Array([stage[0], stage[1]]))
				stages.append([two[0], two[1]])
			GroundWayBuilder.build(land, points, piece, GroundWays.local_faces(catalogue.layout, view.id, planned),
				GroundWays.WIDTH, GroundWays.local_points(catalogue.layout, view.id, planned.get("course", PackedVector3Array())),
				GroundWayBuilder.rock_for(view, piece), stages, str(planned.get("look", "")), str(planned.get("look_by", "")),
				view.kit_tint)
	return WayShape.point(anchor) + Vector3.UP * 0.35 + WayShape.exit_pivot(direction)

static func build_room(view: MapRoomView, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	var way := Node3D.new()
	way.name = "Way"
	way.position = WayShape.exit_pivot(direction)
	stairs.add_child(way)
	RoomWaysBuilder.build(view, way, direction, anchor)
	var arrow: Vector3 = way.position + WayShape.mouth(anchor) + Vector3.UP * 0.35
	var far_down: String = BakedRooms.far_end(catalogue, view.id, "down") if direction == "down" else ""
	var deep: bool = not far_down.is_empty() and view.laid_out(far_down) \
		and catalogue.layout.ground.stand_height(view.id) - catalogue.layout.ground.stand_height(far_down) > GroundWays.STAIR_MOST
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
		at.y = GroundHeight.in_room(view, at)
		arrow = carry.affine_inverse() * (ground.transform * (at + Vector3.UP * 0.9))
		if covered:
			LandHoles.mark(view, carry * way.transform, anchor)
		else:
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	return arrow
