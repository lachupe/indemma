class_name MoundModel
extends RefCounted

const KIND: String = "laid_mound"
const DEFAULT_SHAPE: String = "boulders"
const SECTORS: int = 28
const RINGS: int = 10
const SOFT_FEET: PackedStringArray = ["grave", "great_stone", "relics", "spears"]
const RAGGED: float = 0.14
const BUMP: float = 0.13
const SKIRT_SPREAD: float = 1.15
const SKIRT_DEPTH: float = 0.9
const LIP: float = 0.05
const GOLDEN: float = 2.39996
const CORE_INSET: float = 0.92
const ROCK_PIECE: String = "m1121l_boulder"
const STONE_PIECE: String = "m1121l_rock_angular"
const TUFT_PIECE: String = "m1121_tussock"
const ARMS_PIECE: String = "town_weapon_heap"
const NOTCH_AT: float = 0.42
const NOTCH_WIDE: float = 1.45
const KERB_AT: float = 1.02
const KERB_SIZE: float = 0.66
const CROWN_FULL: float = 0.42
const CROWN_ENDS: float = 0.82
const RELIC_HEAPS: Array[Vector3] = [Vector3(0.08, 0.4, 0.95), Vector3(0.52, 1.5, 0.75), Vector3(0.62, 3.0, 0.85),
	Vector3(0.62, 4.9, 0.75)]
const STONE_TONE := Color(0.52, 0.53, 0.49)
const MOSS_TONE := Color(0.4, 0.47, 0.32)
const WEATHERED_TONE := Color(0.46, 0.44, 0.4)
const FLAG_TONE := Color(0.57, 0.55, 0.51)
const SLAB_TONE := Color(1.18, 1.15, 1.06)
const KERB_TONE := Color(1.45, 1.42, 1.3)
const CORE_TONE := Color(0.22, 0.18, 0.14)
const TURF_TINT := Color(1.0, 1.0, 1.0)
const SOIL_TINT := Color(0.6, 0.47, 0.43)
const DUG_TINT := Color(0.68, 0.46, 0.44)
const DEEP_TINT := Color(0.46, 0.37, 0.34)
const WOOD_TONE := Color(0.36, 0.24, 0.13)
const BRIGHT_IRON := Color(0.68, 0.71, 0.74)
const SPEARS: int = 12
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
	for part: Array in drawn_of(style, build(style)):
		var shape: Mesh = part[0]
		var placed: Transform3D = part[1]
		var material: Material = part[2]
		var drawn := MeshInstance3D.new()
		drawn.mesh = shape
		drawn.transform = placed
		drawn.material_override = material
		found.add_child(drawn)
	return found

static func drawn_of(key: String, parts: Array[Array]) -> Array[Array]:
	var merged: Array[Array] = PropPrefabs.merged_by_look(parts)
	for at: int in range(merged.size()):
		var shape: Mesh = merged[at][0]
		var material: Material = merged[at][2]
		if KitLoad.paths_of(shape).is_empty():
			var kept: String = "mound|%s|%d|%d" % [key, at, material.get_instance_id()]
			merged[at] = [ModelMeshes.of(kept, func() -> Mesh: return shape), merged[at][1], material, merged[at][3]]
	return merged

static func surface(shape: Dictionary, t: float, angle: float) -> Vector3:
	var style: String = str(shape.get("style", ""))
	var out: float = t
	if not style.is_empty():
		out = t * (1.0 - RAGGED * (0.3 * (1.0 + sin(3.0 * angle + style.length())) + 0.2 * (1.0 + sin(5.0 * angle + 2.3 * style.length()))))
	var x: float = float(shape["a"]) * out * sin(angle)
	var z: float = -float(shape["b"]) * out * cos(angle)
	var high: float
	if style in SOFT_FEET:
		var u: float = minf(t / SKIRT_SPREAD, 1.0)
		var uneven: float = sin(x * 2.3 + 1.1) * sin(z * 1.9 - 0.4) * 0.6 + sin(x * 4.1 - z * 3.3) * 0.4
		high = float(shape["rise"]) * pow(1.0 - u * u, 1.2 + float(shape["full"])) + uneven * BUMP * (1.0 - smoothstep(0.7, SKIRT_SPREAD, t))
	else:
		high = float(shape["rise"]) * pow(maxf(1.0 - t * t, 0.0), float(shape["full"]))
	if style == "great_stone" and z > float(shape["b"]) * NOTCH_AT:
		z = lerpf(z, float(shape["b"]) * NOTCH_AT, 1.0 - smoothstep(NOTCH_WIDE - 0.5, NOTCH_WIDE, absf(x)))
	var back: float = float(shape.get("back", -INF))
	if back > -INF and z < 0.0 and absf(x) < 0.95 and high < CAIRN_GAP_HIGH + 0.35:
		z = maxf(z, back)
	return Vector3(x, high - LIP, z)

static func normal(shape: Dictionary, t: float, angle: float) -> Vector3:
	var at: float = clampf(t, 0.04, _edge(shape) - 0.03)
	var out: Vector3 = surface(shape, at + 0.02, angle) - surface(shape, at - 0.02, angle)
	var round_it: Vector3 = surface(shape, at, angle + 0.05) - surface(shape, at, angle - 0.05)
	var found: Vector3 = round_it.cross(out).normalized()
	return found if found.y >= 0.0 else -found

static func dome(shape: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soft: bool = str(shape.get("style", "")) in SOFT_FEET
	var points := PackedVector3Array([surface(shape, 0.0, 0.0)])
	var reaches := PackedFloat32Array([0.0])
	for ring: int in range(1, RINGS + 1):
		var t: float = _edge(shape) * ring / RINGS
		for sector: int in range(SECTORS):
			points.append(surface(shape, t, TAU * sector / SECTORS))
			reaches.append(t)
	for sector: int in range(SECTORS):
		var foot: Vector3 = surface(shape, _edge(shape), TAU * sector / SECTORS)
		var wide: float = 1.0 if soft else SKIRT_SPREAD
		points.append(Vector3(foot.x * wide, -SKIRT_DEPTH, foot.z * wide))
		reaches.append(_edge(shape))
	for index: int in range(points.size()):
		var point: Vector3 = points[index]
		tool.set_color(_tint(shape, point, reaches[index]))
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

static func _edge(shape: Dictionary) -> float:
	return SKIRT_SPREAD if str(shape.get("style", "")) in SOFT_FEET else 1.0

static func _tint(shape: Dictionary, point: Vector3, t: float) -> Color:
	var patchy: float = sin(point.x * 1.7 + 0.6) * sin(point.z * 2.9 + 1.4)
	match str(shape.get("style", "")):
		"boulders", "crude":
			return DEEP_TINT
		"spears":
			return DUG_TINT.lerp(TURF_TINT, smoothstep(0.82, 1.05, t + patchy * 0.08))
		"great_stone":
			var cut: bool = absf(point.x) < NOTCH_WIDE - 0.4 and point.z > float(shape["b"]) * NOTCH_AT - 0.15
			if cut:
				return SOIL_TINT
		"grave":
			if patchy > 0.6 and t > CROWN_ENDS - 0.1 and t < 0.92:
				return SOIL_TINT
		"relics":
			for heap: Vector3 in RELIC_HEAPS:
				var spot: Vector3 = surface(shape, heap.x, heap.y)
				if heap.x > 0.25 and Vector2(point.x - spot.x, point.z - spot.z).length() < heap.z * 0.62:
					return SOIL_TINT
	return Color(TURF_TINT, smoothstep(CROWN_FULL, CROWN_ENDS, t + patchy * 0.08))

static func _random(index: int, salt: int) -> float:
	return fposmod(sin(float(index * 127 + salt * 311)) * 43758.5453, 1.0)

static func build(style: String) -> Array[Array]:
	var shape: Dictionary = shape_of(style)
	var parts: Array[Array] = []
	var stony: bool = str(shape["style"]) in ["boulders", "crude"]
	var core := Transform3D(Basis.from_scale(Vector3.ONE * (CORE_INSET if stony else 1.0)), Vector3.ZERO)
	_part(parts, dome(shape), core, HouseKitCrown.turf_material(true), "Mound")
	match str(shape["style"]):
		"boulders":
			_cover_boulders(parts, shape)
			_fallen(parts, shape, 6, MOSS_TONE)
		"crude":
			_courses(parts, shape, 6, 1.3, Rect2())
			_fallen(parts, shape, 6, WEATHERED_TONE)
		"spears":
			_cover_flags(parts, shape)
			_ring_of_spears(parts, shape)
			_tufts(parts, shape, 12, 0.95, 1.12, 0.95)
		"great_stone":
			_great_stone(parts, shape)
			_tufts(parts, shape, 14, 0.6, 0.86, 0.6)
			_kerb(parts, shape, 18)
		"relics":
			_scatter_relics(parts, shape)
			_kerb(parts, shape, 15)
		_:
			_tufts(parts, shape, 12, 0.55, 0.86, 0.65)
			_kerb(parts, shape, 17)
	return parts

static func tall_cairn(across: float, deep: float) -> Array[Array]:
	var radius: float = minf(across, deep) * 0.46
	var front: float = -radius - 0.1
	var shape: Dictionary = {"a": radius, "b": radius, "rise": radius * 2.0, "full": 1.25, "back": front + 1.75}
	var parts: Array[Array] = []
	_part(parts, dome(shape), Transform3D(Basis.from_scale(Vector3.ONE * CORE_INSET), Vector3.ZERO), _stone(CORE_TONE), "Mound")
	var half: float = maxf(1.15, radius * 0.36)
	var clear := Rect2(-half, -radius - 1.0, half * 2.0, radius * 0.75 + 1.0)
	_courses(parts, shape, 8, radius * 0.46, clear)
	_fallen(parts, shape, 11, WEATHERED_TONE)
	var hollow := ShapeLibrary.make_box(Vector3(CAIRN_GAP + 0.4, CAIRN_GAP_HIGH + 0.1, 1.7))
	_part(parts, hollow, Transform3D(Basis(), Vector3(0.0, CAIRN_GAP_HIGH * 0.5, front + 0.95)),
		OpeningDark.volume(hollow, Vector3.BACK, STONE_TONE), "Doorway")
	for side: float in [-1.0, 1.0]:
		_rock(parts, Vector3(side * 0.96, CAIRN_GAP_HIGH * 0.52, front + 0.62), Vector3.UP.rotated(Vector3.BACK, side * 0.05),
			Vector3(1.15, CAIRN_GAP_HIGH + 0.6, 1.5), side * 0.12, WEATHERED_TONE, "Jamb", STONE_PIECE)
	_rock(parts, Vector3(0.05, CAIRN_GAP_HIGH + 0.3, front + 0.7), Vector3.UP.rotated(Vector3.BACK, 0.05),
		Vector3(CAIRN_GAP + 2.3, 0.85, 1.7), 0.06, WEATHERED_TONE, "Capstone", STONE_PIECE)
	return parts

static func _part(parts: Array[Array], mesh: Mesh, placement: Transform3D, material: Material, label: String) -> void:
	parts.append([mesh, placement, material, label])

static func _stone(tone: Color) -> Material:
	return Palette.shade(null, tone, Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)

static func _rock(parts: Array[Array], at: Vector3, up: Vector3, size: Vector3, spin: float, tone: Color, label: String,
		piece: String = ROCK_PIECE) -> void:
	var found: Mesh = NatureMeshes.mesh(piece, true)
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

static func _set_down(parts: Array[Array], piece: String, foot: Vector3, basis: Basis, label: String) -> void:
	var found: Mesh = NatureMeshes.mesh(piece, true)
	if found == null or found.surface_get_material(0) == null:
		return
	var bounds: AABB = found.get_aabb()
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	_part(parts, found, Transform3D(basis, foot - basis * base), found.surface_get_material(0), label)

static func _tufts(parts: Array[Array], shape: Dictionary, count: int, low: float, high: float, size: float) -> void:
	for i: int in range(count):
		var t: float = lerpf(low, high, _random(i, 5))
		var angle: float = i * GOLDEN
		var at: Vector3 = surface(shape, t, angle)
		if str(shape["style"]) == "great_stone" and at.z > 0.4 and absf(at.x) < NOTCH_WIDE - 0.2:
			continue
		var grown: float = size * (0.7 + _random(i, 6) * 0.65)
		_set_down(parts, TUFT_PIECE, at - Vector3.UP * 0.05, Basis(Vector3.UP, _random(i, 7) * TAU).scaled(Vector3.ONE * grown), "Tuft")

static func _kerb(parts: Array[Array], shape: Dictionary, count: int) -> void:
	for i: int in range(count):
		var angle: float = TAU * (i + (_random(i, 21) - 0.5) * 0.5) / count
		var at: Vector3 = surface(shape, KERB_AT + (_random(i, 22) - 0.5) * 0.1, angle)
		if str(shape["style"]) == "great_stone" and at.z > 0.4 and absf(at.x) < NOTCH_WIDE - 0.2:
			continue
		var grown: float = KERB_SIZE * (0.75 + _random(i, 23) * 0.55)
		_rock(parts, Vector3(at.x, grown * 0.14, at.z), Vector3(_random(i, 24) - 0.5, 2.2, _random(i, 25) - 0.5).normalized(),
			Vector3(grown, grown * 0.65, grown * 0.72), -angle + (_random(i, 26) - 0.5) * 0.9, KERB_TONE, "Kerb")

static func _fallen(parts: Array[Array], shape: Dictionary, count: int, second: Color) -> void:
	for i: int in range(count):
		var angle: float = i * GOLDEN
		var at: Vector3 = surface(shape, 1.0, angle) * (1.0 + _random(i, 11) * 0.1)
		if shape.has("back") and at.z < 0.0 and absf(at.x) < 1.8:
			continue
		var grown: float = 0.35 + _random(i, 12) * 0.5
		_rock(parts, Vector3(at.x, grown * 0.14, at.z), Vector3(_random(i, 13) - 0.5, 1.6, _random(i, 14) - 0.5).normalized(),
			Vector3(grown, grown * 0.55, grown * 0.75), _random(i, 15) * TAU, STONE_TONE if i % 3 != 0 else second, "Stone")

static func _courses(parts: Array[Array], shape: Dictionary, count: int, size: float, clear: Rect2) -> void:
	for course: int in range(count):
		var level: float = cos((course + 0.25) / float(count) * PI * 0.5)
		var stones: int = maxi(4, roundi(TAU * float(shape["a"]) * level / (size * 0.72)))
		for i: int in range(stones):
			var key: int = course * 37 + i
			var angle: float = TAU * (i + 0.5 * (course % 2) + (_random(key, 1) - 0.5) * 0.7) / stones
			var t: float = clampf(level + (_random(key, 2) - 0.5) * 1.1 / count, 0.02, 1.0)
			var at: Vector3 = surface(shape, t, angle)
			if clear.has_point(Vector2(at.x, at.z)) and at.y < CAIRN_GAP_HIGH + 0.5:
				continue
			var grown: float = size * (0.7 + _random(key, 3) * 0.72)
			var up: Vector3 = Vector3.UP.slerp(normal(shape, t, angle), 0.25)
			up = (up + Vector3(_random(key, 4) - 0.5, 0.0, _random(key, 8) - 0.5) * 0.5).normalized()
			_rock(parts, at, up, Vector3(grown, grown * (0.45 + _random(key, 9) * 0.35), grown * 0.8),
				-angle + (_random(key, 10) - 0.5) * 1.3, STONE_TONE if key % 4 != 0 else WEATHERED_TONE, "Stone")
	_rock(parts, surface(shape, 0.0, 0.0), Vector3.UP, Vector3(size, size * 0.7, size * 0.9), 0.4, STONE_TONE, "Stone")

static func _cover_boulders(parts: Array[Array], shape: Dictionary) -> void:
	var count: int = 46
	for i: int in range(count):
		var t: float = sqrt((i + 0.5) / count) * 0.98
		var angle: float = i * GOLDEN
		var size: float = 0.78 + float((i * 11) % 7) * 0.16
		var tone: Color = MOSS_TONE if i % 3 == 0 else STONE_TONE
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, size * (0.55 + float(i % 4) * 0.08), size * 0.8),
			float(i % 9) * 0.7, tone, "Stone")

static func _cover_flags(parts: Array[Array], shape: Dictionary) -> void:
	var count: int = 28
	for i: int in range(count):
		var t: float = sqrt((i + 0.5) / count) * 0.94
		var angle: float = i * GOLDEN
		var size: float = 1.15 + float((i * 5) % 4) * 0.18
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, 0.22, size * 0.78), float(i % 7) * 0.9,
			FLAG_TONE if i % 4 != 0 else WEATHERED_TONE, "Stone")

static func _ring_of_spears(parts: Array[Array], shape: Dictionary) -> void:
	var wood: Material = Palette.shade(null, WOOD_TONE, Palette.SATURATION, 0.0, Palette.DETAIL_TIMBER)
	var iron: Material = MaterialLibrary.standard(BRIGHT_IRON, 0.32, 0, 0.75)
	var shaft: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.045, 1.0, 5, 0)
	var splinter: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.0, 0.18, 5, 0)
	var blade: Mesh = MaterialLibrary.shapes().cylinder(0.1, 0.0, 0.5, 4, 0)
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
	var face: float = float(shape["b"]) * NOTCH_AT
	_rock(parts, Vector3(0.0, 1.27, face + 0.1), Vector3.UP.rotated(Vector3.RIGHT, -0.04), Vector3(1.75, 2.75, 0.55), 0.0,
		SLAB_TONE, "GreatStone", STONE_PIECE)
	for side: float in [-1.0, 1.0]:
		_rock(parts, Vector3(side * 1.02, 0.3, face + 0.1), Vector3.UP.rotated(Vector3.BACK, side * 0.12),
			Vector3(0.45, 0.65 + side * 0.08, 0.55), side * 0.5, SLAB_TONE, "Stone", STONE_PIECE)
	for i: int in range(3):
		var grown: float = 0.34 + _random(i, 17) * 0.18
		_rock(parts, Vector3((i - 1) * 0.85 + 0.15, grown * 0.2, face + 0.6 + _random(i, 16) * 0.35), Vector3.UP,
			Vector3(grown, grown * 0.55, grown * 0.8), i * 2.1, SLAB_TONE, "Stone", STONE_PIECE)

static func _scatter_relics(parts: Array[Array], shape: Dictionary) -> void:
	for i: int in range(RELIC_HEAPS.size()):
		var heap: Vector3 = RELIC_HEAPS[i]
		var up: Vector3 = normal(shape, heap.x, heap.y)
		var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 2.3)
		_set_down(parts, ARMS_PIECE, surface(shape, heap.x, heap.y) - up * heap.z * 0.3, basis * Basis.from_scale(Vector3.ONE * heap.z), "Relic")
