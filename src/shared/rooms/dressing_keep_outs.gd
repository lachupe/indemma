class_name DressingKeepOuts
extends RefCounted

const ROOF_SEARCH: int = 2
const TRUNK_ROOM: float = 1.0
const ALOFT: JSON = preload("res://data/props/aloft_tree.json")

var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var roofed: Array[Rect2] = []
var roofed_spans: Array[Vector2] = []
var floor_height: float = 0.0
var middle := Vector2.ZERO
var drawn := Vector2.ONE
var clearing: Dictionary = {}

static func of(catalogue: MapCatalogue, id: String, kept: Array[Rect2], room_roads: Dictionary, relief_scale: float = 1.0) -> DressingKeepOuts:
	var out := DressingKeepOuts.new()
	out.roads = room_roads
	out.kept_clear = kept.duplicate()
	out.middle = catalogue.layout.centre_of(id)
	out.drawn = catalogue.layout.dims_of(id) * relief_scale
	out.clearing = clearing_of(id)
	if catalogue.layout.frame_of(id) == MapLayout.WORLD:
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(id))
		out.roofed = roofed_near(catalogue, id)
		for other: String in roofed_rooms(catalogue, id):
			out.roofed_spans.append(span_of(catalogue.layout, other))
		for flet: String in flets_above(catalogue, id):
			out.roofed.append(catalogue.layout.rect_of(flet))
			out.roofed_spans.append(span_of(catalogue.layout, flet))
	else:
		for upper: String in roads_above(catalogue, id):
			out.roofed.append(catalogue.layout.rect_of(upper))
			out.roofed_spans.append(Vector2(height_of(catalogue.layout, id), height_of(catalogue.layout, upper)))
	if not out.roofed.is_empty():
		out.floor_height = height_of(catalogue.layout, id)
	return out

static func roads_above(catalogue: MapCatalogue, id: String) -> Array[String]:
	var layout := catalogue.layout
	var frame := layout.frame_of(id)
	var out: Array[String] = []
	if frame == MapLayout.WORLD or not TypedRead.dict(layout.space(frame), "entry").has("hillside"):
		return out
	if not hillside_road(catalogue, id):
		return out
	for upper: String in catalogue.known_targets(id, "up"):
		if layout.frame_of(upper) != frame or layout.storey_of(upper) != layout.storey_of(id) + 1:
			continue
		if layout.rect_of(id).intersects(layout.rect_of(upper)) and hillside_road(catalogue, upper):
			out.append(upper)
	return out

static func hillside_road(catalogue: MapCatalogue, id: String) -> bool:
	return BakedRooms.sky(catalogue, id) == BakedRooms.OPEN and BakedRooms.word(catalogue, id, "floor_terrain") == "ROAD" \
		and not BakedRooms.flag(catalogue, id, "bridge") and not BakedRooms.flag(catalogue, id, "aloft")

static func roofed_near(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for other: String in roofed_rooms(catalogue, id):
		out.append(catalogue.layout.rect_of(other))
	return out

static func roofed_rooms(catalogue: MapCatalogue, id: String) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var out: Array[String] = []
	var cell: Vector3i = layout.cell_of(id)
	var seen: Dictionary[String, bool] = {id: true}
	for dx: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
		for dy: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
			for other: String in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x + dx, cell.y + dy, cell.z)):
				if seen.has(other):
					continue
				seen[other] = true
				if BakedRooms.sky(catalogue, other) == BakedRooms.ROOFED and at_height(layout, id, other):
					out.append(other)
	return out

static func flets_above(catalogue: MapCatalogue, id: String) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var out: Array[String] = []
	var cell: Vector3i = layout.cell_of(id)
	var areas := ALOFT.data["kept_areas"] as Array
	var here: float = height_of(layout, id)
	for dx: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
		for dy: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
			for dz: int in range(ROOF_SEARCH + 1):
				for other: String in layout.rooms_at(MapLayout.WORLD, cell + Vector3i(dx, dy, dz)):
					if other != id and not out.has(other) and areas.has(catalogue.field(other, "area", "")) \
							and BakedRooms.flag(catalogue, other, "aloft") and height_of(layout, other) > here:
						out.append(other)
	return out

static func span_of(layout: MapLayout, id: String) -> Vector2:
	var base: float = height_of(layout, id)
	return Vector2(base, base + Grid.LEVEL_HEIGHT * layout.scale_of(id))

static func height_of(layout: MapLayout, id: String) -> float:
	return 0.0 if layout.ground == null else layout.ground.stand_height(id)

static func at_height(layout: MapLayout, id: String, other: String) -> bool:
	return layout.frame_of(id) == layout.frame_of(other) and layout.storey_of(id) == layout.storey_of(other) \
		and str(layout.elevation_record(other).get("kind", "")) != "tree"

static func is_tree(group: String, light: bool) -> bool:
	return group.begins_with("tree") or NatureKit.is_kit_tree(group, light)

func apply(groups: Dictionary[String, Array], light: bool) -> void:
	apply_standing(groups, light)
	drop_under_roofs(groups, light)

static func clearing_of(id: String) -> Dictionary:
	var stands := TypedRead.dict(ALOFT.data, "ground_stands")
	for key: Variant in stands:
		var row := TypedRead.dict(stands, str(key))
		if TypedRead.text(row, "room") == id:
			return TypedRead.dict(row, "clearing")
	return {}

static func cleared(plan: Dictionary, at: Vector2, reach: float, tree: bool) -> bool:
	if plan.is_empty():
		return false
	var ring: float = TypedRead.num(plan, "ring")
	if not tree:
		return at.length() + reach > TypedRead.num(plan, "soft") and at.length() - reach < ring
	if at.length() < ring + TRUNK_ROOM:
		return true
	var window := TypedRead.dict(plan, "window")
	var ahead := Vector2.from_angle(deg_to_rad(TypedRead.num(window, "turn")))
	return at.dot(ahead) > 0.0 and absf(at.cross(ahead)) < TypedRead.num(window, "half") + TRUNK_ROOM

func drop_under_roofs(groups: Dictionary[String, Array], light: bool) -> void:
	for group: String in groups:
		groups[group] = standing_under_roofs(group, groups[group], light).map(func(i: int) -> Transform3D: return groups[group][i])

func standing_under_roofs(group: String, poses: Array, light: bool) -> Array[int]:
	var out: Array[int] = []
	var judged: bool = not roofed.is_empty() and is_tree(group, light)
	for i: int in range(poses.size()):
		if not judged or not under_a_roof(group, poses[i], light):
			out.append(i)
	return out

func under_a_roof(group: String, at: Transform3D, light: bool) -> bool:
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE * drawn.x, middle.y - at.origin.z / Grid.SIZE * drawn.y)
	var rise: float = floor_height + at.origin.y
	var top: float = rise + NatureKit.height_of(group, light) * at.basis.y.length()
	var per_metre := Vector2(Grid.SIZE / maxf(drawn.x, 0.001), Grid.SIZE / maxf(drawn.y, 0.001))
	for i: int in roofed.size():
		var span: Vector2 = roofed_spans[i]
		if top <= span.x or rise >= span.y:
			continue
		var rect: Rect2 = roofed[i]
		var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)) * per_metre
		if gap.length_squared() < crown * crown:
			return true
	return false

func apply_standing(groups: Dictionary[String, Array], light: bool) -> void:
	if not clearing.is_empty():
		for group: String in groups:
			var tree: bool = is_tree(group, light)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
				return not cleared(clearing, Vector2(at.origin.x, at.origin.z), reach, tree))
	if not roads.is_empty():
		for group: String in groups:
			if group in TerrainPlacing.GROUND_PIECES:
				continue
			var tree: bool = is_tree(group, light)
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return RoadLines.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	if not kept_clear.is_empty():
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT)
				for rect: Rect2 in kept_clear:
					if rect.grow(reach).has_point(Vector2(at.origin.x, at.origin.z)):
						return false
				return true)
	if not cut.is_empty():
		for group: String in groups:
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT) / Grid.SIZE
				var point := Vector2(middle.x + at.origin.x / Grid.SIZE, middle.y - at.origin.z / Grid.SIZE)
				for foot: Rect2 in cut:
					if foot.grow(reach).has_point(point):
						return false
				return true)
