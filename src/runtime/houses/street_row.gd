class_name StreetRow
extends RefCounted

const ROWS := "res://data/house_kit/street_rows.json"
const PLANS := "res://data/house_kit/street_row_houses.json"
const NAME_META: StringName = &"street_row"
const COUNT_META: StringName = &"street_row_pieces"
const SIDES_META: StringName = &"street_row_sides"
const NEAR: float = 0.01
const FOOT: float = 0.3
const STEP: float = 0.35


static func on(edge: String, table: Dictionary = JsonFile.fixed(ROWS)) -> String:
	for name: String in table:
		for face: Variant in TypedRead.arr(TypedRead.dict(table, name), "faces"):
			if TypedRead.text(TypedRead.dict_of(face), "edge") == edge:
				return name
	return ""


static func edges_of(name: String) -> PackedStringArray:
	return PackedStringArray(TypedRead.arr(row_of(name), "faces").map(func(face: Variant) -> String: return TypedRead.text(TypedRead.dict_of(face), "edge")))


static func houses_of(name: String) -> Array:
	return TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(PLANS)), name)


static func row_of(name: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROWS)), name)


static func lot_of(row: Dictionary) -> Rect2:
	var ends := TypedRead.arr(row, "footprint")
	if ends.size() != 4:
		return Rect2()
	var low := Vector2(TypedRead.num_of(ends[0]), TypedRead.num_of(ends[1])) / Grid.SIZE
	return Rect2(low, Vector2(TypedRead.num_of(ends[2]), TypedRead.num_of(ends[3])) / Grid.SIZE - low)


static func fills(lot: Rect2, street: Rect2, side: int, stretch: Vector2) -> bool:
	if absf(RectIndex.side_line(street, side) - RectIndex.side_line(lot, (side + 2) % 4)) > NEAR:
		return false
	var span := RectIndex.side_span(lot, side)
	var whole := RectIndex.side_span(street, side)
	return absf(stretch.x - maxf(span.x, whole.x)) <= NEAR and absf(stretch.y - minf(span.y, whole.y)) <= NEAR and stretch.y - stretch.x > NEAR


static func face_fault(face: Dictionary, lot: Rect2, frame: String, pieces: SidePieces, catalogue: MapCatalogue) -> String:
	var layout := catalogue.layout
	var edge := TypedRead.text(face, "edge")
	var side := Grid.SIDES.find(TypedRead.text(face, "side"))
	var sides := SidePieces.sides_of(edge)
	if sides.size() != 1 or side < 0 or TypedRead.int_val(sides[0][1]) != side:
		return "an edge is no lone side of its street"
	var room := str(sides[0][0])
	if not layout.room_table.has(room) or OverlayKeys.stable_key(catalogue, room) != TypedRead.text(face, "room"):
		return "a street of the row is another room now"
	if layout.frame_of(room) != frame or not is_equal_approx(layout.scale_of(room), 1.0) or not StreetDressing.is_street(catalogue, room):
		return "a side of the row is no street of its town"
	if not SidePieces.is_rest(edge) and not catalogue.room_table.leads(room, Grid.SIDES[side]).is_empty():
		return "a way leads through a side of the row"
	if not pieces.inside_rooms(catalogue, edge).is_empty():
		return "a side of the row is no plain street wall"
	if not fills(lot, layout.rect_of(room), side, pieces.stretch_of(layout, edge, room)):
		return "the lot does not fill the wall of its street"
	return ""


static func ground_fault(lot: Rect2, frame: StringName, room: String, catalogue: MapCatalogue) -> String:
	var layout := catalogue.layout
	var level := layout.storey_of(room)
	for storey: int in range(level - 1, level + 3):
		if not layout.is_free(lot, frame, storey):
			return "another room takes the lot on storey %d" % storey
	var land := FrameLandFile.of(catalogue)
	var floor_y := SpaceRead.floor_in_frame(layout, room, frame)
	var samples := (lot.size * TypedRead.int_of(land.header, "per", 8)).ceil()
	for y: int in int(samples.y):
		for x: int in int(samples.x):
			var sample := lot.position + lot.size * Vector2(x + 0.5, y + 0.5) / samples
			var ground := land.bed_at(frame, sample)
			if not is_finite(ground) or not land.body_at(frame, sample).is_empty() or ground > floor_y + STEP or ground < floor_y - FOOT:
				return "the ground of the lot is missing, under water or not level with the street"
	return ""


static func fault(name: String, row: Dictionary, pieces: SidePieces, catalogue: MapCatalogue) -> String:
	var lot := lot_of(row)
	var frame := TypedRead.text(row, "frame")
	var faces := TypedRead.arr(row, "faces")
	if not lot.has_area() or faces.is_empty() or houses_of(name).is_empty():
		return "the row has no lot, no street or no house"
	var floor_y := NAN
	for value: Variant in faces:
		var face := TypedRead.dict_of(value)
		var why := face_fault(face, lot, frame, pieces, catalogue)
		if not why.is_empty():
			return why
		var level := SpaceRead.floor_in_frame(catalogue.layout, room_of(face), StringName(frame))
		floor_y = level if is_nan(floor_y) else floor_y
		if absf(level - floor_y) > NEAR:
			return "the streets of the row lie on two floors"
	return ground_fault(lot, StringName(frame), room_of(TypedRead.dict_of(faces[0])), catalogue)


static func room_of(face: Dictionary) -> String:
	return SidePieces.rooms_of(TypedRead.text(face, "edge"))[0]


static func stands(edge: String, pieces: SidePieces, catalogue: MapCatalogue, warns := true) -> bool:
	var name := on(edge)
	if name.is_empty() or catalogue == null:
		return false
	var why := fault(name, row_of(name), pieces, catalogue)
	if warns and not why.is_empty():
		push_warning("StreetRow: the row %s is not built, its street walls stay: %s" % [name, why])
	return why.is_empty()


static func standing_in(node: Node3D, name: String) -> Node3D:
	for holder: Node in node.get_children():
		if str(holder.get_meta(NAME_META, "")) == name:
			return holder as Node3D
	return null


static func join(node: Node3D, edge: String, local: int, tile: Vector4i, catalogue: MapCatalogue) -> Vector2i:
	var name := on(edge)
	var held := standing_in(node, name)
	if held != null:
		share(held, local)
		return Vector2i.ZERO
	var row := row_of(name)
	var lot := lot_of(row)
	var room := room_of(TypedRead.dict_of(TypedRead.arr(row, "faces")[0]))
	var floor_y := SpaceRead.floor_in_frame(catalogue.layout, room, catalogue.layout.frame_of(room))
	var middle := lot.get_center() * Grid.SIZE
	var holder := Node3D.new()
	holder.name = "StreetRow_" + name
	holder.set_meta(NAME_META, name)
	share(holder, local)
	node.add_child(holder)
	var centre := Vector3(middle.x - tile.z * SidePieces.TILE, floor_y - tile.y * Grid.LEVEL_HEIGHT, tile.w * SidePieces.TILE - middle.y)
	var count := stand(holder, name, centre, true)
	node.set_meta(COUNT_META, TypedRead.int_val(node.get_meta(COUNT_META, 0)) + count)
	return Vector2i(count, count)


static func share(holder: Node3D, local: int) -> void:
	var locals: PackedInt32Array = holder.get_meta(SIDES_META, PackedInt32Array())
	if local >= 0 and not locals.has(local):
		locals.append(local)
		holder.set_meta(SIDES_META, locals)


static func stand(holder: Node3D, name: String, centre: Vector3, tiled: bool = false) -> int:
	var count := 0
	for value: Variant in houses_of(name):
		var plan := TypedRead.dict_of(value)
		if tiled:
			var span := TypedRead.arr(plan, "span")
			var midpoint := Vector2(centre.x, -centre.z)
			midpoint[TypedRead.int_of(plan, "axis")] += (TypedRead.num_of(span[0]) + TypedRead.num_of(span[1])) * 0.5
			if not Rect2(0.0, 0.0, SidePieces.TILE, SidePieces.TILE).has_point(midpoint):
				continue
		var house := MapRoof.new()
		house.name = "RowHouse_" + TypedRead.text(plan, "name")
		house.position = centre
		holder.add_child(house)
		house.add_to_group(MapRoof.STANDING_HOUSE)
		HouseKitCrown.draw_plans(house, "%s/%s" % [name, TypedRead.text(plan, "name")], [{"crown": plan, "shift": Vector3.ZERO}])
		count += house.pieces.size()
	return count
