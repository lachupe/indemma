class_name SideGaps
extends RefCounted
## Unoccupied stretches just across a rectangle's side inside a partially occupied cell.
## Empty cells at the perimeter and cells claimed by a space are not layout gaps.

static func runs(layout: MapLayout, id: String, side: int, visible: Callable = Callable()) -> Array[Vector2]:
	var rect: Rect2 = layout.rect_of(id)
	var span: Vector2 = Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)
	var edge: float = rect.position.x if side == 0 else rect.end.x if side == 2 else rect.end.y if side == 1 else rect.position.y
	var across: float = edge + (-0.001 if side in [0, 3] else 0.001)
	var cuts: Array[float] = [span.x, span.y]
	for cell_line: int in range(floori(span.x + 0.5), ceili(span.y + 0.5)):
		var at: float = cell_line + 0.5
		if at > span.x and at < span.y:
			cuts.append(at)
	cuts.sort()
	var frame: StringName = layout.frame_of(id)
	var level: int = layout.storey_of(id)
	var footprints: Dictionary = SpaceNesting.footprints(layout, frame)
	var candidates: Array[String] = []
	for k: int in range(cuts.size() - 1):
		var mid: float = (cuts[k] + cuts[k + 1]) * 0.5
		var point: Vector2 = Vector2(across, mid) if side % 2 == 0 else Vector2(mid, across)
		var cell: Vector3i = RectIndex.cell_at(point, level)
		if footprints.has(cell):
			continue
		for other: String in layout.rooms_at(frame, cell):
			if other != id and not layout.deathtrap(other) and layout.ground.same_band(id, other) \
					and (not visible.is_valid() or TypedRead.flag_of(visible.call(other))) and not candidates.has(other):
				candidates.append(other)
	# A corner of a room may occupy the cell without reaching this side. Its projected
	# interval still cuts the side so the diagnostic covers exactly the empty stretch.
	for other: String in candidates:
		var shared: Vector2 = RectIndex.overlap(layout, id, other, side)
		for at: float in [shared.x, shared.y]:
			if at > span.x and at < span.y:
				cuts.append(at)
	cuts.sort()
	var result: Array[Vector2] = []
	for k: int in range(cuts.size() - 1):
		if cuts[k + 1] - cuts[k] <= MapLayout.RECT_EPSILON:
			continue
		var mid: float = (cuts[k] + cuts[k + 1]) * 0.5
		var point: Vector2 = Vector2(across, mid) if side % 2 == 0 else Vector2(mid, across)
		var cell: Vector3i = RectIndex.cell_at(point, level)
		if footprints.has(cell):
			continue
		var occupied: bool = false
		var covered: bool = false
		for other: String in layout.rooms_at(frame, cell):
			if other == id or layout.deathtrap(other) or not layout.ground.same_band(id, other) \
					or (visible.is_valid() and not TypedRead.flag_of(visible.call(other))):
				continue
			occupied = true
			covered = covered or layout.rect_of(other).grow(MapLayout.RECT_EPSILON).has_point(point)
		if occupied and not covered:
			if not result.is_empty() and is_equal_approx(result[result.size() - 1].y, cuts[k]):
				result[result.size() - 1].y = cuts[k + 1]
			else:
				result.append(Vector2(cuts[k], cuts[k + 1]))
	return result

## Keep openings intact; subdivide only the plain boundary pieces intersecting a gap.
static func mark(pieces: Array[Dictionary], gaps: Array[Vector2]) -> Array[Dictionary]:
	if gaps.is_empty():
		return pieces
	var result: Array[Dictionary] = []
	for piece: Dictionary in pieces:
		if not TypedRead.arr(piece, "rooms").is_empty() or TypedRead.flag(piece, "way") or TypedRead.flag(piece, "open") or TypedRead.flag(piece, "closed"):
			result.append(piece)
			continue
		# Cut where a gap begins or ends, a gap's end a sliver from the piece's own snapped onto it: every piece is kept
		# whole, end to end, however short (FIX.252: a sliver dropped here left the side open there).
		var at_gaps: Array[float] = []
		for gap: Vector2 in gaps:
			at_gaps.append(gap.x)
			at_gaps.append(gap.y)
		var cuts: Array[float] = RoomFacts.cut_points(at_gaps, TypedRead.num(piece, "from"), TypedRead.num(piece, "to"), MapLayout.RECT_EPSILON)
		for k: int in range(cuts.size() - 1):
			var split: Dictionary = piece.duplicate()
			split["from"] = cuts[k]
			split["to"] = cuts[k + 1]
			var mid: float = (cuts[k] + cuts[k + 1]) * 0.5
			for gap: Vector2 in gaps:
				if gap.x <= mid and mid <= gap.y:
					split["unclaimed"] = true
			result.append(split)
	return result
