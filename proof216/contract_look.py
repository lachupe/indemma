import io, os
import numpy as np
from PIL import Image
import data, glsl, tiles
from data import cc
NAME = "land216.gdshader"
KEEP = [(r"const int P_TONE = 4;", "const int P_TONE = 7;"), (r"const int P_SPOTS = 7;", "const int P_SPOTS = 5;"), (r"const int P_WAYS = 8;", "const int P_WAYS = 6;"),
        (r"place\(layer \+ P_TONE \+ 2, at\)", "place(layer + 4, at)")]
HALF = [(r"int fine_layer = layer \+ 9 \+", "int fine_layer = layer + 7 +")]
NEAR = [(r"place\(fine_layer \+ 4, fine_at\)", "place(layer + 11, edge_at)")]
CURES = {
    "tree shade in wet rooms": [(r"mix\(more, vec3\(1\.0\), max\(face, facts\.r\)\)", "mix(more, vec3(1.0), face)")],
    "wood walks no brighter than today": [(r"float dark = 0\.15 \* wood;", "float dark = 0.15 * wood * max(1.0 - 2.0 * p.r, 0.0);")],
    "whole stones missing": [(r"float gap = smoothstep\(-0\.06, 0\.06, nD\.r \* 0\.65 \+ b\.nC\.b \* 0\.35 - 1\.0 \+ r2\.z\)",
                              "float gap = smoothstep(-0.06, 0.06, mix(nD.r * 0.65 + b.nC.b * 0.35, pic.height, r5.y > 0.0 ? 1.0 - smoothstep(0.05, 0.15, e.pixel) : 0.0) - 1.0 + r2.z)")],
    "ragged last row": [(r"float road_in = \(1\.0 - smoothstep\(1\.0 - soft, 1\.0 \+ soft, ue\)\)",
                         "Ground pic = material(int(r0.x), e.xz, e.dx, e.dy);\nfloat torn = pic.height > 0.51 ? paved * r5.y / half_width * (1.0 - smoothstep(0.05, 0.15, e.pixel)) : 0.0;\nfloat road_in = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, ue + torn))"),
                        (r"(?<=e\.pixel\);\n)\s*Ground pic = material\(int\(r0\.x\), e\.xz, e\.dx, e\.dy\);", "")],
    "border by whole stones": [(r"textureLod\(noise_map, e\.xz / 2\.3 \+ vec2\(0\.71, 0\.13\), 0\.0\)\.g",
                                "material(int(way_row[(size > 0.0 ? here : there) * 6].x), e.xz, e.dx, e.dy).height")],
    "bay warp off the water": [(r"\.rg - vec2\(0\.475, 0\.469\)\) \* 5\.0;", ".rg - vec2(0.475, 0.469)) * 5.0 * (1.0 - place(layer + P_FACTS, units / place_shape.z).r);")],
    "waves on still water": [(r"global uniform float water_detail;", "global uniform float water_detail;\nglobal uniform float land_clock;"),
                             (r"vec3 c = tone \* ratio;", "vec3 c = tone * ratio * (1.0 - facts.r * (0.07 - 0.12 * textureLod(noise_map, e.xz / 23.0 + vec2(0.0, land_clock * 0.01), 0.0).r));")]}
CURED = [pair for pairs in CURES.values() for pair in pairs]
SPOTS_AS_TODAY = [(r"layer \+ P_SPOTS, at, tone, e, told\)", "layer + P_SPOTS, at, tone, Eye(field, e.dx, e.dy, e.pixel), told)")]
TEXT = {"newone": (("WITH_LAND",), KEEP), "newhalf": (("WITH_LAND", "HALF_TONE"), KEEP + HALF), "newnear": (("WITH_LAND", "HALF_TONE"), KEEP + HALF + NEAR)}
TEXT["newloss"], TEXT["newfine"] = TEXT["newhalf"], TEXT["newnear"]
LATE = {}
TEXT["newfree"] = (("WITH_LAND", "HALF_TONE"), KEEP + HALF + NEAR + [(r"vec2 fine = \(bay \+ 0\.5", "vec2 fine = (units + 0.5")])
SAME_PATTERN = [(r"Eye e = Eye\(field,", "Eye e = Eye(world_xz,"), (r"vec2 r = e\.xz / 16\.0 \+", "xz += world_origin * vec2(16.0, -16.0);\nvec2 r = xz / 16.0 +"),
                (r"float show = marked \? 0\.95", "float show = ways_shown * (marked ? 0.95"), (r"max\(0\.88 \* p\.b, 0\.6 \* wood\);", "max(0.88 * p.b, 0.6 * wood));"),
                (r"struct Ground \{", "uniform float ways_shown = 1.0;\nstruct Ground {")]
PLAIN = [(r"ALBEDO = to_output\(look\.colour\);", "ALBEDO = to_output(color);")]
ROOM = "max(max(place(layer + P_FACTS, at + vec2(4.0, 0.0) / place_shape.z).r, place(layer + P_FACTS, at - vec2(4.0, 0.0) / place_shape.z).r), max(place(layer + P_FACTS, at + vec2(0.0, 4.0) / place_shape.z).r, place(layer + P_FACTS, at - vec2(0.0, 4.0) / place_shape.z).r))"
UNWARPED = (r"vec2 fine = \(bay \+ 0\.5", "vec2 fine = (units + 0.5")
SHORE = (r"\* \(1\.0 - facts\.r\);", "* (1.0 - smoothstep(0.0, 0.3, facts.r));")
IN_ROOM = [(r"float shown = ", "float room = max(facts.r, " + ROOM + ");\n\tfloat shown = "), (r"\* \(1\.0 - facts\.r\);", "* (1.0 - smoothstep(0.0, 0.3, room));"),
           (r"mix\(more, vec3\(1\.0\), face\)", "mix(more, vec3(1.0), max(face, smoothstep(0.0, 0.3, room)))")]
WARP_PARTLY = (r"\(1\.0 - place\(layer \+ P_FACTS, units / place_shape\.z\)\.r\);", "(1.0 - smoothstep(0.0, 0.3, place(layer + P_FACTS, units / place_shape.z).r));")
TONE_ONLY = (r"vec3 c = tone \* ratio \* \(1\.0 - facts\.r \* \(0\.07 - 0\.12 \* textureLod\(noise_map, e\.xz / 23\.0 \+ vec2\(0\.0, land_clock \* 0\.01\), 0\.0\)\.r\)\);", "vec3 c = tone;")
for name, late in (("newvA", [UNWARPED, TONE_ONLY]), ("newvB", [SHORE]), ("newvC", IN_ROOM), ("newvD", IN_ROOM + [WARP_PARTLY])):
    TEXT[name] = TEXT["newnear"]
    LATE[name] = late
LAYERS = {"newone": 9, "newhalf": 15, "newloss": 15, "newnear": 12, "newfine": 12, "newfree": 12, "newvA": 12, "newvB": 12, "newvC": 12, "newvD": 12}
WAY = np.array([0.35, 0.8, 0.5])
LIGHT = dict(lit_share=1.0, lit_split=1.0, lit_ambient=data.linear([0.60, 0.64, 0.70]) * 0.62, lit_sun=data.linear([0.99, 0.95, 0.85]) * 0.74, lit_sun_way=WAY / np.linalg.norm(WAY))
TILE, APRON, SIDE = 256, 4, 264
ONLY_LOSS = {"1", "3", "6", "7"}
CROP_FIRST, CROP_ROW, BED = 28, 1135, 14
box = lambda a, n: a.reshape(a.shape[0] // n, n, a.shape[1] // n, n, -1).mean((1, 3))
byte = lambda a: np.clip(np.floor(np.asarray(a) * 255 + 0.5), 0, 255).astype(np.uint8)
light = lambda a: np.where(a <= 0.04045, a / 12.92, ((np.maximum(a, 0.0) + 0.055) / 1.055) ** 2.4).astype(np.float32)
shown = lambda a: tiles.encoded(np.asarray(a, float))
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def webp(a, quality=90):
    held = io.BytesIO()
    Image.fromarray(a).save(held, "WEBP", quality=quality, method=6)
    return np.asarray(Image.open(io.BytesIO(held.getvalue())).convert("RGB")), len(held.getvalue())


def lossless(a):
    held = io.BytesIO()
    Image.fromarray(a).save(held, "WEBP", lossless=True)
    return len(held.getvalue())


class Materials:
    def __init__(self, g, w, unit, told):
        keep, tiles.SIZE = tiles.SIZE, 512
        made, stones = tiles.Tiles(g, w, unit), tiles.Stones(g, w, True)
        tiles.SIZE = keep
        flat, colour = told["flat"], told["cover_colour"]
        look, slope = list(made.look[:28]), list(made.slope[:28])
        period = 5.5 * 3.2
        high = lambda a: float(a[..., 3].mean() / 255)
        rows = [(k, 1 / period, 2.0, high(look[k])) for k in range(28)]
        mean = [(*colour(k), 0.0) for k in range(28)]
        crops = flat[CROP_ROW:CROP_ROW + 50].reshape(5, 10)
        for k, name in enumerate(cc.CROP_KINDS):
            spacing, share, layer = crops[k][0], crops[k][1], int(crops[k][2])
            if share <= 0:
                rows.append((BED, 1 / period, 2.0, high(look[BED])))
                mean.append((*colour(BED), 0.0))
                continue
            count = int(round(period / spacing))
            base = flat[10 * cc.B[name] + 2:10 * cc.B[name] + 5]
            v = (np.arange(512) + 0.5) / 512 * count
            wide = count / 512
            pulse = lambda x: np.floor(x) * share + np.minimum(x - np.floor(x), share)
            ridge = np.clip((pulse(v + wide / 2) - pulse(v - wide / 2)) / wide, 0, 1)[:, None, None]
            bed, row = colour(BED) * base * look[BED][..., :3] / 127.5, colour(layer) * crops[k][3:6] * look[layer][..., :3] / 127.5
            whole = bed * (1 - ridge) + row * ridge
            middle = whole.mean((0, 1))
            height = look[BED][..., 3:] * (1 - ridge) + look[layer][..., 3:] * ridge
            rows.append((len(look), 1 / (count * spacing), 2.0, float(height.mean() / 255)))
            mean.append((*middle, 1.0))
            print("crop", name, "rows", count, "period", round(count * spacing, 2), "colour", middle.round(3), "row over bed", (row.mean((0, 1)) / bed.mean((0, 1))).round(3), flush=True)
            slope.append((slope[BED] * (1 - ridge) + slope[layer] * ridge).round().astype(np.uint8))
            look.append(np.dstack([np.clip(whole / middle * 127.5, 0, 255), height]).round().astype(np.uint8))
        self.rock = len(rows)
        at = made.names.index("rock face")
        rows.append((len(look), 1 / 13.0, 2.0, high(made.look[at])))
        look.append(made.look[at])
        slope.append(made.slope[at])
        for layer, long in ((cc.L["packed_earth"], 14.3), (cc.L["mud"], 14.3), (cc.L["sand"], 16.5)):
            rows.append((layer, 1 / long, 2.0, high(look[layer])))
        way = {"unknown": 34, "dirt": 34, "grassy": 34, "rutted": 34, "mud": 35, "sand": 36, "white_stone": 37}
        white = made.way[cc.ROAD_SURFACES.index("white_stone")]
        a = made.look[white].astype(float)
        a[..., :3] *= (1 + (0.6 + 0.48 * a[..., 3:] / 255 - 1) * 0.45)
        rows.append((len(look), made.rows[white][1], 2.0, high(a)))
        look.append(np.clip(a, 0, 255).round().astype(np.uint8))
        slope.append(made.slope[white])
        chains, first = {}, len(rows)
        noise = w.noise[..., 0]
        for (kind, wear), n in stones.kind.items():
            levels = [b.astype(float) for b in stones.chain[n]]
            if kind in ("street_flags", "setts", "flags"):
                turns = max(1, int(round(stones.period[n] / 9.0)))
                at = lambda seed: ((np.arange(512) + 0.5) / 512 * turns + seed) * 256 - 0.5
                x, y = at(0.29), at(0.61)
                x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
                fx, fy = (x - x0)[None, :], (y - y0)[:, None]
                read = lambda j, i: noise[(y0 + j) % 256][:, (x0 + i) % 256]
                mottle = (read(0, 0) * (1 - fx) + read(0, 1) * fx) * (1 - fy) + (read(1, 0) * (1 - fx) + read(1, 1) * fx) * fy
                mottle = 0.9 + mottle[..., None] * 0.2
                for b in levels:
                    k = 512 // b.shape[0]
                    if kind == "flags":
                        b[..., :3] = 127.5 + (b[..., :3] - 127.5) * 0.55
                    b[..., :3] *= box(mottle, k)
            levels = [np.clip(b, 0, 255).round().astype(np.uint8) for b in levels]
            chains[len(look)] = (levels, stones.lean[n])
            rows.append((len(look), 1 / stones.period[n], 2.0, 0.0))
            look.append(levels[0])
            slope.append(stones.lean[n][0])
        look, slope = np.stack(look), np.stack(slope)
        self.look, self.slope = g.tex(look, aniso=4), g.tex(slope, aniso=4)
        for layer, (levels, leans) in chains.items():
            for k in range(1, len(levels)):
                g.level(self.look, k, layer, levels[k])
                g.level(self.slope, k, layer, leans[k])
        self.rows, self.mean = np.zeros((64, 4)), np.zeros((64, 4))
        self.rows[:len(rows)], self.mean[:len(mean)] = rows, mean
        self.ways = {}
        for s, surface in enumerate(cc.ROAD_SURFACES):
            for c, condition in enumerate(cc.ROAD_CONDITIONS):
                kind = tiles.STONE_OF.get(surface)
                self.ways[s, c] = first + stones.kind[kind, "worn" if condition in ("kept", "worn") else "ruined"] if kind else way[surface]
        print("contract materials:", len(look), "layers of 512,", len(rows), "rows", flush=True)


def way_rows(m, told):
    flat = told["flat"]
    road, wear = flat[527:527 + 15 * 13].reshape(15, 13), flat[722:722 + 16].reshape(4, 4)
    fixed = {"flagstones": (0.1769, 0.1660, 0.1407), "setts": (0.1726, 0.1619, 0.1369), "dwarven_tiles": (0.3250, 0.3132, 0.2903)}
    size = {"paved": 0.27, "cobbles": 0.27, "flagstones": 0.267, "broken": 0.267, "dwarven_tiles": 0.46, "setts": 0.2, "gravel": 0.085, "stony": 0.42}
    wets = {"mud": (0.45, 0.6, 0.55), "rutted": (0.0, 0.35, 0.3), "broken": (0.08, 0.0, 0.15)}
    out = np.zeros((15, 4, 6, 4))
    for s, name in enumerate(cc.ROAD_SURFACES):
        r = road[s]
        base = np.array(told["base_row"](int(r[0]), r[1:4]))
        if name in fixed:
            base = np.array([*fixed[name], np.array(fixed[name]) @ tiles.LUMA])
        paved = r[12] > 0.5
        stones = paved or name in ("gravel", "stony")
        lo, hi = (0.0, 1e4) if name in fixed else (0.74, 0.88) if stones else (0.9, 1.12)
        for c, condition in enumerate(cc.ROAD_CONDITIONS):
            q = wear[c]
            kerb = 0.0
            if paved and not (name == "broken" and c > 1):
                kerb = 0.5 if name == "broken" else (1.0, 0.92, 0.6, 0.5)[c]
            wet = np.array(wets.get(name, (0.0, 0.0, 0.0)))
            if condition == "ruined" and name != "sand":
                wet = wet + (0.12, 0.15, 0.15)
            elif condition == "kept":
                wet = wet * 0.5
            wet[0] = min(wet[0], 0.5)
            out[s, c] = [(m.ways[s, c], r[4], r[5] * q[1], r[9]), (*(base[:3] / base[3]), base[3]), (lo, hi, r[11] + q[3] * (1.0 if paved else 0.4), 0.0 if name == "broken" else r[6]),
                         (r[10], q[2], 0.0 if r[10] > 0 else q[0] * (0.3 if paved else 1.0), kerb), (*wet, 0.0),
                         (float(paved), size.get(name, 0.0), float(name == "white_stone"), float(name == "grassy"))]
    return out.reshape(360, 4)


def spot_rows(told):
    accents = told["flat"][352:352 + 175].reshape(25, 7)
    out = np.zeros((25, 3, 4))
    for k in range(1, 25):
        layer, tint, strength, scale = int(accents[k][0]), accents[k][1:4], accents[k][4], accents[k][5]
        stone = (0, 0, 0, 0)
        if k in (1, 3):
            stone = (0, 0, 0, -1)
        elif layer >= 0:
            c = told["cover_colour"](layer)
            stone = (*c, c @ tiles.LUMA)
        out[k] = [(scale * 2.2, scale * 0.8, k * 0.137, k * 0.291), (*tint, min(strength * 1.5, 0.6)), stone]
    return out.reshape(75, 4)


def twelve(weight, edge):
    forced = [k for k in np.argsort(-weight) if edge[k] > 0.01]
    if len(forced) > 12:
        print("MORE THAN 12 FORCED", forced, flush=True)
    rest = [k for k in np.argsort(-weight) if weight[k] > 0 and k not in forced]
    kept = (forced + rest)[:12]
    return sorted(kept, key=lambda k: -weight[k])


class Contract:
    def __init__(self, g, w, painter, variants, told):
        self.g, self.w, self.painter, self.told = g, w, painter, told
        self.variants = variants
        units = {0.5 if v != "newone" else 1 for v in variants}
        self.materials = {u: Materials(g, w, u, told) for u in units}
        self.programs = {}
        for v in variants:
            defs, pairs = TEXT[v]
            key = (defs, len(pairs), tuple(LATE.get(v, ())))
            if key not in self.programs:
                self.programs[key] = glsl.program(g, NAME, pairs + CURED + LATE.get(v, []) + SPOTS_AS_TODAY + SAME_PATTERN + PLAIN, defs, base="contract")
            self.programs[v] = self.programs[key]
        defs, pairs = TEXT["newhalf"]
        self.lit = glsl.program(g, NAME, pairs + CURED + SPOTS_AS_TODAY + SAME_PATTERN, defs, base="contract")
        cell = lambda k: np.frombuffer(bytes(w.li[k]), np.uint8).reshape(data.HT, data.WD, -1)
        ground = np.dstack([w.country, w.owned * 255, w.country * 0, w.country * 0]).astype(np.uint8)
        self.fields = g.tex(np.ascontiguousarray(np.stack([data.far("grounds"), data.far("cover_base"), data.far("cover_region"), ground, cell("rock")]).astype(np.uint8)), wrap="edge", mips=False)
        over = lambda row: (*(np.array(row[:3]) / row[3]), row[3])
        fixed = told["fixed"]
        self.fixed = dict(room_fields=self.fields, earth_base=over(fixed["earth_base"]), leaf_base=fixed["leaf_base"], mud_base=fixed["mud_base"], sand_base=over(fixed["sand_base"]),
                          kerb_base=[over(r) for r in fixed["kerb_base"]], spot_row=spot_rows(told), crowns_mean=told["crowns"][0], hollow_mean=told["hollow"], water_detail=1.0)
        self.rows = {u: dict(floor_look=m.look, floor_slope=m.slope, land_tile=m.rows, land_mean=m.mean, rock_tile=m.rock, way_row=way_rows(m, told)) for u, m in self.materials.items()}

    def shot(self, here, k, rect, size, **more):
        return glsl.draw(self.g, self.painter, dict(here, bake_pass=k, land_tone=1.0, tone_clean=1.0, **more), rect, size, part=256)[0]

    def shares(self, here, rect, size, per, words):
        shot = lambda k: self.shot(here, k, rect, size)
        top0, top1, ratio, _ = words(shot(3), shot(4))
        n = size // per
        cells = (np.arange(size) // per)[:, None] * n + (np.arange(size) // per)[None, :]
        many = np.zeros(n * n * 33)
        for top, weight in ((np.where(top0 < 28, top0, 1), ratio), (np.where(top1 < 28, top1, 1), np.where(top1 < 28, 1 - ratio, 0.0))):
            many += np.bincount((cells * 33 + top).ravel(), weight.ravel(), n * n * 33)
        many = (many / per ** 2).reshape(n, n, 33)
        a, b = shot(30)[..., :3], shot(31)[..., :3]
        crop = box(np.dstack([a, b[..., :2]]), per)
        rows = self.told["flat"][CROP_ROW:CROP_ROW + 50].reshape(5, 10)
        for k in range(5):
            if rows[k][1] <= 0 or crop[..., k].max() <= 0.004:
                continue
            of = [BED, int(rows[k][2]), int(rows[k][6])]
            have = many[..., of].sum(-1)
            moved = np.minimum(crop[..., k], have)
            many[..., of] *= (1 - moved / np.maximum(have, 1e-6))[..., None]
            many[..., CROP_FIRST + k] = moved
        return many, box(b[..., 2:], per)[..., 0]

    def spots(self, here, rect, size, per):
        kinds = list(range(1, 25))
        put = lambda k: self.shot(here, k, rect, size, told_kinds=kinds, crowns_flat=self.told["crowns"][1], hollow_flat=self.told["hollow"])[..., :3]
        return box(np.dstack([np.zeros((size, size))] + [put(20 + k) for k in range(8)]), per)

    def tone(self, here, p0, sharp, per):
        a = self.shot(here, 0, p0, sharp, accents_off=1.0, crowns_flat=self.told["crowns"][1], hollow_flat=self.told["hollow"])[..., :3]
        return byte(shown(box(light(np.clip(a, 0, 1)), per)))

    def place(self, name, cx, cy, here, p0, given, report, out):
        g, w = self.g, self.w
        span = int(p0[2])
        fine, sharp = span * 4, span * 16
        east, south = 16 * cx + int(p0[0]), -16 * cy + int(p0[1])
        tone = {}
        for u in (0.5, 1):
            tone["near", u] = self.tone(here, p0, sharp, int(16 * u))
            tone["far", u] = self.tone(here, p0, fine, int(4 * u))
        near = lambda k: self.shot(here, k, p0, sharp)[..., :3]
        whose, sheer = light(np.clip(near(15), 0, 1)), near(16)
        weight, wall = box(sheer[..., :1], 16), box(whose * sheer[..., :1], 16)
        own = box(sheer[..., 1:2], 32)
        spread = lambda a: sum(np.roll(a, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1))
        for _ in range(6):
            few = weight < 0.05
            wall, weight = np.where(few, spread(wall), wall), np.where(few, spread(weight), weight)
        cliff = byte(np.where(weight > 1e-3, shown(wall / np.maximum(weight, 1e-3)), tone["near", 1] / 255.0))
        del whose, sheer
        at5, at6, at7 = near(5), near(6), near(7)
        water, wet_pool = near(1)[..., 2:], glsl.draw(g, self.painter, dict(here, bake_pass=1, land_tone=0.0), p0, fine, part=256)[0][..., 2:3]
        any_water = near(2)[..., 2:]
        facts = byte(np.dstack([np.maximum(box(water, 16), box(wet_pool, 4)), box(any_water, 16), np.maximum(box(at5[..., 1:2], 16), 0.65 * box(near(32)[..., :1], 16)), box(at6[..., :1], 16)]))
        many, surf = self.shares(here, p0, sharp, 16, given["words"])
        spots = self.spots(here, p0, fine, 8)
        reach = np.dstack([box((given["reach_close"] * given["state"][..., 0])[..., None], 8), box((given["reach"] * given["state"][..., 0])[..., None], 8), box(given["state"][..., 1:2], 8), box(surf[..., None], 2)])
        marks_a = np.dstack([box(at5[..., :1], 32), box(at5[..., 2:], 32), box(given["dip"][..., None], 8), box(given["crown"][..., None], 8)])
        marks_b = np.dstack([box(at6[..., 1:2], 32), own, box(at6[..., 2:], 32), box(at7[..., 1:2], 32)])
        first = (776 + int(p0[0])) // 2
        cut = np.s_[first:first + span // 2, first:first + span // 2]
        paint, ways = w.paint_here[0][cut], w.paint_here[1][cut]
        kind_of = paint[..., 2] / 255.0
        stony = box(many[..., [7, 11, 12, 13]].sum(-1)[..., None], 2)[..., 0]
        wider = 1 + 0.2 * step(0.3, 0.7, stony) * (1 - step(0.55, 0.7, kind_of))
        way_a = np.dstack([np.round(np.where(kind_of >= 0.45, wider, paint[..., 0] / 255.0) * 127.5).astype(np.uint8), paint[..., 1:]])
        way_b = ways.copy()
        tx, ts = [np.arange(int(np.floor(a / TILE)), int(np.floor((a + span - 1) / TILE)) + 1) for a in (east, south)]
        across = max(len(tx), len(ts))
        rect = (256.0 * tx[0] - 8 - 16 * cx, 256.0 * ts[0] - 8 + 16 * cy, 256.0 * across + 16)
        coarse, _ = self.shares(here, rect, int(rect[2] * 2), 2, given["words"])
        coarse_spots = self.spots(here, rect, int(rect[2] * 2), 4)
        ring = (int(np.floor(cx * 16 / TILE)) - 1, int(np.floor(-cy * 16 / TILE)) - 1)
        palettes, spot_sets, slots, lost = np.full((9, 12), 1), np.zeros((9, 12), int), {}, {}
        for j, s in enumerate(ts):
            for i, x in enumerate(tx):
                slot = (s % 3) * 3 + x % 3
                whole = coarse[256 * j:256 * j + 272, 256 * i:256 * i + 272]
                rim = np.ones(whole.shape[:2], bool)
                rim[16:-16, 16:-16] = False
                kept = twelve(whole[8:-8, 8:-8].mean((0, 1)), whole[rim].mean(0))
                palettes[slot, :len(kept)] = kept
                some = coarse_spots[128 * j:128 * j + 136, 128 * i:128 * i + 136]
                rim = np.ones(some.shape[:2], bool)
                rim[8:-8, 8:-8] = False
                held = twelve(some[4:-4, 4:-4].mean((0, 1)), some[rim].mean(0))
                spot_sets[slot, :len(held)] = held
                slots[slot] = (int(x), int(s), len(kept), len(held))
                lost["%d,%d" % (x, s)] = (round(float(1 - whole[..., kept].sum() / whole.sum()), 5), round(float(1 - some[..., held].sum() / max(some.sum(), 1e-6)), 5))
        report["contract tiles"] = {str(k): v for k, v in slots.items()}
        report["contract left out, grounds and spots"] = lost
        report["surf"] = round(float(surf.max()), 3)
        size = {}
        for key, a in tone.items():
            size["%s %g" % key] = dict(q90=webp(a)[1], q96=webp(a, 96)[1], lossless=lossless(a), units2=span * span)
        size["cliff"] = dict(q90=webp(cliff)[1], lossless=lossless(cliff), units2=span * span)
        only = np.where(weight > 1e-3, cliff, np.round(cliff.reshape(-1, 3).mean(0)).astype(np.uint8))
        size["cliff, flat elsewhere"] = dict(q90=webp(only)[1], q96=webp(only, 96)[1], lossless=lossless(only), units2=span * span, share=round(float((weight > 1e-3).mean()), 3))
        report["tone bytes"] = size
        np.savez_compressed(os.path.join(out, name + "_tones.npz"), near=tone["near", 0.5], far=tone["far", 0.5], near1=tone["near", 1], far1=tone["far", 1], cliff=cliff, facts=facts)

        def part(a, unit, x, s, texels, apron, left=0, top=0):
            col = np.clip(((256 * x + left - east) / unit + np.arange(texels) - apron).astype(int), 0, a.shape[1] - 1)
            row = np.clip(((256 * s + top - south) / unit + np.arange(texels) - apron).astype(int), 0, a.shape[0] - 1)
            return a[row][:, col]
        done = {}
        for v in self.variants:
            if v == "newloss" and name not in ONLY_LOSS:
                continue
            deep = LAYERS[v]
            stack = np.zeros((9 * deep, SIDE, SIDE, 4), np.uint8)
            held = 0
            for slot, (x, s, _, _) in slots.items():
                held |= 1 << slot
                one = stack[slot * deep:slot * deep + deep]
                pick = part(many, 1, x, s, SIDE, 4)[..., palettes[slot]] * (np.arange(12) < slots[slot][2])
                pick = byte(pick / np.maximum(pick.sum(-1, keepdims=True), 1e-6))
                one[:3] = pick.reshape(SIDE, SIDE, 3, 4).transpose(2, 0, 1, 3)
                one[3] = part(facts, 1, x, s, SIDE, 4)
                one[4, ..., :3], one[4, ..., 3] = part(cliff, 1, x, s, SIDE, 4), 255
                two = lambda a: part(a, 2, x, s, 132, 2)
                dots = byte(two(spots)[..., spot_sets[slot]] * (np.arange(12) < slots[slot][3]))
                for layer, quarters in ((5, [dots[..., :4], dots[..., 4:8], dots[..., 8:], byte(two(reach))]), (6, [two(way_a), two(way_b), byte(two(marks_a)), byte(two(marks_b))])):
                    for q, a in enumerate(quarters):
                        one[layer, 132 * (q >> 1):132 * (q >> 1) + 132, 132 * (q & 1):132 * (q & 1) + 132] = a
                at = 7
                for which in ("near", "far"):
                    half = v in ("newhalf", "newloss") or (v in ("newnear", "newfine", "newfree", "newvA", "newvB", "newvC", "newvD") and which == "near")
                    if half:
                        row = np.concatenate([part(tone[which, 0.5], 0.5, x, s, 264, 4, 128 * (q & 1), 128 * (q >> 1)) for q in range(4)], 1)
                    else:
                        row = part(tone[which, 1], 1, x, s, SIDE, 4)
                    if v != "newloss":
                        row = webp(row, 96 if v == "newfine" else 90)[0]
                    for q in range(row.shape[1] // 264):
                        one[at, ..., :3], one[at, ..., 3] = row[:, 264 * q:264 * q + 264], 255
                        at += 1
            unit = 1 if v == "newone" else 0.5
            done[v] = dict(here, **self.fixed, **self.rows[unit], land_place=g.tex(stack, wrap="edge", mips=False), place_first=ring, place_held=held, place_shape=(256, 4, 264, deep),
                           place_palette=palettes.reshape(27, 4), place_spots=spot_sets.reshape(27, 4), kind=v)
        return done

    def draw(self, vals, rect, n, eye, far_off, way=True, lit=False):
        p = self.lit if lit else self.programs[vals["kind"]]
        vals = dict(vals, **far_off, split_on=1, ring0_step=0.5, orthographic=0, ways_shown=float(way), **(LIGHT if lit else {}))
        return glsl.draw(self.g, p, vals, rect, n, eye=eye)[0]
