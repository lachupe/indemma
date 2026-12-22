class_name DeckSpans
extends RefCounted

const RAIL_ONLY_REACH: float = 1.0

static func deck_rects(turn: int, openings: Array, width: float) -> Array[Rect2]:
	var half: float = width / 2.0
	var length: float = ObjectBridges.DECK_LENGTH / 2.0
	if turn != 0:
		return [Rect2(-length, -half, length + half, width), Rect2(-half, half if turn > 0 else -length, width, length - half)]
	var rects: Array[Rect2] = [Rect2(-length, -half, 2.0 * length, width)]
	for row: Vector3 in openings:
		var reach: float = opening_reach(row)
		if not is_arm(row) or reach - half < 0.05:
			continue
		var middle: float = clampf((row.x + row.y) / 2.0, half - length, length - half)
		rects.append(Rect2(middle - half, half if row.z > 0.0 else -reach, width, reach - half))
	return rects

static func edge_openings(openings: Array, width: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for row: Vector3 in openings:
		if not is_arm(row):
			result.append(row)
	for arm: Rect2 in deck_rects(0, openings, width).slice(1):
		result.append(Vector3(arm.position.x, arm.end.x, signf(arm.get_center().y)))
	return result

static func opening_reach(row: Vector3) -> float:
	return absf(row.z)

static func is_arm(row: Vector3) -> bool:
	return opening_reach(row) > RAIL_ONLY_REACH

static func build_arms(parent: Node3D, look: String, openings: Array, width: float) -> void:
	for arm: Rect2 in deck_rects(0, openings, width).slice(1):
		var at: Vector2 = arm.get_center()
		ObjectBridges.build_arm(parent, str(ObjectBridges.TURN_LOOKS.get(look, look)), Vector3(at.x, 0.0, at.y),
			-signf(at.y) * PI / 2.0, arm.size.y / ObjectBridges.DECK_LENGTH, [], width)
