"""FIX.795 step 4 (ADR 0228): a way that is climbed stands against something. Rules any correct bake satisfies, no map numbers:

  - every climbed end the room draws (climb, ladder, rope, rope ladder) names its support (model, face, tree, deck, or a hand's place); an
    end whose rooms hold nothing to lean on stands free as the climbed kind its words name, `branch` "free" (ADR 0408): no climbed way is
    drawn as stairs, a slope, a hole or a trapdoor for want of a support;
  - a support with a spot stands within 0.5 behind the way (of its footprint);
  - a bridge's ladder (a support "deck" with its line) hangs beside the deck, and its whole line is clear of the drawn land;
  - a climbed way up in a cave's hollow, seated by the shell (bake/cave_shell/ways.py lean_back()), has the rock within reach behind it and
    stands in the hollow, never in the rock (synthetic hollows).

The record checks read data/world/ways.json.gz (the bake's; tools: the fix795 gen_local.sh makes one for a worktree) and skip where it is
missing or predates step 4 (no end names a support: it needs the bake).

    python3 -m unittest tests.test_way_supports
"""
# reads: world
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.ways import way_records  # noqa: E402
from bake.cave_shell import ways as shell_ways  # noqa: E402
from bake.shared import way_shape  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
CLIMBS = ("climb", "ladder", "rope", "rope_ladder")
SUPPORTS = ("model", "face", "tree", "deck", "hand", "hang")
FREE = "free"
NO_SUPPORT = "none"
HANGING = ("rope", "rope_ladder")       # WayRules.HANGING: hang from their opening, never stand free
REACH = 0.5             # WayRules.SUPPORT_REACH
CELL = way_records.RoomFrame((0.0, 0.0))     # a one-cell room at the plan's origin: plan = its frame
DECK_HALF = way_shape.number("deck_width") / 2.0
LADDER_HALF = 0.35      # GroundWays.LADDER_HALF
LAND_SLACK = 0.15       # the way bake reads the land of its stage; the drawn land may differ by this much


def records():
    path = way_records.path_in(WORLD)
    if not os.path.exists(path):
        return None
    doc = way_records.read(path)
    if not any("support" in end for _k, _d, end in way_records.ends(doc)):
        return None
    return doc


def placed_material(end):
    """The way's material as its record's place carries it (`way_material` among the encoded args), "" where none."""
    args = (end.get("place") or {}).get("args") or []
    for i in range(0, len(args) - 1, 2):
        if args[i] == "s:way_material":
            return str(args[i + 1])[2:] if str(args[i + 1]).startswith("s:") else str(args[i + 1])
    return ""


def drawn_climbs(doc):
    for k, d, end in way_records.ends(doc):
        if end.get("arrow"):
            continue
        if end.get("way") in CLIMBS or end.get("branch") in ("no support", FREE):
            yield k, d, end


class SeatLeansBack(unittest.TestCase):
    """bake/cave_shell/ways.py lean_back() on a hollow whose rock wall stands at north = `wall` (depth = wall - north)."""

    def seat(self, start, wall=3.0, normal=(0.0, -1.0), size=(1.4, 1.3)):
        anchor = {"at": start, "size": size, "support": {"kind": "face", "at": [0.0, wall], "normal": list(normal)}}
        at = list(start)
        shell_ways.lean_back(lambda x, y: wall - y, anchor, at, CELL)
        return anchor, at

    def check_leaning(self, anchor, at, wall=3.0, half=0.65):
        back = at[1] + half
        self.assertGreaterEqual(wall - at[1], shell_ways.LEAN_CLEAR - 1e-6, "the way's middle stands in the hollow")
        self.assertLessEqual(wall - back, REACH + 1e-6, "the rock stands within reach behind its back")
        self.assertTrue(anchor["support"]["seated"])
        self.assertLessEqual(abs(anchor["support"]["at"][1] - wall), shell_ways.LEAN_STEP + 1e-6, "the support's spot is the rock found")

    def test_a_way_seated_far_out_comes_back_to_the_rock(self):
        anchor, at = self.seat([0.0, -1.0])
        self.check_leaning(anchor, at)

    def test_a_way_in_the_rock_comes_out_to_the_hollow(self):
        anchor, at = self.seat([0.0, 3.2])
        self.check_leaning(anchor, at)

    def test_a_way_without_a_support_is_left_where_it_stands(self):
        anchor = {"at": (0.0, 0.0), "size": (1.4, 1.3)}
        at = [0.0, 0.0]
        shell_ways.lean_back(lambda x, y: 3.0 - y, anchor, at, CELL)
        self.assertEqual(at, [0.0, 0.0])


class ClimbedWaysLean(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = records()

    def setUp(self):
        if self.doc is None:
            self.skipTest("no way records with supports in data/world (they come with the bake after FIX.795 step 4)")

    def test_every_climbed_way_names_its_support_or_stands_free(self):
        bad = []
        for k, d, end in drawn_climbs(self.doc):
            support = end.get("support") or {}
            kind = support.get("kind")
            if end.get("branch") == FREE:
                if end.get("way") not in CLIMBS or kind != NO_SUPPORT:
                    bad.append("%s %s: stands free as a %s with support %r" % (k, d, end.get("way"), kind))
            elif end.get("branch") == "no support":
                if end.get("way") in CLIMBS or not end.get("ground"):
                    bad.append("%s %s: no support, a %s drawn for a %s" % (k, d, end.get("way"), end.get("climbed") or end.get("way")))
            elif kind == NO_SUPPORT and support.get("column"):
                if end.get("way") not in CLIMBS:
                    bad.append("%s %s: a %s under a free climb" % (k, d, end.get("way")))
            elif kind not in SUPPORTS:
                bad.append("%s %s: a %s with support %r (branch %s)" % (k, d, end.get("way"), kind, end.get("branch")))
        self.assertEqual(bad, [], "%d climbed ways lean on nothing:\n%s" % (len(bad), "\n".join(bad[:40])))

    def test_a_rope_hangs_and_never_stands_free(self):
        # WayRules.HANGING: a rope or rope ladder hangs from its opening; never a flight in its place, nor a flight in a rope's material.
        bad = []
        for k, d, end in way_records.ends(self.doc):
            if end.get("arrow"):
                continue
            if end.get("climbed") in HANGING:
                bad.append("%s %s: a %s drawn as a %s" % (k, d, end.get("climbed"), end.get("way")))
            elif end.get("branch") == "no support" and placed_material(end) in HANGING:
                bad.append("%s %s: a %s in the material %s" % (k, d, end.get("way"), placed_material(end)))
        self.assertEqual(bad, [], "%d ropes stand free:\n%s" % (len(bad), "\n".join(bad[:40])))

    def test_a_support_stands_within_reach_behind_the_way(self):
        bad = []
        for k, d, end in drawn_climbs(self.doc):
            support = end.get("support") or {}
            spot = support.get("at")
            if support.get("kind") not in ("face", "model") or not spot or not end.get("footprint_off") or end.get("ground"):
                continue
            # In the rules' frame (WayRules.side_support() lays the support off the way's own shape in its room's frame, unstretched).
            x0, y0, x1, y1 = way_records.placed(way_records.anchor_of(end), "footprint_off", CELL)
            sx, sy = float(spot[0]), float(spot[1])
            gap = math.hypot(max(x0 - sx, 0.0, sx - x1), max(y0 - sy, 0.0, sy - y1))
            if gap > REACH + 0.05:
                bad.append("%s %s: its %s stands %.2f behind it" % (k, d, support["kind"], gap))
        self.assertEqual(bad, [], "%d climbed ways stand off their support:\n%s" % (len(bad), "\n".join(bad[:40])))

    def test_a_bridge_ladder_hangs_beside_the_deck_clear_of_the_land(self):
        lines = [(k, d, end["support"]) for k, d, end in way_records.ends(self.doc)
                 if (end.get("support") or {}).get("kind") == "deck" and (end.get("support") or {}).get("line")]
        if not lines:
            self.skipTest("no bridge ladders in the records")
        if not os.path.exists(os.path.join(WORLD, "height_fine.bin")):
            self.skipTest("no drawn land in data/world")
        from bake.side_pieces import support as ground_support
        ground = ground_support.of_folder(WORLD)
        bad = []
        for k, d, support in lines:
            (hx, hy, hz), (fx, fy, fz) = support["line"]
            ox, oy = support["normal"]
            dx, dy = support["deck"]
            if (hx - dx) * ox + (hy - dy) * oy < DECK_HALF - 0.01:
                bad.append("%s %s: its ladder stands on the deck, not beside it" % (k, d))
            ax, ay = -oy, ox
            for t in (0.0, 0.5, 1.0):
                px, py = hx + (fx - hx) * t, hy + (fy - hy) * t
                for s in (-LADDER_HALF, LADDER_HALF):
                    land = float(ground.at(px + ax * s, py + ay * s))
                    if land > fz + LAND_SLACK:
                        bad.append("%s %s: the land at its line stands %.2f over its foot" % (k, d, land - fz))
            if hz - fz < 0.3:
                bad.append("%s %s: its ladder climbs nothing (%.2f)" % (k, d, hz - fz))
        self.assertEqual(bad, [], "%d bridge ladders:\n%s" % (len(bad), "\n".join(bad[:40])))



class WaysStandInTheirRoom(unittest.TestCase):
    """FIX.942: a way up or down stands inside its own room: its record's spot (`at`, in the room's frame: half a cell, 8 units, each way
    from its middle) is within its room. A way over the ground (it runs across the side to the room beside) and an arrow alone are not
    a way standing in a room. The cave shell's seat drew 98609's climb to 8.45 and 113650's ladder to 8.35 north, past their rooms' line:
    the storey under them then met no way above (vertical_entrance_smoke). Skipped where data/world holds no way records."""

    def test_every_way_stands_inside_its_room(self):
        path = way_records.path_in(WORLD)
        if not os.path.exists(path):
            self.skipTest("no way records in data/world")
        out = []
        for k, d, end in way_records.ends(way_records.read(path)):
            if end.get("ground") or end.get("arrow"):
                continue
            at = end.get("at") or (0.0, 0.0)
            if max(abs(float(at[0])), abs(float(at[1]))) > 8.0 + 0.01:
                out.append("%s %s %s (%s)" % (k, d, [round(float(v), 2) for v in at[:2]], end.get("placed_by", "")))
        self.assertEqual(out, [], "ways standing past their room's line")


if __name__ == "__main__":
    unittest.main()
