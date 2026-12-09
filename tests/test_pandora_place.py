"""Checks tools/pandora_place.py: its self-test on a made-up area (storeys from Pandora's z, half a storey as an
elevation, rooms nearer than a cell cut half way, a piece Pandora draws away put at its door or left, a room
derived from its neighbour, a split spread by MMapper's offsets), that the same input gives the same layer, and the
shipped layer data/overlays/pandora.json as a file: well formed, every line sourced, no two rectangles overlapping on
a storey. Since 2026-10-21 the layer is applied and done (the user: "we applied the offsets ... I do not want this layer
to freeze the zones in stone"): nothing here holds it to what the tool would write again, and hand edits win over it.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
# reads: world
import collections
import contextlib
import io
import json
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import pandora_place  # noqa: E402

LAYER = os.path.join(ROOT, "data", "world", "readings", "retired", "pandora.json")  # retired (FEAT.109): the record


class PandoraPlace(unittest.TestCase):
    def test_selftest(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            failures = pandora_place.selftest()
        self.assertEqual(failures, [], out.getvalue())
        self.assertIn("selftest: passed", out.getvalue())

    def test_same_area_same_result(self):
        mm, members, pairs = pandora_place.synthetic()
        runs = [pandora_place.Placement(mm, members, pairs, entrance=4) for _ in range(2)]
        self.assertEqual(runs[0].rect, runs[1].rect)
        self.assertEqual(runs[0].point, runs[1].point)
        self.assertEqual(runs[0].how, runs[1].how)

    def test_cut_rooms_tile_their_cells(self):
        """Rooms half a cell apart in a row: together they cover what their cells cover, with no gap and no overlap."""
        mm = {i: {'name': 'Pen %d' % i, 'x': 10 + i, 'y': 5, 'z': 0, 'area': '', 'exs': {}, 'xf': {}} for i in range(4)}
        pairs = {i: {'pd': 100 + i, 'conf': 'high', 'method': 'seed', 'pd_at': [20 + i, 10, 0]} for i in range(4)}
        p = pandora_place.Placement(mm, [0, 1, 2, 3], pairs, o=(0, 0), z_ref=0)
        edges = sorted((p.rect[i][0] - p.rect[i][2] / 2, p.rect[i][0] + p.rect[i][2] / 2) for i in range(4))
        self.assertEqual(edges[0][0], 9.5)
        self.assertEqual(edges[-1][1], 12.0)
        for (_, east), (west, _) in zip(edges, edges[1:]):
            self.assertAlmostEqual(east, west)
        self.assertEqual(p.clashes(), [])
        self.assertEqual([round(p.rect[i][2], 3) for i in range(4)], [0.75, 0.5, 0.5, 0.75])

    def test_storeys(self):
        mm = {1: {'name': 'a', 'x': 0, 'y': 0, 'z': 0, 'area': '', 'exs': {}, 'xf': {}}}
        p = pandora_place.Placement(mm, [1], {1: {'pd': 1, 'conf': 'high', 'method': 'seed', 'pd_at': [0, 0, -26]}}, z_ref=-26)
        self.assertEqual([p.cell((0, 0, z))[2] for z in (-36, -28, -27, -26, -25, -24, -8)], [-5, -1, -1, 0, 0, 1, 9])
        self.assertAlmostEqual(p.cell((0, 0, -25))[3], 2.3)
        self.assertAlmostEqual(p.cell((0, 0, -27))[3], 2.3)       # half a storey up from the storey below, never down
        self.assertEqual(p.cell((0, 0, -26))[3], 0.0)

    def test_shipped_layer(self):
        with open(LAYER, encoding="utf-8") as handle:
            data = json.load(handle)
        self.assertEqual(data["schema"], pandora_place.SCHEMA)
        self.assertEqual(data["pandora"]["generated_by"], "tools/pandora_place.py")
        for name, numbers in data["pandora"]["areas"].items():
            space = numbers["space"]
            # The space's rooms: listed in its entry, or, where the found layer's members are the space's
            # (`place.rooms: "found"`), named in the area's numbers and not in the entry.
            self.assertNotEqual("members" in numbers, "rooms" in data["spaces"][space], name)
            members = numbers.get("members") or data["spaces"][space]["rooms"]
            # The area's rooms, the rooms of the space that are not the area's (`place.also`), and the rooms a space
            # inside it holds (`place.held`, since the slopes over the goblin caves shipped): named, never placed.
            held = numbers.get("held", [])
            self.assertEqual(len(members), numbers["rooms"] + len(numbers.get("also", [])) + len(held), name)
            self.assertTrue(set(numbers.get("also", [])) <= set(members), name)
            self.assertTrue(set(held) <= set(members) and not set(held) & set(data["rooms"]), name)
            members = [key for key in members if key not in held]
            self.assertEqual(numbers["clashes"], [], name)
            # What the area says of the place as a whole (`place.floor`, `place.region`): on the space and on the
            # rooms where it says it, and nowhere where it does not.
            self.assertEqual(data["spaces"][space].get("floor"), numbers.get("floor"), name)
            self.assertIn(numbers.get("floor", pandora_place.FLOORS[0]), pandora_place.FLOORS, name)
            regions = collections.Counter(data["rooms"][key].get("region") for key in members)
            said = numbers.get("region", {})
            self.assertEqual({k: v for k, v in regions.items() if k}, {said["name"]: said["rooms"]} if said else {}, name)
            nested = numbers.get("nested", {})
            if nested:
                self.assertEqual(sorted(data["spaces"][nested["space"]]["rooms"]), sorted(nested["members"]), name)
                self.assertEqual(data["spaces"][nested["space"]]["display"], "portal", name)
                self.assertTrue(set(nested["members"]) <= set(members), name)
            # The exits the game draws as a line: listed for every area; an area that promises none (`place.lines`)
            # has none but those it keeps with a reason.
            self.assertIn("lines", numbers, name)
            if numbers.get("lines_rule") == "none":
                self.assertEqual([row["names"] for row in numbers["lines"] if not row.get("kept")], [], name)
            rects = collections.defaultdict(list)
            for key in members:
                entry = data["rooms"][key]
                line = entry["position"]
                self.assertEqual(line["origin"], "pandora", key)
                # In the area's space, or in the space inside it where the no-lines rules made one (`nested`).
                inside = key in nested.get("members", [])
                self.assertEqual(line["frame"], nested["space"] if inside else space, key)
                self.assertTrue(line["evidence"].startswith("pandora:mume2015:"), key)
                self.assertNotIn("was", line, key)
                w, h = entry.get("size", {}).get("cells", [1.0, 1.0])
                self.assertGreaterEqual(min(w, h), pandora_place.MIN_SIZE, key)
                self.assertLessEqual(max(w, h), pandora_place.MAX_SIZE, key)
                self.assertLessEqual(abs(entry.get("elevation", 0.0)), 9.2, key)
                rects[(line["frame"], line["at"][2])].append((line["at"][0] - w / 2, line["at"][0] + w / 2, line["at"][1] - h / 2, line["at"][1] + h / 2, key))
            for storey, rows in rects.items():
                rows.sort()
                for index, a in enumerate(rows):
                    for b in rows[index + 1:]:
                        if b[0] >= a[1] - 1e-6:
                            break
                        self.assertFalse(min(a[3], b[3]) - max(a[2], b[2]) > 1e-6, "%s: %s and %s overlap on storey %s" % (name, a[4], b[4], storey))

    def test_storey_table(self):
        """`place.storeys`: every z its own storey, the storey of z_ref the ground storey, nothing raised."""
        mm = {i: {'name': 'r%d' % i, 'x': 0, 'y': 0, 'z': 0, 'area': '', 'exs': {}, 'xf': {}} for i in range(4)}
        pairs = {i: {'pd': i, 'conf': 'high', 'method': 'seed', 'pd_at': [0, 0, z]} for i, z in enumerate((-10, -9, -8, -5))}
        table = {'-10': 0, '-9': 1, '-8': 2, '-5': 3}
        p = pandora_place.Placement(mm, [0, 1, 2, 3], pairs, o=(0, 0), z_ref=-9, table=table)
        self.assertEqual([p.point[i][2] for i in range(4)], [-1, 0, 1, 2])
        self.assertEqual([p.elevation[i] for i in range(4)], [0.0] * 4)
        self.assertEqual(p.clashes(), [])
        # By the rule the two lower rooms share storey -1 and one of them is derived from a neighbour.
        q = pandora_place.Placement(mm, [0, 1, 2, 3], pairs, o=(0, 0), z_ref=-8)
        self.assertEqual(sorted(how['by'] for how in q.how.values()), ['interpolated', 'pandora', 'pandora', 'pandora'])
        with self.assertRaises(SystemExit):
            pandora_place.Placement(mm, [0, 1, 2, 3], pairs, o=(0, 0), z_ref=-9, table={'-10': 0, '-9': 1, '-8': 2})
        area = {'ok': True, 'kind': 'local_space'}
        self.assertIn('place.storeys', pandora_place.refusal('t', {'place': {'storeys': {'-10': 1, '-9': 0}}}, area))
        self.assertEqual(pandora_place.refusal('t', {'place': {'storeys': table}}, area), '')

    def test_column(self):
        """`place.columns`: a stair of rooms a storey each, in its base's column, or leaning a cell aside where that is taken."""
        def area(blocked):
            mm = {i: {'name': 'Stair %d' % i, 'x': 0, 'y': i, 'z': 0, 'area': '', 'exs': {}, 'xf': {}} for i in range(5)}
            for i in range(4):
                mm[i]['exs']['u'] = [i + 1]
                mm[i + 1]['exs']['d'] = [i]
            mm[9] = {'name': 'Hall', 'x': 5, 'y': 0, 'z': 0, 'area': '', 'exs': {}, 'xf': {}}
            pairs = {0: {'pd': 100, 'conf': 'high', 'method': 'seed', 'pd_at': [0, 0, 0]},
                     1: {'pd': 101, 'conf': 'medium', 'method': 'vote', 'pd_at': [6, 0, 1]},
                     2: {'pd': 102, 'conf': 'medium', 'method': 'vote', 'pd_at': [6, 0, 2]},
                     4: {'pd': 104, 'conf': 'medium', 'method': 'vote', 'pd_at': [6, 0, 3]},
                     9: {'pd': 109, 'conf': 'high', 'method': 'seed', 'pd_at': [0, 0, 4] if blocked else [20, 0, 4]}}
            return mm, [0, 1, 2, 3, 4, 9], pairs
        columns = [{'from': 0, 'exit': 'u', 'to': 3}]
        mm, members, pairs = area(False)
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, columns=columns)
        self.assertEqual([p.point[i] for i in (1, 2, 3)], [(0.0, 0.0, 1), (0.0, 0.0, 2), (0.0, 0.0, 3)])
        self.assertEqual([p.how[i]['by'] for i in (0, 1, 2, 3)], ['pandora', 'column', 'column', 'column'])
        self.assertEqual(p.columns, [[1, 2, 3]])
        self.assertEqual(p.clashes(), [])
        self.assertEqual(p.leans, [])
        # The Hall stands in the base's column on storey 2: the stair leans once, a cell west at its first step (the
        # longest run without a lean), and no step of it is a line: a way up to the next storey a cell aside.
        mm, members, pairs = area(True)
        q = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, columns=columns)
        self.assertEqual([q.point[i] for i in (1, 2, 3)], [(-1.0, 0.0, 1), (-1.0, 0.0, 2), (-1.0, 0.0, 3)])
        self.assertEqual([(row['room'], row['side'], row['taken_by']) for row in q.leans], [(1, 'w', 9)])
        self.assertIn('Hall standing in its column 1 storeys on', q.how[1]['text'])
        self.assertEqual([row for row in q.jumps() if row[0] in (0, 1, 2, 3) and row[2] in (0, 1, 2, 3)], [])
        self.assertEqual(sorted({row['kind'] for row in q.exits() if row['from'] in (0, 1) and row['to'] in (0, 1)}), ['slanted'])
        self.assertEqual(q.clashes(), [])

    def area_of(self, rows):
        """A made-up area: rows of (id, name, Pandora x, y, z, exits), every room matched at high."""
        mm, pairs = {}, {}
        for i, name, x, y, z, exits in rows:
            mm[i] = {'name': name, 'x': x // 2, 'y': y // 2, 'z': 0, 'area': '', 'exs': {d: [t] for d, t in exits.items()}, 'xf': {}}
            pairs[i] = {'pd': 100 + i, 'conf': 'high', 'method': 'seed', 'pd_at': [x, y, z]}
        return mm, [row[0] for row in rows], pairs

    def test_slopes(self):
        """`place.slopes`: a room joined along the ground to a floor half a storey over it stands on that floor's storey."""
        rows = [(1, 'Hall', 0, 0, 0, {'e': 2}), (2, 'Hall', 2, 0, 0, {'w': 1, 'e': 3}), (3, 'Alcove', 4, 0, -1, {'w': 2, 'e': 4}),
                (4, 'Niche', 6, 0, -1, {'w': 3}), (5, 'Loft', 2, 2, 2, {'s': 2}), (6, 'Vault', 0, 2, -8, {'s': 1})]
        mm, members, pairs = self.area_of(rows)
        mm[2]['exs']['n'] = [5]
        mm[1]['exs']['n'] = [6]
        plain = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim')
        self.assertEqual((plain.point[3], plain.elevation[3]), ((2.0, 0.0, -1), 2.3))
        # Every one a way to another storey: a jump, which the game draws as a doorway with its words and no line.
        self.assertEqual(sorted((a, d) for a, d, _ in plain.jumps()), [(1, 'n'), (2, 'e'), (2, 'n'), (3, 'w'), (5, 's'), (6, 's')])
        self.assertEqual((sorted(plain.stubs()), plain.lines()), (sorted(plain.jumps()), []))
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim', slopes=True)
        # The alcove and the niche, one level part, go to the hall's storey and keep their height: 2.3 under it.
        self.assertEqual([(p.point[i], round(p.elevation[i], 3)) for i in (3, 4)], [((2.0, 0.0, 0), -2.3), ((3.0, 0.0, 0), -2.3)])
        self.assertEqual([(row['rooms'], row['from'], row['to']) for row in p.slopes], [([5], 1, 0), ([3, 4], -1, 0)])
        self.assertAlmostEqual(p.height(3), plain.height(3))
        # The loft, a storey over the hall, comes down with its floor a storey up; the vault, four storeys under, stays
        # and its exit is a line with its reason.
        self.assertEqual((p.point[5], p.elevation[5]), ((1.0, 1.0, 0), 4.6))
        self.assertEqual(p.point[6], (0.0, 1.0, -4))
        self.assertEqual(p.lines(), [])
        self.assertEqual([(a, d, p.why(a, d, b)) for a, d, b in p.stubs()],
                         [(1, 'n', 'Pandora draws the passage down 4.0 storeys in one step'), (6, 's', 'Pandora draws the passage up 4.0 storeys in one step')])
        area = {'ok': True, 'kind': 'local_space'}
        self.assertIn('place.heights', pandora_place.refusal('t', {'place': {'slopes': True}}, area))
        self.assertEqual(pandora_place.refusal('t', {'place': {'slopes': True, 'heights': 'stated'}}, area), '')
        self.assertIn('place.heights', pandora_place.refusal('t', {'place': {'heights': 'guessed'}}, area))

    def test_meet(self):
        """`place.stretch: "any"`: rooms a long level exit joins are stretched until they touch; a room on the diagonal is widened."""
        rows = [(1, 'Gate', 0, 0, 0, {'e': 2}), (2, 'Road', 6, 0, 0, {'w': 1, 'e': 3, 'n': 4}), (3, 'Road End', 12, 0, 0, {'w': 2}),
                (4, 'Pool', 8, 2, 0, {'s': 2}), (5, 'Cellar', 6, 0, -2, {'u': 2}), (6, 'Side', 12, 6, 0, {'n': 3}),
                (7, 'Loft', 8, 6, 2, {'d': 6})]
        mm, members, pairs = self.area_of(rows)
        mm[2]['exs']['d'] = [5]
        mm[3]['exs']['s'] = [6]
        mm[6]['exs']['u'] = [7]
        plain = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim')
        self.assertEqual(len(plain.jumps()), 10)
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim', lines='none', stretch='any', stretch_max=6, fixed=[1])
        # The road and its end, three cells apart, each come half way: two cells long, and the road's cellar still
        # under its middle's cell. The gate, which the space is entered by, keeps its cell, and the road cannot come
        # all the way (its cellar would no longer be under it): so the rooms behind the gate's exit are moved as a
        # whole to stand at it (bend_exits(), "move"), in the shape they have.
        self.assertEqual(p.rect[1], (0.0, 0.0, 1.0, 1.0))
        self.assertEqual((p.rect[2], p.rect[3]), ((1.5, 0.0, 2.0, 1.0), (3.5, 0.0, 2.0, 1.0)))
        self.assertEqual(p.kind(2, 'd', 5, {m: p.place(m) for m in members}), 'stacked')
        # The pool, on the diagonal, is widened half a cell to stand across the road's north side.
        self.assertEqual(p.rect[4], (1.75, 1.0, 1.5, 1.0))
        self.assertTrue(p.across(p.box(2), p.box(4), 'n'))
        # The side room's exit north names a room that stands south of it: the side room and its loft are moved to
        # stand across the south side of the road's end, where that room's exit south leads.
        self.assertEqual([(row['by'], row['from'], row['exit'], row['to']) for row in p.bent], [('move', 1, 'e', 2), ('move', 3, 's', 6)])
        # The loft, a storey over the side room and two cells west of it: each is stretched a cell towards the other,
        # their middles are then a cell apart, and the stair between them is one that leans, not a line.
        self.assertEqual((p.rect[6], p.rect[7]), ((3.5, -1.0, 2.0, 1.0), (2.5, -1.0, 2.0, 1.0)))
        self.assertEqual(p.kind(6, 'u', 7, {m: p.place(m) for m in members}), 'slanted')
        self.assertEqual(sorted(p.stretched), [2, 3, 4, 5, 6, 7])
        self.assertEqual((p.lines(), p.stubs(), p.jumps()), ([], [], []))
        self.assertEqual(p.clashes(), [])
        # With `place.stretch` unsaid only a passage stretches, and none of these is one by its name or terrain.
        q = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim', lines='none', fixed=[1])
        self.assertEqual((q.bent, q.met), ([], []))

    def test_whole_cells_a_hut_between(self):
        """`place.cells: "whole"`: a hut Pandora draws half a cell wide between a landing and a stream gets its cell,
        the rooms beyond it move with it, and the exit the spread opened is closed by making its rooms longer."""
        rows = [(1, 'Landing', 0, 0, 0, {'e': 2, 's': 4}), (2, 'Hut', 1, 0, 0, {'w': 1}), (3, 'Stream', 2, 0, 0, {'s': 5}),
                (4, 'Gap', 0, -2, 0, {'n': 1, 'e': 5}), (5, 'Stream South', 2, -2, 0, {'w': 4, 'n': 3})]
        mm, members, pairs = self.area_of(rows)
        cut = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=3, pieces='verbatim', lines='none', stretch='any')
        self.assertEqual([round(cut.rect[m][2], 3) for m in (1, 2, 3)], [0.75, 0.5, 0.75])
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=3, pieces='verbatim', lines='none', stretch='any', cells='whole')
        # The stream the space is entered by keeps its place; the hut is a cell west of it, the landing a cell on.
        self.assertEqual((p.point[3], p.point[2], p.point[1]), ((1.0, 0.0, 0), (0.0, 0.0, 0), (-1.0, 0.0, 0)))
        self.assertTrue(all(p.rect[m][2] >= 1 - 1e-9 and p.rect[m][3] >= 1 - 1e-9 for m in members), p.rect)
        # The gap and the stream south of the hut stood side by side and are now a cell apart: each half way.
        self.assertEqual((p.rect[4], p.rect[5]), ((-0.75, -1.0, 1.5, 1.0), (0.75, -1.0, 1.5, 1.0)))
        self.assertEqual((p.lines(), p.stubs(), p.clashes()), ([], [], []))
        self.assertEqual(sorted(p.spread_by), [1, 2, 4])
        self.assertEqual([(row['axis'], row['by'], row['rooms']) for row in p.spread_rows], [(0, -1.0, [1, 4]), (0, -0.5, [2])])

    def test_whole_cells_rows_squeezed(self):
        """Four rows Pandora draws in a cell and a half become three: a room that is squeezed is pushed a cell from
        the one in its way, a row nothing pushes stays, and a room over a squeezed one stays over it."""
        rows = [(1, 'Path', 0, 0, 0, {'e': 2, 'n': 3}), (2, 'Path East', 2, 0, 0, {'w': 1, 'n': 4}), (3, 'Shack', 0, 2, 0, {'s': 1}),
                (4, 'Cobbles', 2, 1, 0, {'s': 2, 'n': 6, 'u': 7}), (5, 'Trail', 0, 3, 0, {'e': 6}), (6, 'Foot', 2, 3, 0, {'w': 5, 's': 4}),
                (7, 'Loft', 2, 1, 2, {'d': 4})]
        mm, members, pairs = self.area_of(rows)
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', lines='none', stretch='any', cells='whole')
        self.assertEqual([p.point[m] for m in (1, 2, 3, 4, 5, 6, 7)],
                         [(0.0, 0.0, 0), (1.0, 0.0, 0), (0.0, 1.0, 0), (1.0, 1.0, 0), (0.0, 2.0, 0), (1.0, 2.0, 0), (1.0, 1.0, 1)])
        self.assertTrue(all(p.rect[m][2:] == (1.0, 1.0) for m in members), p.rect)
        self.assertEqual((p.lines(), p.stubs(), p.clashes(), p.stretched), ([], [], [], {}))
        self.assertEqual(p.kind(4, 'u', 7), 'stacked')
        # Nothing squeezed: nothing moved, and the layout is the one without the rule.
        loose = [(1, 'Hall', 0, 0, 0, {'e': 2}), (2, 'Hall East', 2, 0, 0, {'w': 1, 'd': 3}), (3, 'Pit', 2, 0, -2, {'u': 2})]
        mm, members, pairs = self.area_of(loose)
        q = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, cells='whole')
        self.assertEqual((q.spread_rows, q.spread_by, q.snapped, q.point[3]), ([], {}, [], (1.0, 0.0, -1)))
        # The two bends that cut a room are not tried: a room on another side than its exit names stays a line.
        twist = [(1, 'Hall', 0, 0, 0, {'e': 2}), (2, 'Den', 0, -2, 0, {'w': 1})]
        mm, members, pairs = self.area_of(twist)
        tucked = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim', lines='none', stretch='any')
        whole = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, pieces='verbatim', lines='none', stretch='any', cells='whole')
        self.assertTrue(all(row['by'] in ('an L', 'move') for row in whole.bent), whole.bent)
        self.assertTrue(all(whole.rect[m][2] >= 1 - 1e-9 and whole.rect[m][3] >= 1 - 1e-9 for m in members), whole.rect)
        self.assertTrue(tucked.bent)
        area = {'ok': True, 'kind': 'local_space'}
        self.assertIn('place.cells', pandora_place.refusal('t', {'place': {'cells': 'half'}}, area))
        self.assertEqual(pandora_place.refusal('t', {'place': {'cells': 'whole'}}, area), '')

    def test_whole_cells_a_stair_over_its_foot(self):
        """`place.cells: "whole"`: a storey part Pandora draws under a cell aside from the foot of its stair (so that
        the room under shows in its own 3D view) is stood over it: a pit half a cell south, a tower's top room half a
        cell east, a hut half a cell west of its cellar, where the hut is the room entered and the cellar moves."""
        rows = [(1, 'Hall', 0, 0, 0, {'e': 2, 'u': 5}), (2, 'Hall East', 2, 0, 0, {'w': 1, 'd': 3}), (3, 'Pit', 2, -1, -2, {'u': 2, 'e': 4}),
                (4, 'Pit East', 4, -1, -2, {'w': 3}), (5, 'Tower Top', 1, 0, 2, {'d': 1})]
        mm, members, pairs = self.area_of(rows)
        raw = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim')
        self.assertEqual((raw.point[3], raw.point[5]), ((1.0, -0.5, -1), (0.5, 0.0, 1)))
        # As Pandora draws them the client rounds: the top room half a cell east is over its foot, the pit half a cell
        # south is a stair that leans.
        self.assertEqual((raw.kind(1, 'u', 5), raw.kind(2, 'd', 3)), ('stacked', 'slanted'))
        p = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', cells='whole')
        self.assertEqual((p.point[3], p.point[4], p.point[5]), ((1.0, 0.0, -1), (2.0, 0.0, -1), (0.0, 0.0, 1)))
        self.assertEqual((p.kind(1, 'u', 5), p.kind(2, 'd', 3)), ('stacked', 'stacked'))
        self.assertEqual([(row['rooms'], row['by']) for row in p.snapped], [([5], (-0.5, 0.0)), ([3, 4], (0.0, 0.5))])
        self.assertEqual((p.spread_rows, p.clashes()), ([], []))
        # Entered by the hut, half a cell west of its cellar: the hut stays, the cellar and the room beside it move.
        hut = [(1, 'Hut', 1, 0, 2, {'d': 2}), (2, 'Cellar', 2, 0, 0, {'u': 1, 's': 3}), (3, 'Strange Room', 2, -2, 0, {'n': 2})]
        mm, members, pairs = self.area_of(hut)
        h = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', cells='whole')
        self.assertEqual((h.point[1], h.point[2], h.point[3]), ((0.5, 0.0, 1), (0.5, 0.0, 0), (0.5, -1.0, 0)))
        # Two stairs of a part drawn two ways: neither is its true place, and it stays where Pandora draws it. And a
        # stair drawn a whole cell aside is one that leans, in Pandora as in the game: it stays.
        two = [(1, 'Hall', 0, 0, 0, {'e': 2, 'd': 3}), (2, 'Hall East', 2, 0, 0, {'w': 1, 'd': 4}), (3, 'Vault', 1, 0, -2, {'u': 1, 'e': 4}),
               (4, 'Vault East', 3, 0, -2, {'w': 3, 'u': 2}), (5, 'Loft', 2, 0, 2, {'d': 1})]
        mm, members, pairs = self.area_of(two)
        mm[1]['exs']['u'] = [5]
        mm[2]['exs']['d'] = [4]
        t = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', cells='whole')
        self.assertEqual((t.point[3], t.point[4]), ((0.0, 0.0, -1), (1.0, 0.0, -1)))        # both stairs half a cell east: they agree
        self.assertEqual(t.point[5], (1.0, 0.0, 1))                                          # a whole cell aside: a leaning stair, kept
        pairs[4]['pd_at'] = [4, 0, -2]                                                       # the east vault over its foot, the west one not
        u = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', cells='whole')
        self.assertEqual((u.point[3], u.snapped), ((0.5, 0.0, -1), []))

    def test_twisted_exit(self):
        """A room derived from its neighbour stands where the exit both rooms say puts it, not where a twisted one
        does (a tunnel whose way east leads to the room west of it)."""
        rows = [(1, 'Catacombs', 0, 2, 0, {'s': 2}), (2, 'Narrow Tunnel', 0, 0, 0, {'n': 1, 'e': 3}), (3, 'Narrow Tunnel', 2, 0, 0, {'w': 2, 'e': 4}),
                (4, 'Narrow Tunnel', 4, 0, 0, {'w': 3, 'e': 3, 's': 5}), (5, 'Catacombs', 4, -2, 0, {'n': 4})]
        mm, members, pairs = self.area_of(rows)
        for m in (2, 3, 4):
            pairs[m]['conf'] = 'medium'
        # The tunnel's last room comes first in the area: its twisted way east is read before the middle room's own.
        p = pandora_place.Placement(mm, [1, 4, 3, 2, 5], pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim')
        self.assertEqual([p.point[m] for m in (2, 3, 4)], [(0.0, 0.0, 0), (1.0, 0.0, 0), (2.0, 0.0, 0)])
        self.assertEqual(p.lines(), [(4, 'e', 3)])

    def test_inside_none_and_held(self):
        """`place.inside: "none"`: the rooms joined to the rest by stairs to far floors only stay in the frame;
        `place.held` goes with `place.space`."""
        rows = [(1, 'Path', 0, 0, 0, {'e': 2, 'u': 3}), (2, 'Path East', 2, 0, 0, {'w': 1}), (3, 'Top', 0, 0, 6, {'d': 1, 'e': 4}),
                (4, 'Top East', 2, 0, 6, {'w': 3})]
        mm, members, pairs = self.area_of(rows)
        nested = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', lines='none')
        kept = pandora_place.Placement(mm, members, pairs, o=(0, 0), z_ref=0, entrance=1, pieces='verbatim', lines='none', inside='none')
        self.assertEqual((nested.nested['rooms'], kept.nested), ([3, 4], None))
        self.assertIn('place.inside', kept.nest_refused)
        self.assertEqual((sorted(kept.stubs()), kept.lines(), kept.frame), ([(1, 'u', 3), (3, 'd', 1)], [], {}))
        area = {'ok': True, 'kind': 'local_space'}
        self.assertIn('place.inside', pandora_place.refusal('t', {'place': {'inside': 'all'}}, area))
        self.assertIn('place.held', pandora_place.refusal('t', {'place': {'held': ['mume:1']}}, area))
        self.assertEqual(pandora_place.refusal('t', {'place': {'held': ['mume:1'], 'space': 'patch:mume:9', 'inside': 'none'}}, area), '')
        # `place.keeps`: a space beside the area's, the scale it has today and why.
        self.assertIn('place.keeps', pandora_place.refusal('t', {'place': {'keeps': [{'space': 'patch:mume:8', 'scale': 0.75}]}}, area))
        self.assertIn('place.keeps', pandora_place.refusal('t', {'place': {'space': 'patch:mume:8', 'keeps': [{'space': 'patch:mume:8', 'scale': 0.75, 'why': 'x'}]}}, area))
        self.assertEqual(pandora_place.refusal('t', {'place': {'keeps': [{'space': 'patch:mume:8', 'scale': 0.75, 'why': 'fitted round it'}]}}, area), '')
        once = pandora_place.assemble(None, 't', {'pandora:t': {'rooms': ['mume:1']}, 'patch:mume:8': {'scale': 0.75, 'note': 'kept'}}, {'mume:1': {}},
                                      {'space': 'pandora:t', 'keeps': [{'space': 'patch:mume:8', 'scale': 0.75}]}, {})
        again = pandora_place.assemble(once, 't', {'pandora:t': {'rooms': ['mume:1']}}, {'mume:1': {}}, {'space': 'pandora:t'}, {})
        self.assertEqual((sorted(once['spaces']), sorted(again['spaces'])), (['pandora:t', 'patch:mume:8'], ['pandora:t']))

    def test_rooms_found(self):
        """`place.rooms: "found"`: the space's entry lists no rooms (so the space stays the rules' own and a place the
        rules joined stays joined); the area's numbers name them, and writing the area again drops the lines of the
        rooms it no longer holds."""
        once = pandora_place.assemble(None, 't', {'cave:mume:1': {'name': 'x'}}, {'mume:1': {}, 'mume:2': {}},
                                      {'space': 'cave:mume:1', 'members': ['mume:1', 'mume:2']}, {})
        again = pandora_place.assemble(once, 't', {'cave:mume:1': {'name': 'x'}}, {'mume:1': {}},
                                       {'space': 'cave:mume:1', 'members': ['mume:1']}, {})
        self.assertEqual((sorted(once['rooms']), sorted(again['rooms'])), (['mume:1', 'mume:2'], ['mume:1']))
        self.assertNotIn('rooms', again['spaces']['cave:mume:1'])
        other = pandora_place.assemble(once, 'u', {'cave:mume:9': {'rooms': ['mume:9']}}, {'mume:9': {}}, {'space': 'cave:mume:9'}, {})
        self.assertEqual(sorted(other['rooms']), ['mume:1', 'mume:2', 'mume:9'])

    def test_leaves_inside_keeps_and_rejects(self):
        """FIX.60 (Tharbad): a space the area both leaves and keeps gets both fields in one entry (they overwrote each
        other); a left space the area's space stands inside (`leaves` {"space", "inside": true}) names it as `taken_by`;
        `place.rejects` turns the rules' spaces down in the layer, and writing the area again drops them with it."""
        mm, members, pairs = pandora_place.synthetic()
        keys = {i: 'mume:%d' % i for i in mm}
        match = {'rooms': {keys[i]: pair for i, pair in pairs.items()}}
        area = {'ok': True, 'kind': 'local_space', 'step': 2.3, 'mask': [keys[i] for i in members], 'anchors': [], 'checks': [], 'entries': []}
        cfg = {'place': {'space': 'keep:mume:1', 'leaves': [{'space': 'patch:mume:9', 'inside': True, 'why': 'under its cellar'}, 'patch:mume:7'],
                         'keeps': [{'space': 'patch:mume:9', 'scale': 0.5, 'why': 'fitted round it'}],
                         'rejects': [{'space': 'house:mume:3', 'why': 'Pandora wins'}]}}
        self.assertEqual(pandora_place.refusal('t', cfg, area), '')
        spaces, rooms, numbers, _ = pandora_place.build('t', cfg, area, match, mm, keys)
        self.assertEqual({k: v for k, v in spaces['patch:mume:9'].items() if k != 'note'},
                         {'layout': 'named', 'taken_by': ['keep:mume:1'], 'scale': 0.5})
        self.assertIn('place.leaves', spaces['patch:mume:9']['note'])
        self.assertIn('place.keeps', spaces['patch:mume:9']['note'])
        self.assertEqual({k: v for k, v in spaces['patch:mume:7'].items() if k != 'note'}, {'layout': 'named'})
        self.assertEqual(spaces['house:mume:3']['state'], 'rejected')
        self.assertIn('place.rejects', spaces['house:mume:3']['note'])
        self.assertEqual((numbers['leaves'], numbers['rejects']), (['patch:mume:9', 'patch:mume:7'], ['house:mume:3']))
        numbers['space'] = 'keep:mume:1'
        once = pandora_place.assemble(None, 't', spaces, rooms, numbers, {})
        again = pandora_place.assemble(once, 't', {'keep:mume:1': spaces['keep:mume:1']}, rooms, {'space': 'keep:mume:1'}, {})
        self.assertEqual(sorted(again['spaces']), ['keep:mume:1'])
        # Refused: a space rejected twice, the area's own space, or one it also leaves.
        for bad in ([{'space': 'house:mume:3', 'why': 'x'}] * 2, [{'space': 'keep:mume:1', 'why': 'x'}], [{'space': 'patch:mume:7', 'why': 'x'}],
                    [{'space': 'house:mume:3'}]):
            self.assertIn('place.rejects', pandora_place.refusal('t', dict(cfg, place=dict(cfg['place'], rejects=bad)), area))
        self.assertIn('place.leaves', pandora_place.refusal('t', {'place': {'leaves': [{'space': 'patch:mume:9', 'inside': 'yes'}]}}, area))

    def test_draft_is_refused(self):
        area = {'ok': True, 'kind': 'local_space', 'draft': True}
        self.assertIn('draft', pandora_place.refusal('t', {}, area))
        self.assertEqual(pandora_place.refusal('t', {}, area, True), '')


if __name__ == "__main__":
    unittest.main()
