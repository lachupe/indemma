extends RefCounted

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
	if source == null or not is_field_source(basename):
		return {}
	return levels_in(basename, source.get_aabb(), entry)

static func levels_in(basename: String, frame: AABB, entry: Dictionary, seed_name: String = "") -> Dictionary:
	if not is_field_source(basename):
		return {}
	if frame.size.x <= 0.00001 or frame.size.y <= 0.00001 or frame.size.z <= 0.00001:
		return {}
	var seed: int = _seed_of(basename if seed_name.is_empty() else seed_name)
	var material: StandardMaterial3D = entry[MATERIAL] as StandardMaterial3D if entry.has(MATERIAL) else material_of(entry)
	var dry: bool = _dry(entry)
	var leaf: Color = leaf_colour(entry)
	var share: float = float(entry[SHARE]) if entry.has(SHARE) else bush_share(str(entry.get("path", "")))
	var reduced: bool = bool(entry.get("reduced", false)) or bool(entry.get("light", false))
	var cards: bool = material.has_meta(Palette.BUSH_CARDS)
	var near: Array = []
	var mid: Array = []
	var far: Array = []
	if basename == TUSSOCK_FILE:
		if not reduced:
			near = _fit(_grass(frame, seed, 5, 48, 3, 3, 2, 1.8, 0.035, dry, leaf, share), frame)
		mid = _fit(_grass(frame, seed, 5, 18, 2, 2, 2, 2.70, 0.035, dry, leaf, share), frame)
		far = _fit(_grass(frame, seed, 5, 10, 1, 2, 1, 5.15, 0.035, dry, leaf, share), frame)
	elif basename == LARGE_TUFT_FILE:
		if not reduced:
			near = _fit(_grass(frame, seed, 7, 88, 3, 4, 2, 1.55, 0.030, dry, leaf, share), frame)
		mid = _fit(_grass(frame, seed, 7, 26, 2, 2, 2, 3.24, 0.030, dry, leaf, share), frame)
		far = _fit(_grass(frame, seed, 7, 18, 1, 2, 1, 6.85, 0.030, dry, leaf, share), frame)
	elif basename in DENSE_THICKET_FILES:
		var core: Array = _crown_core(frame, seed)
		if cards or not reduced:
			near = _fit(_with_core(_dense_wrap(core, frame, seed, DENSE_NEAR, true, dry, leaf, share, 601), core), frame)
		if not cards:
			mid = _fit(_stood_in(_dense_wrap(core, frame, seed, DENSE_MID, false, dry, leaf, share, 709), core, DENSE_MID), frame)
			far = _fit(_stood_in(_dense_wrap(core, frame, seed, DENSE_FAR, false, dry, leaf, share, 811), core, DENSE_FAR), frame)
	elif basename in CANE_FILES:
		var arch := basename == BRAMBLE_FILE
		var canes := 8 if arch else 7
		if cards or not reduced:
			near = _fit(_brush(frame, seed, canes, false, 4 if arch else 3, 2, 255, 0.238, 0.61, 1.0, dry, leaf, share, true, 0.22, arch), frame)
		if not cards:
			mid = _fit(_brush(frame, seed, canes, false, 2, 1, 84, 0.45, 0.64, 1.3, dry, leaf, share, false, 0.45, arch), frame)
			far = _fit(_brush(frame, seed, canes, false, 1, 0, 20, 0.79, 0.62, 1.7, dry, leaf, share, false, 0.79, arch), frame)
	elif basename == THICKET_OPEN_FILE:
		if cards or not reduced:
			near = _fit(_brush(frame, seed, 7, false, 3, 3, 240, 0.274, 0.64, 1.0, dry, leaf, share, true, 0.232), frame)
		if not cards:
			mid = _fit(_brush(frame, seed, 7, false, 2, 2, 78, 0.46, 0.60, 1.3, dry, leaf, share, false, 0.46), frame)
			far = _fit(_brush(frame, seed, 7, false, 1, 0, 18, 0.85, 0.62, 1.7, dry, leaf, share, false, 0.85), frame)
	elif basename in BUSH_FILES:
		var double_lobes: bool = basename == BushSprays.DOUBLE_FILE
		var fans: int = 8 if double_lobes else 5
		if cards or not reduced:
			near = _fit(_brush(frame, seed, fans, double_lobes, 2, 3, 290 if double_lobes else 300, 0.222, 0.60, 1.0, dry, leaf, share, true, 0.21), frame)
		if not cards:
			mid = _fit(_brush(frame, seed, fans, double_lobes, 2, 2, 86 if double_lobes else 90,
				0.42 if double_lobes else 0.43, 0.66 if double_lobes else 0.63, 1.3, dry, leaf, share, false, 0.42 if double_lobes else 0.43), frame)
			far = _fit(_brush(frame, seed, fans, double_lobes, 1, 0, 22 if double_lobes else 24,
				0.79 if double_lobes else 0.78, 0.70 if double_lobes else 0.42, 1.7, dry, leaf, share, false, 0.79 if double_lobes else 0.78), frame)
	if cards:
		var sprays := BushSprays.levels(basename, near, frame, dry)
		near = [] if reduced else sprays["near"]
		mid = sprays["mid"]
		far = sprays["far"]
	return {"near": near, "mid": mid, "far": far, "material": material, "height": frame.size.y}

static func bush_share(path: String = "") -> float:
	var file := path.get_file()
	return PlantColours.share_at(path if file in CANE_FILES or file == THORN_WALL_FILE else BUSH_MODEL)

static func is_field_source(basename: String) -> bool:
	return basename == TUSSOCK_FILE or basename == LARGE_TUFT_FILE or uses_sprays(basename)

static func uses_sprays(basename: String) -> bool:
	return basename in THICKET_FILES or basename in BUSH_FILES or basename in CANE_FILES

static func _dry(entry: Dictionary) -> bool:
	return entry.has("albedo")

static func leaf_colour(entry: Dictionary) -> Color:
	if _dry(entry):
		var own: Color = Color(str(entry.get("albedo", "ffffff")))
		var gain: float = float(entry.get("gain", 1.0))
		return Color(own.r * gain, own.g * gain, own.b * gain, 1.0)
	var file := str(entry.get("path", "")).get_file()
	match file:
		DARK_THICKET_FILE: return Color("435238")
		THORN_WALL_FILE: return Color("647f32")
		BRAMBLE_FILE: return Color("75853b")
		UNDERGROWTH_FILE: return Color("52723c")
		TUSSOCK_FILE: return TUSSOCK_COLOUR
	return LEAF_COLOUR

static func material_of(entry: Dictionary) -> StandardMaterial3D:
	var colour: Color = leaf_colour(entry)
	var path: String = str(entry.get("path", ""))
	var model: String = PlantColours.key_of(path)
	var key: String = "field_leaves|%s|%s" % [model, colour.to_html()]
	var held := MaterialLibrary.held(key) as StandardMaterial3D
	if held != null:
		return held
	var made := MaterialLibrary.standard(colour, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE).duplicate() as StandardMaterial3D
	made.resource_name = model
	var file: String = path.get_file()
	if uses_sprays(file):
		var atlas: Texture2D = MaterialLibrary.texture(LEAF_ATLAS)
		if atlas != null:
			made = MaterialLibrary.bush_cutout(made, atlas)
			made.set_meta(PlantColours.MODEL, model)
			made.set_meta(Palette.CANOPY_CUTOUT, true)
			made.set_meta(Palette.BUSH_CARDS, _dry(entry))
	MaterialLibrary.hold(key, made)
	return made

static func _grass(frame: AABB, seed: int, clusters: int, blades: int, segments: int, stalks: int,
		stalk_segments: int, width_mult: float, width_frac: float, dry: bool, leaf: Color, share: float) -> Array:
	var g := Geometry.new()
	var rx: float = frame.size.x * 0.5
	var rz: float = frame.size.z * 0.5
	var h: float = frame.size.y
	var base: float = frame.position.y
	var cx: float = frame.get_center().x
	var cz: float = frame.get_center().z
	var grass_root: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else GRASS_ROOT
	var grass_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else GRASS_MID
	var grass_tip: Color = _tone_on(STRAW_TIP, leaf, share) if dry else GRASS_TIP
	var grass_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else GRASS_WARM
	var centers: Array[Vector2] = []
	var scales: Array[float] = []
	for c: int in range(clusters):
		var angle: float = float(c) * 2.399963 + (_unit(seed, c, 11) - 0.5) * 1.5
		var radius: float = sqrt((float(c) + 0.35) / float(clusters)) * (0.58 + 0.34 * _unit(seed, c, 13))
		centers.append(Vector2(cx + cos(angle) * rx * radius, cz + sin(angle) * rz * radius))
		scales.append(0.72 + 0.32 * _unit(seed, c, 17))
	var shares: PackedInt32Array = _shares(blades, clusters, seed, 23)
	for c: int in range(clusters):
		var center: Vector2 = centers[c]
		var outward_angle: float = atan2(center.y - cz, center.x - cx)
		for j: int in range(shares[c]):
			var key: int = c * 131 + j
			var off_angle: float = _unit(seed, key, 29) * TAU
			var off_radius: float = sqrt(_unit(seed, key, 31)) * minf(rx, rz) * 0.11
			var root: Vector3 = Vector3(center.x + cos(off_angle) * off_radius, base, center.y + sin(off_angle) * off_radius)
			var yaw: float = _unit(seed, key, 37) * TAU
			if _unit(seed, key, 41) < 0.5:
				yaw = outward_angle + (_unit(seed, key, 43) - 0.5) * 2.2
			var out_dir: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
			var side: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x)
			var length: float = h * scales[c] * (0.68 + 0.34 * _unit(seed, key, 47))
			var rise: float = 0.62 + 0.24 * _unit(seed, key, 49)
			var reach: float = 0.26 + 0.52 * _unit(seed, key, 53)
			var curl: float = (_unit(seed, key, 59) - 0.5) * 0.34
			var width: float = h * width_frac * width_mult * (0.72 + 0.55 * _unit(seed, key, 61))
			var lateral: float = _unit(seed, key, 67) * 2.0 - 1.0
			var normal_base: Vector3 = Vector3(out_dir.x * 0.35 + side.x * lateral * 0.25, 0.85,
				out_dir.z * 0.35 + side.z * lateral * 0.25).normalized()
			var tone: float = 0.80 + 0.32 * _unit(seed, key, 71)
			var root_col: Color = _shade(grass_root, tone * 0.9)
			var mid_col: Color = _shade(grass_mid, tone)
			var tip_col: Color = _shade(grass_tip, tone).lerp(_shade(grass_warm, tone), _unit(seed, key, 73) * 0.38)
			_add_ribbon(g, root, out_dir, side, length, width, rise, reach, curl, segments, normal_base,
				root_col, mid_col, tip_col)
	for s: int in range(stalks):
		var c: int = (s * 2 + 1) % clusters
		var center: Vector2 = centers[c]
		var yaw: float = _unit(seed, 800 + s, 79) * TAU
		var out_dir: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		var side: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x)
		var root: Vector3 = Vector3(center.x, base, center.y)
		var length: float = h * scales[c] * (0.92 + 0.16 * _unit(seed, 800 + s, 81))
		var rise: float = 0.88
		var reach: float = 0.12 + 0.12 * _unit(seed, 800 + s, 83)
		var curl: float = (_unit(seed, 800 + s, 87) - 0.5) * 0.18
		var width: float = h * width_frac * width_mult * 0.34
		var lateral: float = _unit(seed, 800 + s, 89) * 2.0 - 1.0
		var normal_base: Vector3 = Vector3(out_dir.x * 0.30 + side.x * lateral * 0.25, 0.88,
			out_dir.z * 0.30 + side.z * lateral * 0.25).normalized()
		var tone: float = 0.84 + 0.28 * _unit(seed, 800 + s, 91)
		var root_col: Color = _shade(_tone_on(STRAW_ROOT, leaf, share), tone)
		var mid_col: Color = _shade(_tone_on(STRAW_MID, leaf, share), tone)
		var tip_col: Color = _shade(_tone_on(STRAW_TIP, leaf, share), tone)
		_add_ribbon(g, root, out_dir, side, length, width, rise, reach, curl, stalk_segments, normal_base,
			root_col, mid_col, tip_col)
		var head_root: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 0.78)
		var head_tip: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 1.0) \
			+ Vector3.UP * (length * 0.05) + out_dir * (length * 0.02)
		var head_width: float = maxf(h * width_frac * minf(width_mult, 2.45) * 0.72,
			h * width_frac * minf(width_mult, 2.45) * 0.34 * 2.9)
		_add_leaf(g, head_root, head_tip, head_width, 0.42, normal_base, root_col, tip_col, 0.04)
	return g.arrays()

static func _brush(frame: AABB, seed: int, fan_count: int, double_lobes: bool, main_segments: int,
		side_count: int, leaf_count: int, leaf_len_mul: float, leaf_width_mul: float, twig_width_mul: float,
		dry: bool, leaf: Color, share: float, rounded: bool, inset_len_mul: float, arch: bool = false) -> Array:
	var g: Geometry = Geometry.new()
	var rx: float = frame.size.x * 0.5
	var rz: float = frame.size.z * 0.5
	var h: float = frame.size.y
	var base: float = frame.position.y
	var cx: float = frame.get_center().x
	var cz: float = frame.get_center().z
	var leaf_dark: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else LEAF_DARK
	var leaf_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else LEAF_MID
	var leaf_highlight: Color = _tone_on(STRAW_TIP, leaf, share) if dry else LEAF_HIGHLIGHT
	var leaf_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else LEAF_WARM
	var leaf_shares: PackedInt32Array = _shares(leaf_count, fan_count, seed, 301)
	var fan_paths: Array = []
	var fan_sides: Array = []
	var fan_yaws: PackedFloat32Array = PackedFloat32Array()
	var skeleton: PackedVector3Array = PackedVector3Array()
	for f: int in range(fan_count):
		var root_point: Vector3 = _fan_root(seed, f, fan_count, double_lobes, cx, cz, base, rx, rz)
		var yaw: float = _fan_yaw(seed, f, fan_count, double_lobes)
		var out_h: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		var rr: float = 1.0 / sqrt(pow(cos(yaw) / maxf(rx, 0.00001), 2.0) + pow(sin(yaw) / maxf(rz, 0.00001), 2.0))
		var flat: Vector2 = Vector2(root_point.x - cx, root_point.z - cz)
		var root_span: float = 0.86 if double_lobes else (0.58 if fan_count > 5 else 0.34)
		var root_r: float = sqrt(pow(flat.x / maxf(rx, 0.00001), 2.0) + pow(flat.y / maxf(rz, 0.00001), 2.0))
		var central: float = clampf(1.0 - root_r / root_span, 0.0, 1.0)
		var reach: float = rr * (0.36 + 0.24 * _unit(seed, f, 103)) * (0.78 + 0.22 * central)
		var rise: float = h * (0.50 + 0.20 * _unit(seed, f, 107) + 0.30 * central * (0.75 + 0.25 * _unit(seed, f, 109)))
		var tip: Vector3 = root_point + Vector3(out_h.x * reach, rise, out_h.z * reach)
		var lateral_axis: Vector3 = Vector3(-out_h.z, 0.0, out_h.x)
		var ctrl: Vector3 = root_point + Vector3(out_h.x * reach * 0.46, rise * 0.64, out_h.z * reach * 0.46)
		ctrl += lateral_axis * (rr * 0.12 * (_unit(seed, f, 109) - 0.5))
		if arch:
			var lane := (float(f) + 0.5) / float(fan_count) * 2.0 - 1.0
			root_point.x = cx + lane * rx
			var reach_x := rx * (0.50 + 0.28 * _unit(seed, f, 107)) * (-1.0 if f % 2 == 1 else 1.0)
			tip.x = root_point.x + reach_x
			tip.y = base + rise * 0.44
			ctrl.x = root_point.x + reach_x * 0.46
			ctrl.y = base + rise * 1.55
		var path: PackedVector3Array = PackedVector3Array()
		for s: int in range(main_segments + 1):
			path.append(_quad(root_point, ctrl, tip, float(s) / float(main_segments)))
		fan_paths.append(path)
		fan_yaws.append(yaw)
		for point: Vector3 in path:
			skeleton.append(point)
		var sides: PackedVector3Array = PackedVector3Array()
		for k: int in range(side_count):
			var key: int = f * 97 + k
			var branch: Vector3 = _along(path, SIDE_START[mini(k, SIDE_START.size() - 1)])
			var syaw: float = yaw + (1.0 if k % 2 == 0 else -1.0) * (0.75 + 0.95 * _unit(seed, key, 131))
			var side_reach: float = rr * (0.26 + 0.24 * _unit(seed, key, 137))
			var side_rise: float = h * (-0.04 + 0.28 * _unit(seed, key, 139))
			var side_end: Vector3 = branch + Vector3(cos(syaw) * side_reach, side_rise, sin(syaw) * side_reach)
			sides.append(branch)
			sides.append(side_end)
			skeleton.append(branch)
			skeleton.append(side_end)
		fan_sides.append(sides)
	var low: Vector3 = skeleton[0]
	var high: Vector3 = skeleton[0]
	for point: Vector3 in skeleton:
		low = low.min(point)
		high = high.max(point)
	var span: Vector3 = high - low
	var leaf_avg: float = h * inset_len_mul
	var inset_x: float = minf(leaf_avg * 0.62, frame.size.x * 0.36)
	var inset_z: float = minf(leaf_avg * 0.62, frame.size.z * 0.36)
	var target_width: float = maxf(frame.size.x - inset_x * 2.0, frame.size.x * 0.28)
	var target_depth: float = maxf(frame.size.z - inset_z * 2.0, frame.size.z * 0.28)
	var origin_x: float = frame.position.x + frame.size.x * 0.5
	var origin_z: float = frame.position.z + frame.size.z * 0.5
	var center_x: float = (low.x + high.x) * 0.5
	var center_z: float = (low.z + high.z) * 0.5
	var scale: Vector3 = Vector3(target_width / maxf(span.x, 0.000001), h * 0.88 / maxf(span.y, 0.000001),
		target_depth / maxf(span.z, 0.000001))
	for f: int in range(fan_count):
		var yaw: float = fan_yaws[f]
		var out_h: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		var path: PackedVector3Array = PackedVector3Array()
		var source_path: PackedVector3Array = fan_paths[f]
		for point: Vector3 in source_path:
			path.append(_remap_skeleton(point, center_x, center_z, origin_x, origin_z, base, low.y, scale))
		var side_points: PackedVector3Array = fan_sides[f]
		for i: int in range(side_points.size()):
			side_points[i] = _remap_skeleton(side_points[i], center_x, center_z, origin_x, origin_z, base, low.y, scale)
		var normal_bias: Vector3 = (Vector3.UP * 0.58 + out_h * 0.38).normalized()
		var twig_root: float = h * 0.0095 * twig_width_mul * (0.85 + 0.30 * _unit(seed, f, 113))
		var twig_tip: float = twig_root * 0.45
		var root_tone: float = 0.86 + 0.28 * _unit(seed, f, 127)
		var root_col: Color = _shade(_tone_on(Color(0.13, 0.048, 0.032) if arch else TWIG_ROOT, leaf, share), root_tone)
		var tip_col: Color = _shade(_tone_on(Color(0.30, 0.093, 0.058) if arch else TWIG_TIP, leaf, share), root_tone)
		_add_twig(g, path, twig_root, twig_tip, normal_bias, root_col, tip_col)
		for k: int in range(side_count):
			var key: int = f * 97 + k
			var branch: Vector3 = side_points[k * 2]
			var side_end: Vector3 = side_points[k * 2 + 1]
			var side_path: PackedVector3Array = PackedVector3Array()
			side_path.append(branch)
			side_path.append(side_end)
			var side_radius: float = twig_root * 0.55 * (0.80 + 0.25 * _unit(seed, key, 141))
			var side_flat: Vector3 = Vector3(side_end.x - branch.x, 0.0, side_end.z - branch.z)
			if side_flat.length_squared() < 0.0000000001:
				side_flat = out_h
			var side_bias: Vector3 = (Vector3.UP * 0.50 + side_flat.normalized() * 0.40).normalized()
			_add_twig(g, side_path, side_radius, side_radius * 0.38, side_bias, root_col, tip_col)
		var main_fracs: Array[float] = MAIN_ANCHORS_FAR
		if side_count >= 3:
			main_fracs = MAIN_ANCHORS_NEAR
		elif side_count > 0:
			main_fracs = MAIN_ANCHORS_MID
		var anchors: Array[Vector3] = []
		var anchor_dirs: Array[Vector3] = []
		for frac: float in main_fracs:
			var p: Vector3 = _along(path, frac)
			var tangent: Vector3 = _along(path, minf(frac + 0.04, 1.0)) \
				- _along(path, maxf(frac - 0.04, 0.0))
			if tangent.length_squared() < 0.0000000001:
				tangent = Vector3.UP
			anchors.append(p)
			anchor_dirs.append(tangent.normalized())
		if side_count > 0:
			var side_fracs: Array[float] = SIDE_ANCHORS_NEAR if side_count >= 3 else SIDE_ANCHORS_MID
			for k: int in range(side_count):
				var side_start: Vector3 = side_points[k * 2]
				var side_end: Vector3 = side_points[k * 2 + 1]
				var side_dir: Vector3 = (side_end - side_start).normalized()
				for frac: float in side_fracs:
					anchors.append(side_start.lerp(side_end, frac))
					anchor_dirs.append(side_dir)
		var count: int = leaf_shares[f]
		for j: int in range(count):
			var a_index: int = int(floor(float(anchors.size()) * 0.5))
			if count > 1:
				a_index = int(round(float(j) * float(anchors.size() - 1) / float(count - 1)))
			a_index = clampi(a_index, 0, anchors.size() - 1)
			var anchor: Vector3 = anchors[a_index]
			var grow: Vector3 = anchor_dirs[a_index]
			var key: int = f * 1009 + j * 37 + 11
			var flat: Vector2 = Vector2(anchor.x - cx, anchor.z - cz)
			if flat.length_squared() < 0.00000001:
				flat = Vector2(cos(yaw), sin(yaw))
			var outward: Vector3 = Vector3(flat.x, 0.0, flat.y).normalized()
			var r1: float = _unit(seed, key, 149)
			var r2: float = _unit(seed, key, 151)
			var r3: float = _unit(seed, key, 157)
			var azimuth: float = atan2(outward.z, outward.x) + (r1 - 0.5) * TAU
			var vertical: float = -0.95 + 1.80 * r3
			var planar: float = sqrt(maxf(0.0, 1.0 - vertical * vertical))
			var leaf_dir: Vector3 = Vector3(cos(azimuth) * planar, vertical, sin(azimuth) * planar)
			leaf_dir += outward * (0.26 + 0.20 * r2)
			leaf_dir += grow * 0.16
			if leaf_dir.length_squared() < 0.0000000001:
				leaf_dir = Vector3.UP
			leaf_dir = leaf_dir.normalized()
			var leaf_root: Vector3 = anchor + leaf_dir * (h * 0.006 * r1) \
				+ Vector3(-leaf_dir.z, 0.0, leaf_dir.x) * (h * 0.008 * (r2 - 0.5))
			var length_roll: float = _unit(seed, key, 163)
			var length: float = h * leaf_len_mul * (0.94 + 0.12 * length_roll)
			if rounded:
				length = h * leaf_len_mul * (0.90 + 0.20 * length_roll)
			var width: float = length * leaf_width_mul * (0.86 + 0.28 * _unit(seed, key, 167))
			var drop_limit: float = maxf(leaf_root.y - base - h * 0.02 - width * 0.28, 0.0)
			if leaf_dir.y < -0.0001 and length * -leaf_dir.y > drop_limit:
				var allowed: float = drop_limit / length
				var horizontal: float = sqrt(maxf((1.0 - allowed * allowed) \
					/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
				leaf_dir = Vector3(leaf_dir.x * horizontal, -allowed, leaf_dir.z * horizontal).normalized()
			var fold: float = 0.30 + 0.45 * _unit(seed, key, 173)
			if rounded:
				fold = 0.16 + 0.26 * _unit(seed, key, 173)
			var side_dir: Vector3 = Vector3(cos(azimuth + PI * 0.5), 0.0, sin(azimuth + PI * 0.5))
			var twist: float = (_unit(seed, key, 197) - 0.5) * 1.5
			var soft_bias: Vector3 = Vector3.UP * 0.74 + outward * 0.34 + side_dir * (twist * 0.48)
			var shade_base: Vector3 = _soft_leaf_normal(soft_bias, leaf_dir, outward, side_dir)
			var leaf_normal: Vector3 = shade_base
			if not rounded:
				leaf_normal = (Vector3.UP * 0.58 + outward * 0.46 + side_dir * twist).normalized()
				if absf(leaf_dir.dot(leaf_normal)) > 0.92:
					var alternate: Vector3 = leaf_dir.cross(side_dir)
					if alternate.length_squared() < 0.0000000001:
						alternate = leaf_dir.cross(Vector3.RIGHT)
					leaf_normal = alternate.normalized()
			var hf: float = clampf((anchor.y - base) / maxf(h, 0.00001), 0.0, 1.0)
			var rf: float = clampf(flat.length() / maxf(maxf(rx, rz), 0.00001), 0.0, 1.0)
			var exposure: float = clampf(rf * 0.50 + hf * 0.45 + (_unit(seed, key, 179) - 0.5) * 0.30, 0.0, 1.0)
			var tone: float = 0.80 + 0.34 * _unit(seed, key, 181)
			var leaf_root_col: Color = _shade(leaf_dark.lerp(leaf_mid, 0.20 + 0.45 * exposure), tone)
			var leaf_mid_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.10 + 0.46 * exposure), tone)
			var leaf_tip_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.15 + 0.75 * exposure), tone)
			if _unit(seed, key, 191) > 0.74:
				leaf_tip_col = leaf_tip_col.lerp(leaf_warm, 0.35)
			elif _unit(seed, key, 241) > 0.62:
				leaf_tip_col = leaf_tip_col.lerp(_shade(leaf_highlight, 1.12), 0.35 + 0.25 * _unit(seed, key, 251))
			var asym: float = (_unit(seed, key, 193) - 0.5) * 0.12
			if rounded:
				asym = (_unit(seed, key, 193) - 0.5) * 0.24
			var margin: float = (_unit(seed, key, 239) - 0.5) * 2.0
			if rounded:
				var straight_tip: Vector3 = leaf_root + leaf_dir * length
				var droop_room: float = maxf(straight_tip.y - base - width * 0.10, 0.0)
				var droop: float = minf(length * (0.08 + 0.14 * _unit(seed, key, 233)), droop_room)
				var t1: float = 0.25 + 0.07 * _unit(seed, key, 227)
				var t2: float = 0.66 + 0.08 * _unit(seed, key, 229)
				_add_rounded_leaf(g, leaf_root, straight_tip, width, fold, leaf_normal, shade_base,
					leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin, t1, t2, droop)
			else:
				_add_brush_diamond(g, leaf_root, leaf_root + leaf_dir * length, width, fold, leaf_normal,
					shade_base, leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin)
	var frame_low: Vector3 = frame.position
	var frame_high: Vector3 = frame.position + frame.size
	for i: int in range(g.points.size()):
		var point: Vector3 = g.points[i]
		g.points[i] = Vector3(clampf(point.x, frame_low.x, frame_high.x),
			clampf(point.y, frame_low.y, frame_high.y), clampf(point.z, frame_low.z, frame_high.z))
	return g.arrays()

static func _fan_root(seed: int, f: int, count: int, double_lobes: bool, cx: float, cz: float, base: float,
		rx: float, rz: float) -> Vector3:
	var x: float = cx
	var z: float = cz
	if double_lobes:
		var half: int = maxi(count / 2, 1)
		var lobe: int = 0 if f < half else 1
		var local_index: int = f if lobe == 0 else f - half
		var local_count: int = half if lobe == 0 else maxi(count - half, 1)
		var side: float = -1.0 if lobe == 0 else 1.0
		var angle: float = float(local_index) * 2.399963 + (_unit(seed, f, 211) - 0.5) * 1.4
		var spread: float = sqrt((float(local_index) + 0.4) / float(local_count))
		x = cx + side * rx * 0.42 + cos(angle) * rx * 0.44 * spread * (0.65 + 0.30 * _unit(seed, f, 213))
		z = cz + sin(angle) * rz * 0.52 * spread * (0.65 + 0.30 * _unit(seed, f, 217))
	else:
		var angle: float = float(f) * 2.399963 + (_unit(seed, f, 211) - 0.5) * 1.6
		var spread: float = sqrt((float(f) + 0.4) / float(maxi(count, 1)))
		var radius_x: float = rx * (0.34 if count <= 5 else 0.58)
		var radius_z: float = rz * (0.34 if count <= 5 else 0.52)
		x = cx + cos(angle) * radius_x * spread * (0.65 + 0.35 * _unit(seed, f, 213))
		z = cz + sin(angle) * radius_z * spread * (0.65 + 0.35 * _unit(seed, f, 217))
	return Vector3(x, base, z)

static func _fan_yaw(seed: int, f: int, count: int, double_lobes: bool) -> float:
	if double_lobes:
		var half: int = maxi(count / 2, 1)
		var side: float = 0.0 if f < half else PI
		return side + (_unit(seed, f, 223) - 0.5) * 2.5
	return float(f) * 2.399963 + (_unit(seed, f, 223) - 0.5) * 1.7

static func _crown_core(frame: AABB, seed: int) -> Array:
	var g: Geometry = Geometry.new()
	var rx: float = frame.size.x * 0.5
	var rz: float = frame.size.z * 0.5
	var h: float = frame.size.y
	var base: float = frame.position.y
	var cx: float = frame.get_center().x
	var cz: float = frame.get_center().z
	var phase: float = _unit(seed, 0, 401) * TAU
	var phase_a: float = _unit(seed, 1, 409) * TAU
	var phase_b: float = _unit(seed, 2, 419) * TAU
	for i: int in range(CORE_SIDES):
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		var scallop: float = cos(angle * 5.0 + phase_b)
		var scale: float = 0.86 + 0.022 * cos(angle * 2.0 + phase_a) + 0.012 * scallop
		g.points.append(Vector3(cx + cos(angle) * rx * scale, base, cz + sin(angle) * rz * scale))
		g.colours.append(_encode(_shade(CORE_DARK, 0.82 + 0.22 * _unit(seed, i, 431))))
	for i: int in range(CORE_SIDES):
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		var scallop: float = cos(angle * 5.0 + phase_b)
		var scale: float = 0.93 + 0.022 * cos(angle * 2.0 + phase_b) + 0.010 * scallop
		var y: float = base + h * (0.38 + 0.025 * cos(angle * 4.0 + phase_a))
		g.points.append(Vector3(cx + cos(angle) * rx * scale, y, cz + sin(angle) * rz * scale))
		var tone: float = 0.84 + 0.18 * _unit(seed, i, 433)
		g.colours.append(_encode(_shade(CORE_DARK.lerp(CORE_MID, 0.58 + 0.20 * scallop), tone)))
	var shoulder: int = g.points.size()
	for i: int in range(CORE_SIDES):
		var angle: float = TAU * float(i) / float(CORE_SIDES) + phase
		var broad: float = cos(angle * 3.0 + phase_a)
		var scallop: float = cos(angle * 5.0 + phase_b)
		var lump: float = _unit(seed, i, 443) - 0.5
		var scale: float = 0.83 + 0.030 * broad + 0.018 * scallop + 0.045 * lump
		var y: float = base + h * (0.80 + 0.045 * broad + 0.028 * scallop + 0.060 * lump)
		g.points.append(Vector3(cx + cos(angle) * rx * scale, y, cz + sin(angle) * rz * scale))
		var tone: float = 0.82 + 0.18 * _unit(seed, i, 439)
		g.colours.append(_encode(_shade(CORE_MID.lerp(CORE_LIGHT, 0.28 + 0.22 * broad), tone)))
	var top: int = g.points.size()
	var top_lump: float = _unit(seed, 3, 449) - 0.5
	var top_x: float = (_unit(seed, 4, 457) - 0.5) * 0.16
	var top_z: float = (_unit(seed, 5, 461) - 0.5) * 0.16
	g.points.append(Vector3(cx + rx * top_x, base + h * (0.92 + 0.040 * top_lump), cz + rz * top_z))
	g.colours.append(_encode(_shade(CORE_MID.lerp(CORE_LIGHT, 0.42), 0.90)))
	for ring: int in range(2):
		var lower: int = ring * CORE_SIDES
		var upper: int = lower + CORE_SIDES
		for i: int in range(CORE_SIDES):
			var next: int = (i + 1) % CORE_SIDES
			var a: int = lower + i
			var b: int = lower + next
			var c: int = upper + next
			var d: int = upper + i
			g.indices.append(a)
			g.indices.append(b)
			g.indices.append(c)
			g.indices.append(a)
			g.indices.append(c)
			g.indices.append(d)
	for i: int in range(CORE_SIDES):
		var next: int = (i + 1) % CORE_SIDES
		g.indices.append(shoulder + i)
		g.indices.append(shoulder + next)
		g.indices.append(top)
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(g.points.size())
	normals.fill(Vector3.ZERO)
	for t: int in range(0, g.indices.size(), 3):
		var a: int = g.indices[t]
		var b: int = g.indices[t + 1]
		var c: int = g.indices[t + 2]
		var outward: Vector3 = (g.points[c] - g.points[a]).cross(g.points[b] - g.points[a])
		normals[a] += outward
		normals[b] += outward
		normals[c] += outward
	for i: int in range(normals.size()):
		if normals[i].length_squared() > 0.0000000001:
			normals[i] = normals[i].normalized()
		else:
			normals[i] = Vector3.UP
	g.normals = normals
	return g.arrays()

static func _crown_wrap(core: Array, frame: AABB, seed: int, leaf_count: int, rounded: bool,
		leaf_len_mul: float, leaf_width_mul: float, dry: bool, leaf: Color, share: float, salt: int) -> Array:
	var g: Geometry = Geometry.new()
	var core_points: PackedVector3Array = core[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var core_normals: PackedVector3Array = core[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var core_indices: PackedInt32Array = core[Mesh.ARRAY_INDEX] as PackedInt32Array
	var rx: float = frame.size.x * 0.5
	var rz: float = frame.size.z * 0.5
	var h: float = frame.size.y
	var base: float = frame.position.y
	var cx: float = frame.get_center().x
	var cz: float = frame.get_center().z
	var leaf_dark: Color = _tone_on(STRAW_ROOT, leaf, share) if dry else LEAF_DARK
	var leaf_mid: Color = _tone_on(STRAW_MID, leaf, share) if dry else LEAF_MID
	var leaf_highlight: Color = _tone_on(STRAW_TIP, leaf, share) if dry else LEAF_HIGHLIGHT
	var leaf_warm: Color = _tone_on(STRAW_WARM, leaf, share) if dry else LEAF_WARM
	var triangle_count: int = core_indices.size() / 3
	if triangle_count <= 0 or leaf_count <= 0:
		return g.arrays()
	var cumulative: PackedFloat32Array = PackedFloat32Array()
	cumulative.resize(triangle_count)
	var total_area: float = 0.0
	for t: int in range(triangle_count):
		var a: Vector3 = core_points[core_indices[t * 3]]
		var b: Vector3 = core_points[core_indices[t * 3 + 1]]
		var c: Vector3 = core_points[core_indices[t * 3 + 2]]
		total_area += (b - a).cross(c - a).length() * 0.5
		cumulative[t] = total_area
	if total_area <= 0.0000000001:
		return g.arrays()
	for j: int in range(leaf_count):
		var key: int = j * 131 + salt
		var position: float = (float(j) + 0.5 + (_unit(seed, key, 601) - 0.5) * 0.36) / float(leaf_count)
		position = clampf(position, 0.0, 0.999999)
		var target: float = position * total_area
		var tri: int = 0
		while tri < triangle_count - 1 and cumulative[tri] < target:
			tri += 1
		var ia: int = core_indices[tri * 3]
		var ib: int = core_indices[tri * 3 + 1]
		var ic: int = core_indices[tri * 3 + 2]
		var pa: Vector3 = core_points[ia]
		var pb: Vector3 = core_points[ib]
		var pc: Vector3 = core_points[ic]
		var na: Vector3 = core_normals[ia]
		var nb: Vector3 = core_normals[ib]
		var nc: Vector3 = core_normals[ic]
		var r1: float = _unit(seed, key, 607)
		var r2: float = _unit(seed, key, 613)
		var root_scale: float = sqrt(r1)
		var b0: float = 1.0 - root_scale
		var b1: float = r2 * root_scale
		var b2: float = 1.0 - b0 - b1
		var surface: Vector3 = pa * b0 + pb * b1 + pc * b2
		var normal: Vector3 = na * b0 + nb * b1 + nc * b2
		if normal.length_squared() < 0.0000000001:
			normal = (pc - pa).cross(pb - pa)
		if normal.length_squared() < 0.0000000001:
			normal = Vector3.UP
		normal = normal.normalized()
		var hang_t: Vector3 = Vector3.DOWN - normal * Vector3.DOWN.dot(normal)
		if hang_t.length_squared() < 0.0000000001:
			hang_t = normal.cross(Vector3.RIGHT)
		if hang_t.length_squared() < 0.0000000001:
			hang_t = normal.cross(Vector3.FORWARD)
		hang_t = hang_t.normalized()
		var side_t: Vector3 = normal.cross(hang_t).normalized()
		var azimuth: float = _unit(seed, key, 619) * TAU
		var spread: float = 0.72 + 0.42 * _unit(seed, key, 631)
		var hanging: float = 0.20 + 0.42 * _unit(seed, key, 641)
		var tangent_dir: Vector3 = side_t * (cos(azimuth) * spread) \
			+ hang_t * (sin(azimuth) * spread * 0.86 - hanging)
		var outward_bias: float = 0.17 + 0.15 * _unit(seed, key, 643)
		var leaf_dir: Vector3 = tangent_dir + normal * outward_bias
		if leaf_dir.length_squared() < 0.0000000001:
			leaf_dir = normal
		leaf_dir = leaf_dir.normalized()
		var length_roll: float = _unit(seed, key, 647)
		var length: float = h * leaf_len_mul * (0.86 + 0.28 * length_roll)
		var width: float = length * leaf_width_mul * (0.84 + 0.32 * _unit(seed, key, 653))
		var root: Vector3 = surface + normal * (h * 0.004) \
			+ leaf_dir * (h * 0.004 * _unit(seed, key, 659))
		var drop_limit: float = maxf(root.y - base - h * 0.02 - width * 0.34, 0.0)
		if leaf_dir.y < -0.0001 and length * -leaf_dir.y > drop_limit:
			var allowed: float = drop_limit / length
			var horizontal: float = sqrt(maxf((1.0 - allowed * allowed) \
				/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
			leaf_dir = Vector3(leaf_dir.x * horizontal, -allowed, leaf_dir.z * horizontal).normalized()
		if leaf_dir.y > 0.0001:
			var room: float = frame.end.y - root.y - width * 0.42
			var allowed_up: float = clampf(room / maxf(length * leaf_dir.y, 0.000001), 0.0, 1.0)
			if allowed_up < 1.0:
				var flat: float = sqrt(maxf((1.0 - allowed_up * allowed_up) \
					/ maxf(1.0 - leaf_dir.y * leaf_dir.y, 0.000001), 0.0))
				leaf_dir = Vector3(leaf_dir.x * flat, allowed_up, leaf_dir.z * flat).normalized()
		var flat_pos: Vector2 = Vector2(surface.x - cx, surface.z - cz)
		var outward: Vector3 = Vector3(flat_pos.x, 0.0, flat_pos.y)
		if outward.length_squared() < 0.00000001:
			outward = Vector3(1.0, 0.0, 0.0)
		outward = outward.normalized()
		var side_dir: Vector3 = Vector3(-outward.z, 0.0, outward.x)
		var twist: float = (_unit(seed, key, 661) - 0.5) * 1.5
		var soft_bias: Vector3 = normal * 0.52 + Vector3.UP * 0.58 + side_dir * (twist * 0.44)
		var shade_base: Vector3 = _soft_leaf_normal(soft_bias, leaf_dir, outward, side_dir)
		var leaf_normal: Vector3 = shade_base
		if not rounded:
			leaf_normal = (normal * 0.38 + Vector3.UP * 0.58 + side_dir * (twist * 0.52)).normalized()
			if absf(leaf_dir.dot(leaf_normal)) > 0.92:
				var alternate: Vector3 = leaf_dir.cross(side_dir)
				if alternate.length_squared() < 0.0000000001:
					alternate = leaf_dir.cross(Vector3.RIGHT)
				leaf_normal = alternate.normalized()
		var hf: float = clampf((surface.y - base) / maxf(h, 0.00001), 0.0, 1.0)
		var rf: float = clampf(flat_pos.length() / maxf(maxf(rx, rz), 0.00001), 0.0, 1.0)
		var exposure: float = clampf(hf * 0.52 + rf * 0.28 + normal.y * 0.22 \
			+ (_unit(seed, key, 673) - 0.5) * 0.24, 0.0, 1.0)
		var tone: float = 0.78 + 0.36 * _unit(seed, key, 677)
		var root_tone: float = tone * (0.78 + 0.24 * exposure)
		var leaf_root_col: Color = _shade(leaf_dark.lerp(leaf_mid, 0.12 + 0.34 * exposure), root_tone)
		var leaf_mid_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.10 + 0.50 * exposure), tone)
		var leaf_tip_col: Color = _shade(leaf_mid.lerp(leaf_highlight, 0.18 + 0.72 * exposure), tone)
		if _unit(seed, key, 683) > 0.70:
			leaf_tip_col = leaf_tip_col.lerp(leaf_warm, 0.28 + 0.22 * _unit(seed, key, 691))
		elif _unit(seed, key, 701) > 0.58:
			leaf_tip_col = leaf_tip_col.lerp(_shade(leaf_highlight, 1.14), 0.34 + 0.30 * _unit(seed, key, 701))
		var asym: float = (_unit(seed, key, 719) - 0.5) * 0.24
		if not rounded:
			asym = (_unit(seed, key, 719) - 0.5) * 0.12
		var margin: float = (_unit(seed, key, 727) - 0.5) * 2.0
		var fold: float = 0.16 + 0.28 * _unit(seed, key, 733)
		if not rounded:
			fold = 0.30 + 0.45 * _unit(seed, key, 733)
		var straight_tip: Vector3 = root + leaf_dir * length
		if rounded:
			var droop_room: float = maxf(straight_tip.y - base - width * 0.10, 0.0)
			var droop: float = minf(length * (0.08 + 0.16 * _unit(seed, key, 739)), droop_room)
			var t1: float = 0.25 + 0.07 * _unit(seed, key, 743)
			var t2: float = 0.66 + 0.08 * _unit(seed, key, 751)
			_add_rounded_leaf(g, root, straight_tip, width, fold, leaf_normal, shade_base,
				leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin, t1, t2, droop)
		else:
			_add_brush_diamond(g, root, straight_tip, width, fold, leaf_normal, shade_base,
				leaf_root_col, leaf_mid_col, leaf_tip_col, asym, margin)
	return g.arrays()

static func _dense_wrap(core: Array, frame: AABB, seed: int, leaves: Vector3, rounded: bool,
		dry: bool, leaf: Color, share: float, salt: int) -> Array:
	return _crown_wrap(core, frame, seed, int(leaves.x), rounded, leaves.y, leaves.z, dry, leaf, share, salt)

static func _cover(leaves: Vector3) -> float:
	return leaves.x * leaves.y * leaves.y * leaves.z

static func _stood_in(shell: Array, core: Array, leaves: Vector3) -> Array:
	var missing: float = clampf(1.0 - _cover(leaves) / _cover(DENSE_NEAR), 0.0, 1.0)
	var lift: float = lerpf(1.0, _mean_tone(shell) / _mean_tone(core), missing)
	var lifted: PackedColorArray = PackedColorArray()
	for colour: Color in (core[Mesh.ARRAY_COLOR] as PackedColorArray):
		lifted.append(_encode(_shade(colour.srgb_to_linear(), lift)))
	var standing: Array = core.duplicate()
	standing[Mesh.ARRAY_COLOR] = lifted
	return _with_core(shell, standing)

static func _mean_tone(arrays: Array) -> float:
	var total: float = 0.0
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for colour: Color in colours:
		total += colour.srgb_to_linear().get_luminance()
	return total / float(maxi(colours.size(), 1))

static func _with_core(shell: Array, core: Array) -> Array:
	var points: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var offset: int = points.size()
	points.append_array((core[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	shell[Mesh.ARRAY_VERTEX] = points
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	normals.append_array((core[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	shell[Mesh.ARRAY_NORMAL] = normals
	var colours: PackedColorArray = shell[Mesh.ARRAY_COLOR]
	colours.append_array((core[Mesh.ARRAY_COLOR] as PackedColorArray))
	shell[Mesh.ARRAY_COLOR] = colours
	var indices: PackedInt32Array = shell[Mesh.ARRAY_INDEX]
	for index: int in (core[Mesh.ARRAY_INDEX] as PackedInt32Array):
		indices.append(offset + index)
	shell[Mesh.ARRAY_INDEX] = indices
	return shell

static func _add_ribbon(g: Geometry, root: Vector3, out_dir: Vector3, side: Vector3, length: float, width: float,
		rise: float, reach: float, curl: float, segments: int, normal_base: Vector3, root_col: Color,
		mid_col: Color, tip_col: Color) -> void:
	var first: int = g.points.size()
	for s: int in range(segments):
		var t: float = float(s) / float(segments)
		var center: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, t)
		var half: float = width * 0.5 * pow(1.0 - t, 0.55)
		var normal: Vector3 = (normal_base + Vector3.UP * (0.12 * t) + out_dir * (0.10 * t)).normalized()
		var colour: Color = _ramp(root_col, mid_col, tip_col, t)
		g.points.append(center - side * half)
		g.points.append(center + side * half)
		g.normals.append(normal)
		g.normals.append(normal)
		g.colours.append(_encode(_shade(colour, 0.94)))
		g.colours.append(_encode(_shade(colour, 1.04)))
	var tip: Vector3 = _ribbon_spine(root, out_dir, side, length, rise, reach, curl, 1.0)
	var tip_normal: Vector3 = (normal_base + Vector3.UP * 0.12 + out_dir * 0.10).normalized()
	g.points.append(tip)
	g.normals.append(tip_normal)
	g.colours.append(_encode(tip_col))
	for s: int in range(segments - 1):
		var a: int = first + s * 2
		var b: int = a + 1
		var c: int = a + 2
		var d: int = c + 1
		g.indices.append(a)
		g.indices.append(b)
		g.indices.append(d)
		g.indices.append(a)
		g.indices.append(d)
		g.indices.append(c)
		g.indices.append(a)
		g.indices.append(d)
		g.indices.append(b)
		g.indices.append(a)
		g.indices.append(c)
		g.indices.append(d)
	var l: int = first + (segments - 1) * 2
	var r: int = l + 1
	var t_index: int = first + segments * 2
	g.indices.append(l)
	g.indices.append(r)
	g.indices.append(t_index)
	g.indices.append(l)
	g.indices.append(t_index)
	g.indices.append(r)

static func _add_leaf(g: Geometry, root: Vector3, tip: Vector3, width: float, fold: float, normal: Vector3,
		root_col: Color, tip_col: Color, asym: float) -> void:
	var axis: Vector3 = tip - root
	var length: float = axis.length()
	if length < 0.0000001:
		return
	var direction: Vector3 = axis / length
	var lateral: Vector3 = direction.cross(normal)
	if lateral.length_squared() < 0.0000000001:
		lateral = direction.cross(Vector3.RIGHT)
		if lateral.length_squared() < 0.0000000001:
			lateral = direction.cross(Vector3.FORWARD)
	lateral = lateral.normalized()
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	if fold_dir.length_squared() < 0.0000000001:
		fold_dir = lateral.cross(direction)
	fold_dir = fold_dir.normalized()
	var left_pos: Vector3 = root + direction * (length * (0.46 + asym)) - lateral * (width * 0.45) \
		+ fold_dir * (fold * width * 0.55)
	var right_pos: Vector3 = root + direction * (length * (0.54 - asym)) + lateral * (width * 0.55) \
		+ fold_dir * (fold * width * 0.45)
	var mid_col: Color = _encode(_shade(root_col.lerp(tip_col, 0.55), 1.0))
	var first: int = g.points.size()
	g.points.append(root)
	g.points.append(left_pos)
	g.points.append(right_pos)
	g.points.append(tip)
	for _i: int in range(4):
		g.normals.append(normal)
	g.colours.append(_encode(root_col))
	g.colours.append(mid_col)
	g.colours.append(mid_col)
	g.colours.append(_encode(tip_col))
	g.indices.append(first)
	g.indices.append(first + 1)
	g.indices.append(first + 3)
	g.indices.append(first)
	g.indices.append(first + 3)
	g.indices.append(first + 2)
	g.indices.append(first)
	g.indices.append(first + 3)
	g.indices.append(first + 1)
	g.indices.append(first)
	g.indices.append(first + 2)
	g.indices.append(first + 3)

static func _soft_leaf_normal(bias: Vector3, direction: Vector3, outward: Vector3,
		side_dir: Vector3) -> Vector3:
	var projected: Vector3 = bias - direction * bias.dot(direction)
	if projected.length_squared() < 0.0000000001:
		projected = Vector3.UP - direction * direction.y
	if projected.length_squared() < 0.0000000001:
		projected = outward - direction * outward.dot(direction)
	if projected.length_squared() < 0.0000000001:
		projected = side_dir - direction * side_dir.dot(direction)
	if projected.length_squared() < 0.0000000001:
		projected = direction.cross(Vector3.RIGHT)
	if projected.length_squared() < 0.0000000001:
		return Vector3.UP
	var normal: Vector3 = projected.normalized()
	if normal.y < 0.0:
		normal = -normal
	return normal

static func _leaf_fan_normal(base: Vector3, direction: Vector3, lateral: Vector3, side: float,
		row: float) -> Vector3:
	var normal: Vector3 = base + lateral * (side * 0.24 * row) + direction * (0.10 * (row - 0.45))
	if normal.y < 0.30:
		normal.y = 0.30
	if normal.length_squared() < 0.0000000001:
		return Vector3.UP
	return normal.normalized()

static func _add_double_triangle(g: Geometry, a: int, b: int, c: int) -> void:
	g.indices.append(a)
	g.indices.append(b)
	g.indices.append(c)
	g.indices.append(a)
	g.indices.append(c)
	g.indices.append(b)

static func _add_rounded_leaf(g: Geometry, root: Vector3, straight_tip: Vector3, width: float,
		fold: float, normal: Vector3, shade_base: Vector3, root_col: Color, mid_col: Color,
		tip_col: Color, asym: float, margin: float, t1: float, t2: float, droop: float) -> void:
	var axis: Vector3 = straight_tip - root
	var length: float = axis.length()
	if length < 0.0000001:
		return
	var direction: Vector3 = axis / length
	var lateral: Vector3 = direction.cross(normal)
	if lateral.length_squared() < 0.0000000001:
		lateral = direction.cross(Vector3.RIGHT)
		if lateral.length_squared() < 0.0000000001:
			lateral = direction.cross(Vector3.FORWARD)
	lateral = lateral.normalized()
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	if fold_dir.length_squared() < 0.0000000001:
		fold_dir = lateral.cross(direction)
	fold_dir = fold_dir.normalized()
	if fold_dir.y < 0.0:
		fold_dir = -fold_dir
	var round1: float = sqrt(maxf(t1 * (1.0 - t1), 0.000001))
	var round2: float = sqrt(maxf(t2 * (1.0 - t2), 0.000001))
	var half1: float = width * round1
	var half2: float = width * round2
	var row1: Vector3 = root + direction * (length * t1) - Vector3.UP * (droop * t1 * t1)
	var row2: Vector3 = root + direction * (length * t2) - Vector3.UP * (droop * t2 * t2)
	var tip_pos: Vector3 = straight_tip - Vector3.UP * droop
	var shift1: Vector3 = lateral * (width * 0.10 * asym)
	var shift2: Vector3 = lateral * (-width * 0.08 * asym)
	var fold1: float = fold * width * 0.30
	var fold2: float = fold * width * 0.24
	var left1_pos: Vector3 = row1 + shift1 - lateral * (half1 * (1.0 + asym)) + fold_dir * fold1
	var right1_pos: Vector3 = row1 + shift1 + lateral * (half1 * (1.0 - asym)) + fold_dir * (fold1 * 0.86)
	var left2_pos: Vector3 = row2 + shift2 - lateral * (half2 * (1.0 - asym * 0.75)) + fold_dir * fold2
	var right2_pos: Vector3 = row2 + shift2 + lateral * (half2 * (1.0 + asym * 0.75)) + fold_dir * (fold2 * 0.82)
	var row1_col: Color = root_col.lerp(mid_col, 0.58)
	var row2_col: Color = mid_col.lerp(tip_col, 0.58)
	var left1_col: Color = _shade(row1_col.lerp(tip_col, 0.08 * maxf(margin, 0.0)), 1.0 + 0.08 * margin)
	var right1_col: Color = _shade(row1_col.lerp(tip_col, 0.08 * maxf(-margin, 0.0)), 1.0 - 0.08 * margin)
	var left2_col: Color = _shade(row2_col.lerp(tip_col, 0.05 * maxf(margin, 0.0)), 1.0 + 0.06 * margin)
	var right2_col: Color = _shade(row2_col.lerp(tip_col, 0.05 * maxf(-margin, 0.0)), 1.0 - 0.06 * margin)
	var first: int = g.points.size()
	g.points.append(root)
	g.points.append(left1_pos)
	g.points.append(right1_pos)
	g.points.append(left2_pos)
	g.points.append(right2_pos)
	g.points.append(tip_pos)
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.25))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.65))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.65))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.95))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.95))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.40))
	g.colours.append(_encode(root_col))
	g.colours.append(_encode(left1_col))
	g.colours.append(_encode(right1_col))
	g.colours.append(_encode(left2_col))
	g.colours.append(_encode(right2_col))
	g.colours.append(_encode(tip_col))
	_add_double_triangle(g, first, first + 1, first + 2)
	_add_double_triangle(g, first + 1, first + 2, first + 4)
	_add_double_triangle(g, first + 1, first + 4, first + 3)
	_add_double_triangle(g, first + 3, first + 4, first + 5)

static func _add_brush_diamond(g: Geometry, root: Vector3, tip: Vector3, width: float, fold: float,
		normal: Vector3, shade_base: Vector3, root_col: Color, mid_col: Color, tip_col: Color,
		asym: float, margin: float) -> void:
	var axis: Vector3 = tip - root
	var length: float = axis.length()
	if length < 0.0000001:
		return
	var direction: Vector3 = axis / length
	var lateral: Vector3 = direction.cross(normal)
	if lateral.length_squared() < 0.0000000001:
		lateral = direction.cross(Vector3.RIGHT)
		if lateral.length_squared() < 0.0000000001:
			lateral = direction.cross(Vector3.FORWARD)
	lateral = lateral.normalized()
	var fold_dir: Vector3 = normal - direction * normal.dot(direction)
	if fold_dir.length_squared() < 0.0000000001:
		fold_dir = lateral.cross(direction)
	fold_dir = fold_dir.normalized()
	var left_pos: Vector3 = root + direction * (length * (0.46 + asym)) - lateral * (width * 0.45) \
		+ fold_dir * (fold * width * 0.55)
	var right_pos: Vector3 = root + direction * (length * (0.54 - asym)) + lateral * (width * 0.55) \
		+ fold_dir * (fold * width * 0.45)
	var row_col: Color = root_col.lerp(mid_col, 0.65)
	var left_col: Color = _shade(row_col.lerp(tip_col, 0.08 * maxf(margin, 0.0)), 1.0 + 0.08 * margin)
	var right_col: Color = _shade(row_col.lerp(tip_col, 0.08 * maxf(-margin, 0.0)), 1.0 - 0.08 * margin)
	var first: int = g.points.size()
	g.points.append(root)
	g.points.append(left_pos)
	g.points.append(right_pos)
	g.points.append(tip)
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.20))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, -1.0, 0.70))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 1.0, 0.70))
	g.normals.append(_leaf_fan_normal(shade_base, direction, lateral, 0.0, 0.35))
	g.colours.append(_encode(root_col))
	g.colours.append(_encode(left_col))
	g.colours.append(_encode(right_col))
	g.colours.append(_encode(tip_col))
	g.indices.append(first)
	g.indices.append(first + 1)
	g.indices.append(first + 3)
	g.indices.append(first)
	g.indices.append(first + 3)
	g.indices.append(first + 1)
	g.indices.append(first)
	g.indices.append(first + 3)
	g.indices.append(first + 2)
	g.indices.append(first)
	g.indices.append(first + 2)
	g.indices.append(first + 3)

static func _add_twig(g: Geometry, path: PackedVector3Array, r_root: float, r_tip: float, normal_bias: Vector3,
		root_col: Color, tip_col: Color) -> void:
	var count: int = path.size()
	if count < 2:
		return
	var first: int = g.points.size()
	for i: int in range(count):
		var t: float = float(i) / float(count - 1)
		var tangent: Vector3
		if i == 0:
			tangent = path[1] - path[0]
		elif i == count - 1:
			tangent = path[i] - path[i - 1]
		else:
			tangent = path[i + 1] - path[i - 1]
		if tangent.length_squared() < 0.0000000001:
			tangent = Vector3.UP
		tangent = tangent.normalized()
		var reference: Vector3 = Vector3.UP if absf(tangent.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var u: Vector3 = tangent.cross(reference).normalized()
		var v: Vector3 = tangent.cross(u).normalized()
		var radius: float = lerpf(r_root, r_tip, t)
		var colour: Color = _encode(_shade(root_col.lerp(tip_col, t), 0.86 + 0.22 * t))
		for k: int in range(3):
			var angle: float = TAU * float(k) / 3.0
			var radial: Vector3 = u * cos(angle) + v * sin(angle)
			g.points.append(path[i] + radial * radius)
			g.normals.append((radial * 0.62 + normal_bias * 0.55 + Vector3.UP * 0.28).normalized())
			g.colours.append(colour)
	for i: int in range(count - 1):
		var base_i: int = first + i * 3
		var next_i: int = first + (i + 1) * 3
		for k: int in range(3):
			var k_next: int = (k + 1) % 3
			var a: int = base_i + k
			var b: int = base_i + k_next
			var c: int = next_i + k
			var d: int = next_i + k_next
			g.indices.append(a)
			g.indices.append(b)
			g.indices.append(d)
			g.indices.append(a)
			g.indices.append(d)
			g.indices.append(c)

static func _ribbon_spine(root: Vector3, out_dir: Vector3, side: Vector3, length: float, rise: float, reach: float,
		curl: float, t: float) -> Vector3:
	return root + Vector3.UP * (length * rise * t) + out_dir * (length * reach * pow(t, 1.65)) \
		+ side * (length * curl * t * t)

static func _along(path: PackedVector3Array, t: float) -> Vector3:
	var count: int = path.size()
	if count <= 1:
		return path[0] if count == 1 else Vector3.ZERO
	var span: float = clampf(t, 0.0, 1.0) * float(count - 1)
	var index: int = mini(int(floor(span)), count - 2)
	return path[index].lerp(path[index + 1], span - float(index))

static func _remap_skeleton(point: Vector3, center_x: float, center_z: float, origin_x: float, origin_z: float,
		base: float, low_y: float, scale: Vector3) -> Vector3:
	return Vector3((point.x - center_x) * scale.x + origin_x,
		base + (point.y - low_y) * scale.y, (point.z - center_z) * scale.z + origin_z)

static func _quad(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
	var u: float = 1.0 - t
	return p0 * (u * u) + p1 * (2.0 * u * t) + p2 * (t * t)

static func _fit(arrays: Array, frame: AABB) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if points.is_empty():
		return arrays
	var low: Vector3 = points[0]
	var high: Vector3 = points[0]
	for p: Vector3 in points:
		low = low.min(p)
		high = high.max(p)
	var size: Vector3 = high - low
	var scale := Vector3(frame.size.x / maxf(size.x, 0.000001), frame.size.y / maxf(size.y, 0.000001),
		frame.size.z / maxf(size.z, 0.000001))
	for i: int in range(points.size()):
		var p: Vector3 = points[i] - low
		points[i] = Vector3(p.x * scale.x, p.y * scale.y, p.z * scale.z) + frame.position
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays

static func _shares(total: int, groups: int, seed: int, salt: int) -> PackedInt32Array:
	var counts := PackedInt32Array()
	if groups <= 0:
		return counts
	counts.resize(groups)
	var floor_each: int = 1 if total >= groups else 0
	for i: int in range(groups):
		counts[i] = floor_each
	var remaining: int = total - floor_each * groups
	var weights := PackedFloat32Array()
	weights.resize(groups)
	var sum: float = 0.0
	for i: int in range(groups):
		var w: float = 0.65 + 0.70 * _unit(seed, i, salt)
		weights[i] = w
		sum += w
	var left: int = remaining
	for i: int in range(groups):
		var portion: int = int(floor(float(remaining) * weights[i] / maxf(sum, 0.0001)))
		counts[i] += portion
		left -= portion
	var at: int = int(floor(_unit(seed, 0, salt + 1) * float(groups))) % groups
	while left > 0:
		counts[at % groups] += 1
		left -= 1
		at += 1
	return counts

static func _ramp(root_col: Color, mid_col: Color, tip_col: Color, t: float) -> Color:
	if t <= 0.45:
		return _mix(root_col, mid_col, t / 0.45)
	return _mix(mid_col, tip_col, clampf((t - 0.45) / 0.55, 0.0, 1.0))

static func _mix(a: Color, b: Color, t: float) -> Color:
	return Color(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1.0)

static func _shade(colour: Color, amount: float) -> Color:
	return Color(clampf(colour.r * amount, 0.0, 1.0), clampf(colour.g * amount, 0.0, 1.0),
		clampf(colour.b * amount, 0.0, 1.0), 1.0)

static func _tone_on(colour: Color, leaf: Color, share: float) -> Color:
	var own: Color = Palette.drawn(colour.linear_to_srgb(), Color.WHITE, share)
	var base: Color = Palette.drawn(leaf, Color.WHITE, share)
	var bright: float = Palette.drawn(leaf, Color.WHITE, 0.0).r
	return Color(own.r * bright / base.r, own.g * bright / base.g, own.b * bright / base.b, 1.0).srgb_to_linear()

static func _encode(colour: Color) -> Color:
	var encoded: Color = _shade(colour, 1.0).linear_to_srgb()
	encoded.a = 1.0
	return encoded

static func _unit(seed: int, key: int, salt: int) -> float:
	return ValueHash.lattice(key, salt, seed)

static func _seed_of(text: String) -> int:
	var h: int = 5381
	for i: int in range(text.length()):
		h = ((h * 33) ^ text.unicode_at(i)) & 0x7fffffff
	return h
