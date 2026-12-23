class_name HouseKitRoofs
extends RefCounted

const PATH: String = "res://data/house_kit/elven_roofs.json"
const NEAR: float = 0.002


static func table(section: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), section)


static func read_ahead() -> void:
	JsonFile.fixed(PATH)


static func plan_of(room: String) -> Dictionary:
	return TypedRead.dict(table("roofs"), room)


static func same(one: Vector2, other: Vector2) -> bool:
	return one.distance_to(other) < NEAR


static func fits(layout: MapLayout, room: String, plan: Dictionary) -> bool:
	var frame := StringName(TypedRead.text(plan, "frame"))
	if plan.is_empty() or layout.frame_of(room) != frame or not same(layout.dims_of(room), span_of(plan)):
		return false
	var beside := TypedRead.dict(plan, "beside")
	for side: String in beside:
		var step := Grid.OFFSETS[Grid.SIDES.find(side)]
		var other := TypedRead.text(beside, side)
		var apart := Vector2(step.x, step.y) * (layout.dims_of(room) + layout.dims_of(other)) * 0.5
		if layout.frame_of(other) != frame or not same(layout.centre_of(other) - layout.centre_of(room), apart):
			return false
	return true


static func stands_on(layout: MapLayout, room: String) -> bool:
	return layout.rooms.has(room) and is_equal_approx(layout.scale_of(room), 1.0) and fits(layout, room, plan_of(room))


static func lies_under(layout: MapLayout, room: String, top: String) -> bool:
	var frame := layout.frame_of(room)
	return top != room and layout.frame_of(top) == frame and stands_on(layout, top) \
			and SpaceRead.floor_in_frame(layout, top, frame) - SpaceRead.floor_in_frame(layout, room, frame) > Grid.LEVEL_HEIGHT * 0.5 \
			and layout.rect_of(top).grow(NEAR).encloses(layout.rect_of(room))


static func roofed(layout: MapLayout, room: String) -> bool:
	if stands_on(layout, room):
		return true
	var building := TypedRead.text(TypedRead.dict(layout.buildings, "keys"), room)
	if building.is_empty() or not layout.rooms.has(room) or not is_equal_approx(layout.scale_of(room), 1.0):
		return false
	var own := TypedRead.dict(TypedRead.dict(layout.buildings, "clusters"), building)
	return TypedRead.arr(own, "rooms").any(func(top: Variant) -> bool: return lies_under(layout, room, str(top)))


static func house_row(room: String) -> Dictionary:
	return TypedRead.dict(table("houses"), room)


static func house_of(room: String) -> Array:
	return TypedRead.arr(house_row(room), "rooms")


static func joined_to(room: String) -> Array:
	return TypedRead.arr(house_row(room), "joined")


static func one_house(catalogue: MapCatalogue, room: String) -> bool:
	var rooms := joined_to(room)
	return not rooms.is_empty() and catalogue != null and catalogue.layout != null \
			and rooms.all(func(one: String) -> bool: return roofed(catalogue.layout, one)) and catalogue.house_known(rooms)


static func house_seen(catalogue: MapCatalogue, room: String) -> Array:
	var mates := joined_to(room)
	return house_of(room) if mates.is_empty() or one_house(catalogue, room) \
			else house_of(room).filter(func(one: String) -> bool: return one == room or not mates.has(one))


static func seen_as(catalogue: MapCatalogue, rooms: Array) -> Array:
	return rooms.map(func(room: String) -> Array: return [one_house(catalogue, room), untold_sides(catalogue, room)]) + [HouseKitCrown.boarded(catalogue, rooms), HouseKitCrown.shut_seen(catalogue, rooms)]


static func tells(room: String) -> Dictionary:
	var plan := plan_of(room)
	return TypedRead.dict(table("walls"), room) if plan.is_empty() else TypedRead.dict(plan, "tells")


static func told_by(rooms: Array) -> Array[String]:
	var found: Array[String] = []
	for room: String in table("roofs").keys() + table("walls").keys():
		if tells(room).values().any(func(beside: Array) -> bool: return beside.any(func(other: String) -> bool: return rooms.has(other))):
			found.append(room)
	return found


static func unknown(catalogue: MapCatalogue, rooms: Array) -> bool:
	return not rooms.any(func(room: String) -> bool: return catalogue.drawn(room) or BuildingIndex.outside_stands(catalogue, room))


static func way_shown(catalogue: MapCatalogue, room: String, side: String) -> bool:
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var row := TypedRead.dict(WayRecords.sides(catalogue), str(pair[0]))
		var faces := TypedRead.dict(row, "faces")
		if TypedRead.text(TypedRead.dict(faces, str(pair[1])), "dir") == side and not catalogue.side_concealed(row) \
				and faces.values().any(func(face: Dictionary) -> bool: return TypedRead.flag(face, "exit")):
			return true
	return false


static func untold_sides(catalogue: MapCatalogue, room: String) -> Array:
	if tells(room).is_empty() or catalogue == null or catalogue.layout == null or not catalogue.discovering() \
			or not catalogue.drawn(room):
		return []
	var plan := known_plan(catalogue, room)
	if not (roofed(catalogue.layout, room) if plan.is_empty() else stands_on(catalogue.layout, room)):
		return []
	var beside := tells(room) if plan.is_empty() else TypedRead.dict(plan, "tells")
	return beside.keys().filter(func(side: String) -> bool: return unknown(catalogue, TypedRead.arr(beside, side)) and not way_shown(catalogue, room, side))


static func seams_of(layout: MapLayout, room: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for seam: Array in TypedRead.arr(house_row(room), "runs_on"):
		var rect := layout.rect_of(str(seam[0]))
		found.append(RectIndex.stretch_middle(rect, Grid.SIDES.find(str(seam[1])), Vector2.ONE * RectIndex.side_line(rect, Grid.SIDES.find(str(seam[2])))))
	return found


static func known_plan(catalogue: MapCatalogue, room: String) -> Dictionary:
	var plan := plan_of(room)
	var joined := plan.merged(TypedRead.dict(plan, "joined"), true) if plan.has("joined") and one_house(catalogue, room) else plan
	return joined if fits(catalogue.layout, room, joined) else plan


static func plan_in(catalogue: MapCatalogue, room: String) -> Dictionary:
	var plan := known_plan(catalogue, room)
	var sides := untold_sides(catalogue, room)
	if sides.is_empty():
		return plan
	for untold: Dictionary in TypedRead.arr(plan, "untold"):
		if TypedRead.arr(untold, "sides") == sides:
			var gone := TypedRead.arr(untold, "gone")
			var kept := TypedRead.arr(plan, "placements").filter(func(piece: Dictionary) -> bool: return not gone.has(piece["key"]))
			return plan.merged({"beside": untold["beside"], "placements": kept + TypedRead.arr(untold, "placements")}, true)
	return plan


static func kit_of(room: String) -> String:
	return TypedRead.text(house_row(room), "family")


static func painted_side(layout: MapLayout, room: String) -> int:
	var side := Grid.SIDES.find(TypedRead.text(house_row(room), "painted"))
	return side if side >= 0 and house_of(room).all(func(one: String) -> bool: return roofed(layout, one)) else -1


static func arch_file(kit: String) -> String:
	return WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "gate_open"))


static func painted_leaf(layout: MapLayout, room: String, side: int) -> float:
	return DoorwayOpenings.clear(arch_file(kit_of(room))).x * 2.0 if painted_side(layout, room) == side else 0.0


static func housemates(rooms: Array) -> Array[String]:
	var found: Array[String] = []
	for room: String in rooms:
		for mate: String in house_of(room):
			if not rooms.has(mate) and not found.has(mate):
				found.append(mate)
	return found


static func over(roof: MapRoof) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if roof.covering != MapRoof.ELVEN_CULTURE or roof.map_catalogue == null or roof.map_catalogue.layout == null:
		return targets
	if roof.cells.size() != roof.rooms.size() or not roof.rooms.has(roof.anchor_id):
		return targets
	var layout := roof.map_catalogue.layout
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	for cell: Vector3i in roof.covered_cells:
		var room := roof.rooms[roof.cells.find(cell)]
		var plan := plan_in(roof.map_catalogue, room)
		if not fits(layout, room, plan) or (span_of(plan) != Vector2.ONE and roof.cells.size() > 1):
			return []
		var step := cell - anchor
		if not same(layout.centre_of(room) - layout.centre_of(roof.anchor_id), Vector2(step.x, step.y)):
			return []
		targets.append({"crown": plan, "shift": MapRoof.offset(step)})
	return targets


static func span_of(plan: Dictionary) -> Vector2:
	var size := TypedRead.arr(plan, "size")
	return Vector2(TypedRead.num_of(size[0], 1.0), TypedRead.num_of(size[1], 1.0)) if size.size() == 2 else Vector2.ONE


static func block_of(targets: Array[Dictionary], anchor: String) -> String:
	return TypedRead.text(TypedRead.dict(targets[0], "crown"), "block", anchor) if not targets.is_empty() else anchor


static func keep_true(roof: MapRoof, targets: Array[Dictionary]) -> void:
	if targets.is_empty():
		return
	var span := span_of(TypedRead.dict(targets[0], "crown"))
	for piece: MeshInstance3D in roof.pieces:
		piece.scale = Vector3(1.0 / span.x, 1.0, 1.0 / span.y)
