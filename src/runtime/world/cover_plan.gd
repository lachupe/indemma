class_name CoverPlan
extends RefCounted


const SIZE: float = 16.0
const TAU_F: float = 6.2831853
const GOLDEN_ANGLE: float = 2.39996323


const CLUMPS: Dictionary = {
	"stalks": {"wheat": true, "stems": 26, "ears": 16, "leaves": 12, "spread": 0.82, "reach": 0.65, "lean": 0.16, "width": 0.016,
		"ear_length": 0.24, "ear_width": 0.036, "leaf_reach": 0.26, "leaf_width": 0.024,
		"foot": Color(0.50, 0.39, 0.20), "ear_low": Color(0.76, 0.58, 0.25), "ear_tip": Color(0.97, 0.89, 0.63),
		"palette": [Color(0.83, 0.64, 0.28), Color(0.91, 0.77, 0.40), Color(0.95, 0.87, 0.63)],
		"leaf_foot": Color(0.45, 0.42, 0.20), "leaf_tip": Color(0.72, 0.62, 0.33)},
	"stubble": {"blades": 12, "spread": 0.6, "lean": 0.06, "width": 0.05, "foot": Color(0.50, 0.45, 0.28), "tip": Color(0.80, 0.72, 0.48)},
	"leafy": {"blades": 7, "spread": 0.9, "lean": 0.6, "foot": Color(0.20, 0.30, 0.14), "tip": Color(0.34, 0.46, 0.22), "round": true},
	"leafy_tall": {"blades": 7, "spread": 0.6, "lean": 0.35, "foot": Color(0.24, 0.33, 0.15), "tip": Color(0.42, 0.50, 0.24)},
	"vine": {"blades": 5, "spread": 0.45, "lean": 0.3, "foot": Color(0.30, 0.24, 0.16), "tip": Color(0.30, 0.40, 0.18), "round": true},
	"vine_leaf": {"blades": 7, "spread": 0.8, "lean": 0.5, "foot": Color(0.18, 0.26, 0.10), "tip": Color(0.30, 0.42, 0.16), "round": true},
	"flowers": {"blades": 6, "spread": 0.5, "lean": 0.2, "heads": 4, "head_r": 0.12, "petals": true,
		"head_colours": [Color(0.94, 0.90, 0.72), Color(0.92, 0.80, 0.30), Color(0.66, 0.52, 0.80), Color(0.88, 0.56, 0.62)],
		"foot": Color(0.30, 0.38, 0.18), "tip": Color(0.86, 0.80, 0.52)},
	"clover": {"blades": 6, "spread": 1.6, "lean": 0.7, "foot": Color(0.22, 0.34, 0.16), "tip": Color(0.30, 0.42, 0.20), "round": true},
	"bloom": {"blades": 6, "spread": 0.5, "lean": 0.2, "foot": Color(0.30, 0.40, 0.20), "tip": Color(0.92, 0.84, 0.52)},
	"thorns": {"blades": 9, "spread": 0.8, "lean": 0.55, "width": 0.1, "foot": Color(0.24, 0.20, 0.14), "tip": Color(0.30, 0.34, 0.20)},
	"thistle": {"blades": 6, "spread": 0.4, "lean": 0.2, "foot": Color(0.30, 0.38, 0.22), "tip": Color(0.52, 0.40, 0.56)},
	"nettle": {"blades": 8, "spread": 0.45, "lean": 0.2, "foot": Color(0.16, 0.26, 0.12), "tip": Color(0.24, 0.36, 0.16)},
	"bramble": {"blades": 9, "spread": 1.2, "lean": 0.7, "foot": Color(0.18, 0.22, 0.12), "tip": Color(0.24, 0.30, 0.16), "round": true},
	"rose": {"blades": 8, "spread": 0.8, "lean": 0.4, "foot": Color(0.20, 0.28, 0.14), "tip": Color(0.62, 0.40, 0.44), "round": true},
	"thicket": {"blades": 10, "spread": 0.7, "lean": 0.35, "foot": Color(0.14, 0.18, 0.10), "tip": Color(0.20, 0.27, 0.14), "round": true},
	"weeds": {"blades": 7, "spread": 0.6, "lean": 0.3, "foot": Color(0.30, 0.36, 0.18), "tip": Color(0.48, 0.50, 0.26)},
	"bracken": {"blades": 7, "spread": 0.9, "lean": 0.55, "foot": Color(0.24, 0.32, 0.14), "tip": Color(0.40, 0.48, 0.20)},
	"gorse": {"blades": 9, "spread": 0.7, "lean": 0.35, "foot": Color(0.20, 0.26, 0.12), "tip": Color(0.70, 0.62, 0.22), "round": true},
	"blades": {"blades": 8, "spread": 0.35, "lean": 0.25, "foot": Color(0.30, 0.37, 0.18), "tip": Color(0.50, 0.54, 0.28)},
	"tall_blades": {"blades": 9, "spread": 0.3, "lean": 0.2, "foot": Color(0.32, 0.37, 0.18), "tip": Color(0.58, 0.57, 0.30)},
	"dry_blades": {"blades": 8, "spread": 0.35, "lean": 0.25, "foot": Color(0.40, 0.40, 0.22), "tip": Color(0.68, 0.60, 0.36)},
	"short_blades": {"blades": 7, "spread": 0.6, "lean": 0.3, "foot": Color(0.28, 0.36, 0.17), "tip": Color(0.42, 0.48, 0.24)},
	"heath": {"blades": 9, "spread": 0.8, "lean": 0.45, "foot": Color(0.24, 0.24, 0.14), "tip": Color(0.42, 0.30, 0.38), "round": true},
	"marsh_blades": {"blades": 8, "spread": 0.3, "lean": 0.18, "foot": Color(0.26, 0.34, 0.18), "tip": Color(0.48, 0.52, 0.30)},
	"fine_grass": {"lush": true, "blades": 48, "undergrowth": 96, "bunches": 18, "radius": 2.0, "lean": 0.68, "width": 0.0165,
		"low": 0.38, "under_low": 0.2, "under_high": 0.56, "lean_vary": 0.38, "hue": 0.08,
		"foot": Color(0.30, 0.37, 0.20), "tip": Color(0.39, 0.45, 0.26), "dry": 0.12, "dry_foot": Color(0.40, 0.40, 0.27),
		"dry_tip": Color(0.57, 0.55, 0.36)},
	"fine_tall": {"lush": true, "blades": 46, "undergrowth": 92, "bunches": 16, "radius": 1.15, "lean": 0.58, "width": 0.015,
		"low": 0.44, "under_low": 0.22, "under_high": 0.58, "lean_vary": 0.38, "hue": 0.08,
		"foot": Color(0.30, 0.37, 0.20), "tip": Color(0.40, 0.45, 0.26), "dry": 0.16, "dry_foot": Color(0.42, 0.40, 0.27),
		"dry_tip": Color(0.59, 0.56, 0.37), "seed_heads": 3, "seed_r": 0.018, "seed_len": 0.28,
		"seed_colours": [Color(0.95, 0.84, 0.46), Color(0.85, 0.73, 0.36), Color(0.97, 0.89, 0.56)]},
	"fine_dry": {"blades": 24, "spread": 3.4, "lean": 0.42, "width": 0.09, "low": 0.35, "lean_vary": 0.2, "hue": 0.18,
		"foot": Color(0.36, 0.38, 0.20), "tip": Color(0.62, 0.58, 0.32), "dry": 0.55, "dry_foot": Color(0.48, 0.44, 0.26),
		"dry_tip": Color(0.80, 0.71, 0.46)},
	"fine_worn": {"blades": 12, "spread": 3.5, "lean": 0.35, "width": 0.1, "low": 0.4, "lean_vary": 0.3, "hue": 0.25,
		"foot": Color(0.30, 0.34, 0.18), "tip": Color(0.50, 0.52, 0.30), "dry": 0.3, "dry_foot": Color(0.46, 0.42, 0.28),
		"dry_tip": Color(0.66, 0.60, 0.42)},
	"fine_flowers": {"blades": 22, "spread": 3.4, "lean": 0.34, "width": 0.09, "low": 0.4, "lean_vary": 0.35, "hue": 0.2, "petals": true,
		"foot": Color(0.24, 0.34, 0.14), "tip": Color(0.48, 0.58, 0.26), "heads": 5, "head_r": 0.16,
		"head_colours": [Color(0.94, 0.90, 0.72), Color(0.92, 0.80, 0.30), Color(0.66, 0.52, 0.80), Color(0.88, 0.56, 0.62)]},
	"fine_clover": {"blades": 6, "spread": 5.0, "lean": 0.3, "width": 0.3, "low": 0.5, "lean_vary": 0.3, "hue": 0.15,
		"foot": Color(0.22, 0.32, 0.14), "tip": Color(0.40, 0.50, 0.22), "leaves": 9, "leaf_r": 0.9, "leaf": Color(0.24, 0.40, 0.18),
		"heads": 2, "head_r": 0.6, "head_colours": [Color(0.92, 0.90, 0.88), Color(0.80, 0.52, 0.66)]},
}
const VARIANTS: Array[float] = [1.0, 0.6, 0.35]

const ACCENT_PIECES: Dictionary = {
	"wildflowers": ["flowers"], "clover": ["clover"], "named_bloom": ["named_bloom"], "bushes": ["bush"], "thorns": ["thorns"],
	"thistles": ["thistle"], "nettles": ["nettle"], "brambles": ["bramble"], "roses": ["rose"], "thicket": ["thicket"], "weeds": ["weeds"],
	"bracken": ["bracken"], "gorse": ["gorse"], "reeds": ["reed"], "boulders": ["boulder"], "stones": ["stone"], "stumps": ["stump"],
	"fallen_trees": ["fallen_tree"], "charred_beams": ["charred_beams"], "debris": ["debris"], "burned_trees": ["burned_tree"],
	"ruined_barn": ["ruined_barn"], "burned_house": ["burned_house"],
}
const WANTS_MODEL: Array[String] = ["wildflowers", "clover", "thistles", "roses", "weeds", "bracken", "thorns"]

const ROAD_STONE_DENSITY: Dictionary = {
	"dirt": [0.0, 3.0, 5.0, 14.0], "grassy": [0.0, 3.0, 7.0, 14.0], "rutted": [0.0, 5.0, 7.0, 16.0], "gravel": [3.0, 8.0, 10.0, 20.0],
	"stony": [6.0, 14.0, 16.0, 30.0], "broken": [2.0, 7.0, 10.0, 20.0], "paved": [0.0, 2.0, 5.0, 12.0], "cobbles": [0.0, 2.0, 5.0, 12.0],
	"white_stone": [0.0, 0.0, 2.0, 7.0], "flagstones": [0.0, 0.0, 2.0, 8.0], "setts": [0.0, 0.0, 2.0, 8.0], "dark_setts": [0.0, 0.0, 2.0, 8.0], "dwarven_tiles": [0.0, 0.0, 2.0, 8.0],
}

const TUFTS: Dictionary = {
	"heath": ["heather", 22.0], "fallow": ["weeds", 18.0], "marsh_grass": ["marsh_blades", 30.0], "gravel": ["stone", 20.0],
	"scree": ["stone", 30.0],
}
const GRASS_DENSITY: float = 320.0
const GRASS: Dictionary = {
	"meadow": 1.0, "grass": 0.7, "pasture": 0.75, "turf": 0.5, "unknown": 0.55, "tall_grass": 0.5, "dry_grass": 0.8, "dunes": 0.15, "fallow": 0.35,
	"heath": 0.2, "marsh_grass": 0.15, "bare_earth": 0.2, "loam": 0.25, "clay": 0.15, "chalk": 0.15, "moss": 0.15,
}
const LAND_GRASS: float = 0.7
const TALL_DENSITY: float = 80.0
const MEADOW_PATCH_KINDS: Array[String] = ["meadow", "grass", "pasture"]
const MEADOW_TALL_SHARE: float = 0.3
const MEADOW_SHORT_SHRINK: float = 0.62
const MEADOW_LUSH_GROW: float = 1.1
const SWATH_ZONE_SCALE: float = 173.0
const SWATH_ZONE_OFFSET: Vector2 = Vector2(0.19, 0.61)
const SWATH_SPOT_SCALE: float = 41.0
const SWATH_SPOT_OFFSET: Vector2 = Vector2(0.83, 0.27)
const SWATH_SMOOTH: Vector2 = Vector2(0.3, 0.7)
const MEADOW_COOL_TINT: Color = Color(0.98, 1.01, 0.97)
const MEADOW_WARM_TINT: Color = Color(1.04, 1.01, 0.92)
const DRY_KINDS: Array[String] = ["dry_grass", "dunes"]
const WORN_KINDS: Array[String] = ["bare_earth", "loam", "clay", "chalk", "fallow"]
const GRASS_ACCENT_MASK: float = 0.4
const FLOWER_SHARE: float = 0.45
const CLOVER_SHARE: float = 0.7
const READ_STEP: float = 2.0
const DETAIL: Dictionary = {
	"near": {"reach": 44.0, "tuft_reach": 30.0, "share": 0.45, "grass_reach": 22.0, "grass_share": 0.55},
	"normal": {"reach": 72.0, "tuft_reach": 56.0, "share": 1.0, "grass_reach": 40.0, "grass_share": 1.0},
	"far": {"reach": 80.0, "tuft_reach": 64.0, "share": 1.0, "grass_reach": 48.0, "grass_share": 1.0},
}
const GRAIN_RIPENESS: Array[Color] = [Color(0.94, 0.98, 0.85), Color(1.0, 0.99, 0.92), Color(1.06, 1.0, 0.88)]
const WHEAT_KNEE_CAP: float = 0.45
const WHEAT_KNEE_LOW: float = 0.72
const WHEAT_KNEE_EASE: float = 0.55
const ROW_FOOT: int = 8
const ROW_BUNCH: int = 9
const POSE_BUNCH: int = 6
const MASK_KEEP: float = 0.5


class Source:
	extends RefCounted
	var cells_width: int = 0
	var cells_height: int = 0
	var cells: Array[PackedByteArray] = []
	var field: GroundFieldFile
	var plots: Dictionary[Vector2i, Rect2] = {}
	var noise: PackedByteArray
	var noise_size: int = 0
	var west: int = 0
	var north: int = 0

	func _init(cover_cells: Array[Image], ground_field: GroundFieldFile, noise_image: Image, box_west: int, box_north: int,
		field_plots: Array = []) -> void:
		for image: Image in cover_cells:
			var c: Image = image
			if c.get_format() != Image.FORMAT_RGBA8:
				c = image.duplicate()
				c.convert(Image.FORMAT_RGBA8)
			cells_width = c.get_width()
			cells_height = c.get_height()
			cells.append(c.get_data().slice(0, cells_width * cells_height * 4))
		field = ground_field
		for item: Variant in field_plots:
			if not item is Dictionary:
				continue
			var entry: Dictionary = item
			var cell: Variant = entry.get("cell")
			var bounds: Variant = entry.get("bounds")
			if not cell is Array or (cell as Array).size() < 2 or not bounds is Array or (bounds as Array).size() < 4:
				continue
			var cell_at: Array = cell
			var box: Array = bounds
			var x: int = int(cell_at[0])
			var y: int = int(cell_at[1])
			var left: float = float(box[0])
			var top: float = float(box[1])
			var right: float = float(box[2])
			var bottom: float = float(box[3])
			plots[Vector2i(x - box_west, y + box_north)] = Rect2(Vector2(left, top), Vector2(right - left, bottom - top))
		var n: Image = noise_image
		if n.get_format() != Image.FORMAT_RGBA8:
			n = noise_image.duplicate()
			n.convert(Image.FORMAT_RGBA8)
		noise_size = n.get_width()
		noise = n.get_data().slice(0, noise_size * noise_size * 4)
		west = box_west
		north = box_north

	var classes: PackedByteArray = PackedByteArray()
	var classes_width: int = 0
	var classes_height: int = 0
	var classes_per: float = 1.0
	var country: PackedByteArray = PackedByteArray()
	var country_width: int = 0
	var country_height: int = 0

	func with_land(class_image: Image, country_image: Image, cells_wide: int) -> Source:
		if class_image != null and not class_image.is_empty():
			var c: Image = class_image
			if c.get_format() != Image.FORMAT_RGBA8:
				c = class_image.duplicate()
				c.convert(Image.FORMAT_RGBA8)
			classes_width = c.get_width()
			classes_height = c.get_height()
			classes = c.get_data().slice(0, classes_width * classes_height * 4)
			classes_per = float(classes_width) / maxf(float(cells_wide), 1.0)
		if country_image != null and not country_image.is_empty():
			var k: Image = country_image
			if k.get_format() != Image.FORMAT_L8:
				k = country_image.duplicate()
				k.convert(Image.FORMAT_L8)
			country_width = k.get_width()
			country_height = k.get_height()
			country = k.get_data().slice(0, country_width * country_height)
		return self

	static func _bilinear(bytes: PackedByteArray, w: int, hgt: int, channels: int, u: float, v: float) -> Color:
		var out := Color(0, 0, 0, 0)
		if w <= 0 or hgt <= 0:
			return out
		u -= 0.5
		v -= 0.5
		var i: int = floori(u)
		var j: int = floori(v)
		var fu: float = u - i
		var fv: float = v - j
		var i0: int = clampi(i, 0, w - 1)
		var i1: int = clampi(i + 1, 0, w - 1)
		var j0: int = clampi(j, 0, hgt - 1)
		var j1: int = clampi(j + 1, 0, hgt - 1)
		for ch: int in range(channels):
			var a: float = bytes[(j0 * w + i0) * channels + ch]
			var b: float = bytes[(j0 * w + i1) * channels + ch]
			var c2: float = bytes[(j1 * w + i0) * channels + ch]
			var d: float = bytes[(j1 * w + i1) * channels + ch]
			out[ch] = lerpf(lerpf(a, b, fu), lerpf(c2, d, fu), fv) / 255.0
		return out

	func land_share(p: Vector2) -> float:
		var share: float = 1.0
		if classes_width > 0:
			var k: Color = _bilinear(classes, classes_width, classes_height, 4, (p.x / SIZE - west + 0.5) * classes_per,
				(north + 0.5 + p.y / SIZE) * classes_per)
			share = (1.0 - smoothstep(0.25, 0.6, k.r)) * (1.0 - smoothstep(0.2, 0.6, k.g)) * (1.0 - smoothstep(0.08, 0.5, k.b)) \
				* (1.0 - smoothstep(0.2, 0.5, k.a))
		if country_width > 0:
			var m: float = _bilinear(country, country_width, country_height, 1, p.x / SIZE - west + 0.5, north + 0.5 + p.y / SIZE).r
			share *= 1.0 - smoothstep(0.3, 0.56, m)
		return share

	func cell(which: int, c: Vector2i) -> PackedByteArray:
		if which >= cells.size() or c.x < 0 or c.y < 0 or c.x >= cells_width or c.y >= cells_height:
			return PackedByteArray([0, 0, 0, 0])
		var at: int = (c.y * cells_width + c.x) * 4
		return cells[which].slice(at, at + 4)

	func base(c: Vector2i) -> PackedByteArray:
		return cell(CoverCells.BASE, c)

	func accents(c: Vector2i) -> PackedByteArray:
		return cell(CoverCells.ACCENT, c)

	func region(c: Vector2i) -> PackedByteArray:
		return cell(CoverCells.REGION, c)

	func point(at: Vector2i) -> PackedByteArray:
		return field.point(at) if field != null else PackedByteArray()

	func sample(uv: Vector2) -> Color:
		var s: int = noise_size
		var u: float = uv.x * s - 0.5
		var v: float = uv.y * s - 0.5
		var i: int = floori(u)
		var j: int = floori(v)
		var fu: float = u - i
		var fv: float = v - j
		var i0: int = posmod(i, s)
		var i1: int = posmod(i + 1, s)
		var j0: int = posmod(j, s)
		var j1: int = posmod(j + 1, s)
		var out := Color(0, 0, 0, 0)
		for ch: int in range(4):
			var a: float = noise[(j0 * s + i0) * 4 + ch]
			var b: float = noise[(j0 * s + i1) * 4 + ch]
			var c2: float = noise[(j1 * s + i0) * 4 + ch]
			var d: float = noise[(j1 * s + i1) * 4 + ch]
			out[ch] = lerpf(lerpf(a, b, fu), lerpf(c2, d, fu), fv) / 255.0
		return out


static func texture_point(src: Source, p: Vector2) -> Vector2:
	return Vector2(p.x / SIZE - src.west + 0.5, src.north + 0.5 + p.y / SIZE)

static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x / SIZE), roundi(-p.y / SIZE))

static func cell_middle(src: Source, c: Vector2i) -> Vector2:
	return Vector2((c.x + src.west) * SIZE, (c.y - src.north) * SIZE)

static func kind_of(byte: int) -> int:
	return byte & CoverCodecs.KIND_MASK

static func row_step(tx: PackedByteArray) -> int:
	return ((tx[0] >> CoverCodecs.ROW_SHIFT) << 3) | (tx[1] >> CoverCodecs.ROW_SHIFT)

static func read(src: Source, p: Vector2) -> Dictionary:
	var grounds: Dictionary[int, Array] = {}
	var accents: Dictionary = {}
	var planted: float = 0.0
	for corner: Array in GroundFieldFile.corners_of(p):
		var wc: float = corner[1]
		var bytes: PackedByteArray = src.point(corner[0]) if wc > 0.0 else PackedByteArray()
		if bytes.is_empty():
			continue
		var state: int = bytes[CoverCodecs.FIELD_STATES_AT] & CoverCodecs.STATE_MASK
		for e: int in range(CoverCodecs.FIELD_ENTRIES):
			var w: float = bytes[CoverCodecs.FIELD_WEIGHTS_AT + e] / 255.0 * wc
			if w <= 0.0:
				continue
			var key: int = bytes[CoverCodecs.FIELD_KEYS_AT + e]
			var kind: int = key & CoverCodecs.KIND_MASK
			if CoverCodecs.is_crop(kind) and (key >> CoverCodecs.FIELD_VARIANT_SHIFT) != CoverCodecs.VARIANT_WILD:
				planted += w
			_add_ground(grounds, kind, w, state)
		var grass: float = bytes[CoverCodecs.FIELD_GRASS_AT + 3] / 255.0 * wc
		if grass > 0.0:
			var share: float = bytes[CoverCodecs.FIELD_GRASS_AT + 2] / 255.0
			var grass_state: int = (bytes[CoverCodecs.FIELD_GRASS_AT] >> CoverCodecs.FIELD_GRASS_STATE_SHIFT) & CoverCodecs.STATE_MASK
			_add_ground(grounds, bytes[CoverCodecs.FIELD_GRASS_AT] & CoverCodecs.KIND_MASK, grass * share, grass_state)
			_add_ground(grounds, bytes[CoverCodecs.FIELD_GRASS_AT + 1] & CoverCodecs.KIND_MASK, grass * (1.0 - share), grass_state)
		for slot: int in range(CoverCodecs.ACCENT_SLOTS):
			var one: int = bytes[CoverCodecs.FIELD_ACCENTS_AT + slot]
			var kind: int = one & CoverCodecs.ACCENT_KIND_MASK
			var share: float = bytes[CoverCodecs.FIELD_ACCENT_SHARES_AT + slot] / 255.0 * wc
			if kind <= 0 or share <= 0.0:
				continue
			var had: Array = accents.get(kind, [0.0, 0.0])
			accents[kind] = [float(had[0]) + share, maxf(float(had[1]), 1.0 if (one & CoverCodecs.FIELD_FEW_BIT) != 0 else 0.0)]
	var kinds: Array = []
	for kind: int in grounds:
		if float(grounds[kind][0]) > 0.0:
			kinds.append([kind, grounds[kind][0], grounds[kind][1]])
	var r: Vector2 = texture_point(src, p)
	return {"field": planted, "kinds": kinds, "accents": accents, "home": Vector2(floorf(r.x), floorf(r.y)) + Vector2(0.5, 0.5)}

static func _add_ground(grounds: Dictionary[int, Array], kind: int, w: float, state: int) -> void:
	if w <= 0.0:
		return
	var had: Array = grounds.get(kind, [0.0, state])
	grounds[kind] = [float(had[0]) + w, state if w > float(had[0]) else int(had[1])]

static func cut(share: float) -> float:
	var q: float = clampf(1.0 - share, 0.02, 0.98)
	return 0.5 + CoverCodecs.NOISE_SD * log(q / (1.0 - q)) / 1.702

static func accent_mask(src: Source, p: Vector2, kind: int, share: float, few: float, home: Vector2) -> float:
	var row: Array = CoverCodecs.ACCENT_TABLE[kind]
	var scale: float = float(row[5]) * CoverCodecs.LAND_DETAIL_SCALE
	var seed := Vector2(kind * 0.137, kind * 0.291)
	var n: float = src.sample(p / (scale * 2.2) + seed).r * 0.62 + src.sample(p / (scale * 0.8) + Vector2(seed.y, seed.x)).r * 0.38
	var c: float = cut(share)
	var mask: float = smoothstep(c - CoverCodecs.MASK_EDGE, c + CoverCodecs.MASK_EDGE, n)
	if few > 0.0:
		var hc := Vector2i(floori(home.x), floori(home.y))
		var angle: float = ValueHash.cell(hc.x + kind * 7, hc.y + kind * 13) * TAU_F
		var away: float = lerpf(CoverCodecs.FEW_AWAY_NEAR, CoverCodecs.FEW_AWAY_FAR, ValueHash.cell(hc.y + kind * 31, hc.x + kind * 17)) \
			* CoverCodecs.LAND_DETAIL_SCALE
		var blob: Vector2 = Vector2(cos(angle), sin(angle)) * away / SIZE
		var r: Vector2 = texture_point(src, p)
		var d: float = ((r - home - blob) * SIZE).length() + (src.sample(p / 1.7 + seed).g - 0.5) * 0.8
		var radius: float = CoverCodecs.FEW_RADIUS * CoverCodecs.LAND_DETAIL_SCALE
		mask = maxf(mask, 1.0 - smoothstep(radius * 0.75, radius * 1.15, d))
	return mask

static func mask_at(src: Source, p: Vector2, kind: int) -> float:
	var here: Dictionary = read(src, p)
	var entry: Array = (here["accents"] as Dictionary).get(kind, [])
	if entry.is_empty():
		return 0.0
	return accent_mask(src, p, kind, float(entry[0]), float(entry[1]), here["home"])

static func rows_of(tx: PackedByteArray) -> Array:
	var k: int = kind_of(tx[0])
	var table: Array = CoverCodecs.CROP_ROW_TABLE[k - CoverCodecs.CROP_FIRST]
	var d: Vector2 = CoverCodecs.row_dir(row_step(tx))
	return [d, Vector2(-d.y, d.x), float(table[0]) * CoverCodecs.LAND_DETAIL_SCALE, float(table[1])]

static func row_across(tx: PackedByteArray, p: Vector2) -> float:
	var frame: Array = rows_of(tx)
	return p.dot(frame[1]) / float(frame[2])


static func hash_at(p: Vector2, salt: int) -> float:
	return ValueHash.cell(roundi(p.x * 100.0), roundi(p.y * 100.0), salt)

static func source_of(cells: Array[Image], folder: String, field_spec: Variant, west: int, north: int, classes: Image = null,
		country: Image = null, cells_wide: int = 0, field_plots: Array = []) -> Source:
	var field: GroundFieldFile = GroundFieldFile.open(folder, field_spec) if field_spec is Dictionary else null
	if field == null:
		push_error("CoverPlan: %s has no ground field (world.json surface.ground_field): no near cover pieces stand" % folder)
		return null
	return Source.new(cells, field, LandBind.noise_image(), west, north, field_plots).with_land(classes, country, cells_wide)

static func cover_dial(dial: Dictionary) -> Dictionary:
	return dial.get("cover", {}) if DistanceDial.on(dial) else {}

static func chunk_box(chunk: Vector2i, size: int) -> Rect2:
	var west: float = (chunk.x * size - 0.5) * SIZE
	var north: float = -((chunk.y * size + size - 1) + 0.5) * SIZE
	return Rect2(west, north, size * SIZE, size * SIZE)

static func plan_chunk(src: Source, chunk: Vector2i, size: int, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var rows: Array = []
	for i: int in range(size):
		for j: int in range(size):
			var cell := Vector2i(chunk.x * size + i, chunk.y * size + j)
			rows.append_array(plan_cell(src, Vector2i(cell.x - src.west, src.north - cell.y), detail, dial, clear))
	return rows

static func plan_grass_chunk(src: Source, chunk: Vector2i, size: int, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var rows: Array = []
	for i: int in range(size):
		for j: int in range(size):
			var cell := Vector2i(chunk.x * size + i, chunk.y * size + j)
			rows.append_array(plan_grass_cell(src, Vector2i(cell.x - src.west, src.north - cell.y), detail, dial, clear))
	return rows

static func plan_cell(src: Source, c: Vector2i, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var out: Array = []
	var tx: PackedByteArray = src.base(c)
	var share: float = float(detail.get("share", 1.0))
	plan_road_stones(src, c, share, dial, clear, out)
	if kind_of(tx[0]) == 0 and kind_of(src.region(c)[0]) == 0:
		plan_accents(src, c, share, dial, clear, out)
		return out
	if SideFalloff.crop_cell(tx):
		plan_field(src, c, tx, share, dial, clear, out)
	plan_accents(src, c, share, dial, clear, out)
	plan_tufts(src, c, share, dial, clear, out, Ground.new(src))
	return out

static func cell_box(src: Source, c: Vector2i) -> Rect2:
	var middle: Vector2 = cell_middle(src, c)
	return Rect2(middle - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE))

static func pick(list: Array, h: float) -> Variant:
	return list[mini(int(h * list.size()), list.size() - 1)]

static func height_of(piece: String, h: float) -> float:
	var range_: Array = PiecePlacer.kind_row(piece)["height"]
	return lerpf(float(range_[0]), float(range_[1]), h) * CoverCodecs.LAND_DETAIL_SCALE

static func row_of(piece: String, step: float, share: float, dial: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var kind: Dictionary = PiecePlacer.kind_row(piece)
	var range_: Array = kind["height"]
	var lds: float = CoverCodecs.LAND_DETAIL_SCALE
	var row: Dictionary = {"step": step, "class": str(kind["class"]), "share": share, "height": [float(range_[0]) * lds, float(range_[1]) * lds],
		"jitter": float(kind.get("jitter", 0.0)), "yaw": str(kind.get("yaw", "free")), "dial": PiecePlacer.cover_classes(cover_dial(dial), dial),
		"starts": DistanceDial.starts(dial), "spacing": float(PiecePlacer.layer().get("counted_spacing", 3.0)) * lds}
	row.merge(extra, true)
	return row

static func add_poses(out: Array, piece: String, poses: Array, tint: Color) -> void:
	for pose: Array in poses:
		var row: Array = [piece, pose[0], pose[1], pose[2], tint, pose[3], pose[4], pose[5]]
		if pose.size() > POSE_BUNCH:
			row.append_array([pose[2], pose[POSE_BUNCH]])
		out.append(row)

static func wheat_height(p: Vector2, tall: float) -> float:
	return minf(tall, WHEAT_KNEE_CAP * lerpf(WHEAT_KNEE_LOW, 1.0, hash_at(p, 95)))

static func wheat_reach(tall: float) -> float:
	return float((CLUMPS["stalks"] as Dictionary).get("reach", 0.65)) * tall

static func ease_gap(area: ActiveArea, local: Vector3, reach: float) -> float:
	if not area.keeps_clear(local, reach + WHEAT_KNEE_EASE):
		if not area.keeps_clear(local, reach):
			return 0.0
		var low: float = reach
		var high: float = reach + WHEAT_KNEE_EASE
		for i: int in range(5):
			var mid: float = (low + high) * 0.5
			if area.keeps_clear(local, mid):
				low = mid
			else:
				high = mid
		return low - reach
	return WHEAT_KNEE_EASE

static func add_wheat_poses(out: Array, piece: String, poses: Array, tint: Color, clear: Array, plot: Rect2) -> void:
	for pose: Array in poses:
		var p: Vector2 = pose[0]
		var tall: float = float(pose[2])
		var reach: float = wheat_reach(tall)
		if not plot.grow(-reach).has_point(p):
			continue
		var target: float = tall
		var short: float = tall
		var sized: bool = false
		var allowed: bool = true
		for c: PiecePlacer.Clear in clear:
			var local := Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y)
			if c.area.indoor:
				if not c.area.allows(local, reach, tall):
					allowed = false
					break
				continue
			if not c.area.clears_swing(local, reach) or c.area.at_door(local, reach):
				allowed = false
				break
			var gap: float = ease_gap(c.area, local, reach)
			if gap >= WHEAT_KNEE_EASE:
				continue
			if not sized:
				short = wheat_height(p, tall)
				sized = true
			var wanted: float = short if gap <= 0.0 else lerpf(short, tall, smoothstep(0.0, WHEAT_KNEE_EASE, gap))
			target = minf(target, wanted)
		if not allowed:
			continue
		out.append([piece, p, pose[1], target, tint, pose[3], pose[4], pose[5], tall])

static func plan_field(src: Source, c: Vector2i, tx: PackedByteArray, share: float, dial: Dictionary, clear: Array, out: Array) -> void:
	var kind: String = CoverCodecs.BASE_KINDS[kind_of(tx[0])]
	var state: int = tx[3] & CoverCodecs.STATE_MASK
	var variant: int = (tx[3] >> CoverCodecs.VARIANT_SHIFT) & CoverCodecs.VARIANT_MASK
	var state_name: String = CoverCodecs.STATES[state]
	if state_name == "burnt":
		return
	var cut_: bool = state_name == "harvested" or variant == CoverCodecs.VARIANT_STUBBLE
	var cover: Dictionary = PiecePlacer.layer()
	var fields: Dictionary = cover.get("fields", {})
	var field: Dictionary = fields.get(kind, fields.get("other", {}))
	var sparse: float = float(cover.get("fallow", 1.0)) if state_name == "fallow" else 1.0
	var frame: Array = rows_of(tx)
	var along: Vector2 = frame[0]
	var across: Vector2 = frame[1]
	var spacing: float = frame[2]
	var ridge: float = frame[3]
	var box: Rect2 = cell_box(src, c)
	var inset: float = SIZE * (0.5 - CoverCodecs.FIELD_MARGIN - CoverCodecs.FIELD_EDGE_BAND)
	var middle: Vector2 = box.get_center()
	var plot := Rect2(middle - Vector2(inset, inset), Vector2(inset, inset) * 2.0)
	if src.plots.has(c):
		var bounds: Rect2 = src.plots[c]
		var field_plot := Rect2(box.position + bounds.position, bounds.size).grow(-SIZE * (CoverCodecs.FIELD_MARGIN + CoverCodecs.FIELD_EDGE_BAND))
		plot = plot.intersection(field_plot)
	if plot.size.x <= 0.0 or plot.size.y <= 0.0:
		return
	var lo_a: float = INF
	var hi_a: float = -INF
	var lo_l: float = INF
	var hi_l: float = -INF
	for corner: Vector2 in [plot.position, plot.position + Vector2(plot.size.x, 0), plot.position + Vector2(0, plot.size.y), plot.end]:
		lo_a = minf(lo_a, corner.dot(across))
		hi_a = maxf(hi_a, corner.dot(across))
		lo_l = minf(lo_l, corner.dot(along))
		hi_l = maxf(hi_l, corner.dot(along))
	var tint := Color(1, 1, 1)
	if state_name == "withered":
		tint = Color(1.05, 0.95, 0.78)
	elif state_name == "fallow":
		tint = Color(0.95, 0.95, 0.88)
	elif kind == "crop_grain" and not cut_:
		tint = pick(GRAIN_RIPENESS, ValueHash.cell(row_step(tx), 0, 31))
	var whole: Dictionary = PiecePlacer.amount(PiecePlacer.WHOLE)
	var lines := PackedFloat32Array()
	var keys := PackedInt32Array()
	for k: int in range(floori(lo_a / spacing), ceili(hi_a / spacing) + 1):
		var line: float = (k + ridge * 0.5) * spacing
		if line >= lo_a and line <= hi_a:
			lines.append(line)
			keys.append(k)
	var on_lines := func(every: int, first: bool) -> PiecePlacer.Area:
		var area: PiecePlacer.Area = PiecePlacer.area_of(plot)
		area.layout = "lines"
		area.along = along
		area.across = across
		area.span = Vector2(lo_l, hi_l)
		var these := PackedFloat32Array()
		var their_keys := PackedInt32Array()
		for n: int in range(lines.size()):
			if (posmod(keys[n], every) == 0) == first:
				these.append(lines[n])
				their_keys.append(keys[n])
		area.lines = these
		area.keys = their_keys
		return area
	var seed: int = row_step(tx) * 8
	var live_grain: bool = kind == "crop_grain" and state_name == "growing" and not cut_
	for piece: String in field.get("cut" if cut_ and field.has("cut") else "growing", []):
		var row: Dictionary = PiecePlacer.kind_row(piece)
		var step: float = float(row["step"]) * CoverCodecs.LAND_DETAIL_SCALE if row.has("step") else spacing
		var thin: float = (share if bool(row.get("tier", true)) else 1.0) * (sparse if bool(row.get("fallow", true)) else 1.0)
		var area: PiecePlacer.Area
		if str(row.get("layout", "lines")) == "grid":
			area = PiecePlacer.area_of(plot)
			area.layout = "grid"
			area.along = along
			area.across = across
			area.origin = Vector2(middle.dot(across), middle.dot(along))
			area.reach = ceili(inset * sqrt(2.0) / step)
		else:
			area = on_lines.call(int(row.get("every", 1)), not bool(row.get("between", false)))
		var wheat_piece: bool = live_grain and piece == "stalks"
		var place_clear: Array = [] if wheat_piece else clear
		var poses: Array = PiecePlacer.place(area, place_clear, row_of(piece, step, thin, dial), whole,
			int(row["seed"]) if row.has("seed") else seed + int(row.get("salt", 0)))
		if wheat_piece:
			add_wheat_poses(out, piece, poses, tint, clear, plot)
			continue
		var mixes: Dictionary = row.get("mixes", {})
		if mixes.is_empty():
			add_poses(out, piece, poses, tint)
			continue
		for pose: Array in poses:
			var which: String = piece
			var u: float = hash_at(pose[0], 23)
			for other: String in mixes:
				u -= float(mixes[other])
				if u < 0.0:
					which = other
					break
			add_poses(out, which, [[pose[0], pose[1], height_of(which, hash_at(pose[0], 25)), pose[3], pose[4], pose[5]]], tint)

static func accent_amount(src: Source, c: Vector2i, slot: int) -> Dictionary:
	var v: int = src.accents(c)[slot]
	var name: String = CoverCodecs.ACCENT_KINDS[v & CoverCodecs.ACCENT_KIND_MASK]
	var size: int = (v >> CoverCodecs.ACCENT_SIZE_SHIFT) & CoverCodecs.ACCENT_SIZE_MASK
	var counted: Array = CoverCodecs.ACCENT_COUNTS.get(name, [])
	if not counted.is_empty():
		return PiecePlacer.amount(PiecePlacer.COUNTED, int(counted[clampi(size - 1, 0, 2)]))
	var region: PackedByteArray = src.region(c)
	if CoverCodecs.littered(region[0], region[1], slot):
		return PiecePlacer.amount(PiecePlacer.LITTERED)
	return PiecePlacer.amount([PiecePlacer.FEW, PiecePlacer.PATCHES, PiecePlacer.WHOLE][clampi(size - 1, 0, 2)])

static func plan_road_stones(src: Source, c: Vector2i, share: float, dial: Dictionary, clear: Array, out: Array) -> void:
	var region: PackedByteArray = src.region(c)
	var surface: int = (region[3] >> CoverCodecs.ROAD_SURFACE_SHIFT) & CoverCodecs.ROAD_SURFACE_MASK
	if surface <= 0 or surface >= CoverCodecs.ROAD_SURFACES.size():
		return
	var table: Array = ROAD_STONE_DENSITY.get(CoverCodecs.ROAD_SURFACES[surface], [])
	var density: float = float(table[(region[0] >> CoverCodecs.ROAD_CONDITION_SHIFT) & CoverCodecs.ROAD_CONDITION_MASK]) if not table.is_empty() else 0.0
	if density <= 0.0:
		return
	var step: float = sqrt(100.0 / (density * 2.0)) * CoverCodecs.LAND_DETAIL_SCALE
	var area: PiecePlacer.Area = PiecePlacer.area_of(cell_box(src, c))
	add_poses(out, "road_stone", PiecePlacer.place(area, clear, row_of("road_stone", step, share, dial), PiecePlacer.amount(PiecePlacer.WHOLE), 120),
		Color(1, 1, 1))

static func plan_accents(src: Source, c: Vector2i, share: float, dial: Dictionary, clear: Array, out: Array) -> void:
	var acc: PackedByteArray = src.accents(c)
	var box: Rect2 = cell_box(src, c)
	for s: int in range(4):
		var kind: int = acc[s] & CoverCodecs.ACCENT_KIND_MASK
		if kind <= 0:
			continue
		var pieces: Array = ACCENT_PIECES.get(CoverCodecs.ACCENT_KINDS[kind], [])
		if pieces.is_empty():
			continue
		var density: float = float(CoverCodecs.ACCENT_TABLE[kind][6])
		var step: float = (sqrt(100.0 / density) if density > 0.0 else 2.0) * CoverCodecs.LAND_DETAIL_SCALE
		var area: PiecePlacer.Area = PiecePlacer.area_of(box, func(p: Vector2) -> float: return mask_at(src, p, kind), MASK_KEEP)
		var piece: String = pieces[0]
		var poses: Array = PiecePlacer.place(area, clear, row_of(piece, step, share, dial), accent_amount(src, c, s), kind)
		add_poses(out, piece, bunched(poses, PiecePlacer.kind_row(piece).get("bunch", {}) as Dictionary, area, clear), Color(1, 1, 1))

static func bunched(poses: Array, bunch: Dictionary, area: PiecePlacer.Area, clear: Array) -> Array:
	if bunch.is_empty():
		return poses
	var least: int = bunch["least"]
	var most: int = bunch["most"]
	var apart: float = bunch["apart"]
	var disc: bool = bunch.get("shape", "ring") == "disc"
	var out: Array = []
	for pose: Array in poses:
		var at: Vector2 = pose[0]
		out.append(pose + [at])
		var more: int = mini(least + int(hash_at(at, 31) * float(most - least + 1)), most) - 1
		var turn: float = hash_at(at, 32) * TAU
		for n: int in range(more):
			var round_by: float = GOLDEN_ANGLE * float(n) if disc else TAU * float(n) / float(more)
			var reach: float = apart * sqrt(float(n + 1)) if disc else apart
			var p: Vector2 = at + Vector2.from_angle(turn + round_by) * reach
			if area.holds(p, PiecePlacer.h(p, 33)) and PiecePlacer.clear_allows(clear, p, float(pose[2])):
				out.append([p, hash_at(p, 34) * TAU, pose[2], pose[3], pose[4], pose[5], at])
	return out

class Ground:
	extends RefCounted
	var src: Source
	var cache: Dictionary[Vector2i, Dictionary] = {}

	func _init(source: Source) -> void:
		src = source

	func at(p: Vector2) -> Dictionary:
		var key := Vector2i(floori(p.x / CoverPlan.READ_STEP), floori(p.y / CoverPlan.READ_STEP))
		if not cache.has(key):
			cache[key] = CoverPlan.summary(src, (Vector2(key) + Vector2(0.5, 0.5)) * CoverPlan.READ_STEP)
		return cache[key]

static func summary(src: Source, p: Vector2) -> Dictionary:
	var here: Dictionary = read(src, p)
	var w: Dictionary = {}
	var states: Dictionary = {}
	var total: float = 0.0
	for e: Array in here["kinds"]:
		var k: int = int(e[0])
		var name: String = CoverCodecs.BASE_KINDS[k] if k < CoverCodecs.BASE_KIND_COUNT else "unknown"
		total += float(e[1])
		if CoverCodecs.STATES[int(e[2])] == "burnt":
			continue
		w[name] = float(w.get(name, 0.0)) + float(e[1])
		states[name] = int(e[2])
	return {"w": w, "state": states, "total": total, "field": here["field"], "accents": here["accents"], "home": here["home"],
		"land": maxf(0.0, 1.0 - total) * src.land_share(p)}

static func state_tint(e: Dictionary, name: String) -> Color:
	var state: int = int((e["state"] as Dictionary).get(name, 0))
	return Color(1.08, 0.98, 0.78) if CoverCodecs.STATES[state] == "withered" else Color(1, 1, 1)

static func plan_tufts(src: Source, c: Vector2i, share: float, dial: Dictionary, clear: Array, out: Array, ground: Ground) -> void:
	var box: Rect2 = cell_box(src, c)
	var found: Dictionary = {}
	var across: int = ceili(SIZE / READ_STEP)
	for i: int in range(across):
		for j: int in range(across):
			for name: String in (ground.at(box.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * READ_STEP)["w"] as Dictionary):
				if TUFTS.has(name):
					found[name] = true
	for name: String in TUFTS:
		if not found.has(name):
			continue
		var piece: String = TUFTS[name][0]
		var area: PiecePlacer.Area = PiecePlacer.area_of(box, func(p: Vector2) -> float:
			var e: Dictionary = ground.at(p)
			return 0.0 if float(e["field"]) > 0.5 or float(e["total"]) <= 0.0 else float((e["w"] as Dictionary).get(name, 0.0)) / float(e["total"]))
		area.by_share = true
		var step: float = sqrt(100.0 / float(TUFTS[name][1])) * CoverCodecs.LAND_DETAIL_SCALE
		var poses: Array = PiecePlacer.place(area, clear, row_of(piece, step, share, dial), PiecePlacer.amount(PiecePlacer.WHOLE),
				TUFTS.keys().find(name) * 3 + 40)
		for pose: Array in bunched(poses, PiecePlacer.kind_row(piece).get("bunch", {}) as Dictionary, area, clear):
			add_poses(out, piece, [pose], state_tint(ground.at(pose[0]), name))

static func grass_share(e: Dictionary) -> float:
	if float(e["field"]) > 0.5:
		return 0.0
	var s: float = float(e["land"]) * LAND_GRASS
	var w: Dictionary = e["w"]
	for name: String in w:
		s += float(w[name]) * float(GRASS.get(name, 0.0))
	return clampf(s, 0.0, 1.0)

static func grass_piece(src: Source, e: Dictionary, p: Vector2) -> String:
	var accents: Dictionary = e["accents"]
	var u: float = hash_at(p, 61)
	for pair: Array in [["clover", "fine_clover", CLOVER_SHARE], ["wildflowers", "fine_flowers", FLOWER_SHARE]]:
		var k: int = CoverCodecs.ACCENT_KINDS.find(pair[0])
		if accents.has(k) and u < float(pair[2]):
			var entry: Array = accents[k]
			if accent_mask(src, p, k, float(entry[0]), float(entry[1]), e["home"]) > GRASS_ACCENT_MASK:
				return str(pair[1])
	var w: Dictionary = e["w"]
	var dry: float = 0.0
	var worn: float = 0.0
	for name: String in w:
		var part: float = float(w[name]) * float(GRASS.get(name, 0.0))
		if name in DRY_KINDS or CoverCodecs.STATES[int((e["state"] as Dictionary).get(name, 0))] == "withered":
			dry += part
		elif name in WORN_KINDS:
			worn += part
	var all: float = maxf(grass_share(e), 1e-6)
	var v: float = hash_at(p, 62) * all
	if v < dry:
		return "fine_dry"
	return "fine_worn" if v < dry + worn else "fine_grass"

static func ground_meadow_share(e: Dictionary) -> float:
	if float(e["field"]) > 0.5:
		return 0.0
	var total: float = 0.0
	var lush: float = 0.0
	var turf: float = 0.0
	var w: Dictionary = e["w"]
	var states: Dictionary = e["state"]
	for name: String in w:
		if CoverCodecs.STATES[int(states.get(name, 0))] == "withered":
			continue
		var part: float = float(w[name])
		total += part
		if name in MEADOW_PATCH_KINDS:
			lush += part
		elif name == "turf":
			turf += part
	if total <= 0.0 or lush <= turf:
		return 0.0
	return smoothstep(0.25, 0.5, lush / total)

static func swath_at(src: Source, p: Vector2) -> float:
	var zone: Color = src.sample(p / SWATH_ZONE_SCALE + SWATH_ZONE_OFFSET)
	var spot: Color = src.sample(p / SWATH_SPOT_SCALE + SWATH_SPOT_OFFSET)
	return zone.a * 0.7 + spot.b * 0.3

static func plan_grass_cell(src: Source, c: Vector2i, detail: Dictionary, dial: Dictionary = {}, clear: Array = [],
		ground: Ground = null) -> Array:
	var out: Array = []
	if ground == null:
		ground = Ground.new(src)
	var box: Rect2 = cell_box(src, c)
	var share: float = float(detail.get("grass_share", 1.0))
	var lds: float = CoverCodecs.LAND_DETAIL_SCALE
	var area: PiecePlacer.Area = PiecePlacer.area_of(box, func(p: Vector2) -> float: return grass_share(ground.at(p)))
	area.by_share = true
	var whole: Dictionary = PiecePlacer.amount(PiecePlacer.WHOLE)
	for pose: Array in PiecePlacer.place(area, [], row_of("fine_grass", sqrt(100.0 / GRASS_DENSITY) * lds, share, dial), whole, 70):
		var p: Vector2 = pose[0]
		if not PiecePlacer.clear_grows(clear, p):
			continue
		var e: Dictionary = ground.at(p)
		var piece: String = grass_piece(src, e, p)
		var warm: float = 0.0
		var lush: float = 0.0
		var patched: bool = false
		var tint := Color(1, 1, 1)
		if piece == "fine_grass":
			var meadow: float = ground_meadow_share(e)
			if meadow > 0.0:
				warm = smoothstep(SWATH_SMOOTH.x, SWATH_SMOOTH.y, swath_at(src, p))
				lush = 1.0 - warm
				if hash_at(p, 63) < lush * meadow * MEADOW_TALL_SHARE:
					piece = "fine_tall"
				tint = MEADOW_WARM_TINT if warm >= 0.5 else MEADOW_COOL_TINT
				patched = true
		var tall: float = height_of(piece, PiecePlacer.h(p, 73))
		if patched and piece != "fine_tall":
			tall *= lerpf(1.0, MEADOW_SHORT_SHRINK, warm) * lerpf(1.0, MEADOW_LUSH_GROW, lush)
		for name: String in (e["state"] as Dictionary):
			if CoverCodecs.STATES[int(e["state"][name])] == "withered":
				tint = Color(1.08, 0.98, 0.78)
		out.append([piece, p, pose[1], tall, tint, pose[3], pose[4], pose[5]])
	var tall_area: PiecePlacer.Area = PiecePlacer.area_of(box, func(p: Vector2) -> float:
		var e: Dictionary = ground.at(p)
		return 0.0 if float(e["field"]) > 0.5 or float(e["total"]) <= 0.0 else float((e["w"] as Dictionary).get("tall_grass", 0.0)) / float(e["total"]))
	tall_area.by_share = true
	for pose: Array in PiecePlacer.place(tall_area, [], row_of("fine_tall", sqrt(100.0 / TALL_DENSITY) * lds, share, dial), whole, 80):
		if not PiecePlacer.clear_grows(clear, pose[0]):
			continue
		add_poses(out, "fine_tall", [pose], state_tint(ground.at(pose[0]), "tall_grass"))
	return out
