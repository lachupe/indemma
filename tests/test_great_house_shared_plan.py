import unittest
from types import SimpleNamespace

from bake.edges import house_receipts
from bake.layout_py import map_buildings, overlay_check
from bake.layout_py.godot_values import Rect2
from bake.room_rules import model_doors
from bake.room_rules.room_facts import overlay as room_overlay
from bake.shared.grid import CELL_UNITS
from bake.verification import place_checks

GREAT_HOUSE = "res://data/house_kit/hobbit/great-house.json"
STONE_HALL = "res://data/house_kit/hobbit/stone-hall.json"


class _StubLayout:
    def __init__(self, rooms, rects, spaces=None, storeys=None):
        self.rooms = rooms
        self.frames = SimpleNamespace(frame_of=dict(spaces or {}), group_of={}, cells={})
        self.spaces = {}
        self.scales = {}
        self.places = SimpleNamespace(
            local={rid: (0, 0, (storeys or {}).get(rid, 0)) for rid in rooms},
            world={},
        )
        self.rects = SimpleNamespace(
            realised=dict(rects),
            sizes={rid: (r.w, r.h) for rid, r in rects.items()},
            centres={rid: (r.x + r.w / 2, r.y + r.h / 2) for rid, r in rects.items()},
            scales={},
        )
        self.props = {}


class _StubWorld:
    def __init__(self, resolved):
        self._resolved = resolved

    def resolve(self, rid):
        return self._resolved.get(rid, {})


def _make_rooms():
    return {
        "10": {"exits": {"north": {"flags": ["EXIT", "DOOR"], "outgoing": ["99"]},
                         "east": {"flags": ["EXIT"], "outgoing": ["11"]},
                         "south": {"flags": ["EXIT", "DOOR"], "outgoing": ["12"]}}},
        "11": {"exits": {"west": {"flags": ["EXIT"], "outgoing": ["10"]}}},
        "12": {"exits": {"north": {"flags": ["EXIT", "DOOR"], "outgoing": ["10"]}}},
    }


def _make_rects():
    return {
        "10": Rect2(133.5, -88.5, 0.5, 1.0),
        "11": Rect2(134.0, -88.5, 0.5, 1.0),
        "12": Rect2(133.5, -89.5, 1.0, 1.0),
    }


def _builder(resolved, spaces=None, storeys=None):
    layout = _StubLayout(_make_rooms(), _make_rects(), spaces=spaces, storeys=storeys)
    world = _StubWorld(resolved)
    mb = map_buildings.MapBuildings.__new__(map_buildings.MapBuildings)
    mb.w = world
    mb.layout = layout
    return mb


class GreatHouseGroupingTest(unittest.TestCase):
    def test_explicit_house_group_unifies_mixed_scale_rooms(self):
        resolved = {
            rid: {"house_model": GREAT_HOUSE, "house_group": "g1", room_overlay.HOUSE_MODEL_BY_HAND: True}
            for rid in ("10", "11", "12")
        }
        parts = _builder(resolved).by_height(["10", "11", "12"])
        self.assertEqual(len(parts), 1)
        self.assertEqual(sorted(parts[0]), ["10", "11", "12"])

    def test_neighbouring_rooms_sharing_filename_without_group_do_not_merge(self):
        resolved = {
            rid: {"house_model": GREAT_HOUSE, room_overlay.HOUSE_MODEL_BY_HAND: True}
            for rid in ("10", "11", "12")
        }
        parts = _builder(resolved).by_height(["10", "11", "12"])
        self.assertEqual(len(parts), 2)
        self.assertEqual(sorted(sorted(p) for p in parts), [["10", "11"], ["12"]])

    def test_different_house_group_names_do_not_merge(self):
        resolved = {
            "10": {"house_model": GREAT_HOUSE, "house_group": "g1", room_overlay.HOUSE_MODEL_BY_HAND: True},
            "11": {"house_model": GREAT_HOUSE, "house_group": "g1", room_overlay.HOUSE_MODEL_BY_HAND: True},
            "12": {"house_model": GREAT_HOUSE, "house_group": "g2", room_overlay.HOUSE_MODEL_BY_HAND: True},
        }
        parts = _builder(resolved).by_height(["10", "11", "12"])
        self.assertEqual(len(parts), 2)

    def test_different_storey_or_frame_never_merges(self):
        resolved = {
            rid: {"house_model": GREAT_HOUSE, "house_group": "g1", room_overlay.HOUSE_MODEL_BY_HAND: True}
            for rid in ("10", "11", "12")
        }
        parts_storey = _builder(resolved, storeys={"10": 0, "11": 0, "12": 1}).by_height(["10", "11", "12"])
        self.assertEqual(len(parts_storey), 2)
        parts_frame = _builder(resolved, spaces={"10": "", "11": "", "12": "space:other"}).by_height(["10", "11", "12"])
        self.assertEqual(len(parts_frame), 2)

    def test_front_and_internal_cupboard_door_classification(self):
        edge_table = {
            "models": {"10": GREAT_HOUSE, "11": GREAT_HOUSE, "12": GREAT_HOUSE},
            "houses": [{"rooms": ["10", "11", "12"], "model": GREAT_HOUSE,
                        "front": {"room": "10", "dir": "north", "to": "99", "door": True}}],
            "edges": [
                {"key": "10:north|99:south", "a": "10", "b": "99"},
                {"key": "10:east|11:west", "a": "10", "b": "11"},
                {"key": "10:south|12:north", "a": "10", "b": "12"},
            ],
        }
        faces = model_doors.Faces(edge_table)
        front = faces.of("10:north|99:south", {"room": "10", "dir": "north"})
        self.assertEqual(front, {"file": GREAT_HOUSE, "face": "front", "leaf": True})
        east = faces.of("10:east|11:west", {"room": "10", "dir": "east"})
        self.assertEqual(east, {"file": GREAT_HOUSE, "face": "inside", "leaf": False})
        cupboard = faces.of("10:south|12:north", {"room": "10", "dir": "south"})
        self.assertEqual(cupboard, {"file": GREAT_HOUSE, "face": "inside", "leaf": False})


class MultiRoomStandingHouseVerificationTest(unittest.TestCase):
    def _base_fixture(self, front_dir="north", frames_rooms=None, ways=None, house_rooms=None):
        members = house_rooms or ["10", "11", "12"]
        frames = {"": {"rooms": frames_rooms or {
            "10": [133.5, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
            "11": [134.0, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
            "12": [133.5, -89.5, 1.0, 1.0, 0, 0.0, 1.0],
        }}}
        house_records = [{"rooms": members, "model": GREAT_HOUSE,
                          "front": {"room": members[0], "dir": front_dir, "to": "99", "door": True}}]
        houses = {r: GREAT_HOUSE for r in members}
        plates = {r: {"part": [frames[""]["rooms"][r][2] * CELL_UNITS, frames[""]["rooms"][r][3] * CELL_UNITS]} for r in members}
        if ways is None:
            ways = {
                "10:north|99:south": {
                    "opening": {"width": 2.0, "height": 2.25},
                    "faces": {
                        "a": {"room": "10", "far": "99", "dir": front_dir,
                              "model": {"file": GREAT_HOUSE, "face": "front"},
                              "window": {"width": 2.0, "height": 2.25}},
                        "b": {"room": "99", "far": "10", "dir": "south"},
                    },
                },
                "10:south|12:north": {
                    "faces": {
                        "a": {"room": "10", "far": "12", "dir": "south", "model": {"file": GREAT_HOUSE, "face": "inside"}},
                        "b": {"room": "12", "far": "10", "dir": "north", "model": {"file": GREAT_HOUSE, "face": "inside"}},
                    },
                },
            }
        return houses, plates, [], ways, {}, [], house_records, frames

    def test_valid_unrotated_union_passes(self):
        faults = place_checks.standing_house_faults(*self._base_fixture())
        self.assertEqual(faults, [])

    def test_valid_rotated_union_passes(self):
        rotated_rooms = {
            "10": [0.0, 0.0, 1.0, 0.5, 0, 0.0, 0.7071],
            "11": [0.0, 0.5, 1.0, 0.5, 0, 0.0, 0.7071],
            "12": [1.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0],
        }
        ways = {
            "10:east|99:west": {
                "opening": {"width": 2.0, "height": 2.25},
                "faces": {
                    "a": {"room": "10", "far": "99", "dir": "east",
                          "model": {"file": GREAT_HOUSE, "face": "front"},
                          "window": {"width": 2.0, "height": 2.25}},
                    "b": {"room": "99", "far": "10", "dir": "west"},
                },
            },
        }
        faults = place_checks.standing_house_faults(*self._base_fixture(front_dir="east", frames_rooms=rotated_rooms, ways=ways))
        self.assertEqual(faults, [])

    def test_gap_in_union_fails(self):
        gapped = {
            "10": [133.5, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
            "11": [134.0, -88.5, 0.5, 0.5, 0, 0.0, 0.5],
            "12": [133.5, -89.5, 1.0, 1.0, 0, 0.0, 1.0],
        }
        faults = place_checks.standing_house_faults(*self._base_fixture(frames_rooms=gapped))
        self.assertTrue(any("gaps" in why for _, why in faults), faults)

    def test_overlap_in_union_fails(self):
        overlapped = {
            "10": [133.5, -88.5, 0.6, 1.0, 0, 0.0, 0.77],
            "11": [134.0, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
            "12": [133.5, -89.5, 1.0, 1.0, 0, 0.0, 1.0],
        }
        faults = place_checks.standing_house_faults(*self._base_fixture(frames_rooms=overlapped))
        self.assertTrue(any("overlap" in why for _, why in faults), faults)

    def test_split_half_footprint_fails_full_scale(self):
        split_rooms = {
            "10": [133.5, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
            "11": [134.0, -88.5, 0.5, 1.0, 0, 0.0, 0.7071],
        }
        faults = place_checks.standing_house_faults(*self._base_fixture(frames_rooms=split_rooms, house_rooms=["10", "11"]))
        self.assertTrue(any("full scale" in why for _, why in faults), faults)

    def test_internal_cupboard_door_classified_as_front_fails(self):
        bad_ways = {
            "10:north|99:south": {
                "opening": {"width": 2.0, "height": 2.25},
                "faces": {"a": {"room": "10", "far": "99", "dir": "north", "model": {"file": GREAT_HOUSE, "face": "front"}}},
            },
            "10:south|12:north": {
                "faces": {
                    "a": {"room": "10", "far": "12", "dir": "south", "model": {"file": GREAT_HOUSE, "face": "front"}},
                    "b": {"room": "12", "far": "10", "dir": "north", "model": {"file": GREAT_HOUSE, "face": "front"}},
                },
            },
        }
        faults = place_checks.standing_house_faults(*self._base_fixture(ways=bad_ways))
        self.assertTrue(any("instead of inside" in why for _, why in faults), faults)

    def test_standalone_single_hobbit_house_keeps_plot_share_check(self):
        faults = place_checks.standing_house_faults(
            {"50": STONE_HALL},
            {"50": {"part": [16.0, 16.0]}},
            [],
            {},
            {},
            [],
            house_records=[{"rooms": ["50"], "model": STONE_HALL, "front": {"room": "50", "dir": "south", "to": "51", "door": True}}],
            frames={"": {"rooms": {"50": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0]}}},
        )
        self.assertTrue(any("covers" in why for _, why in faults), faults)

    def test_house_group_schema_and_receipt(self):
        self.assertEqual(overlay_check.FIELDS.get("house_group"), "text")
        verdict, _ = house_receipts.house_group("g1", {"house_model": GREAT_HOUSE}, {"rooms": ["10", "11", "12"]}, {})
        self.assertEqual(verdict, "taken")
        verdict_split, _ = house_receipts.house_group("g1", {"house_model": GREAT_HOUSE}, {"rooms": ["12"]}, {})
        self.assertEqual(verdict_split, "moved")


if __name__ == "__main__":
    unittest.main()
