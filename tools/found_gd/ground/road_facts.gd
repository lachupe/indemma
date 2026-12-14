class_name RoadFacts
extends RefCounted



static func centred_cell(layout: MapLayout, id: String) -> Variant:
	var rect: Rect2 = layout.rect_of(id)
	if not rect.size.is_equal_approx(Vector2.ONE) \
			or not is_equal_approx(clampf(layout.scale_of(id) / ReliefScale.of(layout, id), 0.01, 1.0), 1.0):
		return null
	var centre: Vector2 = rect.get_center()
	var cell := Vector2i(roundi(centre.x), roundi(centre.y))
	return cell if centre.is_equal_approx(Vector2(cell)) else null

static func snapshot(catalogue: MapCatalogue, layout: MapLayout, id: String) -> Dictionary:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(id, side))
	var near: PackedStringArray = []
	if has_secret(catalogue, id):
		near.append(id)
	for side: int in range(4):
		for other: Variant in lists[side]:
			var room: String = str(other)
			if not near.has(room) and catalogue.rooms.has(room) and has_secret(catalogue, room):
				near.append(room)
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		if layout.edge_cells(id, side).size() > 1:
			return {}
		var entry: Dictionary = exits.get(RoadOffsets.SIDES[side], {})
		var targets: PackedStringArray = []
		for target: Variant in entry.get("outgoing", []):
			targets.append(str(target))
		var next: PackedStringArray = []
		var back := PackedByteArray()
		var back_way: String = RoadOffsets.SIDES[(side + 2) & 3]
		for other: Variant in lists[side]:
			var room: String = str(other)
			next.append(room)
			var bits: int = 0
			if catalogue.rooms.has(room):
				var way: Dictionary = (catalogue.rooms[room]["exits"] as Dictionary).get(back_way, {})
				if id in (way.get("outgoing", []) as Array):
					bits |= RoadOffsets.BACK_LEADS
				if MapPresentation.secret_door(way):
					bits |= RoadOffsets.BACK_SECRET
			back.append(bits)
		var here: Dictionary = {"next": next, "targets": targets, "secret": MapPresentation.secret_door(entry), "back": back}
		var crossing := PackedVector2Array()
		var every: bool = not near.is_empty()
		var only: int = -1 if every else RoadOffsets.partner(here, id, side, false, {})
		for k: int in range(next.size()):
			crossing.append(RectIndex.way_crossing(layout, id, next[k], lists) if every or k == only else MapLayout.NO_CROSSING)
		here["crossing"] = crossing
		sides.append(here)
	return {"id": id, "rect": layout.rect_of(id), "dims": layout.dims_of(id), "sides": sides, "near": near}

static func has_secret(catalogue: MapCatalogue, id: String) -> bool:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	for direction: String in exits:
		if MapPresentation.secret_door(exits[direction]):
			return true
	return false
