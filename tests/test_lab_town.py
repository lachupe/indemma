# tier: fast
import itertools
import json
import math
import random
import unittest
import unittest.mock
from collections import Counter
from dataclasses import replace
from fractions import Fraction

from tools.house_lab import checks, plan, town, vary
from tools.house_lab import climb as C
from tools.house_lab import hull as H
from tools.house_lab import parts as P
from tools.house_lab.footprint import Opening, Shared, room
from tools.house_lab.roof import Frame
from tools.house_lab.wall_fit import aperture, fit_run

ROWS = ("A1", "A2", "A3", "A4", "A5", "B1", "B2", "B3", "B4", "B5", "B6", "B7", "C1", "C2", "C3", "C4", "C5", "C7", "D1", "D2",
        "D3", "D4", "D5", "E1", "E2", "E3", "E4", "E5", "F1", "F2", "F3", "F4", "F5", "G1", "G6", "G7", "I1", "I2", "I3", "P1", "P4",
        "P6", "Q1", "Q2", "Q4", "Q5", "Q6", "Q7", "S1", "S3", "S6")


class LabTown(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.by_key = {h.key: h for h in cls.town.houses}

    def test_the_spec_is_deterministic(self):
        a = town.build_town()
        self.assertEqual(a, self.town)
        docs = [json.dumps(plan.build(h.fixture, 0), sort_keys=True) for h in a.houses if h.fixture]
        again = [json.dumps(plan.build(h.fixture, 0), sort_keys=True) for h in town.build_town().houses if h.fixture]
        self.assertEqual(docs, again)

    def test_every_house_key_and_fixture_key_is_unique(self):
        keys = [h.key for h in self.town.houses]
        self.assertEqual(len(keys), len(set(keys)))
        fixture_keys = [h.fixture.key for h in self.town.houses if h.fixture]
        self.assertEqual(len(fixture_keys), len(set(fixture_keys)))
        self.assertEqual(set(fixture_keys) & set(plan.fixtures()), set())

    def test_every_checklist_row_the_design_maps_has_a_fixture(self):
        for row in ROWS:
            self.assertIn(row, self.town.checklist, row)
            for key in self.town.checklist[row]:
                self.assertTrue(key in self.by_key or any(r.key == key for r in self.town.rings), f"{row}: {key}")

    def test_the_town_passes_its_own_checks(self):
        self.assertEqual(town.town_faults(self.town), {})

    def test_every_house_passes_the_house_lab_check_at_four_headings(self):
        for h in self.town.houses:
            if h.fixture:
                self.assertEqual(checks.run_all(h.fixture), {}, h.key)

    def test_the_matrix_is_covered(self):
        houses = self.town.houses
        self.assertEqual({h.base for h in houses if h.fixture}, set(town.STONE_BASES))
        self.assertTrue(any(h.base == "storey" and h.size_class == "small" for h in houses))
        self.assertTrue(any(h.base == "third" and h.size_class == "big" for h in houses))
        self.assertTrue(any(h.fixture and h.fixture.raised and -1 in h.storeys() for h in houses))
        self.assertTrue(any(-1 in h.storeys() for h in houses))
        self.assertTrue(any(len(h.real_storeys()) >= 2 for h in houses))
        self.assertTrue(any(len(h.storeys()) > len(h.real_storeys()) for h in houses))
        self.assertEqual({h.role for h in houses}, {"playable", "miniature", "placeholder", "instance_entrance",
                                                    "walkable_outer_house", "underground_hall"})
        kinds = {s.kind for s in self.town.streets}
        self.assertTrue({"lane", "alley", "wide", "square", "slope", "cross"} <= kinds)
        widths = {s.key: min(s.x1 - s.x0, s.z1 - s.z0) for s in self.town.streets}
        self.assertLess(widths["lane"], widths["wide"])
        self.assertLess(widths["alley"], widths["lane"])

    def test_the_three_roles_keep_one_silhouette(self):
        design = [h for h in self.town.houses if h.design == "guild" and h.role in ("placeholder", "instance_entrance")]
        self.assertEqual(len({h.footprint for h in design}), 1)

    def test_khuzur_is_two_rooms_under_one_roof(self):
        k = self.by_key["khuzur"]
        self.assertEqual(len(k.fixture.rooms), 2)
        doc = plan.build(k.fixture, 0)
        self.assertEqual(len({p["key"].split("/")[1] for p in doc["placements"] if p["key"].startswith("roof/r") and "/" in p["key"]}), 1)

    def test_thin_rooms_are_thinner_than_a_wall(self):
        thin = [d for h in self.town.houses for _, d in h.thin]
        self.assertTrue(thin)
        for d in thin:
            self.assertLess(d, P.COURSE)

    def test_the_towns_rings_enclose_what_they_hold(self):
        ring = next(r for r in self.town.rings if r.kind == "town_wall")
        x0, z0, x1, z1 = ring.rect
        for h in self.town.houses:
            if h.street in {s.key for s in self.town.streets}:
                hx0, hz0, hx1, hz1 = h.extent()
                self.assertTrue(x0 <= hx0 and hx1 <= x1 and z0 <= hz0 and hz1 <= z1, h.key)
        for r in self.town.rings:
            for gx, gz in r.gates:
                self.assertTrue(r.rect[0] <= gx <= r.rect[2] and r.rect[1] <= gz <= r.rect[3], r.key)

    def _neighbours(self, *houses: town.House, streets=None) -> list[str]:
        if not hasattr(self, "_cache"):
            type(self)._cache = {h.key: town.placed(h) for h in self.town.houses}
        swap = {h.key: h for h in houses}
        moved = replace(self.town, houses=tuple(swap.get(h.key, h) for h in self.town.houses),
                        streets=self.town.streets if streets is None else streets)
        cache = dict(self._cache, **{h.key: town.placed(h) for h in houses})
        return town.neighbour_faults(moved, cache)

    def test_houses_in_a_row_stand_wall_to_wall_unless_an_alley_or_ruin_parts_them(self):
        self.assertEqual(self._neighbours(), [])
        for f in self.town.frontages:
            gaps = [m for m in f.members if isinstance(m, town.Gap)]
            self.assertTrue(all(g.kind in ("alley", "ruin") for g in gaps), f.key)
            pairs = zip(f.members, f.members[1:])
            self.assertTrue(any(town.touching(self.by_key[a], self.by_key[b]) for a, b in pairs
                                if not isinstance(a, town.Gap) and not isinstance(b, town.Gap)), f.key)

    def test_touching_is_derived_from_the_layout(self):
        for h in self.town.houses:
            if h.plain is None:
                continue
            sides = {s for o in self.town.houses if o is not h for s in town.touching(h, o)}
            self.assertEqual(set(h.plain.abut), sides, h.key)
            x, z = h.at
            world = sorted((s, float(lo + (z if s in ("east", "west") else x)), float(hi + (z if s in ("east", "west") else x)))
                           for s, lo, hi in h.plain.touch)
            self.assertEqual(world, sorted(town.stretches(h, self.town.houses)), h.key)
            if h.fixture is not None:
                self.assertEqual(h.fixture.touch, h.plain.touch, h.key)

    def test_a_gap_in_a_wall_to_wall_row_is_refused(self):
        h2 = self.by_key["h2"]
        apart = replace(h2, at=(h2.at[0] + 1, h2.at[1]))
        self.assertTrue(any("apart" in r for r in self._neighbours(apart)))

    def test_houses_sharing_volume_are_refused(self):
        h2 = self.by_key["h2"]
        into = replace(h2, at=(h2.at[0] - P.q("0.5"), h2.at[1]))
        self.assertTrue(any("share volume" in r for r in self._neighbours(into)))

    def test_an_eave_over_the_neighbours_plot_is_refused(self):
        h2 = self.by_key["h2"]
        plain = replace(h2.plain, touch=())
        free = replace(h2, plain=plain, fixture=vary.vary(plain, h2.variation))
        faults = self._neighbours(free)
        self.assertTrue(any("over the plot of h1" in r for r in faults), faults)
        self.assertTrue(any("over the plot of h3" in r for r in faults), faults)

    def test_an_alley_gap_must_hold_its_street(self):
        streets = tuple(s for s in self.town.streets if s.kind != "alley")
        self.assertTrue(any("alley gap" in r for r in self._neighbours(streets=streets)))

    def _closed(self, h: town.House) -> tuple[town.House, list[tuple[str, float, float]]]:
        sides = tuple(s for s in ("east", "north", "south", "west")
                      if not any(o.kind != "window" and o.side == s and town.on_side(h.plain, o) for o in h.plain.openings))
        openings = tuple(o for o in h.plain.openings if o.side not in sides or not town.on_side(h.plain, o))
        w, d = h.plain.size
        plain = replace(h.plain, touch=tuple((s, P.q(0), d if s in ("east", "west") else w) for s in sides), openings=openings,
                        reach=tuple(r for r in h.plain.reach if r[0] not in sides))
        closed = replace(h, plain=plain, fixture=vary.vary(plain, h.variation))
        x0, z0, x1, z1 = closed.extent()
        full = {"east": (z0, z1), "west": (z0, z1), "north": (x0, x1), "south": (x0, x1)}
        return closed, [(s, *full[s]) for s in sides]

    def _row_houses(self) -> list[town.House]:
        rows = {m for f in self.town.frontages for m in f.members if isinstance(m, str)}
        return [h for h in self.town.houses if h.key in rows and h.fixture is not None]

    @staticmethod
    def _filled(fixture: plan.Fixture, side: str) -> bool:
        w, d = fixture.size
        edge = {"east": lambda r: r.x1 == w, "west": lambda r: r.x0 == 0, "north": lambda r: r.z0 == 0,
                "south": lambda r: r.z1 == d}[side]
        spans = sorted((r.z0, r.z1) if side in ("east", "west") else (r.x0, r.x1) for r in fixture.rooms if edge(r))
        reach = 0
        for a, c in spans:
            if a > reach:
                return False
            reach = max(reach, c)
        return reach == (d if side in ("east", "west") else w)

    def test_a_touching_side_ends_the_roof_flush_on_the_plot_line(self):
        for h in self._row_houses():
            closed, _ = self._closed(h)
            x0, z0, x1, z1 = closed.extent()
            for p in town.placed(closed):
                if not town.is_roof(p):
                    continue
                b = p["box"]
                for side in closed.plain.abut:
                    out = {"east": b[3] - x1, "west": x0 - b[0], "north": z0 - b[2], "south": b[5] - z1}[side]
                    self.assertLessEqual(out, town.TOUCH, (h.key, side, p["key"]))

    def test_every_side_a_row_house_could_abut_is_one_wall_face_from_its_floor_to_its_roof(self):
        for h in self._row_houses():
            closed, sides = self._closed(h)
            doc = town.built(closed)
            faults = town.flush_faults(closed, doc, town.placed(closed, doc), sides)
            short = {s for s, _, _ in sides if not self._filled(closed.fixture, s)}
            self.assertEqual({f.split(":")[0].split()[1] for f in faults}, short, (h.key, faults))
            self.assertTrue(all("no wall face" in f for f in faults), faults)

    def test_every_abutting_side_in_the_town_is_flush_and_shut(self):
        abutting = [h for h in self.town.houses if h.fixture is not None and town.stretches(h, self.town.houses)]
        self.assertTrue({"h13", "h14", "h16"} <= {h.key for h in abutting})
        for h in abutting:
            doc = town.built(h)
            self.assertEqual(town.flush_faults(h, doc, town.placed(h, doc), town.stretches(h, self.town.houses)), [], h.key)
        self.assertEqual(town.opening_faults(self.town), [])

    def test_a_room_short_of_an_abutting_plot_line_is_refused(self):
        checked = []
        for h in self._row_houses():
            closed, sides = self._closed(h)
            w = closed.plain.size[0]
            if not any(s == "east" for s, _, _ in sides) or not self._filled(closed.fixture, "east"):
                continue
            rooms = tuple(replace(r, x1=w - 1) if r.x1 == w else r for r in closed.fixture.rooms)
            short = replace(closed, fixture=replace(closed.fixture, rooms=rooms))
            doc = town.built(short)
            faults = town.flush_faults(short, doc, town.placed(short, doc), [s for s in sides if s[0] == "east"])
            self.assertTrue(any("east: no wall face" in f for f in faults), (h.key, faults))
            checked.append(h.key)
        self.assertTrue(checked)

    def test_a_flush_roof_edge_the_wall_does_not_reach_is_refused(self):
        checked = []
        for h in self._row_houses():
            closed, sides = self._closed(h)
            doc = town.built(closed)
            pieces = town.placed(closed, doc)
            sides = [s for s in sides if self._filled(closed.fixture, s[0])]
            self.assertEqual(town.flush_faults(closed, doc, pieces, sides), [], h.key)
            gables = [p for p in pieces if p["part"] == "gable" and p.get("points")]
            if not gables:
                continue
            for g in gables:
                if town.flush_faults(closed, doc, [p for p in pieces if p is not g], sides):
                    checked.append(h.key)
                    break
        self.assertTrue(checked)

    def _with(self, h: town.House, opening) -> town.Town:
        fixture = replace(h.fixture, openings=h.fixture.openings + (opening,))
        return replace(self.town, houses=tuple(replace(x, fixture=fixture) if x is h else x for x in self.town.houses))

    def _room_at(self, h: town.House, side: str, at: float):
        f = h.fixture
        local = at - float(h.at[1] if side in ("east", "west") else h.at[0])
        return local, next((r for r in f.rooms if r.storey == 0 and town.on_side(f, town._w(r.key, side, 0))
                            and float(r.z0 if side in ("east", "west") else r.x0) + 1 <= local
                            <= float(r.z1 if side in ("east", "west") else r.x1) - 1), None)

    def test_an_opening_on_a_touching_stretch_is_refused(self):
        checked = []
        for h in self.town.houses:
            if h.fixture is None:
                continue
            for side, a, b in town.stretches(h, self.town.houses):
                local, r = next((p for k in (2, 1, 3) if (p := self._room_at(h, side, a + (b - a) * k / 4))[1] is not None),
                                (0, None))
                if r is None:
                    continue
                door = town._w(r.key, side, P.q(local), kind="door", span=1)
                self.assertTrue(any(f.startswith(f"{h.key} door") for f in town.opening_faults(self._with(h, door))), h.key)
                checked.append(h.key)
        self.assertEqual(set(checked), {h.key for h in self.town.houses
                                        if h.fixture is not None and town.stretches(h, self.town.houses)})

    def test_an_opening_on_the_free_part_of_a_partly_touching_side_is_allowed(self):
        checked = []
        for h in self.town.houses:
            if h.fixture is None:
                continue
            x0, z0, x1, z1 = h.extent()
            touched = town.stretches(h, self.town.houses)
            for side in {s for s, _, _ in touched}:
                lo, hi = (z0, z1) if side in ("east", "west") else (x0, x1)
                spans = sorted((a, b) for s, a, b in touched if s == side)
                free = [(c, d) for c, d in zip([lo] + [b for _, b in spans], [a for a, _ in spans] + [hi]) if d - c >= 4]
                for c, d in free:
                    local, r = self._room_at(h, side, (c + d) / 2)
                    if r is None:
                        continue
                    window = town._w(r.key, side, P.q(local), span=1)
                    self.assertFalse(town.walled(h, h.fixture, window, touched), (h.key, side, local))
                    self.assertEqual(town.opening_faults(self._with(h, window)), [], h.key)
                    checked.append(h.key)
        self.assertTrue(checked)

    def test_no_window_is_left_on_a_touching_stretch_of_any_house(self):
        for h in self.town.houses:
            touched = town.stretches(h, self.town.houses)
            for f in (h.plain, h.fixture):
                if f is not None:
                    self.assertFalse([o for o in f.openings if town.walled(h, f, o, touched)], h.key)

    def test_every_moved_window_is_recorded_where_it_went(self):
        moved = [(h, m) for h in self.town.houses if h.plain is not None for m in h.plain.moved]
        self.assertTrue(moved)
        for h, (source, room, start, end, rule) in moved:
            self.assertTrue(rule, source)
            found = [o for o in h.plain.openings if o.source == source]
            if end:
                self.assertEqual([f"{o.side} {o.at}" for o in found], [end], (h.key, source))
            else:
                self.assertEqual(found, [], (h.key, source))
            if h.fixture is not None:
                rows = town.built(h)["moved"]
                self.assertIn({"source": source, "room": room, "from": start, "to": end, "rule": rule}, rows, h.key)

    def test_no_real_room_loses_its_last_window(self):
        for h in self.town.houses:
            if h.plain is None:
                continue
            real = {r.key for r in h.plain.rooms if not r.decorative}
            for _, room, _, _, _ in h.plain.moved:
                if room in real:
                    self.assertTrue(any(o.room == room and o.kind == "window" for o in h.plain.openings), (h.key, room))
                    if h.fixture is not None:
                        self.assertTrue(any(o.room == room and o.kind == "window" for o in h.fixture.openings), (h.key, room))

    def test_a_room_whose_every_free_front_is_taken_is_refused_not_built_windowless(self):
        h = self.by_key["h16"]
        w, d = (float(v) for v in h.footprint)
        lone = replace(h, at=(P.q(1000), P.q(1000)), plain=town._h16(), fixture=town._h16())
        around = [replace(lone, key=f"n{i}", at=(lone.at[0] + P.q(dx), lone.at[1] + P.q(dz)))
                  for i, (dx, dz) in enumerate(((w, 0), (-w, 0), (0, d), (0, -d)))]
        out = town._abut([lone] + around, ())[0]
        self.assertTrue(any(m[0] == "window:side" and not m[3] for m in out.plain.moved), out.plain.moved)
        codes = [d["code"] for d in town.built(out)["diagnostics"]]
        self.assertIn("window_without_front", codes)
        self.assertTrue(any("window_without_front" in r for rows in town.house_faults(out).values() for r in rows))

    def _raw(self):
        with unittest.mock.patch.object(town, "_abut", lambda houses, streets: list(houses)):
            return [h for h in town.build_town().houses if h.plain is not None and h.fixture is not None]

    def _walled_on(self, h: town.House, side: str, **lone) -> list[town.House]:
        w, d = h.footprint
        alone = replace(h, at=(P.q(1000), P.q(1000)), **lone)
        dx, dz = {"east": (w, 0), "west": (-w, 0), "south": (0, d), "north": (0, -d)}[side]
        wall = replace(alone, key="wall", at=(alone.at[0] + dx, alone.at[1] + dz), plain=None, fixture=None)
        return town._abut([alone, wall], ())

    def _unstacked(self, h: town.House, touched) -> list[tuple]:
        out = []
        rooms = {r.key: r for r in h.plain.rooms}
        for source, key, _, end, _ in h.plain.moved:
            if not end:
                continue
            o = next(p for p in h.plain.openings if p.source == source)
            r = rooms[key]
            lo, hi = (r.z0, r.z1) if o.side in ("east", "west") else (r.x0, r.x1)
            rest = tuple(p for p in h.plain.openings if p is not o)
            stacked = [p.at for p in rest if p.room != key and p.side == o.side
                       and town._line(rooms[p.room], o.side) == town._line(r, o.side)
                       and lo <= p.at - o.span / 2 and p.at + o.span / 2 <= hi]
            builds = [at for at in stacked if not town.walled(h, h.plain, replace(o, at=at), touched)
                      and not plan.build(replace(h.plain, openings=rest + (replace(o, at=at),)), 0)["diagnostics"]]
            if not builds:
                continue
            column = next(c for c in vary.columns(h.fixture) if any(p.source == source for p in c))
            if not any(p.room != key for p in column):
                out.append((h.key, source, end, [float(a) for a in builds]))
        return out

    def test_a_moved_window_joins_another_storeys_column_where_one_builds(self):
        for h in self.town.houses:
            if h.plain is not None and h.fixture is not None:
                self.assertEqual(self._unstacked(h, town.stretches(h, self.town.houses)), [], h.key)
        checked = 0
        for h in self._raw():
            for side in ("east", "west", "north", "south"):
                if not any(o.side == side and o.kind == "window" for o in h.plain.openings):
                    continue
                out = self._walled_on(h, side)
                lone = out[0]
                self.assertEqual(self._unstacked(lone, town.stretches(lone, out)), [], (h.key, side))
                checked += len(lone.plain.moved)
        self.assertTrue(checked)

    def test_the_stacked_spots_come_first_then_the_old_place_on_the_opposite_front(self):
        for h in self._raw():
            rooms = {r.key: r for r in h.plain.rooms}
            for o in h.plain.openings:
                if o.kind != "window":
                    continue
                side = town.OPPOSITE[o.side]
                spots = town._spots(h.plain, rooms[o.room], o, side)
                stacked = [p.at for p in h.plain.openings if p.room != o.room and p.side == side
                           and town._line(rooms[p.room], side) == town._line(rooms[o.room], side)]
                first = [a for a in spots if a in stacked]
                self.assertEqual(spots[:len(first)], first, (h.key, o.source, spots))
                if o.at in spots and o.at not in stacked:
                    self.assertEqual(spots[len(first)], o.at, (h.key, o.source, spots))

    def test_a_moved_window_records_which_front_took_it(self):
        fronts = set()
        for h in self._raw():
            for side in ("east", "west", "north", "south"):
                lone = self._walled_on(h, side)[0]
                for source, key, start, end, rule in lone.plain.moved:
                    if not end:
                        self.assertNotIn("front of the room", rule, (h.key, source))
                        continue
                    o = next(p for p in h.plain.openings if p.source == source)
                    r = next(x for x in h.plain.rooms if x.key == key)
                    named = town.FRONTS[town._fronts(r, o).index(end.split()[0])]
                    self.assertEqual(rule, f"off a touching stretch to {named} of the room", (h.key, source))
                    fronts.add(named)
        self.assertIn("the opposite front", fronts)

    def test_surrounds_closer_than_the_family_gap_are_refused_for_every_family(self):
        for family, m in P.MEASURES.items():
            gap = m.surround_gap
            self.assertGreater(gap, 0, family)
            ends = ("free", "free")
            near = fit_run("r", 40, [aperture("window", 10, 2, "a"), aperture("window", 12 + gap / 2, 2, "b")], ends, family)
            self.assertIn("surrounds_too_close", [d.code for d in near.diagnostics], family)
            touching = fit_run("r", 40, [aperture("window", 10, 2, "a"), aperture("window", 12, 2, "b")], ends, family)
            self.assertIn("surrounds_too_close", [d.code for d in touching.diagnostics], family)
            clear = fit_run("r", 40, [aperture("window", 10, 2, "a"), aperture("window", 12 + gap, 2, "b")], ends, family)
            self.assertNotIn("surrounds_too_close", [d.code for d in clear.diagnostics], family)

    def test_a_variation_naming_a_dropped_window_is_a_fault_not_a_crash(self):
        checked = []
        for h in self._raw():
            for o in h.plain.openings:
                if o.kind != "window" or sum(p.room == o.room and p.kind == "window" for p in h.plain.openings) < 2:
                    continue
                named = replace(h.variation, shifts=((o.source, P.q(0)),))
                with unittest.mock.patch.object(town, "_spots", lambda *a: []):
                    out = self._walled_on(h, o.side, variation=named)
                lone = out[0]
                if o.source in {p.source for p in lone.plain.openings} or plan.stranded_wrong(lone.plain):
                    continue
                faults = town.opening_faults(replace(self.town, houses=tuple(out)))
                self.assertIn(f"{lone.key} variation shifts {o.source}, which left the house off a touching stretch", faults)
                checked.append((h.key, o.source))
        self.assertTrue(checked)

    def test_a_piece_reaching_any_distance_over_another_plot_is_refused(self):
        cache = {h.key: town.placed(h) for h in self.town.houses}
        far = max((h for h in self.town.houses if h.key != "h1"), key=lambda h: abs(h.at[0] - self.by_key["h1"].at[0]))
        x0, z0, x1, z1 = far.extent()
        wall = next(p for p in cache["h1"] if town._solid(p))
        cache["h1"] = cache["h1"] + [dict(wall, key="reach", box=(x0 + 1, 0.0, z0 + 1, x0 + 2, 1.0, z0 + 2))]
        faults = town.neighbour_faults(self.town, cache)
        self.assertTrue(any(f"over the plot of {far.key}" in f for f in faults), faults)

    def test_a_porch_into_the_street_is_refused_beyond_its_allowance(self):
        pony = self.by_key["h7"]
        tight = replace(self.town, houses=tuple(replace(pony, allow=P.q(0)) if h.key == "h7" else h for h in self.town.houses))
        self.assertTrue(any(r.startswith("h7") for r in town.town_faults(tight)["streets"]))

    def test_a_house_on_a_prop_is_refused(self):
        well = next(p for p in self.town.props if p.kind == "well")
        h = replace(self.by_key["h12"], at=(well.x - 4, well.z - 16))
        bad = replace(self.town, houses=tuple(h if x.key == "h12" else x for x in self.town.houses))
        self.assertTrue(any("well" in r for r in town.town_faults(bad)["streets"]))

    def test_the_town_draws_every_post_kind_once_a_vertex(self):
        kinds = set()
        for h in self.town.houses:
            if h.fixture:
                doc = plan.build(h.fixture, 0)
                self.assertEqual(checks.vertex_faults(doc), [], h.key)
                kinds |= {v["kind"] for v in doc["vertices"]}
        self.assertTrue({"outside", "inside", "tee"} <= kinds)

    def test_a_second_post_on_a_town_house_is_refused(self):
        fixture = next(h.fixture for h in self.town.houses if h.fixture and h.key == "h5")
        doc = plan.build(fixture, 0)
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
        doc["placements"].append(dict(post, key="extra/post"))
        self.assertTrue(checks.vertex_faults(doc))


def _copy(doc):
    return json.loads(json.dumps(doc))


class Interiors(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixture = town.fixtures()["h15"]
        cls.doc = plan.build(cls.fixture, 0)

    def test_the_inside_row_passes_every_check_at_four_headings(self):
        self.assertEqual(checks.run_all(self.fixture), {})

    def test_it_has_every_kind_of_inside_wall_and_post(self):
        kinds = {r["kind"] for r in self.doc["runs"] if r["kind"] != "exterior"}
        self.assertEqual(kinds, {"partition", "open", "door"})
        vertex = {v["kind"] for v in self.doc["vertices"]}
        self.assertTrue({"tee", "cross"} <= vertex)
        self.assertTrue(any(not d["exterior"] and d["swing"] for d in self.doc["doors"]))
        self.assertTrue(any(r["kind"] == "partition" and "tee" in r["ends"] for r in self.doc["runs"]))
        self.assertTrue(any(r["kind"] == "partition" and "cross" in r["ends"] for r in self.doc["runs"]))
        self.assertEqual({r["storey"] for r in self.doc["runs"] if r["kind"] == "partition"}, {0})
        self.assertTrue(any(r["storey"] == 1 and r["kind"] != "exterior" for r in self.doc["runs"]))

    def test_a_partition_is_one_wall_with_a_lining_on_each_side(self):
        by_key = {p["key"]: p for p in self.doc["placements"]}
        run = next(r for r in self.doc["runs"] if r["kind"] == "partition")
        for seg in run["segments"]:
            key = f"{run['key']}/{seg['start']:g}-{seg['end']:g}"
            if f"{key}/exterior" not in by_key:
                continue
            a, b = by_key[f"{key}/exterior"], by_key[f"{key}/interior"]
            self.assertEqual((a["role"], b["role"]), ("interior", "interior"))
            self.assertAlmostEqual(a["size"][2] + b["size"][2], self.doc["inputs"]["wall_depth"])

    def test_each_pair_of_touching_rooms_has_one_wall_between_them(self):
        pairs = [tuple(sorted(r["rooms"])) for r in self.doc["runs"] if r["kind"] != "exterior" and r["storey"] == 0]
        self.assertEqual(len(pairs), len(set(pairs)))

    def test_a_doubled_wall_is_refused(self):
        doc = _copy(self.doc)
        run = next(r for r in doc["runs"] if r["kind"] == "partition")
        doc["runs"].append(dict(run, key=run["key"] + "-again"))
        self.assertTrue(any("of wall stands on a shared side" in f for f in checks.wall_faults(doc)))

    def test_a_wall_missing_between_touching_rooms_is_refused(self):
        doc = _copy(self.doc)
        doc["runs"].remove(next(r for r in doc["runs"] if r["kind"] == "partition"))
        self.assertTrue(any("of wall stands on a shared side" in f for f in checks.wall_faults(doc)))

    def test_a_missing_lining_is_refused(self):
        doc = _copy(self.doc)
        gone = next(p for p in doc["placements"] if p["key"].endswith("/interior") and "h15-n|h15-nw" in p["key"])
        doc["placements"].remove(gone)
        self.assertTrue(any("without both of its two finishes" in f for f in checks.wall_faults(doc)))

    def test_finishes_that_do_not_add_up_to_the_wall_are_refused(self):
        doc = _copy(self.doc)
        thin = next(p for p in doc["placements"] if p["key"].endswith("/interior") and "h15-n|h15-nw" in p["key"])
        thin["size"][2] -= 0.2
        self.assertTrue(any("thick, the wall" in f for f in checks.wall_faults(doc)))

    def test_an_opening_is_one_hole_through_both_finishes(self):
        doc = _copy(self.doc)
        clear = next(p for p in doc["placements"] if p["key"].endswith("/clear") and "h15-s|h15-sw" in p["key"])
        self.assertAlmostEqual(clear["size"][2], doc["inputs"]["wall_depth"])
        doc["placements"].append(dict(clear))
        self.assertTrue(any("2 holes for one opening" in f for f in checks.wall_faults(doc)))
        doc = _copy(self.doc)
        clear = next(p for p in doc["placements"] if p["key"].endswith("/clear") and "h15-s|h15-sw" in p["key"])
        clear["size"][2] = 0.4
        self.assertTrue(any("deep, the wall" in f for f in checks.wall_faults(doc)))
        doc = _copy(self.doc)
        stray = next(p for p in doc["placements"] if p["key"].endswith("/interior"))
        key = clear["key"].rsplit("/", 1)[0]
        doc["placements"].append(dict(stray, key=f"{key}/interior"))
        self.assertTrue(any("a finish stands in the opening" in f for f in checks.wall_faults(doc)))


class DwarvenHall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixture = town.fixtures()["dwarf-hall"]
        cls.doc = plan.build(cls.fixture, 0)

    def test_the_hall_passes_every_check_at_four_headings(self):
        self.assertEqual(checks.run_all(self.fixture), {})

    def test_joint_piers_stand_flush_with_their_walls(self):
        piers = [p for p in self.doc["placements"] if p["part"] in ("pier_corner", "pier_inner", "pier_wall")]
        self.assertTrue(piers)
        self.assertEqual(checks.joint_faults(self.doc), [])

    def test_a_pier_wider_than_its_walls_is_refused(self):
        wide = replace(P.MEASURES["dwarven"], corner=P.MEASURES["dwarven"].wall_depth + P.q("0.3"))
        with unittest.mock.patch.dict(P.MEASURES, {"dwarven": wide}):
            doc = plan.build(self.fixture, 0)
        found = checks.joint_faults(doc)
        self.assertTrue(found)
        self.assertTrue(all(line.startswith("post/") for line in found), found)

    def test_a_seam_inside_one_hall_carries_no_passage_header(self):
        headers = [p for p in self.doc["placements"] if p["part"] == "open_passage" and p["role"] == "frame"]
        self.assertEqual(headers, [])
        self.assertTrue([p for p in self.doc["placements"] if p["part"] == "open_passage" and p["role"] == "clear"])

    def test_an_open_passage_between_rooms_of_no_one_hall_keeps_its_header(self):
        doc = plan.build(town.fixtures()["h15"], 0)
        self.assertTrue([p for p in doc["placements"] if p["part"] == "open_passage" and p["role"] == "frame"])

    def test_the_family_names_its_own_parts(self):
        own = set(P.FAMILY_PARTS["dwarven"]) | {P.KITS["dwarven"].floor, "door_leaf", "threshold", "furnishing"}
        self.assertEqual({p["part"] for p in self.doc["placements"]} - own, set())
        self.assertEqual(self.doc["inputs"]["family"], "dwarven")
        shallow = fit_run("s", 16, [], family="dwarven")
        self.assertTrue(all(s.part.startswith("ashlar") for s in shallow.segments))
        parts = {s.part for s in fit_run("s", 16, [aperture("door", 8, 4, "w")], family="dwarven").segments}
        self.assertIn("portal", parts)

    def test_rock_walls_have_no_exterior_finish_and_no_roof(self):
        self.assertIsNone(self.doc["roof"])
        self.assertFalse([p for p in self.doc["placements"] if p["role"] == "exterior"])
        self.assertTrue(all(r["shell"] == "rock" for r in self.doc["runs"] if r["kind"] == "exterior"))
        self.assertEqual(checks.rock_faults(self.doc), [])

    def test_an_exterior_finish_or_a_roof_over_rock_is_refused(self):
        doc = _copy(self.doc)
        wall = next(p for p in doc["placements"] if p["key"].endswith("/exterior") and p["role"] == "solid")
        wall["role"] = "exterior"
        self.assertTrue(any("exterior finish" in f for f in checks.rock_faults(doc)))
        doc = _copy(self.doc)
        doc["roof"] = {"fields": []}
        self.assertTrue(any("roof stands over rock" in f for f in checks.rock_faults(doc)))
        doc = _copy(self.doc)
        next(r for r in doc["runs"] if r["kind"] == "exterior")["shell"] = "full"
        self.assertTrue(any("not rock-backed" in f for f in checks.rock_faults(doc)))

    def test_the_entrance_is_a_deep_portal_under_a_heavy_lintel(self):
        parts = {p["part"] for p in self.doc["placements"]}
        self.assertTrue({"portal", "lintel_heavy"} <= parts)
        jamb = next(p for p in self.doc["placements"] if p["key"].endswith("jamb-left") and p["key"].startswith("south"))
        self.assertGreater(jamb["size"][2], self.doc["inputs"]["wall_depth"])

    def test_piers_stand_as_bay_posts_and_columns_stand_free_in_the_hall(self):
        kinds = {v["part"] for v in self.doc["vertices"]}
        self.assertTrue({"pier_wall", "pier_corner", "column"} <= kinds)
        columns = [v for v in self.doc["vertices"] if v["part"] == "column"]
        self.assertEqual(len(columns), 2)
        halls = {r["key"]: r["hall"] for r in self.doc["rooms"]}
        for v in columns:
            self.assertEqual({halls[k] for k in v["rooms"]}, {"great-hall"})

    def test_a_column_in_a_wall_is_refused(self):
        doc = _copy(self.doc)
        column = next(v for v in doc["vertices"] if v["part"] == "column")
        column["rooms"] = [column["rooms"][0], "dh-chamber"]
        self.assertTrue(any("not free in one hall" in f for f in checks.rock_faults(doc)))

    def test_one_hall_has_one_floor_and_one_ceiling(self):
        floors = [p for p in self.doc["placements"] if p["part"] in P.FLOOR_PARTS]
        self.assertEqual(sorted(p["key"] for p in floors), ["floor/dh-chamber", "floor/great-hall"])
        self.assertEqual(checks.ceiling_faults(self.doc), [])
        self.assertTrue({"vault_rib", "vault_block", "slab_ceiling"} <= {p["part"] for p in self.doc["placements"]})

    def test_a_hall_lays_stone_floors_and_a_timber_house_boards(self):
        hall = {P.material(p["part"]) for p in self.doc["placements"] if p["key"].startswith("floor/")}
        house = {P.material(p["part"]) for p in plan.build(town.fixtures()["h15"], 0)["placements"] if p["key"].startswith("floor/")}
        self.assertEqual((hall, house), ({"stone"}, {"boards"}))

    def test_a_gap_in_the_ceiling_or_a_low_one_is_refused(self):
        doc = _copy(self.doc)
        block = next(p for p in doc["placements"] if p["part"] == "vault_block" and p["key"].endswith("/crown"))
        doc["placements"].remove(block)
        self.assertTrue(any("0 ceilings" in f for f in checks.ceiling_faults(doc)))
        doc = _copy(self.doc)
        block = next(p for p in doc["placements"] if p["part"] == "slab_ceiling")
        block["local"]["origin"][1] -= 1.2
        self.assertTrue(any("of clearance under" in f for f in checks.ceiling_faults(doc)))
        doc = _copy(self.doc)
        block = next(p for p in doc["placements"] if p["part"] == "vault_block" and p["key"].endswith("/crown"))
        doc["placements"].append(dict(block, key="ceiling/second"))
        self.assertTrue(any("2 ceilings" in f for f in checks.ceiling_faults(doc)))

    def test_a_second_floor_under_the_hall_is_refused(self):
        doc = _copy(self.doc)
        floor = next(p for p in doc["placements"] if p["key"] == "floor/great-hall")
        doc["placements"].append(dict(floor, key="floor/extra"))
        self.assertTrue(any("2 floors" in f for f in checks.ceiling_faults(doc)))

    def test_a_column_on_the_way_between_the_doors_is_refused(self):
        self.assertEqual(checks.column_path_faults(self.doc), [])
        doc = _copy(self.doc)
        column = next(p for p in doc["placements"] if p["part"] == "column")
        column["local"]["origin"][0], column["local"]["origin"][2] = 36.0, 20.0
        self.assertTrue(any("stands on the way" in f for f in checks.column_path_faults(doc)))

    def test_the_lab_draws_the_hall_as_an_outer_underground_lot(self):
        hall = next(h for h in town.build_town().houses if h.key == "dwarf-hall")
        self.assertEqual((hall.role, hall.street), ("underground_hall", "rock"))




class Climbs(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixtures = town.fixtures()
        cls.docs = {k: plan.build(cls.fixtures[k], 0) for k in ("h2", "h6", "h15")}

    def test_every_kind_of_climb_stands_in_the_town_and_passes(self):
        kinds = {c["kind"] for d in self.docs.values() for c in d["climbs"]}
        self.assertEqual(kinds, set(C.KINDS))
        for key in self.docs:
            self.assertEqual(checks.run_all(self.fixtures[key]), {}, key)

    def test_an_upper_room_without_a_climb_is_not_reached(self):
        bare = replace(self.fixtures["h2"], climbs=())
        self.assertEqual(checks.reach_faults(plan.build(bare, 0)), ["h2-up is not reached through doors and climbs"])

    def test_a_room_behind_partitions_only_is_not_reached(self):
        doc = _copy(self.docs["h15"])
        for r in doc["runs"]:
            if r["kind"] == "door" and "h15-n" in r["rooms"] and "h15-s" in r["rooms"]:
                r["kind"] = "partition"
        self.assertIn("h15-n is not reached through doors and climbs", checks.reach_faults(doc))

    def test_an_uncut_floor_over_a_well_is_refused(self):
        doc = _copy(self.docs["h2"])
        well = doc["climbs"][0]["wells"][0]
        floor = next(p for p in doc["placements"] if p["part"] in P.FLOOR_PARTS and p["storey"] == 1)
        lid = _copy(floor)
        lid["key"] = "floor/lid"
        lid["local"]["origin"] = [(well[0] + well[2]) / 2, floor["local"]["origin"][1], (well[1] + well[3]) / 2]
        lid["size"] = [well[2] - well[0], floor["size"][1], well[3] - well[1]]
        doc["placements"].append(lid)
        self.assertTrue(any("is not cut over its well" in f for f in checks.climb_faults(doc)))

    def test_a_low_beam_over_a_tread_is_refused(self):
        doc = _copy(self.docs["h2"])
        tread = next(p for p in doc["placements"] if p["key"] == doc["climbs"][0]["pieces"][4])
        beam = _copy(tread)
        beam.update(key="beam", part="post_tee", layer="frame", role="frame", group="")
        beam["local"]["origin"] = [tread["local"]["origin"][0], tread["local"]["origin"][1] + 2.0, tread["local"]["origin"][2]]
        self.assertTrue(any("headroom" in f for f in checks.climb_faults(dict(doc, placements=doc["placements"] + [beam]))))

    def test_uneven_risers_are_refused(self):
        doc = _copy(self.docs["h2"])
        tread = next(p for p in doc["placements"] if p["key"] == doc["climbs"][0]["pieces"][3])
        tread["local"]["origin"][1] += 0.05
        self.assertTrue(any("risers" in f for f in checks.climb_faults(doc)))

    def test_a_climb_through_a_wall_is_refused(self):
        astray = replace(self.fixtures["h2"], jetty=(), gable_jetty="", climbs=(C.Climb("stair", "h2", "h2-up", (P.q(2), P.q(12)), 90),))
        self.assertTrue(any("outside h2" in f for f in checks.climb_faults(plan.build(astray, 0))))

    def test_a_missing_floor_piece_leaves_a_hole_to_walk_into(self):
        doc = _copy(self.docs["h6"])
        doc["placements"] = [p for p in doc["placements"] if p["key"] != "floor/h6-e/0"]
        self.assertTrue(any(f.startswith("h6-e:") for f in checks.floor_cover_faults(doc)))

    def test_a_trapdoor_leads_down_to_the_cellar_and_its_hatch_stands_open(self):
        down = next(c for c in self.docs["h6"]["climbs"] if c["kind"] == "trapdoor")
        self.assertEqual((down["low"], down["high"]), ("h6-cellar", "h6-e"))
        self.assertTrue([p for p in self.docs["h6"]["placements"] if p["part"] == "hatch"])

    def test_a_floor_minus_its_wells_keeps_every_other_bit(self):
        pieces = C.rect_minus((0.0, 0.0, 10.0, 10.0), [(2.0, 3.0, 4.0, 8.0), (6.0, 0.0, 7.0, 2.0)])
        area = sum((x1 - x0) * (z1 - z0) for x0, z0, x1, z1 in pieces)
        self.assertAlmostEqual(area, 100.0 - 10.0 - 2.0)
        self.assertFalse([p for p in pieces if p[0] < 3.0 < p[2] and p[1] < 5.0 < p[3]])


class StoneBases(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.houses = {h.key: h for h in town.build_town().houses}

    def _doc(self, key):
        return plan.build(self.houses[key].fixture, 0)

    def test_a_house_names_its_stone_kind_and_draws_that_height(self):
        for h in self.houses.values():
            if h.fixture:
                self.assertEqual(h.fixture.stone_to, town.stone_height(h.base, h.plain), h.key)

    def test_stone_stops_at_the_stone_line_on_every_outer_face_and_post(self):
        for key in ("h1", "h9", "h15", "h6"):
            doc = self._doc(key)
            line = doc["inputs"]["stone_to"]
            stone = [p for p in doc["placements"] if p["part"] in ("base_course", "quoin")]
            self.assertTrue(stone, key)
            self.assertTrue(all(checks._local_box(p)[1][1] <= line + checks.GRID for p in stone), key)
            self.assertEqual(checks.stone_faults(doc), [], key)

    def test_a_house_without_a_stone_base_has_none(self):
        self.assertFalse([p for p in self._doc("h4")["placements"] if p["part"] in ("base_course", "quoin")])

    def test_plaster_below_the_stone_line_is_refused(self):
        doc = _copy(self._doc("h9"))
        face = next(p for p in doc["placements"] if p["part"] == "base_course")
        face["part"] = "wall"
        self.assertTrue(any("below the stone line" in f for f in checks.stone_faults(doc)))

    def test_a_cellar_is_stone_whatever_the_base(self):
        doc = self._doc("h6")
        cellar = [p for p in doc["placements"] if p["storey"] == -1 and p["layer"] == "walls" and p["role"] in ("exterior", "frame")]
        self.assertTrue(cellar)
        self.assertTrue(all(P.material(p["part"]) == "stone" for p in cellar))

    def test_a_raised_house_climbs_to_its_door_and_shows_its_cellar_wall(self):
        doc = self._doc("h16")
        self.assertGreater(doc["inputs"]["floor"], 1.0)
        self.assertTrue([p for p in doc["placements"] if p["part"] == "step"])
        self.assertTrue([p for p in doc["placements"] if p["part"] == "footing"])
        self.assertEqual(checks.run_all(self.houses["h16"].fixture), {})

    def test_a_table_never_stands_on_a_stair_or_over_a_well(self):
        for key in ("h16", "h6", "h15", "h2"):
            doc = self._doc(key)
            treads = [checks._local_box(p) for p in doc["placements"] if p["layer"] == "climb"]
            wells = [w for c in doc["climbs"] for w in c["wells"]]
            for t in [p for p in doc["placements"] if p["part"] == "furnishing"]:
                b = checks._local_box(t)
                self.assertFalse([w for w in wells if b[0][0] < w[2] and w[0] < b[1][0] and b[0][2] < w[3] and w[1] < b[1][2]
                                  and any(c["high"] == t["source"]["room"] for c in doc["climbs"])], t["key"])
                self.assertFalse([x for x in treads if checks.overlap(b, x) > 0], t["key"])


class Roofs(unittest.TestCase):
    def test_every_main_roof_field_has_the_houses_pitch_and_its_eave_reaches_the_houses_overhang(self):
        house = town.fixtures()["h6"]
        roofing, _ = plan.roof_look(house)
        doc = plan.build(house, 0)
        eaves = [p for p in doc["placements"] if p["part"] == "roof_plane" and p["source"]["edge"] == "eave"]
        self.assertTrue(eaves)
        for p in eaves:
            self.assertAlmostEqual(p["source"]["pitch_deg"], roofing.pitch, places=3)
        fields = {(f["range"], f["side"]): f for f in doc["roof"]["fields"]}
        reach = []
        for p in eaves:
            f = fields[(p["source"]["range"], p["source"]["side"])]
            frame, o = Frame(f["axis"]), p["local"]["origin"]
            out = max(abs(frame.uv(o[0] + q[0], o[2] + q[2])[1] - f["ridge"]) for q in p["points"])
            reach.append(out - abs(f["edge_at"] - f["ridge"]))
        self.assertAlmostEqual(max(reach), float(roofing.eave), places=3)


class CellarJoint(unittest.TestCase):
    def test_a_cellar_wall_meets_the_floor_over_it_with_no_slit(self):
        houses = {h.key: h for h in town.build_town().houses}
        for key in ("h6", "h16"):
            doc = plan.build(houses[key].fixture, 0)
            tops = {round(checks._local_box(p)[1][1], 4) for p in doc["placements"]
                    if p["storey"] == -1 and p["layer"] == "walls" and checks._local_box(p) is not None}
            cellars = [r["rect"] for r in doc["rooms"] if r["storey"] == -1]
            over = [checks._local_box(p) for p in doc["placements"] if p["part"] in P.FLOOR_PARTS and p["storey"] == 0
                    and any(c[0] - 1e-6 <= checks._local_box(p)[0][0] and checks._local_box(p)[1][0] <= c[2] + 1e-6
                            and c[1] - 1e-6 <= checks._local_box(p)[0][2] and checks._local_box(p)[1][2] <= c[3] + 1e-6
                            for c in cellars)]
            self.assertTrue(over, key)
            self.assertEqual({round(b[0][1], 4) for b in over}, {max(tops)}, key)


class Colonnades(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixture = town.fixtures()["colonnade-hall"]
        cls.doc = plan.build(cls.fixture, 0)
        cls.row = cls.doc["colonnades"][0]

    def _faults(self, doc):
        return checks.colonnade_faults(doc)

    def test_the_hall_passes_every_check_at_four_headings(self):
        self.assertEqual(checks.run_all(self.fixture), {})

    def test_the_stations_are_free_of_the_cell_grid_and_evenly_spaced(self):
        stations = self.row["stations"]
        self.assertTrue(any(s % float(P.CELL) for s in stations))
        self.assertTrue(all(abs(b - a - self.row["spacing"]) < 1e-6 for a, b in zip(stations, stations[1:])))
        self.assertTrue(any(r % float(P.CELL) for r in self.row["rows"]))

    def test_each_station_has_two_columns_and_two_pilasters_and_each_row_two_end_pilasters(self):
        n = len(self.row["stations"])
        columns = [k for k in self.row["keys"] if k.startswith("post/colonnade/")]
        pilasters = [k for k in self.row["keys"] if k.startswith("pilaster/")]
        self.assertEqual((len(columns), len(pilasters)), (2 * n, 2 * n + 4))

    def test_the_cross_vertices_inside_the_colonnaded_hall_hold_no_post(self):
        halls = {r["key"]: r["hall"] for r in self.doc["rooms"]}
        inside = [v for v in self.doc["vertices"] if v["rooms"] and all(halls.get(k) == "ch-hall" for k in v["rooms"])
                  and len(v["rooms"]) == 4]
        self.assertTrue(inside)
        self.assertTrue(all(not v["part"] for v in inside))

    def test_a_missing_pilaster_is_refused(self):
        doc = _copy(self.doc)
        doc["placements"] = [p for p in doc["placements"] if p["key"] != "pilaster/ch-hall/1-far"]
        self.assertTrue(any("no pilaster at" in f for f in self._faults(doc)))
        doc = _copy(self.doc)
        doc["placements"] = [p for p in doc["placements"] if p["key"] != "pilaster/ch-hall/start-near"]
        self.assertTrue(any("no pilaster ends the row" in f for f in self._faults(doc)))

    def test_a_column_off_its_station_or_out_of_line_with_its_pilasters_is_refused(self):
        doc = _copy(self.doc)
        column = next(p for p in doc["placements"] if p["key"] == "post/colonnade/ch-hall/1-near")
        column["local"]["origin"][0] += 3.0
        found = self._faults(doc)
        self.assertTrue(any("no column at station" in f for f in found))
        self.assertTrue(any("stands off the colonnade" in f for f in found))

    def test_a_column_in_a_wall_or_a_clear_volume_is_refused(self):
        doc = _copy(self.doc)
        column = next(p for p in doc["placements"] if p["key"] == "post/colonnade/ch-hall/0-near")
        wall = next(p for p in doc["placements"] if p["role"] in ("interior", "exterior") and p["layer"] == "walls")
        column["local"]["origin"] = list(wall["local"]["origin"])
        self.assertTrue(any("meets " + wall["key"] in f for f in self._faults(doc)))
        doc = _copy(self.doc)
        column = next(p for p in doc["placements"] if p["key"] == "post/colonnade/ch-hall/0-near")
        clear = next(p for p in doc["placements"] if p["role"] == "clear")
        doc["placements"].append(dict(clear, key="clear/test", local=dict(clear["local"], origin=list(column["local"]["origin"]))))
        self.assertTrue(any("meets clear/test" in f for f in self._faults(doc)))

    def test_a_column_on_the_way_between_the_doors_is_refused(self):
        doc = _copy(self.doc)
        column = next(p for p in doc["placements"] if p["key"] == "post/colonnade/ch-hall/0-near")
        column["local"]["origin"][0], column["local"]["origin"][2] = 4.0, 28.0
        self.assertTrue(any("stands on the way" in f for f in checks.column_path_faults(doc)))

    def test_a_colonnade_outside_a_rock_hall_or_too_dense_is_refused(self):
        dense = replace(self.fixture, colonnades=(plan.Colonnade("ch-hall", P.q(2), P.q(10)),))
        self.assertIn("colonnade_too_dense", {d["code"] for d in plan.build(dense, 0)["diagnostics"]})
        none = replace(self.fixture, colonnades=(plan.Colonnade("no-hall", P.q("12.8"), P.q(10)),))
        self.assertIn("colonnade_of_no_hall", {d["code"] for d in plan.build(none, 0)["diagnostics"]})

    def test_a_colonnade_without_columns_or_out_of_its_hall_or_without_stations_is_refused(self):
        def codes(f):
            return {d["code"] for d in plan.build(f, 0)["diagnostics"]}
        self.assertIn("colonnade_without_columns", codes(replace(self.fixture, setting="")))
        for inset in (P.q("0.5"), P.q(30)):
            moved = replace(self.fixture, colonnades=(plan.Colonnade("ch-hall", P.q("12.8"), inset),))
            self.assertIn("colonnade_inset_out_of_hall", codes(moved), inset)
        sparse = replace(self.fixture, colonnades=(plan.Colonnade("ch-hall", P.q(70), P.q(10)),))
        self.assertIn("colonnade_too_short", codes(sparse))

    def test_no_wall_vertex_inside_the_colonnaded_hall_holds_a_pier(self):
        halls = {r["key"]: r["hall"] for r in self.doc["rooms"]}
        inside = [v for v in self.doc["vertices"] if len(v["rooms"]) > 1 and all(halls.get(k) == "ch-hall" for k in v["rooms"])]
        self.assertTrue({"tee", "cross"} <= {v["kind"] for v in inside})
        self.assertEqual([v["key"] for v in inside if v["part"]], [])

    def test_the_long_wall_bays_between_pilasters_are_even(self):
        from tools.house_lab import murals as M
        runs = {r["key"]: r for r in self.doc["runs"]}
        pilasters = [checks._local_box(p) for p in self.doc["placements"] if p["part"] == "pilaster"]

        def held(run, t, side, face):
            x, z = M._point(run, t, face + side * 0.1)
            return any(b[0][0] < x < b[1][0] and b[0][2] < z < b[1][2] for b in pilasters)

        between = []
        for bay in M.bays(self.doc):
            run = runs[bay["run"]]
            if held(run, bay["t"][0] - 0.05, bay["side"], bay["face"]) and held(run, bay["t"][1] + 0.05, bay["side"], bay["face"]):
                between.append(bay["t"][1] - bay["t"][0])
        width = max(b[1][0] - b[0][0] for b in pilasters)
        self.assertGreaterEqual(len(between), len(self.row["stations"]) - 1)
        for length in between:
            self.assertAlmostEqual(length, self.row["spacing"] - width, 3)

    def _stopped_short(self, doc):
        return [f for f in checks.vertex_faults(doc) if "stops short of" in f]

    def test_only_a_through_tee_lets_a_run_stop_short_with_no_post(self):
        through = [v for v in self.doc["vertices"] if v["through"]]
        self.assertTrue(through)
        self.assertEqual(checks.vertex_faults(self.doc), [])
        stopped = {k for r in self.doc["runs"] for k, m in zip(r["vertices"], r["margins"]) if m > 0}
        lent = [v for v in through if v["key"] in stopped]
        self.assertTrue(lent)
        unmarked = dict(self.doc, vertices=[dict(v, through=False) for v in self.doc["vertices"]])
        self.assertEqual({f.split("stops short of ")[1].rsplit(", which", 1)[0] for f in self._stopped_short(unmarked)},
                         {v["key"] for v in lent})

    def test_a_postless_vertex_outside_a_colonnade_still_needs_its_post(self):
        doc = plan.build(town.fixtures()["mural-house"], 0)
        stopped = {k for r in doc["runs"] for k, m in zip(r["vertices"], r["margins"]) if m > 0}
        bare = next(v for v in doc["vertices"] if v["part"] is not None and v["key"] in stopped)
        stripped = dict(doc, vertices=[dict(v, part=None) if v is bare else v for v in doc["vertices"]],
                        placements=[p for p in doc["placements"] if p["source"].get("vertex") != bare["key"]])
        self.assertTrue(any(bare["key"] in f for f in self._stopped_short(stripped)))
        marked = dict(stripped, vertices=[dict(v, through=True) if v["key"] == bare["key"] else v for v in stripped["vertices"]])
        self.assertTrue(any("marked through" in f for f in checks.vertex_faults(marked)))

    def test_a_through_tee_in_a_hall_with_no_colonnade_is_refused(self):
        tee = next(v for v in self.doc["vertices"] if v["through"] and v["kind"] == "tee")
        bare = dict(self.doc, colonnades=[])
        self.assertTrue(any(f.startswith(f"{tee['key']} (tee) is marked through") for f in checks.vertex_faults(bare)))
        self.assertFalse(any("marked through" in f for f in checks.vertex_faults(self.doc)))

    def test_a_through_vertex_that_holds_a_post_is_refused(self):
        tee = next(v for v in self.doc["vertices"] if v["through"] and v["kind"] == "tee")
        posted = dict(self.doc, vertices=[dict(v, part="pier") if v is tee else v for v in self.doc["vertices"]])
        self.assertTrue(any(f.startswith(f"{tee['key']} (tee) is marked through") for f in checks.vertex_faults(posted)))

    def test_the_way_is_the_named_width_wide(self):
        half = checks.WAY_WIDTH / 2
        self.assertEqual(checks.WAY_WIDTH, 2.0)
        for gap, on in ((half - 0.05, True), (half + 0.05, False)):
            box = ([3.0, 0.0, gap], [3.4, 3.0, gap + 0.4])
            self.assertEqual(checks.on_way(box, ((0.0, 0.0), (8.0, 0.0))), on, gap)
        (ax, az), (bx, bz) = checks.ways(self.doc)[0]
        length = math.hypot(bx - ax, bz - az)
        nx, nz = (bz - az) / length, -(bx - ax) / length
        for gap, on in ((half - 0.05, True), (half + 0.05, False)):
            doc = _copy(self.doc)
            column = next(p for p in doc["placements"] if p["key"] == "post/colonnade/ch-hall/0-near")
            box = checks._local_box(column)
            h = (box[1][0] - box[0][0]) / 2
            s = gap + h * (abs(nx) + abs(nz))
            column["local"]["origin"][0], column["local"]["origin"][2] = (ax + bx) / 2 + nx * s, (az + bz) / 2 + nz * s
            found = any(f.startswith("post/colonnade/ch-hall/0-near stands on the way") for f in checks.column_path_faults(doc))
            self.assertEqual(found, on, gap)

    def _with_door(self, door):
        return replace(self.fixture, openings=self.fixture.openings + (door,))

    def _assert_drops_really_meet(self, doc, kind):
        row = doc["colonnades"][0]
        kept = checks.standing([p for p in doc["placements"] if p["key"] not in row["keys"]])
        ways = checks.ways(doc)
        drops = [d for d in row["dropped"] if d["kind"] == kind]
        self.assertTrue(drops)
        for d in drops:
            self.assertTrue(d["met"], d)
            found = set()
            for piece in d["pieces"]:
                self.assertIsNotNone(piece["box"], d)
                found.update(checks.meets(piece["box"], kept, ways))
            self.assertLessEqual(set(d["met"]), found, d)
        return drops

    def test_a_station_on_a_door_swing_or_a_way_is_dropped_recorded_and_passes_every_check(self):
        fixture = self._with_door(town._w("ch-22", "south", 38, "door", source="way:a side door"))
        self.assertEqual(checks.run_all(fixture), {})
        doc = plan.build(fixture, 0)
        row = doc["colonnades"][0]
        drops = self._assert_drops_really_meet(doc, "station")
        self.assertTrue(all(d["at"] not in row["stations"] for d in drops))
        self.assertEqual(len(row["stations"]) + len(drops), len(self.row["stations"]))
        met = {m for d in drops for m in d["met"]}
        self.assertTrue(any(m.startswith("the way from") for m in met))
        self.assertTrue(any(m.endswith("/swing") for m in met))
        ways = checks.ways(doc)
        door_volumes = [checks._local_box(p) for p in doc["placements"] if p["role"] in ("clear", "swing", "approach")]
        for p in doc["placements"]:
            if p["key"].startswith("post/colonnade/") or p["part"] == "pilaster":
                box = checks._local_box(p)
                if box is None:
                    continue
                self.assertFalse(any(checks.overlap(box, b) > 1e-6 for b in door_volumes if b is not None), p["key"])
                self.assertFalse(any(checks.on_way(box, w) for w in ways), p["key"])

    def test_a_row_end_on_a_door_swing_is_dropped_and_names_what_it_meets(self):
        fixture = self._with_door(town._w("ch-00", "west", 26, "door", source="way:a row-end door"))
        self.assertEqual(checks.run_all(fixture), {})
        doc = plan.build(fixture, 0)
        drops = self._assert_drops_really_meet(doc, "end")
        self.assertTrue(all(any(m.endswith("/swing") for m in d["met"]) for d in drops))
        row = doc["colonnades"][0]
        hidden = dict(row, dropped=[d for d in row["dropped"] if d["kind"] != "end"])
        faults = self._faults(dict(doc, colonnades=[hidden]))
        self.assertTrue(any("no pilaster ends the row" in f for f in faults), faults)

    def test_a_drop_that_names_what_it_never_met_is_refused(self):
        doc = plan.build(self._with_door(town._w("ch-22", "south", 38, "door", source="way:a side door")), 0)
        row = doc["colonnades"][0]
        lying = [dict(d, met=["nothing at all"]) for d in row["dropped"]]
        self.assertTrue(any("names nothing at all" in f for f in self._faults(dict(doc, colonnades=[dict(row, dropped=lying)]))))
        moved = [dict(d, pieces=[dict(p, point=[p["point"][0] + 6, p["point"][1] + 6]) for p in d["pieces"]]) for d in row["dropped"]]
        self.assertTrue(any("stands elsewhere" in f for f in self._faults(dict(doc, colonnades=[dict(row, dropped=moved)]))))
        clean = dict(self.doc, colonnades=[dict(self.row, dropped=[{"kind": "station", "at": 12.8, "met": ["x"], "pieces": [
            {"piece": "column near", "point": [12.8, 26.0], "box": [[12.4, 0.1, 25.6], [13.2, 3.0, 26.4]]}]}])])
        self.assertTrue(any("but meets nothing" in f for f in self._faults(clean)))
        walled = dict(self.doc, colonnades=[dict(self.row, dropped=[{"kind": "station", "at": 12.8, "met": [checks.NO_WALL], "pieces": [
            {"piece": "pilaster near", "point": [12.8, 16.0], "box": None}]}])])
        self.assertTrue(any("finds no wall where one stands" in f for f in self._faults(walled)))

def _numbers():
    from tools.house_lab import murals as M
    return json.loads(M.LAYOUT_PATH.read_text())["numbers"]


def _run_span(M, run, box):
    corners = [(x, z) for x in (box[0][0], box[1][0]) for z in (box[0][2], box[1][2])]
    sx, sz = run["local"]["start"]
    nx, nz = M.NORMAL[run["local"]["yaw"]]
    ts = sorted(M._t_of(run, x, z) for x, z in corners)
    ns = sorted((x - sx) * nx + (z - sz) * nz for x, z in corners)
    return (ts[0], ts[-1]), (ns[0], ns[-1])


def _on_face(n, bay):
    lo, hi = sorted((bay["face"], bay["face"] + bay["side"] * 0.1))
    return n[0] < hi - 1e-6 and n[1] > lo + 1e-6


def _jpeg(width, height):
    app0 = b"\xff\xe0" + (16).to_bytes(2, "big") + b"JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00"
    sof = b"\xff\xc0" + (17).to_bytes(2, "big") + b"\x08" + height.to_bytes(2, "big") + width.to_bytes(2, "big") + b"\x03" + bytes(9)
    return b"\xff\xd8" + app0 + sof + b"\xff\xd9"


def _png(width, height):
    return b"\x89PNG\r\n\x1a\n" + (13).to_bytes(4, "big") + b"IHDR" + width.to_bytes(4, "big") + height.to_bytes(4, "big") + bytes(9)


class Murals(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from tools.house_lab import murals
        cls.M = murals
        cls.fixtures = {k: town.fixtures()[k] for k in ("mural-house", "colonnade-hall", "mural-cave")}
        cls.docs = {k: plan.build(f, 0) for k, f in cls.fixtures.items()}
        cls.n = _numbers()

    def _pieces(self, doc, m):
        by_key = {p["key"]: p for p in doc["placements"]}
        return by_key[m["key"] + "/frame"], by_key[m["key"] + "/panel"]

    def _shift(self, doc, m, d):
        run = next(r for r in doc["runs"] if r["key"] == m["run"])
        ux, uz = self.M.UNIT[run["local"]["yaw"]]
        for p in self._pieces(doc, m):
            p["local"]["origin"][0] += ux * d
            p["local"]["origin"][2] += uz * d

    def test_every_mural_fixture_passes_every_check_at_four_headings(self):
        for key, f in self.fixtures.items():
            self.assertEqual(checks.run_all(f), {}, key)

    def test_every_bay_holds_one_picture_and_no_picture_repeats_beside_itself(self):
        for key, doc in self.docs.items():
            bays = self.M.bays(doc)
            self.assertTrue(bays, key)
            self.assertEqual(sorted(m["bay"] for m in doc["murals"]), sorted(b["key"] for b in bays), key)
            self.assertEqual(checks.mural_faults(doc), [], key)

    def test_no_bay_is_longer_than_the_most_and_a_long_wall_splits_into_even_bays(self):
        split = 0
        for key, doc in self.docs.items():
            walls = {}
            for bay in self.M.bays(doc):
                self.assertLessEqual(bay["t"][1] - bay["t"][0], self.n["most_bay"] + 1e-6, bay["key"])
                walls.setdefault((bay["run"], bay["space"], bay["side"]), []).append(bay["t"])
            for spans in walls.values():
                for a, b in zip(spans, spans[1:]):
                    if abs(a[1] - b[0]) < 1e-6:
                        split += 1
                        self.assertAlmostEqual(a[1] - a[0], b[1] - b[0], 3)
        self.assertTrue(split)

    def test_a_bay_too_small_for_a_readable_picture_stays_plain_wall(self):
        least = self.n["least_picture"] + 2 * (self.n["margin"] + self.n["frame_border"])
        f = self.fixtures["mural-house"]
        f = replace(f, openings=f.openings + (town._w("mh-west", "north", 5, source="window:a back light"),))
        doc = plan.build(f, 0)
        self.assertEqual(checks.run_all(f), {})
        run = next(r for r in doc["runs"] if r["key"] == "north-1")
        window = max(self.M._openings(run))
        bays = self.M.bays(doc)
        wall = next(b for b in bays if b["run"] == run["key"])
        posts = [_run_span(self.M, run, checks._local_box(p)) for p in doc["placements"] if p["part"] in P.POST_PARTS or p["key"].startswith("post/")]
        stub = (window[1], min(t[0] for t, n in posts if _on_face(n, wall) and t[0] >= window[1] - 1e-6))
        self.assertGreater(stub[1] - stub[0], 0)
        self.assertLess(stub[1] - stub[0], least)
        for bay in bays:
            self.assertGreaterEqual(bay["t"][1] - bay["t"][0], least - 1e-6, bay["key"])
            if bay["run"] == run["key"]:
                self.assertTrue(bay["t"][1] <= stub[0] + 1e-6 or bay["t"][0] >= stub[1] - 1e-6, bay["key"])
        for key, d in self.docs.items():
            for m in d["murals"]:
                self.assertGreaterEqual(min(m["t"][1] - m["t"][0], m["y"][1] - m["y"][0]), self.n["least_picture"] - 1e-3, m["key"])

    def test_a_picture_smaller_than_readable_is_refused(self):
        doc = _copy(self.docs["mural-house"])
        m = doc["murals"][0]
        frame, panel = self._pieces(doc, m)
        scale = (self.n["least_picture"] - 0.2) / min(panel["size"][0], panel["size"][1])
        for p in (frame, panel):
            p["size"] = [p["size"][0] * scale, p["size"][1] * scale, p["size"][2]]
        self.assertTrue(any("smaller than a readable" in f for f in checks.mural_faults(doc)))

    def test_a_house_wall_splits_at_its_posts_and_a_hall_wall_at_its_pilasters(self):
        house = self.docs["mural-house"]
        runs = {r["key"]: r for r in house["runs"]}
        posts = [checks._local_box(p) for p in house["placements"] if p["part"] in P.POST_PARTS or p["key"].startswith("post/")]
        self.assertTrue(posts)
        ended = 0
        for bay in self.M.bays(house):
            for t, n in (_run_span(self.M, runs[bay["run"]], b) for b in posts):
                if not _on_face(n, bay):
                    continue
                self.assertTrue(t[1] <= bay["t"][0] + 1e-6 or t[0] >= bay["t"][1] - 1e-6, bay["key"])
                ended += any(abs(e - x) < 1e-3 for e in bay["t"] for x in t)
        self.assertTrue(ended)
        hall = self.docs["colonnade-hall"]
        pilasters = [checks._local_box(p) for p in hall["placements"] if p["part"] == "pilaster"]
        for m in hall["murals"]:
            box = checks._local_box(self._pieces(hall, m)[0])
            self.assertFalse(any(checks.overlap(box, b) > 0 for b in pilasters), m["key"])

    def test_the_centrepiece_is_the_tallest_picture_in_its_space_and_faces_the_entrance(self):
        centres = 0
        for key, doc in self.docs.items():
            bays = self.M.bays(doc)
            for space in {b["space"] for b in bays}:
                want = self.M.facing(doc, bays, space)
                rows = [m for m in doc["murals"] if m["space"] == space]
                centre = [m for m in rows if m["centrepiece"]]
                self.assertEqual([m["bay"] for m in centre], [want] if want else [], (key, space))
                if centre:
                    centres += 1
                    height = lambda m: m["y"][1] - m["y"][0]
                    for m in rows:
                        if m is not centre[0]:
                            self.assertGreater(height(centre[0]), height(m) + 1e-3, (key, m["key"]))
        self.assertTrue(centres)

    def test_a_repeated_picture_beside_itself_is_refused(self):
        doc = _copy(self.docs["mural-house"])
        frames = {m["key"]: checks._local_box(self._pieces(doc, m)[0]) for m in doc["murals"]}
        a, b = next((a, b) for a in doc["murals"] for b in doc["murals"] if a["key"] < b["key"] and a["space"] == b["space"]
                    and checks._plan_gap(frames[a["key"]], frames[b["key"]]) <= self.n["neighbour_reach"])
        b["picture"] = a["picture"]
        self._pieces(doc, b)[1]["source"]["picture"] = a["picture"]
        self.assertTrue(any("side by side" in f for f in checks.mural_faults(doc)))

    def test_a_set_too_small_for_its_walls_leaves_the_extra_bays_plain_and_never_refuses_the_build(self):
        one = [name for name in self.M.layout()["frames"] if len(self.M.picture_set(name)["pictures"]) == 1]
        self.assertTrue(one)
        left = 0
        for key, f in self.fixtures.items():
            f = replace(f, art=one[0])
            self.assertEqual(checks.run_all(f, (0, 90)), {}, key)
            doc = plan.build(f, 0)
            self.assertEqual(doc["diagnostics"], [], key)
            self.assertTrue(doc["murals"], key)
            hung = {m["bay"]: m["picture"] for m in doc["murals"]}
            for row in doc["plain_bays"]:
                self.assertNotIn(row["bay"], hung)
                self.assertTrue(row["beside"] and all(b in hung for b in row["beside"]), row)
                self.assertTrue(row["reason"])
            left += len(doc["plain_bays"])
            if doc["plain_bays"]:
                forgotten = dict(doc, plain_bays=doc["plain_bays"][1:])
                self.assertTrue(any("holds no picture" in f for f in checks.mural_faults(forgotten)), key)
        self.assertTrue(left)

    def test_where_fits_tie_the_set_is_spread_evenly_over_the_bays(self):
        for key, f in self.fixtures.items():
            for heading in (0, 90):
                doc = plan.build(f, heading)
                ids = [p["id"] for p in self.M.picture_set(f.art)["pictures"]]
                bays = {b["key"]: b for b in self.M.bays(doc)}
                centres = {m["bay"] for m in doc["murals"] if m["centrepiece"]}
                for b in bays.values():
                    fits = {self.M.misfit(b, p["aspect"], b["key"] in centres) for p in self.M.picture_set(f.art)["pictures"]}
                    self.assertEqual(len(fits), 1, (key, b["key"]))
                used = Counter(m["picture"] for m in doc["murals"])
                bound = math.ceil(len(doc["murals"]) / len(ids))
                self.assertEqual(set(used), set(ids), (key, heading))
                self.assertLessEqual(max(used.values()), bound, (key, heading, used))
                self.assertGreaterEqual(min(used.values()), len(doc["murals"]) // len(ids), (key, heading, used))

    def test_a_picture_hung_more_often_than_a_free_one_that_fits_as_well_is_refused(self):
        doc = _copy(self.docs["colonnade-hall"])
        used = Counter(m["picture"] for m in doc["murals"])
        most = max(used, key=lambda p: (used[p], p))
        bays = {b["key"]: b for b in self.M.bays(doc)}
        near = self.M.neighbours(doc, list(bays.values()))
        laid = {m["bay"]: m["picture"] for m in doc["murals"]}
        m = next(m for m in doc["murals"] if used[m["picture"]] < used[most]
                 and most not in {laid.get(k) for k in near[m["bay"]]})
        least = m["picture"]
        m["picture"] = most
        self._pieces(doc, m)[1]["source"]["picture"] = most
        faults = checks.mural_faults(doc)
        self.assertTrue(any(f"{most} hangs {used[most] + 1} times where" in f and least in f and "fits as well" in f
                            for f in faults), faults)
        self.assertFalse(any("side by side" in f for f in faults), faults)

    def test_a_bay_recorded_plain_must_be_empty_and_hold_no_picture_it_could_take(self):
        doc = _copy(self.docs["mural-house"])
        m = doc["murals"][0]
        doc["plain_bays"] = [{"bay": m["bay"], "reason": "said plain"}]
        self.assertTrue(any("recorded plain" in f for f in checks.mural_faults(doc)))
        doc["murals"] = [r for r in doc["murals"] if r is not m]
        doc["placements"] = [p for p in doc["placements"] if not p["key"].startswith(m["key"] + "/")]
        self.assertTrue(any("left plain though" in f for f in checks.mural_faults(doc)))

    def test_no_picture_is_smaller_than_its_bay_allows(self):
        for key, doc in self.docs.items():
            centres = {m["bay"] for m in doc["murals"] if m["centrepiece"]}
            bays = {b["key"]: b for b in self.M.bays(doc)}
            for m in doc["murals"]:
                room_w, room_h, y0, y1 = self.M._room(bays[m["bay"]], m["bay"] in centres)
                w, h = m["t"][1] - m["t"][0], m["y"][1] - m["y"][0]
                self.assertTrue(abs(w - room_w) < 1e-3 or abs(h - room_h) < 1e-3, m["key"])
                self.assertAlmostEqual((m["y"][0] + m["y"][1]) / 2, (y0 + y1) / 2, 3)
                self.assertAlmostEqual((m["t"][0] + m["t"][1]) / 2, sum(bays[m["bay"]]["t"]) / 2, 3)

    def test_each_bay_takes_the_picture_whose_proportion_best_fits_it(self):
        from unittest import mock
        for key, f in self.fixtures.items():
            ids = [p["id"] for p in self.M.picture_set(f.art)["pictures"]]
            self.assertGreater(len(ids), 2, key)
            shapes = {ids[0]: 2.4, ids[1]: 1.6}
            with mock.patch.object(self.M, "aspect_of", lambda i: shapes.get(i, 1.0)):
                doc = plan.build(f, 0)
                self.assertEqual(checks.mural_faults(doc), [], key)
                bays = {b["key"]: b for b in self.M.bays(doc)}
                near = self.M.neighbours(doc, list(bays.values()))
                laid = {r["bay"]: r["picture"] for r in doc["murals"]}
                self.assertIn(ids[0], laid.values(), key)
                for m in doc["murals"]:
                    room_w, room_h, _, _ = self.M._room(bays[m["bay"]], m["centrepiece"])
                    if room_w / room_h > 2.4 and m["picture"] != ids[0]:
                        self.assertIn(ids[0], {laid.get(k) for k in near[m["bay"]]}, m["key"])
                m = doc["murals"][0]
                room_w, room_h, _, _ = self.M._room(bays[m["bay"]], m["centrepiece"])
                real = self.M.picture_set

                def with_better(name):
                    found = real(name)
                    return dict(found, pictures=found["pictures"] + [{"id": "a-better-fit", "aspect": room_w / room_h}])
                with mock.patch.object(self.M, "picture_set", with_better):
                    faults = checks.mural_faults(doc)
                self.assertTrue(any(f.startswith(m["key"] + ":") and "a-better-fit fits the bay's proportion better" in f
                                    for f in faults), (key, faults))

    def test_a_bay_no_picture_can_fill_readably_stays_plain_and_a_too_small_picture_is_refused(self):
        from unittest import mock
        with mock.patch.object(self.M, "aspect_of", lambda i: 6.0):
            for key, f in self.fixtures.items():
                doc = plan.build(f, 0)
                self.assertEqual(checks.mural_faults(doc), [], key)
                bays = {b["key"] for b in self.M.bays(doc)}
                hung = {m["bay"] for m in doc["murals"]}
                self.assertEqual({r["bay"] for r in doc["plain_bays"]} & hung, set())
                if key == "colonnade-hall":
                    self.assertTrue(hung, key)
                    self.assertTrue(bays - hung - {r["bay"] for r in doc["plain_bays"]}, key)
                for m in doc["murals"]:
                    self.assertGreaterEqual(min(m["t"][1] - m["t"][0], m["y"][1] - m["y"][0]), self.n["least_picture"] - 1e-3)

    def test_the_centrepiece_takes_the_farthest_facing_bay_on_both_sides(self):
        doc = self.docs["mural-house"]
        rows = self.M.bays(doc)
        centre = next(m for m in doc["murals"] if m["centrepiece"])
        bay = next(b for b in rows if b["key"] == centre["bay"])
        nearer = dict(bay, key="a-nearer-bay", face=bay["face"] + bay["side"] * 2.0)
        self.assertEqual(self.M.facing(doc, rows + [nearer], bay["space"]), bay["key"])
        self.assertEqual(self.M.facing(doc, [nearer] + rows, bay["space"]), bay["key"])
        wall_bays, _ = checks._wall_bays(doc, self.n)
        wall_bays["a-nearer-bay"] = dict(wall_bays[bay["key"]], face=wall_bays[bay["key"]]["face"] + bay["side"] * 2.0)
        self.assertEqual(checks._wall_centres(doc, wall_bays)[bay["space"]], bay["key"])

    def test_a_second_picture_in_a_bay_or_an_empty_bay_is_refused(self):
        doc = _copy(self.docs["mural-house"])
        doc["murals"].append(dict(doc["murals"][0], key="mural/extra"))
        self.assertTrue(any("holds 2 pictures" in f for f in checks.mural_faults(doc)))
        doc = _copy(self.docs["mural-house"])
        doc["murals"].pop(0)
        self.assertTrue(any("holds no picture" in f for f in checks.mural_faults(doc)))

    def test_a_tiled_or_stretched_or_shrunk_picture_is_refused(self):
        doc = _copy(self.docs["mural-cave"])
        panel = self._pieces(doc, doc["murals"][0])[1]
        panel["size"] = [panel["size"][0] * 1.5, panel["size"][1], panel["size"][2]]
        self.assertTrue(any("proportion" in f for f in checks.mural_faults(doc)))
        doc = _copy(self.docs["mural-cave"])
        panel = self._pieces(doc, doc["murals"][0])[1]
        panel["size"] = [panel["size"][0] * 0.9, panel["size"][1] * 0.9, panel["size"][2]]
        self.assertTrue(any("where its bay fits" in f for f in checks.mural_faults(doc)))

    def test_a_picture_over_a_door_or_a_column_is_refused(self):
        doc = _copy(self.docs["mural-house"])
        door = next(d for d in doc["doors"] if d["run"] in {m["run"] for m in doc["murals"]})
        m = next(m for m in doc["murals"] if m["run"] == door["run"])
        self._shift(doc, m, sum(door["clear"]) / 2 - sum(m["t"]) / 2)
        self.assertTrue(any("hangs over an opening of " + door["run"] in f for f in checks.mural_faults(doc)))
        doc = _copy(self.docs["colonnade-hall"])
        frame = self._pieces(doc, doc["murals"][0])[0]
        pilaster = next(p for p in doc["placements"] if p["part"] == "pilaster")
        frame["local"]["origin"] = list(pilaster["local"]["origin"])
        frame["local"]["yaw"] = pilaster["local"]["yaw"]
        self.assertTrue(any("hangs over pilaster/" in f for f in checks.mural_faults(doc)))

    def test_a_centrepiece_off_the_facing_wall_is_refused(self):
        doc = _copy(self.docs["colonnade-hall"])
        for m in doc["murals"]:
            if m["space"] == "ch-hall@0":
                m["centrepiece"] = not m["centrepiece"]
        self.assertTrue(any("centrepiece hangs in" in f for f in checks.mural_faults(doc)))

    def test_a_picture_not_in_its_set_is_refused(self):
        doc = _copy(self.docs["mural-cave"])
        doc["murals"][0]["picture"] = "no-such-picture"
        self.assertTrue(any("is not in the set" in f for f in checks.mural_faults(doc)))

    def test_an_unknown_set_is_a_diagnostic(self):
        doc = plan.build(replace(self.fixtures["mural-cave"], art="no-such-set"), 0)
        self.assertIn("art_set_unknown", {d["code"] for d in doc["diagnostics"]})

    def test_a_picture_size_is_read_from_a_png_or_jpeg_header(self):
        self.assertEqual(self.M.image_size(_png(640, 480)), (640, 480))
        self.assertEqual(self.M.image_size(_jpeg(300, 1200)), (300, 1200))
        self.assertIsNone(self.M.image_size(b"GIF89a" + bytes(20)))

    def test_the_sets_come_from_the_mural_appearances_and_their_aspects_from_the_files(self):
        looks = self.M.appearances()
        frames = self.M.layout()["frames"]
        self.assertNotIn("sets", self.M.layout())
        for name in frames:
            chosen = self.M.picture_set(name)
            self.assertIsNotNone(chosen, name)
            pieces = looks[name].get("any") or [looks[name]["piece"]]
            self.assertEqual([p["id"] for p in chosen["pictures"]], list(dict.fromkeys(p.removeprefix("mural_") for p in pieces)))
            for p in chosen["pictures"]:
                w, h = self.M.image_size(self.M.picture_file(p["id"]).read_bytes())
                self.assertAlmostEqual(p["aspect"], w / h, 6, p["id"])

    def test_the_numbers_live_in_one_data_file(self):
        for name in ("margin", "foot_share", "head_share", "centre_head_share", "least_picture", "most_bay", "neighbour_reach",
                     "frame_border", "frame_depth", "panel_depth"):
            self.assertIn(name, self.n)
        self.assertGreater(self.n["centre_head_share"], self.n["head_share"])
        self.assertGreater(self.n["neighbour_reach"], 0)


class ReviewCases(unittest.TestCase):
    def test_a_raised_house_stays_closed_down_to_the_ground_whatever_its_cellar_edge(self):
        base = town.fixtures()["h16"]
        for x in ("5", "6", "7", "8"):
            rooms = tuple(replace(r, x0=P.q(x)) if r.storey == -1 else r for r in base.rooms)
            f = replace(base, rooms=rooms, climbs=(C.Climb("turning", "h16-cellar", "h16", (P.q(x) + 2, P.q("1.3")), 90),))
            doc = plan.build(f, 0)
            self.assertEqual(checks.base_closed_faults(doc), [], x)
            self.assertEqual(checks.solid_overlaps(doc), [], x)

    def test_a_trapdoor_leaves_its_way_off_the_top_free_at_every_heading(self):
        base = town.fixtures()["h6"]
        spots = {0: (24, 12), 90: (30, 10), 180: (26, 12), 270: (30, 13)}
        for heading, (x, z) in spots.items():
            climbs = tuple(c if c.kind != "trapdoor" else replace(c, at=(P.q(x), P.q(z)), heading=heading) for c in base.climbs)
            doc = plan.build(replace(base, climbs=climbs), 0)
            self.assertEqual(checks.climb_faults(doc), [], heading)

    def test_only_outer_posts_take_a_stone_foot(self):
        doc = plan.build({h.key: h for h in town.build_town().houses}["h15"].fixture, 0)
        quoins = [p for p in doc["placements"] if p["part"] == "quoin"]
        self.assertTrue(quoins)
        self.assertTrue(all(p["source"]["outer"] for p in quoins))
        self.assertTrue([p for p in doc["placements"] if p["part"] == "post_cross"])


class DwarvenHalls(unittest.TestCase):
    KINDS = {"dwarf-hall": "square", "dwarf-high": "round", "dwarf-fluted": "fluted", "dwarf-great": "tree"}

    def test_every_hall_in_the_town_passes_its_checks_and_draws_its_column_kind(self):
        fixtures = town.fixtures()
        for key, kind in self.KINDS.items():
            self.assertEqual(checks.run_all(fixtures[key]), {}, key)
            parts = {p["part"] for p in plan.build(fixtures[key], 0)["placements"]}
            self.assertIn(P.COLUMNS[kind], parts, key)

    def test_columns_hold_the_ceiling_at_every_height_and_kind(self):
        for kind in P.COLUMNS:
            for levels in (1, 2, 3):
                f = town._hall("t", "test hall", 3, 2, levels, kind, levels > 1)
                doc = plan.build(f, 90)
                self.assertEqual(doc["diagnostics"], [], (kind, levels))
                self.assertEqual(checks.column_faults(doc), [], (kind, levels))
                self.assertEqual(checks.solid_overlaps(doc), [], (kind, levels))
                self.assertEqual(checks.ceiling_faults(doc), [], (kind, levels))
                tops = {round(checks._local_box(p)[1][1], 3) for p in doc["placements"]
                        if p["part"] == P.COLUMNS[kind] and p["key"] == f"post/{p['source']['vertex']}"}
                self.assertEqual(tops, {round((levels - 1) * float(P.LEVEL) + float(P.STOREY), 3)}, (kind, levels))

    def test_a_lower_chamber_ceiling_stops_at_the_tall_halls_wall(self):
        doc = plan.build(town.fixtures()["dwarf-great"], 0)
        lids = [checks._local_box(p) for p in doc["placements"] if p["key"].startswith("ceiling/dwarf-great-chamber")]
        self.assertTrue(lids)
        self.assertTrue(all(b[1][1] <= float(P.LEVEL) + checks.GRID for b in lids))
        self.assertEqual(checks.ceiling_faults(doc), [])

    def test_a_room_standing_inside_a_tall_halls_height_is_refused(self):
        f = town._hall("t", "test hall", 2, 1, 2, "round", False)
        inside = plan.room("t-loft", 4, 4, 12, 12, storey=1)
        doc = plan.build(replace(f, rooms=f.rooms + (inside,)), 0)
        self.assertIn("room_inside_a_tall_room", {d["code"] for d in doc["diagnostics"]})

    def test_a_column_of_any_kind_on_the_way_between_two_doors_is_refused(self):
        for kind in P.COLUMNS:
            f = town._hall("t", "test hall", 4, 3, 1, kind, True)
            rooms = tuple(plan.room("t-chamber", 64, 0, 80, 16) if r.key == "t-chamber" else r for r in f.rooms)
            shared = tuple(replace(w, b="t-30", at=P.q(8)) if w.a == "t-chamber" else w for w in f.shared)
            found = checks.run_all(replace(f, rooms=rooms, shared=shared), headings=(0,))
            self.assertTrue(any("stands on the way" in m for m in found.get("heading 0 way", [])), kind)

    def test_a_hall_of_mixed_heights_columns_or_open_sides_is_refused(self):
        f = town._hall("t", "test hall", 2, 1, 2, "round", False)
        cases = {
            "hall_of_mixed_heights": replace(f, rooms=(replace(f.rooms[0], levels=1),) + f.rooms[1:]),
            "hall_of_mixed_columns": replace(f, rooms=(replace(f.rooms[0], columns="tree"),) + f.rooms[1:]),
            "room_levels_out_of_range": replace(f, rooms=tuple(replace(r, levels=4) for r in f.rooms)),
            "unknown_column_kind": replace(f, rooms=tuple(replace(r, columns="twisted") for r in f.rooms)),
            "open_side_between_heights": replace(f, rooms=f.rooms + (plan.room("t-low", 32, 0, 48, 16),),
                                                 shared=f.shared + (plan.Shared("t-low", "t-10", "open"),)),
            "room_beside_a_tall_room": replace(f, rooms=f.rooms + (plan.room("t-low", 32, 0, 48, 16),
                                                                    plan.room("t-up", 32, 0, 48, 16, storey=1))),
        }
        cases["room_over_part_of_a_hall"] = replace(f, rooms=f.rooms + (plan.room("t-up", 0, 0, 16, 16, storey=2),))
        for code, fixture in cases.items():
            self.assertIn(code, {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}, code)

    def test_a_column_short_of_its_ceiling_is_refused(self):
        doc = plan.build(town.fixtures()["dwarf-high"], 0)
        main = next(p for p in doc["placements"] if p["part"] == P.COLUMNS["round"] and p["key"] == f"post/{p['source']['vertex']}")
        main["size"][1] -= 1.0
        main["local"]["origin"][1] -= 0.5
        self.assertEqual(checks.column_faults(doc), [f"{main['key']} stops 1.00 under the ceiling it should hold"])

    def test_the_way_between_neighbouring_columns_stays_wide(self):
        for key in self.KINDS:
            doc = plan.build(town.fixtures()[key], 0)
            rows = {}
            for p in doc["placements"]:
                b = checks._local_box(p)
                if b is None or p["source"].get("part") not in P.COLUMNS.values():
                    continue
                x, z = (float(v) for v in p["source"]["vertex"].removeprefix("vertex/").split(","))
                lo, hi = rows.setdefault(z, {}).get(x, (b[0][0], b[1][0]))
                rows[z][x] = (min(lo, b[0][0]), max(hi, b[1][0]))
            self.assertTrue(rows, key)
            for z, spans in rows.items():
                ordered = [spans[x] for x in sorted(spans)]
                for (_, a1), (b0, _) in zip(ordered, ordered[1:]):
                    self.assertGreaterEqual(b0 - a1, 2 * float(P.MEASURES["dwarven"].column) + float(P.WALL_DEPTH), (key, z))


class HallShapes(unittest.TestCase):
    KINDS = {"moria-nave": ("column", "corbel_course", "balustrade"),
             "hypostyle-hall": ("column_ringed", "column_ring", "column_band", "vault_web", "vault_rib"),
             "wall-stair-hall": ("column_ringed", "vault_web", "balustrade")}

    @classmethod
    def setUpClass(cls):
        cls.fixtures = town.fixtures()
        cls.docs = {key: plan.build(cls.fixtures[key], 0) for key in cls.KINDS}

    def _boxes(self, doc, part):
        return [(p, checks._local_box(p)) for p in doc["placements"] if p["part"] == part]

    def test_every_hall_shape_passes_its_checks_and_draws_its_parts(self):
        for key, parts in self.KINDS.items():
            self.assertEqual(checks.run_all(self.fixtures[key]), {}, key)
            drawn = {p["part"] for p in self.docs[key]["placements"]}
            self.assertTrue(set(parts) <= drawn, (key, set(parts) - drawn))

    def test_each_column_of_a_split_level_hall_stands_on_its_own_floor_and_reaches_one_ceiling(self):
        doc = self.docs["moria-nave"]
        columns = [b for p, b in self._boxes(doc, "column") if p["key"].startswith("post/")]
        self.assertEqual({round(b[0][1], 3) for b in columns}, {0.0, -4.0})
        self.assertEqual(len({round(b[1][1], 3) for b in columns}), 1)
        self.assertEqual(checks.column_faults(doc), [])
        low = next(p for p in doc["placements"] if p["part"] == "column" and p["key"].startswith("post/")
                   and checks._local_box(p)[0][1] < -1)
        low["size"][1] -= 1.0
        low["local"]["origin"][1] += 0.5
        self.assertEqual(checks.column_faults(doc), [f"{low['key']} does not stand on the floor under it"])

    def test_a_corbel_vault_steps_in_from_both_rows_to_one_crown(self):
        doc = self.docs["moria-nave"]
        rows = doc["colonnades"][0]["rows"]
        bays = {}
        for p, b in self._boxes(doc, "corbel_course"):
            bays.setdefault(p["key"].rsplit("/", 1)[0], []).append(b)
        self.assertTrue(bays)
        for bay, courses in bays.items():
            courses.sort(key=lambda b: b[0][2])
            tops = [round(b[1][1], 3) for b in courses]
            self.assertAlmostEqual(courses[0][0][2], min(rows), 3)
            self.assertAlmostEqual(courses[-1][1][2], max(rows), 3)
            self.assertEqual(tops, tops[::-1], bay)
            crown = len(tops) // 2
            self.assertTrue(all(a < b for a, b in zip(tops[:crown], tops[1:crown + 1])), bay)

    def test_a_cross_vault_rises_from_its_ribs_to_the_middle_of_every_bay(self):
        doc = self.docs["hypostyle-hall"]
        cells = {}
        for p, b in self._boxes(doc, "vault_web"):
            cell, at = p["key"].rsplit("/", 1)
            cells.setdefault(cell, {})[at] = b[1][1]
        self.assertTrue(cells)
        for cell, webs in cells.items():
            corners = [webs[k] for k in ("00", "02", "20", "22")]
            self.assertEqual(max(webs.values()), webs["11"], cell)
            self.assertTrue(all(webs["11"] > c for c in corners), cell)
        ribs = {round((b[0][2] + b[1][2]) / 2, 3) for _, b in self._boxes(doc, "vault_rib") if b[1][0] - b[0][0] > b[1][2] - b[0][2]}
        self.assertTrue(set(round(v, 3) for v in doc["colonnades"][0]["rows"]) <= ribs)

    @staticmethod
    def _drops_both(doc):
        dropped = doc["colonnades"][0]["dropped"]
        return (any(d["kind"] == "station" for d in dropped)
                and any("row-" in p["piece"] for d in dropped if d["kind"] == "end" for p in d["pieces"]))

    def test_a_hypostyle_drop_tries_every_row_and_names_only_what_its_pieces_meet(self):
        base = self.fixtures["hypostyle-hall"]
        doors = (replace(base, openings=base.openings + (town._w("hy-01", "west", at, "door", source="way:a west door"),))
                 for at in range(4, 64, 2))
        fixture = next(f for f in doors if not plan.build(f, 0)["diagnostics"] and self._drops_both(plan.build(f, 0)))
        self.assertEqual(checks.run_all(fixture), {})
        doc = plan.build(fixture, 0)
        row = doc["colonnades"][0]
        kept = checks.standing([p for p in doc["placements"] if p["key"] not in row["keys"]])
        ways = checks.ways(doc)
        stations = [d for d in row["dropped"] if d["kind"] == "station"]
        ends = [d for d in row["dropped"] if d["kind"] == "end"]
        self.assertTrue(stations and ends)
        for d in stations:
            columns = [p["piece"] for p in d["pieces"] if p["piece"].startswith("column")]
            self.assertEqual(len(columns), len(row["rows"]), d)
        self.assertTrue(any("row-" in p["piece"] for d in ends for p in d["pieces"]))
        for d in row["dropped"]:
            found = {m for p in d["pieces"] for m in checks.meets(p["box"], kept, ways)}
            self.assertTrue(d["met"] and set(d["met"]) <= found, d)
        lying = dict(row, dropped=[dict(d, met=["nothing at all"]) for d in row["dropped"]])
        self.assertTrue(any("names nothing at all" in f for f in checks.colonnade_faults(dict(doc, colonnades=[lying]))))

    def test_a_hypostyle_stands_a_column_at_every_station_of_every_row(self):
        doc = self.docs["hypostyle-hall"]
        row = doc["colonnades"][0]
        self.assertEqual(len(row["rows"]), 4)
        columns = [p for p in doc["placements"] if p["part"] == "column_ringed" and p["key"].startswith("post/colonnade/")]
        self.assertEqual(len(columns), len(row["stations"]) * len(row["rows"]))

    def test_a_ringed_column_has_its_base_bands_and_a_capital_widening_to_the_top(self):
        doc = self.docs["wall-stair-hall"]
        posts = [(p, b) for p, b in self._boxes(doc, "column_ringed") if p["key"] == f"post/{p['source'].get('vertex')}"]
        self.assertTrue(posts)
        parts = {}
        for p in doc["placements"]:
            parts.setdefault(p["key"].split("/band-")[0].split("/ring-")[0].removesuffix("/base"), []).append(p)
        for post, box in posts:
            pieces = parts[post["key"]]
            bands = [checks._local_box(p) for p in pieces if p["part"] == "column_band"]
            rings = sorted((checks._local_box(p) for p in pieces if p["part"] == "column_ring"), key=lambda b: b[0][1])
            base = [checks._local_box(p) for p in pieces if p["part"] == "column_base"]
            self.assertEqual((len(bands), len(rings), len(base)), (plan.BANDS, plan.RINGS, 1), post["key"])
            widths = [b[1][0] - b[0][0] for b in rings]
            self.assertEqual(widths, sorted(widths), post["key"])
            self.assertAlmostEqual(rings[-1][1][1], box[1][1], 3)
            self.assertAlmostEqual(base[0][0][1], box[0][1], 3)
            self.assertTrue(all(box[0][1] < b[0][1] and b[1][1] < rings[0][0][1] for b in bands), post["key"])

    def test_wrong_vaults_and_rows_are_refused(self):
        f = self.fixtures["hypostyle-hall"]
        one = replace(f, colonnades=(replace(f.colonnades[0], rows=1),))
        tight = replace(f, colonnades=(replace(f.colonnades[0], rows=12),))
        cases = {
            "unknown_vault_kind": replace(f, rooms=tuple(replace(r, vault="dome") for r in f.rooms)),
            "hall_of_mixed_vaults": replace(f, rooms=(replace(f.rooms[0], vault="corbel"),) + f.rooms[1:]),
            "colonnade_of_one_row": one,
            "colonnade_inset_out_of_hall": tight,
        }
        lone = plan.room("hy-lone", 64, 0, 80, 16, vault="cross")
        for code, fixture in cases.items():
            self.assertIn(code, {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}, code)
        self.assertIn("unknown_vault_kind", {d["code"] for d in plan.build(replace(f, rooms=f.rooms + (lone,)), 0)["diagnostics"]})


class Castle(unittest.TestCase):
    KEYS = ("keep", "curtain")

    def test_every_castle_passes_its_checks_with_walks_parapets_merlons_and_slits(self):
        fixtures = town.fixtures()
        for key in self.KEYS:
            self.assertEqual(checks.run_all(fixtures[key]), {}, key)
            parts = {p["part"] for p in plan.build(fixtures[key], 0)["placements"]}
            self.assertTrue({"roof_walk", "parapet", "merlon", "arrow_slit", "ashlar"} <= parts, key)

    def test_a_tower_over_a_lower_block_keeps_its_parapet_on_the_shared_wall_and_equal_rooms_get_none(self):
        doc = plan.build(town.fixtures()["keep"], 0)
        rooms = {r["key"]: r for r in doc["rooms"]}
        parapets = {p["source"]["run"] for p in doc["placements"] if p["part"] == "parapet"}
        for run in doc["runs"]:
            levels = {rooms[k]["levels"] for k in run["rooms"] if k}
            if run["kind"] != "exterior" and run["storey"] == 0:
                self.assertEqual(run["key"] in parapets, len(levels) > 1, run["key"])

    def test_a_missing_parapet_walk_or_portcullis_and_a_floating_merlon_are_refused(self):
        doc = plan.build(town.fixtures()["keep"], 0)
        merlon = next(p for p in doc["placements"] if p["key"] == "battlement/north-2/merlon-0")
        merlon["local"]["origin"][1] += 0.5
        doc["placements"] = [p for p in doc["placements"] if p["key"] != "battlement/north-1/parapet"
                             and not p["key"].startswith("walk/keep-te")]
        doc["sockets"] = [s for s in doc["sockets"] if not s["key"].endswith("/portcullis")]
        found = " ".join(checks.battlement_faults(doc))
        for words in ("north-1: a top edge without a parapet", "keep-te has no walk", "north-2: a merlon off its parapet",
                      "a gate without its portcullis socket"):
            self.assertIn(words, found)

    def test_a_parapet_off_its_wall_or_a_missing_corner_merlon_is_refused_on_every_top_edge(self):
        for key, run in (("keep", "keep-00|keep-tw"), ("curtain", "curtain-wall|curtain-tw")):
            doc = plan.build(town.fixtures()[key], 90)
            parapet = next(p for p in doc["placements"] if p["key"] == f"battlement/{run}/parapet")
            parapet["size"][1] -= 0.45
            parapet["local"]["origin"][1] += 0.225
            corner = next(p for p in doc["placements"] if p["key"].startswith("battlement/vertex/"))
            doc["placements"].remove(corner)
            found = " ".join(checks.battlement_faults(doc))
            self.assertIn(f"{run}: the parapet starts at", found)
            self.assertIn(f"{corner['key'].removeprefix('battlement/')}: an outer corner without its merlon", found)

    def test_every_walk_piece_is_needed_and_none_is_a_sliver(self):
        for key in self.KEYS:
            doc = plan.build(town.fixtures()[key], 90)
            walks = [p for p in doc["placements"] if p["part"] == "roof_walk"]
            self.assertTrue(walks)
            for p in walks:
                self.assertGreater(min(p["size"]), checks.GRID, p["key"])
                cut = dict(doc, placements=[q for q in doc["placements"] if q["key"] != p["key"]])
                self.assertTrue(checks.battlement_faults(cut), p["key"])

    def test_towers_that_cannot_stand_are_refused(self):
        f = town.fixtures()["keep"]
        cases = {"tower_not_a_top_room": replace(f, towers=("under-00",)),
                 "round_tower_off_a_corner": replace(f, round_towers=((P.q(32), P.q(16)),)),
                 "towers_without_battlements": replace(f, roof="x", rooms=tuple(replace(r, levels=1) for r in f.rooms))}
        for code, fixture in cases.items():
            self.assertIn(code, {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}, code)

    def test_the_models_stand_on_named_sockets(self):
        doc = plan.build(town.fixtures()["keep"], 0)
        purposes = {s["purpose"] for s in doc["sockets"]}
        self.assertTrue({"tower cap (model)", "round corner tower (model)", "portcullis (model)",
                         "machicolation over the gate (model)"} <= purposes)
        caps = {s["key"] for s in doc["sockets"] if s["purpose"] == "tower cap (model)"}
        self.assertEqual(caps, {f"tower/{k}/cap" for k in town.fixtures()["keep"].towers})

    def test_the_undercroft_columns_hold_the_floor_above(self):
        doc = plan.build(town.fixtures()["keep"], 0)
        under = [p for p in doc["placements"] if p["storey"] == -1 and p["part"] in P.COLUMNS.values()
                 and p["key"] == f"post/{p['source']['vertex']}"]
        self.assertTrue(under)
        self.assertEqual(checks.column_faults(doc), [])


class Irregular(unittest.TestCase):
    def setUp(self):
        self.houses = [h for h in town.build_town().houses if h.fixture is not None]

    def test_every_house_passes_its_checks_at_every_amount_and_seed(self):
        for h in self.houses:
            base = town.plain(h.key)
            for seed, amount in ((1, 0.5), (2, 1.0), (3, 1.0)):
                f = vary.vary(base, vary.Variation(seed=seed, amount=amount))
                self.assertEqual(checks.run_all(f, headings=(0, 90)), {}, (h.key, seed, amount))

    def test_no_amount_keeps_the_kits_look_and_seeds_differ(self):
        base = town.plain("h6")
        kit, _ = plan.roof_look(base)
        self.assertEqual(vary.vary(base, vary.Variation()), replace(base, look=plan.Look(kit.pitch, kit.eave, 0.0, kit.covering.key)))
        looks = {vary.vary(base, vary.Variation(seed=s, amount=1.0)).look for s in range(4)}
        self.assertGreater(len(looks), 1)
        self.assertEqual(vary.vary(base, vary.Variation(seed=5, amount=1.0)), vary.vary(base, vary.Variation(seed=5, amount=1.0)))

    def test_a_look_and_shifts_asked_for_are_given_exactly(self):
        base = town.plain("h6")
        window = next(o for o in base.openings if o.kind == "window")
        asked = vary.Variation(pitch=49.0, eave=P.q("0.7"), tint=0.1, shifts=((window.source, P.q("0.5")),))
        f = vary.vary(base, asked)
        self.assertEqual(f.look, plan.Look(49.0, P.q("0.7"), 0.1, "shingle"))
        moved = next(o for o in f.openings if o.source == window.source)
        self.assertEqual(moved.at, window.at + P.q("0.5"))
        self.assertEqual(checks.run_all(f, headings=(0,)), {})

    def test_openings_in_one_column_stay_in_one_column(self):
        for h in self.houses:
            base = town.plain(h.key)
            for seed, amount in ((0, 1.0), (1, 0.5), (2, 1.0), (3, 1.0), (4, 1.0)):
                f = vary.vary(base, vary.Variation(seed=seed, amount=amount))
                lines = {o.source: vary.front_line(f, o) for o in f.openings}
                for members in vary.columns(base):
                    self.assertEqual(len({lines[o.source] for o in members}), 1, (h.key, seed, [o.source for o in members]))

    def test_a_shift_asked_for_one_opening_moves_its_column(self):
        base = town.plain("fornost")
        column = max(vary.columns(base), key=len)
        self.assertGreater(len(column), 1)
        f = vary.vary(base, vary.Variation(shifts=((column[-1].source, P.q("-0.25")),)))
        moved = {o.source: o.at for o in f.openings}
        self.assertEqual({moved[o.source] - o.at for o in column}, {P.q("-0.25")})

    def test_a_shift_that_cannot_build_is_refused(self):
        base = town.plain("h6")
        window = next(o for o in base.openings if o.kind == "window")
        for asked in (vary.Variation(shifts=((window.source, P.q(40)),)), vary.Variation(shifts=(("no-such-window", P.q(1)),)),
                      vary.Variation(chimney=P.q(1))):
            with self.assertRaises(ValueError):
                vary.vary(base if asked.chimney is None else replace(base, chimney=None), asked)



class Jetties(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.by_key = {h.key: h for h in cls.town.houses}
        cls.mages = replace(cls.by_key["mages"].plain, jetty=("small",))

    def codes(self, fixture):
        return {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}

    def test_some_house_steps_out_and_every_step_keeps_to_its_free_sides(self):
        stepped = [h for h in self.town.houses if h.fixture and any(w != "none" for w in h.fixture.jetty)]
        self.assertTrue(stepped)
        for h in stepped:
            f = h.fixture
            sides = {side for side, _ in f.reach}
            self.assertFalse(sides & set(f.abut), h.key)
            doc = plan.build(f, 0)
            past = checks.reach_past(doc)
            for side, allow in f.reach:
                self.assertLessEqual(past[side], float(allow) + plan.TOUCH, (h.key, side))
            flat = checks.reach_past(plan.build(replace(f, jetty=(), gable_jetty=""), 0))
            for side in set(plan.SIDES) - sides:
                self.assertLessEqual(past[side], flat[side] + plan.TOUCH if side not in f.abut else plan.TOUCH, (h.key, side))
            self.assertEqual(checks.jetty_faults(doc), [], h.key)

    def test_a_jettied_storey_stands_out_by_the_family_size_on_its_reach_sides_only(self):
        f = self.mages
        size = P.jetty_size(P.MEASURES[f.family], "small")
        plot = {r.key: r for r in f.rooms}
        for r in plan.jettied(f):
            p = plot[r.key]
            grow = size if r.storey else 0
            self.assertEqual((p.z0 - r.z0, r.z1 - p.z1), (grow if p.z0 == 0 else 0, grow if p.z1 == f.size[1] else 0), r.key)
            self.assertEqual((r.x0, r.x1), (p.x0, p.x1), r.key)

    def test_a_jetty_builds_and_passes_every_check(self):
        self.assertEqual(checks.run_all(self.mages, headings=(0, 90)), {})

    def test_wrong_jetty_words_are_refused(self):
        f = self.mages
        self.assertIn("jetty_unknown", self.codes(replace(f, jetty=("huge",))))
        self.assertIn("jetty_storeys", self.codes(replace(f, jetty=("small", "small"))))
        self.assertIn("jetty_without_reach", self.codes(replace(f, reach=())))
        self.assertIn("reach_side", self.codes(replace(f, reach=f.reach + (("east", P.q(1)),))))
        self.assertIn("jetty_family", self.codes(replace(f, family="dwarven")))

    def test_a_jetty_past_the_street_allowance_is_refused(self):
        tight = replace(self.mages, reach=tuple((side, P.q("0.25")) for side, _ in self.mages.reach))
        self.assertIn("past_reach", self.codes(tight))
        with self.assertRaises(ValueError):
            vary.vary(tight, vary.Variation(amount=1.0))

    def test_the_rooms_words_fix_the_jetty_and_the_draw_respects_the_allowance(self):
        self.assertEqual(vary.vary(self.mages, vary.Variation(seed=3, amount=1.0)).jetty, ("small",))
        base = self.by_key["mages"].plain
        for seed in range(6):
            f = vary.vary(base, vary.Variation(seed=seed, amount=1.0))
            past = checks.reach_past(plan.build(f, 0))
            for side, allow in f.reach:
                self.assertLessEqual(past[side], float(allow) + plan.TOUCH, (seed, side))
        self.assertEqual(vary.vary(base, vary.Variation()).jetty, ())

    def test_a_jetty_piece_over_a_door_swing_is_refused(self):
        doc = plan.build(self.mages, 0)
        bracket = next(p for p in doc["placements"] if p["part"] == "jetty_bracket")
        swing = next(p for p in doc["placements"] if p["source"].get("rule") == "door swing")
        doc["placements"].append(dict(bracket, key="moved/bracket", origin=[swing["origin"][0], bracket["origin"][1], swing["origin"][2]]))
        self.assertTrue(any("reaches over" in f for f in checks.jetty_faults(doc)))

    def test_a_jetty_without_joists_or_brackets_is_refused(self):
        doc = plan.build(self.mages, 0)
        bare = dict(doc, placements=[p for p in doc["placements"] if p["part"] != "jetty_bracket"])
        self.assertTrue(any("no bracket" in f for f in checks.jetty_faults(bare)))
        thin = dict(doc, placements=[p for p in doc["placements"] if not (p["part"] == "joist_end" and p["key"].endswith(tuple(f"joist{i}" for i in range(2, 12))))])
        self.assertTrue(any("without a joist" in f for f in checks.jetty_faults(thin)))
        none = dict(doc, placements=[p for p in doc["placements"] if p["part"] != "joist_end"])
        self.assertTrue(any("no joists" in f for f in checks.jetty_faults(none)))

    def test_a_jetty_into_a_tighter_street_is_refused(self):
        h = self.by_key["mages"]
        tight = replace(self.town, houses=tuple(replace(x, fixture=self.mages, allow=P.q(0)) if x.key == "mages" else x
                                                for x in self.town.houses))
        self.assertTrue(any(r.startswith("mages") for r in town.town_faults(tight)["streets"]), h.key)


class JettiedGables(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.gabled = replace(next(h.fixture for h in cls.town.houses if h.fixture and h.fixture.gable_jetty), gable_jetty="small")
        cls.doc = plan.build(cls.gabled, 0)

    def codes(self, fixture):
        return {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}

    def changed(self, change):
        doc = json.loads(json.dumps(self.doc))
        change(doc)
        return checks.gable_step_faults(doc)

    def test_a_jettied_gable_steps_out_by_the_family_size_on_its_reach_sides_and_passes_every_check(self):
        self.assertEqual(checks.run_all(self.gabled, headings=(0, 90)), {})
        steps = self.doc["roof"]["steps"]
        self.assertTrue(steps)
        size = float(P.jetty_size(P.MEASURES[self.gabled.family], "small"))
        for st in steps:
            self.assertIn(st["side"], dict(self.gabled.reach), st["key"])
            self.assertEqual(st["depth"], size, st["key"])
        joisted = {p["source"]["room"] for p in self.doc["placements"] if p["part"] == "joist_end"}
        self.assertLessEqual({st["key"] for st in steps}, joisted)
        self.assertEqual(checks.jetty_faults(self.doc), [])

    def test_a_gable_that_does_not_step_out_with_its_word_is_refused(self):
        key = self.doc["roof"]["steps"][0]["key"]

        def back(doc):
            p = next(p for p in doc["placements"] if p["key"] == key)
            st = doc["roof"]["steps"][0]
            axis = 0 if st["side"] in ("west", "east") else 2
            p["local"]["origin"][axis] -= {"north": -1, "west": -1, "south": 1, "east": 1}[st["side"]] * st["depth"]
        self.assertTrue(any("face stands" in f for f in self.changed(back)))

    def test_a_verge_that_does_not_follow_the_gable_step_is_refused(self):
        st = self.doc["roof"]["steps"][0]

        def short(doc):
            axis = {"west": 0, "east": 1, "north": 2, "south": 3}[st["side"]]
            for f in doc["roof"]["fields"]:
                if f["range"] == st["range"]:
                    f["plan"][axis] -= {"north": -1, "west": -1, "south": 1, "east": 1}[st["side"]] * st["depth"]
        self.assertTrue(any("verge reaches" in f for f in self.changed(short)))

    def test_a_gable_step_off_the_reach_sides_or_without_joists_is_refused(self):
        side = self.doc["roof"]["steps"][0]["side"]
        self.assertTrue(any("no reach side" in f for f in self.changed(lambda doc: doc["jetty"]["reach"].pop(side))))
        self.assertTrue(any("lists no such step" in f for f in self.changed(lambda doc: doc["roof"]["steps"].clear())))
        self.assertTrue(any("no joists" in f for f in checks.jetty_faults(
            dict(self.doc, placements=[p for p in self.doc["placements"] if p["source"].get("room") not in
                                       {st["key"] for st in self.doc["roof"]["steps"]}]))))

    def test_a_gable_step_with_an_open_underside_is_refused(self):
        self.assertTrue(any(p["part"] == "soffit" for p in self.doc["placements"]))
        self.assertTrue(any("no soffit closes it" in f for f in self.changed(
            lambda doc: doc.update(placements=[p for p in doc["placements"] if p["part"] != "soffit"]))))

        def shrink(doc):
            for p in doc["placements"]:
                if p["part"] == "soffit":
                    p["size"] = [v / 2 for v in p["size"]]
        self.assertTrue(any("no soffit closes it" in f for f in self.changed(shrink)))

        def drop(doc):
            for p in doc["placements"]:
                if p["part"] == "soffit":
                    p["local"]["origin"][1] -= 0.5
        self.assertTrue(any("no soffit closes it" in f for f in self.changed(drop)))

    def test_wrong_gable_jetty_words_are_refused(self):
        self.assertIn("gable_jetty_unknown", self.codes(replace(self.gabled, gable_jetty="huge")))
        self.assertIn("gable_jetty_without_jetty", self.codes(replace(self.gabled, jetty=("none",))))
        self.assertIn("gable_jetty_no_end", self.codes(replace(self.gabled, ridge="along")))

    def test_the_rooms_word_fixes_the_gable_jetty_and_the_draw_only_steps_a_jettied_house(self):
        self.assertEqual(vary.vary(self.gabled, vary.Variation(seed=3, amount=1.0)).gable_jetty, "small")
        with self.assertRaises(ValueError):
            vary.vary(replace(self.gabled, ridge="along"), vary.Variation(amount=1.0))
        plain = replace(self.gabled, gable_jetty="")
        drawn = {vary.vary(plain, vary.Variation(seed=seed, amount=1.0)).gable_jetty for seed in range(8)}
        self.assertLessEqual(drawn, set(P.JETTY_WORDS[1:]) | {""})
        self.assertTrue(drawn - {""})
        self.assertEqual(vary.vary(plain, vary.Variation()).gable_jetty, "")
        flat = replace(plain, jetty=("none",) * len(plain.jetty))
        self.assertEqual({vary.vary(flat, vary.Variation(seed=seed, amount=1.0)).gable_jetty for seed in range(4)}, {""})


class RoofFormsAndFoundations(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.fixtures = town.fixtures()

    def codes(self, fixture):
        return {d["code"] for d in plan.build(fixture, 0)["diagnostics"]}

    def moved(self, doc, part, change):
        doc = json.loads(json.dumps(doc))
        doc["placements"] = [change(p) if p["part"] == part else p for p in doc["placements"]]
        doc["placements"] = [p for p in doc["placements"] if p is not None]
        return doc

    def test_the_lab_town_builds_every_form_the_study_asks_for_and_each_passes(self):
        built = {(plan.roof_look(h.fixture)[0].form, h.fixture.look.covering): h.fixture for h in self.town.houses
                 if h.fixture is not None}
        self.assertLessEqual({("flat", "slab"), ("mono", "shingle"), ("low", "slate"), ("gable", "thatch")}, set(built))
        for f in built.values():
            self.assertEqual(checks.run_all(f), {}, f.key)

    def test_a_covering_that_cannot_lie_at_its_form_is_refused(self):
        base = town.plain("mages")
        for form in ("low", "mono", "flat"):
            asked = replace(base, roof_form=form, roof_high="south" if form == "mono" else "")
            self.assertIn("covering_cannot_lie_at_this_form", self.codes(asked), form)
        self.assertIn("covering_cannot_lie_at_this_form", self.codes(replace(base, look=plan.Look(covering="slab"))))

    def test_a_pitch_or_eave_outside_the_covering_is_refused(self):
        base = town.plain("mages")
        self.assertIn("pitch_outside_covering", self.codes(replace(base, look=plan.Look(pitch=46.0, covering="thatch"))))
        self.assertIn("eave_outside_covering", self.codes(replace(base, look=plan.Look(eave=P.q("1.2"), covering="thatch"))))
        with self.assertRaises(ValueError):
            plan.build(replace(base, look=plan.Look(covering="tile")))

    def test_a_one_sided_roof_names_its_high_side_and_only_it_does(self):
        base = town.plain("harry")
        self.assertIn("mono_without_its_high_side", self.codes(replace(base, roof_high="")))
        self.assertIn("mono_without_its_high_side", self.codes(replace(base, roof_high="east")))
        self.assertIn("mono_without_its_high_side", self.codes(replace(town.plain("mages"), roof_high="south")))

    def test_the_high_wall_meets_the_roof_and_nothing_pokes_through_at_every_heading(self):
        for h in (0, 90, 180, 270):
            doc = plan.build(self.fixtures["harry"], h)
            self.assertEqual(checks.roof_form_faults(doc), [], h)
            field = doc["roof"]["fields"][0]
            depth = float(P.WALL_DEPTH)
            for p in doc["placements"]:
                if p["part"] == "mono_wall" and p["shape"] == "box":
                    self.assertAlmostEqual(checks._extent(p)[1][1], field["ridge_y"] - depth * field["tan"], places=3)
        doc = plan.build(self.fixtures["harry"], 0)
        self.assertTrue(checks.roof_form_faults(self.moved(doc, "mono_wall", lambda p: None)))
        self.assertTrue(checks.roof_form_faults(self.moved(doc, "mono_wall", lambda p: dict(p, size=[p["size"][0], 0.1, p["size"][2]]))))
        far = float(self.fixtures["harry"].size[1])
        self.assertTrue(checks.roof_form_faults(self.moved(doc, "mono_wall", lambda p: dict(
            p, local=dict(p["local"], origin=[p["local"]["origin"][0], p["local"]["origin"][1], far - p["local"]["origin"][2]])))))

    def test_every_one_sided_wedge_and_gable_peaks_over_its_high_edge(self):
        for key in ("harry",):
            doc = plan.build(self.fixtures[key], 0)
            self.assertEqual(checks.roof_form_faults(doc), [])
            flipped = self.moved(doc, "mono_wall", lambda p: dict(p, apex=1.0 - p["apex"]) if p["shape"] == "prism" else p)
            self.assertTrue(checks.roof_form_faults(flipped), "mono_wall")
            turned = self.moved(doc, "gable", lambda p: dict(p, points=[[-q[0], q[1], -q[2]] for q in p["points"]]))
            self.assertTrue(checks.roof_form_faults(turned), "gable")
        lean = plan.build(plan.fixtures()["leanto"], 0)
        self.assertEqual(checks.roof_form_faults(lean), [])

    def test_a_roof_takes_its_coverings_own_pitch_and_eave_where_the_form_allows(self):
        for covering in ("shingle", "thatch", "slate"):
            roofing, _ = plan.roof_look(replace(town.plain("h6"), look=plan.Look(covering=covering)))
            self.assertEqual(roofing.pitch, P.COVERINGS[covering].pitch_default)
            self.assertEqual(roofing.eave, P.COVERINGS[covering].eave_default)
        low, _ = plan.roof_look(replace(town.plain("h6"), roof_form="low", look=plan.Look(covering="slate")))
        self.assertEqual(low.pitch, P.FORM_PITCH["low"])

    def test_a_gable_listed_but_not_drawn_is_reported(self):
        doc = plan.build(self.fixtures["mages"], 0)
        gable = doc["roof"]["gables"][0]["key"]
        doc["placements"] = [p for p in doc["placements"] if p["key"] != gable]
        self.assertTrue(any("not drawn" in f for f in checks.roof_faults(doc)))

    def test_a_flat_roof_has_a_level_parapet_on_every_open_edge_and_no_eave(self):
        for h in (0, 90, 180, 270):
            self.assertEqual(checks.roof_form_faults(plan.build(self.fixtures["fornost"], h)), [], h)
        doc = plan.build(self.fixtures["fornost"], 0)
        self.assertEqual(doc["roof"]["gables"], [])
        low = self.moved(doc, "roof_parapet", lambda p: dict(p, local=dict(p["local"], origin=[
            p["local"]["origin"][0], p["local"]["origin"][1] - 1.0, p["local"]["origin"][2]])))
        self.assertTrue(checks.roof_form_faults(low))
        first = next(p["key"] for p in doc["placements"] if p["part"] == "roof_parapet")
        self.assertTrue(checks.roof_form_faults(self.moved(doc, "roof_parapet", lambda p: None if p["key"] == first else p)))

    def test_a_flat_roof_with_a_partly_open_edge_keeps_its_parapet_there(self):
        pony = replace(plan.fixtures()["pony"], roof_form="flat", look=plan.Look(covering="slab"))
        self.assertEqual(checks.run_all(pony), {})

    def test_a_flat_roof_beside_a_taller_block_builds_without_a_lean_to_rule(self):
        rooms = (room("low", 0, 0, 16, 16), room("tall", 16, 0, 32, 16), room("tall-up", 16, 0, 32, 16, 1, decorative=True))
        fixture = plan.Fixture("flat-beside-tall", "a flat roof beside a taller block", rooms=rooms,
                               shared=(Shared("low", "tall", "door", P.q(8), source="way:low-tall"),),
                               openings=(Opening("low", "south", P.q(8), "door", P.q(4), "way:street"),),
                               size=(P.q(32), P.q(16)), roof="z", roof_form="flat", look=plan.Look(covering="slab"),
                               pivot=(P.q(16), P.q(16)))
        self.assertEqual(checks.run_all(fixture), {})

    def test_a_low_roof_can_be_walked_and_a_thatched_one_cannot(self):
        low = plan.build(self.fixtures["tharbad"], 0)["roof"]["fields"]
        steep = plan.build(self.fixtures["mages"], 0)["roof"]["fields"]
        self.assertTrue(low and all(f["walkable"] for f in low))
        self.assertFalse(any(f["walkable"] for f in steep))

    def test_a_roof_draws_its_coverings_thickness_and_colour(self):
        for key in ("mages", "tharbad", "harry", "fornost"):
            doc = plan.build(self.fixtures[key], 0)
            covering = P.COVERINGS[doc["roof"]["covering"]]
            self.assertEqual(doc["inputs"]["stand_ins"]["roof"]["thick"], float(covering.thick))
            planes = [p for p in doc["placements"] if p["part"] == "roof_plane"]
            self.assertTrue(planes)
            for p in planes:
                self.assertEqual(p["material"], covering.material)
                x, z = (sum(q[i] for q in p["points"]) / len(p["points"]) for i in (0, 2))
                lo, hi = H.section(p["points"], p["faces"], x, z)
                self.assertAlmostEqual((hi - lo) * math.cos(math.radians(p["source"]["pitch_deg"])), float(covering.thick), 3, p["key"])

    def test_irregular_houses_keep_their_covering_and_its_pitch_and_eave(self):
        for h in self.town.houses:
            if h.fixture is None or not h.fixture.roof or h.fixture.roof == plan.BATTLEMENTS:
                continue
            for seed in range(3):
                f = vary.vary(h.plain, vary.Variation(seed=seed, amount=1.0))
                roofing, wrong = plan.roof_look(f)
                self.assertEqual(f.look.covering, h.plain.look.covering)
                self.assertEqual(wrong, [], (h.key, seed))

    def test_all_stone_reaches_the_top_and_its_gables_and_high_walls_are_stone(self):
        for h in self.town.houses:
            if h.base != "all":
                continue
            doc = plan.build(h.fixture, 0)
            self.assertEqual(checks.stone_faults(doc), [])
            roofing = [p for p in doc["placements"] if p["part"] in ("gable", "mono_wall", "roof_parapet")]
            self.assertTrue(all(p["material"] == "stone" for p in roofing), h.key)

    def test_a_slope_that_would_bare_more_than_a_storey_of_footing_is_refused(self):
        steep = replace(town.plain("h13"), slope=P.q("0.4"))
        self.assertIn("footing_deeper_than_a_storey", self.codes(steep))
        self.assertNotIn("footing_deeper_than_a_storey", self.codes(town.plain("h13")))

    def test_footings_stand_on_the_ground_at_every_heading(self):
        for h in (0, 90, 180, 270):
            self.assertEqual(checks.footing_faults(plan.build(town.plain("h14"), h)), [], h)
        doc = plan.build(town.plain("h14"), 90)
        lifted = self.moved(doc, "footing", lambda p: dict(p, local=dict(p["local"], origin=[
            p["local"]["origin"][0], p["local"]["origin"][1] + 1.0, p["local"]["origin"][2]])))
        self.assertTrue(checks.footing_faults(lifted))

    def test_a_house_reaching_into_a_five_foot_street_is_refused(self):
        narrow = next(s for s in self.town.streets if s.z1 - s.z0 == P.LEVEL / 2)
        beside = next(h for h in self.town.houses if h.street == narrow.key and h.at[1] == narrow.z1)
        houses = tuple(replace(h, at=(h.at[0], h.at[1] - P.q("1.5"))) if h is beside else h for h in self.town.houses)
        found = town.town_faults(replace(self.town, houses=houses))
        self.assertTrue(any(beside.key in f and narrow.key in f for f in found.get("streets", [])), found)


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
            for seed in range(4):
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
            for seed in range(3):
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
                    for columns, door in town.front_layouts(width, base, real, family)[::17]:
                        windows = town.WindowSet(columns, door, (tuple(range(len(columns))),) * 2)
                        fixture = town._plot("share", width, 2, real, "north", town.PLOT_LOOKS[0], family, windows)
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
            doc = plan.build(town._plot("least", width, 1, True, "north", town.PLOT_LOOKS[0], family, windows), 0)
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


class RoofEnds(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cottage = plan.fixtures()["cottage"]

    def build(self, **change):
        return plan.build(replace(self.cottage, **change), 0)

    def drawn(self, fixture, seeds=range(16)):
        return [vary.vary(fixture, vary.Variation(seed=seed, amount=1.0)) for seed in seeds]

    def test_the_variation_draws_ends_and_mono_per_house_and_each_draw_builds(self):
        drawn = self.drawn(self.cottage)
        self.assertIn("mono", {f.roof_form for f in drawn})
        self.assertLessEqual({"hip", "half"}, {f.roof_ends for f in drawn})
        for f in drawn:
            self.assertEqual(plan.build(f, 0)["diagnostics"], [], (f.roof_form, f.roof_ends))
            self.assertEqual(f.roof_form == "mono", bool(f.roof_high))
        self.assertEqual(vary.vary(self.cottage, vary.Variation(seed=3)).roof_ends, "")
        self.assertEqual(vary.vary(self.cottage, vary.Variation(seed=3)).roof_form, "gable")

    def test_the_rooms_roof_words_win_over_the_draw(self):
        for word in P.ROOF_ENDS:
            self.assertEqual({f.roof_ends for f in self.drawn(replace(self.cottage, roof_ends=word), range(6))}, {word})
        low = replace(self.cottage, roof_form="low", look=plan.Look(covering="slate"))
        self.assertEqual({f.roof_form for f in self.drawn(low)}, {"low"})
        with self.assertRaises(ValueError):
            vary.vary(replace(self.cottage, roof_ends="hipp"), vary.Variation(amount=1.0))

    def test_thatch_is_never_drawn_mono(self):
        thatched = replace(self.cottage, look=plan.Look(covering="thatch"))
        drawn = self.drawn(thatched)
        self.assertEqual({f.roof_form for f in drawn}, {"gable"})
        self.assertEqual({f.look.covering for f in drawn}, {"thatch"})
        self.assertTrue({f.roof_ends for f in drawn} - {""})

    def test_an_unknown_roof_end_word_is_refused(self):
        self.assertIn("roof_ends_word_unknown", {d["code"] for d in self.build(roof_ends="hipp")["diagnostics"]})

    def test_each_end_word_draws_its_ends_and_passes_every_roof_check(self):
        for word in ("hip", "half"):
            for h in (0, 90, 180, 270):
                doc = plan.build(replace(self.cottage, roof_ends=word), h)
                self.assertEqual(doc["diagnostics"], [], (word, h))
                self.assertEqual({e for r in doc["roof"]["ranges"] for e in r["cover_ends"]}, {word}, (word, h))
                self.assertEqual(checks.roof_faults(doc), [], (word, h))
                gables = [p for p in doc["placements"] if p["part"] == "gable"]
                self.assertEqual(bool(gables), word == "half", (word, h))

    def test_a_hip_never_stands_on_a_flush_side(self):
        seen = 0
        w, d = self.cottage.size
        for side in ("east", "west", "north", "south"):
            doc = self.build(touch=((side, P.q(0), d if side in ("east", "west") else w),), roof_ends="hip")
            frame = Frame(doc["roof"]["axis"])
            self.assertEqual(checks.roof_faults(doc), [], side)
            for r in doc["roof"]["ranges"]:
                for idx in (0, 1):
                    if frame.name(("u", idx)) == side:
                        self.assertEqual(r["cover_ends"][idx], "gable", side)
                        seen += 1
        self.assertTrue(seen)

    def test_the_end_checks_refuse_a_wrong_end(self):
        doc = self.build(roof_ends="hip")
        self.assertEqual(checks.roof_end_faults(doc), [])

        def changed(edit):
            d = json.loads(json.dumps(doc))
            edit(d)
            return d

        def unhip(d):
            d["roof"]["ranges"][0]["cover_ends"] = ["gable", "gable"]

        def flush(d):
            frame = Frame(d["roof"]["axis"])
            d["roof_ends"]["abut"] = [frame.name(("u", 0))]

        def no_field(d):
            d["roof"]["fields"] = [f for f in d["roof"]["fields"] if f["axis"] == d["roof"]["axis"]]

        def gable(d):
            r = d["roof"]["ranges"][0]
            d["roof"]["gables"].append({"key": "roof/r0/gable-lo", "range": r["key"], "at": r["u"][0]})

        def half(d):
            d["roof"]["ranges"][0]["cover_ends"] = ["half", "hip"]

        for edit in (unhip, flush, no_field, gable, half):
            self.assertTrue(checks.roof_end_faults(changed(edit)), edit.__name__)

    def test_a_missing_or_lifted_hip_plate_is_refused(self):
        doc = self.build(roof_ends="hip")
        hips = [p for p in doc["placements"] if p["key"].rsplit("/", 1)[-1].startswith("hip-")]
        self.assertTrue(hips)
        for key in (p["key"] for p in hips):
            d = json.loads(json.dumps(doc))
            d["placements"] = [p for p in d["placements"] if p["key"] != key]
            self.assertTrue(checks.roof_faults(d), key)
            d = json.loads(json.dumps(doc))
            for p in d["placements"]:
                if p["key"] == key:
                    p["local"]["origin"][1] += 0.3
            self.assertTrue(checks.roof_faults(d), key)


if __name__ == "__main__":
    unittest.main()



class RidgeWords(unittest.TestCase):
    def test_every_house_with_ridge_words_turns_its_gable_ends_by_them(self):
        for key, f in town.fixtures().items():
            if not f.ridge:
                continue
            doc = plan.build(f, 0)
            ends = doc["roof"]["axis"] == ("z" if f.street in ("north", "south") else "x")
            self.assertEqual(ends, f.ridge == "across", key)
            self.assertEqual(checks.ridge_faults(doc), [], key)

    def test_a_roof_turned_against_its_words_is_a_fault(self):
        for key, f in town.fixtures().items():
            if not f.ridge:
                continue
            doc = plan.build(f, 0)
            doc["roof"]["axis"] = "x" if doc["roof"]["axis"] == "z" else "z"
            self.assertTrue(checks.ridge_faults(doc), key)

    def test_an_unknown_ridge_word_does_not_build(self):
        f = replace(town.fixtures()["h6"], ridge="diagonal")
        self.assertIn("ridge_word_unknown", [d["code"] for d in plan.build(f, 0)["diagnostics"]])

    def test_a_named_ridge_turns_the_roof_and_a_drawn_one_is_kept_by_the_words(self):
        base = replace(town.fixtures()["h3"], ridge="")
        for word in plan.RIDGE_WORDS:
            f = vary.vary(base, vary.Variation(seed=1, ridge=word))
            self.assertEqual(f.ridge, word)
            self.assertEqual(checks.ridge_faults(plan.build(f, 0)), [])
        for seed in range(4):
            self.assertEqual(vary.vary(town.fixtures()["harry"], vary.Variation(seed=seed, amount=1.0)).ridge, "along")

    def test_a_house_without_a_street_keeps_its_roof(self):
        f = town.fixtures()["khuzur"]
        self.assertEqual(plan.ridge_axis(replace(f, ridge="across")), f.roof)


class VaryOffers(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixtures = town.fixtures()
        cls.plains = [h.plain for h in town.build_town().houses if h.plain is not None and vary.roofed(h.plain)]

    def test_a_word_is_offered_exactly_when_the_roof_rules_let_it_build(self):
        for f in self.plains:
            if not f.roof_ends and f.roof_form in ("gable", "low"):
                for word in P.ROOF_ENDS[1:]:
                    fits = not plan.roof_fit(replace(f, roof_ends=word))
                    self.assertEqual(word in vary.end_offers(f), fits, (f.key, word))
                    if fits:
                        self.assertEqual(plan.build(replace(f, roof_ends=word), 0)["diagnostics"], [], (f.key, word))

    def test_every_draw_is_one_of_the_offers_and_builds_at_once(self):
        for f in self.plains:
            for seed in range(3):
                drawn = vary.vary(f, vary.Variation(seed=seed, amount=1.0))
                if not f.roof_ends and drawn.roof_ends:
                    self.assertIn(drawn.roof_ends, vary.end_offers(replace(drawn, roof_ends="")), (f.key, seed))
                self.assertEqual(plan.build(drawn, 0)["diagnostics"], [], (f.key, seed))

    def test_without_the_roof_rules_the_build_guard_refuses_the_draw(self):
        house = self.fixtures["h15"]
        self.assertEqual(vary.end_offers(house), [])
        real = plan.roof_fit
        with unittest.mock.patch.object(plan, "roof_fit", lambda f: [c for c in real(f) if c != "roof_ends_no_end"]):
            refused = []
            for seed in range(8):
                vary.vary.cache_clear()
                try:
                    vary.vary(house, vary.Variation(seed=seed, amount=1.0))
                except ValueError as e:
                    refused.append(str(e))
        vary.vary.cache_clear()
        self.assertTrue(any("roof_ends_no_end" in e for e in refused), refused)

    def test_without_the_reach_rule_a_jetty_past_the_allowance_reaches_the_guard(self):
        mages = town.fixtures()["mages"]
        tight = replace(mages, jetty=(), reach=tuple((side, P.q("0.25")) for side, _ in mages.reach))
        self.assertEqual(vary.jetty_offers(tight, ()), ["none"])
        real = plan.roof_fit
        with unittest.mock.patch.object(plan, "roof_fit", lambda f: [c for c in real(f) if c != "past_reach"]):
            vary.vary.cache_clear()
            with self.assertRaisesRegex(ValueError, "past_reach"):
                for seed in range(8):
                    vary.vary(tight, vary.Variation(seed=seed, amount=1.0))
        vary.vary.cache_clear()

    def test_without_the_wall_rules_a_column_shift_reaches_the_guard(self):
        with unittest.mock.patch.object(plan, "wall_wrong", lambda f: []):
            vary.vary.cache_clear()
            with self.assertRaisesRegex(ValueError, "does not build"):
                for f in self.plains:
                    for seed in range(4):
                        vary.vary(f, vary.Variation(seed=seed, amount=1.0))
        vary.vary.cache_clear()

    def test_a_gable_step_leaves_its_joists_off_the_doors_below(self):
        for f in self.plains:
            for seed in range(3):
                drawn = vary.vary(f, vary.Variation(seed=seed, amount=1.0))
                if not drawn.gable_jetty:
                    continue
                doc = plan.build(drawn, 0)
                self.assertEqual(checks.jetty_faults(doc), [], (f.key, seed))


class StreetAllowance(unittest.TestCase):
    def test_every_front_may_reach_half_its_street_in_whole_steps(self):
        t = town.build_town()
        streets = {s.key: s for s in t.streets}
        for h in t.houses:
            if h.street not in streets:
                continue
            a = town.allowance(h, streets[h.street])
            self.assertLessEqual(2 * a, town.street_width(streets[h.street]), h.key)
            self.assertEqual(a % town.REACH_STEP, 0, h.key)

    def test_a_wider_street_lets_a_front_reach_further(self):
        t = town.build_town()
        s = min(t.streets, key=town.street_width)
        h = next(h for h in t.houses if h.street == s.key)
        wide = replace(s, z1=s.z1 + 4 * town.REACH_STEP, x1=s.x1 + 4 * town.REACH_STEP)
        self.assertGreater(town.allowance(replace(h, allow=None), wide), town.allowance(replace(h, allow=None), s))


class CellarJetty(unittest.TestCase):
    def test_a_cellar_takes_no_jetty_step(self):
        for key, f in town.fixtures().items():
            if not f.jetty or not any(r.storey < 0 for r in f.rooms):
                continue
            rooms = {r.key: r for r in f.rooms}
            for r in plan.jettied(f):
                if r.storey <= 0:
                    self.assertEqual(r, rooms[r.key], (key, r.key))
