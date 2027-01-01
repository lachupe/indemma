from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.ways import way_records
from tools.house_lab import hobbit_plans, homes, outer_crowns, outer_homes


def way_facts(space: str, plan: dict, rows: dict) -> dict:
    row = rows.get(plan["way"])
    if row is None or row["drawer"] != "model:" + space or "closed" not in row["states"]:
        raise ValueError(f"{space}: {plan['way']} is no shutting way into it; build its plan anew")
    size = row["leaf"]["size"]
    if any([face["window"]["width"], face["window"]["height"]] != size for face in row["faces"].values()):
        raise ValueError(f"{space}: {plan['way']} has two different openings")
    return {"way_opening": size, "leaf_kind": row["leaf"]["kind"]}


def refit(space: str, plan: dict, rows: dict) -> dict:
    if space == outer_crowns.KHUZUR:
        return outer_crowns.khuzur_plan(rows)
    if "way" not in plan or "way_opening" not in plan:
        return plan
    facts = way_facts(space, plan, rows)
    if "look" not in plan:
        return plan | facts
    look = homes.Look.from_saved(plan["look"])
    slim = homes.fitted(look, facts["way_opening"], facts["leaf_kind"])
    if slim == look:
        return plan | facts
    return plan | homes.laid(slim, plan["look"]["seed"], plan["door_side"]) | facts


def relaid(space: str, plan: dict) -> dict:
    """The stored plan laid again from its stored look, with every other fact kept."""
    if "length" not in plan.get("look", {}) or "wall" not in plan["look"]:
        return plan
    way = plan["shut"][0]["way"] if plan.get("shut") else None
    made = homes.laid(homes.Look.from_saved(plan["look"]), plan["look"]["seed"], plan["door_side"], way)
    if plan["leaf_kind"] == "none":
        made["placements"] = [row for row in made["placements"] if row["part"] != "door_leaf"]
    colours = {held: overrides.get("door_window") for held, _, overrides in outer_homes.OPERABLE_HOMES}
    return plan | outer_homes.with_door_window(made, colours.get(space))


def dumped(doc: dict) -> str:
    return json.dumps(doc, separators=(",", ":"))


def lay_again(check: bool) -> int:
    stale = []
    for path in (outer_crowns.OUT_PATH, outer_homes.OUT_PATH):
        doc = json.loads(path.read_text(encoding="utf-8"))
        made = {space: json.loads(json.dumps(relaid(space, plan))) for space, plan in doc["spaces"].items()}
        stale += [space for space, plan in made.items() if plan != doc["spaces"][space]]
        if not check:
            path.write_text(dumped(doc | {"spaces": made}), encoding="utf-8")
    print(f"{'stale' if check else 'laid again'}: {len(stale)} {' '.join(stale)}")
    return int(check and bool(stale))


def main() -> int:
    ask = argparse.ArgumentParser(description="Gives every outer home the opening and leaf kind of its baked way, its house kept; a barn with a narrower way gets the slim door")
    ask.add_argument("--world", type=Path, default=ROOT, metavar="CHECKOUT", help="the checkout whose data/world is read; without it this one")
    ask.add_argument("--check", action="store_true", help="write nothing, exit 1 where a stored plan does not fit its way")
    ask.add_argument("--lay", action="store_true", help="lay every stored home again from its stored look, without reading a baked world; for a change of the rule that lays them")
    given = ask.parse_args()
    if given.lay:
        return lay_again(given.check)
    rows = way_records.read_sides(way_records.path_in(given.world / "data" / "world"))
    stale = []
    for path in (outer_crowns.OUT_PATH, outer_homes.OUT_PATH):
        doc = json.loads(path.read_text(encoding="utf-8"))
        made = {space: json.loads(json.dumps(refit(space, plan, rows))) for space, plan in doc["spaces"].items()}
        stale += [space for space, plan in made.items() if plan != doc["spaces"][space]]
        if not given.check:
            path.write_text(dumped(doc | {"spaces": made}), encoding="utf-8")
    held = json.loads(hobbit_plans.ROWS.read_text(encoding="utf-8"))
    for spec in held["houses"].values():
        if "way" in spec:
            facts = way_facts(spec["space"], spec, rows)
            if any(spec[name] != value for name, value in facts.items()):
                stale.append(spec["space"])
                spec.update(facts)
    if not given.check:
        hobbit_plans.ROWS.write_text(json.dumps(held, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{'stale' if given.check else 'refitted'}: {len(stale)} {' '.join(stale)}")
    return int(given.check and bool(stale))


if __name__ == "__main__":
    sys.exit(main())
