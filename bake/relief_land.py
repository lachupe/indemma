"""The land the relief reading stands: the summits raised, relief_land() and the sign rule on one exit (exit_verdict())
(moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B3), which re-exports every name)."""
from __future__ import annotations

import collections
import math

from bake.grid import cell_texels_of, chamfer, gauss_blur, smooth_step, window_extreme
from bake.knowledge import sign_of


def raise_summits(surface, prior, hard, soft, region, cues, box, width, rows, texels, options):
    """The relief reading's high and low points beside rooms ("a peak towers to the north"; a peak room whose summit
    stands beside it) put into the land `surface`, in place. A point pinned in the land would stand as a needle and
    a round bell reads as a cone, so each takes the heightmap's own shape: the most prominent top (for a low point,
    the deepest hollow) of the heightmap `prior` within `summit_search` cells is found, its shape within
    `summit_reach` cells -- the heightmap over its lowest point there, as a share of the top's -- is laid with its
    top on the cue's cell, faded to nothing at the reach, and scaled so that the cell reaches the cue's height.
    Where the heightmap has no relief there (under `summit_relief`), the fade alone is the shape.
    `hard`: the texels of rooms (never moved); `soft`: those right beside them, which take a share growing with
    their distance from a room; nothing outside `region` moves. Where several meet, the highest rise and the
    deepest cut count. Returns the report: how many were laid, by which shape, the largest rise and cut."""
    reach = max(1.0, float(options["summit_reach"]) * texels)
    search = int(options["summit_search"]) * texels
    span = int(math.ceil(reach))
    rise, cut = {}, {}
    laid = {"points": 0, "by_the_heightmaps_shape": 0, "by_the_fade_alone": 0, "nothing_to_add": 0, "outside_the_land": 0}
    for cue in cues:
        x, y = cue["at"]
        ci, cj = (x - box["west"]) * texels + (texels - 1) / 2.0, (box["north"] - y) * texels + (texels - 1) / 2.0
        i0, j0 = int(round(ci)), int(round(cj))
        if not (span + search <= i0 < width - span - search and span + search <= j0 < rows - span - search):
            laid["outside_the_land"] += 1
            continue
        own = [(box["north"] - y) * texels * width + dj * width + (x - box["west"]) * texels + di for dj in range(texels) for di in range(texels)]
        amount = cue["height"] - sum(surface[index] for index in own) / len(own)
        amount = max(-float(options["hollow_most"]), min(float(options["summit_most"]), amount))
        low_point = cue["kind"] == "low"
        if (amount >= -0.5) if low_point else (amount <= 0.5):
            laid["nothing_to_add"] += 1
            continue
        # The heightmap's own top (or hollow) near the cue.
        best = None
        for dj in range(-search, search + 1):
            for di in range(-search, search + 1):
                if di * di + dj * dj > search * search:
                    continue
                value = prior[(j0 + dj) * width + i0 + di]
                if best is None or (value < best[0] if low_point else value > best[0]):
                    best = (value, i0 + di, j0 + dj)
        top, ti, tj = best
        patch = {}
        for dj in range(-span, span + 1):
            for di in range(-span, span + 1):
                r = math.hypot(di, dj) / reach
                if r < 1.0:
                    patch[(di, dj)] = (prior[(tj + dj) * width + ti + di], math.cos(0.5 * math.pi * r) ** 2)
        base = max(v for v, _ in patch.values()) if low_point else min(v for v, _ in patch.values())
        relief = abs(top - base)
        own_shape = relief >= options["summit_relief"]
        laid["by_the_heightmaps_shape" if own_shape else "by_the_fade_alone"] += 1
        field = {}
        for (di, dj), (value, fade) in patch.items():
            index = (j0 + dj) * width + i0 + di
            if index in hard or index not in region:
                continue
            share = fade * (min(1.0, max(0.0, abs(value - base) / relief)) if own_shape else 1.0)
            if index in soft:
                share *= soft[index]
            if share > 0.0:
                field[index] = share
        most = max((field.get(index, 0.0) for index in own), default=0.0)
        if most <= 0.02:
            laid["nothing_to_add"] += 1
            continue
        scale = amount / max(most, 0.5)                  # the cue's own cell reaches its height, twice the amount at most
        target = cut if low_point else rise
        for index, share in field.items():
            value = max(amount, scale * share) if low_point else min(amount, scale * share)
            if (value < target.get(index, 0.0)) if low_point else (value > target.get(index, 0.0)):
                target[index] = value
        laid["points"] += 1
    for index, value in rise.items():
        surface[index] += value
    for index, value in cut.items():
        surface[index] += value
    laid["texels_raised"] = len(rise)
    laid["texels_cut"] = len(cut)
    laid["largest_rise"] = round(max(rise.values(), default=0.0), 2)
    laid["deepest_cut"] = round(-min(cut.values(), default=0.0), 2)
    return laid


def relief_land(old, prior, fixed, seeds, width, rows, texels, options, frame, cues, box, water_cells):
    """The land of an area the relief reading stood ("prior": "relief"; docs/current/map-knowledge.md, "The relief reading"), laid into
    the surface `old` round the texels `seeds` as area_land() does, within `relief_reach` cells of them.

    The heightmap's crest lies cells away from MUME's, but its fins and crags are right anywhere: so the land takes
    the heightmap's SHAPE and the reading's FRAME. At every texel q is how high the heightmap stands between its
    own low and high within `frame_radius` cells (0 a valley floor, 1 a ridge); F and S are the reading's floor and
    summit level there, spread from its rooms (`frame`: [(x, y, floor, summit)], a blur of `frame_blur` cells); and
    the target is T = F + q (S - F): the heightmap's ridges, as high and as low as the zone says, where the zone
    says. Beside rooms the land is the rooms' own: B, a membrane of the fixed texels (`fixed`: the rooms, the gaps
    of roads and rivers, the footprints), and land = B + w (T - B) with w rising from nothing at a room to the
    whole over `near_cells` cells. Towards the region's rim the frame turns into the heightmap's own (F to its
    low, S to its high: T becomes the heightmap), and the land into the old land, over `rim_cells` cells counted
    from the OUTSIDE -- not from the rooms, so a pocket between sparse rooms keeps the reading's frame.

    The reading's high points beside rooms (`cues`: [{"at", "height", "kind", "room": (x, y, height)}]) are no
    longer one cell from their room: each is sited in the empty cell of its direction's cone, up to `summit_far`
    cells out, with the most room round it, stands higher the further out it is, and lifts T by a tent
    `summit_width` cells wide; sites within `ridge_join` cells are joined by a crest that sags between them (a
    minimum spanning tree; no crest over water, none along rooms): ridges and massifs. A cue with no room for a
    mountain (only one-cell gaps) lays nothing: it is counted as said by the rooms that stand higher that way, or
    as a crag for a prop. Low points cut a hollow the same way. A last clamp keeps the land within a face's reach
    of every room near it (never the surface itself: it is counted).
    Returns (surface, the region's texels in row order, the membrane's last change, the report)."""
    reach = int(options["relief_reach"] * texels)
    distance = {index: 0 for index in seeds}
    frontier = sorted(seeds)
    for d in range(1, reach + 1):
        reached = []
        for index in frontier:
            x, y = index % width, index // width
            for ny in (y - 1, y, y + 1):
                if not 0 <= ny < rows:
                    continue
                for nx in (x - 1, x, x + 1):
                    if 0 <= nx < width:
                        other = ny * width + nx
                        if other not in distance:
                            distance[other] = d
                            reached.append(other)
        frontier = reached
    region = sorted(index for index, d in distance.items() if d < reach)
    if not region:
        return old, [], 0.0, {"texels": 0}
    inside = set(region)
    radius = int(round(options["frame_radius"] * texels))
    pad = radius + int(math.ceil(3 * 1.5 * texels)) + 1
    xs = [index % width for index in region]
    ys = [index // width for index in region]
    x0, x1 = max(0, min(xs) - pad), min(width - 1, max(xs) + pad)
    y0, y1 = max(0, min(ys) - pad), min(rows - 1, max(ys) + pad)
    wide, deep = x1 - x0 + 1, y1 - y0 + 1
    count = wide * deep

    def local(index):
        return (index // width - y0) * wide + (index % width - x0)

    def texel(k):
        return (y0 + k // wide) * width + x0 + k % wide

    shape = [prior[texel(k)] for k in range(count)]
    low = gauss_blur(window_extreme(shape, wide, deep, radius, min), wide, deep, 1.5 * texels)
    high = gauss_blur(window_extreme(shape, wide, deep, radius, max), wide, deep, 1.5 * texels)
    held = {local(index): value for index, value in fixed.items() if x0 <= index % width <= x1 and y0 <= index // width <= y1}
    from_rooms = [value / texels for value in chamfer(set(held), wide, deep)]           # in cells
    from_outside = [value / texels for value in chamfer({k for k in range(count) if texel(k) not in inside}, wide, deep)]
    # The reading's frame, spread from its rooms.
    mass, floor_sum, summit_sum = [0.0] * count, [0.0] * count, [0.0] * count
    for x, y, floor, summit in frame:
        for index in cell_texels_of(x, y, box, texels, width):
            if x0 <= index % width <= x1 and y0 <= index // width <= y1:
                k = local(index)
                mass[k] += 1.0
                floor_sum[k] += floor
                summit_sum[k] += summit
    sigma = float(options["frame_blur"]) * texels
    mass, floor_sum, summit_sum = (gauss_blur(grid, wide, deep, sigma) for grid in (mass, floor_sum, summit_sum))
    least = float(options["frame_band"])
    floor_of, summit_of, share = [0.0] * count, [0.0] * count, [0.0] * count
    rim = float(options["rim_cells"])
    thin = float(options["frame_thin"])
    for k in range(count):
        # Where the reading has no room near (less than a room's worth within the blur), the frame is the
        # heightmap's own: the land there is the heightmap, as it is beyond the rim.
        f = (floor_sum[k] + thin * low[k]) / (mass[k] + thin)
        s = (summit_sum[k] + thin * high[k]) / (mass[k] + thin)
        s = max(s, f + least)
        m = 1.0 - smooth_step(from_outside[k] / rim)               # 1 at the rim: the heightmap's own frame
        floor_of[k] = f + (low[k] - f) * m
        summit_of[k] = s + (high[k] - s) * m
        share[k] = m
    q = [min(1.15, max(-0.1, (shape[k] - low[k]) / max(high[k] - low[k], least))) for k in range(count)]
    target = [floor_of[k] + q[k] * (summit_of[k] - floor_of[k]) for k in range(count)]
    # Round 4: the fins. T carries the heightmap's detail at the reading's band over the heightmap's own (about 0.6
    # here), and the heightmap under these rooms is the broad saddle of a pass, half as finned as the range round
    # it. So the detail itself (the heightmap less its blur) is added until it stands fin_gain times its own height
    # where the reading says mountains: the same fins, where the heightmap has them, as sharp as the range's.
    fin_gain = float(options.get("fin_gain", 0.0))
    fins = [0.0] * count
    if fin_gain > 0.0:
        smooth = gauss_blur(shape, wide, deep, float(options["fin_sigma"]) * texels)
        band_low, band_high = (float(v) for v in options["fin_band"])
        limit, valley, over = float(options["fin_limit"]), float(options["fin_floor"]), float(options["summit_over"])
        highest = max((summit for _, _, _, summit in frame), default=math.inf)     # the zone's top: the heightmap's
        wet = set()
        for x, y in water_cells:
            for index in cell_texels_of(x, y, box, texels, width):
                if x0 <= index % width <= x1 and y0 <= index // width <= y1:
                    wet.add(local(index))
        # How finned the heightmap is here: the spread of its detail within fin_spread cells. The gain is what
        # brings that to the range's own (fin_std), fin_gain at the most: a smooth saddle gets fins, a scarp that
        # is rough already is left as it is.
        detail = [shape[k] - smooth[k] for k in range(count)]
        rough = gauss_blur([d * d for d in detail], wide, deep, float(options["fin_spread"]) * texels)
        wanted = float(options["fin_std"])
        for k in range(count):
            if k in wet:
                continue
            band = summit_of[k] - floor_of[k]
            mountains = smooth_step((band - band_low) / max(band_high - band_low, 1e-9))
            carried = band / max(high[k] - low[k], least)
            gain = min(fin_gain, max(1.0, wanted / max(math.sqrt(max(rough[k], 0.0)), 1e-6)))
            more = 1.0 + (gain - 1.0) * mountains - carried
            if more > 0.0 and mountains > 0.0:
                fin = limit * math.tanh(more * (shape[k] - smooth[k]) / limit) * smooth_step(q[k] / valley)
                fin = min(fin, max(0.0, min(summit_of[k] + over, highest) - target[k]))
                fins[k] = fin
                target[k] += fin
    # B: the membrane of the fixed texels, held to the old land outside the region.
    value = [old[texel(k)] for k in range(count)]
    free = []
    for k in range(count):
        if k in held:
            value[k] = held[k]
        elif texel(k) in inside:
            x, y = k % wide, k // wide
            free.append((k, [n for n, ok in ((k - 1, x > 0), (k + 1, x < wide - 1), (k - wide, y > 0), (k + wide, y < deep - 1)) if ok]))
    omega = float(options["land_omega"])
    change = 0.0
    for _ in range(int(options["land_sweeps"])):
        change = 0.0
        for k, around in free:
            mean = 0.0
            for n in around:
                mean += value[n]
            step = omega * (mean / len(around) - value[k])
            value[k] += step
            if step > change or -step > change:
                change = abs(step)
        if change < 0.002:
            break
    near = float(options["near_cells"])
    weight = [smooth_step((from_rooms[k] - float(options.get("near_from", 0.25))) / near) for k in range(count)]

    # --- The summits and the hollows beside rooms, sited where there is room for them.
    def cell_k(x, y):
        """The local index of a cell's first texel, or None outside the box."""
        i, j = (x - box["west"]) * texels - x0, (box["north"] - y) * texels - y0
        return j * wide + i if 0 <= i < wide - texels and 0 <= j < deep - texels else None

    def cell_mean(grid, x, y):
        k = cell_k(x, y)
        return sum(grid[k + dj * wide + di] for dj in range(texels) for di in range(texels)) / (texels * texels)

    room_cells = set()
    for k in held:
        room_cells.add((box["west"] + (x0 + k % wide) // texels, box["north"] - (y0 + k // wide) // texels))
    laid = {"asked": len(cues), "sited": 0, "merged": 0, "said_by_the_rooms": 0, "crag_only": 0, "outside_the_land": 0,
            "nothing_to_add": 0, "hollows": 0, "ridges": 0, "ridges_dropped": 0}
    far = int(options["summit_far"])
    sites, hollows, towers = [], [], []
    for cue in cues:
        rx, ry, rh = cue["room"]
        ax, ay = cue["at"]
        ux, uy = ax - rx, ay - ry
        length = math.hypot(ux, uy)
        if length < 1e-9 or cell_k(rx, ry) is None:
            laid["outside_the_land"] += 1
            continue
        ux, uy = ux / length, uy / length
        low_point = cue["kind"] == "low"
        best = None
        higher_room = False
        for dx in range(-far, far + 1):
            for dy in range(-far, far + 1):
                k_cells = math.hypot(dx, dy)
                if not 1.0 <= k_cells <= far or (dx * ux + dy * uy) / k_cells < 0.7:
                    continue
                cx, cy = rx + dx, ry + dy
                k = cell_k(cx, cy)
                if k is None:
                    continue
                if (cx, cy) in room_cells:
                    if k_cells <= 3.0 and k in held and (rh - held[k] if low_point else held[k] - rh) >= 10.0:
                        higher_room = True
                    continue
                if texel(k) not in inside:
                    continue
                clear = cell_mean(from_rooms, cx, cy)
                rank = cell_mean(q, cx, cy)
                score = min(clear, 3.0) * 10.0 + (-10.0 if low_point else 10.0) * rank - 3.0 * k_cells
                if best is None or score > best[0]:
                    best = (score, cx, cy, k_cells, clear)
        if best is None or best[4] < float(options["summit_clear"]):
            # No room for a mountain there: the rooms that stand higher that way say it, or it is a crag.
            laid["said_by_the_rooms" if higher_room else "crag_only"] += 1
            towers.append({"room": [rx, ry], "kind": cue["kind"], "sited": None, "said_by_the_rooms": higher_room})
            continue
        _, cx, cy, k_cells, clear = best
        asked = abs(cue["height"] - rh)
        if low_point:
            depth = min(float(options["hollow_most"]), max(asked, 6.0))
            hollows.append({"at": (cx, cy), "depth": depth, "room": (rx, ry, rh)})
            laid["hollows"] += 1
            continue
        rise = min(float(options["summit_rise_most"]), max(float(options["summit_rise_least"]), asked + float(options["summit_gain"]) * (k_cells - 1.0)))
        top = min(rh + rise, cell_mean(summit_of, cx, cy) + float(options["summit_over"]))
        merged = False
        for site in sites:
            if math.hypot(site["at"][0] - cx, site["at"][1] - cy) <= 2.0:
                site["height"] = max(site["height"], top)
                site["rooms"].append((rx, ry, rh))
                merged = True
                break
        if merged:
            laid["merged"] += 1
        else:
            sites.append({"at": (cx, cy), "height": top, "rooms": [(rx, ry, rh)]})
            laid["sited"] += 1
    half = float(options["summit_width"]) * texels
    lift = {}
    # The land without the summits: the rooms' membrane beside them, the frame's land further out.
    ground = [value[k] + weight[k] * (target[k] - value[k]) for k in range(count)]
    for site in sites:
        cx, cy = site["at"]
        # What the summit adds is what it stands over the land there: the top reaches its height, no texel beside
        # it more (a lift of the target would overshoot where the land follows the target more closely).
        site["lift"] = max(0.0, site["height"] - cell_mean(ground, cx, cy))
        site["centre"] = ((cx - box["west"]) * texels - x0 + (texels - 1) / 2.0, (box["north"] - cy) * texels - y0 + (texels - 1) / 2.0)
    # The crests between neighbouring sites: a minimum spanning tree of the sites within `ridge_join` cells.
    join = float(options["ridge_join"])
    pairs = sorted((math.hypot(a["at"][0] - b["at"][0], a["at"][1] - b["at"][1]), i, j)
                   for i, a in enumerate(sites) for j, b in enumerate(sites) if i < j)
    group = list(range(len(sites)))

    def find(i):
        while group[i] != i:
            group[i] = group[group[i]]
            i = group[i]
        return i

    segments = []
    for length, i, j in pairs:
        if length > join or find(i) == find(j):
            continue
        a, b = sites[i], sites[j]
        steps = max(2, int(math.ceil(length * 2)))
        crossed = [(int(round(a["at"][0] + (b["at"][0] - a["at"][0]) * t / steps)), int(round(a["at"][1] + (b["at"][1] - a["at"][1]) * t / steps)))
                   for t in range(steps + 1)]
        if any(cell in water_cells for cell in crossed) or sum(1 for cell in crossed if cell in room_cells) * 3 > len(crossed):
            laid["ridges_dropped"] += 1
            continue
        group[find(i)] = find(j)
        segments.append((a, b))
        laid["ridges"] += 1
    span = int(math.ceil(half))

    tops = {}       # round 4: the height of the summit a texel's lift belongs to; the lift takes no texel over it

    def raise_to(k, amount, top=math.inf):
        if amount > lift.get(k, 0.0):
            lift[k] = amount
        if top > tops.get(k, -math.inf):
            tops[k] = top

    for site in sites:
        ci, cj = site["centre"]
        for j in range(max(0, int(cj) - span), min(deep, int(cj) + span + 2)):
            for i in range(max(0, int(ci) - span), min(wide, int(ci) + span + 2)):
                r = math.hypot(i - ci, j - cj) / half
                if r < 1.0:
                    raise_to(j * wide + i, site["lift"] * (1.0 - r), site["height"])
    sag = float(options["ridge_sag"])
    for a, b in segments:
        (ai, aj), (bi, bj) = a["centre"], b["centre"]
        vx, vy = bi - ai, bj - aj
        along = vx * vx + vy * vy
        for j in range(max(0, int(min(aj, bj)) - span), min(deep, int(max(aj, bj)) + span + 2)):
            for i in range(max(0, int(min(ai, bi)) - span), min(wide, int(max(ai, bi)) + span + 2)):
                t = min(1.0, max(0.0, ((i - ai) * vx + (j - aj) * vy) / along))
                r = math.hypot(i - ai - t * vx, j - aj - t * vy) / half
                if r < 1.0:
                    crest = ((1.0 - t) * a["lift"] + t * b["lift"]) * (1.0 - sag * 4.0 * t * (1.0 - t))
                    raise_to(j * wide + i, crest * (1.0 - r), max(a["height"], b["height"]))
    cut = {}
    hollow_half = float(options["hollow_width"]) * texels
    hollow_span = int(math.ceil(hollow_half))
    for hollow in hollows:
        cx, cy = hollow["at"]
        ci, cj = (cx - box["west"]) * texels - x0 + (texels - 1) / 2.0, (box["north"] - cy) * texels - y0 + (texels - 1) / 2.0
        depth = hollow["depth"]
        for j in range(max(0, int(cj) - hollow_span), min(deep, int(cj) + hollow_span + 2)):
            for i in range(max(0, int(ci) - hollow_span), min(wide, int(ci) + hollow_span + 2)):
                r = math.hypot(i - ci, j - cj) / hollow_half
                if r < 1.0 and depth * (1.0 - r) > cut.get(j * wide + i, 0.0):
                    cut[j * wide + i] = depth * (1.0 - r)
    # --- The clamp: within a face's reach of every room near it.
    face, face_far = float(options["face_first"]), float(options["face_further"])
    clamp_reach = int(options["face_cells"]) * texels
    upper, lower = {}, {}
    for k, level in held.items():
        x, y = k % wide, k // wide
        for j in range(max(0, y - clamp_reach), min(deep, y + clamp_reach + 1)):
            for i in range(max(0, x - clamp_reach), min(wide, x + clamp_reach + 1)):
                n = j * wide + i
                if n in held:
                    continue
                cells = math.hypot(i - x, j - y) / texels
                if cells > options["face_cells"]:
                    continue
                give = face * cells if cells <= 1.0 else face + face_far * (cells - 1.0)
                if level + give < upper.get(n, math.inf):
                    upper[n] = level + give
                if level - give > lower.get(n, -math.inf):
                    lower[n] = level - give
    # --- The scarps (round 8): beside rooms a climb apart the land is the nearest room's level, not the membrane.
    scarp_least = float(options.get("scarp_least", 0.0))
    scarp_land, scarp_cells, scarp_tallest = {}, set(), 0.0
    if scarp_least > 0.0:
        power = float(options.get("scarp_power", 4.0))

        def beside(k):
            """The held texels within one cell of texel k: [(distance in texels, level)]."""
            x, y = k % wide, k // wide
            found = []
            for j in range(max(0, y - texels), min(deep, y + texels + 1)):
                for i in range(max(0, x - texels), min(wide, x + texels + 1)):
                    n = j * wide + i
                    if n in held and math.hypot(i - x, j - y) <= texels:
                        found.append((math.hypot(i - x, j - y), held[n]))
            return found

        def cell_of(k):
            """The cell a local texel lies in (the land's texels start on a cell's line)."""
            return ((k % wide + x0) // texels, (k // wide + y0) // texels)
        scarp_not = {(int(x) - box["west"], box["north"] - int(y)) for x, y in options.get("scarp_not", [])}
        for k, _ in free:
            near = beside(k)
            if len(near) < 2:
                continue
            spread_here = max(level for _, level in near) - min(level for _, level in near)
            if spread_here >= scarp_least and cell_of(k) not in scarp_not:
                scarp_cells.add(cell_of(k))
                scarp_tallest = max(scarp_tallest, spread_here)
        for k, _ in free:
            if cell_of(k) not in scarp_cells:
                continue
            near = beside(k)
            if not near:
                continue
            weights = [(1.0 / d ** power, level) for d, level in near]
            scarp_land[k] = sum(w * level for w, level in weights) / sum(w for w, _ in weights)
    surface = list(old)
    clamped = between = 0
    for k in range(count):
        index = texel(k)
        if index not in inside:
            continue
        if k in held:
            surface[index] = held[k]
            continue
        if k in scarp_land:
            surface[index] = scarp_land[k] + (old[index] - scarp_land[k]) * share[k]
            continue
        # On finned ground (round 4) a lift measured at the summit's own cell would carry a higher texel beside it
        # over the summit: none is lifted over the summit it belongs to.
        raised = min(lift.get(k, 0.0), max(0.0, tops.get(k, math.inf) - ground[k]))
        land = ground[k] + (raised - cut.get(k, 0.0)) * (1.0 - share[k])
        top, bottom = upper.get(k, math.inf), lower.get(k, -math.inf)
        if bottom > top:
            land = value[k]            # between two rooms a climb apart: the membrane, the face is theirs
            between += 1
        elif land > top or land < bottom:
            land = min(top, max(bottom, land))
            clamped += 1
        surface[index] = land + (old[index] - land) * share[k]
    # --- No needles (round 4): a top standing more than spire_most over everything a cell out is cut down to that,
    # and the texels between it and the ring with it. The range's own tops stand 8 over theirs in the median, 14
    # at the most; a fin is steep ACROSS, not all round.
    cut_spires = 0
    most = float(options.get("spire_most", 0.0))
    if most > 0.0:
        for _ in range(4):
            cut_now = 0
            for k, _ in free:
                x, y = k % wide, k // wide
                if not (2 * texels <= x < wide - 2 * texels and 2 * texels <= y < deep - 2 * texels) or share[k] >= 1.0:
                    continue
                here = surface[texel(k)]
                around, higher = -math.inf, False
                for dj in range(-texels, texels + 1):
                    for di in range(-texels, texels + 1):
                        level = surface[texel(k + dj * wide + di)]
                        if max(abs(di), abs(dj)) == texels:
                            around = max(around, level)
                        elif level > here:
                            higher = True
                if higher or here <= around + most:
                    continue
                for dj in range(-texels + 1, texels):
                    for di in range(-texels + 1, texels):
                        n = k + dj * wide + di
                        if n not in held and texel(n) in inside and surface[texel(n)] > around + most:
                            surface[texel(n)] = around + most
                cut_now += 1
            cut_spires += cut_now
            if not cut_now:
                break
    # --- What came of it, in numbers (the checks of docs/current/map-knowledge.md, "The relief reading").
    free_count = max(1, len(free))
    slopes, flat, away = [], 0, 0
    # Round 4: the same slope where the reading says MOUNTAINS (its band between floor and summit at fin_band's
    # upper end or more, the rim left out), two cells and more from rooms and in the cells right beside them:
    # what is held against the untouched range.
    mountain_band = float(options["fin_band"][1]) if "fin_band" in options else 50.0
    mountain, beside = [], []
    for k, _ in free:
        x, y = k % wide, k // wide
        if not (0 < x < wide - 1 and 0 < y < deep - 1):
            continue
        gx = (surface[texel(k + 1)] - surface[texel(k - 1)]) / 2.0
        gy = (surface[texel(k + wide)] - surface[texel(k - wide)]) / 2.0
        slope = math.hypot(gx, gy) * texels
        if share[k] < 0.5 and summit_of[k] - floor_of[k] >= mountain_band:
            if from_rooms[k] >= 2.0:
                mountain.append(slope)
            elif from_rooms[k] <= 1.0:
                beside.append(slope)
        if from_rooms[k] < 2.0:
            continue
        slopes.append(slope)
        away += 1
        flat += slope < 2.0
    slopes.sort()
    mountain.sort()
    beside.sort()

    def spread(values):
        if not values:
            return {"texels": 0}
        return {"texels": len(values), "p50": round(values[len(values) // 2], 1), "p90": round(values[int(len(values) * 0.9)], 1),
                "p99": round(values[int(len(values) * 0.99)], 1), "flatter_than_2": round(sum(1 for v in values if v < 2.0) / len(values), 3)}
    spires = 0
    worst_spire = 0.0
    for k, _ in free:
        x, y = k % wide, k // wide
        if not (2 * texels <= x < wide - 2 * texels and 2 * texels <= y < deep - 2 * texels):
            continue
        here = surface[texel(k)]
        top = True
        for dj in range(-2 * texels, 2 * texels + 1):
            for di in range(-2 * texels, 2 * texels + 1):
                if surface[texel(k + dj * wide + di)] > here:
                    top = False
                    break
            if not top:
                break
        if not top:
            continue
        around = max(surface[texel(k + dj * wide + di)] for dj in range(-texels, texels + 1) for di in range(-texels, texels + 1)
                     if max(abs(di), abs(dj)) == texels)
        worst_spire = max(worst_spire, here - around)
        spires += here - around > 16.0
    for cue in cues:
        if cue["kind"] == "low":
            continue
        rx, ry, rh = cue["room"]
        ux, uy = cue["at"][0] - rx, cue["at"][1] - ry
        length = math.hypot(ux, uy)
        if length < 1e-9:
            continue
        best = 0.0
        for dx in range(-8, 9):
            for dy in range(-8, 9):
                k_cells = math.hypot(dx, dy)
                if not 1.0 <= k_cells <= 8.0 or (dx * ux + dy * uy) / (k_cells * length) < 0.7:
                    continue
                k = cell_k(rx + dx, ry + dy)
                if k is None:
                    continue
                stands = max(surface[texel(k + dj * wide + di)] for dj in range(texels) for di in range(texels))
                best = max(best, (stands - rh) / (k_cells * 16.0))
        towers.append({"room": [rx, ry], "kind": cue["kind"], "ratio": round(best, 2)})
    ratios = sorted(row["ratio"] for row in towers if "ratio" in row)
    report = {"texels": len(region), "free": len(free), "sweeps_last_change": round(change, 4),
              "clamped_to_a_rooms_face": clamped, "clamped_share": round(clamped / free_count, 4),
              "between_two_rooms_a_climb_apart": between,
              "slope_per_cell_two_cells_from_rooms": {"p50": round(slopes[len(slopes) // 2], 1) if slopes else None,
                                                      "p90": round(slopes[int(len(slopes) * 0.9)], 1) if slopes else None,
                                                      "flatter_than_2": round(flat / max(1, away), 3)},
              "slope_per_cell_in_the_mountains": {"two_cells_from_rooms": spread(mountain), "beside_rooms": spread(beside)},
              "tops_over_16_above_the_ring_a_cell_out": spires, "steepest_top": round(worst_spire, 1),
              "fins": {"gain": fin_gain, "texels": sum(1 for k, _ in free if abs(fins[k]) > 0.5),
                       "largest_up": round(max((fins[k] for k, _ in free), default=0.0), 1),
                       "largest_down": round(min((fins[k] for k, _ in free), default=0.0), 1), "needles_cut": cut_spires},
              "cues": laid,
              "high_cues_towering": {"asked": len(ratios), "ratio_at_least_0.5": sum(1 for r in ratios if r >= 0.5),
                                     "ratio_0.25_to_0.5": sum(1 for r in ratios if 0.25 <= r < 0.5),
                                     "under_0.25": sum(1 for r in ratios if r < 0.25),
                                     "median": ratios[len(ratios) // 2] if ratios else None},
              "summits": [{"at": list(site["at"]), "height": round(site["height"], 1), "lift": round(site["lift"], 1)} for site in sites][:80]}
    if scarp_least > 0.0:
        # Only where it is asked for: unset, the report (and so world.json) is the same bytes as before round 8.
        report["scarps"] = {"least": scarp_least, "power": float(options.get("scarp_power", 4.0)), "texels": len(scarp_land),
                            "cells_left_to_the_membrane": len(options.get("scarp_not", [])),
                            "cells": len(scarp_cells), "tallest": round(scarp_tallest, 1)}
    return surface, region, change, report


def exit_verdict(items):
    """The sign rule on one exit (plan 4.2). `items`: what speaks of the exit, each {"rank", "value"} with the
    value read one way along it (its sign is what is compared; 0 says level and takes no side). From the highest
    rank down: a rank whose items all lean one way gives the verdict, once; a rank whose own items lean both ways
    is silent, and every item of it is dropped; under a verdict, the items of a lower rank leaning the other way
    are dropped. Returns (kept, dropped as (item, why), the verdict's sign, its rank)."""
    by_rank = collections.defaultdict(list)
    for item in items:
        by_rank[item["rank"]].append(item)
    kept, dropped, verdict, verdict_rank = [], [], 0, None
    for rank in sorted(by_rank):
        group = by_rank[rank]
        leaning = {sign_of(item["value"]) for item in group} - {0}
        if len(leaning) == 2:
            dropped += [(item, "its own rank says both ways") for item in group]
            continue
        if leaning:
            way = next(iter(leaning))
            if verdict == 0:
                verdict, verdict_rank = way, rank
            elif way != verdict:
                dropped += [(item, "outranked") for item in group if sign_of(item["value"])]
                kept += [item for item in group if not sign_of(item["value"])]
                continue
        kept += group
    return kept, dropped, verdict, verdict_rank


## relief_land_kept()'s kind in a bake/land_pieces.py StepPieces (`<step>.area`)
AREA_PIECE = "area"


def relief_land_kept(pieces, key, old, prior, fixed, seeds, width, rows, texels, options, frame, cues, box, water_cells):
    """relief_land(), read back from `pieces` (bake/land_pieces.py, key the area's name) where the hash of what it reads equals its piece's:
    the old land and the heightmap over the seeds' box widened by the reach and relief_land()'s pad (its region and window lie inside), the
    fixed texels there, and every other argument whole. The result is the old land with the region's texels laid, so the piece holds
    those, the last change and the report. `pieces` None: relief_land() itself."""
    if pieces is None or not seeds:
        return relief_land(old, prior, fixed, seeds, width, rows, texels, options, frame, cues, box, water_cells)
    import pickle
    import numpy as np
    from bake.surface_pieces import Hasher
    reach = int(options["relief_reach"] * texels)
    pad = int(round(options["frame_radius"] * texels)) + int(math.ceil(3 * 1.5 * texels)) + 1
    xs = [index % width for index in seeds]
    ys = [index // width for index in seeds]
    x0, x1 = max(0, min(xs) - reach - pad), min(width - 1, max(xs) + reach + pad)
    y0, y1 = max(0, min(ys) - reach - pad), min(rows - 1, max(ys) + reach + pad)
    window = (slice(y0, y1 + 1), slice(x0, x1 + 1))
    from bake.surface_pieces import code_of
    d = Hasher("land-relief-1", code_of("bake.relief_land"), key, width, rows, texels, (x0, x1, y0, y1))
    d.array(np.asarray(old, np.float64).reshape(rows, width)[window])
    d.array(np.asarray(prior, np.float64).reshape(rows, width)[window])
    near = sorted((index, value) for index, value in fixed.items() if x0 <= index % width <= x1 and y0 <= index // width <= y1)
    d.array(np.array([index for index, _ in near], np.int64))
    d.array(np.array([value for _, value in near], np.float64))
    d.array(np.array(sorted(seeds), np.int64))
    d.value((options, frame, cues, box, sorted(water_cells)))
    digest = d.hexdigest()
    got = pieces.get(pieces.kind(AREA_PIECE), key, digest)
    if got is not None:
        region, values, change, report = pickle.loads(got)
        surface = list(old)
        for index, value in zip(region, values):
            surface[index] = value
        return surface, region, change, report
    surface, region, change, report = relief_land(old, prior, fixed, seeds, width, rows, texels, options, frame, cues, box, water_cells)
    pieces.put_result(pieces.kind(AREA_PIECE), key, digest, pickle.dumps((region, [surface[index] for index in region], change, report), protocol=5))
    return surface, region, change, report
