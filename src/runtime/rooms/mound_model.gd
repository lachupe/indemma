class_name MoundModel
extends RefCounted
const LapSpy_mound_model = preload("res://tools/lap_spy.gd")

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
	LapSpy_mound_model.lap("mound_model:46")
	return PropNames.kind_rows().get(KIND, {}).get("shapes", {})

static func shape_of(style: String) -> Dictionary:
	LapSpy_mound_model.lap("mound_model:49")
	var table: Dictionary = shapes_table()
	LapSpy_mound_model.lap("mound_model:50")
	var row: Dictionary = table.get(style, table.get(DEFAULT_SHAPE, {}))
	LapSpy_mound_model.lap("mound_model:51")
	return {"style": style if table.has(style) else DEFAULT_SHAPE, "a": float(row.get("a", 2.6)), "b": float(row.get("b", 2.6)),
		"rise": float(row.get("rise", 1.8)), "full": float(row.get("full", 1.0))}

static func rise_of(style: String) -> float:
	LapSpy_mound_model.lap("mound_model:55")
	return float(shape_of(style)["rise"])

static func stand(style: String) -> Node3D:
	LapSpy_mound_model.lap("mound_model:58")
	var found := Node3D.new()
	LapSpy_mound_model.lap("mound_model:59")
	found.name = "Mound"
	LapSpy_mound_model.lap("mound_model:60")
	for part: Array in drawn_of(style, build(style)):
		LapSpy_mound_model.lap("mound_model:61")
		var shape: Mesh = part[0]
		LapSpy_mound_model.lap("mound_model:62")
		var placed: Transform3D = part[1]
		LapSpy_mound_model.lap("mound_model:63")
		var material: Material = part[2]
		LapSpy_mound_model.lap("mound_model:64")
		var drawn := MeshInstance3D.new()
		LapSpy_mound_model.lap("mound_model:65")
		drawn.mesh = shape
		LapSpy_mound_model.lap("mound_model:66")
		drawn.transform = placed
		LapSpy_mound_model.lap("mound_model:67")
		drawn.material_override = material
		LapSpy_mound_model.lap("mound_model:68")
		found.add_child(drawn)
	LapSpy_mound_model.lap("mound_model:69")
	return found

static func drawn_of(key: String, parts: Array[Array]) -> Array[Array]:
	LapSpy_mound_model.lap("mound_model:72")
	var merged: Array[Array] = PropPrefabs.merged_by_look(parts)
	LapSpy_mound_model.lap("mound_model:73")
	for at: int in range(merged.size()):
		LapSpy_mound_model.lap("mound_model:74")
		var shape: Mesh = merged[at][0]
		LapSpy_mound_model.lap("mound_model:75")
		var material: Material = merged[at][2]
		LapSpy_mound_model.lap("mound_model:76")
		if KitLoad.paths_of(shape).is_empty():
			LapSpy_mound_model.lap("mound_model:77")
			var kept: String = "mound|%s|%d|%d" % [key, at, material.get_instance_id()]
			LapSpy_mound_model.lap("mound_model:78")
			merged[at] = [ModelMeshes.of(kept, func() -> Mesh: return shape), merged[at][1], material, merged[at][3]]
	LapSpy_mound_model.lap("mound_model:79")
	return merged

static func surface(shape: Dictionary, t: float, angle: float) -> Vector3:
	LapSpy_mound_model.lap("mound_model:82")
	var style: String = str(shape.get("style", ""))
	LapSpy_mound_model.lap("mound_model:83")
	var out: float = t
	LapSpy_mound_model.lap("mound_model:84")
	if not style.is_empty():
		LapSpy_mound_model.lap("mound_model:85")
		out = t * (1.0 - RAGGED * (0.3 * (1.0 + sin(3.0 * angle + style.length())) + 0.2 * (1.0 + sin(5.0 * angle + 2.3 * style.length()))))
	LapSpy_mound_model.lap("mound_model:86")
	var x: float = float(shape["a"]) * out * sin(angle)
	LapSpy_mound_model.lap("mound_model:87")
	var z: float = -float(shape["b"]) * out * cos(angle)
	LapSpy_mound_model.lap("mound_model:88")
	var high: float
	LapSpy_mound_model.lap("mound_model:89")
	if style in SOFT_FEET:
		LapSpy_mound_model.lap("mound_model:90")
		var u: float = minf(t / SKIRT_SPREAD, 1.0)
		LapSpy_mound_model.lap("mound_model:91")
		var uneven: float = sin(x * 2.3 + 1.1) * sin(z * 1.9 - 0.4) * 0.6 + sin(x * 4.1 - z * 3.3) * 0.4
		LapSpy_mound_model.lap("mound_model:92")
		high = float(shape["rise"]) * pow(1.0 - u * u, 1.2 + float(shape["full"])) + uneven * BUMP * (1.0 - smoothstep(0.7, SKIRT_SPREAD, t))
	else:
		LapSpy_mound_model.lap("mound_model:94")
		high = float(shape["rise"]) * pow(maxf(1.0 - t * t, 0.0), float(shape["full"]))
	LapSpy_mound_model.lap("mound_model:95")
	if style == "great_stone" and z > float(shape["b"]) * NOTCH_AT:
		LapSpy_mound_model.lap("mound_model:96")
		z = lerpf(z, float(shape["b"]) * NOTCH_AT, 1.0 - smoothstep(NOTCH_WIDE - 0.5, NOTCH_WIDE, absf(x)))
	LapSpy_mound_model.lap("mound_model:97")
	var back: float = float(shape.get("back", -INF))
	LapSpy_mound_model.lap("mound_model:98")
	if back > -INF and z < 0.0 and absf(x) < 0.95 and high < CAIRN_GAP_HIGH + 0.35:
		LapSpy_mound_model.lap("mound_model:99")
		z = maxf(z, back)
	LapSpy_mound_model.lap("mound_model:100")
	return Vector3(x, high - LIP, z)

static func normal(shape: Dictionary, t: float, angle: float) -> Vector3:
	LapSpy_mound_model.lap("mound_model:103")
	var at: float = clampf(t, 0.04, _edge(shape) - 0.03)
	LapSpy_mound_model.lap("mound_model:104")
	var out: Vector3 = surface(shape, at + 0.02, angle) - surface(shape, at - 0.02, angle)
	LapSpy_mound_model.lap("mound_model:105")
	var round_it: Vector3 = surface(shape, at, angle + 0.05) - surface(shape, at, angle - 0.05)
	LapSpy_mound_model.lap("mound_model:106")
	var found: Vector3 = round_it.cross(out).normalized()
	LapSpy_mound_model.lap("mound_model:107")
	return found if found.y >= 0.0 else -found

static func dome(shape: Dictionary) -> ArrayMesh:
	LapSpy_mound_model.lap("mound_model:110")
	var tool := SurfaceTool.new()
	LapSpy_mound_model.lap("mound_model:111")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_mound_model.lap("mound_model:112")
	var soft: bool = str(shape.get("style", "")) in SOFT_FEET
	LapSpy_mound_model.lap("mound_model:113")
	var points := PackedVector3Array([surface(shape, 0.0, 0.0)])
	LapSpy_mound_model.lap("mound_model:114")
	var reaches := PackedFloat32Array([0.0])
	LapSpy_mound_model.lap("mound_model:115")
	for ring: int in range(1, RINGS + 1):
		LapSpy_mound_model.lap("mound_model:116")
		var t: float = _edge(shape) * ring / RINGS
		LapSpy_mound_model.lap("mound_model:117")
		for sector: int in range(SECTORS):
			LapSpy_mound_model.lap("mound_model:118")
			points.append(surface(shape, t, TAU * sector / SECTORS))
			LapSpy_mound_model.lap("mound_model:119")
			reaches.append(t)
	LapSpy_mound_model.lap("mound_model:120")
	for sector: int in range(SECTORS):
		LapSpy_mound_model.lap("mound_model:121")
		var foot: Vector3 = surface(shape, _edge(shape), TAU * sector / SECTORS)
		LapSpy_mound_model.lap("mound_model:122")
		var wide: float = 1.0 if soft else SKIRT_SPREAD
		LapSpy_mound_model.lap("mound_model:123")
		points.append(Vector3(foot.x * wide, -SKIRT_DEPTH, foot.z * wide))
		LapSpy_mound_model.lap("mound_model:124")
		reaches.append(_edge(shape))
	LapSpy_mound_model.lap("mound_model:125")
	for index: int in range(points.size()):
		LapSpy_mound_model.lap("mound_model:126")
		var point: Vector3 = points[index]
		LapSpy_mound_model.lap("mound_model:127")
		tool.set_color(_tint(shape, point, reaches[index]))
		LapSpy_mound_model.lap("mound_model:128")
		tool.set_uv(Vector2(point.x, point.z))
		LapSpy_mound_model.lap("mound_model:129")
		tool.add_vertex(point)
	LapSpy_mound_model.lap("mound_model:130")
	for sector: int in range(SECTORS):
		LapSpy_mound_model.lap("mound_model:131")
		var next: int = (sector + 1) % SECTORS
		LapSpy_mound_model.lap("mound_model:132")
		for index: int in [0, 1 + sector, 1 + next]:
			LapSpy_mound_model.lap("mound_model:133")
			tool.add_index(index)
		LapSpy_mound_model.lap("mound_model:134")
		for ring: int in range(RINGS):
			LapSpy_mound_model.lap("mound_model:135")
			var inner: int = 1 + ring * SECTORS
			LapSpy_mound_model.lap("mound_model:136")
			var outer: int = inner + SECTORS
			LapSpy_mound_model.lap("mound_model:137")
			for index: int in [inner + sector, outer + sector, outer + next, inner + sector, outer + next, inner + next]:
				LapSpy_mound_model.lap("mound_model:138")
				tool.add_index(index)
	LapSpy_mound_model.lap("mound_model:139")
	tool.generate_normals()
	LapSpy_mound_model.lap("mound_model:140")
	return GpuReadback.made(tool)

static func _edge(shape: Dictionary) -> float:
	LapSpy_mound_model.lap("mound_model:143")
	return SKIRT_SPREAD if str(shape.get("style", "")) in SOFT_FEET else 1.0

static func _tint(shape: Dictionary, point: Vector3, t: float) -> Color:
	LapSpy_mound_model.lap("mound_model:146")
	var patchy: float = sin(point.x * 1.7 + 0.6) * sin(point.z * 2.9 + 1.4)
	LapSpy_mound_model.lap("mound_model:147")
	match str(shape.get("style", "")):
		"boulders", "crude":
			LapSpy_mound_model.lap("mound_model:149")
			return DEEP_TINT
		"spears":
			LapSpy_mound_model.lap("mound_model:151")
			return DUG_TINT.lerp(TURF_TINT, smoothstep(0.82, 1.05, t + patchy * 0.08))
		"great_stone":
			LapSpy_mound_model.lap("mound_model:153")
			var cut: bool = absf(point.x) < NOTCH_WIDE - 0.4 and point.z > float(shape["b"]) * NOTCH_AT - 0.15
			LapSpy_mound_model.lap("mound_model:154")
			if cut:
				LapSpy_mound_model.lap("mound_model:155")
				return SOIL_TINT
		"grave":
			LapSpy_mound_model.lap("mound_model:157")
			if patchy > 0.6 and t > CROWN_ENDS - 0.1 and t < 0.92:
				LapSpy_mound_model.lap("mound_model:158")
				return SOIL_TINT
		"relics":
			LapSpy_mound_model.lap("mound_model:160")
			for heap: Vector3 in RELIC_HEAPS:
				LapSpy_mound_model.lap("mound_model:161")
				var spot: Vector3 = surface(shape, heap.x, heap.y)
				LapSpy_mound_model.lap("mound_model:162")
				if heap.x > 0.25 and Vector2(point.x - spot.x, point.z - spot.z).length() < heap.z * 0.62:
					LapSpy_mound_model.lap("mound_model:163")
					return SOIL_TINT
	LapSpy_mound_model.lap("mound_model:164")
	return Color(TURF_TINT, smoothstep(CROWN_FULL, CROWN_ENDS, t + patchy * 0.08))

static func _random(index: int, salt: int) -> float:
	LapSpy_mound_model.lap("mound_model:167")
	return fposmod(sin(float(index * 127 + salt * 311)) * 43758.5453, 1.0)

static func build(style: String) -> Array[Array]:
	LapSpy_mound_model.lap("mound_model:170")
	var shape: Dictionary = shape_of(style)
	LapSpy_mound_model.lap("mound_model:171")
	var parts: Array[Array] = []
	LapSpy_mound_model.lap("mound_model:172")
	var stony: bool = str(shape["style"]) in ["boulders", "crude"]
	LapSpy_mound_model.lap("mound_model:173")
	var core := Transform3D(Basis.from_scale(Vector3.ONE * (CORE_INSET if stony else 1.0)), Vector3.ZERO)
	LapSpy_mound_model.lap("mound_model:174")
	_part(parts, dome(shape), core, HouseKitCrown.turf_material(true), "Mound")
	LapSpy_mound_model.lap("mound_model:175")
	match str(shape["style"]):
		"boulders":
			LapSpy_mound_model.lap("mound_model:177")
			_cover_boulders(parts, shape)
			LapSpy_mound_model.lap("mound_model:178")
			_fallen(parts, shape, 6, MOSS_TONE)
		"crude":
			LapSpy_mound_model.lap("mound_model:180")
			_courses(parts, shape, 6, 1.3, Rect2())
			LapSpy_mound_model.lap("mound_model:181")
			_fallen(parts, shape, 6, WEATHERED_TONE)
		"spears":
			LapSpy_mound_model.lap("mound_model:183")
			_cover_flags(parts, shape)
			LapSpy_mound_model.lap("mound_model:184")
			_ring_of_spears(parts, shape)
			LapSpy_mound_model.lap("mound_model:185")
			_tufts(parts, shape, 12, 0.95, 1.12, 0.95)
		"great_stone":
			LapSpy_mound_model.lap("mound_model:187")
			_great_stone(parts, shape)
			LapSpy_mound_model.lap("mound_model:188")
			_tufts(parts, shape, 14, 0.6, 0.86, 0.6)
			LapSpy_mound_model.lap("mound_model:189")
			_kerb(parts, shape, 18)
		"relics":
			LapSpy_mound_model.lap("mound_model:191")
			_scatter_relics(parts, shape)
			LapSpy_mound_model.lap("mound_model:192")
			_kerb(parts, shape, 15)
		_:
			LapSpy_mound_model.lap("mound_model:194")
			_tufts(parts, shape, 12, 0.55, 0.86, 0.65)
			LapSpy_mound_model.lap("mound_model:195")
			_kerb(parts, shape, 17)
	LapSpy_mound_model.lap("mound_model:196")
	return parts

static func tall_cairn(across: float, deep: float) -> Array[Array]:
	LapSpy_mound_model.lap("mound_model:199")
	var radius: float = minf(across, deep) * 0.46
	LapSpy_mound_model.lap("mound_model:200")
	var front: float = -radius - 0.1
	LapSpy_mound_model.lap("mound_model:201")
	var shape: Dictionary = {"a": radius, "b": radius, "rise": radius * 2.0, "full": 1.25, "back": front + 1.75}
	LapSpy_mound_model.lap("mound_model:202")
	var parts: Array[Array] = []
	LapSpy_mound_model.lap("mound_model:203")
	_part(parts, dome(shape), Transform3D(Basis.from_scale(Vector3.ONE * CORE_INSET), Vector3.ZERO), _stone(CORE_TONE), "Mound")
	LapSpy_mound_model.lap("mound_model:204")
	var half: float = maxf(1.15, radius * 0.36)
	LapSpy_mound_model.lap("mound_model:205")
	var clear := Rect2(-half, -radius - 1.0, half * 2.0, radius * 0.75 + 1.0)
	LapSpy_mound_model.lap("mound_model:206")
	_courses(parts, shape, 8, radius * 0.46, clear)
	LapSpy_mound_model.lap("mound_model:207")
	_fallen(parts, shape, 11, WEATHERED_TONE)
	LapSpy_mound_model.lap("mound_model:208")
	var hollow := ShapeLibrary.make_box(Vector3(CAIRN_GAP + 0.4, CAIRN_GAP_HIGH + 0.1, 1.7))
	LapSpy_mound_model.lap("mound_model:209")
	_part(parts, hollow, Transform3D(Basis(), Vector3(0.0, CAIRN_GAP_HIGH * 0.5, front + 0.95)),
		OpeningDark.volume(hollow, Vector3.BACK, STONE_TONE), "Doorway")
	LapSpy_mound_model.lap("mound_model:211")
	for side: float in [-1.0, 1.0]:
		LapSpy_mound_model.lap("mound_model:212")
		_rock(parts, Vector3(side * 0.96, CAIRN_GAP_HIGH * 0.52, front + 0.62), Vector3.UP.rotated(Vector3.BACK, side * 0.05),
			Vector3(1.15, CAIRN_GAP_HIGH + 0.6, 1.5), side * 0.12, WEATHERED_TONE, "Jamb", STONE_PIECE)
	LapSpy_mound_model.lap("mound_model:214")
	_rock(parts, Vector3(0.05, CAIRN_GAP_HIGH + 0.3, front + 0.7), Vector3.UP.rotated(Vector3.BACK, 0.05),
		Vector3(CAIRN_GAP + 2.3, 0.85, 1.7), 0.06, WEATHERED_TONE, "Capstone", STONE_PIECE)
	LapSpy_mound_model.lap("mound_model:216")
	return parts

static func _part(parts: Array[Array], mesh: Mesh, placement: Transform3D, material: Material, label: String) -> void:
	LapSpy_mound_model.lap("mound_model:219")
	parts.append([mesh, placement, material, label])

static func _stone(tone: Color) -> Material:
	LapSpy_mound_model.lap("mound_model:222")
	return Palette.shade(null, tone, Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)

static func _rock(parts: Array[Array], at: Vector3, up: Vector3, size: Vector3, spin: float, tone: Color, label: String,
		piece: String = ROCK_PIECE) -> void:
	LapSpy_mound_model.lap("mound_model:226")
	var found: Mesh = NatureMeshes.mesh(piece, true)
	LapSpy_mound_model.lap("mound_model:227")
	var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, spin)
	LapSpy_mound_model.lap("mound_model:228")
	if found == null:
		LapSpy_mound_model.lap("mound_model:229")
		var block := ShapeLibrary.make_box(size)
		LapSpy_mound_model.lap("mound_model:230")
		_part(parts, block, Transform3D(basis, at), _stone(tone), label)
		LapSpy_mound_model.lap("mound_model:231")
		return
	LapSpy_mound_model.lap("mound_model:232")
	var bounds: AABB = found.get_aabb()
	LapSpy_mound_model.lap("mound_model:233")
	var placed: Basis = basis * Basis.from_scale(Vector3(size.x / bounds.size.x, size.y / bounds.size.y, size.z / bounds.size.z))
	LapSpy_mound_model.lap("mound_model:234")
	var material: Material = Palette.shade(found.surface_get_material(0) as StandardMaterial3D, tone, Palette.SATURATION, 0.0,
		Palette.DETAIL_ROCK)
	LapSpy_mound_model.lap("mound_model:236")
	_part(parts, found, Transform3D(placed, at - placed * bounds.get_center()), material, label)

static func _set_down(parts: Array[Array], piece: String, foot: Vector3, basis: Basis, label: String) -> void:
	LapSpy_mound_model.lap("mound_model:239")
	var found: Mesh = NatureMeshes.mesh(piece, true)
	LapSpy_mound_model.lap("mound_model:240")
	if found == null or found.surface_get_material(0) == null:
		LapSpy_mound_model.lap("mound_model:241")
		return
	LapSpy_mound_model.lap("mound_model:242")
	var bounds: AABB = found.get_aabb()
	LapSpy_mound_model.lap("mound_model:243")
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	LapSpy_mound_model.lap("mound_model:244")
	_part(parts, found, Transform3D(basis, foot - basis * base), found.surface_get_material(0), label)

static func _tufts(parts: Array[Array], shape: Dictionary, count: int, low: float, high: float, size: float) -> void:
	LapSpy_mound_model.lap("mound_model:247")
	for i: int in range(count):
		LapSpy_mound_model.lap("mound_model:248")
		var t: float = lerpf(low, high, _random(i, 5))
		LapSpy_mound_model.lap("mound_model:249")
		var angle: float = i * GOLDEN
		LapSpy_mound_model.lap("mound_model:250")
		var at: Vector3 = surface(shape, t, angle)
		LapSpy_mound_model.lap("mound_model:251")
		if str(shape["style"]) == "great_stone" and at.z > 0.4 and absf(at.x) < NOTCH_WIDE - 0.2:
			LapSpy_mound_model.lap("mound_model:252")
			continue
		LapSpy_mound_model.lap("mound_model:253")
		var grown: float = size * (0.7 + _random(i, 6) * 0.65)
		LapSpy_mound_model.lap("mound_model:254")
		_set_down(parts, TUFT_PIECE, at - Vector3.UP * 0.05, Basis(Vector3.UP, _random(i, 7) * TAU).scaled(Vector3.ONE * grown), "Tuft")

static func _kerb(parts: Array[Array], shape: Dictionary, count: int) -> void:
	LapSpy_mound_model.lap("mound_model:257")
	for i: int in range(count):
		LapSpy_mound_model.lap("mound_model:258")
		var angle: float = TAU * (i + (_random(i, 21) - 0.5) * 0.5) / count
		LapSpy_mound_model.lap("mound_model:259")
		var at: Vector3 = surface(shape, KERB_AT + (_random(i, 22) - 0.5) * 0.1, angle)
		LapSpy_mound_model.lap("mound_model:260")
		if str(shape["style"]) == "great_stone" and at.z > 0.4 and absf(at.x) < NOTCH_WIDE - 0.2:
			LapSpy_mound_model.lap("mound_model:261")
			continue
		LapSpy_mound_model.lap("mound_model:262")
		var grown: float = KERB_SIZE * (0.75 + _random(i, 23) * 0.55)
		LapSpy_mound_model.lap("mound_model:263")
		_rock(parts, Vector3(at.x, grown * 0.14, at.z), Vector3(_random(i, 24) - 0.5, 2.2, _random(i, 25) - 0.5).normalized(),
			Vector3(grown, grown * 0.65, grown * 0.72), -angle + (_random(i, 26) - 0.5) * 0.9, KERB_TONE, "Kerb")

static func _fallen(parts: Array[Array], shape: Dictionary, count: int, second: Color) -> void:
	LapSpy_mound_model.lap("mound_model:267")
	for i: int in range(count):
		LapSpy_mound_model.lap("mound_model:268")
		var angle: float = i * GOLDEN
		LapSpy_mound_model.lap("mound_model:269")
		var at: Vector3 = surface(shape, 1.0, angle) * (1.0 + _random(i, 11) * 0.1)
		LapSpy_mound_model.lap("mound_model:270")
		if shape.has("back") and at.z < 0.0 and absf(at.x) < 1.8:
			LapSpy_mound_model.lap("mound_model:271")
			continue
		LapSpy_mound_model.lap("mound_model:272")
		var grown: float = 0.35 + _random(i, 12) * 0.5
		LapSpy_mound_model.lap("mound_model:273")
		_rock(parts, Vector3(at.x, grown * 0.14, at.z), Vector3(_random(i, 13) - 0.5, 1.6, _random(i, 14) - 0.5).normalized(),
			Vector3(grown, grown * 0.55, grown * 0.75), _random(i, 15) * TAU, STONE_TONE if i % 3 != 0 else second, "Stone")

static func _courses(parts: Array[Array], shape: Dictionary, count: int, size: float, clear: Rect2) -> void:
	LapSpy_mound_model.lap("mound_model:277")
	for course: int in range(count):
		LapSpy_mound_model.lap("mound_model:278")
		var level: float = cos((course + 0.25) / float(count) * PI * 0.5)
		LapSpy_mound_model.lap("mound_model:279")
		var stones: int = maxi(4, roundi(TAU * float(shape["a"]) * level / (size * 0.72)))
		LapSpy_mound_model.lap("mound_model:280")
		for i: int in range(stones):
			LapSpy_mound_model.lap("mound_model:281")
			var key: int = course * 37 + i
			LapSpy_mound_model.lap("mound_model:282")
			var angle: float = TAU * (i + 0.5 * (course % 2) + (_random(key, 1) - 0.5) * 0.7) / stones
			LapSpy_mound_model.lap("mound_model:283")
			var t: float = clampf(level + (_random(key, 2) - 0.5) * 1.1 / count, 0.02, 1.0)
			LapSpy_mound_model.lap("mound_model:284")
			var at: Vector3 = surface(shape, t, angle)
			LapSpy_mound_model.lap("mound_model:285")
			if clear.has_point(Vector2(at.x, at.z)) and at.y < CAIRN_GAP_HIGH + 0.5:
				LapSpy_mound_model.lap("mound_model:286")
				continue
			LapSpy_mound_model.lap("mound_model:287")
			var grown: float = size * (0.7 + _random(key, 3) * 0.72)
			LapSpy_mound_model.lap("mound_model:288")
			var up: Vector3 = Vector3.UP.slerp(normal(shape, t, angle), 0.25)
			LapSpy_mound_model.lap("mound_model:289")
			up = (up + Vector3(_random(key, 4) - 0.5, 0.0, _random(key, 8) - 0.5) * 0.5).normalized()
			LapSpy_mound_model.lap("mound_model:290")
			_rock(parts, at, up, Vector3(grown, grown * (0.45 + _random(key, 9) * 0.35), grown * 0.8),
				-angle + (_random(key, 10) - 0.5) * 1.3, STONE_TONE if key % 4 != 0 else WEATHERED_TONE, "Stone")
	LapSpy_mound_model.lap("mound_model:292")
	_rock(parts, surface(shape, 0.0, 0.0), Vector3.UP, Vector3(size, size * 0.7, size * 0.9), 0.4, STONE_TONE, "Stone")

static func _cover_boulders(parts: Array[Array], shape: Dictionary) -> void:
	LapSpy_mound_model.lap("mound_model:295")
	var count: int = 46
	LapSpy_mound_model.lap("mound_model:296")
	for i: int in range(count):
		LapSpy_mound_model.lap("mound_model:297")
		var t: float = sqrt((i + 0.5) / count) * 0.98
		LapSpy_mound_model.lap("mound_model:298")
		var angle: float = i * GOLDEN
		LapSpy_mound_model.lap("mound_model:299")
		var size: float = 0.78 + float((i * 11) % 7) * 0.16
		LapSpy_mound_model.lap("mound_model:300")
		var tone: Color = MOSS_TONE if i % 3 == 0 else STONE_TONE
		LapSpy_mound_model.lap("mound_model:301")
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, size * (0.55 + float(i % 4) * 0.08), size * 0.8),
			float(i % 9) * 0.7, tone, "Stone")

static func _cover_flags(parts: Array[Array], shape: Dictionary) -> void:
	LapSpy_mound_model.lap("mound_model:305")
	var count: int = 28
	LapSpy_mound_model.lap("mound_model:306")
	for i: int in range(count):
		LapSpy_mound_model.lap("mound_model:307")
		var t: float = sqrt((i + 0.5) / count) * 0.94
		LapSpy_mound_model.lap("mound_model:308")
		var angle: float = i * GOLDEN
		LapSpy_mound_model.lap("mound_model:309")
		var size: float = 1.15 + float((i * 5) % 4) * 0.18
		LapSpy_mound_model.lap("mound_model:310")
		_rock(parts, surface(shape, t, angle), normal(shape, t, angle), Vector3(size, 0.22, size * 0.78), float(i % 7) * 0.9,
			FLAG_TONE if i % 4 != 0 else WEATHERED_TONE, "Stone")

static func _ring_of_spears(parts: Array[Array], shape: Dictionary) -> void:
	LapSpy_mound_model.lap("mound_model:314")
	var wood: Material = Palette.shade(null, WOOD_TONE, Palette.SATURATION, 0.0, Palette.DETAIL_TIMBER)
	LapSpy_mound_model.lap("mound_model:315")
	var iron: Material = MaterialLibrary.standard(BRIGHT_IRON, 0.32, 0, 0.75)
	LapSpy_mound_model.lap("mound_model:316")
	var shaft: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.045, 1.0, 5, 0)
	LapSpy_mound_model.lap("mound_model:317")
	var splinter: Mesh = MaterialLibrary.shapes().cylinder(0.045, 0.0, 0.18, 5, 0)
	LapSpy_mound_model.lap("mound_model:318")
	var blade: Mesh = MaterialLibrary.shapes().cylinder(0.1, 0.0, 0.5, 4, 0)
	LapSpy_mound_model.lap("mound_model:319")
	for i: int in range(SPEARS):
		LapSpy_mound_model.lap("mound_model:320")
		var angle: float = TAU * i / SPEARS
		LapSpy_mound_model.lap("mound_model:321")
		var foot: Vector3 = surface(shape, 0.55, angle) - Vector3.UP * 0.2
		LapSpy_mound_model.lap("mound_model:322")
		var lean := Basis(Vector3(cos(angle), 0.0, sin(angle)), -0.14 - float(i % 3) * 0.05)
		LapSpy_mound_model.lap("mound_model:323")
		var long: float = 1.15 + float((i * 5) % 4) * 0.14
		LapSpy_mound_model.lap("mound_model:324")
		_part(parts, shaft, Transform3D(lean * Basis.from_scale(Vector3(1.0, long, 1.0)), foot + lean.y * long * 0.5), wood, "SpearShaft")
		LapSpy_mound_model.lap("mound_model:325")
		_part(parts, splinter, Transform3D(lean, foot + lean.y * (long + 0.08)), wood, "SpearBreak")
		LapSpy_mound_model.lap("mound_model:326")
		var lies: float = angle + 0.16
		LapSpy_mound_model.lap("mound_model:327")
		var up: Vector3 = normal(shape, 0.72, lies)
		LapSpy_mound_model.lap("mound_model:328")
		var along: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.98 else Vector3.RIGHT).normalized()
		LapSpy_mound_model.lap("mound_model:329")
		var flat := Basis(along.cross(up).normalized(), along, up)
		LapSpy_mound_model.lap("mound_model:330")
		var at: Vector3 = surface(shape, 0.72, lies) + up * 0.14
		LapSpy_mound_model.lap("mound_model:331")
		_part(parts, shaft, Transform3D(flat * Basis.from_scale(Vector3(1.0, 0.4, 1.0)), at), wood, "SpearShaft")
		LapSpy_mound_model.lap("mound_model:332")
		_part(parts, blade, Transform3D(flat * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), at + along * 0.45), iron, "SpearHead")

static func _great_stone(parts: Array[Array], shape: Dictionary) -> void:
	LapSpy_mound_model.lap("mound_model:335")
	var face: float = float(shape["b"]) * NOTCH_AT
	LapSpy_mound_model.lap("mound_model:336")
	_rock(parts, Vector3(0.0, 1.27, face + 0.1), Vector3.UP.rotated(Vector3.RIGHT, -0.04), Vector3(1.75, 2.75, 0.55), 0.0,
		SLAB_TONE, "GreatStone", STONE_PIECE)
	LapSpy_mound_model.lap("mound_model:338")
	for side: float in [-1.0, 1.0]:
		LapSpy_mound_model.lap("mound_model:339")
		_rock(parts, Vector3(side * 1.02, 0.3, face + 0.1), Vector3.UP.rotated(Vector3.BACK, side * 0.12),
			Vector3(0.45, 0.65 + side * 0.08, 0.55), side * 0.5, SLAB_TONE, "Stone", STONE_PIECE)
	LapSpy_mound_model.lap("mound_model:341")
	for i: int in range(3):
		LapSpy_mound_model.lap("mound_model:342")
		var grown: float = 0.34 + _random(i, 17) * 0.18
		LapSpy_mound_model.lap("mound_model:343")
		_rock(parts, Vector3((i - 1) * 0.85 + 0.15, grown * 0.2, face + 0.6 + _random(i, 16) * 0.35), Vector3.UP,
			Vector3(grown, grown * 0.55, grown * 0.8), i * 2.1, SLAB_TONE, "Stone", STONE_PIECE)

static func _scatter_relics(parts: Array[Array], shape: Dictionary) -> void:
	LapSpy_mound_model.lap("mound_model:347")
	for i: int in range(RELIC_HEAPS.size()):
		LapSpy_mound_model.lap("mound_model:348")
		var heap: Vector3 = RELIC_HEAPS[i]
		LapSpy_mound_model.lap("mound_model:349")
		var up: Vector3 = normal(shape, heap.x, heap.y)
		LapSpy_mound_model.lap("mound_model:350")
		var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 2.3)
		LapSpy_mound_model.lap("mound_model:351")
		_set_down(parts, ARMS_PIECE, surface(shape, heap.x, heap.y) - up * heap.z * 0.3, basis * Basis.from_scale(Vector3.ONE * heap.z), "Relic")
