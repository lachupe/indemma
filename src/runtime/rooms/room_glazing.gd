class_name RoomGlazing
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

static func seen(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy.lap("room_glazing:5")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		LapSpy.lap("room_glazing:6")
		return false
	LapSpy.lap("room_glazing:7")
	var walls: Array[Dictionary] = RoomBuild.new(catalogue, overlay).bake_sides(id)
	LapSpy.lap("room_glazing:8")
	for side: int in range(walls.size()):
		LapSpy.lap("room_glazing:9")
		if not faces_room(catalogue, id, side) and in_house_wall(catalogue, id, side, walls[side]):
			LapSpy.lap("room_glazing:10")
			return true
	LapSpy.lap("room_glazing:11")
	return false

static func faces_room(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy.lap("room_glazing:14")
	for other: Variant in catalogue.layout.beside(id, side):
		LapSpy.lap("room_glazing:15")
		var other_id: String = str(other)
		LapSpy.lap("room_glazing:16")
		if other_id != id and catalogue.room_table.has(other_id) and BakedRooms.look_sky(catalogue, other_id) != BakedRooms.OPEN:
			LapSpy.lap("room_glazing:17")
			return true
	LapSpy.lap("room_glazing:18")
	return false

static func in_house_wall(catalogue: MapCatalogue, id: String, side: int, wall: Dictionary) -> bool:
	LapSpy.lap("room_glazing:21")
	if PropWallArt.plan_draws(catalogue, id, wall):
		LapSpy.lap("room_glazing:22")
		var finish := TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), id)
		LapSpy.lap("room_glazing:23")
		return not TypedRead.arr(TypedRead.dict(finish, "windows"), side).is_empty() and PropWallArt.outer_side(catalogue, id, side)
	LapSpy.lap("room_glazing:24")
	return PropWallArt.kit_glazed(catalogue, id, side)
