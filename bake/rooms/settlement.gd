class_name Settlement
extends RefCounted


const REACH: int = 2
const STACK_REACH: int = 3
const SETTLED_TERRAIN: Array[String] = ["CITY"]
const SETTLED_ICONS: Array[String] = ["town", "village"]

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


static func town_room(catalogue: MapCatalogue, overlay: MapOverlay, other: String, area: String, laid: MapLayout) -> bool:
	return catalogue.drawn(other) and (MapPresentation.built_room(catalogue, overlay, other, laid) or catalogue.field(other, "area", "") == area)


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
