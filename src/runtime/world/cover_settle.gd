class_name CoverSettle
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const PATH_CLEAR: float = 0.32
const PATH_MARKED: float = 0.45
const PATH_ROAD: float = 0.6
const PATH_TRAIL_HALF: float = 1.25
const PATH_ROAD_HALF: float = 2.0
const PATH_SPREAD: float = 4.0
const PATH_WAY_OFFSET: float = 16.0
const PATH_WAY_WIDTH: float = 32.0
const PATH_WAY_CENTRE: float = 128.0
const PATH_FAR: float = 1.0 - 0.5 / 255.0
const RING_SIDES: int = 12
const RING_STEP_SHARE: float = 0.5
const DISC_GAP: float = 1.5
const DISC_SIDES: int = 8
const SIZE_STEP: float = 0.8
const PATH_CLEAR_TREE: float = 0.12
const VERGE_PIECES: Array[String] = ["apple_tree"]
const STEEP: float = 0.7
const WATER_CLEAR: float = 0.25
const ROOF_SHARE_LEAST: float = 0.2
const WET_REACH: float = 3.0
const WORN_EDGE: float = 0.5
const ROAD_STONE_REACH: float = 0.4
const ROAD_STONE_CENTRE: float = 0.12
const ROAD_STONE_CENTRE_KEEP: float = 0.2
const ROAD_STONE_VERGE: float = 0.3
const ROAD_STONE_VERGE_KEEP: float = 0.45
const WORN_KEEP: float = 0.45
const FOOT_MARGIN: float = 0.5
const LOD_TALL_SHARE: Array[float] = [0.55, 0.28]
const LOD_BASE_SHARE: Array[float] = [0.55, 0.28]
const LOD_WHEAT_STEMS: Array[float] = [0.68, 0.42]
const LOD_KEY_RADIUS: Array[float] = [0.004, 0.008]

const KEY: int = 0
const POSE: int = 1
const CUSTOM: int = 2
const START: int = 3
const COUNTED: int = 4
const MADE_OF: int = 5
const KIND: int = 6
const BUNCH: int = 7
const REDUCED: String = "|reduced"

var layer: String = ""
var layout: MapLayout = null
var claims: Dictionary = {}
var west: int = 0
var north: int = 0
var width: int = 0
var classes: Image = null
var paint: Image = null
var paint_origin := Vector2i.ZERO
var ways: Image = null
var origin := Vector3i.ZERO
var base := Vector3.ZERO
var dial_on: bool = false
var looks: Dictionary = {}
var known: Dictionary = {}
var roofs: Array[Rect2] = []
var bare: Dictionary = {}
var way_lines: Array[WayLine] = []
var beds: Array[Rect2] = []
var _cells: Dictionary[Vector2i, Array] = {}

class WayLine:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var half: float

	func _init(start: Vector2, end: Vector2, half_width: float) -> void:
		from = start
		to = end
		half = half_width

class LushBuild:
	extends RefCounted
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var uvs := PackedVector2Array()

	static func _at(root: Vector3, out: Vector3, side: Vector3, tall: float, bend: float, bow: float, t: float) -> Vector3:
		return root + Vector3.UP * tall * t + out * bend * t * t + side * bow * t * t

	func stem_point(root: Vector3, out: Vector3, side: Vector3, tall: float, bend: float, bow: float, t: float) -> Vector3:
		return _at(root, out, side, tall, bend, bow, t)

	func blade(root: Vector3, out: Vector3, side: Vector3, tall: float, bend: float, bow: float, end_t: float,
			half_width: float, c_foot: Color, c_tip: Color) -> void:
		var mid_t: float = end_t * 0.52
		var mid_c: Vector3 = _at(root, out, side, tall, bend, bow, mid_t)
		var tip_c: Vector3 = _at(root, out, side, tall, bend, bow, end_t)
		var tangent: Vector3 = (tip_c - root).normalized()
		var n: Vector3 = (side.cross(tangent) * 0.26 + Vector3.UP * 0.86).normalized()
		var mid_w: float = half_width * 0.68
		var c_mid: Color = c_foot.lerp(c_tip, 0.56)
		var c_top := Color(c_tip.r * 1.02, c_tip.g * 1.01, c_tip.b * 0.99)
		var tag := Vector2(1.0, 0.0)
		var at: int = verts.size()
		verts.append(root - side * half_width)
		verts.append(root + side * half_width)
		verts.append(mid_c - side * mid_w)
		verts.append(mid_c + side * mid_w)
		verts.append(tip_c)
		for i: int in range(5):
			normals.append(n)
		colours.append(c_foot)
		colours.append(c_foot)
		colours.append(c_mid)
		colours.append(c_mid)
		colours.append(c_top)
		for i: int in range(5):
			uvs.append(tag)
		for one: int in [at, at + 2, at + 1, at + 1, at + 2, at + 3, at + 2, at + 4, at + 3]:
			indices.append(one)

	func tuft(root: Vector3, out: Vector3, side: Vector3, tall: float, bend: float, bow: float, half_width: float,
			c_foot: Color, c_tip: Color) -> void:
		var tip: Vector3 = root + Vector3.UP * tall + out * bend + side * bow
		var tangent: Vector3 = (tip - root).normalized()
		var n: Vector3 = (side.cross(tangent) * 0.26 + Vector3.UP * 0.86).normalized()
		var tag := Vector2(1.0, 0.0)
		var at: int = verts.size()
		verts.append(root - side * half_width)
		verts.append(root + side * half_width)
		verts.append(tip)
		for i: int in range(3):
			normals.append(n)
		colours.append(c_foot)
		colours.append(c_foot)
		colours.append(c_tip)
		for i: int in range(3):
			uvs.append(tag)
		for one: int in [at, at + 2, at + 1]:
			indices.append(one)

	func spike(root: Vector3, out: Vector3, side: Vector3, tall: float, bend: float, bow: float, start_t: float,
			half_width: float, colour: Color) -> void:
		var low_at: Vector3 = _at(root, out, side, tall, bend, bow, start_t)
		var top: Vector3 = _at(root, out, side, tall, bend, bow, 1.0)
		var run: Vector3 = top - low_at
		var belly: Vector3 = low_at + run * 0.58
		var tangent: Vector3 = run.normalized()
		var n: Vector3 = (side.cross(tangent) * 0.26 + Vector3.UP * 0.86).normalized()
		var tag := Vector2(1.0, 0.0)
		var at: int = verts.size()
		verts.append(low_at)
		verts.append(belly - side * half_width)
		verts.append(belly + side * half_width)
		verts.append(top)
		for i: int in range(4):
			normals.append(n)
		colours.append(colour * 0.86)
		colours.append(colour)
		colours.append(colour)
		colours.append(colour * 1.08)
		for i: int in range(4):
			uvs.append(tag)
		for one: int in [at, at + 1, at + 2, at + 1, at + 3, at + 2]:
			indices.append(one)

	func ear(root: Vector3, out: Vector3, side: Vector3, tall: float, bend_bow: Vector2, start_t: float,
			half_width: float, c_low: Color, c_mid: Color, c_tip: Color) -> void:
		var bend: float = bend_bow.x
		var bow: float = bend_bow.y
		var low_at: Vector3 = _at(root, out, side, tall, bend, bow, start_t)
		var lower_t: float = lerpf(start_t, 1.0, 0.3)
		var upper_t: float = lerpf(start_t, 1.0, 0.72)
		var lower_at: Vector3 = _at(root, out, side, tall, bend, bow, lower_t)
		var upper_at: Vector3 = _at(root, out, side, tall, bend, bow, upper_t)
		var top: Vector3 = _at(root, out, side, tall, bend, bow, 1.0)
		var tangent: Vector3 = (top - low_at).normalized()
		var n: Vector3 = (side.cross(tangent) * 0.26 + Vector3.UP * 0.86).normalized()
		var lower_w: float = half_width
		var upper_w: float = half_width * 0.42
		var tag := Vector2(1.0, 0.0)
		var at: int = verts.size()
		verts.append(low_at)
		verts.append(lower_at - side * lower_w)
		verts.append(lower_at + side * lower_w)
		verts.append(upper_at - side * upper_w)
		verts.append(upper_at + side * upper_w)
		verts.append(top)
		for i: int in range(6):
			normals.append(n)
		colours.append(c_low)
		colours.append(c_mid)
		colours.append(c_mid)
		colours.append(c_tip)
		colours.append(c_tip)
		colours.append(Color(c_tip.r * 1.04, c_tip.g * 1.03, c_tip.b * 0.98))
		for i: int in range(6):
			uvs.append(tag)
		for one: int in [at, at + 1, at + 2, at + 1, at + 3, at + 2, at + 2, at + 3, at + 4, at + 3, at + 5, at + 4]:
			indices.append(one)

	func arrays() -> Array:
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_COLOR] = colours
		out[Mesh.ARRAY_INDEX] = indices
		out[Mesh.ARRAY_TEX_UV] = uvs
		return out

func _init(layer_name: String, map: MapLayout, claimed: Dictionary, surface: Object, painted: Array, at: Vector3i, corner: Vector3,
		dialled: bool, table: Dictionary, made: Dictionary) -> void:
	layer = layer_name
	layout = map
	claims = claimed
	west = int(surface.get("west"))
	north = int(surface.get("north"))
	width = int(surface.get("width"))
	classes = surface.get("classes")
	paint = painted[0]
	paint_origin = painted[1]
	ways = painted[2] if painted.size() > 2 else null
	origin = at
	base = corner
	dial_on = dialled
	looks = table
	known = made
	beds = bare_beds(layout)

func all(rows: Array) -> Array:
	var out: Array = []
	var clumps: Dictionary = {}
	for planned: Array in rows:
		var made: Array = settle_row(planned)
		if made.is_empty():
			continue
		out.append(made)
		var key: String = made[KEY]
		if key.begins_with("clump|") and not known.has(key) and not clumps.has(key):
			var made_of: Array = made[MADE_OF]
			clumps[key] = clump_arrays(CoverPlan.CLUMPS[str(made_of[0])], made_of[1], int(made_of[2]))
	return [out, true, clumps]

func settle_row(row: Array) -> Array:
	var piece: String = row[0]
	var p: Vector2 = row[1]
	var height: float = float(row[3])
	if BuriedWays.bare_at(bare, p.x, p.y):
		return []
	if piece == "marsh_blades" and not is_nan(layout.ground.water_near(p.x, p.y, WET_REACH)):
		piece = "reed"
		height = CoverPlan.height_of(piece, CoverPlan.hash_at(p, 96))
	var trail: String = path_layer(piece, row, layer)
	var distance: float
	if trail == "wheat":
		if not wheat_path_open(p, west, north, paint, paint_origin, ways, float(row[CoverPlan.ROW_FOOT])):
			return []
		distance = 1.0
	else:
		distance = path_distance(p, west, north, paint, paint_origin, trail)
	if layer == "grass" and piece != "fine_worn" and distance < WORN_EDGE:
		var adjusted: Array = adjust_row(piece, row, layer, distance)
		if adjusted.is_empty():
			return []
		piece = str(adjusted[0])
		height = float(adjusted[1])
	var on_way: bool = piece == "road_stone"
	if on_way:
		if distance < ROAD_STONE_CENTRE and CoverPlan.hash_at(p, 94) > ROAD_STONE_CENTRE_KEEP:
			return []
		if distance >= ROAD_STONE_REACH or (distance >= ROAD_STONE_VERGE and CoverPlan.hash_at(p, 93) > ROAD_STONE_VERGE_KEEP):
			return []
	var look: Array = look_row(looks, piece, row[4], fposmod(float(row[2]) * 1.618, 1.0))
	if look.is_empty():
		return []
	var counted_class: bool = str(PiecePlacer.kind_row(piece).get("class", "")) == PiecePlacer.COUNT
	if not roofs.is_empty() and piece != "stalks":
		var model: bool = look[1] == "model"
		var reach: float = reach_of(piece, look, height)
		var stood: Vector2 = stand_clear(p, reach, roofs)
		var moved: float = p.distance_to(stood)
		if stood != p:
			p = stood
			distance = path_distance(p, west, north, paint, paint_origin, trail)
		var share: float = roof_share(p, reach, roofs)
		if model:
			if moved > reach * 1.02 or share < 0.98:
				return []
		else:
			height *= share
			if height <= 0.0:
				return []
	if counted_class:
		var spot: Vector2 = off_ways(p, reach_of(piece, look, height), trail)
		var least: float = CoverPlan.height_of(piece, 0.0)
		while is_nan(spot.x) and height > least:
			height = maxf(height * SIZE_STEP, least)
			spot = off_ways(p, reach_of(piece, look, height), trail)
		if is_nan(spot.x):
			return []
		if spot != p:
			p = spot
			distance = path_distance(p, west, north, paint, paint_origin, trail)
	if BuriedWays.bare_at(bare, p.x, p.y):
		return []
	var y: float = ground_at(p, -1.0 if on_way else (PATH_CLEAR_TREE if piece in VERGE_PIECES else PATH_CLEAR), distance, counted_class)
	if is_nan(y):
		return []
	var start: float = float(row[5]) if row.size() > 5 else 0.0
	var counted: bool = counted_class and row.size() > 6 and int(row[6]) == int(PiecePlacer.CODES[PiecePlacer.COUNT])
	var scale_y: float = float(look[2]) * height
	var at := Vector3(p.x - origin.x * Grid.SIZE, y - origin.z * Grid.LEVEL_HEIGHT - float(look[3]) * scale_y, p.y + origin.y * Grid.SIZE)
	var custom := Color(start, float(row[6]), float(row[7]), 0.0) if dial_on and row.size() > 7 else Color(0, 0, 0, 0)
	var bunch: Variant = row[CoverPlan.ROW_BUNCH] if row.size() > CoverPlan.ROW_BUNCH else null
	return [look[0], Transform3D(scale_basis(piece, row, float(row[2]), float(look[2]), height), at - base), custom, start, counted, look[4],
		piece, bunch]

func reach_of(piece: String, look: Array, height: float) -> float:
	var model: bool = look[1] == "model"
	var spread: PackedFloat32Array = looks[piece]["spread" if model else "reach"]
	var at_look: int = (looks[piece]["models"] as Array).find(look[4]) if model else int(look[4][2])
	return spread[at_look] * float(look[2]) * height

func off_ways(p: Vector2, reach: float, trail: String) -> Vector2:
	if spot_open(p, reach, trail):
		return p
	var step: float = reach * RING_STEP_SHARE
	for ring: int in range(1, ceili(Grid.SIZE / maxf(step, 0.1)) + 1):
		for side: int in range(RING_SIDES):
			var at: Vector2 = p + Vector2.from_angle(TAU * side / RING_SIDES) * step * ring
			if CoverPlan.cell_of(at) != CoverPlan.cell_of(p) or (not roofs.is_empty() and roof_share(at, reach, roofs) < 1.0):
				continue
			if spot_open(at, reach, trail):
				return at
	return Vector2(NAN, NAN)

func spot_open(p: Vector2, reach: float, trail: String) -> bool:
	if beds.any(func(bed: Rect2) -> bool: return bed.grow(reach).has_point(p)):
		return false
	return clear_of_ways(p, reach) and dry_round(p, reach) \
		and not is_nan(ground_at(p, PATH_CLEAR, path_distance(p, west, north, paint, paint_origin, trail), true))

static func disc_of(p: Vector2, reach: float) -> PackedVector2Array:
	var out: PackedVector2Array = [p]
	var radius: float = reach
	while radius > 0.0:
		var sides: int = maxi(DISC_SIDES, ceili(TAU * radius / DISC_GAP))
		for side: int in range(sides):
			out.append(p + Vector2.from_angle(TAU * side / sides) * radius)
		radius -= DISC_GAP
	return out

func dry_round(p: Vector2, reach: float) -> bool:
	for at: Vector2 in disc_of(p, reach):
		if not dry_at(at):
			return false
	return true

func dry_at(p: Vector2) -> bool:
	return not wet_at(p, layout.ground.at(p.x, p.y))

static func in_drawn_water(ground: GroundHeight, p: Vector2, y: float) -> bool:
	var water: float = ground.water_near(p.x, p.y, 0.5)
	return not is_nan(water) and water > y - WATER_CLEAR

func wet_at(p: Vector2, y: float) -> bool:
	if in_drawn_water(layout.ground, p, y):
		return true
	return water_refuses(p, west, north, width, classes) and is_nan(layout.ground.water_near(p.x, p.y, Grid.SIZE))

func clear_of_ways(p: Vector2, reach: float) -> bool:
	for line: WayLine in way_lines:
		if Geometry2D.get_closest_point_to_segment(p, line.from, line.to).distance_to(p) < line.half + reach:
			return false
	if not way_open(p, reach, west, north, paint, paint_origin, ways):
		return false
	for at: Vector2 in disc_of(p, reach):
		if on_painted_way(at, west, north, paint, paint_origin, ways):
			return false
	return true

static func stand_clear(p: Vector2, reach: float, over: Array[Rect2]) -> Vector2:
	for rect: Rect2 in over:
		var near: Vector2 = p.clamp(rect.position, rect.end)
		if p.distance_to(near) >= reach:
			continue
		if p == near:
			var sides: Array[float] = [p.x - rect.position.x, rect.end.x - p.x, p.y - rect.position.y, rect.end.y - p.y]
			var side: int = sides.find(sides.min())
			near = Vector2([rect.position.x, rect.end.x, p.x, p.x][side], [p.y, p.y, rect.position.y, rect.end.y][side])
			p = near + [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][side] * reach
		else:
			p = near + near.direction_to(p) * reach
	return p

static func roof_share(p: Vector2, reach: float, over: Array[Rect2]) -> float:
	var share: float = 1.0
	for rect: Rect2 in over:
		share = minf(share, p.distance_to(p.clamp(rect.position, rect.end)) / maxf(reach, 0.001))
	return share if share >= ROOF_SHARE_LEAST else 0.0

static func reaches(clump: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for variant: int in range(CoverPlan.VARIANTS.size()):
		var far: float = 0.0
		if not clump.is_empty() and not bool((CoverPlan.CLUMPS[clump] as Dictionary).get("wheat", false)):
			for v: Vector3 in clump_arrays(CoverPlan.CLUMPS[clump], Color.WHITE, variant)[Mesh.ARRAY_VERTEX]:
				far = maxf(far, Vector2(v.x, v.z).length())
		out.append(far)
	return out

static func adjust_row(piece: String, row: Array, layer: String, distance: float) -> Array:
	var height: float = float(row[3])
	if layer == "grass" and piece != "fine_worn" and distance < WORN_EDGE:
		var p: Vector2 = row[1]
		if CoverPlan.hash_at(p, 91) > WORN_KEEP:
			return []
		piece = "fine_worn"
		height = CoverPlan.height_of(piece, CoverPlan.hash_at(p, 92))
	return [piece, height]

static func path_layer(piece: String, row: Array, layer: String) -> String:
	return "wheat" if piece == "stalks" and row.size() > CoverPlan.ROW_FOOT else layer

static func scale_basis(piece: String, row: Array, yaw: float, stand: float, height: float) -> Basis:
	var foot: float = float(row[CoverPlan.ROW_FOOT]) if piece == "stalks" and row.size() > CoverPlan.ROW_FOOT else height
	return Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(stand * foot, stand * height, stand * foot))

static func bare_beds(layout: MapLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		return out
	for row: Dictionary in layout.ground.land.surface.sockets:
		if not TypedRead.flag(TypedRead.dict(NatureKit.entry_of(GemStand.piece_of(row)), "gem"), "bare"):
			continue
		var centre := Vector2(float(row["centre"][0]), -float(row["centre"][1])) * Grid.SIZE
		var turned: Rect2 = Transform2D(-deg_to_rad(float(row.get("turn", 0.0))), centre) \
			* Rect2(-float(row["half"][0]), -float(row["half"][1]), 2.0 * float(row["half"][0]), 2.0 * float(row["half"][1]))
		out.append(turned)
	return out

func ground_at(p: Vector2, path_clear: float, path_margin: float, large: bool = false) -> float:
	if beds.any(func(bed: Rect2) -> bool: return bed.has_point(p)):
		return NAN
	var cell_at: Vector2i = CoverPlan.cell_of(p)
	if not _cells.has(cell_at):
		_cells[cell_at] = open_cell(layout, claims, cell_at)
	var cell: Array = _cells[cell_at]
	if not bool(cell[0]):
		return NAN
	for foot: Rect2 in cell[2]:
		if foot.grow(FOOT_MARGIN).has_point(p):
			return NAN
	for held: Array in cell[1]:
		var from_middle: Vector2 = p - (held[1] as Vector2)
		if DressingKeepOuts.cleared(held[2] as Dictionary, from_middle, 0.0, false):
			return NAN
	var y: float = layout.ground.at(p.x, p.y)
	var slope: float = maxf(absf(layout.ground.at(p.x + 0.5, p.y) - y), absf(layout.ground.at(p.x, p.y + 0.5) - y)) / 0.5
	if slope > STEEP:
		return NAN
	if large:
		return NAN if wet_at(p, y) or path_margin < path_clear else y
	if in_drawn_water(layout.ground, p, y):
		return NAN
	if water_refuses(p, west, north, width, classes) or path_margin < path_clear:
		return NAN
	return y

static func open_cell(layout: MapLayout, claims: Dictionary, cell: Vector2i) -> Array:
	var at := Vector3i(cell.x, cell.y, 0)
	var open: bool = true
	var rooms: Array = []
	var here: Array = layout.rooms_at(MapLayout.WORLD, at)
	if here.is_empty():
		open = layout.cell_free(MapLayout.WORLD, at)
	else:
		for id: Variant in here:
			open = open and layout.ground.land_holds(str(id))
			var middle: Vector2 = layout.rect_of(str(id)).get_center()
			rooms.append([str(id), Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE), DressingKeepOuts.clearing_of(str(id))])
	var feet: Array[Rect2] = []
	if claims.has(at):
		var foot: Rect2 = FootRead.footprint_rect(layout, StringName(str(claims[at])))
		if foot.has_area():
			feet.append(Rect2(foot.position.x * Grid.SIZE, -foot.end.y * Grid.SIZE, foot.size.x * Grid.SIZE, foot.size.y * Grid.SIZE))
	feet.append_array(KeptClear.water_fronts_over(layout, at))
	return [open, rooms, feet]

static func water_refuses(p: Vector2, west: int, north: int, width: int, classes: Image) -> bool:
	if classes == null:
		return false
	var per: float = float(classes.get_width()) / maxf(float(width), 1.0)
	var u: int = clampi(floori((p.x / Grid.SIZE - west + 0.5) * per), 0, classes.get_width() - 1)
	var v: int = clampi(floori((north + 0.5 + p.y / Grid.SIZE) * per), 0, classes.get_height() - 1)
	return LandClasses.is_water(classes.get_pixel(u, v))

static func path_paint(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i, blended: bool = false) -> Color:
	if paint == null:
		return Color(1.0, 1.0, 0.0, 0.0)
	var coords: Vector2 = _path_coords(p, west, north, paint_origin)
	if blended:
		return _bilinear(paint, coords.x, coords.y, Color(1.0, 1.0, 0.0, 0.0))
	var fx: int = floori(coords.x)
	var fy: int = floori(coords.y)
	if fx >= 0 and fy >= 0 and fx < paint.get_width() and fy < paint.get_height():
		return paint.get_pixel(fx, fy)
	return Color(1.0, 1.0, 0.0, 0.0)

static func path_distance(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i, layer: String) -> float:
	return path_distance_of(path_paint(p, west, north, paint, paint_origin, layer == "grass"), layer)

static func path_distance_of(pixel: Color, layer: String) -> float:
	return 1.0 if (layer == "grass" or layer == "wheat") and pixel.b < PATH_MARKED else pixel.g

static func _path_coords(p: Vector2, west: int, north: int, paint_origin: Vector2i) -> Vector2:
	var fine: float = WorldSurfaceScript.FINE_PER_CELL
	return Vector2((p.x / Grid.SIZE - (west - 0.5)) * fine - float(paint_origin.x),
		((north + 0.5) + p.y / Grid.SIZE) * fine - float(paint_origin.y))

static func _texel(image: Image, x: int, y: int, fallback: Color) -> Color:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		return image.get_pixel(x, y)
	return fallback

static func _bilinear(image: Image, fx: float, fy: float, fallback: Color) -> Color:
	var sx: float = fx - 0.5
	var sy: float = fy - 0.5
	var x0: int = floori(sx)
	var y0: int = floori(sy)
	var tx: float = sx - float(x0)
	var ty: float = sy - float(y0)
	var c00: Color = _texel(image, x0, y0, fallback)
	var c10: Color = _texel(image, x0 + 1, y0, fallback)
	var c01: Color = _texel(image, x0, y0 + 1, fallback)
	var c11: Color = _texel(image, x0 + 1, y0 + 1, fallback)
	return c00.lerp(c10, tx).lerp(c01.lerp(c11, tx), ty)

static func _way_offset(way: Color) -> Vector2:
	return Vector2((way.r * 255.0 - PATH_WAY_CENTRE) / PATH_WAY_OFFSET,
		(way.g * 255.0 - PATH_WAY_CENTRE) / PATH_WAY_OFFSET)

static func wheat_path_open(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i, ways: Image, foot: float) -> bool:
	if paint == null:
		return true
	var coords: Vector2 = _path_coords(p, west, north, paint_origin)
	var pixel: Color = _bilinear(paint, coords.x, coords.y, Color(1.0, 1.0, 0.0, 0.0))
	if pixel.b < PATH_MARKED:
		return true
	if pixel.g < PATH_CLEAR:
		return false
	return way_open(p, CoverPlan.wheat_reach(foot), west, north, paint, paint_origin, ways)

static func way_open(p: Vector2, reach: float, west: int, north: int, paint: Image, paint_origin: Vector2i, ways: Image) -> bool:
	if paint == null:
		return true
	var coords: Vector2 = _path_coords(p, west, north, paint_origin)
	var fallback := Color(1.0, 1.0, 0.0, 0.0)
	var pixel: Color = _bilinear(paint, coords.x, coords.y, fallback)
	var far: bool = pixel.g >= PATH_FAR
	if ways != null:
		var way: Color = _bilinear(ways, coords.x, coords.y, fallback)
		if way.a > 0.5:
			var half_width: float = maxf(way.b * 255.0 / PATH_WAY_WIDTH, 0.05)
			var span: float = PATH_SPREAD * maxf(half_width, 0.5)
			var dist: float = _way_offset(way).length()
			if not far:
				dist = minf(dist, pixel.g * span)
			var quant: float = 0.5 * sqrt(2.0) / PATH_WAY_OFFSET + 0.5 / PATH_WAY_WIDTH + span / 510.0
			return dist >= half_width + reach + quant
	if far:
		return true
	var half: float = PATH_ROAD_HALF if pixel.b >= PATH_ROAD else PATH_TRAIL_HALF
	var half_span: float = PATH_SPREAD * half
	return pixel.g * half_span >= half + reach + half_span / 510.0

static func on_painted_way(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i, ways: Image) -> bool:
	if paint == null:
		return false
	var coords: Vector2 = _path_coords(p, west, north, paint_origin)
	var fallback := Color(1.0, 1.0, 0.0, 0.0)
	var pixel: Color = _bilinear(paint, coords.x, coords.y, fallback)
	if pixel.g >= PATH_FAR:
		return false
	if ways != null:
		var way: Color = _bilinear(ways, coords.x, coords.y, fallback)
		if way.a > 0.5:
			var half_width: float = way.b * 255.0 / PATH_WAY_WIDTH
			return _way_offset(way).length() < half_width and pixel.g * PATH_SPREAD * maxf(half_width, 0.5) < half_width
	return pixel.g * PATH_SPREAD < 1.0

static func look_table() -> Dictionary:
	var table: Dictionary = {}
	var far: Dictionary = {}
	for piece: String in PiecePlacer.kinds():
		var facts: Dictionary = look_facts(PiecePlacer.kind_row(piece))
		table[piece] = facts
		if facts.is_empty():
			continue
		var clump: String = facts["clump"]
		if not far.has(clump):
			far[clump] = reaches(clump)
		facts["reach"] = far[clump]
	return table

static func look_facts(spec: Dictionary) -> Dictionary:
	if spec.is_empty():
		return {}
	var range_: Array = spec["height"]
	var middle: float = (float(range_[0]) + float(range_[1])) * 0.5 * CoverCodecs.LAND_DETAIL_SCALE
	var models: Array[String] = []
	for name: String in spec.get("models", []):
		if drawable(name):
			models.append(name)
	if models.is_empty():
		for name: String in spec.get("kits", []):
			if drawable(name):
				models.append(name)
		if spec.has("kit") and drawable(str(spec["kit"])) and not spec.has("clump"):
			models.append(str(spec["kit"]))
	var per := PackedFloat32Array()
	var sink := PackedFloat32Array()
	var spread := PackedFloat32Array()
	for name: String in models:
		spread.append(Vector2(NatureMeshes.drawn_width_of(name), NatureMeshes.drawn_depth_of(name)).length() * 0.5)
		var own: bool = name.begins_with("lcplants_") or name.begins_with("desolation_models_")
		var drawn: float = NatureKit.drawn_height(name)
		if drawn > 0.0:
			per.append(NatureKit.scale_for(name, drawn) / middle)
		else:
			per.append(float(spec.get("size", 1.0)) / middle if own else NatureKit.scale_for(name, 1.0))
		sink.append(float(NatureKit.entry_of(name).get("sink", 0.0)) + NatureKit.base_of(name))
	var clump: String = spec.get("clump", "")
	return {"models": models, "per": per, "sink": sink, "spread": spread, "clump": clump if CoverPlan.CLUMPS.has(clump) else "",
		"stand_scale": float(spec.get("stand_scale", 1.0)), "reduced": bool(spec.get("reduced", false))}

static func look_row(table: Dictionary, piece: String, tint: Color, pick: float) -> Array:
	var facts: Dictionary = table.get(piece, {})
	if facts.is_empty():
		return []
	var models: Array[String] = facts["models"]
	if not models.is_empty():
		var at: int = mini(int(pick * models.size()), models.size() - 1)
		var key: String = "model|" + models[at] + (REDUCED if bool(facts["reduced"]) else "")
		return [key, "model", (facts["per"] as PackedFloat32Array)[at], (facts["sink"] as PackedFloat32Array)[at], models[at]]
	var clump: String = facts["clump"]
	if clump.is_empty():
		return []
	var varied: bool = (CoverPlan.CLUMPS[clump] as Dictionary).has("low") or bool((CoverPlan.CLUMPS[clump] as Dictionary).get("wheat", false))
	var variant: int = mini(int(pick * CoverPlan.VARIANTS.size()), CoverPlan.VARIANTS.size() - 1) if varied else 0
	return ["clump|%s|%.2f,%.2f,%.2f|%d" % [clump, tint.r, tint.g, tint.b, variant], "clump", float(facts["stand_scale"]), 0.02, [clump, tint, variant]]

static func drawable(name: String) -> bool:
	return NatureKit.has(name) and ResourceLoader.exists(NatureKit.path_of(name))

static func clump_mesh(spec: Dictionary, tint: Color, mat: Material, variant: int = 0) -> ArrayMesh:
	var arrays: Array = clump_arrays(spec, tint, variant)
	return clump_wrap(arrays, mat, clump_lods(spec, arrays, variant))

static func clump_wrap(arrays: Array, mat: Material, lods: Dictionary = {}) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	mesh.surface_set_material(0, mat)
	return mesh

static func lush_counts(spec: Dictionary, variant: int) -> Dictionary:
	var raw_share: float = CoverPlan.VARIANTS[clampi(variant, 0, CoverPlan.VARIANTS.size() - 1)]
	var share: float = 0.82 + 0.18 * raw_share
	var tall_count: int = maxi(roundi(int(spec["blades"]) * share), 2)
	var seeds: int = int(spec.get("seed_heads", 0))
	var seeded: int = clampi(roundi(float(seeds) * raw_share + 0.49), 0, seeds) if seeds > 0 else 0
	seeded = mini(seeded, tall_count)
	var under_total: int = int(spec.get("undergrowth", 0))
	var under: int = maxi(roundi(float(under_total) * share), 1 if under_total > 0 else 0)
	return {"raw": raw_share, "share": share, "width_boost": 1.0 + 0.08 * (1.0 - raw_share), "tall": tall_count,
		"seeded": seeded, "under": under}

static func _spread_positions(count: int, share: float) -> Array[int]:
	var out: Array[int] = []
	if count <= 0:
		return out
	var keep: int = clampi(roundi(float(count) * share), 1, count)
	for j: int in range(keep):
		out.append(floori((float(j) + 0.5) * float(count) / float(keep)))
	return out

static func clump_lods(spec: Dictionary, arrays: Array, variant: int = 0) -> Dictionary:
	if bool(spec.get("wheat", false)):
		return wheat_lods(spec, arrays, variant)
	if not bool(spec.get("lush", false)):
		return {}
	var counts: Dictionary = lush_counts(spec, variant)
	var tall_count: int = int(counts["tall"])
	var seeded: int = int(counts["seeded"])
	var under: int = int(counts["under"])
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tall_slices: Array[PackedInt32Array] = []
	var cursor: int = 0
	for b: int in range(tall_count):
		var count: int = 15 if b < seeded else 9
		if cursor + count > full.size():
			return {}
		tall_slices.append(full.slice(cursor, cursor + count))
		cursor += count
	var under_slices: Array[PackedInt32Array] = []
	for u: int in range(under):
		if cursor + 3 > full.size():
			return {}
		under_slices.append(full.slice(cursor, cursor + 3))
		cursor += 3
	if cursor != full.size():
		return {}
	var bunches: int = maxi(int(spec.get("bunches", 4)), 1)
	var members: Array = []
	for i: int in range(bunches):
		members.append([])
	for b: int in range(seeded, tall_count):
		var bunch: int = floori(float(b * bunches) / float(tall_count))
		(members[bunch] as Array).append(b)
	var tall_picks: Array = []
	for list: Array in members:
		var first_pos: Array[int] = _spread_positions(list.size(), LOD_TALL_SHARE[0])
		var first: Array[int] = []
		for p: int in first_pos:
			first.append(int(list[p]))
		var second_pos: Array[int] = _spread_positions(first.size(), LOD_TALL_SHARE[1] / LOD_TALL_SHARE[0])
		var second: Array[int] = []
		for p: int in second_pos:
			second.append(first[p])
		tall_picks.append([first, second])
	var under_first: Array[int] = _spread_positions(under, LOD_BASE_SHARE[0])
	var under_second_pos: Array[int] = _spread_positions(under_first.size(), LOD_BASE_SHARE[1] / LOD_BASE_SHARE[0])
	var under_second: Array[int] = []
	for p: int in under_second_pos:
		under_second.append(under_first[p])
	var radius: float = float(spec.get("radius", 2.0))
	var lods: Dictionary = {}
	for level: int in range(LOD_TALL_SHARE.size()):
		var out := PackedInt32Array()
		for b: int in range(seeded):
			out.append_array(tall_slices[b])
		for entry: Array in tall_picks:
			var picks: Array = entry[level]
			for b: int in picks:
				out.append_array(tall_slices[b])
		var base_picks: Array[int] = under_first if level == 0 else under_second
		for u: int in base_picks:
			out.append_array(under_slices[u])
		lods[radius * LOD_KEY_RADIUS[level]] = out
	return lods

static func clump_arrays(spec: Dictionary, tint: Color, variant: int = 0) -> Array:
	if bool(spec.get("wheat", false)):
		return _wheat_arrays(spec, tint, variant)
	if bool(spec.get("lush", false)):
		return _lush_arrays(spec, tint, variant)
	var fine: bool = spec.has("low")
	var share: float = CoverPlan.VARIANTS[clampi(variant, 0, CoverPlan.VARIANTS.size() - 1)] if fine else 1.0
	var blades: int = maxi(roundi(int(spec["blades"]) * share), 2 if fine else 1)
	var spread: float = float(spec["spread"]) * (1.0 / sqrt(share) if fine else 1.0)
	var lean: float = float(spec["lean"])
	var round_: bool = bool(spec.get("round", false))
	var foot: Color = PlantColours.calmed(spec["foot"] as Color) * tint
	var tip: Color = PlantColours.calmed(spec["tip"] as Color) * tint
	var salt: int = variant * 17
	var buf: Array = [[], [], [], []]
	var heads: int = int(spec.get("heads", 0))
	var head_colours: Array = spec.get("head_colours", [Color.WHITE])
	for b: int in range(blades):
		var angle: float = (b + ValueHash.cell(b, blades + salt, 61) * 0.6) * TAU / blades
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var from: Vector3 = out * spread * 0.5 * ValueHash.cell(b, blades + salt, 62)
		var low: float = float(spec.get("low", 0.7))
		var tall: float = lerpf(low, 1.0, ValueHash.cell(b, blades + salt, 63)) * (0.6 if round_ else 1.0)
		var bend: float = lean * (lerpf(float(spec["lean_vary"]), 1.0, ValueHash.cell(b, blades + salt, 64)) if fine else 1.0)
		var top: Vector3 = from + out * bend * (1.2 if round_ else 1.0) + Vector3.UP * tall
		var wide: float = float(spec["width"]) if fine else (0.32 if round_ else float(spec.get("width", 0.07))) * maxf(spread, 0.3)
		var narrow: float = wide * (0.7 if round_ else (0.08 if fine else 0.15))
		var n: Vector3 = (top - from).cross(side).normalized()
		var c_foot: Color = foot
		var c_tip: Color = tip
		if fine:
			if ValueHash.cell(b, blades + salt, 65) < float(spec.get("dry", 0.0)):
				c_foot = PlantColours.calmed(spec["dry_foot"] as Color) * tint
				c_tip = PlantColours.calmed(spec["dry_tip"] as Color) * tint
			var hue: float = float(spec.get("hue", 0.0))
			var lift: float = 1.0 + (ValueHash.cell(b, blades + salt, 66) - 0.5) * hue
			var warm: float = (ValueHash.cell(b, blades + salt, 67) - 0.5) * hue * 0.5
			c_foot = Color(c_foot.r * lift * (1.0 + warm), c_foot.g * lift, c_foot.b * lift * (1.0 - warm))
			c_tip = Color(c_tip.r * lift * (1.0 + warm), c_tip.g * lift, c_tip.b * lift * (1.0 - warm))
		if fine:
			_blade(buf, from - side * wide, from + side * wide, top, n, c_foot, c_tip)
		else:
			_quad(buf, from - side * wide, from + side * wide, top - side * narrow, top + side * narrow, n, c_foot, c_tip)
		if b < roundi(heads * share + 0.49):
			var colour: Color = PlantColours.calmed(head_colours[posmod(b + variant, head_colours.size())] as Color) * tint
			var r: float = float(spec.get("head_r", 0.05))
			if bool(spec.get("petals", false)):
				_flower_head(buf, top + Vector3.UP * 0.02, r, colour, out, side)
			else:
				var up := Vector3.UP
				_quad(buf, top - side * r - out * r * 0.5 + up * 0.01, top + side * r - out * r * 0.5 + up * 0.01,
					top - side * r + out * r + up * 0.03, top + side * r + out * r + up * 0.03,
					(out * 0.3 + up).normalized(), colour, colour)
	for l: int in range(roundi(int(spec.get("leaves", 0)) * share + 0.49)):
		var angle: float = ValueHash.cell(l, variant, 68) * TAU
		var at_l: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * spread * 0.4 * ValueHash.cell(l, variant, 69) + Vector3.UP * lerpf(0.4, 0.9, ValueHash.cell(l, variant, 70))
		var leaf: Color = PlantColours.calmed(spec.get("leaf", spec["foot"]) as Color) * tint * lerpf(0.9, 1.1, ValueHash.cell(l, variant, 71))
		for f: int in range(3):
			var a: float = angle + f * TAU / 3.0
			var out_f := Vector3(cos(a), 0.0, sin(a))
			var side_f := Vector3(-out_f.z, 0.0, out_f.x)
			var r: float = float(spec.get("leaf_r", 0.16))
			_quad(buf, at_l - side_f * r * 0.5, at_l + side_f * r * 0.5, at_l + out_f * r - side_f * r * 0.5 + Vector3.UP * 0.02,
				at_l + out_f * r + side_f * r * 0.5 + Vector3.UP * 0.02, Vector3.UP, leaf * 0.9, leaf)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(buf[0])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(buf[1])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray(buf[2])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(buf[3])
	return arrays

static func _flower_head(buf: Array, centre: Vector3, radius: float, colour: Color, out: Vector3, side: Vector3) -> void:
	var petal_up: Vector3 = Vector3.UP * 0.5 - out * 0.866
	var normal: Vector3 = petal_up.cross(side).normalized()
	for petal: int in range(5):
		var angle: float = float(petal) * TAU / 5.0
		var radial: Vector3 = side * cos(angle) + petal_up * sin(angle)
		var tangent: Vector3 = side * -sin(angle) + petal_up * cos(angle)
		var left: Vector3 = centre + radial * radius * 0.78 - tangent * radius * 0.52
		var right: Vector3 = centre + radial * radius * 0.78 + tangent * radius * 0.52
		_blade(buf, centre, right, left, normal, colour, colour)

static func wheat_counts(spec: Dictionary, variant: int) -> Dictionary:
	var raw_share: float = CoverPlan.VARIANTS[clampi(variant, 0, CoverPlan.VARIANTS.size() - 1)]
	var share: float = 0.88 + 0.12 * raw_share
	var stems: int = maxi(roundi(int(spec["stems"]) * share), 2)
	var ears: int = clampi(roundi(float(spec.get("ears", 0)) * share), 1, stems)
	var leaves: int = maxi(roundi(int(spec.get("leaves", 0)) * share), 0)
	return {"raw": raw_share, "share": share, "stems": stems, "ears": ears, "leaves": leaves}

static func wheat_leaf_parents(counts: Dictionary) -> PackedInt32Array:
	var stems: int = int(counts["stems"])
	var leaves: int = int(counts["leaves"])
	var out := PackedInt32Array()
	for l: int in range(leaves):
		out.append(mini(floori(float(l) * float(stems) / float(maxi(leaves, 1))), stems - 1))
	return out

static func _nested_picks(count: int, shares: Array[float]) -> Array:
	var first_pos: Array[int] = _spread_positions(count, shares[0])
	var first: Array[int] = []
	for p: int in first_pos:
		first.append(p)
	var second_pos: Array[int] = _spread_positions(first.size(), shares[1] / shares[0])
	var second: Array[int] = []
	for p: int in second_pos:
		second.append(first[p])
	return [first, second]

static func wheat_lods(spec: Dictionary, arrays: Array, variant: int = 0) -> Dictionary:
	if not bool(spec.get("wheat", false)):
		return {}
	var counts: Dictionary = wheat_counts(spec, variant)
	var ears: int = int(counts["ears"])
	var stems: int = int(counts["stems"])
	var leaves: int = int(counts["leaves"])
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var cursor: int = 0
	var stem_slices: Array[PackedInt32Array] = []
	for b: int in range(stems):
		var count: int = 21 if b < ears else 9
		if cursor + count > full.size():
			return {}
		stem_slices.append(full.slice(cursor, cursor + count))
		cursor += count
	var leaf_slices: Array[PackedInt32Array] = []
	for l: int in range(leaves):
		if cursor + 3 > full.size():
			return {}
		leaf_slices.append(full.slice(cursor, cursor + 3))
		cursor += 3
	if cursor != full.size():
		return {}
	var stem_picks: Array = _nested_picks(stems, LOD_WHEAT_STEMS)
	var parents: PackedInt32Array = wheat_leaf_parents(counts)
	var radius: float = maxf(float(spec.get("spread", 0.8)) * 0.5, 1.0)
	var lods: Dictionary = {}
	for level: int in range(LOD_WHEAT_STEMS.size()):
		var out := PackedInt32Array()
		var kept: Dictionary = {}
		var stem_kept: Array = stem_picks[level]
		for b: int in stem_kept:
			kept[b] = true
			out.append_array(stem_slices[b])
		for l: int in range(leaves):
			if kept.has(parents[l]):
				out.append_array(leaf_slices[l])
		lods[radius * LOD_KEY_RADIUS[level]] = out
	return lods

static func _wheat_arrays(spec: Dictionary, tint: Color, variant: int) -> Array:
	var build := LushBuild.new()
	var salt: int = variant * 17
	var counts: Dictionary = wheat_counts(spec, variant)
	var stems: int = int(counts["stems"])
	var ears: int = int(counts["ears"])
	var leaves: int = int(counts["leaves"])
	var radius: float = float(spec["spread"]) * 0.5
	var lean: float = float(spec.get("lean", 0.16))
	var stem_width: float = float(spec.get("width", 0.016))
	var ear_length: float = clampf(float(spec.get("ear_length", 0.24)), 0.08, 0.45)
	var ear_width: float = float(spec.get("ear_width", 0.036))
	var leaf_reach: float = float(spec.get("leaf_reach", 0.26))
	var leaf_width: float = float(spec.get("leaf_width", 0.036))
	var parents: PackedInt32Array = wheat_leaf_parents(counts)
	var palette: Array = spec.get("palette", [Color(0.85, 0.67, 0.30)])
	var foot: Color = PlantColours.calmed(spec["foot"] as Color) * tint
	var ear_low: Color = PlantColours.calmed(spec["ear_low"] as Color) * tint
	var ear_tip: Color = PlantColours.calmed(spec["ear_tip"] as Color) * tint
	var leaf_foot: Color = PlantColours.calmed(spec["leaf_foot"] as Color) * tint
	var leaf_tip: Color = PlantColours.calmed(spec["leaf_tip"] as Color) * tint
	var wind_angle: float = ValueHash.cell(variant, 131, 109) * TAU
	var wave_angle: float = wind_angle + 0.35
	var wave_dir := Vector3(cos(wave_angle), 0.0, sin(wave_angle))
	var wave_phase: float = ValueHash.cell(variant, 137, 113) * TAU
	var frames: Array = []
	for b: int in range(stems):
		var frac: float = (float(b) + 0.5) / float(stems)
		var angle: float = float(b) * 2.39996323 + (ValueHash.cell(b, stems + salt, 71) - 0.5) * 0.45
		var reach: float = radius * sqrt(frac) * lerpf(0.84, 1.0, ValueHash.cell(b, stems + salt, 72))
		var root := Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
		var wave: float = 0.5 + 0.5 * sin(root.dot(wave_dir) * 6.0 + wave_phase)
		var tall: float = lerpf(0.78, 1.0, ValueHash.cell(b, stems + salt, 73)) * lerpf(0.93, 1.0, wave)
		var spread_angle: float = wind_angle + (ValueHash.cell(b, stems + salt, 74) - 0.5) * 0.55
		var out := Vector3(cos(spread_angle), 0.0, sin(spread_angle))
		var side_angle: float = spread_angle + PI * 0.5 + (ValueHash.cell(b, stems + salt, 110) - 0.5) * 1.1
		var side := Vector3(cos(side_angle), 0.0, sin(side_angle))
		var bend: float = lean * tall * lerpf(0.78, 1.18, ValueHash.cell(b, stems + salt, 75))
		var bow: float = (ValueHash.cell(b, stems + salt, 76) - 0.5) * 0.1 * tall
		frames.append([root, out, side, tall, bend, bow, wave])
	for b: int in range(stems):
		var frame: Array = frames[b]
		var root: Vector3 = frame[0]
		var out: Vector3 = frame[1]
		var side: Vector3 = frame[2]
		var tall: float = float(frame[3])
		var bend: float = float(frame[4])
		var bow: float = float(frame[5])
		var wave: float = float(frame[6])
		var shade: float = lerpf(0.84, 1.0, ValueHash.cell(b, stems + salt, 77))
		var tone_index: int = clampi(int(ValueHash.cell(b, stems + salt, 78) * float(palette.size())), 0, palette.size() - 1)
		var tone: Color = PlantColours.calmed(palette[tone_index] as Color) * tint
		tone = tone.lerp(ear_tip, wave * 0.32)
		var c_foot := Color(foot.r * shade, foot.g * shade, foot.b * shade)
		var c_stem: Color = tone.lerp(foot, 0.18) * lerpf(0.94, 1.04, shade)
		var stem_half: float = stem_width * 0.5 * lerpf(0.82, 1.16, ValueHash.cell(b, stems + salt, 79))
		var end_t: float = 1.0 - ear_length if b < ears else 1.0
		build.blade(root, out, side, tall, bend, bow, end_t, stem_half, c_foot, c_stem)
		if b < ears:
			var ear_half: float = ear_width * 0.5 * lerpf(0.86, 1.12, ValueHash.cell(b, stems + salt, 80))
			var c_ear_low: Color = ear_low.lerp(tone, 0.45)
			var c_ear_mid: Color = tone.lerp(ear_tip, 0.35)
			var c_ear_high: Color = ear_tip.lerp(tone, 0.22)
			build.ear(root, out, side, tall, Vector2(bend, bow), end_t, ear_half, c_ear_low, c_ear_mid, c_ear_high)
	for l: int in range(leaves):
		var b: int = parents[l]
		var frame: Array = frames[b]
		var root: Vector3 = frame[0]
		var out: Vector3 = frame[1]
		var side: Vector3 = frame[2]
		var tall: float = float(frame[3])
		var bend: float = float(frame[4])
		var bow: float = float(frame[5])
		var end_t: float = 1.0 - ear_length if b < ears else 1.0
		var mid_t: float = end_t * 0.52
		var along: float = end_t * lerpf(0.22, 0.62, ValueHash.cell(l, leaves + salt, 81))
		var mid_point: Vector3 = build.stem_point(root, out, side, tall, bend, bow, mid_t)
		var node: Vector3
		if along <= mid_t:
			node = root.lerp(mid_point, along / maxf(mid_t, 1e-5))
		else:
			var tip_point: Vector3 = build.stem_point(root, out, side, tall, bend, bow, end_t)
			node = mid_point.lerp(tip_point, (along - mid_t) / maxf(end_t - mid_t, 1e-5))
		var leaf_angle: float = ValueHash.cell(l, leaves + salt, 82) * TAU
		var leaf_out := Vector3(cos(leaf_angle), 0.0, sin(leaf_angle))
		var leaf_side := Vector3(-leaf_out.z, 0.0, leaf_out.x)
		var rise: float = lerpf(-0.06, 0.16, ValueHash.cell(l, leaves + salt, 83))
		var reach_l: float = leaf_reach * lerpf(0.62, 1.0, ValueHash.cell(l, leaves + salt, 84))
		var leaf_half: float = leaf_width * 0.5 * lerpf(0.7, 1.08, ValueHash.cell(l, leaves + salt, 85))
		var shade: float = lerpf(0.85, 1.02, ValueHash.cell(l, leaves + salt, 86))
		var c_leaf_foot := Color(leaf_foot.r * shade, leaf_foot.g * shade, leaf_foot.b * shade)
		var c_leaf_tip := Color(leaf_tip.r * shade, leaf_tip.g * shade, leaf_tip.b * shade)
		build.tuft(node, leaf_out, leaf_side, rise, reach_l, 0.0, leaf_half, c_leaf_foot, c_leaf_tip)
	return build.arrays()

static func _lush_arrays(spec: Dictionary, tint: Color, variant: int) -> Array:
	var build := LushBuild.new()
	var salt: int = variant * 17
	var counts: Dictionary = lush_counts(spec, variant)
	var width_boost: float = float(counts["width_boost"])
	var radius: float = float(spec.get("radius", 2.0))
	var lean: float = float(spec.get("lean", 0.45))
	var low: float = float(spec.get("low", 0.5))
	var lean_vary: float = float(spec.get("lean_vary", 0.35))
	var width: float = float(spec.get("width", 0.04)) * width_boost
	var dry: float = float(spec.get("dry", 0.0))
	var seed_len: float = clampf(float(spec.get("seed_len", 0.28)), 0.05, 0.7)
	var seed_r: float = float(spec.get("seed_r", 0.02))
	var seed_colours: Array = spec.get("seed_colours", [Color.WHITE])
	var blade_colours := PackedColorArray([
		PlantColours.calmed(spec["foot"] as Color) * tint, PlantColours.calmed(spec["tip"] as Color) * tint,
		PlantColours.calmed(spec.get("dry_foot", spec["foot"]) as Color) * tint, PlantColours.calmed(spec.get("dry_tip", spec["tip"]) as Color) * tint,
	])
	var hue: float = float(spec.get("hue", 0.0))
	var tall_count: int = int(counts["tall"])
	var seeded: int = int(counts["seeded"])
	var bunches: int = maxi(int(spec.get("bunches", 4)), 1)
	for b: int in range(tall_count):
		var bunch: int = floori(float(b * bunches) / float(tall_count))
		var bunch_angle: float = float(bunch) * 2.39996323 + ValueHash.cell(bunch, bunches + salt, 71) * 0.8
		var bunch_reach: float = radius * sqrt((float(bunch) + 0.7) / float(bunches))
		var centre: Vector3 = Vector3(cos(bunch_angle), 0.0, sin(bunch_angle)) * bunch_reach
		var fan: float = bunch_angle + (ValueHash.cell(bunch, bunches + salt, 72) - 0.5) * 0.5
		var angle: float = fan + (ValueHash.cell(b, tall_count + salt, 73) - 0.5) * 1.25
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var first_b: int = ceili(float(bunch) * float(tall_count) / float(bunches))
		var next_b: int = ceili(float(bunch + 1) * float(tall_count) / float(bunches))
		var slot: float = (float(b - first_b) + 0.5) / float(maxi(next_b - first_b, 1)) - 0.5
		var root: Vector3 = centre + side * radius * 0.28 * slot + out * radius * 0.035 * ValueHash.cell(b, tall_count + salt, 74)
		var tall: float = lerpf(low, 1.0, sqrt(ValueHash.cell(b, tall_count + salt, 63)))
		var vary: float = lerpf(lean_vary, 1.0, ValueHash.cell(b, tall_count + salt, 64))
		var bend: float = lean * vary * tall
		var bow: float = (ValueHash.cell(b, tall_count + salt, 65) - 0.5) * 0.3 * tall
		var paired: Array[Color] = _lush_colours(blade_colours, hue, dry, b, tall_count + salt, 66)
		var shade: float = lerpf(0.78, 0.98, ValueHash.cell(b, tall_count + salt, 88))
		var c_foot: Color = paired[0]
		c_foot = Color(c_foot.r * shade, c_foot.g * shade, c_foot.b * shade)
		var c_tip: Color = paired[1]
		var streak: bool = b < seeded
		var end_t: float = 1.0 - seed_len if streak else 1.0
		var half_width: float = width * lerpf(0.76, 1.3, ValueHash.cell(b, tall_count + salt, 75))
		build.blade(root, out, side, tall, bend, bow, end_t, half_width, c_foot, c_tip)
		if streak:
			var seed_colour: Color = PlantColours.calmed(seed_colours[posmod(b + variant, seed_colours.size())] as Color) * tint
			var ear_width: float = seed_r * lerpf(0.86, 1.1, ValueHash.cell(b, tall_count + salt, 76))
			build.spike(root, out, side, tall, bend, bow, end_t, ear_width, seed_colour)
	var under: int = int(counts["under"])
	var under_low: float = float(spec.get("under_low", 0.22))
	var under_high: float = float(spec.get("under_high", 0.5))
	for u: int in range(under):
		var root_angle: float = float(u) * 2.39996323 + (ValueHash.cell(u, under + salt, 81) - 0.5) * 0.35
		var frac: float = clampf((float(u) + 0.5) / maxf(float(under), 1.0), 0.0, 1.0)
		var reach: float = radius * sqrt(frac)
		var root: Vector3 = Vector3(cos(root_angle), 0.0, sin(root_angle)) * reach
		var angle: float = root_angle + (ValueHash.cell(u, under + salt, 83) - 0.5) * 1.1
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var tall: float = lerpf(under_low, under_high, ValueHash.cell(u, under + salt, 63))
		var vary: float = lerpf(lean_vary, 1.0, ValueHash.cell(u, under + salt, 64))
		var bend: float = lean * 0.85 * vary * tall
		var bow: float = (ValueHash.cell(u, under + salt, 65) - 0.5) * 0.32 * tall
		var paired: Array[Color] = _lush_colours(blade_colours, hue, dry * 0.75, u, under + salt, 84)
		var shade: float = lerpf(0.78, 0.98, ValueHash.cell(u, under + salt, 88))
		var c_foot: Color = paired[0].lerp(paired[1], 0.14)
		c_foot = Color(c_foot.r * shade, c_foot.g * shade, c_foot.b * shade)
		var c_tip: Color = paired[0].lerp(paired[1], 0.88)
		var half_width: float = width * 1.05 * lerpf(0.85, 1.2, ValueHash.cell(u, under + salt, 87))
		build.tuft(root, out, side, tall, bend, bow, half_width, c_foot, c_tip)
	return build.arrays()

static func _lush_colours(colours: PackedColorArray, hue: float, dry: float, index: int, span: int, salt: int) -> Array[Color]:
	var offset: int = 2 if ValueHash.cell(index, span, salt) < dry else 0
	var foot: Color = colours[offset]
	var tip: Color = colours[offset + 1]
	var lift: float = 1.0 + (ValueHash.cell(index, span, salt + 1) - 0.5) * hue
	var warm: float = (ValueHash.cell(index, span, salt + 2) - 0.5) * hue * 0.5
	foot = Color(foot.r * lift * (1.0 + warm), foot.g * lift, foot.b * lift * (1.0 - warm))
	tip = Color(tip.r * lift * (1.0 + warm), tip.g * lift, tip.b * lift * (1.0 - warm))
	return [foot, tip]

static func _quad(buf: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cc: Color) -> void:
	var at: int = (buf[0] as Array).size()
	(buf[0] as Array).append_array([a, b, c, d])
	(buf[1] as Array).append_array([n, n, n, n])
	(buf[2] as Array).append_array([ca, ca, cc, cc])
	(buf[3] as Array).append_array([at, at + 2, at + 1, at + 1, at + 2, at + 3])

static func _blade(buf: Array, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cc: Color) -> void:
	var at: int = (buf[0] as Array).size()
	(buf[0] as Array).append_array([a, b, c])
	(buf[1] as Array).append_array([n, n, n])
	(buf[2] as Array).append_array([ca, ca, cc])
	(buf[3] as Array).append_array([at, at + 2, at + 1])
