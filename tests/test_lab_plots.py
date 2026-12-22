# tier: fast
import itertools
import math
import random
import unittest
from dataclasses import replace
from fractions import Fraction

from tests import house_lab_support
from tools.house_lab import checks, plan, town, vary
from tools.house_lab import parts as P
from tools.house_lab.wall_fit import aperture, fit_run

SEEDS = 3


def setUpModule():
    house_lab_support.hold()


def _one_of_each_front(layouts):
    """A front's share follows from its door and its kinds of windows, wherever they stand: one layout for each."""
    return {(tuple(sorted(part for i, (_, part) in enumerate(columns) if i != door)), door is None): (columns, door)
            for columns, door in layouts}.values()


class NarrowPlots(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.split = cls.town.splits[0]
        cls.by_key = {h.key: h for h in cls.town.houses}
        cls.docs = {k: town.built(cls.by_key[k]) for k in cls.split.plots}

    def faults(self, houses=None, docs=None, split=None):
        houses = houses or {}
        t = replace(self.town, houses=tuple(houses.get(h.key, h) for h in self.town.houses),
                    splits=(split or self.split,))
        return town.split_faults(t, {**self.docs, **(docs or {})} if not houses else docs)

    def fake(self, index=0):
        return self.by_key[[k for k in self.split.plots if k != self.split.real][index]]

    def real(self):
        return self.by_key[self.split.real]

    def street(self):
        return next(s for s in self.town.streets if s.key == self.real().street)

    def split_at(self, span, seed):
        cache = type(self).__dict__.get("_splits")
        if cache is None:
            cache = type(self)._splits = {}
        if (span, seed) not in cache:
            cache[(span, seed)] = town.split_frontage("t", self.street(), "north", span, P.NARROW_FAMILY, seed)
        return cache[(span, seed)]

    def with_fixture(self, h, **changes):
        return {h.key: replace(h, fixture=replace(h.fixture, **changes))}

    def test_every_split_in_the_town_passes(self):
        self.assertTrue(self.town.splits)
        self.assertEqual(town.split_faults(self.town, self.docs), [])

    def test_a_decorative_plot_made_real_is_refused(self):
        h = self.fake()
        rooms = (replace(h.fixture.rooms[0], decorative=False),) + h.fixture.rooms[1:]
        found = self.faults(self.with_fixture(h, rooms=rooms))
        self.assertTrue(any("2 real plots" in f for f in found), found)
        self.assertTrue(any(h.key in f and "not sealed" in f for f in found), found)

    def test_a_split_without_a_real_plot_is_refused(self):
        h = self.real()
        rooms = tuple(replace(r, decorative=True) for r in h.fixture.rooms)
        found = self.faults(self.with_fixture(h, rooms=rooms))
        self.assertTrue(any("0 real plots" in f for f in found), found)

    def test_a_real_door_off_the_exit_side_is_refused(self):
        h = self.real()
        openings = tuple(replace(o, side=town.OPPOSITE[o.side]) if o.kind == "door" else o for o in h.fixture.openings)
        found = self.faults(self.with_fixture(h, openings=openings))
        self.assertTrue(any(f"no door to the {self.split.exit}" in f for f in found), found)

    def test_a_decorative_plot_with_a_door_is_refused(self):
        h = self.fake()
        door = next(o for o in self.real().fixture.openings if o.kind == "door")
        openings = h.fixture.openings + (replace(door, room=h.fixture.rooms[0].key),)
        found = self.faults(self.with_fixture(h, openings=openings))
        self.assertTrue(any(h.key in f and "not sealed" in f for f in found), found)

    def test_a_furnished_decorative_plot_is_refused(self):
        h = self.fake()
        table = next(p for p in self.docs[self.split.real]["placements"] if p["part"] == "furnishing")
        doc = dict(self.docs[h.key], placements=self.docs[h.key]["placements"] + [table])
        found = self.faults(docs={h.key: doc})
        self.assertTrue(any(h.key in f and "is furnished" in f for f in found), found)

    def test_a_real_plot_without_its_table_is_refused(self):
        doc = self.docs[self.split.real]
        doc = dict(doc, placements=[p for p in doc["placements"] if p["part"] != "furnishing"])
        found = self.faults(docs={self.split.real: doc})
        self.assertTrue(any("holds no table" in f for f in found), found)

    def test_a_window_on_a_touching_stretch_of_a_decorative_plot_is_refused(self):
        h = self.fake(1)
        r = h.fixture.rooms[0]
        window = next(o for o in h.fixture.openings if o.kind == "window")
        side = next(s for s in ("east", "west") if any(x == s for x, _, _ in town.stretches(h, self.town.houses)))
        openings = h.fixture.openings + (replace(window, side=side, at=(r.z0 + r.z1) / 2, source="window:walled"),)
        found = self.faults(self.with_fixture(h, openings=openings))
        self.assertTrue(any("window:walled" in f and "touching stretch" in f for f in found), found)

    def test_a_plot_under_the_least_width_is_refused(self):
        h = self.fake()
        thin = {h.key: replace(h, footprint=(P.least_plot(self.split.family) - vary.STEP, h.footprint[1]))}
        found = self.faults(thin, self.docs)
        self.assertTrue(any(h.key in f and "under the" in f for f in found), found)

    def test_equal_neighbour_plots_are_refused(self):
        plots = sorted((self.by_key[k] for k in self.split.plots), key=lambda h: h.at[0])
        a, b = plots[0], plots[1]
        same = {b.key: replace(b, footprint=a.footprint, at=(b.at[0], b.at[1]))}
        found = self.faults(same, self.docs)
        self.assertTrue(any(a.key in f and b.key in f and "both" in f for f in found), found)

    def test_a_gap_in_the_frontage_is_refused(self):
        h = self.by_key[self.split.plots[-1]]
        moved = {h.key: replace(h, at=(h.at[0] + vary.STEP, h.at[1]))}
        found = self.faults(moved, self.docs)
        self.assertTrue(any(h.key in f and "starts at" in f for f in found), found)
        self.assertTrue(any("the frontage ends at" in f for f in found), found)

    def test_every_frontage_from_9_to_25_takes_two_or_three_plots_within_the_range_unequal_and_whole(self):
        family = P.NARROW_FAMILY
        low, high = P.MEASURES[family].plot
        fewest, most = town.PLOT_COUNT
        counts = set()
        for units in range(36, 101):
            span = units * vary.STEP
            layouts = town.plot_layouts(span, family)
            if not layouts:
                self.assertTrue(span <= fewest * low or span >= most * high, span)
                with self.assertRaises(ValueError):
                    town.split_frontage("t", self.street(), "north", span, family)
                continue
            self.assertTrue(all(fewest <= len(k) <= most and k.count("real") == 1 for k in layouts), span)
            for kinds in town._layouts(fewest - 1) + town._layouts(most + 1):
                self.assertNotIn(kinds, layouts, span)
            for seed in range(SEEDS):
                houses, split = self.split_at(span, seed)
                widths = [h.footprint[0] for h in houses]
                counts.add(len(widths))
                self.assertEqual(sum(widths), span, (span, seed))
                self.assertTrue(fewest <= len(widths) <= most, (span, seed))
                self.assertTrue(all(a != b for a, b in zip(widths, widths[1:])), (span, seed, widths))
                for h, w in zip(houses, widths):
                    kind = "real" if h.key == split.real else "fake"
                    self.assertTrue(town.least_width(kind, family) <= w <= high, (span, seed, widths))
                    self.assertLessEqual(low, w)
        self.assertEqual(counts, set(range(fewest, most + 1)))

    def test_every_frontage_over_seeds_passes_every_check_and_shows_no_twins(self):
        family = P.NARROW_FAMILY
        parts, off_centre = set(), 0
        for units in range(36, 101):
            span = units * vary.STEP
            if not town.plot_layouts(span, family):
                continue
            for seed in range(SEEDS):
                houses, split = self.split_at(span, seed)
                laid, x = [], P.q(0)
                for h in houses:
                    laid.append(replace(h, at=(x, -h.footprint[1])))
                    x += h.footprint[0]
                near = min(h.at[1] for h in laid)
                road = replace(self.street(), x0=P.q(0), z0=near - town.street_width(self.street()), x1=x, z1=near)
                laid = town._abut(laid, (road,))
                self.assertEqual(town.split_faults(replace(self.town, houses=tuple(laid), splits=(split,))), [], (span, seed))
                for h in laid:
                    self.assertEqual(checks.run_all(h.fixture, (0,)), {}, (span, seed, h.key))
                    for o in h.fixture.openings:
                        if o.side == "north":
                            parts.add((o.kind, o.span))
                            off_centre += o.kind == "door" and o.at != h.footprint[0] / 2
                faces = [town.front_face(h.fixture, "north") for h in houses]
                self.assertEqual(len(set(faces)), len(faces), (span, seed))
        kit = P.KITS[family].apertures
        self.assertEqual({span for kind, span in parts if kind == "window"}, {P.PARTS[k].length for k in kit["window"]})
        self.assertTrue(off_centre)

    def test_a_storey_with_four_front_openings_is_refused(self):
        h = self.fake()
        r = h.fixture.rooms[0]
        extra = tuple(town._w(r.key, self.split.exit, x, span=P.q("0.6"), source=f"window:crowd{x}") for x in (1, 2, 3, 4))
        found = self.faults(self.with_fixture(h, openings=h.fixture.openings + extra))
        self.assertTrue(any(h.key in f and "a narrow front holds 1 to 3" in f for f in found), found)

    def test_a_window_out_of_its_column_is_refused(self):
        h = next(self.by_key[k] for k in self.split.plots if len(self.by_key[k].fixture.rooms) > 1)
        top = max(h.fixture.rooms, key=lambda r: r.storey)
        moved = next(o for o in h.fixture.openings if o.room == top.key and o.side == self.split.exit)
        openings = tuple(replace(o, at=o.at + vary.STEP / 2) if o is moved else o for o in h.fixture.openings)
        found = self.faults(self.with_fixture(h, openings=openings))
        self.assertTrue(any(moved.source in f and "stands in no column" in f for f in found), found)

    def test_a_storey_whose_only_front_window_is_a_slit_is_refused(self):
        h = next(self.by_key[k] for k in self.split.plots if len(self.by_key[k].fixture.rooms) > 1)
        top = max(h.fixture.rooms, key=lambda r: r.storey)
        slit = P.PARTS[P.KITS[h.fixture.family].extras[0]].length
        openings = tuple(replace(o, span=slit) if o.room == top.key and o.side == self.split.exit else o
                         for o in h.fixture.openings)
        found = self.faults(self.with_fixture(h, openings=openings))
        self.assertTrue(any(h.key in f and "shows only slits" in f for f in found), found)

    def test_two_plots_sharing_a_face_are_refused(self):
        a, b = (self.by_key[k] for k in self.split.plots[:2])
        found = self.faults({b.key: replace(b, fixture=replace(a.fixture, key=b.fixture.key))}, self.docs)
        self.assertTrue(any(a.key in f and b.key in f and "share a face" in f for f in found), found)

    def test_a_frontage_no_split_within_the_range_fills_is_refused(self):
        family = P.NARROW_FAMILY
        low, high = P.MEASURES[family].plot
        for span in (2 * low, 3 * high, low - vary.STEP, P.CELL + vary.STEP / 2):
            self.assertEqual(town.plot_layouts(span, family), [], span)
            with self.assertRaises(ValueError):
                town.split_frontage("t", self.street(), "north", span, family)

    def test_a_split_of_one_plot_is_refused(self):
        h = self.real()
        found = self.faults(split=replace(self.split, plots=(h.key,), span=h.footprint[0]))
        self.assertTrue(any(f"holds 1 plots, a split holds {town.PLOT_COUNT[0]} to {town.PLOT_COUNT[1]}" in f for f in found), found)

    def test_a_plot_over_the_most_width_is_refused(self):
        h = self.fake()
        wide = {h.key: replace(h, footprint=(P.MEASURES[self.split.family].plot[1] + vary.STEP, h.footprint[1]))}
        found = self.faults(wide, self.docs)
        self.assertTrue(any(h.key in f and "over the" in f for f in found), found)

    def test_the_front_share_worked_out_from_the_measures_is_the_built_one(self):
        family = P.NARROW_FAMILY
        low, high = P.MEASURES[family].plot
        seen = 0
        for width in (low, (low + high) / 2, high):
            for real in (True, False):
                for base in town.plot_bases(width, real, family):
                    stone = town.STONE_BASES[base]
                    for columns, door in _one_of_each_front(town.front_layouts(width, base, real, family)):
                        windows = town.WindowSet(columns, door, (tuple(range(len(columns))),) * 2)
                        fixture = town._plot("share", width, 2, real, "north", P.roof_covers(family)[0], family, windows)
                        doc = plan.build(town._house("share", fixture, "s", "playable", base, "small").fixture, 0)
                        built = {key: (frame, plaster) for key, frame, plaster in checks.front_shares(doc)}
                        rows = {"north": town.front_share(width, stone, tuple(p for i, (_, p) in enumerate(columns) if i != door),
                                                         door is not None, family),
                                "s1/north": town.front_share(width, P.q(0), tuple(p for _, p in columns), False, family)}
                        for key, worked in rows.items():
                            self.assertEqual(worked is None, key not in built, (width, base, columns, key))
                            if worked is not None:
                                seen += 1
                                self.assertAlmostEqual(float(worked[0]), built[key][0], 6, (width, base, columns, key))
                                self.assertAlmostEqual(float(worked[1]), built[key][1], 6, (width, base, columns, key))
        self.assertTrue(seen)

    def test_a_base_or_front_whose_frame_outgrows_its_share_is_not_offered(self):
        family = P.NARROW_FAMILY
        width = P.q(4)
        self.assertFalse(town.frame_fits(width, town.STONE_BASES["plinth"], (P.KITS[family].apertures["window"][0],), False, family))
        self.assertNotIn("plinth", town.plot_bases(width, True, family))
        wide = ("window_narrow_wide",)
        self.assertFalse(town.frame_fits(width, town.STONE_BASES["plinth"], wide, False, family))
        self.assertFalse(any(tuple(p for _, p in c) == wide for c, _ in town.front_layouts(width, "plinth", False, family)))

    def test_the_least_plot_holds_the_narrow_door_between_its_posts_and_no_less(self):
        family = P.NARROW_FAMILY
        door = P.PARTS[P.KITS[family].apertures["door"][0]]
        self.assertTrue(P.folk_door_fits(door.opening))
        least = P.least_plot(family)
        self.assertTrue(fit_run("least", least, [aperture("door", least / 2, door.length, "way")], family=family).ok)
        short = least - vary.STEP
        self.assertFalse(fit_run("short", short, [aperture("door", short / 2, door.length, "way")], family=family).ok)

    def test_every_window_set_drawn_reads_on_every_storey_first_time(self):
        family = P.NARROW_FAMILY
        extras, low, high = P.KITS[family].extras, *P.MEASURES[family].plot
        rng = random.Random(0)
        for width in (low + k * vary.STEP for k in range(int((high - low) / vary.STEP) + 1)):
            for real in (True, False):
                for base in town.plot_bases(width, real, family):
                    for storeys in town.PLOT_STOREYS:
                        if not town.storey_layouts(width, base, storeys, real, family):
                            continue
                        for windows in itertools.islice(town.window_sets(width, base, storeys, real, family, rng), 4):
                            least = min(town.COLUMN_STOREYS, storeys)
                            for n, row in enumerate(windows.storeys):
                                self.assertTrue(town._rooms_read(windows.columns, windows.door, n, row, extras), windows)
                            for i in range(len(windows.columns)):
                                self.assertGreaterEqual(sum(i in row for row in windows.storeys), least, (width, storeys, windows))

    def test_the_real_plot_at_its_least_width_holds_its_table(self):
        width = math.ceil(town.least_width("real", P.NARROW_FAMILY) / vary.STEP) * vary.STEP
        family = P.NARROW_FAMILY
        base = town.plot_bases(width, True, family)[0]
        for windows in itertools.islice(town.window_sets(width, base, 1, True, family, random.Random(0)), 12):
            doc = plan.build(town._plot("least", width, 1, True, "north", P.roof_covers(family)[0], family, windows), 0)
            self.assertTrue(any(p["part"] == "furnishing" for p in doc["placements"]), windows)


class TimberFronts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from tools.house_lab import town_dump
        cls.town = town.build_town()
        cls.fixtures = {k: f for k, f in town.fixtures().items() if P.MEASURES[f.family].trim is not None}
        cls.docs = {k: plan.build(f, 0) for k, f in cls.fixtures.items()}
        cls.dumps = {h.key: town_dump._house(cls.town, h) for h in cls.town.houses}

    def test_every_timber_front_shows_less_frame_than_plaster(self):
        self.assertTrue(self.docs)
        seen = 0
        for key, doc in self.docs.items():
            m = P.MEASURES[self.fixtures[key].family]
            self.assertLess(m.frame_share, 1)
            for run, frame, plaster in checks.front_shares(doc):
                seen += 1
                self.assertLessEqual(frame, float(m.frame_share) * plaster + 1e-6, (key, run))
        self.assertTrue(seen)

    def test_a_front_whose_frame_outgrows_its_share_is_refused(self):
        doc = self.docs["short"]
        m = P.MEASURES[self.fixtures["short"].family]
        placements = [dict(p, material="timber") if p["key"].rsplit("/", 1)[-1].startswith("field") else p
                      for p in doc["placements"]]
        found = checks.front_faults(dict(doc, placements=placements), m)
        self.assertTrue(any("is more than" in f for f in found), found)

    def test_every_timber_front_shows_its_posts_and_a_rail_on_every_storey(self):
        seen = 0
        for key, doc in self.docs.items():
            self.assertEqual(checks.frame_gaps(doc, P.MEASURES[self.fixtures[key].family]), [], key)
            seen += bool(checks.front_shares(doc))
        for h in self.town.houses:
            doc = town.built(h)
            if doc and P.MEASURES[doc["inputs"]["family"]].trim is not None:
                self.assertEqual(checks.frame_gaps(doc, P.MEASURES[doc["inputs"]["family"]]), [], h.key)
        self.assertTrue(seen)

    def test_a_front_without_its_rail_is_refused(self):
        doc = self.docs["short"]
        placements = [dict(p, material="plaster") if p["part"] == "sill_beam" else p for p in doc["placements"]]
        found = checks.front_faults(dict(doc, placements=placements), P.MEASURES[self.fixtures["short"].family])
        self.assertTrue(any("timber rail" in f for f in found), found)

    def test_a_front_without_its_post_faces_is_refused(self):
        doc = self.docs["short"]
        placements = [p for p in doc["placements"] if not (p["source"].get("vertex") and P.material(p["part"]) == "timber")]
        found = checks.front_faults(dict(doc, placements=placements), P.MEASURES[self.fixtures["short"].family])
        self.assertTrue(any("timber face" in f for f in found), found)

    def _posts_on(self, key, axis, line, materials=("timber",)):
        d = self.dumps[key]
        out = []
        for p in d["placements"]:
            if p["key"].startswith("post/") and "/fill-" not in p["key"] and p["material"] in materials and p["shape"] == "box":
                lo = [d["origin"][i] + p["origin"][i] - p["size"][i] / 2 for i in range(3)]
                hi = [d["origin"][i] + p["origin"][i] + p["size"][i] / 2 for i in range(3)]
                if lo[axis] - 1e-6 <= line <= hi[axis] + 1e-6:
                    out.append((lo, hi))
        return out

    def test_a_touching_side_shows_one_line_of_posts_at_one_lift_and_two_across_lifts(self):
        level, sloped = 0, 0
        for a in self.town.houses:
            for b in self.town.houses:
                for side in town.touching(a, b) if a is not b and None not in (a.fixture, b.fixture) else ():
                    if side not in ("east", "south"):
                        continue
                    axis, along = (0, 2) if side == "east" else (2, 0)
                    line = a.extent()[2 if side == "east" else 3]
                    mine, theirs = self._posts_on(a.key, axis, line), self._posts_on(b.key, axis, line)
                    if plan.lift(a.plain) != plan.lift(b.plain):
                        shown = [self._posts_on(h.key, axis, line, ("timber", "stone")) for h in (a, b)]
                        self.assertTrue(all(shown), (a.key, b.key))
                        sloped += 1
                        continue
                    level += bool(mine or theirs)
                    for p in mine:
                        for q in theirs:
                            self.assertFalse(min(p[1][along], q[1][along]) - max(p[0][along], q[0][along]) > 1e-6
                                             and min(p[1][1], q[1][1]) - max(p[0][1], q[0][1]) > 1e-6, (a.key, b.key))
        self.assertTrue(level and sloped, (level, sloped))

    def _docs_with(self, key, shown):
        docs = {h.key: town.built(h) for h in self.town.houses}
        h = next(h for h in self.town.houses if h.key == key)
        docs[key] = plan.build(replace(h.fixture, shown=shown), 0)
        return docs

    def test_every_corner_given_away_is_shown_by_a_neighbour(self):
        docs = {h.key: town.built(h) for h in self.town.houses}
        given = sum(v["face"] is None for d in docs.values() if d for v in d["vertices"]
                    if v["outer"] and v["part"] is not None and v["box"] is not None)
        self.assertTrue(given)
        self.assertEqual(town.exposed_corner_faults(self.town, docs), [])

    def test_a_corner_given_to_a_neighbour_without_a_frame_is_refused(self):
        h12 = next(h for h in self.town.houses if h.key == "h12")
        corners = tuple((0, Fraction(0), Fraction(z)) for z in (0, 16, 32))
        found = town.exposed_corner_faults(self.town, self._docs_with("h12", corners))
        self.assertEqual(len(found), 3, found)
        self.assertTrue(all(f.startswith("h12:") and "no neighbour shows a post" in f for f in found), found)
        self.assertIsNotNone(h12.fixture)

    def test_a_corner_given_above_a_lower_neighbour_is_refused(self):
        cell = next(h for h in self.town.houses if h.fixture is not None and h.fixture.shown
                    and max(h.storeys()) not in {n for n, _, _ in h.fixture.shown})
        top = max(cell.storeys())
        _, x, z = cell.fixture.shown[0]
        at = next(v.at for v in plan.lone_or_rooms(cell.fixture)[2].values()
                  if v.storey == top and "" in v.rooms and (v.at[0] == x if x == 0 else v.at[1] == z))
        found = town.exposed_corner_faults(self.town, self._docs_with(cell.key, cell.fixture.shown + ((top, *at),)))
        self.assertTrue(any(f.startswith(f"{cell.key}:") and "no neighbour shows a post" in f for f in found), found)

    def test_a_yielding_corner_that_shows_a_post_is_refused(self):
        doc = next(d for d in (town.built(h) for h in self.town.houses) if d and any(
            v["box"] is not None and v["part"] is not None and v["face"] is None for v in d["vertices"]))
        v = next(v for v in doc["vertices"] if v["box"] is not None and v["part"] is not None and v["face"] is None)
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS and p["source"].get("vertex"))
        extra = dict(post, key=f"post/{v['key']}", source=dict(post["source"], vertex=v["key"], kind=v["kind"]), part=v["part"])
        found = checks.vertex_faults(dict(doc, placements=doc["placements"] + [extra]))
        self.assertTrue(any(v["key"] in f and "yields its post" in f for f in found), found)
