import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import edges  # noqa: E402
from bake.edges import accents, kinds, records  # noqa: E402
from bake.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_facts.people import People  # noqa: E402
from bake.sides import boundary  # noqa: E402

SIDE = {"west": 0, "north": 1, "east": 2, "south": 3}


def way(to, flags=("EXIT",)):
    return {"outgoing": list(to), "flags": list(flags), "door_flags": [], "door_name": ""}


def step_of(rooms, beside=(), terrain="FIELD", spaces=None):
    made, pieces = {}, {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": [terrain]}, "exits": ways, "coord": (at * 5, 0, 0),
                     "key": "mm:" + rid}
        space = (spaces or {}).get(rid, WORLD)
        pieces[rid] = {"frame": space, "space": space, "cell": [at * 5, 0, 0], "beside": [[], [], [], []]}
    for rid, direction, other in beside:
        pieces[rid]["beside"][SIDE[direction]].append(other)
        pieces[other]["beside"][(SIDE[direction] + 2) % 4].append(rid)
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(overlay_mod.empty(), {}), People({}), Layout(pieces))
    step.prepare()
    return step


def keys_of(step):
    return [edge["key"] for edge in records.Records(step).sides()]


class Pairing(unittest.TestCase):
    def test_a_way_and_its_way_back_are_one_record_under_the_lower_room(self):
        step = step_of({"2": {"west": way(["1"])}, "1": {"east": way(["2"])}}, [("1", "east", "2")])
        self.assertEqual(keys_of(step).count("1:east|2:west"), 1)
        self.assertNotIn("2:west|1:east", keys_of(step))

    def test_a_one_way_takes_the_face_across_nobody_else_leads_from(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertIn("1:east|2:west", made)
        self.assertTrue(made["1:east|2:west"]["one_way"])

    def test_a_way_whose_far_face_leads_elsewhere_is_its_own_bent_record(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["3"])}, "3": {"east": way(["2"])}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:east|"]["far"], made["1:east|"]["bent"], made["1:east|"]["b"]), ("2", True, ""))
        self.assertIn("2:west|3:east", made)

    def test_a_way_back_into_its_own_room_is_one_face(self):
        step = step_of({"1": {"east": way(["1"])}})
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:east|"]["far"], made["1:east|"]["bent"]), ("1", False))

    def test_every_face_of_every_room_is_in_one_record(self):
        step = step_of({"1": {"east": way(["2"]), "up": way(["3"])}, "2": {"west": way(["1"])}, "3": {}}, [("1", "east", "2")])
        faces = []
        for edge in records.Records(step).sides():
            faces.append((edge["a"], edge["dir_a"]))
            if edge["b"]:
                faces.append((edge["b"], edge["dir_b"]))
        self.assertEqual(len(faces), len(set(faces)))
        for rid in ("1", "2", "3"):
            for direction in SIDE:
                self.assertIn((rid, direction), faces)

    def test_two_rooms_side_by_side_with_no_way_share_one_closed_record(self):
        step = step_of({"1": {}, "2": {}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual(made["1:east|2:west"]["kind"], kinds.CLOSED)

    def test_an_exit_that_leads_to_no_room_of_the_map_is_void(self):
        step = step_of({"1": {"north": way(["99"])}})
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:north|"]["kind"], made["1:north|"]["exit_a"]), (kinds.VOID, True))

    def test_the_ways_come_first_then_the_closed_sides_by_room(self):
        step = step_of({"1": {}, "2": {"east": way(["3"])}, "3": {"west": way(["2"])}}, [("2", "east", "3")])
        found = keys_of(step)
        self.assertEqual(found[0], "2:east|3:west")
        self.assertEqual([key.split(":")[0] for key in found[1:5]], ["1"] * 4)

    def test_the_file_leaves_out_what_is_empty(self):
        step = step_of({"1": {}})
        kept = records.compact(records.Records(step).sides()[0])
        self.assertNotIn("b", kept)
        self.assertNotIn("passage", kept)
        self.assertNotIn("bent", kept)


class WorldFrame(unittest.TestCase):
    def test_a_room_of_the_world_has_no_edge_of_a_space(self):
        step = step_of({"1": {"north": way(["2"])}, "2": {"south": way(["1"])}})
        self.assertFalse(boundary.edge_of_space(step, "1", 1))

    def test_a_room_of_a_space_with_nothing_beside_is_at_its_edge(self):
        step = step_of({"1": {}}, spaces={"1": "space:hall"})
        self.assertTrue(boundary.edge_of_space(step, "1", 1))


class Accents(unittest.TestCase):
    def test_a_field_side_is_a_hedge_or_a_fence_by_its_edge(self):
        step = step_of({"1": {}})
        self.assertIn(accents.accent_at(step, "1", 0, "hedge", "field", False, accents.edge_key(step, "1", 0), []), ("hedge", "fence"))

    def test_the_two_rooms_of_one_edge_name_it_alike(self):
        step = step_of({"1": {}, "2": {}})
        step.layout.rooms["2"]["cell"] = [1, 0, 0]
        step.layout.rooms["1"]["cell"] = [0, 0, 0]
        self.assertEqual(accents.edge_key(step, "1", 2), accents.edge_key(step, "2", 0))

    def test_a_town_side_takes_no_accent_nobody_named(self):
        self.assertEqual(accents.border_place_of("CITY"), "town")
        step = step_of({"1": {}}, terrain="CITY")
        self.assertEqual(accents.accent_at(step, "1", 0, "stone", "town", False, "v:0:0:0", []), "")

    def test_words_put_a_wall_on_the_side_they_name(self):
        self.assertEqual(accents.sides_in("to the north"), [1])


if __name__ == "__main__":
    unittest.main()
