extends RefCounted
const LapSpy_field_foliage = preload("res://tools/lap_spy.gd")

const BushSprays = preload("res://src/runtime/rooms/bush_sprays.gd")
const LEAF_ATLAS: String = "res://assets/props/leaf-crowns/apple.png"
const MATERIAL: String = "field_material"
const SHARE: String = "field_share"
const TUSSOCK_FILE: String = "Tussock.glb"
const LARGE_TUFT_FILE: String = "Rustic_Grass_Tuft_Large.glb"
const THICKET_FILE: String = BushSprays.THICKET_FILE
const THICKET_OPEN_FILE: String = BushSprays.THICKET_OPEN_FILE
const DARK_THICKET_FILE: String = BushSprays.DARK_THICKET_FILE
const THORN_WALL_FILE: String = BushSprays.THORN_WALL_FILE
const BRAMBLE_FILE: String = "Barrier_Bramble.glb"
const UNDERGROWTH_FILE: String = "Barrier_Undergrowth.glb"
const CANE_FILES: Array[String] = [BRAMBLE_FILE, UNDERGROWTH_FILE]
const THICKET_FILES: Array[String] = [THICKET_FILE, THICKET_OPEN_FILE, DARK_THICKET_FILE, THORN_WALL_FILE]
const DENSE_THICKET_FILES: Array[String] = BushSprays.DENSE_FILES
const BUSH_FILES: Array[String] = ["Rustic_Bush_A.glb", "Rustic_Bush_B.glb", "Rustic_Bush_C.glb",
	"Rustic_Bush_D.glb", "Rustic_Bush_E.glb", "Rustic_Bush_F.glb", "Rustic_Bush_Wide.glb", BushSprays.DOUBLE_FILE]

const BUSH_MODEL: String = "meshy-rustic/Rustic_Bush_A.glb"
const LEAF_COLOUR: Color = Color("719716")
const TUSSOCK_COLOUR: Color = Color("f2e27f")
const GRASS_ROOT: Color = Color(0.105, 0.105, 0.105)
const GRASS_MID: Color = Color(0.279, 0.279, 0.279)
const GRASS_TIP: Color = Color(0.484, 0.484, 0.484)
const GRASS_WARM: Color = Color(0.483, 0.483, 0.483)
const STRAW_ROOT: Color = Color(0.21, 0.18, 0.08)
const STRAW_MID: Color = Color(0.42, 0.36, 0.17)
const STRAW_TIP: Color = Color(0.64, 0.55, 0.27)
const STRAW_WARM: Color = Color(0.66, 0.49, 0.21)
const TWIG_ROOT: Color = Color(0.10, 0.078, 0.050)
const TWIG_TIP: Color = Color(0.21, 0.165, 0.105)
const LEAF_DARK: Color = Color(0.094, 0.094, 0.094)
const LEAF_MID: Color = Color(0.296, 0.296, 0.296)
const LEAF_HIGHLIGHT: Color = Color(0.433, 0.433, 0.433)
const LEAF_WARM: Color = Color(0.422, 0.422, 0.422)
const CORE_DARK: Color = Color(0.044, 0.044, 0.044)
const CORE_MID: Color = Color(0.075, 0.075, 0.075)
const CORE_LIGHT: Color = Color(0.107, 0.107, 0.107)
const CORE_SIDES: int = 12
const DENSE_NEAR: Vector3 = Vector3(267.0, 0.40, 0.64)
const DENSE_MID: Vector3 = Vector3(120.0, 0.52, 0.60)
const DENSE_FAR: Vector3 = Vector3(17.0, 0.66, 0.62)

const SIDE_START: Array[float] = [0.28, 0.52, 0.76]
const MAIN_ANCHORS_NEAR: Array[float] = [0.26, 0.40, 0.54, 0.68, 0.82, 0.95]
const MAIN_ANCHORS_MID: Array[float] = [0.26, 0.48, 0.70, 0.94]
const MAIN_ANCHORS_FAR: Array[float] = [0.26, 0.50, 0.74, 0.96]
const SIDE_ANCHORS_NEAR: Array[float] = [0.30, 0.68]
const SIDE_ANCHORS_MID: Array[float] = [0.34, 0.74]

class Geometry:
	extends RefCounted
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	func arrays() -> Array:
		var result: Array = []
		result.resize(Mesh.ARRAY_MAX)
		result[Mesh.ARRAY_VERTEX] = points
		result[Mesh.ARRAY_NORMAL] = normals
		result[Mesh.ARRAY_COLOR] = colours
		result[Mesh.ARRAY_INDEX] = indices
		return result

static func levels(basename: String, source: Mesh, entry: Dictionary) -> Dictionary:
	LapSpy_field_foliage.lap("field_foliage:69")
	if source == null or not is_field_source(basename):
		LapSpy_field_foliage.lap("field_foliage:70")
		return {}
	LapSpy_field_foliage.lap("field_foliage:71")
	return levels_in(basename, source.get_aabb(), entry)

static func levels_in(basename: String, frame: AABB, entry: Dictionary, seed_name: String = "") -> Dictionary:
	LapSpy_field_foliage.lap("field_foliage:74")
	if not is_field_source(basename):
		LapSpy_field_foliage.lap("field_foliage:75")
		return {}
	LapSpy_field_foliage.lap("field_foliage:76")
	if frame.size.x <= 0.00001 or frame.size.y <= 0.00001 or frame.size.z <= 0.00001:
		LapSpy_field_foliage.lap("field_foliage:77")
		return {}
	LapSpy_field_foliage.lap("field_foliage:78")
	var seed: int = _seed_of(basename if seed_name.is_empty() else seed_name)
	LapSpy_field_foliage.lap("field_foliage:79")
	var material: StandardMaterial3D = entry[MATERIAL] as StandardMaterial3D if entry.has(MATERIAL) else material_of(entry)
	LapSpy_field_foliage.lap("field_foliage:80")
	var dry: bool = _dry(entry)
	LapSpy_field_foliage.lap("field_foliage:81")
	var leaf: Color = leaf_colour(entry)
	LapSpy_field_foliage.lap("field_foliage:82")
	var share: float = float(entry[SHARE]) if entry.has(SHARE) else bush_share(str(entry.get("path", "")))
	LapSpy_field_foliage.lap("field_foliage:83")
	var reduced: bool = bool(entry.get("reduced", false)) or bool(entry.get("light", false))
	LapSpy_field_foliage.lap("field_foliage:84")
	var cards: bool = material.has_meta(Palette.BUSH_CARDS)
	LapSpy_field_foliage.lap("field_foliage:85")
	var near: Array = []
	LapSpy_field_foliage.lap("field_foliage:86")
	var mid: Array = []
	LapSpy_field_foliage.lap("field_foliage:87")
	var far: Array = []
	LapSpy_field_foliage.lap("field_foliage:88")
	if basename == TUSSOCK_FILE:
		LapSpy_field_foliage.lap("field_foliage:89")
		if not reduced:
			LapSpy_field_foliage.lap("field_foliage:90")
			near = _fit(_grass(frame, seed, 5, 48, 3, 3, 2, 1.8, 0.035, dry, leaf, share), frame)
		LapSpy_field_foliage.lap("field_foliage:91")
		mid = _fit(_grass(frame, seed, 5, 18, 2, 2, 2, 2.70, 0.035, dry, leaf, share), frame)
		LapSpy_field_foliage.lap("field_foliage:92")
		far = _fit(_grass(frame, seed, 5, 10, 1, 2, 1, 5.15, 0.035, dry, leaf, share), frame)
	elif basename == LARGE_TUFT_FILE:
		LapSpy_field_foliage.lap("field_foliage:94")
		if not reduced:
			LapSpy_field_foliage.lap("field_foliage:95")
			near = _fit(_grass(frame, seed, 7, 88, 3, 4, 2, 1.55, 0.030, dry, leaf, share), frame)
		LapSpy_field_foliage.lap("field_foliage:96")
		mid = _fit(_grass(frame, seed, 7, 26, 2, 2, 2, 3.24, 0.030, dry, leaf, share), frame)
		LapSpy_field_foliage.lap("field_foliage:97")
		far = _fit(_grass(frame, seed, 7, 18, 1, 2, 1, 6.85, 0.030, dry, leaf, share), frame)
	elif basename in DENSE_THICKET_FILES:
		LapSpy_field_foliage.lap("field_foliage:99")
		var core: Array = _crown_core(frame, seed)
		LapSpy_field_foliage.lap("field_foliage:100")
		if cards or not reduced:
			LapSpy_field_foliage.lap("field_foliage:101")
			near = _fit(_with_core(_dense_wrap(core, frame, seed, DENSE_NEAR, true, dry, leaf, share, 601), core), frame)
		LapSpy_field_foliage.lap("field_foliage:102")
		if not cards:
			LapSpy_field_foliage.lap("field_foliage:103")
			mid = _fit(_stood_in(_dense_wrap(core, frame, seed, DENSE_MID, false, dry, leaf, share, 709), core, DENSE_MID), frame)
			LapSpy_field_foliage.lap("field_foliage:104")
			far = _fit(_stood_in(_dense_wrap(core, frame, seed, DENSE_FAR, false, dry, leaf, share, 811), core, DENSE_FAR), frame)
	elif basename in CANE_FILES:
		LapSpy_field_foliage.lap("field_foliage:106")
		var arch := basename == BRAMBLE_FILE
		LapSpy_field_foliage.lap("field_foliage:107")
		var canes := 8 if arch else 7
		LapSpy_field_foliage.lap("field_foliage:108")
		if cards or not reduced:
			LapSpy_field_foliage.lap("field_foliage:109")
			near = _fit(_brush(frame, seed, canes, false, 4 if arch else 3, 2, 255, 0.238, 0.61, 1.0, dry, leaf, share, true, 0.22, arch), frame)
		LapSpy_field_foliage.lap("field_foliage:110")
		if not cards:
			LapSpy_field_foliage.lap("field_foliage:111")
			mid = _fit(_brush(frame, seed, canes, false, 2, 1, 84, 0.45, 0.64, 1.3, dry, leaf, share, false, 0.45, arch), frame)
			LapSpy_field_foliage.lap("field_foliage:112")
			far = _fit(_brush(frame, seed, canes, false, 1, 0, 20, 0.79, 0.62, 1.7, dry, leaf, share, false, 0.79, arch), frame)
	elif basename == THICKET_OPEN_FILE:
		LapSpy_field_foliage.lap("field_foliage:114")
		if cards or not reduced:
			LapSpy_field_foliage.lap("field_foliage:115")
			near = _fit(_brush(frame, seed, 7, false, 3, 3, 240, 0.274, 0.64, 1.0, dry, leaf, share, true, 0.232), frame)
		LapSpy_field_foliage.lap("field_foliage:116")
		if not cards:
			LapSpy_field_foliage.lap("field_foliage:117")
			mid = _fit(_brush(frame, seed, 7, false, 2, 2, 78, 0.46, 0.60, 1.3, dry, leaf, share, false, 0.46), frame)
			LapSpy_field_foliage.lap("field_foliage:118")
			far = _fit(_brush(frame, seed, 7, false, 1, 0, 18, 0.85, 0.62, 1.7, dry, leaf, share, false, 0.85), frame)
	elif basename in BUSH_FILES:
		LapSpy_field_foliage.lap("field_foliage:120")
		var double_lobes: bool = basename == BushSprays.DOUBLE_FILE
		LapSpy_field_foliage.lap("field_foliage:121")
		var fans: int = 8 if double_lobes else 5
		LapSpy_field_foliage.lap("field_foliage:122")
		if cards or not reduced:
			LapSpy_field_foliage.lap("field_foliage:123")
			near = _fit(_brush(frame, seed, fans, double_lobes, 2, 3, 290 if double_lobes else 300, 0.222, 0.60, 1.0, dry, leaf, share, true, 0.21), frame)
		LapSpy_field_foliage.lap("field_foliage:124")
		if not cards:
			LapSpy_field_foliage.lap("field_foliage:125")
			mid = _fit(_brush(frame, seed, fans, double_lobes, 2, 2, 86 if double_lobes else 90,
				0.42 if double_lobes else 0.43, 0.66 if double_lobes else 0.63, 1.3, dry, leaf, share, false, 0.42 if double_lobes else 0.43), frame)
			LapSpy_field_foliage.lap("field_foliage:127")
			far = _fit(_brush(frame, seed, fans, double_lobes, 1, 0, 22 if double_lobes else 24,
				0.79 if double_lobes else 0.78, 0.70 if double_lobes else 0.42, 1.7, dry, leaf, share, false, 0.79 if double_lobes else 0.78), frame)
	LapSpy_field_foliage.lap("field_foliage:129")
	if cards:
		LapSpy_field_foliage.lap("field_foliage:130")
		var sprays := BushSprays.levels(basename, near, frame, dry)
		LapSpy_field_foliage.lap("field_foliage:131")
		near = [] if reduced else sprays["near"]
		LapSpy_field_foliage.lap("field_foliage:132")
		mid = sprays["mid"]
		LapSpy_field_foliage.lap("field_foliage:133")
		far = sprays["far"]
	LapSpy_field_foliage.lap("field_foliage:134")
	return {"near": near, "mid": mid, "far": far, "material": material, "height": frame.size.y}

static func bush_share(path: String = "") -> float:
	LapSpy_field_foliage.lap("field_foliage:137")
	var file := path.get_file()
	LapSpy_field_foliage.lap("field_foliage:138")
	return PlantColours.share_at(path if file in CANE_FILES or file == THORN_WALL_FILE else BUSH_MODEL)

static func is_field_source(basename: String) -> bool:
	LapSpy_field_foliage.lap("field_foliage:141")
	return basename == TUSSOCK_FILE or basename == LARGE_TUFT_FILE or uses_sprays(basename)

static func uses_sprays(basename: String) -> bool:
	LapSpy_field_foliage.lap("field_foliage:144")
	return basename in THICKET_FILES or basename in BUSH_FILES or basename in CANE_FILES

static func _dry(entry: Dictionary) -> bool:
	LapSpy_field_foliage.lap("field_foliage:147")
	return entry.has("albedo")

static func leaf_colour(entry: Dictionary) -> Color:
	LapSpy_field_foliage.lap("field_foliage:150")
	if _dry(entry):
		LapSpy_field_foliage.lap("field_foliage:151")
		var own: Color = Color(str(entry.get("albedo", "ffffff")))
		LapSpy_field_foliage.lap("field_foliage:152")
		var gain: float = float(entry.get("gain", 1.0))
		LapSpy_field_foliage.lap("field_foliage:153")
		return Color(own.r * gain, own.g * gain, own.b * gain, 1.0)
	LapSpy_field_foliage.lap("field_foliage:154")
	var file := str(entry.get("path", "")).get_file()
	LapSpy_field_foliage.lap("field_foliage:155")
	match file:
		DARK_THICKET_FILE: return Color("435238")
		THORN_WALL_FILE: return Color("647f32")
		BRAMBLE_FILE: return Color("75853b")
		UNDERGROWTH_FILE: return Color("52723c")
		TUSSOCK_FILE: return TUSSOCK_COLOUR
	LapSpy_field_foliage.lap("field_foliage:161")
	return LEAF_COLOUR

static func material_of(entry: Dictionary) -> StandardMaterial3D:
	LapSpy_field_foliage.lap("field_foliage:164")
	var colour: Color = leaf_colour(entry)
	LapSpy_field_foliage.lap("field_foliage:165")
	var path: String = str(entry.get("path", ""))
	LapSpy_field_foliage.lap("field_foliage:166")
	var model: String = PlantColours.key_of(path)
	LapSpy_field_foliage.lap("field_foliage:167")
	var key: String = "field_leaves|%s|%s" % [model, colour.to_html()]
	LapSpy_field_foliage.lap("field_foliage:168")
	var held := MaterialLibrary.held(key) as StandardMaterial3D
	LapSpy_field_foliage.lap("field_foliage:169")
	if held != null:
		LapSpy_field_foliage.lap("field_foliage:170")
		return held
	LapSpy_field_foliage.lap("field_foliage:171")
	var made := MaterialLibrary.standard(colour, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE).duplicate() as StandardMaterial3D
	LapSpy_field_foliage.lap("field_foliage:172")
	made.resource_name = model
	LapSpy_field_foliage.lap("field_foliage:173")
	var file: String = path.get_file()
	LapSpy_field_foliage.lap("field_foliage:174")
	if uses_sprays(file):
		LapSpy_field_foliage.lap("field_foliage:175")
		var atlas: Texture2D = MaterialLibrary.texture(LEAF_ATLAS)
		LapSpy_field_foliage.lap("field_foliage:176")
		if atlas != null:
			LapSpy_field_foliage.lap("field_foliage:177")
			made = MaterialLibrary.bush_cutout(made, atlas)
			LapSpy_field_foliage.lap("field_foliage:178")
			made.set_meta(PlantColours.MODEL, model)
			LapSpy_field_foliage.lap("field_foliage:179")
			made.set_meta(Palette.CANOPY_CUTOUT, true)
			LapSpy_field_foliage.lap("field_foliage:180")
			made.set_meta(Palette.BUSH_CARDS, _dry(entry))
	LapSpy_field_foliage.lap("field_foliage:181")
	MaterialLibrary.hold(key, made)
	LapSpy_field_foliage.lap("field_foliage:182")
	return made

static func _grass(frame: AABB, seed: int, clusters: int, blades: int, segments: int, stalks: int,
		stalk_segments: int, width_mult: float, width_frac: float, dry: bool, leaf: Color, share: float) -> Array:
	LapSpy_field_foliage.lap("field_foliage:186")
	var g := Geometry.new()
	LapSpy_field_foliage.lap("field_foliage:187")
	var rx: float = frame.size.x * 0.5
	LapSpy_field_foliage.lap("field_foliage:188")
	var rz: float = frame.size.z * 0.5
	LapSpy_field_foliage.lap("field_foliage:189")
	var h: float = frame.size.y
	LapSpy_field_foliage.lap("field_foliage:190")
	var base: float = frame.position.y
	LapSpy_field_foliage.lap("field_foliage:191")
	var cx: float = frame.get_center().x
	LapSpy_field_foliage.lap("field_foliage:192")
	var cz: float = frame.get_center().z
	LapSpy_field_foliage.lap("field_foliage:193")
	var grass_root: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else GRASS_ROOT
	LapSpy_field_foliage.lap("field_foliage:194")
	var grass_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else GRASS_MID
	LapSpy_field_foliage.lap("field_foliage:195")
	var grass_tip: Color = _tone_on(STRAW_TIP, leaf, share) if dry else GRASS_TIP
	LapSpy_field_foliage.lap("field_foliage:196")
	var grass_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else GRASS_WARM
	LapSpy_field_foliage.lap("field_foliage:197")
	var centers: Array[Vector2] = []
	LapSpy_field_foliage.lap("field_foliage:198")
	var scales: Array[float] = []
	LapSpy_field_foliage.lap("field_foliage:199")
	for c: int in range(clusters):
		LapSpy_field_foliage.lap("field_foliage:200")
		var angle: float = float(c) * 2.399963 + (_unit(seed, c, 11) - 0.5) * 1.5
		LapSpy_field_foliage.lap("field_foliage:201")
		var radius: float = sqrt((float(c) + 0.35) / float(clusters)) * (0.58 + 0.34 * _unit(seed, c, 13))
		LapSpy_field_foliage.lap("field_foliage:202")
		centers.append(Vector2(cx + cos(angle) * rx * radius, cz + sin(angle) * rz * radius))
		LapSpy_field_foliage.lap("field_foliage:203")
		scales.append(0.72 + 0.32 * _unit(seed, c, 17))
	LapSpy_field_foliage.lap("field_foliage:204")
	var shares: PackedInt32Array = _shares(blades, clusters, seed, 23)
	LapSpy_field_foliage.lap("field_foliage:205")
	for c: int in range(clusters):
		LapSpy_field_foliage.lap("field_foliage:206")
		var center: Vector2 = centers[c]
		LapSpy_field_foliage.lap("field_foliage:207")
		var outward_angle: float = atan2(center.y - cz, center.x - cx)
		LapSpy_field_foliage.lap("field_foliage:208")
		for j: int in range(shares[c]):
			LapSpy_field_foliage.lap("field_foliage:209")
			var key: int = c * 131 + j
			LapSpy_field_foliage.lap("field_foliage:210")
			var off_angle: float = _unit(seed, key, 29) * TAU
			LapSpy_field_foliage.lap("field_foliage:211")
			var off_radius: float = sqrt(_unit(seed, key, 31)) * minf(rx, rz) * 0.11
			LapSpy_field_foliage.lap("field_foliage:212")
			var root: Vector3 = Vector3(center.x + cos(off_angle) * off_radius, base, center.y + sin(off_angle) * off_radius)
			LapSpy_field_foliage.lap("field_foliage:213")
			var yaw: float = _unit(seed, key, 37) * TAU
			LapSpy_field_foliage.lap("field_foliage:214")
			if _unit(seed, key, 41) < 0.5:
				LapSpy_field_foliage.lap("field_foliage:215")
				yaw = outward_angle + (_unit(seed, key, 43) - 0.5) * 2.2
			LapSpy_field_foliage.lap("field_foliage:216")
			var out_dir: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
			LapSpy_field_foliage.lap("field_foliage:217")
			var side: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x)
			LapSpy_field_foliage.lap("field_foliage:218")
			var length: float = h * scales[c] * (0.68 + 0.34 * _unit(seed, key, 47))
			LapSpy_field_foliage.lap("field_foliage:219")
			var rise: float = 0.62 + 0.24 * _unit(seed, key, 49)
			LapSpy_field_foliage.lap("field_foliage:220")
			var reach: float = 0.26 + 0.52 * _unit(seed, key, 53)
			LapSpy_field_foliage.lap("field_foliage:221")
			var curl: float = (_unit(seed, key, 59) - 0.5) * 0.34
			LapSpy_field_foliage.lap("field_foliage:222")
			var width: float = h * width_frac * width_mult * (0.72 + 0.55 * _unit(seed, key, 61))
			LapSpy_field_foliage.lap("field_foliage:223")
			var lateral: float = _unit(seed, key, 67) * 2.0 - 1.0
			LapSpy_field_foliage.lap("field_foliage:224")
			var normal_base: Vector3 = Vector3(out_dir.x * 0.35 + side.x * lateral * 0.25, 0.85,
				out_dir.z * 0.35 + side.z * lateral * 0.25).normalized()
			LapSpy_field_foliage.lap("field_foliage:226")
			var tone: float = 0.80 + 0.32 * _unit(seed, key, 71)
			LapSpy_field_foliage.lap("field_foliage:227")
			var root_col: Color = _shade(grass_root, tone * 0.9)
			LapSpy_field_foliage.lap("field_foliage:228")
			var mid_col: Color = _shade(grass_mid, tone)
			LapSpy_field_foliage.lap("field_foliage:229")
			var tip_col: Color = _shade(grass_tip, tone).lerp(_shade(grass_warm, tone), _unit(seed, key, 73) * 0.38)
			LapSpy_field_foliage.lap("field_foliage:230")
			_add_ribbon(g, root, out_dir, side, length, width, rise, reach, curl, segments, normal_base,
				root_col, mid_col, tip_col)
	LapSpy_field_foliage.lap("field_foliage:232")
	for s: int in range(stalks):
		LapSpy_field_foliage.lap("field_foliage:233")
		var c: int = (s * 2 + 1) % clusters
		LapSpy_field_foliage.lap("field_foliage:234")
		var center: Vector2 = centers[c]
		LapSpy_field_foliage.lap("field_foliage:235")
		var yaw: float = _unit(seed, 800 + s, 79) * TAU
		LapSpy_field_foliage.lap("field_foliage:236")
		var out_dir: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		LapSpy_field_foliage.lap("field_foliage:237")
		var side: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x)
		LapSpy_field_foliage.lap("field_foliage:238")
		var root: Vector3 = Vector3(center.x, base, center.y)
		LapSpy_field_foliage.lap("field_foliage:239")
		var length: float = h * scales[c] * (0.92 + 0.16 * _unit(seed, 800 + s, 81))
		LapSpy_field_foliage.lap("field_foliage:240")
		var rise: float = 0.88
		LapSpy_field_foliage.lap("field_foliage:241")
		var reach: float = 0.12 + 0.12 * _unit(seed, 800 + s, 83)
		LapSpy_field_foliage.lap("field_foliage:242")
		var curl: float = (_unit(seed, 800 + s, 87) - 0.5) * 0.18
		LapSpy_field_foliage.lap("field_foliage:243")
		var width: float = h * width_frac * width_mult * 0.34
		LapSpy_field_foliage.lap("field_foliage:244")
		var lateral: float = _unit(seed, 800 + s, 89) * 2.0 - 1.0
		LapSpy_field_foliage.lap("field_foliage:245")
		var normal_base: Vector3 = Vector3(out_dir.x * 0.30 + side.x * lateral * 0.25, 0.88,
			out_dir.z * 0.30 + side.z * lateral * 0.25).normalized()
		LapSpy_field_foliage.lap("field_foliage:247")
		var tone: float = 0.84 + 0.28 * _unit(seed, 800 + s, 91)
		LapSpy_field_foliage.lap("field_foliage:248")
		var root_col: Color = _shade(_tone_on(STRAW_ROOT, leaf, share), tone)
		LapSpy_field_foliage.lap("field_foliage:249")
		var mid_col: Color = _shade(_tone_on(STRAW_MID, leaf, share), tone)
		LapSpy_field_foliage.lap("field_foliage:250")
		var tip_col: Color = _shade(_tone_on(STRAW_TIP, leaf, share), tone)
		LapSpy_field_foliage.lap("field_foliage:251")
		_add_ribbon(g, root, out_dir, side, length, width, rise, reach, curl, stalk_segments, normal_base,
			root_col, mid_col, tip_col)
		LapSpy_field_foliage.lap("field_foliage:253")
		var head_root: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 0.78)
		LapSpy_field_foliage.lap("field_foliage:254")
		var head_tip: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 1.0) \
			+ Vector3.UP * (length * 0.05) + out_dir * (length * 0.02)
		LapSpy_field_foliage.lap("field_foliage:256")
		var head_width: float = maxf(h * width_frac * minf(width_mult, 2.45) * 0.72,
			h * width_frac * minf(width_mult, 2.45) * 0.34 * 2.9)
		LapSpy_field_foliage.lap("field_foliage:258")
		_add_leaf(g, head_root, head_tip, head_width, 0.42, normal_base, root_col, tip_col, 0.04)
	LapSpy_field_foliage.lap("field_foliage:259")
	return g.arrays()

static func _brush(frame: AABB, seed: int, fan_count: int, double_lobes: bool, main_segments: int,
		side_count: int, leaf_count: int, leaf_len_mul: float, leaf_width_mul: float, twig_width_mul: float,
		dry: bool, leaf: Color, share: float, rounded: bool, inset_len_mul: float, arch: bool = false) -> Array:
	LapSpy_field_foliage.lap("field_foliage:264")
	var g: Geometry = Geometry.new()
	LapSpy_field_foliage.lap("field_foliage:265")
	var rx: float = frame.size.x * 0.5
	LapSpy_field_foliage.lap("field_foliage:266")
	var rz: float = frame.size.z * 0.5
	LapSpy_field_foliage.lap("field_foliage:267")
	var h: float = frame.size.y
	LapSpy_field_foliage.lap("field_foliage:268")
	var base: float = frame.position.y
	LapSpy_field_foliage.lap("field_foliage:269")
	var cx: float = frame.get_center().x
	LapSpy_field_foliage.lap("field_foliage:270")
	var cz: float = frame.get_center().z
	LapSpy_field_foliage.lap("field_foliage:271")
	var leaf_dark: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else LEAF_DARK
	LapSpy_field_foliage.lap("field_foliage:272")
	var leaf_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else LEAF_MID
	LapSpy_field_foliage.lap("field_foliage:273")
	var leaf_highlight: Color = _tone_on(STRAW_TIP, leaf, share) if dry else LEAF_HIGHLIGHT
	LapSpy_field_foliage.lap("field_foliage:274")
	var leaf_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else LEAF_WARM
	LapSpy_field_foliage.lap("field_foliage:275")
	var leaf_shares: PackedInt32Array = _shares(leaf_count, fan_count, seed, 301)
	LapSpy_field_foliage.lap("field_foliage:276")
	var fan_paths: Array = []
	LapSpy_field_foliage.lap("field_foliage:277")
	var fan_sides: Array = []
	LapSpy_field_foliage.lap("field_foliage:278")
	var fan_yaws: PackedFloat32Array = PackedFloat32Array()
	LapSpy_field_foliage.lap("field_foliage:279")
	var skeleton: PackedVector3Array = PackedVector3Array()
	LapSpy_field_foliage.lap("field_foliage:280")
	for f: int in range(fan_count):
		LapSpy_field_foliage.lap("field_foliage:281")
		var root_point: Vector3 = _fan_root(seed, f, fan_count, double_lobes, cx, cz, base, rx, rz)
		LapSpy_field_foliage.lap("field_foliage:282")
		var yaw: float = _fan_yaw(seed, f, fan_count, double_lobes)
		LapSpy_field_foliage.lap("field_foliage:283")
		var out_h: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		LapSpy_field_foliage.lap("field_foliage:284")
		var rr: float = 1.0 / sqrt(pow(cos(yaw) / maxf(rx, 0.00001), 2.0) + pow(sin(yaw) / maxf(rz, 0.00001), 2.0))
		LapSpy_field_foliage.lap("field_foliage:285")
		var flat: Vector2 = Vector2(root_point.x - cx, root_point.z - cz)
		LapSpy_field_foliage.lap("field_foliage:286")
		var root_span: float = 0.86 if double_lobes else (0.58 if fan_count > 5 else 0.34)
		LapSpy_field_foliage.lap("field_foliage:287")
		var root_r: float = sqrt(pow(flat.x / maxf(rx, 0.00001), 2.0) + pow(flat.y / maxf(rz, 0.00001), 2.0))
		LapSpy_field_foliage.lap("field_foliage:288")
		var central: float = clampf(1.0 - root_r / root_span, 0.0, 1.0)
		LapSpy_field_foliage.lap("field_foliage:289")
		var reach: float = rr * (0.36 + 0.24 * _unit(seed, f, 103)) * (0.78 + 0.22 * central)
		LapSpy_field_foliage.lap("field_foliage:290")
		var rise: float = h * (0.50 + 0.20 * _unit(seed, f, 107) + 0.30 * central * (0.75 + 0.25 * _unit(seed, f, 109)))
		LapSpy_field_foliage.lap("field_foliage:291")
		var tip: Vector3 = root_point + Vector3(out_h.x * reach, rise, out_h.z * reach)
		LapSpy_field_foliage.lap("field_foliage:292")
		var lateral_axis: Vector3 = Vector3(-out_h.z, 0.0, out_h.x)
		LapSpy_field_foliage.lap("field_foliage:293")
		var ctrl: Vector3 = root_point + Vector3(out_h.x * reach * 0.46, rise * 0.64, out_h.z * reach * 0.46)
		LapSpy_field_foliage.lap("field_foliage:294")
		ctrl += lateral_axis * (rr * 0.12 * (_unit(seed, f, 109) - 0.5))
		LapSpy_field_foliage.lap("field_foliage:295")
		if arch:
			LapSpy_field_foliage.lap("field_foliage:296")
			var lane := (float(f) + 0.5) / float(fan_count) * 2.0 - 1.0
			LapSpy_field_foliage.lap("field_foliage:297")
			root_point.x = cx + lane * rx
			LapSpy_field_foliage.lap("field_foliage:298")
			var reach_x := rx * (0.50 + 0.28 * _unit(seed, f, 107)) * (-1.0 if f % 2 == 1 else 1.0)
			LapSpy_field_foliage.lap("field_foliage:299")
			tip.x = root_point.x + reach_x
			LapSpy_field_foliage.lap("field_foliage:300")
			tip.y = base + rise * 0.44
			LapSpy_field_foliage.lap("field_foliage:301")
			ctrl.x = root_point.x + reach_x * 0.46
			LapSpy_field_foliage.lap("field_foliage:302")
			ctrl.y = base + rise * 1.55
		LapSpy_field_foliage.lap("field_foliage:303")
		var path: PackedVector3Array = PackedVector3Array()
		LapSpy_field_foliage.lap("field_foliage:304")
		for s: int in range(main_segments + 1):
			LapSpy_field_foliage.lap("field_foliage:305")
			path.append(_quad(root_point, ctrl, tip, float(s) / float(main_segments)))
		LapSpy_field_foliage.lap("field_foliage:306")
		fan_paths.append(path)
		LapSpy_field_foliage.lap("field_foliage:307")
		fan_yaws.append(yaw)
		LapSpy_field_foliage.lap("field_foliage:308")
		for point: Vector3 in path:
			LapSpy_field_foliage.lap("field_foliage:309")
			skeleton.append(point)
		LapSpy_field_foliage.lap("field_foliage:310")
		var sides: PackedVector3Array = PackedVector3Array()
		LapSpy_field_foliage.lap("field_foliage:311")
		for k: int in range(side_count):
			LapSpy_field_foliage.lap("field_foliage:312")
			var key: int = f * 97 + k
			LapSpy_field_foliage.lap("field_foliage:313")
			var branch: Vector3 = _along(path, SIDE_START[mini(k, SIDE_START.size() - 1)])
			LapSpy_field_foliage.lap("field_foliage:314")
			var syaw: float = yaw + (1.0 if k % 2 == 0 else -1.0) * (0.75 + 0.95 * _unit(seed, key, 131))
			LapSpy_field_foliage.lap("field_foliage:315")
			var side_reach: float = rr * (0.26 + 0.24 * _unit(seed, key, 137))
			LapSpy_field_foliage.lap("field_foliage:316")
			var side_rise: float = h * (-0.04 + 0.28 * _unit(seed, key, 139))
			LapSpy_field_foliage.lap("field_foliage:317")
			var side_end: Vector3 = branch + Vector3(cos(syaw) * side_reach, side_rise, sin(syaw) * side_reach)
			LapSpy_field_foliage.lap("field_foliage:318")
			sides.append(branch)
			LapSpy_field_foliage.lap("field_foliage:319")
			sides.append(side_end)
			LapSpy_field_foliage.lap("field_foliage:320")
			skeleton.append(branch)
			LapSpy_field_foliage.lap("field_foliage:321")
			skeleton.append(side_end)
		LapSpy_field_foliage.lap("field_foliage:322")
		fan_sides.append(sides)
	LapSpy_field_foliage.lap("field_foliage:323")
	var low: Vector3 = skeleton[0]
	LapSpy_field_foliage.lap("field_foliage:324")
	var high: Vector3 = skeleton[0]
	LapSpy_field_foliage.lap("field_foliage:325")
	for point: Vector3 in skeleton:
		LapSpy_field_foliage.lap("field_foliage:326")
		low = low.min(point)
		LapSpy_field_foliage.lap("field_foliage:327")
		high = high.max(point)
	LapSpy_field_foliage.lap("field_foliage:328")
	var span: Vector3 = high - low
	LapSpy_field_foliage.lap("field_foliage:329")
	var leaf_avg: float = h * inset_len_mul
	LapSpy_field_foliage.lap("field_foliage:330")
	var inset_x: float = minf(leaf_avg * 0.62, frame.size.x * 0.36)
	LapSpy_field_foliage.lap("field_foliage:331")
	var inset_z: float = minf(leaf_avg * 0.62, frame.size.z * 0.36)
	LapSpy_field_foliage.lap("field_foliage:332")
	var target_width: float = maxf(frame.size.x - inset_x * 2.0, frame.size.x * 0.28)
	LapSpy_field_foliage.lap("field_foliage:333")
	var target_depth: float = maxf(frame.size.z - inset_z * 2.0, frame.size.z * 0.28)
	LapSpy_field_foliage.lap("field_foliage:334")
	var origin_x: float = frame.position.x + frame.size.x * 0.5
	LapSpy_field_foliage.lap("field_foliage:335")
	var origin_z: float = frame.position.z + frame.size.z * 0.5
	LapSpy_field_foliage.lap("field_foliage:336")
	var center_x: float = (low.x + high.x) * 0.5
	LapSpy_field_foliage.lap("field_foliage:337")
	var center_z: float = (low.z + high.z) * 0.5
	LapSpy_field_foliage.lap("field_foliage:338")
	var scale: Vector3 = Vector3(target_width / maxf(span.x, 0.000001), h * 0.88 / maxf(span.y, 0.000001),
		target_depth / maxf(span.z, 0.000001))
	LapSpy_field_foliage.lap("field_foliage:340")
	for f: int in range(fan_count):
		LapSpy_field_foliage.lap("field_foliage:341")
		var yaw: float = fan_yaws[f]
		LapSpy_field_foliage.lap("field_foliage:342")
		var out_h: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		LapSpy_field_foliage.lap("field_foliage:343")
		var path: PackedVector3Array = PackedVector3Array()
		LapSpy_field_foliage.lap("field_foliage:344")
		var source_path: PackedVector3Array = fan_paths[f]
		LapSpy_field_foliage.lap("field_foliage:345")
		for point: Vector3 in source_path:
			LapSpy_field_foliage.lap("field_foliage:346")
			path.append(_remap_skeleton(point, center_x, center_z, origin_x, origin_z, base, low.y, scale))
		LapSpy_field_foliage.lap("field_foliage:347")
		var side_points: PackedVector3Array = fan_sides[f]
		LapSpy_field_foliage.lap("field_foliage:348")
		for i: int in range(side_points.size()):
			LapSpy_field_foliage.lap("field_foliage:349")
			side_points[i] = _remap_skeleton(side_points[i], center_x, center_z, origin_x, origin_z, base, low.y, scale)
		LapSpy_field_foliage.lap("field_foliage:350")
		var normal_bias: Vector3 = (Vector3.UP * 0.58 + out_h * 0.38).normalized()
		LapSpy_field_foliage.lap("field_foliage:351")
		var twig_root: float = h * 0.0095 * twig_width_mul * (0.85 + 0.30 * _unit(seed, f, 113))
		LapSpy_field_foliage.lap("field_foliage:352")
		var twig_tip: float = twig_root * 0.45
		LapSpy_field_foliage.lap("field_foliage:353")
		var root_tone: float = 0.86 + 0.28 * _unit(seed, f, 127)
		LapSpy_field_foliage.lap("field_foliage:354")
		var root_col: Color = _shade(_tone_on(Color(0.13, 0.048, 0.032) if arch else TWIG_ROOT, leaf, share), root_tone)
		LapSpy_field_foliage.lap("field_foliage:355")
		var tip_col: Color = _shade(_tone_on(Color(0.30, 0.093, 0.058) if arch else TWIG_TIP, leaf, share), root_tone)
		LapSpy_field_foliage.lap("field_foliage:356")
		_add_twig(g, path, twig_root, twig_tip, normal_bias, root_col, tip_col)
		LapSpy_field_foliage.lap("field_foliage:357")
		for k: int in range(side_count):
			LapSpy_field_foliage.lap("field_foliage:358")
			var key: int = f * 97 + k
			LapSpy_field_foliage.lap("field_foliage:359")
			var branch: Vector3 = side_points[k * 2]
			LapSpy_field_foliage.lap("field_foliage:360")
			var side_end: Vector3 = side_points[k * 2 + 1]
			LapSpy_field_foliage.lap("field_foliage:361")
			var side_path: PackedVector3Array = PackedVector3Array()
			LapSpy_field_foliage.lap("field_foliage:362")
			side_path.append(branch)
			LapSpy_field_foliage.lap("field_foliage:363")
			side_path.append(side_end)
			LapSpy_field_foliage.lap("field_foliage:364")
			var side_radius: float = twig_root * 0.55 * (0.80 + 0.25 * _unit(seed, key, 141))
			LapSpy_field_foliage.lap("field_foliage:365")
			var side_flat: Vector3 = Vector3(side_end.x - branch.x, 0.0, side_end.z - branch.z)
			LapSpy_field_foliage.lap("field_foliage:366")
			if side_flat.length_squared() < 0.0000000001:
				LapSpy_field_foliage.lap("field_foliage:367")
				side_flat = out_h
			LapSpy_field_foliage.lap("field_foliage:368")
			var side_bias: Vector3 = (Vector3.UP * 0.50 + side_flat.normalized() * 0.40).normalized()
			LapSpy_field_foliage.lap("field_foliage:369")
			_add_twig(g, side_path, side_radius, side_radius * 0.38, side_bias, root_col, tip_col)
		LapSpy_field_foliage.lap("field_foliage:370")
		var main_fracs: Array[float] = MAIN_ANCHORS_FAR
		LapSpy_field_foliage.lap("field_foliage:371")
		if side_count >= 3:
			LapSpy_field_foliage.lap("field_foliage:372")
			main_fracs = MAIN_ANCHORS_NEAR
		elif side_count > 0:
			LapSpy_field_foliage.lap("field_foliage:374")
			main_fracs = MAIN_ANCHORS_MID
		LapSpy_field_foliage.lap("field_foliage:375")
		var anchors: Array[Vector3] = []
		LapSpy_field_foliage.lap("field_foliage:376")
		var anchor_dirs: Array[Vector3] = []
		LapSpy_field_foliage.lap("field_foliage:377")
		for frac: float in main_fracs:
			LapSpy_field_foliage.lap("field_foliage:378")
			var p: Vector3 = _along(path, frac)
			LapSpy_field_foliage.lap("field_foliage:379")
			var tangent: Vector3 = _along(path, minf(frac + 0.04, 1.0)) \
				- _along(path, maxf(frac - 0.04, 0.0))
			LapSpy_field_foliage.lap("field_foliage:381")
			if tangent.length_squared() < 0.0000000001:
				LapSpy_field_foliage.lap("field_foliage:382")
				tangent = Vector3.UP
			LapSpy_field_foliage.lap("field_foliage:383")
			anchors.append(p)
			LapSpy_field_foliage.lap("field_foliage:384")
			anchor_dirs.append(tangent.normalized())
		LapSpy_field_foliage.lap("field_foliage:385")
		if side_count > 0:
			LapSpy_field_foliage.lap("field_foliage:386")
			var side_fracs: Array[float] = SIDE_ANCHORS_NEAR if side_count >= 3 else SIDE_ANCHORS_MID
			LapSpy_field_foliage.lap("field_foliage:387")
			for k: int in range(side_count):
				LapSpy_field_foliage.lap("field_foliage:388")
				var side_start: Vector3 = side_points[k * 2]
				LapSpy_field_foliage.lap("field_foliage:389")
				var side_end: Vector3 = side_points[k * 2 + 1]
				LapSpy_field_foliage.lap("field_foliage:390")
				var side_dir: Vector3 = (side_end - side_start).normalized()
				LapSpy_field_foliage.lap("field_foliage:391")
				for frac: float in side_fracs:
					LapSpy_field_foliage.lap("field_foliage:392")
					anchors.append(side_start.lerp(side_end, frac))
					LapSpy_field_foliage.lap("field_foliage:393")
					anchor_dirs.append(side_dir)
		LapSpy_field_foliage.lap("field_foliage:394")
		var count: int = leaf_shares[f]
		LapSpy_field_foliage.lap("field_foliage:395")
		for j: int in range(count):
			LapSpy_field_foliage.lap("field_foliage:396")
			var a_index: int = int(floor(float(anchors.size()) * 0.5))
			LapSpy_field_foliage.lap("field_foliage:397")
			if count > 1:
				LapSpy_field_foliage.lap("field_foliage:398")
				a_index = int(round(float(j) * float(anchors.size() - 1) / float(count - 1)))
			LapSpy_field_foliage.lap("field_foliage:399")
			a_index = clampi(a_index, 0, anchors.size() - 1)
			LapSpy_field_foliage.lap("field_foliage:400")
			var anchor: Vector3 = anchors[a_index]
			LapSpy_field_foliage.lap("field_foliage:401")
			var grow: Vector3 = anchor_dirs[a_index]
			LapSpy_field_foliage.lap("field_foliage:402")
			var key: int = f * 1009 + j * 37 + 11
			LapSpy_field_foliage.lap("field_foliage:403")
			var flat: Vector2 = Vector2(anchor.x - cx, anchor.z - cz)
			LapSpy_field_foliage.lap("field_foliage:404")
			if flat.length_squared() < 0.00000001:
				LapSpy_field_foliage.lap("field_foliage:405")
				flat = Vector2(cos(yaw), sin(yaw))
			LapSpy_field_foliage.lap("field_foliage:406")
			var outward: Vector3 = Vector3(flat.x, 0.0, flat.y).normalized()
			LapSpy_field_foliage.lap("field_foliage:407")
			var r1: float = _unit(seed, key, 149)
			LapSpy_field_foliage.lap("field_foliage:408")
			var r2: float = _unit(seed, key, 151)
			LapSpy_field_foliage.lap("field_foliage:409")
			var r3: float = _unit(seed, key, 157)
			LapSpy_field_foliage.lap("field_foliage:410")
			var azimuth: float = atan2(outward.z, outward.x) + (r1 - 0.5) * TAU
			LapSpy_field_foliage.lap("field_foliage:411")
			var vertical: float = -0.95 + 1.80 * r3
			LapSpy_field_foliage.lap("field_foliage:412")
			var planar: float = sqrt(maxf(0.0, 1.0 - vertical * vertical))
			LapSpy_field_foliage.lap("field_foliage:413")
			var leaf_dir: Vector3 = Vector3(cos(azimuth) * planar, vertical, sin(azimuth) * planar)
			LapSpy_field_foliage.lap("field_foliage:414")
			leaf_dir += outward * (0.26 + 0.20 * r2)
			LapSpy_field_foliage.lap("field_foliage:415")
			leaf_dir += grow * 0.16
			LapSpy_field_foliage.lap("field_foliage:416")
			if leaf_dir.length_squared() < 0.0000000001:
				LapSpy_field_foliage.lap("field_foliage:417")
				leaf_dir = Vector3.UP
			LapSpy_field_foliage.lap("field_foliage:418")
			leaf_dir = leaf_dir.normalized()
			LapSpy_field_foliage.lap("field_foliage:419")
			var leaf_root: Vector3 = anchor + leaf_dir * (h * 0.006 * r1) \
				+ Vector3(-leaf_dir.z, 0.0, leaf_dir.x) * (h * 0.008 * (r2 - 0.5))
			LapSpy_field_foliage.lap("field_foliage:421")
			var length_roll: float = _unit(seed, key, 163)
			LapSpy_field_foliage.lap("field_foliage:422")
			var length: float = h * leaf_len_mul * (0.94 + 0.12 * length_roll)
			LapSpy_field_foliage.lap("field_foliage:423")
			if rounded:
				LapSpy_field_foliage.lap("field_foliage:424")
				length = h * leaf_len_mul * (0.90 + 0.20 * length_roll)
			LapSpy_field_foliage.lap("field_foliage:425")
			var width: float = length * leaf_width_mul * (0.86 + 0.28 * _unit(seed, key, 167))
			LapSpy_field_foliage.lap("field_foliage:426")
			var drop_limit: float = maxf(leaf_root.y - base - h * 0.02 - width * 0.28, 0.0)
			LapSpy_field_foliage.lap("field_foliage:427")
			if leaf_dir.y < -0.0001 and length * -leaf_dir.y > drop_limit:
				LapSpy_field_foliage.lap("field_foliage:428")
				var allowed: float = drop_limit / length
				LapSpy_field_foliage.lap("field_foliage:429")
				var horizontal: float = sqrt(maxf((1.0 - allowed * allowed) \
					/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
				LapSpy_field_foliage.lap("field_foliage:431")
				leaf_dir = Vector3(leaf_dir.x * horizontal, -allowed, leaf_dir.z * horizontal).normalized()
			LapSpy_field_foliage.lap("field_foliage:432")
			var fold: float = 0.30 + 0.45 * _unit(seed, key, 173)
			LapSpy_field_foliage.lap("field_foliage:433")
			if rounded:
				LapSpy_field_foliage.lap("field_foliage:434")
				fold = 0.16 + 0.26 * _unit(seed, key, 173)
			LapSpy_field_foliage.lap("field_foliage:435")
			var side_dir: Vector3 = Vector3(cos(azimuth + PI * 0.5), 0.0, sin(azimuth + PI * 0.5))
			LapSpy_field_foliage.lap("field_foliage:436")
			var twist: float = (_unit(seed, key, 197) - 0.5) * 1.5
			LapSpy_field_foliage.lap("field_foliage:437")
			var soft_bias: Vector3 = Vector3.UP * 0.74 + outward * 0.34 + side_dir * (twist * 0.48)
			LapSpy_field_foliage.lap("field_foliage:438")
			var shade_base: Vector3 = _soft_leaf_normal(soft_bias, leaf_dir, outward, side_dir)
			LapSpy_field_foliage.lap("field_foliage:439")
			var leaf_normal: Vector3 = shade_base
			LapSpy_field_foliage.lap("field_foliage:440")
			if not rounded:
				LapSpy_field_foliage.lap("field_foliage:441")
				leaf_normal = (Vector3.UP * 0.58 + outward * 0.46 + side_dir * twist).normalized()
				LapSpy_field_foliage.lap("field_foliage:442")
				if absf(leaf_dir.dot(leaf_normal)) > 0.92:
					LapSpy_field_foliage.lap("field_foliage:443")
					var alternate: Vector3 = leaf_dir.cross(side_dir)
					LapSpy_field_foliage.lap("field_foliage:444")
					if alternate.length_squared() < 0.0000000001:
						LapSpy_field_foliage.lap("field_foliage:445")
						alternate = leaf_dir.cross(Vector3.RIGHT)
					LapSpy_field_foliage.lap("field_foliage:446")
					leaf_normal = alternate.normalized()
			LapSpy_field_foliage.lap("field_foliage:447")
			var hf: float = clampf((anchor.y - base) / maxf(h, 0.00001), 0.0, 1.0)
			LapSpy_field_foliage.lap("field_foliage:448")
			var rf: float = clampf(flat.length() / maxf(maxf(rx, rz), 0.00001), 0.0, 1.0)
			LapSpy_field_foliage.lap("field_foliage:449")
			var exposure: float = clampf(rf * 0.50 + hf * 0.45 + (_unit(seed, key, 179) - 0.5) * 0.30, 0.0, 1.0)
			LapSpy_field_foliage.lap("field_foliage:450")
			var tone: float = 0.80 + 0.34 * _unit(seed, key, 181)
			LapSpy_field_foliage.lap("field_foliage:451")
			var leaf_root_col: Color = _shade(leaf_dark.lerp(leaf_mid, 0.20 + 0.45 * exposure), tone)
			LapSpy_field_foliage.lap("field_foliage:452")
			var leaf_mid_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.10 + 0.46 * exposure), tone)
			LapSpy_field_foliage.lap("field_foliage:453")
			var leaf_tip_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.15 + 0.75 * exposure), tone)
			LapSpy_field_foliage.lap("field_foliage:454")
			if _unit(seed, key, 191) > 0.74:
				LapSpy_field_foliage.lap("field_foliage:455")
				leaf_tip_col = leaf_tip_col.lerp(leaf_warm, 0.35)
			elif _unit(seed, key, 241) > 0.62:
				LapSpy_field_foliage.lap("field_foliage:457")
				leaf_tip_col = leaf_tip_col.lerp(_shade(leaf_highlight, 1.12), 0.35 + 0.25 * _unit(seed, key, 251))
			LapSpy_field_foliage.lap("field_foliage:458")
			var asym: float = (_unit(seed, key, 193) - 0.5) * 0.12
			LapSpy_field_foliage.lap("field_foliage:459")
			if rounded:
				LapSpy_field_foliage.lap("field_foliage:460")
				asym = (_unit(seed, key, 193) - 0.5) * 0.24
			LapSpy_field_foliage.lap("field_foliage:461")
			var margin: float = (_unit(seed, key, 239) - 0.5) * 2.0
			LapSpy_field_foliage.lap("field_foliage:462")
			if rounded:
				LapSpy_field_foliage.lap("field_foliage:463")
				var straight_tip: Vector3 = leaf_root + leaf_dir * length
				LapSpy_field_foliage.lap("field_foliage:464")
				var droop_room: float = maxf(straight_tip.y - base - width * 0.10, 0.0)
				LapSpy_field_foliage.lap("field_foliage:465")
				var droop: float = minf(length * (0.08 + 0.14 * _unit(seed, key, 233)), droop_room)
				LapSpy_field_foliage.lap("field_foliage:466")
				var t1: float = 0.25 + 0.07 * _unit(seed, key, 227)
				LapSpy_field_foliage.lap("field_foliage:467")
				var t2: float = 0.66 + 0.08 * _unit(seed, key, 229)
				LapSpy_field_foliage.lap("field_foliage:468")
				_add_rounded_leaf(g, leaf_root, straight_tip, width, fold, leaf_normal, shade_base,
					leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin, t1, t2, droop)
			else:
				LapSpy_field_foliage.lap("field_foliage:471")
				_add_brush_diamond(g, leaf_root, leaf_root + leaf_dir * length, width, fold, leaf_normal,
					shade_base, leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin)
	LapSpy_field_foliage.lap("field_foliage:473")
	var frame_low: Vector3 = frame.position
	LapSpy_field_foliage.lap("field_foliage:474")
	var frame_high: Vector3 = frame.position + frame.size
	LapSpy_field_foliage.lap("field_foliage:475")
	for i: int in range(g.points.size()):
		LapSpy_field_foliage.lap("field_foliage:476")
		var point: Vector3 = g.points[i]
		LapSpy_field_foliage.lap("field_foliage:477")
		g.points[i] = Vector3(clampf(point.x, frame_low.x, frame_high.x),
			clampf(point.y, frame_low.y, frame_high.y), clampf(point.z, frame_low.z, frame_high.z))
	LapSpy_field_foliage.lap("field_foliage:479")
	return g.arrays()

static func _fan_root(seed: int, f: int, count: int, double_lobes: bool, cx: float, cz: float, base: float,
		rx: float, rz: float) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:483")
	var x: float = cx
	LapSpy_field_foliage.lap("field_foliage:484")
	var z: float = cz
	LapSpy_field_foliage.lap("field_foliage:485")
	if double_lobes:
		LapSpy_field_foliage.lap("field_foliage:486")
		var half: int = maxi(count / 2, 1)
		LapSpy_field_foliage.lap("field_foliage:487")
		var lobe: int = 0 if f < half else 1
		LapSpy_field_foliage.lap("field_foliage:488")
		var local_index: int = f if lobe == 0 else f - half
		LapSpy_field_foliage.lap("field_foliage:489")
		var local_count: int = half if lobe == 0 else maxi(count - half, 1)
		LapSpy_field_foliage.lap("field_foliage:490")
		var side: float = -1.0 if lobe == 0 else 1.0
		LapSpy_field_foliage.lap("field_foliage:491")
		var angle: float = float(local_index) * 2.399963 + (_unit(seed, f, 211) - 0.5) * 1.4
		LapSpy_field_foliage.lap("field_foliage:492")
		var spread: float = sqrt((float(local_index) + 0.4) / float(local_count))
		LapSpy_field_foliage.lap("field_foliage:493")
		x = cx + side * rx * 0.42 + cos(angle) * rx * 0.44 * spread * (0.65 + 0.30 * _unit(seed, f, 213))
		LapSpy_field_foliage.lap("field_foliage:494")
		z = cz + sin(angle) * rz * 0.52 * spread * (0.65 + 0.30 * _unit(seed, f, 217))
	else:
		LapSpy_field_foliage.lap("field_foliage:496")
		var angle: float = float(f) * 2.399963 + (_unit(seed, f, 211) - 0.5) * 1.6
		LapSpy_field_foliage.lap("field_foliage:497")
		var spread: float = sqrt((float(f) + 0.4) / float(maxi(count, 1)))
		LapSpy_field_foliage.lap("field_foliage:498")
		var radius_x: float = rx * (0.34 if count <= 5 else 0.58)
		LapSpy_field_foliage.lap("field_foliage:499")
		var radius_z: float = rz * (0.34 if count <= 5 else 0.52)
		LapSpy_field_foliage.lap("field_foliage:500")
		x = cx + cos(angle) * radius_x * spread * (0.65 + 0.35 * _unit(seed, f, 213))
		LapSpy_field_foliage.lap("field_foliage:501")
		z = cz + sin(angle) * radius_z * spread * (0.65 + 0.35 * _unit(seed, f, 217))
	LapSpy_field_foliage.lap("field_foliage:502")
	return Vector3(x, base, z)

static func _fan_yaw(seed: int, f: int, count: int, double_lobes: bool) -> float:
	LapSpy_field_foliage.lap("field_foliage:505")
	if double_lobes:
		LapSpy_field_foliage.lap("field_foliage:506")
		var half: int = maxi(count / 2, 1)
		LapSpy_field_foliage.lap("field_foliage:507")
		var side: float = 0.0 if f < half else PI
		LapSpy_field_foliage.lap("field_foliage:508")
		return side + (_unit(seed, f, 223) - 0.5) * 2.5
	LapSpy_field_foliage.lap("field_foliage:509")
	return float(f) * 2.399963 + (_unit(seed, f, 223) - 0.5) * 1.7

static func _crown_core(frame: AABB, seed: int) -> Array:
	LapSpy_field_foliage.lap("field_foliage:512")
	var g: Geometry = Geometry.new()
	LapSpy_field_foliage.lap("field_foliage:513")
	var rx: float = frame.size.x * 0.5
	LapSpy_field_foliage.lap("field_foliage:514")
	var rz: float = frame.size.z * 0.5
	LapSpy_field_foliage.lap("field_foliage:515")
	var h: float = frame.size.y
	LapSpy_field_foliage.lap("field_foliage:516")
	var base: float = frame.position.y
	LapSpy_field_foliage.lap("field_foliage:517")
	var cx: float = frame.get_center().x
	LapSpy_field_foliage.lap("field_foliage:518")
	var cz: float = frame.get_center().z
	LapSpy_field_foliage.lap("field_foliage:519")
	var phase: float = _unit(seed, 0, 401) * TAU
	LapSpy_field_foliage.lap("field_foliage:520")
	var phase_a: float = _unit(seed, 1, 409) * TAU
	LapSpy_field_foliage.lap("field_foliage:521")
	var phase_b: float = _unit(seed, 2, 419) * TAU
	LapSpy_field_foliage.lap("field_foliage:522")
	for i: int in range(CORE_SIDES):
		LapSpy_field_foliage.lap("field_foliage:523")
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		LapSpy_field_foliage.lap("field_foliage:524")
		var scallop: float = cos(angle * 5.0 + phase_b)
		LapSpy_field_foliage.lap("field_foliage:525")
		var scale: float = 0.86 + 0.022 * cos(angle * 2.0 + phase_a) + 0.012 * scallop
		LapSpy_field_foliage.lap("field_foliage:526")
		g.points.append(Vector3(cx + cos(angle) * rx * scale, base, cz + sin(angle) * rz * scale))
		LapSpy_field_foliage.lap("field_foliage:527")
		g.colours.append(_encode(_shade(CORE_DARK, 0.82 + 0.22 * _unit(seed, i, 431))))
	LapSpy_field_foliage.lap("field_foliage:528")
	for i: int in range(CORE_SIDES):
		LapSpy_field_foliage.lap("field_foliage:529")
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		LapSpy_field_foliage.lap("field_foliage:530")
		var scallop: float = cos(angle * 5.0 + phase_b)
		LapSpy_field_foliage.lap("field_foliage:531")
		var scale: float = 0.93 + 0.022 * cos(angle * 2.0 + phase_b) + 0.010 * scallop
		LapSpy_field_foliage.lap("field_foliage:532")
		var y: float = base + h * (0.38 + 0.025 * cos(angle * 4.0 + phase_a))
		LapSpy_field_foliage.lap("field_foliage:533")
		g.points.append(Vector3(cx + cos(angle) * rx * scale, y, cz + sin(angle) * rz * scale))
		LapSpy_field_foliage.lap("field_foliage:534")
		var tone: float = 0.84 + 0.18 * _unit(seed, i, 433)
		LapSpy_field_foliage.lap("field_foliage:535")
		g.colours.append(_encode(_shade(CORE_DARK.lerp(CORE_MID, 0.58 + 0.20 * scallop), tone)))
	LapSpy_field_foliage.lap("field_foliage:536")
	var shoulder: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:537")
	for i: int in range(CORE_SIDES):
		LapSpy_field_foliage.lap("field_foliage:538")
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		LapSpy_field_foliage.lap("field_foliage:539")
		var broad: float = cos(angle * 3.0 + phase_a)
		LapSpy_field_foliage.lap("field_foliage:540")
		var scallop: float = cos(angle * 5.0 + phase_b)
		LapSpy_field_foliage.lap("field_foliage:541")
		var lump: float = _unit(seed, i, 443) - 0.5
		LapSpy_field_foliage.lap("field_foliage:542")
		var scale: float = 0.83 + 0.030 * broad + 0.018 * scallop + 0.045 * lump
		LapSpy_field_foliage.lap("field_foliage:543")
		var y: float = base + h * (0.80 + 0.045 * broad + 0.028 * scallop + 0.060 * lump)
		LapSpy_field_foliage.lap("field_foliage:544")
		g.points.append(Vector3(cx + cos(angle) * rx * scale, y, cz + sin(angle) * rz * scale))
		LapSpy_field_foliage.lap("field_foliage:545")
		var tone: float = 0.82 + 0.18 * _unit(seed, i, 439)
		LapSpy_field_foliage.lap("field_foliage:546")
		g.colours.append(_encode(_shade(CORE_MID.lerp(CORE_LIGHT, 0.28 + 0.22 * broad), tone)))
	LapSpy_field_foliage.lap("field_foliage:547")
	var top: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:548")
	var top_lump: float = _unit(seed, 3, 449) - 0.5
	LapSpy_field_foliage.lap("field_foliage:549")
	var top_x: float = (_unit(seed, 4, 457) - 0.5) * 0.16
	LapSpy_field_foliage.lap("field_foliage:550")
	var top_z: float = (_unit(seed, 5, 461) - 0.5) * 0.16
	LapSpy_field_foliage.lap("field_foliage:551")
	g.points.append(Vector3(cx + rx * top_x, base + h * (0.92 + 0.040 * top_lump), cz + rz * top_z))
	LapSpy_field_foliage.lap("field_foliage:552")
	g.colours.append(_encode(_shade(CORE_MID.lerp(CORE_LIGHT, 0.42), 0.90)))
	LapSpy_field_foliage.lap("field_foliage:553")
	for ring: int in range(2):
		LapSpy_field_foliage.lap("field_foliage:554")
		var lower: int = ring * CORE_SIDES
		LapSpy_field_foliage.lap("field_foliage:555")
		var upper: int = lower + CORE_SIDES
		LapSpy_field_foliage.lap("field_foliage:556")
		for i: int in range(CORE_SIDES):
			LapSpy_field_foliage.lap("field_foliage:557")
			var next: int = (i + 1) % CORE_SIDES
			LapSpy_field_foliage.lap("field_foliage:558")
			var a: int = lower + i
			LapSpy_field_foliage.lap("field_foliage:559")
			var b: int = lower + next
			LapSpy_field_foliage.lap("field_foliage:560")
			var c: int = upper + next
			LapSpy_field_foliage.lap("field_foliage:561")
			var d: int = upper + i
			LapSpy_field_foliage.lap("field_foliage:562")
			g.indices.append(a)
			LapSpy_field_foliage.lap("field_foliage:563")
			g.indices.append(b)
			LapSpy_field_foliage.lap("field_foliage:564")
			g.indices.append(c)
			LapSpy_field_foliage.lap("field_foliage:565")
			g.indices.append(a)
			LapSpy_field_foliage.lap("field_foliage:566")
			g.indices.append(c)
			LapSpy_field_foliage.lap("field_foliage:567")
			g.indices.append(d)
	LapSpy_field_foliage.lap("field_foliage:568")
	for i: int in range(CORE_SIDES):
		LapSpy_field_foliage.lap("field_foliage:569")
		var next: int = (i + 1) % CORE_SIDES
		LapSpy_field_foliage.lap("field_foliage:570")
		g.indices.append(shoulder + i)
		LapSpy_field_foliage.lap("field_foliage:571")
		g.indices.append(shoulder + next)
		LapSpy_field_foliage.lap("field_foliage:572")
		g.indices.append(top)
	LapSpy_field_foliage.lap("field_foliage:573")
	var normals: PackedVector3Array = PackedVector3Array()
	LapSpy_field_foliage.lap("field_foliage:574")
	normals.resize(g.points.size())
	LapSpy_field_foliage.lap("field_foliage:575")
	normals.fill(Vector3.ZERO)
	LapSpy_field_foliage.lap("field_foliage:576")
	for t: int in range(0, g.indices.size(), 3):
		LapSpy_field_foliage.lap("field_foliage:577")
		var a: int = g.indices[t]
		LapSpy_field_foliage.lap("field_foliage:578")
		var b: int = g.indices[t + 1]
		LapSpy_field_foliage.lap("field_foliage:579")
		var c: int = g.indices[t + 2]
		LapSpy_field_foliage.lap("field_foliage:580")
		var outward: Vector3 = (g.points[c] - g.points[a]).cross(g.points[b] - g.points[a])
		LapSpy_field_foliage.lap("field_foliage:581")
		normals[a] += outward
		LapSpy_field_foliage.lap("field_foliage:582")
		normals[b] += outward
		LapSpy_field_foliage.lap("field_foliage:583")
		normals[c] += outward
	LapSpy_field_foliage.lap("field_foliage:584")
	for i: int in range(normals.size()):
		LapSpy_field_foliage.lap("field_foliage:585")
		if normals[i].length_squared() > 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:586")
			normals[i] = normals[i].normalized()
		else:
			LapSpy_field_foliage.lap("field_foliage:588")
			normals[i] = Vector3.UP
	LapSpy_field_foliage.lap("field_foliage:589")
	g.normals = normals
	LapSpy_field_foliage.lap("field_foliage:590")
	return g.arrays()

static func _crown_wrap(core: Array, frame: AABB, seed: int, leaf_count: int, rounded: bool,
		leaf_len_mul: float, leaf_width_mul: float, dry: bool, leaf: Color, share: float, salt: int) -> Array:
	LapSpy_field_foliage.lap("field_foliage:594")
	var g: Geometry = Geometry.new()
	LapSpy_field_foliage.lap("field_foliage:595")
	var core_points: PackedVector3Array = core[Mesh.ARRAY_VERTEX] as PackedVector3Array
	LapSpy_field_foliage.lap("field_foliage:596")
	var core_normals: PackedVector3Array = core[Mesh.ARRAY_NORMAL] as PackedVector3Array
	LapSpy_field_foliage.lap("field_foliage:597")
	var core_indices: PackedInt32Array = core[Mesh.ARRAY_INDEX] as PackedInt32Array
	LapSpy_field_foliage.lap("field_foliage:598")
	var rx: float = frame.size.x * 0.5
	LapSpy_field_foliage.lap("field_foliage:599")
	var rz: float = frame.size.z * 0.5
	LapSpy_field_foliage.lap("field_foliage:600")
	var h: float = frame.size.y
	LapSpy_field_foliage.lap("field_foliage:601")
	var base: float = frame.position.y
	LapSpy_field_foliage.lap("field_foliage:602")
	var cx: float = frame.get_center().x
	LapSpy_field_foliage.lap("field_foliage:603")
	var cz: float = frame.get_center().z
	LapSpy_field_foliage.lap("field_foliage:604")
	var leaf_dark: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else LEAF_DARK
	LapSpy_field_foliage.lap("field_foliage:605")
	var leaf_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else LEAF_MID
	LapSpy_field_foliage.lap("field_foliage:606")
	var leaf_highlight: Color = _tone_on(STRAW_TIP, leaf, share) if dry else LEAF_HIGHLIGHT
	LapSpy_field_foliage.lap("field_foliage:607")
	var leaf_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else LEAF_WARM
	LapSpy_field_foliage.lap("field_foliage:608")
	var triangle_count: int = core_indices.size() / 3
	LapSpy_field_foliage.lap("field_foliage:609")
	if triangle_count <= 0 or leaf_count <= 0:
		LapSpy_field_foliage.lap("field_foliage:610")
		return g.arrays()
	LapSpy_field_foliage.lap("field_foliage:611")
	var cumulative: PackedFloat32Array = PackedFloat32Array()
	LapSpy_field_foliage.lap("field_foliage:612")
	cumulative.resize(triangle_count)
	LapSpy_field_foliage.lap("field_foliage:613")
	var total_area: float = 0.0
	LapSpy_field_foliage.lap("field_foliage:614")
	for t: int in range(triangle_count):
		LapSpy_field_foliage.lap("field_foliage:615")
		var a: Vector3 = core_points[core_indices[t * 3]]
		LapSpy_field_foliage.lap("field_foliage:616")
		var b: Vector3 = core_points[core_indices[t * 3 + 1]]
		LapSpy_field_foliage.lap("field_foliage:617")
		var c: Vector3 = core_points[core_indices[t * 3 + 2]]
		LapSpy_field_foliage.lap("field_foliage:618")
		total_area += (b - a).cross(c - a).length() * 0.5
		LapSpy_field_foliage.lap("field_foliage:619")
		cumulative[t] = total_area
	LapSpy_field_foliage.lap("field_foliage:620")
	if total_area <= 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:621")
		return g.arrays()
	LapSpy_field_foliage.lap("field_foliage:622")
	for j: int in range(leaf_count):
		LapSpy_field_foliage.lap("field_foliage:623")
		var key: int = j * 131 + salt
		LapSpy_field_foliage.lap("field_foliage:624")
		var position: float = (float(j) + 0.5 + (_unit(seed, key, 601) - 0.5) * 0.36) / float(leaf_count)
		LapSpy_field_foliage.lap("field_foliage:625")
		position = clampf(position, 0.0, 0.999999)
		LapSpy_field_foliage.lap("field_foliage:626")
		var target: float = position * total_area
		LapSpy_field_foliage.lap("field_foliage:627")
		var tri: int = 0
		LapSpy_field_foliage.lap("field_foliage:628")
		while tri < triangle_count - 1 and cumulative[tri] < target:
			LapSpy_field_foliage.lap("field_foliage:629")
			tri += 1
		LapSpy_field_foliage.lap("field_foliage:630")
		var ia: int = core_indices[tri * 3]
		LapSpy_field_foliage.lap("field_foliage:631")
		var ib: int = core_indices[tri * 3 + 1]
		LapSpy_field_foliage.lap("field_foliage:632")
		var ic: int = core_indices[tri * 3 + 2]
		LapSpy_field_foliage.lap("field_foliage:633")
		var pa: Vector3 = core_points[ia]
		LapSpy_field_foliage.lap("field_foliage:634")
		var pb: Vector3 = core_points[ib]
		LapSpy_field_foliage.lap("field_foliage:635")
		var pc: Vector3 = core_points[ic]
		LapSpy_field_foliage.lap("field_foliage:636")
		var na: Vector3 = core_normals[ia]
		LapSpy_field_foliage.lap("field_foliage:637")
		var nb: Vector3 = core_normals[ib]
		LapSpy_field_foliage.lap("field_foliage:638")
		var nc: Vector3 = core_normals[ic]
		LapSpy_field_foliage.lap("field_foliage:639")
		var r1: float = _unit(seed, key, 607)
		LapSpy_field_foliage.lap("field_foliage:640")
		var r2: float = _unit(seed, key, 613)
		LapSpy_field_foliage.lap("field_foliage:641")
		var root_scale: float = sqrt(r1)
		LapSpy_field_foliage.lap("field_foliage:642")
		var b0: float = 1.0 - root_scale
		LapSpy_field_foliage.lap("field_foliage:643")
		var b1: float = r2 * root_scale
		LapSpy_field_foliage.lap("field_foliage:644")
		var b2: float = 1.0 - b0 - b1
		LapSpy_field_foliage.lap("field_foliage:645")
		var surface: Vector3 = pa * b0 + pb * b1 + pc * b2
		LapSpy_field_foliage.lap("field_foliage:646")
		var normal: Vector3 = na * b0 + nb * b1 + nc * b2
		LapSpy_field_foliage.lap("field_foliage:647")
		if normal.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:648")
			normal = (pc - pa).cross(pb - pa)
		LapSpy_field_foliage.lap("field_foliage:649")
		if normal.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:650")
			normal = Vector3.UP
		LapSpy_field_foliage.lap("field_foliage:651")
		normal = normal.normalized()
		LapSpy_field_foliage.lap("field_foliage:652")
		var hang_t: Vector3 = Vector3.DOWN - normal * Vector3.DOWN.dot(normal)
		LapSpy_field_foliage.lap("field_foliage:653")
		if hang_t.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:654")
			hang_t = normal.cross(Vector3.RIGHT)
		LapSpy_field_foliage.lap("field_foliage:655")
		if hang_t.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:656")
			hang_t = normal.cross(Vector3.FORWARD)
		LapSpy_field_foliage.lap("field_foliage:657")
		hang_t = hang_t.normalized()
		LapSpy_field_foliage.lap("field_foliage:658")
		var side_t: Vector3 = normal.cross(hang_t).normalized()
		LapSpy_field_foliage.lap("field_foliage:659")
		var azimuth: float = _unit(seed, key, 619) * TAU
		LapSpy_field_foliage.lap("field_foliage:660")
		var spread: float = 0.72 + 0.42 * _unit(seed, key, 631)
		LapSpy_field_foliage.lap("field_foliage:661")
		var hanging: float = 0.20 + 0.42 * _unit(seed, key, 641)
		LapSpy_field_foliage.lap("field_foliage:662")
		var tangent_dir: Vector3 = side_t * (cos(azimuth) * spread) \
			+ hang_t * (sin(azimuth) * spread * 0.86 - hanging)
		LapSpy_field_foliage.lap("field_foliage:664")
		var outward_bias: float = 0.17 + 0.15 * _unit(seed, key, 643)
		LapSpy_field_foliage.lap("field_foliage:665")
		var leaf_dir: Vector3 = tangent_dir + normal * outward_bias
		LapSpy_field_foliage.lap("field_foliage:666")
		if leaf_dir.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:667")
			leaf_dir = normal
		LapSpy_field_foliage.lap("field_foliage:668")
		leaf_dir = leaf_dir.normalized()
		LapSpy_field_foliage.lap("field_foliage:669")
		var length_roll: float = _unit(seed, key, 647)
		LapSpy_field_foliage.lap("field_foliage:670")
		var length: float = h * leaf_len_mul * (0.86 + 0.28 * length_roll)
		LapSpy_field_foliage.lap("field_foliage:671")
		var width: float = length * leaf_width_mul * (0.84 + 0.32 * _unit(seed, key, 653))
		LapSpy_field_foliage.lap("field_foliage:672")
		var root: Vector3 = surface + normal * (h * 0.004) \
			+ leaf_dir * (h * 0.004 * _unit(seed, key, 659))
		LapSpy_field_foliage.lap("field_foliage:674")
		var drop_limit: float = maxf(root.y - base - h * 0.02 - width * 0.34, 0.0)
		LapSpy_field_foliage.lap("field_foliage:675")
		if leaf_dir.y < -0.0001 and length * -leaf_dir.y > drop_limit:
			LapSpy_field_foliage.lap("field_foliage:676")
			var allowed: float = drop_limit / length
			LapSpy_field_foliage.lap("field_foliage:677")
			var horizontal: float = sqrt(maxf((1.0 - allowed * allowed) \
				/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
			LapSpy_field_foliage.lap("field_foliage:679")
			leaf_dir = Vector3(leaf_dir.x * horizontal, -allowed, leaf_dir.z * horizontal).normalized()
		LapSpy_field_foliage.lap("field_foliage:680")
		if leaf_dir.y > 0.0001:
			LapSpy_field_foliage.lap("field_foliage:681")
			var room: float = frame.end.y - root.y - width * 0.42
			LapSpy_field_foliage.lap("field_foliage:682")
			var allowed_up: float = clampf(room / maxf(length * leaf_dir.y, 0.000001), 0.0, 1.0)
			LapSpy_field_foliage.lap("field_foliage:683")
			if allowed_up < 1.0:
				LapSpy_field_foliage.lap("field_foliage:684")
				var flat: float = sqrt(maxf((1.0 - allowed_up * allowed_up) \
					/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
				LapSpy_field_foliage.lap("field_foliage:686")
				leaf_dir = Vector3(leaf_dir.x * flat, allowed_up, leaf_dir.z * flat).normalized()
		LapSpy_field_foliage.lap("field_foliage:687")
		var flat_pos: Vector2 = Vector2(surface.x - cx, surface.z - cz)
		LapSpy_field_foliage.lap("field_foliage:688")
		var outward: Vector3 = Vector3(flat_pos.x, 0.0, flat_pos.y)
		LapSpy_field_foliage.lap("field_foliage:689")
		if outward.length_squared() < 0.00000001:
			LapSpy_field_foliage.lap("field_foliage:690")
			outward = Vector3(1.0, 0.0, 0.0)
		LapSpy_field_foliage.lap("field_foliage:691")
		outward = outward.normalized()
		LapSpy_field_foliage.lap("field_foliage:692")
		var side_dir: Vector3 = Vector3(-outward.z, 0.0, outward.x)
		LapSpy_field_foliage.lap("field_foliage:693")
		var twist: float = (_unit(seed, key, 661) - 0.5) * 1.5
		LapSpy_field_foliage.lap("field_foliage:694")
		var soft_bias: Vector3 = normal * 0.52 + Vector3.UP * 0.58 + side_dir * (twist * 0.44)
		LapSpy_field_foliage.lap("field_foliage:695")
		var shade_base: Vector3 = _soft_leaf_normal(soft_bias, leaf_dir, outward, side_dir)
		LapSpy_field_foliage.lap("field_foliage:696")
		var leaf_normal: Vector3 = shade_base
		LapSpy_field_foliage.lap("field_foliage:697")
		if not rounded:
			LapSpy_field_foliage.lap("field_foliage:698")
			leaf_normal = (normal * 0.38 + Vector3.UP * 0.58 + side_dir * (twist * 0.52)).normalized()
			LapSpy_field_foliage.lap("field_foliage:699")
			if absf(leaf_dir.dot(leaf_normal)) > 0.92:
				LapSpy_field_foliage.lap("field_foliage:700")
				var alternate: Vector3 = leaf_dir.cross(side_dir)
				LapSpy_field_foliage.lap("field_foliage:701")
				if alternate.length_squared() < 0.0000000001:
					LapSpy_field_foliage.lap("field_foliage:702")
					alternate = leaf_dir.cross(Vector3.RIGHT)
				LapSpy_field_foliage.lap("field_foliage:703")
				leaf_normal = alternate.normalized()
		LapSpy_field_foliage.lap("field_foliage:704")
		var hf: float = clampf((surface.y - base) / maxf(h, 0.00001), 0.0, 1.0)
		LapSpy_field_foliage.lap("field_foliage:705")
		var rf: float = clampf(flat_pos.length() / maxf(maxf(rx, rz), 0.00001), 0.0, 1.0)
		LapSpy_field_foliage.lap("field_foliage:706")
		var exposure: float = clampf(hf * 0.52 + rf * 0.28 + normal.y * 0.22 \
			+ (_unit(seed, key, 673) - 0.5) * 0.24, 0.0, 1.0)
		LapSpy_field_foliage.lap("field_foliage:708")
		var tone: float = 0.78 + 0.36 * _unit(seed, key, 677)
		LapSpy_field_foliage.lap("field_foliage:709")
		var root_tone: float = tone * (0.78 + 0.24 * exposure)
		LapSpy_field_foliage.lap("field_foliage:710")
		var leaf_root_col: Color = _shade(leaf_dark.lerp(leaf_mid, 0.12 + 0.34 * exposure), root_tone)
		LapSpy_field_foliage.lap("field_foliage:711")
		var leaf_mid_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.10 + 0.50 * exposure), tone)
		LapSpy_field_foliage.lap("field_foliage:712")
		var leaf_tip_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.18 + 0.72 * exposure), tone)
		LapSpy_field_foliage.lap("field_foliage:713")
		if _unit(seed, key, 683) > 0.70:
			LapSpy_field_foliage.lap("field_foliage:714")
			leaf_tip_col = leaf_tip_col.lerp(leaf_warm, 0.28 + 0.22 * _unit(seed, key, 691))
		elif _unit(seed, key, 701) > 0.58:
			LapSpy_field_foliage.lap("field_foliage:716")
			leaf_tip_col = leaf_tip_col.lerp(_shade(leaf_highlight, 1.14), 0.34 + 0.30 * _unit(seed, key, 701))
		LapSpy_field_foliage.lap("field_foliage:717")
		var asym: float = (_unit(seed, key, 719) - 0.5) * 0.24
		LapSpy_field_foliage.lap("field_foliage:718")
		if not rounded:
			LapSpy_field_foliage.lap("field_foliage:719")
			asym = (_unit(seed, key, 719) - 0.5) * 0.12
		LapSpy_field_foliage.lap("field_foliage:720")
		var margin: float = (_unit(seed, key, 727) - 0.5) * 2.0
		LapSpy_field_foliage.lap("field_foliage:721")
		var fold: float = 0.16 + 0.28 * _unit(seed, key, 733)
		LapSpy_field_foliage.lap("field_foliage:722")
		if not rounded:
			LapSpy_field_foliage.lap("field_foliage:723")
			fold = 0.30 + 0.45 * _unit(seed, key, 733)
		LapSpy_field_foliage.lap("field_foliage:724")
		var straight_tip: Vector3 = root + leaf_dir * length
		LapSpy_field_foliage.lap("field_foliage:725")
		if rounded:
			LapSpy_field_foliage.lap("field_foliage:726")
			var droop_room: float = maxf(straight_tip.y - base - width * 0.10, 0.0)
			LapSpy_field_foliage.lap("field_foliage:727")
			var droop: float = minf(length * (0.08 + 0.16 * _unit(seed, key, 739)), droop_room)
			LapSpy_field_foliage.lap("field_foliage:728")
			var t1: float = 0.25 + 0.07 * _unit(seed, key, 743)
			LapSpy_field_foliage.lap("field_foliage:729")
			var t2: float = 0.66 + 0.08 * _unit(seed, key, 751)
			LapSpy_field_foliage.lap("field_foliage:730")
			_add_rounded_leaf(g, root, straight_tip, width, fold, leaf_normal, shade_base,
				leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin, t1, t2, droop)
		else:
			LapSpy_field_foliage.lap("field_foliage:733")
			_add_brush_diamond(g, root, straight_tip, width, fold, leaf_normal, shade_base,
				leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin)
	LapSpy_field_foliage.lap("field_foliage:735")
	return g.arrays()

static func _dense_wrap(core: Array, frame: AABB, seed: int, leaves: Vector3, rounded: bool,
		dry: bool, leaf: Color, share: float, salt: int) -> Array:
	LapSpy_field_foliage.lap("field_foliage:739")
	return _crown_wrap(core, frame, seed, int(leaves.x), rounded, leaves.y, leaves.z, dry, leaf, share, salt)

static func _cover(leaves: Vector3) -> float:
	LapSpy_field_foliage.lap("field_foliage:742")
	return leaves.x * leaves.y * leaves.y * leaves.z

static func _stood_in(shell: Array, core: Array, leaves: Vector3) -> Array:
	LapSpy_field_foliage.lap("field_foliage:745")
	var missing: float = clampf(1.0 - _cover(leaves) / _cover(DENSE_NEAR), 0.0, 1.0)
	LapSpy_field_foliage.lap("field_foliage:746")
	var lift: float = lerpf(1.0, _mean_tone(shell) / _mean_tone(core), missing)
	LapSpy_field_foliage.lap("field_foliage:747")
	var lifted: PackedColorArray = PackedColorArray()
	LapSpy_field_foliage.lap("field_foliage:748")
	for colour: Color in (core[Mesh.ARRAY_COLOR] as PackedColorArray):
		LapSpy_field_foliage.lap("field_foliage:749")
		lifted.append(_encode(_shade(colour.srgb_to_linear(), lift)))
	LapSpy_field_foliage.lap("field_foliage:750")
	var standing: Array = core.duplicate()
	LapSpy_field_foliage.lap("field_foliage:751")
	standing[Mesh.ARRAY_COLOR] = lifted
	LapSpy_field_foliage.lap("field_foliage:752")
	return _with_core(shell, standing)

static func _mean_tone(arrays: Array) -> float:
	LapSpy_field_foliage.lap("field_foliage:755")
	var total: float = 0.0
	LapSpy_field_foliage.lap("field_foliage:756")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	LapSpy_field_foliage.lap("field_foliage:757")
	for colour: Color in colours:
		LapSpy_field_foliage.lap("field_foliage:758")
		total += colour.srgb_to_linear().get_luminance()
	LapSpy_field_foliage.lap("field_foliage:759")
	return total / float(maxi(colours.size(), 1))

static func _with_core(shell: Array, core: Array) -> Array:
	LapSpy_field_foliage.lap("field_foliage:762")
	var points: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	LapSpy_field_foliage.lap("field_foliage:763")
	var offset: int = points.size()
	LapSpy_field_foliage.lap("field_foliage:764")
	points.append_array((core[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	LapSpy_field_foliage.lap("field_foliage:765")
	shell[Mesh.ARRAY_VERTEX] = points
	LapSpy_field_foliage.lap("field_foliage:766")
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	LapSpy_field_foliage.lap("field_foliage:767")
	normals.append_array((core[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	LapSpy_field_foliage.lap("field_foliage:768")
	shell[Mesh.ARRAY_NORMAL] = normals
	LapSpy_field_foliage.lap("field_foliage:769")
	var colours: PackedColorArray = shell[Mesh.ARRAY_COLOR]
	LapSpy_field_foliage.lap("field_foliage:770")
	colours.append_array((core[Mesh.ARRAY_COLOR] as PackedColorArray))
	LapSpy_field_foliage.lap("field_foliage:771")
	shell[Mesh.ARRAY_COLOR] = colours
	LapSpy_field_foliage.lap("field_foliage:772")
	var indices: PackedInt32Array = shell[Mesh.ARRAY_INDEX]
	LapSpy_field_foliage.lap("field_foliage:773")
	for index: int in (core[Mesh.ARRAY_INDEX] as PackedInt32Array):
		LapSpy_field_foliage.lap("field_foliage:774")
		indices.append(offset + index)
	LapSpy_field_foliage.lap("field_foliage:775")
	shell[Mesh.ARRAY_INDEX] = indices
	LapSpy_field_foliage.lap("field_foliage:776")
	return shell

static func _add_ribbon(g: Geometry, root: Vector3, out_dir: Vector3, side: Vector3, length: float, width: float,
		rise: float, reach: float, curl: float, segments: int, normal_base: Vector3, root_col: Color,
		mid_col: Color, tip_col: Color) -> void:
	LapSpy_field_foliage.lap("field_foliage:781")
	var first: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:782")
	for s: int in range(segments):
		LapSpy_field_foliage.lap("field_foliage:783")
		var t: float = float(s) / float(segments)
		LapSpy_field_foliage.lap("field_foliage:784")
		var center: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, t)
		LapSpy_field_foliage.lap("field_foliage:785")
		var half: float = width * 0.5 * pow(1.0 - t, 0.55)
		LapSpy_field_foliage.lap("field_foliage:786")
		var normal: Vector3 = (normal_base + Vector3.UP * (0.12 * t) + out_dir * (0.10 * t)).normalized()
		LapSpy_field_foliage.lap("field_foliage:787")
		var colour: Color = _ramp(root_col, mid_col, tip_col, t)
		LapSpy_field_foliage.lap("field_foliage:788")
		g.points.append(center - side * half)
		LapSpy_field_foliage.lap("field_foliage:789")
		g.points.append(center + side * half)
		LapSpy_field_foliage.lap("field_foliage:790")
		g.normals.append(normal)
		LapSpy_field_foliage.lap("field_foliage:791")
		g.normals.append(normal)
		LapSpy_field_foliage.lap("field_foliage:792")
		g.colours.append(_encode(_shade(colour, 0.94)))
		LapSpy_field_foliage.lap("field_foliage:793")
		g.colours.append(_encode(_shade(colour, 1.04)))
	LapSpy_field_foliage.lap("field_foliage:794")
	var tip: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 1.0)
	LapSpy_field_foliage.lap("field_foliage:795")
	var tip_normal: Vector3 = (normal_base + Vector3.UP * 0.12 + out_dir * 0.10).normalized()
	LapSpy_field_foliage.lap("field_foliage:796")
	g.points.append(tip)
	LapSpy_field_foliage.lap("field_foliage:797")
	g.normals.append(tip_normal)
	LapSpy_field_foliage.lap("field_foliage:798")
	g.colours.append(_encode(tip_col))
	LapSpy_field_foliage.lap("field_foliage:799")
	for s: int in range(segments - 1):
		LapSpy_field_foliage.lap("field_foliage:800")
		var a: int = first + s * 2
		LapSpy_field_foliage.lap("field_foliage:801")
		var b: int = a + 1
		LapSpy_field_foliage.lap("field_foliage:802")
		var c: int = a + 2
		LapSpy_field_foliage.lap("field_foliage:803")
		var d: int = c + 1
		LapSpy_field_foliage.lap("field_foliage:804")
		g.indices.append(a)
		LapSpy_field_foliage.lap("field_foliage:805")
		g.indices.append(b)
		LapSpy_field_foliage.lap("field_foliage:806")
		g.indices.append(d)
		LapSpy_field_foliage.lap("field_foliage:807")
		g.indices.append(a)
		LapSpy_field_foliage.lap("field_foliage:808")
		g.indices.append(d)
		LapSpy_field_foliage.lap("field_foliage:809")
		g.indices.append(c)
		LapSpy_field_foliage.lap("field_foliage:810")
		g.indices.append(a)
		LapSpy_field_foliage.lap("field_foliage:811")
		g.indices.append(d)
		LapSpy_field_foliage.lap("field_foliage:812")
		g.indices.append(b)
		LapSpy_field_foliage.lap("field_foliage:813")
		g.indices.append(a)
		LapSpy_field_foliage.lap("field_foliage:814")
		g.indices.append(c)
		LapSpy_field_foliage.lap("field_foliage:815")
		g.indices.append(d)
	LapSpy_field_foliage.lap("field_foliage:816")
	var l: int = first + (segments - 1) * 2
	LapSpy_field_foliage.lap("field_foliage:817")
	var r: int = l + 1
	LapSpy_field_foliage.lap("field_foliage:818")
	var t_index: int = first + segments * 2
	LapSpy_field_foliage.lap("field_foliage:819")
	g.indices.append(l)
	LapSpy_field_foliage.lap("field_foliage:820")
	g.indices.append(r)
	LapSpy_field_foliage.lap("field_foliage:821")
	g.indices.append(t_index)
	LapSpy_field_foliage.lap("field_foliage:822")
	g.indices.append(l)
	LapSpy_field_foliage.lap("field_foliage:823")
	g.indices.append(t_index)
	LapSpy_field_foliage.lap("field_foliage:824")
	g.indices.append(r)

static func _add_leaf(g: Geometry, root: Vector3, tip: Vector3, width: float, fold: float, normal: Vector3,
		root_col: Color, tip_col: Color, asym: float) -> void:
	LapSpy_field_foliage.lap("field_foliage:828")
	var axis: Vector3 = tip - root
	LapSpy_field_foliage.lap("field_foliage:829")
	var length: float = axis.length()
	LapSpy_field_foliage.lap("field_foliage:830")
	if length < 0.0000001:
		LapSpy_field_foliage.lap("field_foliage:831")
		return
	LapSpy_field_foliage.lap("field_foliage:832")
	var direction: Vector3 = axis / length
	LapSpy_field_foliage.lap("field_foliage:833")
	var lateral: Vector3 = direction.cross(normal)
	LapSpy_field_foliage.lap("field_foliage:834")
	if lateral.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:835")
		lateral = direction.cross(Vector3.RIGHT)
		LapSpy_field_foliage.lap("field_foliage:836")
		if lateral.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:837")
			lateral = direction.cross(Vector3.FORWARD)
	LapSpy_field_foliage.lap("field_foliage:838")
	lateral = lateral.normalized()
	LapSpy_field_foliage.lap("field_foliage:839")
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:840")
	if fold_dir.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:841")
		fold_dir = lateral.cross(direction)
	LapSpy_field_foliage.lap("field_foliage:842")
	fold_dir = fold_dir.normalized()
	LapSpy_field_foliage.lap("field_foliage:843")
	var left_pos: Vector3 = root + direction * (length * (0.46 + asym)) - lateral * (width * 0.45) \
		+ fold_dir * (fold * width * 0.55)
	LapSpy_field_foliage.lap("field_foliage:845")
	var right_pos: Vector3 = root + direction * (length * (0.54 - asym)) + lateral * (width * 0.55) \
		+ fold_dir * (fold * width * 0.45)
	LapSpy_field_foliage.lap("field_foliage:847")
	var mid_col: Color = _encode(_shade(root_col.lerp(tip_col, 0.55), 1.0))
	LapSpy_field_foliage.lap("field_foliage:848")
	var first: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:849")
	g.points.append(root)
	LapSpy_field_foliage.lap("field_foliage:850")
	g.points.append(left_pos)
	LapSpy_field_foliage.lap("field_foliage:851")
	g.points.append(right_pos)
	LapSpy_field_foliage.lap("field_foliage:852")
	g.points.append(tip)
	LapSpy_field_foliage.lap("field_foliage:853")
	for _i: int in range(4):
		LapSpy_field_foliage.lap("field_foliage:854")
		g.normals.append(normal)
	LapSpy_field_foliage.lap("field_foliage:855")
	g.colours.append(_encode(root_col))
	LapSpy_field_foliage.lap("field_foliage:856")
	g.colours.append(mid_col)
	LapSpy_field_foliage.lap("field_foliage:857")
	g.colours.append(mid_col)
	LapSpy_field_foliage.lap("field_foliage:858")
	g.colours.append(_encode(tip_col))
	LapSpy_field_foliage.lap("field_foliage:859")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:860")
	g.indices.append(first + 1)
	LapSpy_field_foliage.lap("field_foliage:861")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:862")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:863")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:864")
	g.indices.append(first + 2)
	LapSpy_field_foliage.lap("field_foliage:865")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:866")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:867")
	g.indices.append(first + 1)
	LapSpy_field_foliage.lap("field_foliage:868")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:869")
	g.indices.append(first + 2)
	LapSpy_field_foliage.lap("field_foliage:870")
	g.indices.append(first + 3)

static func _soft_leaf_normal(bias: Vector3, direction: Vector3, outward: Vector3,
		side_dir: Vector3) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:874")
	var projected: Vector3 = bias - direction * bias.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:875")
	if projected.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:876")
		projected = Vector3.UP - direction * direction.y
	LapSpy_field_foliage.lap("field_foliage:877")
	if projected.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:878")
		projected = outward - direction * outward.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:879")
	if projected.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:880")
		projected = side_dir - direction * side_dir.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:881")
	if projected.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:882")
		projected = direction.cross(Vector3.RIGHT)
	LapSpy_field_foliage.lap("field_foliage:883")
	if projected.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:884")
		return Vector3.UP
	LapSpy_field_foliage.lap("field_foliage:885")
	var normal: Vector3 = projected.normalized()
	LapSpy_field_foliage.lap("field_foliage:886")
	if normal.y < 0.0:
		LapSpy_field_foliage.lap("field_foliage:887")
		normal = -normal
	LapSpy_field_foliage.lap("field_foliage:888")
	return normal

static func _leaf_fan_normal(base: Vector3, direction: Vector3, lateral: Vector3, side: float,
		row: float) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:892")
	var normal: Vector3 = base + lateral * (side * 0.24 * row) + direction * (0.10 * (row - 0.45))
	LapSpy_field_foliage.lap("field_foliage:893")
	if normal.y < 0.30:
		LapSpy_field_foliage.lap("field_foliage:894")
		normal.y = 0.30
	LapSpy_field_foliage.lap("field_foliage:895")
	if normal.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:896")
		return Vector3.UP
	LapSpy_field_foliage.lap("field_foliage:897")
	return normal.normalized()

static func _add_double_triangle(g: Geometry, a: int, b: int, c: int) -> void:
	LapSpy_field_foliage.lap("field_foliage:900")
	g.indices.append(a)
	LapSpy_field_foliage.lap("field_foliage:901")
	g.indices.append(b)
	LapSpy_field_foliage.lap("field_foliage:902")
	g.indices.append(c)
	LapSpy_field_foliage.lap("field_foliage:903")
	g.indices.append(a)
	LapSpy_field_foliage.lap("field_foliage:904")
	g.indices.append(c)
	LapSpy_field_foliage.lap("field_foliage:905")
	g.indices.append(b)

static func _add_rounded_leaf(g: Geometry, root: Vector3, straight_tip: Vector3, width: float,
		fold: float, normal: Vector3, shade_base: Vector3, root_col: Color, mid_col: Color,
		tip_col: Color, asym: float, margin: float, t1: float, t2: float, droop: float) -> void:
	LapSpy_field_foliage.lap("field_foliage:910")
	var axis: Vector3 = straight_tip - root
	LapSpy_field_foliage.lap("field_foliage:911")
	var length: float = axis.length()
	LapSpy_field_foliage.lap("field_foliage:912")
	if length < 0.0000001:
		LapSpy_field_foliage.lap("field_foliage:913")
		return
	LapSpy_field_foliage.lap("field_foliage:914")
	var direction: Vector3 = axis / length
	LapSpy_field_foliage.lap("field_foliage:915")
	var lateral: Vector3 = direction.cross(normal)
	LapSpy_field_foliage.lap("field_foliage:916")
	if lateral.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:917")
		lateral = direction.cross(Vector3.RIGHT)
		LapSpy_field_foliage.lap("field_foliage:918")
		if lateral.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:919")
			lateral = direction.cross(Vector3.FORWARD)
	LapSpy_field_foliage.lap("field_foliage:920")
	lateral = lateral.normalized()
	LapSpy_field_foliage.lap("field_foliage:921")
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:922")
	if fold_dir.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:923")
		fold_dir = lateral.cross(direction)
	LapSpy_field_foliage.lap("field_foliage:924")
	fold_dir = fold_dir.normalized()
	LapSpy_field_foliage.lap("field_foliage:925")
	if fold_dir.y < 0.0:
		LapSpy_field_foliage.lap("field_foliage:926")
		fold_dir = -fold_dir
	LapSpy_field_foliage.lap("field_foliage:927")
	var round1: float = sqrt(maxf(t1 * (1.0 - t1), 0.000001))
	LapSpy_field_foliage.lap("field_foliage:928")
	var round2: float = sqrt(maxf(t2 * (1.0 - t2), 0.000001))
	LapSpy_field_foliage.lap("field_foliage:929")
	var half1: float = width * round1
	LapSpy_field_foliage.lap("field_foliage:930")
	var half2: float = width * round2
	LapSpy_field_foliage.lap("field_foliage:931")
	var row1: Vector3 = root + direction * (length * t1) - Vector3.UP * (droop * t1 * t1)
	LapSpy_field_foliage.lap("field_foliage:932")
	var row2: Vector3 = root + direction * (length * t2) - Vector3.UP * (droop * t2 * t2)
	LapSpy_field_foliage.lap("field_foliage:933")
	var tip_pos: Vector3 = straight_tip - Vector3.UP * droop
	LapSpy_field_foliage.lap("field_foliage:934")
	var shift1: Vector3 = lateral * (width * 0.10 * asym)
	LapSpy_field_foliage.lap("field_foliage:935")
	var shift2: Vector3 = lateral * (-width * 0.08 * asym)
	LapSpy_field_foliage.lap("field_foliage:936")
	var fold1: float = fold * width * 0.30
	LapSpy_field_foliage.lap("field_foliage:937")
	var fold2: float = fold * width * 0.24
	LapSpy_field_foliage.lap("field_foliage:938")
	var left1_pos: Vector3 = row1 + shift1 - lateral * (half1 * (1.0 + asym)) + fold_dir * fold1
	LapSpy_field_foliage.lap("field_foliage:939")
	var right1_pos: Vector3 = row1 + shift1 + lateral * (half1 * (1.0 - asym)) + fold_dir * (fold1 * 0.86)
	LapSpy_field_foliage.lap("field_foliage:940")
	var left2_pos: Vector3 = row2 + shift2 - lateral * (half2 * (1.0 - asym * 0.75)) + fold_dir * fold2
	LapSpy_field_foliage.lap("field_foliage:941")
	var right2_pos: Vector3 = row2 + shift2 + lateral * (half2 * (1.0 + asym * 0.75)) + fold_dir * (fold2 * 0.82)
	LapSpy_field_foliage.lap("field_foliage:942")
	var row1_col: Color = root_col.lerp(mid_col, 0.58)
	LapSpy_field_foliage.lap("field_foliage:943")
	var row2_col: Color = mid_col.lerp(tip_col, 0.58)
	LapSpy_field_foliage.lap("field_foliage:944")
	var left1_col: Color = _shade(row1_col.lerp(tip_col, 0.08 * maxf(margin, 0.0)), 1.0 + 0.08 * margin)
	LapSpy_field_foliage.lap("field_foliage:945")
	var right1_col: Color = _shade(row1_col.lerp(tip_col, 0.08 * maxf(-margin, 0.0)), 1.0 - 0.08 * margin)
	LapSpy_field_foliage.lap("field_foliage:946")
	var left2_col: Color = _shade(row2_col.lerp(tip_col, 0.05 * maxf(margin, 0.0)), 1.0 + 0.06 * margin)
	LapSpy_field_foliage.lap("field_foliage:947")
	var right2_col: Color = _shade(row2_col.lerp(tip_col, 0.05 * maxf(-margin, 0.0)), 1.0 - 0.06 * margin)
	LapSpy_field_foliage.lap("field_foliage:948")
	var first: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:949")
	g.points.append(root)
	LapSpy_field_foliage.lap("field_foliage:950")
	g.points.append(left1_pos)
	LapSpy_field_foliage.lap("field_foliage:951")
	g.points.append(right1_pos)
	LapSpy_field_foliage.lap("field_foliage:952")
	g.points.append(left2_pos)
	LapSpy_field_foliage.lap("field_foliage:953")
	g.points.append(right2_pos)
	LapSpy_field_foliage.lap("field_foliage:954")
	g.points.append(tip_pos)
	LapSpy_field_foliage.lap("field_foliage:955")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.25))
	LapSpy_field_foliage.lap("field_foliage:956")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.65))
	LapSpy_field_foliage.lap("field_foliage:957")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.65))
	LapSpy_field_foliage.lap("field_foliage:958")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.95))
	LapSpy_field_foliage.lap("field_foliage:959")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.95))
	LapSpy_field_foliage.lap("field_foliage:960")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.40))
	LapSpy_field_foliage.lap("field_foliage:961")
	g.colours.append(_encode(root_col))
	LapSpy_field_foliage.lap("field_foliage:962")
	g.colours.append(_encode(left1_col))
	LapSpy_field_foliage.lap("field_foliage:963")
	g.colours.append(_encode(right1_col))
	LapSpy_field_foliage.lap("field_foliage:964")
	g.colours.append(_encode(left2_col))
	LapSpy_field_foliage.lap("field_foliage:965")
	g.colours.append(_encode(right2_col))
	LapSpy_field_foliage.lap("field_foliage:966")
	g.colours.append(_encode(tip_col))
	LapSpy_field_foliage.lap("field_foliage:967")
	_add_double_triangle(g, first, first + 1, first + 2)
	LapSpy_field_foliage.lap("field_foliage:968")
	_add_double_triangle(g, first + 1, first + 2, first + 4)
	LapSpy_field_foliage.lap("field_foliage:969")
	_add_double_triangle(g, first + 1, first + 4, first + 3)
	LapSpy_field_foliage.lap("field_foliage:970")
	_add_double_triangle(g, first + 3, first + 4, first + 5)

static func _add_brush_diamond(g: Geometry, root: Vector3, tip: Vector3, width: float, fold: float,
		normal: Vector3, shade_base: Vector3, root_col: Color, mid_col: Color, tip_col: Color,
		asym: float, margin: float) -> void:
	LapSpy_field_foliage.lap("field_foliage:975")
	var axis: Vector3 = tip - root
	LapSpy_field_foliage.lap("field_foliage:976")
	var length: float = axis.length()
	LapSpy_field_foliage.lap("field_foliage:977")
	if length < 0.0000001:
		LapSpy_field_foliage.lap("field_foliage:978")
		return
	LapSpy_field_foliage.lap("field_foliage:979")
	var direction: Vector3 = axis / length
	LapSpy_field_foliage.lap("field_foliage:980")
	var lateral: Vector3 = direction.cross(normal)
	LapSpy_field_foliage.lap("field_foliage:981")
	if lateral.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:982")
		lateral = direction.cross(Vector3.RIGHT)
		LapSpy_field_foliage.lap("field_foliage:983")
		if lateral.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:984")
			lateral = direction.cross(Vector3.FORWARD)
	LapSpy_field_foliage.lap("field_foliage:985")
	lateral = lateral.normalized()
	LapSpy_field_foliage.lap("field_foliage:986")
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	LapSpy_field_foliage.lap("field_foliage:987")
	if fold_dir.length_squared() < 0.0000000001:
		LapSpy_field_foliage.lap("field_foliage:988")
		fold_dir = lateral.cross(direction)
	LapSpy_field_foliage.lap("field_foliage:989")
	fold_dir = fold_dir.normalized()
	LapSpy_field_foliage.lap("field_foliage:990")
	var left_pos: Vector3 = root + direction * (length * (0.46 + asym)) - lateral * (width * 0.45) \
		+ fold_dir * (fold * width * 0.55)
	LapSpy_field_foliage.lap("field_foliage:992")
	var right_pos: Vector3 = root + direction * (length * (0.54 - asym)) + lateral * (width * 0.55) \
		+ fold_dir * (fold * width * 0.45)
	LapSpy_field_foliage.lap("field_foliage:994")
	var row_col: Color = root_col.lerp(mid_col, 0.65)
	LapSpy_field_foliage.lap("field_foliage:995")
	var left_col: Color = _shade(row_col.lerp(tip_col, 0.08 * maxf(margin, 0.0)), 1.0 + 0.08 * margin)
	LapSpy_field_foliage.lap("field_foliage:996")
	var right_col: Color = _shade(row_col.lerp(tip_col, 0.08 * maxf(-margin, 0.0)), 1.0 - 0.08 * margin)
	LapSpy_field_foliage.lap("field_foliage:997")
	var first: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:998")
	g.points.append(root)
	LapSpy_field_foliage.lap("field_foliage:999")
	g.points.append(left_pos)
	LapSpy_field_foliage.lap("field_foliage:1000")
	g.points.append(right_pos)
	LapSpy_field_foliage.lap("field_foliage:1001")
	g.points.append(tip)
	LapSpy_field_foliage.lap("field_foliage:1002")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.20))
	LapSpy_field_foliage.lap("field_foliage:1003")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.70))
	LapSpy_field_foliage.lap("field_foliage:1004")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.70))
	LapSpy_field_foliage.lap("field_foliage:1005")
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.35))
	LapSpy_field_foliage.lap("field_foliage:1006")
	g.colours.append(_encode(root_col))
	LapSpy_field_foliage.lap("field_foliage:1007")
	g.colours.append(_encode(left_col))
	LapSpy_field_foliage.lap("field_foliage:1008")
	g.colours.append(_encode(right_col))
	LapSpy_field_foliage.lap("field_foliage:1009")
	g.colours.append(_encode(tip_col))
	LapSpy_field_foliage.lap("field_foliage:1010")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:1011")
	g.indices.append(first + 1)
	LapSpy_field_foliage.lap("field_foliage:1012")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:1013")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:1014")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:1015")
	g.indices.append(first + 1)
	LapSpy_field_foliage.lap("field_foliage:1016")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:1017")
	g.indices.append(first + 3)
	LapSpy_field_foliage.lap("field_foliage:1018")
	g.indices.append(first + 2)
	LapSpy_field_foliage.lap("field_foliage:1019")
	g.indices.append(first)
	LapSpy_field_foliage.lap("field_foliage:1020")
	g.indices.append(first + 2)
	LapSpy_field_foliage.lap("field_foliage:1021")
	g.indices.append(first + 3)

static func _add_twig(g: Geometry, path: PackedVector3Array, r_root: float, r_tip: float, normal_bias: Vector3,
		root_col: Color, tip_col: Color) -> void:
	LapSpy_field_foliage.lap("field_foliage:1025")
	var count: int = path.size()
	LapSpy_field_foliage.lap("field_foliage:1026")
	if count < 2:
		LapSpy_field_foliage.lap("field_foliage:1027")
		return
	LapSpy_field_foliage.lap("field_foliage:1028")
	var first: int = g.points.size()
	LapSpy_field_foliage.lap("field_foliage:1029")
	for i: int in range(count):
		LapSpy_field_foliage.lap("field_foliage:1030")
		var t: float = float(i) / float(count - 1)
		LapSpy_field_foliage.lap("field_foliage:1031")
		var tangent: Vector3
		LapSpy_field_foliage.lap("field_foliage:1032")
		if i == 0:
			LapSpy_field_foliage.lap("field_foliage:1033")
			tangent = path[1] - path[0]
		elif i == count - 1:
			LapSpy_field_foliage.lap("field_foliage:1035")
			tangent = path[i] - path[i - 1]
		else:
			LapSpy_field_foliage.lap("field_foliage:1037")
			tangent = path[i + 1] - path[i - 1]
		LapSpy_field_foliage.lap("field_foliage:1038")
		if tangent.length_squared() < 0.0000000001:
			LapSpy_field_foliage.lap("field_foliage:1039")
			tangent = Vector3.UP
		LapSpy_field_foliage.lap("field_foliage:1040")
		tangent = tangent.normalized()
		LapSpy_field_foliage.lap("field_foliage:1041")
		var reference: Vector3 = Vector3.UP if absf(tangent.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		LapSpy_field_foliage.lap("field_foliage:1042")
		var u: Vector3 = tangent.cross(reference).normalized()
		LapSpy_field_foliage.lap("field_foliage:1043")
		var v: Vector3 = tangent.cross(u).normalized()
		LapSpy_field_foliage.lap("field_foliage:1044")
		var radius: float = lerpf(r_root, r_tip, t)
		LapSpy_field_foliage.lap("field_foliage:1045")
		var colour: Color = _encode(_shade(root_col.lerp(tip_col, t), 0.86 + 0.22 * t))
		LapSpy_field_foliage.lap("field_foliage:1046")
		for k: int in range(3):
			LapSpy_field_foliage.lap("field_foliage:1047")
			var angle: float = TAU * float(k) / 3.0
			LapSpy_field_foliage.lap("field_foliage:1048")
			var radial: Vector3 = u * cos(angle) + v * sin(angle)
			LapSpy_field_foliage.lap("field_foliage:1049")
			g.points.append(path[i] + radial * radius)
			LapSpy_field_foliage.lap("field_foliage:1050")
			g.normals.append((radial * 0.62 + normal_bias * 0.55 + Vector3.UP * 0.28).normalized())
			LapSpy_field_foliage.lap("field_foliage:1051")
			g.colours.append(colour)
	LapSpy_field_foliage.lap("field_foliage:1052")
	for i: int in range(count - 1):
		LapSpy_field_foliage.lap("field_foliage:1053")
		var base_i: int = first + i * 3
		LapSpy_field_foliage.lap("field_foliage:1054")
		var next_i: int = first + (i + 1) * 3
		LapSpy_field_foliage.lap("field_foliage:1055")
		for k: int in range(3):
			LapSpy_field_foliage.lap("field_foliage:1056")
			var k_next: int = (k + 1) % 3
			LapSpy_field_foliage.lap("field_foliage:1057")
			var a: int = base_i + k
			LapSpy_field_foliage.lap("field_foliage:1058")
			var b: int = base_i + k_next
			LapSpy_field_foliage.lap("field_foliage:1059")
			var c: int = next_i + k
			LapSpy_field_foliage.lap("field_foliage:1060")
			var d: int = next_i + k_next
			LapSpy_field_foliage.lap("field_foliage:1061")
			g.indices.append(a)
			LapSpy_field_foliage.lap("field_foliage:1062")
			g.indices.append(b)
			LapSpy_field_foliage.lap("field_foliage:1063")
			g.indices.append(d)
			LapSpy_field_foliage.lap("field_foliage:1064")
			g.indices.append(a)
			LapSpy_field_foliage.lap("field_foliage:1065")
			g.indices.append(d)
			LapSpy_field_foliage.lap("field_foliage:1066")
			g.indices.append(c)

static func _ribbon_spine(root: Vector3, out_dir: Vector3, side: Vector3, length: float, rise: float, reach: float,
		curl: float, t: float) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:1070")
	return root + Vector3.UP * (length * rise * t) + out_dir * (length * reach * pow(t, 1.65)) \
		+ side * (length * curl * t * t)

static func _along(path: PackedVector3Array, t: float) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:1074")
	var count: int = path.size()
	LapSpy_field_foliage.lap("field_foliage:1075")
	if count <= 1:
		LapSpy_field_foliage.lap("field_foliage:1076")
		return path[0] if count == 1 else Vector3.ZERO
	LapSpy_field_foliage.lap("field_foliage:1077")
	var span: float = clampf(t, 0.0, 1.0) * float(count - 1)
	LapSpy_field_foliage.lap("field_foliage:1078")
	var index: int = mini(int(floor(span)), count - 2)
	LapSpy_field_foliage.lap("field_foliage:1079")
	return path[index].lerp(path[index + 1], span - float(index))

static func _remap_skeleton(point: Vector3, center_x: float, center_z: float, origin_x: float, origin_z: float,
		base: float, low_y: float, scale: Vector3) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:1083")
	return Vector3((point.x - center_x) * scale.x + origin_x,
		base + (point.y - low_y) * scale.y, (point.z - center_z) * scale.z + origin_z)

static func _quad(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
	LapSpy_field_foliage.lap("field_foliage:1087")
	var u: float = 1.0 - t
	LapSpy_field_foliage.lap("field_foliage:1088")
	return p0 * (u * u) + p1 * (2.0 * u * t) + p2 * (t * t)

static func _fit(arrays: Array, frame: AABB) -> Array:
	LapSpy_field_foliage.lap("field_foliage:1091")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_field_foliage.lap("field_foliage:1092")
	if points.is_empty():
		LapSpy_field_foliage.lap("field_foliage:1093")
		return arrays
	LapSpy_field_foliage.lap("field_foliage:1094")
	var low: Vector3 = points[0]
	LapSpy_field_foliage.lap("field_foliage:1095")
	var high: Vector3 = points[0]
	LapSpy_field_foliage.lap("field_foliage:1096")
	for p: Vector3 in points:
		LapSpy_field_foliage.lap("field_foliage:1097")
		low = low.min(p)
		LapSpy_field_foliage.lap("field_foliage:1098")
		high = high.max(p)
	LapSpy_field_foliage.lap("field_foliage:1099")
	var size: Vector3 = high - low
	LapSpy_field_foliage.lap("field_foliage:1100")
	var scale := Vector3(frame.size.x / maxf(size.x, 0.000001), frame.size.y / maxf(size.y, 0.000001),
		frame.size.z / maxf(size.z, 0.000001))
	LapSpy_field_foliage.lap("field_foliage:1102")
	for i: int in range(points.size()):
		LapSpy_field_foliage.lap("field_foliage:1103")
		var p: Vector3 = points[i] - low
		LapSpy_field_foliage.lap("field_foliage:1104")
		points[i] = Vector3(p.x * scale.x, p.y * scale.y, p.z * scale.z) + frame.position
	LapSpy_field_foliage.lap("field_foliage:1105")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_field_foliage.lap("field_foliage:1106")
	return arrays

static func _shares(total: int, groups: int, seed: int, salt: int) -> PackedInt32Array:
	LapSpy_field_foliage.lap("field_foliage:1109")
	var counts := PackedInt32Array()
	LapSpy_field_foliage.lap("field_foliage:1110")
	if groups <= 0:
		LapSpy_field_foliage.lap("field_foliage:1111")
		return counts
	LapSpy_field_foliage.lap("field_foliage:1112")
	counts.resize(groups)
	LapSpy_field_foliage.lap("field_foliage:1113")
	var floor_each: int = 1 if total >= groups else 0
	LapSpy_field_foliage.lap("field_foliage:1114")
	for i: int in range(groups):
		LapSpy_field_foliage.lap("field_foliage:1115")
		counts[i] = floor_each
	LapSpy_field_foliage.lap("field_foliage:1116")
	var remaining: int = total - floor_each * groups
	LapSpy_field_foliage.lap("field_foliage:1117")
	var weights := PackedFloat32Array()
	LapSpy_field_foliage.lap("field_foliage:1118")
	weights.resize(groups)
	LapSpy_field_foliage.lap("field_foliage:1119")
	var sum: float = 0.0
	LapSpy_field_foliage.lap("field_foliage:1120")
	for i: int in range(groups):
		LapSpy_field_foliage.lap("field_foliage:1121")
		var w: float = 0.65 + 0.70 * _unit(seed, i, salt)
		LapSpy_field_foliage.lap("field_foliage:1122")
		weights[i] = w
		LapSpy_field_foliage.lap("field_foliage:1123")
		sum += w
	LapSpy_field_foliage.lap("field_foliage:1124")
	var left: int = remaining
	LapSpy_field_foliage.lap("field_foliage:1125")
	for i: int in range(groups):
		LapSpy_field_foliage.lap("field_foliage:1126")
		var portion: int = int(floor(float(remaining) * weights[i] / maxf(sum, 0.0001)))
		LapSpy_field_foliage.lap("field_foliage:1127")
		counts[i] += portion
		LapSpy_field_foliage.lap("field_foliage:1128")
		left -= portion
	LapSpy_field_foliage.lap("field_foliage:1129")
	var at: int = int(floor(_unit(seed, 0, salt + 1) * float(groups))) % groups
	LapSpy_field_foliage.lap("field_foliage:1130")
	while left > 0:
		LapSpy_field_foliage.lap("field_foliage:1131")
		counts[at % groups] += 1
		LapSpy_field_foliage.lap("field_foliage:1132")
		left -= 1
		LapSpy_field_foliage.lap("field_foliage:1133")
		at += 1
	LapSpy_field_foliage.lap("field_foliage:1134")
	return counts

static func _ramp(root_col: Color, mid_col: Color, tip_col: Color, t: float) -> Color:
	LapSpy_field_foliage.lap("field_foliage:1137")
	if t <= 0.45:
		LapSpy_field_foliage.lap("field_foliage:1138")
		return _mix(root_col, mid_col, t / 0.45)
	LapSpy_field_foliage.lap("field_foliage:1139")
	return _mix(mid_col, tip_col, clampf((t - 0.45) / 0.55, 0.0, 1.0))

static func _mix(a: Color, b: Color, t: float) -> Color:
	LapSpy_field_foliage.lap("field_foliage:1142")
	return Color(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1.0)

static func _shade(colour: Color, amount: float) -> Color:
	LapSpy_field_foliage.lap("field_foliage:1145")
	return Color(clampf(colour.r * amount, 0.0, 1.0), clampf(colour.g * amount, 0.0, 1.0),
		clampf(colour.b * amount, 0.0, 1.0), 1.0)

static func _tone_on(colour: Color, leaf: Color, share: float) -> Color:
	LapSpy_field_foliage.lap("field_foliage:1149")
	var own: Color = Palette.drawn(colour.linear_to_srgb(), Color.WHITE, share)
	LapSpy_field_foliage.lap("field_foliage:1150")
	var base: Color = Palette.drawn(leaf, Color.WHITE, share)
	LapSpy_field_foliage.lap("field_foliage:1151")
	var bright: float = Palette.drawn(leaf, Color.WHITE, 0.0).r
	LapSpy_field_foliage.lap("field_foliage:1152")
	return Color(own.r * bright / base.r, own.g * bright / base.g, own.b * bright / base.b, 1.0).srgb_to_linear()

static func _encode(colour: Color) -> Color:
	LapSpy_field_foliage.lap("field_foliage:1155")
	var encoded: Color = _shade(colour, 1.0).linear_to_srgb()
	LapSpy_field_foliage.lap("field_foliage:1156")
	encoded.a = 1.0
	LapSpy_field_foliage.lap("field_foliage:1157")
	return encoded

static func _unit(seed: int, key: int, salt: int) -> float:
	LapSpy_field_foliage.lap("field_foliage:1160")
	return ValueHash.lattice(key, salt, seed)

static func _seed_of(text: String) -> int:
	LapSpy_field_foliage.lap("field_foliage:1163")
	var h: int = 5381
	LapSpy_field_foliage.lap("field_foliage:1164")
	for i: int in range(text.length()):
		LapSpy_field_foliage.lap("field_foliage:1165")
		h = ((h * 33) ^ text.unicode_at(i)) & 0x7fffffff
	LapSpy_field_foliage.lap("field_foliage:1166")
	return h
