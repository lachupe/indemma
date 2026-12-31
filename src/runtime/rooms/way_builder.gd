class_name WayBuilder
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")


static func build(view: MapRoomView, well: Node3D, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	LapSpy.lap("way_builder:6")
	if anchor.has("ground_way"):
		LapSpy.lap("way_builder:7")
		return build_ground(view, well, direction, anchor)
	LapSpy.lap("way_builder:8")
	if not WayShape.drawn_room_end(anchor):
		LapSpy.lap("way_builder:9")
		if direction == "down" and WayShape.has_down_opening(anchor):
			LapSpy.lap("way_builder:10")
			return build_room(view, stairs, direction, anchor)
		LapSpy.lap("way_builder:11")
		return WayShape.exit_pivot(direction) + Vector3.UP * 0.35
	LapSpy.lap("way_builder:12")
	return build_room(view, stairs, direction, anchor)

static func build_ground(view: MapRoomView, well: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	LapSpy.lap("way_builder:15")
	var catalogue: MapCatalogue = view.room_build.catalogue
	LapSpy.lap("way_builder:16")
	well.transform = Transform3D.IDENTITY
	LapSpy.lap("way_builder:17")
	var planned: Dictionary = anchor["ground_way"]
	LapSpy.lap("way_builder:18")
	if root_steps(catalogue, planned):
		LapSpy.lap("way_builder:19")
		var frame: Node3D = RoomGroundFrame.land_frame(view, well)
		LapSpy.lap("way_builder:20")
		var roots := MeshInstance3D.new()
		LapSpy.lap("way_builder:21")
		roots.name = "RootSteps"
		LapSpy.lap("way_builder:22")
		roots.mesh = root_mesh(view, frame.transform.basis, WayShape.local_profile(catalogue.layout, view.id, planned))
		LapSpy.lap("way_builder:23")
		roots.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.TIMBER)
		LapSpy.lap("way_builder:24")
		DrawReach.none(roots)
		LapSpy.lap("way_builder:25")
		frame.add_child(roots)
	elif TypedRead.text(planned, "piece") == HillLaneBuilder.PIECE:
		LapSpy.lap("way_builder:27")
		if TypedRead.flag(anchor, "drawn_here"):
			LapSpy.lap("way_builder:28")
			HillLaneBuilder.build(view, RoomGroundFrame.land_frame(view, well), planned)
	elif bool(anchor.get("drawn_here", false)):
		LapSpy.lap("way_builder:30")
		var points: PackedVector3Array = WayShape.local_profile(catalogue.layout, view.id, planned)
		LapSpy.lap("way_builder:31")
		var from: float = float(anchor.get("landing_from", 0.0))
		LapSpy.lap("way_builder:32")
		if from > 0.0 and points.size() > 2:
			LapSpy.lap("way_builder:33")
			points = points.slice(0, int(floorf((1.0 - from) * (points.size() - 1))) + 1)
		LapSpy.lap("way_builder:34")
		var land: Node3D = RoomGroundFrame.land_frame(view, well)
		LapSpy.lap("way_builder:35")
		var model: String = GroundWayBuilder.stair_model(view, direction, anchor)
		LapSpy.lap("way_builder:36")
		if model.is_empty() or GroundWayBuilder.laid_stair(view, land, points, model, str(planned["piece"]) == "model") == null:
			LapSpy.lap("way_builder:37")
			var piece: String = "steps" if str(planned["piece"]) == "model" else str(planned["piece"])
			LapSpy.lap("way_builder:38")
			var stages: Array = []
			LapSpy.lap("way_builder:39")
			for stage: Array in planned.get("stages", []):
				LapSpy.lap("way_builder:40")
				var two: PackedVector3Array = WayShape.local_points(catalogue.layout, view.id, PackedVector3Array([stage[0], stage[1]]))
				LapSpy.lap("way_builder:41")
				stages.append([two[0], two[1]])
			LapSpy.lap("way_builder:42")
			var ladder: Dictionary = planned.get("deck_ladder", {})
			LapSpy.lap("way_builder:43")
			if ladder.has("base"):
				LapSpy.lap("way_builder:44")
				points = WayShape.local_points(catalogue.layout, view.id, sunk_ladder(ladder))
			LapSpy.lap("way_builder:45")
			var out_dir: Vector3 = ladder.get("out", Vector3.ZERO) if ladder.get("out") is Vector3 else Vector3.ZERO
			LapSpy.lap("way_builder:46")
			var rope_across: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x) if out_dir.length() > 0.001 else Vector3.RIGHT
			LapSpy.lap("way_builder:47")
			var drawn: Node3D = GroundWayBuilder.build(land, points, piece, WayShape.local_faces(view.id, planned),
				WayShape.width(), WayShape.local_points(catalogue.layout, view.id, planned.get("course", PackedVector3Array())),
				GroundWayBuilder.rock_for(view, points), stages, str(planned.get("look", "")), str(planned.get("look_by", "")),
				view.kit_tint, rope_across, GroundWayBuilder.local_legs(catalogue.layout, view.id, planned))
			LapSpy.lap("way_builder:51")
			drawn.set_meta(&"way_path", direction)
	LapSpy.lap("way_builder:52")
	return WayShape.point(anchor) + Vector3.UP * 0.35 + WayShape.exit_pivot(direction)

static func root_steps(catalogue: MapCatalogue, way: Dictionary) -> bool:
	LapSpy.lap("way_builder:55")
	if way.get("piece") != "arrow" or way.get("chosen_by") != "hillside":
		LapSpy.lap("way_builder:56")
		return false
	LapSpy.lap("way_builder:57")
	for end: String in ["lo", "hi"]:
		LapSpy.lap("way_builder:58")
		var words: String = RoomWords.joined(catalogue, str(way[end]))
		LapSpy.lap("way_builder:59")
		if "roots and branches as steps" in words or "stairway of tree roots" in words:
			LapSpy.lap("way_builder:60")
			return true
	LapSpy.lap("way_builder:61")
	return false

static func root_mesh(view: MapRoomView, basis: Basis, profile: PackedVector3Array) -> ArrayMesh:
	LapSpy.lap("way_builder:64")
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	LapSpy.lap("way_builder:65")
	var run: Vector3 = profile[-1] - profile[0]
	LapSpy.lap("way_builder:66")
	run.y = 0.0
	LapSpy.lap("way_builder:67")
	var along: Vector3 = run.normalized()
	LapSpy.lap("way_builder:68")
	var across: Vector3 = along.cross(Vector3.UP)
	LapSpy.lap("way_builder:69")
	for row: int in range(3):
		LapSpy.lap("way_builder:70")
		var centre: Vector3 = profile[0] + run * ((row + 0.5) / 6.0)
		LapSpy.lap("way_builder:71")
		var reach: float = WayShape.width() * (0.46 + 0.04 * row)
		LapSpy.lap("way_builder:72")
		var last := Vector3.ZERO
		LapSpy.lap("way_builder:73")
		var last_radius: float = 0.0
		LapSpy.lap("way_builder:74")
		for bend: int in range(7):
			LapSpy.lap("way_builder:75")
			var t: float = (bend - 3) / 3.0
			LapSpy.lap("way_builder:76")
			var point: Vector3 = centre + across * (t * reach) + along * (0.065 * sin(row * 4.0 + bend * 1.6))
			LapSpy.lap("way_builder:77")
			var sample: Vector3 = basis * Vector3(point.x, 0.0, point.z)
			LapSpy.lap("way_builder:78")
			point.y = DrawnGround.in_room(view, RoomGroundFrame.from_ground(view, sample)) - 0.11 * pow(t, 4)
			LapSpy.lap("way_builder:79")
			var radius: float = 0.115 - 0.06 * t * t + 0.012 * sin(row + bend)
			LapSpy.lap("way_builder:80")
			if bend > 0:
				LapSpy.lap("way_builder:81")
				mesher.tube(last, point, last_radius, radius, "bark")
			LapSpy.lap("way_builder:82")
			last = point
			LapSpy.lap("way_builder:83")
			last_radius = radius
	LapSpy.lap("way_builder:84")
	return mesher.timber_mesh()

static func sunk_ladder(ladder: Dictionary) -> PackedVector3Array:
	LapSpy.lap("way_builder:87")
	return PackedVector3Array([ladder["base"], ladder["head"]])

static func build_room(view: MapRoomView, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	LapSpy.lap("way_builder:90")
	var catalogue: MapCatalogue = view.room_build.catalogue
	LapSpy.lap("way_builder:91")
	var way := Node3D.new()
	LapSpy.lap("way_builder:92")
	way.name = "Way"
	LapSpy.lap("way_builder:93")
	way.position = WayShape.exit_pivot(direction)
	LapSpy.lap("way_builder:94")
	stairs.add_child(way)
	LapSpy.lap("way_builder:95")
	RoomWaysBuilder.build(view, way, direction, anchor)
	LapSpy.lap("way_builder:96")
	if direction == "up" and TypedRead.text(anchor, "way") == "winding" and view.terrain == "CITY":
		LapSpy.lap("way_builder:97")
		tower_landing(view, way, anchor)
	LapSpy.lap("way_builder:98")
	var arrow: Vector3 = way.position + WayShape.mouth(anchor) + Vector3.UP * 0.35
	LapSpy.lap("way_builder:99")
	var far_down: String = KnownWays.far_end(catalogue, view.id, "down", DiscoveryPolicy.of(catalogue)) if direction == "down" else ""
	LapSpy.lap("way_builder:100")
	var deep: bool = not far_down.is_empty() and view.laid_out(far_down) \
		and catalogue.layout.ground.stand_height(view.id) - catalogue.layout.ground.stand_height(far_down) > WayShape.stair_most()
	LapSpy.lap("way_builder:102")
	var covered: bool = direction == "down" and view.surfaced and view.buried_way(stairs)
	LapSpy.lap("way_builder:103")
	if direction == "down" and not covered:
		LapSpy.lap("way_builder:104")
		LandHoles.forget(view)
	LapSpy.lap("way_builder:105")
	if (covered or (direction == "down" and deep)) and not WayModel.is_way(view, direction):
		LapSpy.lap("way_builder:106")
		var carry := Transform3D.IDENTITY
		LapSpy.lap("way_builder:107")
		var walk: Node = stairs
		LapSpy.lap("way_builder:108")
		while walk != null and walk != view:
			LapSpy.lap("way_builder:109")
			if walk is Node3D:
				LapSpy.lap("way_builder:110")
				carry = (walk as Node3D).transform * carry
			LapSpy.lap("way_builder:111")
			walk = walk.get_parent()
		LapSpy.lap("way_builder:112")
		var ground: Node3D = RoomGroundFrame.ground_node(view)
		LapSpy.lap("way_builder:113")
		var at: Vector3 = ground.transform.affine_inverse() * (carry * (way.position + WayShape.opening(anchor)))
		LapSpy.lap("way_builder:114")
		at.y = DrawnGround.in_room(view, at)
		LapSpy.lap("way_builder:115")
		arrow = carry.affine_inverse() * (ground.transform * (at + Vector3.UP * 0.9))
		LapSpy.lap("way_builder:116")
		if covered:
			LapSpy.lap("way_builder:117")
			LandHoles.mark(view, carry * way.transform, anchor)
		else:
			LapSpy.lap("way_builder:119")
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			LapSpy.lap("way_builder:120")
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	LapSpy.lap("way_builder:121")
	return arrow

static func landing_course(outer: Rect2, hole: Rect2, top: float, thickness: float) -> Array[AABB]:
	LapSpy.lap("way_builder:124")
	var slabs: Array[AABB] = []
	LapSpy.lap("way_builder:125")
	if not outer.encloses(hole) or not hole.has_area():
		LapSpy.lap("way_builder:126")
		return slabs
	LapSpy.lap("way_builder:127")
	var edges: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, hole.position.y - outer.position.y)),
		Rect2(Vector2(outer.position.x, hole.end.y), Vector2(outer.size.x, outer.end.y - hole.end.y)),
		Rect2(Vector2(outer.position.x, hole.position.y), Vector2(hole.position.x - outer.position.x, hole.size.y)),
		Rect2(Vector2(hole.end.x, hole.position.y), Vector2(outer.end.x - hole.end.x, hole.size.y)),
	]
	LapSpy.lap("way_builder:133")
	for edge: Rect2 in edges:
		LapSpy.lap("way_builder:134")
		if edge.has_area():
			LapSpy.lap("way_builder:135")
			slabs.append(AABB(Vector3(edge.position.x, top - thickness, edge.position.y), Vector3(edge.size.x, thickness, edge.size.y)))
	LapSpy.lap("way_builder:136")
	return slabs

static func tower_part(group: Node3D, mesh: Mesh, point: Vector3, scale: Vector3, turn: float = 0.0) -> void:
	LapSpy.lap("way_builder:139")
	var part := MeshInstance3D.new()
	LapSpy.lap("way_builder:140")
	part.mesh = mesh
	LapSpy.lap("way_builder:141")
	part.material_override = HouseScans.piece_material(mesh)
	LapSpy.lap("way_builder:142")
	part.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), point)
	LapSpy.lap("way_builder:143")
	group.add_child(part)

static func tower_guard(group: Node3D, rail: Mesh, post: Mesh, start: Vector3, finish: Vector3) -> void:
	LapSpy.lap("way_builder:146")
	var length := start.distance_to(finish)
	LapSpy.lap("way_builder:147")
	var width := rail.get_aabb().size.x
	LapSpy.lap("way_builder:148")
	var runs := maxi(1, roundi(length / width))
	LapSpy.lap("way_builder:149")
	var turn := PI * 0.5 if is_equal_approx(start.x, finish.x) else 0.0
	LapSpy.lap("way_builder:150")
	for i: int in range(runs):
		LapSpy.lap("way_builder:151")
		var at := start.lerp(finish, (float(i) + 0.5) / runs)
		LapSpy.lap("way_builder:152")
		tower_part(group, rail, at, Vector3(length / (runs * width), 1.0, 1.0), turn)
	LapSpy.lap("way_builder:153")
	tower_part(group, post, finish, Vector3.ONE)

static func tower_landing(view: MapRoomView, way: Node3D, anchor: Dictionary) -> void:
	LapSpy.lap("way_builder:156")
	var map := view.catalogue_of()
	LapSpy.lap("way_builder:157")
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	LapSpy.lap("way_builder:158")
	var place := TypedRead.dict(places, map.layout.frame_of(view.id))
	LapSpy.lap("way_builder:159")
	var landings := TypedRead.dict(place, "tower_landings")
	LapSpy.lap("way_builder:160")
	if landings.is_empty():
		LapSpy.lap("way_builder:161")
		return
	LapSpy.lap("way_builder:162")
	var row := TypedRead.dict(landings, OverlayKeys.stable_key(map, view.id))
	LapSpy.lap("way_builder:163")
	var side := Grid.SIDES.find(TypedRead.text(row, "wall"))
	LapSpy.lap("way_builder:164")
	if side < 0 or view.open_sides[side] or RectIndex.room_units(map.layout, view.id) != Vector2.ONE:
		LapSpy.lap("way_builder:165")
		return
	LapSpy.lap("way_builder:166")
	var above := KnownWays.far_end(map, view.id, "up", DiscoveryPolicy.of(map))
	LapSpy.lap("way_builder:167")
	if above.is_empty() or OverlayKeys.stable_key(map, above) != TypedRead.text(row, "above"):
		LapSpy.lap("way_builder:168")
		return
	LapSpy.lap("way_builder:169")
	var frame := WayShape.frame("up", anchor)
	LapSpy.lap("way_builder:170")
	var outward := RectIndex.side_normal(side)
	LapSpy.lap("way_builder:171")
	var basis := Basis.looking_at(-outward)
	LapSpy.lap("way_builder:172")
	var back := Grid.SIZE * 0.5 - frame.origin.dot(outward)
	LapSpy.lap("way_builder:173")
	var cut := WayShape.hole(anchor).grow(WayShape.opening_margin())
	LapSpy.lap("way_builder:174")
	var rim := cut.grow(1.2)
	LapSpy.lap("way_builder:175")
	if back < rim.end.y or back - rim.end.y > 1.0 or absf(frame.origin.dot(basis.x)) + rim.end.x > Grid.SIZE * 0.5:
		LapSpy.lap("way_builder:176")
		return
	LapSpy.lap("way_builder:177")
	rim.size.y = back - rim.position.y
	LapSpy.lap("way_builder:178")
	var kit := TypedRead.text(row, "kit")
	LapSpy.lap("way_builder:179")
	var pillars := CaveKit.pillar_parts(kit)
	LapSpy.lap("way_builder:180")
	var rail := CaveKit.loaded(kit + "/landing_run", WallKits.kit_path(TypedRead.text(row, "rail")))
	LapSpy.lap("way_builder:181")
	var post := CaveKit.loaded(kit + "/landing_post", WallKits.kit_path(TypedRead.text(row, "post")))
	LapSpy.lap("way_builder:182")
	if pillars.is_empty() or rail == null or post == null:
		LapSpy.lap("way_builder:183")
		return
	LapSpy.lap("way_builder:184")
	var landing := Node3D.new()
	LapSpy.lap("way_builder:185")
	landing.name = "TowerLanding"
	LapSpy.lap("way_builder:186")
	landing.basis = frame.basis.inverse() * basis
	LapSpy.lap("way_builder:187")
	way.add_child(landing)
	LapSpy.lap("way_builder:188")
	var top := WayShape.reach_of(anchor, "up") - 0.03
	LapSpy.lap("way_builder:189")
	var stone := HouseScans.material_for("stone")
	LapSpy.lap("way_builder:190")
	HouseKitCrown.add_course(landing, "Deck", landing_course(rim, cut, top, 0.18), stone)
	LapSpy.lap("way_builder:191")
	HouseKitCrown.add_course(landing, "Lintels", landing_course(rim.grow(-0.09), cut.grow(0.06), top - 0.18, 0.28), stone)
	LapSpy.lap("way_builder:192")
	var corners := rim.grow(-0.6)
	LapSpy.lap("way_builder:193")
	for x: float in [corners.position.x, corners.end.x]:
		LapSpy.lap("way_builder:194")
		for z: float in [corners.position.y, corners.end.y]:
			LapSpy.lap("way_builder:195")
			var foot := frame.origin + basis * Vector3(x, 0.0, z)
			LapSpy.lap("way_builder:196")
			var floor_y := DrawnGround.in_room(view, foot) - frame.origin.y - 0.08
			LapSpy.lap("way_builder:197")
			for tier: Array in CaveKit.pillar_stack(pillars, top - 0.46 - floor_y):
				LapSpy.lap("way_builder:198")
				tower_part(landing, tier[0] as Mesh, Vector3(x, floor_y + float(tier[1]), z), Vector3(0.7, float(tier[2]), 0.7))
	LapSpy.lap("way_builder:199")
	var guard := cut.grow(0.75)
	LapSpy.lap("way_builder:200")
	var left := Vector3(guard.position.x, top, guard.end.y)
	LapSpy.lap("way_builder:201")
	var right := Vector3(guard.end.x, top, guard.end.y)
	LapSpy.lap("way_builder:202")
	var front := Vector3(guard.end.x, top, guard.position.y)
	LapSpy.lap("way_builder:203")
	if frame.origin.dot(basis.x) < 0.0:
		LapSpy.lap("way_builder:204")
		front.x = left.x
		LapSpy.lap("way_builder:205")
		var swap := left
		LapSpy.lap("way_builder:206")
		left = right
		LapSpy.lap("way_builder:207")
		right = swap
	LapSpy.lap("way_builder:208")
	tower_part(landing, post, left, Vector3.ONE)
	LapSpy.lap("way_builder:209")
	tower_guard(landing, rail, post, left, right)
	LapSpy.lap("way_builder:210")
	tower_guard(landing, rail, post, right, front)
