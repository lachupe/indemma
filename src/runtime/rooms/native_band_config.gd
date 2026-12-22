class_name NativeBandConfig
extends RefCounted

## What the C++ bands' body is configured with (NativeBands.configure(), ARCH.6): the kit's name lists, read from the GDScript consts
## that own them, and the band numbers C++ keeps a copy of, for it to check. C++ holds no piece name of its own, so renaming a piece
## of a list here changes what the native body draws without a C++ edit; a number that drifts from GDScript's makes configure()
## say so and the library is not used (BandBodies.load_native() keeps the reason, FastRooms' start line prints it).
## The keys are the fields of body.cpp's Lists and the names of its band numbers.

static func lists() -> Dictionary:
	return {
		"shadowed": RoomBands.BAND_SHADOWED,
		"big_rocks": BandGrowth.BAND_BIG_ROCKS,
		"round_rocks": BandGrowth.BAND_ROUND_ROCKS,
		"flat": RoomBands.BAND_FLAT,
		"broadleaves": BandGrowth.BAND_BROADLEAVES,
		"conifers": BandGrowth.BAND_CONIFERS,
		"undergrowth": BandGrowth.BAND_UNDERGROWTH,
		"cliff_rocks": SideKindBands.CLIFF_ROCKS,
		"thorn_pieces": SideKindBands.THORN_PIECES,
		"thorn_bodies": SideKindBands.THORN_BODIES,
		"crag_rocks": SideKindBands.CRAG_ROCKS,
		"leafy_hedges": NatureKit.HEDGE_LEAFY,
		"foot_tufts": NatureKit.FOOT_TUFTS,
		"hedge_scrub": NatureKit.HEDGE_SCRUB,
		"hedge_body": NatureKit.HEDGE_BODY,
		"hedge_tall": NatureKit.HEDGE_TALL,
		"hedge_wood": NatureKit.HEDGE_WOOD,
		"hedge_trees": NatureKit.HEDGE_TREES,
		"hedge_firs": NatureKit.HEDGE_FIRS,
	}

static func numbers() -> Dictionary:
	return {
		"BAND_REACH": RoomBands.BAND_REACH,
		"BAND_DEPTH": RoomBands.BAND_DEPTH,
		"BAND_WANDER": RoomBands.BAND_WANDER,
		"BAND_THIN": RoomBands.BAND_THIN,
		"BAND_END_OVER": RoomBands.BAND_END_OVER,
		"BAND_BODY": BandGrowth.BAND_BODY,
		"BAND_FRINGE": BandGrowth.BAND_FRINGE,
		"STEEP_REACH": BandGrowth.STEEP_REACH,
		"BAND_SLOPE_BED": RoomBands.BAND_SLOPE_BED,
		"BAND_HILL_DROP": RoomBands.BAND_HILL_DROP,
		"BAND_LINE_TAPER": RoomBands.BAND_LINE_TAPER,
		"BAND_LINE_LAND": RoomBands.BAND_LINE_LAND,
		"SLOPED_BANK": RoomBands.SLOPED_BANK,
		"STEEP_BANK": RoomBands.STEEP_BANK,
		"MAX_BANK_LEAN": RoomBands.MAX_BANK_LEAN,
		"MAX_HEDGE_LEAN": RoomBands.MAX_HEDGE_LEAN,
		"MARK_SCREE_LEAN": RoomMarks.MARK_SCREE_LEAN,
		"BEYOND_ALONG": RoomBands.BEYOND_ALONG,
	}

static func tree_heights() -> Dictionary:
	return {
		"band_tree": TreeHeights.span("side_band"),
		"young_tree": TreeHeights.span("side_band_young"),
		"outlier_tree": TreeHeights.span("side_band_outlier"),
		"hedge_tree": TreeHeights.span("side_band_hedge_tree"),
		"thicket_most": TreeHeights.most("side_band_thicket"),
	}

## The keys of the ctx dictionary RoomBands.band_site() writes and RoomBands.band_body() reads (and of its "out" and the nested rows),
## which C++ reads and writes by the names it is handed here (body.cpp CTX_KEY_FIELDS: the field there, the key here). A key renamed here
## and in the writer is a GDScript change alone; native_bands_smoke holds the writer to this table (every key of a real ctx is here, and every
## key here is one a ctx has or may have).
const CTX_KEYS: Dictionary = {
	"side": "side", "kind": "kind", "key": "key", "style": "style", "tall": "tall", "floors_apart": "floors_apart",
	"ground_tone": "ground_tone", "normal": "normal", "axis": "axis", "across_axis": "across_axis", "lift": "lift", "gaps": "gaps",
	"openings": "openings", "span": "span", "origin": "origin", "ends": "ends", "part": "part", "high": "high", "low": "low",
	"abs_high": "abs_high", "abs_low": "abs_low", "shore": "shore", "shades": "shades", "stone_shades": "stone_shades",
	"tones": "tones", "free_ends": "free_ends", "fillets": "fillets", "line": "line", "lands": "lands", "wooded": "wooded",
	"has_relief": "has_relief", "relief": "relief", "land_edge": "land_edge", "segment": "segment", "across": "across",
	"foreign": "foreign", "own_rects": "own_rects", "beyond": "beyond", "hill_mine": "hill_mine", "hill_theirs": "hill_theirs",
	"kit": "kit", "out": "out",
	"fillet_e": "e", "fillet_radius": "radius", "fillet_inner": "inner",
	"line_mode": "mode", "line_plus": "plus", "line_minus": "minus", "line_land": "land",
	"across_normal": "normal", "across_ground": "ground", "across_relief": "relief", "across_edge": "edge", "across_shift": "shift",
	"across_squash": "squash",
	"out_adds": "adds", "out_depth": "depth", "out_missed": "missed", "out_missing": "missing", "out_strips": "strips",
}

static func ctx_keys() -> Dictionary:
	return CTX_KEYS.duplicate()

## The finer kinds of a side the body dispatches on (SideKindBands.STYLE_*): the role C++ has a routine for, the name GDScript writes.
static func styles() -> Dictionary:
	return {
		"cliff": SideKindBands.STYLE_CLIFF, "ruin_wall": SideKindBands.STYLE_RUIN_WALL, "fence": SideKindBands.STYLE_FENCE,
		"scree": SideKindBands.STYLE_SCREE, "crag": SideKindBands.STYLE_CRAG, "bank": SideKindBands.STYLE_BANK,
		"thorns": SideKindBands.STYLE_THORNS, "brush": SideKindBands.STYLE_BRUSH, "wood_edge": SideKindBands.STYLE_WOOD_EDGE,
	}

## The dictionary NativeBands.configure() takes.
static func spec() -> Dictionary:
	return {"lists": NativeBandConfig.lists(), "numbers": NativeBandConfig.numbers(), "ctx_keys": NativeBandConfig.ctx_keys(),
		"styles": NativeBandConfig.styles(), "tree_heights": NativeBandConfig.tree_heights()}
