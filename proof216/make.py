import json, os, sys, time
import numpy as np
from PIL import Image
from gl import GL
import contract_look, data, glsl, tiles
from data import cc
from places import PLACES
where, out, names = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
SIDE = float(os.environ.get("PROOF_SIDE", 96))
SCALES = [float(x) for x in os.environ.get("PROOF_SCALES", "0.03125,0.09375,0.25").split(",")]
ALL = os.environ.get("PROOF_VARIANTS", "spec2,near2,near1,live2,live1").split(",")
VARIANTS = [v for v in ALL if not v.startswith("new")]
NEW = [v for v in ALL if v.startswith("new")]
NEAR_TEXEL = float(os.environ.get("PROOF_TONE", 0.0625))
os.makedirs(out, exist_ok=True)
g = GL(where)
print(g.name, flush=True)
w = data.World(g)
S = "src/shared/world/shaders/"
PAINTER, DISPLAY = S + "world_terrain_bake.gdshader", "src/runtime/world/shaders/world_terrain_sampled.gdshader"
TOLD = """	vec3 told = bake_pass == 5 ? vec3(gp.light, snowy, max(cover.litter, wood_blend)) : bake_pass == 6 ? vec3(mountain_says.x, mountain, max(cover.sandy, shore_share))
		: bake_pass == 7 ? vec3(under_water ? 1.0 : 0.0, max(cover.muddy, marsh_share), wood_blend) : bake_pass == 8 ? vec3(smoothstep(0.25, 0.6, kind.g) * (1.0 - cover.hold), shore_sand * (1.0 - sea), mp.scree * (1.0 - rocky))
		: vec3(road_pool, sea, river);
	if ((bake_pass >= 20 && bake_pass < 28)) {
		told = vec3(0.0);
		for (int k_acc = 0; k_acc < 4; k_acc++) {
			for (int j_acc = 0; j_acc < 3; j_acc++) {
				told[j_acc] += cover.accents[k_acc] > 0 && cover.accents[k_acc] == told_kinds[j_acc + (bake_pass - 20) * 3] ? cover.shares[k_acc] : 0.0;
			}
		}
	}
	if (bake_pass == 13) {
		told = vec3(1.0 - cover.fade, cover.bloom, 0.0);
	}
	if (bake_pass == 17) {
		told = vec3(cover.accents.w) / 32.0;
	}
	if (bake_pass == 18) {
		int kind_size = road_stones_kind(cal_way.x, cal_way.y);
		told = vec3(kind_size == ROAD_STONES_NONE ? 0.0 : road_stone_scale(kind_size));
	}
	if (bake_pass == 15) {
		told = mix(crag, mountain_snow_colour(world_xz, normal, mp), mountain_snow);
	}
	if (bake_pass == 16) {
		told = vec3(sheer, paint_owned(paint_cell(world_xz), world_xz), 0.0);
	}
	if (bake_pass == 14) {
		told = vec3(cover.accents.xyz) / 32.0;
	}
	if (bake_pass == 10) {
		int kind_cal = road_stones_kind(cal_way.x, cal_way.y);
		vec2 s_cal;
		vec4 pic_cal = gs_road(gp, world_xz, kind_cal != ROAD_STONES_NONE ? ROAD_STONES_GRAIN_LAYER : int(road_row(cal_way.x, 0)),
			kind_cal != ROAD_STONES_NONE ? ROAD_STONES_GRAIN_SCALE : road_row(cal_way.x, 7), road_row(cal_way.x, 12) > 0.5, s_cal);
		vec4 look_cal = road_stones(world_xz, kind_cal, cal_way.x, cal_way.y, 0.03125 * 1.4142, s_cal);
		told = 0.25 * (kind_cal != ROAD_STONES_NONE ? mix(vec3(1.0), pic_cal.rgb, ROAD_STONES_GRAIN) * look_cal.rgb
			: pic_cal.rgb * (road_row(cal_way.x, 12) > 0.5 ? mix(1.0, mix(0.6, 1.08, pic_cal.a), 0.45 + 0.5 * road_land.near) : 1.0));
		if (cal_way.x == COVER_ROAD_FLAGSTONES || cal_way.x == COVER_ROAD_SETTS) { told = 0.25 * look_cal.rgb; }
		if (cal_way.x == COVER_ROAD_DWARVEN_TILES) { told = 0.25 * mix(vec3(1.0), look_cal.rgb, 0.55); }
	}
	if (bake_pass == 30) { told = vec3(crop_told[0], crop_told[1], crop_told[2]); }
	if (bake_pass == 31) { told = vec3(crop_told[3], crop_told[4], surf_told); }
	if (bake_pass == 32) { told = vec3(face_more.x / max(dot(face_kind, vec4(1.0)) + face_more.x, 1.0)); }
	if (bake_pass > 4) { ALBEDO = to_output(told); ALPHA = 1.0; }
"""
painter = glsl.program(g, PAINTER, [
    (r"uniform int bake_pass = 0;", "uniform int bake_pass = 0;\nuniform float land_tone = 0.0;\nuniform float tone_clean = 0.0;\nuniform ivec2 cal_way = ivec2(0);\nuniform int told_kinds[24];"),
    (r"(float mask = smoothstep\(cut - COVER_MASK_EDGE, cut \+ COVER_MASK_EDGE, n\));", "float mask = smoothstep(cut - COVER_MASK_EDGE, cut + COVER_MASK_EDGE, n) * (1.0 - accents_off);"),
    (r"(vec3 cover_accents\(vec3 c, CoverMix m, vec2 xz\) \{)", "uniform float crowns_flat = 0.0;\nuniform float hollow_flat = -1.0;\nuniform float accents_off = 0.0;\nuniform float accents_probe = 0.0;\nvec3 cover_accents(vec3 c, CoverMix m, vec2 xz) {\n\tif (accents_probe > 0.5) { return c * 0.5; }"),
    (r"float crowns = texture\(noise_map, world_xz / 11\.0\)\.g;", "float crowns = crowns_flat > 0.0 ? crowns_flat : texture(noise_map, world_xz / 11.0).g;"),
    (r"float hollow = smoothstep\(0\.38, 0\.78, near\.g \* 0\.65 \+ far\.b \* 0\.35\);", "float hollow = hollow_flat >= 0.0 ? hollow_flat : smoothstep(0.38, 0.78, near.g * 0.65 + far.b * 0.35);"),
    (r"show \*= mix\(1\.0, 0\.8, rockish\);", "show *= mix(1.0, 0.8, rockish) * (1.0 - land_tone);"),
    (r"CoverMix cover_read\(vec2 xz\) \{", "float crop_told[5];\nfloat surf_told = 0.0;\nCoverMix cover_read(vec2 xz) {\n\tcrop_told = float[5](0.0, 0.0, 0.0, 0.0, 0.0);"),
    (r"float ridge = cover_ridge\(kind, rows, xz, px\);", "if (kind >= COVER_CROP_FIRST && kind <= COVER_CROP_LAST) { crop_told[kind - COVER_CROP_FIRST] += w; }\n\t\t\tfloat ridge = cover_ridge(kind, rows, xz, px);"),
    (r"color = mix\(color, SEA_CAP, sea_surf\(world_xz, 1\.0 - sea_kind, land_clock, mix\(SEA_CALM, SEA_STRONG, ocean\)\) \* surf_near\);",
     "float surf_all = sea_surf(world_xz, 1.0 - sea_kind, land_clock, mix(SEA_CALM, SEA_STRONG, ocean)) * surf_near;\n\t\tsurf_told = surf_all * ocean;\n\t\tcolor = mix(color, SEA_CAP, surf_told * (1.0 - tone_clean) + surf_all - surf_told);"),
    (r"color = mix\(color, laid\.rgb, laid\.a \* 0\.95 \* road_share\);", "color = mix(color, laid.rgb, laid.a * 0.95 * road_share * (1.0 - tone_clean));"),
    (r"(?<=\n)\s*ALPHA = bake_pass == 0 \?[^;]*;", "ALPHA = 1.0;\n" + TOLD)])
display = glsl.program(g, DISPLAY, [(r"ALBEDO = to_output\(look\.colour\);", "ALBEDO = to_output(color);")])
display_lit = glsl.program(g, DISPLAY)
fresh = glsl.program(g, "land_proof.gdshader")
plain = {}
for n in (PAINTER, DISPLAY, "land_proof.gdshader"):
    plain.update(data.colours(glsl.flat(n)))
w.vals = dict(plain, **dict(w.vals, accents_off=0.0, accents_probe=0.0, crowns_flat=0.0, hollow_flat=-1.0, land_tone=0.0, tone_clean=0.0))
made = {}
for v in VARIANTS:
    key = "land" if v.startswith("land") else 1
    if key not in made:
        made[key] = tiles.Kept(g) if key == "land" else tiles.Tiles(g, w, key)
flat = np.array(w.vals["cover_all_tables"])
ACC = 352
STONES = tiles.Stones(g, w)
made = {k: STONES.into(g, m) for k, m in made.items()}
R = flat[527:527 + 15 * 13].reshape(15, 13)
pad = lambda rows, n: np.array(list(rows) + [(0, 1, 2, 0)] * (n - len(rows)), float)


def base_row(layer, tint=(1, 1, 1), gain=1.0):
    c = tiles.layer_base(layer)
    return (*(c * np.array(tint)), c @ tiles.LUMA)


def in_light(row, ref, lo, hi):
    return np.array(row[:3]) * np.clip(row[3], lo * ref, hi * ref) / row[3]


pal = {k: data.linear(0) + 0 for k in ()}
enc = lambda c: np.where(np.asarray(c) <= 0.0031308, np.asarray(c) * 12.92, 1.055 * np.maximum(np.asarray(c), 1e-9) ** (1 / 2.4) - 0.055)
grass, meadow = enc(w.palette["grass_color"]), enc(w.palette["meadow_color"])


def cover_colour(layer):
    if layer == 0:
        return grass * [1.04, 1.0, 0.88]
    if layer == 1:
        return grass
    if layer == 2:
        return meadow * [0.9, 0.97, 0.9]
    c = tiles.layer_base(layer)
    ref = grass @ tiles.LUMA
    return c * np.clip(c @ tiles.LUMA, tiles.TABLE[layer][4] * ref, tiles.TABLE[layer][5] * ref) / (c @ tiles.LUMA)


crops = flat[1135:1135 + 50].reshape(5, 10)
way_rows = [base_row(int(R[s][0]), R[s][1:4]) for s in range(15)]
for s, name in enumerate(cc.ROAD_SURFACES):
    if name in ("flagstones", "setts", "dwarven_tiles"):
        c = {"flagstones": (0.455, 0.442, 0.41), "setts": (0.45, 0.437, 0.405), "dwarven_tiles": (0.60, 0.59, 0.57)}[name]
        print("absolute street colour", name, np.power(c, 2.2).round(3))
FIXED = dict(way_base=pad(way_rows, 16), earth_base=base_row(cc.L["packed_earth"]), kerb_base=[base_row(cc.L["granite"]), base_row(cc.L["elven_paving"])],
             leaf_base=(*cover_colour(cc.L["leaf_drift"]), 1), mud_base=(*cover_colour(cc.L["mud"]), 1), sand_base=base_row(cc.L["sand"]),
             crop_row=[(c[0], c[1], c[2], 0) for c in crops], crop_dye=[(*c[3:6], c[2]) for c in crops] + [(*c[7:10], c[6]) for c in crops], land_mean=pad([(*cover_colour(k), 1) for k in range(28)], 64))
far_off = dict(far_levels=g.tex(np.zeros((9, 4, 4, 4), np.uint8), mips=False), far_tiles=(0, 0, 0), far_held=(0, 0, 0), far_first=[(0, 0)] * 3, far_shape=[(2, 256, 4, 0)] * 3)
png = lambda name, a: Image.fromarray(np.clip(np.round(a[..., :3] * 255), 0, 255).astype(np.uint8)).save(os.path.join(out, name + ".png"))
box = lambda a, n: a.reshape(a.shape[0] // n, n, a.shape[1] // n, n, -1).mean((1, 3))


def words(ground, road):
    whole = lambda a: sum((np.clip(np.round(a[..., i] * 255).astype(int) - 128, 0, 127)) << (7 * i) for i in range(3))
    a, b = whole(ground), whole(road)
    top0, top1, ratio = a & 31, (a >> 5) & 31, 0.5 + ((a >> 10) & 31) / 62.0
    return top0, top1, np.where(top1 == 31, 1.0, ratio), ((b >> 15) & 31) / 31.0


def calibrate():
    gains = []
    here = dict(w.vals, **w.place(209, -76))
    for s in range(15):
        for c in range(4):
            a = glsl.draw(g, painter, dict(here, bake_pass=10, cal_way=(s, c)), (-16.0, -16.0, 32.0), 1024, part=256)[0]
            b = glsl.draw(g, painter, dict(here, bake_pass=18, cal_way=(s, c)), (0.0, 0.0, 1.0), 8, part=256)[0]
            gains.append((*(a[..., :3].mean((0, 1)) * 4), float(b[..., 0].mean())))
    print("way gains", {cc.ROAD_SURFACES[k // 4] + " " + cc.ROAD_CONDITIONS[k % 4]: np.round(v, 3).tolist() for k, v in enumerate(gains)}, flush=True)
    return gains + [(1, 1, 1, 0)] * 4


crown_all = np.frombuffer(open(os.path.join(data.IN, "noise.bin"), "rb").read(), np.uint8)[:256 * 256 * 4].reshape(256, 256, 4)[..., 1] / 255.0
step_of = lambda x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - 0.25) / 0.45, 0, 1))
CROWN_MEAN = float(step_of(crown_all).mean())
CROWN = float(np.interp(CROWN_MEAN, step_of(np.linspace(0.25, 0.7, 200)), np.linspace(0.25, 0.7, 200)))
noise_g, noise_b = [np.frombuffer(open(os.path.join(data.IN, "noise.bin"), "rb").read(), np.uint8)[:256 * 256 * 4].reshape(256, 256, 4)[..., k] / 255.0 for k in (1, 2)]
hollows = np.clip((noise_g * 0.65 + noise_b.mean() * 0.35 - 0.38) / 0.4, 0, 1)
HOLLOW = float((hollows * hollows * (3 - 2 * hollows)).mean())
print("crowns", CROWN_MEAN, CROWN, "hollows", HOLLOW)

contract = contract_look.Contract(g, w, painter, NEW, dict(flat=flat, grass=grass, meadow=meadow, cover_colour=cover_colour, base_row=base_row, fixed=FIXED, crowns=(CROWN_MEAN, CROWN), hollow=HOLLOW)) if NEW else None


def far_roads(cx, cy):
    r = data.far("cover_region")[data.N - cy - 16:data.N - cy + 17, cx - data.W - 16:cx - data.W + 17].astype(int)
    return np.stack([(r[..., 3] >> 4) & 15, (r[..., 0] >> 5) & 3], -1).astype(np.uint8)


def place(name):
    cx, cy = PLACES[name]
    t0 = time.time()
    here = dict(w.vals, **w.place(cx, cy))
    reach = max([SIDE] + [2 * SIDE if s > 0.2 and SIDE >= 96 else SIDE for s in SCALES])
    span = int(np.ceil((reach + 16) / 16) * 16)
    p0 = (-span / 2, -span / 2, float(span))
    fine = span * 4
    shot = lambda k, tone: glsl.draw(g, painter, dict(here, bake_pass=k, land_tone=float(tone)), p0, fine, part=256)[0]
    tone = shot(0, True)
    deep = int(round(0.25 / NEAR_TEXEL))
    close = lambda **more: box(glsl.draw(g, painter, dict(here, bake_pass=0, land_tone=1.0, **more), p0, fine * deep, part=256)[0][..., :3], deep)
    dip = np.zeros((fine, fine))
    tone_close = close() if any(not v.startswith("spec") for v in VARIANTS) else tone
    unseen = glsl.draw(g, painter, dict(here, bake_pass=0, land_tone=1.0, rooms_drawn=0), p0, fine, part=256)[0]
    sharp = fine * deep
    near_shot = lambda k, **more: glsl.draw(g, painter, dict(here, bake_pass=k, land_tone=1.0, **more), p0, sharp, part=256)[0]
    top0, top1, ratio, marsh = words(near_shot(3), near_shot(4))
    per = sharp // span
    cells = (np.arange(sharp) // per)[:, None] * span + (np.arange(sharp) // per)[None, :]
    share = np.zeros(span * span * 28)
    for top, weight in ((np.where(top0 < 28, top0, 1), ratio), (np.where(top1 < 28, top1, 1), np.where(top1 < 28, 1 - ratio, 0.0))):
        share += np.bincount((cells * 28 + top).ravel(), weight.ravel(), span * span * 28)
    many = (share / per ** 2).reshape(span, span, 28)
    del top0, top1, ratio, marsh, cells, share
    facts = {k: box(near_shot(k)[..., :3], deep) for k in (5, 6, 7)}
    pools = shot(9, False)
    sheer, whose = near_shot(16), near_shot(15)[..., :3]
    own = box(sheer[..., 1:2], deep)
    weight = box(sheer[..., :1], per)
    wall = box(whose * sheer[..., :1], per)
    for _ in range(6):
        spread = lambda a: sum(np.roll(a, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1))
        few = weight < 0.05
        wall, weight = np.where(few, spread(wall), wall), np.where(few, spread(weight), weight)
    wall = np.where(weight > 1e-3, wall / np.maximum(weight, 1e-3), box(tone_close[..., :3], 4))
    del sheer, whose
    if any(v.startswith(("live", "edge", "land", "even")) for v in VARIANTS):
        seen = np.round(shot(14, True)[..., :3] * 32).astype(int)
        count = np.bincount(seen.ravel(), minlength=32) + np.bincount(np.round(shot(17, True)[..., 0] * 32).astype(int).ravel(), minlength=32)
        count[0] = 0
        acc = [int(k) for k in np.argsort(-count)[:24]]
        acc = [k if count[k] else 0 for k in acc]
        put = lambda k, **more: glsl.draw(g, painter, dict(here, bake_pass=k, land_tone=1.0, told_kinds=acc, **more), p0, fine, part=256)[0][..., :3]
        bare = put(0, accents_off=1.0, crowns_flat=CROWN, hollow_flat=HOLLOW)
        bare_close = close(accents_off=1.0, crowns_flat=CROWN, hollow_flat=HOLLOW)
        crown = np.clip(((close(accents_off=1.0, crowns_flat=0.8, hollow_flat=HOLLOW) - close(accents_off=1.0, crowns_flat=0.2, hollow_flat=HOLLOW)) / np.maximum(bare_close, 1e-3)).mean(-1), 0, 1)
        dips = {h: close(accents_off=1.0, crowns_flat=CROWN, hollow_flat=h) for h in (0.0, 1.0)}
        dip = np.clip(((dips[0.0] - dips[1.0]) / np.maximum(bare_close, 1e-3)).mean(-1), 0, 1)
        shows = lambda half, whole: np.clip(2 * (1 - half / np.maximum(whole, 1e-3)).mean(-1), 0, 1)
        reach, reach_close = shows(put(0, accents_probe=1.0, crowns_flat=CROWN, hollow_flat=HOLLOW), bare), shows(close(accents_probe=1.0, crowns_flat=CROWN, hollow_flat=HOLLOW), bare_close)
        state = put(13)
        side = lambda k, more: np.dstack([box(put(k), 4), box(more[..., None], 4)])
        acc_tex = np.stack([side(20 + k, x) for k, x in enumerate((reach_close * state[..., 0], state[..., 1], reach * state[..., 0], crown, crown, crown, crown, crown))])
        rows = flat[ACC + 7 * np.array(acc)[:, None] + np.arange(7)]
        stone = [(*cover_colour(int(r[0])), cover_colour(int(r[0])) @ tiles.LUMA) if r[0] >= 0 and k else (0, 0, 0, 0) for r, k in zip(rows, acc)]
    apart = np.abs(box(tone[..., :3], 64) - box(unseen[..., :3], 64)).max(-1) * 255
    report = {"cells an unmet room changes by over 4 of 255": round(float((apart > 4).mean()), 3), "accents": [cc.ACCENT_KINDS[k] for k in acc] if any(v.startswith(("live", "edge", "land", "even")) for v in VARIANTS) else [], "cell": (cx, cy), "field_held": bin(w.held)}
    f1 = np.stack([np.dstack([box(facts[5][..., :3], 4), box(dip[..., None], 4)]),
                   np.dstack([box(facts[6][..., :2], 4), box(own, 4), box(facts[6][..., 2:3], 4)]),
                   np.dstack([box(facts[7][..., :2], 4), box(pools[..., 1:3], 4)])])
    byte = lambda a: np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)
    edge = dict(wrap="edge", mips=False)
    facts_tex = g.tex(byte(f1), **edge)
    setups = {}
    for v in VARIANTS:
        total = many.sum((0, 1))
        kinds = np.argsort(-total)[:12]
        report["palette " + v] = {cc.LAYERS[k]: round(float(total[k] / total.sum()), 4) for k in kinds if total[k] > 0}
        report["palette lost " + v] = round(float(1 - total[kinds].sum() / total.sum()), 5)
        pic = many[..., kinds] / np.maximum(many[..., kinds].sum(-1, keepdims=True), 1e-6)
        units = 0.5 if v[-1] == "5" else int(v[-1])
        k = int(units * 4)
        m = made["land" if v.startswith("land") else 1]
        live = not v.startswith(("spec", "near"))
        flat_tone = lambda a: byte(np.dstack([box(a[..., :3], k), np.ones((fine // k, fine // k))]))
        ton = np.stack([flat_tone(tone if v.startswith("spec") else bare_close if live else tone_close), flat_tone(bare if live else tone), flat_tone(np.repeat(np.repeat(wall, 4, 0), 4, 1))])
        setups[v] = dict(here, **FIXED, tone_units=units, faces_live=float(live and not v.startswith("even")), place_window=(*p0, 1), place_kinds=kinds, place_shares=g.tex(byte(pic.reshape(span, span, 3, 4).transpose(2, 0, 1, 3)), **edge),
                         place_tone=g.tex(ton, **edge), place_facts=facts_tex, floor_look=m.tex, land_tile=pad(m.rows, 64),
                         accents_live=float(live), edge_shift=(4.0 if units < 1 else 5.0) * float(v.startswith("edge")), ground_seep=0.0 if v.startswith("even") else 1.5, crowns_mean=CROWN_MEAN, hollow_mean=HOLLOW, accent_kinds=acc if live else [0] * 24, accent_stone=stone if live else [(0, 0, 0, 0)] * 24,
                         place_accents=g.tex(byte(acc_tex), **edge) if live else facts_tex, way_tile=[m.stone[k] for k in range(60)] + [0] * 4, face_tile=m.names.index("rock face"), face_up=m.face_up)
    laid = contract.place(name, cx, cy, here, p0, dict(crown=crown, dip=dip, reach=reach, reach_close=reach_close, state=state, words=words), report, out) if NEW else {}
    size = {s: int(round((2 * SIDE if s > 0.2 and SIDE >= 96 else SIDE) / s)) for s in SCALES}
    for s in SCALES:
        level = max(s, 0.03125)
        view = size[s] * s if s >= 0.03 else 24.0
        n = size[s] if s >= 0.03 else int(24 / s)
        units = np.ceil(view * 1.12 / 8) * 8
        tex = int(round(units / level))
        tex += tex % 2
        units = tex * level
        eye = s / 0.0013
        for way in (True, False):
            pics = [glsl.draw(g, painter, dict(here, bake_pass=k, land_tone=0.0, paint_ways_on=1, rooms_drawn=1) if way else dict(here, bake_pass=k, land_tone=1.0, rooms_drawn=1),
                              (-units / 2, -units / 2, units), tex, part=256)[0] for k in ((0, 1, 2, 3, 4) if way else (0, 1, 2, 3, 4))]
            near = np.roll(byte(np.stack(pics)), (tex // 2, tex // 2), (1, 2))
            near_tex = g.tex(near, wrap="repeat", mips=False)
            old = glsl.draw(g, display, dict(here, **far_off, bake_near_levels=near_tex, bake_rect=[(-units / 2, -units / 2, units, tex), (0, 0, 0, 0), (0, 0, 0, 0)], bake_layer=(0, 0, 0),
                                             bake_row=(0, 0, 0), bake_chunks=(1, 1, 1), bake_held=[1] * 96, split_on=1, ring0_step=0.5, orthographic=0), (-view / 2, -view / 2, view), n, eye=eye)[0]
            if way and s < 0.05 and NEW:
                lit = glsl.draw(g, display_lit, dict(here, **far_off, **contract_look.LIGHT, bake_near_levels=near_tex, bake_rect=[(-units / 2, -units / 2, units, tex), (0, 0, 0, 0), (0, 0, 0, 0)], bake_layer=(0, 0, 0),
                                                     bake_row=(0, 0, 0), bake_chunks=(1, 1, 1), bake_held=[1] * 96, split_on=1, ring0_step=0.5, orthographic=0), (-view / 2, -view / 2, view), n, eye=eye)[0]
                png("%s_%g_oldlit" % (name, s), lit)
                lit_of = "newhalf" if "newhalf" in laid else next(iter(laid))
                png("%s_%g_%slit" % (name, s, lit_of), contract.draw(laid[lit_of], (-view / 2, -view / 2, view), n, eye, far_off, lit=True))
            g.free(near_tex)
            png("%s_%g_old%s" % (name, s, "" if way else "_noway"), old)
            for v in VARIANTS + list(laid):
                if v in laid:
                    new = contract.draw(laid[v], (-view / 2, -view / 2, view), n, eye, far_off, way=way)
                else:
                    new = glsl.draw(g, fresh, dict(setups[v], split_on=1, ring0_step=0.5, ways_shown=float(way)), (-view / 2, -view / 2, view), n, eye=eye)[0]
                png("%s_%g_%s%s" % (name, s, v, "" if way else "_noway"), new)
                if not way:
                    continue
                k = 16 / s
                if abs(k - round(k)) < 1e-6 and n % int(round(k)) == 0:
                    a, b = box(np.clip(old[..., :3], 0, 1), int(round(k))) * 255, box(np.clip(new[..., :3], 0, 1), int(round(k))) * 255
                    worst = np.abs(a - b).max(-1)
                    report["cells %g %s" % (s, v)] = dict(count=int(worst.size), within2=round(float((worst <= 2).mean()), 4), most=round(float(worst.max()), 2), bias=(b - a).mean((0, 1)).round(2).tolist())
        print(name, s, "done", round(time.time() - t0, 1), flush=True)
    np.savez_compressed(os.path.join(out, name + "_facts.npz"), facts=byte(f1), tone=byte(tone[..., :3]), tone_close=byte(tone_close[..., :3]), pools=byte(pools[..., :3]),
                        paint=np.stack(w.paint_here)[:, 256:512, 256:512],
                        roads=far_roads(cx, cy))
    for v in laid.values():
        g.free(v["land_place"])
    json.dump(report, open(os.path.join(out, name + ".json"), "w"), indent=1)
    print(json.dumps(report), flush=True)


for name in names:
    place(name)
