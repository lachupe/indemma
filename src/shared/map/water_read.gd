class_name WaterRead
extends RefCounted

const ALONG: float = 0.9


static func field(catalogue: MapCatalogue) -> Dictionary:
	var held: Variant = catalogue.layout.get_meta("water_flow", {}) if catalogue.layout.has_meta("water_flow") else {}
	return (held as Dictionary).get("flows", {}) if held is Dictionary else {}

static func flow(catalogue: MapCatalogue, id: String) -> Vector2:
	return flow_in(field(catalogue), catalogue.layout, id)

static func corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	var way: Vector2 = way_on(catalogue, id)
	if way != Vector2.ZERO:
		return bend(flow(catalogue, id), way)
	return corners_in(field(catalogue), catalogue.layout, id)

static func way_on(catalogue: MapCatalogue, id: String) -> Vector2:
	var layout: MapLayout = catalogue.layout
	var flows: Dictionary = field(catalogue)
	if not flows.has(id) or layout.frame_of(id) == MapLayout.WORLD:
		return Vector2.ZERO
	var own: Vector2 = flow(catalogue, id).normalized()
	if own == Vector2.ZERO:
		return Vector2.ZERO
	var ways: Array[Vector2] = []
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			if flows.has(other):
				return Vector2.ZERO
		var step := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
		if own.dot(step) < -ALONG:
			continue
		for other: String in catalogue.known_targets(id, Grid.SIDES[side]):
			if flows.has(other):
				ways.append(step)
				break
	return ways[0] if ways.size() == 1 and absf(own.dot(ways[0])) < 1.0 - ALONG else Vector2.ZERO

static func bend(entering: Vector2, way: Vector2) -> Array[Vector2]:
	var pace: float = entering.length()
	var own: Vector2 = entering / pace
	var result: Array[Vector2] = []
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var by_entry: bool = corner.dot(own) < 0.0
		var by_exit: bool = corner.dot(way) > 0.0
		var direction: Vector2 = (own + way).normalized() if by_entry == by_exit else (own if by_entry else way)
		result.append(direction * pace)
	return result

static func flow_in(flows: Dictionary, layout: MapLayout, id: String) -> Vector2:
	if flows.has(id):
		var own: Vector3 = flows[id]
		return Vector2(own.x, own.y) * own.z
	var total := Vector2.ZERO
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			if flows.has(other):
				var there: Vector3 = flows[other]
				total += Vector2(there.x, there.y) * there.z
	return total / 2.0 if total.length() > 0.001 else Vector2.ZERO

static func corners_in(flows: Dictionary, layout: MapLayout, id: String) -> Array[Vector2]:
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var result: Array[Vector2] = []
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var total := Vector2.ZERO
		var count: int = 0
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			var room: String = id
			if offset != Vector2i.ZERO:
				room = ""
				for other: String in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
					if flows.has(other):
						room = other
						break
			if room.is_empty():
				continue
			total += flow_in(flows, layout, room)
			count += 1
		result.append(total / float(maxi(count, 1)))
	return result
