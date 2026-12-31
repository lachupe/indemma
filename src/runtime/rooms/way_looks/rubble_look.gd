class_name WayRubbleLook
extends RefCounted

const LIP: float = 0.3
const DEPTH: float = 1.1
const MAX_DEPTH: float = 2.0
const DEPTH_RATIO: float = 0.38
const SINK: float = 0.9
const HEAP_STONES: Array[String] = ["grey_boulder", "cobble_a", "cobble_b"]
const HEAP_KINDS: int = 3
const HEAP_TRIANGLES: int = 225
const HEAP_MERGE_ANGLE: float = 60.0
const HEAP_SPLIT_ANGLE: float = 25.0
const HEAP_BASE: float = 0.08
const HEAP_SIZE := Vector2(0.6, 1.5)
const HEAP_CELL: float = 0.14
const HEAP_OPENING: float = 6.65
const HEAP_RISE: float = 0.8
const HEAP_CORE: float = 0.55
const HEAP_FACE: float = 0.66
const HEAP_BULGE: float = 0.57
const HEAP_FILLERS: int = 7
const HEAP_KEY: String = "heap_stone:"
const PILED_KEY: String = "heap_piled:"
const TALL: float = 3.0
const WIDEN: float = 0.12
const STONE_SIZE := Vector2(0.75, 1.35)
const PILE: String = "DoorPile"
const PILE_GROUND: int = 6
const PILE_LEAST: float = 0.6
const PILE_HIGH: float = 0.75
const PILE_SUNK: float = 0.12
const PILE_REST: float = 0.3
const PILE_BACK: float = 0.45
const PILE_SPOT: float = 0.3
const PILE_WIDE: float = 5.0
const PILE_TOUCH: float = 0.4
const LANE: float = 0.7
const ROLL_CLEAR: float = 0.05
const ROLL_STEP: float = 0.25
const REST_BACK: float = 3.0
const REST_ROUND: int = 8
const REST_SLACK: float = 0.25
const LONE_WIDE := Vector2(1.2, 1.15)
const LONE_BACK: float = 0.2
const TONE_ROUND: float = 1.5
const TONE_CELL: float = 0.5
const TONED: Array[int] = [CaveShellMeshes.WALLS, CaveShellMeshes.HIGH]
const TONES: StringName = &"wall_tones"

class WholeStone:
	extends ArrayMesh

	var core: float = INF

class WallTones:
	extends RefCounted

	var shut := Transform3D.IDENTITY
	var low := Vector2.ZERO
	var columns: int = 1
	var cells := PackedColorArray()

	func at(point: Vector3) -> Color:
		var column: int = clampi(floori((point.x - low.x) / TONE_CELL), 0, columns - 1)
		var row: int = clampi(floori((point.y - low.y) / TONE_CELL), 0, cells.size() / columns - 1)
		return cells[row * columns + column]

static func hang(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, clear: Vector3, rock: Material, face: int = 0,
		catalogue: MapCatalogue = null, one_stone: bool = false) -> bool:
	var pool: Array[String] = stone_pool()
	if pool.is_empty():
		return false
	var edge: String = WayLookSide.of(view, holder, side).edge
	var half: float = clear.x + LIP + WIDEN * maxf(clear.y - TALL, 0.0)
	var ground: float = lowest_floor(view, holder, turn, half) - SINK
	var tall: float = clear.y + LIP - ground
	var toward: float = -1.0 if face < 0 else 1.0
	var rot := Basis(Vector3.UP, 0.0 if toward > 0.0 else PI)
	var drawn: MapCatalogue = catalogue if catalogue != null or view.room_build == null else view.room_build.catalogue
	var key: String = "%s%s|%s|%.3f|%.3f|%d|%d|%d" % [PILED_KEY, edge, view.id, half, tall, face, rock.get_instance_id(), int(one_stone)]
	var plain: Callable = lone.bind(pool[0], half, tall, face != 0, rock) if one_stone else heaped.bind(pool, half, tall, face != 0, rock, edge)
	var made: Callable = toned.bind(plain, view, drawn, holder, turn * Transform3D(rot, Vector3(0.0, ground, 0.0)), Vector2(half, tall))
	var heap := ModelMeshes.of(key, made) as ArrayMesh
	if heap == null:
		return false
	var leaf := MeshInstance3D.new()
	leaf.name = WayLooks.PIECE
	leaf.mesh = heap
	leaf.set_meta("opaque_material", heap.surface_get_material(0))
	leaf.set_meta("made", "rock")
	holder.add_child(leaf)
	var whole: AABB = WayLid.leaf_bounds(leaf, Transform3D(rot, Vector3(0.0, ground, 0.0)))
	var pivot: Vector3 = WayLid.aside_hinge(clear.x, whole.position.z, whole.end.z)
	var offset := Transform3D(rot, Vector3(-pivot.x, ground, -pivot.z))
	WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, Vector3.ONE, offset, WayLid.ASIDE)
	if one_stone:
		roll_aside(view, holder, turn, leaf, side, clear.x, whole, drawn)
	else:
		lay(view, holder, turn, leaf, side, clear.x, tall, rock, catalogue)
	return true

static func roll_aside(view: MapRoomView, holder: Node3D, turn: Transform3D, leaf: MeshInstance3D, side: int, half: float, shut: AABB,
		catalogue: MapCatalogue) -> void:
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	var rest := Vector2(1.0, 0.0)
	if catalogue != null and catalogue.room_table.has(seen.room):
		rest = resting(catalogue, WayRecords.side_row(catalogue, seen.room, Grid.SIDES[seen.side]))
	var whole: Transform3D = to_view(view, holder) * turn
	var hand: float = rest.x * (-1.0 if whole.basis.x.dot(along_of(seen.side)) < 0.0 else 1.0)
	var across: float = half + ROLL_CLEAR - shut.position.x if hand > 0.0 else -(half + ROLL_CLEAR + shut.end.x)
	var door: Door = Door.of(leaf)
	door.open_angle = 1.0
	door.slide = Vector3(across, 0.0, -rest.y - shut.get_center().z)
	door.fixed = true
	WayLid.turn_leaf(view, 0.0, leaf)
	var middle: Vector3 = whole * (shut.get_center() + door.slide)
	var wide: Vector2 = Vector2(shut.size.x, shut.size.z)
	if absf(along_of(seen.side).z) > 0.5:
		wide = Vector2(wide.y, wide.x)
	PropSlots.keep_off(view, Rect2(Vector2(middle.x, middle.z) - wide * 0.5, wide))

static func along_of(side: int) -> Vector3:
	return Vector3.RIGHT if absf(RectIndex.side_normal(side).z) > 0.5 else Vector3.FORWARD

static func resting(catalogue: MapCatalogue, row: Dictionary) -> Vector2:
	var places: Array[Dictionary] = rest_places(catalogue, row)
	var best := Vector2(1.0, 0.0)
	var most: float = -1.0
	var back: float = 0.0
	while back <= REST_BACK and most < 1.0:
		for hand: float in [1.0, -1.0]:
			var share: float = 1.0
			for place: Dictionary in places:
				share = minf(share, free_share(place, hand, back))
			if share > most:
				most = share
				best = Vector2(hand, back)
		back += ROLL_STEP
	return best

static func rest_places(catalogue: MapCatalogue, row: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var faces: Dictionary = TypedRead.dict(row, "faces")
	var names: Array = faces.keys()
	names.sort()
	var one: bool = str(row.get("drawer", "")) == WayObject.DRAWER and names.size() == 2 \
			and TypedRead.dict(faces, names[0]).get("frame") == TypedRead.dict(faces, names[1]).get("frame") \
			and not names.any(func(f: Variant) -> bool: return TypedRead.flag(TypedRead.dict(faces, str(f)), "secret"))
	var shell: TileStore = TileStore.of(catalogue)
	var clear := Vector3.ZERO
	for f: Variant in names:
		var face: Dictionary = TypedRead.dict(faces, str(f))
		if clear.x <= 0.0:
			clear = shell.door_clear(TypedRead.text(face, "room"), TypedRead.text(face, "dir"))
	for f: Variant in names:
		var face: Dictionary = TypedRead.dict(faces, str(f))
		var room: String = TypedRead.text(face, "room")
		var direction: String = TypedRead.text(face, "dir")
		var side: int = Grid.SIDES.find(direction)
		if side < 0 or clear.x <= 0.0 or not catalogue.room_table.has(room) or not WayObject.hangs_leaf(row, str(f)) \
				or one and str(f) != WayObject.hinge_of(row):
			continue
		var ways: Array[Vector3] = []
		for named: String in catalogue.exits_of(room):
			var other: int = Grid.SIDES.find(named)
			if other >= 0 and other != side:
				ways.append(RectIndex.side_normal(other))
		var field: CaveRoomField = CaveRoomField.of_room(catalogue, room)
		var through: float = 1.0 if CaveSecretFaces.face_of(catalogue, room, side) == 0 else 0.5
		out.append({
			"at": WayObject.window_transform(face).origin,
			"into": -RectIndex.side_normal(side),
			"along": along_of(side),
			"arch": clear.x,
			"half": (clear.x + LIP + WIDEN * maxf(clear.y - TALL, 0.0)) * LONE_WIDE.x,
			"deep": through * (1.0 if through == 1.0 else 1.0 + LONE_BACK) * clampf((clear.y + LIP + SINK) * DEPTH_RATIO, DEPTH, MAX_DEPTH),
			"field": field,
			"ways": ways,
			"solid": CaveFormations.footprints_of(field, shell.formation_kinds),
		})
	return out

static func free_share(place: Dictionary, hand: float, back: float) -> float:
	var field: CaveRoomField = place["field"] as CaveRoomField
	var at: Vector3 = place["at"]
	var into: Vector3 = place["into"]
	var along: Vector3 = place["along"]
	var half: float = place["half"]
	var deep: float = place["deep"]
	var middle: float = hand * (float(place["arch"]) + ROLL_CLEAR + half)
	var free: int = 0
	for index: int in range(REST_ROUND * 2 + 1):
		var reach: float = 0.0 if index == 0 else (1.0 if index <= REST_ROUND else 0.5)
		var angle: float = TAU * index / REST_ROUND
		var out: float = back + sin(angle) * reach * deep
		var point: Vector3 = at + along * (middle + cos(angle) * reach * half) + into * out
		var barred: bool = field.depth_at(point.x, point.z) < -REST_SLACK if field != null else out < -REST_SLACK
		var flat := Vector3(point.x, 0.0, point.z)
		for way: Vector3 in place["ways"]:
			barred = barred or flat.dot(way) > 0.0 and flat.cross(way).length() < LANE
		for circle: Vector3 in place["solid"]:
			barred = barred or Vector2(point.x - circle.x, point.z - circle.y).length() < circle.z
		if not barred:
			free += 1
	return float(free) / (REST_ROUND * 2 + 1)

static func stone_pool() -> Array[String]:
	var pool: Array[String] = NatureKit.present(HEAP_STONES)
	return pool if not pool.is_empty() else NatureKit.present(NatureKit.BANK_ROCKS)

static func warm_pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for piece: String in stone_pool():
		out.append(func() -> void: NatureMeshes.mesh(piece, true))
		out.append(func() -> void: whole_stone(piece))
	return out

static func heaped(pool: Array[String], half: float, tall: float, one_sided: bool, rock: Material, edge: String) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = (edge + ":stack").hash()
	var left: Array[String] = pool.duplicate()
	var stones: Array[WholeStone] = []
	var places: Array[Array] = []
	while not left.is_empty() and stones.size() < HEAP_KINDS:
		var stone := whole_stone(left.pop_at(rng.randi() % left.size()) as String) as WholeStone
		if stone != null:
			stones.append(stone)
			places.append([])
	if stones.is_empty():
		return null
	var grow: float = maxf(1.0, sqrt(half * tall / HEAP_OPENING))
	scatter_heap(places, half, tall, one_sided, grow, rng)
	var cores := PackedFloat32Array()
	for stone: WholeStone in stones:
		cores.append(stone.core)
	close_heap(places, cores, half, tall, core_depth(one_sided), grow, rng)
	var out := ArrayMesh.new()
	for kind: int in range(stones.size()):
		var placed: Array = places[kind]
		if placed.is_empty():
			continue
		if one_sided:
			for index: int in range(placed.size()):
				var at: Transform3D = placed[index]
				at.origin.z -= minf((at * stones[kind].get_aabb()).position.z, 0.0)
				placed[index] = at
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for at: Transform3D in placed:
			GpuReadback.append(tool, stones[kind], 0, at)
		GpuReadback.add_surface(out, Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
		out.surface_set_material(out.get_surface_count() - 1, rock)
	out.set_meta(FarLevels.MADE, false)
	return out

static func lone(piece: String, half: float, tall: float, one_sided: bool, rock: Material) -> ArrayMesh:
	var stone: Mesh = whole_stone(piece)
	if stone == null:
		return null
	var depth: float = clampf(tall * DEPTH_RATIO, DEPTH, MAX_DEPTH)
	var thick: float = depth * (1.0 + LONE_BACK) if one_sided else 2.0 * depth
	var at := Transform3D(Basis(Vector3.RIGHT, PI * 0.5))
	var box: AABB = at * stone.get_aabb()
	at = Transform3D(Basis.from_scale(Vector3(2.0 * half * LONE_WIDE.x / box.size.x, tall * LONE_WIDE.y / box.size.y, thick / box.size.z))) * at
	box = at * stone.get_aabb()
	var middle := Vector3(0.0, tall * 0.5, thick * 0.5 if one_sided else 0.0)
	at.origin = middle - box.get_center()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	GpuReadback.append(tool, stone, 0, at)
	var out := ArrayMesh.new()
	GpuReadback.add_surface(out, Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	out.surface_set_material(0, rock)
	out.set_meta(FarLevels.MADE, false)
	return out

static func toned(make: Callable, view: MapRoomView, catalogue: MapCatalogue, holder: Node3D, shut: Transform3D, size: Vector2) -> ArrayMesh:
	var plain := make.call() as ArrayMesh
	if plain == null:
		return null
	var tones: WallTones = wall_tones(view, catalogue, to_view(view, holder) * shut, size)
	if tones == null:
		return plain
	tones.shut = shut
	var out: ArrayMesh = tinted(plain, tones.at)
	out.set_meta(FarLevels.MADE, false)
	out.set_meta(TONES, tones)
	return out

static func tinted(mesh: Mesh, tone_of: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var colours := PackedColorArray()
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			colours.append(tone_of.call(point) as Color)
		arrays[Mesh.ARRAY_COLOR] = colours
		for part: int in range(CaveShellMeshes.CUSTOM_PARTS):
			arrays[Mesh.ARRAY_CUSTOM0 + part] = null
		GpuReadback.add_surface(out, Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(surface, mesh.surface_get_material(surface))
	return out

static func wall_tones(view: MapRoomView, catalogue: MapCatalogue, shut: Transform3D, size: Vector2) -> WallTones:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null or catalogue == null or not TileStore.of(catalogue).owns(view.id):
		return null
	var face := Vector2(size.x * LONE_WIDE.x * 2.0, size.y * LONE_WIDE.y)
	var to_tiles: Transform3D = field.to_rock * shut
	var near: AABB = (to_tiles * AABB(Vector3(-face.x * 0.5, 0.0, 0.0), Vector3(face.x, face.y, 0.0))).grow(TONE_ROUND)
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	wall_points(TileStore.of(catalogue), view.id, catalogue.layout.cell_of(view.id).z, near, points, colours)
	if points.is_empty():
		return null
	var out := WallTones.new()
	out.low = Vector2(-face.x * 0.5, 0.0)
	out.columns = ceili(face.x / TONE_CELL)
	for row: int in range(ceili(face.y / TONE_CELL)):
		for column: int in range(out.columns):
			var spot: Vector3 = to_tiles * Vector3(out.low.x + (column + 0.5) * TONE_CELL, (row + 0.5) * TONE_CELL, 0.0)
			var best: int = 0
			for k: int in range(1, points.size()):
				if spot.distance_squared_to(points[k]) < spot.distance_squared_to(points[best]):
					best = k
			out.cells.append(colours[best])
	return out

static func wall_points(file: TileStore, id: String, storey: int, near: AABB, points: PackedVector3Array, colours: PackedColorArray) -> void:
	var cells: Dictionary = file.frames[file.frame_of[id]]["storeys"].get(str(storey), {})
	for tx: int in range(floori(near.position.x / file.tile), floori(near.end.x / file.tile) + 1):
		for tz: int in range(floori(near.position.z / file.tile), floori(near.end.z / file.tile) + 1):
			var cell: String = "%d,%d" % [tx, tz]
			if not cells.has(cell):
				continue
			for one: Array in CaveShellMeshes.batches_of(file, cells[cell]):
				if int(one[0]) not in TONED:
					continue
				var found: PackedVector3Array = one[1][Mesh.ARRAY_VERTEX]
				var tones: PackedColorArray = one[1][Mesh.ARRAY_COLOR]
				for k: int in range(found.size()):
					if near.has_point(found[k]):
						points.append(found[k])
						colours.append(tones[k])

static func scatter_heap(places: Array[Array], half: float, tall: float, one_sided: bool, grow: float,
		rng: RandomNumberGenerator) -> void:
	var depth: float = clampf(tall * DEPTH_RATIO, DEPTH, MAX_DEPTH)
	var core: Vector2 = core_depth(one_sided)
	scatter(places, half, tall, HEAP_CORE, PackedFloat32Array(), Vector3(0.0, core.x, core.y), 0.0, grow, rng)
	var faces: Array[float] = [1.0, -1.0]
	if one_sided:
		faces = [1.0]
	var back: float = 0.35 if one_sided else 0.0
	for face: float in faces:
		var outline := PackedFloat32Array([half, half * 0.3])
		for _step: int in range(5):
			outline.append(SINK + (tall - SINK) * rng.randf_range(0.55, 0.92))
		for _lean: int in range(2):
			outline.append(rng.randf_range(-0.18, 0.18))
		outline.append(rng.randf_range(0.0, TAU))
		var bulge: float = depth * HEAP_BULGE
		scatter(places, half, tall, HEAP_FACE, outline, Vector3(bulge, back, back + 0.2), face, grow, rng)
		for _filler: int in range(HEAP_FILLERS):
			var up: float = pow(rng.randf(), 1.4) * 0.7
			var y: float = SINK + (tall - SINK) * up
			var x: float = rng.randf_range(-1.0, 1.0) * heap_wide(outline, tall, y, 1.0)
			var deep: float = bulge * pow(1.0 - up, 0.9) + back + rng.randf_range(0.45, 0.65)
			put_stone(places, Vector3(x, y, deep * face), rng.randf_range(HEAP_SIZE.x, 0.8) * grow, rng)

static func core_depth(one_sided: bool) -> Vector2:
	return Vector2(0.4, 0.5) if one_sided else Vector2(-0.1, 0.1)

static func close_heap(places: Array[Array], cores: PackedFloat32Array, half: float, tall: float, depth: Vector2,
		grow: float, rng: RandomNumberGenerator) -> void:
	var disks := PackedVector3Array()
	for kind: int in range(places.size()):
		for placed: Transform3D in places[kind]:
			disks.append(Vector3(placed.origin.x, placed.origin.y, cores[kind] * placed.basis.x.length()))
	var y: float = SINK - 0.25
	while y <= tall - LIP:
		var x: float = LIP - half
		while x <= half - LIP:
			var spot := Vector2(x, y)
			var covered: bool = false
			for disk: Vector3 in disks:
				if spot.distance_squared_to(Vector2(disk.x, disk.y)) < disk.z * disk.z:
					covered = true
					break
			if not covered:
				var size: float = rng.randf_range(HEAP_SIZE.x, 0.9) * grow
				var kind: int = put_stone(places, Vector3(x, y, rng.randf_range(depth.x, depth.y)), size, rng)
				disks.append(Vector3(x, y, cores[kind] * size))
			x += HEAP_CELL * grow
		y += HEAP_CELL * grow

static func scatter(places: Array[Array], half: float, tall: float, core: float, outline: PackedFloat32Array, depth: Vector3,
		face: float, grow: float, rng: RandomNumberGenerator) -> void:
	var low: float = SINK - 0.25
	var columns: int = ceili(2.0 * half / (HEAP_CELL * grow))
	var rows: int = ceili((tall - low) / (HEAP_CELL * grow))
	var cells := PackedVector3Array()
	for column: int in range(columns):
		for row: int in range(rows):
			var x: float = -half + (column + 0.5) * 2.0 * half / columns
			var y: float = low + (row + 0.5) * (tall - low) / rows
			if face == 0.0 or (absf(x) < heap_wide(outline, tall, y, x) and y < heap_top(outline, half, x)):
				cells.append(Vector3(y + rng.randf() * HEAP_RISE * grow, x, y))
	cells.sort()
	var disks := PackedVector3Array()
	for cell: Vector3 in cells:
		var spot := Vector2(cell.y, cell.z)
		var taken: bool = false
		for disk: Vector3 in disks:
			if spot.distance_squared_to(Vector2(disk.x, disk.y)) < disk.z * disk.z:
				taken = true
				break
		if taken:
			continue
		var up: float = clampf((spot.y - low) / (tall - low), 0.0, 1.0)
		var size: float = clampf(1.45 - 0.75 * up + rng.randf_range(-0.18, 0.18), HEAP_SIZE.x, HEAP_SIZE.y) * grow
		var radius: float = core * size
		var at := Vector2(spot.x + rng.randf_range(-0.3, 0.3) * radius, spot.y + rng.randf_range(0.0, 0.55) * radius)
		at = Vector2(clampf(at.x, -half + radius * 0.8, half - radius * 0.8), minf(at.y, tall - radius * 0.6))
		if spot.distance_squared_to(at) >= radius * radius:
			at = spot
		disks.append(Vector3(at.x, at.y, radius))
		var deep: float = rng.randf_range(depth.y, depth.z)
		if face != 0.0:
			deep = (depth.x * pow(1.0 - up, 0.9) + deep) * face
		put_stone(places, Vector3(at.x, at.y, deep), size, rng)

static func heap_wide(outline: PackedFloat32Array, tall: float, y: float, x: float) -> float:
	var up: float = (y - SINK) / (tall - SINK)
	var lean: float = outline[7] if x < 0.0 else outline[8]
	return outline[0] - (outline[0] - outline[1]) * pow(maxf(up, 0.0), 1.2) + lean * sin(3.1 * up + outline[9])

static func heap_top(outline: PackedFloat32Array, half: float, x: float) -> float:
	var along: float = (x / half + 1.0) * 2.0
	var step: int = clampi(int(along), 0, 3)
	return lerpf(outline[2 + step], outline[3 + step], along - step)

static func put_stone(places: Array[Array], at: Vector3, size: float, rng: RandomNumberGenerator) -> int:
	var first: float = rng.randf()
	var second: float = rng.randf() * TAU
	var third: float = rng.randf() * TAU
	var turn := Quaternion(sqrt(1.0 - first) * sin(second), sqrt(1.0 - first) * cos(second), sqrt(first) * sin(third), sqrt(first) * cos(third))
	var kind: int = rng.randi() % places.size()
	places[kind].append(Transform3D(Basis(turn.normalized()) * Basis.from_scale(Vector3.ONE * size), at))
	return kind

static func whole_stone(piece: String) -> Mesh:
	return ModelMeshes.of(HEAP_KEY + piece, make_whole_stone.bind(piece))

static func make_whole_stone(piece: String) -> Mesh:
	var source: Mesh = NatureMeshes.mesh(piece, true)
	if source == null:
		return null
	var read: Array = GpuReadback.arrays(source, 0)
	var points: PackedVector3Array = read[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = read[Mesh.ARRAY_NORMAL]
	var tangents := PackedFloat32Array()
	if read[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		tangents = read[Mesh.ARRAY_TANGENT]
	var uvs := PackedVector2Array()
	if read[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		uvs = read[Mesh.ARRAY_TEX_UV]
	uvs.resize(points.size())
	var index := PackedInt32Array()
	if read[Mesh.ARRAY_INDEX] is PackedInt32Array:
		index = read[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(points.size()))
	var rock: PackedInt32Array = largest_part(points, index)
	var box := AABB(points[rock[0]], Vector3.ZERO)
	for corner: int in rock:
		box = box.expand(points[corner])
	var base: float = box.position.y + HEAP_BASE * box.size.y
	var mean: float = maxf((box.size.x + 2.0 * box.size.y + box.size.z) / 3.0, 0.01)
	var middle := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var upper := PackedInt32Array()
	for k: int in range(0, rock.size(), 3):
		if maxf(maxf(points[rock[k]].y, points[rock[k + 1]].y), points[rock[k + 2]].y) > base:
			upper.append_array(rock.slice(k, k + 3))
	var out_points := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_tangents := PackedFloat32Array()
	var out_uvs := PackedVector2Array()
	var out_index := PackedInt32Array()
	for hand: float in [1.0, -1.0]:
		var flip := Vector3(1.0, hand, 1.0)
		var moved: Dictionary[int, int] = {}
		for k: int in range(upper.size()):
			var corner: int = upper[k if hand > 0.0 else k - k % 3 + 2 - k % 3]
			if not moved.has(corner):
				moved[corner] = out_points.size()
				var point: Vector3 = (points[corner] - middle) / mean
				var normal: Vector3 = normals[corner]
				if points[corner].y <= base:
					point.y = 0.0
					normal.y = 0.0
				out_points.append(point * flip)
				out_normals.append((normal * flip).normalized())
				out_uvs.append(uvs[corner])
				if not tangents.is_empty():
					out_tangents.append(tangents[corner * 4])
					out_tangents.append(tangents[corner * 4 + 1] * hand)
					out_tangents.append(tangents[corner * 4 + 2])
					out_tangents.append(tangents[corner * 4 + 3] * hand)
			out_index.append(moved[corner])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = out_points
	out[Mesh.ARRAY_NORMAL] = out_normals
	if not out_tangents.is_empty():
		out[Mesh.ARRAY_TANGENT] = out_tangents
	out[Mesh.ARRAY_TEX_UV] = out_uvs
	out[Mesh.ARRAY_INDEX] = out_index
	var light: Array = lightened(out, HEAP_TRIANGLES)
	var stone := WholeStone.new()
	GpuReadback.add_held(stone, Mesh.PRIMITIVE_TRIANGLES, light)
	stone.surface_set_material(0, source.surface_get_material(0))
	stone.core = inner_radius(light)
	return stone

static func lightened(arrays: Array, triangles: int) -> Array:
	var simplifier := ImporterMesh.new()
	simplifier.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	simplifier.generate_lods(HEAP_MERGE_ANGLE, HEAP_SPLIT_ANGLE, [])
	var full: Array = simplifier.get_surface_arrays(0)
	var best: PackedInt32Array = full[Mesh.ARRAY_INDEX]
	for level: int in range(simplifier.get_surface_lod_count(0)):
		var index: PackedInt32Array = simplifier.get_surface_lod_indices(0, level)
		if absi(index.size() / 3 - triangles) < absi(best.size() / 3 - triangles):
			best = index
	return only_drawn(full, best)

static func only_drawn(arrays: Array, index: PackedInt32Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var moved: Dictionary[int, int] = {}
	var order := PackedInt32Array()
	var drawn := PackedInt32Array()
	for corner: int in index:
		if not moved.has(corner):
			moved[corner] = order.size()
			order.append(corner)
		drawn.append(moved[corner])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var kept := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	for corner: int in order:
		kept.append(points[corner])
		normals.append((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[corner])
		uvs.append((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[corner])
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			tangents.append_array((arrays[Mesh.ARRAY_TANGENT] as PackedFloat32Array).slice(corner * 4, corner * 4 + 4))
	out[Mesh.ARRAY_VERTEX] = kept
	out[Mesh.ARRAY_NORMAL] = normals
	if not tangents.is_empty():
		out[Mesh.ARRAY_TANGENT] = tangents
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = drawn
	return out

static func inner_radius(arrays: Array) -> float:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var radius: float = INF
	for k: int in range(0, index.size(), 3):
		var a: Vector3 = points[index[k]]
		var b: Vector3 = points[index[k + 1]]
		var c: Vector3 = points[index[k + 2]]
		radius = minf(radius, minf(a.length(), minf(b.length(), c.length())))
		radius = minf(radius, ((a + b + c) / 3.0).length())
	return radius

static func largest_part(points: PackedVector3Array, index: PackedInt32Array) -> PackedInt32Array:
	var welded: Dictionary[Vector3, int] = {}
	var joined := PackedInt32Array()
	var of := PackedInt32Array()
	for point: Vector3 in points:
		var key: Vector3 = point.snappedf(0.0001)
		if not welded.has(key):
			welded[key] = joined.size()
			joined.append(joined.size())
		of.append(welded[key])
	for k: int in range(0, index.size(), 3):
		for corner: int in range(1, 3):
			var first: int = of[index[k]]
			while joined[first] != first:
				first = joined[first]
			var other: int = of[index[k + corner]]
			while joined[other] != other:
				other = joined[other]
			joined[other] = first
	var parts: Dictionary[int, PackedInt32Array] = {}
	var best := PackedInt32Array()
	for k: int in range(0, index.size(), 3):
		var root: int = of[index[k]]
		while joined[root] != root:
			root = joined[root]
		var part: PackedInt32Array = parts.get(root, PackedInt32Array())
		part.append_array(index.slice(k, k + 3))
		parts[root] = part
	for part: PackedInt32Array in parts.values():
		if part.size() > best.size():
			best = part
	return best
static func lay(view: MapRoomView, holder: Node3D, turn: Transform3D, leaf: MeshInstance3D, side: int, half: float, tall: float,
		rock: Material = null, catalogue: MapCatalogue = null) -> void:
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	if stones.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":pile").hash()
	var pile := Node3D.new()
	pile.name = PILE
	pile.transform = turn
	holder.add_child(pile, true)
	var field: CaveRoomField = CaveRoomField.of(view)
	var whole: Transform3D = to_view(view, holder) * turn
	var spots: Array[PackedVector3Array] = [
			pile_spots(view, catalogue, field, whole, side, half, -1.0), pile_spots(view, catalogue, field, whole, side, half, 1.0)]
	var taken := PackedVector3Array()
	var below: Array[Array] = [[], []]
	var tones: WallTones = leaf.mesh.get_meta(TONES, null) as WallTones
	for index: int in range(PILE_GROUND * 2):
		if taken.size() == PILE_GROUND:
			break
		var mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
		if mesh == null:
			continue
		var own: AABB = mesh.get_aabb()
		var widest: float = maxf(maxf(own.size.x, own.size.z), 0.01)
		var across: float = rng.randf_range(STONE_SIZE.x, STONE_SIZE.y)
		var spot: Vector3 = Vector3.INF
		var radius: float = 0.0
		while across >= PILE_LEAST and spot == Vector3.INF:
			radius = across * 0.5 * Vector2(own.size.x, own.size.z).length() / widest
			spot = free_spot(spots[index % 2], radius, taken, PILE_TOUCH)
			if spot == Vector3.INF:
				spot = free_spot(spots[index % 2], radius, taken, INF)
			if spot == Vector3.INF:
				across *= 0.8
		if spot == Vector3.INF:
			continue
		var at := Vector3(spot.x, 0.0, -spot.y)
		if field != null:
			var there: Vector3 = whole * at
			at.y = field.floor_at(there.x, there.z) - there.y
		else:
			at.y = RoomDoors.ground_at(view, holder, turn, at)
		var scale: float = across / widest
		var high: float = minf(own.size.y * scale, across * PILE_HIGH)
		at.y -= high * PILE_SUNK
		pile_stone(view, pile, mesh, at, Vector3(scale, high / maxf(own.size.y, 0.01), scale), rock, rng, tones)
		taken.append(Vector3(spot.x, spot.y, radius))
		below[index % 2].append(Vector4(at.x, at.y + high, at.z, across))
	for heap: Array in below:
		var mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
		if mesh == null or heap.is_empty():
			continue
		var under: Vector4 = heap[0]
		var own: AABB = mesh.get_aabb()
		var scale: float = under.w * rng.randf_range(0.65, 0.8) / maxf(maxf(own.size.x, own.size.z), 0.01)
		var high: float = minf(own.size.y * scale, under.w * 0.5)
		pile_stone(view, pile, mesh, Vector3(under.x, under.y - high * PILE_REST, under.z),
				Vector3(scale, high / maxf(own.size.y, 0.01), scale), rock, rng, tones)
	var door: Door = Door.of(leaf)
	door.open_angle = 1.0
	door.slide = Vector3.DOWN * tall
	door.fixed = true
	door.laid = pile
	WayLid.turn_leaf(view, 0.0, leaf)

static func pile_spots(view: MapRoomView, catalogue: MapCatalogue, field: CaveRoomField, whole: Transform3D, side: int, half: float,
		hand: float) -> PackedVector3Array:
	var spots := PackedVector3Array()
	var reach: float = Vector2(whole.origin.x, whole.origin.z).length()
	var ways: Array[Vector3] = []
	for named: String in (catalogue.exits_of(view.id) if catalogue != null else {}):
		var other: int = Grid.SIDES.find(named)
		if other >= 0 and other != side:
			ways.append(Vector3(Grid.OFFSETS[other].x, 0.0, -Grid.OFFSETS[other].y))
	var widest: float = reach + PILE_WIDE if field != null else maxf(half, LANE) + STONE_SIZE.y * 2.0
	var back: float = PILE_BACK
	while back <= maxf(reach, PILE_BACK):
		var across: float = 0.0
		while across <= widest:
			var at: Vector3 = whole * Vector3(hand * across, 0.0, -back)
			var depth: float = field.depth_at(at.x, at.z) if field != null else -1.0
			if field != null and depth < 0.0:
				break
			var flat := Vector3(at.x, 0.0, at.z)
			var barred: bool = ways.any(func(way: Vector3) -> bool: return flat.dot(way) > 0.0 and flat.cross(way).length() < LANE + PILE_LEAST)
			if across > LANE and depth <= STONE_SIZE.y + PILE_TOUCH and not barred:
				spots.append(Vector3(hand * across, back, depth))
			across += PILE_SPOT
		back += PILE_SPOT
	return spots

static func free_spot(spots: PackedVector3Array, radius: float, taken: PackedVector3Array, off: float) -> Vector3:
	var best: Vector3 = Vector3.INF
	var nearest: float = INF
	for spot: Vector3 in spots:
		var from_mouth: float = spot.x * spot.x + spot.y * spot.y
		if from_mouth >= nearest or absf(spot.x) < LANE + radius:
			continue
		if spot.z >= 0.0 and (spot.z < radius * 0.85 or spot.z > radius + off):
			continue
		var clear: bool = true
		for other: Vector3 in taken:
			if Vector2(spot.x - other.x, spot.y - other.y).length() < (radius + other.z) * 0.8:
				clear = false
				break
		if clear:
			best = spot
			nearest = from_mouth
	return best

static func pile_stone(view: MapRoomView, pile: Node3D, mesh: Mesh, at: Vector3, stretch: Vector3, rock: Material,
		rng: RandomNumberGenerator, tones: WallTones = null) -> void:
	var own: AABB = mesh.get_aabb()
	var stone := MeshInstance3D.new()
	stone.name = "DoorPileStone"
	stone.mesh = mesh
	if tones != null:
		var tone: Color = tones.at(tones.shut.affine_inverse() * (pile.transform * at))
		stone.mesh = tinted(mesh, func(_point: Vector3) -> Color: return tone)
	var material: Material = rock if rock != null else view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	stone.material_override = material
	stone.set_meta("opaque_material", material)
	stone.set_meta("made", "rock")
	stone.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(stretch), at) \
			* Transform3D(Basis(), -Vector3(own.get_center().x, own.position.y, own.get_center().z))
	pile.add_child(stone, true)

static func to_view(view: MapRoomView, holder: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			out = (node as Node3D).transform * out
		node = node.get_parent()
	return out

static func lowest_floor(view: MapRoomView, holder: Node3D, turn: Transform3D, half: float) -> float:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null:
		return RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	var whole: Transform3D = to_view(view, holder) * turn
	var lowest: float = INF
	for k: int in range(-2, 3):
		var foot: Vector3 = whole * Vector3(half * k * 0.5, 0.0, 0.0)
		lowest = minf(lowest, field.floor_at(foot.x, foot.z) - foot.y)
	return lowest
