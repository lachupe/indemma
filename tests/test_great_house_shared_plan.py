import unittest
from types import SimpleNamespace

from bake.edges import house_receipts
from bake.layout_py import map_buildings, overlay_check
from bake.layout_py.godot_values import Rect2
from bake.room_rules import model_doors
from bake.room_rules.room_facts import overlay as room_overlay
from bake.verification import place_checks

GREAT_HOUSE = "res://data/house_kit/hobbit/great-house.json"
GREAT_BURROW = "res://data/house_kit/hobbit/great-burrow.json"
STONE_COTTAGE = "res://data/house_kit/hobbit/stone-cottage.json"
STONE_HALL = "res://data/house_kit/hobbit/stone-hall.json"
PLAIN_MULTI = "res://data/house_kit/plain/farmhouse-limewash-kept-0.0.front-1.0.json"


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
        self.assertEqual(faces.of("10:north|99:south", {"room": "10", "dir": "north"}),
                         {"file": GREAT_HOUSE, "face": "front", "leaf": True})
        self.assertEqual(faces.of("10:east|11:west", {"room": "10", "dir": "east"}),
                         {"file": GREAT_HOUSE, "face": "inside", "leaf": False})
        self.assertEqual(faces.of("10:south|12:north", {"room": "10", "dir": "south"}),
                         {"file": GREAT_HOUSE, "face": "inside", "leaf": False})


class MultiRoomStandingHouseVerificationTest(unittest.TestCase):
    def _world_fixture(self, front_dir="north", plates=None, ways=None, house_records=None, frames=None, rooms=None):
        default_plates = {
            "2217": {"f": 4.6602, "c": [133.8125, -88.0], "middle": [133.75, -88.0], "part": [8.0, 16.0]},
            "110143": {"f": 4.6602, "c": [134.1875, -88.0], "middle": [134.25, -88.0], "part": [8.0, 16.0]},
            "2219": {"f": 4.6602, "c": [134.0, -88.875], "middle": [134.0, -89.0], "part": [16.0, 16.0]},
        }
        plates = default_plates if plates is None else plates
        if rooms is None:
            rooms = {
                rid: {"id": rid, "house_model": GREAT_HOUSE, "look": {"house_group": "michel-delving-great-house"}}
                for rid in ("2217", "110143", "2219")
            }
        houses = {rid: r["house_model"] for rid, r in rooms.items() if model_doors.standing_house(r.get("house_model"))}
        if house_records is None:
            house_records = [{"rooms": ["2217", "110143", "2219"], "model": GREAT_HOUSE,
                              "front": {"room": "2217", "dir": front_dir, "to": "1880", "door": True}}]
        if ways is None:
            ways = {
                "1880:south|2217:north": {
                    "drawer": "model:world",
                    "opening": {"width": 2.0, "height": 2.25},
                    "leaf": {"kind": "plank", "opening": {"width": 2.0, "height": 2.25}},
                    "faces": {
                        "a": {"room": "1880", "far": "2217", "dir": "south", "frame": "world", "wall": "model:world",
                              "model": {"file": GREAT_HOUSE, "face": "front"},
                              "window": {"width": 2.0, "height": 2.25}},
                        "b": {"room": "2217", "far": "1880", "dir": "north", "frame": "world", "wall": "kit",
                              "secret": True, "covered": True, "window": {"width": 2.0, "height": 2.25}},
                    },
                },
                "2217:east|110143:west": {
                    "drawer": "way_object",
                    "kind": "open",
                    "leaf": {"kind": "none"},
                    "faces": {
                        "a": {"room": "2217", "far": "110143", "dir": "east", "frame": "world", "wall": "kit"},
                        "b": {"room": "110143", "far": "2217", "dir": "west", "frame": "world", "wall": "kit"},
                    },
                },
                "2217:south|2219:north": {
                    "drawer": "way_object",
                    "kind": "door",
                    "leaf": {"kind": "plank", "opening": {"width": 2.95, "height": 3.5}},
                    "faces": {
                        "a": {"room": "2217", "far": "2219", "dir": "south", "frame": "world", "wall": "kit",
                              "secret": True, "covered": True},
                        "b": {"room": "2219", "far": "2217", "dir": "north", "frame": "world", "wall": "kit",
                              "secret": True, "covered": True},
                    },
                },
            }
        return houses, plates, [], ways, {}, [], house_records, frames or {}, rooms

    def test_valid_world_plate_shipping_schema_passes_with_empty_frames(self):
        faults = place_checks.standing_house_faults(*self._world_fixture())
        self.assertEqual(faults, [])

    def test_valid_rotated_local_frame_union_passes(self):
        frames = {"space:demo": {"rooms": {
            "2217": [1.0, 0.0, 1.0, 0.5, 0, 0.0, 0.7071],
            "110143": [1.0, 0.5, 1.0, 0.5, 0, 0.0, 0.7071],
            "2219": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0],
        }}}
        ways = {
            "1880:west|2217:east": {
                "drawer": "model:space:demo",
                "opening": {"width": 2.0, "height": 2.25},
                "faces": {
                    "a": {"room": "1880", "far": "2217", "dir": "west",
                          "model": {"file": GREAT_HOUSE, "face": "front"},
                          "window": {"width": 2.0, "height": 2.25}},
                    "b": {"room": "2217", "far": "1880", "dir": "east", "wall": "kit"},
                },
            },
            "2217:north|110143:south": {
                "drawer": "way_object",
                "faces": {
                    "a": {"room": "2217", "far": "110143", "dir": "north", "wall": "kit"},
                    "b": {"room": "110143", "far": "2217", "dir": "south", "wall": "kit"},
                },
            },
            "2217:west|2219:east": {
                "drawer": "way_object",
                "faces": {
                    "a": {"room": "2217", "far": "2219", "dir": "west", "wall": "kit"},
                    "b": {"room": "2219", "far": "2217", "dir": "east", "wall": "kit"},
                },
            },
        }
        faults = place_checks.standing_house_faults(*self._world_fixture(front_dir="east", frames=frames, ways=ways))
        self.assertEqual(faults, [])

    def test_front_pointing_into_interior_member_fails_closed(self):
        frames = {"space:demo": {"rooms": {
            "2217": [0.0, 0.0, 1.0, 0.5, 0, 0.0, 0.7071],
            "110143": [0.0, 0.5, 1.0, 0.5, 0, 0.0, 0.7071],
            "2219": [1.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0],
        }}}
        faults = place_checks.standing_house_faults(*self._world_fixture(front_dir="east", frames=frames))
        self.assertTrue(any("outer edge" in why for _, why in faults), faults)

    def test_interior_only_front_model_fails_closed(self):
        _, _, _, ways, *_ = self._world_fixture()
        del ways["1880:south|2217:north"]["faces"]["a"]["model"]
        ways["1880:south|2217:north"]["faces"]["b"]["model"] = {"file": GREAT_HOUSE, "face": "front"}
        faults = place_checks.standing_house_faults(*self._world_fixture(ways=ways))
        self.assertTrue(any("exterior front face missing" in why for _, why in faults), faults)

    def test_missing_ways_fails_closed(self):
        faults = place_checks.standing_house_faults(*self._world_fixture(ways={}))
        self.assertTrue(any("not connected" in why for _, why in faults), faults)
        self.assertTrue(any("not present among outward ways" in why for _, why in faults), faults)

    def test_wrong_front_target_fails_closed(self):
        house_records = [{"rooms": ["2217", "110143", "2219"], "model": GREAT_HOUSE,
                          "front": {"room": "2217", "dir": "north", "to": "9999", "door": True}}]
        faults = place_checks.standing_house_faults(*self._world_fixture(house_records=house_records))
        self.assertTrue(any("2217:north->9999" in why for _, why in faults), faults)

    def test_missing_exterior_front_model_fails_closed(self):
        _, _, _, ways, *_ = self._world_fixture()
        del ways["1880:south|2217:north"]["faces"]["a"]["model"]
        faults = place_checks.standing_house_faults(*self._world_fixture(ways=ways))
        self.assertTrue(any("exterior front face missing" in why for _, why in faults), faults)

    def test_internal_leaf_true_or_front_model_fails_closed(self):
        _, _, _, ways, *_ = self._world_fixture()
        ways["2217:south|2219:north"]["faces"]["a"]["model"] = {"file": GREAT_HOUSE, "face": "inside", "leaf": True}
        faults = place_checks.standing_house_faults(*self._world_fixture(ways=ways))
        self.assertTrue(any("invalid model face" in why for _, why in faults), faults)

    def test_gap_overlap_and_floor_mismatch_fail(self):
        gapped = {
            "2217": {"f": 4.6602, "middle": [133.75, -88.0], "part": [8.0, 16.0]},
            "110143": {"f": 4.6602, "middle": [134.25, -88.25], "part": [8.0, 8.0]},
            "2219": {"f": 4.6602, "middle": [134.0, -89.0], "part": [16.0, 16.0]},
        }
        self.assertTrue(any("gaps" in why for _, why in place_checks.standing_house_faults(*self._world_fixture(plates=gapped))))
        overlapped = {
            "2217": {"f": 4.6602, "middle": [133.8, -88.0], "part": [9.6, 16.0]},
            "110143": {"f": 4.6602, "middle": [134.25, -88.0], "part": [8.0, 16.0]},
            "2219": {"f": 4.6602, "middle": [134.0, -89.0], "part": [16.0, 16.0]},
        }
        self.assertTrue(any("overlap" in why for _, why in place_checks.standing_house_faults(*self._world_fixture(plates=overlapped))))
        mixed_floor = {
            "2217": {"f": 4.6602, "middle": [133.75, -88.0], "part": [8.0, 16.0]},
            "110143": {"f": 4.6602, "middle": [134.25, -88.0], "part": [8.0, 16.0]},
            "2219": {"f": 8.6602, "middle": [134.0, -89.0], "part": [16.0, 16.0]},
        }
        self.assertTrue(any("multiple floors" in why for _, why in place_checks.standing_house_faults(*self._world_fixture(plates=mixed_floor))))

    def test_split_group_and_model_disagreement_fail(self):
        split_records = [
            {"rooms": ["2217", "110143"], "model": GREAT_HOUSE, "front": {"room": "2217", "dir": "north", "to": "1880", "door": True}},
            {"rooms": ["2219"], "model": GREAT_HOUSE, "front": {"room": "2219", "dir": "north", "to": "2217", "door": True}},
        ]
        faults = place_checks.standing_house_faults(*self._world_fixture(house_records=split_records))
        self.assertTrue(any("matched 2 house records" in why for _, why in faults), faults)

        bad_rooms = {
            "2217": {"id": "2217", "house_model": GREAT_HOUSE, "look": {"house_group": "michel-delving-great-house"}},
            "110143": {"id": "110143", "house_model": GREAT_HOUSE, "look": {"house_group": "michel-delving-great-house"}},
            "2219": {"id": "2219", "house_model": STONE_HALL, "look": {"house_group": "michel-delving-great-house"}},
        }
        faults_model = place_checks.standing_house_faults(*self._world_fixture(rooms=bad_rooms))
        self.assertTrue(any("disagrees" in why for _, why in faults_model), faults_model)

    def test_unrelated_plain_multi_room_kit_is_not_flagged(self):
        rooms = {
            "2017": {"id": "2017", "house_model": PLAIN_MULTI, "look": {}},
            "2018": {"id": "2018", "house_model": PLAIN_MULTI, "look": {}},
        }
        plates = {
            "2017": {"f": 1.0, "middle": [10.0, 10.0], "part": [16.0, 16.0]},
            "2018": {"f": 1.0, "middle": [11.0, 10.0], "part": [16.0, 16.0]},
        }
        house_records = [{"rooms": ["2017", "2018"], "model": PLAIN_MULTI,
                          "front": {"room": "2018", "dir": "east", "to": "2025", "door": True}}]
        faults = place_checks.standing_house_faults(
            {"2017": PLAIN_MULTI, "2018": PLAIN_MULTI}, plates, [], {}, {}, [],
            house_records=house_records, frames={}, rooms=rooms,
        )
        self.assertEqual(faults, [])

    def _burrow_fixture(self, plates=None, ways=None):
        default_plates = {
            "3138": {"f": 2.4004, "middle": [185.89062, -82.60938], "part": [3.5, 3.5], "kind": "built"},
            "3139": {"f": 2.4004, "middle": [185.89062, -82.82812], "part": [3.5, 3.5], "kind": "built"},
            "3140": {"f": 2.4004, "middle": [186.10938, -82.82812], "part": [3.5, 3.5], "kind": "built"},
        }
        plates = default_plates if plates is None else plates
        rooms = {
            rid: {"id": rid, "house_model": GREAT_BURROW, "look": {"house_group": "brandy-hall"}}
            for rid in ("3138", "3139", "3140")
        }
        houses = {rid: GREAT_BURROW for rid in rooms}
        house_records = [{"rooms": ["3138", "3139", "3140"], "model": GREAT_BURROW,
                          "front": {"room": "3139", "dir": "south", "to": "3081", "door": True}}]
        if ways is None:
            ways = {
                "3081:north|3139:south": {
                    "drawer": "model:world",
                    "opening": {"width": 2.08, "height": 2.0},
                    "faces": {
                        "a": {"room": "3081", "far": "3139", "dir": "north", "model": {"file": GREAT_BURROW, "face": "front"}},
                        "b": {"room": "3139", "far": "3081", "dir": "south", "wall": "kit"},
                    },
                },
                "3138:south|3139:north": {
                    "drawer": "way_object",
                    "faces": {
                        "a": {"room": "3138", "far": "3139", "dir": "south", "wall": "kit"},
                        "b": {"room": "3139", "far": "3138", "dir": "north", "wall": "kit"},
                    },
                },
                "3139:east|3140:west": {
                    "drawer": "way_object",
                    "faces": {
                        "a": {"room": "3139", "far": "3140", "dir": "east", "wall": "kit"},
                        "b": {"room": "3140", "far": "3139", "dir": "west", "wall": "kit"},
                    },
                },
            }
        return houses, plates, [], ways, {}, [], house_records, {}, rooms

    def test_scaled_l_shaped_great_burrow_miniature_passes(self):
        self.assertEqual(place_checks.standing_house_faults(*self._burrow_fixture()), [])

    def test_great_burrow_cutout_intrusion_and_uncovered_cell_fail(self):
        intruded = {
            "3138": {"f": 2.4004, "middle": [185.89062, -82.60938], "part": [3.5, 3.5], "kind": "built"},
            "3139": {"f": 2.4004, "middle": [185.89062, -82.82812], "part": [3.5, 3.5], "kind": "built"},
            "3140": {"f": 2.4004, "middle": [186.10938, -82.60938], "part": [3.5, 3.5], "kind": "built"},
        }
        faults_cutout = place_checks.standing_house_faults(*self._burrow_fixture(plates=intruded))
        self.assertTrue(any("cut-out cell" in why or "uncovered" in why for _, why in faults_cutout), faults_cutout)

        uncovered = {
            "3138": {"f": 2.4004, "middle": [185.89062, -82.60938], "part": [3.5, 3.5], "kind": "built"},
            "3139": {"f": 2.4004, "middle": [185.89062, -82.82812], "part": [3.5, 3.5], "kind": "built"},
            "3140": {"f": 2.4004, "middle": [186.16406, -82.82812], "part": [1.75, 3.5], "kind": "built"},
        }
        faults_gap = place_checks.standing_house_faults(*self._burrow_fixture(plates=uncovered))
        self.assertTrue(any("uncovered" in why for _, why in faults_gap), faults_gap)

    def test_non_miniature_scaled_union_and_mixed_miniature_scales_fail(self):
        not_mini = {
            "3138": {"f": 2.4004, "middle": [185.89062, -82.60938], "part": [3.5, 3.5], "kind": "built"},
            "3139": {"f": 2.4004, "middle": [185.89062, -82.82812], "part": [3.5, 3.5], "kind": "built"},
            "3140": {"f": 2.4004, "middle": [186.10938, -82.82812], "part": [3.5, 3.5]},
        }
        faults_full = place_checks.standing_house_faults(*self._burrow_fixture(plates=not_mini))
        self.assertTrue(any("at full scale" in why for _, why in faults_full), faults_full)

        mixed_scale = {
            "3138": {"f": 2.4004, "middle": [185.89062, -82.55469], "part": [3.5, 4.375], "kind": "built"},
            "3139": {"f": 2.4004, "middle": [185.89062, -82.82812], "part": [3.5, 4.375], "kind": "built"},
            "3140": {"f": 2.4004, "middle": [186.10938, -82.82812], "part": [3.5, 4.375], "kind": "built"},
        }
        faults_mix = place_checks.standing_house_faults(*self._burrow_fixture(plates=mixed_scale))
        self.assertTrue(any("uniform scale" in why for _, why in faults_mix), faults_mix)

    def test_single_room_local_frame_stone_cottage_passes(self):
        rooms = {"17710": {"id": "17710", "house_model": STONE_COTTAGE, "look": {}}}
        frames = {"space:south-end-of-stock": {"rooms": {"17710": [192.5, -87.5, 0.5625, 0.75, 0, 0.0, 1.0]}}}
        faults = place_checks.standing_house_faults({"17710": STONE_COTTAGE}, {}, [], {}, {}, [], house_records=[], frames=frames, rooms=rooms)
        self.assertEqual(faults, [])

    def test_single_room_local_frame_oversized_fails_size_and_plot_share(self):
        rooms = {"17710": {"id": "17710", "house_model": STONE_COTTAGE, "look": {}}}
        frames = {"space:south-end-of-stock": {"rooms": {"17710": [192.5, -87.5, 1.0, 1.0, 0, 0.0, 1.0]}}}
        faults = place_checks.standing_house_faults({"17710": STONE_COTTAGE}, {}, [], {}, {}, [], house_records=[], frames=frames, rooms=rooms)
        self.assertTrue(any("plan [16.0, 16.0]" in why for _, why in faults), faults)
        self.assertTrue(any("covers" in why for _, why in faults), faults)

    def test_standalone_single_hobbit_house_keeps_plot_share_check(self):
        rooms = {"50": {"id": "50", "house_model": STONE_HALL, "look": {}}}
        faults = place_checks.standing_house_faults(
            {"50": STONE_HALL},
            {"50": {"f": 1.0, "middle": [0.0, 0.0], "part": [16.0, 16.0]}},
            [],
            {},
            {},
            [],
            house_records=[{"rooms": ["50"], "model": STONE_HALL, "front": {"room": "50", "dir": "south", "to": "51", "door": True}}],
            frames={},
            rooms=rooms,
        )
        self.assertTrue(any("covers" in why for _, why in faults), faults)

    def test_house_group_schema_and_receipt_membership(self):
        self.assertEqual(overlay_check.FIELDS.get("house_group"), "text")
        self.assertEqual(house_receipts.house_group("g1", {"house_model": GREAT_HOUSE}, None, {}, expected={"10", "11", "12"})[0], "moved")
        self.assertEqual(house_receipts.house_group("g1", {"house_model": GREAT_HOUSE}, {"rooms": ["10", "11"]}, {}, expected={"10", "11", "12"})[0], "moved")
        self.assertEqual(house_receipts.house_group("g1", {"house_model": GREAT_HOUSE}, {"rooms": ["10", "11", "12"]}, {}, expected={"10", "11", "12"})[0], "taken")

        layers = {"layout_hand": {"rooms": {
            "map:2217": {"house_group": "g1"},
            "map:110143": {"house_group": "g1"},
            "map:2219": {"house_group": "g1"},
        }}}
        rooms = {
            "map:2217": ("2217", {"id": "2217", "house_model": GREAT_HOUSE}),
            "map:110143": ("110143", {"id": "110143", "house_model": GREAT_HOUSE}),
            "map:2219": ("2219", {"id": "2219", "house_model": GREAT_HOUSE}),
        }
        split_surface = {"plates": {}, "house_pads": {"list": [
            {"rooms": ["2217", "110143"], "laid": True},
            {"rooms": ["2219"], "laid": True},
        ]}}
        book_split = {}
        house_receipts.note_lines(book_split, layers, rooms, split_surface)
        for key in ("map:2217", "map:110143", "map:2219"):
            self.assertEqual(book_split["layout_hand\t%s\thouse_group" % key]["verdict"], "moved")

        joined_surface = {"plates": {}, "house_pads": {"list": [
            {"rooms": ["2217", "110143", "2219"], "laid": True},
        ]}}
        book_joined = {}
        house_receipts.note_lines(book_joined, layers, rooms, joined_surface)
        for key in ("map:2217", "map:110143", "map:2219"):
            self.assertEqual(book_joined["layout_hand\t%s\thouse_group" % key]["verdict"], "taken")


if __name__ == "__main__":
    unittest.main()
