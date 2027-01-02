extends RefCounted

class Layout extends Node3D:
	var footprints: Array[Vector3] = []
	var metres := Vector2.ONE
	var within := Rect2()

	func local_size(size: Vector2, turned: bool) -> Vector2:
		return (Vector2(size.y, size.x) if turned else size) / metres

	func fit(group: Node3D, turned: bool) -> void:
		fit_yaw(group, PI / 2 if turned else 0.0)

	func fit_yaw(group: Node3D, yaw: float) -> void:
		group.basis = Basis.from_scale(Vector3(1.0 / metres.x, 1.0, 1.0 / metres.y)) * Basis(Vector3.UP, yaw)

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const BARN_STALLS_PATH := "res://data/house_kit/barn_stalls.json"
const STALL_FINISH: Dictionary[String, String] = {
	"timber": "604431",
	"oak": "98714e",
	"stone": "9c9589",
	"wrought_iron": "3a3734",
}
const WALL_LIMIT := Grid.SIZE * 0.5 - 0.82
const STALL_HEIGHT := 2.44
const STALL_DEPTH := 3.65
const SPACING := 0.55

static func barn_stall_spec(room_id: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(BARN_STALLS_PATH)), "rooms"), room_id)

static func _load_stall_mesh(model_path: String) -> Mesh:
	var res := KitLoad.loaded(model_path)
	if not res is PackedScene:
		if not KitLoad.failed(model_path):
			KitLoad.note_stand_in(model_path)
		return null
	var root := (res as PackedScene).instantiate()
	var found: Mesh = _first_mesh(root)
	root.free()
	return found

static func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D:
		return (node as MeshInstance3D).mesh
	for child: Node in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null

static func _stall_bay_mesh(model_path: String) -> Mesh:
	return ModelMeshes.of("barn_stall:" + model_path, _load_stall_mesh.bind(model_path))

static func _apply_stall_materials(mi: MeshInstance3D, mesh: Mesh) -> void:
	if ModelMeshes.is_stand_in(mesh):
		return
	for surface: int in mesh.get_surface_count():
		var base := mesh.surface_get_material(surface)
		var mat_name := base.resource_name if base != null else ""
		if STALL_FINISH.has(mat_name):
			mi.set_surface_override_material(surface, HouseScans.shared_for(mat_name, STALL_FINISH[mat_name]))

static func _swap_stall_mesh(mi: MeshInstance3D, real: Resource, model_path: String) -> void:
	if real == null:
		return
	var mesh := _stall_bay_mesh(model_path)
	if mesh == null:
		return
	mi.mesh = mesh
	_apply_stall_materials(mi, mesh)

static func _attach_stall_bay(group: Node3D, model_path: String) -> bool:
	var mesh := _stall_bay_mesh(model_path)
	if mesh == null:
		return false
	var mi := MeshInstance3D.new()
	mi.name = "TimberStallBay"
	mi.mesh = mesh
	_apply_stall_materials(mi, mesh)
	if ModelMeshes.is_stand_in(mesh):
		mi.set_meta(ModelMeshes.LOCAL_RENEWAL, true)
		KitLoad.late_for(mi, model_path, _swap_stall_mesh.bind(model_path))
	group.add_child(mi)
	return true

static func _side_axis(side_name: String) -> Vector3:
	match side_name:
		"west":
			return Vector3.LEFT
		"north":
			return Vector3.FORWARD
		"south":
			return Vector3.BACK
		_:
			return Vector3.RIGHT

static func _side_yaw(side_name: String) -> float:
	match side_name:
		"west":
			return PI
		"north":
			return PI * 0.5
		"south":
			return -PI * 0.5
		_:
			return 0.0

static func _build_barn_stalls(room: MapRoomView, furniture: Layout, area: ActiveArea, taken: Array[Vector3],
		spots: Array[Vector3], catalogue: MapCatalogue, overlay: MapOverlay, spec: Dictionary, scale: float) -> void:
	var model_path := TypedRead.text(spec, "model")
	if model_path.is_empty():
		return
	var side_name := TypedRead.text(spec, "side", "east")
	var across := _side_axis(side_name)
	var yaw := _side_yaw(side_name)
	var along := Vector3.BACK if across.x != 0.0 else Vector3.RIGHT
	var dims := furniture.metres
	var depth := TypedRead.num(spec, "depth", STALL_DEPTH)
	var stall_height := TypedRead.num(spec, "height", STALL_HEIGHT)
	var bay_width := TypedRead.num(spec, "bay_width", 3.3)
	var inset := depth * 0.5 / (dims.x if across.x != 0.0 else dims.y)
	var spacing := bay_width / (dims.y if across.x != 0.0 else dims.x)
	var bays := floori(6.6 / spacing)
	var turned := across.z != 0.0
	for index: int in range(-bays, bays + 1):
		var at := across * (WALL_LIMIT - 0.035 - inset) + along * spacing * index
		var foot := area.stand.lerp(at, scale)
		var height := Ceiling.height_over(room, catalogue, overlay, foot) - DrawnGround.in_room(room, foot)
		if inset * 2.0 + 1.2 * area.play_scale < WALL_LIMIT and height >= stall_height * scale:
			_try_stall_bay(room, furniture, area, taken, spots, at, turned, yaw, Vector2(depth, 0.29), model_path)

static func _try_stall_bay(room: MapRoomView, furniture: Layout, area: ActiveArea, taken: Array[Vector3],
		spots: Array[Vector3], at: Vector3, turned: bool, yaw: float, size: Vector2, model_path: String) -> bool:
	var span := furniture.local_size(size, turned)
	var rect := Rect2(Vector2(at.x, at.z) - span * 0.5, span)
	if (furniture.within.has_area() and not furniture.within.encloses(rect)) or not free_area(rect, area, taken, room):
		return false
	var group := Node3D.new()
	group.name = "StallBay"
	furniture.add_child(group, true)
	group.position = at
	Placement.place(group, Placement.spot(Placement.under_ground(room, furniture)), Placement.Footing.SLOPE)
	furniture.fit_yaw(group, yaw)
	if not _attach_stall_bay(group, model_path):
		divider(group)
	var footprint := samples(rect)
	taken.append_array(footprint)
	spots.append_array(footprint)
	return true

static func purpose(room: MapRoomView, catalogue: MapCatalogue) -> String:
	if room.sky != BakedRooms.ROOFED or room.miniature or room.bridge or PlayZone.dressing_in(room.play_zone) == PlayZone.BARE:
		return ""
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(room.id):
		return ""
	var dims := catalogue.layout.dims_of(room.id)
	if dims.x <= 0 or dims.y <= 0:
		return ""
	if not barn_stall_spec(room.id).is_empty():
		return "stable"
	var name := RoomWords.name_of(catalogue, room.id)
	if WordLists.rx("house_furniture.STABLE").search(name) != null:
		return "stable"
	if WordLists.rx("house_furniture.DINING").search(name) != null:
		return "dining"
	var words := RoomWords.description_of(catalogue, room.id)
	if WordLists.rx("house_furniture.TABLES").search(words) != null and WordLists.rx("house_furniture.SEATS").search(words) != null:
		return "dining"
	return "house"

static func excess_hay(item: Dictionary, piles: int) -> bool:
	return piles >= 3 and PropAmounts.spare(item) and not item.has("at") and not TypedRead.flag(item, "by_hand")


static func reserve_entry(area: ActiveArea, window: Dictionary, side: int) -> void:
	var at := TypedRead.arr(window, "at")
	if at.size() != 2:
		return
	var centre := Vector3(TypedRead.num_of(at[0]), 0, -TypedRead.num_of(at[1]))
	var tangent := Vector3.UP.cross(ActiveArea.SIDE_NORMALS[side])
	var width := TypedRead.num(window, "width")
	var count := maxi(1, ceili(width / ActiveArea.WAY_HALF))
	for step: int in count + 1:
		area.ways_to([centre + tangent * width * (float(step) / count - 0.5)])

static func routes(room: MapRoomView, catalogue: MapCatalogue) -> ActiveArea:
	var source := RoomArea.of(room)
	var area := ActiveArea.new()
	area.stand = source.stand
	area.zone = source.zone
	area.ways.assign(source.ways)
	area.swings.assign(source.swings)
	if WayRecords.ours(catalogue):
		for side: int in Grid.SIDES.size():
			var row := WayRecords.side_row(catalogue, room.id, Grid.SIDES[side])
			area.reserve_swing(row, room.id, side)
			for face: Dictionary in TypedRead.dict(row, "faces").values():
				if face.get("room") == room.id and face.get("dir") == Grid.SIDES[side]:
					reserve_entry(area, TypedRead.dict(face, "window"), side)
	var scale := PlayZone.scale_in(room.play_zone)
	if not area.zone.is_empty() and scale < 1.0:
		area.play_scale = scale
		var expanded := area.laid()
		var centre := Vector2(area.stand.x, area.stand.z)
		for sweep: Rect2 in area.swings:
			expanded.swings.append(Rect2(centre + (sweep.position - centre) / scale, sweep.size / scale))
		return expanded
	return area

static func samples(rect: Rect2) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var nx := ceili(rect.size.x / SPACING)
	var nz := ceili(rect.size.y / SPACING)
	var step := rect.size / Vector2(nx, nz)
	var radius := step.length() * 0.5
	for x: int in nx:
		for z: int in nz:
			var p := rect.position + step * Vector2(x + 0.5, z + 0.5)
			spots.append(Vector3(p.x, p.y, radius))
	return spots

static func within_walls(room: MapRoomView, rect: Rect2) -> bool:
	var middle := rect.get_center()
	var at := Vector3(middle.x, 0, middle.y)
	for side: int in Grid.SIDES.size():
		var facts := RoomBuild.side(room, side)
		if not TypedRead.flag(facts, "walled"):
			continue
		var normal := ActiveArea.SIDE_NORMALS[side]
		var depth := rect.size.x if normal.x != 0.0 else rect.size.y
		var width := rect.size.y if normal.x != 0.0 else rect.size.x
		var probe := at + normal * (depth - width) * 0.5
		if not PropSlots.wall_clearance(probe, normal, TypedRead.arr(facts, "stretches"), width * 0.5).is_equal_approx(probe):
			return false
	return true

static func free_area(rect: Rect2, area: ActiveArea, taken: Array[Vector3], room: MapRoomView = null) -> bool:
	if not Rect2(-WALL_LIMIT, -WALL_LIMIT, WALL_LIMIT * 2, WALL_LIMIT * 2).encloses(rect):
		return false
	var scale := PlayZone.scale_in(room.play_zone) if room != null else 1.0
	var drawn := rect
	if room != null:
		if scale < 1.0:
			drawn = Rect2(Vector2(area.stand.x, area.stand.z).lerp(rect.position, scale), rect.size * scale)
		if not within_walls(room, drawn):
			return false
	for spot: Vector3 in samples(rect):
		var point := Vector3(spot.x, 0, spot.y)
		if not area.zone.is_empty() and area.on_area(point, spot.z):
			return false
		if point.distance_to(area.stand) < 1.2 * area.play_scale + spot.z or area.on_way(point, spot.z) or not area.clears_swing(point, spot.z):
			return false
		var final_point := area.stand.lerp(point, scale)
		if PropSlots.in_stairwell(room, final_point, spot.z * scale) or not PropSlots.unoccupied(point, spot.z, taken):
			return false
	return true

static func batch(holder: Node3D, label: String, boxes: Array[AABB], kind: String, tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for box: AABB in boxes:
		HouseKitCrown._append_box(tool, box.size, Transform3D(Basis.IDENTITY, box.get_center()))
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = GpuReadback.made(tool)
	mesh.material_override = HouseScans.material_for(kind, tint)
	holder.add_child(mesh)

static func block(x: float, y: float, z: float, w: float, h: float, d: float) -> AABB:
	var size := Vector3(w, h, d)
	return AABB(Vector3(x, y, z) - size * 0.5, size)

static func divider(holder: Node3D) -> void:
	var supports: Array[AABB] = []
	var boards: Array[AABB] = []
	for x: float in [-1.72, 0.0, 1.72]:
		supports.append(block(x, STALL_HEIGHT / 2, 0, 0.19, STALL_HEIGHT, 0.19))
		supports.append(block(x, STALL_HEIGHT - 0.08, 0, 0.21, 0.09, 0.21))
	for y: float in [0.19, 1.39, 2.32]:
		supports.append(block(0, y, 0, STALL_DEPTH, 0.14, 0.15))
	for i: int in 6:
		boards.append(block(0, 0.275 + 0.19 * i, 0, 3.4, 0.18, 0.095))
	for i: int in 14:
		var x := (i - 6.5) * 0.239
		boards.append(block(x, 1.855, 0, 0.07, 0.8, 0.07))
	batch(holder, "Posts", supports, "timber", "604431")
	batch(holder, "Boards", boards, "oak", "98714e")

static func seat(boxes: Array[AABB], z: float, width: float) -> void:
	boxes.append(block(0, 0.49, z, width, 0.085, 0.42))
	for x: float in [-1, 1]:
		boxes.append(block((width * 0.5 - 0.19) * x, 0.225, z, 0.12, 0.45, 0.37))
	boxes.append(block(0, 0.22, z, width - 0.17, 0.08, 0.08))

static func dining(holder: Node3D, bench: bool) -> void:
	var oak: Array[AABB] = []
	if bench:
		seat(oak, 0, 1.65)
	else:
		for z: float in [-1.04, 1.04]:
			seat(oak, z, 2.25)
		for x: float in [-0.82, 0.82]:
			oak.append(block(x, 0.415, 0, 0.16, 0.83, 0.35))
			oak.append(block(x, 0.08, 0, 0.23, 0.16, 0.97))
			oak.append(block(x, 0.75, 0, 0.2, 0.16, 1.0))
		oak.append(block(0, 0.32, 0, 1.97, 0.11, 0.15))
		var top: Array[AABB] = []
		for i: int in 5:
			top.append(block(0, 0.88, (i - 2) * 0.24, 2.6, 0.1, 0.234))
		batch(holder, "Tabletop", top, "oak", "ac7850")
	batch(holder, "Joinery", oak, "timber", "714b32")

static func mantel(hearth: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var pieces: Array = hearth.get_meta("pieces", [])
	if not pieces.has("single_hearth_stone") or hearth.has_meta("exact"):
		return
	var box: AABB = hearth.get_meta("extent", AABB())
	if box.size.x < 0.8 or box.size.z < 0.2:
		return
	var pose := hearth.transform
	var scale := PlayZone.scale_in(room.play_zone)
	if scale < 1.0:
		pose = ZoneDressing.prop_pose(hearth, pose, scale, PlayZone.stand_of(room.play_zone), Placement.view_ground(room))
	var rise := (Ceiling.height_over(room, catalogue, overlay, pose.origin) - pose.origin.y) / pose.basis.y.length() - box.end.y
	if rise < 0.8:
		return
	var centre := box.get_center()
	var x := centre.x
	var z := centre.z
	var y := box.end.y
	var w := box.size.x
	var d := box.size.z
	var stone: Array[AABB] = []
	for i: int in 4:
		stone.append(block(x, y + 0.16 + 0.14 * i, z, w * (0.9 - i * 0.12), 0.14, d * (0.89 - i * 0.08)))
	stone.append(block(x, y + (rise + 0.65) * 0.5, z, w * 0.46, rise - 0.65, d * 0.6))
	batch(hearth, "MantelFlue", stone, "stone", "82776a")
	batch(hearth, "MantelShelf", [block(x, y, z, w, 0.18, d)], "oak", "71432f")

static func build(room: MapRoomView, props: Node3D, use: String, occupied: Array[Vector3], catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if use.is_empty():
		return
	var taken: Array[Vector3] = occupied.duplicate()
	var tables: Array[AABB] = []
	var seated := false
	var scale := PlayZone.scale_in(room.play_zone)
	var stand := PlayZone.stand_of(room.play_zone)
	for child: Node in props.get_children():
		var prop := child as Node3D
		if prop == null:
			continue
		var kind := str(prop.get_meta("kind", ""))
		if kind == "hearth":
			mantel(prop, room, catalogue, overlay)
		var extent: AABB = prop.get_meta("extent", AABB())
		var layout_pose := prop.transform
		if scale < 1.0 and (ZoneDressing.frame(prop) or ZoneDressing.on_wall(prop)):
			var seated_pose := ZoneDressing.prop_pose(prop, layout_pose, scale, stand, Placement.view_ground(room))
			layout_pose = Transform3D(seated_pose.basis * (1.0 / scale), stand + (seated_pose.origin - stand) / scale)
		var bounds := layout_pose * extent
		if bounds.size.y > 0 and bounds.position.y < STALL_HEIGHT:
			taken.append_array(PropSlots.rect_footprints(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)))
		if kind == "table" and bounds.has_volume():
			tables.append(bounds)
		if kind in ["chair", "bench", "stool"]:
			seated = true
	if use == "house" and (seated or tables.is_empty()):
		return
	var area := routes(room, catalogue)
	var furniture := Layout.new()
	furniture.name = "HouseFurniture"
	furniture.metres = catalogue.layout.dims_of(room.id)
	var dims := furniture.metres
	if WholeHouse.is_small(catalogue, room.id):
		furniture.within = WholeHouse.inside_of(WholeHouse.plan_of(catalogue, room.id))
	area.play_scale = maxf(1.0, 1.0 / minf(dims.x, dims.y))
	room.add_child(furniture)
	var spots: Array[Vector3] = []
	if use == "stable":
		var barn_spec := barn_stall_spec(room.id)
		if not barn_spec.is_empty():
			_build_barn_stalls(room, furniture, area, taken, spots, catalogue, overlay, barn_spec, scale)
		else:
			var east := area.way_distance(Vector3.RIGHT * 6.0) + area.way_distance(Vector3.LEFT * 6.0)
			var north := area.way_distance(Vector3.BACK * 6.0) + area.way_distance(Vector3.FORWARD * 6.0)
			var across := Vector3.RIGHT if east >= north else Vector3.BACK
			if minf(dims.x, dims.y) < 1.0:
				across = Vector3.RIGHT if dims.x > dims.y else Vector3.BACK
			var along := across.cross(Vector3.UP)
			var inset := STALL_DEPTH * 0.5 / (dims.x if across.x != 0 else dims.y)
			var spacing := 3.3 / (dims.y if across.x != 0 else dims.x)
			var bays := floori(6.6 / spacing)
			for side: float in [-1, 1]:
				for index: int in range(-bays, bays + 1):
					var at := across * side * (WALL_LIMIT - 0.035 - inset) + along * spacing * index
					var foot := area.stand.lerp(at, scale)
					var height := Ceiling.height_over(room, catalogue, overlay, foot) - DrawnGround.in_room(room, foot)
					if inset * 2 + 1.2 * area.play_scale < WALL_LIMIT and height >= STALL_HEIGHT * scale:
						try_group(room, furniture, area, taken, spots, "StallDivider", at, across.z != 0.0, Vector2(STALL_DEPTH, 0.22))
	else:
		if not seated:
			for table: AABB in tables:
				var count := 0
				for axis: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
					var at := table.get_center() + axis * (table.size.dot(axis.abs()) * 0.5 + 0.72 / (dims.x if axis.x != 0 else dims.y))
					at.y = 0.0
					if try_group(room, furniture, area, taken, spots, "Bench", at, axis.x != 0, Vector2(1.65, 0.42)):
						count += 1
					if count == 2:
						break
		if use == "dining":
			for x: float in [-1, 1]:
				for z: float in [-1, 1]:
					if tables.size() + furniture.find_children("TableSet*", "", false, false).size() >= 3:
						break
					try_group(room, furniture, area, taken, spots, "TableSet", Vector3(x * 3.9, 0, z * 3.9), x == z, Vector2(2.6, 2.5))
			if not area.zone.is_empty():
				var remaining := 3 - tables.size() - furniture.find_children("TableSet*", "", false, false).size()
				for at: Vector3 in alcoves(area) if remaining > 0 else []:
					if remaining <= 0:
						break
					for turned: bool in [false, true]:
						if try_group(room, furniture, area, taken, spots, "TableSet", at, turned, Vector2(2.6, 2.5)):
							remaining -= 1
							break
	if spots.is_empty():
		room.remove_child(furniture)
		furniture.free()
	else:
		if scale < 1.0:
			var ground := Placement.view_ground(room)
			for group: Node3D in furniture.get_children():
				group.transform = ZoneDressing.drawn(group.transform, scale, area.stand, ground)
			var centre := Vector2(area.stand.x, area.stand.z)
			for spot: Vector3 in spots:
				var p := centre.lerp(Vector2(spot.x, spot.y), scale)
				furniture.footprints.append(Vector3(p.x, p.y, spot.z * scale))
		else:
			furniture.footprints = spots
		occupied.append_array(spots)

static func alcoves(area: ActiveArea) -> Array[Vector3]:
	var centres: Array[Vector3] = []
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			var at := Vector3(x, 0, z)
			if not area.on_area(at, 1.0) and not area.on_way(at, 1.0):
				centres.append(at)
	return centres

static func try_group(room: MapRoomView, furniture: Layout, area: ActiveArea, taken: Array[Vector3], spots: Array[Vector3],
		label: String, at: Vector3, turned: bool, size: Vector2) -> bool:
	var span := furniture.local_size(size, turned)
	var rect := Rect2(Vector2(at.x, at.z) - span * 0.5, span)
	if (furniture.within.has_area() and not furniture.within.encloses(rect)) or not free_area(rect, area, taken, room):
		return false
	var group := Node3D.new()
	group.name = label
	furniture.add_child(group, true)
	group.position = at
	Placement.place(group, Placement.spot(Placement.under_ground(room, furniture)), Placement.Footing.SLOPE)
	furniture.fit(group, turned)
	if label == "StallDivider":
		divider(group)
	else:
		dining(group, label == "Bench")
	var footprint := samples(rect)
	taken.append_array(footprint)
	spots.append_array(footprint)
	return true
