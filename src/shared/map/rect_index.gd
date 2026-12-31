class_name RectIndex
extends RefCounted
const LapSpy_rect_index = preload("res://tools/lap_spy.gd")


static func authored_rect(layout: MapLayout, id: String) -> Rect2:
	LapSpy_rect_index.lap("rect_index:6")
	if not layout.rects.authored.has(id):
		LapSpy_rect_index.lap("rect_index:7")
		return layout.rect_of(id)
	LapSpy_rect_index.lap("rect_index:8")
	var authored: Dictionary = layout.rects.authored[id]
	LapSpy_rect_index.lap("rect_index:9")
	var cell: Vector3i = authored["cell"]
	LapSpy_rect_index.lap("rect_index:10")
	var centre: Vector2 = authored["centre"] if authored["centre"] is Vector2 else Vector2(cell.x, cell.y)
	LapSpy_rect_index.lap("rect_index:11")
	var size: Vector2 = authored["size"] if authored["size"] is Vector2 else Vector2.ONE
	LapSpy_rect_index.lap("rect_index:12")
	return Rect2(centre - size * 0.5, size)

static func authored_cell(layout: MapLayout, id: String) -> Vector3i:
	LapSpy_rect_index.lap("rect_index:15")
	if layout.rects.authored.has(id):
		LapSpy_rect_index.lap("rect_index:16")
		return layout.rects.authored[id]["cell"]
	LapSpy_rect_index.lap("rect_index:17")
	return layout.cell_of(id)

static func authored_centre(layout: MapLayout, id: String) -> Vector2:
	LapSpy_rect_index.lap("rect_index:20")
	return authored_rect(layout, id).get_center() if layout.rects.authored.has(id) else layout.centre_of(id)

static func authored_dims(layout: MapLayout, id: String) -> Vector2:
	LapSpy_rect_index.lap("rect_index:23")
	return authored_rect(layout, id).size if layout.rects.authored.has(id) else layout.dims_of(id)

static func authored_storey(layout: MapLayout, id: String) -> int:
	LapSpy_rect_index.lap("rect_index:26")
	return authored_cell(layout, id).z

static func authored_size(layout: MapLayout, id: String) -> Vector2i:
	LapSpy_rect_index.lap("rect_index:29")
	var size: Vector2 = authored_dims(layout, id)
	LapSpy_rect_index.lap("rect_index:30")
	return Vector2i(maxi(1, ceili(size.x - MapLayout.RECT_EPSILON)), maxi(1, ceili(size.y - MapLayout.RECT_EPSILON)))

static func authored_cells_under(layout: MapLayout, id: String) -> Array[Vector3i]:
	LapSpy_rect_index.lap("rect_index:33")
	return rect_cells(authored_rect(layout, id), authored_cell(layout, id).z)

static func authored_placement(layout: MapLayout, id: String) -> Transform3D:
	LapSpy_rect_index.lap("rect_index:36")
	var rect: Rect2 = authored_rect(layout, id)
	LapSpy_rect_index.lap("rect_index:37")
	var cell: Vector3i = authored_cell(layout, id)
	LapSpy_rect_index.lap("rect_index:38")
	var middle: Vector2 = rect.get_center()
	LapSpy_rect_index.lap("rect_index:39")
	var basis: Basis = Basis.IDENTITY if rect.size.is_equal_approx(Vector2.ONE) else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	LapSpy_rect_index.lap("rect_index:40")
	return Transform3D(basis, Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
		+ Vector3.UP * layout.ground.entrance_lift(id))

static func stands_inside(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_rect_index.lap("rect_index:44")
	for pair: Array in [[a, b], [b, a]]:
		LapSpy_rect_index.lap("rect_index:45")
		var space: StringName = layout.space_of(str(pair[0]))
		LapSpy_rect_index.lap("rect_index:46")
		var steps: int = 0
		LapSpy_rect_index.lap("rect_index:47")
		while space != MapLayout.WORLD and layout.frames.spaces.has(space) and layout.miniature_space(space) and steps < 16:
			LapSpy_rect_index.lap("rect_index:48")
			var record: Dictionary = layout.frames.spaces[space]
			LapSpy_rect_index.lap("rect_index:49")
			if bool(record.get("inside", false)) and str(layout.front_way(space).get("room", "")) == str(pair[1]):
				LapSpy_rect_index.lap("rect_index:50")
				return true
			LapSpy_rect_index.lap("rect_index:51")
			space = record["parent"]
			LapSpy_rect_index.lap("rect_index:52")
			steps += 1
	LapSpy_rect_index.lap("rect_index:53")
	return false

static func stands_over(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_rect_index.lap("rect_index:56")
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and not layout.ground.same_band(a, b) \
		and rects_overlap(layout.rect_of(a), layout.rect_of(b))

static func centre_cell(centre: Vector2, storey: int) -> Vector3i:
	LapSpy_rect_index.lap("rect_index:60")
	return Vector3i(ceili(centre.x - 0.5 - MapLayout.RECT_EPSILON), ceili(centre.y - 0.5 - MapLayout.RECT_EPSILON), storey)

static func rects_overlap(a: Rect2, b: Rect2) -> bool:
	LapSpy_rect_index.lap("rect_index:63")
	return minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x) > MapLayout.RECT_EPSILON \
		and minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y) > MapLayout.RECT_EPSILON

static func cell_rect(cell: Vector3i) -> Rect2:
	LapSpy_rect_index.lap("rect_index:67")
	return Rect2(cell.x - 0.5, cell.y - 0.5, 1.0, 1.0)

static func cell_at(point: Vector2, storey: int) -> Vector3i:
	LapSpy_rect_index.lap("rect_index:70")
	return Vector3i(floori(point.x + 0.5), floori(point.y + 0.5), storey)

static func rect_cells(rect: Rect2, storey: int) -> Array[Vector3i]:
	LapSpy_rect_index.lap("rect_index:73")
	var cells: Array[Vector3i] = []
	LapSpy_rect_index.lap("rect_index:74")
	for y: int in range(floori(rect.position.y + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.y + 0.5 - MapLayout.RECT_EPSILON)):
		LapSpy_rect_index.lap("rect_index:75")
		for x: int in range(floori(rect.position.x + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.x + 0.5 - MapLayout.RECT_EPSILON)):
			LapSpy_rect_index.lap("rect_index:76")
			cells.append(Vector3i(x, y, storey))
	LapSpy_rect_index.lap("rect_index:77")
	if cells.is_empty():
		LapSpy_rect_index.lap("rect_index:78")
		cells.append(cell_at(rect.get_center(), storey))
	LapSpy_rect_index.lap("rect_index:79")
	return cells

static func side_strip(rect: Rect2, side: int) -> Rect2:
	LapSpy_rect_index.lap("rect_index:82")
	match side:
		0:
			LapSpy_rect_index.lap("rect_index:84")
			return Rect2(rect.position.x - MapLayout.BESIDE_GAP, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
		1:
			LapSpy_rect_index.lap("rect_index:86")
			return Rect2(rect.position.x, rect.end.y, rect.size.x, MapLayout.BESIDE_GAP)
		2:
			LapSpy_rect_index.lap("rect_index:88")
			return Rect2(rect.end.x, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
	LapSpy_rect_index.lap("rect_index:89")
	return Rect2(rect.position.x, rect.position.y - MapLayout.BESIDE_GAP, rect.size.x, MapLayout.BESIDE_GAP)

static func reach_strip(rect: Rect2, side: int, depth: float, low_extra: float = 0.0, high_extra: float = 0.0) -> Rect2:
	LapSpy_rect_index.lap("rect_index:92")
	match side:
		0:
			LapSpy_rect_index.lap("rect_index:94")
			return Rect2(rect.position.x - depth, rect.position.y - low_extra, depth, rect.size.y + low_extra + high_extra)
		1:
			LapSpy_rect_index.lap("rect_index:96")
			return Rect2(rect.position.x - low_extra, rect.end.y, rect.size.x + low_extra + high_extra, depth)
		2:
			LapSpy_rect_index.lap("rect_index:98")
			return Rect2(rect.end.x, rect.position.y - low_extra, depth, rect.size.y + low_extra + high_extra)
	LapSpy_rect_index.lap("rect_index:99")
	return Rect2(rect.position.x - low_extra, rect.position.y - depth, rect.size.x + low_extra + high_extra, depth)

static func overlap_along(rect: Rect2, other: Rect2, side: int) -> Vector2:
	LapSpy_rect_index.lap("rect_index:102")
	if side % 2 == 0:
		LapSpy_rect_index.lap("rect_index:103")
		return Vector2(maxf(rect.position.y, other.position.y), minf(rect.end.y, other.end.y))
	LapSpy_rect_index.lap("rect_index:104")
	return Vector2(maxf(rect.position.x, other.position.x), minf(rect.end.x, other.end.x))

static func side_line(rect: Rect2, side: int) -> float:
	LapSpy_rect_index.lap("rect_index:107")
	match side:
		0:
			LapSpy_rect_index.lap("rect_index:109")
			return rect.position.x
		1:
			LapSpy_rect_index.lap("rect_index:111")
			return rect.end.y
		2:
			LapSpy_rect_index.lap("rect_index:113")
			return rect.end.x
	LapSpy_rect_index.lap("rect_index:114")
	return rect.position.y

static func side_span(rect: Rect2, side: int) -> Vector2:
	LapSpy_rect_index.lap("rect_index:117")
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

static func stretch_between(rect: Rect2, other: Rect2, side: int) -> Vector2:
	LapSpy_rect_index.lap("rect_index:120")
	if absf(side_line(rect, side) - side_line(other, (side + 2) % 4)) > MapLayout.RECT_EPSILON:
		LapSpy_rect_index.lap("rect_index:121")
		return Vector2.ZERO
	LapSpy_rect_index.lap("rect_index:122")
	var shared := overlap_along(rect, other, side)
	LapSpy_rect_index.lap("rect_index:123")
	return shared if shared.y - shared.x > MapLayout.RECT_EPSILON else Vector2.ZERO

static func edge_stretch(layout: MapLayout, id: String, side: int, other: String = "") -> Vector2:
	LapSpy_rect_index.lap("rect_index:126")
	var rect := layout.rect_of(id)
	LapSpy_rect_index.lap("rect_index:127")
	var whole := side_span(rect, side)
	LapSpy_rect_index.lap("rect_index:128")
	if not layout.room_table.has(other) or layout.frame_of(other) != layout.frame_of(id) or layout.storey_of(other) != layout.storey_of(id):
		LapSpy_rect_index.lap("rect_index:129")
		return whole
	LapSpy_rect_index.lap("rect_index:130")
	var across := layout.rect_of(other)
	LapSpy_rect_index.lap("rect_index:131")
	var shared := stretch_between(rect, across, side)
	LapSpy_rect_index.lap("rect_index:132")
	if shared != Vector2.ZERO:
		LapSpy_rect_index.lap("rect_index:133")
		return whole if shared.distance_to(whole) <= MapLayout.RECT_EPSILON else shared
	LapSpy_rect_index.lap("rect_index:134")
	if absf(side_line(rect, side) - side_line(across, (side + 2) % 4)) > MapLayout.RECT_EPSILON and layout.scale_of(other) < layout.scale_of(id):
		LapSpy_rect_index.lap("rect_index:135")
		return side_span(across, side)
	LapSpy_rect_index.lap("rect_index:136")
	return whole

static func stretch_middle(rect: Rect2, side: int, stretch: Vector2) -> Vector3:
	LapSpy_rect_index.lap("rect_index:139")
	var line := side_line(rect, side) * Grid.SIZE
	LapSpy_rect_index.lap("rect_index:140")
	var along := (stretch.x + stretch.y) * 0.5 * Grid.SIZE
	LapSpy_rect_index.lap("rect_index:141")
	return Vector3(line, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, -line)

static func room_units(layout: MapLayout, id: String) -> Vector2:
	LapSpy_rect_index.lap("rect_index:144")
	return layout.dims_of(id) / layout.scale_of(id)

static func stands_across(rect: Rect2, other: Rect2, side: int) -> bool:
	LapSpy_rect_index.lap("rect_index:147")
	if not other.intersects(side_strip(rect, side)):
		LapSpy_rect_index.lap("rect_index:148")
		return false
	LapSpy_rect_index.lap("rect_index:149")
	var along: Vector2 = overlap_along(rect, other, side)
	LapSpy_rect_index.lap("rect_index:150")
	var shorter: float = minf(rect.size.y, other.size.y) if side % 2 == 0 else minf(rect.size.x, other.size.x)
	LapSpy_rect_index.lap("rect_index:151")
	return along.y - along.x >= minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5) - 0.0001

static func overlap(layout: MapLayout, id: String, other: String, side: int) -> Vector2:
	LapSpy_rect_index.lap("rect_index:154")
	return overlap_along(layout.rect_of(id), layout.rect_of(other), side)

static func across(layout: MapLayout, id: String, side: int) -> String:
	LapSpy_rect_index.lap("rect_index:157")
	var targets_there: Array[String] = layout.room_table.leads(id, side_name(side))
	LapSpy_rect_index.lap("rect_index:158")
	if targets_there.is_empty():
		LapSpy_rect_index.lap("rect_index:159")
		return ""
	LapSpy_rect_index.lap("rect_index:160")
	var next: Array = layout.beside(id, side)
	LapSpy_rect_index.lap("rect_index:161")
	for target: String in targets_there:
		LapSpy_rect_index.lap("rect_index:162")
		if target in next:
			LapSpy_rect_index.lap("rect_index:163")
			return target
	LapSpy_rect_index.lap("rect_index:164")
	return ""

static func near_point(layout: MapLayout, point: Vector2, radius: float, frame: StringName, storey: int) -> Array[String]:
	LapSpy_rect_index.lap("rect_index:167")
	var found: Array[String] = []
	LapSpy_rect_index.lap("rect_index:168")
	var seen: Dictionary[String, bool] = {}
	LapSpy_rect_index.lap("rect_index:169")
	var index: Dictionary = layout.index_of(frame)
	LapSpy_rect_index.lap("rect_index:170")
	if index.is_empty():
		LapSpy_rect_index.lap("rect_index:171")
		return found
	LapSpy_rect_index.lap("rect_index:172")
	var middle: Vector3i = cell_at(point, storey)
	LapSpy_rect_index.lap("rect_index:173")
	var box := Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	LapSpy_rect_index.lap("rect_index:174")
	var rings: int = ceili(radius + 0.5)
	LapSpy_rect_index.lap("rect_index:175")
	for ring: int in range(rings + 1):
		LapSpy_rect_index.lap("rect_index:176")
		for y: int in range(-ring, ring + 1):
			LapSpy_rect_index.lap("rect_index:177")
			for x: int in range(-ring, ring + 1):
				LapSpy_rect_index.lap("rect_index:178")
				if maxi(absi(x), absi(y)) != ring:
					LapSpy_rect_index.lap("rect_index:179")
					continue
				LapSpy_rect_index.lap("rect_index:180")
				var cell: Vector3i = middle + Vector3i(x, y, 0)
				LapSpy_rect_index.lap("rect_index:181")
				if not index.has(cell):
					LapSpy_rect_index.lap("rect_index:182")
					continue
				LapSpy_rect_index.lap("rect_index:183")
				for room: String in index[cell]:
					LapSpy_rect_index.lap("rect_index:184")
					if not seen.has(room) and layout.rect_of(room).intersects(box):
						LapSpy_rect_index.lap("rect_index:185")
						seen[room] = true
						LapSpy_rect_index.lap("rect_index:186")
						found.append(room)
	LapSpy_rect_index.lap("rect_index:187")
	return found

static func pick_room(layout: MapLayout, point: Vector2, frame: StringName, storey: int, prefer: String = "") -> String:
	LapSpy_rect_index.lap("rect_index:190")
	var first: String = ""
	LapSpy_rect_index.lap("rect_index:191")
	for room: String in layout.index_of(frame).get(cell_at(point, storey), MapLayout.NOBODY):
		LapSpy_rect_index.lap("rect_index:192")
		if not layout.rect_in(room, frame).grow(0.0001).has_point(point):
			LapSpy_rect_index.lap("rect_index:193")
			continue
		LapSpy_rect_index.lap("rect_index:194")
		if room == prefer:
			LapSpy_rect_index.lap("rect_index:195")
			return prefer
		LapSpy_rect_index.lap("rect_index:196")
		if first.is_empty():
			LapSpy_rect_index.lap("rect_index:197")
			first = room
	LapSpy_rect_index.lap("rect_index:198")
	return first

static func touching(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_rect_index.lap("rect_index:201")
	if a == b or layout.frame_of(a) != layout.frame_of(b) or layout.storey_of(a) != layout.storey_of(b) or not layout.ground.same_band(a, b):
		LapSpy_rect_index.lap("rect_index:202")
		return false
	LapSpy_rect_index.lap("rect_index:203")
	for side: int in range(4):
		LapSpy_rect_index.lap("rect_index:204")
		if b in layout.beside(a, side):
			LapSpy_rect_index.lap("rect_index:205")
			return true
	LapSpy_rect_index.lap("rect_index:206")
	return false

static func overlaps(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_rect_index.lap("rect_index:209")
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and rects_overlap(layout.rect_of(a), layout.rect_of(b)) \
		and same_band(layout.ground.raise_of(a), layout.ground.raise_of(b)) and layout.ground.same_band(a, b)

static func same_band(a: float, b: float) -> bool:
	LapSpy_rect_index.lap("rect_index:213")
	return absf(a - b) < Grid.LEVEL_HEIGHT * 0.5

static func valid_dims(size: Vector2) -> bool:
	LapSpy_rect_index.lap("rect_index:216")
	return size.x >= MapLayout.ROOM_SIZE_MIN - 0.0001 and size.y >= MapLayout.ROOM_SIZE_MIN - 0.0001 \
		and size.x <= MapLayout.ROOM_SIZE_MAX + 0.0001 and size.y <= MapLayout.ROOM_SIZE_MAX + 0.0001

static func enter(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	LapSpy_rect_index.lap("rect_index:220")
	for cell: Vector3i in under:
		LapSpy_rect_index.lap("rect_index:221")
		var there: Array = cells.get(cell, MapLayout.NOBODY)
		LapSpy_rect_index.lap("rect_index:222")
		if there.has(id):
			LapSpy_rect_index.lap("rect_index:223")
			continue
		LapSpy_rect_index.lap("rect_index:224")
		var more: Array = there.duplicate()
		LapSpy_rect_index.lap("rect_index:225")
		more.append(id)
		LapSpy_rect_index.lap("rect_index:226")
		cells[cell] = more

static func leave(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	LapSpy_rect_index.lap("rect_index:229")
	for cell: Vector3i in under:
		LapSpy_rect_index.lap("rect_index:230")
		if not cells.has(cell) or not (cells[cell] as Array).has(id):
			LapSpy_rect_index.lap("rect_index:231")
			continue
		LapSpy_rect_index.lap("rect_index:232")
		var left: Array = []
		LapSpy_rect_index.lap("rect_index:233")
		for room: Variant in cells[cell]:
			LapSpy_rect_index.lap("rect_index:234")
			if str(room) != id:
				LapSpy_rect_index.lap("rect_index:235")
				left.append(room)
		LapSpy_rect_index.lap("rect_index:236")
		if left.is_empty():
			LapSpy_rect_index.lap("rect_index:237")
			cells.erase(cell)
		else:
			LapSpy_rect_index.lap("rect_index:239")
			cells[cell] = left

static func footprint_transform(layout: MapLayout, frame: StringName) -> Transform3D:
	LapSpy_rect_index.lap("rect_index:242")
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	LapSpy_rect_index.lap("rect_index:243")
	return record.get("placement", Transform3D.IDENTITY)

static func room_transform(layout: MapLayout, id: String, active: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> Transform3D:
	LapSpy_rect_index.lap("rect_index:246")
	var frame: StringName = layout.frame_of(id)
	LapSpy_rect_index.lap("rect_index:247")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_rect_index.lap("rect_index:248")
	if frame == active:
		LapSpy_rect_index.lap("rect_index:249")
		var step: Vector3i = cell - origin
		LapSpy_rect_index.lap("rect_index:250")
		return Transform3D(size_basis(layout, id),
			Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE) + size_offset(layout, id))
	LapSpy_rect_index.lap("rect_index:252")
	var between: Transform3D = frame_in(layout, frame, active)
	LapSpy_rect_index.lap("rect_index:253")
	return Transform3D(Basis.IDENTITY, -units(origin)) * between * Transform3D(size_basis(layout, id), units(cell) + size_offset(layout, id) + Vector3.UP * layout.ground.open_lift(id))

static func cell_origin(layout: MapLayout, id: String, cell: Vector3i, active: StringName = MapLayout.WORLD,
		origin: Vector3i = Vector3i.ZERO) -> Vector3:
	LapSpy_rect_index.lap("rect_index:257")
	var frame: StringName = layout.frame_of(id)
	LapSpy_rect_index.lap("rect_index:258")
	if frame == active:
		LapSpy_rect_index.lap("rect_index:259")
		var step: Vector3i = cell - origin
		LapSpy_rect_index.lap("rect_index:260")
		return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE)
	LapSpy_rect_index.lap("rect_index:261")
	var between: Transform3D = frame_in(layout, frame, active)
	LapSpy_rect_index.lap("rect_index:262")
	return (Transform3D(Basis.IDENTITY, -units(origin)) * between) * (units(cell) + Vector3.UP * layout.ground.open_lift(id))

static func frame_in(layout: MapLayout, frame: StringName, outer: StringName) -> Transform3D:
	LapSpy_rect_index.lap("rect_index:265")
	var placed := Transform3D.IDENTITY
	LapSpy_rect_index.lap("rect_index:266")
	var up: StringName = frame
	LapSpy_rect_index.lap("rect_index:267")
	var steps: int = 0
	LapSpy_rect_index.lap("rect_index:268")
	while up != outer and layout.frames.spaces.has(up) and steps < 64:
		LapSpy_rect_index.lap("rect_index:269")
		placed = (layout.frames.spaces[up]["transform"] as Transform3D) * placed
		LapSpy_rect_index.lap("rect_index:270")
		up = layout.frames.spaces[up]["parent"]
		LapSpy_rect_index.lap("rect_index:271")
		steps += 1
	LapSpy_rect_index.lap("rect_index:272")
	if up == outer:
		LapSpy_rect_index.lap("rect_index:273")
		return placed
	LapSpy_rect_index.lap("rect_index:274")
	return layout.chain_of(outer).affine_inverse() * layout.chain_of(frame)

static func units(cell: Vector3i) -> Vector3:
	LapSpy_rect_index.lap("rect_index:277")
	return Vector3(cell.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -cell.y * Grid.SIZE)

static func side_toward(layout: MapLayout, a: String, b: String, lists: Array = []) -> int:
	LapSpy_rect_index.lap("rect_index:280")
	if a == b or not layout.room_table.has(a) or not layout.room_table.has(b) or layout.frame_of(a) != layout.frame_of(b):
		LapSpy_rect_index.lap("rect_index:281")
		return -1
	LapSpy_rect_index.lap("rect_index:282")
	var known: bool = lists.size() == 4
	LapSpy_rect_index.lap("rect_index:283")
	for side: int in range(4):
		LapSpy_rect_index.lap("rect_index:284")
		if b in (lists[side] as Array if known else layout.beside(a, side)):
			LapSpy_rect_index.lap("rect_index:285")
			return side
	LapSpy_rect_index.lap("rect_index:286")
	return -1

static func way_crossing(layout: MapLayout, a: String, b: String, lists: Array = []) -> Vector2:
	LapSpy_rect_index.lap("rect_index:289")
	var side: int = side_toward(layout, a, b, lists)
	LapSpy_rect_index.lap("rect_index:290")
	if side < 0:
		LapSpy_rect_index.lap("rect_index:291")
		return MapLayout.NO_CROSSING
	LapSpy_rect_index.lap("rect_index:292")
	var rect: Rect2 = layout.rect_of(a)
	LapSpy_rect_index.lap("rect_index:293")
	var other: Rect2 = layout.rect_of(b)
	LapSpy_rect_index.lap("rect_index:294")
	var shared: Vector2 = overlap_along(rect, other, side)
	LapSpy_rect_index.lap("rect_index:295")
	var line: float
	LapSpy_rect_index.lap("rect_index:296")
	match side:
		0:
			LapSpy_rect_index.lap("rect_index:298")
			line = (rect.position.x + other.end.x) * 0.5
		1:
			LapSpy_rect_index.lap("rect_index:300")
			line = (rect.end.y + other.position.y) * 0.5
		2:
			LapSpy_rect_index.lap("rect_index:302")
			line = (rect.end.x + other.position.x) * 0.5
		_:
			LapSpy_rect_index.lap("rect_index:304")
			line = (rect.position.y + other.end.y) * 0.5
	LapSpy_rect_index.lap("rect_index:305")
	var along: float = (shared.x + shared.y) * 0.5 + crossing_shift(layout, a, b, side, line, shared)
	LapSpy_rect_index.lap("rect_index:306")
	return Vector2(line, along) if side % 2 == 0 else Vector2(along, line)

static func crossing_shift(layout: MapLayout, a: String, b: String, side: int, line: float, shared: Vector2) -> float:
	LapSpy_rect_index.lap("rect_index:309")
	if not MapLayout.unit_room(layout, a) or not MapLayout.unit_room(layout, b) or layout.built_or_dug(a) or layout.built_or_dug(b):
		LapSpy_rect_index.lap("rect_index:310")
		return 0.0
	LapSpy_rect_index.lap("rect_index:311")
	if layout.frames.fronts_from.has(a) or layout.frames.fronts_from.has(b) or layout.doors.has_side_doors(a) or layout.doors.has_side_doors(b):
		LapSpy_rect_index.lap("rect_index:312")
		return 0.0
	LapSpy_rect_index.lap("rect_index:313")
	for pair: Array in [[a, side], [b, (side + 2) % 4]]:
		LapSpy_rect_index.lap("rect_index:314")
		if int(layout.framed_sides.get(str(pair[0]), 0)) & (1 << int(pair[1])) != 0:
			LapSpy_rect_index.lap("rect_index:315")
			return 0.0
		LapSpy_rect_index.lap("rect_index:316")
		var entry: Dictionary = layout.room_table.exit_of(str(pair[0]), MapLayout.HORIZONTAL[int(pair[1])])
		LapSpy_rect_index.lap("rect_index:317")
		if "DOOR" in (entry.get("flags", []) as Array):
			LapSpy_rect_index.lap("rect_index:318")
			return 0.0
	LapSpy_rect_index.lap("rect_index:319")
	var reach: float = minf(MapLayout.CROSSING_SHIFT, ((shared.y - shared.x) * Grid.SIZE - MapLayout.CROSSING_ROOM) * 0.5)
	LapSpy_rect_index.lap("rect_index:320")
	if reach <= 0.0:
		LapSpy_rect_index.lap("rect_index:321")
		return 0.0
	LapSpy_rect_index.lap("rect_index:322")
	var middle: float = (shared.x + shared.y) * 0.5
	LapSpy_rect_index.lap("rect_index:323")
	var column: int = roundi(line + 0.5) if side % 2 == 0 else roundi(middle)
	LapSpy_rect_index.lap("rect_index:324")
	var row: int = roundi(middle) if side % 2 == 0 else roundi(line + 0.5)
	LapSpy_rect_index.lap("rect_index:325")
	return (line_hash(side % 2, column, row, layout.storey_of(a)) * 2.0 - 1.0) * reach / Grid.SIZE

static func line_hash(kind: int, column: int, row: int, storey: int) -> float:
	LapSpy_rect_index.lap("rect_index:328")
	var h: int = (kind * 0x2545F491) ^ (column * 0x9E3779B1) ^ (row * 0x85EBCA77) ^ (storey * 0xC2B2AE3D)
	LapSpy_rect_index.lap("rect_index:329")
	h &= 0xFFFFFFFF
	LapSpy_rect_index.lap("rect_index:330")
	for mixing: int in range(3):
		LapSpy_rect_index.lap("rect_index:331")
		h ^= h >> 16
		LapSpy_rect_index.lap("rect_index:332")
		h = (h * 0x045D9F3B) & 0xFFFFFFFF
	LapSpy_rect_index.lap("rect_index:333")
	h ^= h >> 16
	LapSpy_rect_index.lap("rect_index:334")
	return float(h & 0xFFFFFF) / float(0xFFFFFF)

static func crossing_width(layout: MapLayout, a: String, b: String, lists: Array = []) -> float:
	LapSpy_rect_index.lap("rect_index:337")
	var side: int = side_toward(layout, a, b, lists)
	LapSpy_rect_index.lap("rect_index:338")
	if side < 0:
		LapSpy_rect_index.lap("rect_index:339")
		return 0.0
	LapSpy_rect_index.lap("rect_index:340")
	var shared: Vector2 = overlap(layout, a, b, side)
	LapSpy_rect_index.lap("rect_index:341")
	return maxf(0.0, shared.y - shared.x)

static func way_cell(layout: MapLayout, id: String, side: int, targets: Array) -> int:
	LapSpy_rect_index.lap("rect_index:344")
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	LapSpy_rect_index.lap("rect_index:345")
	var frame: StringName = layout.frame_of(id)
	LapSpy_rect_index.lap("rect_index:346")
	for k: int in range(cells.size()):
		LapSpy_rect_index.lap("rect_index:347")
		for target: Variant in targets:
			LapSpy_rect_index.lap("rect_index:348")
			if str(target) in layout.rooms_at(frame, cells[k]):
				LapSpy_rect_index.lap("rect_index:349")
				return k
	LapSpy_rect_index.lap("rect_index:350")
	var drawn: Array[Vector3] = []
	LapSpy_rect_index.lap("rect_index:351")
	for target: Variant in targets:
		LapSpy_rect_index.lap("rect_index:352")
		if layout.room_table.has(str(target)) and layout.frame_of(str(target)) != frame:
			LapSpy_rect_index.lap("rect_index:353")
			drawn.append(room_transform(layout, str(target), MapLayout.WORLD).origin)
	LapSpy_rect_index.lap("rect_index:354")
	if not drawn.is_empty():
		LapSpy_rect_index.lap("rect_index:355")
		var room: Transform3D = room_transform(layout, id, MapLayout.WORLD)
		LapSpy_rect_index.lap("rect_index:356")
		var best: int = -1
		LapSpy_rect_index.lap("rect_index:357")
		var nearest: float = INF
		LapSpy_rect_index.lap("rect_index:358")
		for k: int in range(cells.size()):
			LapSpy_rect_index.lap("rect_index:359")
			var along: float = ((k + 0.5) / cells.size() - 0.5) * Grid.SIZE
			LapSpy_rect_index.lap("rect_index:360")
			var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
			LapSpy_rect_index.lap("rect_index:361")
			var local: Vector3 = normal * Grid.SIZE * 0.5 \
				+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
			LapSpy_rect_index.lap("rect_index:363")
			var point: Vector3 = room * local
			LapSpy_rect_index.lap("rect_index:364")
			for at: Vector3 in drawn:
				LapSpy_rect_index.lap("rect_index:365")
				var distance: float = Vector2(point.x - at.x, point.z - at.z).length()
				LapSpy_rect_index.lap("rect_index:366")
				if distance < nearest:
					LapSpy_rect_index.lap("rect_index:367")
					nearest = distance
					LapSpy_rect_index.lap("rect_index:368")
					best = k
		LapSpy_rect_index.lap("rect_index:369")
		if best >= 0:
			LapSpy_rect_index.lap("rect_index:370")
			return best
	LapSpy_rect_index.lap("rect_index:371")
	for k: int in range(cells.size()):
		LapSpy_rect_index.lap("rect_index:372")
		var nobody: bool = true
		LapSpy_rect_index.lap("rect_index:373")
		for room_there: Variant in layout.rooms_at(frame, cells[k]):
			LapSpy_rect_index.lap("rect_index:374")
			nobody = nobody and str(room_there) == id
		LapSpy_rect_index.lap("rect_index:375")
		if nobody:
			LapSpy_rect_index.lap("rect_index:376")
			return k
	LapSpy_rect_index.lap("rect_index:377")
	return (cells.size() - 1) / 2

static func size_offset(layout: MapLayout, id: String) -> Vector3:
	LapSpy_rect_index.lap("rect_index:380")
	if not layout.rects.centres.has(id):
		LapSpy_rect_index.lap("rect_index:381")
		return Vector3.ZERO
	LapSpy_rect_index.lap("rect_index:382")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_rect_index.lap("rect_index:383")
	var centre: Vector2 = layout.rects.centres[id]
	LapSpy_rect_index.lap("rect_index:384")
	return Vector3((centre.x - cell.x) * Grid.SIZE, 0.0, -(centre.y - cell.y) * Grid.SIZE)

static func shape_back(stretch: Vector2, scale: float = 1.0, relief: float = 1.0) -> Basis:
	LapSpy_rect_index.lap("rect_index:387")
	if relief < 1.0:
		LapSpy_rect_index.lap("rect_index:388")
		stretch *= relief
	LapSpy_rect_index.lap("rect_index:389")
	if stretch.is_equal_approx(Vector2.ONE) and is_equal_approx(scale, 1.0):
		LapSpy_rect_index.lap("rect_index:390")
		return Basis.IDENTITY
	LapSpy_rect_index.lap("rect_index:391")
	return Basis.from_scale(Vector3(scale / stretch.x, scale, scale / stretch.y))

static func shape_back_of(layout: MapLayout, id: String) -> Basis:
	LapSpy_rect_index.lap("rect_index:394")
	return shape_back(layout.dims_of(id), clampf(layout.scale_of(id), 0.01, 1.0), layout.ground.relief_scale(id))

static func size_basis(layout: MapLayout, id: String) -> Basis:
	LapSpy_rect_index.lap("rect_index:397")
	var size: Vector2 = layout.dims_of(id) * layout.ground.relief_scale(id)
	LapSpy_rect_index.lap("rect_index:398")
	return Basis.IDENTITY if size == Vector2.ONE else Basis.from_scale(Vector3(size.x, 1.0, size.y))

static func above(layout: MapLayout, id: String) -> Array:
	LapSpy_rect_index.lap("rect_index:401")
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		LapSpy_rect_index.lap("rect_index:402")
		return layout.room_table.rooms_at(layout.room_table.coordinate(id) + Vector3i(0, 0, 1))
	LapSpy_rect_index.lap("rect_index:403")
	if layout.rects.realised.has(id):
		LapSpy_rect_index.lap("rect_index:404")
		return stacked_on(layout, id, 1)
	LapSpy_rect_index.lap("rect_index:405")
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, 1))

static func below(layout: MapLayout, id: String) -> Array:
	LapSpy_rect_index.lap("rect_index:408")
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		LapSpy_rect_index.lap("rect_index:409")
		return layout.room_table.rooms_at(layout.room_table.coordinate(id) - Vector3i(0, 0, 1))
	LapSpy_rect_index.lap("rect_index:410")
	if layout.rects.realised.has(id):
		LapSpy_rect_index.lap("rect_index:411")
		return stacked_on(layout, id, -1)
	LapSpy_rect_index.lap("rect_index:412")
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) - Vector3i(0, 0, 1))

static func stacked_on(layout: MapLayout, id: String, step: int) -> Array:
	LapSpy_rect_index.lap("rect_index:415")
	var found: Array = []
	LapSpy_rect_index.lap("rect_index:416")
	var space: StringName = layout.space_of(id)
	LapSpy_rect_index.lap("rect_index:417")
	var storey: int = int(layout.lifted.subs.get(id, 0)) + step
	LapSpy_rect_index.lap("rect_index:418")
	for other: String in layout.taken_by(layout.rect_of(id), layout.frame_of(id), layout.storey_of(id), [id]):
		LapSpy_rect_index.lap("rect_index:419")
		if layout.space_of(other) == space and int(layout.lifted.subs.get(other, 0)) == storey:
			LapSpy_rect_index.lap("rect_index:420")
			found.append(other)
	LapSpy_rect_index.lap("rect_index:421")
	return found

static func near(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	LapSpy_rect_index.lap("rect_index:424")
	if not BuildClock.on:
		LapSpy_rect_index.lap("rect_index:425")
		return _near_body(layout, id, radius, limit)
	LapSpy_rect_index.lap("rect_index:426")
	var clock_at: int = BuildClock.enter()
	LapSpy_rect_index.lap("rect_index:427")
	var result: Array[String] = _near_body(layout, id, radius, limit)
	LapSpy_rect_index.lap("rect_index:428")
	BuildClock.leave(&"RectIndex.near", clock_at)
	LapSpy_rect_index.lap("rect_index:429")
	return result

static func _near_body(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	LapSpy_rect_index.lap("rect_index:432")
	var result: Array[String] = [id]
	LapSpy_rect_index.lap("rect_index:433")
	for candidate: String in near_point(layout, layout.centre_of(id), radius, layout.frame_of(id), layout.storey_of(id)):
		LapSpy_rect_index.lap("rect_index:434")
		if result.size() >= limit:
			LapSpy_rect_index.lap("rect_index:435")
			break
		LapSpy_rect_index.lap("rect_index:436")
		if candidate != id and not layout.undrawn(candidate):
			LapSpy_rect_index.lap("rect_index:437")
			result.append(candidate)
	LapSpy_rect_index.lap("rect_index:438")
	return result

static func joined(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_rect_index.lap("rect_index:441")
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		LapSpy_rect_index.lap("rect_index:442")
		if b in layout.room_table.leads(a, direction) or a in layout.room_table.leads(b, direction):
			LapSpy_rect_index.lap("rect_index:443")
			return true
	LapSpy_rect_index.lap("rect_index:444")
	return false

static func adjacent(layout: MapLayout, from: String, to: String, side: int) -> bool:
	LapSpy_rect_index.lap("rect_index:447")
	if layout.frame_of(from) != layout.frame_of(to):
		LapSpy_rect_index.lap("rect_index:448")
		return false
	LapSpy_rect_index.lap("rect_index:449")
	if to in layout.beside(from, side):
		LapSpy_rect_index.lap("rect_index:450")
		return true
	LapSpy_rect_index.lap("rect_index:451")
	if stair_across(layout, from, to, side):
		LapSpy_rect_index.lap("rect_index:452")
		return true
	LapSpy_rect_index.lap("rect_index:453")
	if layout.space_of(from) == layout.space_of(to):
		LapSpy_rect_index.lap("rect_index:454")
		return false
	LapSpy_rect_index.lap("rect_index:455")
	if main_door(layout, from, to):
		LapSpy_rect_index.lap("rect_index:456")
		return true
	LapSpy_rect_index.lap("rect_index:457")
	if (layout.in_open_space(from) or layout.in_open_space(to)) and authored_cell(layout, to) - authored_cell(layout, from) == Grid.OFFSETS[side]:
		LapSpy_rect_index.lap("rect_index:458")
		return true
	LapSpy_rect_index.lap("rect_index:459")
	return drawn_across(layout, from, to, side)

static func stair_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	LapSpy_rect_index.lap("rect_index:462")
	if side < 0 or side > 3:
		LapSpy_rect_index.lap("rect_index:463")
		return false
	LapSpy_rect_index.lap("rect_index:464")
	var frame: StringName = layout.frame_of(from)
	LapSpy_rect_index.lap("rect_index:465")
	if frame == MapLayout.WORLD or layout.frame_of(to) != frame or layout.realised(from) or layout.realised(to):
		LapSpy_rect_index.lap("rect_index:466")
		return false
	LapSpy_rect_index.lap("rect_index:467")
	if absi(layout.storey_of(to) - layout.storey_of(from)) != 1:
		LapSpy_rect_index.lap("rect_index:468")
		return false
	LapSpy_rect_index.lap("rect_index:469")
	return stands_across(layout.rect_of(from), layout.rect_of(to), side)

static func main_door(layout: MapLayout, from: String, to: String) -> bool:
	LapSpy_rect_index.lap("rect_index:472")
	for id: StringName in [layout.space_of(to), layout.space_of(from)]:
		LapSpy_rect_index.lap("rect_index:473")
		if front_step(layout, id, from, to) or front_step(layout, id, to, from):
			LapSpy_rect_index.lap("rect_index:474")
			return true
	LapSpy_rect_index.lap("rect_index:475")
	return false

static func front_step(layout: MapLayout, space: StringName, from: String, to: String) -> bool:
	LapSpy_rect_index.lap("rect_index:478")
	var front: Dictionary = layout.front_way(space)
	LapSpy_rect_index.lap("rect_index:479")
	return not front.is_empty() and from == str(front["room"]) and to == str(front["to"])

static func drawn_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	LapSpy_rect_index.lap("rect_index:482")
	var shown: StringName = layout.frame_of(from)
	LapSpy_rect_index.lap("rect_index:483")
	var here: Transform3D = room_transform(layout, from, shown)
	LapSpy_rect_index.lap("rect_index:484")
	var there: Transform3D = room_transform(layout, to, shown)
	LapSpy_rect_index.lap("rect_index:485")
	var arrive: int = (side + 2) % 4
	LapSpy_rect_index.lap("rect_index:486")
	var leave: Vector3 = here * door_local(layout, from, side)
	LapSpy_rect_index.lap("rect_index:487")
	var enter: Vector3 = there * door_local(layout, to, arrive)
	LapSpy_rect_index.lap("rect_index:488")
	if absf(enter.y - leave.y) > MapLayout.WALK_RISE:
		LapSpy_rect_index.lap("rect_index:489")
		return false
	LapSpy_rect_index.lap("rect_index:490")
	var out: Vector3 = flat(here.basis * side_normal(side))
	LapSpy_rect_index.lap("rect_index:491")
	if flat(there.basis * side_normal(arrive)).dot(-out) < MapLayout.WALK_FACING:
		LapSpy_rect_index.lap("rect_index:492")
		return false
	LapSpy_rect_index.lap("rect_index:493")
	var gap: Vector3 = flat(enter - leave, false)
	LapSpy_rect_index.lap("rect_index:494")
	if gap.length() > MapLayout.WALK_REACH + 0.01:
		LapSpy_rect_index.lap("rect_index:495")
		return false
	LapSpy_rect_index.lap("rect_index:496")
	var on_floor: Vector3 = here.affine_inverse() * enter
	LapSpy_rect_index.lap("rect_index:497")
	var within: bool = absf(on_floor.x) <= Grid.SIZE * 0.5 + 0.01 and absf(on_floor.z) <= Grid.SIZE * 0.5 + 0.01
	LapSpy_rect_index.lap("rect_index:498")
	if gap.dot(out) < -0.01 and not within:
		LapSpy_rect_index.lap("rect_index:499")
		return false
	LapSpy_rect_index.lap("rect_index:500")
	var level: int = layout.cell_of(from).z
	LapSpy_rect_index.lap("rect_index:501")
	var except: Array[String] = [from, to]
	LapSpy_rect_index.lap("rect_index:502")
	return clear_between(layout, shown, level, leave, enter, out * MapLayout.WALK_ASIDE, except) \
		or clear_between(layout, shown, level, leave, enter, -out * MapLayout.WALK_ASIDE, except)

static func door_local(layout: MapLayout, id: String, side: int) -> Vector3:
	LapSpy_rect_index.lap("rect_index:506")
	var door: Vector3 = side_normal(side) * Grid.SIZE * 0.5
	LapSpy_rect_index.lap("rect_index:507")
	if not layout.rects.sizes.has(id):
		LapSpy_rect_index.lap("rect_index:508")
		return door
	LapSpy_rect_index.lap("rect_index:509")
	var stretches: int = layout.edge_cells(id, side).size()
	LapSpy_rect_index.lap("rect_index:510")
	var along: float = ((way_stretch(layout, id, side) + 0.5) / stretches - 0.5) * Grid.SIZE
	LapSpy_rect_index.lap("rect_index:511")
	return door + (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))

static func way_stretch(layout: MapLayout, id: String, side: int) -> int:
	LapSpy_rect_index.lap("rect_index:514")
	var frame: StringName = layout.frame_of(id)
	LapSpy_rect_index.lap("rect_index:515")
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	LapSpy_rect_index.lap("rect_index:516")
	var leads_to: Array[String] = layout.room_table.leads(id, MapLayout.HORIZONTAL[side])
	LapSpy_rect_index.lap("rect_index:517")
	for k: int in range(cells.size()):
		LapSpy_rect_index.lap("rect_index:518")
		for target: String in leads_to:
			LapSpy_rect_index.lap("rect_index:519")
			if target in layout.rooms_at(frame, cells[k]):
				LapSpy_rect_index.lap("rect_index:520")
				return k
	LapSpy_rect_index.lap("rect_index:521")
	for k: int in range(cells.size()):
		LapSpy_rect_index.lap("rect_index:522")
		if (layout.rooms_at(frame, cells[k]) as Array).filter(func(room: Variant) -> bool: return str(room) != id).is_empty():
			LapSpy_rect_index.lap("rect_index:523")
			return k
	LapSpy_rect_index.lap("rect_index:524")
	return (cells.size() - 1) / 2

static func side_normal(side: int) -> Vector3:
	LapSpy_rect_index.lap("rect_index:527")
	var offset: Vector3i = Grid.OFFSETS[side]
	LapSpy_rect_index.lap("rect_index:528")
	return Vector3(float(offset.x), 0.0, -float(offset.y))

static func flat(vector: Vector3, unit: bool = true) -> Vector3:
	LapSpy_rect_index.lap("rect_index:531")
	var level := Vector3(vector.x, 0.0, vector.z)
	LapSpy_rect_index.lap("rect_index:532")
	return level.normalized() if unit else level

static func clear_between(layout: MapLayout, frame: StringName, level: int, start: Vector3, end: Vector3, aside: Vector3, except: Array[String]) -> bool:
	LapSpy_rect_index.lap("rect_index:535")
	var count: int = ceili(flat(end - start, false).length() / MapLayout.WALK_SAMPLE)
	LapSpy_rect_index.lap("rect_index:536")
	var masses: Array[Vector3i] = layout.ground.holes_in(frame)
	LapSpy_rect_index.lap("rect_index:537")
	for i: int in range(1, count):
		LapSpy_rect_index.lap("rect_index:538")
		if stands_at(layout, frame, level, start.lerp(end, float(i) / count) + aside, except, masses):
			LapSpy_rect_index.lap("rect_index:539")
			return false
	LapSpy_rect_index.lap("rect_index:540")
	return true

static func stands_at(layout: MapLayout, frame: StringName, level: int, at: Vector3, except: Array[String], masses: Array[Vector3i]) -> bool:
	LapSpy_rect_index.lap("rect_index:543")
	var cell := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), level)
	LapSpy_rect_index.lap("rect_index:544")
	var point := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
	LapSpy_rect_index.lap("rect_index:545")
	for room: Variant in layout.rooms_at(frame, cell):
		LapSpy_rect_index.lap("rect_index:546")
		if not str(room) in except and not layout.undrawn(str(room)) and layout.rect_in(str(room), frame).grow(0.0001).has_point(point):
			LapSpy_rect_index.lap("rect_index:547")
			return true
	LapSpy_rect_index.lap("rect_index:548")
	if masses.has(cell):
		LapSpy_rect_index.lap("rect_index:549")
		return true
	LapSpy_rect_index.lap("rect_index:550")
	for space: StringName in MapLayout.spaces_over(layout, frame, cell):
		LapSpy_rect_index.lap("rect_index:551")
		var record: Dictionary = layout.frames.spaces[space]
		LapSpy_rect_index.lap("rect_index:552")
		if record["display"] == "miniature":
			LapSpy_rect_index.lap("rect_index:553")
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			LapSpy_rect_index.lap("rect_index:554")
			if stands_at(layout, space, roundi(local.y / Grid.LEVEL_HEIGHT), local, except, layout.ground.holes_in(space)):
				LapSpy_rect_index.lap("rect_index:555")
				return true
		elif footprint_holds(record, at) and not str(layout.front_way(space).get("to", "")) in except:
			LapSpy_rect_index.lap("rect_index:557")
			return true
	LapSpy_rect_index.lap("rect_index:558")
	return false

static func crossing(layout: MapLayout, from: String, to: String) -> Dictionary:
	LapSpy_rect_index.lap("rect_index:561")
	var here: StringName = layout.frame_of(from)
	LapSpy_rect_index.lap("rect_index:562")
	var there: StringName = layout.frame_of(to)
	LapSpy_rect_index.lap("rect_index:563")
	if here == there:
		LapSpy_rect_index.lap("rect_index:564")
		return {}
	LapSpy_rect_index.lap("rect_index:565")
	if layout.frames.spaces.has(there) and layout.drawn_frame(layout.frames.spaces[there]["parent"]) == here:
		LapSpy_rect_index.lap("rect_index:566")
		return {"space": there, "entering": true, "main": front_step(layout, there, from, to),
			"side": entry_side(layout, there), "arrive": arrival_side(layout, from, to, there)}
	LapSpy_rect_index.lap("rect_index:568")
	if layout.frames.spaces.has(here) and layout.drawn_frame(layout.frames.spaces[here]["parent"]) == there:
		LapSpy_rect_index.lap("rect_index:569")
		return {"space": here, "entering": false, "main": front_step(layout, here, to, from),
			"side": entry_side(layout, here), "arrive": arrival_side(layout, from, to, here)}
	LapSpy_rect_index.lap("rect_index:571")
	return {"space": there if layout.frames.spaces.has(there) else here, "entering": layout.frames.spaces.has(there), "main": false,
		"side": "", "arrive": "", "jump": true}

static func arrival_side(layout: MapLayout, from: String, to: String, space: StringName) -> String:
	LapSpy_rect_index.lap("rect_index:575")
	for direction: String in MapLayout.HORIZONTAL:
		LapSpy_rect_index.lap("rect_index:576")
		if from in layout.room_table.leads(to, direction):
			LapSpy_rect_index.lap("rect_index:577")
			return direction
	LapSpy_rect_index.lap("rect_index:578")
	for direction: String in MapLayout.VERTICAL:
		LapSpy_rect_index.lap("rect_index:579")
		if from in layout.room_table.leads(to, direction):
			LapSpy_rect_index.lap("rect_index:580")
			return direction
	LapSpy_rect_index.lap("rect_index:581")
	var front: Dictionary = layout.front_way(space)
	LapSpy_rect_index.lap("rect_index:582")
	if front.is_empty():
		LapSpy_rect_index.lap("rect_index:583")
		return ""
	LapSpy_rect_index.lap("rect_index:584")
	var direction: String = str(front["dir"])
	LapSpy_rect_index.lap("rect_index:585")
	var vertical: bool = not direction.is_empty() and not direction in MapLayout.HORIZONTAL
	LapSpy_rect_index.lap("rect_index:586")
	if to == str(front["to"]):
		LapSpy_rect_index.lap("rect_index:587")
		if vertical:
			LapSpy_rect_index.lap("rect_index:588")
			return "down" if direction == "up" else "up"
		LapSpy_rect_index.lap("rect_index:589")
		return side_name(int(front["door"]))
	LapSpy_rect_index.lap("rect_index:590")
	if to == str(front["room"]):
		LapSpy_rect_index.lap("rect_index:591")
		return direction
	LapSpy_rect_index.lap("rect_index:592")
	return ""

static func entry_side(layout: MapLayout, space: StringName) -> String:
	LapSpy_rect_index.lap("rect_index:595")
	return str(layout.front_way(space).get("dir", ""))

static func pick(layout: MapLayout, active: StringName, hit: Vector3, origin: Vector3i = Vector3i.ZERO, prefer: String = "") -> String:
	LapSpy_rect_index.lap("rect_index:598")
	if not layout.frames.spaces.is_empty():
		LapSpy_rect_index.lap("rect_index:599")
		var at: Vector3 = hit + units(origin)
		LapSpy_rect_index.lap("rect_index:600")
		var column := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), 0)
		LapSpy_rect_index.lap("rect_index:601")
		var land: float = layout.ground.at(at.x, at.z) if active == MapLayout.WORLD else 0.0
		LapSpy_rect_index.lap("rect_index:602")
		var under := Vector3i(column.x, column.y, roundi((at.y - land) / Grid.LEVEL_HEIGHT))
		LapSpy_rect_index.lap("rect_index:603")
		if not layout.land.elevation.is_empty():
			LapSpy_rect_index.lap("rect_index:604")
			under = raised_cell(layout, active, under, at.y)
		LapSpy_rect_index.lap("rect_index:605")
		var found: String = pick_in_spaces(layout, spaces_at(layout, active, under, at), at, prefer)
		LapSpy_rect_index.lap("rect_index:606")
		if not found.is_empty():
			LapSpy_rect_index.lap("rect_index:607")
			return found
	LapSpy_rect_index.lap("rect_index:608")
	var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + origin.x, floori(-hit.z / Grid.SIZE + 0.5) + origin.y, 0)
	LapSpy_rect_index.lap("rect_index:609")
	var ground: float = layout.ground.at_local(Vector2(hit.x, hit.z), origin) if active == MapLayout.WORLD else 0.0
	LapSpy_rect_index.lap("rect_index:610")
	cell.z = roundi((hit.y - ground) / Grid.LEVEL_HEIGHT) + origin.z
	LapSpy_rect_index.lap("rect_index:611")
	if layout.has_land() and layout.room_table.has(prefer) and layout.frame_of(prefer) == active:
		LapSpy_rect_index.lap("rect_index:612")
		cell.z = layout.cell_of(prefer).z
	elif not layout.land.elevation.is_empty() or layout.has_land():
		LapSpy_rect_index.lap("rect_index:614")
		cell = raised_cell(layout, active, cell, hit.y + origin.z * Grid.LEVEL_HEIGHT, "" if layout.has_land() else prefer)
	LapSpy_rect_index.lap("rect_index:615")
	var point := Vector2(hit.x / Grid.SIZE + origin.x, -hit.z / Grid.SIZE + origin.y)
	LapSpy_rect_index.lap("rect_index:616")
	var column: Vector3i = cell_at(point, cell.z)
	LapSpy_rect_index.lap("rect_index:617")
	if column.x != cell.x or column.y != cell.y:
		LapSpy_rect_index.lap("rect_index:618")
		point = Vector2(cell.x, cell.y)
	LapSpy_rect_index.lap("rect_index:619")
	return pick_room(layout, point, active, cell.z, prefer)

static func spaces_at(layout: MapLayout, frame: StringName, cell: Vector3i, at: Vector3) -> Array[StringName]:
	LapSpy_rect_index.lap("rect_index:622")
	var found: Array[StringName] = MapLayout.spaces_over(layout, frame, cell)
	LapSpy_rect_index.lap("rect_index:623")
	for space: StringName in spaces_in(layout, frame):
		LapSpy_rect_index.lap("rect_index:624")
		if not found.has(space) and layout.frames.spaces.has(space) and layout.frames.spaces[space]["display"] != "hidden" \
				and footprint_holds(layout.frames.spaces[space], at):
			LapSpy_rect_index.lap("rect_index:626")
			found.append(space)
	LapSpy_rect_index.lap("rect_index:627")
	return found

static func pick_in_spaces(layout: MapLayout, spaces: Array[StringName], at: Vector3, prefer: String) -> String:
	LapSpy_rect_index.lap("rect_index:630")
	for space: StringName in spaces:
		LapSpy_rect_index.lap("rect_index:631")
		var record: Dictionary = layout.frames.spaces[space]
		LapSpy_rect_index.lap("rect_index:632")
		if record["display"] == "miniature":
			LapSpy_rect_index.lap("rect_index:633")
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			LapSpy_rect_index.lap("rect_index:634")
			var cell := Vector3i(floori(local.x / Grid.SIZE + 0.5), floori(-local.z / Grid.SIZE + 0.5),
				roundi(local.y / Grid.LEVEL_HEIGHT))
			LapSpy_rect_index.lap("rect_index:636")
			var nested: String = pick_in_spaces(layout, MapLayout.spaces_over(layout, space, cell), local, prefer)
			LapSpy_rect_index.lap("rect_index:637")
			if not nested.is_empty():
				LapSpy_rect_index.lap("rect_index:638")
				return nested
			LapSpy_rect_index.lap("rect_index:639")
			var point := Vector2(local.x / Grid.SIZE, -local.z / Grid.SIZE)
			LapSpy_rect_index.lap("rect_index:640")
			if cell_at(point, cell.z) != cell:
				LapSpy_rect_index.lap("rect_index:641")
				point = Vector2(cell.x, cell.y)
			LapSpy_rect_index.lap("rect_index:642")
			var drawn: String = pick_room(layout, point, space, cell.z, prefer)
			LapSpy_rect_index.lap("rect_index:643")
			if not drawn.is_empty():
				LapSpy_rect_index.lap("rect_index:644")
				return drawn
		LapSpy_rect_index.lap("rect_index:645")
		if footprint_holds(record, at):
			LapSpy_rect_index.lap("rect_index:646")
			return str(layout.front_way(space).get("to", ""))
	LapSpy_rect_index.lap("rect_index:647")
	return ""

static func delving(record: Dictionary) -> bool:
	LapSpy_rect_index.lap("rect_index:650")
	var skies: Dictionary = (record.get("found", {}) as Dictionary).get("skies", {})
	LapSpy_rect_index.lap("rect_index:651")
	var rock: int = int(skies.get("underground", 0))
	LapSpy_rect_index.lap("rect_index:652")
	var total: int = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
	LapSpy_rect_index.lap("rect_index:653")
	if total > 0:
		LapSpy_rect_index.lap("rect_index:654")
		return rock * 2 > total
	LapSpy_rect_index.lap("rect_index:655")
	return str(record.get("kind", "")) in ["cave", "mine"]

static func footprint_holds(record: Dictionary, at: Vector3) -> bool:
	LapSpy_rect_index.lap("rect_index:658")
	var centre: Vector3 = record.get("footprint_centre", Vector3.INF)
	LapSpy_rect_index.lap("rect_index:659")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
	LapSpy_rect_index.lap("rect_index:660")
	if not (absf(at.x - centre.x) <= size.x * 0.5 and absf(at.z - centre.z) <= size.y * 0.5 \
			and absf(at.y - centre.y) < Grid.LEVEL_HEIGHT * 0.5):
		LapSpy_rect_index.lap("rect_index:662")
		return false
	LapSpy_rect_index.lap("rect_index:663")
	if not record.has("cells"):
		LapSpy_rect_index.lap("rect_index:664")
		return true
	LapSpy_rect_index.lap("rect_index:665")
	var column := Vector2i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5))
	LapSpy_rect_index.lap("rect_index:666")
	for cell: Vector3i in record["cells"]:
		LapSpy_rect_index.lap("rect_index:667")
		if cell.x == column.x and cell.y == column.y:
			LapSpy_rect_index.lap("rect_index:668")
			return true
	LapSpy_rect_index.lap("rect_index:669")
	return false

static func spaces_in(layout: MapLayout, frame: StringName) -> Array[StringName]:
	LapSpy_rect_index.lap("rect_index:672")
	var found: Array[StringName] = []
	LapSpy_rect_index.lap("rect_index:673")
	found.assign(layout.frames.children.get(frame, []))
	LapSpy_rect_index.lap("rect_index:674")
	return found

static func level_of(layout: MapLayout, id: String) -> int:
	LapSpy_rect_index.lap("rect_index:677")
	var frame: StringName = layout.frame_of(id)
	LapSpy_rect_index.lap("rect_index:678")
	if frame == MapLayout.WORLD:
		LapSpy_rect_index.lap("rect_index:679")
		return layout.cell_of(id).z
	LapSpy_rect_index.lap("rect_index:680")
	var from: String = str(layout.front_way(frame).get("room", ""))
	LapSpy_rect_index.lap("rect_index:681")
	return level_of(layout, from) if not from.is_empty() else layout.cell_of(id).z

static func side_name(side: int) -> String:
	LapSpy_rect_index.lap("rect_index:684")
	return MapLayout.HORIZONTAL[side] if side >= 0 and side < 4 else ""

static func raised_cell(layout: MapLayout, frame: StringName, cell: Vector3i, height: float, prefer: String = "") -> Vector3i:
	LapSpy_rect_index.lap("rect_index:687")
	if not prefer.is_empty() and layout.room_table.has(prefer):
		LapSpy_rect_index.lap("rect_index:688")
		return Vector3i(cell.x, cell.y, roundi((height - layout.ground.room_floor(prefer)) / Grid.LEVEL_HEIGHT))
	LapSpy_rect_index.lap("rect_index:689")
	var best: Vector3i = cell
	LapSpy_rect_index.lap("rect_index:690")
	var nearest: float = INF
	LapSpy_rect_index.lap("rect_index:691")
	for level: int in [cell.z, cell.z - 1, cell.z + 1]:
		LapSpy_rect_index.lap("rect_index:692")
		var at := Vector3i(cell.x, cell.y, level)
		LapSpy_rect_index.lap("rect_index:693")
		for room: String in layout.rooms_at(frame, at):
			LapSpy_rect_index.lap("rect_index:694")
			var off: float = absf(height - (level * Grid.LEVEL_HEIGHT + layout.ground.room_floor(room)))
			LapSpy_rect_index.lap("rect_index:695")
			if off < nearest and off < Grid.LEVEL_HEIGHT * 0.5:
				LapSpy_rect_index.lap("rect_index:696")
				nearest = off
				LapSpy_rect_index.lap("rect_index:697")
				best = at
	LapSpy_rect_index.lap("rect_index:698")
	return best
