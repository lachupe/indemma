class_name CoverSettle
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const EAR_LENGTH: float = 0.16
const EAR_WIDTH: float = 1.8
const PATH_CLEAR: float = 0.32
const PATH_MARKED: float = 0.45
const PATH_CLEAR_TREE: float = 0.12
const VERGE_PIECES: Array[String] = ["apple_tree"]
const STEEP: float = 0.7
const WATER_CLEAR: float = 0.25
const WET_REACH: float = 3.0
const WORN_EDGE: float = 0.5
const ROAD_STONE_REACH: float = 0.4
const ROAD_STONE_CENTRE: float = 0.12
const ROAD_STONE_CENTRE_KEEP: float = 0.2
const ROAD_STONE_VERGE: float = 0.3
const ROAD_STONE_VERGE_KEEP: float = 0.45
const WORN_KEEP: float = 0.45
const FOOT_MARGIN: float = 0.5

const KEY: int = 0
const POSE: int = 1
const CUSTOM: int = 2
const START: int = 3
const COUNTED: int = 4
const MADE_OF: int = 5

var layer: String = ""
var layout: MapLayout = null
var claims: Dictionary = {}
var west: int = 0
var north: int = 0
var width: int = 0
var classes: Image = null
var paint: Image = null
var paint_origin := Vector2i.ZERO
var origin := Vector3i.ZERO
var base := Vector3.ZERO
var dial_on: bool = false
var looks: Dictionary = {}
var known: Dictionary = {}
var _cells: Dictionary[Vector2i, Array] = {}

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
	origin = at
	base = corner
	dial_on = dialled
	looks = table
	known = made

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
	var height: float = row[3]
	if piece == "marsh_blades" and not is_nan(layout.ground.water_near(p.x, p.y, WET_REACH)):
		piece = "reed"
	var distance: float = path_distance(p, west, north, paint, paint_origin, layer)
	if layer == "grass" and piece != "fine_worn" and distance < WORN_EDGE:
		if CoverPlan.hash_at(p, 91) > WORN_KEEP:
			return []
		piece = "fine_worn"
		height = CoverPlan.height_of(piece, CoverPlan.hash_at(p, 92))
	var on_way: bool = piece == "road_stone"
	if on_way:
		if distance < ROAD_STONE_CENTRE and CoverPlan.hash_at(p, 94) > ROAD_STONE_CENTRE_KEEP:
			return []
		if distance >= ROAD_STONE_REACH or (distance >= ROAD_STONE_VERGE and CoverPlan.hash_at(p, 93) > ROAD_STONE_VERGE_KEEP):
			return []
	var look: Array = look_row(looks, piece, row[4], fposmod(float(row[2]) * 1.618, 1.0))
	if look.is_empty():
		return []
	var y: float = ground_at(p, -1.0 if on_way else (PATH_CLEAR_TREE if piece in VERGE_PIECES else PATH_CLEAR), distance)
	if is_nan(y):
		return []
	var start: float = float(row[5]) if row.size() > 5 else 0.0
	var counted: bool = row.size() > 6 and int(row[6]) == int(PiecePlacer.CODES[PiecePlacer.COUNT]) \
		and str(PiecePlacer.kind_row(piece).get("class", "")) == PiecePlacer.COUNT
	var scale: float = float(look[2]) * height
	var at := Vector3(p.x - origin.x * Grid.SIZE, y - origin.z * Grid.LEVEL_HEIGHT - float(look[3]) * scale, p.y + origin.y * Grid.SIZE)
	var custom := Color(start, float(row[6]), float(row[7]), 0.0) if dial_on and row.size() > 7 else Color(0, 0, 0, 0)
	return [look[0], Transform3D(Basis(Vector3.UP, float(row[2])).scaled(Vector3.ONE * scale), at - base), custom, start, counted, look[4]]

func ground_at(p: Vector2, path_clear: float, path_margin: float) -> float:
	var cell_at: Vector2i = CoverPlan.cell_of(p)
	if not _cells.has(cell_at):
		_cells[cell_at] = open_cell(layout, claims, cell_at)
	var cell: Array = _cells[cell_at]
	if not bool(cell[0]):
		return NAN
	for foot: Rect2 in cell[2]:
		if foot.grow(FOOT_MARGIN).has_point(p):
			return NAN
	var y: float = layout.ground.at(p.x, p.y)
	var slope: float = maxf(absf(layout.ground.at(p.x + 0.5, p.y) - y), absf(layout.ground.at(p.x, p.y + 0.5) - y)) / 0.5
	if slope > STEEP:
		return NAN
	var water: float = layout.ground.water_near(p.x, p.y, 0.5)
	if not is_nan(water) and water > y - WATER_CLEAR:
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
			rooms.append([str(id), Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)])
	var feet: Array[Rect2] = []
	if claims.has(at):
		var foot: Rect2 = FootRead.footprint_rect(layout, StringName(str(claims[at])))
		if foot.has_area():
			feet.append(Rect2(foot.position.x * Grid.SIZE, -foot.end.y * Grid.SIZE, foot.size.x * Grid.SIZE, foot.size.y * Grid.SIZE))
	return [open, rooms, feet]

static func water_refuses(p: Vector2, west: int, north: int, width: int, classes: Image) -> bool:
	if classes == null:
		return false
	var per: float = float(classes.get_width()) / maxf(float(width), 1.0)
	var u: int = clampi(floori((p.x / Grid.SIZE - west + 0.5) * per), 0, classes.get_width() - 1)
	var v: int = clampi(floori((north + 0.5 + p.y / Grid.SIZE) * per), 0, classes.get_height() - 1)
	return LandClasses.is_water(classes.get_pixel(u, v))

static func path_paint(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i) -> Color:
	if paint == null:
		return Color(1.0, 1.0, 0.0, 0.0)
	var fine: float = WorldSurfaceScript.FINE_PER_CELL
	var fx: int = floori((p.x / Grid.SIZE - (west - 0.5)) * fine) - paint_origin.x
	var fy: int = floori(((north + 0.5) + p.y / Grid.SIZE) * fine) - paint_origin.y
	if fx >= 0 and fy >= 0 and fx < paint.get_width() and fy < paint.get_height():
		return paint.get_pixel(fx, fy)
	return Color(1.0, 1.0, 0.0, 0.0)

static func path_distance(p: Vector2, west: int, north: int, paint: Image, paint_origin: Vector2i, layer: String) -> float:
	var pixel: Color = path_paint(p, west, north, paint, paint_origin)
	return 1.0 if layer == "grass" and pixel.b < PATH_MARKED else pixel.g

static func look_table() -> Dictionary:
	var table: Dictionary = {}
	for piece: String in PiecePlacer.kinds():
		table[piece] = look_facts(PiecePlacer.kind_row(piece))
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
	for name: String in models:
		var own: bool = name.begins_with("lcplants_") or name.begins_with("desolation_models_")
		per.append(float(spec.get("size", 1.0)) / middle if own else NatureKit.scale_for(name, 1.0))
		sink.append(float(NatureKit.entry_of(name).get("sink", 0.0)) + NatureKit.base_of(name))
	var clump: String = spec.get("clump", "")
	return {"models": models, "per": per, "sink": sink, "clump": clump if CoverPlan.CLUMPS.has(clump) else "",
		"stand_scale": float(spec.get("stand_scale", 1.0))}

static func look_row(table: Dictionary, piece: String, tint: Color, pick: float) -> Array:
	var facts: Dictionary = table.get(piece, {})
	if facts.is_empty():
		return []
	var models: Array[String] = facts["models"]
	if not models.is_empty():
		var at: int = mini(int(pick * models.size()), models.size() - 1)
		return ["model|" + models[at], "model", (facts["per"] as PackedFloat32Array)[at], (facts["sink"] as PackedFloat32Array)[at], models[at]]
	var clump: String = facts["clump"]
	if clump.is_empty():
		return []
	var variant: int = mini(int(pick * CoverPlan.VARIANTS.size()), CoverPlan.VARIANTS.size() - 1) if (CoverPlan.CLUMPS[clump] as Dictionary).has("low") else 0
	return ["clump|%s|%.2f,%.2f,%.2f|%d" % [clump, tint.r, tint.g, tint.b, variant], "clump", float(facts["stand_scale"]), 0.02, [clump, tint, variant]]

static func drawable(name: String) -> bool:
	return NatureKit.has(name) and ResourceLoader.exists(NatureKit.path_of(name))

static func clump_mesh(spec: Dictionary, tint: Color, mat: Material, variant: int = 0) -> ArrayMesh:
	return clump_wrap(clump_arrays(spec, tint, variant), mat)

static func clump_wrap(arrays: Array, mat: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh

static func clump_arrays(spec: Dictionary, tint: Color, variant: int = 0) -> Array:
	var fine: bool = spec.has("low")
	var share: float = CoverPlan.VARIANTS[clampi(variant, 0, CoverPlan.VARIANTS.size() - 1)] if fine else 1.0
	var blades: int = maxi(roundi(int(spec["blades"]) * share), 2 if fine else 1)
	var spread: float = float(spec["spread"]) * (1.0 / sqrt(share) if fine else 1.0)
	var lean: float = float(spec["lean"])
	var round_: bool = bool(spec.get("round", false))
	var foot: Color = (spec["foot"] as Color) * tint
	var tip: Color = (spec["tip"] as Color) * tint
	var has_ear: bool = spec.has("ear")
	var ear: Color = (spec.get("ear", Color.WHITE) as Color) * tint
	var salt: int = variant * 17
	var buf: Array = [[], [], [], []]
	var heads: int = int(spec.get("heads", 0))
	var head_colours: Array = spec.get("head_colours", [Color.WHITE])
	var seed_heads: int = int(spec.get("seed_heads", 0))
	var seed_colours: Array = spec.get("seed_colours", [Color.WHITE])
	var seed_len: float = float(spec.get("seed_len", EAR_LENGTH))
	var soft: bool = bool(spec.get("up_normal", false))
	for b: int in range(blades):
		var angle: float = (b + ValueHash.cell(b, blades + salt, 61) * 0.6) * TAU / blades
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x)
		var from: Vector3 = out * spread * 0.5 * ValueHash.cell(b, blades + salt, 62)
		var low: float = float(spec.get("low", 0.7))
		var tall: float = lerpf(low, 1.0, ValueHash.cell(b, blades + salt, 63)) * (0.6 if round_ else 1.0)
		var bend: float = lean * (lerpf(float(spec["lean_vary"]), 1.0, ValueHash.cell(b, blades + salt, 64)) if fine else 1.0)
		var top: Vector3 = from + out * bend * (1.2 if round_ else 1.0) + Vector3.UP * tall
		var wide: float = float(spec["width"]) * lerpf(0.65, 1.25, ValueHash.cell(b, blades + salt, 68)) if fine and soft \
			else (float(spec["width"]) if fine else (0.32 if round_ else float(spec.get("width", 0.07))) * maxf(spread, 0.3))
		var narrow: float = wide * (0.7 if round_ else (0.6 if has_ear else (0.08 if fine else 0.15)))
		var n: Vector3 = (top - from).cross(side).normalized()
		if soft:
			n = (n * 0.25 + Vector3.UP * 0.75).normalized()
		var seeded: bool = b < roundi(seed_heads * share + 0.49)
		var blade_top: Vector3 = top - (top - from) * seed_len if seeded else top
		var c_foot: Color = foot
		var c_tip: Color = tip
		if fine:
			if ValueHash.cell(b, blades + salt, 65) < float(spec.get("dry", 0.0)):
				c_foot = (spec["dry_foot"] as Color) * tint
				c_tip = (spec["dry_tip"] as Color) * tint
			var hue: float = float(spec.get("hue", 0.0))
			var lift: float = 1.0 + (ValueHash.cell(b, blades + salt, 66) - 0.5) * hue
			var warm: float = (ValueHash.cell(b, blades + salt, 67) - 0.5) * hue * 0.5
			c_foot = Color(c_foot.r * lift * (1.0 + warm), c_foot.g * lift, c_foot.b * lift * (1.0 - warm))
			c_tip = Color(c_tip.r * lift * (1.0 + warm), c_tip.g * lift, c_tip.b * lift * (1.0 - warm))
		if fine:
			_blade(buf, from - side * wide, from + side * wide, blade_top, n, c_foot, c_tip)
		else:
			_quad(buf, from - side * wide, from + side * wide, top - side * narrow, top + side * narrow, n, c_foot, c_tip)
		if has_ear:
			_ear(buf, from, top, side, wide * EAR_WIDTH, n, ear)
		if b < roundi(heads * share + 0.49):
			var colour: Color = (head_colours[posmod(b + variant, head_colours.size())] as Color) * tint
			var r: float = float(spec.get("head_r", 0.05))
			var up := Vector3.UP
			_quad(buf, top - side * r - out * r * 0.5 + up * 0.01, top + side * r - out * r * 0.5 + up * 0.01,
				top - side * r + out * r + up * 0.03, top + side * r + out * r + up * 0.03, (out * 0.3 + up).normalized(), colour, colour)
		if seeded:
			var seed_colour: Color = (seed_colours[posmod(b + variant, seed_colours.size())] as Color) * tint
			_ear(buf, from, top, side, float(spec.get("seed_r", 0.06)), n, seed_colour, seed_len)
	for l: int in range(roundi(int(spec.get("leaves", 0)) * share + 0.49)):
		var angle: float = ValueHash.cell(l, variant, 68) * TAU
		var at_l: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * spread * 0.4 * ValueHash.cell(l, variant, 69) + Vector3.UP * lerpf(0.4, 0.9, ValueHash.cell(l, variant, 70))
		var leaf: Color = (spec.get("leaf", foot) as Color) * tint * lerpf(0.9, 1.1, ValueHash.cell(l, variant, 71))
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

static func _ear(buf: Array, from: Vector3, top: Vector3, side: Vector3, w: float, n: Vector3, ear: Color, length: float = EAR_LENGTH) -> void:
	var run: Vector3 = top - from
	var low_at: Vector3 = top - run * length
	var belly: Vector3 = top - run * (length * 0.66)
	var at: int = (buf[0] as Array).size()
	(buf[0] as Array).append_array([low_at, belly - side * w, belly + side * w, top])
	(buf[1] as Array).append_array([n, n, n, n])
	(buf[2] as Array).append_array([ear * 0.85, ear, ear, ear * 1.08])
	(buf[3] as Array).append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])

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
