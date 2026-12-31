class_name TowerWays
extends RefCounted
const LapSpy_tower_ways = preload("res://tools/lap_spy.gd")

const WIDE: float = 4.4
const TALL: float = 3.7
const INSIDE: float = 1.0
const BEYOND: float = Grid.SIZE * 0.25
const THICKEST: float = 1.5

static func doorways(catalogue: MapCatalogue, tower: Dictionary) -> Array[Dictionary]:
	LapSpy_tower_ways.lap("tower_ways:11")
	var found: Array[Dictionary] = []
	LapSpy_tower_ways.lap("tower_ways:12")
	if catalogue == null or catalogue.layout == null or TypedRead.arr(tower, "placements").is_empty() or not WayRecords.ours(catalogue):
		LapSpy_tower_ways.lap("tower_ways:13")
		return found
	LapSpy_tower_ways.lap("tower_ways:14")
	var layout := catalogue.layout
	LapSpy_tower_ways.lap("tower_ways:15")
	var members := TypedRead.arr(tower, "rooms")
	LapSpy_tower_ways.lap("tower_ways:16")
	for member: String in members:
		LapSpy_tower_ways.lap("tower_ways:17")
		var apart := layout.centre_of(member) - layout.centre_of(str(members[0]))
		LapSpy_tower_ways.lap("tower_ways:18")
		var dims := layout.dims_of(member)
		LapSpy_tower_ways.lap("tower_ways:19")
		for side: String in Grid.SIDES:
			LapSpy_tower_ways.lap("tower_ways:20")
			var face := HouseDoor.known_face(catalogue, member, side)
			LapSpy_tower_ways.lap("tower_ways:21")
			if not TypedRead.flag(face, "secret"):
				LapSpy_tower_ways.lap("tower_ways:22")
				continue
			LapSpy_tower_ways.lap("tower_ways:23")
			var window := TypedRead.dict(face, "window")
			LapSpy_tower_ways.lap("tower_ways:24")
			var size := Vector2(maxf(WIDE, TypedRead.num(window, "width")), maxf(TALL, TypedRead.num(window, "height")))
			LapSpy_tower_ways.lap("tower_ways:25")
			var pose := WayObject.window_transform(face)
			LapSpy_tower_ways.lap("tower_ways:26")
			pose.origin = pose.origin * Vector3(dims.x, 1.0, dims.y) + Vector3(apart.x, 0.0, -apart.y) * Grid.SIZE
			LapSpy_tower_ways.lap("tower_ways:27")
			var hole := pose * AABB(Vector3(-size.x * 0.5, 0.0, -INSIDE), Vector3(size.x, size.y, INSIDE + BEYOND))
			LapSpy_tower_ways.lap("tower_ways:28")
			found.append({"hole": hole, "along": Vector3.AXIS_X if absf(pose.basis.x.x) > 0.5 else Vector3.AXIS_Z})
	LapSpy_tower_ways.lap("tower_ways:29")
	return found

static func opened(catalogue: MapCatalogue, tower: Dictionary) -> Dictionary:
	LapSpy_tower_ways.lap("tower_ways:32")
	var found := doorways(catalogue, tower)
	LapSpy_tower_ways.lap("tower_ways:33")
	if found.is_empty():
		LapSpy_tower_ways.lap("tower_ways:34")
		return tower
	LapSpy_tower_ways.lap("tower_ways:35")
	var rows := TypedRead.arr(tower, "placements")
	LapSpy_tower_ways.lap("tower_ways:36")
	for doorway: Dictionary in found:
		LapSpy_tower_ways.lap("tower_ways:37")
		var hole: AABB = doorway["hole"]
		LapSpy_tower_ways.lap("tower_ways:38")
		rows = _cut(rows, hole, TypedRead.int_of(doorway, "along"))
	LapSpy_tower_ways.lap("tower_ways:39")
	return tower.merged({"placements": rows}, true)

static func _cut(rows: Array, hole: AABB, along: int) -> Array:
	LapSpy_tower_ways.lap("tower_ways:42")
	var through := Vector3.AXIS_Z if along == Vector3.AXIS_X else Vector3.AXIS_X
	LapSpy_tower_ways.lap("tower_ways:43")
	var kept: Array = []
	LapSpy_tower_ways.lap("tower_ways:44")
	for row: Dictionary in rows:
		LapSpy_tower_ways.lap("tower_ways:45")
		var size := _vector(row, "size")
		LapSpy_tower_ways.lap("tower_ways:46")
		var box := AABB(_vector(row, "origin") - size * 0.5, size)
		LapSpy_tower_ways.lap("tower_ways:47")
		if size[through] > THICKEST or not box.grow(-HouseKitParts.LEAST).intersects(hole):
			LapSpy_tower_ways.lap("tower_ways:48")
			kept.append(row)
			LapSpy_tower_ways.lap("tower_ways:49")
			continue
		LapSpy_tower_ways.lap("tower_ways:50")
		var from := maxf(box.position[along], hole.position[along])
		LapSpy_tower_ways.lap("tower_ways:51")
		var to := minf(box.end[along], hole.end[along])
		LapSpy_tower_ways.lap("tower_ways:52")
		_keep(kept, row, "before", _between(box, along, box.position[along], from))
		LapSpy_tower_ways.lap("tower_ways:53")
		_keep(kept, row, "after", _between(box, along, to, box.end[along]))
		LapSpy_tower_ways.lap("tower_ways:54")
		var middle := _between(box, along, from, to)
		LapSpy_tower_ways.lap("tower_ways:55")
		_keep(kept, row, "under", _between(middle, Vector3.AXIS_Y, box.position.y, hole.position.y))
		LapSpy_tower_ways.lap("tower_ways:56")
		_keep(kept, row, "over", _between(middle, Vector3.AXIS_Y, hole.end.y, box.end.y))
	LapSpy_tower_ways.lap("tower_ways:57")
	return kept

static func _between(box: AABB, axis: int, from: float, to: float) -> AABB:
	LapSpy_tower_ways.lap("tower_ways:60")
	var part := box
	LapSpy_tower_ways.lap("tower_ways:61")
	part.position[axis] = from
	LapSpy_tower_ways.lap("tower_ways:62")
	part.size[axis] = to - from
	LapSpy_tower_ways.lap("tower_ways:63")
	return part

static func _keep(rows: Array, row: Dictionary, name: String, part: AABB) -> void:
	LapSpy_tower_ways.lap("tower_ways:66")
	if part.size.x <= HouseKitParts.LEAST or part.size.y <= HouseKitParts.LEAST or part.size.z <= HouseKitParts.LEAST:
		LapSpy_tower_ways.lap("tower_ways:67")
		return
	LapSpy_tower_ways.lap("tower_ways:68")
	var centre := part.get_center()
	LapSpy_tower_ways.lap("tower_ways:69")
	rows.append(row.merged({"key": "%s/%s" % [TypedRead.text(row, "key"), name], "origin": [centre.x, centre.y, centre.z],
		"size": [part.size.x, part.size.y, part.size.z]}, true))

static func _vector(row: Dictionary, field: String) -> Vector3:
	LapSpy_tower_ways.lap("tower_ways:73")
	var held := TypedRead.arr(row, field)
	LapSpy_tower_ways.lap("tower_ways:74")
	return Vector3(TypedRead.num_of(held[0]), TypedRead.num_of(held[1]), TypedRead.num_of(held[2]))
