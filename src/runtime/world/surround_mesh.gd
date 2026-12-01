## What the surround's mesh is made of, static and free of the scene (for the worker and the tests): make(), the
## arrays of the rock's and the ground's meshes and the tufts' places, and its small geometry (the shading of a
## vertex, the skirt's push, a triangle added facing up), the window's rectangles and the earthworks a hand gave.
## Split out of InstanceSurround (docs/tasks/optimize/PLAN.md, R6).
class_name SurroundMesh
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

## The worker's work for a storey gathered (InstanceSurround.gather_end()): make_all() bound to its holes, look and land.
static func work_of(known: Dictionary) -> Callable:
	return make_all.bind(known["holes"], known["look"], int(known["seed"]), known.get("land", {}))

## What make_all() needs of a frame's land (FEAT.231) for storey `storey` under window `origin`, and its `key` for the cache.
static func land_values(space: StringName, origin: Vector3i, grounds: Array, storey: int, floors: Array = []) -> Dictionary:
	return {"file": FrameLandFile.shared(), "frame": str(space), "origin": origin, "grounds": grounds, "storey": storey,
		"floors": floors, "key": "%s %s %d %d" % [space, origin, storey, floors.hash()]}

## make()'s arrays and, for a frame with a land, the land's (FrameLand.make()), with their meshes ("meshes": rock, ground,
## sea, land), all a worker's: the land's loop over every point of the frame was the main thread's in InstanceSurround.take(),
## some hundreds of ms a storey for Moria's, and making the meshes 20-27 ms more (FIX.494). The meshes go to the
## RenderingServer through its thread-safe command queue, as BarrierPreload's do; no static state is read.
static func make_all(holes: Array[Dictionary], look: Dictionary, seed: int, land: Dictionary) -> Dictionary:
	var made: Dictionary = make(holes, look, seed)
	if made.is_empty():
		return made
	var land_arrays: Dictionary = {}
	if not land.is_empty():
		land_arrays = FrameLand.make(land["file"], StringName(land["frame"]), land["origin"], land["grounds"], int(land["storey"]), land.get("floors", []))
	made["meshes"] = {"rock": mesh_of(made["rock_arrays"]), "ground": mesh_of(made["ground_arrays"]),
		"sea": mesh_of(made.get("sea_arrays", [])), "land": FrameLand.meshes_of(land_arrays)}
	return made

static func mesh_of(arrays: Array) -> ArrayMesh:
	if arrays.is_empty():
		return null
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

## The earthworks a hand gave a place (its space's `earthworks`, OverlaySchema.valid_earthworks()) for the storey drawn,
## in the window's units: {"bank": PackedVector2Array of the line's points, "top": its height in the window, "fosse":
## the same, "bottom": how low its floor lies in the window, "spans": [the rectangles of the rooms the fosse is dug
## under]}, or {} where it has none. Caras Galadhon's (FIX.212, the user 2026-10-15): "a deep fosse ... lost in soft
## shadow", the grass green on its brink, then the great green wall round the hill, the gate where the wall's ends
## overlap, reached over a white bridge (FotR II.6; the city's own rooms: "the deep shadowed fosse which forms the first
## line of defence", "spanning the shadowed fosse, lies a sparkling stone bridge"). The bank rises along the wall's line
## to just under the walk's floor, so the wall reads as one ring of green earth, its rooms standing on it on their slabs
## (RoomPlinths.terrace_gap()); the fosse is a deep ditch outside it, its brink grass, its floor dark earth in shadow.
## Both are the ground's own shape (SurroundField.earthworks()): nothing walkable stands in them -- the ground falls back to each
## room's floor at its edge -- but the bridge, under whose deck the fosse runs on.
static func earthworks_of(catalogue: MapCatalogue, space: StringName, storey: int, origin: Vector3i) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var entry: Variant = layout.space(space).get("entry", {})
	if not entry is Dictionary or not (entry as Dictionary).get("earthworks") is Dictionary:
		return {}
	var said: Dictionary = entry["earthworks"]
	if not OverlaySchema.valid_earthworks(said) or roundi(float(said.get("storey", 0))) != storey:
		return {}
	var base: float = (storey - origin.z) * Grid.LEVEL_HEIGHT
	var works: Dictionary = {}
	for part: String in ["bank", "fosse"]:
		if not said.has(part):
			continue
		var line := PackedVector2Array()
		for point: Array in said[part]["line"]:
			line.append(Vector2((float(point[0]) - origin.x) * Grid.SIZE, -(float(point[1]) - origin.y) * Grid.SIZE))
		works[part] = line
	if said.has("bank"):
		works["top"] = base + float(said["bank"]["top"])
	if said.has("fosse"):
		works["bottom"] = base - float(said["fosse"]["depth"])
	var spans: Array[Rect2] = []
	for key: Variant in said.get("spans", []):
		var id: String = SpaceNesting.resolve_key(layout, SpaceIds.bound_key(str(key), catalogue))
		if catalogue.rooms.has(id) and layout.frame_of(id) == space and layout.storey_of(id) == storey:
			spans.append(window_rect(layout.rect_of(id), origin))
	works["spans"] = spans
	return works

## A rectangle of a frame, in cells, as the window draws it: x east, and y the window's z, south.
static func window_rect(rect: Rect2, origin: Vector3i) -> Rect2:
	return Rect2((rect.position.x - origin.x) * Grid.SIZE, -(rect.end.y - origin.y) * Grid.SIZE,
		rect.size.x * Grid.SIZE, rect.size.y * Grid.SIZE)

## How far a point is outside a rectangle, and less than 0 inside it by how far it is from the nearest edge.
static func signed_distance(point: Vector2, rect: Rect2) -> float:
	var dx: float = maxf(rect.position.x - point.x, point.x - rect.end.x)
	var dy: float = maxf(rect.position.y - point.y, point.y - rect.end.y)
	if dx <= 0.0 and dy <= 0.0:
		return maxf(dx, dy)
	return Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()

## Everything the surround is made of, from its holes ({"rect", "floor", "sky", and "virtual" for the way
## out, which is not cut}) and its look ({"rock": Color, "grounds": [Color], "green": share}): the arrays of
## the rock's and the ground's meshes, the tufts' places by kind, each tile's top, and how many of the
## points are rock and how many ground. Static and free of the scene, for the worker and the test.
static func make(holes: Array[Dictionary], look: Dictionary, seed: int) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var field := SurroundField.new(holes, look, seed)
	var bounds: Rect2 = field.bounds.grow(InstanceSurround.MARGIN)
	# A frame with a land (FIX.449): the body reaches over every room of its other storeys, so that no skirt rises over one.
	if field.has_cap:
		bounds = bounds.merge(field.cap_box.grow(InstanceSurround.MARGIN))
	# The tiles start on a multiple of TILE, so that they are the buckets and whole rooms' edges lie on
	# their points.
	var start := Vector2(floorf(bounds.position.x / InstanceSurround.TILE) * InstanceSurround.TILE, floorf(bounds.position.y / InstanceSurround.TILE) * InstanceSurround.TILE)
	var columns: int = ceili((bounds.end.x - start.x) / InstanceSurround.TILE)
	var rows: int = ceili((bounds.end.y - start.y) / InstanceSurround.TILE)
	field.lattice(start, columns, rows)
	# How fine each tile is (0 fine, 1 mid, 2 coarse), and -1 for a tile wholly inside a room.
	var levels := PackedInt32Array()
	levels.resize(columns * rows)
	var tiled: Array[int] = [0, 0, 0]
	for row: int in range(rows):
		for column: int in range(columns):
			var index: int = row * columns + column
			var box := Rect2(start + Vector2(column, row) * InstanceSurround.TILE, Vector2(InstanceSurround.TILE, InstanceSurround.TILE))
			if column == 0 or row == 0 or column == columns - 1 or row == rows - 1:
				levels[index] = 2
			elif field.swallowed(box):
				levels[index] = -1
			elif field.capped(box):
				# Over a room of another storey (FIX.449): fine, so that no triangle reaches from rock beyond the ceiling's reach.
				levels[index] = 0
			else:
				var off: float = field.distance(box.get_center()) - InstanceSurround.TILE * 0.7072
				levels[index] = 0 if off < InstanceSurround.FINE_REACH else (1 if off < InstanceSurround.MID_REACH else 2)
				# A place's bank and fosse are drawn fine, whatever the rooms' distance: a ditch a few points across.
				if field.has_works and levels[index] > 0 and field.works_box.intersects(box) and field.on_works(box.get_center(), InstanceSurround.TILE):
					levels[index] = 0
			if levels[index] >= 0:
				tiled[levels[index]] += 1
	var classified: float = (Time.get_ticks_usec() - started) / 1000.0
	var rock_faces := SurroundFaces.new()
	var ground_faces := SurroundFaces.new()
	var sea_faces := SurroundFaces.new()
	var tops := PackedFloat32Array()
	tops.resize(columns * rows)
	tops.fill(-INF)
	var steps: Array[float] = [InstanceSurround.FINE, InstanceSurround.MID, InstanceSurround.COARSE]
	for row: int in range(rows):
		for column: int in range(columns):
			var own: int = levels[row * columns + column]
			if own < 0:
				continue
			var step: float = steps[own]
			var count: int = roundi(InstanceSurround.TILE / step)
			var corner := Vector2i(column * 4, row * 4)
			var span: int = roundi(step / InstanceSurround.FINE)
			# The neighbours' levels, west, north (-y), east, south (+y), for the edges that follow them.
			var beside: Array[int] = [
				levels[row * columns + column - 1] if column > 0 else own,
				levels[(row - 1) * columns + column] if row > 0 else own,
				levels[row * columns + column + 1] if column < columns - 1 else own,
				levels[(row + 1) * columns + column] if row < rows - 1 else own]
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			var tints: Array[Color] = []
			var rocky := PackedFloat32Array()
			var opens := PackedFloat32Array()
			var shelly := PackedByteArray()
			var wet := PackedFloat32Array()
			var edges := PackedByteArray()
			var top: float = -INF
			for j: int in range(count + 1):
				for i: int in range(count + 1):
					var lattice := corner + Vector2i(i * span, j * span)
					var at: Vector3 = field.point(lattice)
					var tint: Color = field.s_colour
					var rockness: float = field.s_rockness
					var open: float = field.s_open
					var shell: bool = field.s_shell
					var sea_share: float = field.s_sea
					var edgy: bool = field.s_out <= 0.5
					var edge: int = -1
					if i == 0 and j > 0 and j < count:
						edge = 0
					elif j == 0 and i > 0 and i < count:
						edge = 1
					elif i == count and j > 0 and j < count:
						edge = 2
					elif j == count and i > 0 and i < count:
						edge = 3
					if edge >= 0 and beside[edge] > own:
						# Along a coarser neighbour: on the line between its points, as it draws the edge.
						var their: int = roundi(steps[beside[edge]] / InstanceSurround.FINE)
						var along: int = (j if edge % 2 == 0 else i) * span
						var low: int = (along / their) * their
						var high: int = low + their
						var a: Vector2i = corner + (Vector2i(0, low) if edge % 2 == 0 else Vector2i(low, 0))
						var b: Vector2i = corner + (Vector2i(0, high) if edge % 2 == 0 else Vector2i(high, 0))
						if edge == 2:
							a.x += 4
							b.x += 4
						elif edge == 3:
							a.y += 4
							b.y += 4
						var share: float = float(along - low) / their
						at.y = lerpf(field.point(a).y, field.point(b).y, share)
					elif own < 2 and i > 0 and j > 0 and i < count and j < count and field.wanders(lattice):
						# Inner points wander, so the faces are not a grid (RockMass); the rooms' edges stay straight.
						var shift := Vector2(RoomCeiling.lattice(seed + 11, lattice.x, lattice.y),
							RoomCeiling.lattice(seed + 13, lattice.x, lattice.y)) * step * 0.3
						at = field.point_at(Vector2(at.x, at.z) + shift, lattice)
						open = field.s_open
						shell = field.s_shell
						sea_share = field.s_sea
					var normal: Vector3 = field.normal_at(lattice, span)
					points.append(at)
					normals.append(normal)
					tints.append(tint * vertex_shade(normal, rockness) * (1.0 - field.s_cavity * rockness))
					rocky.append(rockness)
					opens.append(open)
					shelly.append(1 if shell else 0)
					wet.append(sea_share)
					edges.append(1 if edgy else 0)
					top = maxf(top, at.y)
			tops[row * columns + column] = top
			for j: int in range(count):
				for i: int in range(count):
					var nw: int = j * (count + 1) + i
					var ne: int = nw + 1
					var sw: int = nw + count + 1
					var se: int = sw + 1
					var even: bool = (i + j + column + row) % 2 == 0
					# A face of rock a shade unlike the next (RockMass), a hint of its facets; the ground smooth.
					# Only on fine faces: on the large ones far out it was what the orbit camera read as facets.
					var grain: float = 1.0 + 0.035 * (InstanceSurround.FINE / step) * (RoomCeiling.lattice(seed + 17, corner.x + i, corner.y + j) - 1.0) * 0.5
					for part: int in range(2):
						var a: int = nw if even or part == 0 else ne
						var b: int = ne if part == 0 else se
						var c: int = (se if part == 0 else sw) if even else sw
						# Nothing over an open shaft's void (ChimneyShaft): its walls and its depth are its own.
						if not field.voids.is_empty() and field.in_void((points[a] + points[b] + points[c]) / 3.0):
							continue
						# Only a face with a corner on or in a room can stand over one.
						if edges[a] + edges[b] + edges[c] > 0:
							var centre: Vector3 = (points[a] + points[b] + points[c]) / 3.0
							if field.covered(Vector2(centre.x, centre.z)):
								continue
						# Left open past a room's opening that looks out: the view of the world stands below.
						if opens[a] > 0.9 and opens[b] > 0.9 and opens[c] > 0.9:
							continue
						# On the cave shell's rock (FIX.652 option C): a face with ANY corner there is the shell's, so no loose triangle
						# of the surround straddles the border over the void.
						if shelly[a] + shelly[b] + shelly[c] > 0:
							continue
						# The sea's sheet, flat at its level over the bed: where the face is mostly sea, so its edge
						# follows the shore's wandering line.
						if field.has_sea and wet[a] + wet[b] + wet[c] >= 1.5:
							sea_faces.triangle(Vector3(points[a].x, field.sea_y, points[a].z), Vector3(points[b].x, field.sea_y, points[b].z),
								Vector3(points[c].x, field.sea_y, points[c].z), SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR, Vector3.UP, Vector3.UP, Vector3.UP)
						var stony: bool = rocky[a] + rocky[b] + rocky[c] >= 1.5
						var shade: float = grain if stony else 1.0
						(rock_faces if stony else ground_faces).triangle(points[a], points[b], points[c],
							tints[a] * shade, tints[b] * shade, tints[c] * shade, normals[a], normals[b], normals[c])
	var tiled_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	# The skirt: from the body's rim outward, level with it for ground and rising a little for rock, a
	# little darker at its far edge.
	var middle := Vector2(start.x + columns * InstanceSurround.TILE * 0.5, start.y + rows * InstanceSurround.TILE * 0.5)
	var half := Vector2(columns * InstanceSurround.TILE * 0.5, rows * InstanceSurround.TILE * 0.5)
	var rim: Array[Vector2i] = []
	for column: int in range(columns):
		rim.append(Vector2i(column * 4, 0))
	for row: int in range(rows):
		rim.append(Vector2i(columns * 4, row * 4))
	for column: int in range(columns, 0, -1):
		rim.append(Vector2i(column * 4, rows * 4))
	for row: int in range(rows, 0, -1):
		rim.append(Vector2i(0, row * 4))
	# In a frame the cave shell draws, no skirt (FIX.652): past the body the rock is the shell's, and a skirt stood there as a far slab.
	if field.has_shell_plane:
		rim.clear()
	for index: int in range(rim.size()):
		var a: Vector2i = rim[index]
		var b: Vector2i = rim[(index + 1) % rim.size()]
		var inner_a: Vector3 = field.point(a)
		var inner_b: Vector3 = field.point(b)
		var away_a: Vector3 = outward(Vector2(inner_a.x, inner_a.z), middle, half)
		var away_b: Vector3 = outward(Vector2(inner_b.x, inner_b.z), middle, half)
		var colour_a: Color = field.colour_at(a)
		var colour_b: Color = field.colour_at(b)
		var rise_a: float = field.rockness_at(a)
		var rise_b: float = field.rockness_at(b)
		var stony: bool = (rise_a + rise_b) * 0.5 >= 0.5
		# Where the rim is sea, the skirt is the sea's sheet, flat out to the horizon.
		var watery: bool = field.has_sea and (field.sea_at(a) + field.sea_at(b)) * 0.5 >= 0.5
		for step: int in range(InstanceSurround.SKIRT_RINGS.size() - 1):
			var near: float = InstanceSurround.SKIRT_RINGS[step]
			var far: float = InstanceSurround.SKIRT_RINGS[step + 1]
			var lift_near: float = minf(near * InstanceSurround.SKIRT * InstanceSurround.SKIRT_RISE, InstanceSurround.SKIRT_RISE_MOST)
			var lift_far: float = minf(far * InstanceSurround.SKIRT * InstanceSurround.SKIRT_RISE, InstanceSurround.SKIRT_RISE_MOST)
			var near_a: Vector3 = inner_a + away_a * near + Vector3.UP * lift_near * rise_a
			var near_b: Vector3 = inner_b + away_b * near + Vector3.UP * lift_near * rise_b
			var far_a: Vector3 = inner_a + away_a * far + Vector3.UP * lift_far * rise_a
			var far_b: Vector3 = inner_b + away_b * far + Vector3.UP * lift_far * rise_b
			var quad: Vector3 = (near_a + near_b + far_a + far_b) * 0.25
			if field.open_at(Vector2(quad.x, quad.z)) > 0.5:
				continue
			if watery:
				var level := Vector3(1.0, 0.0, 1.0)
				var lift := Vector3.UP * field.sea_y
				add_face(sea_faces, [inner_a * level + away_a * near + lift, inner_b * level + away_b * near + lift, inner_b * level + away_b * far + lift],
					[SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR])
				add_face(sea_faces, [inner_a * level + away_a * near + lift, inner_b * level + away_b * far + lift, inner_a * level + away_a * far + lift],
					[SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR, SeaLevel.DEEP_SEA_COLOUR])
				continue
			var tone_near: float = lerpf(1.0, InstanceSurround.SKIRT_FAR, near)
			var tone_far: float = lerpf(1.0, InstanceSurround.SKIRT_FAR, far)
			var faces: SurroundFaces = rock_faces if stony else ground_faces
			add_face(faces, [near_a, near_b, far_b], [colour_a * tone_near, colour_b * tone_near, colour_b * tone_far])
			add_face(faces, [near_a, far_b, far_a], [colour_a * tone_near, colour_b * tone_far, colour_a * tone_far])
	var skirted: float = (Time.get_ticks_usec() - started) / 1000.0
	var cover: Dictionary = field.cover(look)
	return {"rock_arrays": rock_faces.arrays(), "ground_arrays": ground_faces.arrays(), "cover": cover,
		"sea_arrays": sea_faces.arrays(), "sea_y": field.sea_y if field.has_sea else NAN, "field": field if field.has_sea else null,
		"phases": {"classify": classified, "tiles": tiled_ms, "skirt": skirted, "cover": (Time.get_ticks_usec() - started) / 1000.0},
		"tops": tops, "grid_origin": start, "columns": columns, "rows": rows, "vertices": field.sampled,
		"rock": field.rock_points, "ground": field.ground_points, "tiles": tiled,
		"ms": (Time.get_ticks_usec() - started) / 1000.0}

## How a point is shaded as it is made: darker the steeper the rock stands there and lit from over one
## shoulder, so that its relief reads under the ambient light alone, which lights every face alike; the
## ground only a little, since the sun lights it.
static func vertex_shade(normal: Vector3, rockness: float) -> float:
	var lit: float = maxf(normal.dot(InstanceSurround.FACE_LIGHT.normalized()), 0.0)
	var stone: float = lerpf(0.72, 1.0, normal.y * normal.y) * (0.84 + 0.26 * lit)
	var earth: float = 0.94 + 0.08 * lit
	return lerpf(earth, stone, rockness)

## How far out the skirt runs from a point of the body's rim: SKIRT along the side it is on, and across
## both at a corner, so that the sides' strips meet on the diagonal.
static func outward(at: Vector2, middle: Vector2, half: Vector2) -> Vector3:
	var off: Vector2 = at - middle
	var across := Vector2(off.x / maxf(half.x, 0.001), off.y / maxf(half.y, 0.001))
	var push := Vector2(0.0, 0.0)
	if absf(across.x) > 0.999:
		push.x = signf(across.x)
	if absf(across.y) > 0.999:
		push.y = signf(across.y)
	# Along a side the strip also leans outward a little with the position along it, so that two sides'
	# strips meet at a corner.
	if push.x == 0.0:
		push.x = across.x
	if push.y == 0.0:
		push.y = across.y
	return Vector3(push.x, 0.0, push.y) * InstanceSurround.SKIRT

## One triangle, its normals (the face's, or the points' own) facing up, wound to face up as well: the material is drawn from
## the front only, and a face wound the other way was lit as if facing down -- the skirt came out near
## black past a hard line, off-screen.
static func add_face(surface: SurroundFaces, points: Array, colours: Array, normals: Array = []) -> void:
	var cross: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
	var order: Array[int] = [0, 1, 2]
	if cross.y > 0.0:
		order = [0, 2, 1]
		cross = -cross
	var normal: Vector3 = -cross.normalized()
	for index: int in order:
		var colour: Color = colours[index]
		colour.a = 1.0
		surface.add(points[index], normals[index] if not normals.is_empty() else normal, colour)
