#!/usr/bin/env python3
"""Freeze a room's hand lines into exact ones (ADR 0210, step 3): every hand line the game drew becomes one exact line per
drawn copy, at the place, bearing and height the game laid it (tools/props_placed_dump.gd, schema 2), in the exact line's
fields (<storage>/advice-2026-12-01-props/EXACT-HAND-LINE.md, the Blue Mountains session's draft):

  wall:  {"prop", "pieces", "anchor": "wall", "side", "along", "off", "up", "facing", "height", "tint", "evidence"}
  floor: {"prop", "pieces", "anchor": "floor", "at": [east, north], "facing", "height", "tint", "evidence"}

Either may carry `state`, a read row's own (`out`: a fire the room's words call cold). `pieces` is always a list of catalogue keys in laying order. A copy is on a wall where it hangs or stands within WALL_REACH of its
side line, `off` measured from that line (the resolver adds nothing); anything else stands on the floor at `at`. A wall line's `facing` is turned from the wall (0 into the room), a floor line's is the room's bearing (0 north, clockwise).
A line the game drew nowhere goes to the curator list with its reason, never to a line. The tool only PROPOSES: it writes a
candidate file and a summary, and changes no overlay (the user's step 3 plan: the freeze is checked before it is applied).

  python3 tools/props_freeze.py --dump=<storage>/props-placed/props_placed.json.gz [--readings=data/overlays/readings.json]
      [--room=mume:KEY ...] [--out=<storage>/props-freeze/candidate.json]
"""
from __future__ import annotations

import argparse
import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# The bearing that looks into the room from each wall (0 north, clockwise).
INTO = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
WALL_REACH = 1.0       # metres from the side line within which a standing copy is a wall line (the Blue Mountains session, 2026-12-01)
FROZEN = "frozen from the game's own placement (props_placed_dump, ADR 0210 step 3); was: "


def load_dump(path):
    with gzip.open(path, "rt", encoding="utf-8") as f:
        table = json.load(f)
    if int(table.get("schema", 0)) < 2:
        raise SystemExit("props_freeze: %s is schema %s; run tools/props_placed_dump.gd (schema 2) again" % (path, table.get("schema")))
    return table


def entry_of(value):
    """A hand list's value as a dict, as MapOverlay.entry_of() reads it: a bare string is the prop."""
    return dict(value) if isinstance(value, dict) else {"prop": str(value)}


def hand_ids(lines):
    """The item id MapOverlay.listed_items() gives each hand line: "hand:<prop>#<n>", n counting that prop in the list."""
    counted = {}
    out = []
    for value in lines:
        prop = str(entry_of(value).get("prop", ""))
        out.append("hand:%s#%d" % (prop, counted.get(prop, 0)))
        counted[prop] = counted.get(prop, 0) + 1
    return out


def facing_on_wall(bearing, side):
    return round((float(bearing) - INTO[side]) % 360.0, 1)


def exact_lines(line, row):
    """The exact lines for one hand line `line` and its dump row `row` (one per drawn copy), and the curator note or None."""
    line = entry_of(line)
    drawn = row.get("drawn") or []
    if not drawn:
        return [], {"prop": line.get("prop"), "why_not": row.get("why_not") or "not drawn", "was": line}
    tint = line.get("tint") if isinstance(line.get("tint"), str) else "none"
    evidence = FROZEN + str(line.get("evidence", ""))
    out = []
    for copy in drawn:
        exact = {"prop": str(line.get("prop", row.get("prop", ""))), "pieces": list(copy.get("pieces") or [])}
        wall = copy.get("wall")
        if wall and (copy.get("hung") or float(wall["off"]) <= WALL_REACH):
            exact.update({"anchor": "wall", "side": wall["side"], "along": wall["along"], "off": wall["off"], "up": copy["up"],
                          "facing": facing_on_wall(copy["bearing"], wall["side"])})
        else:
            exact.update({"anchor": "floor", "at": list(copy["at"]), "facing": round(float(copy["bearing"]) % 360.0, 1)})
        exact.update({"height": copy["height"], "tint": tint, "evidence": evidence})
        out.append(exact)
    return out, None


def freeze(dump, readings, only=()):
    """{room key: {"exact": [...], "curator": [...], "lines": n}} for every room with hand lines that the dump built."""
    rooms = readings.get("rooms", readings)
    result = {}
    for key, patch in rooms.items():
        if only and key not in only:
            continue
        lines = patch.get("hand") if isinstance(patch, dict) else None
        if not lines:
            continue
        rows = {str(r.get("id")): r for r in dump.get("rooms", {}).get(key, [])}
        exact, curator = [], []
        for line, item_id in zip(lines, hand_ids(lines)):
            row = rows.get(item_id)
            if row is None:
                curator.append({"prop": entry_of(line).get("prop"), "why_not": "not in the dump (room not built, or the line was refused)", "was": entry_of(line)})
                continue
            made, note = exact_lines(line, row)
            exact.extend(made)
            if note:
                curator.append(note)
        result[key] = {"lines": len(lines), "exact": exact, "curator": curator}
    return result


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--dump", required=True)
    parser.add_argument("--readings", default=str(ROOT / "data" / "overlays" / "readings.json"))
    parser.add_argument("--room", action="append", default=[])
    parser.add_argument("--out", default="")
    args = parser.parse_args(argv)
    with open(args.readings, encoding="utf-8") as f:
        readings = json.load(f)
    result = freeze(load_dump(args.dump), readings, set(args.room))
    lines = sum(r["lines"] for r in result.values())
    exact = sum(len(r["exact"]) for r in result.values())
    curator = sum(len(r["curator"]) for r in result.values())
    if args.out:
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out).write_text(json.dumps(result, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("props_freeze: %d rooms, %d hand lines -> %d exact lines, %d to the curator list%s"
          % (len(result), lines, exact, curator, " -> " + args.out if args.out else ""))
    for key, r in sorted(result.items()):
        for note in r["curator"]:
            print("  curator %s %s: %s" % (key, note["prop"], note["why_not"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
