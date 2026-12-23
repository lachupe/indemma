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
	well.position = Vector3.ZERO
	well.rotation.y = 0.0
	if bool(anchor.get("drawn_here", false)):
		var planned: Dictionary = anchor["ground_way"]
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
