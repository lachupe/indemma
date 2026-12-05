class_name WaterRead
extends RefCounted


static func field(catalogue: MapCatalogue) -> Dictionary:
	var held: Variant = catalogue.layout.get_meta("water_flow", {}) if catalogue.layout.has_meta("water_flow") else {}
	return (held as Dictionary).get("flows", {}) if held is Dictionary else {}

static func flow(catalogue: MapCatalogue, id: String) -> Vector2:
	return flow_in(field(catalogue), catalogue.layout, id)

static func corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	return corners_in(field(catalogue), catalogue.layout, id)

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
