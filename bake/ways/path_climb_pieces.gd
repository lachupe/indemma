class_name PathClimbPieces
extends RefCounted


const ACROSS: float = 4.0

static func pieces(catalogue: MapCatalogue, _overlay: MapOverlay, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	if layout == null or not layout.paths_drawn:
		return found
	var sides: Dictionary[int, bool] = {}
	for record: PathRecord in layout.paths_touching(id):
		if not record.steep or record.climb.is_empty() or str(record.climb.get("room", "")) != id:
			continue
		var side: int = int(record.climb["side"])
		if sides.has(side) or not MapPresentation.path_shown(catalogue, record):
			continue
		sides[side] = true
		var rise: float = float(record.climb["rise"])
		var a: Vector3 = layout.ground.edge_point(id, side)
		var middle: Vector2 = layout.rect_of(id).get_center()
		var out := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var past: Vector2 = (middle + out * (layout.rect_of(id).size * 0.5)) * Grid.SIZE + out * ACROSS
		var land: bool = layout.ground.land_holds(id)
		var b := Vector3(past.x, layout.ground.at(past.x, -past.y) if land else a.y + rise, -past.y)
		var pair: Array = [record.from, record.to]
		pair.sort()
		var way: Dictionary = GroundWays.between(layout, a, b, land, "", false, false, false, false, "", true, "|".join(PackedStringArray(pair)))
		GroundWays.look_of(way, "", RoomWords.joined(catalogue, id),
			"%s#%d" % [id, side])
		found.append({"side": side, "direction": "up" if rise >= 0.0 else "down", "way": way, "record": record})
	return found
