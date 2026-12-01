class_name SpaceGround
extends RefCounted

## The ground a space standing in the world with no realised room (a walled town, a house seen from outside: the bake gives levels to a
## miniature's rooms only) stands on: its front room's floor, or the mean of the land under its footprint's cells (place()'s `floor`).
static func unbaked(layout: MapLayout, record: Dictionary, front_room: String) -> float:
	var kind: String = str((record["level"] as Dictionary)["floor"])
	if kind == "room":
		return layout.ground.room_floor(front_room)
	if kind != "cells":
		return 0.0
	var total: float = 0.0
	var cells: int = 0
	var claimed: Dictionary = layout.claimed.cells.get(record["parent"], {})
	for cell: Vector3i in claimed:
		if claimed[cell] == record["id"]:
			total += layout.ground.at_cell(cell)
			cells += 1
	return total / cells if cells > 0 else 0.0

## The floor of a realised room of a miniature: `baked`, the bake's (LayoutLand.baked_floor()), else, with no bake or a space it did not see,
## the ground its space stands on (record["drawn"]["ground"], set by stand()) and the room's lift off it; NAN for any room that is not realised.
static func seated_floor(ground: GroundHeight, baked: float, id: String) -> float:
	var map: MapLayout = ground.layout()
	if not is_nan(baked) or map == null or not map.realised(id):
		return baked
	var drawn: Variant = map.space(map.space_of(id)).get("drawn")
	return float((drawn as Dictionary)["ground"]) + ground.raise_of(id) if drawn is Dictionary else NAN
