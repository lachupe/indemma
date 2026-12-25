class_name RectIndex
extends RefCounted


static func authored_rect(layout: MapLayout, id: String) -> Rect2:
	if not layout.rects.authored.has(id):
		return layout.rect_of(id)
	var authored: Dictionary = layout.rects.authored[id]
	var cell: Vector3i = authored["cell"]
	var centre: Vector2 = authored["centre"] if authored["centre"] is Vector2 else Vector2(cell.x, cell.y)
	var size: Vector2 = authored["size"] if authored["size"] is Vector2 else Vector2.ONE
	return Rect2(centre - size * 0.5, size)

static func authored_cell(layout: MapLayout, id: String) -> Vector3i:
	if layout.rects.authored.has(id):
		return layout.rects.authored[id]["cell"]
	return layout.cell_of(id)

static func authored_centre(layout: MapLayout, id: String) -> Vector2:
	return authored_rect(layout, id).get_center() if layout.rects.authored.has(id) else layout.centre_of(id)

static func authored_dims(layout: MapLayout, id: String) -> Vector2:
	return authored_rect(layout, id).size if layout.rects.authored.has(id) else layout.dims_of(id)

static func authored_storey(layout: MapLayout, id: String) -> int:
	return authored_cell(layout, id).z

static func authored_size(layout: MapLayout, id: String) -> Vector2i:
	var size: Vector2 = authored_dims(layout, id)
	return Vector2i(maxi(1, ceili(size.x - MapLayout.RECT_EPSILON)), maxi(1, ceili(size.y - MapLayout.RECT_EPSILON)))

static func authored_cells_under(layout: MapLayout, id: String) -> Array[Vector3i]:
	return rect_cells(authored_rect(layout, id), authored_cell(layout, id).z)

static func authored_placement(layout: MapLayout, id: String) -> Transform3D:
	var rect: Rect2 = authored_rect(layout, id)
	var cell: Vector3i = authored_cell(layout, id)
	var middle: Vector2 = rect.get_center()
	var basis: Basis = Basis.IDENTITY if rect.size.is_equal_approx(Vector2.ONE) else Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y))
	return Transform3D(basis, Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -middle.y * Grid.SIZE)
		+ Vector3.UP * layout.ground.entrance_lift(id))

static func stands_inside(layout: MapLayout, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var space: StringName = layout.space_of(str(pair[0]))
		var steps: int = 0
		while space != MapLayout.WORLD and layout.frames.spaces.has(space) and layout.miniature_space(space) and steps < 16:
			var record: Dictionary = layout.frames.spaces[space]
			if bool(record.get("inside", false)) and str(layout.front_way(space).get("room", "")) == str(pair[1]):
				return true
			space = record["parent"]
			steps += 1
	return false

static func stands_over(layout: MapLayout, a: String, b: String) -> bool:
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and not layout.ground.same_band(a, b) \
		and rects_overlap(layout.rect_of(a), layout.rect_of(b))

static func centre_cell(centre: Vector2, storey: int) -> Vector3i:
	return Vector3i(ceili(centre.x - 0.5 - MapLayout.RECT_EPSILON), ceili(centre.y - 0.5 - MapLayout.RECT_EPSILON), storey)

static func rects_overlap(a: Rect2, b: Rect2) -> bool:
	return minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x) > MapLayout.RECT_EPSILON \
		and minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y) > MapLayout.RECT_EPSILON

static func cell_rect(cell: Vector3i) -> Rect2:
	return Rect2(cell.x - 0.5, cell.y - 0.5, 1.0, 1.0)

static func cell_at(point: Vector2, storey: int) -> Vector3i:
	return Vector3i(floori(point.x + 0.5), floori(point.y + 0.5), storey)

static func rect_cells(rect: Rect2, storey: int) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for y: int in range(floori(rect.position.y + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.y + 0.5 - MapLayout.RECT_EPSILON)):
		for x: int in range(floori(rect.position.x + 0.5 + MapLayout.RECT_EPSILON), ceili(rect.end.x + 0.5 - MapLayout.RECT_EPSILON)):
			cells.append(Vector3i(x, y, storey))
	if cells.is_empty():
		cells.append(cell_at(rect.get_center(), storey))
	return cells

static func side_strip(rect: Rect2, side: int) -> Rect2:
	match side:
		0:
			return Rect2(rect.position.x - MapLayout.BESIDE_GAP, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
		1:
			return Rect2(rect.position.x, rect.end.y, rect.size.x, MapLayout.BESIDE_GAP)
		2:
			return Rect2(rect.end.x, rect.position.y, MapLayout.BESIDE_GAP, rect.size.y)
	return Rect2(rect.position.x, rect.position.y - MapLayout.BESIDE_GAP, rect.size.x, MapLayout.BESIDE_GAP)

static func reach_strip(rect: Rect2, side: int, depth: float, low_extra: float = 0.0, high_extra: float = 0.0) -> Rect2:
	match side:
		0:
			return Rect2(rect.position.x - depth, rect.position.y - low_extra, depth, rect.size.y + low_extra + high_extra)
		1:
			return Rect2(rect.position.x - low_extra, rect.end.y, rect.size.x + low_extra + high_extra, depth)
		2:
			return Rect2(rect.end.x, rect.position.y - low_extra, depth, rect.size.y + low_extra + high_extra)
	return Rect2(rect.position.x - low_extra, rect.position.y - depth, rect.size.x + low_extra + high_extra, depth)

static func overlap_along(rect: Rect2, other: Rect2, side: int) -> Vector2:
	if side % 2 == 0:
		return Vector2(maxf(rect.position.y, other.position.y), minf(rect.end.y, other.end.y))
	return Vector2(maxf(rect.position.x, other.position.x), minf(rect.end.x, other.end.x))

static func side_line(rect: Rect2, side: int) -> float:
	match side:
		0:
			return rect.position.x
		1:
			return rect.end.y
		2:
			return rect.end.x
	return rect.position.y

static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

static func stretch_between(rect: Rect2, other: Rect2, side: int) -> Vector2:
	if absf(side_line(rect, side) - side_line(other, (side + 2) % 4)) > MapLayout.RECT_EPSILON:
		return Vector2.ZERO
	var shared := overlap_along(rect, other, side)
	return shared if shared.y - shared.x > MapLayout.RECT_EPSILON else Vector2.ZERO

static func edge_stretch(layout: MapLayout, id: String, side: int, other: String = "") -> Vector2:
	var rect := layout.rect_of(id)
	var whole := side_span(rect, side)
	if not layout.room_table.has(other) or layout.frame_of(other) != layout.frame_of(id) or layout.storey_of(other) != layout.storey_of(id):
		return whole
	var across := layout.rect_of(other)
	var shared := stretch_between(rect, across, side)
	if shared != Vector2.ZERO:
		return whole if shared.distance_to(whole) <= MapLayout.RECT_EPSILON else shared
	if absf(side_line(rect, side) - side_line(across, (side + 2) % 4)) > MapLayout.RECT_EPSILON and layout.scale_of(other) < layout.scale_of(id):
		return side_span(across, side)
	return whole

static func stretch_middle(rect: Rect2, side: int, stretch: Vector2) -> Vector3:
	var line := side_line(rect, side) * Grid.SIZE
	var along := (stretch.x + stretch.y) * 0.5 * Grid.SIZE
	return Vector3(line, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, -line)

static func room_units(layout: MapLayout, id: String) -> Vector2:
	return layout.dims_of(id) / layout.scale_of(id)

static func stands_across(rect: Rect2, other: Rect2, side: int) -> bool:
	if not other.intersects(side_strip(rect, side)):
		return false
	var along: Vector2 = overlap_along(rect, other, side)
	var shorter: float = minf(rect.size.y, other.size.y) if side % 2 == 0 else minf(rect.size.x, other.size.x)
	return along.y - along.x >= minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5) - 0.0001

static func overlap(layout: MapLayout, id: String, other: String, side: int) -> Vector2:
	return overlap_along(layout.rect_of(id), layout.rect_of(other), side)

static func across(layout: MapLayout, id: String, side: int) -> String:
	var targets_there: Array[String] = layout.room_table.leads(id, side_name(side))
	if targets_there.is_empty():
		return ""
	var next: Array = layout.beside(id, side)
	for target: String in targets_there:
		if target in next:
			return target
	return ""

static func near_point(layout: MapLayout, point: Vector2, radius: float, frame: StringName, storey: int) -> Array[String]:
	var found: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	var index: Dictionary = layout.index_of(frame)
	if index.is_empty():
		return found
	var middle: Vector3i = cell_at(point, storey)
	var box := Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var rings: int = ceili(radius + 0.5)
	for ring: int in range(rings + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var cell: Vector3i = middle + Vector3i(x, y, 0)
				if not index.has(cell):
					continue
				for room: String in index[cell]:
					if not seen.has(room) and layout.rect_of(room).intersects(box):
						seen[room] = true
						found.append(room)
	return found

static func pick_room(layout: MapLayout, point: Vector2, frame: StringName, storey: int, prefer: String = "") -> String:
	var first: String = ""
	for room: String in layout.index_of(frame).get(cell_at(point, storey), MapLayout.NOBODY):
		if not layout.rect_in(room, frame).grow(0.0001).has_point(point):
			continue
		if room == prefer:
			return prefer
		if first.is_empty():
			first = room
	return first

static func touching(layout: MapLayout, a: String, b: String) -> bool:
	if a == b or layout.frame_of(a) != layout.frame_of(b) or layout.storey_of(a) != layout.storey_of(b) or not layout.ground.same_band(a, b):
		return false
	for side: int in range(4):
		if b in layout.beside(a, side):
			return true
	return false

static func overlaps(layout: MapLayout, a: String, b: String) -> bool:
	return a != b and layout.frame_of(a) == layout.frame_of(b) and layout.storey_of(a) == layout.storey_of(b) and rects_overlap(layout.rect_of(a), layout.rect_of(b)) \
		and same_band(layout.ground.raise_of(a), layout.ground.raise_of(b)) and layout.ground.same_band(a, b)

static func same_band(a: float, b: float) -> bool:
	return absf(a - b) < Grid.LEVEL_HEIGHT * 0.5

static func valid_dims(size: Vector2) -> bool:
	return size.x >= MapLayout.ROOM_SIZE_MIN - 0.0001 and size.y >= MapLayout.ROOM_SIZE_MIN - 0.0001 \
		and size.x <= MapLayout.ROOM_SIZE_MAX + 0.0001 and size.y <= MapLayout.ROOM_SIZE_MAX + 0.0001

static func enter(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	for cell: Vector3i in under:
		var there: Array = cells.get(cell, MapLayout.NOBODY)
		if there.has(id):
			continue
		var more: Array = there.duplicate()
		more.append(id)
		cells[cell] = more

static func leave(cells: Dictionary, id: String, under: Array[Vector3i]) -> void:
	for cell: Vector3i in under:
		if not cells.has(cell) or not (cells[cell] as Array).has(id):
			continue
		var left: Array = []
		for room: Variant in cells[cell]:
			if str(room) != id:
				left.append(room)
		if left.is_empty():
			cells.erase(cell)
		else:
			cells[cell] = left

static func footprint_transform(layout: MapLayout, frame: StringName) -> Transform3D:
	var record: Dictionary = layout.frames.spaces.get(frame, {})
	return record.get("placement", Transform3D.IDENTITY)

static func room_transform(layout: MapLayout, id: String, active: StringName = MapLayout.WORLD, origin: Vector3i = Vector3i.ZERO) -> Transform3D:
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	if frame == active:
		var step: Vector3i = cell - origin
		return Transform3D(size_basis(layout, id),
			Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE) + size_offset(layout, id))
	var between: Transform3D = frame_in(layout, frame, active)
	return Transform3D(Basis.IDENTITY, -units(origin)) * between * Transform3D(size_basis(layout, id), units(cell) + size_offset(layout, id) + Vector3.UP * layout.ground.open_lift(id))

static func cell_origin(layout: MapLayout, id: String, cell: Vector3i, active: StringName = MapLayout.WORLD,
		origin: Vector3i = Vector3i.ZERO) -> Vector3:
	var frame: StringName = layout.frame_of(id)
	if frame == active:
		var step: Vector3i = cell - origin
		return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id), -step.y * Grid.SIZE)
	var between: Transform3D = frame_in(layout, frame, active)
	return (Transform3D(Basis.IDENTITY, -units(origin)) * between) * (units(cell) + Vector3.UP * layout.ground.open_lift(id))

static func frame_in(layout: MapLayout, frame: StringName, outer: StringName) -> Transform3D:
	var placed := Transform3D.IDENTITY
	var up: StringName = frame
	var steps: int = 0
	while up != outer and layout.frames.spaces.has(up) and steps < 64:
		placed = (layout.frames.spaces[up]["transform"] as Transform3D) * placed
		up = layout.frames.spaces[up]["parent"]
		steps += 1
	if up == outer:
		return placed
	return layout.chain_of(outer).affine_inverse() * layout.chain_of(frame)

static func units(cell: Vector3i) -> Vector3:
	return Vector3(cell.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT, -cell.y * Grid.SIZE)

static func side_toward(layout: MapLayout, a: String, b: String, lists: Array = []) -> int:
	if a == b or not layout.room_table.has(a) or not layout.room_table.has(b) or layout.frame_of(a) != layout.frame_of(b):
		return -1
	var known: bool = lists.size() == 4
	for side: int in range(4):
		if b in (lists[side] as Array if known else layout.beside(a, side)):
			return side
	return -1

static func way_crossing(layout: MapLayout, a: String, b: String, lists: Array = []) -> Vector2:
	var side: int = side_toward(layout, a, b, lists)
	if side < 0:
		return MapLayout.NO_CROSSING
	var rect: Rect2 = layout.rect_of(a)
	var other: Rect2 = layout.rect_of(b)
	var shared: Vector2 = overlap_along(rect, other, side)
	var line: float
	match side:
		0:
			line = (rect.position.x + other.end.x) * 0.5
		1:
			line = (rect.end.y + other.position.y) * 0.5
		2:
			line = (rect.end.x + other.position.x) * 0.5
		_:
			line = (rect.position.y + other.end.y) * 0.5
	var along: float = (shared.x + shared.y) * 0.5 + crossing_shift(layout, a, b, side, line, shared)
	return Vector2(line, along) if side % 2 == 0 else Vector2(along, line)

static func crossing_shift(layout: MapLayout, a: String, b: String, side: int, line: float, shared: Vector2) -> float:
	if not MapLayout.unit_room(layout, a) or not MapLayout.unit_room(layout, b) or layout.built_or_dug(a) or layout.built_or_dug(b):
		return 0.0
	if layout.frames.fronts_from.has(a) or layout.frames.fronts_from.has(b) or layout.doors.has_side_doors(a) or layout.doors.has_side_doors(b):
		return 0.0
	for pair: Array in [[a, side], [b, (side + 2) % 4]]:
		if int(layout.framed_sides.get(str(pair[0]), 0)) & (1 << int(pair[1])) != 0:
			return 0.0
		var entry: Dictionary = layout.room_table.exit_of(str(pair[0]), MapLayout.HORIZONTAL[int(pair[1])])
		if "DOOR" in (entry.get("flags", []) as Array):
			return 0.0
	var reach: float = minf(MapLayout.CROSSING_SHIFT, ((shared.y - shared.x) * Grid.SIZE - MapLayout.CROSSING_ROOM) * 0.5)
	if reach <= 0.0:
		return 0.0
	var middle: float = (shared.x + shared.y) * 0.5
	var column: int = roundi(line + 0.5) if side % 2 == 0 else roundi(middle)
	var row: int = roundi(middle) if side % 2 == 0 else roundi(line + 0.5)
	return (line_hash(side % 2, column, row, layout.storey_of(a)) * 2.0 - 1.0) * reach / Grid.SIZE

static func line_hash(kind: int, column: int, row: int, storey: int) -> float:
	var h: int = (kind * 0x2545F491) ^ (column * 0x9E3779B1) ^ (row * 0x85EBCA77) ^ (storey * 0xC2B2AE3D)
	h &= 0xFFFFFFFF
	for mixing: int in range(3):
		h ^= h >> 16
		h = (h * 0x045D9F3B) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0xFFFFFF)

static func crossing_width(layout: MapLayout, a: String, b: String, lists: Array = []) -> float:
	var side: int = side_toward(layout, a, b, lists)
	if side < 0:
		return 0.0
	var shared: Vector2 = overlap(layout, a, b, side)
	return maxf(0.0, shared.y - shared.x)

static func way_cell(layout: MapLayout, id: String, side: int, targets: Array) -> int:
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	var frame: StringName = layout.frame_of(id)
	for k: int in range(cells.size()):
		for target: Variant in targets:
			if str(target) in layout.rooms_at(frame, cells[k]):
				return k
	var drawn: Array[Vector3] = []
	for target: Variant in targets:
		if layout.room_table.has(str(target)) and layout.frame_of(str(target)) != frame:
			drawn.append(room_transform(layout, str(target), MapLayout.WORLD).origin)
	if not drawn.is_empty():
		var room: Transform3D = room_transform(layout, id, MapLayout.WORLD)
		var best: int = -1
		var nearest: float = INF
		for k: int in range(cells.size()):
			var along: float = ((k + 0.5) / cells.size() - 0.5) * Grid.SIZE
			var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
			var local: Vector3 = normal * Grid.SIZE * 0.5 \
				+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
			var point: Vector3 = room * local
			for at: Vector3 in drawn:
				var distance: float = Vector2(point.x - at.x, point.z - at.z).length()
				if distance < nearest:
					nearest = distance
					best = k
		if best >= 0:
			return best
	for k: int in range(cells.size()):
		var nobody: bool = true
		for room_there: Variant in layout.rooms_at(frame, cells[k]):
			nobody = nobody and str(room_there) == id
		if nobody:
			return k
	return (cells.size() - 1) / 2

static func size_offset(layout: MapLayout, id: String) -> Vector3:
	if not layout.rects.centres.has(id):
		return Vector3.ZERO
	var cell: Vector3i = layout.cell_of(id)
	var centre: Vector2 = layout.rects.centres[id]
	return Vector3((centre.x - cell.x) * Grid.SIZE, 0.0, -(centre.y - cell.y) * Grid.SIZE)

static func shape_back(stretch: Vector2, scale: float = 1.0, relief: float = 1.0) -> Basis:
	if relief < 1.0:
		stretch *= relief
	if stretch.is_equal_approx(Vector2.ONE) and is_equal_approx(scale, 1.0):
		return Basis.IDENTITY
	return Basis.from_scale(Vector3(scale / stretch.x, scale, scale / stretch.y))

static func shape_back_of(layout: MapLayout, id: String) -> Basis:
	return shape_back(layout.dims_of(id), clampf(layout.scale_of(id), 0.01, 1.0), layout.ground.relief_scale(id))

static func size_basis(layout: MapLayout, id: String) -> Basis:
	var size: Vector2 = layout.dims_of(id) * layout.ground.relief_scale(id)
	return Basis.IDENTITY if size == Vector2.ONE else Basis.from_scale(Vector3(size.x, 1.0, size.y))

static func above(layout: MapLayout, id: String) -> Array:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		return layout.room_table.rooms_at(layout.room_table.coordinate(id) + Vector3i(0, 0, 1))
	if layout.rects.realised.has(id):
		return stacked_on(layout, id, 1)
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, 1))

static func below(layout: MapLayout, id: String) -> Array:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		return layout.room_table.rooms_at(layout.room_table.coordinate(id) - Vector3i(0, 0, 1))
	if layout.rects.realised.has(id):
		return stacked_on(layout, id, -1)
	return layout.rooms_at(layout.frame_of(id), layout.cell_of(id) - Vector3i(0, 0, 1))

static func stacked_on(layout: MapLayout, id: String, step: int) -> Array:
	var found: Array = []
	var space: StringName = layout.space_of(id)
	var storey: int = int(layout.lifted.subs.get(id, 0)) + step
	for other: String in layout.taken_by(layout.rect_of(id), layout.frame_of(id), layout.storey_of(id), [id]):
		if layout.space_of(other) == space and int(layout.lifted.subs.get(other, 0)) == storey:
			found.append(other)
	return found

static func near(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	if not BuildClock.on:
		return _near_body(layout, id, radius, limit)
	var clock_at: int = BuildClock.enter()
	var result: Array[String] = _near_body(layout, id, radius, limit)
	BuildClock.leave(&"RectIndex.near", clock_at)
	return result

static func _near_body(layout: MapLayout, id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	var result: Array[String] = [id]
	for candidate: String in near_point(layout, layout.centre_of(id), radius, layout.frame_of(id), layout.storey_of(id)):
		if result.size() >= limit:
			break
		if candidate != id and not layout.deathtrap(candidate):
			result.append(candidate)
	return result

static func joined(layout: MapLayout, a: String, b: String) -> bool:
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		if b in layout.room_table.leads(a, direction) or a in layout.room_table.leads(b, direction):
			return true
	return false

static func adjacent(layout: MapLayout, from: String, to: String, side: int) -> bool:
	if layout.frame_of(from) != layout.frame_of(to):
		return false
	if to in layout.beside(from, side):
		return true
	if stair_across(layout, from, to, side):
		return true
	if layout.space_of(from) == layout.space_of(to):
		return false
	if main_door(layout, from, to):
		return true
	if (layout.in_open_space(from) or layout.in_open_space(to)) and authored_cell(layout, to) - authored_cell(layout, from) == Grid.OFFSETS[side]:
		return true
	return drawn_across(layout, from, to, side)

static func stair_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	if side < 0 or side > 3:
		return false
	var frame: StringName = layout.frame_of(from)
	if frame == MapLayout.WORLD or layout.frame_of(to) != frame or layout.realised(from) or layout.realised(to):
		return false
	if absi(layout.storey_of(to) - layout.storey_of(from)) != 1:
		return false
	return stands_across(layout.rect_of(from), layout.rect_of(to), side)

static func main_door(layout: MapLayout, from: String, to: String) -> bool:
	for id: StringName in [layout.space_of(to), layout.space_of(from)]:
		if front_step(layout, id, from, to) or front_step(layout, id, to, from):
			return true
	return false

static func front_step(layout: MapLayout, space: StringName, from: String, to: String) -> bool:
	var front: Dictionary = layout.front_way(space)
	return not front.is_empty() and from == str(front["room"]) and to == str(front["to"])

static func drawn_across(layout: MapLayout, from: String, to: String, side: int) -> bool:
	var shown: StringName = layout.frame_of(from)
	var here: Transform3D = room_transform(layout, from, shown)
	var there: Transform3D = room_transform(layout, to, shown)
	var arrive: int = (side + 2) % 4
	var leave: Vector3 = here * door_local(layout, from, side)
	var enter: Vector3 = there * door_local(layout, to, arrive)
	if absf(enter.y - leave.y) > MapLayout.WALK_RISE:
		return false
	var out: Vector3 = flat(here.basis * side_normal(side))
	if flat(there.basis * side_normal(arrive)).dot(-out) < MapLayout.WALK_FACING:
		return false
	var gap: Vector3 = flat(enter - leave, false)
	if gap.length() > MapLayout.WALK_REACH + 0.01:
		return false
	var on_floor: Vector3 = here.affine_inverse() * enter
	var within: bool = absf(on_floor.x) <= Grid.SIZE * 0.5 + 0.01 and absf(on_floor.z) <= Grid.SIZE * 0.5 + 0.01
	if gap.dot(out) < -0.01 and not within:
		return false
	var level: int = layout.cell_of(from).z
	var except: Array[String] = [from, to]
	return clear_between(layout, shown, level, leave, enter, out * MapLayout.WALK_ASIDE, except) \
		or clear_between(layout, shown, level, leave, enter, -out * MapLayout.WALK_ASIDE, except)

static func door_local(layout: MapLayout, id: String, side: int) -> Vector3:
	var door: Vector3 = side_normal(side) * Grid.SIZE * 0.5
	if not layout.rects.sizes.has(id):
		return door
	var stretches: int = layout.edge_cells(id, side).size()
	var along: float = ((way_stretch(layout, id, side) + 0.5) / stretches - 0.5) * Grid.SIZE
	return door + (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))

static func way_stretch(layout: MapLayout, id: String, side: int) -> int:
	var frame: StringName = layout.frame_of(id)
	var cells: Array[Vector3i] = layout.edge_cells(id, side)
	var leads_to: Array[String] = layout.room_table.leads(id, MapLayout.HORIZONTAL[side])
	for k: int in range(cells.size()):
		for target: String in leads_to:
			if target in layout.rooms_at(frame, cells[k]):
				return k
	for k: int in range(cells.size()):
		if (layout.rooms_at(frame, cells[k]) as Array).filter(func(room: Variant) -> bool: return str(room) != id).is_empty():
			return k
	return (cells.size() - 1) / 2

static func side_normal(side: int) -> Vector3:
	var offset: Vector3i = Grid.OFFSETS[side]
	return Vector3(float(offset.x), 0.0, -float(offset.y))

static func flat(vector: Vector3, unit: bool = true) -> Vector3:
	var level := Vector3(vector.x, 0.0, vector.z)
	return level.normalized() if unit else level

static func clear_between(layout: MapLayout, frame: StringName, level: int, start: Vector3, end: Vector3, aside: Vector3, except: Array[String]) -> bool:
	var count: int = ceili(flat(end - start, false).length() / MapLayout.WALK_SAMPLE)
	var masses: Array[Vector3i] = layout.ground.holes_in(frame)
	for i: int in range(1, count):
		if stands_at(layout, frame, level, start.lerp(end, float(i) / count) + aside, except, masses):
			return false
	return true

static func stands_at(layout: MapLayout, frame: StringName, level: int, at: Vector3, except: Array[String], masses: Array[Vector3i]) -> bool:
	var cell := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), level)
	var point := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
	for room: Variant in layout.rooms_at(frame, cell):
		if not str(room) in except and not layout.deathtrap(str(room)) and layout.rect_in(str(room), frame).grow(0.0001).has_point(point):
			return true
	if masses.has(cell):
		return true
	for space: StringName in MapLayout.spaces_over(layout, frame, cell):
		var record: Dictionary = layout.frames.spaces[space]
		if record["display"] == "miniature":
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			if stands_at(layout, space, roundi(local.y / Grid.LEVEL_HEIGHT), local, except, layout.ground.holes_in(space)):
				return true
		elif footprint_holds(record, at) and not str(layout.front_way(space).get("to", "")) in except:
			return true
	return false

static func crossing(layout: MapLayout, from: String, to: String) -> Dictionary:
	var here: StringName = layout.frame_of(from)
	var there: StringName = layout.frame_of(to)
	if here == there:
		return {}
	if layout.frames.spaces.has(there) and layout.drawn_frame(layout.frames.spaces[there]["parent"]) == here:
		return {"space": there, "entering": true, "main": front_step(layout, there, from, to),
			"side": entry_side(layout, there), "arrive": arrival_side(layout, from, to, there)}
	if layout.frames.spaces.has(here) and layout.drawn_frame(layout.frames.spaces[here]["parent"]) == there:
		return {"space": here, "entering": false, "main": front_step(layout, here, to, from),
			"side": entry_side(layout, here), "arrive": arrival_side(layout, from, to, here)}
	return {"space": there if layout.frames.spaces.has(there) else here, "entering": layout.frames.spaces.has(there), "main": false,
		"side": "", "arrive": "", "jump": true}

static func arrival_side(layout: MapLayout, from: String, to: String, space: StringName) -> String:
	for direction: String in MapLayout.HORIZONTAL:
		if from in layout.room_table.leads(to, direction):
			return direction
	for direction: String in MapLayout.VERTICAL:
		if from in layout.room_table.leads(to, direction):
			return direction
	var front: Dictionary = layout.front_way(space)
	if front.is_empty():
		return ""
	var direction: String = str(front["dir"])
	var vertical: bool = not direction.is_empty() and not direction in MapLayout.HORIZONTAL
	if to == str(front["to"]):
		if vertical:
			return "down" if direction == "up" else "up"
		return side_name(int(front["door"]))
	if to == str(front["room"]):
		return direction
	return ""

static func entry_side(layout: MapLayout, space: StringName) -> String:
	return str(layout.front_way(space).get("dir", ""))

static func pick(layout: MapLayout, active: StringName, hit: Vector3, origin: Vector3i = Vector3i.ZERO, prefer: String = "") -> String:
	if not layout.frames.spaces.is_empty():
		var at: Vector3 = hit + units(origin)
		var column := Vector3i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5), 0)
		var land: float = layout.ground.at(at.x, at.z) if active == MapLayout.WORLD else 0.0
		var under := Vector3i(column.x, column.y, roundi((at.y - land) / Grid.LEVEL_HEIGHT))
		if not layout.land.elevation.is_empty():
			under = raised_cell(layout, active, under, at.y)
		var found: String = pick_in_spaces(layout, spaces_at(layout, active, under, at), at, prefer)
		if not found.is_empty():
			return found
	var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + origin.x, floori(-hit.z / Grid.SIZE + 0.5) + origin.y, 0)
	var ground: float = layout.ground.at_local(Vector2(hit.x, hit.z), origin) if active == MapLayout.WORLD else 0.0
	cell.z = roundi((hit.y - ground) / Grid.LEVEL_HEIGHT) + origin.z
	if layout.has_land() and layout.room_table.has(prefer) and layout.frame_of(prefer) == active:
		cell.z = layout.cell_of(prefer).z
	elif not layout.land.elevation.is_empty() or layout.has_land():
		cell = raised_cell(layout, active, cell, hit.y + origin.z * Grid.LEVEL_HEIGHT, "" if layout.has_land() else prefer)
	var point := Vector2(hit.x / Grid.SIZE + origin.x, -hit.z / Grid.SIZE + origin.y)
	var column: Vector3i = cell_at(point, cell.z)
	if column.x != cell.x or column.y != cell.y:
		point = Vector2(cell.x, cell.y)
	return pick_room(layout, point, active, cell.z, prefer)

static func spaces_at(layout: MapLayout, frame: StringName, cell: Vector3i, at: Vector3) -> Array[StringName]:
	var found: Array[StringName] = MapLayout.spaces_over(layout, frame, cell)
	for space: StringName in spaces_in(layout, frame):
		if not found.has(space) and layout.frames.spaces.has(space) and layout.frames.spaces[space]["display"] != "hidden" \
				and footprint_holds(layout.frames.spaces[space], at):
			found.append(space)
	return found

static func pick_in_spaces(layout: MapLayout, spaces: Array[StringName], at: Vector3, prefer: String) -> String:
	for space: StringName in spaces:
		var record: Dictionary = layout.frames.spaces[space]
		if record["display"] == "miniature":
			var local: Vector3 = (record["transform"] as Transform3D).affine_inverse() * at
			var cell := Vector3i(floori(local.x / Grid.SIZE + 0.5), floori(-local.z / Grid.SIZE + 0.5),
				roundi(local.y / Grid.LEVEL_HEIGHT))
			var nested: String = pick_in_spaces(layout, MapLayout.spaces_over(layout, space, cell), local, prefer)
			if not nested.is_empty():
				return nested
			var point := Vector2(local.x / Grid.SIZE, -local.z / Grid.SIZE)
			if cell_at(point, cell.z) != cell:
				point = Vector2(cell.x, cell.y)
			var drawn: String = pick_room(layout, point, space, cell.z, prefer)
			if not drawn.is_empty():
				return drawn
		if footprint_holds(record, at):
			return str(layout.front_way(space).get("to", ""))
	return ""

static func delving(record: Dictionary) -> bool:
	var skies: Dictionary = (record.get("found", {}) as Dictionary).get("skies", {})
	var rock: int = int(skies.get("underground", 0))
	var total: int = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
	if total > 0:
		return rock * 2 > total
	return str(record.get("kind", "")) in ["cave", "mine"]

static func footprint_holds(record: Dictionary, at: Vector3) -> bool:
	var centre: Vector3 = record.get("footprint_centre", Vector3.INF)
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
	if not (absf(at.x - centre.x) <= size.x * 0.5 and absf(at.z - centre.z) <= size.y * 0.5 \
			and absf(at.y - centre.y) < Grid.LEVEL_HEIGHT * 0.5):
		return false
	if not record.has("cells"):
		return true
	var column := Vector2i(floori(at.x / Grid.SIZE + 0.5), floori(-at.z / Grid.SIZE + 0.5))
	for cell: Vector3i in record["cells"]:
		if cell.x == column.x and cell.y == column.y:
			return true
	return false

static func spaces_in(layout: MapLayout, frame: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(layout.frames.children.get(frame, []))
	return found

static func level_of(layout: MapLayout, id: String) -> int:
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return layout.cell_of(id).z
	var from: String = str(layout.front_way(frame).get("room", ""))
	return level_of(layout, from) if not from.is_empty() else layout.cell_of(id).z

static func side_name(side: int) -> String:
	return MapLayout.HORIZONTAL[side] if side >= 0 and side < 4 else ""

static func raised_cell(layout: MapLayout, frame: StringName, cell: Vector3i, height: float, prefer: String = "") -> Vector3i:
	if not prefer.is_empty() and layout.room_table.has(prefer):
		return Vector3i(cell.x, cell.y, roundi((height - layout.ground.room_floor(prefer)) / Grid.LEVEL_HEIGHT))
	var best: Vector3i = cell
	var nearest: float = INF
	for level: int in [cell.z, cell.z - 1, cell.z + 1]:
		var at := Vector3i(cell.x, cell.y, level)
		for room: String in layout.rooms_at(frame, at):
			var off: float = absf(height - (level * Grid.LEVEL_HEIGHT + layout.ground.room_floor(room)))
			if off < nearest and off < Grid.LEVEL_HEIGHT * 0.5:
				nearest = off
				best = at
	return best
