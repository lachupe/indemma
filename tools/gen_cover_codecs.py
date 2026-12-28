#!/usr/bin/env python3
"""Writes the client's copies of the cover codecs from bake/shared/cover_codecs.py (FEAT.288): src/shared/map/cover_codecs.gd (class CoverCodecs) and
src/shared/world/shaders/cover_codecs.gdshaderinc. The names and tables live in the Python module only; tests/test_cover_codecs.py
regenerates both and compares them with the files in the tree.

  tools/gen_cover_codecs.py            write both files
  tools/gen_cover_codecs.py --check    exit 1, naming the file, where one differs from what the module makes
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(HERE))
from bake.far import land_drawn  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.surface import cover_field as cf  # noqa: E402
from bake.surface import land_table as lt  # noqa: E402

GD_PATH = os.path.join(ROOT, "src", "shared", "map", "cover_codecs.gd")
INC_PATH = os.path.join(ROOT, "src", "shared", "world", "shaders", "cover_codecs.gdshaderinc")
TABLE_PATH = os.path.join(ROOT, "src", "shared", "map", "land_table.gd")


def fl(v):
    return repr(float(v))


def v3(t):
    return "%s, %s, %s" % tuple(fl(x) for x in t)


def tables():
    """name -> (list of rows, each a list of floats): the numeric tables both outputs carry, one row a kind."""
    t = {}
    t["BASE"] = [[r["layer_a"], r["layer_b"], *r["tint"], r["scale"], r["bump"], r["hue_kept"], r["roughness"], r["grass"]] for r in cc.BASE_ROWS]
    t["STATE"] = [[*cc.STATE_ROWS[n][0], cc.STATE_ROWS[n][1], cc.STATE_ROWS[n][2], cc.STATE_ROWS[n][3]] for n in cc.STATES]
    t["ACCENT"] = [[r["layer"], *r["tint"], r["strength"], r["scale"], r["density"]] for r in cc.ACCENT_ROWS]
    t["ROAD"] = [[r["layer"], *r["tint"], r["edge"], r["wander"], r["spill"], r["scale"], r["relief"], r["ruts"], r["crown"], r["gaps"], r["paved"]]
                 for r in cc.ROAD_SURFACE_ROWS]
    t["ROAD_CONDITION"] = [list(r) for r in cc.ROAD_CONDITION_ROWS]
    t["FLOOR"] = [[r["layer"], *r["tint"], r["broken"]] for r in cc.FLOOR_ROWS]
    t["PEOPLE"] = [[*r["tint"], r["scale"], r["joint"], r["wear"]] for r in cc.PEOPLE_ROWS]
    t["ROCK"] = [[r["layer"], *r["tint"], r["strata"]] for r in cc.ROCK_ROWS]
    t["ROCK_TINT"] = [list(r) for r in cc.ROCK_TINT_ROWS]
    t["LAYER"] = [[*cc.LAYER_MEAN[n], cc.layer_chroma(n), *cc.layer_light(n)] for n in range(cc.LAYER_COUNT)]
    t["WARP"] = [list(r) for r in cc.COVER_WARP]
    t["PATCH"] = [list(r) for r in cc.PATCH_ROWS]
    t["CROP_ROW"] = [[r["spacing"], r["ridge"], r["layer"], *r["tint"], r["layer_harvested"], *r["tint_harvested"]] for r in cc.CROP_ROW_ROWS]
    t["EDGE"] = cc.edge_rows()
    return t


def float_consts():
    """The look's numbers (bake/shared/cover_codecs.py): how the cells meet, how far accents and char move a colour, the ground's light range."""
    lo, hi = cc.light_range()
    return [("RADIAL_CORE", cc.RADIAL_CORE), ("RADIAL_REACH", cc.RADIAL_REACH), ("RADIAL_KINDS", cc.RADIAL_KINDS), ("FIELD_MARGIN", cc.FIELD_MARGIN), ("FIELD_EDGE_BAND", cc.FIELD_EDGE_BAND), ("CHAR_DARK", cc.CHAR_DARK), ("ACCENT_GAIN", cc.ACCENT_GAIN), ("ACCENT_MOST", cc.ACCENT_MOST),
            ("ACCENT_GRAIN", cc.ACCENT_GRAIN), ("LIGHT_MIN", round(lo, 5)), ("LIGHT_MAX", round(hi, 5)), ("LAND_DETAIL_SCALE", cc.LAND_DETAIL_SCALE),
            ("FEW_RADIUS", cc.FEW_RADIUS), ("FEW_AWAY_NEAR", cc.FEW_AWAY[0]), ("FEW_AWAY_FAR", cc.FEW_AWAY[1]), ("NOISE_SD", cc.NOISE_SD),
            ("MASK_EDGE", cc.MASK_EDGE), ("ROAD_SINK", cc.ROAD_SINK), ("ROAD_LIGHT_LO", cc.ROAD_LIGHT[0]), ("ROAD_LIGHT_HI", cc.ROAD_LIGHT[1]),
            ("ROAD_STONE_LIGHT_LO", cc.ROAD_STONE_LIGHT[0]), ("ROAD_STONE_LIGHT_HI", cc.ROAD_STONE_LIGHT[1]), ("PATCH_NOISE_SCALE", cc.PATCH_NOISE[0]), ("PATCH_NOISE_AMP", cc.PATCH_NOISE[1]),
            ("EDGE_OUT", cc.EDGE_OUT), ("EDGE_GRAIN_SCALE", cc.EDGE_GRAIN[0]), ("EDGE_GRAIN_AMP", cc.EDGE_GRAIN[1])]


WIDTH = {"BASE": 10, "STATE": 6, "ACCENT": 7, "ROAD": 13, "ROAD_CONDITION": 4, "FLOOR": 5, "PEOPLE": 6, "ROCK": 5, "ROCK_TINT": 3, "LAYER": 6,
         "WARP": 3, "PATCH": 3, "CROP_ROW": 10, "EDGE": 8}
HELD = ("ROAD", "LAYER")


def offsets_of(names):
    made = {}
    at = 0
    for name in names:
        made[name] = at
        at += len(tables()[name]) * WIDTH[name]
    return made, at


def held_offsets():
    return offsets_of(HELD)


def row_pick(names):
    offsets, _count = offsets_of(names)
    rows = list(tables().keys())
    pick = str(offsets[names[0]])
    for name in reversed(names[1:]):
        pick = "(row == %d ? %d : %s)" % (rows.index(name), offsets[name], pick)
    return pick


def names(tup):
    return ", ".join('"%s"' % n for n in tup)


def consts():
    return [("TEXELS_PER_CELL", cc.TEXELS_PER_CELL), ("REGION_TEXEL", cc.REGION_TEXEL), ("PATCH_MASK", cc.PATCH_MASK), ("LITTERED_SHIFT", cc.LITTERED_SHIFT), ("LITTERED_LAST_BIT", cc.LITTERED_LAST_BIT), ("KIND_MASK", cc.KIND_MASK), ("ROW_SHIFT", cc.ROW_SHIFT), ("ROW_STEPS", cc.ROW_STEPS), ("BASE_KIND_COUNT", len(cc.BASE_KINDS)), ("ACCENT_KIND_COUNT", len(cc.ACCENT_KINDS)), ("LAYER_COUNT", cc.LAYER_COUNT),
            ("STATE_MASK", cc.STATE_MASK), ("BLOOM_BIT", cc.BLOOM_BIT), ("SHARP_EAST", cc.SHARP_EAST), ("CROP_FIRST", cc.crop_range()[0]), ("CROP_LAST", cc.crop_range()[1]), ("SHARP_SOUTH", cc.SHARP_SOUTH), ("VARIANT_SHIFT", cc.VARIANT_SHIFT), ("VARIANT_MASK", cc.VARIANT_MASK),
            ("VARIANT_CRACKED", cc.VARIANT_CRACKED), ("VARIANT_STUBBLE", cc.VARIANT_STUBBLE), ("VARIANT_WILD", cc.VARIANT_WILD),
            ("ACCENT_KIND_MASK", cc.ACCENT_KIND_MASK), ("ACCENT_SIZE_SHIFT", cc.ACCENT_SIZE_SHIFT), ("ACCENT_SIZE_MASK", cc.ACCENT_SIZE_MASK),
            ("ACCENT_SEEDED", cc.ACCENT_SEEDED), ("ACCENT_SLOTS", cc.ACCENT_SLOTS),
            ("ROAD_SURFACE_SHIFT", cc.ROAD_SURFACE_SHIFT), ("ROAD_SURFACE_MASK", cc.ROAD_SURFACE_MASK), ("ROAD_SURFACE_COUNT", len(cc.ROAD_SURFACES)),
            ("ROAD_CONDITION_SHIFT", cc.ROAD_CONDITION_SHIFT), ("ROAD_CONDITION_MASK", cc.ROAD_CONDITION_MASK), ("EDGE_SHIFT", cc.EDGE_SHIFT),
            ("EDGE_KIND_SHIFT", cc.EDGE_KIND_SHIFT), ("EDGE_KIND_MASK", cc.EDGE_KIND_MASK),
            ("FIELD_PICTURES", cf.DRAWN_LAYERS), ("FIELD_NEAR_PICTURES", cf.GRASS_AT // 4 + 1), ("FIELD_ALL_PICTURES", cf.LAYERS), ("FIELD_ENTRIES", cf.ENTRIES), ("FIELD_GRASS_PICTURE", cf.GRASS_AT // 4), ("FIELD_GRASS_STATE_SHIFT", cf.GRASS_STATE_AT), ("FIELD_KEYS_AT", cf.KEYS), ("FIELD_WEIGHTS_AT", cf.WEIGHTS), ("FIELD_STATES_AT", cf.STATES), ("FIELD_ACCENTS_AT", cf.ACCENTS), ("FIELD_ACCENT_SHARES_AT", cf.ACCENT_SHARES), ("FIELD_GRASS_AT", cf.GRASS_AT), ("FIELD_PULL_AT", cf.PULL_AT), ("FIELD_VARIANT_SHIFT", cf.VARIANT_AT),
            ("FIELD_STATE_B_SHIFT", cf.STATE_B_AT), ("FIELD_FEW_BIT", cf.FEW_BIT)] \
        + [("GRASS_KIND", cc.B["grass"]), ("MEADOW_KIND", cc.B["meadow"]), ("PASTURE_KIND", cc.B["pasture"]),
           ("LOAM_KIND", cc.B["loam"]), ("STATE_GROWING", cc.STATES.index("growing"))] \
        + [("EDGE_" + n.upper(), i) for i, n in enumerate(cc.EDGE_KINDS)] \
        + [("ROAD_" + n.upper(), cc.ROAD_SURFACES.index(n)) for n in cc.ROAD_SURFACES] + [("ROAD_" + n.upper(), cc.ROAD_CONDITIONS.index(n)) for n in cc.ROAD_CONDITIONS] \
        + [("LAYER_" + n.upper(), i) for i, n in enumerate(cc.LAYERS)]


def godot_source():
    out = ["class_name CoverCodecs\nextends RefCounted\n\n"]
    for name, val in consts():
        out.append("const %s: int = %d\n" % (name, val))
    out.append("\nconst LAYER_NAMES: Array[String] = [%s]\n" % names(cc.LAYERS))
    for label, tup in (("PATCHES", cc.PATCHES), ("BASE_KINDS", cc.BASE_KINDS), ("ACCENT_KINDS", cc.ACCENT_KINDS), ("SIZES", cc.SIZES), ("STATES", cc.STATES),
                       ("ROAD_SURFACES", cc.ROAD_SURFACES), ("ROAD_CONDITIONS", cc.ROAD_CONDITIONS), ("FLOOR_MATERIALS", cc.FLOOR_MATERIALS),
                       ("PEOPLES", cc.PEOPLES), ("ROCK_FAMILIES", cc.ROCK_FAMILIES), ("ROCK_TINTS", cc.ROCK_TINTS), ("EDGE_KINDS", cc.EDGE_KINDS)):
        out.append("const %s: Array[String] = [%s]\n" % (label, names(tup)))
    out.append("const SIZE_SHARE: Array[float] = [%s]\n" % ", ".join(fl(x) for x in cc.SIZE_SHARE))
    out.append("const ROAD_BANDS: Array[float] = [%s]\n" % ", ".join(fl(x) for x in cc.ROAD_BANDS))
    out.append("const BLOOM_STRENGTH: Array[float] = [%s]\n" % ", ".join(fl(x) for x in cc.BLOOM_STRENGTH))
    out.append("const ELVEN_PAVING_LAYER: int = %d\n" % cc.L["elven_paving"])
    for name, val in float_consts():
        out.append("const %s: float = %s\n" % (name, fl(val)))
    out.append("const CRACKED_TINT: Array[float] = [%s]\n" % ", ".join(fl(x) for x in cc.CRACKED_TINT))
    out.append("const LUSH_TINT: Array[float] = [%s]\n" % ", ".join(fl(x) for x in cc.LUSH_TINT))
    out.append("const ACCENT_COUNTS: Dictionary = {%s}\n" % ", ".join(
        '"%s": [%s]' % (k, ", ".join(str(int(x)) for x in v)) for k, v in sorted(cc.ACCENT_COUNTS.items())))
    for name, rows in tables().items():
        out.append("\nconst %s_TABLE: Array = [\n%s]\n" % (name, "".join(
            "\t[%s],\n" % ", ".join(fl(x) for x in row) for row in rows)))
    out.append("\nconst SHADER_TABLES: Array = [%s]\n" % ", ".join("%s_TABLE" % n for n in tables().keys()))
    out.append("\nconst HELD_TABLES: Array = [%s]\n" % ", ".join("%s_TABLE" % n for n in HELD))
    out.append('''
static func tables_image() -> Image:
	var rows: Array[PackedFloat32Array] = []
	var width: int = 1
	for table: Array in SHADER_TABLES:
		var flat := PackedFloat32Array()
		for row: Array in table:
			for value: float in row:
				flat.append(value)
		rows.append(flat)
		width = maxi(width, flat.size())
	var image := Image.create_empty(width, rows.size(), false, Image.FORMAT_RF)
	for y: int in range(rows.size()):
		for x: int in range(rows[y].size()):
			image.set_pixel(x, y, Color(rows[y][x], 0.0, 0.0))
	return image

static func held_tables() -> PackedFloat32Array:
	var flat := PackedFloat32Array()
	for table: Array in HELD_TABLES:
		for row: Array in table:
			for value: float in row:
				flat.append(value)
	return flat

static func all_tables() -> PackedVector4Array:
	var flat := PackedFloat32Array()
	for table: Array in SHADER_TABLES:
		for row: Array in table:
			for value: float in row:
				flat.append(value)
	var packed := PackedVector4Array()
	for at: int in range(0, flat.size(), 4):
		packed.append(Vector4(flat[at], flat[at + 1] if at + 1 < flat.size() else 0.0, flat[at + 2] if at + 2 < flat.size() else 0.0,
			flat[at + 3] if at + 3 < flat.size() else 0.0))
	return packed

static func base_kind_name(n: int) -> String:
	return BASE_KINDS[n] if n >= 0 and n < BASE_KINDS.size() else "unknown"

static func split_base(r: int, g: int, b: int, a: int) -> Dictionary:
	return {"a": r & KIND_MASK, "b": g & KIND_MASK, "share_a": float(b) / 255.0, "state": a & STATE_MASK, "bloom": (a & BLOOM_BIT) != 0,
		"variant": (a >> VARIANT_SHIFT) & VARIANT_MASK, "row": ((r >> ROW_SHIFT) << 3) | (g >> ROW_SHIFT)}

static func row_dir(step: int) -> Vector2:
	var angle: float = float(posmod(step, ROW_STEPS)) * PI / float(ROW_STEPS)
	return Vector2(cos(angle), sin(angle))

static func split_region(r: int, g: int, b: int, a: int) -> Dictionary:
	return {"a": r & KIND_MASK, "b": g & KIND_MASK, "share_a": float(b) / 255.0, "patch": a & PATCH_MASK}

static func is_crop(kind: int) -> bool:
	return kind >= CROP_FIRST and kind <= CROP_LAST

static func split_accent(v: int) -> Dictionary:
	return {"kind": v & ACCENT_KIND_MASK, "size": (v >> ACCENT_SIZE_SHIFT) & ACCENT_SIZE_MASK, "seeded": (v & ACCENT_SEEDED) != 0}

static func ground_layers_problem(texture: Texture) -> String:
	var layered: TextureLayered = texture as TextureLayered
	if layered == null:
		return "%s is not a layered texture" % texture.resource_path
	if layered.get_layers() < LAYER_COUNT:
		return "%s has %d layers, the cover draws %d: layers %d and up draw their plain colour (tools/store.sh pull, the \\"ground\\" pack)" % [
			texture.resource_path, layered.get_layers(), LAYER_COUNT, layered.get_layers()]
	return ""

static func checked_ground(maps: Dictionary[String, Texture]) -> Dictionary[String, Texture]:
	for parameter: String in maps:
		var problem: String = ground_layers_problem(maps[parameter])
		if not problem.is_empty():
			push_error("CoverCodecs: %s" % problem)
	return maps

static func littered(r: int, g: int, slot: int) -> bool:
	return ((g >> (LITTERED_SHIFT + slot)) & 1) != 0 if slot < 3 else ((r >> LITTERED_LAST_BIT) & 1) != 0

static func split_road(r: int, _g: int, _b: int, a: int) -> Dictionary:
	return {"surface": (a >> ROAD_SURFACE_SHIFT) & ROAD_SURFACE_MASK, "condition": (r >> ROAD_CONDITION_SHIFT) & ROAD_CONDITION_MASK}
''')
    return "".join(out)


def shader_source():
    out = []
    for name, val in consts():
        out.append("const int COVER_%s = %d;\n" % (name, val))
    out.append("const int COVER_ELVEN_PAVING_LAYER = %d;\n" % cc.L["elven_paving"])
    out.append("const float COVER_SIZE_SHARE[4] = float[4](%s);\n" % ", ".join(fl(x) for x in cc.SIZE_SHARE))
    out.append("const float COVER_BLOOM_STRENGTH[2] = float[2](%s);\n" % ", ".join(fl(x) for x in cc.BLOOM_STRENGTH))
    out.append("const float COVER_ROAD_BANDS[3] = float[3](%s);\n" % ", ".join(fl(x) for x in cc.ROAD_BANDS))
    for name, val in float_consts():
        out.append("const float COVER_%s = %s;\n" % (name, fl(val)))
    out.append("const vec3 COVER_CRACKED_TINT = vec3(%s);\n" % v3(cc.CRACKED_TINT))
    out.append("const vec3 COVER_LUSH_TINT = vec3(%s);\n" % v3(cc.LUSH_TINT))
    ids = [k for ways in land_drawn.CROP_IDS for k in ways]
    out.append("#ifdef LAND_TONE\nconst int COVER_ROW_WAYS = %d;\nconst int COVER_CROP_IDS[%d] = int[%d](%s);\n#endif\n"
               % (land_drawn.ROW_WAYS, len(ids), len(ids), ", ".join(str(k) for k in ids)))
    _offsets, held = held_offsets()
    names = list(tables().keys())
    _all, count = offsets_of(names)
    out.append("#ifndef LAND_NO_TABLES\n#ifdef COVER_TABLES_HELD\nuniform float cover_held_tables[%d];\nfloat cover_table(int row, int at) {\n\treturn cover_held_tables[%s + at];\n}\n" % (held, row_pick(list(HELD))))
    out.append("#elif CURRENT_RENDERER != RENDERER_COMPATIBILITY\nuniform vec4 cover_all_tables[%d];\nfloat cover_table(int row, int at) {\n\tint i = %s + at;\n\treturn cover_all_tables[i >> 2][i & 3];\n}\n#else\n" % ((count + 3) // 4, row_pick(names)))
    out.append("global uniform sampler2D cover_tables;\n")
    out.append("float cover_table(int row, int at) {\n\treturn texelFetch(cover_tables, ivec2(at, row), 0).r;\n}\n#endif\n#endif\n")
    for row, (name, rows) in enumerate(tables().items()):
        out.append("const int COVER_%s_ROW = %d;\nconst int COVER_%s_WIDTH = %d;\n" % (name, row, name, WIDTH[name]))
    out.append('''
int cover_byte(float v) {
	return int(floor(v * 255.0 + 0.5));
}
int cover_kind(float v) {
	return cover_byte(v) & COVER_KIND_MASK;
}
vec2 cover_row_dir(vec4 tx) {
	int step = ((cover_byte(tx.r) >> COVER_ROW_SHIFT) << 3) | (cover_byte(tx.g) >> COVER_ROW_SHIFT);
	float angle = float(step) * 3.14159265 / float(COVER_ROW_STEPS);
	return vec2(cos(angle), sin(angle));
}
ivec3 cover_accent(int v) {
	return ivec3(v & COVER_ACCENT_KIND_MASK, (v >> COVER_ACCENT_SIZE_SHIFT) & COVER_ACCENT_SIZE_MASK, (v & COVER_ACCENT_SEEDED) != 0 ? 1 : 0);
}
ivec2 cover_road(vec4 region) {
	return ivec2((cover_byte(region.a) >> COVER_ROAD_SURFACE_SHIFT) & COVER_ROAD_SURFACE_MASK, (cover_byte(region.r) >> COVER_ROAD_CONDITION_SHIFT) & COVER_ROAD_CONDITION_MASK);
}
''')
    return "".join(out)


def gd_value(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, tuple):
        return "Vector%d(%s)" % (len(value), ", ".join(repr(float(v)) for v in value))
    return repr(float(value))


def gd_dict(table):
    return ", ".join('"%s": %s' % (name, gd_value(value)) for name, value in table.items())


def table_source():
    return ("class_name LandTable\nextends RefCounted\n\n"
            "const FAR_METHOD: String = \"%s\"\nconst NEAR_FADE: float = %s\nconst FAR_FADE: float = %s\nconst BAKE_SET: Dictionary = {%s}\n"
            "const FAR_SET: Dictionary = {%s}\nconst FAR_GLOBALS: Dictionary = {%s}\nconst PLACE_SET: Dictionary = {%s}\n"
            "const PLACE_GLOBALS: Dictionary = {%s}\nconst GROUND_MAPS: Dictionary[String, String] = {%s}\n"
            % (lt.FAR_METHOD, gd_value(lt.NEAR_FADE), gd_value(lt.FAR_FADE), gd_dict(lt.BAKE_SET), gd_dict(lt.FAR_SET), gd_dict(lt.FAR_GLOBALS),
               gd_dict(lt.PLACE_SET), gd_dict(lt.PLACE_GLOBALS),
               ", ".join('"%s": "res://%s"' % (name, path) for name, path in lt.GROUND_MAPS.items())))


def files():
    return ((GD_PATH, godot_source()), (INC_PATH, shader_source()), (TABLE_PATH, table_source()))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args()
    bad = 0
    for path, text in files():
        have = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if args.check:
            if have != text:
                print("differs: %s (tools/gen_cover_codecs.py writes it)" % os.path.relpath(path, ROOT))
                bad = 1
        elif have != text:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text)
            print("wrote %s" % os.path.relpath(path, ROOT))
    return bad


if __name__ == "__main__":
    sys.exit(main())
