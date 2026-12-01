class_name FrameLand
extends RefCounted
## The land and water the bake made for each local frame of two storeys or more (data/world/frame_land.bin, bake/frame_land.py, FEAT.231):
## the drawer (the reader is FrameLandFile, in the rooms layer, which MapTerrain asks). A frame that has a land is drawn on it: its
## terraced ground, the earth or rock faces at the drops, and a water sheet at each body's level in the water's look (a river's, a lake's, the sea's). InstanceSurround makes no ground and no sea
## of its own for such a frame; a frame with no land (one storey, or no file) draws its surround as before. The client decides nothing:
## heights, kinds, faces and bodies are the file's.
## The file's layout: FrameLandFile.

const OPEN: int = FrameLandFile.OPEN
const ROOM: int = FrameLandFile.ROOM
const ROCK: int = FrameLandFile.ROCK
const WATER: int = FrameLandFile.WATER
## Land sunk under a room's floor, so that the room's own floor lies over it.
const UNDER_ROOM: float = 0.03
## A step between neighbouring points smaller than this draws no face.
const STEP_MIN: float = 0.05
## The water's sheet over its level, so that it does not lie in the bed's plane.
const SHEET_RISE: float = 0.0
## The bed's colour against the land's.
const BED_SHADE: float = 0.55
## How far the land's border is carried out past its edge (InstanceSurround.SKIRT, the reach of the surround's ground before FEAT.231), so
## that no void shows past the frame's land from a wide view.
const SKIRT: float = 3000.0
## The face families' colours (bake/face_kinds.py KINDS order: rock, clay, sandstone, ice, bank, chalk), a shade a face by its point.
const FAMILY_COLOURS: Dictionary[String, Color] = {
	"rock": Color(0.42, 0.40, 0.38), "clay": Color(0.40, 0.31, 0.22), "sandstone": Color(0.62, 0.43, 0.26),
	"ice": Color(0.72, 0.80, 0.85), "bank": Color(0.36, 0.30, 0.20), "chalk": Color(0.80, 0.78, 0.72),
}
const FAMILY_DEFAULT: String = "clay"
## Points a ground quad spans at most along a row (half a cell), so that the land's colour changes over it (soil_at()) unstreaked.
const RUN_MOST: int = 4
## The open land's dry earth (InstanceSurround.DRY_EARTH) and how much of it shows in patches.
const DRY_SHARE: float = 0.4
## The soil's noise (soil_at()): its seed, and its frequency a window unit (patches some eight cells across).
const SOIL_SEED: int = 231
const SOIL_FREQUENCY: float = 0.008
const WATER_SURFACE_SHADER: Shader = preload("res://src/runtime/world/shaders/water_surface.gdshader")
## A lake's or a river's sheet: the shader's `body`, the water's own surface that the rooms standing in it have for their water and floor
## (FrameLandFile.sheet_room() hides their own), not the see-through sheet over a room at the water's bottom (FIX.519).
const BODY_LOOK: Dictionary = {"daylight": 1.0, "body": 1.0}

## How far over the shown storey's floor (its storey * level_height) the land of a higher storey may stand (make()): a little. A room of a
## storey over the body's is cut whole, whatever its floor, so the land it stands for is cut at the shown storey's floor: the ground round the
## body lies level with its storey (half a storey over it left a bank round the courtyard of 13351, Ost-in-Edhil). A little over the floor,
## not in its plane: the world's land under the instance (MapWindow's world terrain) can lie at that very floor, and flush with it the two
## flickered (at 13351 the world's paved ruins, at the floor of storey -1; cut under it they showed as a paved square past the rooms).
const CUT_RISE: float = 0.15

## The window coordinate of a point's left edge (column `i`) and top edge (row `j`).
static func window_x(land: Dictionary, per: int, origin: Vector3i, i: int) -> float:
	return (float(land["west"]) + float(i) / per - 0.5 - origin.x) * Grid.SIZE

static func window_z(land: Dictionary, per: int, origin: Vector3i, j: int) -> float:
	return (float(j) / per - float(land["north"]) - 0.5 + origin.y) * Grid.SIZE

## The arrays of the frame's land as the window `origin` sees it with storey `shown` shown: {"ground": the tops and faces (vertex colours),
## "water": {body id: arrays}}. The land is cut at the storey shown, as MapWindow draws no room of a storey over the body's
## (window_rooms()): a point whose storey (the file's storey plane, the room its height came from) is over `shown` stands no higher than
## cut_level(), so its faces stop there too, and a body of such a storey whose level is over the cut has no sheet. With the frame's top
## storey shown the land is whole. FEAT.231: from 13351 in Ost-in-Edhil the storeys over it stood round the body as storey-high earth.
## `grounds` are the world's grounds round the instance (InstanceSurround.land_grounds(), the first the front room's): the open land is laid
## in patches of them and of dry earth, as the surround's ground was (SurroundField). Static of the scene: heights, colours and positions only.
## `floors` are the rooms the window draws with storey `shown` ({"rect": the room's window rectangle, "floor": its floor in the window's
## units}, floors_of() InstanceSurround's holes): the land never stands over a drawn room's floor (under_floors()).
static func make(land: FrameLandFile, frame: StringName, origin: Vector3i, grounds: Array, shown: int, floors: Array = []) -> Dictionary:
	var e: Dictionary = land.entry(frame)
	var header: Dictionary = land.header
	var body: PackedByteArray = land.body
	if e.is_empty():
		return {}
	var per: int = int(header.get("per", 8))
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var lift: float = float(origin.z) * float(header.get("level_height", 4.6))
	var families: Array = header.get("families", [])
	var count: int = int(e["count"])
	var at: int = int(e["offset"])
	var heights: PackedFloat32Array = drawn_heights(land, frame, origin, shown, floors)
	var cut: float = cut_level(header, shown) - lift
	var kinds: PackedByteArray = body.slice(at + 2 * count, at + 3 * count)
	FrameLandFile.as_rock(kinds)
	var faces: PackedByteArray = body.slice(at + 3 * count, at + 4 * count)
	var waters: PackedByteArray = body.slice(at + 4 * count, at + 5 * count)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var ground: Color = grounds[0] if not grounds.is_empty() else Color(0.42, 0.45, 0.34)
	var noise := FastNoiseLite.new()
	noise.seed = SOIL_SEED
	noise.frequency = SOIL_FREQUENCY
	var bed: Color = ground * BED_SHADE
	bed.a = 1.0
	var sheets: Dictionary = {}
	for j: int in range(deep):
		var i: int = 0
		var z0: float = window_z(e, per, origin, j)
		var z1: float = window_z(e, per, origin, j + 1)
		while i < wide:
			var k: int = j * wide + i
			var kind: int = kinds[k]
			if kind == ROCK:
				i += 1
				continue
			var h: float = heights[k]
			var w: int = waters[k]
			var run: int = i + 1
			while run < wide and run - i < RUN_MOST and kinds[j * wide + run] == kind and waters[j * wide + run] == w and heights[j * wide + run] == h:
				run += 1
			var x0: float = window_x(e, per, origin, i)
			var x1: float = window_x(e, per, origin, run)
			var y: float = h - (UNDER_ROOM if kind == ROOM else 0.0)
			if w != 0:
				quad(verts, norms, cols, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, bed)
			else:
				soil_quad(verts, norms, cols, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), grounds, origin, noise)
			if w != 0 and sheet_shown(e, w, shown, cut + lift):
				var level: float = water_level(e, w) - lift + SHEET_RISE
				if not sheets.has(w):
					sheets[w] = {"verts": PackedVector3Array(), "norms": PackedVector3Array(), "cols": PackedColorArray()}
				var sheet: Dictionary = sheets[w]
				quad(sheet["verts"], sheet["norms"], sheet["cols"], Vector3(x0, level, z0), Vector3(x1, level, z0), Vector3(x1, level, z1),
					Vector3(x0, level, z1), Vector3.UP, Color.WHITE)
			i = run
	# Faces: a step to the east or south neighbour, the higher point's family, from the lower point's height up to the higher's.
	for j: int in range(deep):
		for i: int in range(wide - 1):
			var k: int = j * wide + i
			if kinds[k] == ROCK or kinds[k + 1] == ROCK:
				continue
			var step: float = heights[k] - heights[k + 1]
			if absf(step) < STEP_MIN:
				continue
			var x: float = window_x(e, per, origin, i + 1)
			var za: float = window_z(e, per, origin, j)
			var zb: float = window_z(e, per, origin, j + 1)
			var lo: float = minf(heights[k], heights[k + 1])
			var hi: float = maxf(heights[k], heights[k + 1])
			face(verts, norms, cols, Vector3(x, lo, za), Vector3(x, lo, zb), Vector3(x, hi, zb), Vector3(x, hi, za),
				Vector3(1.0 if step > 0.0 else -1.0, 0.0, 0.0), face_colour(faces[k if step > 0.0 else k + 1], families, k))
	for j: int in range(deep - 1):
		var i: int = 0
		while i < wide:
			var k: int = j * wide + i
			var step: float = heights[k] - heights[k + wide]
			if kinds[k] == ROCK or kinds[k + wide] == ROCK or absf(step) < STEP_MIN:
				i += 1
				continue
			var run: int = i + 1
			while run < wide and kinds[j * wide + run] != ROCK and kinds[j * wide + run + wide] != ROCK \
					and heights[j * wide + run] == heights[k] and heights[j * wide + run + wide] == heights[k + wide] \
					and faces[j * wide + run] == faces[k] and faces[j * wide + run + wide] == faces[k + wide]:
				run += 1
			var z: float = window_z(e, per, origin, j + 1)
			var xa: float = window_x(e, per, origin, i)
			var xb: float = window_x(e, per, origin, run)
			var lo: float = minf(heights[k], heights[k + wide])
			var hi: float = maxf(heights[k], heights[k + wide])
			face(verts, norms, cols, Vector3(xa, lo, z), Vector3(xb, lo, z), Vector3(xb, hi, z), Vector3(xa, hi, z),
				Vector3(0.0, 0.0, 1.0 if step > 0.0 else -1.0), face_colour(faces[k if step > 0.0 else k + wide], families, k))
			i = run
	add_skirt(e, per, origin, heights, kinds, waters, lift, ground, bed, [verts, norms, cols], sheets, shown, cut + lift)
	var water: Dictionary = {}
	for id: Variant in sheets:
		water[id] = [(sheets[id] as Dictionary)["verts"], (sheets[id] as Dictionary)["norms"], (sheets[id] as Dictionary)["cols"]]
	return {"ground": [verts, norms, cols], "water": water}

## The floors the land keeps under (make()'s `floors`) from InstanceSurround's holes of the storey drawn: every room's hole (not a sea seed), at its floor, or at the
## lowest of its relief where it slopes.
static func floors_of(holes: Array[Dictionary]) -> Array:
	var out: Array = []
	for hole: Dictionary in holes:
		if bool(hole.get("virtual", false)) or not hole.has("floor"):
			continue
		var floor: float = float(hole["floor"])
		var relief: PackedFloat32Array = hole.get("relief", PackedFloat32Array())
		if relief.size() >= TerrainFacts.LIFT_AT + 9:
			var least: float = 0.0
			for k: int in range(9):
				least = minf(least, relief[TerrainFacts.LIFT_AT + k])
			floor += least
		out.append({"rect": hole["rect"], "floor": floor})
	return out

## The heights of `frame`'s points as make() draws them, in the window's units: cut at storey `shown` and kept under the drawn rooms'
## `floors` (under_floors()). Empty where the frame has no land.
static func drawn_heights(land: FrameLandFile, frame: StringName, origin: Vector3i, shown: int, floors: Array = []) -> PackedFloat32Array:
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
	var cut: float = cut_level(header, shown) - lift
	var storeys: int = at + 5 * count
	for k: int in range(count):
		heights[k] = float(body.decode_s16(at + 2 * k)) / 100.0 - lift
		if body.decode_s8(storeys + k) > shown:
			heights[k] = minf(heights[k], cut)
	under_floors(heights, e, per, origin, floors)
	return heights

## The land never stands over the floor of a room drawn with the storey shown (`floors`, make()): a point whose middle lies in such a room's
## rectangle keeps UNDER_ROOM under its floor, the room's own floor over it. FIX.504: the cut lays the land of a higher storey CUT_RISE over
## the shown storey's floor, and a room of that storey under it (an underground room, which is no footing in the bake, below a room of a
## higher storey: 116948 Beneath the Ruins and 116951 Cold Cellar under the ruined castle on the Road to Fornost) had the land's flat soil
## over its floor instead of its own; so did a room whose column's land the bake solved over its floor.
static func under_floors(heights: PackedFloat32Array, e: Dictionary, per: int, origin: Vector3i, floors: Array) -> void:
	if floors.is_empty():
		return
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var step: float = Grid.SIZE / float(per)
	var west: float = window_x(e, per, origin, 0)
	var north: float = window_z(e, per, origin, 0)
	for found: Variant in floors:
		var rect: Rect2 = (found as Dictionary)["rect"]
		var top: float = float((found as Dictionary)["floor"]) - UNDER_ROOM
		# The points whose middle (west + (i + 0.5) * step) lies inside the rectangle.
		var i0: int = maxi(ceili((rect.position.x - west) / step - 0.5), 0)
		var i1: int = mini(floori((rect.end.x - west) / step - 0.5), wide - 1)
		var j0: int = maxi(ceili((rect.position.y - north) / step - 0.5), 0)
		var j1: int = mini(floori((rect.end.y - north) / step - 0.5), deep - 1)
		for j: int in range(j0, j1 + 1):
			for i: int in range(i0, i1 + 1):
				var k: int = j * wide + i
				heights[k] = minf(heights[k], top)

## The skirt: every point of the land's border carried SKIRT out past the edge at its height (a body's water as its bed and sheet), a face
## between two neighbours of different heights, the corners from the corner points; rock is left to the surround.
static func add_skirt(e: Dictionary, per: int, origin: Vector3i, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		lift: float, ground: Color, bed: Color, arrays: Array, sheets: Dictionary, shown: int, cut: float) -> void:
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var west: float = window_x(e, per, origin, 0)
	var east: float = window_x(e, per, origin, wide)
	var north: float = window_z(e, per, origin, 0)
	var south: float = window_z(e, per, origin, deep)
	var levels: Dictionary = {}
	for side: int in range(4):
		var along: int = wide if side < 2 else deep
		var last: int = -1
		for t: int in range(along):
			var k: int = [t, (deep - 1) * wide + t, t * wide, t * wide + wide - 1][side]
			var a: float = window_x(e, per, origin, t) if side < 2 else window_z(e, per, origin, t)
			var b: float = window_x(e, per, origin, t + 1) if side < 2 else window_z(e, per, origin, t + 1)
			var rect: Rect2 = [Rect2(a, north - SKIRT, b - a, SKIRT), Rect2(a, south, b - a, SKIRT), Rect2(west - SKIRT, a, SKIRT, b - a),
				Rect2(east, a, SKIRT, b - a)][side]
			if kinds[k] != ROCK:
				skirt_quad(e, rect, k, heights, waters, lift, ground, bed, arrays, sheets, levels, shown, cut)
				if last >= 0 and kinds[last] != ROCK and absf(heights[last] - heights[k]) >= STEP_MIN:
					var lo: float = minf(heights[last], heights[k])
					var hi: float = maxf(heights[last], heights[k])
					var colour: Color = face_colour(0, [], k)
					if side < 2:
						face(arrays[0], arrays[1], arrays[2], Vector3(a, lo, rect.position.y), Vector3(a, lo, rect.end.y), Vector3(a, hi, rect.end.y),
							Vector3(a, hi, rect.position.y), Vector3(1.0 if heights[last] > heights[k] else -1.0, 0.0, 0.0), colour)
					else:
						face(arrays[0], arrays[1], arrays[2], Vector3(rect.position.x, lo, a), Vector3(rect.end.x, lo, a), Vector3(rect.end.x, hi, a),
							Vector3(rect.position.x, hi, a), Vector3(0.0, 0.0, 1.0 if heights[last] > heights[k] else -1.0), colour)
			last = k
	var corners: Array = [[0, Rect2(west - SKIRT, north - SKIRT, SKIRT, SKIRT)], [wide - 1, Rect2(east, north - SKIRT, SKIRT, SKIRT)],
		[(deep - 1) * wide, Rect2(west - SKIRT, south, SKIRT, SKIRT)], [deep * wide - 1, Rect2(east, south, SKIRT, SKIRT)]]
	for corner: Array in corners:
		if kinds[int(corner[0])] != ROCK:
			skirt_quad(e, corner[1], int(corner[0]), heights, waters, lift, ground, bed, arrays, sheets, levels, shown, cut)

## One quad of the skirt over window rectangle `rect` (x, z) at point k's height, its body's sheet over it.
static func skirt_quad(e: Dictionary, rect: Rect2, k: int, heights: PackedFloat32Array, waters: PackedByteArray, lift: float, ground: Color,
		bed: Color, arrays: Array, sheets: Dictionary, levels: Dictionary, shown: int, cut: float) -> void:
	var y: float = heights[k]
	var w: int = waters[k]
	var x0: float = rect.position.x
	var x1: float = rect.end.x
	var z0: float = rect.position.y
	var z1: float = rect.end.y
	quad(arrays[0], arrays[1], arrays[2], Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP,
		bed if w != 0 else ground)
	if w == 0 or not sheet_shown(e, w, shown, cut):
		return
	if not levels.has(w):
		levels[w] = water_level(e, w) - lift + SHEET_RISE
	var level: float = levels[w]
	if not sheets.has(w):
		sheets[w] = {"verts": PackedVector3Array(), "norms": PackedVector3Array(), "cols": PackedColorArray()}
	var sheet: Dictionary = sheets[w]
	quad(sheet["verts"], sheet["norms"], sheet["cols"], Vector3(x0, level, z0), Vector3(x1, level, z0), Vector3(x1, level, z1),
		Vector3(x0, level, z1), Vector3.UP, Color.WHITE)

## The level the land of a storey over `shown` is cut at, in the frame's units: the shown storey's floor and CUT_RISE.
static func cut_level(header: Dictionary, shown: int) -> float:
	return float(shown) * float(header.get("level_height", Grid.LEVEL_HEIGHT)) + CUT_RISE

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

## A body's kind ("river", "lake", "sea").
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

## A top of the open land, each corner in the soil's colour there (soil_at()).
static func soil_quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		grounds: Array, origin: Vector3i, noise: FastNoiseLite) -> void:
	var corners: Array[Color] = [soil_at(a, grounds, origin, noise), soil_at(b, grounds, origin, noise), soil_at(c, grounds, origin, noise),
		soil_at(d, grounds, origin, noise)]
	verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	for n: int in [0, 1, 2, 0, 2, 3]:
		norms.append(Vector3.UP)
		cols.append(corners[n])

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
static func face(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		normal: Vector3, colour: Color) -> void:
	quad(verts, norms, cols, a, b, c, d, normal, colour)
	quad(verts, norms, cols, a, d, c, b, normal, colour)

static func mesh_of(arrays: Array) -> ArrayMesh:
	if (arrays[0] as PackedVector3Array).is_empty():
		return null
	var mesh := ArrayMesh.new()
	var surface: Array = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = arrays[0]
	surface[Mesh.ARRAY_NORMAL] = arrays[1]
	surface[Mesh.ARRAY_COLOR] = arrays[2]
	# A flat UV, as the surround's meshes (SurroundFaces.arrays()): the palette's shader reads its colour map at it, and the sea's sheet
	# has the surface format the shipped shader warm-up list knows (data/render/warm_kinds.json).
	var uvs := PackedVector2Array()
	uvs.resize((arrays[0] as PackedVector3Array).size())
	surface[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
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
static func meshes_of(made: Dictionary) -> Dictionary:
	if made.is_empty():
		return {}
	var meshes: Dictionary = {}
	for id: Variant in made["water"]:
		meshes[id] = mesh_of(made["water"][id])
	return {"ground": mesh_of(made["ground"]), "water": meshes}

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
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
			water.material_override = MaterialLibrary.shaded_with(WATER_SURFACE_SHADER, BODY_LOOK)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.layers = RenderLayers.OUTSIDE_LAYER
		water.set_meta("decorative", true)
		water.set_meta("body_level", water_level(e, int(id)))
		root.add_child(water)
	return root
