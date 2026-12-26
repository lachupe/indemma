# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const WEST: int = -4
const NORTH: int = 3
const CELLS: int = 8
const PATH_X: float = 3.0
const SECOND_X: float = -4.0
const SECOND_HALF: float = 1.0
const SECOND_HOLD: float = 1.5
const TOLERANCE: float = 0.05
const WATER_EDGE: float = -2.0
const WATER_LEVEL: float = 1.5
const GAP_X: float = -12.0
const CLIFF_X: float = -10.0
const CLIFF_HEIGHT: float = 6.0

var meshes: Dictionary[String, PackedVector3Array] = {}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var settle: CoverSettle = settle_on_path()
	var stood: int = 0
	var rows: int = 0
	var across: PackedStringArray = []
	for i: int in range(11):
		for j: int in range(9):
			var p := Vector2(i - 4.0, j - 4.0)
			rows += 1
			var made: Array = settle.settle_row(trunk_at(p, (i * 9 + j) * 0.7, ValueHash.cell(i, j, 3)))
			if made.is_empty():
				continue
			stood += 1
			for at: Vector2 in ground_points(made):
				if absf(at.x - PATH_X) < CoverSettle.PATH_TRAIL_HALF - TOLERANCE:
					across.append("%s -> %.2f" % [p, at.x])
					break
	check(across.is_empty(), "no lying trunk reaches across the painted path: %d of %d do: %s"
		% [across.size(), stood, ", ".join(across.slice(0, 8))])
	check(stood == rows, "a trunk near a path lies beside it and is not lost: %d of %d stand" % [stood, rows])
	check_walked_line(settle)
	check_water_edge(settle_on_path(true))
	check_water_edge(settle_on_path(true, false, true))
	check_every_piece(settle_on_path(false, true))
	check_narrow_gap(settle_on_path())
	check_steep_point(settle_on_path(false, false, false, true))
	check_second_route(settle_on_path(false, true))
	print("Cover trunk way smoke: %d checks" % checks_run)
	end_test(0)

func check_walked_line(settle: CoverSettle) -> void:
	var from := Vector2(-2.0, 0.0)
	var to := Vector2(-8.0, 0.0)
	var half: float = ActiveArea.WAY_HALF
	settle.way_lines = [CoverSettle.WayLine.new(from, to, half)]
	var across: int = 0
	var stood: int = 0
	for i: int in range(9):
		for j: int in range(7):
			var made: Array = settle.settle_row(trunk_at(Vector2(i - 7.0, j - 3.0), (i * 7 + j) * 0.9, ValueHash.cell(i, j, 5)))
			if made.is_empty():
				continue
			stood += 1
			for at: Vector2 in ground_points(made):
				if Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) < half - TOLERANCE:
					across += 1
					break
	check(across == 0, "no lying trunk reaches across a walked line: %d of %d do" % [across, stood])
	check(stood == 63, "a trunk near a walked line lies beside it: %d of 63 stand" % stood)

func check_water_edge(settle: CoverSettle) -> void:
	var wet: int = 0
	var stood: int = 0
	for i: int in range(7):
		for j: int in range(7):
			var made: Array = settle.settle_row(trunk_at(Vector2(i - 4.0, j - 3.0), (i * 7 + j) * 0.8, ValueHash.cell(i, j, 9)))
			if made.is_empty():
				continue
			stood += 1
			for at: Vector2 in ground_points(made):
				if at.x < WATER_EDGE - TOLERANCE:
					wet += 1
					break
	check(wet == 0, "no lying trunk reaches into the water: %d of %d do" % [wet, stood])
	check(stood == 49, "a trunk near the water lies on the bank: %d of 49 stand" % stood)

func check_second_route(settle: CoverSettle) -> void:
	var across: int = 0
	var stood: int = 0
	for i: int in range(7):
		for j: int in range(7):
			var made: Array = settle.settle_row(trunk_at(Vector2(i * 0.5 - 2.5, j - 3.0), (i * 7 + j) * 0.6, ValueHash.cell(i, j, 11)))
			if made.is_empty():
				continue
			stood += 1
			for at: Vector2 in ground_points(made):
				if absf(at.x - SECOND_X) < SECOND_HALF - TOLERANCE:
					across += 1
					break
	check(across == 0, "no lying trunk reaches a second route its centre cannot see: %d of %d do" % [across, stood])
	check(stood > 0, "a trunk between two routes lies between them")

func check_narrow_gap(settle: CoverSettle) -> void:
	var largest: Array = trunk_at(Vector2(GAP_X, 0.0), 0.0, 1.0)
	var look: Array = CoverSettle.look_row(settle.looks, "fallen_tree", largest[4], 0.0)
	var wide: float = settle.reach_of("fallen_tree", look, float(largest[3]))
	var narrow: float = settle.reach_of("fallen_tree", look, CoverPlan.height_of("fallen_tree", 0.0))
	var room: float = (wide + narrow) * 0.5 + ActiveArea.WAY_HALF
	for k: int in range(10):
		for side: float in [-1.0, 1.0]:
			var x: float = GAP_X + side * (room + k * ActiveArea.WAY_HALF * 2.0)
			settle.way_lines.append(CoverSettle.WayLine.new(Vector2(x, -12.0), Vector2(x, 12.0), ActiveArea.WAY_HALF))
	var stood: int = 0
	for j: int in range(5):
		var made: Array = settle.settle_row(trunk_at(Vector2(GAP_X, j - 2.0), 0.0, 1.0))
		if made.is_empty():
			continue
		stood += 1
		for at: Vector2 in ground_points(made):
			check(absf(at.x - GAP_X) <= room - ActiveArea.WAY_HALF + TOLERANCE, "a trunk in a narrow gap keeps off both ways")
	check(stood == 5, "a trunk too long for the gap lies in it at a smaller size: %d of 5 stand" % stood)

func check_steep_point(settle: CoverSettle) -> void:
	var stood: int = 0
	for j: int in range(5):
		if not settle.settle_row(trunk_at(Vector2(CLIFF_X, j - 2.0), j * 0.9, 0.3)).is_empty():
			stood += 1
	check(stood == 5, "a trunk planned on ground too steep lies beside it: %d of 5 stand" % stood)

func check_every_piece(settle: CoverSettle) -> void:
	var kinds: int = 0
	for piece: String in PiecePlacer.kinds():
		var kind: Dictionary = PiecePlacer.kind_row(piece)
		if str(kind.get("class", "")) != PiecePlacer.COUNT or CoverSettle.look_facts(kind).is_empty():
			continue
		kinds += 1
		var across: int = 0
		var stood: int = 0
		for i: int in range(5):
			for j: int in range(5):
				var row: Array = trunk_at(Vector2(i * 0.6 - 2.5, j - 2.0), (i * 5 + j) * 1.1, 1.0)
				row[0] = piece
				row[3] = CoverPlan.height_of(piece, 1.0)
				var made: Array = settle.settle_row(row)
				if made.is_empty():
					continue
				stood += 1
				for at: Vector2 in ground_points(made):
					if absf(at.x - PATH_X) < CoverSettle.PATH_TRAIL_HALF - TOLERANCE or absf(at.x - SECOND_X) < SECOND_HALF - TOLERANCE:
						across += 1
						break
		check(across == 0, "no %s reaches across a way at its largest: %d of %d do" % [piece, across, stood])
	check(kinds > 0, "the counted pieces are read")

func settle_on_path(flooded: bool = false, second: bool = false, classed: bool = false, cliff: bool = false) -> CoverSettle:
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.west = WEST
	surface.south = NORTH - CELLS + 1
	surface.east = WEST + CELLS - 1
	surface.north = NORTH
	surface.width = CELLS
	surface.height = CELLS
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	surface.fine = Image.create_empty(CELLS * per, CELLS * per, false, Image.FORMAT_RH)
	surface.fine.fill(Color(1.0, 0.0, 0.0))
	if cliff:
		for u: int in range(CELLS * per):
			if ((u + 0.5) / per + WEST - 0.5) * Grid.SIZE > CLIFF_X:
				surface.fine.fill_rect(Rect2i(u, 0, 1, CELLS * per), Color(CLIFF_HEIGHT, 0.0, 0.0))
	BakedFixture.whole_land(surface)
	if classed:
		surface.classes = Image.create_empty(CELLS * 2, CELLS * 2, false, Image.FORMAT_RGBA8)
		surface.classes.fill(Color(0.0, 0.0, 200.0 / 255.0, 1.0))
	surface.loaded = true
	if flooded:
		surface.water_levels = PackedFloat32Array([0.0, WATER_LEVEL])
		var runs := PackedInt32Array()
		for j: int in range(CELLS * per):
			runs.append_array([j, 0, int((WATER_EDGE / Grid.SIZE - WEST + 0.5) * per), 1])
		surface.water_chunks = {Vector2i.ZERO: runs}
	var layout := MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.land = GroundLand.of_surface(surface)
	var painted: Array = [null, Vector2i.ZERO] if flooded else path_images(per, second)
	return CoverSettle.new("cover", layout, {}, surface, painted, Vector3i.ZERO, Vector3.ZERO, false, CoverSettle.look_table(), {})

func path_images(per: int, second: bool = false) -> Array:
	var size: int = CELLS * per
	var paint := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var ways := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var half: float = CoverSettle.PATH_TRAIL_HALF
	for u: int in range(size):
		var x: float = ((u + 0.5) / per + WEST - 0.5) * Grid.SIZE
		var other: bool = second and absf(SECOND_X - x) < SECOND_HOLD
		var away: float = (SECOND_X if other else PATH_X) - x
		var wide: float = SECOND_HALF if other else half
		var share: float = clampf(absf(away) / (CoverSettle.PATH_SPREAD * wide), 0.0, 1.0)
		var held: bool = absf(away) <= 7.0
		for v: int in range(size):
			paint.set_pixel(u, v, Color(0.0, share, 0.5 if share < 1.0 else 0.0, 0.0))
			ways.set_pixel(u, v, Color((CoverSettle.PATH_WAY_CENTRE + away * CoverSettle.PATH_WAY_OFFSET) / 255.0 if held else 1.0,
				CoverSettle.PATH_WAY_CENTRE / 255.0 if held else 1.0, wide * CoverSettle.PATH_WAY_WIDTH / 255.0 if held else 0.0,
				1.0 if held else 0.0))
	return [paint, Vector2i.ZERO, ways]

func trunk_at(p: Vector2, yaw: float, tall: float) -> Array:
	return ["fallen_tree", p, yaw, CoverPlan.height_of("fallen_tree", tall), Color.WHITE, 0.0,
		float(PiecePlacer.CODES[PiecePlacer.COUNT]), 1.0]

func ground_points(made: Array) -> PackedVector2Array:
	var name: String = str(made[CoverSettle.MADE_OF])
	if not meshes.has(name):
		var mesh: Mesh = NatureMeshes.mesh(name, false)
		var all := PackedVector3Array()
		for surface: int in (mesh.get_surface_count() if mesh != null else 0):
			all.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
		check(not all.is_empty(), "the mesh of %s can be read" % name)
		meshes[name] = all
	var out := PackedVector2Array()
	var pose: Transform3D = made[CoverSettle.POSE]
	for v: Vector3 in meshes[name]:
		var at: Vector3 = pose * v
		out.append(Vector2(at.x, at.z))
	return out
