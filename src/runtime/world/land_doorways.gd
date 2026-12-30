class_name LandDoorways
extends RefCounted

const KEPT: StringName = &"land_doorways"
const JAMB: float = 0.05

static func of(catalogue: MapCatalogue, id: String, rect: Rect2, floor_y: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gap: Array in gaps_of(catalogue, id):
		var side: int = gap[0]
		var opening: Vector3 = gap[1]
		var middle: float = (rect.get_center().x if side % 2 == 1 else rect.get_center().y) + opening.x
		out.append({"axis": side % 2, "plane": [rect.position.x, rect.position.y, rect.end.x, rect.end.y][side],
			"from": middle - opening.y - JAMB, "to": middle + opening.y + JAMB, "low": floor_y, "high": floor_y + opening.z + RoomFaces.FACE_TOE})
	return out

static func gaps_of(catalogue: MapCatalogue, id: String) -> Array:
	var layout: MapLayout = catalogue.layout
	var stamp: Array = [layout.get_instance_id(), layout.version, layout.places.version, layout.surface_version, layout.realised(id),
		WayRecords.of(catalogue).get_instance_id(), BakedEdges.of(catalogue).get_instance_id()]
	var held: Variant = catalogue.derived_get(KEPT, id)
	if held is Dictionary and held["stamp"] == stamp and (held["asked"] as Array).all(
			func(answer: Array) -> bool: return kept(catalogue, answer[0], answer[1]) == answer[2]):
		return held["gaps"]
	var gaps: Array = []
	var asked: Array = []
	var steps: Array[Dictionary] = [] as Array[Dictionary]
	if not layout.ground.surfaced(id):
		FrameBudget.begin(&"z.steps_across")
		steps = MapRoomView.steps_across(catalogue, id, layout.realised(id))
		FrameBudget.end(&"z.steps_across")
	for side: int in range(steps.size()):
		var step: Dictionary = steps[side]
		if not bool(step.get("face", false)):
			continue
		for owner: Variant in MapRoomView.step_neighbours(catalogue, id, side, step) + [id]:
			var facing: String = Grid.SIDES[side if owner == id else (side + 2) % 4]
			if DiscoveryPolicy.row_conceals(WayRecords.side_row(catalogue, str(owner), facing)):
				asked.append([str(owner), facing, kept(catalogue, str(owner), facing)])
		FrameBudget.begin(&"z.openings")
		var openings := MapRoomView.step_openings(catalogue, id, side, step)
		FrameBudget.end(&"z.openings")
		for opening: Vector3 in openings:
			if opening.z > 0.0:
				gaps.append([side, opening])
	catalogue.derived_set(KEPT, id, {"stamp": stamp, "asked": asked, "gaps": gaps})
	return gaps

static func kept(catalogue: MapCatalogue, room: String, facing: String) -> bool:
	return HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, room, facing), room)
