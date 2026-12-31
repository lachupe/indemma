class_name WaterRead
extends RefCounted
const LapSpy_water_read = preload("res://tools/lap_spy.gd")

const ALONG: float = 0.9


static func field(catalogue: MapCatalogue) -> Dictionary:
	LapSpy_water_read.lap("water_read:8")
	var held: Variant = catalogue.layout.get_meta("water_flow", {}) if catalogue.layout.has_meta("water_flow") else {}
	LapSpy_water_read.lap("water_read:9")
	return (held as Dictionary).get("flows", {}) if held is Dictionary else {}

static func flow(catalogue: MapCatalogue, id: String) -> Vector2:
	LapSpy_water_read.lap("water_read:12")
	return flow_in(field(catalogue), catalogue.layout, id)

static func corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	LapSpy_water_read.lap("water_read:15")
	var way: Vector2 = way_on(catalogue, id)
	LapSpy_water_read.lap("water_read:16")
	if way != Vector2.ZERO:
		LapSpy_water_read.lap("water_read:17")
		return bend(flow(catalogue, id), way)
	LapSpy_water_read.lap("water_read:18")
	return corners_in(field(catalogue), catalogue.layout, id)

static func way_on(catalogue: MapCatalogue, id: String) -> Vector2:
	LapSpy_water_read.lap("water_read:21")
	var layout: MapLayout = catalogue.layout
	LapSpy_water_read.lap("water_read:22")
	var flows: Dictionary = field(catalogue)
	LapSpy_water_read.lap("water_read:23")
	if not flows.has(id) or layout.frame_of(id) == MapLayout.WORLD:
		LapSpy_water_read.lap("water_read:24")
		return Vector2.ZERO
	LapSpy_water_read.lap("water_read:25")
	var own: Vector2 = flow(catalogue, id).normalized()
	LapSpy_water_read.lap("water_read:26")
	if own == Vector2.ZERO:
		LapSpy_water_read.lap("water_read:27")
		return Vector2.ZERO
	LapSpy_water_read.lap("water_read:28")
	var ways: Array[Vector2] = []
	LapSpy_water_read.lap("water_read:29")
	for side: int in range(4):
		LapSpy_water_read.lap("water_read:30")
		for other: String in layout.beside(id, side):
			LapSpy_water_read.lap("water_read:31")
			if flows.has(other):
				LapSpy_water_read.lap("water_read:32")
				return Vector2.ZERO
		LapSpy_water_read.lap("water_read:33")
		var step := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
		LapSpy_water_read.lap("water_read:34")
		if own.dot(step) < -ALONG:
			LapSpy_water_read.lap("water_read:35")
			continue
		LapSpy_water_read.lap("water_read:36")
		for other: String in catalogue.known_targets(id, Grid.SIDES[side]):
			LapSpy_water_read.lap("water_read:37")
			if flows.has(other):
				LapSpy_water_read.lap("water_read:38")
				ways.append(step)
				LapSpy_water_read.lap("water_read:39")
				break
	LapSpy_water_read.lap("water_read:40")
	return ways[0] if ways.size() == 1 and absf(own.dot(ways[0])) < 1.0 - ALONG else Vector2.ZERO

static func bend(entering: Vector2, way: Vector2) -> Array[Vector2]:
	LapSpy_water_read.lap("water_read:43")
	var pace: float = entering.length()
	LapSpy_water_read.lap("water_read:44")
	var own: Vector2 = entering / pace
	LapSpy_water_read.lap("water_read:45")
	var result: Array[Vector2] = []
	LapSpy_water_read.lap("water_read:46")
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		LapSpy_water_read.lap("water_read:47")
		var by_entry: bool = corner.dot(own) < 0.0
		LapSpy_water_read.lap("water_read:48")
		var by_exit: bool = corner.dot(way) > 0.0
		LapSpy_water_read.lap("water_read:49")
		var direction: Vector2 = (own + way).normalized() if by_entry == by_exit else (own if by_entry else way)
		LapSpy_water_read.lap("water_read:50")
		result.append(direction * pace)
	LapSpy_water_read.lap("water_read:51")
	return result

static func flow_in(flows: Dictionary, layout: MapLayout, id: String) -> Vector2:
	LapSpy_water_read.lap("water_read:54")
	if flows.has(id):
		LapSpy_water_read.lap("water_read:55")
		var own: Vector3 = flows[id]
		LapSpy_water_read.lap("water_read:56")
		return Vector2(own.x, own.y) * own.z
	LapSpy_water_read.lap("water_read:57")
	var total := Vector2.ZERO
	LapSpy_water_read.lap("water_read:58")
	for side: int in range(4):
		LapSpy_water_read.lap("water_read:59")
		for other: String in layout.beside(id, side):
			LapSpy_water_read.lap("water_read:60")
			if flows.has(other):
				LapSpy_water_read.lap("water_read:61")
				var there: Vector3 = flows[other]
				LapSpy_water_read.lap("water_read:62")
				total += Vector2(there.x, there.y) * there.z
	LapSpy_water_read.lap("water_read:63")
	return total / 2.0 if total.length() > 0.001 else Vector2.ZERO

static func corners_in(flows: Dictionary, layout: MapLayout, id: String) -> Array[Vector2]:
	LapSpy_water_read.lap("water_read:66")
	var frame: StringName = layout.frame_of(id)
	LapSpy_water_read.lap("water_read:67")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_water_read.lap("water_read:68")
	var result: Array[Vector2] = []
	LapSpy_water_read.lap("water_read:69")
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		LapSpy_water_read.lap("water_read:70")
		var total := Vector2.ZERO
		LapSpy_water_read.lap("water_read:71")
		var count: int = 0
		LapSpy_water_read.lap("water_read:72")
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			LapSpy_water_read.lap("water_read:73")
			var room: String = id
			LapSpy_water_read.lap("water_read:74")
			if offset != Vector2i.ZERO:
				LapSpy_water_read.lap("water_read:75")
				room = ""
				LapSpy_water_read.lap("water_read:76")
				for other: String in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
					LapSpy_water_read.lap("water_read:77")
					if flows.has(other):
						LapSpy_water_read.lap("water_read:78")
						room = other
						LapSpy_water_read.lap("water_read:79")
						break
			LapSpy_water_read.lap("water_read:80")
			if room.is_empty():
				LapSpy_water_read.lap("water_read:81")
				continue
			LapSpy_water_read.lap("water_read:82")
			total += flow_in(flows, layout, room)
			LapSpy_water_read.lap("water_read:83")
			count += 1
		LapSpy_water_read.lap("water_read:84")
		result.append(total / float(maxi(count, 1)))
	LapSpy_water_read.lap("water_read:85")
	return result
