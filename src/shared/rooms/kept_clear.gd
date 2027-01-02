class_name KeptClear
extends RefCounted

static func mouth_seats(catalogue: Object) -> Variant:
	return WorldPack.cached(MapBake.in_map(catalogue, BakeFolder.MOUTH_SEATS))

static func front_no_ground(front: Dictionary) -> String:
	return str(front.get("no_ground", ""))

static func in_wells(wells: Array[Rect2], point: Vector3, radius: float) -> bool:
	for rect: Rect2 in wells:
		if rect.grow(radius).has_point(Vector2(point.x, point.z)):
			return true
	return false

const WAY_APPROACH: float = 2.0

static func wells(vertical_exits: Array[String], anchors: Dictionary, kept: Array[Rect2]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for direction: String in vertical_exits:
		var anchor: Dictionary = anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		var well: Rect2 = WayShape.stairwell_rect(direction, anchor)
		if anchor.has("border"):
			var normal: Vector3 = RectIndex.side_normal(int(anchor["border"]))
			var inward: Vector2 = -Vector2(normal.x, normal.z) * WAY_APPROACH
			well = well.merge(Rect2(well.position + inward, well.size))
		out.append(well)
	out.append_array(kept)
	return out

const CUT_MARGIN: float = 3.0

static func of(catalogue: MapCatalogue, id: String, miniature: bool, vertical_exits: Array[String], anchors: Dictionary,
		hand: Array = []) -> Array[Rect2]:
	var kept: Array[Rect2] = tower_legs(catalogue, id)
	kept.append_array(hand_flights(hand))
	if miniature:
		kept.append_array(of_buildings(catalogue, id))
		return kept
	kept.append_array(of_ways(vertical_exits, anchors))
	kept.append_array(slab_swings(catalogue, id))
	kept.append_array(MallornFrames.kept_clear(id))
	for side: int in range(4):
		var inner: Dictionary = SpaceRead.inner_footprint(catalogue.layout, id, side)
		if inner.is_empty():
			continue
		var at: Vector2 = inner["at"]
		var size: Vector2 = inner["size"]
		kept.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5), size))
	kept.append_array(inside_fronts(catalogue.layout, id))
	kept.append_array(mouth_approaches(catalogue.layout, id))
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var placed: Transform3D = RectIndex.room_transform(layout, id, frame)
	var cell := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	for space: StringName in grown_models(layout):
		var parent: StringName = StringName(str(layout.space(space).get("parent", "")))
		if parent.is_empty():
			parent = MapLayout.WORLD
		var reach: Rect2 = grown_model_rect(layout, space, placed.affine_inverse() * RectIndex.frame_in(layout, parent, frame))
		if reach.has_area() and reach.intersects(cell):
			kept.append(reach)
	if frame == MapLayout.WORLD:
		var home: Vector3i = layout.cell_of(id)
		for rect: Rect2 in water_fronts_over(layout, home):
			var here: AABB = placed.affine_inverse() * AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y))
			kept.append(Rect2(here.position.x, here.position.z, here.size.x, here.size.z))
		for foot: Rect2 in FootRead.cut_feet_near(layout, home):
			var near := Rect2(Vector2((foot.position.x - home.x) * Grid.SIZE, -(foot.end.y - home.y) * Grid.SIZE), foot.size * Grid.SIZE)
			kept.append(near.grow(CUT_MARGIN))
	return kept

const FLIGHT_MARGIN: float = 1.0
const FLIGHT_CELL: float = 1.0

static func is_flight(piece: String) -> bool:
	if not ImportedPieces.has(piece):
		return false
	if bool(ImportedPieces.value(piece, "flight", false)):
		return true
	return str(TypedRead.dict(ImportedPieces.row(piece), "way").get("kind", "")) in ["stairs", "winding"]

static func hand_flights(hand: Array) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	for line: Variant in hand:
		var item: Dictionary = line
		var at: Array = TypedRead.arr(item, "at")
		if at.size() < 2:
			continue
		for piece: Variant in TypedRead.arr(item, "pieces"):
			if is_flight(str(piece)):
				kept.append_array(flight_plate(str(piece), Vector2(float(at[0]), -float(at[1])), item))
				break
	return kept

static func flight_plate(piece: String, middle: Vector2, item: Dictionary) -> Array[Rect2]:
	var row: Dictionary = ImportedPieces.row(piece)
	var native: float = TypedRead.num(row, "height")
	var grown: float = TypedRead.num(item, "height", native) / native if native > 0.0 else 1.0
	var size: Vector2 = Vector2(TypedRead.num(row, "width"), TypedRead.num(row, "depth")) * grown + Vector2.ONE * FLIGHT_MARGIN * 2.0
	var turned := Basis(Vector3.UP, deg_to_rad(180.0 - TypedRead.num(item, "facing")))
	var back: float = TypedRead.num(row, "depth") * grown * 0.5 if bool(row.get("foot_at_origin", false)) else 0.0
	var across: int = ceili(size.x / FLIGHT_CELL)
	var along: int = ceili(size.y / FLIGHT_CELL)
	var cell := Vector2(size.x / across, size.y / along)
	var found: Array[Rect2] = []
	for i: int in range(across):
		for j: int in range(along):
			var low: Vector2 = -size * 0.5 - Vector2(0.0, back) + Vector2(i, j) * cell
			var corner: Vector3 = turned * Vector3(low.x, 0.0, low.y)
			var rect := Rect2(Vector2(corner.x, corner.z) + middle, Vector2.ZERO)
			for step: Vector2 in [Vector2(cell.x, 0.0), Vector2(0.0, cell.y), cell]:
				var next: Vector3 = turned * Vector3(low.x + step.x, 0.0, low.y + step.y)
				rect = rect.expand(Vector2(next.x, next.z) + middle)
			found.append(rect)
	return found

const GATE_TOWER: String = "gate_tower"

static func tower_legs(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	var layout: MapLayout = catalogue.layout
	if not layout.room_table.has(id) or not WayRecords.held(catalogue):
		return kept
	var active: StringName = layout.frame_of(id)
	var own := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	for row: Dictionary in WayRecords.framed(catalogue, GATE_TOWER):
		var frame: Dictionary = TypedRead.dict(row, "frame")
		var room: String = TypedRead.text(frame, "room")
		if not layout.room_table.has(room) or layout.frame_of(room) != active or layout.cell_of(room).z != layout.cell_of(id).z:
			continue
		var legs: Dictionary = TypedRead.dict(frame, "legs")
		var inner: float = TypedRead.num(legs, "inner")
		var outer: float = TypedRead.num(legs, "outer")
		var deep: float = TypedRead.num(legs, "deep")
		var placed: Transform3D = RectIndex.room_transform(layout, room, active)
		var into: Transform3D = RectIndex.room_transform(layout, id, active).affine_inverse() * placed
		for side: int in range(4):
			if not is_same(WayRecords.side_row(catalogue, room, Grid.SIDES[side]), row):
				continue
			for hand: float in [-1.0, 1.0]:
				var leg: Rect2 = strip_in(placed, side, hand * (inner + outer) * 0.5, TypedRead.num(legs, "back") - deep, deep * 2.0, outer - inner)
				var moved: AABB = into * AABB(Vector3(leg.position.x, 0.0, leg.position.y), Vector3(leg.size.x, 0.0, leg.size.y))
				var here := Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z)
				if here.intersects(own):
					kept.append(here)
	return kept

static func inside_fronts(layout: MapLayout, room: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var seats: Variant = mouth_seats(layout.catalogue())
	if not seats is Dictionary:
		return found
	for side: int in range(4):
		var front: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [room, Grid.SIDES[side]])
		if front is Dictionary and bool((front as Dictionary).get("inside", false)) and (front as Dictionary).has("width") \
				and front_no_ground(front as Dictionary).is_empty():
			var row: Dictionary = front
			found.append_array(side_strip(layout, room, side, float(row.get("along", 0.0)), float(row.get("back", 0.0)), float(row["depth"]), float(row["width"])))
	return found

static func water_front_rect(front: Dictionary, placed: Transform3D, side: int) -> Rect2:
	if not bool(front.get("on_water", false)) or bool(front.get("inside", false)) or front.has("with") or not front_no_ground(front).is_empty() \
			or not front.has("depth"):
		return Rect2()
	var depth: float = float(front["depth"])
	var local: Rect2 = strip_in(placed, side, float(front.get("along", 0.0)), -(float(front.get("gap", 0.0)) + depth), depth, float(front["width"]))
	var moved: AABB = placed * AABB(Vector3(local.position.x, 0.0, local.position.y), Vector3(local.size.x, 0.0, local.size.y))
	return Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z)

static func sides_about(cell: Vector3i) -> Array[Array]:
	var found: Array[Array] = []
	for side: int in range(4):
		found.append([cell, side])
		found.append([cell + Grid.OFFSETS[side], (side + 2) % 4])
	return found

static func water_fronts_over(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if layout.catalogue() == null:
		return found
	var seats: Variant = mouth_seats(layout.catalogue())
	if not seats is Dictionary:
		return found
	var buildings: Dictionary = (seats as Dictionary).get("buildings", {})
	for about: Array in sides_about(cell):
		var side: int = about[1]
		for id: Variant in layout.rooms_at(MapLayout.WORLD, about[0]):
			var front: Variant = buildings.get("%s:%s" % [id, Grid.SIDES[side]])
			if not front is Dictionary:
				continue
			var rect: Rect2 = water_front_rect(front as Dictionary, RectIndex.room_transform(layout, str(id), MapLayout.WORLD), side)
			if rect.has_area():
				found.append(rect)
	return found

const MOUTH_CLEAR: float = 7.0
const MOUTH_APPROACH: float = 4.0

static func mouth_approaches(layout: MapLayout, room: String) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var seats: Variant = mouth_seats(layout.catalogue())
	if not seats is Dictionary:
		return found
	for side: int in range(4):
		if BuriedWays.buried(layout.catalogue(), room, Grid.SIDES[side]):
			continue
		var key: String = "%s:%s" % [room, Grid.SIDES[side]]
		var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
		var unlaid: String = str(((seats as Dictionary).get("unlaid", {}) as Dictionary).get(key, ""))
		if seat is Array and (seat as Array).size() >= 2:
			var inside: float = maxf(-float((seat as Array)[0]), 0.0)
			found.append_array(side_strip(layout, room, side, float((seat as Array)[1]), 0.0, inside + MOUTH_APPROACH, MOUTH_CLEAR))
		elif not unlaid.is_empty():
			found.append_array(side_strip(layout, room, side, 0.0, 0.0, MOUTH_APPROACH, MOUTH_CLEAR))
	return found

static func side_strip(layout: MapLayout, room: String, side: int, along: float, back: float, depth: float, width: float) -> Array[Rect2]:
	if not layout.room_table.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		return []
	return [strip_in(RectIndex.room_transform(layout, room, MapLayout.WORLD), side, along, back, depth, width)]

static func strip_in(placed: Transform3D, side: int, along: float, back: float, depth: float, width: float) -> Rect2:
	var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
	var normal: Vector3 = RectIndex.side_normal(side)
	var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))
	var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * along
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(-0.5, back), Vector2(0.5, back), Vector2(-0.5, back + depth), Vector2(0.5, back + depth)]:
		var at: Vector3 = placed.affine_inverse() * (line + tangent * corner.x * width - normal * corner.y)
		low = low.min(Vector2(at.x, at.z))
		high = high.max(Vector2(at.x, at.z))
	return Rect2(low, high - low)

static func of_buildings(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	var layout: MapLayout = catalogue.layout
	if not layout.room_table.has(id) or not layout.realised(id) or GroundHeight.building(layout, id):
		return kept
	var frame: StringName = layout.frame_of(id)
	var inverse: Transform3D = RectIndex.room_transform(layout, id, frame).affine_inverse()
	for other: String in layout.taken_by(layout.rect_of(id).grow(0.5), frame, layout.storey_of(id), [id]):
		if not layout.realised(other) or not GroundHeight.building(layout, other):
			continue
		var rect: Rect2 = layout.rect_of(other)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var at: Vector3 = inverse * Vector3(corner.x * Grid.SIZE, 0.0, -corner.y * Grid.SIZE)
			low = low.min(Vector2(at.x, at.z))
			high = high.max(Vector2(at.x, at.z))
		kept.append(Rect2(low, high - low))
	return kept

static func slab_swings(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	if not WayRecords.held(catalogue):
		return kept
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var row: Dictionary = TypedRead.dict(WayRecords.sides(catalogue), str((pair as Array)[0]))
		var leaf: Dictionary = TypedRead.dict(row, "leaf")
		var seat: Dictionary = TypedRead.dict(leaf, "seat")
		var cut: Dictionary = TypedRead.dict(leaf, "cut")
		var stands: String = TypedRead.text(leaf, "hinge") if seat.is_empty() else TypedRead.text(seat, "face")
		if seat.is_empty() and cut.is_empty() or stands != str((pair as Array)[1]) or catalogue.side_concealed(row):
			continue
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), stands)
		kept.append(cut_swing(face, cut) if seat.is_empty() else slab_swing(face, seat))
	return kept

static func cut_swing(face: Dictionary, cut: Dictionary) -> Rect2:
	var wide: float = 0.0
	for point: Variant in TypedRead.arr(cut, "front"):
		wide = maxf(wide, 2.0 * TypedRead.num_of((point as Array)[0]))
	var near: float = TypedRead.num(TypedRead.dict(face, "window"), "near")
	return swept(face, AABB(Vector3(-wide * 0.5, 0.0, -near - wide), Vector3(wide, 1.0, wide + TypedRead.num(cut, "thick"))))

static func slab_swing(face: Dictionary, seat: Dictionary) -> Rect2:
	var hinge: float = TypedRead.num(seat, "hinge")
	var reach: float = TypedRead.num(seat, "reach")
	return swept(face, AABB(Vector3(-hinge, 0.0, -TypedRead.num(seat, "out") - reach), Vector3(2.0 * hinge + TypedRead.num(seat, "thick"), 1.0, reach)))

static func swept(face: Dictionary, box: AABB) -> Rect2:
	var at: Array = TypedRead.arr(TypedRead.dict(face, "window"), "at")
	var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find(TypedRead.text(face, "dir")))
	var stands := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), Vector3(TypedRead.num_of(at[0]), 0.0, -TypedRead.num_of(at[1])))
	var found: AABB = stands * box
	return Rect2(found.position.x, found.position.z, found.size.x, found.size.z)

static func of_ways(vertical_exits: Array[String], anchors: Dictionary) -> Array[Rect2]:
	var kept: Array[Rect2] = RoomSpots.route_kept(TypedRead.dict(anchors, RoomSpots.ROCK_KEPT))
	for direction: String in vertical_exits:
		var anchor: Dictionary = anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		if anchor.has("ground_route"):
			kept.append_array(RoomSpots.route_kept(anchor))
			continue
		if WayShape.drawn_room_end(anchor):
			kept.append(WayShape.stairwell_rect(direction, anchor))
		elif direction == "down" and WayShape.has_down_opening(anchor):
			var cut: Rect2 = RoomSpots.hole_rect(anchor)
			if cut.has_area():
				kept.append(cut)
	return kept

const GROWN: StringName = &"grown_models"

static func grown_models(layout: MapLayout) -> Array[StringName]:
	var kept: Dictionary = layout.get_meta(GROWN, {})
	if int(kept.get("count", -1)) == layout.frames.spaces.size():
		return kept["spaces"]
	var ids: Array[StringName] = SpaceRead.space_ids(layout)
	var found: Array[StringName] = []
	for space: StringName in ids:
		var record: Dictionary = layout.space(space)
		if not str(record.get("model", "")).is_empty() and float(record.get("model_scale", 1.0)) > 1.0 + 0.001:
			found.append(space)
	layout.set_meta(GROWN, {"count": ids.size(), "spaces": found})
	return found

static func grown_model_rect(layout: MapLayout, space: StringName, into: Transform3D) -> Rect2:
	var record: Dictionary = layout.space(space)
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	var wide: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var grown: float = float(record.get("model_scale", 1.0))
	var to_room: Transform3D = into * RectIndex.footprint_transform(layout, space)
	var result := Rect2()
	var first: bool = true
	for corner: Vector2 in [Vector2(-wide * grown * 0.5, -deep * 0.5), Vector2(wide * grown * 0.5, -deep * 0.5),
			Vector2(-wide * grown * 0.5, -deep * 0.5 + deep * grown), Vector2(wide * grown * 0.5, -deep * 0.5 + deep * grown)]:
		var at: Vector3 = to_room * Vector3(corner.x, 0.0, corner.y)
		var point := Vector2(at.x, at.z)
		result = Rect2(point, Vector2.ZERO) if first else result.expand(point)
		first = false
	return result
