class_name FrameLand
extends RefCounted
## The land and water the bake made for each local frame of two storeys or more (data/world/frame_land.bin, bake/side_pieces/frame_land.py, FEAT.231):
## the drawer (the reader is FrameLandFile, in the rooms layer, which MapTerrain asks). A frame that has a land is drawn on it: its
## terraced ground, the earth or rock faces at the drops, and a water sheet at each body's level in the water's look (a river's, a lake's, the sea's). InstanceSurround makes no ground and no sea
## of its own for such a frame; a frame with no land (one storey, or no file) draws its surround as before. The client decides nothing:
## heights, kinds, faces and bodies are the file's.
## The file's layout: FrameLandFile.

const Shore = preload("res://src/runtime/world/frame_shore.gd")
const OPEN: int = FrameLandFile.OPEN
const ROOM: int = FrameLandFile.ROOM
const ROCK: int = FrameLandFile.ROCK
const WATER: int = FrameLandFile.WATER
## The bed's colour against the land's.
const BED_SHADE: float = 0.55
const EDGE_CELLS: float = 2.0
const EDGE_WANDER: float = 0.45
const EDGE_SEED: int = 261
const EDGE_FREQUENCY: float = 0.004
## How far the far plane reaches past the land's border (the instance haze has taken everything long before).
const FAR: float = 3000.0
const FAR_UNDER: float = 1.0
## The far plane's colour against the land's ground, a little darker for depth.
const FAR_SHADE: float = 0.85
## The face families' colours (bake/planes/face_kinds.py KINDS order: rock, clay, sandstone, ice, bank, chalk), a shade a face by its point.
const FAMILY_COLOURS: Dictionary[String, Color] = {
	"rock": Color(0.42, 0.40, 0.38), "clay": Color(0.40, 0.31, 0.22), "sandstone": Color(0.62, 0.43, 0.26),
	"ice": Color(0.72, 0.80, 0.85), "bank": Color(0.36, 0.30, 0.20), "chalk": Color(0.80, 0.78, 0.72),
}
const FAMILY_DEFAULT: String = "clay"
const DRY_RETAINING: int = -1
const SLIVER: float = 0.01
const SLOPE_MOST: float = 2.0
const BEHIND_SIDE: float = 0.3
const WALL_FACE: float = 0.15
## Points a ground quad spans at most along a row (half a cell), so that the land's colour changes over it (soil_at()) unstreaked.
const RUN_MOST: int = 4
const FLAT: PackedVector3Array = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
## The open land's dry earth (InstanceSurround.DRY_EARTH) and how much of it shows in patches.
const DRY_SHARE: float = 0.4
## The soil's noise (soil_at()): its seed, and its frequency a window unit (patches some eight cells across).
const SOIL_SEED: int = 231
const SOIL_FREQUENCY: float = 0.008

## The window coordinate of a point's left edge (column `i`) and top edge (row `j`).
static func window_x(land: Dictionary, per: int, origin: Vector3i, i: int) -> float:
	return (float(land["west"]) + float(i) / per - 0.5 - origin.x) * Grid.SIZE

static func window_z(land: Dictionary, per: int, origin: Vector3i, j: int) -> float:
	return (float(j) / per - float(land["north"]) - 0.5 + origin.y) * Grid.SIZE

static func make(land: FrameLandFile, frame: StringName, origin: Vector3i, grounds: Array, shown: int, floors: Array = [],
		voids: Array[Rect2] = [], own: Array = []) -> Dictionary:
	var e: Dictionary = land.entry(frame)
	var header: Dictionary = land.header
	var body: PackedByteArray = land.body
	if e.is_empty():
		return {}
	var per: int = int(header.get("per", 8))
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var lift: float = float(origin.z) * float(header.get("level_height", 4.6))
	var blocked := PackedByteArray()
	if not voids.is_empty():
		blocked.resize(wide * deep)
		blocked.fill(0)
		var west: float = float(e["west"])
		var north: float = float(e["north"])
		for rect: Rect2 in voids:
			var i0: int = maxi(floori((rect.position.x / Grid.SIZE - west + float(origin.x) + 0.5) * per), 0)
			var i1: int = mini(ceili((rect.end.x / Grid.SIZE - west + float(origin.x) + 0.5) * per) - 1, wide - 1)
			var j0: int = maxi(floori((rect.position.y / Grid.SIZE + north - float(origin.y) + 0.5) * per), 0)
			var j1: int = mini(ceili((rect.end.y / Grid.SIZE + north - float(origin.y) + 0.5) * per) - 1, deep - 1)
			for j: int in range(j0, j1 + 1):
				for i: int in range(i0, i1 + 1):
					blocked[j * wide + i] = 1
	var families: Array = header.get("families", [])
	var count: int = int(e["count"])
	var at: int = int(e["offset"])
	var cut: float = FrameLandFile.cut_level(header, shown) - lift
	var kinds := land.kinds_on(frame, shown)
	FrameLandFile.as_rock(kinds)
	var sockets := PackedByteArray()
	sockets.resize(count)
	var heights := drawn_heights(land, frame, origin, shown, floors, kinds, sockets)
	var faces: PackedByteArray = body.slice(at + 3 * count, at + 4 * count)
	var waters: PackedByteArray = body.slice(at + 4 * count, at + 5 * count)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var ground: Color = grounds[0] if not grounds.is_empty() else Color(0.42, 0.45, 0.34)
	var soil := Soil.new(grounds, origin, (wide + 1) * (deep + 1))
	var bed: Color = ground * BED_SHADE
	bed.a = 0.5
	var sheets: Dictionary = {}
	var band: int = edge_band(per, wide, deep)
	var far := far_levels(heights, kinds, waters, wide, deep, band)
	var corners: PackedFloat32Array = edge_corners(heights, kinds, wide, deep, far, band, e, per, origin)
	var gradients := join_soil(corners, heights, kinds, waters, wide, deep, Grid.SIZE / per, land.slope_on(frame, shown))
	for cut_floor: Dictionary in floors:
		if slopes(cut_floor):
			join_slope(corners, heights, kinds, waters, cut_floor, e, per, origin, floors)
		if cut_floor.has("banks"):
			join_banks(corners, heights, kinds, waters, cut_floor["banks"], e, per, origin)
	var levels := {}
	var sheet_levels := {}
	var rounded := {}
	for body_info: Dictionary in e.get("bodies", []):
		var id := int(body_info["id"])
		if not sheet_shown(e, id, shown, cut + lift):
			continue
		sheet_levels[id] = water_level(e, id) - lift
		if water_kind(e, id) == "river":
			levels[id] = sheet_levels[id]
		if water_kind(e, id) == "river" or body_info.has("course") or (e.has("beaches") and water_kind(e, id) == "sea"):
			rounded[id] = sheet_levels[id]
	var cover := land.cover_plane(frame)
	var masonry: Dictionary[int, Vector2] = {}
	var shore := Shore.contour(corners, heights, kinds, waters, wide, deep, Grid.SIZE / per, rounded, gradients)
	var start := Vector2(window_x(e, per, origin, 0), window_z(e, per, origin, 0))
	var doorways := doorway_lines(floors, start, Grid.SIZE / per)
	var unmarked := kinds.duplicate()
	for k: int in range(count):
		if sockets[k] != 0 and kinds[k] == OPEN:
			kinds[k] = ROOM
	var beside := join_walled(corners, gradients, heights, kinds, waters, wide, deep, Grid.SIZE / per, start, doorways)
	var splits := join_cliffs(corners, beside, gradients, heights, kinds, waters, Vector2i(wide, deep), Grid.SIZE / per, start, doorways)
	join_shores(splits, corners, beside, heights, kinds, waters, Vector2i(wide, deep), Grid.SIZE / per, start, doorways)
	for j: int in range(deep):
		var i: int = 0
		var z0: float = window_z(e, per, origin, j)
		var z1: float = window_z(e, per, origin, j + 1)
		while i < wide:
			var k: int = j * wide + i
			if not blocked.is_empty() and blocked[k] != 0:
				i += 1
				continue
			var kind: int = kinds[k]
			if kind == ROCK:
				i += 1
				continue
			var h: float = heights[k]
			var w: int = waters[k]
			var top: int = j * (wide + 1) + i
			var low: int = top + wide + 1
			var edges: PackedFloat32Array = beside if kind == OPEN else corners
			if tapered(edges, splits, wide, j, i):
				var rises := quad_corners(edges, splits, wide, j, i)
				var xa: float = window_x(e, per, origin, i)
				var xb: float = window_x(e, per, origin, i + 1)
				if shore.has(top) or shore.has(top + 1) or shore.has(low) or shore.has(low + 1):
					var points: Array[Vector3] = [Vector3(xa, h, z0), Vector3(xb, h, z0), Vector3(xb, h, z1), Vector3(xa, h, z1)]
					var indices: Array[int] = [top, top + 1, low + 1, low]
					var shades: Array[Color] = []
					var leans: Array[Vector3] = []
					var center := (points[0] + points[2]) * 0.5
					for m: int in 4:
						var idx := indices[m]
						if not is_nan(rises[m]):
							points[m].y = rises[m]
						if shore.has(idx):
							points[m] += shore[idx] as Vector3
						leans.append(gradients[idx] if gradients[idx] != Vector3.ZERO else Vector3.UP)
						shades.append(bed if w != 0 else soil.at(points[m]))
					Shore.bank(verts, norms, cols, points, shades, center, bed if w != 0 else soil.at(center), leans)
					if w != 0:
						for m: int in 4:
							points[m].y = rounded[w]
						sheet_patch(sheets, w, points[0], points[1], points[2], points[3])
					i += 1
					continue
				slope_quad(verts, norms, cols, Vector3(xa, rises[0], z0), Vector3(xb, rises[1], z0), Vector3(xb, rises[2], z1),
					Vector3(xa, rises[3], z1), h, bed if w != 0 else Color.TRANSPARENT, soil, gradients, top, low)
				if w != 0 and sheet_shown(e, w, shown, cut + lift):
					sheet_quad(sheets, w, water_level(e, w) - lift, xa, xb, z0, z1)
				i += 1
				continue
			var run: int = i + 1
			while run < wide and run - i < RUN_MOST and kinds[j * wide + run] == kind and waters[j * wide + run] == w and heights[j * wide + run] == h \
					and not tapered(edges, splits, wide, j, run) and (blocked.is_empty() or blocked[j * wide + run] == 0):
				run += 1
			var x0: float = window_x(e, per, origin, i)
			var x1: float = window_x(e, per, origin, run)
			var y: float = h
			if w != 0:
				quad(verts, norms, cols, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, bed)
			else:
				soil_quad(verts, norms, cols, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), soil, top, top + run - i, low)
			if w != 0 and sheet_shown(e, w, shown, cut + lift):
				sheet_quad(sheets, w, water_level(e, w) - lift, x0, x1, z0, z1)
			i = run
	Shore.own_ground(verts, cols, masonry, own)
	var treads := Shore.treads(verts, waters, wide, start, Grid.SIZE / per, TypedRead.arr(e, "bodies"), sheet_levels,
			beach_points(cover) if e.has("beaches") else PackedInt32Array())
	for j: int in range(deep):
		for i: int in range(wide - 1):
			var k: int = j * wide + i
			if (heights[k] == heights[k + 1] and kinds[k] == kinds[k + 1]) or kinds[k] == ROCK or kinds[k + 1] == ROCK:
				continue
			var step: float = heights[k] - heights[k + 1]
			var first := j * (wide + 1) + i + 1
			var second := first + wide + 1
			var walled := at_wall(corners, beside, first, second)
			var foot := walled and (kinds[k] == OPEN) != (kinds[k + 1] == OPEN)
			if (is_zero_approx(step) and not foot) or (not blocked.is_empty() and blocked[k if step > 0.0 else k + 1] != 0):
				continue
			var x: float = window_x(e, per, origin, i + 1)
			var za: float = window_z(e, per, origin, j)
			var zb: float = window_z(e, per, origin, j + 1)
			var lo: float = minf(heights[k], heights[k + 1])
			var hi: float = maxf(heights[k], heights[k + 1])
			var retaining := retaining_body(k, k + 1, step, unmarked, waters, cover, levels, sockets)
			var begun := verts.size()
			var colour := face_colour(faces[k if step > 0.0 else k + 1], families, k)
			var normal := Vector3(1.0 if step > 0.0 else -1.0, 0.0, 0.0)
			if foot:
				var open: int = k if kinds[k] == OPEN else k + 1
				var level: float = heights[k + k + 1 - open]
				foot_face(verts, norms, cols, Vector3(x, joined(corners, first, level), za), Vector3(x, joined(corners, second, level), zb),
					end_of(beside, splits, first, 2 + open - k, heights[open]), end_of(beside, splits, second, open - k, heights[open]), normal, colour)
			elif splits.has(first) or splits.has(second):
				split_face(verts, norms, cols, Vector3(x, 0.0, za) + shore.get(first, Vector3.ZERO), Vector3(x, 0.0, zb) + shore.get(second, Vector3.ZERO), PackedFloat32Array([
					end_of(beside, splits, first, 2, heights[k]), end_of(beside, splits, first, 3, heights[k + 1]),
					end_of(beside, splits, second, 0, heights[k]), end_of(beside, splits, second, 1, heights[k + 1])]), normal, colour)
			else:
				var sides: PackedFloat32Array = beside if kinds[k] == OPEN and kinds[k + 1] == OPEN else corners
				open_face(verts, norms, cols, Vector3(x, lo, za) + shore.get(first, Vector3.ZERO), Vector3(x, lo, zb) + shore.get(second, Vector3.ZERO),
					hi, sides[first], sides[second], normal, colour, faces_of(doorways, 0, i + 1))
			if retaining != 0:
				mark_masonry(masonry, verts, cols, begun, retaining, levels.get(retaining, lo))
	for j: int in range(deep - 1):
		var i: int = 0
		while i < wide:
			var k: int = j * wide + i
			if heights[k] == heights[k + wide] and kinds[k] == kinds[k + wide]:
				i += 1
				continue
			var step: float = heights[k] - heights[k + wide]
			var first := (j + 1) * (wide + 1) + i
			var walled := at_wall(corners, beside, first, first + 1)
			var foot := walled and (kinds[k] == OPEN) != (kinds[k + wide] == OPEN)
			if kinds[k] == ROCK or kinds[k + wide] == ROCK or (is_zero_approx(step) and not foot) \
					or (not blocked.is_empty() and blocked[k if step > 0.0 else k + wide] != 0):
				i += 1
				continue
			var run: int = i + 1
			var retaining := retaining_body(k, k + wide, step, unmarked, waters, cover, levels, sockets)
			var begun := verts.size()
			var cut_end := splits.has(first) or splits.has(first + 1)
			while run < wide and not cut_end and not splits.has((j + 1) * (wide + 1) + run + 1) and not edge_tapered(beside, first, first + 1) \
					and kinds[j * wide + run] != ROCK and kinds[j * wide + run + wide] != ROCK \
					and not edge_tapered(beside, (j + 1) * (wide + 1) + run, (j + 1) * (wide + 1) + run + 1) \
					and (blocked.is_empty() or blocked[(j if step > 0.0 else j + 1) * wide + run] == 0) \
					and heights[j * wide + run] == heights[k] and heights[j * wide + run + wide] == heights[k + wide] \
					and faces[j * wide + run] == faces[k] and faces[j * wide + run + wide] == faces[k + wide] \
					and retaining_body(j * wide + run, j * wide + run + wide, step, unmarked, waters, cover, levels, sockets) == retaining:
				run += 1
			var z: float = window_z(e, per, origin, j + 1)
			var xa: float = window_x(e, per, origin, i)
			var xb: float = window_x(e, per, origin, run)
			var lo: float = minf(heights[k], heights[k + wide])
			var hi: float = maxf(heights[k], heights[k + wide])
			var colour := face_colour(faces[k if step > 0.0 else k + wide], families, k)
			var normal := Vector3(0.0, 0.0, 1.0 if step > 0.0 else -1.0)
			if foot:
				var open: int = k if kinds[k] == OPEN else k + wide
				var level: float = heights[k + k + wide - open]
				var half: int = 0 if open == k else 2
				foot_face(verts, norms, cols, Vector3(xa, joined(corners, first, level), z), Vector3(xb, joined(corners, first + 1, level), z),
					end_of(beside, splits, first, 1 + half, heights[open]), end_of(beside, splits, first + 1, half, heights[open]), normal, colour)
			elif cut_end:
				split_face(verts, norms, cols, Vector3(xa, 0.0, z) + shore.get(first, Vector3.ZERO), Vector3(xb, 0.0, z) + shore.get(first + 1, Vector3.ZERO), PackedFloat32Array([
					end_of(beside, splits, first, 1, heights[k]), end_of(beside, splits, first, 3, heights[k + wide]),
					end_of(beside, splits, first + 1, 0, heights[k]), end_of(beside, splits, first + 1, 2, heights[k + wide])]), normal, colour)
			else:
				var sides: PackedFloat32Array = beside if kinds[k] == OPEN and kinds[k + wide] == OPEN else corners
				open_face(verts, norms, cols, Vector3(xa, lo, z) + shore.get(first, Vector3.ZERO), Vector3(xb, lo, z) + shore.get(first + run - i, Vector3.ZERO),
					hi, sides[first], sides[first + run - i], normal, colour, faces_of(doorways, 1, j + 1))
			if retaining != 0:
				mark_masonry(masonry, verts, cols, begun, retaining, levels.get(retaining, lo))
			i = run
	for drop: Dictionary in Shore.falls(waters, kinds, wide, deep, levels):
		var cell: Vector2i = drop["cell"]
		var body_id: int = drop["body"]
		var from_y: float = drop["from"]
		var to_y: float = drop["to"]
		var down: bool = drop["down"]
		var near := Vector2(window_x(e, per, origin, cell.x), window_z(e, per, origin, cell.y))
		var past := Vector2(window_x(e, per, origin, cell.x + 1), window_z(e, per, origin, cell.y + 1))
		var ends: Array[int] = [(cell.y + 1) * (wide + 1) + cell.x, (cell.y + 1) * (wide + 1) + cell.x + 1]
		if not down:
			ends = [ends[1], cell.y * (wide + 1) + cell.x + 1]
		var lip: Vector3 = shore.get(ends[0], Vector3.ZERO)
		lip += Vector3(near.x if down else past.x, from_y, past.y)
		var tip: Vector3 = shore.get(ends[1], Vector3.ZERO)
		tip += Vector3(past.x, from_y, past.y if down else near.y)
		sheet_patch(sheets, body_id, lip, tip, Vector3(tip.x, to_y, tip.z), Vector3(lip.x, to_y, lip.z))
	add_far(e, per, origin, border_profile(heights, kinds, waters, corners, beside, far, e, per, origin, blocked, floors), ground, bed, [verts, norms, cols],
		sheets, shown, cut + lift, lift, voids)
	var water: Dictionary = {}
	for id: Variant in sheets:
		water[id] = [(sheets[id] as Dictionary)["verts"], (sheets[id] as Dictionary)["norms"], (sheets[id] as Dictionary)["cols"]]
	var trees := grove_roots(e, per, origin, shown, land, frame, kinds, heights, beside)
	return {"ground": [verts, norms, cols], "masonry": masonry, "water": water, "map_origin": Vector2(origin.x, -origin.y) * Grid.SIZE, "trees": trees,
		"treads": treads,
		"drawn": {"heights": heights, "kinds": kinds, "blocked": blocked, "start": start, "step": Grid.SIZE / per, "wide": wide}}

static func stands_over(drawn: Dictionary, rect: Rect2, level: float) -> bool:
	if drawn.is_empty():
		return false
	var heights: PackedFloat32Array = drawn["heights"]
	var kinds: PackedByteArray = drawn["kinds"]
	var blocked: PackedByteArray = drawn["blocked"]
	var wide: int = drawn["wide"]
	var step: float = drawn["step"]
	var start: Vector2 = drawn["start"]
	var low := Vector2i(((rect.position - start) / step).round()).max(Vector2i.ZERO)
	var high := Vector2i(((rect.end - start) / step).round()).min(Vector2i(wide, heights.size() / wide))
	for j: int in range(low.y, high.y):
		for i: int in range(low.x, high.x):
			var k: int = j * wide + i
			if heights[k] > level and kinds[k] != ROCK and (blocked.is_empty() or blocked[k] == 0):
				return true
	return false

static func grove_roots(e: Dictionary, per: int, origin: Vector3i, shown: int, land: FrameLandFile, frame: StringName,
		kinds: PackedByteArray, heights: PackedFloat32Array, corners: PackedFloat32Array) -> Dictionary[String, Array]:
	var trees: Dictionary[String, Array] = {}
	var wide := int(e["wide"]) * per
	for row: Array in TypedRead.arr(e, "trees"):
		var at := int(row[0])
		if kinds[at] != OPEN or land.storey_at_index(frame, at) > shown:
			continue
		var i := at % wide
		var j := at / wide
		var top := corners[at + j]
		var y := heights[at] if is_nan(top) else top
		var root := Vector3(window_x(e, per, origin, i), y - ForestBand.SINK, window_z(e, per, origin, j))
		var kind: String = row[1]
		if not trees.has(kind):
			trees[kind] = []
		trees[kind].append(Transform3D(Basis(Vector3.UP, float(row[3])).scaled(Vector3.ONE * float(row[2])), root))
	return trees

static func join_soil(corners: PackedFloat32Array, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		wide: int, deep: int, spacing: float, slope := PackedByteArray()) -> PackedVector3Array:
	var gradients := PackedVector3Array()
	gradients.resize(corners.size())
	for j: int in range(1, deep):
		for i: int in range(1, wide):
			var k := j * wide + i
			var a := k - wide - 1
			var b := k - wide
			var c := k - 1
			if (heights[k] == heights[c] and heights[k] == heights[b] and heights[k] == heights[a]) or not is_nan(corners[k + j]):
				continue
			if kinds[a] != OPEN or kinds[b] != OPEN or kinds[c] != OPEN or kinds[k] != OPEN:
				continue
			if waters[a] or waters[b] or waters[c] or waters[k]:
				continue
			var hillside := slope.size() == heights.size() and slope[a] != 0 and slope[b] != 0 and slope[c] != 0 and slope[k] != 0
			join_corner(corners, gradients, k + j, heights[a], heights[b], heights[c], heights[k], spacing, hillside)
	return gradients

static func join_corner(corners: PackedFloat32Array, gradients: PackedVector3Array, at: int, a: float, b: float, c: float, d: float,
		spacing: float, hillside: bool = false) -> void:
	var across := maxf(absf(a - b), absf(c - d))
	var along := maxf(absf(a - c), absf(b - d))
	if hillside or maxf(across, along) <= slope_most(spacing):
		corners[at] = (a + b + c + d) * 0.25
		gradients[at] = gradient_of(a, b, c, d, spacing)

static func slope_most(spacing: float) -> float:
	return minf(spacing, SLOPE_MOST)

static func gradient_of(a: float, b: float, c: float, d: float, spacing: float) -> Vector3:
	return Vector3(a + c - b - d, 2.0 * spacing, a + b - c - d).normalized()

static func join_cliffs(corners: PackedFloat32Array, beside: PackedFloat32Array, gradients: PackedVector3Array, heights: PackedFloat32Array,
		kinds: PackedByteArray, waters: PackedByteArray, size: Vector2i, spacing: float, start: Vector2,
		doorways: Dictionary[Vector2i, Array]) -> Dictionary[int, PackedFloat32Array]:
	var splits: Dictionary[int, PackedFloat32Array] = {}
	var wide := size.x
	for j: int in range(1, size.y):
		for i: int in range(1, wide):
			var k := j * wide + i
			var nw := heights[k - wide - 1]
			var ne := heights[k - wide]
			var sw := heights[k - 1]
			var se := heights[k]
			if nw == ne and nw == sw and nw == se:
				continue
			if kinds[k - wide - 1] != OPEN or kinds[k - wide] != OPEN or kinds[k - 1] != OPEN or kinds[k] != OPEN:
				continue
			if waters[k - wide - 1] != 0 or waters[k - wide] != 0 or waters[k - 1] != 0 or waters[k] != 0:
				continue
			var at := k + j
			if not is_nan(corners[at]) or not is_nan(beside[at]) or in_doorway(doorways, Vector2i(i, j), start + Vector2(i, j) * spacing, spacing):
				continue
			var own := PackedFloat32Array([nw, ne, sw, se])
			var reached := reached_by_grade(own, slope_most(spacing))
			if reached.count(reached[0]) == 4:
				corners[at] = (own[0] + own[1] + own[2] + own[3]) * 0.25
				beside[at] = corners[at]
				gradients[at] = gradient_of(own[0], own[1], own[2], own[3], spacing)
				continue
			var shared := own.duplicate()
			for m: int in 4:
				var sum := 0.0
				for other: int in 4:
					if reached[other] == reached[m]:
						sum += own[other]
				shared[m] = sum / reached.count(reached[m])
			if shared != own:
				splits[at] = shared
	return splits

static func join_shores(splits: Dictionary[int, PackedFloat32Array], corners: PackedFloat32Array, beside: PackedFloat32Array,
		heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray, size: Vector2i, spacing: float, start: Vector2,
		doorways: Dictionary[Vector2i, Array]) -> void:
	if waters.count(0) == waters.size():
		return
	var wide := size.x
	for j: int in range(1, size.y):
		for i: int in range(1, wide):
			var k := j * wide + i
			if waters[k - wide - 1] == 0 and waters[k - wide] == 0 and waters[k - 1] == 0 and waters[k] == 0:
				continue
			var at := k + j
			if not is_nan(corners[at]) or not is_nan(beside[at]):
				continue
			var points: Array[int] = [k - wide - 1, k - wide, k - 1, k]
			var own := PackedFloat32Array()
			var bank: Array[bool] = []
			for point: int in points:
				own.append(heights[point])
				bank.append(kinds[point] == OPEN and waters[point] == 0)
			var reached := reached_by_grade(own, slope_most(spacing), bank)
			var shared := own.duplicate()
			for m: int in 4:
				var sum := 0.0
				for other: int in 4:
					if reached[other] == reached[m]:
						sum += own[other]
				shared[m] = sum / reached.count(reached[m])
			if shared != own and not in_doorway(doorways, Vector2i(i, j), start + Vector2(i, j) * spacing, spacing):
				splits[at] = shared

static func reached_by_grade(own: PackedFloat32Array, most: float, among: Array[bool] = [true, true, true, true]) -> PackedInt32Array:
	var reached := PackedInt32Array([0, 1, 2, 3])
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(2, 3), Vector2i(0, 2), Vector2i(1, 3)]:
		if not among[pair.x] or not among[pair.y] or absf(own[pair.x] - own[pair.y]) > most:
			continue
		var gone := reached[pair.y]
		for m: int in 4:
			if reached[m] == gone:
				reached[m] = reached[pair.x]
	return reached

static func quad_corners(edges: PackedFloat32Array, splits: Dictionary[int, PackedFloat32Array], wide: int, j: int, i: int) -> PackedFloat32Array:
	var top: int = j * (wide + 1) + i
	var low: int = top + wide + 1
	return PackedFloat32Array([end_of(edges, splits, top, 3, NAN), end_of(edges, splits, top + 1, 2, NAN),
		end_of(edges, splits, low + 1, 0, NAN), end_of(edges, splits, low, 1, NAN)])

static func end_of(edges: PackedFloat32Array, splits: Dictionary[int, PackedFloat32Array], at: int, quadrant: int, own: float) -> float:
	return splits[at][quadrant] if splits.has(at) else joined(edges, at, own)

static func split_face(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3,
		ends: PackedFloat32Array, normal: Vector3, colour: Color) -> void:
	if is_equal_approx(ends[0], ends[1]) and is_equal_approx(ends[2], ends[3]):
		return
	var from := Vector3(a.x, ends[0], a.z)
	var to := Vector3(b.x, ends[2], b.z)
	var over := Vector3(b.x, ends[3], b.z)
	var under := Vector3(a.x, ends[1], a.z)
	quad(verts, norms, cols, from, to, over, under, normal, colour)
	quad(verts, norms, cols, from, under, over, to, normal, colour)

static func join_walled(corners: PackedFloat32Array, gradients: PackedVector3Array, heights: PackedFloat32Array, kinds: PackedByteArray,
		waters: PackedByteArray, wide: int, deep: int, spacing: float, start: Vector2, doorways: Dictionary[Vector2i, Array]) -> PackedFloat32Array:
	var beside := corners.duplicate()
	for j: int in range(1, deep):
		for i: int in range(1, wide):
			var k := j * wide + i
			var kind := kinds[k]
			if kind == kinds[k - 1] and kind == kinds[k - wide] and kind == kinds[k - wide - 1]:
				continue
			if not is_nan(corners[k + j]) or in_doorway(doorways, Vector2i(i, j), start + Vector2(i, j) * spacing, spacing):
				continue
			var points: Array[int] = [k - wide - 1, k - wide, k - 1, k]
			var open: Array[bool] = []
			var dry := true
			for point: int in points:
				open.append(kinds[point] == OPEN)
				dry = dry and waters[point] == 0 and kinds[point] in [OPEN, ROOM, ROCK]
			var count := open.count(true)
			if not dry or count < 2 or count == 4 or (count == 2 and open[0] == open[3]):
				continue
			var ground := PackedFloat32Array()
			for m: int in 4:
				var near: Array[float] = []
				for other: int in [m] if open[m] else [m ^ 1, m ^ 2]:
					if open[other]:
						near.append(heights[points[other]])
				ground.append((near[0] + near[-1]) * 0.5)
			if ground.count(ground[0]) < 4:
				join_corner(beside, gradients, k + j, ground[0], ground[1], ground[2], ground[3], spacing)
	return beside

static func in_doorway(doorways: Dictionary[Vector2i, Array], corner: Vector2i, at: Vector2, spacing: float) -> bool:
	for axis: int in 2:
		for way: Dictionary in doorways.get(Vector2i(axis, corner[axis]), []):
			if at[1 - axis] > float(way["from"]) - spacing + SLIVER and at[1 - axis] < float(way["to"]) + spacing - SLIVER:
				return true
	return false

static func at_wall(corners: PackedFloat32Array, beside: PackedFloat32Array, a: int, b: int) -> bool:
	return (is_nan(corners[a]) and not is_nan(beside[a])) or (is_nan(corners[b]) and not is_nan(beside[b]))

static func joined(corners: PackedFloat32Array, at: int, level: float) -> float:
	return level if is_nan(corners[at]) else corners[at]

static func foot_face(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, left: float,
		right: float, normal: Vector3, colour: Color) -> void:
	var low_a := Vector3(a.x, left, a.z)
	var low_b := Vector3(b.x, right, b.z)
	if (left - a.y) * (right - b.y) < 0.0:
		var cross := a.lerp(b, (a.y - left) / (a.y - left - b.y + right))
		verts.append_array(PackedVector3Array([a, low_a, cross, a, cross, low_a, b, cross, low_b, b, low_b, cross]))
		for point: int in 12:
			norms.append(normal)
			cols.append(colour)
		return
	quad(verts, norms, cols, low_a, low_b, b, a, normal, colour)
	quad(verts, norms, cols, low_a, a, b, low_b, normal, colour)

static func join_banks(corners: PackedFloat32Array, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		rect: Rect2, e: Dictionary, per: int, origin: Vector3i) -> void:
	var start := Vector2(window_x(e, per, origin, 0), window_z(e, per, origin, 0))
	var first := Vector2i(((rect.position - start) * per / Grid.SIZE).round())
	var last := Vector2i(((rect.end - start) * per / Grid.SIZE).round())
	var wide := int(e["wide"]) * per
	var deep := int(e["deep"]) * per
	for j: int in range(maxi(1, first.y), mini(last.y + 1, deep)):
		for i: int in range(maxi(1, first.x), mini(last.x + 1, wide)):
			var edge := i == first.x or j == first.y or i == last.x or j == last.y
			var sum := 0.0
			var count := 0
			var least := INF
			var dry := true
			for y: int in [j - 1, j]:
				for x: int in [i - 1, i]:
					var k := y * wide + x
					if kinds[k] == ROCK or waters[k] != 0:
						dry = false
					if edge and x >= first.x and x < last.x and y >= first.y and y < last.y:
						continue
					sum += heights[k]
					count += 1
					if edge and kinds[k] == ROOM:
						least = minf(least, heights[k])
			if dry and count > 0:
				corners[j * (wide + 1) + i] = minf(sum / count, least)

static func slopes(plot: Dictionary) -> bool:
	var drawn: Array = plot.get("drawn_relief", [])
	return drawn.size() == 2 and (drawn[1] as PackedFloat32Array).size() == ReliefMaths.GRID_SIZE

static func join_slope(corners: PackedFloat32Array, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		plot: Dictionary, e: Dictionary, per: int, origin: Vector3i, floors: Array = []) -> void:
	var rect: Rect2 = plot["rect"]
	var spacing: float = Grid.SIZE / float(per)
	var start := Vector2(window_x(e, per, origin, 0), window_z(e, per, origin, 0))
	var first := Vector2i(((rect.position - start) / spacing).round())
	var last := Vector2i(((rect.end - start) / spacing).round())
	var wide := int(e["wide"]) * per
	var deep := int(e["deep"]) * per
	var reach: Rect2 = rect.grow(spacing)
	var beside: Array = floors.filter(func(other: Dictionary) -> bool:
		return not other.has("socket") and not other.has("channel") and reach.intersects(other["rect"]))
	var cells: int = roundi(Grid.SIZE / ReliefMaths.RELIEF_STEP)
	var met: Dictionary[Vector2i, float] = {}
	for j: int in range(maxi(1, first.y), mini(last.y + 1, deep)):
		for i: int in range(maxi(1, first.x), mini(last.x + 1, wide)):
			if i != first.x and i != last.x and j != first.y and j != last.y:
				continue
			var y: float = seam_at(plot, beside, start + Vector2(i, j) * spacing)
			var meets: bool = true
			for k: int in [(j - 1) * wide + i - 1, (j - 1) * wide + i, j * wide + i - 1, j * wide + i]:
				meets = meets and kinds[k] != ROCK and waters[k] == 0 and absf(heights[k] - y) <= slope_most(spacing)
			if meets:
				met[Vector2i(i, j)] = y
	var sunk: Dictionary[Vector2i, float] = {}
	for from: Vector2i in met:
		for axis: int in 2:
			var along: int = 1 - axis
			var to: Vector2i = from
			to[axis] += 1
			if not met.has(to) or (from[along] != first[along] and from[along] != last[along]):
				continue
			var a: Vector2 = start + Vector2(from) * spacing
			var over: float = 0.0
			for node: int in range(1, cells):
				var at: Vector2 = a
				at[axis] = rect.position[axis] + rect.size[axis] * node / cells
				var share: float = (at[axis] - a[axis]) / spacing
				if share > 0.0 and share < 1.0:
					over = maxf(over, lerpf(met[from], met[to], share) - seam_at(plot, beside, at))
			sunk[from] = maxf(sunk.get(from, 0.0), over)
			sunk[to] = maxf(sunk.get(to, 0.0), over)
	for at: Vector2i in met:
		corners[at.y * (wide + 1) + at.x] = met[at] - sunk.get(at, 0.0)

static func seam_at(plot: Dictionary, beside: Array, point: Vector2) -> float:
	var y: float = floor_at(plot, point)
	for other: Dictionary in beside:
		if (other["rect"] as Rect2).grow(SLIVER).has_point(point):
			y = minf(y, floor_at(other, point))
	return y

static func floor_at(plot: Dictionary, at: Vector2) -> float:
	var level: float = float(plot["floor"]) + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	var relief: Array = plot.get("drawn_relief", [])
	if relief.is_empty():
		return level
	var drawn: Array[PackedFloat32Array] = []
	drawn.assign(relief)
	var rect: Rect2 = plot["rect"]
	var share: Vector2 = ((at - rect.position) / rect.size).clamp(Vector2.ZERO, Vector2.ONE)
	return level + GroundHeight.room_drawn_at(drawn[0], drawn[1], (share - Vector2.ONE * 0.5) * Grid.SIZE)

static func floors_of(holes: Array[Dictionary]) -> Array:
	var out: Array = []
	for hole: Dictionary in holes:
		if bool(hole.get("virtual", false)) or bool(hole.get("left_to_land", false)) or bool(hole.get("void", false)) or not hole.has("floor"):
			continue
		var floor: float = float(hole["floor"])
		if hole.has("socket"):
			out.push_front({"rect": hole["rect"], "floor": floor, "socket": true, "storey": int(hole.get("storey", 0))})
		if hole.has("dry_dike"):
			var rect: Rect2 = hole["rect"]
			var axis: Vector2 = hole["dry_dike"]
			for band: int in range(1, 4):
				var inset := axis * rect.size * (float(band) / 8.0)
				var bed := floor - RoomFloor.DRY_BRIDGE_DROP * float(band) / 3.0
				var cut := {"rect": Rect2(rect.position + inset, rect.size - inset * 2.0), "floor": bed, "channel": true}
				if band == 1:
					cut["banks"] = rect
				out.append(cut)
			continue
		var plot := {"rect": hole["rect"], "floor": floor}
		if hole.has("doorways"):
			plot["doorways"] = hole["doorways"]
		if bool(hole.get("over_dike", false)):
			plot["over_dike"] = true
		if hole.has("drawn_relief"):
			plot["drawn_relief"] = hole["drawn_relief"]
		if hole.get("sky") == BakedRooms.UNDERGROUND:
			plot["behind"] = true
		out.append(plot)
	return out

static func beach_points(cover: PackedByteArray) -> PackedInt32Array:
	var found := PackedInt32Array()
	for k: int in range(cover.size()):
		if cover[k] == CoverCodecs.LAYER_SAND:
			found.append(k)
	return found

static func drawn_heights(land: FrameLandFile, frame: StringName, origin: Vector3i, shown: int, floors: Array = [], plots := PackedByteArray(),
		sockets := PackedByteArray()) -> PackedFloat32Array:
	var e: Dictionary = land.entry(frame)
	var heights := PackedFloat32Array()
	if e.is_empty():
		return heights
	var header: Dictionary = land.header
	var body: PackedByteArray = land.body
	var per: int = int(header.get("per", 8))
	var lift: float = float(origin.z) * float(header.get("level_height", 4.6))
	var count: int = int(e["count"])
	var at: int = int(e["offset"])
	heights.resize(count)
	var cut: float = FrameLandFile.cut_level(header, shown) - lift
	var storeys: int = at + 5 * count
	var kinds := at + 2 * count
	var room_offset := SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	for k: int in range(count):
		heights[k] = float(body.decode_s16(at + 2 * k)) / 100.0 - lift
		if body.decode_s8(storeys + k) > shown:
			heights[k] = minf(heights[k], cut)
		if body[kinds + k] == ROOM:
			heights[k] += room_offset
	if plots.is_empty() and floors.any(func(record: Dictionary) -> bool: return record.has("socket")):
		plots = body.slice(kinds, kinds + count)
	under_floors(heights, e, per, origin, floors, plots, body.slice(at + 4 * count, storeys) if not plots.is_empty() else PackedByteArray(), sockets,
			body.slice(storeys, storeys + count) if not plots.is_empty() else PackedByteArray())
	if floors.any(func(record: Dictionary) -> bool: return record.has("behind")):
		behind_sides(heights, plots, e, per, origin, floors, body.slice(storeys, storeys + count), shown)
	return heights

## Beside an underground room the cut land (storey over `shown`) and the land under a higher room's floor lie on the room's floor for one
## point behind each side, so that the step up from the room stands behind what closes the side and not through it; at a doorway the
## step stays on the side (FIX.1754).
static func behind_sides(heights: PackedFloat32Array, plots: PackedByteArray, e: Dictionary, per: int, origin: Vector3i, floors: Array,
		levels: PackedByteArray, shown: int) -> void:
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var step: float = Grid.SIZE / float(per)
	var corner := Vector2(window_x(e, per, origin, 0), window_z(e, per, origin, 0))
	var floored: Dictionary[int, bool] = {}
	for found: Dictionary in floors:
		if found.has("socket") or found.has("channel"):
			continue
		var inner: Rect2 = (found["rect"] as Rect2).grow(-SLIVER)
		var from := Vector2i(((inner.position - corner) / step).floor()).max(Vector2i.ZERO)
		var to := Vector2i(((inner.end - corner) / step).ceil()).min(Vector2i(wide, deep))
		for j: int in range(from.y, to.y):
			for i: int in range(from.x, to.x):
				floored[j * wide + i] = true
	for found: Dictionary in floors:
		if not found.has("behind"):
			continue
		var rect: Rect2 = found["rect"]
		var top: float = float(found["floor"]) + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
		var first := Vector2i(((rect.position + Vector2.ONE * SLIVER - corner) / step).floor())
		var last := Vector2i(((rect.end - Vector2.ONE * SLIVER - corner) / step).ceil())
		for j: int in range(maxi(first.y - 1, 0), mini(last.y + 1, deep)):
			for i: int in range(maxi(first.x - 1, 0), mini(last.x + 1, wide)):
				var k: int = j * wide + i
				if (i >= first.x and i < last.x and j >= first.y and j < last.y) or heights[k] <= top \
						or (not floored.has(k) and levels.decode_s8(k) <= shown) or at_doorway(found.get("doorways", []), Rect2(corner + Vector2(i, j) * step, Vector2.ONE * step)):
					continue
				heights[k] = top
				if not plots.is_empty() and plots[k] == OPEN:
					plots[k] = ROOM

static func at_doorway(doorways: Array, column: Rect2) -> bool:
	return doorways.any(func(way: Dictionary) -> bool:
		var axis: int = way["axis"]
		var along: int = 1 - axis
		return absf(column.get_center()[axis] - float(way["plane"])) <= column.size[axis] \
				and minf(column.end[along], float(way["to"])) - maxf(column.position[along], float(way["from"])) > SLIVER)

static func under_floors(heights: PackedFloat32Array, e: Dictionary, per: int, origin: Vector3i, floors: Array, plots := PackedByteArray(),
		water := PackedByteArray(), sockets := PackedByteArray(), levels := PackedByteArray()) -> void:
	if floors.is_empty():
		return
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var step: float = Grid.SIZE / float(per)
	var west: float = window_x(e, per, origin, 0)
	var north: float = window_z(e, per, origin, 0)
	var grades: Dictionary[int, Vector2] = {}
	var dug: Dictionary[int, bool] = {}
	for found: Dictionary in floors:
		var rect: Rect2 = found["rect"]
		var top: float = float(found["floor"]) + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
		if not found.has("socket"):
			under_plot(heights, plots, dug, found, rect, top, Vector2(west, north), step, wide, deep)
			continue
		var storey := int(found.get("storey", 0))
		var limit := rect.grow(1.5 + minf(step, 2.0))
		var i0: int = maxi(ceili((limit.position.x - west) / step - 0.5), 0)
		var i1: int = mini(floori((limit.end.x - west) / step - 0.5), wide - 1)
		var j0: int = maxi(ceili((limit.position.y - north) / step - 0.5), 0)
		var j1: int = mini(floori((limit.end.y - north) / step - 0.5), deep - 1)
		for j: int in range(j0, j1 + 1):
			for i: int in range(i0, i1 + 1):
				var k: int = j * wide + i
				if not levels.is_empty() and levels.decode_s8(k) != storey:
					continue
				if plots.is_empty() or plots[k] not in [ROOM, OPEN] or (not water.is_empty() and water[k] != 0):
					continue
				var point := Vector2(west + step * (i + 0.5), north + step * (j + 0.5))
				var distance := point.distance_to(point.clamp(rect.position, rect.end))
				if distance > 0.0:
					if plots[k] == OPEN and distance < 1.5 + minf(step, 2.0):
						var old := grades.get(k, Vector2(INF, INF)) as Vector2
						if distance < old.x or (distance == old.x and top < old.y):
							grades[k] = Vector2(distance, top)
					continue
				heights[k] = top
				if not sockets.is_empty():
					sockets[k] = 1
	for k: int in grades:
		if plots[k] == OPEN and not dug.has(k):
			heights[k] = lerpf(grades[k].y, heights[k], smoothstep(1.5, 1.5 + minf(step, 2.0), grades[k].x))
			if grades[k].x <= 1.5 and not sockets.is_empty() and sockets[k] == 0:
				sockets[k] = 2

static func under_plot(heights: PackedFloat32Array, plots: PackedByteArray, dug: Dictionary[int, bool], plot: Dictionary, rect: Rect2, top: float,
		corner: Vector2, step: float, wide: int, deep: int) -> void:
	var drawn: Array[PackedFloat32Array] = []
	drawn.assign(plot.get("drawn_relief", []))
	var lattice := PackedFloat32Array() if drawn.is_empty() else ReliefHeight.drawn_lattice(drawn[0], drawn[1])
	var sloped: bool = slopes(plot)
	var channel := bool(plot.get("channel", false))
	var over_dike := bool(plot.get("over_dike", false))
	var first := Vector2i(((rect.position - corner) / step).floor()).max(Vector2i.ZERO)
	var last := Vector2i(((rect.end - corner) / step).ceil()).min(Vector2i(wide, deep))
	for j: int in range(first.y, last.y):
		for i: int in range(first.x, last.x):
			var column := Rect2(corner + Vector2(i, j) * step, Vector2.ONE * step)
			var shared := column.intersection(rect)
			var middle := Rect2(rect.position, rect.size + Vector2.ONE * 0.0001).has_point(column.get_center())
			if not middle and (channel or minf(shared.size.x, shared.size.y) < SLIVER):
				continue
			var k: int = j * wide + i
			var least: float = top
			if not lattice.is_empty():
				var lowest: float = ReliefHeight.lowest_drawn(lattice, Rect2((shared.position - rect.position) / rect.size, shared.size / rect.size))
				least += lowest if sloped else minf(lowest, 0.0)
			if not middle and heights[k] <= least:
				continue
			heights[k] = minf(heights[k], least)
			if over_dike:
				dug[k] = true
			elif not plots.is_empty() and plots[k] == OPEN:
				plots[k] = ROOM

## The taper's band in points: EDGE_CELLS cells at `per` points a cell, at most a quarter of the land's narrower side (`wide` by `deep`
## points), so that a small land keeps its middle; 0 for a land too small to taper (it keeps its edge, the far plane under it).
static func edge_band(per: int, wide: int, deep: int) -> int:
	return mini(int(round(EDGE_CELLS * float(per))), mini(wide, deep) / 4)

static func far_levels(heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray, wide: int, deep: int,
		band: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([NAN, NAN, NAN, NAN])
	var lowest: float = INF
	for side: int in range(4):
		var dry := PackedFloat32Array()
		for t: int in range(wide if side < 2 else deep):
			var k: int = rim_index(wide, deep, side, t)
			if kinds[k] != ROCK and kinds[k] != ROOM and waters[k] == 0:
				dry.append(heights[k])
		if dry.is_empty():
			continue
		dry.sort()
		out[side] = dry[dry.size() / 2]
		lowest = minf(lowest, out[side])
	if lowest == INF:
		for j: int in range(deep):
			for i: int in range(wide):
				var kind: int = kinds[j * wide + i]
				if mini(mini(i, wide - 1 - i), mini(j, deep - 1 - j)) < maxi(band, 1) and kind != ROCK and kind != ROOM:
					lowest = minf(lowest, heights[j * wide + i])
		lowest = lowest - FAR_UNDER if lowest < INF else NAN
	for side: int in range(4):
		if is_nan(out[side]):
			out[side] = lowest
	return out

static func rim_index(wide: int, deep: int, side: int, t: int) -> int:
	return [t, (deep - 1) * wide + t, t * wide, t * wide + wide - 1][side]

static func side_level(far: PackedFloat32Array, side: int, t: int, along: int, reach: int) -> float:
	var own: float = far[side]
	var first: float = minf(own, far[2 if side < 2 else 0])
	var last: float = minf(own, far[3 if side < 2 else 1])
	return minf(lerpf(first, own, clampf(float(t) / maxi(reach, 1), 0.0, 1.0)), lerpf(last, own, clampf(float(along - t) / maxi(reach, 1), 0.0, 1.0)))

static func edge_corners(heights: PackedFloat32Array, kinds: PackedByteArray, wide: int, deep: int, far: PackedFloat32Array, band: int, e: Dictionary,
		per: int, origin: Vector3i) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize((deep + 1) * (wide + 1))
	out.fill(NAN)
	if is_nan(far[0]) or band <= 0:
		return out
	var noise := FastNoiseLite.new()
	noise.seed = EDGE_SEED
	noise.frequency = EDGE_FREQUENCY
	for j: int in range(deep + 1):
		for i: int in range(wide + 1):
			var edge: int = mini(mini(i, wide - i), mini(j, deep - j))
			if edge > band:
				continue
			var x: float = window_x(e, per, origin, i) + float(origin.x) * Grid.SIZE
			var z: float = window_z(e, per, origin, j) - float(origin.y) * Grid.SIZE
			var reach: float = float(band) * (1.0 - EDGE_WANDER * (0.5 + 0.5 * noise.get_noise_2d(x, z)))
			if float(edge) >= reach:
				continue
			var sum: float = 0.0
			var n: int = 0
			var kept: bool = true
			for dj: int in [-1, 0]:
				for di: int in [-1, 0]:
					var pj: int = j + dj
					var pi: int = i + di
					if pj < 0 or pi < 0 or pj >= deep or pi >= wide:
						continue
					var kind: int = kinds[pj * wide + pi]
					if kind == ROOM or kind == ROCK:
						kept = false
					sum += heights[pj * wide + pi]
					n += 1
			if not kept or n == 0:
				continue
			var own: float = sum / float(n)
			var away: Array[int] = [j, deep - j, i, wide - i]
			var level: float = INF
			for side: int in range(4):
				if away[side] == edge:
					level = minf(level, side_level(far, side, i if side < 2 else j, wide if side < 2 else deep, band))
			out[j * (wide + 1) + i] = minf(own, lerpf(level, own, smoothstep(0.0, 1.0, float(edge) / reach)))
	return out

static func tapered(corners: PackedFloat32Array, splits: Dictionary[int, PackedFloat32Array], wide: int, j: int, i: int) -> bool:
	var top: int = j * (wide + 1) + i
	var low: int = top + wide + 1
	if not (is_nan(corners[top]) and is_nan(corners[top + 1]) and is_nan(corners[low]) and is_nan(corners[low + 1])):
		return true
	return not splits.is_empty() and (splits.has(top) or splits.has(top + 1) or splits.has(low) or splits.has(low + 1))

static func edge_tapered(corners: PackedFloat32Array, a: int, b: int) -> bool:
	return not (is_nan(corners[a]) and is_nan(corners[b]))

static func slope_quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		own: float, colour: Color, soil: Soil, gradients: PackedVector3Array, top: int, low: int) -> void:
	a.y = own if is_nan(a.y) else a.y
	b.y = own if is_nan(b.y) else b.y
	c.y = own if is_nan(c.y) else c.y
	d.y = own if is_nan(d.y) else d.y
	var normal: Vector3 = (c - a).cross(b - d).normalized()
	if normal.y < 0.0:
		normal = -normal
	var shades: Array[Color] = [colour, colour, colour, colour]
	if colour.a <= 0.0:
		shades = [soil.corner(top, a), soil.corner(top + 1, b), soil.corner(low + 1, c), soil.corner(low, d)]
	verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var indices: Array[int] = [top, top + 1, low + 1, low]
	for m: int in [0, 1, 2, 0, 2, 3]:
		var gradient := gradients[indices[m]]
		norms.append(gradient if gradient != Vector3.ZERO else normal)
		cols.append(shades[m])

## One quad of body `w`'s sheet at `level` over window x0..x1, z0..z1.
static func sheet_quad(sheets: Dictionary, w: int, level: float, x0: float, x1: float, z0: float, z1: float) -> void:
	sheet_patch(sheets, w, Vector3(x0, level, z0), Vector3(x1, level, z0), Vector3(x1, level, z1), Vector3(x0, level, z1))

static func sheet_patch(sheets: Dictionary, w: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if not sheets.has(w):
		sheets[w] = {"verts": PackedVector3Array(), "norms": PackedVector3Array(), "cols": PackedColorArray()}
	var sheet: Dictionary = sheets[w]
	quad(sheet["verts"], sheet["norms"], sheet["cols"], a, b, c, d, Vector3.UP, Color.WHITE)

static func border_profile(heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray, corners: PackedFloat32Array,
		beside: PackedFloat32Array, far: PackedFloat32Array, e: Dictionary, per: int, origin: Vector3i, blocked: PackedByteArray,
		floors: Array) -> Array:
	var out: Array = []
	if is_nan(far[0]):
		return out
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var reach: int = edge_band(per, wide, deep)
	for side: int in range(4):
		var along: int = wide if side < 2 else deep
		var line: Array = []
		for t: int in range(along):
			var k: int = rim_index(wide, deep, side, t)
			var levels: Array[float] = [side_level(far, side, t, along, reach), side_level(far, side, t + 1, along, reach)]
			var i: int = k % wide
			var j: int = k / wide
			var column := Rect2(window_x(e, per, origin, i), window_z(e, per, origin, j), Grid.SIZE / per, Grid.SIZE / per)
			if kinds[k] == ROCK or kinds[k] == ROOM or (not blocked.is_empty() and blocked[k] != 0) or floors.any(
					func(record: Dictionary) -> bool: return column.intersects((record["rect"] as Rect2).grow(-SLIVER))):
				line.append([0, levels[0], levels[1], levels[0], levels[1], levels[0], levels[1]])
				continue
			var edges: PackedFloat32Array = beside if kinds[k] == OPEN else corners
			var first: int = j * (wide + 1) + i + [0, wide + 1, 0, 1][side]
			var second: int = first + (1 if side < 2 else wide + 1)
			var w: int = waters[k]
			var ends: Array = [w]
			for m: int in 2:
				var y: float = joined(edges, [first, second][m], heights[k])
				ends.append(y if w != 0 else minf(y, levels[m]))
			var settled: Array = [ends[1], ends[2]] if w != 0 else levels
			line.append(ends + settled + settled)
		var fall: int = maxi(reach, 1)
		for t: int in range(along):
			if line[t][0] != 0:
				continue
			for s: int in range(maxi(t - fall, 0), mini(t + fall + 1, along)):
				if line[s][0] == 0:
					continue
				for m: int in 2:
					var p: int = t + m
					var bed_y: float = line[s][1] if p <= s else line[s][2]
					var share: float = clampf(float(maxi(maxi(s - p, p - s - 1), 0)) / float(fall), 0.0, 1.0)
					line[t][3 + m] = minf(line[t][3 + m], lerpf(bed_y, side_level(far, side, t + m, along, reach), share))
		out.append(line)
	return out

static func add_far(e: Dictionary, per: int, origin: Vector3i, profile: Array, ground: Color, bed: Color, arrays: Array, sheets: Dictionary,
		shown: int, cut: float, lift: float, voids: Array[Rect2] = []) -> void:
	if profile.is_empty():
		return
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var west: float = window_x(e, per, origin, 0)
	var east: float = window_x(e, per, origin, wide)
	var north: float = window_z(e, per, origin, 0)
	var south: float = window_z(e, per, origin, deep)
	var plain: Color = ground * FAR_SHADE
	plain.a = 1.0
	var run_out: float = maxi(edge_band(per, wide, deep), 1) * Grid.SIZE / per
	var reaches: PackedFloat32Array = [0.0, run_out, FAR]
	var strips: Array = []
	for side: int in range(4):
		var line: Array = profile[side]
		var start: int = 0
		for t: int in range(1, line.size() + 1):
			var first: Array = line[start]
			if t < line.size() and line[t] == first and first[1] == first[2] and first[3] == first[4]:
				continue
			var a: float = window_x(e, per, origin, start) if side < 2 else window_z(e, per, origin, start)
			var b: float = window_x(e, per, origin, t) if side < 2 else window_z(e, per, origin, t)
			for part: int in 2:
				var from: float = reaches[part]
				var to: float = reaches[part + 1]
				var rect: Rect2 = [Rect2(a, north - to, b - a, to - from), Rect2(a, south + from, b - a, to - from),
					Rect2(west - to, a, to - from, b - a), Rect2(east + from, a, to - from, b - a)][side]
				var near: Array = [first[1], first[2]] if part == 0 else [first[3], first[4]]
				strips.append([rect, first[0]] + side_corners(side, near[0], near[1], first[3], first[4]))
				if t == line.size():
					continue
				var next: Array = line[t]
				var other: float = next[1] if part == 0 else next[3]
				if is_equal_approx(near[1], other) and is_equal_approx(first[4], next[3]):
					continue
				var step := Rect2(b, rect.position.y, 0.0, to - from) if side < 2 else Rect2(rect.position.x, b, to - from, 0.0)
				strips.append([step, 0] + side_corners(side, near[1], other, first[4], next[3]))
			start = t
	for corner: Array in [[0, 0, 2, 0, -1.0, -1.0], [0, wide - 1, 3, 0, 1.0, -1.0], [1, 0, 2, deep - 1, -1.0, 1.0], [1, wide - 1, 3, deep - 1, 1.0, 1.0]]:
		var upright: Array = (profile[corner[0]] as Array)[corner[1]]
		var level: Array = (profile[corner[2]] as Array)[corner[3]]
		var at_x: int = 1 if corner[4] < 0.0 else 2
		var at_z: int = 1 if corner[5] < 0.0 else 2
		var heights_out: Array = [[upright[at_x], upright[at_x + 2], upright[at_x + 2]], [level[at_z + 2], upright[at_x + 4], upright[at_x + 4]],
			[level[at_z + 2], upright[at_x + 4], upright[at_x + 4]]]
		var from := Vector2(west if corner[4] < 0.0 else east, north if corner[5] < 0.0 else south)
		for u: int in 2:
			for v: int in 2:
				var rect := Rect2(from + Vector2(corner[4] * reaches[u], corner[5] * reaches[v]), Vector2.ZERO).expand(
					from + Vector2(corner[4] * reaches[u + 1], corner[5] * reaches[v + 1]))
				var lows := Vector2i(u if corner[4] > 0.0 else u + 1, v if corner[5] > 0.0 else v + 1)
				var highs := Vector2i(u + 1 if corner[4] > 0.0 else u, v + 1 if corner[5] > 0.0 else v)
				strips.append([rect, upright[0], heights_out[lows.x][lows.y], heights_out[highs.x][lows.y], heights_out[highs.x][highs.y],
					heights_out[lows.x][highs.y]])
	for hole: Rect2 in voids:
		var remaining: Array = []
		for strip: Array in strips:
			remaining.append_array(outside_hole(strip, hole))
		strips = remaining
	for strip: Array in strips:
		var rect: Rect2 = strip[0]
		var w: int = strip[1]
		var a := Vector3(rect.position.x, strip[2], rect.position.y)
		var b := Vector3(rect.end.x, strip[3], rect.position.y)
		var c := Vector3(rect.end.x, strip[4], rect.end.y)
		var d := Vector3(rect.position.x, strip[5], rect.end.y)
		if not rect.has_area():
			var facing: Vector3 = Vector3(signf(a.y - b.y + d.y - c.y), 0.0, 0.0) if rect.size.x == 0.0 else Vector3(0.0, 0.0, signf(a.y - d.y + b.y - c.y))
			quad(arrays[0], arrays[1], arrays[2], a, b, c, d, facing, plain)
			continue
		var normal: Vector3 = (c - a).cross(b - d).normalized()
		quad(arrays[0], arrays[1], arrays[2], a, b, c, d, normal if normal.y > 0.0 else -normal, bed if w != 0 else plain)
		if w != 0 and sheet_shown(e, w, shown, cut):
			sheet_quad(sheets, w, water_level(e, w) - lift, rect.position.x, rect.end.x, rect.position.y, rect.end.y)

static func side_corners(side: int, near_first: float, near_last: float, far_first: float, far_last: float) -> Array:
	return [[far_first, far_last, near_last, near_first], [near_first, near_last, far_last, far_first],
		[far_first, near_first, near_last, far_last], [near_first, far_first, far_last, near_last]][side]

static func outside_hole(strip: Array, hole: Rect2) -> Array:
	var area: Rect2 = strip[0]
	var parts: Array[Rect2] = []
	if not area.has_area():
		var down: bool = area.size.x == 0.0
		var line: float = area.position.x if down else area.position.y
		if line <= (hole.position.x if down else hole.position.y) or line >= (hole.end.x if down else hole.end.y):
			return [strip]
		var from: float = area.position.y if down else area.position.x
		var to: float = area.end.y if down else area.end.x
		for span: Vector2 in [Vector2(from, minf(to, hole.position.y if down else hole.position.x)),
				Vector2(maxf(from, hole.end.y if down else hole.end.x), to)]:
			if span.y > span.x:
				var part := Rect2(line, span.x, 0.0, span.y - span.x) if down else Rect2(span.x, line, span.y - span.x, 0.0)
				parts.append(part)
		return parts.map(func(part: Rect2) -> Array: return part_of(strip, part))
	var overlap := area.intersection(hole)
	if not overlap.has_area():
		return [strip]
	for part: Rect2 in [
		Rect2(area.position, Vector2(area.size.x, overlap.position.y - area.position.y)),
		Rect2(area.position.x, overlap.end.y, area.size.x, area.end.y - overlap.end.y),
		Rect2(area.position.x, overlap.position.y, overlap.position.x - area.position.x, overlap.size.y),
		Rect2(overlap.end.x, overlap.position.y, area.end.x - overlap.end.x, overlap.size.y)]:
		if part.has_area():
			parts.append(part)
	return parts.map(func(part: Rect2) -> Array: return part_of(strip, part))

static func part_of(strip: Array, part: Rect2) -> Array:
	var area: Rect2 = strip[0]
	var from := Vector2.ZERO
	var to := Vector2.ONE
	for axis: int in 2:
		if area.size[axis] > 0.0:
			from[axis] = (part.position[axis] - area.position[axis]) / area.size[axis]
			to[axis] = (part.end[axis] - area.position[axis]) / area.size[axis]
	var at := func(u: float, v: float) -> float: return lerpf(lerpf(strip[2], strip[3], u), lerpf(strip[5], strip[4], u), v)
	return [part, strip[1], at.call(from.x, from.y), at.call(to.x, from.y), at.call(to.x, to.y), at.call(from.x, to.y)]

## Whether body `id`'s sheet is drawn with storey `shown` shown: a body of that storey or under it, or one whose level is under the cut
## (`cut`, the frame's units).
static func sheet_shown(e: Dictionary, id: int, shown: int, cut: float) -> bool:
	for found: Variant in e.get("bodies", []):
		if int((found as Dictionary).get("id", -1)) == id:
			return int((found as Dictionary).get("storey", 0)) <= shown or float((found as Dictionary)["level"]) <= cut
	return true

## A body's level in the frame's units.
static func water_level(e: Dictionary, id: int) -> float:
	for found: Variant in e.get("bodies", []):
		if int((found as Dictionary).get("id", -1)) == id:
			return float((found as Dictionary)["level"])
	return 0.0

static func body_look(e: Dictionary, id: int, map_origin: Vector2) -> Dictionary:
	var look := WaterShaders.BODY_LOOK.merged({"map_origin": map_origin})
	for info: Dictionary in e.get("bodies", []):
		if int(info["id"]) != id or info.get("kind") != "river" or not info.has("current"):
			continue
		var flow: Array = info["current"]
		var corners := Vector4(flow[0], flow[1], flow[0], flow[1])
		return look.merged({"flow_north": corners, "flow_south": corners, "foam_gain": 1.0})
	return look

static func water_kind(e: Dictionary, id: int) -> String:
	for found: Variant in e.get("bodies", []):
		if int((found as Dictionary).get("id", -1)) == id:
			return str((found as Dictionary).get("kind", "river"))
	return "river"

static func face_colour(face: int, families: Array, seed_index: int) -> Color:
	var family: String = str(families[face - 1]) if face >= 1 and face <= families.size() else FAMILY_DEFAULT
	var base: Color = FAMILY_COLOURS.get(family, FAMILY_COLOURS[FAMILY_DEFAULT])
	var shade: float = 0.92 + 0.16 * float(hash(seed_index) % 4) / 3.0
	return Color(base.r * shade, base.g * shade, base.b * shade)

static func soil_quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		soil: Soil, from: int, to: int, low: int) -> void:
	var first := soil.corner(from, a)
	var third := soil.corner(low + to - from, c)
	verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	norms.append_array(FLAT)
	cols.append_array(PackedColorArray([first, soil.corner(to, b), third, first, third, soil.corner(low, d)]))

class Soil:
	extends RefCounted

	var grounds: Array
	var origin: Vector3i
	var noise := FastNoiseLite.new()
	var colours := PackedColorArray()

	func _init(of: Array, at_origin: Vector3i, corners: int) -> void:
		grounds = of
		origin = at_origin
		noise.seed = SOIL_SEED
		noise.frequency = SOIL_FREQUENCY
		colours.resize(corners)
		colours.fill(Color.TRANSPARENT)

	func corner(index: int, point: Vector3) -> Color:
		if colours[index].a == 0.0:
			colours[index] = at(point)
		return colours[index]

	func at(point: Vector3) -> Color:
		return FrameLand.soil_at(point, grounds, origin, noise)

## The open land's colour at window point `at`: patches of the world's grounds round the instance and of dry earth, by a noise of the
## world's position (the window's origin added, so a storey's window and another's agree), as SurroundField's soil.
static func soil_at(at: Vector3, grounds: Array, origin: Vector3i, noise: FastNoiseLite) -> Color:
	var x: float = at.x + float(origin.x) * Grid.SIZE
	var z: float = at.z - float(origin.y) * Grid.SIZE
	var broad: float = noise.get_noise_2d(x, z)
	var tone: float = noise.get_noise_2d(z * 1.9 + 500.0, x * 1.9)
	var soil: Color = grounds[0] if not grounds.is_empty() else Color(0.42, 0.45, 0.34)
	if grounds.size() > 1:
		soil = soil.lerp(grounds[1], smoothstep(0.1, 0.5, broad) * 0.7)
	if grounds.size() > 2:
		soil = soil.lerp(grounds[2], smoothstep(0.15, 0.5, -tone) * 0.5)
	soil = soil.lerp(InstanceSurround.DRY_EARTH, smoothstep(0.3, 0.6, noise.get_noise_2d(x * 0.45 + 300.0, z * 0.45)) * DRY_SHARE)
	soil = soil * Color(1.0 - 0.04 * broad, 1.0 + 0.03 * broad, 1.0 - 0.05 * broad) * (0.9 + 0.1 * tone)
	soil.a = 1.0
	return soil

static func quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		normal: Vector3, colour: Color) -> void:
	verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	for _k: int in range(6):
		norms.append(normal)
		cols.append(colour)

## A face seen from both sides (a, b, c, d one way round), lit by its outward normal.
static func step_face(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3,
		hi: float, left: float, right: float, normal: Vector3, colour: Color) -> void:
	if not is_nan(left) and not is_nan(right):
		return
	if is_nan(left) and is_nan(right):
		var c := Vector3(b.x, hi, b.z)
		var d := Vector3(a.x, hi, a.z)
		quad(verts, norms, cols, a, b, c, d, normal, colour)
		quad(verts, norms, cols, a, d, c, b, normal, colour)
		return
	var foot := a if is_nan(left) else b
	var head := Vector3(foot.x, hi, foot.z)
	var tip := Vector3(b.x, right, b.z) if is_nan(left) else Vector3(a.x, left, a.z)
	verts.append_array(PackedVector3Array([foot, head, tip, foot, tip, head]))
	for k: int in 6:
		norms.append(normal)
		cols.append(colour)

static func doorway_lines(floors: Array, start: Vector2, spacing: float) -> Dictionary[Vector2i, Array]:
	var lines: Dictionary[Vector2i, Array] = {}
	for record: Dictionary in floors:
		for door: Dictionary in record.get("doorways", []):
			var way: Dictionary = door
			if record.has("behind"):
				var rect: Rect2 = record["rect"]
				var side: int = 1 - int(door["axis"])
				var out: float = -1.0 if absf(float(door["plane"]) - rect.position[int(door["axis"])]) < SLIVER else 1.0
				way = door.merged({"behind": Vector2(rect.position[side], rect.end[side]), "out": out})
				for line: int in range(floori((rect.position[side] - WALL_FACE - start[side]) / spacing),
						ceili((rect.end[side] + WALL_FACE - start[side]) / spacing) + 1):
					(lines.get_or_add(Vector2i(2 + side, line), []) as Array).append(way)
			var axis: int = way["axis"]
			var at: float = (float(way["plane"]) - start[axis]) / spacing
			for line: int in range(ceili(at - 1.001), floori(at + 1.001) + 1):
				(lines.get_or_add(Vector2i(axis, line), []) as Array).append(way)
	return lines

static func faces_of(lines: Dictionary[Vector2i, Array], axis: int, line: int) -> Array:
	if lines.is_empty():
		return []
	return lines.get(Vector2i(axis, line), []) + lines.get(Vector2i(2 + axis, line), [])

static func open_face(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3,
		hi: float, left: float, right: float, normal: Vector3, colour: Color, doorways: Array) -> void:
	var along: int = 2 if normal.z == 0.0 else 0
	var own: int = 0 if along == 2 else 1
	for way: Dictionary in doorways:
		if int(way["axis"]) == own or not way.has("behind"):
			continue
		var room := way["behind"] as Vector2
		var aside: float = a[2 - along]
		if aside < room.x - WALL_FACE - SLIVER or aside > room.y + WALL_FACE + SLIVER or absf(a.y - float(way["low"])) >= BEHIND_SIDE:
			continue
		var out: float = way["out"]
		if absf(a[along] - float(way["plane"])) < SLIVER and (b[along] - a[along]) * out > 0.0:
			a[along] += out * BEHIND_SIDE
		elif absf(b[along] - float(way["plane"])) < SLIVER and (a[along] - b[along]) * out > 0.0:
			b[along] += out * BEHIND_SIDE
	doorways = doorways.filter(func(way: Dictionary) -> bool: return int(way["axis"]) == own)
	var parts: Array[Rect2] = [Rect2(a[along], a.y, b[along] - a[along], hi - a.y)]
	var whole := parts[0]
	if is_nan(left) and is_nan(right):
		for way: Dictionary in doorways:
			var gap := Rect2(way["from"], way["low"], float(way["to"]) - float(way["from"]), float(way["high"]) - float(way["low"]))
			var kept: Array[Rect2] = []
			for part: Rect2 in parts:
				if not part.intersects(gap):
					kept.append(part)
					continue
				var shared := part.intersection(gap)
				for rest: Rect2 in [Rect2(part.position.x, part.position.y, shared.position.x - part.position.x, part.size.y),
						Rect2(shared.end.x, part.position.y, part.end.x - shared.end.x, part.size.y),
						Rect2(shared.position.x, part.position.y, shared.size.x, shared.position.y - part.position.y),
						Rect2(shared.position.x, shared.end.y, shared.size.x, part.end.y - shared.end.y)]:
					if rest.size.x > SLIVER and rest.size.y > SLIVER:
						kept.append(rest)
			parts = kept
	var stood: Array = []
	if is_nan(left) and is_nan(right):
		stood = doorways.filter(func(way: Dictionary) -> bool:
			return way.has("behind") and absf(a[2 - along] - float(way["plane"])) < SLIVER \
					and absf(a.y - float(way["low"])) < BEHIND_SIDE)
	if parts.size() == 1 and parts[0] == whole and stood.is_empty():
		step_face(verts, norms, cols, a, b, hi, left, right, normal, colour)
		return
	for way: Dictionary in stood:
		var room := way["behind"] as Vector2
		parts = split_along(parts, [room.x - WALL_FACE, room.y + WALL_FACE, float(way["from"]), float(way["to"])])
	var back := -normal * BEHIND_SIDE
	for part: Rect2 in parts:
		var from := a.lerp(b, (part.position.x - whole.position.x) / whole.size.x)
		var to := a.lerp(b, (part.end.x - whole.position.x) / whole.size.x)
		from.y = part.position.y
		to.y = part.position.y
		var behind: bool = stood.any(func(way: Dictionary) -> bool:
			return part.get_center().x > (way["behind"] as Vector2).x - WALL_FACE and part.get_center().x < (way["behind"] as Vector2).y + WALL_FACE) \
				and not stood.any(func(way: Dictionary) -> bool:
					return part.get_center().x > float(way["from"]) and part.get_center().x < float(way["to"]))
		if behind and is_equal_approx(part.position.y, whole.position.y):
			quad(verts, norms, cols, from, to, to + back, from + back, Vector3.UP, colour)
		step_face(verts, norms, cols, from + back if behind else from, to + back if behind else to, part.end.y, NAN, NAN, normal, colour)
	for way: Dictionary in stood:
		var room := way["behind"] as Vector2
		var side := Vector3(absf(normal.z), 0.0, absf(normal.x))
		for edge: float in [room.x - WALL_FACE, room.y + WALL_FACE]:
			if edge >= whole.position.x - SLIVER and edge <= whole.end.x + SLIVER:
				var foot := a.lerp(b, (edge - whole.position.x) / whole.size.x)
				foot.y = a.y
				step_face(verts, norms, cols, foot - normal * WALL_FACE, foot + back, hi, NAN, NAN, side, colour)
		var head: float = minf(float(way["high"]), hi)
		for edge: float in [float(way["from"]), float(way["to"])]:
			if edge < whole.position.x - SLIVER or edge > whole.end.x + SLIVER:
				continue
			var foot := a.lerp(b, (edge - whole.position.x) / whole.size.x)
			foot.y = a.y
			step_face(verts, norms, cols, foot - normal * WALL_FACE, foot + back, head, NAN, NAN, side, colour)
			if hi > head:
				foot.y = head
				step_face(verts, norms, cols, foot - normal * WALL_FACE, foot + back, hi, NAN, NAN, side, colour)

static func split_along(parts: Array[Rect2], cuts: Array[float]) -> Array[Rect2]:
	var out: Array[Rect2] = parts
	for at: float in cuts:
		var next: Array[Rect2] = []
		for part: Rect2 in out:
			if at > part.position.x + SLIVER and at < part.end.x - SLIVER:
				next.append(Rect2(part.position.x, part.position.y, at - part.position.x, part.size.y))
				next.append(Rect2(at, part.position.y, part.end.x - at, part.size.y))
			else:
				next.append(part)
		out = next
	return out

static func retaining_body(a: int, b: int, step: float, kinds: PackedByteArray, waters: PackedByteArray,
		cover: PackedByteArray, levels: Dictionary, sockets: PackedByteArray) -> int:
	var high := a if step > 0 else b
	var low := b if step > 0 else a
	if waters[high] != 0:
		return 0
	if waters[low] == 0 and (sockets[high] == 1 or sockets[low] == 1) and absf(step) > 0.6:
		return DRY_RETAINING
	if cover.is_empty() or cover[high] != CoverCodecs.LAYER_GRAVEL:
		return 0
	if levels.has(waters[low]):
		return waters[low]
	if waters[low] == 0 and (kinds[high] == ROOM or kinds[low] == ROOM) and absf(step) > 0.6:
		return DRY_RETAINING
	return 0

static func mark_masonry(masonry: Dictionary[int, Vector2], verts: PackedVector3Array, cols: PackedColorArray, start: int,
		body: int, level: float) -> void:
	for index: int in range(start, verts.size()):
		masonry[index] = Vector2(2.0 if body == DRY_RETAINING else 1.0, verts[index].y - level)
		cols[index] = Color(0.48, 0.47, 0.43)

static func warm_drawn() -> Array[Dictionary]:
	var points := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK])
	var ups := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	var tones := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh_of([points, ups, tones])
	sheet.material_override = MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN)
	return [{"piece": sheet, "needs": {"feature": FeatureGroups.WATER_PLAIN}}]

static func current_at(point: Vector2, river: Dictionary[Rect2, Vector2]) -> Vector2:
	var closest := INF
	var result := Vector2(1.0, 0.0)
	for rect: Rect2 in river:
		var offset := (point - rect.get_center()).abs() - rect.size * 0.5
		var distance := maxf(offset.x, 0.0) + maxf(offset.y, 0.0)
		if distance < closest:
			result = river[rect]
			closest = distance
		if distance == 0.0:
			break
	return result

static func mesh_of(arrays: Array, masonry: Dictionary[int, Vector2] = {}, river: Dictionary[Rect2, Vector2] = {}) -> ArrayMesh:
	if (arrays[0] as PackedVector3Array).is_empty():
		return null
	var mesh := ArrayMesh.new()
	var surface: Array = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = arrays[0]
	surface[Mesh.ARRAY_NORMAL] = arrays[1]
	surface[Mesh.ARRAY_COLOR] = arrays[2]
	var uvs := PackedVector2Array()
	uvs.resize((arrays[0] as PackedVector3Array).size())
	for index: int in masonry:
		uvs[index] = masonry[index]
	if not river.is_empty():
		var points: PackedVector3Array = arrays[0]
		var samples: Dictionary[Vector2, Vector2] = {}
		for k: int in points.size():
			var point := Vector2(points[k].x, points[k].z)
			if not samples.has(point):
				samples[point] = current_at(point, river)
			uvs[k] = samples[point] - Vector2.RIGHT
	surface[Mesh.ARRAY_TEX_UV] = uvs
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, surface)
	return mesh

## The node of `frame`'s land under window `origin`: "Land" (the ground, `ground_material` taking its colour from the mesh's own) and a
## "Water<id>" sheet a body, at its level, in its kind's water (the sea's in SurroundSea.sea_material(), else water_surface.gdshader),
## cut at storey `shown` and kept under the drawn rooms' `floors` (make()). Null where `frame` has no land. Makes the arrays here: InstanceSurround makes them on its worker
## (make() is static of the file and plain values) and takes them up with meshes_of() and build_from().
static func build(file: FrameLandFile, frame: StringName, origin: Vector3i, grounds: Array, ground_material: Material, shown: int,
		floors: Array = []) -> Node3D:
	var made: Dictionary = make(file, frame, origin, grounds, shown, floors)
	if made.is_empty():
		return null
	return build_from(meshes_of(made), file, frame, ground_material)

## make()'s arrays as meshes: {"ground": mesh or null, "water": {body id: mesh or null}}. Main thread (the meshes go to the GPU).
static func meshes_of(made: Dictionary, reaches: Dictionary[int, Dictionary] = {}) -> Dictionary:
	if made.is_empty():
		return {}
	var meshes: Dictionary = {}
	for id: int in made["water"]:
		var river: Dictionary[Rect2, Vector2] = {}
		if reaches.has(id):
			river.assign(reaches[id])
		meshes[id] = mesh_of(made["water"][id], {}, river)
	return {"ground": mesh_of(made["ground"], made["masonry"]), "water": meshes, "map_origin": made["map_origin"], "trees": TypedRead.dict(made, "trees"),
		"treads": TypedRead.dict(made, "treads"), "drawn": TypedRead.dict(made, "drawn")}

## build_from()'s node under `parent`, where there is a land.
static func add_to(parent: Node3D, made: Dictionary, file: FrameLandFile, frame: StringName, ground_material: Material) -> void:
	var land: Node3D = build_from(made, file, frame, ground_material)
	if land != null:
		parent.add_child(land)

## The node of a land from its meshes (meshes_of()): no point of the file is read again, only its bodies' kinds and levels.
static func build_from(made: Dictionary, file: FrameLandFile, frame: StringName, ground_material: Material) -> Node3D:
	if made.is_empty():
		return null
	var root := Node3D.new()
	root.name = "FrameLand"
	var land: ArrayMesh = made["ground"]
	if land != null:
		var view := MeshInstance3D.new()
		view.name = "Land"
		view.mesh = land
		view.material_override = ground_material
		DrawReach.none(view)
		view.layers = RenderLayers.OUTSIDE_LAYER
		root.add_child(view)
	var e: Dictionary = file.entry(frame)
	for id: Variant in made["water"]:
		var sheet: ArrayMesh = made["water"][id]
		if sheet == null:
			continue
		var water := MeshInstance3D.new()
		water.name = "Water%d" % int(id)
		water.mesh = sheet
		if water_kind(e, int(id)) == "sea":
			water.material_override = SurroundSea.sea_material()
		else:
			WaterShaders.bind_surface(water,
				MaterialLibrary.shaded_with(WaterShaders.surface_shader(), body_look(e, int(id), made["map_origin"])))
		DrawReach.none(water)
		water.layers = RenderLayers.OUTSIDE_LAYER
		water.set_meta("decorative", true)
		water.set_meta("body_level", water_level(e, int(id)))
		root.add_child(water)
	return root
