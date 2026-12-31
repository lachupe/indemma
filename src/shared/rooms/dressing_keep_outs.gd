class_name DressingKeepOuts
extends RefCounted

const ROOF_SEARCH: int = 2
const TRUNK_ROOM: float = 1.0
const ALOFT: JSON = preload("res://data/props/aloft_tree.json")
const THROUGH_DECKS: String = "mallorn"
const FLET_CLEAR_HALF: float = 8.05
const DECK_MIDDLE: float = 3.0
const DECK_LANE: float = 1.2
const LADDER_ROOM: float = 0.6
const TRUNK_SHARE: float = 0.07
const BARK_GAP: float = 0.1
const CROWN_BASE: float = 0.45
const HEAD_ROOM: float = 2.5
const CROWN_RISE_MOST: float = 2.0
const MALLORN_RAISE: float = 1.15

var roads: Dictionary = {}
var kept_clear: Array[Rect2] = []
var cut: Array[Rect2] = []
var roofed: Array[Rect2] = []
var roofed_spans: Array[Vector2] = []
var flets: Array[Dictionary] = []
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
			out.flets.append({"rect": catalogue.layout.rect_of(flet), "span": span_of(catalogue.layout, flet),
				"middle": catalogue.layout.centre_of(flet), "dims": catalogue.layout.dims_of(flet), "ladder": ladder_of(catalogue, flet)})
	else:
		for upper: String in roads_above(catalogue, id):
			out.roofed.append(catalogue.layout.rect_of(upper))
			out.roofed_spans.append(Vector2(height_of(catalogue.layout, id), height_of(catalogue.layout, upper)))
	if not out.roofed.is_empty() or not out.flets.is_empty():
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

static func ladder_of(catalogue: MapCatalogue, flet: String) -> Rect2:
	var anchor: Dictionary = RoomAnchors.placed_ways(catalogue, flet, ["down"]).get("down", {})
	if anchor.is_empty():
		return Rect2()
	if WayShape.has_down_opening(anchor):
		return RoomSpots.hole_rect(anchor)
	var at: Vector3 = WayShape.point(anchor)
	return Rect2(Vector2(at.x, at.z), Vector2.ZERO).grow(DECK_LANE)

static func trunk_radius(height: float) -> float:
	return height * TRUNK_SHARE + BARK_GAP

static func on_deck(spot: Vector2, radius: float) -> bool:
	return maxf(absf(spot.x), absf(spot.y)) < FLET_CLEAR_HALF + radius

static func in_the_way(spot: Vector2, radius: float, ladder: Rect2) -> bool:
	if not on_deck(spot, radius):
		return false
	if spot.length() < DECK_MIDDLE + radius or minf(absf(spot.x), absf(spot.y)) < DECK_LANE + radius:
		return true
	return ladder.has_area() and ladder.grow(radius + LADDER_ROOM).has_point(spot)

static func deck_spot(point: Vector2, flet_middle: Vector2, flet_dims: Vector2) -> Vector2:
	return (point - flet_middle) / flet_dims.max(Vector2(0.001, 0.001)) * Grid.SIZE * Vector2(1.0, -1.0)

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
	var judged: bool = not (roofed.is_empty() and flets.is_empty()) and is_tree(group, light)
	var through: bool = judged and group.contains(THROUGH_DECKS)
	for i: int in range(poses.size()):
		if through:
			poses[i] = lifted_over_decks(group, poses[i], light)
		if not judged or not under_a_roof(group, poses[i], light):
			out.append(i)
	return out

func under_a_roof(group: String, at: Transform3D, light: bool) -> bool:
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE * drawn.x, middle.y - at.origin.z / Grid.SIZE * drawn.y)
	var rise: float = floor_height + at.origin.y
	var top: float = rise + NatureKit.height_of(group, light) * at.basis.y.length()
	for i: int in roofed.size():
		if meets(roofed[i], roofed_spans[i], point, crown, rise, top):
			return true
	var through: bool = group.contains(THROUGH_DECKS)
	for flet: Dictionary in flets:
		var span: Vector2 = flet["span"]
		if not through:
			if meets(flet["rect"], span, point, crown, rise, top):
				return true
		elif top > span.x and rise < span.y \
				and in_the_way(deck_spot(point, flet["middle"], flet["dims"]), trunk_radius(NatureKit.height_of(group, light) * at.basis.x.length()), flet["ladder"]):
			return true
	return through and lift_needed(group, at, light) > CROWN_RISE_MOST

static func raised_mallorn(at: Transform3D) -> Transform3D:
	at.basis.y *= MALLORN_RAISE
	return at

func lift_needed(group: String, at: Transform3D, light: bool) -> float:
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE * drawn.x, middle.y - at.origin.z / Grid.SIZE * drawn.y)
	var rise: float = floor_height + at.origin.y
	var tall: float = NatureKit.height_of(group, light) * at.basis.y.length()
	var out: float = 1.0
	for flet: Dictionary in flets:
		var deck: float = (flet["span"] as Vector2).x
		if rise + tall > deck and rise < deck and on_deck(deck_spot(point, flet["middle"], flet["dims"]), crown):
			out = maxf(out, (deck + HEAD_ROOM - rise) / (tall * CROWN_BASE))
	return out

func lifted_over_decks(group: String, at: Transform3D, light: bool) -> Transform3D:
	var lift: float = lift_needed(group, at, light)
	if lift > 1.0 and lift <= CROWN_RISE_MOST:
		at.basis.y *= lift
	return at

func meets(rect: Rect2, span: Vector2, point: Vector2, crown: float, rise: float, top: float) -> bool:
	if top <= span.x or rise >= span.y:
		return false
	var per_metre := Vector2(Grid.SIZE / maxf(drawn.x, 0.001), Grid.SIZE / maxf(drawn.y, 0.001))
	var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
		maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)) * per_metre
	return gap.length_squared() < crown * crown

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
