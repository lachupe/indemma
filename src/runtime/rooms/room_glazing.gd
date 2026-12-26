class_name RoomGlazing
extends RefCounted

static func seen(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return false
	var walls: Array[Dictionary] = RoomBuild.new(catalogue, overlay).bake_sides(id)
	for side: int in range(walls.size()):
		if not faces_room(catalogue, id, side) and (in_house_wall(catalogue, id, side, walls[side])
				or RoomWindows.drawn_on(catalogue, id, side, walls[side])):
			return true
	return false

static func faces_room(catalogue: MapCatalogue, id: String, side: int) -> bool:
	for other: Variant in catalogue.layout.beside(id, side):
		var other_id: String = str(other)
		if other_id != id and catalogue.room_table.has(other_id) and BakedRooms.look_sky(catalogue, other_id) != BakedRooms.OPEN:
			return true
	return false

static func in_house_wall(catalogue: MapCatalogue, id: String, side: int, wall: Dictionary) -> bool:
	if PropWallArt.plan_draws(catalogue, id, wall):
		var finish := TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), id)
		return not TypedRead.arr(TypedRead.dict(finish, "windows"), side).is_empty() and PropWallArt.outer_side(catalogue, id, side)
	return PropWallArt.piece_parts(catalogue, id, side).any(func(part: Dictionary) -> bool: return str(part["kind"]) == "window")
