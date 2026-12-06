class_name RoomGround
extends RefCounted


static func holds(plate: Dictionary, at: Vector2, radius: float = PlateRim.PROP_RADIUS) -> bool:
	var middle: Vector2 = plate["c"]
	var rim: PackedFloat32Array = plate["r"]
	var offset: Vector2 = at - middle
	return offset.length() + radius <= PlateRim.radius_toward(rim, offset.angle()) - PlateRim.RIM_MARGIN + 0.0001

const MARSH_FROM: float = 0.5
static func is_marsh(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.layout.ground.marshiness(id) >= MARSH_FROM:
		return true
	var story: Variant = BakeFolder.heights_of() if BakeFolder.story_on() else null
	return TypedRead.arr(TypedRead.dict_of(story), "marsh_land").has(id)
