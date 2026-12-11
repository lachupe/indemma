"""One area solved again from the facts (solve_area()) and the land between its rooms (area_land(), drop_land(),
raise_land(), collar_texels()) (moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B3), which
re-exports every name)."""
from __future__ import annotations

import collections
import math
import sys
from types import SimpleNamespace

from bake.land import water_rules
from bake.shared import solver
from bake.shared.common import ENCLOSED_TERRAIN, WATERY, flow_order
from bake.shared.grid import cell_texels
from bake.land.knowledge import RANGE_NOT_A_TOP, SOURCE_RANK, sign_of
from bake.land.relief_land import exit_verdict


def tie_rooms(ties, fixed, key_of):
    """The hand's rises as hard ties: (a, b, value) says b stands `value` over a, exactly. Rooms tied to a fixed
    room (a pin, a room outside the area) become fixed themselves; the rest fall into units, each a list of
    (room, offset from the unit's first room). A cycle that does not close, or a tie between two fixed rooms
    that does not hold, stops the bake: the hand contradicts itself, and no height can honour it."""
    links = collections.defaultdict(list)
    for a, b, value, fact_id in ties:
        links[a].append((b, value, fact_id))
        links[b].append((a, -value, fact_id))
    fixed = dict(fixed)
    offsets, units = {}, []

    def name(i):
        return key_of.get(i, i)

    def spread(start, base, into):
        queue = [start]
        into[start] = base
        while queue:
            room = queue.pop()
            for other, value, fact_id in links[room]:
                wanted = into[room] + value
                if other in into:
                    if abs(into[other] - wanted) > 1e-9:
                        sys.exit("the hand's fact %s does not close: %s would stand at %.3f and at %.3f" % (
                            fact_id, name(other), into[other], wanted))
                    continue
                into[other] = wanted
                queue.append(other)

    for room in sorted(links, key=int):
        if room in fixed:
            spread(room, fixed[room], fixed)
    for room in sorted(links, key=int):
        if room in fixed or room in offsets:
            continue
        mine = {}
        spread(room, 0.0, mine)
        offsets.update(mine)
        units.append(sorted(mine.items(), key=lambda pair: int(pair[0])))
    return fixed, units


def solve_area(area, graph):
    """The rooms of one surface area solved again from the knowledge layer's facts (plan 4.2), in place in
    state["height"], with every other room held where the bake's own solve left it. Returns the area's report.

    1. The facts of each exit are put through the sign rule (exit_verdict()) with what the map itself says of it
       (FALL, FLOW: MMapper's flags, under the hand alone) and what a peak, a valley or a river beside it asks:
       the losers are dropped and logged. The survivors of one source are one observation (their mean, at
       1 / sigma^2), the sources are averaged by weight, and the weights add. CLIMB keeps its floor of 3.5 and FALL of 3; a hand's rise is exact (tie_rooms()).
    2. Gauss-Seidel over the area's rooms against the prior, before the names' lifts, as the first solve; then the
       peaks, valleys, rivers and FLOW exits are checked on the heights with the lifts on, each violated one becomes
       an edge of weight 4 aiming a little past its bound, and the solve runs again: at most `rounds` times.
    3. The lifts; then the exact pass. The steps' limits, the hand's ties and the bounds are all of one shape, "one
       room stands at most so much over another". A hand and a room outside the area never move; where the rooms
       held on both sides of a free one stand further apart than the steps between them allow, the step up to the
       higher held room gives, and is listed. The bounds are taken the weightier first (the water's own way: FLOW,
       a river under its banks, a way up put into the land; then the words: peak, valley), each only where the
       steps, the held rooms and the bounds before it leave room, and a refused one is listed with what was left.
       Each room is then brought between the highest and the lowest heights that keep every constraint, which
       leaves a room that broke nothing where it stood. Last the water is let down under its banks as far as the
       constraints allow: its margin yields to everything else."""
    options = area["settings"]
    # With the relief reading as the prior, its ring of rooms outside the mask is the area's to stand too.
    relief = area.get("relief") if options["prior"] == "relief" else None
    ring = relief["ring"] if relief else {}
    # A silent room (heights.silent) is no room of the area and no room round it: room_heights() places it last.
    silent = graph.silent
    inside = [i for i in graph.ids if (i in area["mask"] or i in ring) and i not in graph.taken and i not in silent]
    inside_set = set(inside)
    graph.taken |= inside_set
    graph.owner.update((i, area["name"]) for i in inside)

    def key(i):
        return graph.key_of.get(i, i)

    report = {"kind": "surface", "draft": area["draft"],
              "rooms": {"mask": len(area["mask"]), "on_the_land": len(inside),
                        "off_the_land": len(area["mask"]) - len(inside)},
              "facts": {"applied": {}, "not_the_lands": {}, "dropped": {}, "vetoed": sorted(area["veto"])},
              "sign_conflicts": [], "kind_conflicts": [], "flag_floors": 0}
    if not inside:
        # No room of the mask stands on the land: nothing to solve, and the report says so in the same shape.
        report.update({"hand": {"pins": 0, "ties": 0, "residual": 0.0}, "residual": {}, "residual_at_the_seam": {"facts": 0},
                       "inequalities": {"pairs": {}, "rounds": [], "activated": 0, "released": 0, "violated_after_the_rounds": 0, "broken": {}},
                       "steps": {"exits": 0, "given_at_a_held_room": 0, "pinched_rooms": 0, "water_sweeps": 0,
                                 "over_limit_in_the_first_solve": 0, "over_limit": []},
                       "water": {"let_down": 0, "banks_raised_over_outside_water": 0},
                       "moved": {"rooms": 0, "median": 0.0, "p90": 0.0, "max": 0.0}, "height_src_counts": {},
                       "range": {}, "climbs": {"given": 0, "ended_over_the_walk_limit": 0, "exits": []},
                       "ways_left_to_the_client": 0, "consumed_exits": [], "height_src": {}})
        return report
    # What the steps below share: the area's facts and options, then each step's products (facts, wires, bounds, limits ...).
    run = SimpleNamespace(area=area, options=options, relief=relief, ring=ring, inside=inside, inside_set=inside_set, key=key,
                        report=report, dropped=collections.Counter(), applied=collections.Counter())
    for step in (_facts, _priors, _wire, _limits, _rounds, _exact, _settle, _relief):
        step(graph, run)
    return _report(graph, run)


def _facts(g, run):
    """The hand's pins and ties, the facts by exit and by room (the sign rule's input), the lifts of the names."""
    edges, height, key_of, members, named, rooms, silent = g.edges, g.height, g.key_of, g.members, g.named, g.rooms, g.silent
    area, dropped, inside, inside_set, key, options, relief, report, ring = run.area, run.dropped, run.inside, run.inside_set, run.key, run.options, run.relief, run.report, run.ring
    # --- Pins: the hand's heights, and the rooms outside the area.
    pins = {i: value for i, value in sorted(area["pins"].items()) if i in inside_set}
    for i in sorted(area["pins"]):
        if i not in inside_set:
            dropped["a pinned room that is not on the land"] += 1
    # The reading's heights are held as the hand's are (the hand's own pin of a room outranks them): one owner.
    relief_held = {}
    if relief:
        for source in (relief["heights"], ring):
            for i, value in source.items():
                if i in inside_set and i not in pins:
                    relief_held[i] = value
        pins.update(relief_held)
    # --- The facts, by exit and by room.
    by_exit = collections.defaultdict(list)
    by_room = collections.defaultdict(dict)
    ties = []
    orders = []
    for fact in area["facts"]:
        kind = fact["kind"]
        if fact["id"] in area["veto"]:
            continue
        if kind == "storey":
            report["facts"]["not_the_lands"]["storey"] = report["facts"]["not_the_lands"].get("storey", 0) + 1
            continue
        a, b = fact["a"], fact["b"]
        if kind == "rise":
            if a not in members or b not in members:
                dropped["a room that is not on the land"] += 1
                continue
            if a in silent or b in silent:
                dropped["a silent room (heights.silent)"] += 1
                continue
            if a not in inside_set and b not in inside_set:
                dropped["no room in the area's solve"] += 1
                continue
            edge_key = (a, b) if a < b else (b, a)
            value = fact["value"] if edge_key == (a, b) else -fact["value"]
            if fact["rank"] == 1:
                ties.append((edge_key[0], edge_key[1], value, fact["id"]))
                edges.setdefault(edge_key, {"word": 0, "climb": False, "fall": 0, "flow": 0, "vertical": 0,
                                            "compass": False, "pair": False})
                continue
            if edge_key not in edges:
                dropped["no exit of the map between the rooms"] += 1
                continue
            if fact["id"].startswith("me:") and not options["consume_elevation"]:
                dropped["a word step left to the client (consume_elevation off)"] += 1
                continue
            by_exit[edge_key].append((fact, value))
        elif kind == "order":
            # A relation the text states (TODO Y.1): the order is near-hard, a bound of the solve; the amount is
            # the rise fact's, a soft target.
            if a not in inside_set or b not in inside_set:
                dropped["an order with a room not in the area's solve"] += 1
            else:
                orders.append(fact)
        elif kind in ("peak", "valley", "river"):
            if a not in inside_set:
                dropped["a room that is not on the land"] += 1
            elif rooms[a]["terrain"] in ENCLOSED_TERRAIN:
                dropped["a room built or dug, which stands flat with its group"] += 1
            else:
                held = by_room[a].get(kind)
                if held is None or fact["rank"] < held["rank"]:
                    by_room[a][kind] = fact
        else:
            dropped["a kind the land does not read (%s)" % kind] += 1
    # A room said to be both a peak and a valley or river: the higher rank is kept, the same rank drops both.
    for room in sorted(by_room, key=int):
        kinds = by_room[room]
        low = [kinds[k] for k in ("valley", "river") if k in kinds]
        if "peak" in kinds and low:
            peak_rank, low_rank = kinds["peak"]["rank"], min(f["rank"] for f in low)
            gone = ["peak"] if peak_rank > low_rank else [f["kind"] for f in low] if peak_rank < low_rank else list(kinds)
            report["kind_conflicts"].append({"room": key(room), "name": rooms[room]["name"],
                                             "facts": sorted(f["id"] for f in kinds.values()), "dropped": sorted(gone)})
            for kind in gone:
                kinds.pop(kind, None)
    fixed_ties, units = tie_rooms(ties, dict(pins), key_of)
    for i in sorted(fixed_ties, key=int):
        if i in inside_set:
            pins[i] = fixed_ties[i]
        elif abs(fixed_ties[i] - height[i]) > 1e-9:
            sys.exit("the hand ties %s, a room outside the area %s, to %.3f; it stands at %.3f. Pin it inside the area, "
                     "or widen the area" % (key(i), area["name"], fixed_ties[i], height[i]))
    tied = {i for unit in units for i, _ in unit}
    for unit in units:
        if any(i not in inside_set for i, _ in unit):
            sys.exit("the hand ties rooms outside the area %s to each other: %s" % (area["name"], [key(i) for i, _ in unit]))
    free = [i for i in inside if i not in pins]
    free_set = set(free)
    unit_of = {}
    for unit in units:
        for i, _ in unit:
            unit_of[i] = unit
    # The lift a room's name gives it after the solve; a room the hand pinned or tied takes none.
    lift = {i: (0.0 if i in pins or i in tied else named.get(i, 0.0)) for i in inside}
    run.by_exit = by_exit; run.by_room = by_room; run.free = free; run.free_set = free_set; run.lift = lift; run.orders = orders; run.pins = pins; run.relief_held = relief_held; run.tied = tied; run.ties = ties; run.unit_of = unit_of; run.units = units


def _priors(g, run):
    """What the heightmap says of each room of the area, and how much it weighs."""
    prior, rooms, settings = g.prior, g.rooms, g.settings
    by_room, inside, lift, options, pins, tied = run.by_room, run.inside, run.lift, run.options, run.pins, run.tied
    # --- What the heightmap says of each room of the area, and how much it weighs.
    weight_of_prior = settings["prior_weight"] if options["prior_weight"] is None else float(options["prior_weight"])
    # The prior is the first solve's result with the readings in it (g.solved, reading_pass()), so the readings
    # stand in an area as everywhere: an area adds its facts and the hand's, it holds nothing back from them.
    base = g.solved if g.solved is not None and options["prior"] != "range" else prior
    prior_at = {i: base[i] for i in inside}
    prior_weight_at = {i: weight_of_prior for i in inside}
    ranged = {}
    dem_cache = {}

    def dem(x, y):
        if (x, y) not in dem_cache:
            dem_cache[(x, y)] = g.prior_of(x, y)
        return dem_cache[(x, y)]

    if options["prior"] == "range":
        blur, far = float(options["prior_blur"]), int(options["range_reach"])
        span = int(math.ceil(blur))
        kernel = [(dx, dy, math.exp(-(dx * dx + dy * dy) / (2.0 * (blur / 2.0) ** 2)))
                  for dy in range(-span, span + 1) for dx in range(-span, span + 1) if dx * dx + dy * dy <= blur * blur]
        kernel_sum = sum(w for _, _, w in kernel)
        for i in inside:
            x, y = rooms[i]["x"], rooms[i]["y"]
            kinds = by_room.get(i, {})
            if i in pins or i in tied:
                continue
            if "peak" in kinds and not RANGE_NOT_A_TOP.search(rooms[i]["name"]):
                # A summit: as high as the heightmap stands anywhere near it, with no lift on top.
                prior_at[i] = max(dem(x + dx, y + dy) for dy in range(-far, far + 1) for dx in range(-far, far + 1))
                prior_weight_at[i], ranged[i], lift[i] = float(options["range_weight"]), "peak", 0.0
            elif "valley" in kinds or "river" in kinds:
                prior_at[i] = min(dem(x + dx, y + dy) for dy in range(-far, far + 1) for dx in range(-far, far + 1))
                prior_weight_at[i], ranged[i], lift[i] = float(options["range_weight"]), "valley", min(lift[i], 0.0)
            else:
                # The heightmap's large shape, with the lift the first solve gave the room's terrain.
                smooth = sum(w * dem(x + dx, y + dy) for dx, dy, w in kernel) / kernel_sum
                prior_at[i] = smooth + (prior[i] - dem(x, y))
    run.dem = dem; run.prior_at = prior_at; run.prior_weight_at = prior_weight_at; run.ranged = ranged; run.weight_of_prior = weight_of_prior


def _wire(g, run):
    """Every exit with an end in the area as a spring (target, weight) and the inequalities as bounds, by the sign rule."""
    edges, prior, rooms, silent = g.edges, g.prior, g.rooms, g.silent
    applied, by_exit, by_room, dropped, inside_set, key, options, orders, relief, relief_held, report, ties = run.applied, run.by_exit, run.by_room, run.dropped, run.inside_set, run.key, run.options, run.orders, run.relief, run.relief_held, run.report, run.ties
    # --- Every exit with an end in the area: what stands on it, the sign rule, its target and weight.
    area_edges = sorted((k for k in edges if (k[0] in inside_set or k[1] in inside_set) and k[0] not in silent and k[1] not in silent),
                        key=lambda k: (int(k[0]), int(k[1])))
    tied_pairs = {(a, b) for a, b, _, _ in ties}

    def beside(i, j, e):
        """Whether j is a neighbour of i on the land for a peak, a valley or a river: joined along the ground, and
        not a way up or down that the client raises on top of the land."""
        return e["compass"] and not (e["pair"] and not e.get("consumed"))

    def asks(room, other, edge_key):
        """What a peak, valley or river in `room` asks of the exit to `other`, as items for the sign rule:
        (kind, fact, the way it leans read from the edge's first room to its second)."""
        found = []
        kinds, theirs = by_room.get(room, {}), by_room.get(other, {})
        up = 1 if edge_key[1] == room else -1
        if "peak" in kinds and "peak" not in theirs:
            found.append(("peak", kinds["peak"], up))
        if "valley" in kinds and "valley" not in theirs and "river" not in theirs:
            found.append(("valley", kinds["valley"], -up))
        if "river" in kinds and "valley" not in theirs and "river" not in theirs and rooms[other]["terrain"] not in WATERY:
            found.append(("river", kinds["river"], -up))
        return found

    wires = {}
    bounds = []
    consumed = []
    lost_rises = set()
    cues_without_fact = 0
    for edge_key in area_edges:
        a, b = edge_key
        e = edges[edge_key]
        if edge_key in tied_pairs:
            wires[edge_key] = None
            continue
        items = []
        said = by_exit.get(edge_key, [])
        if e["pair"] and said and not any(fact["id"].startswith("me:") for fact, _ in said):
            # A way up or down the client raises on top of the land (MapElevation), with no word step for the land
            # to take over: what Pandora or a cue says of the same two rooms is the same rise, and would count twice.
            dropped["a way up or down the client raises"] += len(said)
            said = []
        for fact, value in said:
            if fact["id"].startswith("rd:cue:") and e["word"] and sign_of(e["word"]) == sign_of(value):
                # The bake's own count of the cues on this exit gives the size, as it always did: two rooms
                # saying the same is 4.0, where the fact holds 2.0.
                value = 2.0 * max(-2, min(2, e["word"]))
            items.append({"rank": fact["rank"], "value": value, "fact": fact, "what": "rise"})
        if e["word"] and not any(item["fact"]["id"].startswith("rd:cue:") for item in items):
            cues_without_fact += 1
        # MMapper's own flags, read the right way round: the room a FALL or a FLOW exit leads to is the lower.
        if e["fall"]:
            items.append({"rank": SOURCE_RANK["exits"], "value": 3.0 * sign_of(e["fall"]), "what": "FALL"})
        if e["flow"]:
            items.append({"rank": SOURCE_RANK["exits"], "value": options["flow_drop"] * sign_of(e["flow"]), "what": "FLOW"})
        if relief and e["pair"] and a in relief_held and b in relief_held and e.get("upper") in (a, b) \
                and relief_held[e["upper"]] >= relief_held[b if e["upper"] == a else a]:
            # A way up or down between two rooms the reading stands: its step is in the land already, so the
            # client is told to leave the pair flat (MapElevation), as for a word step the land took. The upper room
            # is the one the way goes up to (FIX.125 P3), and a pair the reading stands the wrong way round is not
            # taken: the client solves it (MapElevation takes back a step under MIN_DRAWN_STEP as well).
            upper_room = e["upper"]
            lower_room = b if upper_room == a else a
            e["consumed"] = True
            consumed.append({"rooms": [lower_room, upper_room], "keys": [key(lower_room), key(upper_room)], "facts": ["relief"],
                             "step": round(abs(relief_held[b] - relief_held[a]), 3)})
            wires[edge_key] = (relief_held[b] - relief_held[a], 0.25)
            continue
        if e["pair"] and not items and not e["compass"]:
            wires[edge_key] = (0.0, 0.25)
            continue
        if beside(a, b, e) or any(item["what"] == "rise" and item["fact"]["id"].startswith("me:") for item in items):
            for room, other in ((a, b), (b, a)):
                if room in inside_set:
                    for kind, fact, way in asks(room, other, edge_key):
                        rank = SOURCE_RANK["exits"] if kind == "river" and fact["rank"] > 1 else fact["rank"]
                        items.append({"rank": rank, "value": float(way), "fact": fact, "what": kind, "room": room, "other": other})
        kept, lost, verdict, _ = exit_verdict(items)
        lost_rises.update(item["fact"]["id"] for item, _ in lost if "fact" in item)
        if lost:
            report["sign_conflicts"].append({
                "exit": [key(a), key(b)], "names": [rooms[a]["name"], rooms[b]["name"]],
                "kept": sorted("%s %+g" % (i["fact"]["id"] if "fact" in i else i["what"], i["value"]) for i in kept if sign_of(i["value"])),
                "dropped": sorted("%s %+g (%s)" % (i["fact"]["id"] if "fact" in i else i["what"], i["value"], why) for i, why in lost)})
            for item, why in lost:
                dropped["sign rule: " + why + (" (a %s's neighbour)" % item["what"] if item["what"] in ("peak", "valley", "river") else "")] += 1
        rises = [item for item in kept if item["what"] == "rise"]
        by_source = collections.defaultdict(list)
        for item in rises:
            by_source[item["fact"]["source"]].append(item)
        total = weight = 0.0
        for source in sorted(by_source, key=lambda s: SOURCE_RANK.get(s, 9)):
            group = by_source[source]
            mean = sum(item["value"] for item in group) / len(group)
            sigma = min(item["fact"]["sigma"] for item in group)
            w = 1.0 / (sigma * sigma)
            total += w * mean
            weight += w
            for item in group:
                item["fact"]["used"] = (edge_key, item["value"], w / len(group))
                applied[source] += 1
        if weight:
            target = total / weight
        else:
            target, weight = 0.0, 0.25
        floors = False
        for item in kept:
            if item["what"] == "FALL":
                way = sign_of(item["value"])
                target, weight, floors = way * max(target * way, 3.0), max(weight, 1.0), True
            elif item["what"] == "FLOW":
                way = sign_of(item["value"])
                target, weight, floors = way * max(target * way, options["flow_drop"]), max(weight, 0.6), True
        if e["vertical"]:
            target, weight, e["climb"] = (2.5 if e["vertical"] > 0 else -2.5), 1.0, True
        if e["climb"]:
            way = sign_of(target) or (1 if prior[b] > prior[a] else -1)
            target, weight, floors = way * max(abs(target), 3.5), max(weight, 0.8), True
        report["flag_floors"] += 1 if floors else 0
        wires[edge_key] = (target, weight)
        took = [item for item in rises if item["fact"]["id"].startswith("me:")]
        if took and e["pair"]:
            e["consumed"] = True
            consumed.append({"rooms": [a, b] if target >= 0 else [b, a], "keys": [key(a), key(b)] if target >= 0 else [key(b), key(a)],
                             "facts": sorted(item["fact"]["id"] for item in took), "step": round(abs(target), 3)})
            # The way up is MMapper's: its upper room stands over its lower by the word's step at least, as it did
            # while the client raised it. Where that cannot be had, the pair goes back to the client (below).
            lower_room, upper_room = consumed[-1]["rooms"]
            bounds.append({"hi": upper_room, "lo": lower_room, "bound": abs(target), "kind": "way", "fact": consumed[-1]["facts"][0],
                           "moves": "hi", "edge": edge_key, "way": consumed[-1]})
        # The inequalities the sign rule kept, as bounds: (the room that stands over, the other, by how much, ...).
        for item in kept:
            if item["what"] == "peak":
                bounds.append({"hi": item["room"], "lo": item["other"], "bound": options["peak_above"], "kind": "peak",
                               "fact": item["fact"]["id"], "moves": "hi", "edge": edge_key})
            elif item["what"] in ("valley", "river"):
                bounds.append({"hi": item["other"], "lo": item["room"], "bound": 0.0, "kind": item["what"],
                               "fact": item["fact"]["id"], "moves": "lo", "edge": edge_key})
            elif item["what"] == "FLOW":
                up, down = (a, b) if item["value"] < 0 else (b, a)
                bounds.append({"hi": up, "lo": down, "bound": 0.0, "kind": "flow", "fact": "FLOW", "moves": "lo", "edge": edge_key})
    # The readings' orders (TODO Y.1): an exit's order goes with its rise, which a higher rank may have dropped.
    for fact in orders:
        if fact.get("rise") in lost_rises:
            dropped["an order whose rise a higher rank dropped"] += 1
            continue
        applied["reading order (%s)" % fact["tier"]] += 1
        bounds.append({"hi": fact["b"], "lo": fact["a"], "bound": fact["value"],
                       "kind": "order" if fact["tier"] == "exit" else "order_far", "fact": fact["id"], "moves": "hi",
                       "edge": None})
    run.area_edges = area_edges; run.bounds = bounds; run.consumed = consumed; run.cues_without_fact = cues_without_fact; run.wires = wires


def _limits(g, run):
    """The limits of the steps, as the first solve has them."""
    edges, rooms, settings = g.edges, g.rooms, g.settings
    applied, area_edges, dropped, options, wires = run.applied, run.area_edges, run.dropped, run.options, run.wires
    # --- The limits of the steps, as the first solve has them; a way up or down put into the land is a climb, and so
    # is a hand's climb (options["climbs"]: listed ways only, to the entry's limit).
    hand_climbs = {}
    for entry in options.get("climbs", []):
        pair = [str(room) for room in entry.get("rooms", [])]
        if len(pair) == 2 and pair[0] in rooms and pair[1] in rooms:
            hand_climbs[tuple(sorted(pair))] = float(entry.get("limit", settings["climb_max"]))
            applied["hand climb"] += 1
        else:
            dropped["a hand climb with no such rooms"] += 1
    limits = []
    for edge_key in area_edges:
        if wires[edge_key] is None:
            continue
        a, b = edge_key
        e = edges[edge_key]
        limit = water_rules.step_limit(a, b, e, rooms, settings, hand_climbs)
        limits.append((a, b, limit))
    run.limits = limits


def _rounds(g, run):
    """The soft solve before the lifts, in rounds against the bounds it breaks; then the lifts."""
    height, solved = g.height, g.solved
    area_edges, bounds, free, inside, inside_set, lift, options, pins, prior_at, prior_weight_at, unit_of, units, wires = run.area_edges, run.bounds, run.free, run.inside, run.inside_set, run.lift, run.options, run.pins, run.prior_at, run.prior_weight_at, run.unit_of, run.units, run.wires
    # --- The solve, before the lifts: the area's rooms from where the first solve had them, the rooms round
    # them held there.
    level = {}
    for a, b in area_edges:
        for i in (a, b):
            if i not in level:
                level[i] = pins[i] if i in pins else solved[i]
    for i in inside:
        level.setdefault(i, pins[i] if i in pins else solved[i])
    for unit in units:
        base = sum(level[i] - offset for i, offset in unit) / len(unit)
        for i, offset in unit:
            level[i] = base + offset
    strong = options["inequality_weight"]
    active = {}
    released = set()

    def neighbours_now():
        around = collections.defaultdict(list)
        for edge_key in area_edges:
            wire = wires[edge_key]
            if wire is None:
                continue
            a, b = edge_key
            target, weight = wire
            around[a].append((b, target, weight))
            around[b].append((a, -target, weight))
        for index in sorted(active):
            bound = bounds[index]
            hi, lo = bound["hi"], bound["lo"]
            if bound["kind"] == "flow":
                continue
            target = bound["bound"] + options["slack"] - (offset_of(hi) - offset_of(lo))
            around[lo].append((hi, target, strong))
            around[hi].append((lo, -target, strong))
        return around

    def offset_of(i):
        """What a room's height as it will stand has over its level in the solve: its name's lift, and for a room
        outside the area everything the first solve did to it after its own passes (the lift, the clamps, the water)."""
        return lift[i] if i in inside_set else height[i] - level[i]

    def lifted(i):
        """A room's height with its name's lift on, as the bounds are checked: an outside room's as it stands."""
        return level[i] + offset_of(i)

    anchors = {i: (prior_weight_at[i], prior_at[i]) for i in inside}
    solves = []
    for round_number in range(options["rounds"] + 1):
        # A FLOW exit that still rises is held by its own edge, at the inequalities' weight.
        for index in sorted(active):
            bound = bounds[index]
            if bound["kind"] == "flow":
                target, weight = wires[bound["edge"]]
                wires[bound["edge"]] = (target, max(weight, strong))
        around = neighbours_now()
        # One Gauss-Seidel pass over the area's free rooms, a tied unit moving as one
        passes, change = solver.gauss_seidel(free, level, around, anchors, ties=unit_of, sweeps=options["passes"], tolerance=options["tolerance"])
        solves.append({"passes": passes, "last_change": round(change, 6), "active": len(active)})
        changed = False
        for index, bound in enumerate(bounds):
            gap = lifted(bound["hi"]) - lifted(bound["lo"]) - bound["bound"]
            if index in active:
                if gap > options["slack"] + 1e-6 and index not in released and bound["kind"] != "flow":
                    del active[index]
                    released.add(index)
                    changed = True
            elif gap < -1e-9:
                active[index] = True
                changed = True
        if not changed or round_number == options["rounds"]:
            break
    after_rounds = sum(1 for bound in bounds if lifted(bound["hi"]) - lifted(bound["lo"]) - bound["bound"] < -1e-9)
    # --- The lifts, then the exact pass on the heights as they will stand.
    for i in inside:
        height[i] = level[i] + lift[i]
    run.active = active; run.after_rounds = after_rounds; run.released = released; run.solves = solves


def _exact(g, run):
    """The exact pass on the heights as they will stand: steps, ties and bounds as one shape (over/under)."""
    height, rooms, settings = g.height, g.rooms, g.settings
    area, bounds, dem, free, free_set, inside_set, limits, options, ranged, ties = run.area, run.bounds, run.dem, run.free, run.free_set, run.inside_set, run.limits, run.options, run.ranged, run.ties
    # The steps' limits, the hand's ties and the bounds are all of one shape: one room stands at most so much over
    # another. `over[j]` holds (i, c) for "i stands at most c over j". A room outside the area, or pinned, is held.
    over = collections.defaultdict(list)
    under = collections.defaultdict(list)

    def must(j, i, c):
        over[j].append((i, c))
        under[i].append((j, c))

    nodes = sorted({i for a, b, _ in limits for i in (a, b)} | inside_set, key=int)
    held = {i for i in nodes if i not in free_set}
    infinity = float("inf")
    # With the heightmap's range asked for ("prior": "range"), the steps that cannot hold it become climbs. Which:
    # the heights are brought within the walked limits as the first solve's clamps would do it (a held room not
    # moving), and every exit left standing at its limit there is one the range leans on. Its limit becomes
    # climb_max -- the place a ledge or a cliff face would take the height -- and it is listed.
    walk_limit = {}
    stretched = None
    if options["prior"] == "range":
        # The range itself. The solve, the limits and the neighbours all pull the highs down and the lows up, so
        # what comes out of them is flatter than the heightmap whatever it was tied to. The area's heights are
        # stretched about their middle until their 5th and 95th percentiles are the heightmap's under the same
        # rooms -- every room keeps its place in the order, so what the facts say rises still rises -- fading to
        # nothing over `range_fade` exits from the rooms held round the area, so the seam does not move.
        def percentile(values, share):
            ordered = sorted(values)
            return ordered[int((len(ordered) - 1) * share)]

        own = [height[i] for i in free]
        beneath = [dem(rooms[i]["x"], rooms[i]["y"]) for i in free]
        own_low, own_high = percentile(own, 0.05), percentile(own, 0.95)
        dem_low, dem_high = percentile(beneath, 0.05), percentile(beneath, 0.95)
        if own_high - own_low > 1.0:
            # Only ever wider: where the solve already spans more than the heightmap does under the rooms, it stays.
            factor = max(1.0, (dem_high - dem_low) / (own_high - own_low))
            away = {i: 0 for i in sorted(held, key=int)}
            frontier = list(away)
            links = collections.defaultdict(list)
            for a, b, _ in limits:
                links[a].append(b)
                links[b].append(a)
            while frontier:
                further = []
                for i in frontier:
                    for j in links[i]:
                        if j not in away:
                            away[j] = away[i] + 1
                            further.append(j)
                frontier = further
            fade = float(options["range_fade"])
            for i in free:
                share = min(1.0, away.get(i, fade) / fade)
                height[i] += share * ((dem_low + (height[i] - own_low) * factor) - height[i])
            stretched = {"by": round(factor, 3), "rooms_p5_p95": [round(own_low, 2), round(own_high, 2)],
                         "heightmap_p5_p95": [round(dem_low, 2), round(dem_high, 2)]}
        # The rooms tied to the heightmap's highs and lows stand, as the held rooms do, and the rooms round them
        # come to them: a mountain is built up under its top and a valley cut in round its floor.
        anchored = held | set(ranged)

        def brought_within(limits_now):
            tried = {i: height[i] for i in nodes}
            solver.clamp_steps(tried, [(a, b, limit, a in anchored, b in anchored) for a, b, limit in limits_now], slack=1e-9, passes=400)
            return tried

        # Giving one exit a climb's limit moves the lean on to the next: a few rounds, until no more are found.
        for _ in range(8):
            tried = brought_within(limits)
            found = False
            for index, (a, b, limit) in enumerate(limits):
                if limit < settings["climb_max"] and abs(tried[b] - tried[a]) >= limit - 1e-3 and abs(height[b] - height[a]) > limit + 1e-6:
                    walk_limit[index] = limit
                    limits[index] = (a, b, settings["climb_max"])
                    found = True
            if not found:
                break
        # With the climbs given, the heights the exact pass starts from: the highs and the lows where the solve
        # put them, the rooms between brought within the steps.
        tried = brought_within(limits)
        for i in free:
            height[i] = tried[i]

    def closure(labels, down):
        """The labels pushed along the constraints until none moves: with `down`, each room at most what the rooms
        it is tied to allow from above; without, at least what they ask from below. A held room keeps its label.
        None where the constraints have no end (a ring of them that cannot all hold)."""
        queue = collections.deque(sorted(labels, key=int))
        queued = set(queue)
        budget = 40 * (len(nodes) + 1) * (len(nodes) + 1)
        while queue:
            j = queue.popleft()
            queued.discard(j)
            base = labels[j]
            for i, c in (over[j] if down else under[j]):
                if i in held:
                    continue
                value = base + c if down else base - c
                if (value < labels.get(i, infinity) - 1e-12) if down else (value > labels.get(i, -infinity) + 1e-12):
                    labels[i] = value
                    if i not in queued:
                        queue.append(i)
                        queued.add(i)
            budget -= 1
            if budget < 0:
                return None
        return labels

    given = {}

    def lay():
        over.clear()
        under.clear()
        for a, b, limit in limits:
            if a in held and b in held:
                continue
            limit = given.get((a, b), limit)
            must(a, b, limit)
            must(b, a, limit)
        for a, b, value, _ in ties:
            if a in free_set or b in free_set:
                must(a, b, value)
                must(b, a, -value)

    lay()
    top = closure({i: height[i] for i in sorted(held, key=int)}, True)
    if top is None:
        sys.exit("the hand's rises in %s cannot be had with the steps of the rooms round them" % area["name"])
    # Where the rooms held on both sides of a free one stand further apart than the steps between them allow, the
    # step that gives is the one up to the higher held room: the report lists it as over its limit.
    for a, b, limit in limits:
        for free_end, held_end in ((a, b), (b, a)):
            if free_end not in held and held_end in held and height[held_end] - top.get(free_end, infinity) > limit + 1e-9:
                given[(a, b)] = height[held_end] - top[free_end] + 1e-9
    if given:
        lay()
        top = closure({i: height[i] for i in sorted(held, key=int)}, True)
    bottom = closure({i: height[i] for i in sorted(held, key=int)}, False)

    def reach(start, goal):
        """The most `goal` may stand over `start` by the constraints through the free rooms."""
        labels = {start: 0.0}
        queue = collections.deque([start])
        queued = {start}
        while queue:
            j = queue.popleft()
            queued.discard(j)
            if j in held and j != start:
                continue
            base = labels[j]
            for i, c in over[j]:
                if base + c < labels.get(i, infinity) - 1e-12:
                    labels[i] = base + c
                    if i not in queued:
                        queue.append(i)
                        queued.add(i)
        return labels.get(goal, infinity)

    def ceiling(i):
        return height[i] if i in held else top.get(i, infinity)

    def floor_of(i):
        return height[i] if i in held else bottom.get(i, -infinity)

    # The bounds, the weightier first: one is taken where the steps, the held rooms and the bounds taken before
    # it leave room for it, and refused, and listed, where they do not.
    refused = {}
    for kinds in (("flow", "river", "way", "order"), ("peak", "valley", "order_far")):
        for index, bound in enumerate(bounds):
            if bound["kind"] not in kinds:
                continue
            hi, lo, least = bound["hi"], bound["lo"], bound["bound"]
            if hi in held and lo in held:
                if height[hi] - height[lo] < least - 1e-9:
                    refused[index] = "both rooms are held"
                continue
            room_for = min(reach(lo, hi), ceiling(hi) - floor_of(lo))
            if room_for < least + 1e-6:
                refused[index] = "the steps and the bounds before it leave %.3f" % room_for
                continue
            must(hi, lo, -least)
            closure(top, True)
            closure(bottom, False)
    # Each free room into what the held rooms allow it, then the two closures of the heights themselves -- the
    # highest heights under them and the lowest over them that keep every constraint -- and their middle, which
    # keeps them too and leaves a room that broke nothing where it stood.
    pinched = []
    start = {}
    for i in nodes:
        if i in held:
            start[i] = height[i]
            continue
        low, high = bottom.get(i, -infinity), top.get(i, infinity)
        if low > high + 1e-6:
            pinched.append(i)
            start[i] = (low + high) / 2
        else:
            start[i] = min(max(height[i], low), high)
    lower = closure(dict(start), True)
    upper = closure(dict(start), False)
    for i in free:
        if i in lower and i in upper:
            height[i] = (lower[i] + upper[i]) / 2

    run.given = given; run.infinity = infinity; run.over = over; run.pinched = pinched; run.refused = refused; run.stretched = stretched; run.under = under; run.walk_limit = walk_limit


def _settle(g, run):
    """The water under its banks and the dry rooms over the water outside, as far as the constraints allow."""
    anywhere, at_cell, channel, height, prior_of, rooms, settings, silent, spread = g.anywhere, g.at_cell, g.channel, g.height, g.prior_of, g.rooms, g.settings, g.silent, g.spread
    free, free_set, infinity, inside, inside_set, options, over, relief, under = run.free, run.free_set, run.infinity, run.inside, run.inside_set, run.options, run.over, run.relief, run.under
    below, drop = settings.get("water_below", 0.6), settings.get("water_drop", 8.0)
    banks, shores = water_rules.water_banks(inside, rooms, at_cell, anywhere, prior_of, channel, silent, spread), {}
    for i in inside:
        if rooms[i]["terrain"] in WATERY:
            continue
        x, y = rooms[i]["x"], rooms[i]["y"]
        found = []
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if dx or dy:
                    # An outside water room beside a dry room of the area was let down under the bank's old height.
                    found.extend(j for j in at_cell.get((x + dx, y + dy), []) if rooms[j]["terrain"] in WATERY and j not in inside_set and j not in silent)
        if found:
            shores[i] = found
    let_down = {}
    shore_raised = set()
    def room_range(i):
        """How low and how high a room may stand, the others as they are, with every constraint kept."""
        low, high = -infinity, infinity
        for j, c in under[i]:
            high = min(high, height[j] + c)
        for j, c in over[i]:
            low = max(low, height[j] - c)
        return low, high

    def settle_water():
        """The water under its banks (bake.json: water_below, water_drop), and a dry room of the area over the
        water outside it, as far as the steps and the bounds allow: the water's margin yields to them."""
        moved = False
        for i in free:
            if i in banks:
                lowest = min(height[j] if kind == "room" else j for kind, j in banks[i]) - below
                if height[i] > lowest + 1e-9:
                    low, high = room_range(i)
                    new = max(lowest, low, height[i] - (drop - let_down.get(i, 0.0)))
                    if low <= high and new < height[i] - 1e-9:
                        let_down[i] = let_down.get(i, 0.0) + height[i] - new
                        height[i] = new
                        moved = True
            elif i in shores:
                highest = max(height[j] for j in shores[i]) + below
                if height[i] < highest - 1e-9:
                    low, high = room_range(i)
                    new = min(highest, high)
                    if low <= high and new > height[i] + 1e-9:
                        height[i] = new
                        shore_raised.add(i)
                        moved = True
        return moved

    sweeps = 0
    for sweeps in range(1, options["settle_passes"] + 1):
        if not settle_water():
            break
    # Then the first solve's own last water steps (room_heights()), which an area's solve did not run: each water
    # room let down under its banks as far as `water_drop` allows, the steps and bounds round it yielding as they
    # yield there, and the channel cut down wherever it still rises downstream. Without them an area's rivers stood
    # where its soft solve and its steps left them, over their banks (REPORT heights-everywhere, "What the bake
    # needs" 2). An area read from the relief has its own channel pass below, with its listing.
    water_rules.let_down_water(height, {i: banks[i] for i in sorted(free, key=int) if i in banks}, below, drop, channel=channel, let_down=let_down)
    if not relief:
        water_rules.cut_channel(g.flows or [], height, free_set)
    run.let_down = let_down; run.shore_raised = shore_raised; run.sweeps = sweeps


def _relief(g, run):
    """The channel's order for an area read from the relief, and its listing."""
    height, rooms = g.height, g.rooms
    consumed, free, inside_set, key, limits, relief, relief_held, ring = run.consumed, run.free, run.inside_set, run.key, run.limits, run.relief, run.relief_held, run.ring
    relief_report = None
    if relief:
        # The channel's order, on the bake's own channel (MMapper's FLOW exits and the water river_joins() joined
        # to them, which is not the reading's list of flows room for room): from the springs down, a room of the
        # area that stands over a room upstream of it is let down to it. Where that is a room the reading stood,
        # the two disagree on the river's course there, and the room is listed; a room outside the area is held,
        # so a river that leaves the area over a higher room outside is listed too and left to the land's last cut.
        flows = g.flows or []
        order, _ = flow_order(flows)
        upstream = collections.defaultdict(list)
        for up, down in flows:
            upstream[down].append(up)
        let, rising_outside = [], []
        for i in order:
            for up in upstream[i]:
                if height[i] > height[up] + 1e-9:
                    if i in inside_set:
                        let.append({"room": key(i), "name": rooms[i]["name"], "by": round(height[i] - height[up], 3),
                                    "stood_by": "the reading" if i in relief_held else "the bake"})
                        height[i] = height[up]
                    elif up in inside_set:
                        rising_outside.append({"room": key(up), "name": rooms[up]["name"], "under": key(i),
                                               "by": round(height[i] - height[up], 3)})
        # The reading's own steps: an exit between two rooms it stood that steps more than the walked limit and
        # is not one of its listed climbs is drift between the two tools, and is counted.
        unlisted = []
        for a, b, limit in limits:
            if a in relief_held and b in relief_held and a in relief["heights"] and b in relief["heights"]:
                step = abs(height[b] - height[a])
                if step > limit + 0.5 + 1e-6 and frozenset((a, b)) not in relief["climbs"]:
                    # What the step is, by the two rooms' terrain: where the two tools' walked limits differ.
                    terrains = {rooms[a].get("terrain", ""), rooms[b].get("terrain", "")}
                    what = ("water" if terrains & WATERY else "road" if "ROAD" in terrains else "other")
                    unlisted.append({"exit": [key(a), key(b)], "names": [rooms[a]["name"], rooms[b]["name"]], "step": round(step, 2), "limit": limit,
                                     "what": what})
        relief_report = {"file": relief["file"], "sha1": relief["sha1"],
                         "rooms_held": sum(1 for i in relief_held if i in relief["heights"]),
                         "ring_rooms_held": sum(1 for i in relief_held if i in ring),
                         "rooms_of_the_reading_not_on_the_land": sum(1 for i in relief["heights"] if i not in inside_set),
                         "rooms_left_to_this_solve": len(free),
                         "ways_up_put_into_the_land": sum(1 for entry in consumed if entry["facts"] == ["relief"]),
                         "channel": {"let_down_to_the_room_upstream": len(let), "of_them_stood_by_the_reading": sum(1 for row in let if row["stood_by"] == "the reading"),
                                     "largest": round(max((row["by"] for row in let), default=0.0), 3), "rooms": let[:40],
                                     "leaving_the_area_under_a_higher_room_outside": rising_outside},
                         "climbs_listed": len(relief["climbs"]),
                         "steps_over_the_limit_not_listed_as_climbs": {"count": len(unlisted),
                                                                       "by_what": dict(collections.Counter(row["what"] for row in unlisted)),
                                                                       "exits": sorted(unlisted, key=lambda row: -row["step"])[:20]}}
    run.relief_report = relief_report


def _report(g, run):
    """What came of it."""
    height, rooms = g.height, g.rooms
    active, after_rounds, applied, area, bounds, by_room, consumed, cues_without_fact, dem, dropped, free_set, given, inside, inside_set, key, let_down, lift, limits, options, pinched, pins, prior_at, ranged, refused, released, relief_held, relief_report, report, shore_raised, solves, stretched, sweeps, tied, ties, walk_limit, weight_of_prior = run.active, run.after_rounds, run.applied, run.area, run.bounds, run.by_room, run.consumed, run.cues_without_fact, run.dem, run.dropped, run.free_set, run.given, run.inside, run.inside_set, run.key, run.let_down, run.lift, run.limits, run.options, run.pinched, run.pins, run.prior_at, run.ranged, run.refused, run.released, run.relief_held, run.relief_report, run.report, run.shore_raised, run.solves, run.stretched, run.sweeps, run.tied, run.ties, run.walk_limit, run.weight_of_prior
    # --- What came of it.
    broken = collections.defaultdict(list)
    asked = collections.Counter()
    for index, bound in enumerate(bounds):
        asked[bound["kind"]] += 1
        gap = height[bound["hi"]] - height[bound["lo"]] - bound["bound"]
        if gap < -1e-6 or index in refused:
            room = bound["hi"] if bound["moves"] == "hi" else bound["lo"]
            other = bound["lo"] if room == bound["hi"] else bound["hi"]
            broken[bound["kind"]].append({"room": key(room), "name": rooms[room]["name"], "against": key(other),
                                          "by": round(max(0.0, -gap), 3), "fact": bound["fact"],
                                          "why": refused.get(index, "the water's margin or a held room")})
    over = []
    for a, b, limit in limits:
        d = abs(height[b] - height[a])
        if d > limit + 1e-6:
            over.append({"exit": [key(a), key(b)], "step": round(d, 3), "limit": limit,
                         "held": [i not in free_set for i in (a, b)]})
    first = g.first or {}
    over_before = sum(1 for a, b, limit in limits if a in first and b in first and abs(first[b] - first[a]) > limit + 1e-6)
    residual = collections.defaultdict(list)
    seam = []
    src = {}
    weight_on = collections.defaultdict(lambda: collections.defaultdict(float))
    errors_on = collections.defaultdict(lambda: collections.defaultdict(list))
    for fact in area["facts"]:
        used = fact.pop("used", None)
        if used is None:
            continue
        (a, b), value, w = used
        error = (height[b] - height[a]) - value
        residual[fact["source"]].append(error)
        if a not in inside_set or b not in inside_set:
            seam.append(error)
        for i in (a, b):
            weight_on[i][fact["source"]] += w
            errors_on[i][fact["source"]].append(error)

    def spread_of(values):
        ordered = sorted(abs(v) for v in values)
        return {"facts": len(ordered), "rms": round(math.sqrt(sum(v * v for v in ordered) / len(ordered)), 3),
                "median": round(ordered[len(ordered) // 2], 3), "max": round(ordered[-1], 3)} if ordered else {"facts": 0}

    table = {}
    for i in inside:
        if i in relief_held:
            src[i], error = "relief", height[i] - relief_held[i]
        elif i in pins:
            src[i], error = "hand", 0.0
        elif i in tied:
            src[i], error = "hand", 0.0
        elif weight_on[i]:
            best = min(weight_on[i], key=lambda s: (-weight_on[i][s], SOURCE_RANK.get(s, 9)))
            errors = errors_on[i][best]
            src[i], error = best, math.sqrt(sum(v * v for v in errors) / len(errors))
        else:
            src[i], error = "dem", height[i] - (prior_at[i] + lift[i])
        table[key(i)] = [round(height[i], 3), src[i], round(error, 3)]
    moves = sorted(abs(height[i] - g.first[i]) for i in inside) if g.first else []
    hand_residual = max([abs(height[i] - value) for i, value in pins.items() if i not in relief_held]
                        + [abs((height[b] - height[a]) - value) for a, b, value, _ in ties] + [0.0])
    report["facts"]["applied"] = dict(sorted(applied.items()))
    report["facts"]["dropped"] = dict(sorted(dropped.items()))
    report["facts"]["inequalities"] = {kind: sum(1 for room in by_room if kind in by_room[room]) for kind in ("peak", "valley", "river")}
    report["facts"]["old_cues_without_a_fact"] = cues_without_fact
    report["hand"] = {"pins": len(pins) - len(relief_held), "ties": len(ties), "residual": round(hand_residual, 9)}
    if relief_report:
        report["relief"] = relief_report
    report["residual"] = {label: spread_of(values) for label, values in sorted(residual.items())}
    report["residual_at_the_seam"] = spread_of(seam)
    report["inequalities"] = {
        "pairs": dict(sorted(asked.items())), "rounds": solves, "activated": len(active) + len(released),
        "released": len(released), "violated_after_the_rounds": after_rounds,
        "broken": {kind: rows for kind, rows in sorted(broken.items())}}
    report["steps"] = {"exits": len(limits), "given_at_a_held_room": len(given), "pinched_rooms": len(pinched), "water_sweeps": sweeps, "over_limit_in_the_first_solve": over_before, "over_limit": over}
    report["water"] = {"let_down": len(let_down), "banks_raised_over_outside_water": len(shore_raised)}
    report["moved"] = {"rooms": sum(1 for v in moves if v > 1e-9),
                       "median": round(moves[len(moves) // 2], 3) if moves else 0.0,
                       "p90": round(moves[9 * len(moves) // 10], 3) if moves else 0.0,
                       "max": round(moves[-1], 3) if moves else 0.0}
    report["height_src_counts"] = dict(sorted(collections.Counter(src.values()).items()))

    def spread_of_heights(values):
        ordered = sorted(values)
        last = len(ordered) - 1
        return {"min": round(ordered[0], 2), "p5": round(ordered[last * 5 // 100], 2), "median": round(ordered[last // 2], 2),
                "p95": round(ordered[last * 95 // 100], 2), "max": round(ordered[-1], 2)}

    # How high and how low the area's rooms stand, against the heightmap under the same rooms.
    report["range"] = {"prior": options["prior"] or "the heightmap under the room",
                       "prior_weight": weight_of_prior,
                       "rooms": spread_of_heights([height[i] for i in inside]),
                       "heightmap": spread_of_heights([dem(rooms[i]["x"], rooms[i]["y"]) for i in inside]),
                       "tied_to_the_heightmaps_highest_near": sum(1 for kind in ranged.values() if kind == "peak"),
                       "tied_to_its_lowest_near": sum(1 for kind in ranged.values() if kind == "valley")}
    if stretched:
        report["range"]["stretched"] = stretched
    if ranged:
        short = sorted(prior_at[i] - height[i] for i in sorted(ranged, key=int) if ranged[i] == "peak")
        above = sorted(height[i] - prior_at[i] for i in sorted(ranged, key=int) if ranged[i] == "valley")
        report["range"]["tops_under_the_heightmaps_highest"] = {"median": round(short[len(short) // 2], 2), "p90": round(short[9 * len(short) // 10], 2), "max": round(short[-1], 2)} if short else {}
        report["range"]["floors_over_the_heightmaps_lowest"] = {"median": round(above[len(above) // 2], 2), "p90": round(above[9 * len(above) // 10], 2), "max": round(above[-1], 2)} if above else {}
    ended = []
    for index in sorted(walk_limit):
        a, b, _ = limits[index]
        step = abs(height[b] - height[a])
        if step > walk_limit[index] + 1e-6:
            ended.append({"exit": [key(a), key(b)], "names": [rooms[a]["name"], rooms[b]["name"]], "step": round(step, 3),
                          "walk_limit": walk_limit[index]})
    report["climbs"] = {"what": "exits whose walked limit could not hold the heightmap's range, given up to climb_max: "
                                "how many were given it, and those whose step ended over the walked limit",
                        "given": len(walk_limit), "ended_over_the_walk_limit": len(ended), "exits": ended}
    # A way up whose step the land could not take stays the client's to raise: it is not listed as consumed.
    given_back = [bounds[index]["way"] for index in sorted(refused) if bounds[index]["kind"] == "way"]
    consumed = [entry for entry in consumed if not any(entry is way for way in given_back)]
    for entry in consumed:
        # The word's step against what the land made of it, the limits and the bounds having had their say.
        entry["land"] = round(height[entry["rooms"][1]] - height[entry["rooms"][0]], 3)
    report["ways_left_to_the_client"] = len(given_back)
    report["consumed_exits"] = consumed
    report["height_src"] = table
    return report




def changed_by_area(changed, owned, order, width, rows):
    """The texels the layer changed (`changed`: a room's, a footprint's or a gap's land moved by the areas' solves),
    each given to the surface area whose rooms moved it: `owned` is {texel: area name} of the texels of every area's
    own rooms, `order` the areas' names in the list's order. A texel of an area's room is that area's; any other
    goes to the area of the nearest owned texel (4-neighbour steps; a tie to the area listed first). Returns
    {name: set of texels}. Before this every changed texel was the first area's, which then built its land round
    every room any area moved (REPORT heights-everywhere, "What the bake needs" 1)."""
    rank = {name: n for n, name in enumerate(order)}
    result = {name: set() for name in order}
    left = set(changed)
    label = {}
    frontier = []
    for index in sorted(owned):
        label[index] = owned[index]
        frontier.append(index)
    while left and frontier:
        for index in frontier:
            if index in left:
                result[label[index]].add(index)
                left.discard(index)
        if not left:
            break
        grown = {}
        for index in frontier:
            i, j = index % width, index // width
            name = label[index]
            for ni, nj in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                if 0 <= ni < width and 0 <= nj < rows:
                    other = nj * width + ni
                    if other in label:
                        continue
                    if other not in grown or rank[name] < rank[grown[other]]:
                        grown[other] = name
        label.update(grown)
        frontier = sorted(grown)
    if left and order:
        result[order[0]] |= left        # no area owns a room at all: the first, as before
    return result


def texel_runs(cells):
    """Cells as rows for the report: {"<y>": [[west, east], ...]} with the runs of each row, north to south."""
    by_row = collections.defaultdict(list)
    for x, y in cells:
        by_row[y].append(x)
    rows = {}
    for y in sorted(by_row, reverse=True):
        runs = []
        for x in sorted(by_row[y]):
            if runs and x == runs[-1][1] + 1:
                runs[-1][1] = x
            else:
                runs.append([x, x])
        rows[str(y)] = runs
    return rows


DROP_ACROSS_LEAST = 5.0      # MapElevation.CLIFF: two rooms side by side further apart than this, with no exit, meet at a face of rock
DROP_SIDES = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def drops_across(areas, rooms, ids):
    """[(room, room across)] of every hand drop of the surface areas `areas` (their settings' `drops`) whose side has a room of `ids` standing
    across it on the same storey (FIX.841). drop_land() lets down only the land beyond a side, never a room: where a room stands there the
    drop carved nothing, and the story's solve was free to pull the room over it down to a walked step (the Redhorn's 15269, "Beyond the
    western edge of the trail, the ground slopes very sharply down to the lip of a deep gorge", stood 13.2 over 15262 after the first solve
    and 4.1 after the story, to meet HS.699). drop_rows() keeps such a drop a cliff."""
    at = {(rooms[i]["x"], rooms[i]["y"], rooms[i]["z"]): i for i in ids if i in rooms}
    out = set()
    for area in areas:
        for entry in area["settings"].get("drops") or ():
            room_id, side = str(entry.get("room")), entry.get("side")
            if room_id not in rooms or side not in DROP_SIDES:
                continue
            room, (dx, dy) = rooms[room_id], DROP_SIDES[side]
            across = at.get((room["x"] + dx, room["y"] + dy, room["z"]))
            if across is not None and across != room_id:
                out.add((room_id, across))
    return sorted(out)


def drop_rows(pairs, height, least=DROP_ACROSS_LEAST):
    """The story's inequalities (upper, lower, need) that keep each drop of drops_across() a cliff (`least` at the least) where it stands
    one in `height` (the first solve's): full bounds, as the hand's statements are (the drop is the hand's reading of the words). A drop
    the first solve already left short is not pulled (as landform_field.face_rows())."""
    return [(i, j, least) for i, j in pairs or () if i in height and j in height and solver.stands(height[i] - height[j], least)]


def drop_land(surface, drops, rooms, height, rooms_height, box, texels, width, rows):
    """The hand drops of an area (LAYER_DEFAULTS["drops"]): the land beyond a room's side let down `depth` under the
    room over a strip `reach` cells out and as wide as the side, its edge wandering by a slow noise so the canyon's lip
    never runs along the cell's line, the fall eased over the first half cell; a room's own texels are never moved and
    the land is never raised. Returns (surface, a report row per drop)."""
    surface = list(surface)
    steps = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
    report = []
    for entry in drops:
        room_id = str(entry["room"])
        if room_id not in rooms or room_id not in height or entry.get("side") not in steps:
            report.append({"room": room_id, "skipped": "no such room or side"})
            continue
        room = rooms[room_id]
        dx, dy = steps[entry["side"]]
        depth = float(entry.get("depth", 12.0))
        reach = float(entry.get("reach", 1.5))
        level = height[room_id]
        lowest, moved = level, 0
        # The strip in cells: along the side over the room's cell, out from the side's line.
        for along in range(-texels, 2 * texels):
            for out in range(0, int(math.ceil(reach * texels)) + 1):
                fx = room["x"] + 0.5 * dx + (dx * (out + 0.5) / texels) + (0 if dx else (along + 0.5) / texels - 0.5)
                fy = room["y"] + 0.5 * dy + (dy * (out + 0.5) / texels) + (0 if dy else (along + 0.5) / texels - 0.5)
                i = int(math.floor((fx - box["west"] + 0.5) * texels))  # a texel i spans the cells [west - 0.5 + i / texels, ...), as rect_texels()
                j = int(math.floor((box["north"] + 0.5 - fy) * texels))
                if not (0 <= i < width and 0 <= j < rows):
                    continue
                index = j * width + i
                if index in rooms_height:
                    continue
                # The lip wanders by a slow noise along the side (up to a third of a cell); the fall eases in over
                # half a cell past it, and the strip's ends round off so no square corner is cut.
                along_cells = (along + 0.5) / texels - 0.5
                wander = 0.33 * math.sin(1.7 * (fx + fy) + 0.9 * math.sin(3.1 * along_cells + fx * 0.37))
                past = (out + 0.5) / texels - max(0.0, wander)
                if past <= 0.0:
                    continue
                ease = min(1.0, past / 0.5)
                ends = min(1.0, (1.0 - abs(along_cells)) * 2.5) if abs(along_cells) > 0.6 else 1.0
                target = level - depth * ease * max(0.0, ends)
                if target < surface[index]:
                    surface[index] = target
                    moved += 1
                    lowest = min(lowest, target)
        report.append({"room": room_id, "name": room["name"], "side": entry["side"], "level": round(level, 1),
                       "lowest": round(lowest, 1), "texels": moved})
    return surface, report


def raise_land(surface, raises, rooms, height, rooms_height, box, texels, width, rows, falls=()):
    """The hand raises of an area (LAYER_DEFAULTS["raises"]): the land beyond a room's side raised to `height` over the
    room over a strip `reach` cells out and as wide as the side, the lip wandering by drop_land()'s slow noise, the rise
    eased in over the first half cell and out over the strip's last cell, the strip's ends rounded; a room's own
    texels are never moved and the land is never lowered. A fall's cell (`falls`, the client's fall rule shipped as settle_input's
    `fall_cells`, bake/water/falls.py) is never covered, `through` or not: the fall's chasm and lip own it (its canyon body, bake/planes/canyon_planes.py) and the wall stops
    at its edge (the user, 2026-10-25, at 15251: "Redhorn death trap - isn't it a fall?"). Returns (surface, a report row per raise)."""
    surface = list(surface)
    steps = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
    report = []
    falls = {str(f) for f in falls if str(f) in rooms}
    fall_texels = {j * width + i for f in falls for i, j in cell_texels(rooms[f]["x"], rooms[f]["y"], box, texels)}
    for entry in raises:
        room_id = str(entry["room"])
        if room_id not in rooms or room_id not in height or entry.get("side") not in steps:
            report.append({"room": room_id, "skipped": "no such room or side"})
            continue
        room = rooms[room_id]
        dx, dy = steps[entry["side"]]
        rise = float(entry.get("height", 20.0))
        reach = float(entry.get("reach", 2.0))
        level = height[room_id]
        highest, moved = level, 0
        # `through`: rooms whose cells the raise may cover all the same, listed by hand (a fall, a deathtrap the map
        # calls INDOORS and the client never draws, whose cell is the land's: MAPEDIT.11's Bottom of a Crevice).
        refused = sorted(str(other) for other in entry.get("through", []) if str(other) in falls)
        through = {j * width + i for other in entry.get("through", []) if str(other) in rooms and str(other) not in falls
                   for i, j in cell_texels(rooms[str(other)]["x"], rooms[str(other)]["y"], box, texels)}
        for along in range(-texels, 2 * texels):
            for out in range(0, int(math.ceil(reach * texels)) + 1):
                fx = room["x"] + 0.5 * dx + (dx * (out + 0.5) / texels) + (0 if dx else (along + 0.5) / texels - 0.5)
                fy = room["y"] + 0.5 * dy + (dy * (out + 0.5) / texels) + (0 if dy else (along + 0.5) / texels - 0.5)
                i = int(math.floor((fx - box["west"] + 0.5) * texels))  # a texel i spans the cells [west - 0.5 + i / texels, ...), as rect_texels()
                j = int(math.floor((box["north"] + 0.5 - fy) * texels))
                if not (0 <= i < width and 0 <= j < rows):
                    continue
                index = j * width + i
                if (index in rooms_height and index not in through) or index in fall_texels:
                    continue
                along_cells = (along + 0.5) / texels - 0.5
                wander = 0.33 * math.sin(1.7 * (fx + fy) + 0.9 * math.sin(3.1 * along_cells + fx * 0.37))
                # A listed room's cell is covered whole: the lip does not wander back off it (a pit of the room's old
                # level left in the wall's foot would pull the ground of the room beside it down into it).
                past = (out + 0.5) / texels - (0.0 if index in through else max(0.0, wander))
                if past <= 0.0 or past > reach:
                    continue
                ease = min(1.0, past / 0.5, max(0.0, reach - past) / 1.0)
                ends = min(1.0, (1.0 - abs(along_cells)) * 2.5) if abs(along_cells) > 0.6 else 1.0
                target = level + rise * ease * max(0.0, ends)
                if target > surface[index]:
                    surface[index] = target
                    moved += 1
                    highest = max(highest, target)
        row = {"room": room_id, "name": room["name"], "side": entry["side"], "level": round(level, 1),
               "highest": round(highest, 1), "texels": moved}
        if refused:
            row["through_a_fall_refused"] = refused
        report.append(row)
    return surface, report


def area_land(old, prior, fixed, seeds, width, rows, texels, options):
    """The land of a surface area ("our mountains", plan 4.3), laid into the surface `old` round the texels `seeds`
    (the area's rooms, and whatever else their heights moved): within `land_reach` cells of them the land is built
    from the rooms' heights, and beyond it is `old`, texel for texel.

    The heightmap is parted into its large shape L (a blur of `land_blur` cells) and its detail D = prior - L, the
    fins and crags between the rooms. What is interpolated is the difference of the fixed texels (`fixed`: the
    rooms, the collar round them, the gaps of roads and rivers, the footprints) from L, as a membrane (Laplace's
    equation, successive over-relaxation in row order), held at the region's rim to the old land. The detail is
    added back at `dem_share` beside the rooms, rising to the whole of it at the rim, so the land is continuous
    there. The summits between the passes, which are no rooms, keep the heightmap's large shape; the ground
    between rooms is the rooms' own. Returns (surface, the region's texels in row order, the last sweep's change)."""
    reach = int(options["land_reach"] * texels)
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
        return old, [], 0.0
    xs = [index % width for index in region]
    ys = [index // width for index in region]
    # The heightmap's large shape over the region's box: a Gaussian blur, separable, the edges held.
    sigma = float(options["land_blur"]) * texels
    radius = max(1, int(math.ceil(3 * sigma)))
    kernel = [math.exp(-0.5 * (k / sigma) ** 2) for k in range(-radius, radius + 1)]
    total = sum(kernel)
    kernel = [k / total for k in kernel]
    x0, x1 = max(0, min(xs) - 1), min(width - 1, max(xs) + 1)
    y0, y1 = max(0, min(ys) - 1), min(rows - 1, max(ys) + 1)
    wide, deep = x1 - x0 + 1, y1 - y0 + 1
    across = []
    for y in range(max(0, y0 - radius), min(rows - 1, y1 + radius) + 1):
        base = y * width
        across.append([sum(kernel[k + radius] * prior[base + min(width - 1, max(0, x + k))] for k in range(-radius, radius + 1))
                       for x in range(x0, x1 + 1)])
    first_row = max(0, y0 - radius)
    large = []
    for y in range(y0, y1 + 1):
        picked = [across[min(len(across) - 1, max(0, y + k - first_row))] for k in range(-radius, radius + 1)]
        large.append([sum(kernel[k] * picked[k][x] for k in range(2 * radius + 1)) for x in range(wide)])
    share = float(options["dem_share"])
    near = texels

    def kept(d):
        """How much of the heightmap's detail stands at `d` texels from the area's rooms."""
        if d <= near:
            return share
        return min(1.0, share + (1.0 - share) * (d - near) / max(1, reach - near))

    # The membrane's values over the box, row order: fixed where a room, its collar or the rim says, free between.
    value = [0.0] * (wide * deep)
    free = []
    inside = set(region)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            index = y * width + x
            local = (y - y0) * wide + (x - x0)
            if index not in inside:
                value[local] = old[index] - prior[index]
                continue
            shape = large[y - y0][x - x0]
            detail = prior[index] - shape
            if index in fixed:
                value[local] = fixed[index] - shape - kept(distance[index]) * detail
            else:
                # From the old land, as a start: the solve only has to move what the rooms changed.
                value[local] = old[index] - shape - kept(distance[index]) * detail
                free.append((local, [n for n, ok in ((local - 1, x > x0), (local + 1, x < x1), (local - wide, y > y0), (local + wide, y < y1)) if ok]))
    omega = float(options["land_omega"])
    change = 0.0
    for _ in range(int(options["land_sweeps"])):
        change = 0.0
        for local, around in free:
            mean = 0.0
            for n in around:
                mean += value[n]
            step = omega * (mean / len(around) - value[local])
            value[local] += step
            if step > change or -step > change:
                change = abs(step)
        if change < 0.002:
            break
    surface = list(old)
    for index in region:
        if index in fixed:
            surface[index] = fixed[index]
            continue
        x, y = index % width, index // width
        shape = large[y - y0][x - x0]
        surface[index] = shape + value[(y - y0) * wide + (x - x0)] + kept(distance[index]) * (prior[index] - shape)
    return surface, region, change


def collar_texels(fixed, blended, width, rows, near):
    """The texels within `near` steps of the fixed ones, with the heights blend() gives them there: the land right
    beside a room follows it (bake.json: follow_rooms, follow_share), so a room does not stand as a needle or lie
    in a well of the membrane round it."""
    collar = {}
    frontier = sorted(fixed)
    seen = set(fixed)
    for _ in range(near):
        reached = []
        for index in frontier:
            x, y = index % width, index // width
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < width and 0 <= ny < rows:
                    other = ny * width + nx
                    if other not in seen:
                        seen.add(other)
                        collar[other] = blended[other]
                        reached.append(other)
        frontier = reached
    return collar
