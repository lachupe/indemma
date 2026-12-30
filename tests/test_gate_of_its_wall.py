import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import doorway_openings, kit_face  # noqa: E402
from bake.inputs import regions  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import overlay  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402
from bake.side_pieces import side_portals  # noqa: E402


def hall(kit, **more):
    return {"cause": "building", "family": "worked", "hewn": False, "built": True, "kit": kit, "look": "", **more}


def towards_rock(face, **more):
    return {"key": "1:east|", "a": "1", "dir_a": "east", "kind": "open", "doorway_prop": {"kind": "archway"}, "kit_a": face, **more}


def own_files(kit):
    pieces = ("gate", "gate_hewn", "gate_open")
    made = [wall_kits.path_of(kit, piece) for piece in pieces if wall_kits.has_piece(kit, piece)]
    made += [wall_kits.kit_path(own) for piece in pieces for own in wall_kits.variants_of(kit, piece)]
    return [kit_face.model_file(path) for path in made]


def built_kits():
    return [kit for kit in wall_kits.kits() if wall_kits.base(kit) == "worked" and wall_kits.has_piece(kit, "gate")
            and all(doorway_openings.of(file) for file in own_files(kit))]


def two_rooms(cells, frames=("space:x", "space:x"), storeys=(0, 0)):
    layout = SimpleNamespace(of=lambda rid: {"centre": [cells[rid], 0.0], "size": [1.0, 1.0]}, frame_of=lambda rid: frames[rid == "2"], storey_of=lambda rid: storeys[rid == "2"])
    return SimpleNamespace(layout=layout, catalogue=SimpleNamespace(rooms=set(cells), keys={}), resolve=lambda _rid: {},
                           overlay=SimpleNamespace(region_of=lambda _catalogue, _rid: ""))


def annotated(step, record):
    with mock.patch.object(kit_face, "wear", return_value=True), mock.patch.object(kit_face, "narrows", return_value=True), \
            mock.patch.object(kit_face.gate_tower, "holder", return_value=""):
        kit_face.annotate(step, record)
    return record


def as_before(record):
    with mock.patch.object(kit_face, "from_its_wall", side_effect=lambda _, way: way):
        return kit_face.doorway({**record, "narrows": True})


class EachHalfOfASplitWayWearsItsOwnWallsGate(unittest.TestCase):
    cut = hall("dwarven_hall", cause="cave", inner=True, across="natural")
    elf = hall("rivendell_wall", cause="cave", inner=True, across="natural")
    rock = hall("", family="natural", cause="building", built=False, across="worked")

    def halves(self, faces, cells):
        record = towards_rock(faces[0], key="1:east|2:west", b="2", dir_b="west", kit_b=faces[1])
        annotated(two_rooms(cells), record)
        return record, {side: side_portals.one_face(record, side)["doorway"] for side in ("a", "b")}

    def apart(self, *faces):
        return self.halves(faces, {"1": 0.0, "2": 2.0})

    def per_face(self, record):
        return sorted(name for name in record if name.startswith("doorway_") and name != "doorway_prop")

    def test_towards_rock_the_built_half_has_its_gate_and_the_rock_half_the_rocks_arch(self):
        for faces, built, other in (((self.cut, self.rock), "a", "b"), ((self.rock, self.cut), "b", "a")):
            record, halves = self.apart(*faces)
            before = as_before(record)
            with self.subTest(built=built):
                self.assertNotIn(before["file"], own_files("dwarven_hall"))
                self.assertEqual(halves[other], before)
                self.assertIn(halves[built]["file"], own_files("dwarven_hall"))
                self.assertGreaterEqual(kit_face.width_of(halves[built]), kit_face.width_of(before))
                self.assertEqual(record["doorway"], before)
                self.assertEqual(self.per_face(record), ["doorway_" + built])

    def test_rooms_of_two_frames_or_two_storeys_are_split_though_they_share_a_line(self):
        for frames, storeys in ((("space:x", ""), (0, 0)), (("space:x", "space:x"), (0, -1))):
            record = towards_rock(self.cut, key="1:east|2:west", b="2", dir_b="west", kit_b=self.rock)
            annotated(two_rooms({"1": 0.0, "2": 1.0}, frames, storeys), record)
            with self.subTest(frames=frames, storeys=storeys):
                self.assertEqual(record["doorway"], as_before(record))
                self.assertEqual(self.per_face(record), ["doorway_a"])

    def test_two_built_walls_of_two_kits_each_wear_their_own_and_the_way_is_the_narrower(self):
        for faces in ((self.cut, self.elf), (self.elf, self.cut)):
            record, halves = self.apart(*faces)
            with self.subTest(a=faces[0]["kit"]):
                for side, face in zip(("a", "b"), faces, strict=True):
                    self.assertIn(halves[side]["file"], own_files(face["kit"]))
                self.assertEqual(kit_face.width_of(record["doorway"]), min(map(kit_face.width_of, halves.values())))
                self.assertIn(record["doorway"], halves.values())

    def test_the_standing_wall_is_asked_first_so_it_wins_between_halves_equally_wide(self):
        for faces in ((self.cut, self.rock), (self.rock, self.cut), (self.cut, self.elf), (self.elf, self.cut)):
            record = towards_rock(faces[0], key="1:east|2:west", b="2", dir_b="west", kit_b=faces[1])
            asked = list(kit_face.half_ways(record, as_before(record)))
            with self.subTest(a=faces[0]["kit"], b=faces[1]["kit"]):
                self.assertEqual(asked[0], wall_kits.standing_face({"a": faces[0], "b": faces[1]}))
                self.assertEqual(sorted(asked), ["a", "b"])

    def test_halves_that_agree_add_nothing_to_the_record(self):
        for faces in ((self.cut, self.cut), (self.rock, self.rock)):
            record, halves = self.apart(*faces)
            with self.subTest(a=faces[0]["kit"]):
                self.assertEqual(self.per_face(record), [])
                self.assertEqual(halves["a"], halves["b"])

    def test_a_way_that_is_not_split_has_one_arch_and_no_per_face_field(self):
        for faces in ((self.cut, self.rock), (self.rock, self.cut), (self.cut, self.elf)):
            record, _ = self.halves(faces, {"1": 0.0, "2": 1.0})
            with self.subTest(a=faces[0]["kit"], b=faces[1]["kit"]):
                self.assertIn(record["doorway"]["file"], own_files("dwarven_hall"))
                self.assertEqual(self.per_face(record), [])

    def test_a_half_never_carries_the_other_faces_arch_nor_a_landing_any(self):
        record, _ = self.apart(self.cut, self.elf)
        for side in ("a", "b"):
            self.assertEqual(self.per_face(side_portals.one_face(record, side)), [])
        landing = side_portals.one_face({**record, "exit_a": True, "exit_b": False}, "b", landing=True)
        self.assertNotIn("doorway", landing)
        self.assertEqual(self.per_face(landing), [])


class AGateInABuiltWallIsItsWalls(unittest.TestCase):
    def test_towards_rock_the_wall_keeps_its_own_gate_as_wide_as_the_rocks_or_wider(self):
        own = 0
        for kit in built_kits():
            with self.subTest(kit=kit):
                record = towards_rock(hall(kit, across="natural"))
                widest = max((kit_face.doorway_in(record, family) for family in ("worked", "natural")), key=kit_face.width_of)
                got = kit_face.doorway(record)
                self.assertGreaterEqual(kit_face.width_of(got), kit_face.width_of(widest))
                enough = [s for s in kit_face.wall_gates(record, record["kit_a"])
                          if doorway_openings.of(kit_face.worn_file(record, s))["width"] >= kit_face.width_of(widest)]
                if enough:
                    self.assertIn(got["file"], own_files(kit))
                    own += 1
                else:
                    self.assertEqual(got["file"], widest["file"])
        self.assertGreater(own, 0)

    def test_a_wall_of_rock_keeps_its_rock_arch(self):
        rock = hall("dwarven_hewn", family="natural", cause="cave", built=False)
        record = towards_rock(rock)
        self.assertEqual(kit_face.doorway(record), kit_face.doorway_in(record, "natural"))

    def test_a_kit_wall_lining_the_room_frames_the_way_through_rock_from_either_side(self):
        rock = hall("dwarven_hewn", family="natural", cause="cave", built=False)
        cut = hall("dwarven_hall", cause="cave", inner=True)
        for faces in ((cut, rock), (rock, cut)):
            record = towards_rock(faces[0], b="2", dir_b="west", kit_b=faces[1], narrows=True, owned_by={"room": "1" if faces[0] is rock else "2", "by": "cave"})
            with self.subTest(first=faces[0]["kit"]):
                got = kit_face.doorway(record)
                self.assertIn(got["file"], own_files("dwarven_hall"), got["file"])
                self.assertGreaterEqual(kit_face.width_of(got), kit_face.width_of(kit_face.doorway_in(record, "natural")))

    def lined_way(self, area):
        rock = hall("dwarven_hewn", family="natural", cause="cave", built=False)
        record = towards_rock(rock, b="2", dir_b="west", kit_b=hall("dwarven_hall", cause="cave", inner=True), owned_by={"room": "1", "by": "cave"})
        step = two_rooms({"1": 0.0, "2": 1.0})
        step.catalogue.field = lambda _rid, name, default="": area if name == "area" else default
        step.overlay = overlay.Overlay({"rooms": {}, "areas": regions.load()["areas"]}, None)
        return record, annotated(step, dict(record))["doorway"]

    def test_moria_keeps_the_rocks_arch_where_only_a_lining_would_frame_the_way(self):
        record, got = self.lined_way("Moria")
        self.assertEqual(got, as_before(record))
        _, elsewhere = self.lined_way("the Blue Mountains")
        self.assertIn(elsewhere["file"], own_files("dwarven_hall"))

    def test_the_linings_gate_is_never_narrower_than_the_arch_it_replaces(self):
        rock = hall("dwarven_hewn", family="natural", cause="cave", built=False)
        for kit in built_kits():
            record = towards_rock(rock, b="2", dir_b="west", kit_b=hall(kit, cause="cave", inner=True), narrows=True, owned_by={"room": "1", "by": "cave"})
            arch = as_before(record)
            for width in (arch["opening"]["width"], 100.0):
                way = {**arch, "opening": {**arch["opening"], "width": width}}
                with self.subTest(kit=kit, width=width):
                    self.assertGreaterEqual(kit_face.width_of(kit_face.from_its_wall(record, way)), width)

    def test_the_standing_walls_own_kit_is_asked_not_the_sides(self):
        walls = (hall("dwarven_hall", cause="cave"), hall("rivendell_wall", cause="cave", inner=True))
        for faces in (walls, walls[::-1]):
            record = towards_rock(faces[0], b="2", dir_b="west", kit_b=faces[1], side_kit=faces[0]["kit"] if faces[0] is walls[0] else faces[1]["kit"])
            with self.subTest(a=faces[0]["kit"]):
                self.assertEqual({s["kit"] for s in kit_face.wall_gates(record, walls[1])}, {"rivendell_wall"})
                self.assertEqual({s["kit"] for s in kit_face.wall_gates({**record, "side_kit": "rivendell_wall"}, walls[0])}, {"dwarven_hall"})

    def test_the_narrow_gate_is_taken_where_it_is_wide_enough(self):
        record = towards_rock(hall("dwarven_hall"), door={"family": ""})
        rock = as_before(towards_rock(hall("", family="natural", cause="cave", built=False)))
        for width, piece in ((1.0, "gate"), (rock["opening"]["width"], "gate_hewn")):
            got = kit_face.from_its_wall(record, {**rock, "opening": {**rock["opening"], "width": width}})
            with self.subTest(width=width):
                self.assertEqual((got["piece"], got["of"]), ("gate", piece))
                self.assertEqual(got["file"], kit_face.model_file(wall_kits.path_of("dwarven_hall", piece)))

    def test_the_chosen_gate_is_worn_as_its_kit_wears_it(self):
        kit = "dwarven_hall_ruined"
        plain = kit_face.model_file(wall_kits.path_of(kit, "gate_hewn"))
        worn = set()
        for at in range(40):
            record = towards_rock(hall(kit, across="natural"), key="%d:east|" % at, narrows=True)
            got = kit_face.doorway(record)
            self.assertEqual(got["file"], kit_face.worn_file(record, {"own": True, "kit": kit, "piece": got["of"], "file": plain}))
            worn.add(got["file"])
        self.assertGreater(len(worn), 1)

    def test_no_gate_a_wall_can_name_leaves_its_gap_or_its_height_open(self):
        for kit in built_kits():
            for file in own_files(kit):
                with self.subTest(kit=kit, file=file):
                    lo, hi = sk.box(file)
                    self.assertGreaterEqual(hi[0] - lo[0], sk.WAY_GAP)
                    self.assertGreaterEqual(round(hi[1], 3), round(sk.bounds("house_parts/dwarven/wall")[1], 3))


if __name__ == "__main__":
    unittest.main()
