class_name MoundModel
extends RefCounted

const KIND: String = "laid_mound"
const DEFAULT_SHAPE: String = "boulders"
const SECTORS: int = 40
const RINGS: int = 9
const SKIRT_SPREAD: float = 1.15
const SKIRT_DEPTH: float = 0.9
const LIP: float = 0.05
const GOLDEN: float = 2.39996
const ROCK_PIECE: String = "rock_small_a"
const STONE_PIECE: String = "menhir"
const STONE_TONE := Color(0.52, 0.53, 0.49)
const MOSS_TONE := Color(0.4, 0.47, 0.32)
const WEATHERED_TONE := Color(0.46, 0.44, 0.4)
const FLAG_TONE := Color(0.57, 0.55, 0.51)
const WOOD_TONE := Color(0.36, 0.24, 0.13)
const RUST_TONE := Color(0.42, 0.24, 0.14)
const BRIGHT_IRON := Color(0.68, 0.71, 0.74)
const SPEARS: int = 12
const RELICS: int = 21
const CAIRN_GAP: float = 0.8
const CAIRN_GAP_HIGH: float = 1.9

static func shapes_table() -> Dictionary:
	return PropNames.kind_rows().get(KIND, {}).get("shapes", {})

static func shape_of(style: String) -> Dictionary:
	var table: Dictionary = shapes_table()
	var row: Dictionary = table.get(style, table.get(DEFAULT_SHAPE, {}))
	return {"style": style if table.has(style) else DEFAULT_SHAPE, "a": float(row.get("a", 2.6)), "b": float(row.get("b", 2.6)),
		"rise": float(row.get("rise", 1.8)), "full": float(row.get("full", 1.0))}

static func rise_of(style: String) -> float:
	return float(shape_of(style)["rise"])

static func stand(style: String) -> Node3D:
	var found := Node3D.new()
	found.name = "Mound"
	for part: Array in PropPrefabs.merged_by_look(build(style)):
		var shape: Mesh = part[0]
		var placed: Transform3D = part[1]
		var material: Material = part[2]
		var drawn := MeshInstance3D.new()
		drawn.mesh = shape
		drawn.transform = placed
		drawn.material_override = material
		found.add_child(drawn)
	return found

static func surface(shape: Dictionary, t: float, angle: float) -> Vector3:
	var high: float = float(shape["rise"]) * pow(maxf(1.0 - t * t, 0.0), float(shape["full"])) - LIP
	return Vector3(float(shape["a"]) * t * sin(angle), high, -float(shape["b"]) * t * cos(angle))

static func normal(shape: Dictionary, t: float, angle: float) -> Vector3:
	var at: float = clampf(t, 0.04, 0.97)
	var out: Vector3 = surface(shape, at + 0.02, angle) - surface(shape, at - 0.02, angle)
	var round_it: Vector3 = surface(shape, at, angle + 0.05) - surface(shape, at, angle - 0.05)
	var found: Vector3 = round_it.cross(out).normalized()
	return found if found.y >= 0.0 else -found

static func dome(shape: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array([surface(shape, 0.0, 0.0)])
	for ring: int in range(1, RINGS + 1):
		for sector: int in range(SECTORS):
			points.append(surface(shape, float(ring) / RINGS, TAU * sector / SECTORS))
	for sector: int in range(SECTORS):
		var angle: float = TAU * sector / SECTORS
		points.append(Vector3(float(shape["a"]) * SKIRT_SPREAD * sin(angle), -SKIRT_DEPTH,
			-float(shape["b"]) * SKIRT_SPREAD * cos(angle)))
	for point: Vector3 in points:
		tool.set_uv(Vector2(point.x, point.z))
		tool.add_vertex(point)
	for sector: int in range(SECTORS):
		var next: int = (sector + 1) % SECTORS
		for index: int in [0, 1 + sector, 1 + next]:
			tool.add_index(index)
		for ring: int in range(RINGS):
			var inner: int = 1 + ring * SECTORS
			var outer: int = inner + SECTORS
			for index: int in [inner + sector, outer + sector, outer + next, inner + sector, outer + next, inner + next]:
				tool.add_index(index)
	tool.generate_normals()
	return GpuReadback.made(tool)

static func build(style: String) -> Array[Array]:
	var shape: Dictionary = shape_of(style)
	var parts: Array[Array] = []
	match str(shape["style"]):
		"boulders":
			_part(parts, dome(shape), Transform3D.IDENTITY, _stone(WEATHERED_TONE), "Mound")
			_cover_boulders(parts, shape)
		"crude":
			_part(parts, dome(shape), Transform3D.IDENTITY, _stone(STONE_TONE), "Mound")
			_courses(parts, shape, 9, 0.85, Rect2())
		"spears":
			_part(parts, dome(shape), Transform3D.IDENTITY, _turf("HILLS"), "Mound")
			_cover_flags(parts, shape)
			_ring_of_spears(parts, shape)
		"great_stone":
			_part(parts, dome(shape), Transform3D.IDENTITY, _turf("FIELD"), "Mound")
			_great_stone(parts, shape)
		"relics":
			_part(parts, dome(shape), Transform3D.IDENTITY, _turf("FIELD"), "Mound")
			_scatter_relics(parts, shape)
		_:
			_part(parts, dome(shape), Transform3D.IDENTITY, _turf("FIELD"), "Mound")
	return parts

static func tall_cairn(across: float, deep: float) -> Array[Array]:
	var radius: float = minf(across, deep) * 0.46
	var shape: Dictionary = {"a": radius, "b": radius, "rise": radius * 2.0, "full": 1.25}
	var parts: Array[Array] = []
	_part(parts, dome(shape), Transform3D.IDENTITY, _stone(STONE_TONE), "Mound")
	var clear := Rect2(-CAIRN_GAP * 0.5 - 1.1, -radius - 1.0, CAIRN_GAP + 2.2, radius * 0.75 + 1.0)
	_courses(parts, shape, 13, 0.95, clear)
	var front: float = -radius - 0.1
	var hollow := ShapeLibrary.make_box(Vector3(CAIRN_GAP, CAIRN_GAP_HIGH, 1.6))
	_part(parts, hollow, Transform3D(Basis(), Vector3(0.0, CAIRN_GAP_HIGH * 0.5, front + 0.8)),
		OpeningDark.volume(hollow, Vector3.BACK, STONE_TONE), "Doorway")
	for side: float in [-1.0, 1.0]:
		var jamb := ShapeLibrary.make_box(Vector3(0.95, CAIRN_GAP_HIGH + 0.4, 1.7))
		_part(parts, jamb, Transform3D(Basis(Vector3.UP, side * 0.07) * Basis(Vector3.FORWARD, side * 0.03),
			Vector3(side * (CAIRN_GAP + 0.95) * 0.5, (CAIRN_GAP_HIGH + 0.4) * 0.5 - 0.15, front + 0.65)), _stone(WEATHERED_TONE), "Jamb")
	var lintel := ShapeLibrary.make_box(Vector3(CAIRN_GAP + 2.0, 0.55, 1.7))
	_part(parts, lintel, Transform3D(Basis(Vector3.FORWARD, 0.04), Vector3(0.0, CAIRN_GAP_HIGH + 0.45, front + 0.75)),
		_stone(FLAG_TONE), "Capstone")
	return parts

static func _part(parts: Array[Array], mesh: Mesh, placement: Transform3D, material: Material, label: String) -> void:
	parts.append([mesh, placement, material, label])

static func _stone(tone: Color) -> Material:
	return Palette.shade(null, tone, Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)

static func _turf(terrain: String) -> Material:
	return RoomAttach.ground_material(null, {"ground_color": Color(Vocab.ground_colour(terrain)), "terrain_type": 0})

static func _rock(parts: Array[Array], at: Vector3, up: Vector3, size: Vector3, spin: float, tone: Color, label: String) -> void:
	var found: Mesh = NatureMeshes.mesh(ROCK_PIECE, true)
	var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, spin)
	if found == null:
		var block := ShapeLibrary.make_box(size)
		_part(parts, block, Transform3D(basis, at), _stone(tone), label)
		return
	var bounds: AABB = found.get_aabb()
	var placed: Basis = basis * Basis.from_scale(Vector3(size.x / bounds.size.x, size.y / bounds.size.y, size.z / bounds.size.z))
	var material: Material = Palette.shade(found.surface_get_material(0) as StandardMaterial3D, tone, Palette.SATURATION, 0.0,
		Palette.DETAIL_ROCK)
	_part(parts, found, Transform3D(placed, at - placed * bounds.get_center()), material, label)

static func _courses(parts: Array[Array], shape: Dictionary, count: int, size: float, clear: Rect2) -> void:
	for course: int in range(count):
		var t: float = 1.0 - (course + 0.25) / float(count)
		var ring: float = float(shape["a"]) * t
		var stones: int = maxi(4, roundi(TAU * ring / (size * 0.72)))
		for i: int in range(stones):
			var angle: float = TAU * (i + 0.5 * (course % 2)) / stones
			var at: Vector3 = surface(shape, t, angle)
			if clear.has_point(Vector2(at.x, at.z)) and at.y < CAIRN_GAP_HIGH + 0.8:
				continue
			var grown: float = size * (0.85 + float((i * 7 + course * 3) % 5) * 0.08)
			_rock(parts, at, Vector3.UP.slerp(normal(shape, t, angle), 0.25), Vector3(grown, grown * 0.55, grown * 0.8),
				-angle, STONE_TONE if (i + course) % 4 != 0 else WEATHERED_TONE, "Stone")
	_rock(parts, surface(shape, 0.0, 0.0), Vector3.UP, Vector3(size, size * 0.7, size * 0.9), 0.4, STONE_TONE, "Stone")

static func _cover_boulders(parts: Array[Array], shape: Dictionary) -> void:
	var count: int = 74
	for i: int in range(count):
		var t: float = sqrt((i + 0.5) / count) * 0.98
		var angle: float = i * GOLDEN
		var size: float = 0.6 + float((i * 11) % 7) * 0.13
		var tone: Color = MOSS_TONE if i % 3 == 0 else (STONE_TONE if i % 3 == 1 else WEATHERED_TONE)
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, size * (0.55 + float(i % 4) * 0.08), size * 0.8),
			float(i % 9) * 0.7, tone, "Stone")

static func _cover_flags(parts: Array[Array], shape: Dictionary) -> void:
	var count: int = 46
	for i: int in range(count):
		var t: float = sqrt((i + 0.5) / count) * 0.94
		var angle: float = i * GOLDEN
		var size: float = 0.9 + float((i * 5) % 4) * 0.14
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, 0.22, size * 0.78), float(i % 7) * 0.9,
			FLAG_TONE if i % 4 != 0 else WEATHERED_TONE, "Stone")

static func _ring_of_spears(parts: Array[Array], shape: Dictionary) -> void:
	var wood: Material = Palette.shade(null, WOOD_TONE, Palette.SATURATION, 0.0, Palette.DETAIL_TIMBER)
	var iron: Material = MaterialLibrary.standard(BRIGHT_IRON, 0.32, 0, 0.75)
	var shaft: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.045, 1.0, 8)
	var splinter: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.0, 0.18, 5)
	var blade: Mesh = MaterialLibrary.shapes().cylinder(0.1, 0.0, 0.5, 4)
	for i: int in range(SPEARS):
		var angle: float = TAU * i / SPEARS
		var foot: Vector3 = surface(shape, 0.55, angle) - Vector3.UP * 0.2
		var lean := Basis(Vector3(cos(angle), 0.0, sin(angle)), -0.14 - float(i % 3) * 0.05)
		var long: float = 1.15 + float((i * 5) % 4) * 0.14
		_part(parts, shaft, Transform3D(lean * Basis.from_scale(Vector3(1.0, long, 1.0)), foot + lean.y * long * 0.5), wood, "SpearShaft")
		_part(parts, splinter, Transform3D(lean, foot + lean.y * (long + 0.08)), wood, "SpearBreak")
		var lies: float = angle + 0.16
		var up: Vector3 = normal(shape, 0.72, lies)
		var along: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.98 else Vector3.RIGHT).normalized()
		var flat := Basis(along.cross(up).normalized(), along, up)
		var at: Vector3 = surface(shape, 0.72, lies) + up * 0.14
		_part(parts, shaft, Transform3D(flat * Basis.from_scale(Vector3(1.0, 0.4, 1.0)), at), wood, "SpearShaft")
		_part(parts, blade, Transform3D(flat * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), at + along * 0.45), iron, "SpearHead")

static func _great_stone(parts: Array[Array], shape: Dictionary) -> void:
	var found: Mesh = NatureMeshes.mesh(STONE_PIECE)
	var size := Vector3(2.1, 2.15, 0.6)
	var foot := Vector3(0.0, -0.15, float(shape["b"]) * 0.82)
	var lean := Basis(Vector3.RIGHT, -0.16)
	if found == null:
		var slab := ShapeLibrary.make_box(size)
		_part(parts, slab, Transform3D(lean, foot + lean.y * size.y * 0.5), _stone(STONE_TONE), "GreatStone")
		return
	var bounds: AABB = found.get_aabb()
	var placed: Basis = lean * Basis.from_scale(Vector3(size.x / bounds.size.x, size.y / bounds.size.y, size.z / bounds.size.z))
	var material: Material = Palette.shade(found.surface_get_material(0) as StandardMaterial3D, STONE_TONE, Palette.SATURATION, 0.0,
		Palette.DETAIL_ROCK)
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	_part(parts, found, Transform3D(placed, foot - placed * base), material, "GreatStone")

static func _scatter_relics(parts: Array[Array], shape: Dictionary) -> void:
	var rust: Material = _stone(RUST_TONE)
	var library: ShapeLibrary = MaterialLibrary.shapes()
	var helm: Mesh = library.sphere(0.21, 0.34, 12, 6)
	var blade: Mesh = ShapeLibrary.make_box(Vector3(0.9, 0.05, 0.09))
	var guard: Mesh = ShapeLibrary.make_box(Vector3(0.06, 0.06, 0.3))
	for i: int in range(RELICS):
		var t: float = sqrt((i + 0.7) / RELICS) * 0.9
		var angle: float = i * GOLDEN
		var up: Vector3 = normal(shape, t, angle)
		var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 1.3)
		var at: Vector3 = surface(shape, t, angle) + up * 0.03
		if i % 2 == 0:
			_part(parts, helm, Transform3D(basis, at + up * 0.04), rust, "Helm")
		else:
			_part(parts, blade, Transform3D(basis, at), rust, "Blade")
			_part(parts, guard, Transform3D(basis, at - basis.x * 0.3), rust, "Blade")
