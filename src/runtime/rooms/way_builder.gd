class_name WayBuilder
extends RefCounted


class Started:
	extends RefCounted
	var well: Node3D
	var stairs: Node3D
	var direction: String
	var anchor: Dictionary
	var way: Node3D
	var room: RoomWayPlan
	var land: Node3D
	var ground: GroundWayPlan
	var draft: WayDraft

static func begin(view: MapRoomView, well: Node3D, stairs: Node3D, direction: String, anchor: Dictionary) -> Started:
	var started := Started.new()
	started.well = well
	started.stairs = stairs
	started.direction = direction
	started.anchor = anchor
	if anchor.has("ground_way"):
		begin_ground(view, started)
	elif WayShape.drawn_room_end(anchor) or (direction == "down" and WayShape.has_down_opening(anchor)):
		begin_room(view, started)
	return started

static func finish(view: MapRoomView, started: Started) -> Vector3:
	if started.ground != null:
		GroundWayBuilder.hang(started.land, started.ground, started.draft).set_meta(&"way_path", started.direction)
	if started.anchor.has("ground_way"):
		return WayShape.point(started.anchor) + Vector3.UP * 0.35 + WayShape.exit_pivot(started.direction)
	if started.way == null:
		return WayShape.exit_pivot(started.direction) + Vector3.UP * 0.35
	return finish_room(view, started)

static func begin_ground(view: MapRoomView, started: Started) -> void:
	var well: Node3D = started.well
	var direction: String = started.direction
	var anchor: Dictionary = started.anchor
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
	elif TypedRead.text(planned, "piece") == HillLaneBuilder.PIECE:
		if TypedRead.flag(anchor, "drawn_here"):
			HillLaneBuilder.build(view, RoomGroundFrame.land_frame(view, well), planned)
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
			started.land = land
			started.ground = GroundWayBuilder.plan(points, piece, WayShape.local_faces(view.id, planned),
				WayShape.width(), WayShape.local_points(catalogue.layout, view.id, planned.get("course", PackedVector3Array())),
				GroundWayBuilder.rock_for(view, points), stages, str(planned.get("look", "")), str(planned.get("look_by", "")),
				view.kit_tint, rope_across, GroundWayBuilder.local_legs(catalogue.layout, view.id, planned))
			started.draft = started.ground.draft()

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

static func begin_room(view: MapRoomView, started: Started) -> void:
	var way := Node3D.new()
	way.name = "Way"
	way.position = WayShape.exit_pivot(started.direction)
	started.stairs.add_child(way)
	started.way = way
	started.room = RoomWaysBuilder.plan(view, way, started.direction, started.anchor)
	if started.room != null:
		started.draft = RoomWaysBuilder.draft_of(started.room)

static func finish_room(view: MapRoomView, started: Started) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	var way: Node3D = started.way
	var stairs: Node3D = started.stairs
	var direction: String = started.direction
	var anchor: Dictionary = started.anchor
	if started.room != null:
		RoomWaysBuilder.hang(view, way, started.room, started.draft)
	if direction == "up" and TypedRead.text(anchor, "way") == "winding" and view.terrain == "CITY":
		tower_landing(view, way, anchor)
	var arrow: Vector3 = way.position + WayShape.mouth(TypedRead.dict_of(view.anchors.get("exit:" + direction, anchor))) + Vector3.UP * 0.35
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
		elif not anchor.has(WayShape.PANEL):
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	return arrow

static func landing_course(outer: Rect2, hole: Rect2, top: float, thickness: float) -> Array[AABB]:
	var slabs: Array[AABB] = []
	if not outer.encloses(hole) or not hole.has_area():
		return slabs
	var edges: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, hole.position.y - outer.position.y)),
		Rect2(Vector2(outer.position.x, hole.end.y), Vector2(outer.size.x, outer.end.y - hole.end.y)),
		Rect2(Vector2(outer.position.x, hole.position.y), Vector2(hole.position.x - outer.position.x, hole.size.y)),
		Rect2(Vector2(hole.end.x, hole.position.y), Vector2(outer.end.x - hole.end.x, hole.size.y)),
	]
	for edge: Rect2 in edges:
		if edge.has_area():
			slabs.append(AABB(Vector3(edge.position.x, top - thickness, edge.position.y), Vector3(edge.size.x, thickness, edge.size.y)))
	return slabs

static func tower_part(group: Node3D, mesh: Mesh, point: Vector3, scale: Vector3, turn: float = 0.0) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = HouseScans.piece_material(mesh)
	part.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), point)
	group.add_child(part)

static func tower_guard(group: Node3D, rail: Mesh, post: Mesh, start: Vector3, finish: Vector3) -> void:
	var length := start.distance_to(finish)
	var width := rail.get_aabb().size.x
	var runs := maxi(1, roundi(length / width))
	var turn := PI * 0.5 if is_equal_approx(start.x, finish.x) else 0.0
	for i: int in range(runs):
		var at := start.lerp(finish, (float(i) + 0.5) / runs)
		tower_part(group, rail, at, Vector3(length / (runs * width), 1.0, 1.0), turn)
	tower_part(group, post, finish, Vector3.ONE)

static func tower_landing(view: MapRoomView, way: Node3D, anchor: Dictionary) -> void:
	var map := view.catalogue_of()
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	var place := TypedRead.dict(places, map.layout.frame_of(view.id))
	var landings := TypedRead.dict(place, "tower_landings")
	if landings.is_empty():
		return
	var row := TypedRead.dict(landings, OverlayKeys.stable_key(map, view.id))
	var side := Grid.SIDES.find(TypedRead.text(row, "wall"))
	if side < 0 or view.open_sides[side] or RectIndex.room_units(map.layout, view.id) != Vector2.ONE:
		return
	var above := KnownWays.far_end(map, view.id, "up", DiscoveryPolicy.of(map))
	if above.is_empty() or OverlayKeys.stable_key(map, above) != TypedRead.text(row, "above"):
		return
	var frame := WayShape.frame("up", anchor)
	var outward := RectIndex.side_normal(side)
	var basis := Basis.looking_at(-outward)
	var back := Grid.SIZE * 0.5 - frame.origin.dot(outward)
	var cut := WayShape.hole(anchor).grow(WayShape.opening_margin())
	var rim := cut.grow(1.2)
	if back < rim.end.y or back - rim.end.y > 1.0 or absf(frame.origin.dot(basis.x)) + rim.end.x > Grid.SIZE * 0.5:
		return
	rim.size.y = back - rim.position.y
	var kit := TypedRead.text(row, "kit")
	var pillars := CaveKit.pillar_parts(kit)
	var rail := CaveKit.loaded(kit + "/landing_run", WallKits.kit_path(TypedRead.text(row, "rail")))
	var post := CaveKit.loaded(kit + "/landing_post", WallKits.kit_path(TypedRead.text(row, "post")))
	if pillars.is_empty() or rail == null or post == null:
		return
	var landing := Node3D.new()
	landing.name = "TowerLanding"
	landing.basis = frame.basis.inverse() * basis
	way.add_child(landing)
	var top := WayShape.reach_of(anchor, "up") - 0.03
	var stone := HouseScans.material_for("stone")
	HouseKitCrown.add_course(landing, "Deck", landing_course(rim, cut, top, 0.18), stone)
	HouseKitCrown.add_course(landing, "Lintels", landing_course(rim.grow(-0.09), cut.grow(0.06), top - 0.18, 0.28), stone)
	var corners := rim.grow(-0.6)
	for x: float in [corners.position.x, corners.end.x]:
		for z: float in [corners.position.y, corners.end.y]:
			var foot := frame.origin + basis * Vector3(x, 0.0, z)
			var floor_y := DrawnGround.in_room(view, foot) - frame.origin.y - 0.08
			for tier: Array in CaveKit.pillar_stack(pillars, top - 0.46 - floor_y):
				tower_part(landing, tier[0] as Mesh, Vector3(x, floor_y + float(tier[1]), z), Vector3(0.7, float(tier[2]), 0.7))
	var guard := cut.grow(0.75)
	var left := Vector3(guard.position.x, top, guard.end.y)
	var right := Vector3(guard.end.x, top, guard.end.y)
	var front := Vector3(guard.end.x, top, guard.position.y)
	if frame.origin.dot(basis.x) < 0.0:
		front.x = left.x
		var swap := left
		left = right
		right = swap
	tower_part(landing, post, left, Vector3.ONE)
	tower_guard(landing, rail, post, left, right)
	tower_guard(landing, rail, post, right, front)
