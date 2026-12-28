class_name RoomBands
extends RefCounted

const SLOPED_BANK: float = 0.25
const STEEP_BANK: float = 0.7
const MAX_BANK_LEAN: float = deg_to_rad(30.0)
const MAX_HEDGE_LEAN: float = deg_to_rad(15.0)

static func side_facts(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> Dictionary:
	var piece: Dictionary = view._piece
	if catalogue == null and piece.is_empty() and side >= 0 and side < view.built_facts.side_facts.size():
		return view.built_facts.side_facts[side]
	catalogue = catalogue if catalogue != null else view.room_build.catalogue if view.room_build != null else null
	if catalogue == null:
		return {}
	var beside: Array = piece["rooms"] if not piece.is_empty() else catalogue.layout.beside(view.id, side)
	return BakedEdges.side_facts_on(catalogue, view.id, side, beside)

static func side_style(view: MapRoomView, side: int, kind: String) -> Dictionary:
	return BakedEdges.side_style_of(side_facts(view, side), kind)

static func open_country(view: MapRoomView, side: int) -> bool:
	return view.sky == BakedRooms.OPEN and not view.indoor and not view.terrain in ["CITY", "INDOORS", "TUNNEL", "CAVERN"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and NatureKit.available()

static func line_wander(spot: Vector2) -> float:
	return smoothstep(0.3, 0.7, ReliefMaths.cliff_noise(spot * 0.5 + Vector2(-63.0, 29.0)))

static func slope_up(slope: Vector3, max_lean: float) -> Vector3:
	var up: Vector3 = (Vector3.UP - slope).normalized()
	var lean: float = Vector3.UP.angle_to(up)
	if lean > max_lean:
		up = Vector3.UP.slerp(up, max_lean / lean)
	return up

static func map_point(view: MapRoomView, point: Vector3) -> Vector2:
	var cell: Vector3i = view.cell()
	var at: Vector3 = view.segment * point
	return Vector2(cell.x * Grid.SIZE + at.x, -cell.y * Grid.SIZE + at.z)
