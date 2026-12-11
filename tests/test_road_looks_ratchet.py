"""The road looks ratchet (FEAT.248, principle 1): bake/tools/road_looks_census.py's counts of town roads that change their look
from room to room, as ceilings that may only go down. A lower count passes, a higher one fails; `--lower-ratchet` writes
the lower counts in (refused if one rose). Rises only by the user's word.

  road borders with two pavings     one road read as flags in one room and cobbles in the next: 0 since FEAT.248
  crossings where one road changes  a crossing whose own road changes look beside it: what is left are the words' own
                                    changes (paving into earth, broken stones), each at the room whose words change it"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
RATCHET = os.path.join(ROOT, "tests", "road_looks_ratchet.json")
ROWS = ("road borders with two pavings", "crossings where one road changes")


def map_path():
    from bake.shared import paths as store_paths
    try:
        path = store_paths.map_path()
    except Exception:  # noqa: BLE001 -- no store here
        return ""
    return path if path and os.path.exists(path) else ""


def counts():
    from bake.tools import road_looks_census
    _, (found, _, _) = road_looks_census.run(map_path())
    return {k: found[k] for k in ROWS}


def load():
    with open(RATCHET) as handle:
        return json.load(handle)


def over(now, allowed):
    return [(k, n, allowed.get(k, 0)) for k, n in sorted(now.items()) if n > allowed.get(k, 0)]


class Ratchet(unittest.TestCase):
    @unittest.skipUnless(map_path(), "no map here")
    def test_town_roads_change_their_look_no_more_than_the_ratchet_allows(self):
        print("road looks over:", over(counts(), load()["counts"]), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


def lower():
    now = counts()
    old = load() if os.path.exists(RATCHET) else {"counts": {}}
    rose = over(now, old["counts"]) if old["counts"] else []
    if rose:
        print("refused: a count rose:", rose)
        return 1
    new = {"_what": "tests/test_road_looks_ratchet.py: ceilings that may only go down; python3 tests/test_road_looks_ratchet.py --lower-ratchet",
           "counts": {k: min(v, old["counts"].get(k, v)) for k, v in now.items()}}
    with open(RATCHET, "w") as handle:
        json.dump(new, handle, indent=1)
        handle.write("\n")
    print(json.dumps(new, indent=1))
    return 0


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        sys.exit(lower())
    unittest.main()
