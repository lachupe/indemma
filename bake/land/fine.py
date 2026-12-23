"""The fine grid's field: the coarse land upsampled (FineLand), the rooms' floors, bands and sides stamped on it (fine_field()),
height.bin derived from it (derived_coarse()) and the client's natural places (natural_places()).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import collections

import numpy as np

from bake.shared.grid import (BAND_OF_KIND, CLIFF_WORDS_FROM, FINE, FLAT_UNDER, SIDE_DIRS, SIDE_LETTERS, STEEP_MIN, STEP_MAX, Upsampler, east_cells,
                       fine_dims, fine_points, north_cells, rects_overlap)
from bake.inputs import core_claims
from bake.shared.noise import value_noise
from bake.inputs.rect_points import rect_of
from bake.shared import dry_ground, vocab
from bake.inputs.miniature_levels import on_ground


# ---------------------------------------------------------------------------------------------------------------
# The fine grid (docs/tasks/archive/height-field/SPEC.md sections 1 and 3, FEAT.55 step 1): its constants and conversions (FINE, fine_dims(),
# fine_points() ...) are in bake/shared/grid.py.
class FineLand(Upsampler):
    """The coarse surface upsampled bilinearly to the fine grid (texel centres, clamped at the box's edge), float32 as the land is kept
    (bake/shared/grid.py Upsampler)."""

    def __init__(self, box, coarse, texels):
        super().__init__(box, coarse, texels, np.float32)


def land_with_detail(land, water, detail, chunk=256, mountain=None):
    """The whole fine grid as float32: the upsample, plus the land's own detail (surface_math.detail_of(): broad swells everywhere,
    the mountains' field `mountain` (bake/mountain/field.py) or else the old crests, none on water, beside water only upwards)."""
    from bake.shared.surface_math import detail_of
    box = land.box
    columns, rows = fine_dims(box)
    out = np.empty((rows, columns), np.float32)
    east = east_cells(box, np.arange(columns))
    x = (east * 16.0)[None, :]
    for j0 in range(0, rows, chunk):
        j1 = min(rows, j0 + chunk)
        h = land.block(j0, j1, 0, columns)
        if detail:
            wet_water = land.block(j0, j1, 0, columns, water)
            north = (north_cells(box, np.arange(j0, j1)) * 16.0)[:, None]
            relief = mountain.block(j0, j1, 0, columns) if mountain is not None else None
            h = h + detail * detail_of(h, wet_water, x, north, relief)
        out[j0:j1] = h
    return out


def side_kinds(f, across, room, joined, climb_only, words):
    """The kind code (0 flat, 1 slope, 2 steep, 3 cliff) of a side at each of its points: SPEC section 3 with round 3's rule. `across` is
    the floor of the room across or the land there, `room` says it is a room, `joined` and `climb_only` say whether an
    exit joins the two rooms there. A side crossed by a compass exit (a walked side) is never a cliff: slope, or steep at the most (the
    cliff words of the room, and a drop over the climb limit, make a cliff only of a side without such an exit). `words` marks the sides
    the room's cliff words apply to (fine_field(): the unjoined side with the biggest drop)."""
    d = np.abs(f - across)
    walked = joined & ~climb_only
    cliff = room & ~walked & ((words & (d >= CLIFF_WORDS_FROM)) | (d > STEP_MAX))
    steep = room & walked & (d > STEEP_MIN)
    kind = np.ones(d.shape, np.int8)
    kind[steep] = 2
    kind[cliff] = 3
    kind[d < FLAT_UNDER] = 0
    return kind


def fine_field(box, coarse, texels, water, specs, detail=1.0, mountain=None):
    """The fine grid. `coarse`: the final coarse surface (rows x columns, float32, `texels` to a cell); `water`: the
    classes' water channel in 0..1 on the same texels (or None); `specs`: one dict per room to stamp, {"id", "rect"
    (cells), "f" (float16-exact), "words" (bool), "exits" ({direction: {target id: climb only?}}), and "aloft" (True: a room up a tree, its floor a row of the answer and
    no part of the land: it owns no point, no neighbour takes a band to it, the grid there is the land round it)}.
    Returns (float16 array rows x columns north to south, rooms {id: {"floor", "sides", "core", "inset"}}, overlaps
    [[smaller, larger], ...])."""
    columns, rows = fine_dims(box)
    land = FineLand(box, coarse.astype(np.float32), texels)
    water_c = None if water is None else water.astype(np.float32)
    grid = land_with_detail(land, water_c, detail if water_c is not None else 0.0, mountain=mountain)
    owner = np.full((rows, columns), -1, np.int32)
    blocks = []
    for spec in specs:
        # (at least MIN_SIDE a side; neighbours whose widened blocks share points both stand on them: bake/inputs/core_claims.py)
        blocks.append(core_claims.stand_block(fine_points(spec["rect"], box), spec["rect"], box, columns, rows))
    order = sorted((k for k in range(len(specs)) if not specs[k].get("aloft")), key=lambda k: -((blocks[k][1] - blocks[k][0]) * (blocks[k][3] - blocks[k][2])))
    overlaps = set()
    for k in order:
        i0, i1, j0, j1 = blocks[k]
        view = owner[j0:j1, i0:i1]
        for other in np.unique(view):
            if other >= 0 and other != k:
                overlaps.add((specs[k]["id"], specs[int(other)]["id"]))
        view[:] = k
    floors = np.array([spec["f"] for spec in specs], np.float32)
    ids = [spec["id"] for spec in specs]
    index_of = {spec["id"]: k for k, spec in enumerate(specs)}
    info = {}
    rims = []
    for k, spec in enumerate(specs):
        i0, i1, j0, j1 = blocks[k]
        ni, nj = i1 - i0, j1 - j0
        f = floors[k]
        if spec.get("aloft"):
            info[spec["id"]] = {"floor": float(f), "sides": SIDE_LETTERS[0] * 4, "core": [i0, i1, j0, j1], "inset": [0, 0, 0, 0]}
            continue
        # per side: (neighbour owner along the edge, outside points)
        sides = {}
        raw = {}
        for letter, direction in SIDE_DIRS:
            if letter == "w":
                line_j, line_i = np.arange(j0, j1), np.full(nj, i0 - 1)
            elif letter == "e":
                line_j, line_i = np.arange(j0, j1), np.full(nj, i1)
            elif letter == "n":
                line_j, line_i = np.full(ni, j0 - 1), np.arange(i0, i1)
            else:
                line_j, line_i = np.full(ni, j1), np.arange(i0, i1)
            inside = (line_j >= 0) & (line_j < rows) & (line_i >= 0) & (line_i < columns)
            cj, ci = np.clip(line_j, 0, rows - 1), np.clip(line_i, 0, columns - 1)
            nb = np.where(inside, owner[cj, ci], -1)
            across = np.where(nb >= 0, floors[np.maximum(nb, 0)], np.nan).astype(np.float32)
            # A bank meets the deck of the bridge over the room across, not that room's bed (fine_stage(), settle_surface()).
            over = spec.get("across")
            if over:
                for other in np.unique(nb[nb >= 0]):
                    value = over.get(ids[int(other)])
                    if value is not None:
                        across[nb == other] = value
            outside_land = land.at(cj, ci)
            fa = np.where(nb >= 0, across, np.where(inside, outside_land, f))
            joined = np.zeros(nb.shape, bool)
            climb = np.zeros(nb.shape, bool)
            exits = spec["exits"].get(direction, {})
            # The end of a bridge: this side leads to a deck that stands flat at `ramp`; the band rises (or falls) the whole way to
            # it, so the road meets the deck's end (the user, 2026-10-17, SPEC decisions after the spec 4).
            ramp = (spec.get("ramp") or {}).get(letter)
            if ramp is not None:
                fa = np.full(nb.shape, ramp, np.float32)
                joined[:] = True
            if exits:
                for other in np.unique(nb[nb >= 0]):
                    only = exits.get(ids[int(other)])
                    if only is not None:
                        joined[nb == other] = True
                        climb[nb == other] = only
            raw[letter] = (nb, fa, joined, climb, inside, ramp)
            sides[letter] = (nb, fa, None, inside, line_j, line_i)
        # The kinds, once every side's drop is known: the room's cliff words apply to the side facing the biggest drop among those no
        # compass exit crosses (round 3, item 5: "Base of a Cliff" made every side of a trail room a cliff, rock walls on the walked line).
        word_side = None
        if spec["words"]:
            best = 0.0
            for letter, _ in SIDE_DIRS:
                nb_w, fa_w, joined_w, climb_w, inside_w, ramp_w = raw[letter]
                free = inside_w & ~(joined_w & ~climb_w)
                if free.any():
                    drop = float(np.abs(f - fa_w)[free].max())
                    if drop > best:
                        best, word_side = drop, letter
        for letter, _ in SIDE_DIRS:
            nb, fa, joined, climb, inside, ramp = raw[letter]
            kind = side_kinds(f, fa, nb >= 0, joined, climb, np.full(nb.shape, letter == word_side))
            if ramp is not None:
                kind = np.where(kind == 0, 0, np.minimum(kind, 2))      # a ramp is never a cliff: the deck is built to meet it
            sides[letter] = (nb, fa, kind, inside, sides[letter][4], sides[letter][5])
        # the band
        shape = (nj, ni)
        best = np.zeros(shape, np.float32)
        total = np.zeros(shape, np.float32)
        count = np.zeros(shape, np.float32)
        cliff_best = np.zeros(shape, bool)
        letters = ""
        candidates = []
        for letter, direction in SIDE_DIRS:
            nb, fa, kind, inside, line_j, line_i = sides[letter]
            axis_n = ni if letter in "we" else nj
            cap = max(0, (axis_n - 2) // 2)
            width_of = np.minimum(np.array(BAND_OF_KIND, np.int64)[kind], cap)
            width_of[~inside] = 0
            letters += SIDE_LETTERS[int(kind.max())] if kind.size else "F"
            e = fa if (spec.get("ramp") or {}).get(letter) is not None else (f + fa) / 2.0
            along = width_of.shape[0]
            if letter in "we":
                steps = np.arange(ni)[None, :]
                depth = steps if letter == "w" else (ni - 1 - steps)
                u = width_of[:, None] - depth
            else:
                steps = np.arange(nj)[:, None]
                depth = steps if letter == "n" else (nj - 1 - steps)
                u = width_of[None, :] - depth
                u = np.broadcast_to(u, shape)
            band = u >= 1
            if not band.any():
                continue
            # A ramp (the end of a bridge) reaches the deck's height at the band's last point: u / B, not u / (B + 0.5).
            reach = 0.0 if (spec.get("ramp") or {}).get(letter) is not None else 0.5
            t = np.where(band, u / (width_of_b(width_of, letter, shape) + reach), 0.0).astype(np.float32)
            e_b = e[:, None] if letter in "we" else e[None, :]
            value = f + (np.broadcast_to(e_b, shape) - f) * t
            is_cliff = np.zeros(shape, bool)
            cliff_edge = (kind == 3) & (width_of >= 1)
            if cliff_edge.any():
                if letter in "we":
                    alongc, edge_id = line_j.astype(np.float64), float(i0 if letter == "w" else i1)
                    wander = value_noise(alongc / 3.0, np.full(alongc.shape, edge_id * 0.71 + 3.3))
                else:
                    alongc, edge_id = line_i.astype(np.float64), float(j0 if letter == "n" else j1)
                    wander = value_noise(alongc / 3.0, np.full(alongc.shape, edge_id * 0.71 + 41.7))
                s = np.where(wander < 0.38, 0, np.where(wander > 0.62, 2, 1))
                first = letter in "es"
                takes_other = (s == 0) if first else (s == 2)
                step_value = np.where(takes_other, fa, f)
                step_b = step_value[:, None] if letter in "we" else step_value[None, :]
                outer = band & (u == 1)
                cliff_cells = outer & np.broadcast_to(cliff_edge[:, None] if letter in "we" else cliff_edge[None, :], shape)
                value = np.where(cliff_cells, np.broadcast_to(step_b, shape), value)
                t = np.where(cliff_cells, 1.0, t)
                # a cliff's band is the step itself: no slope beyond its one point
                is_cliff = cliff_cells
            # Between two stamped rooms the band stays within their two floors, detail included (round 3, item 7): the bounds of this side.
            lo_side = np.where(nb >= 0, np.minimum(f, fa), -np.inf).astype(np.float32)
            hi_side = np.where(nb >= 0, np.maximum(f, fa), np.inf).astype(np.float32)
            lo_b = lo_side[:, None] if letter in "we" else lo_side[None, :]
            hi_b = hi_side[:, None] if letter in "we" else hi_side[None, :]
            candidates.append((t, value.astype(np.float32), is_cliff, np.broadcast_to(lo_b, shape), np.broadcast_to(hi_b, shape)))
        info[spec["id"]] = {"floor": float(f), "sides": letters, "core": None, "inset": None}
        if candidates:
            T = np.stack([c[0] for c in candidates])
            H = np.stack([c[1] for c in candidates])
            C = np.stack([c[2] for c in candidates])
            LO = np.stack([c[3] for c in candidates])
            HI = np.stack([c[4] for c in candidates])
            tmax = T.max(0)
            tie = (T == tmax) & (tmax > 0)
            n_tie = np.maximum(tie.sum(0), 1)
            h = (H * tie).sum(0) / n_tie
            is_cliff = (C & tie).any(0)
            base = land.block(j0, j1, i0, i1)
            noise = grid[j0:j1, i0:i1] - base
            # the winning sides' bounds (a tie: the tightest of them)
            lo = np.where(tie, LO, -np.inf).max(0)
            hi = np.where(tie, HI, np.inf).min(0)
            textured = h + np.where(is_cliff, 0.0, noise * tmax)
            textured = np.where(is_cliff | (lo > hi), textured, np.clip(textured, lo, hi))
            block = np.where(tmax > 0, textured, f)
        else:
            block = np.full(shape, f, np.float32)
        mine = owner[j0:j1, i0:i1] == k
        grid[j0:j1, i0:i1][mine] = block[mine]
        # The end of a bridge: the first line of points past the band, in the deck's cell, stands at the deck's height too (an abutment
        # under the deck's end), so that a body crossing from the band to the deck is never blended with the bed below
        # (under_bridge_smoke). The cell is owned by no room, or by the river under the bridge (`across`); it is done after every
        # room is stamped (below), as a room stamped later would take the points back.
        for letter, _ in SIDE_DIRS:
            ramp = (spec.get("ramp") or {}).get(letter)
            if ramp is not None:
                rims.append((letter, sides[letter], ramp, set((spec.get("across") or {}).keys())))
        # the floor's core: what no band reaches (SPEC: flat to 0)
        inset = []
        for letter, _ in SIDE_DIRS:
            nb, fa, kind, inside, *_ = sides[letter]
            axis_n = ni if letter in "we" else nj
            cap = max(0, (axis_n - 2) // 2)
            inset.append(int(np.minimum(np.array(BAND_OF_KIND, np.int64)[kind], cap)[inside].max()) if inside.any() else 0)
        info[spec["id"]]["inset"] = inset
        info[spec["id"]]["core"] = [i0 + inset[3], i1 - inset[1], j0 + inset[0], j1 - inset[2]]
    for letter, (nb_r, _fa, _kind, inside_r, line_j, line_i), ramp, rivers in rims:
        take = inside_r & ((nb_r < 0) | np.isin(nb_r, [index_of[r] for r in rivers if r in index_of]))
        if take.any():
            grid[line_j[take], line_i[take]] = ramp
    fine = grid.astype(np.float16)
    return fine, info, sorted([list(pair) for pair in overlaps])


def width_of_b(width_of, letter, shape):
    """The band width at each point of the block, along its side."""
    return np.broadcast_to(width_of[:, None] if letter in "we" else width_of[None, :], shape)


def stamped_rooms(rooms, in_spaces, realised):
    """{map id: rect in cells} of the rooms the fine grid stamps: the world's rooms of storey 0 (rect_of()), and the
    realised miniature rooms of storey 0 at their drawn rects (SPEC section 3), but a room under the water (under_water_of():
    no part of the land, its room of water owns the cell)."""
    drawn = _drawn_rooms(rooms, in_spaces, realised)
    under = _under_water(rooms, realised, drawn)
    return {i: rect for i, rect in drawn.items() if i not in under}


def under_water_of(rooms, in_spaces, realised):
    """{room: the room of water it lies under} (_under_water()) of the rooms of storey 0 the layout draws."""
    return _under_water(rooms, realised, _drawn_rooms(rooms, in_spaces, realised))


def _drawn_rooms(rooms, in_spaces, realised):
    drawn = {}
    for room_id, room in rooms.items():
        if room_id in realised:
            if int(realised[room_id][4]) == 0:
                drawn[room_id] = tuple(realised[room_id][:4])
        elif room["z"] == 0 and room_id not in in_spaces:
            drawn[room_id] = rect_of(room)
    return drawn


UNDER_THE_WATER = tuple(t for t in vocab.terrain("water_and_under") if t not in vocab.terrain("water"))   # UNDERWATER


def _under_water(rooms, realised, stamped):
    """{room: the room of water it lies under} of the realised rooms of storey 0 under the water (terrain UNDERWATER) whose drawn rect lies
    on a stamped room of water's (110719 Sunken Wreck on 110683 Shallow Gulf's cell): no part of the land. The grid does not stamp them
    (the water's room owns its cell, the water bake its bed); heights.json rows them at the water's level and their offset under it
    (miniature_levels.off_storey_rows(), water_verdict.levels()) and the water bake lets its bed down to them (water_bake.water_reaches())."""
    water = {i: r for i, r in stamped.items() if (rooms.get(i) or {}).get("terrain") in vocab.terrain("water")}
    out = {}
    for room_id, rect in stamped.items():
        if room_id not in realised or (rooms.get(room_id) or {}).get("terrain") not in UNDER_THE_WATER:
            continue
        hosts = [i for i, r in water.items() if _overlap(rect, r) > 0.5 * rect[2] * rect[3]]
        if hosts:
            out[room_id] = max(hosts, key=lambda i: (_overlap(rect, water[i]), -int(i)))
    return out


def water_of_the_land(rooms, realised, offsets):
    """The realised rooms of water of storey 0 (terrain in vocab water) that stand on their space's ground (miniature_levels.on_ground(): its `lift` within LIFT_OFF_LAND,
    found.json `levels`): the water's, not a miniature's (110683 Shallow Gulf, the Log Jam in the Anduin). The surface plates each as any room of
    water (a blob, no terrace), the water bake takes it into its reaches and the floor stage levels it (hand.water_floors()). A room of water
    lifted off its ground or sunk under it (a grotto up a cliff face, the river of a valley hidden in a ridge) stands off the land and stays its
    miniature's built floor."""
    out = set()
    for room_id, rect in realised.items():
        room = rooms.get(room_id)
        if room is None or int(rect[4]) != 0 or room.get("terrain") not in vocab.terrain("water"):
            continue
        if on_ground(offsets.get(room_id)):
            out.add(room_id)
    return out


def _overlap(a, b):
    """The area two rects (west, south, width, height) share."""
    return max(0.0, min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0])) * max(0.0, min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1]))


def natural_places(rooms):
    """{room id: the terrain its floor is laid as} of the natural places: the client's (PlaceFloor, the one owner of the rule:
    INDOORS under rock, a cave's mouth in the open, a built name under a stated open sky, a way over the water), as
    bake/room_rules/settle_input.py hands them and attach_natural() put them on the rooms (`natural`). No copy of the rule here (BAKE.5)."""
    return {room_id: room["natural"] for room_id, room in rooms.items() if room.get("natural")}


def attach_natural(rooms, settle):
    """Put the client's natural places (settle_input.py's `natural`) on `rooms` as each room's `natural`. A room MUME calls water that a line
    states dry (`dry`: a reading's or the hand's `water_dry`) is land to the whole bake: its `terrain` is its natural place, its `dry_ground`
    "land" or "bed" (a river's dry bed), its `map_terrain` what the map calls it. Another room of water over a natural place on land keeps its
    terrain. Returns how many; 0 without a settle input (the bake then lays every room as its map terrain). A settle input made before `dry`
    stops the bake (ValueError)."""
    if not settle:
        return 0
    natural = settle.get("natural") or {}
    dry = dry_ground.of_settle(settle, lambda room_id: (rooms.get(room_id) or {}).get("terrain"))
    count = 0
    for room_id, terrain in natural.items():
        if str(room_id) in rooms:
            rooms[str(room_id)]["natural"] = str(terrain)
            count += 1
    for room_id, row in dry.items():
        rooms[room_id].update(map_terrain=rooms[room_id]["terrain"], terrain=row["terrain"], dry_ground=row["ground"])
    return count


def attach_deck_fronts(rooms, settle):
    """Put the client's deck rooms (settle_input.py's `deck_fronts`: MapPresentation.waterfront_deck(), the one owner of room.deck, FIX.807)
    on `rooms` as each room's `deck_front` (MapPresentation.deck_over_water(): pier, jetty, dock, landing, vessel or wharf). Returns how
    many; 0 without a settle input. A settle input made before the key stops the bake (ValueError): every deck would vanish silently."""
    if not settle:
        return 0
    if "deck_fronts" not in settle:
        raise ValueError("settle_input has no `deck_fronts` (made before FIX.807): run step 4 again")
    fronts = settle["deck_fronts"] or {}
    count = 0
    for room_id, kind in fronts.items():
        if str(room_id) in rooms:
            rooms[str(room_id)]["deck_front"] = str(kind)
            count += 1
    return count


def attach_built_floors(rooms, settle):
    """The rooms the hand gives a built floor (settle_input.py's `built_floors`), each with `built_floor`. Returns how many."""
    built = [rooms[str(rid)] for rid in (settle or {}).get("built_floors") or () if str(rid) in rooms]
    for room in built:
        room["built_floor"] = True
    return len(built)


def attach_house_floors(rooms, settle):
    if not settle:
        return 0
    floors = settle.get("house_floors") or ()
    count = 0
    for room_id in floors:
        if str(room_id) in rooms:
            rooms[str(room_id)]["house_floor"] = True
            count += 1
    return count


def realised_over_cellars(realised):
    """The realised rooms of storey 0 over a realised room of a lower storey (a miniature with a cellar, which keeps its own ground in the game:
    LayoutLand.miniature_on_land()): their terraces are not the land's (bake/surface/owned_cells.py)."""
    low = [r for r in realised.values() if int(r[4]) < 0]
    out = []
    for i, r in realised.items():
        if int(r[4]) != 0:
            continue
        if any(rects_overlap(r, q) for q in low):
            out.append(i)
    return sorted(out, key=int)
