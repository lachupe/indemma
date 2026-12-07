class_name SpaceGround
extends RefCounted

static func seated_floor(ground: GroundHeight, baked: float, id: String) -> float:
	var map: MapLayout = ground.layout()
	if not is_nan(baked) or map == null or not map.realised(id):
		return baked
	var drawn: Variant = map.space(map.space_of(id)).get("drawn")
	return float((drawn as Dictionary)["ground"]) + ground.raise_of(id) if drawn is Dictionary else NAN
