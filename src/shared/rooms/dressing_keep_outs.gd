class_name DressingKeepOuts
extends RefCounted
const LapSpy_dressing_keep_outs = preload("res://tools/lap_spy.gd")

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
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:19")
	var out := DressingKeepOuts.new()
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:20")
	out.roads = room_roads
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:21")
	out.kept_clear = kept.duplicate()
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:22")
	out.middle = catalogue.layout.centre_of(id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:23")
	out.drawn = catalogue.layout.dims_of(id) * relief_scale
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:24")
	out.clearing = clearing_of(id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:25")
	if catalogue.layout.frame_of(id) == MapLayout.WORLD:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:26")
		out.cut = FootRead.cut_feet_near(catalogue.layout, catalogue.layout.cell_of(id))
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:27")
		out.roofed = roofed_near(catalogue, id)
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:28")
		for other: String in roofed_rooms(catalogue, id):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:29")
			out.roofed_spans.append(span_of(catalogue.layout, other))
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:30")
		for flet: String in flets_above(catalogue, id):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:31")
			out.roofed.append(catalogue.layout.rect_of(flet))
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:32")
			out.roofed_spans.append(span_of(catalogue.layout, flet))
	else:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:34")
		for upper: String in roads_above(catalogue, id):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:35")
			out.roofed.append(catalogue.layout.rect_of(upper))
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:36")
			out.roofed_spans.append(Vector2(height_of(catalogue.layout, id), height_of(catalogue.layout, upper)))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:37")
	if not out.roofed.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:38")
		out.floor_height = height_of(catalogue.layout, id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:39")
	return out

static func roads_above(catalogue: MapCatalogue, id: String) -> Array[String]:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:42")
	var layout := catalogue.layout
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:43")
	var frame := layout.frame_of(id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:44")
	var out: Array[String] = []
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:45")
	if frame == MapLayout.WORLD or not TypedRead.dict(layout.space(frame), "entry").has("hillside"):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:46")
		return out
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:47")
	if not hillside_road(catalogue, id):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:48")
		return out
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:49")
	for upper: String in catalogue.known_targets(id, "up"):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:50")
		if layout.frame_of(upper) != frame or layout.storey_of(upper) != layout.storey_of(id) + 1:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:51")
			continue
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:52")
		if layout.rect_of(id).intersects(layout.rect_of(upper)) and hillside_road(catalogue, upper):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:53")
			out.append(upper)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:54")
	return out

static func hillside_road(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:57")
	return BakedRooms.sky(catalogue, id) == BakedRooms.OPEN and BakedRooms.word(catalogue, id, "floor_terrain") == "ROAD" \
		and not BakedRooms.flag(catalogue, id, "bridge") and not BakedRooms.flag(catalogue, id, "aloft")

static func roofed_near(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:61")
	var out: Array[Rect2] = []
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:62")
	for other: String in roofed_rooms(catalogue, id):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:63")
		out.append(catalogue.layout.rect_of(other))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:64")
	return out

static func roofed_rooms(catalogue: MapCatalogue, id: String) -> Array[String]:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:67")
	var layout: MapLayout = catalogue.layout
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:68")
	var out: Array[String] = []
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:69")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:70")
	var seen: Dictionary[String, bool] = {id: true}
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:71")
	for dx: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:72")
		for dy: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:73")
			for other: String in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x + dx, cell.y + dy, cell.z)):
				LapSpy_dressing_keep_outs.lap("dressing_keep_outs:74")
				if seen.has(other):
					LapSpy_dressing_keep_outs.lap("dressing_keep_outs:75")
					continue
				LapSpy_dressing_keep_outs.lap("dressing_keep_outs:76")
				seen[other] = true
				LapSpy_dressing_keep_outs.lap("dressing_keep_outs:77")
				if BakedRooms.sky(catalogue, other) == BakedRooms.ROOFED and at_height(layout, id, other):
					LapSpy_dressing_keep_outs.lap("dressing_keep_outs:78")
					out.append(other)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:79")
	return out

static func flets_above(catalogue: MapCatalogue, id: String) -> Array[String]:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:82")
	var layout: MapLayout = catalogue.layout
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:83")
	var out: Array[String] = []
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:84")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:85")
	var areas := ALOFT.data["kept_areas"] as Array
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:86")
	var here: float = height_of(layout, id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:87")
	for dx: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:88")
		for dy: int in range(-ROOF_SEARCH, ROOF_SEARCH + 1):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:89")
			for dz: int in range(ROOF_SEARCH + 1):
				LapSpy_dressing_keep_outs.lap("dressing_keep_outs:90")
				for other: String in layout.rooms_at(MapLayout.WORLD, cell + Vector3i(dx, dy, dz)):
					LapSpy_dressing_keep_outs.lap("dressing_keep_outs:91")
					if other != id and not out.has(other) and areas.has(catalogue.field(other, "area", "")) \
							and BakedRooms.flag(catalogue, other, "aloft") and height_of(layout, other) > here:
						LapSpy_dressing_keep_outs.lap("dressing_keep_outs:93")
						out.append(other)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:94")
	return out

static func span_of(layout: MapLayout, id: String) -> Vector2:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:97")
	var base: float = height_of(layout, id)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:98")
	return Vector2(base, base + Grid.LEVEL_HEIGHT * layout.scale_of(id))

static func height_of(layout: MapLayout, id: String) -> float:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:101")
	return 0.0 if layout.ground == null else layout.ground.stand_height(id)

static func at_height(layout: MapLayout, id: String, other: String) -> bool:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:104")
	return layout.frame_of(id) == layout.frame_of(other) and layout.storey_of(id) == layout.storey_of(other) \
		and str(layout.elevation_record(other).get("kind", "")) != "tree"

static func is_tree(group: String, light: bool) -> bool:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:108")
	return group.begins_with("tree") or NatureKit.is_kit_tree(group, light)

func apply(groups: Dictionary[String, Array], light: bool) -> void:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:111")
	apply_standing(groups, light)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:112")
	drop_under_roofs(groups, light)

static func clearing_of(id: String) -> Dictionary:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:115")
	var stands := TypedRead.dict(ALOFT.data, "ground_stands")
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:116")
	for key: Variant in stands:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:117")
		var row := TypedRead.dict(stands, str(key))
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:118")
		if TypedRead.text(row, "room") == id:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:119")
			return TypedRead.dict(row, "clearing")
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:120")
	return {}

static func cleared(plan: Dictionary, at: Vector2, reach: float, tree: bool) -> bool:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:123")
	if plan.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:124")
		return false
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:125")
	var ring: float = TypedRead.num(plan, "ring")
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:126")
	if not tree:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:127")
		return at.length() + reach > TypedRead.num(plan, "soft") and at.length() - reach < ring
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:128")
	if at.length() < ring + TRUNK_ROOM:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:129")
		return true
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:130")
	var window := TypedRead.dict(plan, "window")
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:131")
	var ahead := Vector2.from_angle(deg_to_rad(TypedRead.num(window, "turn")))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:132")
	return at.dot(ahead) > 0.0 and absf(at.cross(ahead)) < TypedRead.num(window, "half") + TRUNK_ROOM

func drop_under_roofs(groups: Dictionary[String, Array], light: bool) -> void:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:135")
	for group: String in groups:
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:136")
		groups[group] = standing_under_roofs(group, groups[group], light).map(func(i: int) -> Transform3D: return groups[group][i])

func standing_under_roofs(group: String, poses: Array, light: bool) -> Array[int]:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:139")
	var out: Array[int] = []
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:140")
	var judged: bool = not roofed.is_empty() and is_tree(group, light)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:141")
	for i: int in range(poses.size()):
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:142")
		if not judged or not under_a_roof(group, poses[i], light):
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:143")
			out.append(i)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:144")
	return out

func under_a_roof(group: String, at: Transform3D, light: bool) -> bool:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:147")
	var crown: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:148")
	var point := Vector2(middle.x + at.origin.x / Grid.SIZE * drawn.x, middle.y - at.origin.z / Grid.SIZE * drawn.y)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:149")
	var rise: float = floor_height + at.origin.y
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:150")
	var top: float = rise + NatureKit.height_of(group, light) * at.basis.y.length()
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:151")
	var per_metre := Vector2(Grid.SIZE / maxf(drawn.x, 0.001), Grid.SIZE / maxf(drawn.y, 0.001))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:152")
	for i: int in roofed.size():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:153")
		var span: Vector2 = roofed_spans[i]
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:154")
		if top <= span.x or rise >= span.y:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:155")
			continue
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:156")
		var rect: Rect2 = roofed[i]
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:157")
		var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)) * per_metre
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:159")
		if gap.length_squared() < crown * crown:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:160")
			return true
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:161")
	return false

func apply_standing(groups: Dictionary[String, Array], light: bool) -> void:
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:164")
	if not clearing.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:165")
		for group: String in groups:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:166")
			var tree: bool = is_tree(group, light)
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:167")
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = PiecePlacer.footprint(group, maxf(at.basis.x.length(), at.basis.z.length()), light)
				return not cleared(clearing, Vector2(at.origin.x, at.origin.z), reach, tree))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:171")
	if not roads.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:172")
		for group: String in groups:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:173")
			if group in TerrainPlacing.GROUND_PIECES:
				LapSpy_dressing_keep_outs.lap("dressing_keep_outs:174")
				continue
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:175")
			var tree: bool = is_tree(group, light)
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:176")
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				return RoadLines.clear_of_roads(roads, (pose as Transform3D).origin, 0.0, tree))
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:178")
	if not kept_clear.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:179")
		for group: String in groups:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:180")
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT)
				for rect: Rect2 in kept_clear:
					if rect.grow(reach).has_point(Vector2(at.origin.x, at.origin.z)):
						return false
				return true)
	LapSpy_dressing_keep_outs.lap("dressing_keep_outs:187")
	if not cut.is_empty():
		LapSpy_dressing_keep_outs.lap("dressing_keep_outs:188")
		for group: String in groups:
			LapSpy_dressing_keep_outs.lap("dressing_keep_outs:189")
			groups[group] = (groups[group] as Array).filter(func(pose: Variant) -> bool:
				var at: Transform3D = pose
				var reach: float = minf(maxf(at.basis.x.length(), at.basis.z.length()), TerrainPlacing.MAX_FOOTPRINT) / Grid.SIZE
				var point := Vector2(middle.x + at.origin.x / Grid.SIZE, middle.y - at.origin.z / Grid.SIZE)
				for foot: Rect2 in cut:
					if foot.grow(reach).has_point(point):
						return false
				return true)
