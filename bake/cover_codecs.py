"""The land cover's byte codecs and kind tables, named once (FEAT.288, design land-cover-render-2026-11-15 sections 4, 5, 6, 8, 9): what
the bytes of cover.bin mean (the road surface and condition included, FEAT.248), and what each cover kind and road surface draws as. Every Python writer and reader imports these
names; the client's GDScript (src/runtime/map/cover_codecs.gd) and the land shader's include (src/runtime/world/shaders/cover_codecs.gdshaderinc)
are generated from this file by tools/gen_cover_codecs.py, and tests/test_cover_codecs.py regenerates both and compares them (as
bake/land_codecs.py is held).

cover.bin, RGBA8, TEXELS_PER_CELL (three) texels a cell across (the faces.bin box), rows north to south:
  base texel (even x): R base kind A (bits 0-4), G base kind B (bits 0-4), B the share of A (0..255; B takes 255 - share), A = state
      (bits 0-2), bloom (bit 3), variant (bits 4-5), sharp east (bit 6), sharp south (bit 7). The planted field's row direction (FEAT.290
      cover detail, 2026-11-16) rides in the kinds' top bits: R bits 5-7 its high three bits, G bits 5-7 its low three, a step 0..63 of
      ROW_STEPS over half a turn (row_angle()); 0 where the cell is no field. Every reader masks a kind with KIND_MASK. On any other cell those
      bits carry the neighbour's effect at a side (FEAT.306, EDGE_*): R bits 5-7 and G bit 5 the soft sides (pack_edges()), G bits 6-7 the
      edge kind the cell shows across one (pack_edge_kind(), EDGE_KINDS).
  accent texel (odd x): four slots, R G B A one each: kind (bits 0-4, 0 none, 1..19), size (bits 5-6: none, few, patches, whole), seeded here
      (bit 7: the room that names the accent; its neighbours get the blend only).
  region texel (x = 3 c + 2; FEAT.290 round 4, 2026-11-16): the cell's REGIONAL ground, the ground that runs through the land round it (the
      bake's weighted vote of the natural grounds of the rooms within REGION_RADIUS cells, bake/cover_stage.py regional()): R region kind A
      (bits 0-4), G region kind B (bits 0-4), B the share of A (B takes 255 - share), A the cell's room's own patch class (bits 0-1: PATCHES,
      PATCH_NONE where the room's own ground is the region's or a field's; bits 0-2 since round 5); the cell's ROAD (FEAT.248,
      bake/road_surfaces.py): A bits 4-7 its surface (ROAD_SURFACES, 0 none: the cell carries no road the bake knows), R bits 5-6 its
      condition (ROAD_CONDITIONS); an accent slot's littered flag (FEAT.298, littered_bit()): slots 0-2 in G bits 5-7
      (LITTERED_SHIFT + slot), slot 3 in R bit 7 (LITTERED_LAST_BIT); bit 3 of A is 0 (spare). Kind 0 in R: no region (no voting room near: the land's own grass). The shader draws the region everywhere, blended
      smoothly between the cells, and the room's own ground (the base texel) only as a patch round the room's middle of the class's size.
Kinds are numbers, never filtered: a reader takes the nearest texels and blends the kinds' colours, not the numbers.

The kind lists are lc-3's closed lists (tools/readings_land.py COVER_BASE, COVER_ACCENT, STATE, ROCK_FAMILY, TINT; lc-3 reading
2026-11-15), copied here because the bake and the client run without the reading tool. Layers are indices of the ground Texture2DArray
(assets/ground, LAYERS below, the order tools/pack_ground_layers.py packs).
"""
import numpy as np

# --- the ground array: 28 layers, the existing 12 in their places (assets/ground/pack_ground.py) ---------------------------------------
LAYERS = ("grass_wild", "grass_short", "grass_lush", "worn_ground", "forest_floor", "leaf_drift", "packed_earth", "gravel", "mud", "sand",
          "heath_moss", "stony",
          "rock", "scree", "tilled_soil", "cracked_earth", "granite", "layered_rock", "dark_rock", "flagstones", "cobbles", "tiles",
          "marble", "planks", "elven_paving", "cave_rock", "straw", "spare")
LAYER_COUNT = len(LAYERS)
EXISTING_LAYERS = 12
L = {name: n for n, name in enumerate(LAYERS)}
# Each layer's picture's mean colour (sRGB 0..1, as stored: assets/ground/pack_ground.py prints them; tests/test_cover_look.py reads them back
# from the installed pack). The ground shader divides a picture by it (its grain about 1) and draws the cover's grounds on it: the picture
# carries the kind, the tint only nudges it.
LAYER_MEAN = ((0.379, 0.426, 0.188), (0.267, 0.359, 0.158), (0.256, 0.287, 0.116), (0.598, 0.576, 0.343), (0.406, 0.353, 0.294),
              (0.568, 0.429, 0.225), (0.482, 0.411, 0.319), (0.701, 0.594, 0.445), (0.463, 0.383, 0.282), (0.611, 0.545, 0.429),
              (0.435, 0.359, 0.167), (0.492, 0.405, 0.244), (0.311, 0.301, 0.272), (0.388, 0.390, 0.360), (0.329, 0.245, 0.200),
              (0.478, 0.329, 0.217), (0.708, 0.695, 0.677), (0.461, 0.449, 0.382), (0.062, 0.102, 0.115), (0.627, 0.608, 0.556),
              (0.603, 0.610, 0.601), (0.714, 0.710, 0.697), (0.676, 0.681, 0.714), (0.574, 0.506, 0.391), (0.714, 0.695, 0.664),
              (0.378, 0.357, 0.342), (0.430, 0.386, 0.329), (0.502, 0.502, 0.502))
# How much of a layer's mean hue its cover colour keeps (the rest its grey): the ochre and orange pictures (heath moss, leaf drift, tilled soil,
# cracked earth) kept whole read as paint, so they are muted most. The land's grass layers draw on the palette's grass instead (the shader).
LAYER_CHROMA_DEFAULT = 0.75
LAYER_CHROMA = {"leaf_drift": 0.6, "heath_moss": 0.55, "tilled_soil": 0.6, "cracked_earth": 0.5, "stony": 0.65}
# The layers the cover's base kinds lie on (grass to cracked earth): their muted colours' light range bounds every accent (accent_colour()).
GROUND_LAYERS = tuple(range(16))
# The land's own palette (world_terrain.gdshader grass_color, meadow_color; sRGB): the grass layers draw as it, and every other cover colour's
# luminance is held in a band round the grass's, so a photo picture's light (sand 0.61, flagstones 0.63, the tints' chalk 1.2) never washes the
# cover out against the stylised land. Hue and chroma stay the picture's; only the luminance is clamped (LAYER_LIGHT: times the grass's, lo..hi).
GRASS_SRGB = (0.416, 0.451, 0.341)
MEADOW_SRGB = (0.435, 0.463, 0.349)
LIGHT_DEFAULT = (0.85, 1.15)
LAYER_LIGHT = {"sand": (0.95, 1.15), "gravel": (0.95, 1.2), "worn_ground": (0.85, 1.1), "mud": (0.9, 1.15), "rock": (0.7, 1.15)}

# --- the land's detail scale ----------------------------------------------------------------------------------------------------------------
# One 16-unit cell stands for far more land than a figure's room (FEAT.104): every outdoor detail size the cover draws (crop row spacing, stalk
# and clump heights, the plant models' sizes, tuft sizes, the darts' spacing) is times LAND_DETAIL_SCALE, in the shader and in the client's near
# pieces (CoverCodecs.LAND_DETAIL_SCALE, generated). Densities stay per square unit: a smaller scale draws more, smaller pieces in a room.
LAND_DETAIL_SCALE = 1.0

# --- cover.bin layout --------------------------------------------------------------------------------------------------------------------
TEXELS_PER_CELL = 3     # base, accent, region
REGION_TEXEL = 2        # the region texel's place in a cell's run
PATCH_MASK = 7          # the region texel's alpha: the room's own patch class
# FEAT.298: an accent slot's littered flag in the region texel (littered_bit()): the room's words say that accent lies littered or strewn
# (bake/cover_stage.py LITTERED), far more pieces than its size (src/runtime/world/piece_placer.gd, the amount "littered"). Slots 0-2 in G
# bits LITTERED_SHIFT + slot (over the region kind B's bits), slot 3 in R bit LITTERED_LAST_BIT (over the road's condition).
LITTERED_SHIFT = 5
LITTERED_LAST_BIT = 7
KIND_MASK = 31          # a base kind's bits of R and G (the rest is the row step)
ROW_SHIFT = 5           # the row step's three bits in R (high) and in G (low)
ROW_STEPS = 64          # row directions over half a turn (2.8 degrees a step)
STATE_MASK = 7
BLOOM_BIT = 8
SHARP_EAST = 64         # the base texel's alpha: no blend across this cell's east side (an abrupt face or a wall: the neighbour's ground stays apart)
SHARP_SOUTH = 128       # likewise its south side (the next row down the texture)
VARIANT_SHIFT = 4
VARIANT_MASK = 3
ACCENT_KIND_MASK = 31
ACCENT_SIZE_SHIFT = 5
ACCENT_SIZE_MASK = 3
ACCENT_SEEDED = 128
ACCENT_SLOTS = 4

# the closed lists (lc-3). Base kind 0 is `unknown` (filled by the bake, never drawn as itself); the 30 kinds follow in the list's order.
BASE_KINDS = ("unknown", "grass", "meadow", "turf", "tall_grass", "dry_grass", "heath", "crop_grain", "crop_vegetables", "orchard", "vineyard",
              "crop_other", "pasture", "fallow", "marsh_grass", "mud", "sand", "dunes", "salt", "gravel", "scree", "bare_earth", "clay", "loam",
              "peat", "chalk", "bare_rock", "ash", "snow", "leaf_litter", "moss")
ACCENT_KINDS = ("none", "wildflowers", "clover", "named_bloom", "bushes", "hedge", "thorns", "thistles", "nettles", "brambles", "roses",
                "thicket", "weeds", "bracken", "gorse", "reeds", "boulders", "stones", "stumps", "fallen_trees",
                # the bake's own (FEAT.318 step 3, bake/desolation.py pieces_of()): what lies about a ruined, razed or burned place; never lc-3's
                "charred_beams", "debris", "burned_trees", "ruined_barn", "burned_house")
SIZES = ("none", "few", "patches", "whole")
STATES = ("growing", "harvested", "fallow", "withered", "burnt", "frozen", "unknown")
VARIANT_PLAIN, VARIANT_CRACKED, VARIANT_STUBBLE, VARIANT_WILD = 0, 1, 2, 3     # cracked earth (bare_earth), harvested stubble (crops), a crop whose words say wild (natural edges)
# The grass family: the land's own grass is drawn there, no cover patch (the cover holds back like where it says nothing; cover.json keeps the reading).
GRASS_FAMILY = ("unknown", "grass", "meadow", "turf", "pasture")
B = {name: n for n, name in enumerate(BASE_KINDS)}
A = {name: n for n, name in enumerate(ACCENT_KINDS)}
S = {name: n for n, name in enumerate(SIZES)}
ST = {name: n for n, name in enumerate(STATES)}

# the part of the room's open ground an accent covers (design 6): the quantile its patch mask is cut at; `few` also gets a guaranteed blob
SIZE_SHARE = (0.0, 0.08, 0.30, 0.85)
FEW_BLOB = (2.5, 3.5)        # units across
# The accent mask (cover_ground.gdshaderinc cover_finish(), the client's near pieces CoverPlan.accent_mask()): its noise's spread round 0.5 and the
# soft edge either side of the size's cut; a `few` accent's sure blob: its radius and how far from the cell's middle it lies (units).
NOISE_SD = 0.105
MASK_EDGE = 0.035
FEW_RADIUS = 1.6
FEW_AWAY = (3.5, 6.0)

# base kinds: (layer A, layer B, tint r, g, b (linear, 1 = the picture's own muted colour), scale (1 = the layer's), bump, hue kept, roughness).
# Layer B is the layer of the two-picture kinds (grass over earth, ...), mixed by a noise the shader owns; -1 none. Colour comes from the tint.
_BASE = {
    "unknown": ("grass_short", None, (1.00, 1.00, 1.00), 1.0, 0.6, 0.5, 0.9),
    "grass": ("grass_short", None, (1.00, 1.00, 1.00), 1.0, 0.6, 0.5, 0.9),
    "meadow": ("grass_lush", "grass_short", (0.98, 1.03, 0.96), 1.0, 0.6, 0.6, 0.9),
    "turf": ("grass_short", None, (0.97, 1.00, 0.96), 0.6, 0.4, 0.5, 0.9),
    "tall_grass": ("grass_wild", None, (1.03, 1.02, 0.94), 1.2, 0.7, 0.6, 0.9),
    "dry_grass": ("grass_wild", None, (1.12, 1.02, 0.84), 1.2, 0.7, 0.4, 0.9),
    "heath": ("heath_moss", None, (1.03, 0.93, 1.02), 1.0, 0.7, 0.6, 0.9),
    "crop_grain": ("tilled_soil", None, (1.04, 1.00, 0.90), 1.0, 0.8, 0.5, 0.95),
    "crop_vegetables": ("tilled_soil", None, (0.98, 0.96, 0.90), 1.0, 0.8, 0.5, 0.95),
    "orchard": ("grass_short", None, (0.98, 1.00, 0.96), 1.0, 0.6, 0.5, 0.9),
    "vineyard": ("tilled_soil", None, (1.00, 0.96, 0.94), 1.0, 0.8, 0.5, 0.95),
    "crop_other": ("tilled_soil", None, (1.00, 1.00, 0.93), 1.0, 0.8, 0.5, 0.95),
    "pasture": ("grass_short", "grass_wild", (1.00, 1.02, 0.95), 1.0, 0.6, 0.5, 0.9),
    "fallow": ("grass_wild", "worn_ground", (1.04, 1.00, 0.92), 1.1, 0.7, 0.4, 0.95),
    "marsh_grass": ("grass_lush", "mud", (0.93, 1.00, 0.93), 1.0, 0.6, 0.6, 0.7),
    "mud": ("mud", None, (1.00, 1.00, 1.00), 1.0, 0.6, 0.5, 0.45),
    "sand": ("sand", None, (1.00, 1.00, 1.00), 1.0, 0.3, 0.5, 0.95),
    "dunes": ("sand", None, (1.04, 1.01, 0.95), 2.0, 0.9, 0.5, 0.95),
    "salt": ("sand", None, (1.16, 1.16, 1.16), 1.0, 0.3, 0.2, 0.8),
    "gravel": ("gravel", "stony", (1.00, 1.00, 1.00), 1.0, 0.7, 0.5, 0.9),
    "scree": ("scree", None, (1.00, 1.00, 1.00), 1.0, 0.9, 0.5, 0.95),
    "bare_earth": ("packed_earth", "worn_ground", (1.00, 1.00, 1.00), 1.0, 0.6, 0.5, 0.95),
    "clay": ("packed_earth", None, (1.12, 0.95, 0.88), 1.0, 0.5, 0.6, 0.8),
    "loam": ("tilled_soil", "packed_earth", (0.86, 0.83, 0.81), 1.0, 0.6, 0.5, 0.95),
    "peat": ("mud", "packed_earth", (0.76, 0.73, 0.72), 1.0, 0.5, 0.4, 0.6),
    "chalk": ("worn_ground", None, (1.20, 1.20, 1.24), 1.0, 0.4, 0.15, 0.95),
    "bare_rock": ("rock", None, (1.00, 1.00, 1.00), 1.0, 1.0, 0.5, 0.95),
    "ash": ("packed_earth", None, (0.76, 0.76, 0.79), 1.0, 0.5, 0.2, 0.95),
    "snow": ("grass_short", None, (1.00, 1.00, 1.00), 1.0, 0.6, 0.5, 0.9),     # not drawn by cover (the land's snow path); a placeholder row
    "leaf_litter": ("forest_floor", "leaf_drift", (0.97, 0.96, 0.94), 1.0, 0.7, 0.5, 0.95),
    "moss": ("heath_moss", None, (0.93, 1.06, 0.91), 1.0, 0.6, 0.6, 0.9),
}
# snow is the land's own (height and aspect, GroundCover); cover keeps it out of every table walk that draws
UNDRAWN_BASE = ("snow",)
# How far a kind's tint may move a channel from neutral (|tint - 1|): a gentle multiply near 1 over its picture, never a paint. Most kinds
# TINT_CAP; the few whose words name a colour the picture lacks (pale chalk and salt, dark ash and peat, red clay, dry straw grass) a
# little more, none past TINT_CAP_MOST. tests/test_cover_look.py holds every row (and every state over it) to these.
TINT_CAP = 0.12
TINT_CAP_MOST = 0.32
TINT_CAPS = {"dry_grass": 0.18, "clay": 0.15, "salt": 0.2, "chalk": 0.25, "ash": 0.25, "peat": 0.28, "loam": 0.2}
# The cracked variant of bare earth draws the cracked earth picture a little greyed (its own ochre muted further, LAYER_CHROMA).
CRACKED_TINT = (0.97, 0.96, 0.97)


def _base_rows():
    rows = []
    for name in BASE_KINDS:
        a, b, tint, scale, bump, hue, rough = _BASE[name]
        rows.append({"name": name, "layer_a": L[a], "layer_b": L[b] if b else -1, "tint": tint, "scale": scale, "bump": bump, "hue_kept": hue,
                     "roughness": rough, "grass": 1 if name in GRASS_FAMILY else 0})
    return rows


BASE_ROWS = _base_rows()

# state: (tint multiplier r, g, b, desaturation 0..1, char speckle 0..1, a dry-plant variant of the pieces). Over the kind's own tint.
# harvested: stubble, pale straw over tilled soil; fallow: rougher, weeds tint; withered: desaturated, brown; burnt: char and ash speckle;
# frozen is ignored by cover (snow stays the land's own, logged); unknown draws as growing.
STATE_ROWS = {
    "growing": ((1.00, 1.00, 1.00), 0.00, 0.0, 0),
    "harvested": ((1.10, 1.05, 0.90), 0.10, 0.0, 0),
    "fallow": ((1.03, 1.00, 0.94), 0.08, 0.0, 0),
    "withered": ((1.05, 0.98, 0.88), 0.30, 0.0, 1),
    "burnt": ((0.80, 0.79, 0.79), 0.45, 0.5, 1),
    "frozen": ((1.00, 1.00, 1.00), 0.00, 0.0, 0),
    "unknown": ((1.00, 1.00, 1.00), 0.00, 0.0, 0),
}
STATE_CAP = 0.22            # how far a state's multiplier may move a channel from neutral
CHAR_DARK = 0.7             # the char speckle's darkening (times the colour) where a burnt state's speckle lies
BLOOM_STRENGTH = (0.5, 1.0)         # the flower and named-bloom tints: elsewhere half, where the bloom bit is set full

# accents: (far tint r, g, b: the muted speckle the mask tints the ground with, far strength 0..1, mask scale (units a blob), near density per
# 100 square units of mask (the normal tier), drawn near as pieces). Density 0 = not scattered (a hedge is a run, counted kinds a number).
_ACCENT = {
    "wildflowers": ((1.12, 1.08, 0.88), 0.45, 6.0, 40.0), "clover": ((0.90, 0.97, 0.88), 0.35, 5.0, 50.0),
    "named_bloom": ((1.12, 1.10, 1.00), 0.45, 6.0, 40.0), "bushes": ((0.85, 0.92, 0.84), 0.35, 8.0, 4.0),
    "hedge": ((0.83, 0.90, 0.81), 0.30, 8.0, 0.0), "thorns": ((0.86, 0.90, 0.83), 0.35, 8.0, 4.0),
    "thistles": ((0.95, 0.93, 1.02), 0.30, 6.0, 25.0), "nettles": ((0.86, 0.93, 0.84), 0.40, 6.0, 30.0),
    "brambles": ((0.83, 0.88, 0.81), 0.40, 7.0, 5.0), "roses": ((1.06, 0.93, 0.95), 0.30, 7.0, 4.0),
    "thicket": ((0.81, 0.87, 0.81), 0.50, 10.0, 3.0), "weeds": ((0.96, 1.02, 0.89), 0.30, 5.0, 35.0),
    "bracken": ((0.93, 1.04, 0.87), 0.40, 7.0, 20.0), "gorse": ((1.08, 1.06, 0.85), 0.40, 7.0, 5.0),
    "reeds": ((0.97, 0.98, 0.85), 0.40, 6.0, 30.0), "boulders": ((1.00, 1.00, 1.00), 0.40, 9.0, 1.0),
    "stones": ((1.00, 1.00, 1.00), 0.35, 5.0, 6.0), "stumps": ((0.90, 0.87, 0.84), 0.10, 12.0, 0.0),
    "fallen_trees": ((0.90, 0.87, 0.84), 0.10, 12.0, 0.0),
    "charred_beams": ((0.82, 0.80, 0.80), 0.15, 12.0, 0.0), "debris": ((0.92, 0.89, 0.85), 0.10, 12.0, 0.0),
    "burned_trees": ((0.84, 0.82, 0.80), 0.10, 12.0, 0.0), "ruined_barn": ((0.94, 0.92, 0.88), 0.05, 12.0, 0.0),
    "burned_house": ((0.82, 0.80, 0.80), 0.15, 12.0, 0.0),
}
# An accent only darkens or lightens its ground a little and grains it: its real look is its plants' (phase 5). Its tint stays within
# ACCENT_CAP of neutral, its far strength (row strength times ACCENT_GAIN) at most ACCENT_MOST, its grain ACCENT_GRAIN either way, and its
# colour inside the ground layers' light range (light_range(), accent_colour()).
ACCENT_CAP = 0.2
ACCENT_GAIN = 1.5
ACCENT_MOST = 0.6
ACCENT_GRAIN = 0.12
# stones and boulders tint toward the stony layer (a share of it) rather than a colour
ACCENT_ON_LAYER = {"stones": "stony", "boulders": "stony"}
# counted accents: pieces a room by size (few, patches, whole), instead of a density
ACCENT_COUNTS = {"stumps": (1, 3, 6), "fallen_trees": (1, 3, 6),
                 "charred_beams": (1, 2, 3), "debris": (1, 2, 3), "burned_trees": (2, 3, 5), "ruined_barn": (1, 1, 1), "burned_house": (1, 1, 1)}
ACCENT_ROWS = []
for _name in ACCENT_KINDS:
    if _name == "none":
        ACCENT_ROWS.append({"name": "none", "tint": (1.0, 1.0, 1.0), "strength": 0.0, "scale": 1.0, "density": 0.0, "layer": -1})
        continue
    _t, _s, _sc, _d = _ACCENT[_name]
    ACCENT_ROWS.append({"name": _name, "tint": _t, "strength": _s, "scale": _sc, "density": _d, "layer": L[ACCENT_ON_LAYER[_name]] if _name in ACCENT_ON_LAYER else -1})

# --- roads (FEAT.248): cover.bin's region texel, A bits 4-7 the surface, R bits 5-6 the condition ------------------------------------------
# "paved" and "cobbles" are a country way's stones as words say them, drawn as round fieldstones (the user, 2026-11-18: "fieldstones on the
# country roads"); "flagstones" and "setts" are cut, dressed stone, drawn as flags and setts in courses: a town's streets (its floor's look,
# road_surfaces.street_surface(), the recorded street) and a way whose words name cut flags, setts or its builders' great road (data/vocab/road_words.json).
ROAD_SURFACES = ("unknown", "dirt", "grassy", "paved", "cobbles", "broken", "white_stone", "stony", "gravel", "rutted", "sand", "mud",
                 "flagstones", "setts", "dwarven_tiles")
ROAD_CONDITIONS = ("kept", "worn", "overgrown", "ruined")      # lc-3's `unknown` condition is decided by bake/road_surfaces.py (area, else worn)
ROAD_SURFACE_SHIFT = 4      # in the region texel's A
ROAD_SURFACE_MASK = 15
ROAD_CONDITION_SHIFT = 5    # in the region texel's R (above the region kind's five bits)
ROAD_CONDITION_MASK = 3
# surface: (layer, core tint, edge (the soft edge's half width, share of the half width; a paved road's narrow), wander (the edge's wander,
# half widths), spill (how far loose stuff lies past the edge, half widths), picture scale (units a picture), relief (times the layer's bump),
# ruts (0 none, 1 a wheel track's pair, 2 deep ruts), grass crown (share of the half width a grass strip up the middle takes), gaps (the
# share of paving broken to earth and weeds, before the condition's)). Surface 0 has no row of its own: the shader draws a way with no
# surface by its old kind (an earth road, a hill path's stones, a town's cobbles).
ROAD_ROWS = {
    "unknown": ("packed_earth", (1.04, 1.00, 0.92), 0.3, 0.35, 0.0, 2.6, 1.0, 1, 0.3, 0.0),
    "dirt": ("packed_earth", (1.04, 1.00, 0.92), 0.3, 0.35, 0.0, 2.6, 1.0, 1, 0.3, 0.0),
    "grassy": ("packed_earth", (1.02, 1.00, 0.96), 0.35, 0.4, 0.0, 2.6, 0.9, 1, 0.45, 0.0),
    "paved": ("flagstones", (0.99, 0.99, 1.0), 0.12, 0.08, 0.0, 3.4, 1.6, 0, 0.0, 0.0),
    "cobbles": ("cobbles", (0.98, 0.98, 0.99), 0.12, 0.08, 0.0, 1.8, 1.8, 0, 0.0, 0.0),
    "broken": ("flagstones", (0.99, 0.96, 0.9), 0.15, 0.2, 0.2, 3.4, 1.6, 0, 0.0, 0.3),
    "white_stone": ("elven_paving", (1.08, 1.08, 1.06), 0.1, 0.06, 0.0, 3.5, 1.0, 0, 0.0, 0.0),
    "stony": ("stony", (1.00, 1.00, 1.00), 0.3, 0.3, 0.3, 2.4, 1.3, 0, 0.0, 0.0),
    "gravel": ("gravel", (1.0, 0.99, 0.97), 0.25, 0.3, 0.2, 2.2, 1.1, 1, 0.0, 0.0),
    "rutted": ("packed_earth", (0.98, 0.93, 0.88), 0.3, 0.35, 0.0, 2.6, 1.2, 2, 0.24, 0.0),
    "sand": ("sand", (1.00, 1.00, 1.00), 0.45, 0.5, 0.0, 3.0, 0.8, 1, 0.0, 0.0),
    "mud": ("mud", (0.92, 0.92, 0.92), 0.4, 0.5, 0.0, 2.6, 1.0, 2, 0.0, 0.0),
    "flagstones": ("flagstones", (0.99, 0.99, 1.0), 0.12, 0.08, 0.0, 3.4, 1.6, 0, 0.0, 0.0),
    "setts": ("cobbles", (0.98, 0.98, 0.99), 0.12, 0.08, 0.0, 1.8, 1.8, 0, 0.0, 0.0),
    # FEAT.313: the dwarves' street, large squared cut stone, dark grey (the game's floor, CultureFloors / terrain_body.gdshaderinc dwarven_tiles)
    "dwarven_tiles": ("flagstones", (0.92, 0.93, 0.96), 0.12, 0.08, 0.0, 3.4, 1.0, 0, 0.0, 0.0),
}
ROAD_PAVED = ("paved", "cobbles", "broken", "white_stone", "flagstones", "setts", "dwarven_tiles")     # a hard edge: no worn verge into the land
ROAD_SURFACE_ROWS = [{"name": n, "layer": L[r[0]], "tint": r[1], "edge": r[2], "wander": r[3], "spill": r[4], "scale": r[5], "relief": r[6],
                      "ruts": r[7], "crown": r[8], "gaps": r[9], "paved": 1 if n in ROAD_PAVED else 0}
                     for n, r in ((n, ROAD_ROWS[n]) for n in ROAD_SURFACES)]
# the bands over the half width (the core's end, where a worn road's bare shoulder ends, where the verge ends), and per condition: (the bare
# shoulder's reach past the edge (half widths), the edge's wander (times the surface's), grass creeping in from the edges and up the middle
# (share of the half width), the gaps' share added (paving broken to earth and weeds))
ROAD_BANDS = (0.8, 1.3, 2.5)
ROAD_CONDITION_ROWS = ((0.0, 0.7, 0.0, 0.0), (0.25, 1.2, 0.0, 0.0), (0.0, 1.0, 0.3, 0.0), (0.15, 1.2, 0.1, 0.25))     # kept, worn, overgrown, ruined
# a road's light: its layer's colour (as layer_colour(), its hue muted) with the luminance held in this band times the palette grass's: earth
# and stone about as light as the grass round them, never a pale sheet (1.15-1.6 drew every way near white: the user, 2026-11-17, room 117098)
ROAD_LIGHT = (0.9, 1.12)
# the stone ways' (paving, cobbles, gravel, stones) band, both times the local ground's light (its flat colour, GroundPoint.light): a clear
# but muted grey a little darker than the land, so a paved road on pale dry ground still reads (2026-11-17, 1866 and 1877)
ROAD_STONE_LIGHT = (0.74, 0.88)
# how far the core lies under the land at the road's middle (units): the relief's sunken core, a normal, no geometry
ROAD_SINK = 0.12

# --- floors by material and people (design 9): the bake writes floor_look = [layer, people, tint id, scale, joint]; here the rows ---------------
# lc-3's FLOOR_MATERIAL (tools/readings_land.py via land_fields): layer, a base tint multiplier, whether the broken-paving pattern lays over it
FLOOR_MATERIALS = ("flagstones", "cobbles", "tiles", "marble", "planks", "earth", "rushes", "carpet", "rock", "sand", "broken", "mud", "filth",
                   "unknown")
_FLOOR = {
    "flagstones": ("flagstones", (1.0, 1.0, 1.0), 0), "cobbles": ("cobbles", (1.0, 1.0, 1.0), 0), "tiles": ("tiles", (1.0, 1.0, 1.0), 0),
    "marble": ("marble", (1.0, 1.0, 1.0), 0), "planks": ("planks", (1.0, 1.0, 1.0), 0), "earth": ("packed_earth", (1.0, 1.0, 1.0), 0),
    "rushes": ("straw", (1.0, 1.0, 1.0), 0), "carpet": ("planks", (1.0, 1.0, 1.0), 0), "rock": ("cave_rock", (1.0, 1.0, 1.0), 0),
    "sand": ("sand", (1.0, 1.0, 1.0), 0), "broken": ("flagstones", (0.9, 0.9, 0.9), 1), "mud": ("mud", (1.0, 1.0, 1.0), 0),
    "filth": ("mud", (0.55, 0.5, 0.42), 0), "unknown": (None, (1.0, 1.0, 1.0), 0),
}
FLOOR_ROWS = [{"name": n, "layer": (L[_FLOOR[n][0]] if _FLOOR[n][0] else -1), "tint": _FLOOR[n][1], "broken": _FLOOR[n][2]} for n in FLOOR_MATERIALS]
# lc-3's BUILDER: tint, slab scale (units), joint width (units), wear 0..1; elven flagstones are the user's paving picture (layer elven_paving)
PEOPLES = ("elven", "dwarven", "mannish", "numenorean", "hobbit", "orcish", "trollish", "natural", "unknown")
_PEOPLE = {
    "elven": ((1.15, 1.15, 1.10), 1.6, 0.04, 0.05), "dwarven": ((0.55, 0.62, 0.58), 1.8, 0.03, 0.1),
    "mannish": ((0.85, 0.85, 0.85), 0.9, 0.08, 0.35), "numenorean": ((1.10, 1.10, 1.06), 2.2, 0.05, 0.25),
    "hobbit": ((1.15, 0.85, 0.70), 0.7, 0.06, 0.15), "orcish": ((0.55, 0.50, 0.42), 1.0, 0.12, 0.6),
    "trollish": ((0.45, 0.42, 0.38), 1.2, 0.12, 0.6), "natural": ((1.0, 1.0, 1.0), 1.0, 0.0, 0.3), "unknown": ((1.0, 1.0, 1.0), 1.0, 0.06, 0.3),
}
PEOPLE_ROWS = [{"name": n, "tint": _PEOPLE[n][0], "scale": _PEOPLE[n][1], "joint": _PEOPLE[n][2], "wear": _PEOPLE[n][3]} for n in PEOPLES]
ELVEN_PAVING_PEOPLE = "elven"
ELVEN_PAVING_MATERIALS = ("flagstones",)


def floor_layer(material, people):
    """The array layer a floor of `material` built by `people` draws: the table's layer, the elven paving picture for elven flagstones."""
    if people == ELVEN_PAVING_PEOPLE and material in ELVEN_PAVING_MATERIALS:
        return L["elven_paving"]
    return FLOOR_ROWS[FLOOR_MATERIALS.index(material)]["layer"]


# --- rock (design 9): faces.bin's family numbers: the five soft procedural families first (the numbers faces.bin has today), then the layered ones
# family: layer (-1 procedural soft), tint multiplier, strata scale (1 = the layer's), soft family it is drawn as
ROCK_FAMILIES = ("clay", "sandstone", "ice", "bank", "chalk", "granite", "limestone", "slate_shale", "dark_rock", "grey_rock", "peat", "plain")
_ROCK = {
    "clay": (-1, (1.35, 0.80, 0.55), 1.0), "sandstone": ("layered_rock", (1.25, 0.95, 0.65), 1.0), "ice": (-1, (0.80, 0.95, 1.10), 1.0),
    "bank": (-1, (0.80, 0.68, 0.55), 1.0), "chalk": (-1, (1.45, 1.45, 1.40), 1.0), "granite": ("granite", (1.00, 1.00, 1.00), 1.0),
    "limestone": ("layered_rock", (1.40, 1.35, 1.25), 1.0), "slate_shale": ("layered_rock", (0.60, 0.65, 0.78), 2.0),
    "dark_rock": ("dark_rock", (1.00, 1.00, 1.00), 1.0), "grey_rock": ("rock", (1.00, 1.00, 1.00), 1.0),
    "peat": (-1, (0.38, 0.33, 0.30), 1.0), "plain": ("rock", (1.00, 1.00, 1.00), 1.0),
}
ROCK_ROWS = [{"name": n, "layer": (L[_ROCK[n][0]] if isinstance(_ROCK[n][0], str) else -1), "tint": _ROCK[n][1], "strata": _ROCK[n][2]}
             for n in ROCK_FAMILIES]
# lc-3's ROCK_FAMILY names -> ours (earth_bank is the soft `bank`; unknown is plain rock)
ROCK_FROM_LC3 = {"granite": "granite", "limestone": "limestone", "chalk": "chalk", "sandstone": "sandstone", "dark_rock": "dark_rock",
                 "slate_shale": "slate_shale", "clay": "clay", "earth_bank": "bank", "peat": "peat", "ice": "ice", "grey_rock": "grey_rock",
                 "unknown": "plain"}
ROCK_TINTS = ("grey", "black", "white", "red", "brown", "yellow", "green", "none")      # lc-3's TINT; None is "none" (id 7)
ROCK_TINT_ROWS = ((0.85, 0.85, 0.87), (0.35, 0.35, 0.37), (1.30, 1.30, 1.30), (1.30, 0.70, 0.55), (0.80, 0.65, 0.50), (1.25, 1.10, 0.60),
                  (0.65, 0.95, 0.60), (1.0, 1.0, 1.0))


# --- packing ---------------------------------------------------------------------------------------------------------------------------------
def pack_base(kind_a, kind_b, share_a, state, bloom=False, variant=0, row=0):
    """The base texel(s) of cover.bin, RGBA uint8: kind numbers A and B, the share of A 0..1 (rounded to a byte), the state, bloom, variant,
    and a field's row step (0..ROW_STEPS-1) in the kinds' top bits."""
    kind_a = np.asarray(kind_a, np.int64)
    row = np.asarray(row, np.int64) % ROW_STEPS
    out = np.zeros(kind_a.shape + (4,), np.uint8)
    out[..., 0] = (kind_a & KIND_MASK) | ((row >> 3) << ROW_SHIFT)
    out[..., 1] = (np.asarray(kind_b, np.int64) & KIND_MASK) | ((row & 7) << ROW_SHIFT)
    out[..., 2] = np.clip(np.rint(np.asarray(share_a, np.float64) * 255.0), 0, 255).astype(np.uint8)
    out[..., 3] = (np.asarray(state, np.int64) & STATE_MASK) | (np.asarray(bloom).astype(np.int64) * BLOOM_BIT) \
        | ((np.asarray(variant, np.int64) & VARIANT_MASK) << VARIANT_SHIFT)
    return out


def split_base(texel):
    """(kind A, kind B, share of A 0..1, state, bloom, variant) of base texels (last axis 4)."""
    t = np.asarray(texel).astype(np.int64)
    return t[..., 0] & KIND_MASK, t[..., 1] & KIND_MASK, t[..., 2] / 255.0, t[..., 3] & STATE_MASK, (t[..., 3] & BLOOM_BIT) != 0, (t[..., 3] >> VARIANT_SHIFT) & VARIANT_MASK


def pack_region(kind_a, kind_b, share_a, patch, road_surface=0, road_condition=0):
    """The region texel(s) of cover.bin, RGBA uint8: the region's kinds A and B, A's share 0..1 (rounded to a byte), the cell's room's patch
    class, and the cell's road surface (0 none) and condition."""
    kind_a = np.asarray(kind_a, np.int64)
    out = np.zeros(kind_a.shape + (4,), np.uint8)
    out[..., 0] = (kind_a & KIND_MASK) | ((np.asarray(road_condition, np.int64) & ROAD_CONDITION_MASK) << ROAD_CONDITION_SHIFT)
    out[..., 1] = np.asarray(kind_b, np.int64) & KIND_MASK
    out[..., 2] = np.clip(np.rint(np.asarray(share_a, np.float64) * 255.0), 0, 255).astype(np.uint8)
    out[..., 3] = (np.asarray(patch, np.int64) & PATCH_MASK) | ((np.asarray(road_surface, np.int64) & ROAD_SURFACE_MASK) << ROAD_SURFACE_SHIFT)
    return out


def set_road(texel, road_surface, road_condition):
    """A region texel (or array of them, last axis 4, uint8) with its road bits replaced, the rest kept."""
    t = np.array(texel, np.uint8)
    t[..., 0] = (t[..., 0] & ~np.uint8(ROAD_CONDITION_MASK << ROAD_CONDITION_SHIFT)) | np.uint8((road_condition & ROAD_CONDITION_MASK) << ROAD_CONDITION_SHIFT)
    t[..., 3] = (t[..., 3] & ~np.uint8(ROAD_SURFACE_MASK << ROAD_SURFACE_SHIFT)) | np.uint8((road_surface & ROAD_SURFACE_MASK) << ROAD_SURFACE_SHIFT)
    return t


def split_road(texel):
    """(surface, condition) of region texels (last axis 4)."""
    t = np.asarray(texel).astype(np.int64)
    return (t[..., 3] >> ROAD_SURFACE_SHIFT) & ROAD_SURFACE_MASK, (t[..., 0] >> ROAD_CONDITION_SHIFT) & ROAD_CONDITION_MASK


def littered_bit(slot):
    """(channel, bit) of the region texel that carries accent slot `slot`'s littered flag."""
    return (1, LITTERED_SHIFT + slot) if slot < 3 else (0, LITTERED_LAST_BIT)


def split_region(texel):
    """(kind A, kind B, share of A 0..1, patch class) of region texels (last axis 4)."""
    t = np.asarray(texel).astype(np.int64)
    return t[..., 0] & KIND_MASK, t[..., 1] & KIND_MASK, t[..., 2] / 255.0, t[..., 3] & PATCH_MASK


def patch_weight(patch, d):
    """A room's own patch's weight at d room sizes from its middle (the edge's grain left out): strength * (1 - smoothstep(inner, outer, d))."""
    inner, outer, strength = PATCH_ROWS[patch]
    if strength <= 0.0:
        return np.zeros_like(np.asarray(d, np.float64))
    t = np.clip((np.asarray(d, np.float64) - inner) / (outer - inner), 0.0, 1.0)
    return strength * (1.0 - t * t * (3.0 - 2.0 * t))


def far_fade(distance):
    """How far a point at `distance` units from the camera has faded its patches and accent tints toward the region (0 none .. 0.5)."""
    out = np.zeros_like(np.asarray(distance, np.float64))
    for lo, hi, share in FADE_ROWS:
        t = np.clip((np.asarray(distance, np.float64) - lo) / (hi - lo), 0.0, 1.0)
        out = out + share * t * t * (3.0 - 2.0 * t)
    return out


def split_row(texel):
    """The row step (0..ROW_STEPS-1) of base texels (last axis 4)."""
    t = np.asarray(texel).astype(np.int64)
    return ((t[..., 0] >> ROW_SHIFT) << 3) | (t[..., 1] >> ROW_SHIFT)


def row_angle(step):
    """A row step's direction in radians, 0..pi: the rows run along (cos, sin) of it in world x (east) and z (south) -- the texture's columns
    and rows -- the same in the shader (cover_row_dir()) and the client's pieces (CoverPlan)."""
    return (np.asarray(step, np.float64) % ROW_STEPS) * np.pi / ROW_STEPS


def row_step(dx, dz):
    """The row step nearest a direction (dx east, dz south; either sense)."""
    a = np.arctan2(dz, dx) % np.pi
    return int(np.rint(a / np.pi * ROW_STEPS)) % ROW_STEPS


def accent_byte(kind, size, seeded=False):
    """One accent slot's byte: kind number (0 none), size number, seeded here."""
    return (np.asarray(kind, np.int64) & ACCENT_KIND_MASK) | ((np.asarray(size, np.int64) & ACCENT_SIZE_MASK) << ACCENT_SIZE_SHIFT) \
        | (np.asarray(seeded).astype(np.int64) * ACCENT_SEEDED)


def split_accent(b):
    """(kind, size, seeded) of an accent byte (or array)."""
    b = np.asarray(b).astype(np.int64)
    return b & ACCENT_KIND_MASK, (b >> ACCENT_SIZE_SHIFT) & ACCENT_SIZE_MASK, (b & ACCENT_SEEDED) != 0


# --- how the cover's cells meet (the land shader's cover_read()) -------------------------------------------------------------------------------
# The accents blend radially from the rooms' middles (the land shader's cover_read(); before round 4 the natural grounds did too, now the region
# and the own patches draw them): a room's raw weight is 1 while the point is within
# RADIAL_CORE room sizes of its middle further than the nearest room's own, falling (smoothstep) to 0 when it is RADIAL_REACH - RADIAL_CORE
# farther than the nearest room; the raw weights of the point's 3 x 3 rooms (only the quadrant's four can be above 0) are normalised. So a lone
# room is pure within RADIAL_CORE of its middle (a neighbour is 1 - RADIAL_CORE away there), two rooms are 50/50 on their shared side's middle,
# four rooms equal at a corner, with no seam. RADIAL_REACH = 1 - RADIAL_CORE is the widest fade that still keeps the core pure; a larger
# reach would leak a neighbour into the core. A room across a side with SHARP_EAST / SHARP_SOUTH set weighs 0; a crop room weighs 0 (the
# field's straight edge wins). The cover is read at a point wandered by two sweeps of value noise (amplitude units, wavelength units, its
# lattice turned by an angle in radians), so the round boundaries meander. A point's weights over the kinds keep the top RADIAL_KINDS kinds.
RADIAL_CORE = 0.3
RADIAL_REACH = 0.7
RADIAL_KINDS = 3
# The regional ground and the rooms' own patches (FEAT.290 round 4, 2026-11-16: the wide camera saw a patchwork, each room's ground a blob of one
# room). The bake votes each cell's region from the rooms within REGION_RADIUS cells (Gaussian REGION_SIGMA cells, REGION_SELF in the room's own
# cell, times the room's confidence:
# its reading's, or REGION_FILLED for a room filled from its neighbours, its area or its terrain); the grass family votes as grass (the land's
# own) at REGION_GRASS_WEIGHT of a real ground's vote (round 5, 2026-11-17: the regions came out too plain green; a real minority ground,
# heath, scree, sand, marsh grass, dry grass or forest floor, shows rather than grass), crops, roads and water do not vote; a cell of a room
# votes only with the rooms of its area. A second kind under REGION_MIN_B is dropped.
REGION_RADIUS = 3.0
REGION_SIGMA = 2.0
REGION_SELF = 0.5           # a room's vote in its own cell (its patch shows its ground there; the region is the land round it)
REGION_MIN_B = 0.2
REGION_FILLED = {"neighbours": 0.25, "area": 0.25, "terrain": 0.35}
REGION_GRASS_WEIGHT = 0.5
# A room's own ground, where it differs from its region's, draws as a patch round its middle: weight strength * (1 - smoothstep(inner, outer, d)),
# d the wandered point's distance from the middle in room sizes plus PATCH_NOISE's grain (the edge organic). The class by how sure and how wide
# the reading is: whole-room words (a row of PATCH_WHOLE_CONF and the top kind's share PATCH_WHOLE_SHARE or more) most of the room (the radial
# core 0.3 / reach 0.7 of before); a plain reading (PATCH_PLAIN_CONF or more) a patch of about 0.4 room's radius, whole in its core; a weaker
# reading or a terrain's default about 0.3 at 0.7 strength; a room filled from its neighbours or its area (round 5: 14k rooms drew none and the
# land lost its texture) a faint patch of its filled ground, about 0.25 at half strength.
PATCHES = ("none", "low", "plain", "whole", "filled")
PATCH_NONE, PATCH_LOW, PATCH_PLAIN, PATCH_WHOLE, PATCH_FILLED = 0, 1, 2, 3, 4
PATCH_ROWS = ((0.0, 0.0, 0.0), (0.15, 0.45, 0.7), (0.28, 0.52, 1.0), (0.3, 0.7, 1.0), (0.1, 0.4, 0.5))      # inner, outer (room sizes), strength
PATCH_WHOLE_CONF = 0.9
PATCH_WHOLE_SHARE = 0.8
PATCH_PLAIN_CONF = 0.7
PATCH_NOISE = (9.0, 0.14)         # the patch edge's grain: wavelength (units), amplitude (room sizes)
# The neighbour's effect at a side (FEAT.306 step A, the user 2026-11-17: "Plains may have an effect on forests room, on the sides ... less
# forest, less trees on the sides and a bit of grass"). The bake marks, on a wood's cell (cover_stage.py soft_edges()), each side it meets
# open ground through (an exit between two neighbouring cells, no sharp face): EDGE_SIDES' bits in the base texel's kind bytes above the kind
# (R bits EDGE_SHIFT.. for west, north, east; G bit EDGE_SHIFT for south), the row step's bits, which only a planted field uses (a wood is never
# one). ONE falloff reads them, the same in the land shader (cover_edge_pull()), the near pieces (CoverPlan.read()) and the room's own trees
# and undergrowth (SideFalloff, TerrainDressing): the pull, 1 on the side's line, falls inside the wood to 0 over its kind's band (edge_rows(), room
# sizes; that band's width moved by a value noise, EDGE_GRAIN: wavelength units, share of the band) and inside the open ground over EDGE_OUT.
# Where it pulls, the ground is the open cell's own ground by that share (grass drawn as grass, never the land's wood), and a wood's pieces
# stand by 1 - thin * pull (a few trees stand to the line); the open room stands a few trees and bushes over the line (SideDressing.spill()).
EDGE_SIDES = ("west", "north", "east", "south")
EDGE_SHIFT = 5
EDGE_OUT = 0.12
EDGE_GRAIN = (7.0, 0.35)
# Step 5's pairs (the user, 2026-11-20; carrier decided by worker, 2026-11-20): what lies across a soft side is the across cell's EDGE KIND,
# two bits of its base texel's G (EDGE_KIND_SHIFT, the rest of the row step's bits), set by the bake on every cell some soft side looks into
# (cover_stage.py soft_edges()); a planted field shows open (its row step: no bits, kind 0). One falloff still, its numbers by the kind
# (_EDGE_ROWS, edge_rows()): the band's depth into the soft cell (room sizes, times the grain), how much of the trees and of the undergrowth thin on the
# line (a piece stands by 1 - thin * pull), the ground the pull turns to (the across cell's region, or fixed kinds A, B and A's share: a road's
# verge grass, a bank's marsh grass and mud), and an accent the band takes by pull * share (bushes along a verge and at brush, reeds on a bank).
#   open:  a wood toward a field or hills (step A's numbers).   road:  a verge: grass, trees step back from the way, a few bushes stay.
#   brush: a softer, bushier edge: fewer trees go, the undergrowth stays, the brush's bushes come in.   water: a bank of reeds.
EDGE_KINDS = ("open", "road", "brush", "water")
EDGE_KIND_SHIFT = 6
EDGE_KIND_MASK = 3
_EDGE_ROWS = {          # band in, thin trees, thin undergrowth, ground (None: the across cell's region), accent (None or (kind, share))
    "open": (0.34, 0.9, 0.9, None, None),
    "road": (0.24, 0.95, 0.6, ("grass", "grass", 1.0), ("bushes", 0.18)),
    "brush": (0.3, 0.65, 0.2, None, ("bushes", 0.55)),
    "water": (0.22, 0.85, 0.85, ("marsh_grass", "mud", 0.6), ("reeds", 0.75)),
}


def _edge_row(kind):
    band, thin, thin_under, ground, accent = _EDGE_ROWS[kind]
    a, b, share = (B[ground[0]], B[ground[1]], ground[2]) if ground else (-1, -1, 1.0)
    acc, acc_share = (A[accent[0]], accent[1]) if accent else (0, 0.0)
    return [band, thin, thin_under, a, b, share, acc, acc_share]


def edge_rows():
    """EDGE_KINDS' rows: [band in, thin trees, thin undergrowth, ground kind A (-1: the across cell's region), kind B, A's share, accent kind
    (0 none), accent share]."""
    return [_edge_row(k) for k in EDGE_KINDS]


def pack_edge_kind(texel, kind):
    """A base texel with the edge kind `kind` (an EDGE_KINDS index) it shows across a soft side, in G's top two bits."""
    t = np.array(texel, np.uint8)
    keep = 0xFF ^ (EDGE_KIND_MASK << EDGE_KIND_SHIFT)
    t[..., 1] = (t[..., 1] & np.uint8(keep)) | np.uint8((int(kind) & EDGE_KIND_MASK) << EDGE_KIND_SHIFT)
    return t


def split_edge_kind(texel):
    """The edge kind (EDGE_KINDS index) of base texels; meaningless on a planted field's (its row step: open)."""
    return (np.asarray(texel).astype(np.int64)[..., 1] >> EDGE_KIND_SHIFT) & EDGE_KIND_MASK


def pack_edges(texel, sides):
    """A base texel (uint8, last axis 4) with the soft sides `sides` (a 4-bit mask, EDGE_SIDES order) set in its kind bytes' top bits."""
    t = np.array(texel, np.uint8)
    sides = int(sides)
    t[..., 0] = (t[..., 0] & np.uint8(KIND_MASK)) | np.uint8((sides & 7) << EDGE_SHIFT)
    t[..., 1] = (t[..., 1] & np.uint8(0xFF ^ (1 << EDGE_SHIFT))) | np.uint8(((sides >> 3) & 1) << EDGE_SHIFT)
    return t


def split_edges(texel):
    """The soft sides mask (EDGE_SIDES order) of base texels (last axis 4); meaningless on a planted field's (its row step)."""
    t = np.asarray(texel).astype(np.int64)
    return ((t[..., 0] >> EDGE_SHIFT) & 7) | (((t[..., 1] >> EDGE_SHIFT) & 1) << 3)


# From the travel camera the patches and the accents' tints fade toward the region (a look, not the distance dial): by camera distance (units),
# each row (from, to, share) adds `share` of fade over from..to: none up to 80, 30% at 200, half past 400 (round 5: later and weaker, the far
# land kept its variety). Fields keep their plots.
FADE_ROWS = ((80.0, 200.0, 0.3), (200.0, 400.0, 0.2))

# Planted fields (the crop kinds, contiguous in BASE_KINDS) are drawn as plots: a straight border (no wander) with a much narrower cross-fade,
# FIELD_EDGE_BAND either side of the field's edge (50/50 on it), the field inset from its room's boundary by FIELD_MARGIN of the room (a headland
# strip of the neighbour's ground, grass where both are fields). A natural ground never fades into a field: a crop room has no radial weight.
FIELD_EDGE_BAND = 0.05
FIELD_MARGIN = 0.06
CROP_KINDS = ("crop_grain", "crop_vegetables", "orchard", "vineyard", "crop_other")
# A field's rows (FEAT.290 cover detail): furrows of tilled soil (the kind's layer A) between ridges of the crop, straight across the field along
# its row direction (cover.bin's row step). Per crop kind: (row spacing (units, times LAND_DETAIL_SCALE), the ridge's share of a row (0: no
# stripes: an orchard's trees stand in a grid on grass, spaced so), the ridge's layer and tint growing, its layer and tint harvested (the
# stubble variant or the harvested state)). Vegetables: a dull leaf on a warm soil, not a bright green on a pale one (the stark bands of the
# 2026-11-16 capture). The pictures carry the crop; the tints stay within TINT_CAP_MOST (tests/test_cover_look.py).
_CROP_ROWS = {
    "crop_grain": (1.0, 0.55, "grass_wild", (1.10, 1.04, 0.84), "straw", (1.04, 1.00, 0.92)),
    "crop_vegetables": (1.1, 0.5, "grass_wild", (0.84, 0.90, 0.76), "worn_ground", (1.00, 0.98, 0.96)),
    "orchard": (4.0, 0.0, "grass_short", (1.00, 1.00, 1.00), "grass_short", (1.00, 1.00, 1.00)),
    "vineyard": (1.2, 0.35, "grass_short", (0.92, 0.98, 0.88), "grass_wild", (1.02, 0.97, 0.90)),
    "crop_other": (0.9, 0.5, "grass_wild", (0.98, 1.04, 0.90), "straw", (1.00, 1.00, 0.96)),
}
CROP_ROW_ROWS = [{"name": k, "spacing": _CROP_ROWS[k][0], "ridge": _CROP_ROWS[k][1], "layer": L[_CROP_ROWS[k][2]], "tint": _CROP_ROWS[k][3],
                  "layer_harvested": L[_CROP_ROWS[k][4]], "tint_harvested": _CROP_ROWS[k][5]} for k in BASE_KINDS if k in _CROP_ROWS]
# Natural grounds only: the boundary meanders by about half a room (a broad sweep, a fine one), so a corner rounds off and no patch reads as a square.
# Fields stay straight (no wander). The band's middle is no longer held: a room's centre is its own, its edges wander into the neighbours'.
COVER_WARP = ((7.0, 40.0, 0.61), (2.5, 12.0, -1.13))


# --- the rules the shader and the bake share --------------------------------------------------------------------------------------------------
def state_tint(tint, state, bloom_tint=False):
    """The tint of a kind in a state: the kind's tint times the state's multiplier, then desaturated toward its grey (rec. 709 weights)."""
    mul, desat, _char, _dry = STATE_ROWS[STATES[state] if isinstance(state, (int, np.integer)) else state]
    t = np.asarray(tint, np.float64) * np.asarray(mul, np.float64)
    grey = float(t @ np.array([0.2126, 0.7152, 0.0722]))
    return t + (np.full(3, grey) - t) * desat


def accent_strength(kind, size, bloom):
    """How strongly an accent tints the far ground: its row's strength, scaled by the size's share of ground, and for a flower or named bloom
    by BLOOM_STRENGTH (half where the bloom bit is off, full where on)."""
    row = ACCENT_ROWS[kind]
    s = row["strength"] * SIZE_SHARE[size]
    if ACCENT_KINDS[kind] in ("wildflowers", "named_bloom"):
        s *= BLOOM_STRENGTH[1 if bloom else 0]
    return s


def specs():
    """world.json style entries for cover.bin and its road bits."""
    return {"cover": {"format": "RGBA8", "codec": "deflate", "readers": ["client"], "texels_per_cell": TEXELS_PER_CELL, "base_kinds": list(BASE_KINDS),
                      "accent_kinds": list(ACCENT_KINDS), "sizes": list(SIZES), "states": list(STATES),
                      "row_steps": ROW_STEPS, "kind_mask": KIND_MASK, "patches": list(PATCHES)},
            "road": {"surfaces": list(ROAD_SURFACES), "conditions": list(ROAD_CONDITIONS), "texel": "region",
                     "surface_bits": "A %d-%d" % (ROAD_SURFACE_SHIFT, ROAD_SURFACE_SHIFT + 3),
                     "condition_bits": "R %d-%d" % (ROAD_CONDITION_SHIFT, ROAD_CONDITION_SHIFT + 1)}}


# --- the cover's colours (the shader's cover_layer_base(), cover_finish(); tests/test_cover_look.py holds them) ---------------------------------
LUMA = np.array([0.2126, 0.7152, 0.0722])


def srgb_to_linear(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def layer_chroma(layer):
    return LAYER_CHROMA.get(LAYERS[layer], LAYER_CHROMA_DEFAULT)


def grass_luma():
    return float(srgb_to_linear(GRASS_SRGB) @ LUMA)


def layer_light(layer):
    """(lo, hi): the luminance band of a layer's cover colour, times the palette grass's luminance."""
    return LAYER_LIGHT.get(LAYERS[layer], LIGHT_DEFAULT)


def layer_colour(layer):
    """A layer's cover colour (linear), as the shader's cover_layer_base(): the grass layers the land palette's grass, every other its picture's
    mean muted toward its grey by layer_chroma(), its luminance held in layer_light()'s band round the grass's."""
    grass = srgb_to_linear(GRASS_SRGB)
    if layer == 0:
        return grass * np.array([1.04, 1.0, 0.88])
    if layer == 1:
        return grass
    if layer == 2:
        return srgb_to_linear(MEADOW_SRGB) * np.array([0.9, 0.97, 0.9])
    m = srgb_to_linear(LAYER_MEAN[layer])
    grey = float(m @ LUMA)
    c = grey + (m - grey) * layer_chroma(layer)
    lo, hi = layer_light(layer)
    lum = float(c @ LUMA)
    g = grass_luma()
    return c * (min(max(lum, lo * g), hi * g) / max(lum, 1e-6))


def light_range():
    """(darkest, lightest) luminance of the ground layers' cover colours: an accent's colour stays inside it."""
    lum = [float(layer_colour(n) @ LUMA) for n in GROUND_LAYERS]
    return min(lum), max(lum)


def kind_colour(kind, state="growing", variant=VARIANT_PLAIN, layer=None):
    """A base kind's flat colour (linear) on its layer A (or `layer`) in a state: the layer's colour times the kind's tint, the state's."""
    row = BASE_ROWS[kind if isinstance(kind, (int, np.integer)) else B[kind]]
    la = row["layer_a"] if layer is None else layer
    tint = np.asarray(row["tint"], np.float64)
    if variant == VARIANT_CRACKED and la == L["packed_earth"]:
        la = L["cracked_earth"]
        tint = tint * np.asarray(CRACKED_TINT)
    return layer_colour(la) * state_tint(tint, state)


def accent_colour(c, accent, grain=1.0):
    """The colour an accent's patch draws over a ground colour `c` (linear) at full mask: the ground times its capped tint and grain (stones
    and boulders: the stony layer's colour at about the ground's light, grained), held inside the ground layers' light range."""
    row = ACCENT_ROWS[accent if isinstance(accent, (int, np.integer)) else A[accent]]
    if row["layer"] >= 0:
        stone = layer_colour(row["layer"])
        t = stone * grain * min(max(float(np.asarray(c) @ LUMA) / max(float(stone @ LUMA), 1e-4), 0.8), 1.2)
    else:
        t = np.asarray(c, np.float64) * np.asarray(row["tint"]) * grain
    lo, hi = light_range()
    lum = float(t @ LUMA)
    return t * (min(max(lum, lo), hi) / max(lum, 1e-6))


def crop_range():
    """(first, last) kind numbers of CROP_KINDS; they are contiguous (the shader tests a kind against the range)."""
    ids = sorted(B[k] for k in CROP_KINDS)
    assert ids == list(range(ids[0], ids[-1] + 1)), "the crop kinds are not contiguous in BASE_KINDS"
    return ids[0], ids[-1]
