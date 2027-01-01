class_name TowerWays
extends RefCounted

const WIDE: float = 4.4
const TALL: float = 3.7
const INSIDE: float = 1.0
const BEYOND: float = Grid.SIZE * 0.25
const RECESS: float = 0.45
const THICKEST: float = 1.5

static func doorways(catalogue: MapCatalogue, tower: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or catalogue.layout == null or TypedRead.arr(tower, "placements").is_empty() or not WayRecords.ours(catalogue):
		return found
	var members := TypedRead.arr(tower, "rooms")
	for member: String in members:
		for side: String in Grid.SIDES:
			var face := HouseDoor.known_face(catalogue, member, side)
			if TypedRead.flag(face, "secret"):
				found.append(_doorway(catalogue.layout, str(members[0]), member, face, -INSIDE, BEYOND))
				continue
			var across := _described_across(catalogue, member, side, members)
			if not across.is_empty():
				var recess := _doorway(catalogue.layout, str(members[0]), TypedRead.text(across, "room"), across, -BEYOND, RECESS)
				recess["recess"] = true
				found.append(recess)
	return found

static func _described_across(catalogue: MapCatalogue, member: String, side: String, members: Array) -> Dictionary:
	for face: Dictionary in TypedRead.dict(WayRecords.side_row(catalogue, member, side), "faces").values():
		if TypedRead.text(face, "room") in members or WayRecords.unseen(face):
			continue
		if TypedRead.flag(face, "secret") and not DiscoveryPolicy.face_conceals(face):
			return face
	return {}

static func _doorway(layout: MapLayout, first: String, room: String, face: Dictionary, from: float, to: float) -> Dictionary:
	var apart := layout.centre_of(room) - layout.centre_of(first)
	var dims := layout.dims_of(room)
	var window := TypedRead.dict(face, "window")
	var size := Vector2(maxf(WIDE, TypedRead.num(window, "width")), maxf(TALL, TypedRead.num(window, "height")))
	var pose := WayObject.window_transform(face)
	pose.origin = pose.origin * Vector3(dims.x, 1.0, dims.y) + Vector3(apart.x, 0.0, -apart.y) * Grid.SIZE
	var hole := pose * AABB(Vector3(-size.x * 0.5, 0.0, from), Vector3(size.x, size.y, to - from))
	return {"hole": hole, "along": Vector3.AXIS_X if absf(pose.basis.x.x) > 0.5 else Vector3.AXIS_Z}

static func opened(catalogue: MapCatalogue, tower: Dictionary) -> Dictionary:
	var found := doorways(catalogue, tower)
	if found.is_empty():
		return tower
	var rows := TypedRead.arr(tower, "placements")
	for doorway: Dictionary in found:
		var hole: AABB = doorway["hole"]
		rows = _cut(rows, hole, TypedRead.int_of(doorway, "along"), TypedRead.flag(doorway, "recess"))
	return tower.merged({"placements": rows}, true)

static func _cut(rows: Array, hole: AABB, along: int, recess: bool) -> Array:
	var through := Vector3.AXIS_Z if along == Vector3.AXIS_X else Vector3.AXIS_X
	var kept: Array = []
	for row: Dictionary in rows:
		var size := _vector(row, "size")
		var box := AABB(_vector(row, "origin") - size * 0.5, size)
		if size[through] > THICKEST or not box.grow(-HouseKitParts.LEAST).intersects(hole):
			kept.append(row)
			continue
		var from := maxf(box.position[along], hole.position[along])
		var to := minf(box.end[along], hole.end[along])
		_keep(kept, row, "before", _between(box, along, box.position[along], from))
		_keep(kept, row, "after", _between(box, along, to, box.end[along]))
		var middle := _between(box, along, from, to)
		_keep(kept, row, "under", _between(middle, Vector3.AXIS_Y, box.position.y, hole.position.y))
		_keep(kept, row, "over", _between(middle, Vector3.AXIS_Y, hole.end.y, box.end.y))
		if recess:
			var deep := _between(middle, Vector3.AXIS_Y, maxf(box.position.y, hole.position.y), minf(box.end.y, hole.end.y))
			_keep(kept, row, "low", _between(deep, through, box.position[through], minf(box.end[through], hole.position[through])))
			_keep(kept, row, "high", _between(deep, through, maxf(box.position[through], hole.end[through]), box.end[through]))
	return kept

static func _between(box: AABB, axis: int, from: float, to: float) -> AABB:
	var part := box
	part.position[axis] = from
	part.size[axis] = to - from
	return part

static func _keep(rows: Array, row: Dictionary, name: String, part: AABB) -> void:
	if part.size.x <= HouseKitParts.LEAST or part.size.y <= HouseKitParts.LEAST or part.size.z <= HouseKitParts.LEAST:
		return
	var centre := part.get_center()
	rows.append(row.merged({"key": "%s/%s" % [TypedRead.text(row, "key"), name], "origin": [centre.x, centre.y, centre.z],
		"size": [part.size.x, part.size.y, part.size.z]}, true))

static func _vector(row: Dictionary, field: String) -> Vector3:
	var held := TypedRead.arr(row, field)
	return Vector3(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]))
