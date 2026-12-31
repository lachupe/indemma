extends RefCounted
const LapSpy_house_furniture = preload("res://tools/lap_spy.gd")

class Layout extends Node3D:
	var footprints: Array[Vector3] = []
	var metres := Vector2.ONE

	func local_size(size: Vector2, turned: bool) -> Vector2:
		return (Vector2(size.y, size.x) if turned else size) / metres

	func fit(group: Node3D, turned: bool) -> void:
		var basis := Basis(Vector3.UP, PI / 2 if turned else 0.0)
		group.basis = basis.scaled(Vector3(1.0 / metres.x, 1, 1.0 / metres.y))

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const WALL_LIMIT := Grid.SIZE * 0.5 - 0.82
const STALL_HEIGHT := 2.44
const STALL_DEPTH := 3.65
const SPACING := 0.55

static func purpose(room: MapRoomView, catalogue: MapCatalogue) -> String:
	LapSpy_house_furniture.lap("house_furniture:21")
	if room.sky != BakedRooms.ROOFED or room.miniature or room.bridge or PlayZone.dressing_in(room.play_zone) == PlayZone.BARE:
		LapSpy_house_furniture.lap("house_furniture:22")
		return ""
	LapSpy_house_furniture.lap("house_furniture:23")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(room.id):
		LapSpy_house_furniture.lap("house_furniture:24")
		return ""
	LapSpy_house_furniture.lap("house_furniture:25")
	var dims := catalogue.layout.dims_of(room.id)
	LapSpy_house_furniture.lap("house_furniture:26")
	if dims.x <= 0 or dims.y <= 0:
		LapSpy_house_furniture.lap("house_furniture:27")
		return ""
	LapSpy_house_furniture.lap("house_furniture:28")
	var name := RoomWords.name_of(catalogue, room.id)
	LapSpy_house_furniture.lap("house_furniture:29")
	if WordLists.rx("house_furniture.STABLE").search(name) != null:
		LapSpy_house_furniture.lap("house_furniture:30")
		return "stable"
	LapSpy_house_furniture.lap("house_furniture:31")
	if WordLists.rx("house_furniture.DINING").search(name) != null:
		LapSpy_house_furniture.lap("house_furniture:32")
		return "dining"
	LapSpy_house_furniture.lap("house_furniture:33")
	var words := RoomWords.description_of(catalogue, room.id)
	LapSpy_house_furniture.lap("house_furniture:34")
	if WordLists.rx("house_furniture.TABLES").search(words) != null and WordLists.rx("house_furniture.SEATS").search(words) != null:
		LapSpy_house_furniture.lap("house_furniture:35")
		return "dining"
	LapSpy_house_furniture.lap("house_furniture:36")
	return "house"

static func excess_hay(item: Dictionary, piles: int) -> bool:
	LapSpy_house_furniture.lap("house_furniture:39")
	return piles >= 3 and PropAmounts.spare(item) and not item.has("at") and not TypedRead.flag(item, "by_hand")


static func reserve_entry(area: ActiveArea, window: Dictionary, side: int) -> void:
	LapSpy_house_furniture.lap("house_furniture:43")
	var at := TypedRead.arr(window, "at")
	LapSpy_house_furniture.lap("house_furniture:44")
	if at.size() != 2:
		LapSpy_house_furniture.lap("house_furniture:45")
		return
	LapSpy_house_furniture.lap("house_furniture:46")
	var centre := Vector3(TypedRead.num_of(at[0]), 0, -TypedRead.num_of(at[1]))
	LapSpy_house_furniture.lap("house_furniture:47")
	var tangent := Vector3.UP.cross(ActiveArea.SIDE_NORMALS[side])
	LapSpy_house_furniture.lap("house_furniture:48")
	var width := TypedRead.num(window, "width")
	LapSpy_house_furniture.lap("house_furniture:49")
	var count := maxi(1, ceili(width / ActiveArea.WAY_HALF))
	LapSpy_house_furniture.lap("house_furniture:50")
	for step: int in count + 1:
		LapSpy_house_furniture.lap("house_furniture:51")
		area.ways_to([centre + tangent * width * (float(step) / count - 0.5)])

static func routes(room: MapRoomView, catalogue: MapCatalogue) -> ActiveArea:
	LapSpy_house_furniture.lap("house_furniture:54")
	var source := RoomArea.of(room)
	LapSpy_house_furniture.lap("house_furniture:55")
	var area := ActiveArea.new()
	LapSpy_house_furniture.lap("house_furniture:56")
	area.stand = source.stand
	LapSpy_house_furniture.lap("house_furniture:57")
	area.zone = source.zone
	LapSpy_house_furniture.lap("house_furniture:58")
	area.ways.assign(source.ways)
	LapSpy_house_furniture.lap("house_furniture:59")
	area.swings.assign(source.swings)
	LapSpy_house_furniture.lap("house_furniture:60")
	if WayRecords.ours(catalogue):
		LapSpy_house_furniture.lap("house_furniture:61")
		for side: int in Grid.SIDES.size():
			LapSpy_house_furniture.lap("house_furniture:62")
			var row := WayRecords.side_row(catalogue, room.id, Grid.SIDES[side])
			LapSpy_house_furniture.lap("house_furniture:63")
			area.reserve_swing(row, room.id, side)
			LapSpy_house_furniture.lap("house_furniture:64")
			for face: Dictionary in TypedRead.dict(row, "faces").values():
				LapSpy_house_furniture.lap("house_furniture:65")
				if face.get("room") == room.id and face.get("dir") == Grid.SIDES[side]:
					LapSpy_house_furniture.lap("house_furniture:66")
					reserve_entry(area, TypedRead.dict(face, "window"), side)
	LapSpy_house_furniture.lap("house_furniture:67")
	var scale := PlayZone.scale_in(room.play_zone)
	LapSpy_house_furniture.lap("house_furniture:68")
	if not area.zone.is_empty() and scale < 1.0:
		LapSpy_house_furniture.lap("house_furniture:69")
		area.play_scale = scale
		LapSpy_house_furniture.lap("house_furniture:70")
		var expanded := area.laid()
		LapSpy_house_furniture.lap("house_furniture:71")
		var centre := Vector2(area.stand.x, area.stand.z)
		LapSpy_house_furniture.lap("house_furniture:72")
		for sweep: Rect2 in area.swings:
			LapSpy_house_furniture.lap("house_furniture:73")
			expanded.swings.append(Rect2(centre + (sweep.position - centre) / scale, sweep.size / scale))
		LapSpy_house_furniture.lap("house_furniture:74")
		return expanded
	LapSpy_house_furniture.lap("house_furniture:75")
	return area

static func samples(rect: Rect2) -> Array[Vector3]:
	LapSpy_house_furniture.lap("house_furniture:78")
	var spots: Array[Vector3] = []
	LapSpy_house_furniture.lap("house_furniture:79")
	var nx := ceili(rect.size.x / SPACING)
	LapSpy_house_furniture.lap("house_furniture:80")
	var nz := ceili(rect.size.y / SPACING)
	LapSpy_house_furniture.lap("house_furniture:81")
	var step := rect.size / Vector2(nx, nz)
	LapSpy_house_furniture.lap("house_furniture:82")
	var radius := step.length() * 0.5
	LapSpy_house_furniture.lap("house_furniture:83")
	for x: int in nx:
		LapSpy_house_furniture.lap("house_furniture:84")
		for z: int in nz:
			LapSpy_house_furniture.lap("house_furniture:85")
			var p := rect.position + step * Vector2(x + 0.5, z + 0.5)
			LapSpy_house_furniture.lap("house_furniture:86")
			spots.append(Vector3(p.x, p.y, radius))
	LapSpy_house_furniture.lap("house_furniture:87")
	return spots

static func within_walls(room: MapRoomView, rect: Rect2) -> bool:
	LapSpy_house_furniture.lap("house_furniture:90")
	var middle := rect.get_center()
	LapSpy_house_furniture.lap("house_furniture:91")
	var at := Vector3(middle.x, 0, middle.y)
	LapSpy_house_furniture.lap("house_furniture:92")
	for side: int in Grid.SIDES.size():
		LapSpy_house_furniture.lap("house_furniture:93")
		var facts := RoomBuild.side(room, side)
		LapSpy_house_furniture.lap("house_furniture:94")
		if not TypedRead.flag(facts, "walled"):
			LapSpy_house_furniture.lap("house_furniture:95")
			continue
		LapSpy_house_furniture.lap("house_furniture:96")
		var normal := ActiveArea.SIDE_NORMALS[side]
		LapSpy_house_furniture.lap("house_furniture:97")
		var depth := rect.size.x if normal.x != 0.0 else rect.size.y
		LapSpy_house_furniture.lap("house_furniture:98")
		var width := rect.size.y if normal.x != 0.0 else rect.size.x
		LapSpy_house_furniture.lap("house_furniture:99")
		var probe := at + normal * (depth - width) * 0.5
		LapSpy_house_furniture.lap("house_furniture:100")
		if not PropSlots.wall_clearance(probe, normal, TypedRead.arr(facts, "stretches"), width * 0.5).is_equal_approx(probe):
			LapSpy_house_furniture.lap("house_furniture:101")
			return false
	LapSpy_house_furniture.lap("house_furniture:102")
	return true

static func free_area(rect: Rect2, area: ActiveArea, taken: Array[Vector3], room: MapRoomView = null) -> bool:
	LapSpy_house_furniture.lap("house_furniture:105")
	if not Rect2(-WALL_LIMIT, -WALL_LIMIT, WALL_LIMIT * 2, WALL_LIMIT * 2).encloses(rect):
		LapSpy_house_furniture.lap("house_furniture:106")
		return false
	LapSpy_house_furniture.lap("house_furniture:107")
	var scale := PlayZone.scale_in(room.play_zone) if room != null else 1.0
	LapSpy_house_furniture.lap("house_furniture:108")
	var drawn := rect
	LapSpy_house_furniture.lap("house_furniture:109")
	if room != null:
		LapSpy_house_furniture.lap("house_furniture:110")
		if scale < 1.0:
			LapSpy_house_furniture.lap("house_furniture:111")
			drawn = Rect2(Vector2(area.stand.x, area.stand.z).lerp(rect.position, scale), rect.size * scale)
		LapSpy_house_furniture.lap("house_furniture:112")
		if not within_walls(room, drawn):
			LapSpy_house_furniture.lap("house_furniture:113")
			return false
	LapSpy_house_furniture.lap("house_furniture:114")
	for spot: Vector3 in samples(rect):
		LapSpy_house_furniture.lap("house_furniture:115")
		var point := Vector3(spot.x, 0, spot.y)
		LapSpy_house_furniture.lap("house_furniture:116")
		if not area.zone.is_empty() and area.on_area(point, spot.z):
			LapSpy_house_furniture.lap("house_furniture:117")
			return false
		LapSpy_house_furniture.lap("house_furniture:118")
		if point.distance_to(area.stand) < 1.2 * area.play_scale + spot.z or area.on_way(point, spot.z) or not area.clears_swing(point, spot.z):
			LapSpy_house_furniture.lap("house_furniture:119")
			return false
		LapSpy_house_furniture.lap("house_furniture:120")
		var final_point := area.stand.lerp(point, scale)
		LapSpy_house_furniture.lap("house_furniture:121")
		if PropSlots.in_stairwell(room, final_point, spot.z * scale) or not PropSlots.unoccupied(point, spot.z, taken):
			LapSpy_house_furniture.lap("house_furniture:122")
			return false
	LapSpy_house_furniture.lap("house_furniture:123")
	return true

static func batch(holder: Node3D, label: String, boxes: Array[AABB], kind: String, tint: String) -> void:
	LapSpy_house_furniture.lap("house_furniture:126")
	var tool := SurfaceTool.new()
	LapSpy_house_furniture.lap("house_furniture:127")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_house_furniture.lap("house_furniture:128")
	for box: AABB in boxes:
		LapSpy_house_furniture.lap("house_furniture:129")
		HouseKitCrown._append_box(tool, box.size, Transform3D(Basis.IDENTITY, box.get_center()))
	LapSpy_house_furniture.lap("house_furniture:130")
	var mesh := MeshInstance3D.new()
	LapSpy_house_furniture.lap("house_furniture:131")
	mesh.name = label
	LapSpy_house_furniture.lap("house_furniture:132")
	mesh.mesh = GpuReadback.made(tool)
	LapSpy_house_furniture.lap("house_furniture:133")
	mesh.material_override = HouseScans.material_for(kind, tint)
	LapSpy_house_furniture.lap("house_furniture:134")
	holder.add_child(mesh)

static func block(x: float, y: float, z: float, w: float, h: float, d: float) -> AABB:
	LapSpy_house_furniture.lap("house_furniture:137")
	var size := Vector3(w, h, d)
	LapSpy_house_furniture.lap("house_furniture:138")
	return AABB(Vector3(x, y, z) - size * 0.5, size)

static func divider(holder: Node3D) -> void:
	LapSpy_house_furniture.lap("house_furniture:141")
	var supports: Array[AABB] = []
	LapSpy_house_furniture.lap("house_furniture:142")
	var boards: Array[AABB] = []
	LapSpy_house_furniture.lap("house_furniture:143")
	for x: float in [-1.72, 0.0, 1.72]:
		LapSpy_house_furniture.lap("house_furniture:144")
		supports.append(block(x, STALL_HEIGHT / 2, 0, 0.19, STALL_HEIGHT, 0.19))
		LapSpy_house_furniture.lap("house_furniture:145")
		supports.append(block(x, STALL_HEIGHT - 0.08, 0, 0.21, 0.09, 0.21))
	LapSpy_house_furniture.lap("house_furniture:146")
	for y: float in [0.19, 1.39, 2.32]:
		LapSpy_house_furniture.lap("house_furniture:147")
		supports.append(block(0, y, 0, STALL_DEPTH, 0.14, 0.15))
	LapSpy_house_furniture.lap("house_furniture:148")
	for i: int in 6:
		LapSpy_house_furniture.lap("house_furniture:149")
		boards.append(block(0, 0.275 + 0.19 * i, 0, 3.4, 0.18, 0.095))
	LapSpy_house_furniture.lap("house_furniture:150")
	for i: int in 14:
		LapSpy_house_furniture.lap("house_furniture:151")
		var x := (i - 6.5) * 0.239
		LapSpy_house_furniture.lap("house_furniture:152")
		boards.append(block(x, 1.855, 0, 0.07, 0.8, 0.07))
	LapSpy_house_furniture.lap("house_furniture:153")
	batch(holder, "Posts", supports, "timber", "604431")
	LapSpy_house_furniture.lap("house_furniture:154")
	batch(holder, "Boards", boards, "oak", "98714e")

static func seat(boxes: Array[AABB], z: float, width: float) -> void:
	LapSpy_house_furniture.lap("house_furniture:157")
	boxes.append(block(0, 0.49, z, width, 0.085, 0.42))
	LapSpy_house_furniture.lap("house_furniture:158")
	for x: float in [-1, 1]:
		LapSpy_house_furniture.lap("house_furniture:159")
		boxes.append(block((width * 0.5 - 0.19) * x, 0.225, z, 0.12, 0.45, 0.37))
	LapSpy_house_furniture.lap("house_furniture:160")
	boxes.append(block(0, 0.22, z, width - 0.17, 0.08, 0.08))

static func dining(holder: Node3D, bench: bool) -> void:
	LapSpy_house_furniture.lap("house_furniture:163")
	var oak: Array[AABB] = []
	LapSpy_house_furniture.lap("house_furniture:164")
	if bench:
		LapSpy_house_furniture.lap("house_furniture:165")
		seat(oak, 0, 1.65)
	else:
		LapSpy_house_furniture.lap("house_furniture:167")
		for z: float in [-1.04, 1.04]:
			LapSpy_house_furniture.lap("house_furniture:168")
			seat(oak, z, 2.25)
		LapSpy_house_furniture.lap("house_furniture:169")
		for x: float in [-0.82, 0.82]:
			LapSpy_house_furniture.lap("house_furniture:170")
			oak.append(block(x, 0.415, 0, 0.16, 0.83, 0.35))
			LapSpy_house_furniture.lap("house_furniture:171")
			oak.append(block(x, 0.08, 0, 0.23, 0.16, 0.97))
			LapSpy_house_furniture.lap("house_furniture:172")
			oak.append(block(x, 0.75, 0, 0.2, 0.16, 1.0))
		LapSpy_house_furniture.lap("house_furniture:173")
		oak.append(block(0, 0.32, 0, 1.97, 0.11, 0.15))
		LapSpy_house_furniture.lap("house_furniture:174")
		var top: Array[AABB] = []
		LapSpy_house_furniture.lap("house_furniture:175")
		for i: int in 5:
			LapSpy_house_furniture.lap("house_furniture:176")
			top.append(block(0, 0.88, (i - 2) * 0.24, 2.6, 0.1, 0.234))
		LapSpy_house_furniture.lap("house_furniture:177")
		batch(holder, "Tabletop", top, "oak", "ac7850")
	LapSpy_house_furniture.lap("house_furniture:178")
	batch(holder, "Joinery", oak, "timber", "714b32")

static func mantel(hearth: Node3D, room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_house_furniture.lap("house_furniture:181")
	var pieces: Array = hearth.get_meta("pieces", [])
	LapSpy_house_furniture.lap("house_furniture:182")
	if not pieces.has("single_hearth_stone") or hearth.has_meta("exact"):
		LapSpy_house_furniture.lap("house_furniture:183")
		return
	LapSpy_house_furniture.lap("house_furniture:184")
	var box: AABB = hearth.get_meta("extent", AABB())
	LapSpy_house_furniture.lap("house_furniture:185")
	if box.size.x < 0.8 or box.size.z < 0.2:
		LapSpy_house_furniture.lap("house_furniture:186")
		return
	LapSpy_house_furniture.lap("house_furniture:187")
	var pose := hearth.transform
	LapSpy_house_furniture.lap("house_furniture:188")
	var scale := PlayZone.scale_in(room.play_zone)
	LapSpy_house_furniture.lap("house_furniture:189")
	if scale < 1.0:
		LapSpy_house_furniture.lap("house_furniture:190")
		pose = ZoneDressing.prop_pose(hearth, pose, scale, PlayZone.stand_of(room.play_zone), Placement.view_ground(room))
	LapSpy_house_furniture.lap("house_furniture:191")
	var rise := (Ceiling.height_over(room, catalogue, overlay, pose.origin) - pose.origin.y) / pose.basis.y.length() - box.end.y
	LapSpy_house_furniture.lap("house_furniture:192")
	if rise < 0.8:
		LapSpy_house_furniture.lap("house_furniture:193")
		return
	LapSpy_house_furniture.lap("house_furniture:194")
	var centre := box.get_center()
	LapSpy_house_furniture.lap("house_furniture:195")
	var x := centre.x
	LapSpy_house_furniture.lap("house_furniture:196")
	var z := centre.z
	LapSpy_house_furniture.lap("house_furniture:197")
	var y := box.end.y
	LapSpy_house_furniture.lap("house_furniture:198")
	var w := box.size.x
	LapSpy_house_furniture.lap("house_furniture:199")
	var d := box.size.z
	LapSpy_house_furniture.lap("house_furniture:200")
	var stone: Array[AABB] = []
	LapSpy_house_furniture.lap("house_furniture:201")
	for i: int in 4:
		LapSpy_house_furniture.lap("house_furniture:202")
		stone.append(block(x, y + 0.16 + 0.14 * i, z, w * (0.9 - i * 0.12), 0.14, d * (0.89 - i * 0.08)))
	LapSpy_house_furniture.lap("house_furniture:203")
	stone.append(block(x, y + (rise + 0.65) * 0.5, z, w * 0.46, rise - 0.65, d * 0.6))
	LapSpy_house_furniture.lap("house_furniture:204")
	batch(hearth, "MantelFlue", stone, "stone", "82776a")
	LapSpy_house_furniture.lap("house_furniture:205")
	batch(hearth, "MantelShelf", [block(x, y, z, w, 0.18, d)], "oak", "71432f")

static func build(room: MapRoomView, props: Node3D, use: String, occupied: Array[Vector3], catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_house_furniture.lap("house_furniture:208")
	if use.is_empty():
		LapSpy_house_furniture.lap("house_furniture:209")
		return
	LapSpy_house_furniture.lap("house_furniture:210")
	var taken: Array[Vector3] = occupied.duplicate()
	LapSpy_house_furniture.lap("house_furniture:211")
	var tables: Array[AABB] = []
	LapSpy_house_furniture.lap("house_furniture:212")
	var seated := false
	LapSpy_house_furniture.lap("house_furniture:213")
	var scale := PlayZone.scale_in(room.play_zone)
	LapSpy_house_furniture.lap("house_furniture:214")
	var stand := PlayZone.stand_of(room.play_zone)
	LapSpy_house_furniture.lap("house_furniture:215")
	for child: Node in props.get_children():
		LapSpy_house_furniture.lap("house_furniture:216")
		var prop := child as Node3D
		LapSpy_house_furniture.lap("house_furniture:217")
		if prop == null:
			LapSpy_house_furniture.lap("house_furniture:218")
			continue
		LapSpy_house_furniture.lap("house_furniture:219")
		var kind := str(prop.get_meta("kind", ""))
		LapSpy_house_furniture.lap("house_furniture:220")
		if kind == "hearth":
			LapSpy_house_furniture.lap("house_furniture:221")
			mantel(prop, room, catalogue, overlay)
		LapSpy_house_furniture.lap("house_furniture:222")
		var extent: AABB = prop.get_meta("extent", AABB())
		LapSpy_house_furniture.lap("house_furniture:223")
		var layout_pose := prop.transform
		LapSpy_house_furniture.lap("house_furniture:224")
		if scale < 1.0 and (ZoneDressing.frame(prop) or ZoneDressing.on_wall(prop)):
			LapSpy_house_furniture.lap("house_furniture:225")
			var seated_pose := ZoneDressing.prop_pose(prop, layout_pose, scale, stand, Placement.view_ground(room))
			LapSpy_house_furniture.lap("house_furniture:226")
			layout_pose = Transform3D(seated_pose.basis * (1.0 / scale), stand + (seated_pose.origin - stand) / scale)
		LapSpy_house_furniture.lap("house_furniture:227")
		var bounds := layout_pose * extent
		LapSpy_house_furniture.lap("house_furniture:228")
		if bounds.size.y > 0 and bounds.position.y < STALL_HEIGHT:
			LapSpy_house_furniture.lap("house_furniture:229")
			taken.append_array(PropSlots.rect_footprints(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)))
		LapSpy_house_furniture.lap("house_furniture:230")
		if kind == "table" and bounds.has_volume():
			LapSpy_house_furniture.lap("house_furniture:231")
			tables.append(bounds)
		LapSpy_house_furniture.lap("house_furniture:232")
		if kind in ["chair", "bench", "stool"]:
			LapSpy_house_furniture.lap("house_furniture:233")
			seated = true
	LapSpy_house_furniture.lap("house_furniture:234")
	if use == "house" and (seated or tables.is_empty()):
		LapSpy_house_furniture.lap("house_furniture:235")
		return
	LapSpy_house_furniture.lap("house_furniture:236")
	var area := routes(room, catalogue)
	LapSpy_house_furniture.lap("house_furniture:237")
	var furniture := Layout.new()
	LapSpy_house_furniture.lap("house_furniture:238")
	furniture.name = "HouseFurniture"
	LapSpy_house_furniture.lap("house_furniture:239")
	furniture.metres = catalogue.layout.dims_of(room.id)
	LapSpy_house_furniture.lap("house_furniture:240")
	var dims := furniture.metres
	LapSpy_house_furniture.lap("house_furniture:241")
	area.play_scale = maxf(1.0, 1.0 / minf(dims.x, dims.y))
	LapSpy_house_furniture.lap("house_furniture:242")
	room.add_child(furniture)
	LapSpy_house_furniture.lap("house_furniture:243")
	var spots: Array[Vector3] = []
	LapSpy_house_furniture.lap("house_furniture:244")
	if use == "stable":
		LapSpy_house_furniture.lap("house_furniture:245")
		var east := area.way_distance(Vector3.RIGHT * 6.0) + area.way_distance(Vector3.LEFT * 6.0)
		LapSpy_house_furniture.lap("house_furniture:246")
		var north := area.way_distance(Vector3.BACK * 6.0) + area.way_distance(Vector3.FORWARD * 6.0)
		LapSpy_house_furniture.lap("house_furniture:247")
		var across := Vector3.RIGHT if east >= north else Vector3.BACK
		LapSpy_house_furniture.lap("house_furniture:248")
		if minf(dims.x, dims.y) < 1.0:
			LapSpy_house_furniture.lap("house_furniture:249")
			across = Vector3.RIGHT if dims.x > dims.y else Vector3.BACK
		LapSpy_house_furniture.lap("house_furniture:250")
		var along := across.cross(Vector3.UP)
		LapSpy_house_furniture.lap("house_furniture:251")
		var inset := STALL_DEPTH * 0.5 / (dims.x if across.x != 0 else dims.y)
		LapSpy_house_furniture.lap("house_furniture:252")
		var spacing := 3.3 / (dims.y if across.x != 0 else dims.x)
		LapSpy_house_furniture.lap("house_furniture:253")
		var bays := floori(6.6 / spacing)
		LapSpy_house_furniture.lap("house_furniture:254")
		for side: float in [-1, 1]:
			LapSpy_house_furniture.lap("house_furniture:255")
			for index: int in range(-bays, bays + 1):
				LapSpy_house_furniture.lap("house_furniture:256")
				var at := across * side * (WALL_LIMIT - 0.035 - inset) + along * spacing * index
				LapSpy_house_furniture.lap("house_furniture:257")
				var foot := area.stand.lerp(at, scale)
				LapSpy_house_furniture.lap("house_furniture:258")
				var height := Ceiling.height_over(room, catalogue, overlay, foot) - DrawnGround.in_room(room, foot)
				LapSpy_house_furniture.lap("house_furniture:259")
				if inset * 2 + 1.2 * area.play_scale < WALL_LIMIT and height >= STALL_HEIGHT * scale:
					LapSpy_house_furniture.lap("house_furniture:260")
					try_group(room, furniture, area, taken, spots, "StallDivider", at, across.z != 0.0, Vector2(STALL_DEPTH, 0.22))
	else:
		LapSpy_house_furniture.lap("house_furniture:262")
		if not seated:
			LapSpy_house_furniture.lap("house_furniture:263")
			for table: AABB in tables:
				LapSpy_house_furniture.lap("house_furniture:264")
				var count := 0
				LapSpy_house_furniture.lap("house_furniture:265")
				for axis: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
					LapSpy_house_furniture.lap("house_furniture:266")
					var at := table.get_center() + axis * (table.size.dot(axis.abs()) * 0.5 + 0.72 / (dims.x if axis.x != 0 else dims.y))
					LapSpy_house_furniture.lap("house_furniture:267")
					at.y = 0.0
					LapSpy_house_furniture.lap("house_furniture:268")
					if try_group(room, furniture, area, taken, spots, "Bench", at, axis.x != 0, Vector2(1.65, 0.42)):
						LapSpy_house_furniture.lap("house_furniture:269")
						count += 1
					LapSpy_house_furniture.lap("house_furniture:270")
					if count == 2:
						LapSpy_house_furniture.lap("house_furniture:271")
						break
		LapSpy_house_furniture.lap("house_furniture:272")
		if use == "dining":
			LapSpy_house_furniture.lap("house_furniture:273")
			for x: float in [-1, 1]:
				LapSpy_house_furniture.lap("house_furniture:274")
				for z: float in [-1, 1]:
					LapSpy_house_furniture.lap("house_furniture:275")
					if tables.size() + furniture.find_children("TableSet*", "", false, false).size() >= 3:
						LapSpy_house_furniture.lap("house_furniture:276")
						break
					LapSpy_house_furniture.lap("house_furniture:277")
					try_group(room, furniture, area, taken, spots, "TableSet", Vector3(x * 3.9, 0, z * 3.9), x == z, Vector2(2.6, 2.5))
			LapSpy_house_furniture.lap("house_furniture:278")
			if not area.zone.is_empty():
				LapSpy_house_furniture.lap("house_furniture:279")
				var remaining := 3 - tables.size() - furniture.find_children("TableSet*", "", false, false).size()
				LapSpy_house_furniture.lap("house_furniture:280")
				for at: Vector3 in alcoves(area) if remaining > 0 else []:
					LapSpy_house_furniture.lap("house_furniture:281")
					if remaining <= 0:
						LapSpy_house_furniture.lap("house_furniture:282")
						break
					LapSpy_house_furniture.lap("house_furniture:283")
					for turned: bool in [false, true]:
						LapSpy_house_furniture.lap("house_furniture:284")
						if try_group(room, furniture, area, taken, spots, "TableSet", at, turned, Vector2(2.6, 2.5)):
							LapSpy_house_furniture.lap("house_furniture:285")
							remaining -= 1
							LapSpy_house_furniture.lap("house_furniture:286")
							break
	LapSpy_house_furniture.lap("house_furniture:287")
	if spots.is_empty():
		LapSpy_house_furniture.lap("house_furniture:288")
		room.remove_child(furniture)
		LapSpy_house_furniture.lap("house_furniture:289")
		furniture.free()
	else:
		LapSpy_house_furniture.lap("house_furniture:291")
		if scale < 1.0:
			LapSpy_house_furniture.lap("house_furniture:292")
			var ground := Placement.view_ground(room)
			LapSpy_house_furniture.lap("house_furniture:293")
			for group: Node3D in furniture.get_children():
				LapSpy_house_furniture.lap("house_furniture:294")
				group.transform = ZoneDressing.drawn(group.transform, scale, area.stand, ground)
			LapSpy_house_furniture.lap("house_furniture:295")
			var centre := Vector2(area.stand.x, area.stand.z)
			LapSpy_house_furniture.lap("house_furniture:296")
			for spot: Vector3 in spots:
				LapSpy_house_furniture.lap("house_furniture:297")
				var p := centre.lerp(Vector2(spot.x, spot.y), scale)
				LapSpy_house_furniture.lap("house_furniture:298")
				furniture.footprints.append(Vector3(p.x, p.y, spot.z * scale))
		else:
			LapSpy_house_furniture.lap("house_furniture:300")
			furniture.footprints = spots
		LapSpy_house_furniture.lap("house_furniture:301")
		occupied.append_array(spots)

static func alcoves(area: ActiveArea) -> Array[Vector3]:
	LapSpy_house_furniture.lap("house_furniture:304")
	var centres: Array[Vector3] = []
	LapSpy_house_furniture.lap("house_furniture:305")
	for x: int in range(-5, 6):
		LapSpy_house_furniture.lap("house_furniture:306")
		for z: int in range(-5, 6):
			LapSpy_house_furniture.lap("house_furniture:307")
			var at := Vector3(x, 0, z)
			LapSpy_house_furniture.lap("house_furniture:308")
			if not area.on_area(at, 1.0) and not area.on_way(at, 1.0):
				LapSpy_house_furniture.lap("house_furniture:309")
				centres.append(at)
	LapSpy_house_furniture.lap("house_furniture:310")
	return centres

static func try_group(room: MapRoomView, furniture: Layout, area: ActiveArea, taken: Array[Vector3], spots: Array[Vector3],
		label: String, at: Vector3, turned: bool, size: Vector2) -> bool:
	LapSpy_house_furniture.lap("house_furniture:314")
	var span := furniture.local_size(size, turned)
	LapSpy_house_furniture.lap("house_furniture:315")
	var rect := Rect2(Vector2(at.x, at.z) - span * 0.5, span)
	LapSpy_house_furniture.lap("house_furniture:316")
	if not free_area(rect, area, taken, room):
		LapSpy_house_furniture.lap("house_furniture:317")
		return false
	LapSpy_house_furniture.lap("house_furniture:318")
	var group := Node3D.new()
	LapSpy_house_furniture.lap("house_furniture:319")
	group.name = label
	LapSpy_house_furniture.lap("house_furniture:320")
	furniture.add_child(group, true)
	LapSpy_house_furniture.lap("house_furniture:321")
	group.position = at
	LapSpy_house_furniture.lap("house_furniture:322")
	Placement.place(group, Placement.spot(Placement.under_ground(room, furniture)), Placement.Footing.SLOPE)
	LapSpy_house_furniture.lap("house_furniture:323")
	furniture.fit(group, turned)
	LapSpy_house_furniture.lap("house_furniture:324")
	if label == "StallDivider":
		LapSpy_house_furniture.lap("house_furniture:325")
		divider(group)
	else:
		LapSpy_house_furniture.lap("house_furniture:327")
		dining(group, label == "Bench")
	LapSpy_house_furniture.lap("house_furniture:328")
	var footprint := samples(rect)
	LapSpy_house_furniture.lap("house_furniture:329")
	taken.append_array(footprint)
	LapSpy_house_furniture.lap("house_furniture:330")
	spots.append_array(footprint)
	LapSpy_house_furniture.lap("house_furniture:331")
	return true
