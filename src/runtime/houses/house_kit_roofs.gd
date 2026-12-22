class_name HouseKitRoofs
extends RefCounted

const PATH: String = "res://data/house_kit/elven_roofs.json"


static func plan_of(room: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "roofs"), room)


static func fits(layout: MapLayout, room: String, plan: Dictionary) -> bool:
	if plan.is_empty() or not layout.realised(room):
		return false
	if not layout.rect_of(room).size.is_equal_approx(span_of(plan)):
		return false
	var beside := TypedRead.dict(plan, "beside")
	for side: String in beside:
		var step := Grid.OFFSETS[Grid.SIDES.find(side)]
		var other := TypedRead.text(beside, side)
		if not layout.realised(other) or not (layout.centre_of(other) - layout.centre_of(room)).is_equal_approx(Vector2(step.x, step.y)):
			return false
	return true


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
		var plan := plan_of(room)
		if not fits(layout, room, plan) or (span_of(plan) != Vector2.ONE and roof.cells.size() > 1):
			return []
		var step := cell - anchor
		if not (layout.centre_of(room) - layout.centre_of(roof.anchor_id)).is_equal_approx(Vector2(step.x, step.y)):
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
