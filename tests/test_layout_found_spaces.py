import unittest

from bake.layout import found_spaces
from bake.tools.room_facts_fixture import catalogue_of


def catalogue():
    rooms = {str(n): {"name": "Room %d" % n, "server_id": "9%d" % n} for n in (1, 2, 3, 4, 10)}
    return catalogue_of({"rooms": rooms})


def space(rooms, **fields):
    return dict({"rooms": rooms, "depth": 0, "flags": [], "notes": [], "parent": ""}, **fields)


class FoundSpaces(unittest.TestCase):
    def test_server_keys_bind_to_the_map_and_unknown_rooms_drop(self):
        entries, dropped = found_spaces.from_found({"space:a": space(["mume:91", "mume:92", "mume:777"], front="mume:91 north")}, catalogue())
        self.assertEqual(entries["space:a"]["members"], ["1", "2"])
        self.assertEqual(entries["space:a"]["front"], "1 north")
        self.assertEqual(dropped, [])

    def test_a_space_with_none_of_its_rooms_is_dropped(self):
        entries, dropped = found_spaces.from_found({"space:a": space(["1"]), "space:b": space(["mume:5"], name="Gone")}, catalogue())
        self.assertEqual(list(entries), ["space:a"])
        self.assertEqual((dropped[0]["name"], dropped[0]["rooms"]), ("Gone", 1))

    def test_a_map_with_no_space_bound_is_refused(self):
        with self.assertRaises(found_spaces.NoFoundSpaces):
            found_spaces.from_found({"space:b": space(["mume:5"])}, catalogue())

    def test_order_is_depth_then_first_own_room_then_id(self):
        spaces = {"space:z": space(["2", "10"]), "space:y": space(["1"], depth=1), "space:x": space(["10", "3"]),
                  "space:w": space(["3"], own=["3"])}
        entries, _ = found_spaces.from_found(spaces, catalogue())
        self.assertEqual(list(entries), ["space:z", "space:w", "space:x", "space:y"])
        self.assertEqual(entries["space:z"]["members"], ["2", "10"])

    def test_flags_take_their_reasons_from_the_last_notes(self):
        stored = space(["1"], flags=["dark", "odd"], notes=["kept", "dark: no light", "odd: one door"], rule_id="S-1")
        entry = found_spaces.from_found({"space:a": stored}, catalogue())[0]["space:a"]
        self.assertEqual(entry["flags"], [{"kind": "dark", "reason": "no light"}, {"kind": "odd", "reason": "one door"}])
        self.assertEqual(entry["notes"], ["kept"])
        self.assertNotIn("rule_id", entry)
        self.assertEqual((entry["origin"], entry["parent_id"], entry["name"]), ("rule", "", ""))

    def test_the_parent_is_kept_as_its_id(self):
        entries, _ = found_spaces.from_found({"space:a": space(["1"]), "space:b": space(["2"], parent="space:a", depth=1)}, catalogue())
        self.assertEqual(entries["space:b"]["parent_id"], "space:a")
        self.assertNotIn("parent", entries["space:b"])


if __name__ == "__main__":
    unittest.main()
