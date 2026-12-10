"""The cell facts' parity (FEAT.586): the bank, land and sea answers of bake/edge_land/answers.py (bake/land_cells.py) against the
GDScript land readers that still answer them in the Godot steps (LandAsk.land_bank, land_land_at, land_sea_at), on one land folder.

    python3 tools/edge_land_parity.py --land=DIR --questions=FILE --godot=FILE      compare with tools/edge_land_parity.gd's answers
    python3 tools/edge_land_parity.py --land=DIR --questions=FILE --map=M --godot=FILE --ask   run it first (one Godot, through a slot)

Exit 0 when every answer is equal; 1 lists the questions whose answers differ."""
import argparse
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edge_land import answers as land_answers  # noqa: E402
from bake.edges import land_ask  # noqa: E402


def compare(python, godot):
    differ = sorted(q for q in python if godot.get(q) != python[q])
    counts = {}
    for q in python:
        kind = land_answers.kind_of(q)
        held = counts.setdefault(kind, {"asked": 0, "said": 0, "differ": 0})
        held["asked"] += 1
        held["said"] += python[q] != land_ask.no_land(q)
        held["differ"] += q in differ
    return counts, differ


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--land", required=True)
    parser.add_argument("--questions", required=True)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--map", default="data/map")
    parser.add_argument("--ask", action="store_true")
    a = parser.parse_args(argv)
    with open(a.questions) as handle:
        questions = [q for q in json.load(handle) if land_answers.kind_of(q) in land_answers.OF_FILES]
    if a.ask:
        asked = a.godot + ".questions.json"
        with open(asked, "w") as handle:
            json.dump(questions, handle)
        status = subprocess.call(["env", "MUME_WORLD_FINE=%s" % os.path.abspath(a.land), "tools/godot_slot.sh", "./run.sh", "--headless",
                                  "--script", "tools/edge_land_parity.gd", "--", "--map=%s" % a.map, "--questions=%s" % asked,
                                  "--out=%s" % os.path.abspath(a.godot)], cwd=ROOT)
        if status:
            return status
    with open(a.godot) as handle:
        godot = json.load(handle)
    counts, differ = compare(land_answers.of_land(questions, a.land), godot)
    for kind, held in sorted(counts.items()):
        print("%-5s asked %6d, other than no land %5d, differ %d" % (kind, held["asked"], held["said"], held["differ"]))
    for q in differ:
        print("  %s: python %r, godot %r" % (q, land_answers.of_land([q], a.land)[q], godot.get(q)))
    return 1 if differ else 0


if __name__ == "__main__":
    sys.exit(main())
