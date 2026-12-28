"""FIX.439: the height rules of the stone wall runs (bake/side_pieces/side_stones.py), on made-up runs. A ruin's standing stretch is a man's height or more and one
of them covers a good share of the run; a heap only stands beside a standing stretch; a dry-stone wall tops out inside WALL_TALL."""
import itertools
import random
import types
import unittest

from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_stones as ss

STAND = 1.8        # a man's height: the least a ruin's standing stretch tops at
SHARE = 0.4


def frame(key="1:north|", length=1000.0):
    return types.SimpleNamespace(key=key, dir=0.0, lo=-4.0, hi=4.0, L=length, centre=lambda u: 0.0, xy=lambda u, v: (u, v))


def run(kind, u0, u1, seed):
    g = frame("k%d" % seed, u1)
    ps = sp.lay_stone_wall(g, random.Random(seed), kind, u0, u1)
    return [p for p in ps if p.role == "core"]


def top(p):
    return p.z + p.h


def standing_span(ps, min_top):
    """The longest stretch of the line (u) covered by model modules (FEAT.318) whose top is at least min_top."""
    spans = sorted((p.u - p.ar, p.u + p.ar) for p in ps if p.mesh in ("field_wall", "field_wall_short", "wall_broken", "ruin_run", "ruin_breach") and top(p) >= min_top)
    best, cur = 0.0, None
    for a, b in spans:
        cur = [a, b] if cur is None or a > cur[1] + 0.3 else [cur[0], max(cur[1], b)]
        best = max(best, cur[1] - cur[0])
    return best


class Ruins(unittest.TestCase):
    def test_a_ruin_has_a_long_standing_stretch_a_mans_height(self):
        for seed in range(60):
            length = random.Random(seed).uniform(4.0, 16.0)
            ps = run("ruined_wall", 0.0, length, seed)
            self.assertGreaterEqual(standing_span(ps, STAND - 0.001), SHARE * length - 0.5, (seed, length))

    def test_a_heap_only_stands_beside_a_standing_stretch(self):
        for seed in range(200):
            length = random.Random(seed).uniform(0.5, 18.0)
            secs = ss.plan_sections(sp, random.Random(seed), 0.0, length, True)
            self.assertAlmostEqual(secs[0][1], 0.0)
            self.assertAlmostEqual(secs[-1][2], length)
            for i, (mode, a, b) in enumerate(secs):
                if i:
                    self.assertAlmostEqual(a, secs[i - 1][2])
                if mode == "heap":
                    self.assertTrue(all(secs[j][0] == "wall" for j in (i - 1, i + 1) if 0 <= j < len(secs)), (seed, secs))
                if mode == "stub":
                    self.assertLessEqual(b - a, 3.3, (seed, secs))


class Drystone(unittest.TestCase):
    def test_a_drystone_wall_tops_inside_wall_tall(self):
        for seed in range(40):
            ps = [p for p in run("drystone_wall", 0.0, 10.0, seed) if p.mesh == "field_wall"]
            self.assertTrue(ps)
            self.assertLessEqual(max(top(p) for p in ps), sp.WALL_TALL[1] + 0.02, seed)
            self.assertGreaterEqual(max(top(p) for p in ps), sp.WALL_TALL[0] - 0.02, seed)



class RuinBreach(unittest.TestCase):
    """FEAT.318: a ruin course's model stretch is a breach only beside an entrance gap."""

    def stretch(self, lo, hi):
        g = frame("1:north|")
        return ss.ruin_stretch(sp, g, random.Random(1), "ruined_wall", "core", 0.0, 12.0, 2.0, 0x9a9486, lo, hi)

    def test_no_gap_no_breach(self):
        ps = self.stretch(False, False)
        self.assertTrue(ps)
        self.assertNotIn("ruin_breach", {p.mesh for p in ps})

    def test_the_breach_is_the_piece_beside_the_gap(self):
        ps = self.stretch(True, False)
        self.assertEqual([p.mesh for p in ps].count("ruin_breach"), 1)
        self.assertEqual(ps[0].mesh, "ruin_breach")
        ps = self.stretch(False, True)
        self.assertEqual(ps[-1].mesh, "ruin_breach")


def covered(ps, u0, u1):
    """The gaps in [u0, u1] left by the pieces that shut the line (the stretches no piece as tall as the lowest wall covers; raised() lifts it to the closing height)."""
    spans = sorted((p.u - p.ar, p.u + p.ar) for p in ps if p.mesh != "stone" and p.h >= sp.WALL_TALL[0])
    gaps, at = [], u0
    for a, b in spans:
        if a > at + 1e-6:
            gaps.append((at, a))
        at = max(at, b)
    return gaps + ([(at, u1)] if at < u1 - 1e-6 else [])


class NoCodeStones(unittest.TestCase):
    """FIX.1632: a dry-stone or ruined wall is laid as models, never as the code-made `block` stones, and what it lays shuts the same line."""

    def test_no_block_stone_is_laid(self):
        self.assertNotIn("block", sp.MESHES)
        for kind in ("drystone_wall", "ruined_wall"):
            for seed in range(40):
                length = random.Random(seed).uniform(0.5, 18.0)
                ps = run(kind, 0.0, length, seed)
                self.assertNotIn("block", {p.mesh for p in ps}, (kind, seed))
                self.assertTrue(all(p.mesh in ("field_wall", "field_wall_short", "wall_broken", "ruin_run", "ruin_breach", "ruin_run_numenorean", "rubble", "stone")
                                    for p in ps), (kind, seed))

    def test_a_drystone_wall_shuts_its_whole_line(self):
        for seed in range(60):
            length = random.Random(seed).uniform(0.5, 18.0)
            ps = run("drystone_wall", 0.0, length, seed)
            self.assertEqual(covered(ps, 0.0, length), [], (seed, length))

    def test_a_module_is_stretched_alike_in_length_and_height(self):
        extent = ss.side_variants.extent
        for seed in range(60):
            ps = [p for p in run("drystone_wall", 0.0, 18.0, seed) if p.mesh == "field_wall"]
            _, width, _, height = extent("field_wall", "drystone_wall", "k%d" % seed, sp.PLACES)
            for p in ps:
                self.assertGreaterEqual((2.0 * p.wr / width) / (p.h / height), ss.SQUASH, seed)
                self.assertLessEqual((2.0 * p.wr / width) / (p.h / height), 1.0 / ss.SQUASH, seed)


class ShortRuns(unittest.TestCase):
    """FIX.1632: a dry-stone run too short for a module is short wall pieces, not rubble; a hand line's long model brings its own short piece."""

    WALL = ("field_wall", "field_wall_short")

    def wall(self, length, seed=1):
        return run("drystone_wall", 0.0, length, seed)

    def test_a_short_run_is_wall_end_to_end(self):
        for length in (0.9, 1.5, 2.5, 3.0, 7.0):
            for seed in range(30):
                ps = self.wall(length, seed)
                self.assertTrue(all(p.mesh in self.WALL for p in ps), (length, seed, {p.mesh for p in ps}))
                self.assertEqual(covered(ps, 0.0, length), [], (length, seed))
                reach = 0.1 if length < 1.0 else 1e-6
                for p in ps:
                    self.assertGreaterEqual(p.u - p.ar, -reach, (length, seed))
                    self.assertLessEqual(p.u + p.ar, length + reach, (length, seed))

    def test_a_short_run_takes_short_pieces_and_a_long_one_modules(self):
        self.assertEqual({p.mesh for p in self.wall(0.9)}, {"field_wall_short"})
        self.assertEqual({p.mesh for p in self.wall(1.5)}, {"field_wall_short"})
        self.assertEqual({p.mesh for p in self.wall(7.0)}, {"field_wall"})

    def test_no_piece_is_squeezed_past_the_limit(self):
        sv = ss.side_variants
        for length in (0.9, 1.5, 2.5, 3.0, 7.0, 9.4):
            for seed in range(30):
                for p in self.wall(length, seed):
                    model = sv.families()[p.mesh]["models"][sv.choose(p.mesh, "drystone_wall", "k%d" % seed, p.x, p.y, False, sp.PLACES)[0]]
                    row = sv.pieces()[model]
                    ratio = (2.0 * p.wr / row["width"]) / (max(p.h, sp.gap_rule.CLOSE_H + ss.RISEN) / row["height"])
                    self.assertGreaterEqual(ratio, ss.SQUASH - 1e-6, (length, seed, p.mesh))
                    self.assertLessEqual(ratio, 1.0 / ss.SQUASH, (length, seed, p.mesh))

    def test_neighbours_turn_differently(self):
        g = frame("k1", 3.0)
        ps = ss.short_run(sp, g, random.Random(2), "drystone_wall", "core", "field_wall_short", 0.0, 3.0, 1.1)
        self.assertGreaterEqual(len(ps), 2)
        for a, b in itertools.pairwise(ps):
            self.assertNotAlmostEqual(a.yaw, b.yaw)

    def test_a_sliver_at_a_side_end_reaches_past_it_and_one_inside_is_rubble(self):
        g = frame("k1", 10.0)
        tail = ss.short_run(sp, g, random.Random(2), "drystone_wall", "core", "field_wall_short", 9.7, 10.0, 1.1)
        self.assertEqual([p.mesh for p in tail], ["field_wall_short"])
        self.assertGreaterEqual(tail[0].u - tail[0].ar, 9.7 - 1e-6)
        self.assertLessEqual(tail[0].u - tail[0].ar, 9.7 + 1e-6)
        self.assertGreater(tail[0].u + tail[0].ar, 10.0)
        head = ss.short_run(sp, g, random.Random(2), "drystone_wall", "core", "field_wall_short", 0.0, 0.3, 1.1)
        self.assertLess(head[0].u - head[0].ar, 0.0)
        self.assertGreaterEqual(head[0].u + head[0].ar, 0.3 - 1e-6)
        inside = ss.short_run(sp, g, random.Random(2), "drystone_wall", "core", "field_wall_short", 4.0, 4.3, 1.1)
        self.assertEqual({p.mesh for p in inside}, {"rubble"})

    def test_a_ruin_keeps_its_heaps(self):
        meshes = set()
        for seed in range(40):
            meshes |= {p.mesh for p in run("ruined_wall", 0.0, 16.0, seed)}
        self.assertIn("rubble", meshes)

    def doctored(self, pairs, table):
        fams = dict(table["families"])
        fams["field_wall"] = dict(fams["field_wall"], models=["urgent_dry_stone_field_wall_run", "urgent_town_wall_stone_module"])
        fams["field_wall_short"] = dict(fams["field_wall_short"], pairs=pairs)
        return {"families": fams, "rules": table["rules"]}

    def laid(self, hand, pairs, length=0.8):
        from unittest import mock
        sv = ss.side_variants
        key = "1:north|"
        places = {"desolation": {}, "people": {}, "hand": {("1", "north"): hand} if hand else {}}
        doctored = self.doctored(pairs, sv.table())
        with mock.patch.object(sv, "table", return_value=doctored):
            sp.PLACES.update(places)
            try:
                ps = sp.lay_stone_wall(frame(key, length), random.Random(3), "drystone_wall", 0.0, length)
                models = [sv.families()["field_wall_short"]["models"][sv.choose(p.mesh, "drystone_wall", key, p.x, p.y, False, sp.PLACES)[0]] for p in ps]
            finally:
                sp.PLACES.clear()
        return ps, models

    def test_a_hand_models_short_run_takes_its_own_short_piece(self):
        own = "urgent_dry_stone_field_wall_short_b"
        pairs = {"urgent_town_wall_stone_module": own}
        ps, models = self.laid("urgent_town_wall_stone_module", pairs)
        self.assertTrue(ps)
        self.assertEqual({p.mesh for p in ps}, {"field_wall_short"})
        self.assertEqual(set(models), {own})
        ps, models = self.laid(None, pairs)
        self.assertNotIn(own, models)

    def test_a_hand_model_without_a_pair_keeps_rubble(self):
        ps, _ = self.laid("urgent_town_wall_stone_module", {})
        self.assertIn("rubble", {p.mesh for p in ps})


class PlaceNamesModel(unittest.TestCase):
    """A place's named model is what gets laid, at that model's own length and height (the model a hand line names, side_variants.choose())."""

    def test_the_model_a_place_names_sets_the_module(self):
        from unittest import mock

        from bake.side_pieces import side_variants as sv
        other = "urgent_town_wall_stone_module"
        table = sv.table()
        doctored = {"families": dict(table["families"], field_wall=dict(table["families"]["field_wall"], models=["urgent_dry_stone_field_wall_run", other])),
                    "rules": table["rules"]}
        key = "1:north|"
        places = {"desolation": {}, "people": {}, "hand": {("1", "north"): other}}
        with mock.patch.object(sv, "table", return_value=doctored):
            self.assertEqual(sv.extent("field_wall", "drystone_wall", key, places)[0], other)
            self.assertNotEqual(sv.extent("field_wall", "drystone_wall", key, None)[0], other)
            sp.PLACES.update(places)
            try:
                g = frame(key)
                ps = [p for p in sp.lay_stone_wall(g, random.Random(3), "drystone_wall", 0.0, 18.0) if p.mesh == "field_wall"]
            finally:
                sp.PLACES.clear()
            _, width, _, height = sv.extent("field_wall", "drystone_wall", key, places)
            self.assertTrue(ps)
            for p in ps:
                self.assertAlmostEqual(2.0 * p.wr / width, p.h / height, delta=0.5 * p.h / height)

    def test_a_hand_line_names_the_model_of_its_sides(self):
        import json
        import os
        import tempfile

        from bake.side_plan import side_hand
        sides = ["11564 south", "11574 north", "11574 east", "11602 east", "11602 west", "119659 west"]
        line = {"kind": "drystone_wall", "sides": sides, "model": "named_model", "origin": "hand", "evidence": "test"}
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": {"a line": line}}, handle)
            named = side_hand.hand_models(folder)
        self.assertEqual({k: v[0] for k, v in named.items()}, {tuple(t.split(" ")): "named_model" for t in sides})


if __name__ == "__main__":
    unittest.main()
