class_name RoomBands
extends RefCounted
const LapSpy_room_bands = preload("res://tools/lap_spy.gd")

const SLOPED_BANK: float = 0.25
const STEEP_BANK: float = 0.7
const MAX_BANK_LEAN: float = deg_to_rad(30.0)
const MAX_HEDGE_LEAN: float = deg_to_rad(15.0)

static func side_facts(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> Dictionary:
	LapSpy_room_bands.lap("room_bands:10")
	var piece: Dictionary = view._piece
	LapSpy_room_bands.lap("room_bands:11")
	if catalogue == null and piece.is_empty() and side >= 0 and side < view.built_facts.side_facts.size():
		LapSpy_room_bands.lap("room_bands:12")
		return view.built_facts.side_facts[side]
	LapSpy_room_bands.lap("room_bands:13")
	catalogue = catalogue if catalogue != null else view.room_build.catalogue if view.room_build != null else null
	LapSpy_room_bands.lap("room_bands:14")
	if catalogue == null:
		LapSpy_room_bands.lap("room_bands:15")
		return {}
	LapSpy_room_bands.lap("room_bands:16")
	var beside: Array = piece["rooms"] if not piece.is_empty() else catalogue.layout.beside(view.id, side)
	LapSpy_room_bands.lap("room_bands:17")
	return BakedEdges.side_facts_on(catalogue, view.id, side, beside)

static func side_style(view: MapRoomView, side: int, kind: String) -> Dictionary:
	LapSpy_room_bands.lap("room_bands:20")
	return BakedEdges.side_style_of(side_facts(view, side), kind)

static func open_country(view: MapRoomView, side: int) -> bool:
	LapSpy_room_bands.lap("room_bands:23")
	return view.sky == BakedRooms.OPEN and not view.indoor and not view.terrain in ["CITY", "INDOORS", "TUNNEL", "CAVERN"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and NatureKit.available()

static func line_wander(spot: Vector2) -> float:
	LapSpy_room_bands.lap("room_bands:27")
	return smoothstep(0.3, 0.7, ReliefMaths.cliff_noise(spot * 0.5 + Vector2(-63.0, 29.0)))

static func slope_up(slope: Vector3, max_lean: float) -> Vector3:
	LapSpy_room_bands.lap("room_bands:30")
	var up: Vector3 = (Vector3.UP - slope).normalized()
	LapSpy_room_bands.lap("room_bands:31")
	var lean: float = Vector3.UP.angle_to(up)
	LapSpy_room_bands.lap("room_bands:32")
	if lean > max_lean:
		LapSpy_room_bands.lap("room_bands:33")
		up = Vector3.UP.slerp(up, max_lean / lean)
	LapSpy_room_bands.lap("room_bands:34")
	return up

static func map_point(view: MapRoomView, point: Vector3) -> Vector2:
	LapSpy_room_bands.lap("room_bands:37")
	var cell: Vector3i = view.cell()
	LapSpy_room_bands.lap("room_bands:38")
	var at: Vector3 = view.segment * point
	LapSpy_room_bands.lap("room_bands:39")
	return Vector2(cell.x * Grid.SIZE + at.x, -cell.y * Grid.SIZE + at.z)
