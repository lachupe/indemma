class_name ElevationRead
extends RefCounted

const SAME: float = 0.05

const PROBE: float = 0.03

const CLIFF_REACH: Vector3 = Vector3(0.6, 0.2, 4.0)

const CLIFF_FORWARD: float = 1.8

const CLIFF_SHOULDER: Vector2 = Vector2(0.8, 4.0)

const CLIFF_SHOULDER_PLAIN: float = 0.8

const FALL_REACH: float = 1.0

static func whole_cells(layout: MapLayout, id: String) -> bool:
	var rect: Rect2 = layout.rect_of(id)
	for value: float in [rect.position.x + 0.5, rect.position.y + 0.5, rect.size.x, rect.size.y]:
		if absf(value - roundf(value)) > 0.001:
			return false
	return true

static func takes_grade(layout: MapLayout, id: String) -> bool:
	var ground: StringName = layout.drawn_frame(layout.space_of(id))
	return ground != MapLayout.WORLD and StringName(layout.space(ground).get("parent", MapLayout.WORLD)) == MapLayout.WORLD

static func instance_grade(layout: MapLayout, id: String, entry: Dictionary) -> float:
	return float(entry.get("instance_grade", 0.0)) if takes_grade(layout, id) else 0.0

static func on_grid(layout: MapLayout, id: String) -> bool:
	return layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0

static func by_cell(layout: MapLayout, id: String) -> bool:
	if not BuildClock.on:
		return _by_cell_body(layout, id)
	var clock_at: int = BuildClock.enter()
	var result: bool = _by_cell_body(layout, id)
	BuildClock.leave(&"ElevationRead.by_cell", clock_at)
	return result

static func _by_cell_body(layout: MapLayout, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	if not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)):
		return false
	var frame: StringName = layout.frame_of(id)
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				if not whole_cells(layout, str(other)):
					return false
	return true

static func rooms_holding(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	if not BuildClock.on:
		return _rooms_holding_body(layout, frame, storey, point)
	var clock_at: int = BuildClock.enter()
	var result: Array = _rooms_holding_body(layout, frame, storey, point)
	BuildClock.leave(&"ElevationRead.rooms_holding", clock_at)
	return result

static func _rooms_holding_body(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	var found: Array = []
	for other: Variant in layout.rooms_at(frame, RectIndex.cell_at(point, storey)):
		if layout.rect_of(str(other)).has_point(point):
			found.append(other)
	return found

static func standing_in(layout: MapLayout, there: Array, asker: String) -> String:
	return LandRead.facing_in(layout, asker, there)

static func water_level(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD \
		and layout.terrain_of(id) in Vocab.terrain("open_water") and absf(layout.ground.raise_of(id)) <= SAME and not layout.is_deck(id)

static func level_floor(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and layout.built_or_dug(id) \
		and absf(layout.ground.raise_of(id)) <= SAME and not layout.deathtrap(id)

static func joined_across(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	return other in ExitRule.of_room(catalogue.rooms, id, Grid.SIDES[side]) \
		or id in ExitRule.of_room(catalogue.rooms, other, Grid.SIDES[(side + 2) % 4])

static func eased_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LandRead.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LandRead.border_way(layout, str(pair[0]), "up")
		if bool(way.get("eased", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false

static func ledge_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LandRead.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LandRead.border_way(layout, str(pair[0]), "up")
		if bool(way.get("ledge", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false
