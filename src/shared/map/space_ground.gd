class_name SpaceGround
extends RefCounted

## The floor of a realised room of a miniature: `baked`, the bake's (LayoutLand.baked_floor()), else, with no bake or a space it did not see,
## the ground its space stands on (record["drawn"]["ground"], set by stand()) and the room's lift off it; NAN for any room that is not realised.
static func seated_floor(ground: GroundHeight, baked: float, id: String) -> float:
	var map: MapLayout = ground.layout()
	if not is_nan(baked) or map == null or not map.realised(id):
		return baked
	var drawn: Variant = map.space(map.space_of(id)).get("drawn")
	return float((drawn as Dictionary)["ground"]) + ground.raise_of(id) if drawn is Dictionary else NAN
