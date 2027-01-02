"""The planes stage's join (moved from tools/planes_faces_stage.py): the tiles' water joined and the land's last passes, one lap per step
(FEAT.223 J0, bake/shared/common.py Clock, one "clock join" line)."""
import collections

from bake.shared.land_samples import load_fine
from bake.side_pieces import side_land
from bake.water import water_model
from bake.shared import land_mask
from bake.shared.common import is_deck
from bake.shared.world_io import as_folder, read_raster, read_runs, runs_labels


def canyon_beds_to_raise(faces, final):
    """Bool mask: the held canyon BED points that are dry and within water_verdict.BANK_REACH of water. The tiles held them at the riverbed's
    height (cut under the water), so after the join they stood under it: the bank pass raises them to the water's edge once let go."""
    import numpy as np
    from bake.planes import abrupt_face
    from bake.water import water_verdict
    from bake.shared import surface_math
    bed = faces.mask & (faces.part == abrupt_face.BED)
    if not bed.any():
        return bed
    wet = final > 0
    radius = int(np.ceil(water_verdict.BANK_REACH / water_verdict.POINT_UNITS))
    near = np.zeros(bed.shape, bool)
    rows, columns = bed.shape
    B = 512
    for a0 in range(0, rows, B):
        for b0 in range(0, columns, B):
            a1, b1 = min(a0 + B, rows), min(b0 + B, columns)
            if not bed[a0:a1, b0:b1].any():
                continue
            y0, y1, x0, x1 = max(a0 - radius, 0), min(a1 + radius, rows), max(b0 - radius, 0), min(b1 + radius, columns)
            got = surface_math.circle_extreme(wet[y0:y1, x0:x1].astype(np.float64), radius, True) > 0
            near[a0:a1, b0:b1] = got[a0 - y0:a1 - y0, b0 - x0:b1 - x0]
    return bed & ~wet & near


def no_lone_tops(fine, box, inputs, rows, massif_rooms, held, relief=2.0):
    """After the drops are cut again (bake/water/fall_cliff.py cut_again()), no piece of land stands as a top of its own in front of a cliff: a cut across a
    ridge leaves its far piece alone (LH.H2 at 38005: a second top 6.2 over its col, 2.7 cells west of the platform; the horn's one_summit). In the band
    where a drop's limit works, each point comes down to `relief` over its highest way out of the band (the best path to any point outside, by that
    path's lowest point), so the land falls away from the line and a mountain beyond the band keeps its slope. It only lowers, never `held` (walks,
    water, rooms). Returns the points lowered."""
    import numpy as np
    from bake.water import fall_cliff as fc
    from bake.land import face_line
    from bake.shared.grid import FINE, east_cells, north_cells
    out = np.zeros(fine.shape, bool)
    falls, mp = fc.falls_of(inputs or {}), (inputs or {}).get("map") or {}
    rects = {str(s["id"]): tuple(s["rect"]) for s in (inputs or {}).get("specs") or ()}
    for rid in sorted(massif_rooms):
        sides = fc.letters(mp.get(rid, {}).get("exits", ()), falls)
        if not sides or rid not in rects or "floor" not in rows.get(rid, {}):
            continue
        x, y, w, hh = rects[rid]
        floor, pad = float(rows[rid]["floor"]), (fc.REACH + fc.EASE) / 16.0 + 1.0
        i0, i1 = max(int((x - pad - box["west"] + 0.5) * FINE), 0), min(int((x + w + pad - box["west"] + 0.5) * FINE) + 1, fine.shape[1])
        j0, j1 = max(int((box["north"] + 0.5 - y - hh - pad) * FINE), 0), min(int((box["north"] + 0.5 - y + pad) * FINE) + 1, fine.shape[0])
        jj, ii = np.mgrid[j0:j1, i0:i1]
        ex, ny = east_cells(box, ii), north_cells(box, jj)
        we, wn = face_line.warp(ex * 16.0, ny * 16.0)
        level = np.full(ex.shape, floor)        # (the drop's own limit on land level with the floor: under it is the band it works in)
        band = fc.land(level, ex - we / 16.0, ny - wn / 16.0, rects[rid], sides, floor, held[j0:j1, i0:i1]) < floor - 1e-6
        h = fine[j0:j1, i0:i1].astype(np.float64)
        new = lower_lone_tops(h, band, relief)
        low = new < h - 1e-3
        land_mask.write(fine, np.where(low, new, h), win=(j0, j1, i0, i1), keep=held[j0:j1, i0:i1], own_only=True)
        out[j0:j1, i0:i1] |= low
    return out


def lower_lone_tops(h, band, relief=2.0):
    """`h` with every point of `band` at most `relief` over its highest way out of the band (no_lone_tops())."""
    import heapq
    import numpy as np
    if not band.any():
        return h
    H, W = h.shape
    way = np.full(h.shape, -np.inf)
    heap = []
    for j, i in zip(*np.nonzero(band)):
        rim = [h[b, a] for b in range(max(j - 1, 0), min(j + 2, H)) for a in range(max(i - 1, 0), min(i + 2, W)) if not band[b, a]]
        if rim:
            way[j, i] = min(h[j, i], max(rim))
            heapq.heappush(heap, (-way[j, i], int(j), int(i)))
    while heap:
        v, j, i = heapq.heappop(heap)
        if -v < way[j, i]:
            continue
        for b in range(max(j - 1, 0), min(j + 2, H)):
            for a in range(max(i - 1, 0), min(i + 2, W)):
                if band[b, a] and min(-v, h[b, a]) > way[b, a]:
                    way[b, a] = min(-v, h[b, a])
                    heapq.heappush(heap, (-way[b, a], b, a))
    return np.where(band & np.isfinite(way), np.minimum(h, way + relief), h)


PATCH_REACH = 8
PATCH_APRON = 4
PATCH_SLACK = 1.0
PATCH_MOUND = 4.0
PATCH_SPREAD = 0.5
PATCH_SIDE_SLOPE = 1.0


def patch_spaces(spaces, rooms):
    out = []
    for sid, sp in sorted(spaces.items()):
        if sp.get("family") != "patch" or sp.get("display") != "miniature" or len(sp.get("footprint") or ()) != 1:
            continue
        rows = [rooms.get(str(r)) for r in sp.get("rooms") or ()]
        if not rows or any(not r or not r.get("land") or r.get("storey") or not r.get("core") for r in rows):
            continue
        floors = [r["floor"] for r in rows]
        if max(floors) - min(floors) <= PATCH_SPREAD:
            out.append((sid, [r["core"] for r in rows], max(floors)))
    return out


def _box_distance(core, x, y):
    import numpy as np
    dx = np.maximum(np.maximum(core[0] - x, x - (core[1] - 1)), 0)
    dy = np.maximum(np.maximum(core[2] - y, y - (core[3] - 1)), 0)
    return np.hypot(dx, dy)


def _free_distance(shape, cores, blocked, reach, x0, y0):
    import heapq

    import numpy as np

    rows, cols = shape
    dist = np.full(shape, np.inf)
    heap = []
    for core in cores:
        for yy in range(max(core[2] - y0, 0), min(core[3] - y0, rows)):
            for xx in range(max(core[0] - x0, 0), min(core[1] - x0, cols)):
                dist[yy, xx] = 0.0
                heapq.heappush(heap, (0.0, yy, xx))
    diag = 2.0 ** 0.5
    while heap:
        dv, yy, xx = heapq.heappop(heap)
        if dv > dist[yy, xx] or dv >= reach:
            continue
        for dy in (-1, 0, 1):
            ny = yy + dy
            if ny < 0 or ny >= rows:
                continue
            for dx in (-1, 0, 1):
                if not dy and not dx:
                    continue
                nx = xx + dx
                if nx < 0 or nx >= cols:
                    continue
                if blocked[ny, nx] and dist[ny, nx] > 0.0:
                    continue
                if dy and dx and (blocked[ny, xx] or blocked[yy, nx]):
                    continue
                nd = dv + (diag if dy and dx else 1.0)
                if nd < dist[ny, nx] and nd < reach:
                    dist[ny, nx] = nd
                    heapq.heappush(heap, (nd, ny, nx))
    return dist


def ease_patch_land(fine, rooms, found, blocked=None):
    import numpy as np

    if not found:
        return {}, None
    stand = [(r["core"], r["floor"]) for r in rooms.values() if r.get("core") and not r.get("storey")]
    keep = np.zeros(fine.shape, bool)
    got = {}
    for sid, cores, level in found:
        x0 = max(min(c[0] for c in cores) - PATCH_REACH, 0)
        x1 = min(max(c[1] for c in cores) + PATCH_REACH, fine.shape[1])
        y0 = max(min(c[2] for c in cores) - PATCH_REACH, 0)
        y1 = min(max(c[3] for c in cores) + PATCH_REACH, fine.shape[0])
        if x1 <= x0 or y1 <= y0:
            continue
        y, x = np.mgrid[y0:y1, x0:x1]
        window = fine[y0:y1, x0:x1]
        held = np.zeros(window.shape, bool)
        under = np.full(window.shape, -np.inf)
        for c, floor in stand:
            held[max(c[2] - y0, 0):max(c[3] - y0, 0), max(c[0] - x0, 0):max(c[1] - x0, 0)] = True
            if c[1] > x0 - 2 * PATCH_REACH and c[0] < x1 + 2 * PATCH_REACH and c[3] > y0 - 2 * PATCH_REACH and c[2] < y1 + 2 * PATCH_REACH:
                under = np.maximum(under, floor - PATCH_SIDE_SLOPE * _box_distance(c, x, y))
        skip = held if blocked is None else (held | blocked[y0:y1, x0:x1])
        d = _free_distance(window.shape, cores, skip, PATCH_REACH, x0, y0)
        free = ~skip & (d < PATCH_REACH)
        keep[y0:y1, x0:x1] |= free
        if not (free & (window > level + PATCH_MOUND)).any():
            continue
        before = window.copy()
        t = np.clip((d - PATCH_APRON) / (PATCH_REACH - PATCH_APRON), 0.0, 1.0)
        eased = level + PATCH_SLACK + (before - level - PATCH_SLACK) * t * t * (3.0 - 2.0 * t)
        low_bound = np.minimum(before, np.maximum(level + PATCH_SLACK, np.minimum(before, under)))
        new = np.maximum(eased, np.minimum(before, under))
        target = np.minimum(before, new)
        move = free & (before > level + PATCH_SLACK) & (target < before)
        if not move.any():
            continue
        land_mask.write(fine, target, move, win=(y0, y1, x0, x1), keep=skip, floor=low_bound, ceiling=before)
        moved = int((window < before).sum())
        if moved:
            got[sid] = moved
    return got, keep


def still_mask(wet, cores, *others):
    """Bool over the grid: the land no put-back of held land may move beside it (land_mask.hold_points()): the water with its bed and the two
    points of shore round it, the rooms' cores ([column0, column1, row0, row1]) and the masks `others` (doors' thresholds, decks)."""
    out = land_mask.grown(wet, 2)
    for c in cores:
        out[max(c[2], 0):max(c[3], 0), max(c[0], 0):max(c[1], 0)] = True
    for mask in others:
        out |= mask
    return out


def hold_apart(still, faces, guard, channels):
    """Each put-back of held land leaves the land the others hold: the sharp faces' (`faces`), the cave mouths' (`guard`) and the gems'
    channels' keep `still` and one another's masks still. Without it the last put back lets a held point beside its own down."""
    faces.still = still | guard.mask
    guard.still = still | faces.mask
    channels.still = still | faces.mask | guard.mask


def join_tiles(pf, sb, world, waded, descs, rooms_seen, reaches_before, door_list=(), inputs=None, falls=(), map_path=None, held_faces=(),
               people=None, store=None, levels=None, spaces=None):
    """The tiles' water joined: the steps between reaches side by side that no tile made (a river running from one tile into the next),
    and the bed let down under the water's sheet over the whole map once (water_verdict.sheet_beds()); then the portals' doors' thresholds
    at their rooms' floors (bake/edges/door_sites.py hold(), the water never raised), the last change to the land. `world`: a WorldFolder (the
    stage's, held) or its path. `held_faces`: the tiles' held points of the sharp faces (bake/planes/canyon_planes.py result(): the canyons'
    beds, walls and lips), put back after every pass up to the banks (abrupt_face.Guard), the doors' thresholds let go.

    `people`: {MMapper id: people} of the people step's file (the building fronts' cultures, mouth_land.apply()).
    `store`: the stage's step in the piece store (planes_faces_stage keep["store"]: planes.land), None for none. With it the
    passes' objects are pieces (bake/planes/join_pieces.py, kinds `<store>.join.<pass>`; objects in, patches out): an object whose input is
    byte-equal lays its stored patch, else it is computed."""
    import json
    import numpy as np
    from bake.planes import abrupt_face
    from bake.water import water_bake as wbk
    from bake.shared.common import Clock
    from bake.shared.needles import Added
    from bake.water import bank_backs
    from bake.water.water_model import step_kind
    from bake.planes import mouth_land
    from bake.land import house_solve
    clock = Clock()                 # one lap per step of the join (FEAT.223 J0), one summary line at the end
    from bake.planes import join_pieces
    opened = []

    def pieces(name):
        """The pass `name`'s objects as pieces (join_pieces.Patches), all put when the join ends; None without a store."""
        if store is None:
            return None
        got = join_pieces.Patches(store + ".join", name)
        opened.append((name, got))
        return got
    world = as_folder(world)
    fine = np.array(load_fine(world)).astype(np.float32)
    from bake.sockets import waterway
    channels = waterway.Held((world.load("surface.json").get("sockets") or {}).get("list") or [], fine.shape,
                             world.load("world.json")["box"]["west"], world.load("world.json")["box"]["north"], pf.FINE)
    guard = None                    # the cave mouths' land (mouth_land.Held), from when it is laid (below): every pass after it leaves it
    flat = [np.ravel_multi_index((h["rows"], h["columns"]), fine.shape) for h in held_faces if len(h["rows"])]
    faces = abrupt_face.Guard(fine.shape, np.concatenate(flat) if flat else (),
                              np.concatenate([h["values"] for h in held_faces if len(h["rows"])]) if flat else (),
                              np.concatenate([h["parts"] for h in held_faces if len(h["rows"])]) if flat else (),
                              np.concatenate([h.get("soft", np.zeros(len(h["rows"]), bool)) for h in held_faces if len(h["rows"])]) if flat else ())

    cut_bits = bank_backs.land_cuts(world)
    added_spikes = Added(fine, [r["core"] for r in world.load("heights.json")["rooms"].values() if r.get("core")], cut_bits)

    def lap(name):
        """A step of the join done: the sharp faces' and the mouths' land put back as laid (abrupt_face.Guard, FEAT.227; mouth_land.Held,
        FEAT.224), then the needles and pits it added beside rooms counted (needles.Added, FEAT.643) and the step's lap."""
        if faces is not None:
            faces.hold(fine, name)
        if guard is not None:
            guard.hold(fine, name)
        channels.hold(fine)
        added_spikes.step(name, fine)
        clock.lap(name)
    doc = world.load("water.json")
    runs = read_runs(world)
    final = runs_labels(runs, fine.shape)
    lev0 = np.array([r["level"] for r in doc["reaches"]], np.float32)
    have = {(st["upper"], st["lower"]) for st in doc["steps"]}
    pairs = collections.defaultdict(list)
    rows, columns = final.shape
    W = wbk.WIN
    wet_cells = np.zeros(((rows + W - 1) // W * W, (columns + W - 1) // W * W), bool)
    wet_cells[:rows, :columns] = final > 0
    wet_cells = wet_cells.reshape(wet_cells.shape[0] // W, W, -1, W).any(axis=(1, 3))
    for x, y, ku, kl in wbk.find_steps(final, lev0, wbk.Cores(map(tuple, np.argwhere(wet_cells).tolist()), rows, columns)):
        if (ku, kl) in have or (ku <= reaches_before and kl <= reaches_before):
            continue
        for dy, dx in wbk.N8:
            yy, xx = y + dy, x + dx
            if 0 <= yy < rows and 0 <= xx < columns and final[yy, xx] == kl:
                pairs[(ku, kl)].append(((x, y), (xx, yy)))
                break
    # the rooms of water by their names and water bodies, for the steps' real falls (water_bake.real_fall())
    by_room = {rid: {"name": descs.get(rid, ("",))[0], "water_body": (rooms_seen.get(rid) or {}).get("water_body")} for rid in doc["rooms"]}
    hand_pairs = {frozenset((str(f["top"]), str(f["foot"]))) for f in falls}
    lap("find_steps")
    added = collections.Counter()
    for (ku, kl), lst in sorted(pairs.items()):
        drop = water_model.step_drop(lev0[ku - 1] - lev0[kl - 1])
        if drop < 0.02:
            continue
        lip, foot = sorted({p for p, _ in lst}), sorted({q for _, q in lst})
        kind = step_kind(drop)
        c = np.mean(np.array(lip, float), 0)
        d = np.mean(np.array(foot, float), 0) - c
        L = float(np.hypot(*d)) or 1.0
        named = wbk.real_fall(doc["reaches"][ku - 1].get("rooms") or [], doc["reaches"][kl - 1].get("rooms") or [], by_room, hand_pairs)
        doc["steps"].append({"upper": int(ku), "lower": int(kl), "drop": drop, "kind": kind, "lip": [list(map(int, p)) for p in lip],
                             "foot": [list(map(int, q)) for q in foot], "width": round(len(lip) * sb.UNIT, 1),
                             "way": [round(float(d[0] / L), 3), round(float(-d[1] / L), 3)], "across": True, "named": bool(named), "tiles": True})
        added[kind] += 1
    added["join"] = water_model.join_level(final, doc)      # reaches the tiles brought side by side at one level: one water (FIX.372)
    lap("steps, join_level")
    heights_rooms = world.load("heights.json")["rooms"]
    found_patches = patch_spaces(spaces or {}, heights_rooms)
    patch_report, patch_keep = ease_patch_land(fine, heights_rooms, found_patches, (final > 0) | channels.mask | faces.mask)
    if patch_report:
        print("planes and faces: patch land eased: %s" % ", ".join("%s %d" % kv for kv in sorted(patch_report.items())), flush=True)
    banks = None
    if inputs is not None:
        meta_box = world.load("world.json")["box"]
        plates_doc = world.load("surface.json")["plates"]
        cores = [r["core"] for rid, r in heights_rooms.items()
                 if r.get("core") and rid not in doc["rooms"]]
        before = final.copy()
        banks = wbk.closed_side_banks(fine, final, doc, inputs, meta_box, plates_doc, cores, say=lambda m: print(m, flush=True), held=channels.mask | faces.laid(), cuts=bank_backs.land_cuts(world), keep=patch_keep)
        doc["checks"]["closed_sides"] = banks["sides"]
        doc["checks"]["closed_sides_banked"] = len(banks["banked"])
        doc.update(closed_sides=[list(b) for b in banks["closed"]], open_corners=banks["open_corners"], open_ways=banks["open_ways"])
        if banks["cut"]:
            count = np.bincount(before[(before > 0) & (final == 0)], minlength=len(doc["reaches"]) + 1)
            for r in doc["reaches"]:
                if "points" in r:
                    r["points"] = int(r["points"]) - int(count[r["id"]])
            runs = water_model.runs_of(final)
            water_model.write_runs(world, runs, 6)
            meta_w = world.load("world.json")
            if "water" in meta_w.get("surface", {}):
                meta_w["surface"]["water"]["runs_count"] = int(len(runs))
                world.dump("world.json", meta_w, indent="\t", ensure_ascii=False)
            cspec = world.load("world.json")["classes"]
            classes = read_raster(world, cspec, np.uint8, 4).copy()
            gone = (before > 0) & (final == 0)
            tj, ti = np.nonzero(gone[:classes.shape[0] * 4, :classes.shape[1] * 4])
            for a, b in sorted(set(zip((tj // 4).tolist(), (ti // 4).tolist()))):
                blk = final[a * 4:a * 4 + 4, b * 4:b * 4 + 4]
                if classes[a, b, 2] == 200 and float((blk > 0).mean()) < 0.25:
                    classes[a, b, 2] = 0
            world.put_raster(cspec["file"], classes, 6)
    lap("closed_side_banks")

    from bake.planes import deck_ends
    from bake.water import water_verdict
    from bake.inputs import miniature_levels
    from bake.land import land_pieces
    sheet_tiles = land_pieces.StepPieces(store + ".join_sheet") if store else None
    lowered = int(water_verdict.sheet_beds(fine, final, doc, pieces=sheet_tiles))
    if sheet_tiles is not None:
        sheet_tiles.done()
    lap("sheet_beds")
    # the rooms of water waded, not swum (PlanesContext.waded, carved WADE_DEPTH deep): the client stands their figures on the bed
    # (GroundHeight.swum_level()), tests/water_depth_smoke.gd holds the list to MapTerrain.waded()
    doc["waded"] = sorted((r for r in waded if r in doc["rooms"]), key=int)
    from bake.edges import door_sites as doors_
    meta = world.load("world.json")
    # no pit the rooms did not ask for (bake/land/pits.py fill(); the user, 2026-10-22: "rooms are pressed in"): a closed hollow among the
    # rooms that the passes before left (a gully the field dug, dammed by a corridor or a plate laid over its way out) filled to its spill
    from bake.land import pits as pits_
    # one level per room of water (water track S4): a room's floor, in heights.json and on its plate, is its reach's level (the fine stage's
    # stamp left the Lhun mouth's rooms at -1.5..-2.6 under the sea drawn at 0; heights.json has no second `water` level any more). Before
    # the pits and the doors read the floors.
    heights_doc = world.load("heights.json")
    surface_levels = world.load("surface.json")
    leveled = water_verdict.levels(heights_doc, doc, surface_levels["plates"], water_verdict.reach_levels(doc))
    miniature_levels.follow_water(heights_doc.get("rooms") or {})      # a room under the water stands its offset under its water's level
    water_verdict.ship_closed(heights_doc, water_verdict.listed_sides(doc))
    world.dump("heights.json", heights_doc, end="\n", separators=(",", ":"))
    world.dump("surface.json", surface_levels, end="\n", separators=(",", ":"))
    print("planes and faces: rooms of water set to their reach's level: %d moved more than %g" % (leveled, water_verdict.LEVEL_TOL), flush=True)
    lap("levels")
    hdoc_rooms = world.load("heights.json")["rooms"]
    surface_doc = world.load("surface.json")
    from bake.edges import doorways as doorways_
    no_door = {k for k, p in surface_doc["plates"].items() if "water" in p or p.get("kind") == "bridge"} | {k for k, r in hdoc_rooms.items() if r.get("storey")}
    from bake.land import aloft_deck
    from bake.planes import settled_ground
    from bake.shared.grid import fine_points

    def cell_mask(cells):
        mask = np.zeros(fine.shape, bool)
        for cx, cy in sorted(cells):
            ai0, ai1, aj0, aj1 = fine_points((cx - 0.5, cy - 0.5, 1.0, 1.0), meta["box"])
            mask[max(aj0, 0):min(aj1, fine.shape[0]), max(ai0, 0):min(ai1, fine.shape[1])] = True
        return mask

    settled_mask = cell_mask(settled_ground.cells((inputs or {}).get("entrances"), (inputs or {}).get("specs") or ()))
    aloft_mask = cell_mask(aloft_deck.deck_cells(world.load("heights.json").get("fixed") or {})) | settled_mask
    aloft_edge = aloft_mask.copy()
    aloft_edge[1:, :] |= aloft_mask[:-1, :]
    aloft_edge[:-1, :] |= aloft_mask[1:, :]
    aloft_edge[:, 1:] |= aloft_mask[:, :-1]
    aloft_edge[:, :-1] |= aloft_mask[:, 1:]
    doorway_args = (fine.shape, {k: r["core"] for k, r in hdoc_rooms.items() if r.get("core")},
                    {k: m.get("exits") for k, m in ((inputs or {}).get("map") or {}).items()},
                    {str(s["id"]): tuple(s["rect"]) for s in (inputs or {}).get("specs") or ()}, no_door)
    joints = doorways_.joint_mask(*doorway_args)
    faces.still = still_mask(final > 0, [r["core"] for r in hdoc_rooms.values() if r.get("core")],
                             water_verdict.deck_mask(surface_doc["plates"], meta["box"], fine.shape),
                             doors_.whole_mask(fine.shape, meta["box"], door_list, hdoc_rooms), channels.mask, joints, settled_mask)
    channels.still = faces.still | faces.mask
    pit_plates = {k: p for k, p in surface_doc["plates"].items() if p.get("kind") != "bridge" and not is_deck(p) and not p.get("afloat")}
    pit_facts = world.load("side_probes.json").get("facts", []) if world.exists("side_probes.json") else []
    from bake.shared import snapshots
    snapshots.probe("planes.beds", fine, "the join's steps and sheet beds, before the pits are filled")
    sheets = water_verdict.WindowSheets(land_pieces.StepPieces(store + ".join_window") if store else None)
    sheet = water_verdict.sheet_grid(final, doc, sheets)
    pit_report = pits_.fill(fine, meta["box"], pit_plates, [r["core"] for r in hdoc_rooms.values() if r.get("core")], final > 0, pit_facts,
                            sheet=sheet, keep=faces.pit_keep())      # (a canyon's bed, a fall's chasm too, is the hollow its words ask for: held, never filled)
    faces.settle(fine)                          # (a crest's flank held where the fill left it)
    lap("pits.fill")
    snapshots.probe("planes.pits", fine, "the pits filled, before the doors are held")
    # the hand summits' tops held at their heights, then the doors (a summit over a door, LH.16 at 15279, raised it 49.7; bake/land/hand.py hold_summits(); MAPEDIT.126: the planes and the land's
    # detail shaved Caradhras' horn)
    from bake.land.hand import hold_summits
    from bake.inputs.hand_readers import read_hand_summits
    from bake.land import horns as horns_
    # (the plates are final, water track 4b: no point a plate stands on is raised, so a plate's floor reads at its centre on the shipped land)
    plate_keep = pits_.held_mask(fine.shape, meta["box"], pit_plates, [r["core"] for r in hdoc_rooms.values() if r.get("core")], None, pf.FINE)
    from bake.water import fall_cliff
    plate_keep = plate_keep | fall_cliff.air_cells(fine.shape, meta["box"], inputs)     # a fall is air: no summit or horn raises land in its cell
    hand_horns = horns_.read_hand_horns()
    held_tops = hold_summits(fine, meta["box"], read_hand_summits(), pf.FINE, keep=plate_keep, cuts=cut_bits)
    print("planes and faces: hand summits' tops held: %d points" % held_tops, flush=True)
    # the hand's horns (FEAT.227 Ridges B, bake/land/horns.py): laid on the joined land off the rooms' cells (the tiles own a room's land and
    # its walks), never on a plate, and held from here on with the sharp faces (a canyon's held point lower than the horn keeps its own)
    horn_rooms = {(int(round(p["c"][0])), int(round(p["c"][1]))) for p in surface_doc["plates"].values() if "c" in p}
    # (the ring past a room's cell is the tiles' only along its walks: a closed side, or a door into the rock, is the horn's face)
    horn_walks = None if inputs is None else horns_.walks_of(
        {k: tuple(p["c"]) for k, p in surface_doc["plates"].items() if "c" in p}, {k: m.get("exits") for k, m in inputs["map"].items()})
    horn_flat, horn_values, horn_parts, horn_report = horns_.lay_horns(
        fine, meta["box"], pf.FINE, hand_horns, {k: float(r["floor"]) for k, r in hdoc_rooms.items() if "floor" in r}, horn_rooms,
        keep=plate_keep | faces.mask, walks=horn_walks, places={k: tuple(p["c"]) for k, p in surface_doc["plates"].items() if "c" in p}, cuts=cut_bits)
    massif_rooms = set((world.load("massifs.json").get("rooms") or {}) if world.exists("massifs.json") else ())
    falls_of_rooms = fall_cliff.falls_of(inputs or {})
    standing = pits_.held_mask(fine.shape, meta["box"], pit_plates, [r["core"] for k, r in hdoc_rooms.items() if r.get("core") and k not in falls_of_rooms], None, pf.FINE)
    recut = fall_cliff.cut_again(fine, meta["box"], inputs, hdoc_rooms, massif_rooms, standing | faces.mask)      # the drops stay cut under what the horns raised
    lone = no_lone_tops(fine, meta["box"], inputs, hdoc_rooms, massif_rooms, standing | faces.mask)      # (the piece of a ridge the cut left alone comes down)
    recut = recut | lone
    print("planes and faces: drops into falls cut again after the horns: %d points (%d of a ridge's lone piece)" % (int(recut.sum()), int(lone.sum())), flush=True)
    if len(horn_flat):
        m = np.zeros(fine.shape, bool)
        m.ravel()[horn_flat] = True
        m &= ~recut
        v = np.zeros(fine.shape, np.float32)
        v.ravel()[horn_flat] = horn_values
        p_ = np.zeros(fine.shape, np.int8)
        p_.ravel()[horn_flat] = horn_parts
        faces.add(m, v, p_, soft=True)          # (the horn's land yields to the pits' rule after the banks: no closed hollow between its aretes)
    print("planes and faces: hand horns laid and held: %s" % json.dumps(horn_report, sort_keys=True), flush=True)
    lap("hold_summits, horns")
    # a door on a bridge's walked end (the cave of the room under the deck) leaves the deck's abutment alone: the land comes to the deck's end
    doors_.mark_deck_ends(door_list, surface_doc["plates"])
    deck_ends_kept = deck_ends.deck_end_mask(surface_doc["plates"], meta["box"], fine.shape)
    from bake.planes import room_planes
    shown = mouth_land.shown_doors(door_list, mouth_land.edges_of(world))   # no threshold in the land before a hidden mouth (FIX.2069)
    floors = doors_.game_floors(room_planes.write_levels(world.load("heights.json")["rooms"], levels or {}), doc.get("decks"))
    door_report = doors_.hold(fine, meta["box"], shown, floors, wet=final > 0, deck_end_keep=deck_ends_kept, cuts=cut_bits)  # (the mouths' land is laid after the doors, banks and side land: below)  # the rooms at the floors they ship at (FIX.366; 3985 east)
    # (a door's threshold wins, but a door on a deck's walked end not on the deck's abutment)
    faces.release(doors_.whole_mask(fine.shape, meta["box"], [d for d in shown if not d.get("deck_end")], world.load("heights.json")["rooms"])
                  | (doors_.whole_mask(fine.shape, meta["box"], [d for d in shown if d.get("deck_end")], world.load("heights.json")["rooms"]) & ~deck_ends_kept))
    lap("doors.hold")
    # no natural face straight on a cell line, whichever stage laid it (bake/straight_faces.py wander_off(): the faces --verify fails on),
    # after the doors are held (a door's hold made 119072/119109's face, trial of 2026-10-25), whose thresholds it leaves alone
    # (NUDGE_DOOR); and once more after the late pits (below), the last pass that moves natural land
    from bake import straight_faces as sf_
    # every room's stand area stays whole: a face's edge wanders outward only, over the drop, never into where people stand (FIX.619 for
    # the massifs; B7 2026-11-29 for every room on the land: 3291's rock stood a point into its core, which fills its cell, 9.6 over the floor)
    platforms = np.zeros(fine.shape, bool)
    for rid, r in hdoc_rooms.items():
        core = r.get("core")
        if core and not r.get("storey") and (rid in massif_rooms or rid not in falls_of_rooms):
            platforms[core[2]:core[3], core[0]:core[1]] = True
    # ... and every doorway between two joined rooms (bake/edges/doorways.py, B7): the walk the tiles held at its grade (5730 E: a face on the cell
    # line south of the doorway nudged a point into it, 10.7 over floors of 5.7)
    platforms |= doorways_.map_mask(*doorway_args) | aloft_edge
    unstraightened = sf_.wander_off(fine, meta["box"], surface_doc["plates"], sf_.owned_mask(world, meta), doors=shown, hold=platforms, cuts=cut_bits)
    print("planes and faces: faces off the cell lines: %d runs moved, %d points" % (unstraightened["runs"], unstraightened["points"]), flush=True)
    lap("wander_off")
    # the bank rule (water track S5, bake/water/banks.py): the land within the reach of water raised to the sheet beside it, the last change to the land but the decks'; off the water, the plates' stands and flat cores (the plates are final), the decks' footprints and the doors' thresholds
    from bake.water import outlines as outlines_
    from bake.water import banks as bank_rule
    from bake.land import valleys
    plate_cores = [r["core"] for rid, r in world.load("heights.json")["rooms"].items() if r.get("core") and rid not in doc["rooms"]]
    land_plates = {k: p for k, p in pit_plates.items() if "water" not in p}
    # a room of water's plate is no stand of land, but its middle reads its floor (the level) on the land at its middle: the points about it stay
    middles = {k: {"c": p["c"], "rim": [2.0]} for k, p in pit_plates.items() if "water" in p}
    firm = (water_verdict.deck_mask(surface_doc["plates"], meta["box"], fine.shape) | bank_rule.open_side_mask(fine.shape, meta["box"], surface_doc["plates"], (surface_doc.get("features") or {}).get("open_water") or [])
            | bank_rule.door_mask(fine.shape, meta["box"], shown, world.load("heights.json")["rooms"]))       # (the decks, open sides and doors: no notch of side_land lets them go)
    # the AWAY gems' beds (bake/sockets/socket_fit.py bed_mask()): no notch, bank or cut moves them (their bed is no plate of surface.json's)
    from bake.sockets import socket_fit
    from bake.side_plan import open_sides
    # the open-water sides' strips as the verify reads them: never a bed's (socket_fit.hold_beds(); s1129o, the Rapids 6969 east)
    open_strips = open_sides.checked_mask(fine.shape, meta["box"], surface_doc["plates"], (surface_doc.get("features") or {}).get("open_water") or [],
                                          pf.FINE, vacated=world.load("heights.json").get("vacated") or ())
    firm = firm | socket_fit.bed_mask((surface_doc.get("sockets") or {}).get("list") or [], fine.shape, meta["box"]["west"], meta["box"]["north"], pf.FINE,
                                      open_strips) | channels.mask
    held = bank_rule.stand_hold(fine.shape, meta["box"], land_plates, plate_cores, final > 0, pf.FINE) | pits_.held_mask(fine.shape, meta["box"], middles, (), None, pf.FINE) | firm
    faces.release(canyon_beds_to_raise(faces, final))       # (a canyon's bed dry beside water is a bank: raised to the water's edge, FEAT.227; walls and lips stay held)
    held = held | faces.mask | joints     # (the sharp faces' points and the joints of touching floors: no bank, side land or tread moves them)
    bank_report = valleys.settle_courses(bank_rule, fine, final, sheet, held, doc, surface_doc["plates"], meta["box"], inputs, pieces=pieces("banks"))
    print("planes and faces: banks: %(raised)d points raised (the most %(most).2f), %(held)d kept by plates, doors and decks, %(ledge)d on ledges" % bank_report, flush=True)
    lap("banks, valleys.settle_courses")
    bank_report["outlines"] = outlines_.polish_stage(fine, final, sheet, held, surface_doc, meta["box"])      # the outline rule's polish (water track S7)
    lap("outlines.polish_stage")
    where = water_verdict.rooms_at(surface_doc["plates"], meta["box"], [(cj * pf.FINE + pf.FINE // 2, ci * pf.FINE + pf.FINE // 2) for cj, ci in sorted(bank_report["cells"])])
    by_room = {}
    for (cj, ci) in sorted(bank_report["cells"]):
        n, most = bank_report["cells"][(cj, ci)]
        for room in where[(cj * pf.FINE + pf.FINE // 2, ci * pf.FINE + pf.FINE // 2)] or ["none"]:
            row = by_room.setdefault(room, [0, 0.0])
            row[0] += n
            row[1] = max(row[1], most)
    bank_report["rooms"] = {k: [v[0], round(v[1], 2)] for k, v in sorted(by_room.items(), key=lambda kv: -kv[1][1])}
    snapshots.probe("planes.banks", fine, "the banks raised to the sheet, before the decks are cleared"); land_report = side_land.apply(world, fine, meta["box"], held, final > 0, sheet, map_path, firm=firm, water=doc, say=lambda m: print("planes and faces: " + m, flush=True))
    lap("side_land.apply")
    # the cave mouths' land (FEAT.224, bake/planes/mouth_land.py): the rock face, outcrop or knoll a mouth is set into, laid once the terrain and
    # the water are done (the rooms of water at their reach's level, the closed sides' banks, the beds, the doors, the banks and the side
    # land), on the floors the rooms ship at; held from here on: the late pits and the decks put its footprint back (lap(), mouth_land.Held)
    level_of = np.zeros(len(doc["reaches"]) + 1, np.float32)
    for r in doc["reaches"]:
        level_of[r["id"]] = r["level"]
    mouth_wet = (final > 0) & (level_of[final] > fine + 0.05)
    snapshots.probe("planes.mouths", fine, "the land the cave mouths are laid on, with their water and the canyons' held parts (a replay's)",
                    extra={"wet": mouth_wet, "canyon_part": np.where(faces.mask, faces.part, 0).astype(np.int8)})
    house_solve.leave(world)        # FEAT.271: the houses' rooms have held the land to here; their pads are cut on it next, with no room in them
    mouths_report = mouth_land.apply(world, lambda m: print("planes and faces: " + m, flush=True), fine=fine,
                                     wet=mouth_wet, level=np.where(final > 0, level_of[final], np.nan), doors=list(door_list), canyon=faces,
                                     pieces=pieces("mouths"), people=people,
                                     threshold=lambda land, door: doors_.hold(land, meta["box"], [door], floors, wet=final > 0,
                                                                              deck_end_keep=deck_ends_kept, cuts=cut_bits))
    guard = mouth_land.Held(world, fine)
    still = still_mask(final > 0, [r["core"] for r in hdoc_rooms.values() if r.get("core")],
                       water_verdict.deck_mask(surface_doc["plates"], meta["box"], fine.shape),
                       doors_.whole_mask(fine.shape, meta["box"], shown, world.load("heights.json")["rooms"]), firm, open_strips, channels.mask,
                       joints, settled_mask)
    hold_apart(still, faces, guard, channels)
    added_spikes.cuts = bank_backs.land_cuts(world)
    lap("mouth_land")
    meta = world.load("world.json")             # (mouth_land wrote the cuts' and the rock's specs)
    # the pits once more, after the last passes that raise land (the banks, the side land): a rim they closed leaves no pit the rooms did
    # not ask for, whatever dug it (FIX.442: the Small Farmhouse's vacated cell held, 643's drop dug beside it, the banks closed its west rim).
    # Held besides the pits' own: the decks, the open sides and the doors' thresholds where whole (their eased edge is land like any other:
    # the farmhouse door's reached into that pit and would have drained it)
    late_keep = (water_verdict.deck_mask(surface_doc["plates"], meta["box"], fine.shape)
                 | bank_rule.open_side_mask(fine.shape, meta["box"], surface_doc["plates"], (surface_doc.get("features") or {}).get("open_water") or [])
                 | doors_.whole_mask(fine.shape, meta["box"], shown, world.load("heights.json")["rooms"]))
    late_pits = pits_.fill(fine, meta["box"], pit_plates, [r["core"] for r in hdoc_rooms.values() if r.get("core")], final > 0, pit_facts,
                           sheet=sheet, keep=late_keep | faces.pit_keep())
    faces.settle(fine)
    pit_report["after_banks"] = late_pits
    print("planes and faces: pits after the banks: %(hollows)d hollows, %(filled)d filled (the most %(most).2f)" % late_pits, flush=True)
    # the faces off the cell lines once more, after every pass that moves natural land (the banks, the side land, the mouths' land and this
    # fill): a filled hollow's level floor ends on the line where a word cliff's top stands beyond it (2550/2551 By a Small Stream, the
    # map of 2026-11-25: the fill's floor at 2550's level less PIT_KEEP along 2551's south row, the cliff's held top over it, 9 points on
    # the line). The held faces, the mouths' land and the platforms are not written here (the guards would put them back on the line)
    late_wander = sf_.wander_off(fine, meta["box"], surface_doc["plates"], sf_.owned_mask(world, meta), doors=shown,
                                 hold=platforms | faces.mask | guard.mask | late_keep, cuts=bank_backs.land_cuts(world))
    unstraightened["after_banks"] = late_wander
    held_wander = sf_.wander_held(fine, meta["box"], surface_doc["plates"], sf_.owned_mask(world, meta), faces, doors=shown,
                                  hold=platforms | guard.mask | late_keep, cuts=bank_backs.land_cuts(world))
    unstraightened["held_faces"] = held_wander
    print("planes and faces: held faces off the cell lines: %(runs)d runs moved, %(points)d points" % held_wander, flush=True)
    print("planes and faces: faces off the cell lines after the banks: %(runs)d runs moved, %(points)d points" % late_wander, flush=True)
    lap("pits.fill after the banks")
    # ... and after it the land under every deck let down off its plane, the last change of all (FIX.293, bridges_under.clear_under_decks():
    # "Bridges like 13847 flaking, because they touch the ground texture"; in the laying of the tiles it ran before the pits' fill, the
    # doors' hold and the faces' wander, which raised it again under 12132, 13669, 15265 and 120627 in the trial of 2026-10-25)
    from bake.water import dock_wet
    deck_cells = water_verdict.deck_mask(surface_doc["plates"], meta["box"], fine.shape)
    faces.release(deck_cells)  # a deck owns its cell: a canyon's lip there is let down
    under_decks = dock_wet.decks_stage(world, meta, fine, final, surface_doc, doc, pf.FINE, shown, held=held, map_path=map_path,
                                    pieces=pieces("decks_banks"), sheets=sheets, still=channels.still & ~deck_cells)
    guard.roof(mouth_land.deck_roof(surface_doc["plates"], meta["box"], fine.shape))     # the mouths' land under a deck at its clearance
    lap("decks_stage")
    # the rooms whose figures stand on the bed (SHALLOW, the waded): their walk areas wading deep at most under the drawn sheet, the last
    # change to the land (bake/water/wade.py walked_beds(), FIX.509: the pools under the falls, sheet_beds() above, dug 18 streambeds 0.9 to 1.6)
    from bake.water import wade
    walked_rooms = wade.walked(world.load("heights.json")["rooms"], {k: (r or {}).get("terrain") for k, r in rooms_seen.items()}, doc.get("waded") or ())
    walked_raised = wade.walked_beds(fine, water_verdict.sheet_grid(final, doc, sheets), walked_rooms, pf.CHANNEL["SHALLOW"][1])
    print("planes and faces: walked beds raised to wading depth: %d points in %d rooms' walk areas" % (walked_raised, len(walked_rooms)), flush=True)
    added_spikes.step("wade.walked_beds", fine)
    clock.lap("wade.walked_beds")
    # FEAT.287 R6 on the final land (bake/sockets/socket_fit.py post()): each drawn socket's bed at its level and its ways in walkable, or the gem is
    # not drawn and the bake says why (surface.json `sockets`)
    from bake.sockets import socket_fit
    socket_doc = world.load("surface.json")
    socket_rows = (socket_doc.get("sockets") or {}).get("list") or []
    held_beds = socket_fit.hold_beds(socket_rows, fine, meta["box"]["west"], meta["box"]["north"], pf.FINE, mouth_wet, open_strips, still=still | faces.mask | guard.mask)
    channels.hold(fine)
    added_spikes.step("socket_fit.hold_beds", fine)
    # FIX.1773: the closed sides' banks' backs again on the final land (bank_backs.py): the steps since the banks may have lowered the land behind one
    back_keep = firm | faces.mask | guard.mask | channels.mask
    if patch_keep is not None:
        back_keep = back_keep | patch_keep
    backs = bank_backs.raise_backs(fine, meta["box"], surface_doc["plates"], doc, level_of,
                                   [r["core"] for rid, r in world.load("heights.json")["rooms"].items() if r.get("core") and rid not in doc["rooms"]],
                                   bank_backs.exit_sides((inputs or {}).get("map")), final > 0, back_keep, bank_backs.land_cuts(world))
    print("planes and faces: closed sides' banks backed: %d points, %d sides lacked it, %d steeper than the bank's fall for a middle or an exit's line%s" % (
        backs["points"], backs["sides"], len(backs["steeper"]), "".join(" %s %s %.1f" % tuple(b) for b in backs["steeper"])), flush=True)
    added_spikes.step("bank_backs.raise_backs", fine)
    if held_beds:
        print("planes and faces: the AWAY gems' beds held at their levels: %s" % ", ".join("%s %d" % kv for kv in sorted(held_beds.items())), flush=True)
    socket_fails = socket_fit.post(socket_rows, side_land.Fine(fine, meta["box"]["west"], meta["box"]["north"]).at,
                                   land_report.get("steep_pairs") or [], socket_doc.get("steep_walks") or [])
    # FIX.688 R15 on the final land: a drawn bed's side that drops more than the land between can ease is a WARNING on its row (`rim`), which
    # the faces' kinds draw as an owned rock cliff and the census lists (socket_fit.rim_sides(), the one rule the release verify reads too)
    rims = socket_fit.mark_rims(socket_rows, socket_doc.get("plates") or {}, socket_fit.rim_floors(world.load("heights.json")["rooms"]))
    if rims:
        print("planes and faces: gem beds' rim cliffs (R15 warnings): %s" % ", ".join(
            "%s %s" % (g, "/".join(w["side"] for w in ws)) for g, ws in sorted(rims.items())), flush=True)
    if socket_rows:
        world.dump("surface.json", socket_doc, end="\n", separators=(",", ":"))
        for row in socket_rows:
            print("planes and faces: " + socket_fit.line(row), flush=True)
    covered = [d for d in door_list if d not in shown]
    mouth_land.finish(world, fine, surface_doc["plates"], meta["box"],
                      held=doors_.whole_mask(fine.shape, meta["box"], covered, world.load("heights.json")["rooms"]))
    added_spikes.step("mouth_land.finish", fine)
    print("planes and faces: needles and pits added beside rooms: " + added_spikes.line(), flush=True)
    world.put_fine(fine, meta)
    # the water's verdicts, decided once on the final land: which steps are falls (water.json), the sheet (water_sheet.bin)
    water_verdict.write(world, meta, final, doc, say=lambda m: print("planes and faces: " + m, flush=True))
    lap("water_verdict.write")
    meta["doors"] = {"what": "the portals' doors (bake/edges/door_sites.py doors_of()): each threshold lies at its room's floor (doors.hold()), which "
                             "bake/tools/verify.py reads back (doors.faults())", "list": list(door_list), "held": door_report}
    meta["surface"]["water"]["steps"] = len(doc["steps"])
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    lap("world.json")
    if guard.restored:
        print("planes and faces: cave mouths' land put back after %s" % ", ".join("%s %d" % kv for kv in sorted(guard.restored.items())), flush=True)
    sheets.done(lambda m: print("planes and faces: " + m, flush=True))
    if store is not None:
        print("planes and faces: join pieces (%s): %s" % (store, ", ".join("%s %s" % (name, p.done()) for name, p in opened)), flush=True)
    print("planes and faces:" + clock.line("join (steps between reaches, sheet beds, pits, doors, banks, land, decks, water verdicts)"), flush=True)
    return {"steps_added": dict(added), "spikes_added": added_spikes.steps, "sheet_bed_lowered": lowered, "pits": pit_report, "banks": {k: v for k, v in bank_report.items() if k != "cells"}, "doors": door_report, "mouth_land": mouths_report, "mouths_held": dict(guard.restored), "faces_held": dict(faces.restored), "land_under_decks": under_decks, "walked_beds_raised": walked_raised, "bank_backs": backs, "side_land": {k: v for k, v in land_report.items() if k not in ("still_steep", "steep_pairs")},
            "socket_fails": [[g, f["rule"], f["room"], f["detail"]] for g, f in socket_fails],
            "closed_side_banks": None if banks is None else {k: (v if k != "banked" else len(v)) for k, v in banks.items()}}
