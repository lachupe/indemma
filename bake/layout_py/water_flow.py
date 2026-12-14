"""Which way water runs (WaterFlow.paces, give_paces, field, solve): a direction and a pace for every water room, spread from the exits
marked FLOW through the water rooms that touch. Vector maths are float32 (bake.ways.vec32); the pace sums are doubles as the GDScript
floats are. The layout keeps the given paces and the solved field as its metadata, as the dumps hold them."""
from __future__ import annotations

import math

from bake.layout_py import ground_choice, land_read, layout_land, rule_views
from bake.layout_py.godot_values import Vector3
from bake.layout_py import map_layout
from bake.layout_py.map_layout import HORIZONTAL as SIDES
from bake.shared import vec32 as v32
from bake.shared import vocab

WATERY = vocab.terrain("water_and_under")
PACE = {"RAPIDS": 1.8, "WATER": 1.0, "SHALLOW": 0.55, "UNDERWATER": 0.45}
WORLD = {"west": (-1.0, 0.0), "north": (0.0, -1.0), "east": (1.0, 0.0), "south": (0.0, 1.0)}
PASSED = 0.9
ALONG = 0.35
ROUNDS = 400
FALL = 0.05
REACH = 6
ZERO = (0.0, 0.0)
PACE_META = "water_pace"
FLOW_META = "water_flow"


def paces(catalogue, overlay):
    result = {}
    if overlay is None:
        return result
    rooms = overlay.data.get("rooms", {})
    for rid, entry in rooms.items():
        if not isinstance(entry, dict) or "water_pace" not in entry or str(rid) not in catalogue.rooms:
            continue
        value = entry["water_pace"]
        if isinstance(value, dict):
            value = value.get("pace")
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            result[str(rid)] = min(max(float(value), 0.0), 4.0)
    return result


def give_paces(layout, given):
    had = layout.meta.get(PACE_META, {})
    if had != given:
        layout.meta[PACE_META] = given
        layout.meta.pop(FLOW_META, None)


def field(catalogue, layout):
    key = [layout.version, layout.surface_version, layout.places.version, len(catalogue.rooms)]
    kept = layout.meta.get(FLOW_META, {})
    if kept.get("key", []) == key:
        return kept["flows"]
    flows = solve(catalogue, layout)
    layout.meta[FLOW_META] = {"key": key, "flows": flows}
    return flows


def passed_to(beside, direction, weight):
    total = ZERO
    strength = 0.0
    for other, to in beside.items():
        if other not in direction:
            continue
        there = direction[other]
        share = v32.dot(there, to)
        passed = (to if share > 0.0 else v32.neg(to)) if abs(share) > ALONG else there
        total = v32.add(total, v32.mul(passed, weight[other]))
        strength += weight[other]
    return total[0], total[1], v32.r(strength)


def solve(catalogue, layout):
    view = rule_views.CatalogueView(catalogue)
    water = {rid: True for rid in catalogue.rooms if view.field(rid, "terrain", "") in WATERY}
    near = {rid: {} for rid in water}
    for rid in water:
        for side in range(4):
            way = WORLD[SIDES[side]]
            for other in view.targets(rid, SIDES[side]):
                if other in water and other != rid:
                    near[rid][other] = way
                    if rid not in near[other]:
                        near[other][rid] = v32.neg(way)
            for other in map_layout.beside(layout, rid, side):
                if other in water and other != rid and other not in near[rid]:
                    near[rid][other] = way
    direction, weight, agreed = {}, {}, {}
    seeded, seeds = {}, {}
    for rid in water:
        for side in range(4):
            entry = catalogue.rooms[rid]["exits"].get(SIDES[side], {})
            if "FLOW" not in entry.get("flags", []):
                continue
            way = WORLD[SIDES[side]]
            seeded[rid] = v32.add(seeded.get(rid, ZERO), way)
            seeds[rid] = seeds.get(rid, 0) + 1
            for other in view.targets(rid, SIDES[side]):
                if other in water:
                    seeded[other] = v32.add(seeded.get(other, ZERO), way)
                    seeds[other] = seeds.get(other, 0) + 1
    for rid in seeded:
        if v32.length(seeded[rid]) > 0.001:
            direction[rid] = v32.normalized(seeded[rid])
            weight[rid] = 1.0
            agreed[rid] = v32.length(seeded[rid]) / float(seeds[rid])
    frontier = list(direction)
    rounds = 0
    while frontier and rounds < ROUNDS:
        rounds += 1
        candidates = {}
        for rid in frontier:
            for other in near[rid]:
                if other not in direction:
                    candidates[other] = True
        settled, settled_weight, settled_agreed = {}, {}, {}
        for rid in candidates:
            given = passed_to(near[rid], direction, weight)
            total = (given[0], given[1])
            strength = given[2]
            if strength > 0.0 and v32.length(total) > 0.001:
                settled[rid] = v32.normalized(total)
                settled_agreed[rid] = min(1.0, v32.length(total) / strength)
                settled_weight[rid] = settled_agreed[rid] * PASSED * min(strength, 1.0)
        frontier = []
        for rid in settled:
            direction[rid] = settled[rid]
            weight[rid] = max(settled_weight[rid], 0.05)
            agreed[rid] = settled_agreed[rid]
            frontier.append(rid)
    if map_layout.has_land(layout):
        flow_over_land(layout, water, near, direction, weight, agreed)
    given = layout.meta.get(PACE_META, {})
    flows = {}
    for rid in water:
        terrain = view.field(rid, "terrain", "")
        opened = 0
        for side in range(4):
            for other in map_layout.beside(layout, rid, side):
                if other in water:
                    opened += 1
                    break
        spread = 1.0 if opened <= 2 else (0.6 if opened == 3 else 0.3)
        if rid not in direction:
            flows[rid] = Vector3(0.0, 0.0, 0.0)
            continue
        way = direction[rid]
        base = float(given.get(rid, PACE.get(terrain, 1.0)))
        mix = 0.4 + (1.0 - 0.4) * float(agreed.get(rid, 1.0))
        flows[rid] = Vector3(way[0], way[1], v32.r(base * spread * mix))
    return flows


def flow_over_land(layout, water, near, direction, weight, agreed):
    by_land = {}
    for rid in water:
        if rid in direction or land_read.under_bridge(layout, rid):
            continue
        own = water_surface(layout, rid)
        down = ZERO
        for other, way in near[rid].items():
            down = v32.add(down, v32.mul(way, own - water_surface(layout, other)))
        if v32.length(down) > FALL:
            direction[rid] = v32.normalized(down)
            weight[rid] = 0.6
            agreed[rid] = 1.0
            by_land[rid] = True
    for rid in water:
        if rid in direction or not land_read.under_bridge(layout, rid):
            continue
        way = under_bridge_way(layout, near, direction, rid)
        if way == ZERO:
            continue
        direction[rid] = way
        weight[rid] = 0.6
        agreed[rid] = 1.0
        for other in course_of(layout, near, rid):
            if land_read.under_bridge(layout, other) or (other in direction and (other not in by_land or v32.dot(direction[other], way) > 0.0)):
                continue
            given = passed_to(near[other], direction, weight)
            total = (given[0], given[1])
            if given[2] > 0.0 and v32.length(total) > 0.001 and v32.dot(total, way) > 0.0:
                direction[other] = v32.normalized(total)
                agreed[other] = min(1.0, v32.length(total) / given[2])
            else:
                direction[other] = way
                agreed[other] = 1.0
            weight[other] = 0.6


def course_of(layout, near, rid):
    ends = []
    bank = layout_land.deck_bank(layout, rid)
    for side in ((bank + 1) % 4, (bank + 3) % 4):
        for other in map_layout.beside(layout, rid, side):
            if other in near[rid]:
                ends.append(other)
                break
    return ends


def under_bridge_way(layout, near, direction, rid):
    ends = course_of(layout, near, rid)
    if len(ends) != 2:
        return ZERO
    onward = near[rid][ends[1]]
    along, heights = [], []
    for k in range(2):
        rings = reach_heights(layout, near, ends[k], rid)
        for step in range(len(rings)):
            along.append(float(step + 1) * (1.0 if k == 1 else -1.0))
            heights.append(rings[step])
    mean_along = mean_height = 0.0
    for k in range(len(along)):
        mean_along += along[k] / len(along)
        mean_height += heights[k] / len(along)
    spread = together = 0.0
    for k in range(len(along)):
        spread += (along[k] - mean_along) * (along[k] - mean_along)
        together += (along[k] - mean_along) * (heights[k] - mean_height)
    slope = together / spread if spread > 0.0 else 0.0
    if abs(slope) * REACH * 2.0 > FALL:
        return v32.neg(onward) if slope > 0.0 else onward
    passing = 0.0
    for end in ends:
        if end in direction:
            passing += v32.dot(direction[end], onward)
    if abs(passing) > 0.001:
        return onward if passing > 0.0 else v32.neg(onward)
    return ZERO


def reach_heights(layout, near, start, past):
    seen = {past: True, start: True}
    ring = [start]
    result = []
    while ring and len(result) < REACH:
        total = 0.0
        for room in ring:
            total += ground_choice.ground_under(layout, room)
        result.append(total / len(ring))
        following = []
        for room in ring:
            for other in near[room]:
                if other not in seen:
                    seen[other] = True
                    following.append(other)
        ring = following
    return result


def water_surface(layout, rid):
    level = ground_choice.deck_water(layout, rid)
    return ground_choice.ground_under(layout, rid) if math.isnan(level) else level


def lay_water(catalogue, overlay, layout):
    made = paces(catalogue, overlay)
    give_paces(layout, made)
    return made, field(catalogue, layout)
