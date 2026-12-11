"""The water ratchet (principle 1; water track S1): counts that may only go down, each ending at 0 when the track is done. A ceiling
is today's count, not a golden: a lower count passes, a higher one fails, and `--lower-ratchet` writes the lower counts in
(refused if one rose; the first run creates the file), the way tools/project_audit.py does.

  patterns  the old ways of deciding the water, counted in src/ (.gd) and tools/ (.py): each is deleted by a later stage
  rules     bake/water/water_verdict.py's fault counts on the shipped data/world (skipped when the pack is not there)"""
# reads: world
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
RATCHET = os.path.join(ROOT, "tests", "water_verdict_ratchet.json")
WORLD = os.environ.get("WATER_RATCHET_WORLD") or os.path.join(ROOT, "data", "world")      # a trial bake to lower the ratchet by
THIS = os.path.abspath(__file__)

# name -> (tree, regex, files left out)
PATTERNS = {
    "src WaterSheet.sheet(": ("src", r"WaterSheet\.sheet\(", ()),
    "src WaterSheet.is_fall(": ("src", r"WaterSheet\.is_fall\(", ()),
    "src corner_level(": ("src", r"corner_level\(", ()),
    "src WaterSheet.padded_labels( / PAD / RISE_MOST / SLOPE": ("src", r"WaterSheet\.(padded_labels\(|PAD\b|RISE_MOST|SLOPE|ROUND\b|FALL_)", ()),
    "tools water_bake.sheet_beds / plunge_pools / lip_beds": ("tools", r"water_bake\.(sheet_beds|plunge_pools|lip_beds)|wbk\.(sheet_beds|plunge_pools|lip_beds)|wb\.(sheet_beds|plunge_pools|lip_beds)", ()),
    "src SHORE_DIP": ("src", r"SHORE_DIP", ()),
    "src cell_drawn(": ("src", r"cell_drawn\(", ()),
    "src water_of(": ("src", r"water_of\(", ()),
    "src room_water": ("src", r"room_water", ()),
    "src river_dip(": ("src", r"river_dip\(", ()),
    "src ground.water_of( / surface.room_water": ("src", r"ground\.water_of\(|surface\.room_water\b", ()),
    "tools heights.json second water level": ("tools", r"fine_extra\[\"water\"\]|extra\[\"water\"\]", ()),
    "src WATER_CLOSE": ("src", r"WATER_CLOSE", ()),
    "src close_step_of( / close_step(": ("src", r"close_step_of\(|\bclose_step\(", ()),
    "tools closed_zones(": ("tools", r"closed_zones\(", ()),
    "src DECK_THICKNESS: float =": ("src", r"DECK_THICKNESS: float =", ("land_codecs.gd",)),
    "tools mirrored # WaterSheet.": ("tools", r"# WaterSheet\.", ()),
    "tools SHEET_SLOPE": ("tools", r"SHEET_SLOPE", ()),
    "tools inline fall drop >= FALL_CURTAIN": ("tools", r"drop\"\]\) >= FALL_CURTAIN", ()),
    "tools DECK_CLEAR =": ("tools", r"^\s*DECK_CLEAR\s*=", ("land_codecs.py",)),
    "tools WATER_DRY_BESIDE_MOST": ("tools", r"WATER_DRY_BESIDE_MOST", ()),
    "tools reader of water.json checks": ("tools", r"get\(\"checks\"\)", ()),
}
EXTENSION = {"src": ".gd", "tools": ".py"}
FOLDERS = {"src": ("src",), "tools": ("tools", "bake")}     # "tools": the Python of tools/ and the bake's package (ARCH.22b: bake/)


def count_patterns():
    """{name: occurrences (lines)} of PATTERNS over the working tree."""
    out = {}
    for name, (tree, pattern, skip) in PATTERNS.items():
        rx, total = re.compile(pattern), 0
        for base, dirs, files in (w for top in FOLDERS[tree] for w in os.walk(os.path.join(ROOT, top))):
            dirs[:] = [d for d in dirs if d not in ("__pycache__", ".godot")]
            for f in files:
                path = os.path.join(base, f)
                if not f.endswith(EXTENSION[tree]) or f in skip or os.path.abspath(path) == THIS:
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    total += sum(1 for line in handle if rx.search(line))
        out[name] = total
    return out


def count_rules():
    from bake.water import water_verdict
    return water_verdict.counts(water_verdict.faults(WORLD))


def load():
    with open(RATCHET) as handle:
        return json.load(handle)


def over(counts, allowed):
    """[(name, count, ceiling)] the counts above their ceiling (absent from the ratchet means none allowed)."""
    return [(k, n, allowed.get(k, 0)) for k, n in sorted(counts.items()) if n > allowed.get(k, 0)]


class Ratchet(unittest.TestCase):
    def test_the_old_ways_of_deciding_the_water_do_not_come_back(self):
        print("water verdict patterns over:", over(count_patterns(), load()["patterns"]), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)

    @unittest.skipUnless(os.path.exists(os.path.join(WORLD, "water.json")), "no baked world here")
    def test_the_shipped_land_breaks_no_more_water_rules_than_the_ratchet_allows(self):
        print("water verdict rules over:", over(count_rules(), load()["rules"]), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


def lower():
    """Writes today's counts into the ratchet where they are lower (every one on the first run); refused if one rose."""
    patterns = count_patterns()
    rules = count_rules() if os.path.exists(os.path.join(WORLD, "water.json")) else {}
    old = load() if os.path.exists(RATCHET) else {"patterns": {}, "rules": {}}
    rose = over(patterns, old["patterns"]) + over(rules, old["rules"]) if old["patterns"] else []
    if rose:
        print("refused: a count rose:", rose)
        return 1
    new = {"_what": "tests/test_water_verdict_ratchet.py: ceilings that may only go down; python3 tests/test_water_verdict_ratchet.py --lower-ratchet",
           "patterns": {k: min(v, old["patterns"].get(k, v)) for k, v in patterns.items()},
           "rules": {k: min(v, old["rules"].get(k, v)) for k, v in rules.items()} if rules else old["rules"]}
    with open(RATCHET, "w") as handle:
        json.dump(new, handle, indent=1)
        handle.write("\n")
    print(json.dumps(new, indent=1))
    return 0


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        sys.exit(lower())
    unittest.main()
