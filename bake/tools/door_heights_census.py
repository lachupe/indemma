# ticket: FIX.1619
"""The doors' heights census (FIX.1619): the height solve of step 5h alone (read, fit and solve stages of one trial pass with no floor shifts, no
land stage, no bake store written), once per form of the door tie, and what each form does to the places whose doors stand on level ground.

Forms: none (no tie), all (every pair of a place's doors, DOOR_WEIGHT each: the form in the bake), shared (one total weight shared over a door's
pairs), all1 (every pair, weight 1). The census counts, for the places of two or more doors within the reach (level: the land under their doors
within LEVEL of each other), those whose doors stand more than STEP apart; each one left over gets its reason. It counts the exits over their
limits, and the rooms each form moves against none. Read-only on the map and the Arda inputs; writes OUT/door_heights.json alone."""
import collections
import itertools
import json
import statistics
import tempfile

from bake.inputs import way_in
from bake.inputs.rect_points import drawn_cell
from bake.land import heights_step, land_lay, room_heights, solve_prepare
from bake.shared import paths as store_paths
from bake.shared import snapshots
from bake.surface import land_compile
from bake.tools import door_stages

STEP = 2.4
LEVEL = 0.6
TOWNS = ("bree", "tharbad", "fornost", "rivendell", "grey havens")
FORMS = ("none", "all", "shared", "all1")
REAL_TIE = way_in.tie_doors
REAL_PAIRS = way_in.door_pairs


def tied_by(weight, shared):
    def tie(heard, pairs, ground, silent, edges):
        degree = collections.Counter(i for pair in pairs for i in pair)
        tied = {i: list(heard[i]) for i in ground}
        for a, b in pairs:
            if a in tied and b in tied and a not in silent and b not in silent and (a, b) not in edges:
                w = weight / max(degree[a], degree[b]) if shared else weight
                tied[a].append((b, ground[b] - ground[a], w))
                tied[b].append((a, ground[a] - ground[b], w))
        return tied
    return tie


def set_form(form):
    solve_prepare.door_pairs = (lambda *a: []) if form == "none" else REAL_PAIRS
    room_heights.tie_doors = {"none": REAL_TIE, "all": REAL_TIE, "shared": tied_by(way_in.DOOR_WEIGHT, True), "all1": tied_by(1.0, False)}[form]


def solve_once(args, objects, settle, form):
    set_form(form)
    one = heights_step.Pass(args, objects, settle, None, None)
    for stage in heights_step.STAGES[:3]:
        stage(one)
    return one


def places_of(one, prior):
    inside = {i for i in one.height if one.rooms[i]["z"] == 0}
    doors = collections.defaultdict(set)
    for sid, space in one.spaces.items():
        members = set(space["rooms"])
        for i in inside:
            if any(t in members for _d, targets, _f in one.rooms[i]["exits"] for t in targets):
                doors[sid].add(i)
    return {sid: sorted(found) for sid, found in doors.items() if len(found) >= 2}


def reach_of(rooms, found):
    return {(a, b) for a, b in itertools.combinations(found, 2)
            if max(abs(rooms[a]["x"] - rooms[b]["x"]), abs(rooms[a]["y"] - rooms[b]["y"])) <= way_in.DOOR_REACH}


def spread(values):
    return max(values) - min(values) if values else 0.0


def census(one, prior, places):
    rooms, height, first = one.rooms, one.height, one.solve["first_solve"]
    joined = {(a, b) for a, b, *_ in one.solve["limits"]}
    out = {"places": 0, "level": 0, "over": [], "leftover": {}, "rows": {}}
    for sid, found in places.items():
        out["rows"][sid] = [[i, round(prior[i], 2), round(first.get(i, height[i]), 2), round(height[i], 2), rooms[i]["terrain"], rooms[i]["x"], rooms[i]["y"]]
                            for i in found]
        near = sorted({i for pair in reach_of(rooms, found) for i in pair})
        if len(near) < 2:
            continue
        out["places"] += 1
        if spread([prior[i] for i in near]) > LEVEL:
            continue
        out["level"] += 1
        top = spread([height[i] for i in near])
        if top > STEP:
            low = spread([first.get(i, height[i]) for i in near])
            why = "undone after the first solve" if low <= STEP else "held in the first solve"
            if any(rooms[i]["terrain"] in ("water", "rapids", "underwater") for i in near):
                why = "water among the doors"
            if any((min(a, b), max(a, b)) in joined and abs(height[a] - height[b]) > STEP for a, b in itertools.combinations(near, 2)):
                why = "an exit joins two doors apart"
            out["over"].append({"space": sid, "doors": len(near), "spread": round(top, 2), "first": round(low, 2), "why": why})
            out["leftover"][why] = out["leftover"].get(why, 0) + 1
    return out


def stage_table(one, prior, places):
    """For each place of level doors that ends over STEP: its doors' heights after every stage, the spread at each, the first stage over STEP and
    the jump into it (from the stage before)."""
    stages, rows = door_stages.harvest["stages"], {}
    for sid, found in places.items():
        near = sorted({i for pair in reach_of(one.rooms, found) for i in pair})
        if len(near) < 2 or spread([prior[i] for i in near]) > LEVEL or spread([one.height[i] for i in near]) <= STEP:
            continue
        spreads = {name: round(spread([stages[name][i] for i in near if i in stages[name]]), 2) for name in door_stages.ORDER}
        first = next((name for name in door_stages.ORDER if spreads[name] > STEP), None)
        before = door_stages.ORDER[door_stages.ORDER.index(first) - 1] if first and first != door_stages.ORDER[0] else None
        rows[sid] = {"doors": {i: {name: stages[name].get(i) for name in door_stages.ORDER} for i in near}, "spreads": spreads, "first_over": first,
                     "jump": round(spreads[first] - (spreads[before] if before else 0.0), 2) if first else None,
                     "terrain": {i: one.rooms[i]["terrain"] for i in near}, "prior": {i: round(prior[i], 2) for i in near}}
    return rows


def over_limits(one):
    return {(a, b) for a, b, limit, *_ in one.solve["limits"] if abs(one.height[b] - one.height[a]) > limit + 0.01}


def moved(base, one, rooms):
    steps = {i: abs(one.height[i] - base[i]) for i in one.height if i in base}
    shifted = sorted((v for v in steps.values() if v > 0.05), reverse=True)
    named = {}
    for i, v in steps.items():
        text = " ".join(str(rooms[i].get(k, "")) for k in ("area", "name")).lower()
        for town in TOWNS:
            if v > 0.05 and town in text:
                named[town] = named.get(town, 0) + 1
    return {"moved": len(shifted), "median": round(statistics.median(shifted), 3) if shifted else 0.0, "largest": round(shifted[0], 2) if shifted else 0.0,
            "over_1": sum(1 for v in shifted if v > 1.0), "in_towns": named}


def main(argv=None):
    parser = heights_step.argument_parser()
    parser.set_defaults(out=tempfile.gettempdir())
    parser.add_argument("--forms", default=",".join(FORMS))
    parser.add_argument("--stages", action="store_true")
    parser.add_argument("--watch", default="14093,14094,14095,14101,14105,14096")
    args = parser.parse_args(argv)
    settle = heights_step.settle_of(args.map)
    objects = store_paths.scratch_dir("door-census-")
    land_compile.compile_into(args.map, objects, settle, heights_step.map_spaces.FOUND_PATH)
    parser_forms = args.forms.split(",")
    if args.stages:
        door_stages.install()
    base, base_over, rows = None, set(), {}
    for form in parser_forms:
        one = solve_once(args, objects, settle, form)
        small = snapshots.Pixels(one.arda["small"])
        heights = one.recipe["heights"]
        prior = {i: land_lay.prior_at(one.grid, small, heights["sea_value"], heights["height_curve"], *drawn_cell(one.rooms[i])) for i in one.height}
        row = census(one, prior, places_of(one, prior))
        over = over_limits(one)
        row["exits_over_limit"] = len(over)
        row["watch"] = {i: round(one.height[i], 2) for i in args.watch.split(",") if i in one.height}
        row["gap_14094_14095"] = round(one.height["14095"] - one.height["14094"], 2) if "14094" in one.height and "14095" in one.height else None
        if base is None:
            base, base_over = dict(one.height), over
            keys = list(one.rooms[next(iter(one.height))])
            row["room_keys"] = keys
        if args.stages:
            row["stage_table"] = stage_table(one, prior, places_of(one, prior))
        row["new_over"] = len(over - base_over)
        row["cured_over"] = len(base_over - over)
        row["moved"] = moved(base, one, one.rooms)
        rows[form] = row
        print(form, json.dumps({k: v for k, v in row.items() if k not in ("over", "rows", "stage_table")}), flush=True)
    with open(args.out.rstrip("/") + "/door_heights.json", "w", encoding="utf-8") as handle:
        json.dump(rows, handle, indent=1)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
