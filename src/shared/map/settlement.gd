class_name Settlement
extends RefCounted

# Whether a place of the world is inside a settlement (the user, 2026-10-17: "why are there two houses drawn in the air?
# This is not a city, not a village, rocks and mountain. This needs to be fixed, as an error class"). One rule for
# everything that stands for a building: a vacated cell's closed house (SpaceNesting.holes()), a portal's house or hut
# (PortalIcon: outside a settlement it is a rough cabin set into the slope). A place is in a settlement where its own
# cell is CITY, or at least two CITY rooms stand within REACH cells of it, or a town or village footprint (a space
# whose icon is "town" or "village") lies within REACH cells.

const REACH: int = 2
## How many storeys over and under a room town_stacked() looks for a room standing over or across it. The bake's rule is
## side_city.stacked_town(); keep the two alike.
const STACK_REACH: int = 3
const SETTLED_TERRAIN: Array[String] = ["CITY"]
const SETTLED_ICONS: Array[String] = ["town", "village"]

## Whether `cell` of the world frame is in a settlement.
static func settled(layout: MapLayout, cell: Vector3i, frame: StringName = MapLayout.WORLD) -> bool:
	var city: int = 0
	var claims: Dictionary = SpaceNesting.footprints(layout, frame)
	for dx: int in range(-REACH, REACH + 1):
		for dy: int in range(-REACH, REACH + 1):
			var near := Vector3i(cell.x + dx, cell.y + dy, cell.z)
			for room: String in layout.rooms_at(frame, near):
				if layout.terrain_of(room) in SETTLED_TERRAIN:
					city += 1
					if dx == 0 and dy == 0 or city >= 2:
						return true
			var claimed: Variant = claims.get(near)
			if claimed != null and str(layout.space(StringName(str(claimed))).get("icon", "")) in SETTLED_ICONS:
				return true
	return false


## Whether a room across a side belongs to the town of `area`: drawn, and built or of the same area.
static func town_room(catalogue: MapCatalogue, overlay: MapOverlay, other: String, area: String, laid: MapLayout) -> bool:
	return catalogue.drawn(other) and (MapPresentation.built_room(catalogue, overlay, other, laid) or catalogue.field(other, "area", "") == area)


## Whether town rooms stand across a side at another storey, or over the room's own rectangle (a bridge over a street,
## Tharbad's 11526 over 11575): the side then looks under the town, not out of it.
static func town_stacked(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, area: String, laid: MapLayout) -> bool:
	var rect: Rect2 = laid.rect_of(id)
	var storey: int = laid.storey_of(id)
	var frame: StringName = laid.frame_of(id)
	var offset: Vector3i = Grid.OFFSETS[side]
	var probe: Rect2 = Rect2(rect.position + Vector2(maxf(offset.x, 0.0) * rect.size.x + minf(offset.x, 0.0) * 0.5, maxf(offset.y, 0.0) * rect.size.y + minf(offset.y, 0.0) * 0.5),
			Vector2(rect.size.x if offset.x == 0 else 0.5, rect.size.y if offset.y == 0 else 0.5))
	for other_storey: int in range(storey - STACK_REACH, storey + STACK_REACH + 1):
		if other_storey == storey:
			continue
		for other: String in laid.taken_by(probe, frame, other_storey) + (laid.taken_by(rect, frame, other_storey) if other_storey > storey else []):
			if town_room(catalogue, overlay, other, area, laid):
				return true
	return false
