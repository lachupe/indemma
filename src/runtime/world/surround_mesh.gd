class_name SurroundMesh
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const COVER_CELLS: int = 4

static func work_of(known: Dictionary) -> Callable:
	var holes: Array[Dictionary] = known["holes"]
	var land := TypedRead.dict(known, "land")
	return make_all.bind(holes, known["look"], int(known["seed"]), land, InstanceSurround.land_made(land_key(holes, land)))

static func voids_of(holes: Array[Dictionary], land: Dictionary) -> Array[Rect2]:
	var voids: Array[Rect2] = []
	for hole: Dictionary in holes:
		if bool(hole.get("void", false)):
			voids.append(hole["rect"] as Rect2)
	voids.append_array(land.get("wells", [] as Array[Rect2]))
	return voids

static func land_key(holes: Array[Dictionary], land: Dictionary) -> String:
	if land.is_empty():
		return ""
	var file: FrameLandFile = land["file"]
	return "%s|%d|%s|%d|%d" % [land.get("key", ""), file.get_instance_id(), land["grounds"], voids_of(holes, land).hash(), TypedRead.dict(land, "reaches").hash()]

static func shelled(file: FrameLandFile, space: StringName, storey: int) -> bool:
	return file.loaded and TypedRead.dict(TypedRead.dict(TypedRead.dict(file.header, "shells"), str(space)), "storeys").has(str(storey))

static func land_values(catalogue: MapCatalogue, space: StringName, origin: Vector3i, grounds: Array, storey: int, floors: Array = [],
		wells: Array[Rect2] = [], overlay: MapOverlay = null) -> Dictionary:
	var file := FrameLandFile.of(catalogue)
	var reaches: Dictionary[int, Dictionary] = {}
	var rooms := overlay.rooms() if overlay != null else Dictionary()
	var paces := TypedRead.dict_of(TypedRead.meta(catalogue.layout, &"water_pace"))
	for body: Dictionary in TypedRead.arr(file.entry(space), "bodies"):
		if body.get("kind") != "river" or not body.has("current"):
			continue
		var river: Dictionary[Rect2, Vector2] = {}
		var ids := TypedRead.strings(body, "rooms")
		var rapids: Dictionary[String, bool] = {}
		for id: String in ids:
			if BakedRooms.water_terrain(catalogue, id) == "RAPIDS":
				rapids[id] = true
		for id: String in ids:
			var rect := window_rect(catalogue.layout.rect_in(id, space), origin)
			var rapid := id in rapids
			var pace := TypedRead.num(paces, id, 1.8 if rapid else 1.0)
			var fall := TypedRead.dict(TypedRead.dict(rooms, id), "waterfall")
			river_reach(river, rect, pace, rapid, not rapids.is_empty(), fall)
		reaches[TypedRead.int_of(body, "id")] = river
	var own := own_grounds(catalogue, overlay, space, origin)
	return {"file": file, "own": own, "reaches": reaches, "frame": str(space), "origin": origin, "grounds": grounds, "storey": storey,
		"floors": floors, "wells": wells, "key": "%s %s %d %d %d %d" % [space, origin, storey, floors.hash(), wells.hash(), own.hash()]}

static func own_grounds(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, origin: Vector3i) -> Array:
	var seen: Dictionary[String, bool] = {}
	var own: Array = []
	for body: Dictionary in TypedRead.arr(FrameLandFile.of(catalogue).entry(space), "bodies"):
		if not body.has("course"):
			continue
		for wet: String in TypedRead.strings(body, "rooms"):
			for id: String in RectIndex.near(catalogue.layout, wet, 1):
				if seen.has(id):
					continue
				seen[id] = true
				if catalogue.field(id, "terrain", "FIELD") in Vocab.terrain("surround_skipped"):
					continue
				own.append([window_rect(catalogue.layout.rect_in(id, space), origin), InstanceSurround.room_ground(catalogue, overlay, id)])
	return own

static func river_reach(river: Dictionary[Rect2, Vector2], rect: Rect2, pace: float, rapid: bool, broken_water: bool, fall: Dictionary) -> void:
	var foam := 1.0 if rapid else (smoothstep(1.0, 1.6, pace) if broken_water else 0.0)
	var flow := Vector2(pace * (1.0 + 0.35 * foam), foam)
	var side := Grid.SIDES.find(TypedRead.text(fall, "side"))
	var drop := TypedRead.num(fall, "drop")
	if side < 0 or drop <= 0.0 or TypedRead.text(fall, "partner") != "wall" or pace <= 0.0:
		river[rect] = flow
		return
	var offset := Grid.OFFSETS[side]
	var axis := 0 if offset.x != 0 else 1
	var from_end := offset.x > 0 or offset.y < 0
	var left := rect
	var run := drop * 6.0
	var plunge := Vector2(flow.x + 0.2 * sqrt(19.62 * drop), 1.0)
	for step: int in 3:
		var strip := left
		var width := minf(run / 3.0, left.size[axis])
		strip.size[axis] = width
		if from_end:
			strip.position[axis] = left.end[axis] - width
		else:
			left.position[axis] += width
		river[strip] = plunge.lerp(flow, smoothstep(0.0, 1.0, step / 3.0))
		left.size[axis] -= width
		if not left.has_area():
			return
	river[left] = flow

static func make_all(holes: Array[Dictionary], look: Dictionary, seed: int, land: Dictionary, land_kept: Dictionary = {}) -> Dictionary:
	var made: Dictionary = make(holes, look, seed)
	if made.is_empty():
		return made
	var land_meshes: Dictionary = land_kept
	if not land.is_empty() and land_meshes.is_empty():
		var reaches: Dictionary[int, Dictionary] = {}
		reaches.assign(TypedRead.dict(land, "reaches"))
		land_meshes = FrameLand.meshes_of(FrameLand.make(land["file"], StringName(land["frame"]), land["origin"], land["grounds"], int(land["storey"]),
			land.get("floors", []), voids_of(holes, land), TypedRead.arr(land, "own")), reaches)
	made["land_key"] = land_key(holes, land)
	var ways: Array = look.get("way_land", [])
	var beyond: SurroundField = null if ways.is_empty() else SurroundField.new(holes, look, seed)
	var way_land: Array = [[], []] if ways.is_empty() else WayLand.make(ways, look["relief"], beyond, seed)
	made["way_trees"] = {} if ways.is_empty() else WayLand.groves(ways, look["relief"], beyond, seed)
	TypedRead.dict(made, "over")["land"] = TypedRead.dict(land_meshes, "drawn")
	made["meshes"] = {"rock": mesh_of(made["rock_arrays"]), "ground": mesh_of(made["ground_arrays"]),
		"sea": mesh_of(made.get("sea_arrays", [])), "land": land_meshes, "way_land": mesh_of(way_land[0]), "way_water": WayLand.water_mesh(way_land[1])}
	return made

static func stands_over(over: Dictionary, rect: Rect2, level: float) -> bool:
	var tops: PackedFloat32Array = over["tops"]
	var wide: int = over["wide"]
	var start: Vector2 = over["start"]
	var low := Vector2i(((rect.position - start) / InstanceSurround.FINE).round())
	var high := Vector2i(((rect.end - start) / InstanceSurround.FINE).round())
	if low.x < 0 or low.y < 0 or high.x > wide or high.y * wide > tops.size():
		return true
	for v: int in range(low.y, high.y):
		for u: int in range(low.x, high.x):
			if tops[v * wide + u] > level:
				return true
	return FrameLand.stands_over(TypedRead.dict(over, "land"), rect, level)

static func mesh_of(arrays: Array) -> ArrayMesh:
	if arrays.is_empty():
		return null
	var made := ArrayMesh.new()
	GpuReadback.add_shown(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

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
		var id: String = MapLayout.resolve_key(layout, SpaceIds.bound_key(str(key), catalogue))
		if catalogue.room_table.has(id) and layout.frame_of(id) == space and layout.storey_of(id) == storey:
			spans.append(window_rect(layout.rect_of(id), origin))
	works["spans"] = spans
	return works

static func window_rect(rect: Rect2, origin: Vector3i) -> Rect2:
	return Rect2((rect.position.x - origin.x) * Grid.SIZE, -(rect.end.y - origin.y) * Grid.SIZE,
		rect.size.x * Grid.SIZE, rect.size.y * Grid.SIZE)

static func signed_distance(point: Vector2, rect: Rect2) -> float:
	var dx: float = maxf(rect.position.x - point.x, point.x - rect.end.x)
	var dy: float = maxf(rect.position.y - point.y, point.y - rect.end.y)
	if dx <= 0.0 and dy <= 0.0:
		return maxf(dx, dy)
	return Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length()

static func make(holes: Array[Dictionary], look: Dictionary, seed: int) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var field := SurroundField.new(holes, look, seed)
	var ways: Array = look.get("way_land", [])
	var bounds: Rect2 = field.bounds.grow(InstanceSurround.MARGIN)
	if field.has_cap:
		bounds = bounds.merge(field.cap_box.grow(InstanceSurround.MARGIN))
	var start := Vector2(floorf(bounds.position.x / InstanceSurround.TILE) * InstanceSurround.TILE, floorf(bounds.position.y / InstanceSurround.TILE) * InstanceSurround.TILE)
	var columns: int = ceili((bounds.end.x - start.x) / InstanceSurround.TILE)
	var rows: int = ceili((bounds.end.y - start.y) / InstanceSurround.TILE)
	field.lattice(start, columns, rows)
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
				levels[index] = 0
			else:
				var off: float = field.distance(box.get_center()) - InstanceSurround.TILE * 0.7072
				levels[index] = 0 if off < InstanceSurround.FINE_REACH else (1 if off < InstanceSurround.MID_REACH else 2)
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
	var on_land: bool = look.has("land_cap")
	var cover_wide: int = columns * COVER_CELLS
	var cover_tops := PackedFloat32Array()
	cover_tops.resize(cover_wide * rows * COVER_CELLS)
	cover_tops.fill(-INF)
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
						var shift := Vector2(RoomCeiling.lattice(seed + 11, lattice.x, lattice.y),
							RoomCeiling.lattice(seed + 13, lattice.x, lattice.y)) * step * 0.3
						at = field.point_at(Vector2(at.x, at.z) + shift, lattice)
						open = field.s_open
						shell = field.s_shell
						sea_share = field.s_sea
					var normal: Vector3 = field.normal_at(lattice, span)
					points.append(at if ways.is_empty() or field.rock_stands(Vector2(at.x, at.z)) else WayLand.sunk(ways, at, seed))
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
					var cover_top: float = -INF
					var nw: int = j * (count + 1) + i
					var ne: int = nw + 1
					var sw: int = nw + count + 1
					var se: int = sw + 1
					var even: bool = (i + j + column + row) % 2 == 0
					var grain: float = 1.0 + 0.035 * (InstanceSurround.FINE / step) * (RoomCeiling.lattice(seed + 17, corner.x + i, corner.y + j) - 1.0) * 0.5
					for part: int in range(2):
						var a: int = nw if even or part == 0 else ne
						var b: int = ne if part == 0 else se
						var c: int = (se if part == 0 else sw) if even else sw
						if not field.voids.is_empty() and field.in_void((points[a] + points[b] + points[c]) / 3.0):
							continue
						if edges[a] + edges[b] + edges[c] > 0:
							var centre: Vector3 = (points[a] + points[b] + points[c]) / 3.0
							if field.covered(Vector2(centre.x, centre.z)):
								continue
						if opens[a] > 0.9 and opens[b] > 0.9 and opens[c] > 0.9:
							continue
						if not ways.is_empty() and WayLand.covers(ways, Vector2(points[a].x + points[b].x + points[c].x, points[a].z + points[b].z + points[c].z) / 3.0, seed):
							cover_top = INF
							continue
						if shelly[a] + shelly[b] + shelly[c] > 0:
							continue
						if field.has_sea and wet[a] + wet[b] + wet[c] >= 1.5:
							sea_faces.triangle(Vector3(points[a].x, field.sea_y, points[a].z), Vector3(points[b].x, field.sea_y, points[b].z),
								Vector3(points[c].x, field.sea_y, points[c].z), GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR, Vector3.UP, Vector3.UP, Vector3.UP)
						var stony: bool = rocky[a] + rocky[b] + rocky[c] >= 1.5 or field.over_land_gap(points[a], points[b], points[c])
						var shade: float = grain if stony else 1.0
						if stony or not on_land:
							cover_top = maxf(cover_top, maxf(points[a].y, maxf(points[b].y, points[c].y)))
						(rock_faces if stony else ground_faces).triangle(points[a], points[b], points[c],
							tints[a] * shade, tints[b] * shade, tints[c] * shade, normals[a], normals[b], normals[c])
					if cover_top > -INF:
						for v: int in range(corner.y + j * span, corner.y + (j + 1) * span):
							for u: int in range(corner.x + i * span, corner.x + (i + 1) * span):
								cover_tops[v * cover_wide + u] = cover_top
	var tiled_ms: float = (Time.get_ticks_usec() - started) / 1000.0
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
					[GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR])
				add_face(sea_faces, [inner_a * level + away_a * near + lift, inner_b * level + away_b * far + lift, inner_a * level + away_a * far + lift],
					[GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR, GroundKinds.DEEP_SEA_COLOUR])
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
		"tops": tops, "over": {"tops": cover_tops, "start": start, "wide": cover_wide}, "grid_origin": start, "columns": columns, "rows": rows, "vertices": field.sampled,
		"rock": field.rock_points, "ground": field.ground_points, "tiles": tiled,
		"ms": (Time.get_ticks_usec() - started) / 1000.0}

static func vertex_shade(normal: Vector3, rockness: float) -> float:
	var lit: float = maxf(normal.dot(InstanceSurround.FACE_LIGHT.normalized()), 0.0)
	var stone: float = lerpf(0.72, 1.0, normal.y * normal.y) * (0.84 + 0.26 * lit)
	var earth: float = 0.94 + 0.08 * lit
	return lerpf(earth, stone, rockness)

static func outward(at: Vector2, middle: Vector2, half: Vector2) -> Vector3:
	var off: Vector2 = at - middle
	var across := Vector2(off.x / maxf(half.x, 0.001), off.y / maxf(half.y, 0.001))
	var push := Vector2(0.0, 0.0)
	if absf(across.x) > 0.999:
		push.x = signf(across.x)
	if absf(across.y) > 0.999:
		push.y = signf(across.y)
	if push.x == 0.0:
		push.x = across.x
	if push.y == 0.0:
		push.y = across.y
	return Vector3(push.x, 0.0, push.y) * InstanceSurround.SKIRT

static func add_face(surface: SurroundFaces, points: Array, colours: Array, normals: Array = [], opaque: bool = true) -> void:
	var cross: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
	var order: Array[int] = [0, 1, 2]
	if cross.y > 0.0:
		order = [0, 2, 1]
		cross = -cross
	var normal: Vector3 = -cross.normalized()
	for index: int in order:
		var colour: Color = colours[index]
		if opaque:
			colour.a = 1.0
		surface.add(points[index], normals[index] if not normals.is_empty() else normal, colour)
