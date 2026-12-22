class_name ReliefScale
extends RefCounted


const LOWEST: float = 0.70
const HIGHEST: float = 1.0

static func asked(entry: Variant) -> float:
	if not entry is Dictionary or not OverlaySchema.finite_number((entry as Dictionary).get("relief_scale")):
		return 1.0
	return clampf(float(entry["relief_scale"]), LOWEST, HIGHEST)

static func eligible(layout: MapLayout, id: String) -> bool:
	if not layout.room_table.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.space_of(id) != MapLayout.WORLD:
		return false
	if layout.realised(id) or layout.group_of(id) != MapLayout.WORLD:
		return false
	if layout.rects.sizes.has(id) or layout.rects.centres.has(id) or layout.rects.scales.has(id):
		return false
	return SpaceRead.fronts_from(layout, id).is_empty()

static func apply(layout: MapLayout, overlay: MapOverlay) -> void:
	if overlay == null:
		return
	var rooms: Dictionary = overlay.rooms()
	for key: Variant in rooms:
		var scale: float = asked(rooms[key])
		if scale >= HIGHEST - ReliefMaths.NONE_EPSILON:
			continue
		var id: String = str(key)
		if eligible(layout, id):
			layout.rects.scales[id] = scale

static func lone(layout: MapLayout, id: String) -> bool:
	if of(layout, id) >= HIGHEST - ReliefMaths.NONE_EPSILON:
		return false
	for side: int in range(4):
		for other: Variant in layout.beside(id, side):
			if of(layout, str(other)) < HIGHEST - ReliefMaths.NONE_EPSILON and layout.storey_of(str(other)) == layout.storey_of(id):
				return false
	return true

static func of(layout: MapLayout, id: String) -> float:
	if not BuildClock.on:
		return _of_body(layout, id)
	var clock_at: int = BuildClock.enter()
	var result: float = _of_body(layout, id)
	BuildClock.leave(&"ReliefScale.of", clock_at)
	return result

static func _of_body(layout: MapLayout, id: String) -> float:
	if layout.rects.scales.is_empty() or not layout.rects.scales.has(id) or layout.rects.sizes.has(id) or layout.rects.centres.has(id):
		return 1.0
	if layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD or not is_nan(RoomPositions.hand_scale(layout, id)):
		return 1.0
	return layout.rects.scales[id]
