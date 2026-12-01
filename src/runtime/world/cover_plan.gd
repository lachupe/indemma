class_name CoverPlan
extends RefCounted

# What stands on the land cover near the camera (FEAT.290 cover detail, 2026-11-16): the crops in their fields' rows, the plants of the
# accents in the patches the land shader draws, the low tufts of the ground's kind. Planned here, drawn by CoverClutter.
#
# Who decides: the bake. cover.bin says, cell by cell, which kinds lie there, in what state, which accents at what size, and a field's row
# direction (bake/cover_stage.py, bake/cover_codecs.py); nothing here chooses a kind. Where each piece stands is a pure function of those
# bytes and the land shader's own noise (WorldTerrain.noise_image(), the same image the shader samples): the patch masks, the cells'
# wander and blend and a `few` accent's sure blob are cover_ground.gdshaderinc's, ported line for line (accent_mask(), read()), so a plant
# stands inside the patch the shader tints, and a crop on the ridge the shader stripes. The pieces are seeded from the bake's data the way
# the shader's patches are, not decided again: the same bytes give the same pieces on every machine, and they are not written to a file
# (tens of thousands a view; the archived land clutter and the design, section 6, plan them from cover.bin the same way).
#
# Everything is in absolute world units (x east, z south: the window's point plus its origin cell times Grid.SIZE), as the shader's patches
# are (cover_abs()). Sizes and spacings are times CoverCodecs.LAND_DETAIL_SCALE (one factor for the land's detail: the user may change the
# outdoor scale); densities are per 100 square detail units, so a smaller scale stands more, smaller pieces in a room.
#
# A plan row: [piece name (PiecePlacer.kind_row()), absolute point Vector2 (x, z), yaw (radians), height (units), tint Color, start (the distance dial's t
# at which it grows in: 0 near), dial class code, size far]: INSTANCE_CUSTOM (start, code, size far, 0), distance_dial.gdshaderinc.
# Every piece is laid by PiecePlacer.place() (FEAT.298, FEAT.306: one placer), once at the finest rank the dial asks, the rooms' active
# areas clear (RoomArea, the caller's `clear`); the caller sets each on the ground and leaves out what the maps refuse (a road, water, a
# slope, a building).
#
# Two layers (CoverClutter.layer): "cover" (plan_chunk(): crops, accents' plants, the tufts of heath, marsh, fallow and stony ground)
# and "grass" (plan_grass_chunk(): the near grass, dense and fine, on every open grass ground, the land's own grass where no reading is
# (Source.land_share(), the land shader's choice of its own grass, ported), with dry stems, flowers, clover and worn ground by the reading).

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

const SIZE: float = 16.0
const TAU_F: float = 6.2831853

## The pieces' looks, heights, layouts and dial classes are their data rows (data/render/piece_kinds.json `cover`, PiecePlacer.kind_row():
## FEAT.306 step 3, one row per kind; nothing here keeps a piece's number).

## The procedural clumps (CoverClutter.clump_mesh()): blades (thin tapering quads round the middle), how wide the clump spreads (a share
## of its height), how far the blades lean, the colour at the foot and at the tip (sRGB), and `round` for a dome of leaves instead.
const CLUMPS: Dictionary = {
	"stalks": {"blades": 14, "spread": 0.5, "lean": 0.1, "width": 0.05, "foot": Color(0.40, 0.46, 0.22), "tip": Color(0.72, 0.68, 0.36),
		"ear": Color(0.90, 0.78, 0.42)},
	"stubble": {"blades": 12, "spread": 0.6, "lean": 0.06, "width": 0.05, "foot": Color(0.50, 0.45, 0.28), "tip": Color(0.80, 0.72, 0.48)},
	"leafy": {"blades": 7, "spread": 0.9, "lean": 0.6, "foot": Color(0.20, 0.30, 0.14), "tip": Color(0.34, 0.46, 0.22), "round": true},
	"leafy_tall": {"blades": 7, "spread": 0.6, "lean": 0.35, "foot": Color(0.24, 0.33, 0.15), "tip": Color(0.42, 0.50, 0.24)},
	"vine": {"blades": 5, "spread": 0.45, "lean": 0.3, "foot": Color(0.30, 0.24, 0.16), "tip": Color(0.30, 0.40, 0.18), "round": true},
	"vine_leaf": {"blades": 7, "spread": 0.8, "lean": 0.5, "foot": Color(0.18, 0.26, 0.10), "tip": Color(0.30, 0.42, 0.16), "round": true},
	"flowers": {"blades": 6, "spread": 0.5, "lean": 0.2, "foot": Color(0.30, 0.38, 0.18), "tip": Color(0.86, 0.80, 0.52)},
	"clover": {"blades": 6, "spread": 1.6, "lean": 0.7, "foot": Color(0.22, 0.34, 0.16), "tip": Color(0.30, 0.42, 0.20), "round": true},
	"bloom": {"blades": 6, "spread": 0.5, "lean": 0.2, "foot": Color(0.30, 0.40, 0.20), "tip": Color(0.92, 0.84, 0.52)},
	"thorns": {"blades": 9, "spread": 0.8, "lean": 0.45, "foot": Color(0.24, 0.20, 0.14), "tip": Color(0.30, 0.34, 0.20)},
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
	# the near grass (CoverClutter.clump_mesh()' fine keys): a clump stands wide and low (`spread` its width as a share of its height),
	# each blade one tapering triangle `width` (a share of the height) either side at its foot; `head_r` and `leaf_r` a flower head's and
	# a clover leaflet's radius (shares of the height); `low` the shortest blade's share of the clump's height, `lean_vary` each
	# blade's lean drawn from that share of `lean` up, `hue` how much one blade's colour strays from another's, `dry` the share of dry
	# stems (coloured `dry_foot` to `dry_tip`), `heads` small flower heads on that many blade tips (colours `head_colours`), `leaves`
	# clover's trefoils round the foot (colour `leaf`); VARIANTS meshes of each: a dense clump, a loose one and a few singles.
	"fine_grass": {"blades": 28, "spread": 3.4, "lean": 0.38, "width": 0.09, "low": 0.35, "lean_vary": 0.2, "hue": 0.22,
		"foot": Color(0.26, 0.33, 0.15), "tip": Color(0.52, 0.58, 0.30), "dry": 0.12, "dry_foot": Color(0.42, 0.40, 0.24),
		"dry_tip": Color(0.74, 0.66, 0.42)},
	"fine_tall": {"blades": 22, "spread": 2.0, "lean": 0.3, "width": 0.07, "low": 0.45, "lean_vary": 0.25, "hue": 0.2,
		"foot": Color(0.27, 0.34, 0.15), "tip": Color(0.58, 0.60, 0.30), "dry": 0.15, "dry_foot": Color(0.44, 0.42, 0.24),
		"dry_tip": Color(0.78, 0.70, 0.46)},
	"fine_dry": {"blades": 24, "spread": 3.4, "lean": 0.42, "width": 0.09, "low": 0.35, "lean_vary": 0.2, "hue": 0.18,
		"foot": Color(0.36, 0.38, 0.20), "tip": Color(0.62, 0.58, 0.32), "dry": 0.55, "dry_foot": Color(0.48, 0.44, 0.26),
		"dry_tip": Color(0.80, 0.71, 0.46)},
	"fine_worn": {"blades": 12, "spread": 3.5, "lean": 0.35, "width": 0.1, "low": 0.4, "lean_vary": 0.3, "hue": 0.25,
		"foot": Color(0.30, 0.34, 0.18), "tip": Color(0.50, 0.52, 0.30), "dry": 0.3, "dry_foot": Color(0.46, 0.42, 0.28),
		"dry_tip": Color(0.66, 0.60, 0.42)},
	"fine_flowers": {"blades": 22, "spread": 3.4, "lean": 0.34, "width": 0.09, "low": 0.4, "lean_vary": 0.2, "hue": 0.2,
		"foot": Color(0.24, 0.34, 0.14), "tip": Color(0.48, 0.58, 0.26), "heads": 5, "head_r": 0.16,
		"head_colours": [Color(0.94, 0.90, 0.72), Color(0.92, 0.80, 0.30), Color(0.66, 0.52, 0.80), Color(0.88, 0.56, 0.62)]},
	"fine_clover": {"blades": 6, "spread": 5.0, "lean": 0.3, "width": 0.3, "low": 0.5, "lean_vary": 0.3, "hue": 0.15,
		"foot": Color(0.22, 0.32, 0.14), "tip": Color(0.40, 0.50, 0.22), "leaves": 9, "leaf_r": 0.9, "leaf": Color(0.24, 0.40, 0.18),
		"heads": 2, "head_r": 0.6, "head_colours": [Color(0.92, 0.90, 0.88), Color(0.80, 0.52, 0.66)]},
}
## The near grass's meshes of a clump: dense, loose, a few singles (blades as a share of the spec's).
const VARIANTS: Array[float] = [1.0, 0.6, 0.35]

## An accent kind's pieces (CoverCodecs.ACCENT_KINDS) and, for the scattered ones, the table's density (per 100 square detail units of its
## patch). `hedge` is the sides' run, no piece here; the counted ones (stumps, fallen trees) stand ACCENT_COUNTS a cell.
const ACCENT_PIECES: Dictionary = {
	"wildflowers": ["flowers"], "clover": ["clover"], "named_bloom": ["named_bloom"], "bushes": ["bush"], "thorns": ["thorns"],
	"thistles": ["thistle"], "nettles": ["nettle"], "brambles": ["bramble"], "roses": ["rose"], "thicket": ["thicket"], "weeds": ["weeds"],
	"bracken": ["bracken"], "gorse": ["gorse"], "reeds": ["reed"], "boulders": ["boulder"], "stones": ["stone"], "stumps": ["stump"],
	"fallen_trees": ["fallen_tree"], "charred_beams": ["charred_beams"], "debris": ["debris"], "burned_trees": ["burned_tree"],
	"ruined_barn": ["ruined_barn"], "burned_house": ["burned_house"],
}
## The accents with no model of their own yet (their stand-in is a procedural clump): docs/model-requests.md rows (FEAT.290 cover detail).
## The dense ones want a light model (a few hundred triangles): they stand tens to a patch. Thicket takes the forest-edge thicket model.
const WANTS_MODEL: Array[String] = ["wildflowers", "clover", "thistles", "roses", "weeds", "bracken", "thorns"]

## Loose stones on and beside a country way (roads-4): per 100 square detail units of the cell, by the way's surface (CoverCodecs.ROAD_SURFACES)
## and its condition [kept, worn, overgrown, ruined] (the bake's, from the way's words: bake/road_surfaces.py). A stony way holds the most;
## a made road only where it is neglected (stones come loose); mud and sand none. CoverClutter keeps the stones that fall on or beside the
## way (the paint's path distance).
const ROAD_STONE_DENSITY: Dictionary = {
	"dirt": [0.0, 3.0, 5.0, 14.0], "grassy": [0.0, 3.0, 7.0, 14.0], "rutted": [0.0, 5.0, 7.0, 16.0], "gravel": [3.0, 8.0, 10.0, 20.0],
	"stony": [6.0, 14.0, 16.0, 30.0], "broken": [2.0, 7.0, 10.0, 20.0], "paved": [0.0, 2.0, 5.0, 12.0], "cobbles": [0.0, 2.0, 5.0, 12.0],
	"white_stone": [0.0, 0.0, 2.0, 7.0], "flagstones": [0.0, 0.0, 2.0, 8.0], "setts": [0.0, 0.0, 2.0, 8.0], "dwarven_tiles": [0.0, 0.0, 2.0, 8.0],
}

## The low tufts by base kind (layer "cover"): [piece, density per 100 square detail units]. The grass family's are the near grass's
## (GRASS). Marsh grass's blades turn reeds near open water (CoverClutter).
const TUFTS: Dictionary = {
	"heath": ["heather", 22.0], "fallow": ["weeds", 18.0], "marsh_grass": ["marsh_blades", 30.0], "gravel": ["stone", 20.0],
	"scree": ["stone", 30.0],
}
## The near grass (layer "grass"): its densest (per 100 square detail units, a meadow's) and each ground's share of it; the land's own
## grass (no reading) LAND_GRASS; worn ground (bare earth and its like, and a path's verge, CoverClutter) short and sparse.
const GRASS_DENSITY: float = 320.0
const GRASS: Dictionary = {
	"meadow": 1.0, "grass": 0.7, "pasture": 0.75, "turf": 0.5, "unknown": 0.55, "tall_grass": 0.5, "dry_grass": 0.8, "dunes": 0.15, "fallow": 0.35,
	"heath": 0.2, "marsh_grass": 0.15, "bare_earth": 0.2, "loam": 0.25, "clay": 0.15, "chalk": 0.15, "moss": 0.15,
}
const LAND_GRASS: float = 0.7
const TALL_DENSITY: float = 80.0
const DRY_KINDS: Array[String] = ["dry_grass", "dunes"]
const WORN_KINDS: Array[String] = ["bare_earth", "loam", "clay", "chalk", "fallow"]
## Where a near grass clump flowers or turns clover: the accent's patch mask over GRASS_ACCENT_MASK, then that share of the clumps there.
const GRASS_ACCENT_MASK: float = 0.4
const FLOWER_SHARE: float = 0.45
const CLOVER_SHARE: float = 0.7
## How coarse the ground's kinds are read for the tufts and the grass (units): one read() a square; the patches' masks stay exact.
const READ_STEP: float = 2.0
## How the tiers of the Graphics dialog's small-prop detail draw: reach (units) of the crops and plants, of the tufts, and the share of each
## density kept. The Laptop preset is `near`.
## `grass_reach` the near grass's (layer "grass", units from the focus), `grass_share` the share of its near ranks kept.
const DETAIL: Dictionary = {
	"near": {"reach": 56.0, "tuft_reach": 40.0, "share": 0.6, "grass_reach": 30.0, "grass_share": 0.8},
	"normal": {"reach": 72.0, "tuft_reach": 56.0, "share": 1.0, "grass_reach": 40.0, "grass_share": 1.0},
	"far": {"reach": 80.0, "tuft_reach": 64.0, "share": 1.0, "grass_reach": 48.0, "grass_share": 1.0},
}
## Growing grain's ripeness, one of these a field (its row step's hash): young green, turning, golden. Multiplies the stalks' colours.
const GRAIN_RIPENESS: Array[Color] = [Color(0.78, 1.0, 0.72), Color(0.92, 1.0, 0.84), Color(1.06, 1.0, 0.86)]
## The mask a plant needs to stand: the patch's middle, not its soft edge.
const MASK_KEEP: float = 0.5


## The cover map and the shader's noise, read on the CPU. `cover` cover.bin (two texels a cell), `noise` the land's noise image (its first
## mip read), the box's west column and north row (the texture's first texel's cell).
class Source:
	extends RefCounted
	var cover: PackedByteArray
	var cover_width: int = 0
	var cover_height: int = 0
	var noise: PackedByteArray
	var noise_size: int = 0
	var west: int = 0
	var north: int = 0

	func _init(cover_image: Image, noise_image: Image, box_west: int, box_north: int) -> void:
		var c: Image = cover_image
		if c.get_format() != Image.FORMAT_RGBA8:
			c = cover_image.duplicate()
			c.convert(Image.FORMAT_RGBA8)
		cover_width = c.get_width()
		cover_height = c.get_height()
		cover = c.get_data().slice(0, cover_width * cover_height * 4)
		var n: Image = noise_image
		if n.get_format() != Image.FORMAT_RGBA8:
			n = noise_image.duplicate()
			n.convert(Image.FORMAT_RGBA8)
		noise_size = n.get_width()
		noise = n.get_data().slice(0, noise_size * noise_size * 4)
		west = box_west
		north = box_north

	## The land's classes (classes.bin: forest r, marsh g, water b, roads a; `per` texels a cell) and the mountains' country (one texel a
	## cell, WorldTerrain.country_image()), for land_share(); none: all the land's own grass.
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

	## Bilinear between texel middles of `bytes` (`channels` a texel) at texel coordinates (u, v), 0..1 a channel.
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

	## How much of the land's own grass the land shader draws at an absolute point where the cover says nothing (world_terrain.gdshader:
	## its grass, given way to by the classes' wood (0.25-0.6), marsh (0.2-0.6), water and shore (0.08-0.5) and roads (0.2-0.5), and by
	## the mountains' country (0.3-0.56)), without the classes' few units of wander. 1 with no classes.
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

	## Texel (column, row) of the cover's texture: [r, g, b, a] bytes, zeros outside.
	func texel(x: int, y: int) -> PackedByteArray:
		if x < 0 or y < 0 or x >= cover_width or y >= cover_height:
			return PackedByteArray([0, 0, 0, 0])
		var at: int = (y * cover_width + x) * 4
		return cover.slice(at, at + 4)

	## A cell's base texel by its texture cell (column, row): texel (3 column, row); its accent texel the next, its region texel the third.
	func base(c: Vector2i) -> PackedByteArray:
		return texel(c.x * CoverCodecs.TEXELS_PER_CELL, c.y)

	func accents(c: Vector2i) -> PackedByteArray:
		return texel(c.x * CoverCodecs.TEXELS_PER_CELL + 1, c.y)

	func region(c: Vector2i) -> PackedByteArray:
		return texel(c.x * CoverCodecs.TEXELS_PER_CELL + CoverCodecs.REGION_TEXEL, c.y)

	## The noise texture at uv (repeat, bilinear between texel middles: the GPU's linear filter at its first mip), channels 0..1.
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


# --- the shader's functions, ported (cover_ground.gdshaderinc) ---------------------------------------------------------------------------

## The texture's cell coordinates of an absolute point (cover_read()'s `r`: a cell's middle at n + 0.5).
static func texture_point(src: Source, p: Vector2) -> Vector2:
	return Vector2(p.x / SIZE - src.west + 0.5, src.north + 0.5 + p.y / SIZE)

## The world cell of an absolute point.
static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x / SIZE), roundi(-p.y / SIZE))

## The absolute point of a texture cell's middle.
static func cell_middle(src: Source, c: Vector2i) -> Vector2:
	return Vector2((c.x + src.west) * SIZE, (c.y - src.north) * SIZE)

static func kind_of(byte: int) -> int:
	return byte & CoverCodecs.KIND_MASK

static func is_grass(kind: int) -> bool:
	return kind <= 0 or kind >= CoverCodecs.BASE_KIND_COUNT or float(CoverCodecs.BASE_TABLE[kind][9]) > 0.5

## cover_is_crop(): a field drawn as a plot (a wild crop is a natural ground).
static func is_crop(tx: PackedByteArray) -> bool:
	var variant: int = (tx[3] >> CoverCodecs.VARIANT_SHIFT) & CoverCodecs.VARIANT_MASK
	return CoverCodecs.is_crop(kind_of(tx[0])) and variant != CoverCodecs.VARIANT_WILD

static func row_step(tx: PackedByteArray) -> int:
	return ((tx[0] >> CoverCodecs.ROW_SHIFT) << 3) | (tx[1] >> CoverCodecs.ROW_SHIFT)

## edge_noise() (edge_wander.gdshaderinc): value noise on cell_hash (ValueHash.cell()).
static func edge_noise(p: Vector2) -> float:
	var i: int = floori(p.x)
	var j: int = floori(p.y)
	var f: Vector2 = p - Vector2(i, j)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	return lerpf(lerpf(ValueHash.cell(i, j), ValueHash.cell(i + 1, j), f.x),
		lerpf(ValueHash.cell(i, j + 1), ValueHash.cell(i + 1, j + 1), f.x), f.y)

## cover_wander() of an absolute point.
static func wander(p: Vector2) -> Vector2:
	var w := Vector2.ZERO
	for row: Array in CoverCodecs.WARP_TABLE:
		var amp: float = row[0]
		var turn: float = row[2]
		var q := Vector2(cos(turn) * p.x - sin(turn) * p.y, sin(turn) * p.x + cos(turn) * p.y) / float(row[1])
		w += (Vector2(edge_noise(q + Vector2(3.1, 8.3)), edge_noise(q + Vector2(41.9, 12.7))) - Vector2(0.5, 0.5)) * 2.0 * amp
	return w

## The cover at an absolute point as the near pieces need it (cover_read()'s weights, without the colours, at the near camera: no far fade):
## {"crop": the field's base texel when the point is in a planted field's plot (else empty), "field": the plot's share at the point (1 inside, 0
## on its headland strip), "kinds": [[kind, weight, state]] of the ground there (the region's and the rooms' own patches; the grass family kept,
## its tufts stand on it, where the shader leaves it to the land's grass), "accents": {kind: [share, few]}, "home": the nearest cell's middle
## (texture coordinates), the `few` blob's cell}. The shader keeps the top three kinds of a point; here every kind keeps its weight (the
## tufts are picked by weight, so a fourth kind's few percent stand a few tufts more).
static func read(src: Source, p: Vector2) -> Dictionary:
	var out: Dictionary = {"crop": PackedByteArray(), "field": 0.0, "kinds": [], "accents": {}, "home": Vector2.ZERO}
	var r_u: Vector2 = texture_point(src, p)
	var home_u := Vector2i(floori(r_u.x), floori(r_u.y))
	var home_base: PackedByteArray = src.base(home_u)
	var kinds: Array = out["kinds"]
	if is_crop(home_base):
		var home: Vector2 = Vector2(home_u) + Vector2(0.5, 0.5)
		var f: Vector2 = r_u - home
		var over: Vector2 = Vector2(absf(f.x), absf(f.y)) - Vector2.ONE * (0.5 - CoverCodecs.FIELD_MARGIN)
		var d: float = maxf(over.x, over.y)
		var strip: float = smoothstep(-CoverCodecs.FIELD_EDGE_BAND, CoverCodecs.FIELD_EDGE_BAND, d)
		var state: int = home_base[3] & CoverCodecs.STATE_MASK
		out["crop"] = home_base
		out["field"] = 1.0 - strip
		out["home"] = home
		kinds.append([kind_of(home_base[0]), 1.0 - strip, state])
		if strip > 0.0:
			# the headland: the field cell's region (grass where it has none)
			var reg: PackedByteArray = src.region(home_u)
			if kind_of(reg[0]) == 0:
				kinds.append([CoverCodecs.BASE_KINDS.find("grass"), strip, state])
			else:
				kinds.append([kind_of(reg[0]), strip * reg[2] / 255.0, state])
				kinds.append([kind_of(reg[1]), strip * (1.0 - reg[2] / 255.0), state])
		_add_accents(src, out, home_u, 1.0 - strip, home_u)
		return out
	var moved: Vector2 = p + wander(p)
	var r: Vector2 = texture_point(src, moved)
	var home := Vector2i(floori(r.x), floori(r.y))
	var sgn := Vector2i(1 if r.x - float(home.x) >= 0.5 else -1, 1 if r.y - float(home.y) >= 0.5 else -1)
	var at4: Array[Vector2i] = [home, home + Vector2i(sgn.x, 0), home + Vector2i(0, sgn.y), home + sgn]
	var base4: Array[PackedByteArray] = []
	var reg4: Array[PackedByteArray] = []
	for k: int in range(4):
		base4.append(src.base(at4[k]))
		reg4.append(src.region(at4[k]))
	var fa0: int = base4[0][3]
	var fa1: int = base4[1][3]
	var fa2: int = base4[2][3]
	var fa3: int = base4[3][3]
	var see1: bool = ((fa0 if sgn.x > 0 else fa1) & CoverCodecs.SHARP_EAST) == 0
	var see2: bool = ((fa0 if sgn.y > 0 else fa2) & CoverCodecs.SHARP_SOUTH) == 0
	var see3: bool = (see1 and ((fa1 if sgn.y > 0 else fa3) & CoverCodecs.SHARP_SOUTH) == 0) or (see2 and ((fa2 if sgn.x > 0 else fa3) & CoverCodecs.SHARP_EAST) == 0)
	var see4: Array[bool] = [true, see1, see2, see3]
	var middle: Vector2 = Vector2(home) + Vector2(0.5, 0.5)
	out["home"] = middle
	# the region's smooth weights (each axis the smoothstep of the way toward the neighbour)
	var o: Vector2 = (r - middle).abs()
	var t: Vector2 = o * o * (Vector2(3.0, 3.0) - 2.0 * o)
	var rw4: Array[float] = [(1.0 - t.x) * (1.0 - t.y), t.x * (1.0 - t.y), (1.0 - t.x) * t.y, t.x * t.y]
	var rw_sum: float = 0.0
	for k: int in range(4):
		rw4[k] = rw4[k] if see4[k] else 0.0
		rw_sum += rw4[k]
	# the rooms' own patches over it
	var grain: float = (src.sample(p / CoverCodecs.PATCH_NOISE_SCALE + Vector2(0.71, 0.23)).g - 0.5) * 2.0 * CoverCodecs.PATCH_NOISE_AMP
	var pw4: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var p_sum: float = 0.0
	for k: int in range(4):
		var cls: int = reg4[k][3] & CoverCodecs.PATCH_MASK
		if not see4[k] or cls == 0 or kind_of(base4[k][0]) == 0 or is_crop(base4[k]):
			continue
		var dv: Vector2 = r - Vector2(at4[k]) - Vector2(0.5, 0.5)
		if k == 0:
			dv.x = dv.x if see1 else 0.0
			dv.y = dv.y if see2 else 0.0
		var row: Array = CoverCodecs.PATCH_TABLE[cls]
		pw4[k] = float(row[2]) * (1.0 - smoothstep(float(row[0]), float(row[1]), dv.length() + grain))
		p_sum += pw4[k]
	var p_scale: float = 1.0 / p_sum if p_sum > 1.0 else 1.0
	var region_w: float = (1.0 - p_sum * p_scale) / maxf(rw_sum, 1e-4)
	for k: int in range(4):
		var state: int = base4[k][3] & CoverCodecs.STATE_MASK
		var w: float = rw4[k] * region_w
		if w > 0.0 and kind_of(reg4[k][0]) > 0:
			# the region votes the grass family as grass; where the cell's own ground is of the family too (a meadow, a pasture) its tufts
			# are the room's own (the shader draws the land's grass for the whole family alike)
			var own_a: int = kind_of(base4[k][0])
			var grassy: bool = own_a > 0 and is_grass(own_a)
			var ra: int = kind_of(reg4[k][0])
			var rb: int = kind_of(reg4[k][1])
			kinds.append([own_a if grassy and is_grass(ra) else ra, w * reg4[k][2] / 255.0, state])
			kinds.append([own_a if grassy and is_grass(rb) else rb, w * (1.0 - reg4[k][2] / 255.0), state])
		var pw: float = pw4[k] * p_scale
		if pw > 0.0:
			kinds.append([kind_of(base4[k][0]), pw * base4[k][2] / 255.0, state])
			kinds.append([kind_of(base4[k][1]), pw * (1.0 - base4[k][2] / 255.0), state])
	# the pull at a soft side (SideFalloff.pull(), the shader's cover_edge_pull()): the kinds give way to the across kind's ground
	# (SideFalloff.ground(): an open cell's region, none: grass; a verge's grass, a bank's marsh grass and mud), its accent comes in below
	var edge: Array = SideFalloff.pull(src.base, r, p, texture_point(src, p))
	var pull: float = edge[0]
	if pull > 0.0:
		for one: Array in kinds:
			one[1] = float(one[1]) * (1.0 - pull)
		var tb: PackedByteArray = src.base(edge[1])
		var g: Array = SideFalloff.ground(edge[2], src.region(edge[1]))
		kinds.append([g[0], pull * float(g[2]), tb[3] & CoverCodecs.STATE_MASK])
		kinds.append([g[1], pull * (1.0 - float(g[2])), tb[3] & CoverCodecs.STATE_MASK])
	# the accents: the rooms' radial weights
	var near_d: float = 1e9
	var dist4: Array[float] = []
	for k: int in range(4):
		dist4.append((r - Vector2(at4[k]) - Vector2(0.5, 0.5)).length())
		if see4[k] and not is_crop(base4[k]):
			near_d = minf(near_d, dist4[k])
	var raw4: Array[float] = []
	var raw_sum: float = 0.0
	for k: int in range(4):
		var raw: float = 0.0
		if see4[k] and not is_crop(base4[k]):
			raw = 1.0 - smoothstep(CoverCodecs.RADIAL_CORE, CoverCodecs.RADIAL_REACH, CoverCodecs.RADIAL_CORE + dist4[k] - near_d)
		raw4.append(raw)
		raw_sum += raw
	for k: int in range(4):
		var w: float = raw4[k] / raw_sum if raw_sum > 0.0 else 0.0
		if w >= 0.002 and kind_of(base4[k][0]) > 0:
			_add_accents(src, out, at4[k], w, home)
	var brought: Array = SideFalloff.accent(edge[2])
	if pull > 0.0 and int(brought[0]) > 0:
		var accents: Dictionary = out["accents"]
		var had: Array = accents.get(int(brought[0]), [0.0, 0.0])
		accents[int(brought[0])] = [float(had[0]) + pull * float(brought[1]), float(had[1])]
	return out

## The ground's weight of base kind `kind` at a point as read() gives it.
static func kind_weight(here: Dictionary, kind: int) -> float:
	var sum: float = 0.0
	for e: Array in here["kinds"]:
		sum += float(e[1]) if int(e[0]) == kind else 0.0
	return sum

## cover_add_accents(): each slot of the cell at its size's share times the cell's radial weight.
static func _add_accents(src: Source, out: Dictionary, c: Vector2i, w: float, home: Vector2i) -> void:
	if w <= 0.0:
		return
	var acc: PackedByteArray = src.accents(c)
	var accents: Dictionary = out["accents"]
	for s: int in range(4):
		var v: int = acc[s]
		var kind: int = v & CoverCodecs.ACCENT_KIND_MASK
		var size: int = (v >> CoverCodecs.ACCENT_SIZE_SHIFT) & CoverCodecs.ACCENT_SIZE_MASK
		if kind <= 0:
			continue
		var few: float = 1.0 if c == home and size == 1 and (v & CoverCodecs.ACCENT_SEEDED) != 0 else 0.0
		var had: Array = accents.get(kind, [0.0, 0.0])
		accents[kind] = [float(had[0]) + w * float(CoverCodecs.SIZE_SHARE[size]), maxf(float(had[1]), few)]

## cover_cut(): the noise's quantile for a share of ground.
static func cut(share: float) -> float:
	var q: float = clampf(1.0 - share, 0.02, 0.98)
	return 0.5 + CoverCodecs.NOISE_SD * log(q / (1.0 - q)) / 1.702

## cover_accents()'s patch mask of accent `kind` at an absolute point, its share and `few` flag as read() blends them, `home` read()'s.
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

## The mask of accent `kind` at a point as the shader draws it there (0 where the point holds no such accent).
static func mask_at(src: Source, p: Vector2, kind: int) -> float:
	var here: Dictionary = read(src, p)
	var entry: Array = (here["accents"] as Dictionary).get(kind, [])
	if entry.is_empty():
		return 0.0
	return accent_mask(src, p, kind, float(entry[0]), float(entry[1]), here["home"])

## A field's row frame: [direction along the rows, across them, spacing, ridge share] (cover_ridge()).
static func rows_of(tx: PackedByteArray) -> Array:
	var k: int = kind_of(tx[0])
	var table: Array = CoverCodecs.CROP_ROW_TABLE[k - CoverCodecs.CROP_FIRST]
	var d: Vector2 = CoverCodecs.row_dir(row_step(tx))
	return [d, Vector2(-d.y, d.x), float(table[0]) * CoverCodecs.LAND_DETAIL_SCALE, float(table[1])]

## How far across the rows a point lies, in rows: a ridge's middle at n + share / 2.
static func row_across(tx: PackedByteArray, p: Vector2) -> float:
	var frame: Array = rows_of(tx)
	return p.dot(frame[1]) / float(frame[2])


# --- planning ---------------------------------------------------------------------------------------------------------------------------

## A whole number of a point and a salt, 0..1 (ValueHash.cell() of the point at a centimetre).
static func hash_at(p: Vector2, salt: int) -> float:
	return ValueHash.cell(roundi(p.x * 100.0), roundi(p.y * 100.0), salt)

## The source of a surface's cover map (cover.bin as read) with the land's noise made afresh (WorldTerrain.noise_image(), some 40 ms),
## and the land's classes and country for the near grass (Source.with_land()): for a worker (JobQueue), once a surface.
static func source_of(cover: Image, west: int, north: int, classes: Image = null, country: Image = null, cells_wide: int = 0) -> Source:
	return Source.new(cover, WorldTerrainScript.noise_image(), west, north).with_land(classes, country, cells_wide)

## The ground cover's block of the dial's numbers (data/render/distance_dial.json `cover`); {} with the dial off (every piece near-sized,
## no extra ranks: the pictures of before).
static func cover_dial(dial: Dictionary) -> Dictionary:
	return dial.get("cover", {}) if DistanceDial.on(dial) else {}

## The square of a chunk `chunk` of `size` x `size` world cells (its south-west cell at chunk * size; y north), absolute units.
static func chunk_box(chunk: Vector2i, size: int) -> Rect2:
	var west: float = (chunk.x * size - 0.5) * SIZE
	var north: float = -((chunk.y * size + size - 1) + 0.5) * SIZE
	return Rect2(west, north, size * SIZE, size * SIZE)

## A chunk's plan rows (layer "cover"), its cells' in turn (plan_cell()). Pure: runs on a worker. `dial` the dial's numbers, `clear` the
## rooms' clear places round the chunk (PiecePlacer.Clear).
static func plan_chunk(src: Source, chunk: Vector2i, size: int, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var rows: Array = []
	for i: int in range(size):
		for j: int in range(size):
			var cell := Vector2i(chunk.x * size + i, chunk.y * size + j)
			rows.append_array(plan_cell(src, Vector2i(cell.x - src.west, src.north - cell.y), detail, dial, clear))
	return rows

## A chunk's near grass (layer "grass"), its cells' in turn (plan_grass_cell()). Pure: runs on a worker.
static func plan_grass_chunk(src: Source, chunk: Vector2i, size: int, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var rows: Array = []
	for i: int in range(size):
		for j: int in range(size):
			var cell := Vector2i(chunk.x * size + i, chunk.y * size + j)
			rows.append_array(plan_grass_cell(src, Vector2i(cell.x - src.west, src.north - cell.y), detail, dial, clear))
	return rows

## The plan of a texture cell `c` (the cell's square only): crops, accent plants and tufts (CoverPlan rows). `detail` a DETAIL entry.
static func plan_cell(src: Source, c: Vector2i, detail: Dictionary, dial: Dictionary = {}, clear: Array = []) -> Array:
	var out: Array = []
	var tx: PackedByteArray = src.base(c)
	var share: float = float(detail.get("share", 1.0))
	plan_road_stones(src, c, share, dial, clear, out)
	if kind_of(tx[0]) == 0 and kind_of(src.region(c)[0]) == 0:
		return out
	if is_crop(tx):
		plan_field(src, c, tx, share, dial, clear, out)
	plan_accents(src, c, share, dial, clear, out)
	plan_tufts(src, c, share, dial, clear, out, Ground.new(src))
	return out

## The square of a texture cell in absolute units: [west x, north z, east x, south z].
static func cell_box(src: Source, c: Vector2i) -> Rect2:
	var middle: Vector2 = cell_middle(src, c)
	return Rect2(middle - Vector2(SIZE, SIZE) * 0.5, Vector2(SIZE, SIZE))

static func pick(list: Array, h: float) -> Variant:
	return list[mini(int(h * list.size()), list.size() - 1)]

static func height_of(piece: String, h: float) -> float:
	var range_: Array = PiecePlacer.kind_row(piece)["height"]
	return lerpf(float(range_[0]), float(range_[1]), h) * CoverCodecs.LAND_DETAIL_SCALE

## The placer's row of `piece` (PiecePlacer.place()) from its data row (PiecePlacer.kind_row()): its own ranks `step` apart, its
## heights, its dial class and the class numbers, its jitter and yaw along a line; `extra` overrides.
static func row_of(piece: String, step: float, share: float, dial: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var kind: Dictionary = PiecePlacer.kind_row(piece)
	var range_: Array = kind["height"]
	var lds: float = CoverCodecs.LAND_DETAIL_SCALE
	var row: Dictionary = {"step": step, "class": str(kind["class"]), "share": share, "height": [float(range_[0]) * lds, float(range_[1]) * lds],
		"jitter": float(kind.get("jitter", 0.0)), "yaw": str(kind.get("yaw", "free")), "dial": PiecePlacer.cover_classes(cover_dial(dial), dial),
		"starts": DistanceDial.starts(dial), "spacing": float(PiecePlacer.layer().get("counted_spacing", 3.0)) * lds}
	row.merge(extra, true)
	return row

## Plan rows of a piece from the placer's poses.
static func add_poses(out: Array, piece: String, poses: Array, tint: Color) -> void:
	for pose: Array in poses:
		out.append([piece, pose[0], pose[1], pose[2], tint, pose[3], pose[4], pose[5]])

## A field's crops on its ridges' middle lines, straight across the plot (never on its headland): each line a row of the ridge's middle,
## the pieces along it jittered only along it (PiecePlacer "lines": the ridges never move with the dial; the far ranks stand between the
## near ones on the same lines). An orchard's trees in a grid of its spacing round the room's middle, its rows along the field's direction
## (PiecePlacer "grid": the far ranks on a finer grid of the same lines). Which pieces a crop stands, and each one's step, ridges, jitter,
## thinning and class: their data rows (piece_kinds.json `cover` fields and kinds).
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
	# the ridges' middles, keyed by their number across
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
	for piece: String in field.get("cut" if cut_ and field.has("cut") else "growing", []):
		var row: Dictionary = PiecePlacer.kind_row(piece)
		var step: float = float(row["step"]) * CoverCodecs.LAND_DETAIL_SCALE if row.has("step") else spacing
		var thin: float = (share if bool(row.get("tier", true)) else 1.0) * (sparse if bool(row.get("fallow", true)) else 1.0)
		var area: PiecePlacer.Area
		if str(row.get("layout", "lines")) == "grid":
			# the grid is the room's own: half a step either side of its middle, so the rows run evenly across the plot and none stands on
			# the middle, where the room's walked paths meet and the figure stands (an absolute grid fell anywhere on them: a few scattered trees)
			area = PiecePlacer.area_of(plot)
			area.layout = "grid"
			area.along = along
			area.across = across
			area.origin = Vector2(middle.dot(across), middle.dot(along))
			area.reach = ceili(inset * sqrt(2.0) / step)
		else:
			area = on_lines.call(int(row.get("every", 1)), not bool(row.get("between", false)))
		var poses: Array = PiecePlacer.place(area, clear, row_of(piece, step, thin, dial), whole,
			int(row["seed"]) if row.has("seed") else seed + int(row.get("salt", 0)))
		var mixes: Dictionary = row.get("mixes", {})
		if mixes.is_empty():
			add_poses(out, piece, poses, tint)
			continue
		# a share of the poses stand as another kind of the same class (a haycock among the stooks), each its own height
		for pose: Array in poses:
			var which: String = piece
			var u: float = hash_at(pose[0], 23)
			for other: String in mixes:
				u -= float(mixes[other])
				if u < 0.0:
					which = other
					break
			add_poses(out, which, [[pose[0], pose[1], height_of(which, hash_at(pose[0], 25)), pose[3], pose[4], pose[5]]], tint)

## The amount of an accent slot: counted kinds (ACCENT_COUNTS) their number by size; littered where the words say so (the region
## texel's bit for the slot, CoverCodecs.littered()); else its size (few, patches, whole).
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

## The loose stones of a cell's way (layer "cover"): darts over the whole cell at the density of its road's surface and condition; the
## clutter keeps those on or beside the way, by the paint's path distance (CoverClutter.ROAD_STONE_REACH).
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

## The accents' plants of a cell, inside the patch the shader's mask draws (accent_mask(), MASK_KEEP or more), by their amount.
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
		add_poses(out, piece, PiecePlacer.place(area, clear, row_of(piece, step, share, dial), accent_amount(src, c, s), kind),
			Color(1, 1, 1))

## The ground's kinds read once a READ_STEP square (summary() of read() at its middle): what the tufts and the near grass choose by.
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

## read() at a point by kind name: {"w": {name: weight}, "state": {name: state}, "total": the weights' sum (a burnt ground's too, which
## grows nothing), "field", "accents", "home" as read()'s, "land": the land's own grass where the cover's weights leave room
## (Source.land_share())}.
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

## The tint of a ground's state (withered drier).
static func state_tint(e: Dictionary, name: String) -> Color:
	var state: int = int((e["state"] as Dictionary).get(name, 0))
	return Color(1.08, 0.98, 0.78) if CoverCodecs.STATES[state] == "withered" else Color(1, 1, 1)

## The tufts of a cell (layer "cover") by the ground's kind: each TUFTS kind on its share of the drawn ground (the region and the rooms'
## patches); a field's plot takes none (its crops stand there).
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
		for pose: Array in PiecePlacer.place(area, clear, row_of(piece, step, share, dial), PiecePlacer.amount(PiecePlacer.WHOLE),
				TUFTS.keys().find(name) * 3 + 40):
			add_poses(out, piece, [pose], state_tint(ground.at(pose[0]), name))

## How much of the near grass's density a ground has (GRASS by kind, LAND_GRASS on the land's own grass); none on a field's plot.
static func grass_share(e: Dictionary) -> float:
	if float(e["field"]) > 0.5:
		return 0.0
	var s: float = float(e["land"]) * LAND_GRASS
	var w: Dictionary = e["w"]
	for name: String in w:
		s += float(w[name]) * float(GRASS.get(name, 0.0))
	return clampf(s, 0.0, 1.0)

## Which near grass clump stands at `p` on ground `e`: clover or flowers inside those accents' patches (the shader's masks), dry stems
## on dry ground, short sparse blades on worn ground, else fine blades. By the point alone.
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

## The near grass of a texture cell `c` (layer "grass"): fine clumps and singles on every open grass ground, the land's own grass where
## no reading is; taller blades on tall grass. One placer call lays the darts and their ranks (by the ground's share); each dart then
## takes its clump by grass_piece() and that clump's own height, which the clear places test again.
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
		var e: Dictionary = ground.at(p)
		var piece: String = grass_piece(src, e, p)
		var tall: float = height_of(piece, PiecePlacer.h(p, 73))
		if not PiecePlacer.clear_allows(clear, p, tall):
			# on a room's active area or its ways the grass stays, as low grass (ActiveArea.LOW, thinned as it says)
			tall = minf(tall, ActiveArea.LOW)
			if not PiecePlacer.clear_allows(clear, p, tall):
				continue
		var tint := Color(1, 1, 1)
		for name: String in (e["state"] as Dictionary):
			if CoverCodecs.STATES[int(e["state"][name])] == "withered":
				tint = Color(1.08, 0.98, 0.78)
		out.append([piece, p, pose[1], tall, tint, pose[3], pose[4], pose[5]])
	var tall_area: PiecePlacer.Area = PiecePlacer.area_of(box, func(p: Vector2) -> float:
		var e: Dictionary = ground.at(p)
		return 0.0 if float(e["field"]) > 0.5 or float(e["total"]) <= 0.0 else float((e["w"] as Dictionary).get("tall_grass", 0.0)) / float(e["total"]))
	tall_area.by_share = true
	for pose: Array in PiecePlacer.place(tall_area, clear, row_of("fine_tall", sqrt(100.0 / TALL_DENSITY) * lds, share, dial), whole, 80):
		add_poses(out, "fine_tall", [pose], state_tint(ground.at(pose[0]), "tall_grass"))
	return out
