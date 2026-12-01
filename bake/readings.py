"""The room readings' heights in the first map-wide solve: their settings, the facts and the reading pass (moved
verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B3), which re-exports every name)."""
from __future__ import annotations

import collections
import json
import math
import os
import sys

from bake import solver
from bake.grid import CLIMB_MAX
from bake.common import TOOLS as HERE, WATERY, sha1_of
from bake.knowledge import SOURCE_RANK, sign_of
from bake.relief_land import exit_verdict


# --- The room readings' heights in the first map-wide solve (TODO Y.1 option A; the design:
# storage/scratch-bake/2026-10-10-y1-first-solve/DESIGN.md). bake.json heights.readings, every key optional:
READINGS_DEFAULTS = {
    # "off": the pass does not run and the bake is what it was; "stated": the stated (and compared) quotes alone;
    # "soft": the implied ones too. `areas` sets the same per MMapper area tag ({"Rivendell": "off"}); an exit takes the
    # weaker of its two rooms' modes.
    "mode": "off", "areas": {},
    # A reading's weight on its exit is weight / sigma^2 (stated 0.78, implied 0.35; an exit's word cue weighs 1.0);
    # every room is pulled to its first-solve height at `anchor` and never moves more than `cap` from it: a climb (grid.CLIMB_MAX),
    # over every lift a terrain flag gives (bake.json terrain_lift; FEAT.226: the reading decides, the regexes and flags are the minor
    # input; until 2026-11-12 the cap was 2.3 under a name regex's +6, so a regex outranked the reader).
    "weight": 0.5, "anchor": 0.1, "cap": CLIMB_MAX,
    # A rise or order from a relief cliff row or a landform ring (the fact's `from`, tools/landform_facts.py) weighs
    # landform_weight times as much: the land's own words win over the heightmap and the neighbours' smoothing (landform audit
    # F3). The exit's step limit stays (walked ways).
    "landform_weight": 4.0,
    # A broken order becomes an edge of inequality_weight aiming `slack` past its margin, for at most `rounds` solves;
    # the solve's sweeps at most and the change it stops at.
    "inequality_weight": 4.0, "slack": 0.25, "rounds": 5, "passes": 3000, "tolerance": 1e-5,
}
READING_MODE_RANK = {"off": 0, "stated": 1, "soft": 2}


def readings_settings(heights, overrides=None):
    """bake.json heights.readings over the defaults, then a run's overrides (--readings-set KEY=VALUE)."""
    merged = dict(READINGS_DEFAULTS)
    merged.update({k: v for k, v in (heights.get("readings") or {}).items() if k in READINGS_DEFAULTS})
    merged.update(overrides or {})
    for name, mode in [("mode", merged["mode"])] + sorted(merged["areas"].items()):
        if mode not in READING_MODE_RANK:
            sys.exit("heights.readings: %s is %r, not one of off, stated, soft" % (name, mode))
    return merged


def read_reading_facts(map_path, path, hand_path=None):
    """The one reader of the reading facts (tools/terrain_facts.py --readings-everywhere, the bake's --readings FILE) and the hand's facts
    (terrain_facts_hand.json, through bake.hand_layers: a broken one stops the bake): (data, hand, veto, id_of), id_of the map's
    overlay keys to room ids. A file of another map stops the bake (load_reading_facts() and room_planes.story_orders() alike)."""
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    if data.get("map", {}).get("sha1") != sha1_of(map_path):
        sys.exit("%s was made from another map than %s: run tools/terrain_facts.py --readings-everywhere again" % (
            path, os.path.basename(map_path)))
    from bake import hand_layers
    hand = hand_layers.read(hand_path or "facts")
    veto = set(hand.get("veto") or [])
    from bake import pandora_match
    from bake import keys as room_keys
    keys = room_keys.overlay_keys(pandora_match.load_mmapper(map_path), room_keys.file_hash(map_path, "sha256"))
    return data, hand, veto, {key: str(i) for i, key in keys.items()}


def exit_orders(map_path, path, hand_path=None):
    """The orders the story solve holds (room_planes.story_orders()): the readings' unheld orders of the exit tier and the hand's orders
    (any tier), less the hand's veto, as (lower, upper, amount) by room id: `upper` stands over `lower` by `amount`."""
    data, hand, veto, id_of = read_reading_facts(map_path, path, hand_path)
    out = []
    for f in data.get("facts", []):
        if f.get("kind") == "order" and not f.get("held") and f.get("tier", "exit") == "exit" and str(f.get("id")) not in veto:
            if f.get("a") in id_of and f.get("b") in id_of:
                out.append((id_of[f["a"]], id_of[f["b"]], float(f.get("value") or 0.0)))
    for f in hand.get("facts", []):
        if f.get("kind") == "order" and str(f.get("id")) not in veto and f.get("a") in id_of and f.get("b") in id_of:
            out.append((id_of[f["a"]], id_of[f["b"]], float(f.get("value") or 0.0)))
    return out


def load_reading_facts(rooms, map_path, path, hand_path, settings):
    """The readings' facts of the whole map (tools/terrain_facts.py --readings-everywhere) as the first solve takes
    them: the unheld rises and exit orders, rooms as ids, sorted by id; the hand's `veto` (terrain_facts_hand.json)
    applies to them too. Returns {"settings", "facts", "veto", "report"}. A file of another map stops the bake."""
    data, _hand, veto, id_all = read_reading_facts(map_path, path, hand_path)
    id_of = {key: i for key, i in id_all.items() if i in rooms}
    facts, skipped = [], collections.Counter()
    for raw in sorted(data.get("facts", []), key=lambda f: str(f.get("id"))):
        kind = raw.get("kind")
        if raw.get("held"):
            skipped["held (context, the long-range tier)"] += 1
            continue
        if kind == "order" and raw.get("tier", "exit") != "exit":
            skipped["an order of the long-range tier"] += 1
            continue
        if kind not in ("rise", "order"):
            skipped["a kind the first solve does not read (%s)" % kind] += 1
            continue
        if raw.get("a") not in id_of or raw.get("b") not in id_of:
            skipped["a room that is not in the map"] += 1
            continue
        facts.append({"id": str(raw["id"]), "kind": kind, "a": id_of[raw["a"]], "b": id_of[raw["b"]],
                      "value": float(raw.get("value") or 0.0), "sigma": float(raw.get("sigma") or 1.0),
                      "basis": raw.get("basis", ""), "rise": raw.get("rise"), "from": raw.get("from", "")})
    return {"settings": settings, "facts": facts, "veto": veto,
            "report": {"file": os.path.basename(path), "facts": len(facts), "skipped": dict(sorted(skipped.items()))}}


def area_reading_facts(area, readings, rooms):
    """The readings' facts an area's own solve takes as facts of source "reading" (rank 5: under the hand, the map's
    exits and the exits' words, over the old word cues; an order is a bound of the solve): every rise with a room in
    the area's mask, every order with both. So the readings stand in an area as everywhere, and nothing Pandora gave
    the area holds them back (Pandora seeds positions only, 2026-11-01). The weight is the first solve's: weight /
    sigma^2. The hand's veto and the stated mode apply as in reading_pass(); none with the readings off."""
    if readings is None:
        return []
    opts = readings["settings"]
    areas, default_mode = opts.get("areas") or {}, opts.get("mode", "off")
    weight = float(opts.get("weight", 1.0)) or 1.0
    veto, mask, out = readings.get("veto") or set(), area["mask"], []
    for fact in readings["facts"]:
        a, b = fact["a"], fact["b"]
        if fact["id"] in veto or a == b or a not in rooms or b not in rooms:
            continue
        inside = (a in mask and b in mask) if fact["kind"] == "order" else (a in mask or b in mask)
        if not inside:
            continue
        mode = min(READING_MODE_RANK[areas.get(rooms[i].get("area") or "", default_mode)] for i in (a, b))
        if mode == 0 or (mode == 1 and fact["basis"] not in ("stated", "compared")):
            continue
        out.append({"id": fact["id"], "kind": fact["kind"], "a": a, "b": b, "value": fact["value"],
                    "sigma": fact["sigma"] / math.sqrt(weight), "source": "reading", "rank": 5,
                    "rise": fact.get("rise"), "tier": "exit"})
    return out


def order_states(orders, height, members):
    """How the readings' orders stand on these heights: broken (the upper room not over the lower), short of their
    margin, kept."""
    out = collections.Counter()
    for fact in orders:
        a, b = fact["a"], fact["b"]
        if a not in members or b not in members:
            continue
        gap = height[b] - height[a]
        out["kept" if gap >= fact["value"] - 1e-6 else "short" if gap > 1e-6 else "broken"] += 1
    return {k: out[k] for k in ("broken", "short", "kept")}


def reading_pass(rooms, ids, members, edges, wire_d, limit_of, held, named, channel, height, prior_weight, prior, readings, silent=frozenset()):
    """The readings in the first map-wide solve (TODO Y.1 option A), in place in `height` (the first solve's).

    1. Each exit with a reading's rise: the reading (rank 5), the exit's word cue (rank 6, 2.0 * its words) and
       MMapper's FALL and FLOW (rank 2) through the sign rule (exit_verdict()). The target is the weighted mean of what
       survives, the cue at 1.0 and the readings at weight / sigma^2, held within the exit's step limit; FALL, FLOW and
       CLIMB keep their floors after it, as in the first solve. An exit no reading speaks of keeps its wire.
    2. Not read: a reading on a room the solve holds (`held`: the river channel alone; no area of the knowledge layer
       is held, the Pandora map only seeds positions), on a way up or down (the client raises it), one the hand vetoes, one putting a water room over
       a dry room it joins, an order against FLOW, an order whose rise was not taken.
    3. The solve is of the CHANGE from the first solve's heights (that solve's own residual, which its 120 sweeps
       leave, is not solved again, so a room no reading reaches stands exactly where it stood): every free room is
       pulled to its old height at prior_weight + anchor and never moved more than `cap`, and a short or broken order
       becomes an edge of inequality_weight aiming `slack` past its margin, at most `rounds` times (checked with the
       names' lifts on).
    4. A silent room (heights.silent, `silent`) takes no reading and no other room hears it: it stands as it stood, and
       room_heights() places it last from the rooms round it.
    Returns (the report, the orders taken)."""
    opts = readings["settings"]
    weight_factor, anchor, cap = float(opts["weight"]), float(opts["anchor"]), float(opts["cap"])
    landform_weight = float(opts["landform_weight"])
    strong, slack = float(opts["inequality_weight"]), float(opts["slack"])
    areas, default_mode = opts.get("areas") or {}, opts["mode"]
    veto = readings.get("veto") or set()
    dropped, applied = collections.Counter(), collections.Counter()

    def rank_of(i):
        return READING_MODE_RANK[areas.get(rooms[i].get("area") or "", default_mode)]

    def watery(i):
        return rooms[i]["terrain"] in WATERY

    by_exit = collections.defaultdict(list)
    orders = []
    for fact in sorted(readings["facts"], key=lambda f: f["id"]):
        a, b = fact["a"], fact["b"]
        if fact["id"] in veto:
            dropped["%s: vetoed by the hand" % fact["kind"]] += 1
            continue
        if a not in members or b not in members or a == b:
            dropped["%s: a room that is not on the land" % fact["kind"]] += 1
            continue
        mode = min(rank_of(a), rank_of(b))
        if mode == 0:
            dropped["%s: an area with the readings off" % fact["kind"]] += 1
            continue
        if mode == 1 and fact["basis"] not in ("stated", "compared"):
            dropped["%s: an implied reading in an area of stated readings" % fact["kind"]] += 1
            continue
        if a in silent or b in silent:
            dropped["%s: a silent room (heights.silent)" % fact["kind"]] += 1
            continue
        if a in held or b in held:
            dropped["%s: a held room (the river channel)" % fact["kind"]] += 1
            continue
        key = (a, b) if a < b else (b, a)        # the edges' own key (room_heights())
        e = edges.get(key)
        if e is None:
            dropped["%s: no exit on the land between the rooms" % fact["kind"]] += 1
            continue
        if e["pair"]:
            dropped["%s: a way up or down (the client raises it)" % fact["kind"]] += 1
            continue
        value = fact["value"]
        upper = b if value > 1e-9 else a if value < -1e-9 else None
        if upper is not None and watery(upper) and not watery(a if upper == b else b):
            dropped["%s: water over a dry room it joins" % fact["kind"]] += 1
            continue
        if fact["kind"] == "order":
            if e["flow"] and b == (key[1] if e["flow"] < 0 else key[0]):
                dropped["%s: an order against FLOW" % fact["kind"]] += 1
                continue
            orders.append(fact)
        else:
            by_exit[key].append((fact, value if key == (a, b) else -value))
    # --- The exits' wires.
    changed, lost, taken, landform_rooms = {}, set(), set(), set()
    conflicts = 0
    for key in sorted(by_exit, key=lambda k: (int(k[0]), int(k[1]))):
        a, b = key
        e = edges[key]
        items = [{"rank": SOURCE_RANK["reading"], "value": value, "fact": fact, "what": "reading"} for fact, value in by_exit[key]]
        if e["word"]:
            items.append({"rank": SOURCE_RANK["room_desc"], "value": 2.0 * max(-2, min(2, e["word"])), "what": "cue"})
        if e["fall"]:
            items.append({"rank": SOURCE_RANK["exits"], "value": 3.0 * sign_of(e["fall"]), "what": "FALL"})
        if e["flow"]:
            items.append({"rank": SOURCE_RANK["exits"], "value": 0.3 * sign_of(e["flow"]), "what": "FLOW"})
        kept, gone, _, _ = exit_verdict(items)
        for item, why in gone:
            if item["what"] == "reading":
                lost.add(item["fact"]["id"])
                dropped["sign rule: " + why] += 1
        conflicts += 1 if gone else 0
        reads = [item for item in kept if item["what"] == "reading"]
        if not reads:
            continue
        total = weight = 0.0
        for item in kept:
            if item["what"] == "cue":
                total, weight = total + item["value"], weight + 1.0
        sigma = min(item["fact"]["sigma"] for item in reads)
        w = weight_factor / (sigma * sigma)
        if any(item["fact"].get("from") for item in reads):
            w *= landform_weight
            landform_rooms.update(key)
        total += w * sum(item["value"] for item in reads) / len(reads)
        weight += w
        for item in reads:
            taken.add(item["fact"]["id"])
            applied["rise (%s)" % item["fact"]["basis"]] += 1
        limit = limit_of[key]
        target = max(-limit, min(limit, total / weight))
        if e["fall"]:
            way = sign_of(e["fall"])
            target, weight = way * max(target * way, 3.0), max(weight, 1.0)
        if e["flow"]:
            target = max(target, 0.3) if e["flow"] > 0 else min(target, -0.3)
            weight = max(weight, 0.6)
        if e["vertical"]:
            target, weight = (2.5 if e["vertical"] > 0 else -2.5), 1.0
        if e["climb"]:
            way = sign_of(target) or (1 if prior[b] > prior[a] else -1)
            target, weight = way * max(abs(target), 3.5), max(weight, 0.8)
        if (target, weight) != wire_d[key]:
            changed[key] = (target, weight)
    bounds = []
    for fact in orders:
        if fact.get("rise") in lost:
            dropped["an order whose rise lost the sign rule"] += 1
        elif fact.get("rise") not in taken:
            dropped["an order whose rise was not taken"] += 1
        else:
            applied["order (%s)" % fact["basis"]] += 1
            bounds.append(fact)
            if fact.get("from"):
                landform_rooms.update((fact["a"], fact["b"]))
    # --- The solve of the change from the first solve's heights.
    free = {i for i in ids if i not in held and i not in silent}
    base = {i: height[i] for i in ids}
    reach = {i: cap for i in free}

    def lift(i):
        return 0.0 if i in channel else named.get(i, 0.0)

    def system(active):
        """Each room's neighbours with their weights, and the source the changed wires and the active orders give it:
        the first solve's equation with the new wires, less that solve's own residual."""
        adjacent = collections.defaultdict(dict)
        source = collections.defaultdict(float)
        for (a, b), (_, weight) in wire_d.items():
            if a in silent or b in silent:
                continue
            adjacent[a][b] = adjacent[a].get(b, 0.0) + weight
            adjacent[b][a] = adjacent[b].get(a, 0.0) + weight
        extra = [(key, wire_d[key], changed[key]) for key in sorted(changed, key=lambda k: (int(k[0]), int(k[1])))]
        for index in sorted(active):
            fact = bounds[index]
            extra.append(((fact["a"], fact["b"]), (0.0, 0.0), (fact["value"] + slack - (lift(fact["b"]) - lift(fact["a"])), strong)))
        for (a, b), (t0, w0), (t1, w1) in extra:
            adjacent[a][b] = adjacent[a].get(b, 0.0) + w1 - w0
            adjacent[b][a] = adjacent[b].get(a, 0.0) + w1 - w0
            # The wire wants b to stand t over a.
            source[a] += w1 * (base[b] - t1 - base[a]) - w0 * (base[b] - t0 - base[a])
            source[b] += w1 * (base[a] + t1 - base[b]) - w0 * (base[a] + t0 - base[b])
        return adjacent, source

    def standing(i):
        return base[i] + delta.get(i, 0.0) + lift(i)

    delta, rounds, active = {}, [], set()
    for round_number in range(int(opts["rounds"]) + 1):
        adjacent, source = system(active)
        dirty = sorted({i for i in source if i in free} | {i for i in delta if i in free}, key=int)
        # a wire is a spring to the other room's change (target 0: the first solve's own residual is not solved again); a held room's change is 0
        springs = {i: [(j, w, 0.0) for j, w in row.items()] for i, row in adjacent.items()}
        wake = {i: [i] + [j for j in adjacent.get(i, ()) if j in free] for i in free}
        sweeps, dirty = solver.active_set(dirty, delta, springs, source, {i: prior_weight + anchor for i in free},
                                          {i: -r for i, r in reach.items()}, reach,
                                          passes=int(opts["passes"]), tolerance=opts["tolerance"], key=int, wake=wake)
        short = [index for index, fact in enumerate(bounds)
                 if index not in active and standing(fact["b"]) - standing(fact["a"]) < fact["value"] - 1e-6]
        rounds.append({"sweeps": sweeps, "edges": len(active), "unsettled": len(dirty), "orders_short_or_broken_outside": len(short)})
        if not short or round_number == int(opts["rounds"]):
            break
        active.update(short)
    for i in sorted(delta, key=int):
        if delta[i]:
            height[i] = base[i] + delta[i]
    moves = sorted(abs(v) for v in delta.values() if abs(v) >= 0.05)
    report = {
        "what": "The room readings' heights in the first map-wide solve (TODO Y.1 option A): their rises on the exits "
                "and their orders as near-hard bounds, solved as a change from the first solve's heights.",
        "settings": {k: opts[k] for k in sorted(opts)}, "file": readings.get("report", {}),
        "facts": {"applied": dict(sorted(applied.items())), "dropped": dict(sorted(dropped.items()))},
        "exits": {"with_a_reading": len(by_exit), "wires_changed": len(changed), "sign_conflicts": conflicts},
        "orders": {"taken": len(bounds), "made_edges": len(active),
                   "after_the_solve": order_states(bounds, {i: standing(i) for i in ids}, members)},
        "rounds": rounds,
        "moved": {"rooms": len(moves), "median": round(moves[len(moves) // 2], 3) if moves else 0.0,
                  "p90": round(moves[9 * len(moves) // 10], 3) if moves else 0.0, "max": round(moves[-1], 3) if moves else 0.0,
                  "at_the_cap": sum(1 for i, v in delta.items() if abs(v) >= reach.get(i, cap) - 1e-9),
                  "landform_rooms": len(landform_rooms & free)},
        "held_rooms": len(held & set(ids))}
    return report, bounds


def load_readings(mm, path):
    """{MMapper id: reading} of the stored readings (tools/room_reading.py's store, keyed by the overlay keys it
    makes with its own salt, which differ from ours only for the rare `local:` keys)."""
    from bake import pandora_match as pm, room_reading
    store = room_reading.stored_readings([path])
    own = pm.overlay_keys(mm, 'reading')
    index = {key: i for i, key in own.items()}
    return {index[key]: r for key, r in store.items() if key in index}
